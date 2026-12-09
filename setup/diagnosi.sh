#!/usr/bin/env bash
#
# diagnosi.sh - controlla se il tuo computer e' pronto per la macchina virtuale Kali
# del libro «Privacy totale» ( capitolo «Setup dell'ambiente di lavoro» ).
#
# Funziona su GNU/Linux e su macOS. Per Windows c'e' diagnosi.ps1.
# Non modifica niente: legge e basta, e non serve lanciarlo da root.
#
#   bash diagnosi.sh
#
# Licenza GPL-3.0 - The Linux Nerd

# soglie, le stesse del capitolo
RAM_OK=8          # GB di RAM: 4 alla VM, il resto al tuo sistema
RAM_MIN=4         # sotto questa soglia la VM non sta in piedi
DISCO_OK=80       # GB liberi per il disco della VM
DISCO_MIN=30      # sotto questa soglia non ci sta nemmeno l'installazione

ok=0; attenzione=0; no=0

esito_ok()         { printf '  [  OK  ] %s\n' "$1"; ok=$((ok + 1)); }
esito_attenzione() { printf '  [ !!!! ] %s\n' "$1"; attenzione=$((attenzione + 1)); }
esito_no()         { printf '  [  NO  ] %s\n' "$1"; no=$((no + 1)); }
consiglio()        { printf '           %s\n' "$@"; }

# confronto fra decimali senza bc, che su certi sistemi manca
maggiore_uguale() { awk -v a="$1" -v b="$2" 'BEGIN { exit !(a >= b) }'; }

sistema=$(uname -s)
arch=$(uname -m)

echo
echo "  Diagnosi per la macchina virtuale Kali - Privacy totale"
echo "  ======================================================="
echo

# --- sistema e processore -------------------------------------------------------------

case "$sistema" in
    Linux)  nome_sistema="GNU/Linux" ;;
    Darwin) nome_sistema="macOS $(sw_vers -productVersion 2>/dev/null)" ;;
    *)      echo "  Sistema non riconosciuto ( $sistema ): questo script e' per GNU/Linux e macOS."
            echo "  Su Windows usa diagnosi.ps1."
            exit 2 ;;
esac
echo "  Sistema: $nome_sistema, architettura $arch"
echo

apple_silicon=no
case "$arch" in
    x86_64|amd64)
        esito_ok "processore a 64 bit ( amd64 ): ti serve l'immagine Kali «Installer» amd64" ;;
    arm64|aarch64)
        if [ "$sistema" = "Darwin" ]; then
            apple_silicon=si
            esito_ok "Mac con processore Apple: ti serve l'immagine Kali «Installer» ARM64"
            consiglio "e segui le istruzioni per Apple Silicon del capitolo"
        else
            esito_attenzione "processore ARM a 64 bit su GNU/Linux"
            consiglio "VirtualBox su Linux non gira su ARM: il capitolo non copre questo caso,"
            consiglio "ti conviene usare un altro computer con processore Intel o AMD"
        fi ;;
    *)
        esito_no "processore a 32 bit o non riconosciuto ( $arch )"
        consiglio "Kali e VirtualBox richiedono un processore a 64 bit" ;;
esac

# rosetta: un terminale Intel su un Mac Apple dice x86_64, ma il processore e' Apple
if [ "$sistema" = "Darwin" ] && [ "$(sysctl -n sysctl.proc_translated 2>/dev/null)" = "1" ]; then
    apple_silicon=si
    esito_attenzione "questo terminale gira sotto Rosetta, ma il Mac ha un processore Apple"
    consiglio "ti serve comunque l'immagine Kali ARM64, non quella amd64"
fi

# --- virtualizzazione hardware --------------------------------------------------------

if [ "$sistema" = "Darwin" ]; then
    if [ "$(sysctl -n kern.hv_support 2>/dev/null)" = "1" ]; then
        esito_ok "virtualizzazione hardware disponibile"
    else
        esito_no "virtualizzazione hardware non disponibile"
        consiglio "su un Mac e' sempre presente: se lo script gira gia' dentro una macchina"
        consiglio "virtuale, lancialo sul Mac vero"
    fi
else
    virt=$(grep -Ewo -m1 'vmx|svm' /proc/cpuinfo 2>/dev/null | head -n1)
    dentro_vm=$(systemd-detect-virt --vm 2>/dev/null)
    if [ -n "$dentro_vm" ] && [ "$dentro_vm" != "none" ]; then
        esito_attenzione "questo sistema e' gia' una macchina virtuale ( $dentro_vm )"
        consiglio "lancia lo script sul computer vero, non dentro una VM"
    fi
    case "$virt" in
        vmx) tipo="Intel VT-x" ;;
        svm) tipo="AMD-V" ;;
        *)   tipo="" ;;
    esac
    if [ -z "$tipo" ]; then
        esito_no "virtualizzazione hardware non visibile ( ne' VT-x ne' AMD-V )"
        consiglio "o il processore non ce l'ha, o e' spenta nel BIOS/UEFI: riavvia, entra nel"
        consiglio "BIOS ( Canc, F2 o F10 all'accensione ) e abilita «Intel Virtualization"
        consiglio "Technology» o «SVM Mode»"
    elif [ -e /dev/kvm ]; then
        esito_ok "virtualizzazione hardware $tipo presente e attiva"
    elif lsmod 2>/dev/null | grep -q '^kvm'; then
        esito_attenzione "$tipo presente, ma il kernel non riesce a usarla"
        consiglio "probabilmente e' spenta nel BIOS/UEFI: abilita «Intel Virtualization"
        consiglio "Technology» o «SVM Mode»"
    else
        esito_ok "virtualizzazione hardware $tipo presente"
        consiglio "se VirtualBox dara' un errore su VT-x o AMD-V, controlla il BIOS/UEFI"
    fi
fi

# --- RAM ------------------------------------------------------------------------------

if [ "$sistema" = "Darwin" ]; then
    ram_byte=$(sysctl -n hw.memsize)
else
    ram_byte=$(awk '/^MemTotal:/ { print $2 * 1024 }' /proc/meminfo)
fi
ram_gb=$(awk -v b="$ram_byte" 'BEGIN { printf "%.1f", b / 1024 / 1024 / 1024 }')

# il sistema riserva un po' di memoria, quindi 8 GB veri si leggono come 7,6 o giu' di li'
if maggiore_uguale "$ram_gb" "$((RAM_OK - 1)).5"; then
    esito_ok "RAM: $ram_gb GB, alla VM ne daremo 4"
elif maggiore_uguale "$ram_gb" "$((RAM_MIN - 1)).5"; then
    esito_attenzione "RAM: $ram_gb GB, meno degli 8 consigliati"
    consiglio "funziona, ma alla VM dai 2 GB invece di 4 e chiudi i programmi pesanti"
    consiglio "( il browser, soprattutto ) mentre la usi"
else
    esito_no "RAM: $ram_gb GB, troppo poca per far girare una macchina virtuale"
fi

# --- disco ----------------------------------------------------------------------------

# la VM finisce nella tua cartella home, quindi conta lo spazio libero li'
liberi_kb=$(df -Pk "$HOME" | awk 'NR == 2 { print $4 }')
liberi_gb=$(awk -v k="$liberi_kb" 'BEGIN { printf "%.0f", k / 1024 / 1024 }')

if [ "$liberi_gb" -ge "$DISCO_OK" ]; then
    esito_ok "disco: $liberi_gb GB liberi nella tua home"
elif [ "$liberi_gb" -ge "$DISCO_MIN" ]; then
    esito_attenzione "disco: $liberi_gb GB liberi, meno degli $DISCO_OK consigliati"
    consiglio "per cominciare bastano, perche' il disco della VM cresce man mano;"
    consiglio "ma piu' avanti ti conviene liberare spazio"
else
    esito_no "disco: $liberi_gb GB liberi, troppo pochi anche per l'installazione"
    consiglio "libera almeno $DISCO_MIN GB prima di cominciare"
fi

# --- programmi che ci serviranno ------------------------------------------------------

if [ "$apple_silicon" = "si" ]; then
    if [ -d /Applications/VirtualBox.app ]; then
        esito_ok "VirtualBox e' gia' installato"
    elif [ -d /Applications/UTM.app ]; then
        esito_ok "UTM e' gia' installato"
    else
        esito_ok "VirtualBox non e' ancora installato: lo installiamo nel capitolo"
    fi
elif command -v VBoxManage >/dev/null 2>&1 || [ -d /Applications/VirtualBox.app ]; then
    versione=$(VBoxManage --version 2>/dev/null)
    esito_ok "VirtualBox e' gia' installato${versione:+ ( $versione )}"
else
    esito_ok "VirtualBox non e' ancora installato: lo installiamo nel capitolo"
fi

if [ "$sistema" = "Linux" ]; then
    for p in gpg sha256sum; do
        if command -v "$p" >/dev/null 2>&1; then
            esito_ok "$p c'e': serve a verificare l'immagine di Kali"
        else
            esito_attenzione "$p manca: serve a verificare l'immagine di Kali"
            consiglio "installalo col gestore di pacchetti della tua distribuzione"
        fi
    done
else
    if command -v gpg >/dev/null 2>&1; then
        esito_ok "gpg c'e': serve a verificare l'immagine di Kali"
    else
        esito_ok "gpg non c'e' ancora: lo installiamo nel capitolo, per verificare l'immagine"
    fi
fi

# --- riepilogo ------------------------------------------------------------------------

echo
if [ "$no" -gt 0 ]; then
    echo "  Risultato: $no problemi da risolvere prima di cominciare."
    exit 1
elif [ "$attenzione" -gt 0 ]; then
    echo "  Risultato: si puo' fare, ma leggi i $attenzione avvisi qui sopra."
else
    echo "  Risultato: il tuo computer e' pronto. Si comincia!"
fi
echo
