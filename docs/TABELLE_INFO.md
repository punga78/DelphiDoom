# Tabelle `info`, `info_h`, `sounddata`: una sola forma di dati per gioco (issue #272, voce A27)

Progetto del passo 1 della #272 (residuo della #266, voce A27 di `docs\INVENTARIO_NON_MIGRATO.md`).
Scopo: decidere **se e come** le tabelle dei quattro giochi diventano una sola forma di dati per gioco,
senza cambiare il comportamento del motore. Questo documento non sposta nulla: misura, confronta le
opzioni, propone le fette e descrive la prima fetta senza rischio (fatta in questo passo, sezione 5).

Misure del 2026-12-15 su `master` (`de379a41d`): righe con `wc -l`, record contati sui campi dei
costruttori di record (`sprite:` per uno stato, `name:` per una cosa), segmenti letti dai `.map` di
`bin\Win32\Release\<Gioco>` (build di `master` delle 03:41-05:20 dello stesso giorno, non di `HEAD`
di questo ramo: le tabelle non sono cambiate nel frattempo).

## 1. Inventario misurato

### 1.1 Righe e byte per file

| Gioco | `info.pas` | `info_h.pas` | `sounddata.pas` | Totale | Byte di sorgente |
|---|---:|---:|---:|---:|---:|
| Doom | 25.316 | 637 | 873 | 26.826 | 1.676.580 |
| Heretic | 28.113 | 1.602 | 2.597 | 32.312 | 1.873.547 |
| Hexen | 67.629 | 3.748 | 2.910 | 74.287 | 4.556.420 |
| Strife | 45.528 | 2.417 | 3.581 | 51.526 | 3.499.557 |
| **Totale** | 166.586 | 8.404 | 9.961 | **184.951** | 11.606.104 |

(L'inventario dice 184.892: 59 righe in meno, 10-12 per gioco; la causa non è stata cercata, l'ordine
di grandezza non cambia.)

### 1.2 Cosa c'è dentro `info.pas` (sezione `implementation`, costanti tipizzate)

| Gioco | `DO_states` (record / righe) | `DO_mobjinfo` (record / righe) | `DO_sprnames` (nomi) | Azioni assegnate nel codice | Righe di codice |
|---|---:|---:|---:|---:|---:|
| Doom | 1.077 / 12.919 | 145 / 11.603 | 246 | 524 | 650 |
| Heretic | 1.206 / 14.476 | 161 / 13.037 | 130 | 400 | 477 |
| Hexen | 2.846 / 34.156 | 398 / 32.238 | 302 | 1.033 | 1.096 |
| Strife | 1.567 / 15.674 | 357 / 28.896 | 271 | 730 | 809 |

- Un record di stato occupa **12 righe** (un campo per riga con commento), una cosa **circa 80**: il 97-98%
  delle righe di `info.pas` è formattazione di dati. Una riga per record darebbe circa 7.800 righe per
  i quattro giochi (7.757 record) invece di 166.586.
- **Le azioni non sono nei dati**: ogni stato ha `action: (acp1: nil)` e `Info_Init` assegna i
  puntatori con una riga di codice per stato (`states[Ord(S_PUNCH)].action.acp1 := @...A_WeaponReady`):
  2.687 righe nei quattro giochi. In un formato di dati l'azione va scritta **per nome** e risolta dal
  registro `IdTech1\Actions` (`IActionRegistry.IndexOfName`), che il motore usa già per DEHACKED.
- `DO_sprnames` sono `string[4]`; all'avvio diventano interi (`sprnames: PIntegerArray`).
- Nessun `{$IFDEF}` in `info.pas` né nei dati di `sounddata.pas`.

### 1.3 Cosa c'è dentro `info_h.pas`

Gli enum `spritenum_t`, `statenum_t` (1.077 / 1.206 / 2.846 / 1.567 valori), `mobjtype_t` (145 / 161 /
398 / 357), i record `state_t` e `mobjinfo_t`, le costanti `EXTRANUMSTATES` (4000), `EXTRAMOBJINFO`,
`BASEEXTRAMOBJINFO` e le variabili `MT_SPLASH...` risolte per nome dopo ACTORDEF.

**Gli enum non sono dati**: sono costanti del compilatore usate dal codice e dai formati.

- Circa 3.100 riferimenti `S_*`, `MT_*`, `SPR_*`, `sfx_*`, `mus_*` nei file delle cartelle dei giochi
  fuori dalle tre tabelle (Doom 488, Heretic 712, Hexen 1.001, Strife 918; conteggio con
  un'espressione regolare, approssimato), più quelli di `IdTech1\Base`.
- I **nomi** si leggono a runtime con `GetEnumName`: `sc_states.pas:165` (i nomi degli stati per
  ACTORDEF e gli script), `DelphiDoom.Engine.TableExport.Names` (stati, sprite, suoni, cose),
  `DelphiDoom.Engine.Script.Constants.Mobj` (le costanti `MT_*` di PascalScript). L'RTTI di questi enum
  sta nel segmento `CODE` di `info_h` (18.364 byte in Doom, 52.268 in Hexen).
- Gli **ordinali** sono un formato: un salvataggio scrive l'indice dello stato (`p_saveg.pas`,
  `@states[NativeInt(LMobj.state)]`), una patch DEHACKED nomina `Frame N` e `Thing N`, i golden di
  `-statehash` hanno gli indici. L'ordine degli stati e delle cose non può cambiare.

Quindi "una sola forma" vuol dire **una sorgente da cui si generano anche gli enum Pascal**, che
restano nel compilatore.

### 1.4 Record: differenze fra i giochi

| Record | Doom | Heretic | Hexen | Strife |
|---|---|---|---|---|
| `state_t` | uguale nei quattro giochi | = | = | = |
| `mobjinfo_t` | base (79 righe) | + `flags2` | + `flags2` | + `name2`; `flags`, `flags_ex`, `flags2_ex` sono `LongWord` |
| `sfxinfo_t` | `name`, `singularity`, `priority`, `link`, `pitch`, `volume`, ... | = Doom | `tagname`, `numchannels`, `changePitch`; niente `singularity`, `link`, `pitch`, `volume` | = Doom |
| `musicinfo_t` | `name`, `mapname`, `alias`, ... | senza `alias` | senza `alias` | = Doom |

**`state_t` non è un'immagine di memoria stabile**: ha campi sotto `{$IFDEF OPTIMIZE_FOR_SIZE}`
(`sprite`, `tics`, `tics2` da `smallint`), `{$IFDEF OPENGL}` (`models`), `{$IFNDEF OPENGL}`
(`voxelradius`), più puntatori e oggetti (`action`, `params`, `owners`, `dlights`, `voxels`) che
cambiano dimensione tra Win32 e Win64. `sfxinfo_t` e `musicinfo_t` hanno `string` e puntatori.
`mobjinfo_t` ha `string[64]`. **Nessun formato può essere una copia di byte del record**: va letto e
scritto campo per campo.

### 1.5 `sounddata.pas`

| Gioco | `S_music` (nomi / posti vuoti) | `S_sfx` (nomi / posti vuoti) | `link:` non nil | `.data` (byte) |
|---|---:|---:|---:|---:|
| Doom | 76 / 1.024 | 120 / 1.536 | 1 | 97.076 |
| Heretic | 51 / 1.024 | 142 / 1.024 | 8 | 72.472 |
| Hexen | 104 / 1.024 | 244 / 1.024 | 0 | 77.864 |
| Strife | 34 / 1.024 | 139 / 2.048 | 0 | 117.140 |

- Il 70-86% delle righe di `sounddata.pas` di Heretic, Hexen e Strife sono i posti vuoti scritti uno
  per riga (`(name: '')`), Doom ne scrive otto per riga.
- `S_sfx` e `S_music` sono **costanti tipizzate scrivibili** (`{$J+}` in `Doom32.inc`) usate
  direttamente come globali: `@S_sfx[i]` in `s_sound.pas` (righe 1137, 1306, 2054, 2115),
  `DelphiDoom.Engine.Audio.SfxSampleSource`, `DelphiDoom.Engine.Audio.SfxTable` dei giochi; il calcolo
  dell'indice dal puntatore (`s_sound.pas:2054`) vuole un array statico contiguo. I `link:` sono
  indirizzi (`@S_sfx[Ord(sfx_pistol)]`): in un formato di dati diventano indici.
- I posti vuoti si riempiono a runtime (SNDINFO, voci di Strife, `S_GetSoundNumForName`).

### 1.6 Segmenti nell'eseguibile (Win32 Release, dai `.map`)

| Gioco | `info` `.data` | `info` `.text` | `info_h` `.text` (RTTI degli enum) | `sounddata` `.data` | Exe |
|---|---:|---:|---:|---:|---:|
| Doom | 171.364 | 8.416 | 18.364 | 97.076 | 10.755.072 |
| Heretic | 191.172 | 5.580 | 21.564 | 72.472 | 10.602.496 |
| Hexen | 459.440 | 13.604 | 52.268 | 77.864 | 11.100.160 |
| Strife | 327.480 | 9.780 | 25.156 | 117.140 | 10.883.584 |

I dati delle tabelle (`.data` di `info` e `sounddata`) sono il 2,5-4,8% dell'eseguibile (in Hexen 5,6% sommando `.data` e `.text` di `info` e di
`sounddata`, 18.412 byte di `.text`, e la RTTI di `info_h`) (`GLDoom32`: stessi numeri di `Doom32`). Spostarle in un
file non rende l'eseguibile sensibilmente più piccolo.

### 1.7 Come le tabelle arrivano al percorso caldo

`Info_Init` (Doom `info.pas:24676`) **copia** le costanti in memoria dinamica:

- `states := malloc(...)` + `memcpy(states, @DO_states, ...)`, poi `realloc` fino a `EXTRANUMSTATES`
  (4000) stati con i posti nuovi azzerati (salvo `-NODEHEXTRA`);
- `mobjinfo := malloc(...)` + `memcpy(mobjinfo, @DO_mobjinfo, ...)`, `normalspeed := speed` dove è 0,
  poi le cose `MT_BASEEXTRAnn` e `MT_EXTRAnn` per DEHACKED;
- `sprnames := malloc(...)` dai `string[4]`;
- `pDO_mobjinfo := @DO_mobjinfo`: la tabella **incorporata**, letta da `TableExport` (le costanti
  `ThingConstants` del sorgente Pascal) e da chi vuole il valore prima delle patch.

`states[]` e `mobjinfo[]` (tipi `PstatesArray_t`, `PmobjinfoArray_t`) sono **già** puntatori a un
array contiguo in heap: i thinker (`P_SetMobjState`, `A_*`), il renderer degli sprite, la fisica li
leggono per tic e per oggetto attraverso il puntatore. **Il costo nel percorso caldo non dipende da
dove vengono i valori**: qualunque forma che riempia lo stesso buffer contiguo, prima di DEHACKED,
lascia invariato ogni accesso per tic. Cambia solo la sorgente della copia all'avvio.

`S_sfx`/`S_music` invece sono letti come array statici: si possono riempire da un file, ma devono
restare array globali di dimensione fissa (non un puntatore), per non cambiare il codice generato di
`s_sound` e il calcolo di `s_sound.pas:2054`.

### 1.8 Chi cambia le tabelle a runtime

Tutti scrivono nella copia in heap o nei globali, **dopo** `Info_Init`:

- **DEHACKED/BEX** (`DelphiDoom.Engine.Dehacked.Applier` dei quattro giochi): campi di `mobjinfo[]`,
  `states[]`, `S_sfx[]`; le patch nominano gli **indici**.
- **ACTORDEF/DECORATE** (`sc_actordef`, `Info_GetNewState`, `Info_GetNewMobjInfo`): aggiungono stati
  e cose in coda con `realloc`, scrivono `params`, `owners`, `flags_ex`.
- **SNDINFO** (`DelphiDoom.Engine.ActorDef.SoundInfoListener`), `sounds.pas`, `s_sound.pas`: `S_sfx[]`.
- **PascalScript** (scrittura delle proprietà delle cose) e i comandi di console di `info_export`.
- `Info_SaveActions`/`Info_RestoreActions`: `Info_Init(false)` toglie le azioni quando i thinker sono
  spenti (opzione `-nothinkers`, Doom `d_main.pas:2692`, e il comando di console di `d_main.pas:1872`),
  `Info_Init(true)` le rimette (`d_main.pas:2687`, `g_game.pas:2959` e `3221`).

Nessuna di queste cambia se la copia iniziale viene da un'altra sorgente, purché arrivi **prima** e
con gli stessi valori.

### 1.9 Chi legge le tabelle fuori dal motore

- `IdTech1\TableExport`: scrive le tabelle correnti come DEH, ACTORDEF, WEAPONDEF, CSV e Pascal
  attraverso `IExportThingSource`/`IExportStateSource` (modello neutro `TExportThing`/`TExportState`);
  nel motore le implementano `DelphiDoom.Engine.TableExport.Things/States`.
- `IdTech1\Dehacked` e `IdTech1\ActorDef`: parser con modello neutro, non leggono le tabelle; il motore
  applica.
- `IdTech1\Info`: le ricerche (`IInfoMobjSource`, `IInfoStateSource`, `IInfoSpriteSource`).
- DD_IDE e `ddc_<gioco>.dll`: chiedono i CSV e le dichiarazioni al motore compilato nella DLL.

**Copertura del modello neutro di TableExport** (confronto campo per campo con i record):

| Campo dei record | In `TExportThing`/`TExportState` |
|---|---|
| tutti i numeri di `mobjinfo_t` tranne `mbf21bits`; `name`, `name2`, `obituary`, `hitobituary`, `translationname` | sì |
| `mobjinfo_t.mbf21bits` (13 cose di Doom non zero) | **no**: va aggiunto (`tfMbf21Bits`) prima di caricare le cose dal formato |
| `state_t`: `sprite`, `frame`, `tics`, `tics2`, `nextstate`, `misc1`, `misc2`, `flags_ex`, `mbf21bits`, azione per nome, parametri | sì |
| `state_t`: `args[]`, `argsdefined`, `params`, `owners`, `dlights`, `models`, `voxels`, `voxelradius` | no, ma sono zero/nil nelle tabelle incorporate (li riempiono ACTORDEF e i caricamenti) |
| `sfxinfo_t`, `musicinfo_t` | solo i nomi (`IExportSettingsSource`): serve un modello proprio |

## 2. Opzioni

Criteri: dimensione dell'exe, tempo di avvio, tempo di compilazione, costo nel percorso caldo,
compatibilità con DEHACKED/ACTORDEF/SNDINFO/script, Win32/Win64, strumenti.
**Il costo nel percorso caldo è zero per tutte le opzioni A-D** (sezione 1.7) se la forma riempie
gli stessi `states^`/`mobjinfo^` contigui; per `S_sfx`/`S_music` se restano array globali statici.

| | A. Oggi | B. Record costanti generati da una sorgente | C. Risorsa binaria generata, letta all'avvio | D. File di testo letto all'avvio |
|---|---|---|---|---|
| Sorgente di verità | `info*.pas` scritti a mano | un file di dati per gioco (formato neutro) | lo stesso file di dati | lo stesso file di dati |
| Cosa compila il motore | 166.586 righe di record | record generati (una riga per record) + enum generati | enum generati + `{$R}` della risorsa | enum generati |
| Exe | invariato | invariato (stessi `.data`) | -0,2..-0,5 MB di `.data`, +la risorsa: circa pari | -0,2..-0,5 MB (file a parte) |
| Avvio | `memcpy` | `memcpy` | lettura campo per campo (decine di migliaia di valori: stimato sotto 10 ms, **non misurato**) | come C più il parsing del testo (**non misurato**) |
| Compilazione | `info.pas` di Hexen 4,4 MB di sorgente (**non misurata**) | molto meno testo (una riga per record) | minima | minima |
| Win32/Win64, GL/software | ok (il compilatore dispone i campi) | ok | ok solo se letta campo per campo (sezione 1.4) | ok |
| Un file in meno da distribuire | sì | sì | sì (nella risorsa) | **no**: un file per gioco accanto all'exe; se manca il gioco non parte |
| Rischio | - | basso: il compilatore valuta ancora i valori | medio: nuovo lettore nel percorso di avvio | medio-alto: nuovo lettore + file esterno modificabile |
| Modificabile senza ricompilare | no | no | no | sì (ma DEHACKED/ACTORDEF esistono già per questo) |

Note:

- **B** è il cambio di minor rischio: la sorgente diventa un file di dati e un generatore scrive i
  record Pascal (una riga ciascuno, ordine e nomi invariati) e gli enum. Il compilatore resta l'unico
  a valutare le espressioni (`16 * FRACUNIT`, `MF_SOLID or ...`): la parità si dimostra confrontando
  le tabelle compilate prima e dopo, campo per campo.
- **C** toglie i record dal compilatore ma aggiunge un lettore all'avvio e la dipendenza dal formato.
  Il guadagno sull'exe è piccolo (sezione 1.6). Ha senso solo se si vuole un'unica tabella per i
  quattro giochi in un solo eseguibile (non è un obiettivo oggi).
- **D** porta il dato fuori dall'exe: utile per i mod, ma DEHACKED, ACTORDEF e SNDINFO fanno già
  questo lavoro e i golden dipendono dai valori incorporati.
- Le **azioni** in tutte le opzioni B-D diventano dati per nome; il generatore (B) può ancora scrivere
  le righe `states[...].action.acp1 := @...` o, meglio, il motore le risolve dal registro delle azioni
  (`IActionRegistry`) a partire dal nome: un ciclo all'avvio invece di 2.687 righe.
- Gli **enum** restano codice Pascal in tutte le opzioni (sezione 1.3): il generatore li scrive dallo
  stesso file di dati (nomi degli stati, delle cose, degli sprite, dei suoni, delle musiche).

**Raccomandazione: B, con il formato neutro della sezione 5 come sorgente.** Si ottiene la "sola forma
per gioco" (un file di dati da cui vengono record, enum e azioni), si toglie il 95% delle righe, non si
tocca il percorso caldo né il modo di avviare, e la parità è verificabile dal compilatore. C e D si
possono fare dopo, sopra lo stesso formato, se una misura dell'avvio lo giustifica.

## 3. Piano a fette

| Fetta | Contenuto | Parità richiesta | Rischi |
|---|---|---|---|
| **1 (fatta, sezione 5)** | Formato neutro `DDTABLES` per sprite, stati e cose sopra il modello di `TableExport`: scrittore, lettore, confronto campo per campo; test su tabelle finte. Il motore non lo usa | test di andata e ritorno (tutte le righe, tutti i campi) | nessuno: codice non collegato |
| **2** | Comando nel motore (come l'harness `-exportdump` della #86) che scrive le tabelle **incorporate** (`pDO_mobjinfo`, `states` prima di DEHACKED) di ogni gioco con `TExportDataWriter`; i quattro file `IdTech1\<Gioco>\<Gioco>.ddtables` (nella cartella del gioco: sono la sorgente da cui la fetta 4 genera il codice) e una copia delle impronte in `Tests\Data\InfoTables\` come golden; il comando rilegge il file e lo confronta con le tabelle in memoria con `TExportDataComparer`. Prima: `tfMbf21Bits` nel modello | uguaglianza campo per campo con le tabelle compilate di oggi, nei quattro giochi software e GL; **zero stati con `HasAction` e `ActionName` vuoto** (un gestore assente dal registro avrebbe nome vuoto e due azioni diverse sembrerebbero uguali) e, per ogni stato, il giro nome -> gestore (`IActionRegistry`) -> nome identico | tocca `IdTech1\Base` (oggi occupato dalla #252); serve eseguire i giochi |
| **3** | Suoni e musiche: modello `TExportSound`/`TExportMusic` (nomi, priorità, link per indice, alias, tagname, canali), sezioni `SOUNDS` e `MUSIC` nel formato | come la 2, per `S_sfx`/`S_music` | `link` da indirizzo a indice |
| **4** | Generatore (`Tools\GeneraTabelle` o programma Pascal sopra il lettore) che scrive da `<Gioco>.ddtables` i record Pascal (una riga per record) e gli enum, in un'unit **nuova** per gioco (`DelphiDoom.<Gioco>.InfoData`), non ancora usata dalle tabelle; parità con il comando della fetta 2, che scrive anche le costanti generate (compilate nel gioco accanto a quelle di oggi) e le confronta con `TExportDataComparer` (un test DUnitX non può compilarle: `info_h` trascina il motore, sezione 4) | uguaglianza delle costanti generate con quelle di `info.pas`, nei quattro giochi | gli enum generati devono avere gli stessi nomi e lo stesso ordine (anche `DO_NUM*`); dimensione di `.data` uguale |
| **5 (fatta, sezione 9)** | `info.pas` usa le costanti generate (cancella i record scritti a mano) | golden 88/88 (`-statehash`, fotogrammi 8 e 32 bit), salvataggi di prova caricati, `Prova-Costo.ps1`: dimensione e byte delle routine calde invariati | il `memcpy` resta uguale; rischio solo di valori diversi, coperto dalla 4 |
| **6 (fatta, sezione 11)** | Le azioni per nome dal file di dati, risolte con `IActionRegistry` all'avvio al posto delle righe di `Info_Init` | golden 88/88; `Info_SaveActions`/`RestoreActions` invariati (i `ddc`); stessi puntatori in ogni stato (test nel comando della fetta 2) | un nome che il registro non conosce: `I_Error` all'avvio, mai un'azione nil silenziosa |
| **7 (fatta, sezione 10: `S_sfx`/`S_music` dalle tabelle generate; gli enum confrontati valore per valore, non generati)** | `info_h` e `sounddata` generati (enum e `S_sfx`/`S_music` come array statici) | golden 88/88, misura a coppie entro il 5% (`Tools\Misura-Coppie.ps1`), Win32 e Win64 | RTTI degli enum (`GetEnumName`) deve restare uguale; `{$J+}` |
| **8 (facoltativa)** | Opzione C (risorsa) se la misura dell'avvio e dell'exe lo giustifica | come la 5 + misura dell'avvio | lettore nel percorso di avvio |

Regole per ogni fetta che tocca il motore: build `clean` (`Tools\build.bat ... clean`), golden 88/88
con `Tools\Verifica\185\Confronta-Golden.ps1`, nessun cambio di dimensione o byte delle routine calde
(`Tools\Verifica\185\Prova-Costo.ps1`), DEHACKED di `Tests\Data\Dehacked` applicato con lo stesso
risultato (dump di TableExport uguali ai golden `Tests\Data\TableExport\<Gioco>.golden.txt`).

## 4. Cosa non è stato misurato

- Tempo di compilazione di `info.pas` (non si sono compilati i giochi in questo passo, per disco e per
  la #252 in corso su `IdTech1\Base`).
- Tempo di avvio delle opzioni C e D (nessun lettore collegato al motore).
- Le tabelle compilate: i valori di `DO_states`/`DO_mobjinfo` stanno nella sezione `implementation`
  di `info.pas` e `info_h` trascina tutto il motore (`r_renderstyle` -> `deh_main` -> `g_game`...),
  quindi un test DUnitX non può leggerli senza il motore. Un analizzatore del testo di `info.pas` non
  sarebbe una prova (confronterebbe sé stesso: le espressioni le valuta il compilatore). Il confronto
  con le tabelle compilate è la fetta 2.

## 5. Fetta 1: formato `DDTABLES` (fatta)

Classi in `IdTech1\TableExport` (stessa libreria del modello neutro, nessun `{$IFDEF}`, nessun `uses`
verso il motore, `{$I DelphiDoom.TableExport.inc}`). Non hanno ancora un'interfaccia né un metodo di
`TTableExportFactory`: nessuno nel motore le usa; li aggiunge la fetta 2, quando il comando del motore
le riceve come dipendenza.

- `DelphiDoom.TableExport.DataFormat` - `TExportDataFormat`: nomi delle colonne, intestazione e codifica
  dei testi (tab, a capo, barra rovescia).
- `DelphiDoom.TableExport.DataTables` - `TExportDataTables`: le tabelle lette, implementa
  `IExportThingSource` e `IExportStateSource` (quindi DEH, ACTORDEF, CSV e Pascal si possono scrivere
  anche da un file).
- `DelphiDoom.TableExport.DataWriter` - `TExportDataWriter`: scrive sprite, stati (con nome, azione per
  nome, parametri) e cose da due sorgenti.
- `DelphiDoom.TableExport.DataReader` - `TExportDataReader`: rilegge il testo; colonne per nome
  (l'ordine può cambiare, una colonna sconosciuta o un numero non valido è un errore con il numero di
  riga, `ETableExportException`).
- `DelphiDoom.TableExport.DataComparer` - `TExportDataComparer`: la prima differenza fra due coppie di
  sorgenti (conteggi, sprite, nomi degli stati, ogni numero, azione, parametri, testi), descritta con
  tabella, indice e campo. È il confronto che userà la fetta 2.

Formato (testo UTF-8, una riga per record, campi separati da tabulazione):

```
DDTABLES	1
SPRITES	<n>
<nome>
STATES	<n>	<stati con nome>
COLUMNS	Name	Sprite	Frame	Tics	...	HasAction	Action	HasParams	Params
<una riga per stato>
THINGS	<n>
COLUMNS	Name	Name2	Obituary	...	InheritsFrom	DoomedNum	...
<una riga per cosa>
END
```

Test in `Tests\DelphiDoom.Tests.TableExport` (unit `DelphiDoom.Tests.TableExport.DataFormat`,
`.DataTables`, `.DataWriter`, `.DataReader`, `.DataComparer`, 46 test nuovi, 143 nel progetto): andata e ritorno su tabelle
finte e su 100 tabelle a caso (seme fisso, numeri su tutto l'intervallo di `Integer`, testi con tab, a
capo, barra rovescia e caratteri non ASCII), colonne in un altro ordine o mancanti, errori di lettura
con il numero di riga, ogni tipo di differenza del confronto. Compilati a Win32 e Win64, **non
eseguiti** in questo passo (li esegue l'utente dopo il merge).

Limiti noti della fetta 1: le cose non hanno `mbf21bits` (sezione 1.9), suoni e musiche non ci sono
(fetta 3), i proprietari degli stati non si scrivono (il motore li ricava).

## 6. Fetta 2: comando del motore (fatta nel codice, da eseguire)

Due opzioni della riga di comando, **inerti se non passate**, nello stile di `-statehash`:

- `-exporttables <file>` scrive le tabelle del gioco (sprite, stati, cose) nel formato `DDTABLES` (UTF-8 senza
  BOM) e fa terminare il programma con codice 0; la riga di conferma dice i conteggi e quanti stati hanno un'azione
  senza nome (`HasAction` con `ActionName` vuoto: un gestore che il registro non conosce).
- `-checktables <file>` legge un file `DDTABLES` e lo confronta campo per campo con le tabelle in memoria
  (`TExportDataComparer`); alla prima differenza il motore finisce con un errore fatale che la descrive (tabella,
  indice, campo, atteso e trovato); un file mancante o non valido e' una differenza; anche uno stato con azione senza
  nome e' una differenza. Se uguali, codice 0. Si possono dare insieme (prima si scrive, poi si confronta).

Le opzioni si leggono **una sola volta**, in `TInfoExportRoutines.Info_RunDataOptions`, chiamata da `d_main.pas` dei
giochi subito dopo `DEH_Init` e prima di GAMEDEF e di ogni patch DEHACKED/ACTORDEF (**correzione della fetta 3**: la
fetta 2 le faceva girare al primo `Info_Init`, quando il registro delle azioni e' ancora vuoto e la lista dei nomi degli
stati non c'e': la prima esecuzione ha dato un'access violation in `TEngineExportStates.NameCount` e, dopo, nessun nome
di azione). Le tabelle sono quelle incorporate piu' gli stati e le cose base-extra (in Doom anche i suoni
`fre500`-`fre699` di DEHEXTRA). Da usare senza patch (`-nothinkers` non conta piu': toglie le azioni solo dopo il
caricamento delle patch, sezione 11). Il nome del file arriva da `ICommandLine` (maiuscolo: su Windows non cambia nulla).

Codice:

- libreria `IdTech1\TableExport`: `DelphiDoom.TableExport.DataTool.Intf` (`IExportDataFiles` il disco,
  `IExportDataTool`), `DelphiDoom.TableExport.DataTool` (`TExportDataTool`: scrive, legge, confronta; i problemi del
  file sono una differenza, non un'eccezione), `TTableExportFactory.CreateDataTool`;
- motore `IdTech1\Base`: `DelphiDoom.Engine.TableExport.DataFiles` (disco con `TFile`),
  `...DataOptions.Intf` (`IEngineTableDataOptions`) e `...DataOptions` (`TEngineTableDataOptions`: legge le
  opzioni, termina con `I_Destroy(0)` o `I_Error`); `ComposeTableExport` le assembla e le da' a
  `TInfoExportRoutines.Info_ConfigureDataOptions` (nessun nuovo globale tranne il campo della facciata
  `info_export`, come `pascal_writer`). Le 14 `.dpr` dei giochi elencano le unit nuove (le `.dpr` le elencano a mano);
- strumento `Tools\Verifica\272\Confronta-Tabelle.ps1`: per ogni gioco scrive le tabelle con l'eseguibile, le
  confronta byte per byte col riferimento `Tests\Data\InfoTables\<Gioco>.ddtables` e lancia `-checktables` sul
  riferimento; `-Registra` rifa i riferimenti (solo con un eseguibile del codice di partenza). **I riferimenti non
  ci sono ancora**: li registra chi integra, con l'eseguibile di `master` prima di toccare le tabelle.
- test: `DelphiDoom.Tests.TableExport.DataTool` (7 test con un disco finto: scrittura, confronto, differenza, file
  mancante, file non valido, azione senza nome, dipendenza nil). `TEngineTableDataOptions` legge i globali del
  motore (`I_Destroy`, `I_Error`) e non ha test DUnitX, come `TEngineExportSettings`.

**Non fatto (fetta 2 completa)**: (1) `mbf21bits` delle cose nel modello (il confronto non lo vede: 13 cose di Doom
non zero); (2) il giro nome -> gestore (`IActionRegistry`) -> nome per ogni stato: oggi si controlla solo che
l'azione abbia un nome; (3) suoni e musiche (`sounddata`, fetta 3); (4) il confronto con le tabelle incorporate
`pDO_*` quando `mobjinfo`/`states` sono gia' cambiati (qui si leggono le tabelle correnti al primo `Info_Init`);
(5) nessuna esecuzione: il comando non e' stato avviato, i riferimenti non sono registrati.

## 7. Fetta 3: suoni, musiche, `mbf21bits` e giro nome -> gestore -> nome (fatta nel codice)

Formato `DDTABLES` versione 1, esteso con **sezioni facoltative** dopo `THINGS` (un file della fetta 2 si legge
ancora: le tabelle dei suoni sono vuote):

```
SOUNDS	<n>
COLUMNS	Name	TagName	Priority	Singularity	Link	Pitch	Volume	NumChannels	ChangePitch
<una riga per suono>
MUSIC	<n>
COLUMNS	Name	MapName	Alias
<una riga per musica>
END
```

- **Suoni** (`S_sfx`, da 0 a `numsfx - 1`: il suono 0 `none` compreso, i posti vuoti oltre il numero dei nomi no):
  nome del lump, `TagName` (solo Hexen), priorita', singolarita' (0/1), `Link` (**indice** del suono a cui rimanda,
  -1 se nessuno, -2 se il puntatore esce dalla tabella; Hexen non ha link: -1), pitch, volume, canali e
  cambio di pitch (solo Hexen). Un campo che il gioco non ha resta a zero (come per le cose).
- **Musiche** (`S_music`, da 0 a `nummusic - 1`): nome, mappa e alias (solo Doom e Strife).
- **Non fanno parte del formato** i dati riempiti a runtime: `lumpnum` (a quel punto sempre 0: `Info_Init` gira prima
  di `S_Init`), `usefulness`, `data`, `handle`, `randomsoundlist`.
- **`mbf21bits` delle cose**: nuova colonna `Mbf21Bits` (`tfMbf21Bits`, in coda all'enum: nessun altro scrittore
  la usa); `DelphiDoom.Engine.TableExport.Things` la riempie.
- **Giro nome -> gestore -> nome**: `IExportActionCheck.ResolveName(stato, nome)` (motore:
  `DelphiDoom.Engine.TableExport.Actions`) cerca l'azione per nome nel registro (`IActionRegistry.IndexOfName`) e
  da' indietro il nome del gestore trovato **solo se e' lo stesso gestore dello stato**; `CheckTables` e' una
  differenza se per uno stato con azione il nome non torna uguale (oltre al controllo "azione senza nome").
- Classi: `TExportDataWriter` (secondo costruttore con `IExportSoundSource`; senza, nessuna sezione),
  `TExportDataReader.Read` (overload con `out ASounds`), `TExportDataComparer.FindDifference` (overload con i suoni:
  tabella, indice e campo, es. `sound 2, Link: "1" expected, "0" found`), `TExportDataTables` (implementa
  `IExportSoundSource`), `TExportDataTool` (ora con suoni e azioni dal costruttore, `EArgumentNilException` se nil),
  motore `DelphiDoom.Engine.TableExport.Sounds` (usa gli `{$IFDEF}` del gioco solo per i campi che il record
  `sfxinfo_t` ha o non ha, come `Things` e `Settings`) e `...Actions`; le 14 `.dpr` li elencano.
- Formato e bit: il file e' testo (numeri decimali, nessun puntatore, nessun record su disco), uguale a 32 e a 64 bit;
  i nomi delle colonne sono coperti da un test. Test: `DelphiDoom.Tests.TableExport.DataSounds` (18) piu' tre
  nuovi in `DataTool`; progetto TableExport 171 test.
- Comando e script: `-exporttables`/`-checktables` e `Tools\Verifica\272\Confronta-Tabelle.ps1` scrivono e confrontano
  anche le nuove sezioni (lo script rifiuta un riferimento senza `SOUNDS` e `MUSIC`).
- **Riferimenti registrati** in `Tests\Data\InfoTables\<Gioco>.ddtables` (Doom 262.542 byte, Heretic 104.877, Hexen
  257.610, Strife 163.621) con gli eseguibili Win32 Release di questo ramo (la fetta 3 non tocca i dati delle tabelle).
  Per rifarli: `powershell -File Tools\Verifica\272\Confronta-Tabelle.ps1 -Registra -DataRoot <bin con i WAD>
  -Exe 'Doom=...\Doom32.exe;Heretic=...\Heretic32.exe;Hexen=...\Hexen32.exe;Strife=...\Strife32.exe'` (ogni gioco parte
  una volta, scrive ed esce da solo). Prova eseguita: i quattro giochi **UGUALI** (scrittura ripetuta identica al
  riferimento e `-checktables` senza differenze, compreso il giro nome -> gestore -> nome di ogni stato con azione).
- Un `-checktables` che trova una differenza finisce con `I_Error`, che aspetta una finestra: lo script lo chiude col
  timeout (120 s) e lo segnala come DIVERSE; i dettagli sono in `DATA\LOGS\*_stderr.txt` della cartella di lavoro.
- **Win64**: gli eseguibili Win64 Release dei quattro giochi, lanciati con lo stesso script contro i riferimenti scritti
  dai Win32, danno **UGUALI** in tutti e quattro (il file e' identico a 32 e a 64 bit, `Link` compreso).

## 8. Fetta 4: generatore e unit generate (fatta, non ancora usate dalle tabelle)

Perche' questa fetta: e' l'unica non bloccata del piano (le fette 5, 6 e 7 partono tutte da costanti generate di cui sia
provata l'uguaglianza con quelle di `info.pas`); non richiede decisioni dell'utente. I fork Radix e Speed non hanno tabelle
proprie (`Radix32` e `SpeedHaste32` compilano le unit `info`, `info_h` e `sounddata` di `IdTech1\Doom`) e Mars3D e
Rad-X (`IdTech1\GameData`) non hanno `DO_states`, `S_sfx` o `sounddata`: non c'e' niente da convertire per loro.

- **Sorgente dei dati**: `IdTech1\<Gioco>\<Gioco>.ddtables` (Doom 90.741 byte, Heretic 102.708, Hexen 250.851, Strife
  159.731). Non e' il riferimento di `Tests\Data\InfoTables` (quello e' lo stato dopo `Info_Init`, `DEH_Init` e
  DEHEXTRA: 4000 stati, 245 cose, 700 suoni in Doom, `NormalSpeed` riempito): e' scritto dalle tabelle **compilate**
  (`DO_states` fino a `DO_NUMSTATES`, `DO_mobjinfo`, `DO_sprnames`, `S_sfx` fino a `DO_NUMSFX`, `S_music`
  fino a `DO_NUMMUSIC`) con l'opzione `-exportbuiltin file`, cioe' con i conteggi e i valori veri (Doom 1077 stati, 145
  cose, 120 suoni, 77 musiche). I riferimenti di `Tests\Data\InfoTables` non sono cambiati.
- **Generatore**: `IdTech1\TableExport\GeneraInfoData.dpr` (`Tools\build.bat IdTech1\TableExport\GeneraInfoData`;
  `GeneraInfoData <Gioco> <file.ddtables> <unit.pas>`) sopra `TExportDataReader` e la nuova `TExportInfoDataWriter`
  (`IExportInfoDataWriter`, `TTableExportFactory.CreateInfoDataWriter`): una riga per record, valori numerici (i punti
  fissi come `16 * FRACUNIT`), campi a zero omessi (un record costante li riempie con zero; il primo campo c'e' sempre),
  `nextstate` come `statenum_t(n)`, `link` come `@DG_sfx[n]`. La forma dei record che il modello non dice (campi di
  `sfxinfo_t` e `musicinfo_t` di ogni gioco, `usefulness: -1` di Hexen, i campi `LongWord` di Strife) e' dato in
  `TExportInfoDataProfiles` (`InfoDataProfile` i tipi, `InfoDataProfiles` la classe); i campi delle cose e degli stati
  vengono dal profilo del sorgente Pascal (`PascalThingLines`/`PascalStateLines`) piu' `mbf21bits`. Uno stato con
  azione o parametri, un link fuori tabella o uno sprite fuori tabella sono `ETableExportException`.
- **Unit generate**: `IdTech1\<Gioco>\DelphiDoom.<Gioco>.InfoData.pas` (costanti `DG_NUMSPRITES`, `DG_NUMSTATES`,
  `DG_NUMMOBJTYPES`, `DG_NUMSFX`, `DG_NUMMUSIC` e array `DG_sprnames`, `DG_states`, `DG_mobjinfo`, `DG_sfx`,
  `DG_music`; Doom circa 1.800 righe, Hexen circa 3.700, invece delle 26.826 e 74.287 righe delle tabelle scritte a mano).
  Sono compilate nei 14 programmi (giochi, GL, `ddc_*`, `Radix32`, `SpeedHaste32` dalla cartella di Doom) ma **nessuna
  tabella le usa**: le leggono solo le due opzioni nuove.
- **Prova di uguaglianza**: `-exportbuiltin f` e `-exportgenerated g` (`IdTech1\Base\DelphiDoom.Engine.TableExport.DataOptions`,
  `BuiltInTables`; `DelphiDoom.Engine.TableExport.GeneratedTables` e' una copia per gioco, l'unico punto che conosce
  il nome dell'unit generata) scrivono in DDTABLES le tabelle compilate e le costanti generate con le **stesse classi**
  (`TEngineExportStates`, `Things`, `Sounds` hanno un costruttore che prende un puntatore e un conteggio): i due file
  devono essere uguali byte per byte, e uguali alla sorgente dei dati. `Tools\Verifica\272\Confronta-InfoData.ps1`
  (`-Registra` rifa la sorgente dei dati, solo con le tabelle scritte a mano). Esito: **quattro giochi UGUALI**.
  `info.pas` di ogni gioco ha un campo in piu', `pDO_states` (come `pDO_mobjinfo`), impostato in `Info_Init`
  perche' `DO_states` sta nella sezione `implementation`.
- **Cosa il confronto non vede**: i campi che il modello DDTABLES non ha. Verificato leggendo gli inizializzatori: nelle
  tabelle scritte a mano i soli campi fuori modello sono `action` (sempre `nil`, assegnata da `Info_Init`: fetta 6),
  `data`, `handle`, `lumpnum`, `mp3stream`, `randomsoundlist` (zero o `nil`) e `usefulness` (0, e -1 in Hexen,
  gia' nel profilo); `params`, `owners`, `dlights`, `models`, `voxels`, `args` non compaiono negli inizializzatori.
- **Enum**: non generati in questa fetta. I nomi di `mobjtype_t`, `sfx_*` e `mus_*` non stanno nel formato (la colonna
  `Name` delle cose e' il nome da mostrare, `Player`, non `MT_PLAYER`): servirebbe una colonna di nomi di enum scritta
  dal motore (`GetEnumName`) e un cambio del formato; resta alla fetta 7, insieme a `info_h` e `sounddata`. Le unit
  generate usano gli enum di `info_h` solo per i tipi (`statenum_t`, `mobjrenderstyle_t`, `gender_t`).
- **Test**: `DelphiDoom.Tests.TableExport.InfoDataWriter` (18 test: costanti, un record per riga, campi a zero, `FRACUNIT`,
  link, forma di Hexen, alias, flag senza segno di Strife, apici, azione nulla e azione, link e sprite fuori tabella,
  sorgenti nil, copertura di tutti i campi del modello per ogni gioco); progetto TableExport 189 test verdi a 32 e 64 bit.

## 9. Fetta 5: `info.pas` copia le costanti generate (fatta)

- **Cosa cambia**: in `info.pas` dei quattro giochi spariscono `DO_states` e `DO_mobjinfo` (sezione `implementation`) e
  `DO_sprnames` scritti a mano (163.169 righe tolte, 98 aggiunte: Doom 25.307 -> 762, Heretic 28.104 -> 587, Hexen 67.620 ->
  1.205, Strife 45.521 -> 927). `Info_Init` copia `DG_states`, `DG_mobjinfo` e `DG_sprnames` dell'unit generata
  `DelphiDoom.<Gioco>.InfoData` (stessi `memcpy`, stessi conteggi `Ord(DO_NUM*)`); `pDO_states`/`pDO_mobjinfo` e, in
  Strife, `originalstates`/`originalmobjinfo` (le velocita' dei mostri veloci di `g_game`) puntano alle costanti generate.
- **`DO_sprnames` resta come nome**: e' una costante tipizzata `PsprnamesArray_t = @DG_sprnames` nell'interfaccia di
  `info.pas` (che usa l'unit generata nell'interfaccia), cosi' i quattro `DelphiDoom.Engine.Dehacked.Applier` e
  `BuiltInTables` non cambiano (toccarli li avrebbe portati a norma per intero, regola del 2026-12-09: circa 70 nomi
  locali per unit). L'indirizzo lo scrive `System.@InitImports` all'inizializzazione di `info` (20 byte di `.itext` e una
  `info.Finalization` nuove nel `.map`): vale prima di qualsiasi codice del gioco. La vecchia tabella aveva un nome vuoto
  in piu' in fondo (`DO_NUMSPRITES + 1` voci) che nessuno leggeva (i lettori si fermano a `DO_NUMSPRITES - 1`).
- **Guardia**: `{$IF}` + `{$MESSAGE FATAL}` in `info.pas` se `DG_NUMSTATES`, `DG_NUMMOBJTYPES` o `DG_NUMSPRITES` non
  sono i valori degli enum di `info_h` (`Info_Init` copia per quei conteggi: un'unit generata da un altro file di dati
  non deve compilare).
- **Non in questa fetta**: `S_sfx`/`S_music` restano quelli scritti a mano in `sounddata.pas` (fetta 7: devono restare
  array statici di dimensione fissa con i posti vuoti, e i `link` di `DG_sfx` puntano a `DG_sfx`, non a `S_sfx`); le
  righe delle azioni in `Info_Init` restano (fetta 6, che chiede la decisione sull'ordine di `Info_Init` e `DEH_Init`);
  gli enum di `info_h` restano scritti a mano (fetta 7). `{$I Doom32.inc}` spostata dopo `unit info;` (S03: con meno di
  3000 righe `info.pas` non e' piu' un'unit enorme per il controllo di stile).
- **`Confronta-InfoData.ps1` dopo la fetta 5**: `-exportbuiltin` legge ora le costanti generate per stati, cose e sprite,
  quindi il confronto con `-exportgenerated` e' uguale per costruzione su queste tabelle; la prova che conta e'
  "compilate = sorgente dei dati" (`IdTech1\<Gioco>\<Gioco>.ddtables`, scritta dalle tabelle a mano). `-Registra` solo
  con un eseguibile compilato prima della fetta 5 (base `25b7d98f2`), altrimenti il file di dati si riscrive da se'.
- **Verifiche (2026-12-20, Release)**:
  - build Win32 e Win64 dei 10 giochi (software, GL, `Radix32`, `SpeedHaste32`) e dei quattro `ddc_*`: 0 errori;
    avvisi Win32 uguali alla base dove misurati (Heretic 143, Hexen 123, Strife 191);
  - `Confronta-InfoData.ps1` e `Confronta-Tabelle.ps1`: quattro giochi **UGUALI** a Win32 e a Win64 (le costanti
    copiate sono la sorgente dei dati scritta dalle tabelle a mano; `-checktables` contro `Tests\Data\InfoTables`);
  - golden di `Confronta-Golden.ps1` (Win32): Doom 42/42, Heretic 18/18, Hexen 16/16, Strife 12/12 (**88/88**),
    Radix 6/6 e Speed 4/4 (**10/10**); automap `Confronta-Automap.ps1 -RefExe` con gli eseguibili della base: **18/18**
    (stato e fotogrammi uguali al vecchio);
  - `DelphiDoom.Tests.TableExport` 189/189 e `DelphiDoom.Tests.InfoTables` 83/83 a Win32 e Win64;
  - `Prova-Costo.ps1` su `Doom32` (base `25b7d98f2`, build pulita): 31.210 routine, 12.284 uguali, 18.916 con byte
    diversi perche' `.data` si accorcia di 0x29D40 byte e ogni indirizzo assoluto di dato dopo `info` si sposta; 10
    "dimensione diversa": `ApplySprites` +60 (`DO_sprnames` ora e' un puntatore) e `Info_ResolveActordefActors` +16
    (allineamento prima della nuova `info.Finalization`) sono vere e fredde, le altre (`M_SetSystemRandomSeed`,
    `P_LookForMonsters`, `PS_DescribeGlobalClasses`, `BuiltInTables.Sources`, RTTI di due eccezioni, due
    `Finalization`) sono la misura "fino al simbolo seguente" con vicini diversi: i segmenti delle unit `m_rnd`,
    `p_friends`, `psi_globals`, `BuiltInTables` hanno la stessa dimensione. Confronto degli operandi (script di lavoro,
    non nel repository) su 2.437 routine di `r_*`, `p_*`, `m_fixed`, `tables`, `d_think`: ogni byte diverso e' un
    operando che punta allo stesso simbolo, o alla tabella senza nome in fondo a `.data` (dopo l'ultimo simbolo
    pubblico, spostata di 0x29D44 come in `docs\EXE_UNICO.md`); nessuna routine calda cambia dimensione;
  - dimensione degli exe Win32: Doom 11.059.712 -> 10.888.192 (-171.520), Heretic 10.927.104 -> 10.735.616
    (-191.488), Hexen 11.706.368 -> 11.247.104 (-459.264), Strife 11.340.288 -> 11.013.632 (-326.656). Nel `.map` di
    Doom il `.data` di `info` passa da 171.368 a 44 byte; resta il `.data` dell'unit generata (178.280, circa 6,9 KB
    piu' delle tabelle tolte: soprattutto `DG_sfx`/`DG_music`, doppioni di `sounddata` fino alla fetta 7) e il codice
    delle opzioni della fetta 4. Win64: differenza non misurata (nessuna base a 64 bit).
- **Non verificato**: i salvataggi di prova (`Tools\Verifica\40\Prova-Salvataggi.ps1`; il formato non cambia, gli
  stati si salvano per indice), i giochi OpenGL e i `ddc_*`/DD_IDE avviati (solo compilati), i golden a Win64,
  `Radix32` e `SpeedHaste32` oltre ai loro golden.

## 10. Fetta 7: nomi degli enum, guardia di compilazione e `sounddata` dalle tabelle generate (fatta)

Due parti nello stesso passo: (1) la guardia di compilazione della fetta 5 controllava solo i conteggi `DG_NUM*`, quindi un
riordino di `statenum_t`/`spritenum_t`/`mobjtype_t` a conteggio invariato, un cambio dell'enum dei suoni o delle musiche e
il cambio di valore di un flag usato dai dati (scritti come numeri) compilavano senza errori; (2) i nomi di `mobjtype_t`,
`sfx_*` e `mus_*` non erano nel formato e `S_sfx`/`S_music` erano ancora scritti a mano in `sounddata.pas`, doppioni di
`DG_sfx`/`DG_music`.

- **Formato**: sezioni facoltative `NAMES` dopo `MUSIC`, una per enum del motore con valori
  (`NAMES <tipo> <n>` e un nome per riga: `State`, `Sprite`, `Sound`, `Mobj`, `Gender`, `RenderStyle`, `Weapon`,
  `PlayerClass` solo in Hexen, `Ammo`, `Music`; `TExportEnum` ha `eeMusic` in coda). Si e' scelta una sezione e non una
  colonna di `THINGS`/`SOUNDS`/`MUSIC` perche' i riferimenti di `Tests\Data\InfoTables` (scritti da `-exporttables`) non
  devono cambiare: solo `-exportbuiltin` e `-exportgenerated` scrivono i nomi (`TExportDataTool` e
  `TExportDataWriter` con un `IExportEnumNames` dal costruttore, overload nuovi); `-exporttables` resta byte per byte
  quello di prima (test) e il confronto di `-checktables` non guarda i nomi. I nomi vengono dall'RTTI degli enum
  (`TEngineExportNames.Name`, `GetEnumName`), mai dai nomi dei lump: in Doom l'enum ha `sft_gibdth` e in Hexen il nome
  del lump dei suoni e' vuoto.
- **Lettura**: `TExportDataReader.Read` (overload con `out AEnums`) legge le sezioni; un tipo sconosciuto, un tipo due
  volte, un conteggio negativo o non numerico e nomi troncati sono `ETableExportException` con la riga; un file senza
  sezioni (fette 2-5) da' zero nomi. `TExportDataTables` implementa `IExportEnumNames`.
- **Generatore**: `TExportInfoDataWriter` (overload con `IExportEnumNames`, `TTableExportFactory.CreateInfoDataWriter`)
  scrive dopo `implementation` un controllo per ognuno degli enum che i dati usano (stati, sprite, cose, suoni, musiche,
  generi, stili di rendering): `{$IF (Ord(S_NULL) <> 0) or ... or (Ord(High(statenum_t)) <> 1077)}` con
  `{$MESSAGE FATAL ...}`, cioe' **ogni valore** al suo ordinale e l'ultimo valore (`DO_NUMSTATES`, `NUMGENDERS`...)
  uguale al conteggio, righe di al piu' 116 colonne (un `{$IF}` di 3000 termini su piu' righe compila: provato con
  `dcc32`). `GeneraInfoData` legge le sezioni e li scrive; le quattro unit rigenerate hanno **solo righe aggiunte**
  (`git diff`: Doom +508, Heretic +541, Hexen +1281, Strife +641; nessuna riga tolta).
- **Sorgente dei dati riscritta prima di toccare `sounddata`**: con `-exportbuiltin` di un eseguibile che aveva ancora
  `S_sfx`/`S_music` a mano (stati e cose gia' generati, uguali alla sorgente) i quattro `IdTech1\<Gioco>\<Gioco>.ddtables`
  sono stati riscritti; tolte le sezioni `NAMES` sono **uguali byte per byte** ai precedenti (Doom 90.741 -> 111.001
  byte, Heretic 102.708 -> 126.202, Hexen 250.851 -> 311.152, Strife 159.731 -> 187.372). E' questa prova che rende
  "compilate = sorgente dei dati" significativo anche per suoni e musiche dopo il cambio.
- **Guardia di `info.pas`** (i quattro giochi): i conteggi anche di `DG_NUMSFX`/`DG_NUMMUSIC`; e un controllo dei
  **flag** che i dati generati usano: per ogni bit acceso in almeno un record (OR delle colonne `Flags`, `Flags2`,
  `FlagsEx`..`Flags6Ex`, `Mbf21Bits` delle cose e `FlagsEx`, `Mbf21Bits` degli stati della sorgente dei dati) il nome che
  le tabelle DEHACKED di `IdTech1\Dehacked\DelphiDoom.Dehacked.Data.<Gioco>` danno a quel bit, e il controllo che la
  costante abbia il valore `1 shl indice` (`(MF_SOLID <> $2) or ...`; Doom 51 flag, Heretic 39, Hexen 45, Strife 40). I
  flag che i dati non usano non sono controllati (un numero dei dati non li puo' contraddire). Il controllo e' scritto
  a mano (generato una volta da uno script di lavoro, non nel repository): `{$IF Declared(...)}` non evita l'errore di
  un nome inesistente dentro un `{$IF}` annidato (provato), quindi il generatore non poteva scriverlo per nomi DEHACKED
  che non sono costanti Pascal. **Limite**: il controllo dei flag e' statico; se un file di dati rigenerato accende
  bit nuovi, la guardia non li segue da sola (va riscritta, come i nomi DEHACKED dei bit). Lo controlla il test
  `DelphiDoom.Tests.TableExport.FlagGuard` (logica in `...TableExport.FlagCoverage`, solo codice di test): legge i quattro
  `IdTech1\<Gioco>\<Gioco>.ddtables` e il blocco della guardia di `info.pas` e fallisce, nominando colonna, bit e
  costante, se un bit acceso in una cosa o in uno stato non ha il termine `(NOME <> $valore)`. Non guarda la tabella delle
  armi (non e' nel formato). Un bit della colonna `Mbf21Bits` delle cose non ha una costante Pascal con il nome DEHACKED:
  se i dati lo accendessero il test fallirebbe e andrebbe deciso come coprirlo. Prova (2026-12-26): con `MF_SLIDE`
  (`$2000`) acceso in `Player` di `Doom.ddtables` il caso `Doom` fallisce a Win32 e a Win64; progetto 222/222 senza la
  modifica.
- **Prova che la guardia ferma la compilazione** (Doom32, ogni file ripristinato byte per byte dopo la prova):
  `S_PUNCH`/`S_PUNCHDOWN` scambiati in `info_h` -> `F1054 statenum_t is not the enumeration of Doom.ddtables`;
  `MT_PLAYER`/`MT_POSSESSED` -> `mobjtype_t`; `SPR_TROO`/`SPR_SHTG` -> `spritenum_t`; `sfx_pistol`/`sfx_shotgn` in
  `sounddata` -> `sfxenum_t`; `mus_e1m1`/`mus_e1m2` -> `musicenum_t`; `MF_SOLID = 4` e `MF_EX_TRANSPARENT = 2` in
  `p_mobj_h` -> `a flag that the data of DelphiDoom.Doom.InfoData uses has another value` (riga della guardia di
  `info.pas`). Con la guardia della fetta 5 tutti e sette compilavano.
- **`sounddata`**: `S_sfx` e `S_music` non sono piu' costanti tipizzate scritte a mano (8.496 righe tolte nei quattro
  giochi) ma variabili della stessa dimensione (`MAX_NUMSFX`, `MAX_MUS`: i posti vuoti dopo i suoni del gioco li
  riempiono DEHACKED, SNDINFO e le voci di Strife), azzerate come prima (le voci vuote della vecchia tabella erano tutte
  `(name: '')`, controllato su tutte le voci dei quattro giochi: le voci non vuote erano esattamente `DO_NUMSFX` e
  `DO_NUMMUSIC`). `TSoundDataState.LoadTables(DG_sfx, DG_music)` (in `sounddata`, chiamata dall'`initialization` di
  `info`, l'unit che conosce l'unit generata: `sounddata` non la puo' usare senza un `uses` circolare) copia un record
  alla volta (stringhe) e sposta ogni `link` da `@DG_sfx[n]` a `@S_sfx[n]`. Nessuna unit che legge `S_sfx`/`S_music` ha
  una sezione `initialization` (controllato), quindi nessuna li legge prima della copia. `{$I Doom32.inc}` spostata dopo
  `unit` (S03); i record storici `sfxinfo_t`/`musicinfo_t` hanno un `stile-ok` (S05, S06).

Verifiche (2026-12-23, Release, build `clean`):

- base `1b43aa558` prima di ogni modifica: `Confronta-Tabelle.ps1` e `Confronta-InfoData.ps1` UGUALI nei quattro giochi a
  Win32 e Win64;
- dopo: `Confronta-Tabelle.ps1` (`-exporttables` byte per byte uguale a `Tests\Data\InfoTables`, `-checktables` senza
  differenze, link compresi) e `Confronta-InfoData.ps1` (costanti generate = tabelle compilate = sorgente dei dati)
  **UGUALI** nei quattro giochi a Win32 e a Win64. Nota per chi rilancia: a macchina carica (altri agenti che compilano)
  `Esegui-gioco.ps1` avvia i giochi a priorita' `BelowNormal` e due giri sono finiti per timeout (gioco vivo dopo 125 s,
  senza file scritto; succedeva gia' con il solo cambio delle sezioni `NAMES`, che `-exporttables` non usa); con
  `DD_GAME_PRIORITY=Normal` tutti i giri sono passati e l'avvio a mano dello stesso eseguibile esce subito con il file
  giusto. Che la causa sia il carico e' una deduzione, non una prova;
- golden di `Confronta-Golden.ps1` (Win32): **88/88** (44 voci per modo, 8 e 32 bit); Radix e Speed **10/10**; automap
  `Confronta-Automap.ps1 -RefExe` con gli eseguibili della base: **18/18** (lo script poi cerca un copione di Radix che
  non esiste e lo segnala: non e' una voce del confronto); cartelle di lavoro sotto il worktree, non `C:\ddparity`;
- `DelphiDoom.Tests.TableExport` 208/208 (19 nuovi in `DelphiDoom.Tests.TableExport.DataNames`) e
  `DelphiDoom.Tests.InfoTables` 83/83, a Win32 e a Win64;
- dimensione degli exe Win32: Doom 10.888.192 -> 10.788.352 (-99.840), Heretic 10.735.616 -> 10.662.400 (-73.216), Hexen
  11.247.104 -> 11.160.064 (-87.040), Strife 11.013.632 -> 10.894.848 (-118.784): le tabelle a mano di `S_sfx`/`S_music`
  stavano in `.data`, le variabili nuove in `.bss`. Win64: Doom 15.781.376 -> 15.626.752 (-154.624), Heretic 15.585.280
  -> 15.469.056 (-116.224), Hexen 16.179.200 -> 16.037.376 (-141.824), Strife 15.917.568 -> 15.737.344 (-180.224);
- `Prova-Costo.ps1` su `Doom32` (base `1b43aa558`, due build `clean`): 31.211 routine, 12.470 uguali, 18.725 con byte
  diversi (`S_sfx` e `S_music` lasciano `.data`, quindi gli indirizzi assoluti dei dati dopo `sounddata` si spostano), 16
  con dimensione diversa, tutte fredde: le due funzioni anonime di `ComposeTableExport` (+20), `TEngineExportNames.Count`
  e `Name` (+8, +24: `eeMusic`), metodi e tabelle di classe di `DataReader`, `DataTables`, `DataTool`, `DataWriter` e
  `Factory`, piu' le RTTI di `EObituaryException` e `ETableExportException` (misura "fino al simbolo seguente", che e'
  cambiato); 8 routine nuove (`LoadTables`, `ReadNames`, `WriteNames`, `EnumKindName`, `TryEnumKind` e tre di
  `TExportDataTables`). Nessuna routine calda cambia dimensione. **Operandi delle routine calde** (script di lavoro,
  non nel repository, come nella fetta 5): delle 1.613 routine di `r_*`, `p_*`, `m_fixed`, `tables` e `d_think` con byte
  diversi, in 1.610 ogni byte diverso sta in un operando di 4 byte che nel vecchio e nel nuovo exe nomina lo stesso
  posto (simbolo pubblico e scostamento, oppure unit e scostamento nel suo pezzo del `.map`, oppure, per 27 operandi, un
  posto della tabella senza nome in fondo a `.data` che contiene un puntatore allo stesso posto; indirizzi assoluti e
  `rel32` di chiamate e salti). Le altre 3 (`TClipper.SimplifyPolygon`, `TClipper.SimplifyPolygons`,
  `TRendererSlopesLocal.R_VisSlopeFromSubsector`) hanno due istruzioni indipendenti in ordine scambiato,
  `mov eax, esi` e `mov edx, [...]` che carica lo stesso puntatore (unit `r_clipper`, `.text` + 804: l'informazione di
  tipo di un array), stessa dimensione: il compilatore ha scelto un altro ordine per un'unit che non e' cambiata; la
  causa non e' stata cercata.

**Non verificato**: misura dei tempi a coppie (`Misura-Coppie.ps1`, regola della tabella del piano: nella VM le misure non
sono affidabili, non eseguita); salvataggi di prova; giochi OpenGL, `ddc_*`/DD_IDE avviati (solo compilati); golden a
Win64; le patch di `Tests\Data\Dehacked` applicate con lo stesso risultato (regola della sezione 3: i blocchi `Sound` di
DEHACKED scrivono in `S_sfx`, che ora e' riempita all'avvio; l'harness `-exportdump` della #86 non c'e' piu' e
`-exporttables` gira prima delle patch, quindi non c'e' un confronto pronto). Nessun programma compila `sounddata` senza
`info` (i 14 `.dpr` che la elencano elencano anche `info`; nessun progetto di test la collega: i quattro
`DelphiDoom.Tests.Rules*`, gli unici con la cartella di un gioco nel percorso, non hanno `sounddata` ne' `info` nel
`.map`). **Scelte diverse dalla richiesta**: i nomi degli enum stanno in sezioni `NAMES` e non in una colonna (motivo
sopra); gli enum sono confrontati con i dati, non generati. **Non fatto**: la fetta 6 (azioni per nome dal registro: decisione sull'ordine di `Info_Init` e `DEH_Init`; fatta dopo, sezione 11) e gli
enum di `info_h`/`sounddata` scritti dal generatore al posto di quelli a mano: ora il generatore li **confronta** valore
per valore; scriverli richiederebbe un `{$I}` generato dentro `info_h` e `sounddata` (l'unit generata usa `info_h`, quindi
non puo' dichiararli lei) e cancellerebbe i commenti storici degli enum.

## 11. Fetta 6: le azioni degli stati per nome dal registro (fatta)

Decisione dell'utente: **opzione A**. Il blocco di `DEH_AddNullAction`/`DEH_AddAction` di ogni `deh_main.pas` diventa
`TDehMainRoutines.DEH_RegisterActions`, che registra una volta sola ed e' chiamata sia da `Info_Init` (che gira prima di
`DEH_Init`) sia da `DEH_Init`; `Info_Init` assegna le azioni per nome e un nome sconosciuto e' `I_Error`.

- **Dati**: in `IdTech1\<Gioco>\<Gioco>.ddtables` le colonne `HasAction`/`Action` degli stati incorporati sono riempite con
  i nomi del registro (Doom 524 stati su 1.077, Heretic 400 su 1.206, Hexen 1.033 su 2.846, Strife 730 su 1.567: le
  stesse 2.687 righe tolte da `Info_Init`). I nomi vengono da `-exporttables` dell'eseguibile di prima della modifica
  (base `2504bd028`), il cui file e' risultato uguale byte per byte ai riferimenti di `Tests\Data\InfoTables`; la copia
  (script di lavoro, non nel repository) ha controllato che ogni altro campo di quelle righe fosse uguale e che nessuno
  stato avesse un'azione senza nome. Il resto del file (cose, suoni, musiche, `NAMES`) non e' cambiato.
- **Unit generate**: `TExportInfoDataWriter` scrive dopo `DG_states` la costante `DG_NUMSTATEACTIONS`, il tipo
  `TInfoDataStateAction` (`State`, `Name`) e la tabella `DG_stateactions` (una riga per stato con azione, il nome dello
  stato in commento; con zero azioni solo il conteggio, perche' un array costante non puo' essere vuoto). Le quattro unit
  rigenerate hanno solo righe in piu' (`DG_states`, `DG_mobjinfo`, `DG_sfx`, `DG_music` e i controlli degli enum
  invariati). Il generatore rifiuta ancora i parametri, un'azione con nome vuoto o `NULL` e un nome senza azione.
- **Motore**: `Info_Init` (quattro `info.pas`) dopo il ramo senza thinker e dopo `Info_RestoreActions`, nello stesso punto
  delle righe di prima, chiama `DEH_RegisterActions` e assegna `states[State].action.acp1` con
  `DEH_FindActionByName`/`DEH_ActionProc`; gli stati senza azione non sono toccati. Le `uses` delle unit che davano solo
  i gestori (`p_enemy`, `p_pspr`, `EnemyRules`, `PspriteRules`, `p_extra`, `p_common`, `SpecialRespawn`, `UserRules`,
  `a_action`) sono tolte da `info.pas`. `DEH_Init` chiama `DEH_RegisterActions` dove prima c'era il blocco e il resto (armi,
  munizioni, stringhe, comandi) e' `TDehMainLocalRoutines.DEH_InitNames`. `TEngineExportStates` ha un costruttore con i
  nomi delle azioni: `-exportbuiltin` scrive i nomi dei gestori dati da `Info_Init` (giro registro -> nome),
  `-exportgenerated` quelli di `DG_stateactions`.
- **Numeri delle azioni**: invariati. Nessuno registra azioni tra il primo `Info_Init` e `DEH_Init` (solo `deh_main` e
  `radix_codepointers` chiamano `DEH_AddAction`); `RX_RegisterActions` resta dopo `DEH_Init`. Un nome non puo' essere
  legato a un altro gestore dopo (`TActionRegistry.Register` lo rifiuta), quindi la ricerca per nome nelle chiamate
  successive di `Info_Init` (`startthinkers`, `g_game`, `g_demo`) da' sempre lo stesso gestore.
- **Verifiche (2026-12-25, Release)**:
  - build Win32 e Win64 di Doom32, Heretic32, Hexen32, Strife32, Radix32, SpeedHaste32, dei quattro GL e dei quattro
    `ddc_*`: 0 errori; avvisi Win32 dei giochi uguali alla sezione 9 (Heretic 143, Hexen 123, Strife 191) e nessun avviso
    nelle unit toccate;
  - `Confronta-Tabelle.ps1` (riferimenti di `Tests\Data\InfoTables` non rigenerati) e `Confronta-InfoData.ps1`: quattro
    giochi **UGUALI** a Win32 e a Win64;
  - vecchio contro nuovo (eseguibili Win32 della base e della modifica, script di lavoro con `-autoexec`):
    `DEH_PrintActions` (ordine del registro), `DEH_SaveCurrentSettings` (patch BEX completa, con `[CODEPTR]`) e
    `DEH_SaveStatesCSV` all'avvio, dopo `stopthinkers` e dopo `startthinkers`, in Doom, Heretic, Hexen, Strife e Radix,
    con e senza `-nothinkers`, e in Doom con `-iwad FREEDOOM2.WAD -deh` di `Tests\Data\Dehacked\text_pointer_codeptr.deh`
    (`Pointer`/`Codep Frame` per numero, `[CODEPTR]` per numero e per nome) e `frame_basic.deh` (`Codep frame` per nome):
    **tutti i file uguali** (a meno della riga del commento con la riga di comando) e stesso elenco delle azioni (Doom 421,
    Heretic 449, Hexen 550, Strife 456, Radix 452: le azioni di Radix dopo quelle di Doom come prima);
  - un nome sconosciuto (prova a mano, unit generata cambiata e poi rigenerata): `I_Error: Info_Init(): the action
    "NOSUCHACTION" of the state 1 is not registered`;
  - `DelphiDoom.Tests.TableExport` 213/213 e `DelphiDoom.Tests.InfoTables` 83/83 a Win32 e Win64.
- **Difetto di `-nothinkers` corretto** (c'era prima della fetta 6, decisione dell'utente): l'avvio chiamava
  `Info_Init(false)` prima di avere le azioni, che poi `Info_SaveActions` salvava nulle, e `startthinkers` le rimetteva
  nulle. Ora i quattro `d_main.pas` chiamano sempre `Info_Init(true)` e solo dopo `Info_SaveActions`, con
  `-nothinkers`, `Info_Init(false)` (la stessa strada di `stopthinkers`). Con `-nothinkers` cambia anche questo: le
  azioni date da DEHACKED/ACTORDEF agli stati incorporati sono tolte come le altre (prima restavano attive; e' il caso
  di Radix) e tornano con `startthinkers`; la riproduzione e la registrazione di una demo (`Info_Init(true)`)
  riaccendono i thinker davvero.
- **Non verificato**: golden di parita' (`Confronta-Golden.ps1`) e `Verifica-Completa` (li esegue l'utente dopo il merge);
  `Prova-Costo.ps1` (`Info_Init` e `DEH_Init` sono fredde); salvataggi di prova; i giochi OpenGL, `SpeedHaste32` e i
  `ddc_*`/DD_IDE avviati (solo compilati); i confronti vecchio/nuovo a Win64 (a Win64 solo `Confronta-Tabelle` e
  `Confronta-InfoData`); l'ordine di inizializzazione delle unit dopo le `uses` tolte da `info.pas` lo vedono solo i golden.
