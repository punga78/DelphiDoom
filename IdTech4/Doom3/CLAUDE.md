# IdTech4\Doom3 — note per Claude

Issue #255, fase 3 di `docs\DOOM3_CENSIMENTO.md`: il programma `Doom3 -headless` e il composition root del motore.
Uso e codici di uscita: [README.md](README.md). Il composition root del **gioco** sta nella libreria
(`IdTech4\D3Game`, `TD3GameComposition`).

## Unit (una classe per unit, `DelphiDoom.Doom3.*`)

| Unit | Ruolo |
|---|---|
| `Engine` (`TD3Engine`) | composition root: console, file system, `idCommon`, tasti, usercmd, sessione, `TD3LifecycleServices` |
| `Application` (`TD3HeadlessApplication`) | opzioni, fotogrammi, riepilogo, codici di uscita |
| `EngineSteps` | `ID3StartupSteps`: cvar, comandi `map` (`Session_Map_f`) e `damage` (`Cmd_Damage_f`, del gioco: `TD3DamageCommand`), `script`, `give` (`TD3GiveCommand`) e `testUsercmd` (aiuto di prova, `TD3TestUsercmds`), crea e libera il gioco (`LoadGameDLL`) |
| `Files`, `EngineFile` | `Framework\Formati\Wad` dietro `IIdLibFileSystem`, `ID3CommonFileSystem`, `ID3FileSystemSetup` |
| `CVars` | `ICVarSystem` dietro i contratti dei cvar di `D3Host`; registra i cvar del motore |
| `ProcessSystem` | le `Sys_*`: `Quit`/`Error` sollevano `ED3ProgramExit` |
| `HeadlessStubs` | tutto cio' che non c'e' (renderer, rete, tastiera, mouse, interfacce) |
| `EngineSound`, `SoundLog` | `soundSystem` di `IdTech4\D3Sound` su un dispositivo nullo (`ID3SoundSystem` del ciclo di vita): cache dei campioni sul file system, mondo dato al gioco in `LoadGameDLL`; il tempo del mixaggio avanza di 16 ms per tic; la cache vive fino al distruttore del motore (dopo il gioco) |
| `EngineLinks`, `EngineLog`, `HostControls`, `ConsoleSubsystem`, `DeclSubsystem`, `Types` | collegamenti tardivi e adattatori piccoli |
| `RenderSummary` (`TD3RenderSummary`), `Md5RenderModels` (`TD3Md5RenderModels`, GPL v3) | riepilogo del rendering (fase 8, quinta fetta): 8 viste dall'occhio del giocatore nel mondo di rendering del gioco, che `TD3RenderPresenter` di `D3Game` riempie a ogni fotogramma (`Present`); conteggi di superfici di luce e ombre con la geometria, luci proiettate, di nebbia e di fusione. `TD3Md5RenderModels` da' al gioco i modelli di rendering degli MD5 (`ID3RenderModels`, chiave `NativeInt` dell'indirizzo della mesh). La sonda della quarta fetta (`RenderProbe`) non c'e' piu' |
| `RenderBackend` (`TD3RenderBackend`, GPL v3), `RecordApplication` (`TD3RecordApplication`), `GlWindowApplication` (`TD3GlWindowApplication`), `Render.CommandLine`, `FrameCallCounter`, `RecordedFrame.Types`, `RenderReport`, `BackendLog`, `NullWindow`, `Render.GlWindow` | il backend ARB2 sul gioco (fetta 9 di `docs\DOOM3_BACKEND_ARB2.md`, 2026-12-23): `TD3RenderBackend` fa il `TD3BackendRenderer` di `IdTech4\D3Backend` sui file del gioco (immagini, programmi, cinematiche RoQ), sulle dichiarazioni e sul mondo di rendering, e disegna la vista del giocatore o le 8 viste del riepilogo; `-record` (dispositivo che registra, `TD3FrameCallCounter` davanti a `TGlCallRecorder`) e `-glwindow` (`TD3GlDevice` nella finestra di `TD3RenderGlWindow`, nominata **solo da `Doom3.dpr`**: `ID3GlContext` di `D3Backend` iniettato con una factory) |
| `GuiSystem` (`TD3GuiSystem`), `EntityGuis` (GPL v3), `GuiDrawing`, `GuiDrawing.Types`, `GuiMaterial`, `GuiMaterials`, `GuiTables`, `GuiLanguage`, `GuiLog`, `RenderGuiAdapter`, `SceneObserver` | gui disegnate nel riepilogo (2026-12-19): gestore delle gui di `IdTech4\Gui` sul file system del gioco (`TD3Engine.Files`), tabelle delle dichiarazioni (`TD3Engine.DeclManager`) e dizionario `strings/english.lang`; gui delle entita' (`AddRenderGui`, `UpdateGuiParms`); `R_RenderGuiSurf` sulle superfici gui delle 8 viste (`TD3RenderSummary.OnScene`); materiali per nome senza immagine (larghezza 0, nessuna cinematica). Riga in coda al riepilogo (README) |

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

## Regole che costano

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
  ferma per un comando che ferma (`died`, `disconnect`). La mappa successiva mancante e' un errore del gioco.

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

- Con i dati veri provati solo `-headless` su `game/mars_city1` e il caricamento di `-viewmap` senza finestra. Le
  dichiarazioni `scriptEvent` di tutti gli eventi del gioco sono nel registro (`TD3EventCatalog`,
  `TD3SysWorldEvents`). Le classi non portate danno un avviso e l'entita' non nasce. Controllato sul sorgente e **non** un
  problema: `_tracemodel` deve essere dichiarato in un `.mtr` anche nel C++ (errore fatale), ogni altro materiale non
  dichiarato prende lo stesso testo implicito di `idMaterial`; un `$nome` senza entita' compila come def nullo;
  `reloadLanguage` e `s_restart` stampano `Unknown command` e si continua.
- Console su schermo, `quit`, `devmap`, salvataggi, dizionario della lingua, `Draw*`: non portati.
- Test: `Tests\DelphiDoom.Tests.D3Host` (`Doom3.Application` 5, `D3Game.Composition` 6), su un disco e file in
  memoria.
