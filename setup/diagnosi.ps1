#
# diagnosi.ps1 - controlla se il tuo computer e' pronto per la macchina virtuale Kali
# del libro «Privacy totale» ( capitolo «Setup dell'ambiente di lavoro» ).
#
# Per Windows 10 e 11. Per GNU/Linux e macOS c'e' diagnosi.sh.
# Non modifica niente: legge e basta, e non serve lanciarlo come amministratore.
#
#   powershell -ExecutionPolicy Bypass -File diagnosi.ps1
#
# Licenza GPL-3.0 - The Linux Nerd

# soglie, le stesse del capitolo
$RAM_OK = 8       # GB di RAM: 4 alla VM, il resto al tuo sistema
$RAM_MIN = 4      # sotto questa soglia la VM non sta in piedi
$DISCO_OK = 80    # GB liberi per il disco della VM
$DISCO_MIN = 30   # sotto questa soglia non ci sta nemmeno l'installazione

$script:ok = 0; $script:attenzione = 0; $script:no = 0

function Esito-Ok($t)         { Write-Host "  [  OK  ] $t" -ForegroundColor Green; $script:ok++ }
function Esito-Attenzione($t) { Write-Host "  [ !!!! ] $t" -ForegroundColor Yellow; $script:attenzione++ }
function Esito-No($t)         { Write-Host "  [  NO  ] $t" -ForegroundColor Red; $script:no++ }
function Consiglio($t)        { Write-Host "           $t" }

$cs  = Get-CimInstance Win32_ComputerSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$os  = Get-CimInstance Win32_OperatingSystem

Write-Host ""
Write-Host "  Diagnosi per la macchina virtuale Kali - Privacy totale"
Write-Host "  ======================================================="
Write-Host ""
Write-Host "  Sistema: $($os.Caption), architettura $env:PROCESSOR_ARCHITECTURE"
Write-Host ""

# --- processore -----------------------------------------------------------------------

$arch = $env:PROCESSOR_ARCHITECTURE
if ($env:PROCESSOR_ARCHITEW6432) { $arch = $env:PROCESSOR_ARCHITEW6432 }

switch ($arch) {
    "AMD64" { Esito-Ok "processore a 64 bit ( amd64 ): ti serve l'immagine Kali «Installer» amd64" }
    "ARM64" {
        Esito-Attenzione "Windows su processore ARM"
        Consiglio "il capitolo non copre questo caso: VirtualBox per Windows e' pensato per"
        Consiglio "processori Intel e AMD, ti conviene usare un altro computer"
    }
    default {
        Esito-No "processore o Windows a 32 bit ( $arch )"
        Consiglio "Kali e VirtualBox richiedono un processore e un Windows a 64 bit"
    }
}

# --- virtualizzazione hardware --------------------------------------------------------

# Con Hyper-V acceso Windows gira gia' sopra un hypervisor, e il processore dichiara la
# virtualizzazione come "non abilitata" anche quando lo e': per questo si guarda prima quello.
if ($cs.HypervisorPresent) {
    Esito-Ok "virtualizzazione hardware attiva"
    Esito-Attenzione "Windows usa gia' un hypervisor ( Hyper-V, WSL 2, Sandbox o la sicurezza"
    Consiglio "basata su virtualizzazione ): VirtualBox funziona lo stesso, ma piu' lento, con"
    Consiglio "una tartaruga verde in basso nella finestra della VM. Nel capitolo vediamo"
    Consiglio "cosa fare se la lentezza diventa un problema."
}
elseif ($cpu.VirtualizationFirmwareEnabled) {
    Esito-Ok "virtualizzazione hardware presente e attiva"
}
elseif ($cpu.VMMonitorModeExtensions) {
    Esito-No "virtualizzazione hardware presente, ma spenta nel BIOS/UEFI"
    Consiglio "riavvia, entra nel BIOS ( Canc, F2 o F10 all'accensione ) e abilita"
    Consiglio "«Intel Virtualization Technology» o «SVM Mode»"
}
else {
    Esito-No "virtualizzazione hardware non disponibile ( ne' VT-x ne' AMD-V )"
    Consiglio "se il computer e' recente, controlla comunque il BIOS/UEFI"
}

# integrita' della memoria ( VBS ): e' una delle cause piu' comuni della tartaruga
try {
    $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard `
          -ClassName Win32_DeviceGuard -ErrorAction Stop
    if ($dg.VirtualizationBasedSecurityStatus -eq 2) {
        Esito-Attenzione "la sicurezza basata su virtualizzazione ( VBS ) e' attiva"
        Consiglio "e' la voce «Integrita' della memoria» in Sicurezza di Windows: rallenta"
        Consiglio "VirtualBox, ma non spegnerla prima di aver letto il capitolo"
    }
} catch { }

# --- RAM ------------------------------------------------------------------------------

$ramGb = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)

# il sistema riserva un po' di memoria, quindi 8 GB veri si leggono come 7,6 o giu' di li'
if ($ramGb -ge ($RAM_OK - 0.5)) {
    Esito-Ok "RAM: $ramGb GB, alla VM ne daremo 4"
}
elseif ($ramGb -ge ($RAM_MIN - 0.5)) {
    Esito-Attenzione "RAM: $ramGb GB, meno degli 8 consigliati"
    Consiglio "funziona, ma alla VM dai 2 GB invece di 4 e chiudi i programmi pesanti"
    Consiglio "( il browser, soprattutto ) mentre la usi"
}
else {
    Esito-No "RAM: $ramGb GB, troppo poca per far girare una macchina virtuale"
}

# --- disco ----------------------------------------------------------------------------

# VirtualBox mette la VM nella tua cartella utente, quindi conta lo spazio libero li'
$unita = (Get-Item $env:USERPROFILE).PSDrive
$liberiGb = [math]::Round($unita.Free / 1GB)

if ($liberiGb -ge $DISCO_OK) {
    Esito-Ok "disco: $liberiGb GB liberi su $($unita.Name):"
}
elseif ($liberiGb -ge $DISCO_MIN) {
    Esito-Attenzione "disco: $liberiGb GB liberi su $($unita.Name):, meno degli $DISCO_OK consigliati"
    Consiglio "per cominciare bastano, perche' il disco della VM cresce man mano;"
    Consiglio "ma piu' avanti ti conviene liberare spazio"
}
else {
    Esito-No "disco: $liberiGb GB liberi su $($unita.Name):, troppo pochi anche per l'installazione"
    Consiglio "libera almeno $DISCO_MIN GB prima di cominciare"
}

# --- programmi che ci serviranno ------------------------------------------------------

$vbox = Join-Path $env:ProgramFiles "Oracle\VirtualBox\VBoxManage.exe"
if (Test-Path $vbox) {
    $versione = & $vbox --version
    Esito-Ok "VirtualBox e' gia' installato ( $versione )"
}
else {
    Esito-Ok "VirtualBox non e' ancora installato: lo installiamo nel capitolo"
}

if (Get-Command gpg -ErrorAction SilentlyContinue) {
    Esito-Ok "gpg c'e': serve a verificare l'immagine di Kali"
}
else {
    Esito-Ok "gpg non c'e' ancora: installiamo Gpg4win nel capitolo, per verificare l'immagine"
}

# --- riepilogo ------------------------------------------------------------------------

Write-Host ""
if ($script:no -gt 0) {
    Write-Host "  Risultato: $($script:no) problemi da risolvere prima di cominciare." -ForegroundColor Red
    Write-Host ""
    exit 1
}
elseif ($script:attenzione -gt 0) {
    Write-Host "  Risultato: si puo' fare, ma leggi i $($script:attenzione) avvisi qui sopra." -ForegroundColor Yellow
}
else {
    Write-Host "  Risultato: il tuo computer e' pronto. Si comincia!" -ForegroundColor Green
}
Write-Host ""
