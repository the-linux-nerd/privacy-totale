# Privacy totale

Il codice del libro «Privacy totale» di The Linux Nerd: script ed esempi, capitolo per capitolo.

## setup/ — Setup dell'ambiente di lavoro

`diagnosi` controlla se il tuo computer è pronto per la macchina virtuale Kali del libro:
processore a 64 bit, virtualizzazione hardware, RAM, spazio su disco e i programmi che ci
serviranno. Non modifica niente e non chiede privilegi di amministratore.

Su **GNU/Linux** e **macOS**, da un terminale nella cartella dello script:

```
bash diagnosi.sh
```

Su **Windows**, da PowerShell nella cartella dello script:

```
powershell -ExecutionPolicy Bypass -File diagnosi.ps1
```

Ogni controllo dà `[  OK  ]`, `[ !!!! ]` ( si può fare, ma leggi l'avviso ) o `[  NO  ]`
( da risolvere prima di cominciare ), con il consiglio per sistemarlo.

## Licenza

GPL-3.0
