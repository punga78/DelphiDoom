# IdTech4\Doom3 — note per Claude

Issue #255, fase 3 di `docs\DOOM3_CENSIMENTO.md`: il programma `Doom3 -headless` e il composition root del motore.
Uso e codici di uscita: [README.md](README.md). Il composition root del **gioco** sta nella libreria
(`IdTech4\D3Game`, `TD3GameComposition`).

## Unit (una classe per unit, `DelphiDoom.Doom3.*`)

| Unit | Ruolo |
|---|---|
| `Engine` (`TD3Engine`) | composition root: console, file system, `idCommon`, tasti, usercmd, sessione, `TD3LifecycleServices` |
| `Application` (`TD3HeadlessApplication`) | opzioni, fotogrammi, riepilogo, codici di uscita |
| `AICombatSummary`, `DeadActorsSummary` | righe in coda al riepilogo per le IA con un nemico e per le IA morte (nessuna riga senza) |
| `EngineSteps` | `ID3StartupSteps`: cvar, comandi `map` (`Session_Map_f`) e `damage` (`Cmd_Damage_f`, del gioco: `TD3DamageCommand`), `script`, `give` (`TD3GiveCommand`), `testUsercmd` (aiuto di prova, `TD3TestUsercmds`) e `testDamage` (aiuto di prova, `TD3TestDamageCommand`: il danno a un giunto), `notarget` (`TD3NotargetCommand`, `Cmd_Notarget_f`), `trigger` (`TD3TriggerCommand`, `Cmd_Trigger_f`), crea e libera il gioco (`LoadGameDLL`) |
| `Files`, `EngineFile` | `Framework\Formati\Wad` dietro `IIdLibFileSystem`, `ID3CommonFileSystem`, `ID3FileSystemSetup` |
| `CVars` | `ICVarSystem` dietro i contratti dei cvar di `D3Host`; registra i cvar del motore |
| `ProcessSystem` | le `Sys_*`: `Quit`/`Error` sollevano `ED3ProgramExit` |
| `HeadlessStubs` | tutto cio' che non c'e' (renderer, rete, tastiera, mouse, interfacce) |
| `EngineSound`, `SoundLog`, `SoundFiles` | `soundSystem` di `IdTech4\D3Sound` (`ID3SoundSystem` del ciclo di vita): cache dei campioni nata con il motore sui file del motore chiesti a ogni lettura (`TD3SoundFiles`), data come catalogo al gestore delle dichiarazioni (`TD3DeclSubsystem.UseSampleCatalog`: un `.sndshd` letto carica i suoi campioni come nel C++); mondo dato al gioco in `LoadGameDLL`; dispositivi: contatore (`TD3NullSoundOutput`) e impronta (`TD3DigestSoundOutput`) sempre, WAV con `-soundrecord`, scheda audio con `-sound` (`TD3EngineEnvironment.SoundDevice`, che solo `Doom3.dpr` da': `TGameHostFactory.CreatePcmOutput`); il tempo del mixaggio avanza di 16 ms per tic; la cache vive fino al distruttore del motore (dopo il gioco e le dichiarazioni) |
| `EngineLinks`, `EngineLog`, `HostControls`, `ConsoleSubsystem`, `DeclSubsystem`, `Types` | collegamenti tardivi e adattatori piccoli |
| `RenderSummary` (`TD3RenderSummary`), `Md5RenderModels` (`TD3Md5RenderModels`, GPL v3) | riepilogo del rendering (fase 8, quinta fetta): 8 viste dall'occhio del giocatore nel mondo di rendering del gioco, che `TD3RenderPresenter` di `D3Game` riempie a ogni fotogramma (`Present`); conteggi di superfici di luce e ombre con la geometria, luci proiettate, di nebbia e di fusione. `TD3Md5RenderModels` da' al gioco i modelli di rendering degli MD5 (`ID3RenderModels`, chiave `NativeInt` dell'indirizzo della mesh). La sonda della quarta fetta (`RenderProbe`) non c'e' piu' |
| `RenderBackend` (`TD3RenderBackend`, GPL v3), `RecordApplication` (`TD3RecordApplication`), `GlWindowApplication` (`TD3GlWindowApplication`), `Render.CommandLine`, `FrameCallCounter`, `RecordedFrame.Types`, `RenderReport`, `BackendLog`, `NullWindow`, `Render.GlWindow` | il backend ARB2 sul gioco (fetta 9 di `docs\DOOM3_BACKEND_ARB2.md`, 2026-12-23): `TD3RenderBackend` fa il `TD3BackendRenderer` di `IdTech4\D3Backend` sui file del gioco (immagini, programmi, cinematiche RoQ), sulle dichiarazioni e sul mondo di rendering, e disegna la vista del giocatore o le 8 viste del riepilogo; `-record` (dispositivo che registra, `TD3FrameCallCounter` davanti a `TGlCallRecorder`) e `-glwindow` (`TD3GlDevice` nella finestra di `TD3RenderGlWindow`, nominata **solo da `Doom3.dpr`**: `ID3GlContext` di `D3Backend` iniettato con una factory) |
| `MapBackend` (`TD3MapBackend`, GPL v3), `EventsFile` (`TD3EventsFile`), `SessionMapsLine` (`TD3SessionMapsLine`) | partita che continua fuori dal gioco (2026-12-27): il backend di `-record` e `-glwindow` rifatto a ogni mappa caricata (`TD3Session.MapLoads`; il vecchio da' indietro le texture con `TD3BackendRenderer.PurgeImages`), il file di `-events` per i tre programmi, la riga `session maps:`; `TD3GlWindowApplication` riceve anche la fabbrica del dispositivo (`Doom3.dpr` da' `TD3GlDevice`, i test `TD3RecordingGlDevice`) |
| `GuiSystem` (`TD3GuiSystem`), `GuiDrawing`, `GuiDrawing.Types`, `GuiMaterial`, `GuiMaterials`, `GuiTables`, `GuiLanguage`, `GuiLog`, `RenderGuiAdapter`, `SceneObserver` | gui disegnate nel riepilogo (2026-12-19; dal 2026-12-25 sulle gui del gioco): il disegno riceve il gestore delle gui delle entita' (`TD3EngineSteps.EntityGuis`, un `TD3HudGuis`: file system del gioco, tabelle delle dichiarazioni, dizionario `strings/english.lang`) e disegna le gui che le entita' hanno (`TD3Entity.Guis`, con gli stati di `setGuiParm`) e quelle globali dei materiali trovate nello stesso gestore, nel suo gui model; `EntityGuis` (la copia che il riepilogo leggeva al `LoadGame`) e' stata cancellata; `R_RenderGuiSurf` sulle superfici gui delle 8 viste (`TD3RenderSummary.OnScene`); materiali per nome senza immagine (larghezza 0, nessuna cinematica). Riga in coda al riepilogo (README) |
| `HudGuis` (`TD3HudGuis`), `HudGuiAdapter` (`TD3HudGuiAdapter`), `HudSummary` (`TD3HudSummary`) | l'HUD del giocatore (2026-12-24, T20): gestore delle gui separato da quello delle entita' (stesso file system, tabelle e dizionario, un gui model suo), creato in `LoadGameDLL` e dato al gioco (`TD3GameLocal.HudGuis`) **prima** delle mappe, liberato **dopo** il gioco in `UnloadGameDLL`; l'adattatore svuota il gui model a ogni `Redraw` e conta quad, superfici, vertici; tre righe in coda al riepilogo (`hud:`, `hud shows:`, `hud events:`, README) |
| `ViewScreen` (`TD3ViewScreen`) | il renderSystem di `idPlayerView` per i quad sopra la vista (#296: la visione del BFG): `ID3ViewScreen` del gioco, creato in `LoadGameDLL` dopo l'HUD sul suo gui model e i suoi materiali (`TD3GameLocal.ViewScreen`), liberato dopo il gioco e prima dell'HUD; conta le figure per materiale, riga `view screen:` in coda al riepilogo solo se ha disegnato (README) |
| `SessionGuis` (`TD3SessionGuis`), `SessionGui`, `SessionScreen.Types`, `SessionMenuHost` (GPL v3), `SessionSounds`, `ScriptedEvents`, `GuiWindowProbe.Intf`, `SessionReport` | menu della sessione (T14, 2026-12-24): gestore delle gui **proprio** della sessione (log a parte: la riga `warnings:` non cambia; creato alla prima gui perche' le tabelle vogliono le dichiarazioni dopo `Init`) con il device context sul gui model 2D del renderer senza GL, conteggi per tipo di disegno (quad, superfici, vertici, indici, materiali, impronta FNV-1a dei valori in centesimi); host del menu (`StartNewGame` = `Session.Map`, `Quit` = `TD3Lifecycle.Quit`, ESC salta la cinematica del gioco); `-guievents` (eventi di sistema da uno script, `ID3EventSource` dato dall'ambiente) |

- **Menu della sessione (T14)**: `TD3SessionMenu` (`IdTech4\D3Host`, sezione T14 del suo `CLAUDE.md`) e' agganciato a
  `TD3Session` da `TD3Engine.BuildSessionMenu`; `TD3EngineLinks.ProcessEvent` gli passa gli eventi (il ramo in partita
  di `ProcessEvent`, `ExecKeyBinding`, e la console **non** sono qui: sono dell'ingresso); il comando `disconnect`
  (`Session_Disconnect_f`) e' in `TD3EngineSteps`. **Con `+map` l'uscita e' identica a prima** (confronto riga per riga
  con l'eseguibile di `1b43aa558`, `mars_city1`, 600 fotogrammi, Win32 e Win64): il menu principale si legge solo se
  serve, il caricamento disegna la gui della mappa sul gui model della sessione. **Non provato con i dati veri**: un `+map` che
  finisce con il comando di gioco `disconnect` (ora apre il menu e legge `mainmenu.gui`; righe e codice di uscita
  invariati per costruzione).
- **Geometria nel gioco**: `TD3EngineSteps` passa a `TD3GameComposition` la pulizia delle superfici
  (`TD3RenderModelFactory.CreateSurfaceCleanup(nil)`); il mondo del gioco usa i materiali delle dichiarazioni
  (`TD3GameComposition.RenderMaterials`); con `TD3Md5RenderModels` il gioco presenta luci e modelli dopo ogni fotogramma.
  Il riepilogo di prima non cambia (2055 entita', 1 avviso, 112 emettitori su mars_city1); le tre righe del rendering
  sono in coda (README).
- **Modelli statici dei file (2026-12-19, O2)**: `StaticFileModels` (`TD3StaticFileModels`, GPL v3) fa il gestore dei
  modelli di `Framework\Formati\Models` sui file del gioco (`TD3ModelFileSource`, `TD3ModelPaths.RelativePath`,
  `TD3StaticMaterialInfo` sulle dichiarazioni) e `LoadGameDLL` ne aggiunge il risolutore (`IdTech4\D3Render`,
  `TD3StaticFileFactory`) al mondo del gioco dopo quello delle particelle. Il riepilogo conta i modelli statici e le
  definizioni degli effetti (`render static models`, `render effects`, README) e salta le maniglie liberate
  (`ID3RenderEntityHandles`).
- **Backend (fetta 9)**: il renderer nasce **dopo il primo fotogramma** (il comando `map` gira nel primo `RunFrame`:
  servono le dichiarazioni e il mondo della mappa) e muore **prima del motore** (tiene materiali, dichiarazioni e mondo).
  Le eccezioni in virgola mobile sono mascherate solo attorno alle chiamate grafiche (`TD3BackendRenderer`: creazione,
  `RenderFrame`, distruzione; in `-glwindow` anche i metodi di `TD3RenderGlWindow` e le domande al driver), come gira
  l'originale, con `TD3FloatMask` (FPU **e** SSE: a Win32 `SetExceptionMask` non tocca MXCSR): senza, mars_city1 da' `EZeroDivide` nel primo fotogramma (punto non cercato); `-headless` non cambia. Il
  riepilogo di `-headless` e i suoi test non toccano nulla di questo: `Doom3.dpr` sceglie l'applicazione dalla riga di
  comando (`TD3RenderCommandLine.IsRequested`). Test: `Tests.D3BackendScene` (`Doom3.FrameCallCounter` 5,
  `Doom3.RenderCommandLine` 4, `Doom3.RecordMarsCity` 1 e `Doom3.RealRoq` 1 con i dati veri). `TD3BackendLog` con l'eco
  (`-glwindow`) scrive le righe del backend mentre arrivano: sono le risposte del driver ai programmi ARB.

## Ingresso: eventi, associazioni dei tasti, usercmd del giocatore (T13, 2026-12-24)

| Unit | Ruolo |
|---|---|
| `SessionUsercmds` (`TD3SessionUsercmds`, GPL v3) | la scelta di `idSessionLocal::RunGameTic`: con `com_asyncInput` il comando del tic (`TicCmd`), senza (predefinito) i dispositivi letti al tic (`GetDirectUsercmd`); e' l'`ID3UsercmdSource` del gioco |
| `WindowsKeyMap` (`TD3WindowsKeyMap`), `WindowsInputFeed` (`TD3WindowsInputFeed`) | adattatore di Windows: tastiera, cursore e pulsanti di `Framework\Sistema\Input` letti a ogni fotogramma e trasformati negli eventi di `TD3SystemInput` (come il ramo `#else` di `Sys_PollKeyboardInputEvents`, per differenza di due stati); tasti virtuali (US) -> `K_*`, scritto per il repository. Rotella e caratteri non sono nello stato: li da' `TD3WindowEvents` (sotto). **Collegato a `-glwindow` dal 2026-12-27** (sezione "Tastiera e mouse di `-glwindow`"); provato solo con dispositivi finti (`Tests.Doom3.WindowsInputFeed`, `Tests.Doom3.WindowsKeyMap`, `Tests.Doom3.GlWindowInput`), **mai con tastiera e mouse veri** |

- **`-events <file>`** (opzione del programma, prima del primo `+`): `TD3HeadlessApplication` legge il file dal disco dell'ambiente, `TD3Engine.Create(ambiente, sorgente)` mette `TD3SystemInput` al posto dei finti come sorgente degli eventi del ciclo (`TD3HostServices.Events`), dispositivi del generatore e pompa di `Sys_GenerateEvents` (`TD3ProcessSystem`, parametro facoltativo), e da' al gioco `TD3SessionUsercmds` (`TD3EngineSteps.UseUsercmds` -> ultimo parametro facoltativo di `TD3GameComposition.Create`). **Senza `-events` nulla cambia**: il giocatore legge gli usercmd sintetici di `testUsercmd` e il riepilogo e' uguale byte per byte a quello di prima (mars_city1 600 fotogrammi e l'esempio di movimento di 6100 del README, Win32; 600 fotogrammi Win64). Con `-events` `testUsercmd` non tocca piu' il giocatore. **Stesse posizioni a Win32 e Win64**: su `mars_city1` con l'esempio del README (6100 fotogrammi) le righe `player physics`, `player view` e `input` sono identiche; il riepilogo differisce solo nei byte della memoria degli script (puntatori) e negli aggiornamenti del mondo di rendering (406422/406405, la differenza x87/SSE gia' nota).
- **Associazioni**: gia' prima `idCommonLocal::Init` faceva `exec default.cfg`; con i dati veri `default.cfg` di `pak000.pk4` da' 54 tasti associati (riga `input:` del riepilogo). `TD3EngineLinks.ProcessEvent` fa ora la coda di `idSessionLocal::ProcessEvent`: in gioco un tasto che scende esegue la sua associazione (`ExecKeyBinding`; i `_comandi` dello usercmd non scrivono testo); escape (menu) e gli eventi fuori dal gioco (console) non fanno nulla. `LoadMap` chiama `usercmdGen->InitForNewMap` prima e `Clear` dopo il caricamento (`ExecuteMapChange`), anche senza `-events`.
- **Ordine nel fotogramma**: `SingleAsyncTic` (`UsercmdInterrupt` solo con `com_asyncInput`), poi `Frame`: `GenerateEvents` (eventi del fotogramma), ciclo degli eventi (associazioni), sessione -> gioco (`GetDirectUsercmd` legge i dati del fotogramma). Con `com_asyncInput 1` gli eventi del fotogramma N arrivano al comando del fotogramma N+1 (l'interruzione gira prima della pompa).
- **Ordine di distruzione**: il motore stacca generatore e input dai collegamenti (`SetUsercmd(nil)`, `Input.Attach(nil, nil)`) prima di liberare `idCommon`; il gioco (che tiene `TD3SessionUsercmds`) muore con i passi, prima del generatore.

## Tastiera e mouse di `-glwindow` (2026-12-27, #255)

| Unit | Ruolo |
|---|---|
| `GlWindowInput.Intf` (`ID3GlWindowInput`) | cio' che la finestra da' al suo input (area client, pulsanti visti, caratteri e rotella), chiesto al contesto con `Supports`: `ID3GlContext` di `D3Backend` non cambia |
| `GlWindowInput` (`TD3GlWindowInput`) | l'input della finestra come `ID3InputFeed`: `TD3WindowsInputFeed` su `TGameHostWindowMouse` (cursore nell'area client, misura, cancello del primo piano: lo schema di Keen32) piu' `TD3WindowEvents`; avvia tastiera e cursore nel costruttore (senza `Initialize` il cursore leggerebbe 0, 0) e li ferma nel distruttore |
| `WindowEvents` (`TD3WindowEvents`) | `IGameHostEventSink` della finestra: i caratteri di `WM_CHAR` (anche 8, 9, 13, 27: le caselle di testo cancellano con l'8) fino a 255 e la rotella in scatti (`WHEEL_DELTA`) |
| `InputFeedChain` (`TD3InputFeedChain`) | piu' sorgenti come una: stato letto, poi eventi della finestra |
| `LateInputFeed` (`TD3LateInputFeed`) | la sorgente data al motore prima della finestra (il motore nasce prima, la finestra dopo il comando `map`: come `Sys_InitInput` dopo la finestra in `R_InitOpenGL`); `Attach` dopo la finestra, `Detach` prima che la finestra muoia (i dispositivi si fermano li') |
| `Render.GlWindow` | implementa anche `ID3GlWindowInput`: i suoi eventi vanno a `TGameHostMouseState` e `TD3WindowEvents` (`TGameHostEventFanOut`), cursore nascosto sopra l'area client, `SuppressKeyMenu` (Alt e F10 sono tasti del gioco) |

- **Composition root**: solo `Doom3.dpr` crea `TD3GlWindowInput` (`TInputFactory.CreateWindowsKeyboard`, `CreateWindowsMouse`) nella terza fabbrica di `TD3GlWindowApplication` (`TD3GlInputFactory`, obbligatoria; nil = finestra senza dispositivi, la corsa e' quella di prima). `GlWindowApplication` non nomina Windows ne' GameHost. `Doom3.dproj` ha ora `Framework\Sistema\Input` nel percorso delle unit.
- **Una sola sorgente**: con `-events` la fabbrica non e' chiamata. Senza `-events` il motore ha sempre `TD3LateInputFeed` (quindi `TD3SystemInput` e `TD3SessionUsercmds`): `testUsercmd` non tocca piu' il giocatore in `-glwindow`. Con i dispositivi girano anche i fotogrammi fuori dal gioco (come con `-events`) e in coda c'e' `session maps:`.
- **Quit del menu**: `ED3ProgramExit` dentro il ciclo e' preso da `RunFrame` dell'applicazione (riga `the menu quit the program in frame N`), poi il resoconto del backend e l'uscita del Quit (0); la X della finestra chiude come prima.
- **Test** (finestra, cursore e tastiera finti, nessuna finestra aperta ne' mouse catturato): `Doom3.WindowEvents` (5 test, 8 casi), `Doom3.InputFeedChain` (3), `Doom3.LateInputFeed` (4), `Doom3.GlWindowInput` (5, finti `FakeSystemDevices` e `FakeGlWindow`) nel progetto `Tests.D3Host`; `Doom3.GlWindowApplication` +5 (8) in `Tests.D3BackendScene` (dispositivi dati come eventi registrati: il clic dopo `died` ricomincia; il Quit di un `restart.gui` sostituito esce con 0 e scrive il resoconto; ESC in partita apre un `mainmenu.gui` scritto per il test e il suo Quit esce con 0 con la mappa caricata, nessuna perdita; con `-events` i dispositivi non sono chiesti; fabbrica nil rifiutata). Totali dopo questo lavoro, uguali a Win32 e Win64: `Tests.D3Host` 1249 (20 nuovi), `Tests.D3BackendScene` 77 (76 passati, 1 ignorato come prima), 0 perdite.
- **Parita'**: `Doom3 -headless -frames 6100 -gamedigest -events mars_city1_walk.events +map game/mars_city1` (dati veri, Win32) da' un'uscita identica byte per byte a quella di `master` prima di questo lavoro (`game digest: time 97600, frame 6100, seed -1327875863, 2004 entities, f0102c28a67a8cf6`); non rifatto a Win64.
- **Non provato**: tastiera, mouse e finestra veri (`docs\PROVE_A_MANO.md` O1). Differenze dall'originale e cose non portate: `IdTech4\Doom3\README.md`, "Tastiera e mouse"; `docs\PENDING_ISSUES.md`.

## Regole che costano

- **Eccezioni in virgola mobile mascherate (2026-12-24, decisione dell'utente)**: come l'originale, `TD3Engine` crea
  per primo e libera per ultimo un `TD3FloatMask` (`IdTech4\D3Backend`, FPU **e** SSE, Win32 e Win64): un caso
  degenere continua col suo NaN invece di fermare il programma (tre figure identiche nello stesso punto davano
  `Invalid floating point operation` nella traslazione della collisione; la libreria non e' toccata). Il programma che
  vuole le eccezioni non crea il motore. Le maschere sono **del thread** che crea il motore. Un test che gira il gioco
  senza `TD3Engine` (`TD3GameComposition`) e vuole il comportamento del programma crea lui la maschera
  (`D3Game.Gibs.TreFigureUgualiNelloStessoPunto...`); le maschere di prima tornano con il distruttore
  (`Tests.Doom3.FloatMask`).

- **Ordine di distruzione** (distruttore di `TD3Engine`): `Shutdown`, ciclo di vita, passi (che liberano il gioco),
  sessione, usercmd **prima** dei tasti, `TD3CommonHost`, console per ultima.
- **Il gioco vive tra `LoadGameDLL` e `UnloadGameDLL`**: muore prima di file system e cvar. `ShutdownGame` chiama
  `Decl.Shutdown` **prima** di `UnloadGameDLL` (come il C++): il manager delle dichiarazioni sopravvive solo perche'
  il gioco lo tiene per conteggio dei riferimenti.
- **Flag dei cvar**: i `D3_CVAR_*` di `D3Host` sono i bit di `CVarSystem.h` (`D3_CVAR_ARCHIVE` e' il bit 17;
  prima valeva 64, che e' `CVAR_GUI`) e passano al sistema dei cvar senza traduzione. Gli header finti
  dell'harness (`Tools\Verifica\255\precompiled*.h`) definiscono ancora `CVAR_ARCHIVE` 64: il finto dei test
  (`TFakeCVars.HarnessFlags`) ritraduce per confrontare con i golden `golden_host`.
- **`exec` e il file system**: la console nasce prima di sapere dove sono le cartelle; `TD3EngineFiles` riceve i cvar
  con `Attach` e non trova nulla prima di `Init`.
- Senza renderer ogni `Error` di `idCommon` e' fatale (come nell'originale): `Shutdown` e poi `Sys_Error`.
  `TD3Engine.Shutdown` non lo ripete (`ShuttingDown`).
- Gli errori del **gioco** (`ED3GameException`, errori degli script) non passano da `idCommon`: escono dal
  fotogramma e li prende `TD3HeadlessApplication` (uscita 1).
- **Comando del gioco alla sessione**: il programma stampa `TD3Session.GameCommand`; esce con 0 solo se la sessione e'
  ferma per un comando che ferma (`died`, `disconnect`). La mappa successiva mancante e' un errore del gioco. Dopo
  `disconnect` la sessione apre il menu principale (come il C++; lo stato resta `ssIdle`, l'uscita non cambia). Dopo
  `died` (2026-12-26) la mappa e' scaricata e la gui attiva e' il menu di riavvio (`guis/restart.gui`); l'uscita non
  cambia. **Autosave**: `TD3SessionSaves` (`SessionSaves`, GPL v3: `GetAutoSaveName`, `ScrubSaveGameFileName`, i
  controlli e il file di `SaveGame`/`LoadGame`), data da `TD3Engine.BuildSessionMenu` alla sessione
  (`TD3Session.AttachSaves`), scrive `savegames/AutoSave__<mapDef>.save` di `fs_savepath` all'inizio di ogni mappa che
  non e' un `devmap` (con `TD3SaveGameFile.SaveBytes`); un salvataggio rifiutato non scrive nulla (`DPrintf`); il
  `restart` del menu lo carica (`RestoreBytes`). Le impronte di `-gamedigest` non cambiano (`IdTech4\D3Game\CLAUDE.md`,
  "Una partita vera").
- **Salvataggi del menu (2026-12-27)**: vedi la sezione "Salvataggi del menu e testata del file" sotto.
- **Fuori dal gioco (2026-12-27)**: con `-events` (`-headless`, `-record`, `-glwindow`) ogni fotogramma gira anche
  quando la mappa non e' in gioco (menu di riavvio dopo `died`, menu principale dopo `disconnect`): gli eventi arrivano
  al menu e il `restart` riporta in gioco; senza `-events` la corsa si ferma come prima (uscita byte per byte uguale a
  quella di `8fbf3baa8` su `mars_city1` -> `mc_underground`, 400 fotogrammi, `-gamedigest`, salvo la riga
  `Unknown command 's_restart'` della prima corsa in una cartella di salvataggio). `-record` e `-glwindow` rifanno il
  backend a ogni mappa caricata anche senza `-events` (cifre nel README). Il conteggio dei fotogrammi del programma di
  `-glwindow` comprende quello del comando `map` (N + 1). Test: `Doom3.Application` (+3, progetto `Tests.D3Host`),
  `Doom3.MapBackend` 3, `Doom3.RecordApplication` 3, `Doom3.GlWindowApplication` 3, `Doom3.RenderCommandLine` (+1)
  nel progetto `Tests.D3BackendScene` sul gioco in memoria di `TTestDoom3SyntheticGame` (mappe `a` e `b`,
  `target_sessioncommand` con `died`, `target_endlevel`, un `restart.gui` con la finestra `Restart` su tutto lo schermo).
  Totali, uguali a Win32 e Win64: `Tests.D3Host` 1180, `Tests.D3BackendScene` 72 (71 passati, 1 ignorato come prima),
  `Tests.D3Backend` 291, tutti verdi. `-record` sul cambio `mars_city1` -> `mc_underground` (dati veri): stesse
  chiamate e disegni per fotogramma a Win32 e Win64, 0 fallimenti, `backend prepared 2 times`. **Non provati**: il
  riavvio dai programmi sui dati veri (solo sul gioco in memoria; sui dati veri lo prova `D3Game.RealPlay` dando gli
  eventi alla sessione), `-glwindow` con un contesto vero; i test nuovi falliscono su `master` per costruzione (righe
  che `master` non stampa) ma non vi sono stati eseguiti.
- **`-guievents`**: ogni fotogramma gira anche senza mappa; il `quit` di un menu e' `ED3ProgramExit` (0) che
  `PlayWithGuiEvents` prende **prima** di liberare il motore per stampare il resoconto. La sonda dei clic legge il
  motore: `Execute` la stacca prima di `LEngine.Free`.

## Salvataggi del menu e testata del file (2026-12-27, #255)

| Unit | Ruolo |
|---|---|
| `SaveGameHeader` (`TD3SaveGameHeader`, GPL v3) | la testata di `idSessionLocal::SaveGame`/`LoadGame`: `WriteString( "DOOM 3" )`, `WriteInt( SAVEGAME_VERSION )` (17 nell'originale, numero del port da 100 in su dal 2027-01-02: vedi "Versione dei salvataggi" in fondo), `WriteString( si_map )` (senza `maps/`, come nell'originale: `TD3SessionSaves.ServerMapName`; il caricamento lo rimette, `SessionMapName`), 32 `idDict::WriteToFileHandle` (info del giocatore; i client da 1 a 31 vuoti), poi il salvataggio del gioco; si ripristina solo la propria versione |
| `SessionSaves` (`TD3SessionSaves`) | ora scrive testata + gioco e la descrizione `savegames/<nome>.txt` (nome con `\` e `"` protetti, nome della mapDef, schermata dell'autosave `guis/assets/autosave/<mappa>` o `""`); `OpenSaveGame` legge la testata (mappa, versione) e da' le info del giocatore a `TD3MapChange.Info` (`mapSpawnData.persistentPlayerInfo`), come fa anche `SaveGame`; `OnSaved`/`OnRestored` per le righe di `-gamedigest` |
| `SessionSaveFiles` (`TD3SessionSaveFiles`, GPL v3) | `ID3SessionSaveFiles` del menu sui file del motore (`TD3EngineFiles.ListFiles`, `FileTimestamp`, `FileExists`, `RemoveFile`, nuovi) e `Sys_TimeStampToStr` (`FormatTime`, ora locale, inglese con `sys_lang english`) |
| `SessionMenuHost` | `SaveGame`/`LoadGame` del menu -> `TD3Session` |

- **Dal menu principale con `-events`, dati veri (Win32)**: `mars_city1`, ESC a 300 (salta l'intro) e a 400 (menu), clic
  su `SaveGameBtnText` (133, 425), clic su `SGC1Title` (211, 352), `char` di `slot`, ENTER, ESC a 600, 700 fotogrammi:
  `session save 'slot': game digest: time 94432, frame 5902, seed 1121848159, 2004 entities, c0e91a5acae25527`, finale
  `frame 6003 ... 436d8437406d4f30`. Corsa a freddo senza `+map` (ESC a 30, clic su `LoadBtnText` (325, 425), clic sulla
  prima riga di `LGCLoadList` (100, 109), ENTER, 240 fotogrammi): `session load 'slot'` con la stessa impronta, 101
  fotogrammi di gioco, finale identico `436d8437406d4f30`. **`mc_underground` con la pistola** (cambio di livello da
  `mars_city1` con `+give weapon_pistol` e `target_endlevel`, salvato dal menu al fotogramma 218 della mappa): caricato a
  freddo dal menu, stessa impronta salvata/rimessa (`eca5f143ccb82b2b`) e finale (`76b61a74a2ba588e` al fotogramma
  289), `hud shows` con la pistola (`wpn_12`, `weapons 210000000000`, salute 98) uguale alla corsa intera. Le stesse
  sequenze con `-guievents` (clic per nome) danno le stesse impronte. **Win64** (stessi file di eventi, solo
  `mars_city1`): salvata e rimessa `73fa3be7ffb21322`, finale `75cc2eabf690e6b1` nelle due corse (diverse da Win32 come
  le altre impronte, la differenza x87/SSE gia' nota); `mc_underground` provato solo a Win32.
- **Trappola per chi confronta due corse**: `usercmd_t.mx`/`my` sono la somma di tutti i movimenti del mouse
  (`continuousMouseX`/`Y`, che nessun cambio di mappa azzera, come nel C++): le due corse devono muovere il mouse della
  stessa somma, altrimenti le impronte finali divergono anche con il ripristino giusto (trovato dal test).
- **Date dell'elenco in ora locale (corretto il 2026-12-27)**: `TGameDisk.FileTimestamp` di `Framework\Formati\Wad` dava
  un valore spostato del fuso (l'elenco mostrava l'ora UTC); ora e' il `time_t` di `Sys_FileTimeStamp` e
  `TimeStampToStr` fa la sola conversione all'ora locale (`localtime`). L'elenco non e' stato guardato a mano.
- **Formato del file cambiato**: i salvataggi della sessione (autosave compresi) hanno la testata; quelli scritti prima
  non si caricano (`Attempted to load an invalid savegame`, solo con `developer 1`). `-savegame`/`-loadgame` del
  programma restano senza testata (`TD3SaveGameFile`, i loro golden e il README non cambiano).
- **Non portati**: ~~la schermata `.tga` di un salvataggio a mano~~ (portata il 2026-12-27, #297, con `-record` e
  `-glwindow`: sezione "Schermata `.tga` dei salvataggi" sotto; con `-headless` resta senza, come il C++ senza OpenGL), ~~i comandi `savegame`/`loadgame` della console~~
  (portati il 2026-12-27, #297: sezione "Comandi `saveGame` e `loadGame`" sotto), la pausa del suono, lo spazio libero, le finestre di messaggio; gli avvisi del C++ sono righe `DPrintf`.
- **Test**: `Doom3.SaveGameHeader` (5 test, 8 casi), `Doom3.SessionSaveFiles` (2 test, 6 casi), `Doom3.SessionSaves` (+3 test e +2
  casi: descrizione, schermata, `si_map` senza `maps/`, i due casi del difetto di `ScrubSaveGameFileName`), `Doom3.Application` +1
  (`ConEventsDovrebbeSalvareECaricareDalMenuPrincipale`: gioco in memoria, menu sintetico, salvataggio con `-events`,
  caricamento a freddo, impronte salvata/rimessa e finale uguali).

## Comandi `saveGame` e `loadGame` (2026-12-27, #297)

| C++ | Pascal |
|---|---|
| `SaveGame_f`, `LoadGame_f` e la loro registrazione in `idSessionLocal::Init` (`CMD_FL_SYSTEM \| CMD_FL_CHEAT`) | `TD3SaveGameCommands` (`SaveGameCommands`, GPL v3) su `ID3SessionGames` (`IdTech4\D3Host`, `Session.Intf`: `SaveGame`/`LoadGame` per nome, implementata da `TD3Session`); creata da `TD3Engine.BuildSessionMenu` (lingua delle gui della sessione), registrata da `TD3EngineSteps.InitCommands` dopo `disconnect`, liberata dopo lo `Shutdown` e prima della sessione |

- Senza argomento o con `quick` (maiuscole ignorate) il nome e' `#str_07178`; un salvataggio scritto stampa `Saved
  <nome>` (il rapido solo il nome); `console->Close()` non c'e' (la console non e' portata). Nomi senza maiuscole
  nell'esecuzione (`savegame` funziona).
- **Giro con `-gamedigest`** (dati veri, `mars_city1`, `+map game/mars_city1 +wait 600 +saveGame slot`, `-frames 700`,
  poi a freddo `+loadGame slot` con `-frames 100`): Win32 `session save 'slot': ... frame 600 ... 03d60a198862c4f1` e
  `session load 'slot'` uguale, finale `frame 700 ... 16da19101be1920f` nelle due corse; Win64 `b0eeb92b25578da5` ->
  `3cdcc2f82989c44b`, uguali nelle due corse. Sono le stesse impronte di `-savegame 600`/`-loadgame` (sezione del cubo
  dell'anima di `IdTech4\D3Game\CLAUDE.md`, base del 2026-12-27) a entrambe le piattaforme: e' la prova di parita'.
  **Caricamento in partita** (Win32, `-frames 750 ... +wait 600 +saveGame slot +wait 50 +loadGame slot`): la mappa si
  ricarica al fotogramma 650, `session load 'slot'` = `03d60a198862c4f1`, finale `frame 700 ... 16da19101be1920f` come
  la corsa intera.
- **Test**: `Doom3.SaveGameCommands` (6 test, 8 casi; progetto `Tests.D3Host`): nome, rapido, rifiutato, caricamento,
  nomi registrati e trovati senza maiuscole su `TIdTech4Console` vera, dipendenze nil.

## Schermata `.tga` dei salvataggi (2026-12-27, #297)

| C++ | Pascal |
|---|---|
| in `idSessionLocal::SaveGame`, dopo il file e prima della descrizione: `CropRenderSize( 320, 240, false )`, `game->Draw( 0 )`, `CaptureRenderToFile( previewFile, true )`, `UnCrop` | `TD3SessionSaves.Screenshot` (`ID3SaveScreenshot`, `SaveScreenshot.Intf`; nil = nessuna schermata) -> `TD3MapScreenshot` (`MapScreenshot`, GPL v3: `CropSize` e la cattura sul backend della mappa) -> `TD3RenderBackend.CapturePlayerFrame` -> `TD3BackendRenderer.CaptureFrame` e `TD3TgaFile` di `IdTech4\D3Backend` |
| `glConfig.isInitialized` falso: `CaptureRenderToFile` non fa nulla | `-headless` non da' `Screenshot`: nessuna `.tga` |

- **Collegamento**: `TD3RecordApplication` e `TD3GlWindowApplication` danno la schermata mentre vive il backend delle
  mappe e la tolgono prima di liberarlo. In `-record` la cattura e' un fotogramma registrato suo (`screenshot N`: le sue
  righe e il `FRAME`), che non conta tra i fotogrammi del gioco (`backend frames: ... recorded`); il riepilogo ha la riga
  `save screenshots: N` solo se ce n'e' almeno una (le altre corse non cambiano). Una mappa che non ha ancora il suo
  backend lo prepara prima di disegnare. **Caso limite (dichiarato, non corretto)**: un salvataggio a mano prima del
  primo fotogramma disegnato della mappa (prima di `-from F`, o subito dopo un cambio di mappa) prepara il renderer
  dentro il fotogramma `screenshot N`: le chiamate dell'avvio del renderer finiscono li' e il fotogramma `start` /
  `start N` non c'e'; i totali dei fotogrammi del gioco restano giusti.
- **Il ritaglio** e' quello di `CropRenderSize` senza potenze di due sulla finestra dell'avvio (`glConfig.vidWidth`): meta'
  finestra (640 x 480 -> 320 x 240, 800 x 600 -> 400 x 300); la vista del giocatore e' disegnata in quell'angolo e letta
  dal back buffer **senza** lo scambio dei buffer (`GL_RGB`, `GL_UNSIGNED_BYTE`, righe dal basso, il bit di flip spento
  come `R_WriteTGA` con `flipVertical`), alfa 255.
- **Diverso dal C++ (dichiarato)**: niente HUD ne' gui nell'immagine (`game->Draw` disegna anche l'HUD; il backend non
  disegna gui); il registratore non da' pixel, quindi in `-record` l'immagine e' nera; la descrizione ha ancora `""` alla
  terza riga (come il C++: `loadgame_shot` ricade su `savegames/<nome>.tga`); le immagini del menu non si ricaricano
  dopo il salvataggio.
- **Dati veri** (`mars_city1`, Win32): `Doom3 -record calls.txt -frames 40 -from 30 ... +map game/mars_city1 +wait 35
  +saveGame shot` scrive `shot.tga` di 307218 byte (320 x 240), `backend screenshot 36: 2173 calls, 124 draws`,
  `glReadPixels(0,0,320,240,$1907,$1401,ptr)` in coda al fotogramma della cattura, 0 fallimenti; Win64 uguale (stessa
  somma del fotogramma `886d864f723bbdf1`, `backend frames: 11 recorded`, stesso file di 307218 byte).
- **Mai eseguito**: `-glwindow` con un contesto vero (`docs\PROVE_A_MANO.md` O1): l'immagine con i pixel del driver non e'
  mai stata guardata.
- **Test**: `Doom3.RecordApplication` +1 (4, `Tests.D3BackendScene`: `saveGame` sul gioco in memoria, 800 x 600 -> TGA
  400 x 300 nera con alfa 255, descrizione invariata, lettura in coda al fotogramma `screenshot 11`, totali senza la
  cattura), `Doom3.MapScreenshot` (3 test, 7 casi: ritaglio, finestra vuota, dipendenze nil), `Doom3.Application`
  (`-headless`: nessuna `.tga`), e in `IdTech4\D3Backend` `D3Backend.TgaFile` (4 test, 5 casi) e `D3Backend.GlDevice`
  (63 funzioni).

## Visualizzatore (`-viewmap`, unit `DelphiDoom.Doom3.View.*`)

Non avvia il motore: file system di `Framework\Formati\Wad`, manager delle dichiarazioni, lettori di `IdTech4\MapFile`.

| Unit | Ruolo |
|---|---|
| `Application`, `Loop`, `CommandLine`, `LevelFiles` | programma, fotogrammi, argomenti, `.proc` e `.map` |
| `SceneBuilder`, `Scene`, `Batch`, `MapEntities`, `Placement` | superfici per materiale, modelli al posto della loro entita' |
| `EntityModels`, `ModelDefs`, `ModelLibrary`, `Model` | modelli delle entita': chiavi, `modelDef`, file `.md5mesh`/`.ase`/`.lwo` |
| `MaterialPicker`, `ImageProgram`, `ImageLoader`, `ImageSource`, `FlatColor` | immagine di un materiale o colore |
| `Camera`, `KeyMap`, `MouseLook` | telecamera libera |
| `Screen.Intf`, `Cursor.Intf` | contratti verso la finestra |
| `Gl.Screen`, `Gl.Context`, `Gl.Renderer`, `WindowsCursor` | finestra di `GameHost`, contesto WGL, disegno |

- `Gl.Screen` la nomina **solo `Doom3.dpr`**: i test non linkano OpenGL e non aprono finestre.
- `Gl.Context` ha un `class constructor` che rimette le maschere delle eccezioni in virgola mobile: senza, il solo
  linkare `dglOpenGL` le spegnerebbe anche per `-headless`. Il contesto maschera FPU e SSE per tutta la sua vita con
  `TD3FloatMask` di `IdTech4\D3Backend` (a Win32 `SetExceptionMask` non tocca MXCSR) e rimette le due maschere di prima;
  senza test (serve un contesto vero): solo compilato.

**Tempi di caricamento (issue #255).** `Doom3 -headless` su `game/mars_city1` (Win64): 10-16 s, erano 180-270 s;
la causa era in `Framework\Formati\Wad` (vedi il suo `CLAUDE.md`). Quello che resta e' soprattutto la lettura del testo
(`.md5anim`, `.cm`, dichiarazioni) con `TIdLexer`.

## Cosa non c'e' e cosa con i dati veri probabilmente non va

- Con i dati veri provati solo `-headless` su `game/mars_city1`, su `game/mc_underground` (caricata o raggiunta con
  `target_endlevel`, salvataggio e caricamento dal 2026-12-25: `IdTech4\D3Game\CLAUDE.md`, sezione "mc_underground") e
  il caricamento di `-viewmap` senza finestra. Le
  dichiarazioni `scriptEvent` di tutti gli eventi del gioco sono nel registro (`TD3EventCatalog`,
  `TD3SysWorldEvents`). Le classi non portate danno un avviso e l'entita' non nasce. Controllato sul sorgente e **non** un
  problema: `_tracemodel` deve essere dichiarato in un `.mtr` anche nel C++ (errore fatale), ogni altro materiale non
  dichiarato prende lo stesso testo implicito di `idMaterial`; un `$nome` senza entita' compila come def nullo;
  `reloadLanguage` e `s_restart` stampano `Unknown command` e si continua.
- Il disegno della console (`Draw*`), il comando `quit`, `devmap`, dizionario della lingua: non portati (il `quit` del
  menu si'; la console che prende i tasti e stampa c'e' dal 2026-12-27, sezione "Console del motore"). I salvataggi della libreria del
  gioco (`TD3GameSaveGame`, #255 T16/T23, solo alcune classi: `IdTech4\D3Game\CLAUDE.md`) sono usati dalle opzioni
  `-savegame F file`, `-loadgame file` e `-gamedigest` (T23): `TD3SaveGameFile` (`SaveGameFile`, sul disco
  dell'ambiente: `Disk`/`DiskWriter`), `TD3GameDigest` (`GameDigest`, FNV-1a dello stato), il restore nasce da
  `TD3Engine.SetMapLoaded` (`TD3EngineLinks` lo chiama dopo `LoadMap`, cioe' dopo la mappa e il giocatore, prima del
  primo fotogramma; un errore scarica la mappa). Il salvataggio di `TD3GameComposition.CreateSaveGame` registra le
  classi di `TD3WorldSaveClasses` e trova i materiali nel catalogo della collisione. I comandi
  `saveGame`/`loadGame` ci sono dal 2026-12-27 (sezione "Comandi `saveGame` e `loadGame`"), come i salvataggi del menu della sessione (sezione "Salvataggi
  del menu e testata del file"). Il giro salva/carica e' provato su una mappa sintetica (`TTestDoom3Application`) e, dalla
  fetta 2c (T33), su `mars_city1` (impronte uguali tra la corsa intera e quella caricata, a Win32 e a Win64: cifre in
  `IdTech4\D3Game\CLAUDE.md`, "Unione 2026-12-24").
- **Gui delle entita' (2026-12-25, #255)**: `TD3EngineSteps` fa un secondo `TD3HudGuis` (`EntityGuis`, separato da quello dell'HUD, che non cambia i suoi conteggi) e lo da' al gioco (`TD3GameLocal.EntityGuis`) prima della mappa: le entita' con le chiavi `gui`, `gui2`, `gui3` hanno le loro gui e `setGuiParm`/`setGuiFloat` ci scrivono. **Dal 2026-12-25 (seconda parte)** `TD3GuiSystem` (riga `render guis drawn` e disegno) riceve questo gestore (`TD3GameLocal.EntityGuis` come `TD3HudGuis`, come fa `TD3HudSummary` con l'HUD), disegna le gui di `TD3Entity.Guis` (attraverso `TD3HudGuiAdapter.Gui`) e trova le gui globali dei materiali nello stesso gestore, nel suo gui model: il disegno vede `setGuiParm` e i `Trigger`. Cifre prima e dopo nel README (riga `render guis drawn`). Test `Doom3.GuiSystem` (3, progetto `Tests.D3Host`, su `TD3MapRig` con un `TD3HudGuis` vero su file in memoria: una finestra `visible "gui::show"` si disegna solo dopo `setGuiParm( "show", "1" )`). Con `-gamedigest` l'impronta include gli stati scritti dagli script nelle gui (solo se ce ne sono) e in coda c'e' la riga `entity guis: N entities with a gui, S states written by the scripts on E entities` (`IdTech4\D3Game\CLAUDE.md`, "Barili, detriti e gui delle entita'"). **Dal 2026-12-26** l'adattatore `TD3HudGuiAdapter` da' anche `IsInteractive`, `HandleEvent` e i comandi di `Activate`: il giocatore guarda e clicca le gui delle entita' (`GuiTrace` sul mondo del gioco: `IdTech4\D3Game\CLAUDE.md`, "Il fuoco del giocatore sulle gui"); le impronte di `mars_city1` 600 -> 700 non cambiano. **Dal 2026-12-26** l'adattatore da' anche `SaveState`/`RestoreState` (`TGuiUserInterface.WriteToSaveGame`/`ReadFromSaveGame` su un flusso in memoria; un blocco che non si legge tutto, o una `EGuiSaveException`, e' falso): il salvataggio del gioco tiene le gui delle entita' e l'HUD intere (`IdTech4\D3Game\CLAUDE.md`, "Le gui intere nel salvataggio..."); dopo `-loadgame` la riga `render guis drawn` (quad, superfici, vertici, indici) e `MPHealth` sono quelle della corsa intera.
- Test: `Tests\DelphiDoom.Tests.D3Host` (`Doom3.Application` 20 prima dell'unione con T13/T14, `D3Game.Composition` 6,
  `Doom3.SessionGuis` 4, `Doom3.ScriptedEvents` 11, `D3Host.SessionMenu` 17), su un disco e file in memoria; `-sound`
  si prova con un'uscita finta che non si apre (nessuna scheda audio aperta nei test).
- **`-events` e `-guievents` insieme** (unione di T13 e T14): non ammessi (codice 2, uso): gli eventi vengono da una
  sola sorgente. Con `-events` gli eventi passano prima dal menu della sessione (`TD3Session.ProcessEvent`: escape apre
  il menu principale, un menu attivo li prende tutti), poi, in partita, dalle associazioni dei tasti.
- **Suono (2026-12-23, T1)**: `-sound` e `-soundrecord <file.wav>` (opzioni del programma, prima del primo `+`); in coda
  al riepilogo `sound samples` (i totali di `listSounds`), `sound mix` (blocchi, valori, impronta FNV-1a 64) e, con le
  opzioni, `sound record`/`sound device`. Su `mars_city1` (600 fotogrammi) le righe di prima non cambiano (anche
  `warnings: 1`: il campione mancante `guisounds.wav` c'era gia'); i numeri, uguali a Win32 e a Win64, sono in
  `IdTech4\D3Sound\CLAUDE.md`. Con `-sound` una corsa piu' veloce va al passo della scheda e una piu' lenta mescola i
  blocchi che servono alla scheda prima dei tic (2026-12-28, `TD3EngineSound.AsyncUpdate`: la prima prova a mano N1
  dava `300 underruns` su 311 blocchi e il suono a scatti; regola e prove in `IdTech4\D3Sound\CLAUDE.md`, "Il
  dispositivo vero"). Senza `-sound` uscita identica a `master` (`mars_city1`, 600 fotogrammi, `-gamedigest`, Win32:
  `sound mix: 104 blocks, 851968 values, digest 0707d58580d7bd57`, `game digest ... 03d60a198862c4f1`). `-sound` vale
  anche con `-glwindow` (`TD3RenderCommandLine.Sound`; con `-record` e' un errore d'uso) e la riga `sound device:` e'
  in fondo al suo resoconto. Test: `Doom3.Application.SuUnaMacchinaLentaLaSchedaNonDovrebbeRestareSenzaSuono`
  (orologio di una macchina lenta e scheda finta che suona nel suo tempo, `TD3SlowMachineClock`), `Doom3.RenderCommandLine`
  +1. Ascolto vero non provato (`docs\PROVE_A_MANO.md`, N1).

## Console del motore (2026-12-27, #298)

| Unit | Ruolo |
|---|---|
| `EngineConsole` (`TD3EngineConsole`) | la console che `idCommon` e il ciclo di vita ricevono prima che la console esista (la stampante di `idCommon` nasce prima e la console la vuole): inoltra `Print`, `Init`, `Shutdown`, `ClearNotifyLines` alla console attaccata (`Attach`/`Detach`) |
| `ConsoleServices` (`TD3ConsoleServices`) | cio' che la console chiede al sistema: il tasto `` ` ``/`~` (`Sys_GetConsoleKey` della tastiera US, codice di scansione 41), l'orologio del ciclo degli eventi, gli avvisi di `idCommon`, nessun appunto, nessuna cattura del mouse |

- **Composition root**: `TD3Engine.BuildConsole` crea `TD3Console` di `IdTech4\D3Host` (al posto dei finti di `TD3HeadlessStubs`) dopo `idCommon`, i tasti e la sessione, con `Locked` (`ID_CONSOLE_LOCK` di una build Release di Windows: senza `com_allowConsole` il tasto apre la console solo con Ctrl+Alt) e la da' a `TD3EngineLinks.SetConsole` e al menu della sessione (`ConsoleActive`: lo usercmd e' fermo a console aperta, come `GuiFrameEvents`). La console muore prima di `idCommon` (tiene la stampante, i tasti e la sessione).
- **Eventi**: `TD3EngineLinks.ProcessEvent` e' ora l'ordine di `idSessionLocal::ProcessEvent`: ESC senza menu attivo (`TD3Session.MenuActive`) chiude la console e va al menu; poi la console (`ProcessEvent( ev, false )`), il menu attivo, fuori dal gioco la console forzata (`ProcessEvent( ev, true )`), in gioco le associazioni dei tasti che scendono.
- **Cvar registrate**: `con_speed`, `con_notifyTime`, `con_noPrint` (1, build senza `DEBUG`), `com_allowConsole`; `ui_chat` e' del gioco (`TD3UserInfoCVars`).
- **Uscita invariata** senza il tasto della console: `mars_city1` 600 -> 700 `03d60a198862c4f1` salvata = rimessa, finale `16da19101be1920f` (Win32), come la base. Con `-events` e `+set com_allowConsole 1` una riga scritta e' eseguita: sui dati veri `give weapon_pistol` (riga `]give weapon_pistol`, 2057 entita', la pistola nella riga `hud shows`) e `give pda` (sezione del PDA di `IdTech4\D3Game\CLAUDE.md`).
- **Non portati**: il disegno della console e delle righe di notifica (`Draw*`), la cattura del mouse (`Sys_GrabMouseCursor` della console non fa nulla).
- **Test**: `Doom3.Application` +3 (`ConEventsLaConsoleDovrebbeEseguireUnaRigaScritta`: la riga e la sua eco; `SenzaAllowConsoleLaConsoleNonDovrebbeAprirsi`; `ConLaConsoleApertaIlGiocatoreNonDovrebbeMuoversi`: `w` tenuto a console aperta da' l'impronta della corsa senza `w`, a console chiusa un'altra), progetto `Tests.D3Host`; il harness della console (`D3Host.HostParity`, 16) resta identico (`Locked` spento).

## Versione dei salvataggi (2027-01-02, #299)

- **Regola: chi cambia cio' che una classe scrive nel salvataggio (un campo in piu', in meno, in altro ordine) alza di uno `TD3SaveGameHeader.SAVEGAME_VERSION` nello stesso commit** (`IdTech4\Doom3\DelphiDoom.Doom3.SaveGameHeader.pas`). All'unione di due rami che l'hanno alzato tutti e due si prende un numero piu' alto di entrambi.
- Il numero e' del port e parte da 100: 16 e 17 sono dell'originale, e 17 portavano anche i file del port scritti fino al 2027-01-01. Si legge solo il proprio numero (il C++ leggeva anche il 16).
- **Menu e console** (`loadGame`): un file di un'altra versione stampa `Savegame version mismatch: the save has version 17, this game reads only version <numero>. Starting the level from the beginning ...` (visibile sempre; nell'originale solo con `developer 1`) e, come nell'originale, parte la sua mappa dall'inizio con i dati persistenti del giocatore.
- **`-savegame`/`-loadgame`**: il file comincia ora con `DOOM 3` e la versione (`WriteVersion`/`ReadVersion`); un'altra versione, o un file di prima senza testata, e' un errore con il motivo e il programma esce con 1.
- **Prova**: `Doom3.Application` salva, riscrive la versione a 17 nel file e lo carica da `-loadgame`, da console e dal menu principale; dopo il rifiuto da console un nuovo salvataggio si scrive e si carica. Console e menu solo sul gioco in memoria; sui dati veri `-loadgame` (`game/enpro`, Win32: un file portato a 17 esce con 1 e il motivo, lo stesso file a 101 da' le impronte del salvataggio e della corsa intera).
