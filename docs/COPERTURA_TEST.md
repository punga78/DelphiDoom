# Copertura dei test (issue #270)

Misura a Win32, Debug, con DelphiCodeCoverage (`Tools\Copertura.ps1 -Test <Nome>`, mappa Detailed, solo le unit della cartella della libreria). Data: 2026-12-15. Le righe sono quelle eseguibili che il linker mette nella mappa (non le righe di testo). Un progetto di test per libreria: la riga e' il nome del progetto `Tests\DelphiDoom.Tests.<Nome>`.

Per rifare una misura: `Tools\Compila-Interbloccato.ps1 -Progetti Tests/DelphiDoom.Tests.<Nome> -Configurazione Debug`, poi `Tools\Copertura.ps1 -Test <Nome> -SenzaCompilare`.

| Libreria | Copertura | Righe coperte / totali | Test passati | Esito |
|---|---|---|---|---|
| Aas | 95% | 8058 / 8433 | 341 (+5 ignorati) | verde |
| Acs | 94% | 1961 / 2077 | 161 | verde |
| Actions | 98% | 151 / 153 | 45 | verde |
| ActorDef | 95% | 1676 / 1757 | 102 | verde |
| Audio | 98% | 2794 / 2840 | 462 | verde |
| AudioMix | 98% | 602 / 612 | 87 | verde |
| Automap | 100% | 535 / 535 | 81 | verde |
| Base | 0% | nessuna unit di `IdTech1\Base` collegata | 18 | verde (vedi "Sotto il 90%") |
| Blockmap | 98% | 255 / 259 | 26 | verde |
| BotAi | 95% | 5683 / 5955 | 192 | verde |
| Bytes | 98% | 115 / 117 | 25 | verde |
| Cinematic | 99% | 1119 / 1130 | 222 | verde |
| Clock | 100% | 133 / 133 | 36 | verde |
| Collision | 94% | 5555 / 5884 | 158 | verde |
| CommandLine | 100% | 367 / 367 | 108 | verde |
| Common | 93% | 2091 / 2237 (2026-12-24; era 5%, 122 / 2227) | 221 | verde |
| Compression | 96% | 1066 / 1101 | 21 | verde |
| Configuration | 99% | 359 / 362 | 58 | verde |
| Console | 98% | 3085 / 3137 | 431 | verde |
| D3Backend | 96% | 4645 / 4790 (unione D3Backend + D3BackendScene; 4176 / 4310 con la sola D3Backend) | 224 + 44 (D3BackendScene, 1 ignorato) | verde |
| D3Game | 90% | 22625 / 25116 (unione D3Game + D3Host sulla cartella, 2026-12-24: la cartella e' cresciuta da 17500 righe) | 271 + 679 (D3Host) | verde |
| D3Host | 95% | 2075 / 2171 | 679 | verde |
| D3Render | 95% | 5515 / 5789 (unione D3Render + D3BackendScene + D3Host; 5436 / 5789 con la sola D3Render) | 215 | verde |
| D3Sound | 91% | 643 / 706 (provata dal progetto D3Host, non ne ha uno proprio) | 43 (in D3Host) | verde |
| D3Game | 85% | 14918 / 17500 (unione D3Game + D3Host sulla cartella, misura del 2026-12-19: la cartella e' cresciuta da 13600 righe) | 173 + 577 (D3Host) | verde |
| D3Host | 95% | 2075 / 2171 | 402 | verde |
| Ddc | 96% (misura del 2026-12-24) | 314 / 326 | 54 | verde |
| Decl | 98% | 7919 / 8071 | 588 | verde |
| Definitions | 100% | 216 / 216 | 87 | verde |
| Dehacked | 98% | 1271 / 1290 | 124 | verde |
| Demo | 100% | 209 / 209 | 25 | verde |
| DoomScript | 96% | 4351 / 4490 | 324 | verde |
| Doom3 | 90% | 2107 / 2322 (provata dal progetto D3Host; era 81%, 1885 / 2322) | 743 (in D3Host) | verde |
| DynLights | 99% | 533 / 536 | 39 | verde |
| Endoom | 99% | 654 / 657 | 115 | verde |
| EndoomEditor | 97% | 511 / 522 | 56 | verde |
| EngineSystem | 93% | 760 / 809 | 131 | 1 fallito (vedi note) |
| Flic | 95% | 303 / 317 | 9 | verde |
| Font | 99% | 421 / 423 | 94 | verde |
| FontEditor | 92% | 431 / 466 | 35 | verde |
| GameData | 97% | 179 / 183 | 40 | verde |
| GameHost | 53% | 357 / 671 | 89 | verde |
| GameMath | 98% | 762 / 775 (progetto MathCore) | 408 (in MathCore) | verde |
| Geometry | 92% | 5004 / 5384 | 294 | verde |
| Glbsp | 94% | 3155 / 3333 | 146 | verde |
| GlMath | 100% | 159 / 159 | 19 | verde |
| GlAutomap, GlContext, GlLevel, GlScene, GlTexture | 100%, 100%, 97%, 93%, 98% | 658 / 674 (progetto OpenGl) | 372 (in OpenGl) | verde |
| Greed | 90% | 15395 / 16990 | 1308 | verde |
| Gui | 96% | 8504 / 8816 | 412 | verde |
| Hud | 100% | 737 / 737 | 168 | verde |
| Ide | 96% | 1804 / 1870 | 265 | verde |
| IdLib.Containers | 98% | 271 / 276 | 45 | verde |
| IdLib.Hashing | 100% | 185 / 185 | 6 | verde |
| IdLib.Math | 99% | 1149 / 1150 | 18 | verde |
| IdLib.Text | 92% | 1873 / 2015 | 15 | verde |
| IdTech | 100% | 80 / 80 | 17 | verde |
| Info | 96% | 415 / 428 (progetto InfoTables) | 83 (in InfoTables) | verde |
| Imaging | 98% | 1510 / 1540 | 283 | verde |
| Input | 99% | 337 / 339 | 59 | verde |
| Iwad | 96% | 385 / 398 | 90 | verde |
| Jpeg | 96% | 1866 / 1936 | 206 | verde |
| Keen | 94% | 9515 / 10114 | 950 | verde |
| Launcher | 100% | 117 / 117 | 52 | verde |
| Logging | 100% | 58 / 58 | 13 | verde |
| M2m | 94% | 474 / 501 | 69 | verde |
| MapFile | 98% | 3535 / 3604 | 380 | verde |
| MapInfo | 98% | 694 / 702 | 59 | verde |
| MathCore | 95% | 9085 / 9471 | 408 | verde |
| Midi | 94% | 223 / 235 | 55 | verde |
| Mikmod | 93% | 2196 / 2345 | 315 | verde |
| Models | 97% | 8379 / 8607 | 736 | verde |
| Mp3 | 92% | 2190 / 2378 | 96 | verde |
| MusInfo | 98% | 129 / 131 | 60 | verde |
| Net | 97% | 1305 / 1336 | 249 | verde |
| NetQ3 | 97% | 1616 / 1665 (progetto Net) | 314 (in Net) | verde |
| NetTransport | 92% | 472 / 513 (progetto Net; le unit HTTP e il socket Winsock non citate dai test non sono nella mappa) | 314 (in Net) | verde |
| Nodes | 98% | 559 / 566 | 136 | verde |
| Obituary | 100% | 96 / 96 | 44 | verde |
| OpenGlBinding\Recorder | 98% | 1119 / 1132 (progetto OpenGl; era 60%, 684 / 1132) | 372 (in OpenGl) | verde |
| Ogg | 95% | 762 / 794 | 66 | verde |
| Opl | 95% | 1175 / 1224 | 44 | verde |
| Palette | 99% | 676 / 681 | 130 | verde |
| Parity | 97% | 875 / 895 | 229 | verde |
| Platform | 90% | 416 / 460 | 123 | verde |
| Pmove | 98% | 1353 / 1371 | 85 | verde |
| Png | 94% | 1045 / 1102 | 158 | verde |
| Q3Host | 90% | 7092 / 7877 | 466 | verde |
| Q3Render | 90% | 5178 / 5723 | 220 | verde |
| Quake3 | 91% | 4137 / 4519 | 473 | verde |
| Qvm | 96% | 953 / 984 | 237 | verde |
| Racing | 96% | 1386 / 1435 | 240 | verde |
| Radix | 95% | 4156 / 4337 | 807 | verde |
| Renderer | 93% | 1247 / 1334 | 200 | verde |
| Scanner | 92% | 5161 / 5609 | 190 | verde |
| Screenshot | 96% | 208 / 215 | 51 | verde |
| Script | 92% | 1168 / 1260 | 131 | verde |
| ScriptHost | 97% | 3920 / 4038 | 476 | verde |
| Serializer | 90% | 702 / 779 | 79 | verde |
| Sndfile | 90% | 5250 / 5823 | 129 | verde |
| Specials | 100% | 39 / 39 | 11 | verde |
| Speed | 94% | 2226 / 2354 | 214 | verde |
| TableExport | 95% | 955 / 998 | 97 | verde |
| Texture | 96% | 1930 / 1990 | 273 | verde |
| TextureDefs | 98% | 297 / 301 | 106 | verde |
| Thinkers | 97% | 1610 / 1644 | 396 | verde |
| Threading | 97% | 362 / 373 | 82 | verde |
| ToolsCore | 99% | 291 / 293 | 53 | verde |
| Udmf | 97% | 1367 / 1403 | 164 | verde |
| Video | 97% | 1405 / 1447 | 185 | verde |
| Voxel | 97% | 1158 / 1187 | 123 | verde |
| VoxelEditor | 98% | 2276 / 2321 | 215 | verde |
| Wad | 94% | 2723 / 2881 | 376 | verde |
| War | 97% | 15910 / 16257 | 1916 | verde |
| XcomBattle | 90% | 9636 / 10668 (Battle) + 2513 / 2623 (Battlescape, 95%) | 523 | verde |
| XcomBattleStates | 90% | 3918 / 4351 | 226 | verde |
| XcomDebriefing | 90% | 1534 / 1693 | 55 | verde |
| XcomEngine | 90% | 4774 / 5285 | 1315 | verde |
| XcomGeoscape | 64% | 2192 / 3398 | 228 | verde (sulle sole unit del suo progetto; la cartella intera sta nelle Note: 90% con l'unione) |
| XcomMod | 90% | 4085 / 4535 | 130 | verde |
| XcomSave | 94% | 1552 / 1634 | 102 | verde |
| XcomStrategy | 90% | 2081 / 2312 | 68 | verde |
| XcomSurface | 95% | 1720 / 1796 | 190 | verde |
| XcomUfopaedia | 93% | 1023 / 1091 | 82 | verde |
| Xmi | 98% | 987 / 1005 | 126 | verde |
| Yaml | 92% | 4341 / 4668 | 95 | verde |
| Zlib | 97% | 234 / 239 | 56 | verde |
| Zone | 99% | 153 / 154 | 42 | verde |

## Non misurate

`Tools\Copertura.ps1` ricava la cartella dal nome del progetto in `docs\Strati.psd1`: per questi progetti il nome non corrisponde a una libreria e la misura va fatta a mano con `-Cartella`.

| Progetto | Motivo |
|---|---|
| AsmParity | prova la parita' dell'assembler con il Pascal, non e' di una libreria |
| OpenGl, OpenGl.Doom, OpenGl.Heretic, OpenGl.Hexen, OpenGl.Strife | il renderer OpenGL storico: nome non in `Strati.psd1` (`IdTech1\OpenGl`), le unit richiedono il motore |
| Xcom, XcomTour | progetti trasversali alle librerie Xcom (nome non in `Strati.psd1`) |
| InfoTables, Rules, Rules.Heretic, Rules.Hexen, Rules.Strife | tabelle e regole di gioco del motore storico, nome non in `Strati.psd1` |
| Win64 | prova le dimensioni dei record a 64 bit, nessuna libreria |

## Sotto il 90% e perche'

| Libreria | % | Motivo |
|---|---|---|
| GameHost | 53% | piattaforma dei giochi: finestra, DirectDraw/OpenGL e dispositivi veri non si provano con DUnitX |
| Base | 0% | `IdTech1\Base` (501 unit) e' il motore storico: le unit richiedono il renderer e i globali del gioco e non si collegano a un progetto di test. `Tests.Base` (#283) caratterizza quattro possibili difetti copiando la logica nel test: non esegue righe del motore |
| XcomBattlescape | 95% | era 89% (2333 / 2623): `UnitSprite` e `UnitSpriteUfo` sono ora provati da `TTestXcomUnitSprite` (veicoli, mani sinistre, unita' volanti, tutte le routine di disegno) senza dati di gioco; ora 2513 / 2623 |
| Q3Host | 90% | ora a 7092 / 7877 (margine di 3 righe): restano `Server` (293 righe non coperte, 68%), `Bot.Aas`, `Bot.GoalSyscalls`, `Bot.Bsp`, `ServerSnapshots`: servono un server con client e una mappa, o un botlib con una mappa AAS |

## Note

- **Common e librerie Xcom senza riga (2026-12-24)**: `IdTech1\Common` (`d_delphi` e le classi del testo) non richiede il motore: sette fixture nuove in `Tests.Common` (conversioni, parole, memoria compreso il percorso MMX, liste, stringhe, stream, file in cartelle temporanee) l'hanno portata da 5% a **93%**, 221 test verdi a Win32 e a Win64. Corretti tre difetti con test che prima fallivano, gli altri in `docs\PENDING_ISSUES.md`. Misurate per la prima volta: `Games\Xcom\Audio` 98% (con `XcomEngine`), `Games\Xcom\Formats` 99% (unione di `Xcom` e `XcomEngine`), `Games\Xcom\Basescape` 91% (con `XcomTour`). `IdTech1\GameState` ha solo un'interfaccia (nessuna riga). `Framework\Scripting\Ddc` (programma a riga di comando sopra le DLL `ddc_*`) non ha un progetto di test e resta non misurata. `GameHost` resta al 53% (357 / 671): le 314 righe mancanti sono finestra, GDI, OpenGL e uscita audio veri.

- **EngineSystem**: sotto il debugger di CodeCoverage fallisce `TTestWindowsCrashLogger.DovrebbeScrivereIlRapportoDiUnCrashVero`, perche' il test provoca un crash vero e il debugger lo intercetta prima del gestore del programma. Senza copertura la suite passa (132 su 132). Non e' un difetto del codice.
- **Menu e Ui (2026-12-17)**: la misura del 28% e dell'81% era di XcomTour, che non e' la suite di queste librerie: con XcomEngine (cartelle Games\Xcom\Menu e Games\Xcom\Ui, 85 unit) Menu era all'88% (2577 / 2926) e Ui al 92% (2465 / 2665, gia' sopra la soglia senza test nuovi). Test nuovi in XcomEngine (+6 fixture): ListSave (13: clic sulle righe, edit del nome, Invio e pulsante Salva, rinomina dello slot e underscore), RulesCutsceneCatalog (8, con un ruleset e file del mod finti in memoria) e ErrorMessage (6). Menu 88% -> **91%** (2664 / 2926), Ui 92%; 1353 test, 0 falliti a Win32 e a Win64.
- **Battlescape (2026-12-17)**: misurata con XcomBattle (la suite che la prova; XcomBattleStates da sola ne copre il 48%). 74% -> **89%** (2344 / 2632) con Camera (31 test), ModSprites (20, con PCK e TAB fatti in memoria: correzioni dei colori delle armature di TFTD e UFO), MapDraw (27, su g03_2 con i dati di TFTD, ignorati senza: cursori, waypoint, anteprima del percorso, fumo e fuoco, angolo del suono, effetti a 32 bit che non cambiano la mappa a 8 bit, colpi e oggetti lanciati, camera fluida, esplosioni, TXcomBattleMapView) e LightGeometry (3); TXcomBattleScene.ModFiles e' pubblico. 406 test, 0 falliti a Win32 e a Win64. Nessun difetto di produzione trovato. Sotto il 90% per circa 25 righe.
- **Debriefing (2026-12-18)**: 88% -> **90%** (1534 / 1693) con la suite `XcomDebriefing` (55 test, 0 falliti a Win32 e a Win64). Nuova fixture `TTestXcomMissionDebriefer` (`Tests\Source\DelphiDoom.Tests.XcomDebriefing.Debriefer.pas`, 3 test su un salvataggio di `Tests\Data\XcomDebriefing` e le risorse vere di TFTD, ignorati senza dati): schermata e musica di una missione riuscita e di una persa (con due musiche diverse nelle regole), chiusura con OK, richiamo di `AOnFinished` e catena delle schermate dopo; `Debriefer` era allo 0%. Restano scoperte `Calculator` (68 righe, 83%: rami di sito di missione, veicoli e carri), `ManageAlienContainmentState` (23, i clic sulle frecce), `Scorer` (22).
- **Geoscape (2026-12-18)**: la misura onesta e' l'**unione** di `XcomTour` (76%, 4545 / 5940, 186 test) e `XcomGeoscape` (che prova a parte `Globe`, `GlobeNightShade`, `FlightSmoother`) su tutta la cartella `Games\Xcom\Geoscape`: `Tools\Copertura.ps1 -Test XcomTour -Cartella Games\Xcom\Geoscape`, idem `-Test XcomGeoscape`, poi `Tools\CoperturaUnione.ps1 -Test "XcomTour,XcomGeoscape" -Cartella Games\Xcom\Geoscape`. Prima 75% (solo XcomTour) / **89%** (unione, 5342 righe: mancavano 4), dopo **90%** (5364 / 5940). Nuova fixture `TTestXcomGeoscapeTransferStates` (7 test, XcomGeoscape 221 -> 228, verdi a 32 e 64 bit): `ItemsArrivingState` (righe di soldato, scienziati, ingegneri e oggetti, solo i trasferimenti arrivati, OK e "vai alla base") e `NewPossibleResearchState` (solo i temi nuovi e senza requisiti, ricordo dei temi gia' mostrati, apertura della schermata delle ricerche). Margine sottile: restano scoperte `Globe` (114 righe), `GeoscapeState` (71), `PopupEvents` (56, 79%), `DogfightState` (48), `GraphsState` (38).
- **Sndfile** (90%), **XcomMod** (90%), **Serializer** (90%): sul limite.
- **Geometry**: da 78% a 92% con i test nuovi di `Bounds`, `Box`, `Sphere`, `Plane`, `Mat3` e `FloatMath` (42 test). Restano `TraceModel` (68%) e `Winding` (61%), che hanno i golden del vero C++ da estendere.
- **Platform**: da 85% a 90% con i test della sonda su disco (cartelle temporanee). Restano scoperti `WindowsClipboard` e `WindowsDisplayDpi`: chiamano API di Windows sul sistema reale (clipboard, monitor).
- **D3Game**: la misura del 72% contava solo le 14 unit che il `.dpr` di `Tests.D3Game` elenca; la cartella ha 177 unit con codice e la maggior parte e' provata da `Tests.D3Host` (e da `Tests.D3Game` stesso, che le compila tramite `Local`). La cifra giusta e' l'unione dei due progetti sulla cartella intera: `Tools\Copertura.ps1 -Test D3Game -Cartella IdTech4\D3Game` e `-Test D3Host -Cartella IdTech4\D3Game` (due esecuzioni, le righe coperte in una delle due contano). Prima: 83,8% (11401 / 13600); dopo i test nuovi (`ViewFov`, `PlayerJournal`, `TD3SkillMapSteps`, `ScriptWorld`, `ScriptHost`, `ActorEvents` con la testa, i canali, i giunti, la luce, le chiavi e i suoni, `Moveable`, `AIWander`, `kickObstacles`): 88,3% (12015 / 13600), 89,6% senza le unit `AF*` e `Physics.AF` (858 / 1147 righe, escluse dall'altro lavoro). Win32 e Win64 verdi.
- **Metodo (2026-12-16)**: la misura con le sole unit elencate nel `.dpr` di test (prima colonna delle misure del 2026-12-15) sottostimava Greed: sull'intera cartella `Games\Greed` (`-Cartella Games\Greed`, 16990 righe) la copertura e' 90%. Per le librerie Xcom la cartella e' `Games\Xcom\<Nome>`. Una misura di Greed dura circa 20 minuti: lanciarla senza `timeout` brevi.
- **XcomBattle (2026-12-16)**: da 82% a 90% (9634 righe su 10666, 325 test, 0 falliti a Win32 e a Win64) con Tests\Source\DelphiDoom.Tests.XcomBattle.Scene (una battaglia in corso vera: TXcomBattlescapeGame, vista nulla, IA e reazione di fuoco sul salvataggio Tests\Data\XcomBattle\bg\g03_2\start.sav.gz, con le regole di TFTD da Reference\_dati; regole degli oggetti fatte a mano da YAML, MakeRules; senza i dati le prove sono ignorate come quelle Real*). Nuove fixture: UnitFallState (era 0%), ItemScavenger (la attrazione degli oggetti di TFTD e' al piu' 4: la raccolta si prova con regole fatte a mano), BattlescapeGame (fine del turno, limite di turni, riserva dei TU, annullamenti, waypoint, sonda mentale, psionica, conferma del tiro, menu delle azioni), BattleUnit, ProjectileFlyState, UnitWalkState, PathfindingPreview, ExplosionState, SavedBattle (fuoco e fumo al turno, ripresa dei sensi, morale, nodi), TileYaml. Restano sotto il 90% singole unit: UnitDeployer (veicoli, loadWeapons), MapGenerator (comandi di script e difesa della base), Model (costruttore da soldato, serializzazione binaria), AIThinker (lanciamissili e granate), TileEngine. Nessun difetto di produzione trovato. Il progetto di test va eseguito con --exitbehavior:Continue fuori da una console (altrimenti aspetta Invio) e, se altri eseguibili di test girano insieme, con --xmlfile:<altro file> (scrivono tutti dunitx-results.xml).
- **Aas (2026-12-16)**: la misura del 81% non vedeva i dati di OpenArena: le prove di raggiungibilita', percorsi e cluster li cercavano solo con il percorso relativo all'eseguibile (..\..\..\..\Reference\openarena), che da un worktree non c'e'. Ora provano anche TTestFiles.FindUp (come Tests.XcomBattle con TFTD): con la cartella Reference\openarena del repository la copertura e' **95%** (8058 righe su 8433, 341 test passati e 5 ignorati, a Win32 e a Win64), senza e' ancora 81%. Nessun test nuovo e nessun file di OpenArena nel repository; senza i dati restano ignorati. Restano senza prova che non dipenda da quei dati Reach.Step, Move.Movement, Reach.FuncBobbing, Reach.Jump, JumpPad, Route.Alternative: servirebbero geometrie AAS sintetiche (facce, spigoli e aree costruiti a mano, oltre alla fila di scatole di TAasSample).
- **L5 (2026-12-19), numeri misurati in questa sessione a Win32 (prima -> dopo)**: **XcomBattlescape** 2333 / 2623 (88%) -> **2513 (95%)** con `TTestXcomUnitSprite` (102 test, nessun dato di gioco: unita' fatte a mano con regole YAML e set di fotogrammi dove ogni fotogramma ha un pixel o un colore che dice quale e'; la fixture dice quale fotogramma e' stato disegnato, dove e quale per ultimo; routine 0, 4, 10-21 di `UnitSprite`, 1-9 e 22 di `UnitSpriteUfo`, ricolorazione, routine non portata); **XcomBattle (Battle)** 9616 / 10668 (90,1%) -> **9636 (90,3%)** con `TTestXcomKillStatistics` (8) e `TTestXcomShotRanges` (3); suite 410 -> 523 test, 0 falliti. Una mutazione delle costanti di `UnitSpriteUfo` (`RARM_1H`, `OFF_X3`) fa fallire 3 test. **Q3Render** 5112 / 5723 (89%) -> **5178 (90%)** con `GlStateBits` (25), `TextureStoreEdges` (11) e `AdapterEdges` (8); 220 test. **Quake3** 4137 / 4519 (**91%**), 473 test, 0 ignorati (compresi quelli della categoria OpenArena: i dati si trovano), nessun test nuovo: il 88% della tabella precedente era su 3794 righe, la cartella e' cresciuta. **Q3Host** 6811 / 7877 (86%) -> **7092 (90%)**, margine di 3 righe, con `DownloadDiskFiles` (19, cartelle temporanee), `BotNullRouter` (8), `ReferencingFiles` (11), `LanServers` (20), `BotEntitySource` (4), `SoundAdapterCalls` (7), `PureVerifierEdges` (18) e in piu' test nelle fixture `ClientDemo` (3 argomenti nil) e `GameWorld` (3: dimensioni fuori limite, modello di brush, modello ruotato); 466 test. **D3Game**: unione D3Game + D3Host sulla cartella `IdTech4\D3Game` misurata ora: **85%** (14918 / 17500, mancano 832 righe), non toccata: restano `renderpresenter` (160 righe, 34%), `physicsrigidbody` (150), `ai` (103), le unit `af.*` della figura articolata (circa 700 righe, vincoli e corpi: servono corpi rigidi e contatti veri), `physics.monster`, `ai.movement`, `ai.pathpredictor`. **GameHost** (53%, finestra e dispositivi) e **Common** (4%, codice storico del motore) non toccate per i motivi della tabella; **Aas** non rimisurata (95% con i dati di OpenArena). Misurare piu' progetti insieme fa collidere `dunitx-results.xml`: una misura alla volta. Nessun difetto di produzione trovato, nessun sorgente di produzione toccato.- **Librerie nuove e D3Game (2026-12-24)**: misurate a Win32 `Base`, `D3Backend`, `D3Render`, `D3Sound`, `D3Game` e `D3Host` (un progetto alla volta). Le misure usano i dati locali di Doom 3 (`Reference\_dati`, trovati anche da un worktree); senza i dati non sono state rimisurate. Le due cifre di `D3Game` scritte prima (85% nella tabella, 88% nei motivi) erano misure di date diverse su una cartella cresciuta (13600, 17500, ora 25116 righe): sul codice di oggi l'unione dava **89%** (22496 / 25116, 109 righe sotto la soglia). Con `TTestD3GameAFConstraintFixed` (6 test: vincolo fisso, che era allo 0%) e `TTestD3GameSysCmds` (8 test: comandi `damage`, `give`, `script`), senza dati di gioco, entrambe in `Tests.D3Host`: **90%** (22625 / 25116, margine di 20 righe). Restano sotto il 50% `AI.MissileEvents`, `Player.WeaponEvents`, `AFEntity.Generic` e `Camera`. Nessun difetto di produzione trovato, nessun sorgente di produzione toccato. `Tools\Copertura.ps1 -Test Base` esce con "Nessuna unit da misurare" (nessuna unit di `IdTech1\Base` nella mappa).
- **Doom3 e Recorder (2026-12-24)**: misurate per la prima volta le librerie senza un progetto di test proprio (Doom3, GameMath, Info, NetQ3, NetTransport, le unit GL, Recorder). Recorder 60% -> 98% con `TTestOpenGlThunkCalls` (una prova per ognuna delle 110 thunk, con funzioni finte al posto di dglOpenGL: argomenti inoltrati e riga scritta). Doom3 81% -> 90% con prove senza dati di gioco di stub headless, funzioni Sys_, file e cartelle del motore, passi e collegamenti senza gioco, cvar, material delle gui, log del suono e libreria dei modelli; margine di 17 righe, restano `RenderSummary` (89 righe), `View.EntityModels`, `GuiSystem`, `GuiDrawing`. GameHost resta al 53% (finestra, GDI e audio veri). Nessun difetto di produzione trovato.
- **L5 (2026-12-19), numeri misurati in questa sessione a Win32 (prima -> dopo)**: **XcomBattlescape** 2333 / 2623 (88%) -> **2513 (95%)** con `TTestXcomUnitSprite` (102 test, nessun dato di gioco: unita' fatte a mano con regole YAML e set di fotogrammi dove ogni fotogramma ha un pixel o un colore che dice quale e'; la fixture dice quale fotogramma e' stato disegnato, dove e quale per ultimo; routine 0, 4, 10-21 di `UnitSprite`, 1-9 e 22 di `UnitSpriteUfo`, ricolorazione, routine non portata); **XcomBattle (Battle)** 9616 / 10668 (90,1%) -> **9636 (90,3%)** con `TTestXcomKillStatistics` (8) e `TTestXcomShotRanges` (3); suite 410 -> 523 test, 0 falliti. Una mutazione delle costanti di `UnitSpriteUfo` (`RARM_1H`, `OFF_X3`) fa fallire 3 test. **Q3Render** 5112 / 5723 (89%) -> **5178 (90%)** con `GlStateBits` (25), `TextureStoreEdges` (11) e `AdapterEdges` (8); 220 test. **Quake3** 4137 / 4519 (**91%**), 473 test, 0 ignorati (compresi quelli della categoria OpenArena: i dati si trovano), nessun test nuovo: il 88% della tabella precedente era su 3794 righe, la cartella e' cresciuta. **Q3Host** 6811 / 7877 (86%) -> **7092 (90%)**, margine di 3 righe, con `DownloadDiskFiles` (19, cartelle temporanee), `BotNullRouter` (8), `ReferencingFiles` (11), `LanServers` (20), `BotEntitySource` (4), `SoundAdapterCalls` (7), `PureVerifierEdges` (18) e in piu' test nelle fixture `ClientDemo` (3 argomenti nil) e `GameWorld` (3: dimensioni fuori limite, modello di brush, modello ruotato); 466 test. **D3Game**: unione D3Game + D3Host sulla cartella `IdTech4\D3Game` misurata ora: **85%** (14918 / 17500, mancano 832 righe), non toccata: restano `renderpresenter` (160 righe, 34%), `physicsrigidbody` (150), `ai` (103), le unit `af.*` della figura articolata (circa 700 righe, vincoli e corpi: servono corpi rigidi e contatti veri), `physics.monster`, `ai.movement`, `ai.pathpredictor`. **GameHost** (53%, finestra e dispositivi) e **Common** (4%, codice storico del motore) non toccate per i motivi della tabella; **Aas** non rimisurata (95% con i dati di OpenArena). Misurare piu' progetti insieme fa collidere `dunitx-results.xml`: una misura alla volta. Nessun difetto di produzione trovato, nessun sorgente di produzione toccato.
- **Ddc (2026-12-24)**: nuovo progetto `Tests.Ddc` (54 test a Win32 e a Win64; 56 dopo la correzione dell'handle in `ddc_base`, copertura non rimisurata). Misura: `Tools\Copertura.ps1 -Test Ddc -Cartella Framework\Scripting\Ddc`. Restano scoperte `cmdline_compiler` (composition root di ddc.exe, 9 righe: con gli argomenti del processo di test attende un tasto) e la lettura vera della tastiera in `Console.Windows` (3 righe).
