# War — note per Claude

`Games\War\` e' il **programma** `Warcraft32` (issue #200, parte di #203): composition root, finestra, uscita audio e file del
salvataggio di Warcraft: Orcs & Humans. Il gioco (archivio, risorse, livello, modello, scene, mappa, audio) sta in
`Games\War` (leggere `Games\War\CLAUDE.md` e `README.md` prima di toccare qualcosa); qui sta solo cio' che tocca il sistema
operativo o conosce le classi concrete. Uso e tasti: [README.md](README.md). Modello: `Games\Greed\Greed32` + `Games\Greed`.

## Struttura

- `Warcraft32.dpr` + `.dproj` (Base/Cfg_1/Cfg_2, Win32 e Win64, uscita `bin\<Piattaforma>\<Configurazione>\War`), icona
  `Warcraft32_Icon.rc` -> `war1.ico` (`BRCC_CompilerToUse=rc`). Il `.dpr` elenca solo le unit proprie e le due delle opzioni
  (come `Greed32`): le altre si trovano dal `DCC_UnitSearchPath` del `.dproj` (le cartelle di `<Modulo>\` che `Games\War` usa: War,
  AudioMix, GameHost, Audio, Xmi, M2m, Midi, Input, Clock, Logging, MathCore, Video, CommandLine, Configuration, Png, Zlib,
  Platform). **Una unit nuova di `Games\War` che usa un'altra libreria vuole la cartella nel percorso del `.dproj` e, per il
  progetto di test, le unit nel `.dpr` (F2613).** Voce in `Tools\build.bat` (lista `STRUMENTI`, accanto a Greed32), in
  `DelphiDoom.Games.groupproj` e `'War' = 'Giochi'` in `docs\Strati.psd1`.
- `DelphiDoom.War.Composition` (`TWarComposition.Run`): **l'unico** posto che mette insieme le classi. Apre i dati
  (`TWarDataLocator`, `TDataFolderLocator`), fa il suono, la funzione che fa un gioco (`MakeUiGame`: `TWarMapLauncher` con
  `UnsignedDirections = True` come il C fatto con gcc e un `TWarSeededRandom` per gioco, `TWarUiFactory.CreateGame` con le
  richieste di salvare e caricare) e le due strade: `RunScript` (`TWarUiScriptRunner`, per le prove) e `RunSession` (la sessione
  e il ciclo, con o senza finestra). Nessun `{$IFDEF}`; sceglie finestra o no, suono o no con le opzioni.
- Adattatori (uno per unit): `DelphiDoom.War.HostWindow` (`IWarFramePresenter` sull'`IGameHostTrueColorDisplay` del GDI),
  `DelphiDoom.War.HostAudio` (apre l'`IGameHostPcmOutput` sul `TWarPcmSource` di mixer e musica; il sorgente resta vivo fino a
  `Close`), `DelphiDoom.War.FileSaveStorage` (`IWarSaveStorage` su file, scrive accanto e rinomina).
- In `Games\War` (nuove, una classe per unit, con test): `DelphiDoom.War.App.*` (opzioni, lettore delle opzioni, ricerca dei
  dati, impostazioni `.ini` sopra `Framework\Base\Configuration`, `TWarSceneAudio` = `IWarSceneAudio` sul mixer e sul player della musica,
  `TWarFrameConverter` RGBA -> `$FFRRGGBB`, `TWarSession`, `TWarSessionRequests`, `TWarSessionEventSink`, `TWarRunner`,
  `TWarUiSessionGame`) e `DelphiDoom.War.Save.*`.

## Salvataggio: scelta e regole

**Il salvataggio e' la storia del gioco, non uno snapshot del modello** (`TWarSession`): seme + missione di `-play` + per
ogni fotogramma il tempo (`Single`, bit per bit) e gli eventi della finestra (mouse, tasti, focus). Caricare = `FBuilder`
(un gioco nuovo, un generatore nuovo) + rigioco senza schermo (`Muted` sul suono). Funziona **solo perche' il modello e'
deterministico** (provato dai golden contro il C): se una modifica cambia come un gioco gia' giocato va avanti, **alzare
`WAR_SAVE_MODEL_VERSION`** (i salvataggi vecchi sono rifiutati con un messaggio) e rifare i test. Il formato (`Save.Types`)
e' packed e senza puntatori (`SizeOf` coperto); alzare `WAR_SAVE_FORMAT_VERSION` se cambia. Cio' che deve restare vero:
(1) gli eventi che il gioco non legge (rotella, ridimensionamento, uscita) non si salvano; (2) F5 e F9 non arrivano al gioco ne'
alla storia; (3) le richieste fatte *durante* il rigioco si buttano (`Requests.Clear`: un clic di allora non e' un clic di
adesso); (4) il gioco che girava si lascia solo a rigioco riuscito; (5) `-script` non si salva (muove l'ingresso del gioco da solo).
Il costo del caricamento e' il tempo di calcolo della partita. **Il rigioco non dipinge** (issue #253): `TWarSession.Load` chiama
`IWarSessionGame.SetDrawing(False)` su ogni fotogramma tranne l'ultimo, che arriva a `TWarImageBlitter.Drawing` del canvas. `Render`
gira tutto (l'interfaccia immediata elabora i bottoni li'), si saltano solo le scritture dei pixel; i controlli sugli argomenti
(`Draw` fuori dalla sorgente) restano. Vale perche' **nessuno legge il canvas per decidere** e ogni fotogramma comincia con
`Clear`: chi aggiunge una lettura dei pixel nel gioco o un disegno che resta da un fotogramma all'altro sul canvas deve togliere
questo. La minimappa e le immagini dei filmati sono buffer propri e non sono toccati. Guadagno **non misurato** (prima: circa 2 ms
a fotogramma). **Snapshot nel file (issue #253, 2026-12-16; `WAR_SAVE_FORMAT_VERSION` 2, `WAR_SAVE_MODEL_VERSION` 6: i file di prima sono rifiutati, con il messaggio del formato perche' si controlla prima)**: il file puo' contenere, dopo i fotogrammi e prima del checksum, una sezione dello stato del modello (`TWarSaveContent.Snapshot`, bit `WAR_SAVE_FLAG_SNAPSHOT` = 2 delle `Flags`: `Cardinal` con la dimensione, poi i byte; massimo 64 MB; l'intestazione resta di 32 byte). **Il programma non lo scrive e non lo usa per caricare**: `TWarSession.Save` salva solo la storia e `Load` rigioca, perche' lo snapshot e' del *modello* e un mondo vero di `CreateMapBinding` e' ancora rifiutato (raccolta/boschi, IA, strade, muri e rovine non ci sono) e mancano scene, `imui`, ingresso, camera, menu e tempi del manager: ripristinare solo il modello in un gioco nuovo darebbe un gioco diverso, quindi un caricamento veloce ma sbagliato. Il pezzo fatto e provato e' il **formato stabile** e il ripristino al livello del modello. **Formato dei byte** (`WMS4`, `TWarModelSnapshot.Capture`): firma, 4 booleani delle parti, stato del generatore (`Cardinal`), contesto (giocatori = oro e legna, razza, miglioramenti: 8 record `TWarPlayerInfo` da 56 byte; orologio `TWarGameClock` da 24 byte; numero di giocatori, `ViewportTop`, tempo reale, 3 booleani), piscina delle entita' (per ogni entita' vivente: numero di slot e `TWarEntityRecordCodec`; poi le liste per tipo di entita' e di unita'), archivio degli stati (contatori, generazioni, liste dei liberi, occupazione e i record degli stati occupati, 19 tipi), selezione e 9 gruppi, griglia di occupazione, griglia delle unita' vicine, campi di flusso, nebbia (3 byte per tegola). **L'entita' non e' piu' la memoria del record** (conteneva `TArray<TWarAnimation>`, un puntatore di 4 o 8 byte): `DelphiDoom.War.Model.EntityRecord` scrive `TWarEntityHeaderRecord` (packed, 50 byte: id, tipo, 9 booleani in una `Word`, sprite, posizione, incantesimo, numero di animazioni), poi `TWarUnitComponent` (336 byte), `TWarStateMachineComponent` (120), `TWarProjectileComponent` (36) e le animazioni (32 ciascuna). **Dove il formato NON e' packed**: i componenti, le animazioni, i giocatori, l'orologio e i 19 record degli stati sono i record del modello (nessun puntatore, allineamento naturale), non record packed: l'uguaglianza a 32 e 64 bit e' provata, non garantita dal tipo, da `SizeOf` di tutti (test `DelphiDoom.Tests.War.SaveSnapshot`, stessi numeri a Win32 e Win64) e da un'**impronta FNV-1a di uno snapshot intero** (106993 byte, 366898723, uguale a Win32 e Win64). Chi cambia un campo di quei record cambia l'impronta e deve alzare `WAR_SAVE_FORMAT_VERSION`. **Prova** (finti: `TModelRig` + `TWarConstructionCommands`, nessun dato commerciale): battaglia, marcia e due addestramenti che cambiano oro e legna; ai tic 20, 150 e 400 lo stato e' preso, scritto con `TWarSaveWriter`, riletto con `TWarSaveReader` e messo in un mondo nuovo con un altro seme: `TModelDump` (tutto il modello) e oro e legna di ogni giocatore sono **uguali** a quelli del rigioco, e per altri 100 tic l'impronta resta uguale a ogni tic. **Tempo** (modello solo, Win32 Release; non e' il costo del programma, che e' invariato): uno snapshot di 106961 byte (a 600 tic: 3 battaglie, 2 addestramenti) si carica in 0,8 ms a Win32 e 0,6 ms a Win64 (compresa la riscrittura e la rilettura del file e la creazione del mondo), il rigioco degli stessi 600 tic costa 15,6 ms a Win32 e 6,9 ms a Win64 e cresce con la partita, il caricamento no (una macchina non scarica: ordine di grandezza; test DovrebbeMisurareIlCaricamentoDelloSnapshotControIlRigioco, con DELPHIDOOM_WAR_BENCH_OUT=<file> scrive i numeri). **Resta** per far caricare davvero il programma dallo snapshot: boschi e raccolta, IA, strade/muri/rovine nello snapshot; poi scene, `imui`, ingresso (tasti tenuti), camera, selezione della scena, menu e tempi del manager e il generatore del gioco intero; poi `IWarSessionGame.CaptureState` e un `Load` che usa lo snapshot se la versione e' uguale e rigioca come ripiego (o per verifica con `-verify-load`). Salvare lo stato: il programma non lo fa. Ci sono solo i primi pezzi (modello, griglie e flow
field e la nebbia in `TWarModelSnapshot`, non usato dal programma; boschi, strade e muri, quindi una mappa vera, sono ancora rifiutati); piano e confini in `Games\War\CLAUDE.md` (issue #253).

## Cose da sapere

- **`crash.txt` (issue #253)**: un'eccezione che arriva al `.dpr` scrive ancora `Classe: messaggio` su stderr (codice di uscita 1)
  e in piu' `crash.txt` accanto all'eseguibile: classe, messaggio e gli indirizzi di ritorno trovati sulla pila, ciascuno col
  posto nel `.map` (`0001:offset`) e la routine (dal `.map` accanto all'exe, se c'e'). Classi in `Games\War\CLAUDE.md`, paragrafo
  "Unita' spinte fuori dalla mappa". Gli indirizzi sono una scansione della pila: i chiamanti veri ci sono tutti, ma anche
  qualche resto di chiamate vecchie.

- **`TWarSceneServices.Sessions`** (nuovo campo, `IWarSessionRequests`) arriva dal terzo parametro opzionale di
  `TWarUiFactory.CreateGame`: i bottoni Save e Load del menu F10 (`TWarMapMenu.SaveGame/LoadGame`, via `IWarMapMenuSessions` che
  `TWarMapScene` implementa), il Save della fine della mappa e "Load existing game" del menu principale chiedono di salvare o
  caricare; senza (i golden, gli script) fanno cio' che facevano, niente. Il salvataggio e il caricamento si fanno **tra due
  fotogrammi** (`TWarRunner`), mai dentro uno.
- **`TWarMapAudio` ha ora un'uscita opzionale** (`IWarSceneAudio`, ultimo parametro del costruttore): suona il suono scelto; con la
  posizione sulla mappa se l'uscita la conosce (vedi sotto, #238). Le estrazioni sono quelle di prima, con o senza uscita; le entita'
  dei suoni con posto cambiano solo con la nebbia accesa (nessun suono nella nebbia). I golden non cambiano.
- Il mouse di una finestra e' diviso per la scala (`TWarSessionEventSink`): il gioco vuole pixel di 320 x 200.
- Una finestra senza mouse (`-headless`) mette il mouse al centro con un evento registrato nella storia; senza, la mappa scorre
  verso l'angolo (0, 0).
- Le impostazioni (`Warcraft32.ini`): header `[Warcraft32 ver 1.10]`; la versione parte da 1.10 perche' `Framework\Base\Configuration` accetta
  da `CONFIGURATION_OLDEST_VERSION` = 110, il formato non controlla di chi e' il file (lo fa `TWarAppSettings.TryFromLines`).
- Leak: il `.dpr` ha `ReportMemoryLeaksOnShutdown := True` sotto `{$IFDEF DEBUG}`; in un'applicazione console scrive "Unexpected
  Memory Leak" su stderr (non apre finestre): una esecuzione senza finestra con niente su stderr non ha perdite.

## Introduzione e suoni con posto (issue #238)

- **Introduzione**: `TWarSceneCinematics` (`Games\War`, `wstCinematics` in coda a `TWarSceneType`) suona `CAVE1, CAVE2, CAVE3, TITLE`
  con il `IWarCinematicDirector` dei servizi (`TWarSceneServices.Cinematics`; nil = come l'originale, il bottone non fa niente).
  Lo fa il composition root da `TFlicSceneFactory` sulla cartella di `DATA.WAR` (file `*.WAR`) e dal mixer, con un generatore a
  parte per i suoni scelti (quello del gioco non si tocca). **L'ordine e' del port, non dell'originale.** Dopo il logo il gioco
  va all'introduzione solo se `TWarSessionStart.Introduction` (bit 0 di `TWarSaveHeader.Flags`, che era `Reserved` a 0: un
  salvataggio vecchio e' un gioco senza introduzione, stesso formato, `WAR_SAVE_FORMAT_VERSION` resta 1). Il tempo di una
  animazione e' il tempo reale del gioco (nella storia), quindi il rigioco e' uguale; le voci passano dal mixer e non da
  `IWarSceneAudio`, percio' durante il rigioco il composition root silenzia il mixer e alla fine fa `StopAll`. Un salvataggio
  fatto con l'introduzione vuole i file `CAVE*.WAR` al caricamento (se mancano la sequenza si salta e il rigioco diverge: non
  rilevato).
- **Suoni con posto**: `IWarMapAudioAt` (`MapUi.Intf`) e `IWarPositionalAudio` (`Ui.Intf`, di `TWarSceneAudio`: `PlayAt` e
  `SetViewport` del mixer, che ha la parita' sul C in `audio.position`). `TWarMapHost` passa il posto di colpi, morti, crolli,
  tagli, frecce, esplosioni e incantesimi; la scena dice al mixer la vista a ogni `UpdateCamera` (`map->camera.viewport`). Come
  il C: **con la nebbia accesa un suono con posto non visibile non fa ne' entita' ne' suono** (`wa_createAudioWithPosition`
  ritorna NULL; per i casuali il numero e' estratto lo stesso, prima), quindi `WAR_SAVE_MODEL_VERSION` e' 2. Dalla versione 5
  (issue #253) con l'uscita del programma l'entita' di un suono che non gira rende subito il posto della piscina (come il C
  con un dispositivo quando il suono finisce): prima, dopo circa mille suoni, non si costruiva ne' addestrava piu' nulla.
  `-script` non da' l'uscita al gioco (`MakeUiGame(..., nil)`): come l'harness del C, senza dispositivo, tiene le entita'. **Non e' parita' da golden**: e' letto nel C e provato da test con finti (`MapUiUnits`); nessuno script del 197 manda un suono nella nebbia (i 44 golden sono uguali prima e dopo). L'uscita del C e'
  mono: c'e' il volume, **non c'e' il pan** (non inventato).

## Musica sul MIDI di Windows (ondata 7, #203)

`-music midi|none` (predefinito `midi`): `TWarMusicFactory.CreateWindowsMidiOutput` (`TMidiWinShortOutput`, `Framework\Audio\Midi\Midi`, MIDI
mapper) + `TWarMidiMusicSynth` (`IWarMusicSynth` e `IWarMusicDevice`) al posto del sintetizzatore muto; il player tiene il tempo
(la dissolvenza va sul controller 7 dei canali) e i brani sono gli XMID di `DATA.WAR` convertiti da `Framework\Audio\Midi\Xmi`. Il dispositivo
si apre solo nella strada con la finestra, senza `-nosound` e senza `-script` (`CreateMusicSynth` nel composition root): headless
e script restano muti. Gli eventi partono a blocchi da 23 ms dell'uscita PCM (quindi `-nosound` toglie la musica). `TWarSceneAudio`
ricorda l'ultima richiesta sul brano fatta durante il rigioco (`Muted`) e la fa alla fine: un salvataggio caricato ha la sua
musica. Diagnosi dell'audio, limiti e ascolto: `docs\WAR1_AUDIO.md`. Non ascoltato.

## Non fatto

Sintetizzatore SoundFont (la musica suona sul MIDI di Windows, vedi sotto: timbri GM, non quelli del remake), schermo intero, selezione della risoluzione,
salvataggi multipli (uno slot rapido; `-save`/`-load` per i file), umani 4 giocato a mano (livello 123: il C si ferma su un `assert` delle statistiche dei feriti; dall'issue #253 il port ha le statistiche, il livello si crea e, con la regola di campagna dei feriti (cura, Lothar, vittoria e sconfitta: `TWarRescue`), si prova con test, ma nessuno l'ha giocato: vedi `Games\War\CLAUDE.md`; dal 2026-12-16 la roccia dei dungeon resta quella del livello e non e' piu' un bosco, mentre strade, muri e rovine, che nessun dungeon ha all'inizio, usano ancora le tegole della palude; umani e orchi 4 e 8 girano senza finestra con codice 0).
