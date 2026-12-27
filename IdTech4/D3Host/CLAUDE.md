# IdTech4\D3Host — note per Claude

`IdTech4\D3Host` (issue #255, fase 1 di `docs\DOOM3_CENSIMENTO.md`) e' il lato "motore" di Doom 3 che non dipende ne' dalla sessione, ne' dal renderer, ne' dal gioco: le parti di `idCommon` che stampano, tengono gli avvisi, classificano gli errori e leggono la riga di comando, `idEventLoop` (fase 1) e, dalla fase 2a-2c, tasti, campo di testo, usercmd, console e ciclo di vita (sezione sotto). **Non ha chiamanti nel motore** (nessun eseguibile `Doom3` ancora). Port di `Reference\doom3\neo\framework\Common.cpp` (le funzioni elencate sotto) e `EventLoop.cpp/.h`. Licenza: **GPL v3 o successiva con gli "Additional Terms" di `Reference\doom3\COPYING.txt`** (decisione dell'utente del 2026-11-17), dichiarata nell'intestazione di ogni unit; il motore di Doom resta GPL v2 o successiva.

## Classi (una per unit, `DelphiDoom.D3Host.*`)

| C++ | Pascal |
|---|---|
| `VPrintf`, `Printf`, `DPrintf`, `BeginRedirect`, `EndRedirect`, `CloseLogFile`, `SetRefreshOnPrint` | `TD3Printer` (`Printer`) |
| `Warning`, `DWarning`, `PrintWarnings`, `ClearWarnings`, `DumpWarnings`, `errorList` | `TD3Diagnostics` (`Diagnostics`) |
| `Error`, `FatalError` | `TD3ErrorHandler` (`ErrorHandler`) |
| `ParseCommandLine`, `ClearCommandLine`, `SafeMode`, `CheckToolMode`, `StartupVariable`, `AddStartupCommands` | `TD3CommandLine` (`CommandLine`) |
| `idEventLoop` (`GetRealEvent`, `PushEvent`, `GetEvent`, `ProcessEvent`, `RunEventLoop`, `Init`, `Shutdown`, `Milliseconds`, `JournalLevel`) | `TD3EventLoop` (`EventLoop`) |
| `com_errorEntered`, `com_refreshOnPrint`, `com_editors` | `TD3CommonState` (`Types`) |
| `sysEvent_t`, `ERP_*`, `EDITOR_*`, `MAX_*` | `TD3SysEvent`, costanti (`Types`) |
| il gruppo delle parti sopra | `TD3CommonHost` (`Common`), assemblato da `TD3HostFactory.CreateCommon(TD3HostServices)` (`Factory`) |

Contratti (`Intf`): `ID3CommonCVars`, `ID3CommonSettings`, `ID3CommonSystem` (le `Sys_*`), `ID3CommonConsole`, `ID3CommonSession`, `ID3CommonRenderState`, `ID3CommonFileSystem`/`ID3CommonFile`, `ID3CommonCalendar`, `ID3CommonLifecycle` (`Shutdown`), `ID3FatalErrorSink`, `ID3Printer`, `ID3StartupVariables`, `ID3KeyTracker`, `ID3EventSource`, `ID3JournalSettings`. Il buffer dei comandi e' `ICmdBuffer` di `Framework\Base\Console` (profilo id Tech 4), i token sono `TIdCmdArgs` e `TIdStr` di `Framework\Matematica\IdLib`. Nessun globale.

## Decisioni

- **Testo gia' formattato**: i `fmt` e i varargs del C++ non si portano; i chiamanti passano un `AnsiString` senza NUL. `Limit` (`TD3MessageText`) taglia a 4095 come `idStr::vsnPrintf` in un buffer da 4096; `Printf` taglia come `VPrintf` (4094 meno il prefisso del tempo, poi `\n`, e dice "truncated" a `Sys_Printf`).
- **Senza renderer ogni `Error` e' fatale**: `renderSystem->IsOpenGLRunning()` e' `ID3CommonRenderState`; un programma senza finestra deve dichiarare cosa vuole (se vuole le cadute `ERP_DROP` il suo stato risponde vero). La parita' prova entrambi i rami (`errors.scn` con renderer, `errors_nogl.scn` senza).
- **`Sys_Quit` e `Sys_Error` non tornano** nel motore: nei test il finto solleva `ETestExit`; il codice dopo la chiamata e' quello del C++ (che non viene eseguito).
- **Proprieta'**: `TD3CommonHost` possiede tutto; stampante, gestore degli errori e riga di comando sono contati (interfacce) e il gestore degli errori e' un `[weak]` nella stampante (il ciclo stampante - errori e' chiuso da `SetFatalErrorSink`). Non usare le parti dopo aver liberato il `TD3CommonHost`.
- **Diario**: un evento occupa 20 byte (4 interi + 4 byte del puntatore, scritti a 0: il C++ scrive il puntatore vero, 4 byte solo a 32 bit); un diario del C++ a 32 bit si rilegge, ma il contrario non e' provato.
- **`std::sort`/`qsort`**: la lista degli avvisi usa `idStr::Icmp`; i duplicati che differiscono solo per le maiuscole possono uscire in qualunque ordine (anche il `qsort` del C++ non e' stabile): non ci sono nei golden.

## Difetti del C++ conservati

- `idEventLoop::Init` dice "Couldn't open journal files" **anche quando non si e' chiesto il diario** (com_journal 0: i due file sono nulli): `events_journal_missing.scn`.
- `common->StartupVariable( "journal", false )` imposta una cvar `journal`, ma la cvar dell'event loop si chiama `com_journal`: la riga di comando `+set journal 1` non attiva il diario. Il composition root deve dare a `ID3StartupVariables`/`ID3JournalSettings` la stessa cvar se lo vuole.
- `ParseCommandLine` non azzera gli slot (un secondo `ParseCommandLine` aggiunge ai vecchi) e con piu' di 32 righe scrive fuori dall'array: qui `ED3HostException`.
- `VPrintf` salta tutto se `cvarSystem` non e' inizializzato (la stampa si perde); `DWarning` no.

## Parita' col C++ (Win32 e Win64)

`Tools\Verifica\255\Build-Harness.ps1` costruisce con `bcc32c` (nella cartella temporanea, mai nel repository): il vero **`EventLoop.cpp`**, il vero idlib e i **corpi veri** delle funzioni di `Common.cpp` **tagliati dal sorgente al momento della costruzione** (`BeginRedirect` ... `AddStartupCommands`; due blocchi `#ifdef _WIN32` tolti: il messaggio di finestra per gli editor e Notepad; `asctime` e' fisso). `Common.cpp` intero non si compila: tira dentro il motore. I finti del motore (`precompiled.h`, `harness.cpp`) scrivono ogni chiamata; 18 scenari in `Tests\Data\D3Host\scenarios` danno `Tests\Data\D3Host\golden` (3181 righe: stampa, troncamento, avvisi con il tetto di 256, errori con renderer / senza / `fs_copyfiles` / ricorsione / tempesta / editor, file di log, riga di comando, modo strumenti, eventi, eventi inseriti, diario). Il test `TTestD3HostParity` rifa gli stessi scenari sulle classi Delphi (`DelphiDoom.Tests.D3Host.Scenario` interpreta gli stessi comandi sul `TD3FakeWorld`) e confronta riga per riga. **Senza risposta del C++** (dichiarato): la localizzazione, `WriteConfigToFile`, `InitTool` (non portati; `Quit`, `Init`, `Frame`, `Async` e `InitGame` hanno ora il secondo harness, sotto); il formato del diario con un puntatore a 64 bit.

Test: `Tests\DelphiDoom.Tests.D3Host` (27 test: 18 scenari di parita' e 9 sulle classi), `Tools\build.bat Tests\DelphiDoom.Tests.D3Host Release both`.

## Fasi 2a-2c e 5c (ondata 10, 2026-11-17)

Unit nuove (una classe per unit, licenza GPL v3 o successiva con gli Additional Terms, tranne `Session`, `Session.Intf` e i test: GPL v2 o successiva, scritte da zero):

| C++ | Pascal |
|---|---|
| `keyNum_t`, `usercmd_t`, `usercmdButton_t`, `userCmdStrings[]`, `keynames[]` | `Input.Types` (costanti `K_*`, `UB_*`, `TD3Usercmd`, le tabelle) |
| `StringToKeyNum`, `KeyNumToString`, `ArgCompletion_KeyName` | `TD3KeyNames` (`KeyNames`) |
| `idKeyInput` (stati dei tasti, `bind`, `unbind`, `unbindall`, `bindunbindtwo`, `listBinds`, `WriteBindings`, `KeysFromBinding`, anello dei trucchi) | `TD3KeyInput` (`KeyInput`) |
| `idEditField` (senza `Draw`) | `TD3EditField` (`EditField`; `Assign` copia tutto, anche il completamento) |
| `idUsercmdGenLocal` (senza `Sys_Poll*`: dispositivi dietro `ID3InputDevices`) | `TD3UsercmdGen` (`UsercmdGen`) |
| `idConsoleLocal` (senza `Draw*`, `LoadGraphics`, `SCR_Draw*`) | `TD3Console` (`Console`) |
| `idCommonLocal::Init`, `Shutdown`, `InitGame`, `ShutdownGame`, `Frame`, `GUIFrame`, `SingleAsyncTic`, `Async`, `Quit` | `TD3Lifecycle` (`Lifecycle`, contratti in `Lifecycle.Intf`) |
| `idSessionLocal` | **non portata**: `TD3Session` (`Session`, `Session.Intf`) e' una sessione minima scritta da zero (nessuna mappa o una mappa in corso, `Map`/`Stop`, un fotogramma di gioco per ogni `Frame`). Il solo pezzo portato e' la lettura di `sessionCommand` di `RunGameTic`: `TD3SessionCommand` (`SessionCommand`, GPL v3), che `Frame` esegue se riceve un `ID3SessionCommandSource` |

Contratti: `Input.Intf` (`ID3KeyStates`, `ID3KeyBindingExecutor`, `ID3UsercmdActions`, `ID3UsercmdControl`, `ID3KeyText`, `ID3CVarServices`, `ID3CVarValues`, `ID3Clipboard`, `ID3InputDevices`, `ID3AsyncState`, `ID3DebugOutput`, `ID3UsercmdGenerator`, `ID3ConsolePlatform`, `ID3EventClock`, `ID3ScreenUpdater`), `Lifecycle.Intf` (`ID3Subsystem`, `ID3ConsoleControl`, `ID3SessionLifecycle`, `ID3SoundSystem`, `ID3AsyncNetwork`, `ID3FileSystemSetup`, `ID3EventLoopControl`, `ID3SystemLifecycle`, `ID3CommandLineControl`, `ID3WarningControl`, `ID3LogFileControl`, `ID3StartupSteps`, `ID3FrameSteps`), `Intf` (nuovi `ID3ErrorReporter`, `ID3WarningSink`). Comandi e completamento passano da `ICmdCommands`/`ICmdBuffer` di `Framework\Base\Console`; `TD3CommonState` ha ora `TicNumber`, `FrameTime`, `FrameNumber` e i tempi di `com_speeds`. `TD3Printer`, `TD3CommandLine` implementano anche `ID3LogFileControl` e `ID3CommandLineControl`; `TD3KeyInput` e `TD3Console` implementano `ID3Subsystem` e `ID3ConsoleControl`.

Decisioni:

- **Il ciclo di vita parla solo per interfacce**: i sistemi che il C++ chiama come globali (`cmdSystem->Init`, `soundSystem`, `declManager`, `renderSystem`...) sono `ID3Subsystem` o interfacce piccole nel record `TD3LifecycleServices`; i passi che non si portano (`InitSIMD`, `InitCommands`, `InitRenderSystem`, `LoadGameDLL`, `SetMachineSpec`, `PrintLoadingMessage`, `WriteConfiguration`) sono `ID3StartupSteps`/`ID3FrameSteps`. Il programma Doom3 dovra' dare adattatori (per esempio da `TD3Diagnostics` e `TD3EventLoop`, che non sono contati, a `ID3WarningControl` e `ID3EventLoopControl`): non scritti.
- **Cicli di proprieta'**: `TD3KeyInput` tiene lo usercmd con `[weak]` (`SetUsercmd`); l'ordine di costruzione e' tasti, usercmd, `SetUsercmd`. Il `TD3Lifecycle` implementa `ID3CommonLifecycle` (per `TD3ErrorHandler`): la fabbrica che lo collega non c'e' ancora (il test li compone a mano).
- **Statici del C++ diventati campi**: storia del mouse e contatore (`MouseMove`), `lastTicMsec`, `com_asyncStats`, anello dei trucchi, modo overstrike (sopravvivono a `Shutdown`/`Init` dei tasti).
- **`char` con segno**: il compilatore dell'originale (bcc32c) lo ha con segno; sono conservati con `ShortInt(Byte(...))` il confine di parola della stampa della console, il taglio dei blank finali di `Dump` (un `é` finale sparisce; il salto delle righe vuote invece guarda `& 0xFF`) e `Paste` (un byte alto arriva negativo, `< 32`, e viene scartato). Il confronto `text[...] <= ' '` della console e' sulla cella intera (colore compreso): dopo qualsiasi testo colorato non e' mai vero.
- **Angoli**: `ANGLE2SHORT` e' `Round` (pari) del `Double` portato a `Single`; a Win32 e Win64 i 15 scenari sono uguali al C++ (x87) senza tolleranze.
- **`GetUserCommandName` sull'ultimo indice** (il terminatore della tabella) da' `NULL` nel C++: qui stringa vuota (il pilota stampa la stessa cosa). `BindingFromKey` ha un `out AFound` dove il C++ da' `NULL`. Il `Shutdown` non chiama `DumpWarnings` (e' sotto `#ifdef DEBUG`).
- `LoadGraphics` e tutti i `Draw*` della console e `idEditField::Draw` non sono portati (renderer).

Difetti del C++ conservati: `Print` della console lascia `y` della riga a inizio ciclo anche dopo un `Linefeed` dentro il ciclo del tab; la console non azzera il testo in `Init` (solo `Clear`); `idKeyInput::Key` per `UB_IMPULSE62` e `63` non imposta l'impulso; `MouseMove` non azzera `strafeMx` dopo un delta enorme; `GetUserCommandName( NUM_USER_COMMANDS - 1 )` e' `NULL`.

## Parita' col C++ del secondo harness (Win32 e Win64)

`Tools\Verifica\255\Build-Harness-Host.ps1` (dopo `Build-Harness.ps1` con lo stesso `-Work`, che compila idlib): compila con `bcc32c` il **vero** `KeyInput.cpp`, il vero `EditField.cpp` senza `Draw`, il vero `UsercmdGen.cpp` e i **corpi veri** (tagliati dal sorgente al momento della costruzione) di `Console.cpp` (tutto cio' che non disegna) e di `Common.cpp` (`Init`...`Quit`), con `precompiled_host.h`, `host_common_local.h` e `harness_host.cpp` (finti che scrivono ogni chiamata; la testata del driver elenca i comandi). 15 scenari in `Tests\Data\D3Host\scenarios_host` danno `golden_host` (3648 righe): nomi dei tasti, associazioni, stati e trucchi, modifica e completamento del campo, usercmd da tastiera/mouse/vari (angoli non nulli, smoothing, strafe, run/crouch/zoom a scatto, impulsi, buffer di 64), console (stampa, eventi, storia, scroll, dump, frazione), avvio, fotogramma (con `fail <punto>` per i rami di eccezione), chiusura. `TTestD3HostHostParity` rifa gli stessi scenari con `THostScenarioRunner` (`Tests\Source\DelphiDoom.Tests.D3Host.HostScenario`, finti in `HostWorld`) e confronta riga per riga: **zero differenze, nessuna tolleranza**. Trappole dell'harness (bcc32c): un'eccezione C++ che non e' `idException` che attraversa una funzione con `try` (`Frame`) manda in crash il processo: le chiamate che non tornano (`Sys_Quit`, `Sys_Error`, `FatalError`) escono con `longjmp` da una funzione senza `try`; un inline degli oggetti di idlib (`OpenExplicitFileRead`) o una funzione di `Heap.cpp` (`Mem_EnableLeakTest`) con lo stesso nome del finto vince sul finto al collegamento: `#define` che li rinominano. **Senza risposta del C++** (dichiarato): `Draw*`, `LoadGraphics`, tutto `idSessionLocal`, la sessione minima, `InitSIMD`, `InitCommands`, `WriteConfiguration` (finti tracciati) e `UsercmdInterrupt` con piu' thread.

## Ingresso registrato e input del sistema (T13, 2026-12-24)

| C++ | Pascal |
|---|---|
| `Sys_QueEvent`, `Sys_GetEvent`, l'anello di `MAX_QUED_EVENTS` (`win_main.cpp`); i buffer di `DINPUT_BUFFERSIZE` letti da `Sys_Poll*`/`Sys_Return*`/`Sys_End*` e gli eventi di `Sys_QueMouseEvents` (`win_input.cpp`) | `TD3SystemInput` (`SystemInput`, GPL v3): `ID3InputDevices`, `ID3EventSource` e `ID3SystemEvents` (`GenerateEvents` = la parte di `Sys_GenerateEvents` che legge i dispositivi) sopra una sorgente iniettata |
| (non c'e': le demo di Doom 3 registrano gli usercmd) | `TD3InputEventFile` (`InputEventFile`, testo di un file di eventi registrati), `TD3RecordedInput` (`RecordedInput`, la sorgente che li da' fotogramma per fotogramma); contratti `ID3InputFeed` (`InputFeed.Intf`), `ID3SystemEvents` (`SystemEvents.Intf`), tipi in `InputFeed.Types`. GPL v2 |

- **File degli eventi**: una riga per evento, `<fotogramma> key <nome> down|up`, `char <codice>`, `mouse <dx> <dy>`, `button <1..8> down|up`, `wheel <scatti>`; `#` commenta; i nomi dei tasti sono quelli di `bind` (`StringToKeyNum`: una lettera e' minuscola); i fotogrammi non tornano indietro; una riga sbagliata e' `ED3HostException` con il numero. Il fotogramma e' quello del programma (1 = il primo `Frame`, che esegue i `+` della riga di comando): `GenerateEvents` chiede `com_frameNumber + 1`; un fotogramma non chiesto non si perde (i suoi eventi arrivano col successivo).
- **Ogni evento va nei due canali**, come fanno la finestra e DirectInput: un tasto e' un dato della tastiera e `SE_KEY`; un moto un dato per asse e `SE_MOUSE` per asse; un pulsante `M_ACTIONn` e `SE_KEY K_MOUSEn`; la rotella `M_DELTAZ` e `SE_KEY` giu'/su per scatto; un carattere solo `SE_CHAR`. **Scostamenti dichiarati**: tutti gli `SE_*` entrano nella coda in `GenerateEvents` (in Win32 quelli del mouse quando il generatore interroga il mouse, e `ctrl`/`alt`/`print screen` da DirectInput invece che dalla finestra: cambia solo l'ordine rispetto agli altri eventi dello stesso fotogramma); un buffer che supera 256 dati si scarta al poll successivo (`DI_BUFFEROVERFLOW`); la coda piena toglie il piu' vecchio e stampa `Sys_QueEvent: overflow`.
- **Parita' sul C++ vero** (secondo harness, `Build-Harness-Host.ps1`): scenario `usercmd_recorded` (648 righe; il harness ha ora 16 scenari, 4274 righe): un `.cfg` scritto per il repository nella sintassi di `default.cfg` (`Tests\Data\D3Host\input\bindings.cfg`: commenti, virgolette, tab, `unbindall`, un `bind` a un comando, una riga `seta` che non e' un comando dei tasti) eseguito riga per riga con il vero `KeyInput.cpp`, poi 31 eventi registrati (`input\recorded.events`: avanti, corsa, attacco, mouse, rotella, impulso, salto, accovacciarsi, zoom, `_left`, `_mlook`, un tasto non associato) dati 26 tic col percorso asincrono (`UsercmdInterrupt` + `TicCmd`) e 26 col diretto (`GetDirectUsercmd`) al vero `UsercmdGen.cpp`. Comandi nuovi del driver: `cfgexec`, `evload`, `evtic` (stampa gli `SE_*` come `SEV`): nel C++ l'espansione degli eventi e' scritta nel driver seguendo `win_input.cpp`/`win_wndproc.cpp`, nel Delphi passa da `TD3InputEventFile`, `TD3RecordedInput` e `TD3SystemInput` (`THostScenarioRunner`). **Zero differenze, nessuna tolleranza, a Win32 e Win64**; i 15 golden di prima non cambiano.
- Test: `D3Host.InputEventFile` (11), `D3Host.RecordedInput` (3), `D3Host.SystemInput` (9), un caso in piu' in `D3Host.HostParity`; nel progetto anche quelli di `IdTech4\Doom3` (`Doom3.Input` 7, `Doom3.SessionUsercmds` 3, `Doom3.WindowsKeyMap` 14, `Doom3.WindowsInputFeed` 6): `Tests.D3Host` 719 (54 nuovi), verdi a Win32 e Win64.

## Prova senza dati (fase 5c)

`Tests\Source\DelphiDoom.Tests.D3Host.Proof.pas` (2 test): una mappa `.map` generata nel test (3 entita'), le dichiarazioni `entityDef` in memoria (`TDeclMemorySource`, cartella `def` registrata come fa il gioco), uno script `void main()` con `sys.wait` e chiamate a eventi di entita' (`TDoomScriptTestRig`): il comando `Map` di `TD3Session` carica tutto e avvia `main`; il ciclo (`Async` + `Frame`) fa girare i fotogrammi dello script, `main` finisce dopo l'attesa. **Nessun golden del C++**: i pezzi hanno la loro parita' (MapFile, Decl, DoomScript, questo harness) e qui si prova che lavorano insieme; con i dati veri (`pak000.pk4`) solo l'utente puo' provare. Il progetto di test ha ora nel percorso delle unit `DoomScript`, `MapFile`, `Decl`, `Collision`, `Scanner`, `Geometry`, `Imaging`, `Logging`, `Wad`.

Test: `Tests\DelphiDoom.Tests.D3Host` (44: 18 + 15 scenari di parita', 9 sulle classi, 2 della prova), `Tools\build.bat Tests\DelphiDoom.Tests.D3Host Release both`.

## Cosa resta (vedi il censimento)

**Ondata 18**: il programma e il composition root esistono (`IdTech4\Doom3`); il testo che segue descrive il lavoro che chiedevano, di cui restano `idSessionLocal`, rete, suono e renderer.

Il programma `Doom3` (fase 3): composition root che costruisca `TD3LifecycleServices` con adattatori su `Framework\Base\Console` (`TIdTech4Console`: cmd e cvar), `Framework\Formati\Wad` (file system, `ID3FileSystemSetup`), `IdTech4\Decl`, `Framework\Base\Clock`, il registro dei tasti da `ID3InputDevices` e un adattatore per `TD3Diagnostics`/`TD3EventLoop`; registrare i cvar di `D3_USERCMD_CVARS`, `con_speed`, `com_*` e `net_serverDedicated`; `idSessionLocal` vera (menu, `MapLoad`, `ExecuteMapChange`, salvataggi, demo), `idAsyncNetwork`, il suono, il renderer e il gioco (fase 4: entita', fisica, giocatore, IA) con gli eventi di mondo di `idThread` (5a, 5b). Senza il gioco un eseguibile parte, esegue `Init` e un ciclo di fotogrammi senza entita'.

## Menu della sessione (T14, 2026-12-24, #255)

`TD3SessionMenu` (`SessionMenu`, GPL v3, port di `framework\Session_menu.cpp` e delle parti di menu di `Session.cpp`) e i contratti di `SessionMenu.Intf` (GPL v2: `ID3SessionGui`, `ID3SessionGuis`, `ID3SessionScreen`, `ID3SessionSounds`, `ID3SessionMenuHost`, `ID3SessionMenu`). `TD3Session` (ancora scritta da zero) riceve il menu con `AttachMenu`; senza menu fa esattamente quello di prima.

| C++ | Pascal |
|---|---|
| `StartMenu`, `SetGUI`, `ExitMenu`, `SetSaveGameGuiVars` (lista vuota), `SetMainMenuGuiVars`, `SetMainMenuSkin` | `TD3SessionMenu.StartMenu`, `SetGui`, `ExitMenu`, ... |
| `HandleMainMenuCommands` (`startGame` con `g_skill` dallo stato `skill`, `quit`, `close`, `play`, `music`, `exec`, `resetdefaults`, `loadBinds`, `systemCvars`, `chatdone`), `HandleIntroMenuCommands`, `HandleInGameCommands`, `DispatchCommand`, `MenuEvent`, `GuiFrameEvents` | stessi nomi |
| il ramo di `ProcessEvent` dei menu (ESC senza gui: `game->HandleESC` poi `StartMenu`; ogni evento alla gui attiva) | `ProcessEvent` (falso se non lo prende: console e `ExecKeyBinding` in partita non sono del menu) |
| `Draw` (gui di caricamento, gui attiva senza `gameDraw`, gioco, console) dentro `UpdateScreen` | `UpdateScreen` (`ID3SessionScreen.BeginFrame`/`EndFrame` col tipo di disegno) |
| `LoadLoadingGui`, `insideExecuteMapChange`, il ciclo di `map_loading` da 0 a 1 per 0,05 (`Single`, 20 disegni) | `BeginMapChange`, `FinishMapChange`, `EndMapChange`, chiamati da `TD3Session.Map` |
| `MoveToNewMap` (`SetGUI( NULL )` dopo il caricamento), `Stop` (`SetGUI( NULL )`), `Session_Disconnect_f` | `TD3Session.Map`, `Stop`, `Disconnect`; il comando di gioco `disconnect` va al menu |
| `Frame`: niente tic di gioco con una gui attiva | `TD3Session.Frame` |

- **Differenze volute**: le gui si leggono alla prima richiesta (mainmenu e intro al primo `StartMenu`; l'originale in `Init`), cosi' una corsa con `+map` non paga i 700 KB di `mainmenu.gui`; `common->GUIFrame( false, false )` dopo `startGame` e' un solo `UpdateScreen` (nel C++ non gira nessun tic, `lastGameTic` e' `com_ticNumber`); i comandi dei salvataggi sono presi e non fanno nulla; i comandi di rete e opzioni con argomento consumano l'argomento; nessun `PacifierUpdate` (nel C++ porta `map_loading` ai byte letti durante il caricamento, anche oltre 1, e allora il ciclo finale non disegna nulla): qui il ciclo disegna sempre 20 volte.
- **Residui** (non portati, da fare): ~~salvataggi e caricamenti del menu (`HandleSaveGameMenuCommand`, `SetSaveGameGuiVars` con la lista)~~ portati il 2026-12-27 (sezione "Salvataggi del menu"); ~~autosave di `MoveToNewMap`, `LoadGame` dell'autosave~~ portati il 2026-12-26, sezione sotto), opzioni (video, suono, `bind`/`clearBind`, `mpSkin`, `loadMod`, `exec cvar_restart`), multigiocatore e server, CD key, `MessageBox`/`guiMsg`, `takeNotes`, ~~menu di riavvio dopo `died` (`guiRestartMenu`)~~ (portato il 2026-12-26, sezione sotto), `guiGameOver`, `guiTest`, le wipe (`StartWipe`, `CompleteWipe`, `ShowLoadingGui`), `game->HandleMainMenuCommands` e `HandleGuiCommands` (gui del gioco), la console (`console->Close`, `ProcessEvent` della console), il mondo del suono dei menu (solo contato).
- **Parita'**: **nessun golden del C++, ma e' isolabile** (residuo): il dispatcher (`HandleMainMenuCommands`, `HandleIntroMenuCommands`, `HandleInGameCommands`, `DispatchCommand`, `MenuEvent`, `GuiFrameEvents`, `StartMenu`, `SetGUI`, `ExitMenu`) si puo' compilare con la ricetta di `Build-Harness-Host.ps1` (corpi veri tagliati dal sorgente, finti di `idUserInterface`, `cvarSystem`, `cmdSystem`, `menuSoundWorld` che scrivono ogni chiamata): non fatto in T14. Gli attesi dei test sono ricavati a mano dal sorgente; la gui di `IdTech4\Gui` ha la sua parita'. Ritorni del C++ conservati: `LANConnect`, `startMultiplayer` e `inetConnect` con un indirizzo chiudono il testo (`return`), `quit` anche; `play` con un nome di un carattere lo legge come canale. Test `D3Host.SessionMenu` (17, su finti `SessionGuiFake` e `SessionWorld`) e, in `IdTech4\Doom3`, `Doom3.SessionGuis` (4, gui scritte per il test sulla libreria vera) e `Doom3.ScriptedEvents` (11).

## Morte, menu di riavvio e autosave (2026-12-26, #255)

| C++ | Pascal |
|---|---|
| il ramo `died` di `idSessionLocal::RunGameTic` (`UnloadMap`, `SetGUI( guiRestartMenu )`) | `TD3Session.ExecuteGameCommand` (azione `saDied` di `TD3SessionCommand`), `ID3SessionMenu.ShowRestartMenu` (`TD3SessionMenu`: `guis/restart.gui` letta alla prima volta, `SetSaveGameGuiVars` in `SetGui`) |
| `HandleRestartMenuCommands` (`restart`, `quit`, `exec` in coda, `play` sul mondo del suono del gioco, i comandi dei salvataggi presi) e il suo ramo in `DispatchCommand` | `TD3SessionMenu.HandleRestartMenuCommands`; `ID3SessionMenuHost.RestartMap`, `ID3SessionSounds.PlayGameShader` |
| `MoveToNewMap` (`ExecuteMapChange`, autosave se non `devmap`, `SetGUI( NULL )`), `LoadGame` (la mappa di nuovo, il salvataggio, nessun autosave), il `restart` (`LoadGame( GetAutoSaveName( si_map ) )` o `MoveToNewMap( si_map )`) | `TD3Session.Map( nome, devmap )`, `RestartMap`, `ServerMap` (`si_map`, resta dopo lo scarico); il `devmap` arriva da `TD3SessionCommand.DevMap` |
| `mapSpawnData.persistentPlayerInfo` che `MoveToNewMap` non svuota | `ID3MapReloader` (`Session.Intf`): `TD3MapChange.ReloadMap` (`IdTech4\D3Game`) rida' al giocatore le info con cui la mappa era iniziata; `TD3EngineLinks` lo inoltra |
| `SaveGame`, `GetAutoSaveName`, `ScrubSaveGameFileName`, il file di `LoadGame` | `ID3SessionSaves` (`Session.Intf`), implementata in `IdTech4\Doom3` da `TD3SessionSaves` (GPL v3) |

- **Sessione ancora scritta da zero** (GPL v2): segue l'ordine del C++ senza il suo codice; `TD3Session` non conosce i salvataggi (`AttachSaves`). Senza menu `died` ferma la sessione come prima; con il menu la mappa e' scaricata, la sessione e' `ssIdle` e la gui attiva e' `restart.gui`: `Doom3 -headless` stampa ancora `session command: died` e la riga di fine ed esce con 0.
- **Diverso dal C++ (dichiarato)**: ~~il file dell'autosave non ha la testata~~ (dal 2026-12-27 la testata, la descrizione e il `LoadGame` dei salvataggi del menu ci sono: sezione "Salvataggi del menu"); ~~niente schermata di un salvataggio a mano~~ (dal 2026-12-27 con `-record` e `-glwindow`, #297: `IdTech4\Doom3\CLAUDE.md`), niente pausa del suono, spazio libero. `-loadgame` del programma passa da `+map`, quindi scrive l'autosave dopo il restore (il C++ non salva in `LoadGame`).
- **Test**: `D3Host.Session` (6, nuovi: `died` con e senza menu, autosave e `devmap`, riavvio con e senza autosave, riavvio senza mappa), `D3Host.SessionMenu` (+3: comandi del menu di riavvio, `quit`, gui mancante), `D3Game.SessionCommands` (il caso `morto` ha l'azione 3), `D3Game.MapChange` (+1 `ReloadMap`), `Doom3.SessionSaves` (7), e la partita sui dati veri `D3Game.RealPlay` (`IdTech4\D3Game\CLAUDE.md`, sezione "Una partita vera").
- **`TD3Session.MapLoads`** (2026-12-27): le mappe caricate (`ExecuteMapChange` riuscito: `+map`, livello dopo, riavvio
  della stessa mappa); `died` non conta. Lo usa `TD3MapBackend` di `IdTech4\Doom3` per rifare il renderer sul mondo
  della mappa nuova (il nome non basta: il riavvio ricarica la stessa). Test `D3Host.Session` +1 (7).

## Salvataggi del menu (2026-12-27, #255)

| C++ | Pascal |
|---|---|
| `GetSaveGameList`, `SetSaveGameGuiVars` (con l'elenco), `HandleSaveGameMenuCommand` (`loadGame`, `saveGame` con i controlli di sovrascrittura, `deleteGame`, `updateSaveGameInfo`) | `TD3SessionMenu` (`GetSaveGameList`, `SetSaveGameGuiVars`, `SaveGameCommand`, `DeleteGameCommand`, `UpdateSaveGameInfoCommand`; `LoadGameList`) sui file di `ID3SessionSaveFiles` (`SessionMenu.Intf`, campo `SaveFiles` di `TD3SessionMenuServices`: nil = elenco vuoto come prima) |
| `ScrubSaveGameFileName`, `idStr::StripFileExtension` | `TD3SaveGameNames` (`SaveGameNames`, GPL v3), che anche `TD3SessionSaves` di `IdTech4\Doom3` usa |
| `idSessionLocal::SaveGame( name )` e `LoadGame( name )` chiesti dal menu | `ID3SessionMenuHost.SaveGame`/`LoadGame` -> `TD3Session.SaveGame` (solo in partita, non autosave) e `TD3Session.LoadGame` (pubblica) |
| la testata di `LoadGame` (mappa, versione, info del giocatore) | `ID3SessionSaves.OpenSaveGame` (sostituisce `CanLoadGame`); `SaveGame` riceve la mappa della sessione (`si_map`) per la testata |

- **La mappa del caricamento viene dalla testata**, non da `ServerMap`: un caricamento dal menu principale a freddo
  funziona. Una versione che non si ripristina (diversa da 17 e 16) carica solo la mappa con le info del giocatore della
  testata (`GameLoads` non conta). Il riavvio del menu di riavvio passa dalla stessa strada (un solo formato del file).
- **Conservati del C++**: l'ordine dal piu' recente (`idListSaveGameCompare`); il token `tok` riletto (una descrizione di
  due righe conta come autosave nel controllo di sovrascrittura: la seconda riga resta nel token); `saveGame 1` salta il
  controllo e l'argomento si consuma solo con un nome; `Left( -1 )` di una data senza tabulazione. **Diversi
  (dichiarati)**: due salvataggi dello stesso secondo tengono l'ordine del file system (il `qsort` del C++ lo lascia
  indefinito); un comando dopo `loadGame` nello stesso testo non tocca la gui (nel C++ `guiActive` e' NULL); le immagini
  della schermata non si ricaricano; `fs_game` non filtra l'elenco; il messaggio "Not playing a game." della sessione non
  si stampa.
- **Difetto corretto**: `ScrubSaveGameFileName` toglieva come colore solo `^` seguito da una cifra e cercava l'estensione
  solo dopo l'ultima `/`; ora come `idStr::RemoveColors` (qualunque carattere diverso dallo spazio) e
  `StripFileExtension` (l'ultimo punto ovunque). Test `Doom3.SessionSaves` (`^aColor one`, `a.b/c`), falliva prima.
- **Test**: `D3Host.SessionMenuSaves` (12, finto `TFakeSessionSaveFiles`), `D3Host.Session` +4 (11: la mappa della
  testata, la versione diversa, il salvataggio che non si apre, il salvataggio solo in partita). Nessun golden del C++.
- **Comandi `saveGame`/`loadGame` (2026-12-27, #297)**: `ID3SessionGames` (`Session.Intf`: `SaveGame`/`LoadGame` per
  nome), implementata da `TD3Session`; i comandi (`TD3SaveGameCommands`) stanno in `IdTech4\Doom3` (sezione
  "Comandi `saveGame` e `loadGame`" del suo `CLAUDE.md`).

## La console nel programma (2026-12-27, #298)

- `TD3Console.Locked` (`ID_CONSOLE_LOCK`): con la console chiusa e `com_allowConsole` spenta il tasto la apre solo con Ctrl e Alt tenuti, come una build Release di Windows; spento per default (le build del harness: `D3Host.HostParity` non cambia). `TD3Console` include ora `DelphiDoom.D3Host.inc` (regola S03).
- `TD3Session.MenuActive` (`guiActive`): `TD3EngineLinks` di `IdTech4\Doom3` lo usa per l'ESC di `idSessionLocal::ProcessEvent` (la console si chiude prima del menu).
- `TD3SessionMenuServices.ConsoleActive` (`console->Active()`): `GuiFrameEvents` inibisce lo usercmd anche a console aperta; nil = nessuna console (come prima).
- Il collegamento al motore (`TD3EngineConsole`, `TD3ConsoleServices`, l'ordine degli eventi) e' in `IdTech4\Doom3\CLAUDE.md`, sezione "Console del motore".
