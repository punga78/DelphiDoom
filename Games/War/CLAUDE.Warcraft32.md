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
a fotogramma). **Snapshot nel file e caricamento dallo snapshot (issue #253, 2026-12-16; `WAR_SAVE_FORMAT_VERSION` 2, `WAR_SAVE_MODEL_VERSION` 7, poi 8 dal 2026-12-23 per le regole del port sul movimento e sul pannello, poi 9 dal 2026-12-25 per le unita' del giocatore nelle partite personalizzate (#289), poi 10 dal 2026-12-26 per l'unita' ferma che va sulla casella libera piu' vicina e per i filmati che partono dal primo fotogramma dopo l'attesa, poi 11 dal 2026-12-27 per il passo sulla casella libera riservato a contadini e peoni, `Games\War\CLAUDE.md`: i salvataggi di prima, versioni 5..10 comprese, sono rifiutati con il messaggio del formato, che si controlla prima; e' accettato e gia' comunicato all'utente)**: dopo i fotogrammi e prima del checksum il file contiene lo stato del gioco intero (`TWarSaveContent.Snapshot`, bit `WAR_SAVE_FLAG_SNAPSHOT` = 2 delle `Flags`: `Cardinal` con la dimensione, poi i byte; massimo 64 MB; l'intestazione resta di 32 byte). `TWarSession.Save` lo chiede a `IWarSessionGame.CaptureState` (`TWarGameSnapshot.Capture`) se nessun evento aspetta il fotogramma dopo (un evento gia' visto dal gioco e non ancora nella storia farebbe uno stato che la storia non da'); `Load` lo rimette con `RestoreState` (`TWarGameSnapshot.Restore`: `TWarSceneManager.EnterCampaignMap` fa entrare la mappa del tipo salvato come quando la si chiede, poi tutto quello che l'ingresso ha fatto, generatore compreso, e' sostituito; poi `RenderGame` ridipinge il fotogramma salvato) e **rigioca la storia come ripiego** se lo snapshot manca o il gioco lo rifiuta per qualunque motivo (il motivo in `TWarSession.LastSnapshotError`, il programma lo scrive). `-verifyload` (`VerifyLoad`): carica dallo snapshot, rigioca anche e confronta i due stati byte per byte (`LastCheck`); se differiscono continua il gioco rigiocato. `-replayload` (`UseSnapshots` False): sempre il rigioco. Con `-load` il programma scrive come ha caricato e in quanto tempo. **Cosa c'e'** (`WGS1`, campi scritti uno per uno con `TWarStreamFields`, senza padding: due stati uguali sono gli stessi byte, a 32 e 64 bit): tempi del manager, impostazioni, ingresso (tasti e bottoni tenuti, transizioni, posizione), `imui` (hot e active, cursore, tooltip), poi la scena della mappa (`IWarSnapshotScene`, `WMP1`): fine e tempo degli obiettivi, pannello dei comandi e riga di stato dell'ultimo aggiornamento (col menu aperto l'aggiornamento non li rifa'), menu (stato, playing, impostazioni correnti e in modifica), camera, trascinamento della selezione, comando in attesa, riga dei trucchi, editing, tempo e messaggio dell'host, ultimo riconoscimento dell'audio, regola dei feriti, tegole della mappa visiva e terreno della minimappa (gli alberi abbattuti), poi il modello (`TWarModelSnapshot`, `WMS5`: quello del secondo e terzo passo piu' strade, muri con punti ferita e linea, rovine, alberi di ogni foresta e foresta dell'editing, giocatori del computer con indice del copione, comandi in corso e in coda e pause). **Niente snapshot** (si salva la storia e si rigioca): fuori da una mappa di campagna (titolo, briefing, filmati, menu principale), partite personalizzate, una scena chiesta e non ancora entrata, un disegno di debug acceso (le viste di debug tengono cio' che disegnano e lo snapshot non lo ha). **Non ripresi di proposito** (non cambiano la partita ne' i pixel dal fotogramma dopo): la cache degli sprite dell'interfaccia e `GameFrame` (decidono quali sprite si ricaricano, non cosa si disegna), lo stato delle viste di debug, `FDrawn` della vista del menu (si scrive a ogni disegno). Il fotogramma ridipinto dopo il caricamento mostra a riposo un bottone premuto o lasciato proprio in quel fotogramma (l'ingresso di quel fotogramma e' finito: il suo clic non si ripete); nel ciclo del programma quel fotogramma non si vede (il primo mostrato e' quello dopo, ridipinto per intero). "Ricomincia" del menu dopo un caricamento da snapshot (`RestartMap` riusa il livello della scena) da' la stessa mappa del gioco salvato (test). **Prova sui dati veri** (`Tests\Source\DelphiDoom.Tests.War.AppSessionSnapshot.pas`, 14 test, a Win32 e a Win64, ignorati senza `DATA.WAR`): umani e orchi 1-4 giocati dal programma come in `MakeUiGame` (regole del port, un'uscita dei suoni finta) con un pilota che manda **eventi di finestra** (trascinamento su tutta la vista, clic sinistro e destro sulla mappa e sulla minimappa: camminate, alberi, miniere, nemici), salvati ai fotogrammi 500 e 1500 e caricati due volte: lo stato dopo lo snapshot e' **uguale byte per byte** a quello dopo il rigioco e a quello del gioco salvato, la pittura del fotogramma salvato e' la stessa, e il gioco caricato va avanti accanto a quello salvato per 300 fotogrammi con **la stessa pittura a ogni fotogramma** e lo stesso stato alla fine; lo stesso col menu F10 aperto al salvataggio e chiuso dopo, e su una partita di 20000 fotogrammi (orchi 3, 5 minuti e mezzo, con 300 fotogrammi dopo), dopo "Ricomincia" del menu F10 (240 fotogrammi) e in un gioco partito dal titolo (il logo in attesa di entrare: lo stato della terza missione degli umani messo li', 300 fotogrammi dopo). I test di `AppSessionReal` (caricamento con la stessa pittura, ora dallo snapshot) passano senza modifiche. **Tempi** (Release, macchina con altri agenti: ordine di grandezza). Test, Win32 / Win64: caricamento dallo snapshot 22-33 / 20-29 ms (quasi tutto e' fare il gioco nuovo: archivio, grafica, ingresso nella mappa), rigioco di 500 fotogrammi 224-434 / 244-314 ms, di 1500 fotogrammi 634-1005 / 660-856 ms; partita di 20000 fotogrammi: **rigioco 11-15 s, snapshot 26-38 ms** su entrambe. Programma (`Warcraft32 -headless -nosound -quitafter 30000 -play human 1|orc 4 -save`, poi `-load` con e senza `-replayload`, 30000 fotogrammi = 8 minuti e 20 secondi, file di circa 350 KB): Win32 **snapshot 186 e 191 ms, rigioco 14889 e 12521 ms**; Win64 snapshot 244 ms, rigioco 17063 ms; `-verifyload` dice `same` in tutti e tre i casi, anche col file salvato a Win32 caricato a Win64. Snapshot di 170-250 KB. **Uguale a 32 e 64 bit**: le impronte FNV-1a dei 17 snapshot dei test (16 salvataggi e la partita lunga) sono le stesse a Win32 e a Win64 (il pilota sceglie gli eventi con una variabile per estrazione: con due estrazioni negli argomenti della stessa chiamata le due piattaforme davano partite diverse, trappola (3) del CLAUDE.md di radice). Il pilota e le partite lunghe di `LongPlay` (ordini dati al modello, non alla storia) non possono fare da oracolo del rigioco.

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
salvataggi multipli (uno slot rapido; `-save`/`-load` per i file), umani 4 giocato a mano (livello 123: il C si ferma su un `assert` delle statistiche dei feriti; dall'issue #253 il port ha le statistiche, il livello si crea e, con la regola di campagna dei feriti (cura, Lothar, vittoria e sconfitta: `TWarRescue`), si prova con test, ma nessuno l'ha giocato: vedi `Games\War\CLAUDE.md`; dal 2026-12-16 la roccia dei dungeon resta quella del livello e non e' piu' un bosco, mentre strade, muri e rovine, che nessun dungeon ha all'inizio, usavano le tegole della palude, dalla #289 (2026-12-27) quelle di War1gus; umani e orchi 4 e 8 girano senza finestra con codice 0).
