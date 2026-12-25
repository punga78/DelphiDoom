# Proposte per le decisioni ferme: #272 (fetta 6) e #257

Scritto il 2026-12-25. Nessuna modifica al codice; numeri presi dal sorgente del ramo, niente compilato o eseguito.

## #272 fetta 6: le azioni per nome e l'ordine `Info_Init` / `DEH_Init`

### Il problema

Ogni stato di un mostro o di un'arma ha un'azione (una procedura). Oggi `Info_Init` la assegna con una riga di codice
per stato (circa 2.687 righe nei quattro `info.pas`). La fetta 6 vuole scrivere nei dati il **nome** dell'azione e
cercarlo nel registro delle azioni. Ma il registro viene riempito da `DEH_Init`, che parte **dopo** `Info_Init`
(Doom: `d_main.pas` 2673 e 2771): al momento del bisogno è vuoto.

Due fatti verificati:

- in ognuno dei quattro `deh_main.pas` le registrazioni sono un blocco contiguo dentro `DEH_Init` (Doom: righe
  325-747) fatto solo di `DEH_AddNullAction` e `DEH_AddAction`: si può estrarre;
- il registro è creato da `ComposeEngine`, quindi esiste già quando parte `Info_Init`.

`Info_Init` è chiamata anche da `g_game`/`g_demo`, dai comandi che spengono e riaccendono i thinker e da
`dd_compiler` (`ddc_*`): la soluzione deve valere per tutti.

### Opzioni

| | Cosa si fa | Costo | Rischio |
|---|---|---|---|
| **A** | Il blocco esce da `DEH_Init` in `DEH_RegisterActions`, che registra una volta sola. La chiamano `Info_Init` (prima di risolvere i nomi) e `DEH_Init` | medio-piccolo: 4 `deh_main`, 4 `info`, generatore e dati | basso: l'ordine delle registrazioni (i numeri d'azione delle patch) non cambia; i chiamanti di `Info_Init` non si toccano |
| **B** | `Info_Init` lascia le azioni vuote; una seconda procedura le risolve dopo `DEH_Init` | simile, più i chiamanti | medio-alto: c'è una finestra con azioni nulle, e un chiamante dimenticato (es. `ddc`, riaccensione dei thinker) non dà errori, i mostri semplicemente non agiscono |
| **C** | Non si fa la fetta 6: restano le righe scritte a mano | zero | nessuno; resta il debito e le azioni non stanno nei dati |

In A e B il file dei dati `IdTech1\<Gioco>\<Gioco>.ddtables` va prima completato con i nomi delle azioni (oggi non li
contiene), presi da un eseguibile di **prima** della modifica. Un nome sconosciuto deve dare `I_Error`, mai un'azione
vuota.

### Come si verifica (A e B)

- `Confronta-Tabelle.ps1` contro i riferimenti `Tests\Data\InfoTables`, **non rigenerati**: contengono i nomi delle
  azioni assegnate dal codice di oggi. Quattro giochi, Win32 e Win64.
- Golden 88/88 (più Radix e Speed 10/10), build `clean` di giochi, GL e `ddc_*`.
- Una prova con `-nothinkers` e spegnimento/riaccensione dei thinker; una patch `-deh` con azioni per numero e per nome.

### Raccomandazione

**A.** Toglie il problema alla radice (il registro si riempie quando serve) senza dipendere dall'ordine di avvio.
`RX_RegisterActions` di Radix resta dopo `DEH_Init`, come oggi: le tabelle di Doom non usano le sue azioni.

## #257: quali librerie di `Framework\` dividere in sottocartelle

### Il problema

Alcune librerie hanno decine di file in una sola cartella e non si trovano le cose. È solo ordine sul disco: i nomi
delle unit non cambiano. Fatto finora: le 5 famiglie, `Models` (10 sottocartelle) e `ScriptHost` (17).

Restano piatte (file `.pas`; `.dpr`/`.dproj` che citano la cartella):

| Libreria | Unit | Progetti | Divisione suggerita dai nomi |
|---|---:|---|---|
| `MathCore` | 90 | 39 / 57 | `Float\Curve` (21), `Float\MatX` (11), `Patch` (9), `Float\Ode` (6), `Float\Lcp` (5) |
| `Wad` | 63 | 25 / 24 | `Fs` (23), `Dll` (13), `Source` (7), `Pak` (6) |
| `Console` | 59 | 16 / 14 | `Q3` (19), `CmdSystem` (8), `CVar` (7) |
| `Audio` (radice) | 56 | non contati con precisione | `Q3` (17), `D3` (5) |
| `Scanner` | 56 | 34 / 36 | `Q3` (14), `IdParser` (5) |
| `Sound`, `Imaging`, `Texture`, `Cinematic`, `Jpeg` | 36-49 | - | argomento unico o quasi |

### Opzioni

| | Cosa si fa | Costo | Rischio |
|---|---|---|---|
| **A** | Si chiude la issue così | zero | nessuno; le cinque del titolo restano piatte |
| **B** | Le cinque del titolo (`Wad`, `Console`, `Scanner`, `Audio`, `MathCore`), sottocartelle secondo il prefisso del nome; il resto rimane nella radice della libreria | medio: 5 commit di soli `git mv` e percorsi | basso: un percorso sbagliato ferma la build; conflitti se un altro lavoro è aperto sulla stessa libreria; script e documenti con percorsi vecchi non li vede il compilatore |
| **C** | Tutte le librerie con più di 35 unit | circa il doppio di B | come B, per poco guadagno sulle librerie a tema unico |

### Come si verifica (B e C)

Una libreria per commit: `git diff -M --stat` con i `.pas` solo rinominati; build `all Release clean` Win32 e Win64 con
eseguibili e DLL della stessa dimensione (salvo `DD_IDE`, che contiene i percorsi); suite della libreria con gli stessi
numeri; `Tools\build.bat strati` a 0 violazioni nuove; ricerca dei percorsi vecchi in script e documenti.

### Raccomandazione

**B**, nell'ordine `Wad`, `Console`, `Scanner`, `Audio`, `MathCore` (ultima perché citata dal maggior numero di
progetti, anche sotto `{$IFNDEF CPUX86}`). Poi si chiude la issue: `Sound`, `Jpeg` e le altre a tema unico restano
piatte.
