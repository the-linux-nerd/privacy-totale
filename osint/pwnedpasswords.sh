#!/usr/bin/env bash
#
# pwnedpasswords.sh - controlla se una password compare nei leak, come nel capitolo
# «Autovalutazione della privacy con OSINT» del libro «Privacy totale».
#
# Funziona su GNU/Linux e su macOS. Lancialo senza argomenti e scrivi le password una alla
# volta, senza che compaiano a schermo; una riga vuota per finire:
#
#   bash pwnedpasswords.sh
#
# La password non viaggia mai: lo script ne calcola l'impronta SHA-1, manda al servizio
# Pwned Passwords ( https://haveibeenpwned.com/Passwords ) solo i primi cinque caratteri
# e fa il confronto in locale ( k-anonymity ). Non la passa come argomento, quindi non
# finisce nella cronologia della shell, e non la stampa mai.
#
# Licenza GPL-3.0 - The Linux Nerd

set -u

API="https://api.pwnedpasswords.com/range"

if command -v sha1sum >/dev/null 2>&1; then sha1() { sha1sum; }
elif command -v shasum >/dev/null 2>&1; then sha1() { shasum -a 1; }
else echo "  [  NO  ] manca sha1sum ( o shasum su macOS )"; exit 2; fi
command -v curl >/dev/null 2>&1 || { echo "  [  NO  ] manca curl"; exit 2; }

trovate=0
controlla() {
    local h pre suf risposta n
    h=$(printf '%s' "$1" | sha1 | awk '{print toupper($1)}')
    pre=${h:0:5}; suf=${h:5}
    # Add-Padding: il server aggiunge righe finte, così chi guarda il traffico non deduce
    # niente dalla lunghezza della risposta; le righe finte hanno conteggio 0.
    risposta=$(curl -fsS -H 'Add-Padding: true' "$API/$pre") \
        || { echo "  [  NO  ] il servizio non risponde, riprova più tardi"; exit 2; }
    n=$(printf '%s\n' "$risposta" | tr -d '\r' | awk -F: -v s="$suf" '$1==s {print $2}')
    if [ -n "$n" ] && [ "$n" -gt 0 ]; then
        printf '  [ !!!! ] compare %s volte nei leak: non usarla più, da nessuna parte\n' "$n"
        trovate=$((trovate + 1))
    else
        echo "  [  OK  ] nei leak non c'è"
    fi
}

while :; do
    if [ -t 0 ]; then
        IFS= read -rs -p "Password ( invio per finire ): " p; echo
    else
        IFS= read -r p || break
    fi
    [ -z "$p" ] && break
    controlla "$p"
done
unset p

[ "$trovate" -eq 0 ] || exit 1
