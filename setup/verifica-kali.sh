#!/usr/bin/env bash
#
# verifica-kali.sh - verifica l'immagine di Kali che hai scaricato, come nel capitolo
# «Setup dell'ambiente di lavoro» del libro «Privacy totale».
#
# Funziona su GNU/Linux e su macOS. Lancialo nella cartella dove hai scaricato la ISO,
# SHA256SUMS e SHA256SUMS.gpg:
#
#   bash verifica-kali.sh kali-linux-AAAA.N-installer-amd64.iso
#
# Non contiene nessuna impronta scritta a mano: l'impronta della chiave di Kali la legge ogni
# volta da tre fonti indipendenti e controlla che coincidano. Usa un portachiavi temporaneo,
# quindi non tocca il tuo.
#
# Licenza GPL-3.0 - The Linux Nerd

set -u

CHIAVE_URL="https://archive.kali.org/archive-key.asc"
DOC_URL="https://www.kali.org/docs/introduction/download-official-kali-linux-images/"
KEYSERVER_URL="https://keys.openpgp.org/vks/v1/by-fingerprint"

ferma() { printf '\n  [  NO  ] %s\n           non andare avanti, e rileggi il capitolo.\n\n' "$1"; exit 1; }
ok()    { printf '  [  OK  ] %s\n' "$1"; }

iso="${1:-}"
[ -n "$iso" ] || { echo "uso: bash verifica-kali.sh <la ISO che hai scaricato>"; exit 2; }
for f in "$iso" SHA256SUMS SHA256SUMS.gpg; do
    [ -f "$f" ] || ferma "manca il file $f in questa cartella"
done
command -v gpg >/dev/null 2>&1 || ferma "manca gpg: installalo come spiega il capitolo"
command -v curl >/dev/null 2>&1 || ferma "manca curl"

GNUPGHOME=$(mktemp -d)
export GNUPGHOME
trap 'rm -rf "$GNUPGHOME"' EXIT

echo
echo "  Verifica dell'immagine di Kali - Privacy totale"
echo "  ==============================================="
echo

# 1. la chiave, scaricata dal server di Kali
curl -fsSL "$CHIAVE_URL" -o "$GNUPGHOME/chiave.asc" || ferma "non riesco a scaricare $CHIAVE_URL"
impronta=$(gpg --with-colons --show-keys "$GNUPGHOME/chiave.asc" 2>/dev/null \
           | awk -F: '$1 == "fpr" { print $10; exit }')
nome=$(gpg --with-colons --show-keys "$GNUPGHOME/chiave.asc" 2>/dev/null \
       | awk -F: '$1 == "uid" { print $10; exit }')
[ -n "$impronta" ] || ferma "il file scaricato da $CHIAVE_URL non contiene una chiave"
echo "  chiave scaricata:  $nome"
echo "  impronta:          $impronta"
echo

# 2. la stessa impronta, pubblicata nella documentazione ufficiale
pagina=$(curl -fsSL "$DOC_URL" | tr -d ' ')
if printf '%s' "$pagina" | grep -q "$impronta"; then
    ok "la documentazione di Kali pubblica la stessa impronta"
else
    ferma "l'impronta non compare nella documentazione ufficiale ( $DOC_URL )"
fi

# 3. la stessa chiave, sul keyserver keys.openpgp.org
if curl -fsSL "$KEYSERVER_URL/$impronta" -o "$GNUPGHOME/keyserver.asc" \
   && gpg --with-colons --show-keys "$GNUPGHOME/keyserver.asc" 2>/dev/null \
      | grep -q "^fpr:::::::::$impronta:"; then
    ok "il keyserver keys.openpgp.org ha la chiave con la stessa impronta"
else
    ferma "il keyserver keys.openpgp.org non conosce questa impronta"
fi

# 4. la firma dell'elenco delle impronte
gpg --quiet --import "$GNUPGHOME/chiave.asc" 2>/dev/null
if gpg --status-fd 1 --verify SHA256SUMS.gpg SHA256SUMS 2>/dev/null \
   | grep -q "^\[GNUPG:\] VALIDSIG $impronta"; then
    ok "SHA256SUMS e' firmato davvero da questa chiave"
else
    ferma "la firma di SHA256SUMS non e' valida"
fi

# 5. l'impronta della ISO
nome_iso=$(basename "$iso")
riga=$(awk -v n="$nome_iso" '$2 == n || $2 == "*" n' SHA256SUMS)
[ -n "$riga" ] || ferma "$nome_iso non compare in SHA256SUMS: hai scaricato i file giusti?"
if command -v sha256sum >/dev/null 2>&1; then calcolo="sha256sum"; else calcolo="shasum -a 256"; fi
attesa=${riga%% *}
calcolata=$($calcolo "$iso" | awk '{ print $1 }')
if [ "$attesa" = "$calcolata" ]; then
    ok "l'impronta di $nome_iso e' quella pubblicata"
else
    ferma "l'impronta di $nome_iso NON e' quella pubblicata"
fi

echo
echo "  Risultato: l'immagine e' integra e firmata da Kali. Si va avanti!"
echo
