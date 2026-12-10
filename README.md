# Privacy totale

Il codice del libro «Privacy totale» di The Linux Nerd: script ed esempi, capitolo per capitolo.

Ogni capitolo ha la sua cartella, e quello che serve a più capitoli sta in `comune/`. Le
cartelle, nell'ordine del libro:

- `setup/` — Setup dell'ambiente di lavoro;
- `osint/` — Autovalutazione della privacy con OSINT;
- `comune/` — script e materiali di più capitoli.

## setup/ — Setup dell'ambiente di lavoro

`diagnosi` controlla se il tuo computer è pronto per la macchina virtuale Kali del libro:
processore a 64 bit, virtualizzazione hardware, RAM, spazio su disco e i programmi che ci
serviranno. Non modifica niente e non chiede privilegi di amministratore.

Su **Windows**, da PowerShell nella cartella dello script:

```
powershell -ExecutionPolicy Bypass -File diagnosi.ps1
```

Su **GNU/Linux** e **macOS**, da un terminale nella cartella dello script:

```
bash diagnosi.sh
```

Ogni controllo dà `[  OK  ]`, `[ !!!! ]` (si può fare, ma leggi l'avviso) o `[  NO  ]`
(da risolvere prima di cominciare), con il consiglio per sistemarlo.

`verifica-kali.sh` (GNU/Linux e macOS) verifica l'immagine di Kali che hai scaricato. Lancialo
nella cartella dove ci sono la ISO, `SHA256SUMS` e `SHA256SUMS.gpg`:

```
bash verifica-kali.sh kali-linux-AAAA.N-installer-amd64.iso
```

Non contiene impronte scritte a mano. Ogni volta scarica la chiave di Kali e controlla che la
sua impronta sia la stessa su tre fonti indipendenti: il server di Kali, la
[documentazione ufficiale](https://www.kali.org/docs/introduction/download-official-kali-linux-images/)
e il keyserver keys.openpgp.org. Dopo verifica la firma di `SHA256SUMS` e l'impronta della tua
ISO. Usa un portachiavi temporaneo, e il tuo non lo tocca.

## osint/ — Autovalutazione della privacy con OSINT

`pwnedpasswords.sh` (GNU/Linux e macOS) controlla se una password compare nei leak, con il
servizio Pwned Passwords. Lancialo senza argomenti e scrivi le password una alla volta, senza che
compaiano a schermo; una riga vuota per finire:

```
bash pwnedpasswords.sh
```

La password non esce dal tuo computer. Lo script ne calcola l'impronta SHA-1, al servizio manda
solo i primi cinque caratteri e il confronto lo fa in locale. Non la prende come argomento, così
non finisce nella cronologia della shell, e non la stampa mai.

## Licenza

GPL-3.0
