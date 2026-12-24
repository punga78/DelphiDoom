# Copertura dei test (issue #270)

Misura a Win32, Debug, con DelphiCodeCoverage (`Tools\Copertura.ps1 -Test <Nome>`, mappa Detailed, solo le unit della cartella della libreria). Data: 2026-12-15. Le righe sono quelle eseguibili che il linker mette nella mappa (non le righe di testo). Un progetto di test per libreria: la riga e' il nome del progetto `Tests\DelphiDoom.Tests.<Nome>`.

Per rifare una misura: `Tools\Compila-Interbloccato.ps1 -Progetti Tests/DelphiDoom.Tests.<Nome> -Configurazione Debug`, poi `Tools\Copertura.ps1 -Test <Nome> -SenzaCompilare`.

| Libreria | Copertura | Righe coperte / totali | Test passati | Esito | Misurata |
|---|---|---|---|---|---|
| Aas | 95% | 8058 / 8433 | 341 | verde | 2026-12-24 |
| Acs | 94% | 1961 / 2077 | 161 | verde | 2026-12-24 |
| Actions | 98% | 151 / 153 | 45 | verde | 2026-12-24 |
| ActorDef | 95% | 1676 / 1757 | 102 | verde | 2026-12-24 |
| Audio | 98% | 2815 / 2861 | 467 | verde | 2026-12-24 |
| AudioMix | 98% | 602 / 612 | 87 | verde | 2026-12-24 |
| Automap | 100% | 535 / 535 | 81 | verde | 2026-12-24 |
| Blockmap | 98% | 255 / 259 | 26 | verde | 2026-12-24 |
| BotAi | 95% | 5683 / 5955 | 192 | verde | 2026-12-24 |
| Bytes | 98% | 115 / 117 | 25 | verde | 2026-12-24 |
| Cinematic | 99% | 1119 / 1130 | 222 | verde | 2026-12-24 |
| Clock | 100% | 133 / 133 | 36 | verde | 2026-12-24 |
| Collision | 94% | 5556 / 5885 | 158 | verde | 2026-12-24 |
| CommandLine | 100% | 367 / 367 | 108 | verde | 2026-12-24 |
| Common | 4% | 99 / 2224 | 46 | verde | non rimisurata (al piu' 2026-12-19) |
| Compression | 96% | 1066 / 1101 | 21 | verde | 2026-12-24 |
| Configuration | 99% | 359 / 362 | 66 | verde | 2026-12-24 |
| Console | 98% | 3085 / 3137 | 431 | verde | non rimisurata (al piu' 2026-12-19) |
| D3Game | 85% | 14918 / 17500 (unione D3Game + D3Host sulla cartella, misura del 2026-12-19: la cartella e' cresciuta da 13600 righe) | 173 + 577 (D3Host) | verde | non rimisurata (al piu' 2026-12-19) |
| D3Host | 95% | 2075 / 2171 | 402 | verde | non rimisurata (al piu' 2026-12-19) |
| Decl | 98% | 7923 / 8081 | 592 | verde | 2026-12-24 |
| Definitions | 100% | 216 / 216 | 87 | verde | 2026-12-24 |
| Dehacked | 98% | 1271 / 1290 | 138 | verde | 2026-12-24 |
| Demo | 100% | 209 / 209 | 25 | verde | 2026-12-24 |
| DoomScript | 96% | 4351 / 4490 | 324 | verde | 2026-12-24 |
| DynLights | 99% | 533 / 536 | 39 | verde | 2026-12-24 |
| Endoom | 99% | 654 / 657 | 115 | verde | 2026-12-24 |
| EndoomEditor | 97% | 511 / 522 | 56 | verde | 2026-12-24 |
| EngineSystem | 93% | 759 / 808 | 131 | 1 fallito (vedi note) | 2026-12-24 |
| Flic | 95% | 303 / 317 | 9 | verde | 2026-12-24 |
| Font | 99% | 421 / 423 | 94 | verde | 2026-12-24 |
| FontEditor | 92% | 431 / 466 | 35 | verde | 2026-12-24 |
| GameData | 97% | 179 / 183 | 40 | verde | 2026-12-24 |
| GameHost | 67% | 454 / 671 | 112 | verde | 2026-12-24 |
| Geometry | 92% | 5004 / 5384 | 294 | verde | 2026-12-24 |
| Glbsp | 94% | 3155 / 3333 | 146 | verde | 2026-12-24 |
| GlMath | 100% | 159 / 159 | 19 | verde | 2026-12-24 |
| Greed | 90% | 15395 / 16990 | 1308 | verde | non rimisurata (al piu' 2026-12-19) |
| Gui | 96% | 8508 / 8816 | 413 | verde | 2026-12-24 |
| Hud | 100% | 737 / 737 | 168 | verde | 2026-12-24 |
| Ide | 96% | 1804 / 1870 | 265 | verde | 2026-12-24 |
| IdLib.Containers | 98% | 271 / 276 | 45 | verde | 2026-12-24 |
| IdLib.Hashing | 100% | 185 / 185 | 6 | verde | 2026-12-24 |
| IdLib.Math | 99% | 1149 / 1150 | 18 | verde | 2026-12-24 |
| IdLib.Text | 92% | 1873 / 2015 | 15 | verde | 2026-12-24 |
| IdTech | 100% | 80 / 80 | 17 | verde | 2026-12-24 |
| Imaging | 98% | 1510 / 1540 | 283 | verde | 2026-12-24 |
| Input | 99% | 337 / 339 | 59 | verde | 2026-12-24 |
| Iwad | 96% | 385 / 398 | 90 | verde | 2026-12-24 |
| Jpeg | 96% | 1866 / 1936 | 206 | verde | 2026-12-24 |
| Keen | 94% | 9515 / 10114 | 950 | verde | 2026-12-24 |
| Launcher | 100% | 117 / 117 | 52 | verde | 2026-12-24 |
| Logging | 100% | 58 / 58 | 13 | verde | 2026-12-24 |
| M2m | 94% | 474 / 501 | 69 | verde | 2026-12-24 |
| MapFile | 98% | 3539 / 3604 | 382 | verde | 2026-12-24 |
| MapInfo | 98% | 694 / 702 | 59 | verde | 2026-12-24 |
| MathCore | 95% | 9085 / 9471 | 408 | verde | non rimisurata (al piu' 2026-12-19) |
| Midi | 94% | 223 / 235 | 55 | verde | 2026-12-24 |
| Mikmod | 93% | 2196 / 2345 | 315 | verde | 2026-12-24 |
| Models | 97% | 8400 / 8613 | 742 | verde | 2026-12-24 |
| Mp3 | 92% | 2190 / 2378 | 96 | verde | 2026-12-24 |
| MusInfo | 98% | 129 / 131 | 60 | verde | 2026-12-24 |
| Net | 97% | 1305 / 1336 | 249 | verde | non rimisurata (al piu' 2026-12-19) |
| Nodes | 98% | 559 / 566 | 136 | verde | 2026-12-24 |
| Obituary | 100% | 96 / 96 | 44 | verde | 2026-12-24 |
| Ogg | 95% | 762 / 794 | 66 | verde | 2026-12-24 |
| Opl | 95% | 1175 / 1224 | 44 | verde | 2026-12-24 |
| Palette | 99% | 676 / 681 | 130 | verde | 2026-12-24 |
| Parity | 97% | 875 / 895 | 229 | verde | 2026-12-24 |
| Platform | 90% | 416 / 460 | 123 | verde | 2026-12-24 |
| Pmove | 98% | 1353 / 1371 | 85 | verde | non rimisurata (al piu' 2026-12-19) |
| Png | 94% | 1045 / 1102 | 158 | verde | 2026-12-24 |
| Q3Host | 90% | 7092 / 7877 | 466 | verde | non rimisurata (al piu' 2026-12-19) |
| Q3Render | 91% | 6470 / 7108 | 303 | verde | 2026-12-24 |
| Quake3 | 92% | 4425 / 4807 | 522 | verde | 2026-12-24 |
| Qvm | 96% | 953 / 984 | 237 | verde | non rimisurata (al piu' 2026-12-19) |
| Racing | 96% | 1386 / 1435 | 240 | verde | 2026-12-24 |
| Radix | 95% | 4156 / 4337 | 807 | verde | 2026-12-24 |
| Renderer | 93% | 1263 / 1350 | 217 | verde | 2026-12-24 |
| Scanner | 92% | 5161 / 5609 | 190 | verde | 2026-12-24 |
| Screenshot | 96% | 208 / 215 | 51 | verde | 2026-12-24 |
| Script | 92% | 1168 / 1260 | 131 | verde | 2026-12-24 |
| ScriptHost | 97% | 3920 / 4038 | 476 | verde | 2026-12-24 |
| Serializer | 90% | 702 / 779 | 79 | verde | 2026-12-24 |
| Sndfile | 90% | 5255 / 5828 | 129 | verde | 2026-12-24 |
| Specials | 100% | 39 / 39 | 11 | verde | 2026-12-24 |
| Speed | 94% | 2226 / 2354 | 214 | verde | 2026-12-24 |
| TableExport | 96% | 1894 / 1957 | 189 | verde | 2026-12-24 |
| Texture | 96% | 1931 / 1991 | 274 | verde | 2026-12-24 |
| TextureDefs | 98% | 297 / 301 | 106 | verde | 2026-12-24 |
| Thinkers | 97% | 1610 / 1644 | 396 | verde | 2026-12-24 |
| Threading | 97% | 362 / 373 | 82 | verde | 2026-12-24 |
| ToolsCore | 99% | 291 / 293 | 53 | verde | 2026-12-24 |
| Udmf | 97% | 1367 / 1403 | 164 | verde | 2026-12-24 |
| Video | 97% | 1405 / 1447 | 185 | verde | 2026-12-24 |
| Voxel | 97% | 1158 / 1187 | 123 | verde | 2026-12-24 |
| VoxelEditor | 98% | 2276 / 2321 | 215 | verde | 2026-12-24 |
| Wad | 94% | 2763 / 2924 | 392 | verde | 2026-12-24 |
| War | 97% | 15910 / 16257 | 1916 | verde | non rimisurata (al piu' 2026-12-19) |
| XcomBattle | 90% | 9636 / 10668 (Battle) + 2513 / 2623 (Battlescape, 95%) | 523 | verde | non rimisurata (al piu' 2026-12-19) |
| XcomBattleStates | 90% | 3918 / 4351 | 226 | verde | non rimisurata (al piu' 2026-12-19) |
| XcomDebriefing | 90% | 1534 / 1693 | 55 | verde | non rimisurata (al piu' 2026-12-19) |
| XcomEngine | 90% | 4774 / 5285 | 1315 | verde | non rimisurata (al piu' 2026-12-19) |
| XcomGeoscape | 90% | 5329 / 5905 (unione XcomTour + XcomGeoscape + XcomDebriefing) | 192 + 228 | verde | 2026-12-24 |
| XcomMod | 90% | 4085 / 4535 | 130 | verde | non rimisurata (al piu' 2026-12-19) |
| XcomSave | 94% | 1552 / 1634 | 102 | verde | non rimisurata (al piu' 2026-12-19) |
| XcomStrategy | 90% | 2081 / 2312 | 68 | verde | non rimisurata (al piu' 2026-12-19) |
| XcomSurface | 95% | 1720 / 1796 | 190 | verde | non rimisurata (al piu' 2026-12-19) |
| XcomUfopaedia | 93% | 1023 / 1091 | 82 | verde | non rimisurata (al piu' 2026-12-19) |
| Xmi | 98% | 987 / 1005 | 126 | verde | 2026-12-24 |
| Yaml | 92% | 4341 / 4668 | 95 | verde | 2026-12-24 |
| Zlib | 97% | 234 / 239 | 56 | verde | non rimisurata (al piu' 2026-12-19) |
| Zone | 99% | 153 / 154 | 42 | verde | 2026-12-24 |
| D3Render | 93% | 5436 / 5789 | 215 | verde | 2026-12-24 |
| D3Sound | 92% | 835 / 904 (suite D3Host) | 750 | verde | 2026-12-24 |
| GameMath | 98% | 762 / 775 (suite MathCore; il resto sono tabelle costanti) | 408 | verde | 2026-12-24 |
| GlAutomap | 100% | 78 / 78 (suite OpenGl) | 260 | verde | 2026-12-24 |
| GlContext | 100% | 41 / 41 (suite OpenGl) | 260 | verde | 2026-12-24 |
| GlLevel | 97% | 195 / 199 (suite OpenGl) | 260 | verde | 2026-12-24 |
| GlScene | 93% | 148 / 158 (suite OpenGl) | 260 | verde | 2026-12-24 |
| GlTexture | 98% | 196 / 198 (suite OpenGl) | 260 | verde | 2026-12-24 |
| Info | 96% | 415 / 428 (suite InfoTables) | 83 | verde | 2026-12-24 |
| NetQ3 | 97% | 1616 / 1665 (suite Net) | 322 | verde | 2026-12-24 |
| NetTransport | 92% | 499 / 537 (suite Net, sole unit collegate) | 322 | verde | 2026-12-24 |
| OpenGl\Legacy | parziale | 132 / 133 sulle 5 unit collegate dalla suite OpenGl; 67 unit non collegate | 260 | verde | 2026-12-24 |
| XcomAudio | 98% | 1056 / 1069 (suite XcomEngine) | 1353 | verde | 2026-12-24 |
| XcomBasescape | 91% | 5121 / 5602 (unione XcomTour + XcomGeoscape + XcomDebriefing) | 192 + 228 + 55 | verde | 2026-12-24 |
| XcomFormats | 99% | 743 / 749 (suite Xcom) | 240 | verde | 2026-12-24 |
| XcomMenu | 91% | 2664 / 2926 (suite XcomEngine) | 1353 | verde | 2026-12-24 |
| XcomUi | 92% | 2465 / 2665 (suite XcomEngine) | 1353 | verde | 2026-12-24 |
| D3Backend | non misurata | | | fuori da questo lavoro | |
| Doom3 | non misurata | | | ramo non ancora unito | |
| Ddc | non misurata | | | ramo non ancora unito | |
| OpenGlBinding\Recorder | non misurata | | | ramo non ancora unito | |
| ScriptEngine | non misurata | | | nessun progetto di test: richiede il motore | |
| GameState | nessuna riga eseguibile | | | solo un'interfaccia | |
| OpenGlBinding | non misurata | | | binding di terzi (dglOpenGL) | |
| PascalScript | non misurata | | | codice di terzi | |

## Non misurate

Programmi e codice dei giochi, non librerie: `IdTech1\Base`, `Doom`, `Heretic`, `Hexen`, `Strife` (codice storico del motore), `Games\OpenXcom` (programma Xcom32: 92% sulle sole unit che XcomEngine collega, 7 unit non collegate da nessuna suite misurata), `Strumenti\DD_IDE` e `DD_Tools` (finestre VCL). Progetti di test trasversali senza una libreria propria: AsmParity, Rules*, Win64, XcomTour.

La tabella ha la colonna `Misurata`: le righe "non rimisurata" tengono il numero precedente. La rimisura completa del 2026-12-24 e' stata fermata perche' rallentava le altre attivita' sulla macchina.

## Sotto il 90% e perche'

| Libreria | % | Motivo |
|---|---|---|
| Common | 4% (tabella) | codice storico del motore; un ramo non ancora unito la porta avanti |
| GameHost | 67% (era 53%) | restano `Win.Window` (serve un handle: creazione, stile, schermo intero, messaggi), `Win.PcmOutput` (apre il dispositivo audio), il disegno di `Win.GdiVideoDevice`: finestra e audio veri, esclusi da DUnitX |
| D3Game | 85% (non rimisurata) | corpi rigidi, AAS e contatti veri; un ramo non ancora unito la porta avanti |
| OpenGl\Legacy | non misurabile per intero | 67 unit su 72 non sono collegate dalla suite OpenGl; le quattro suite per gioco non hanno dato la misura (`dunitx-results.xml` occupato da un'altra esecuzione) e non sono state ripetute |

## Note

- **2026-12-24 (#270)**: misurate le librerie che mancavano; rimisurate in parte le altre. Test nuovi: GameHost (tastiera, finestra/GDI/PCM senza handle, interfacce facoltative del selettore: 89 -> 112) e NetTransport (`TNetDatagramPeerTransport` con un socket in memoria: suite Net 322 superati, 11 ignorati). Nessun difetto di produzione trovato.
- **Trappole di `Copertura.ps1`**: senza `-Cartella` le librerie Xcom (`XcomBattle`, ...) non si trovano in `Strati.psd1`, e `Audio` puo' prendere `Framework\Audio` con tutte le sottocartelle (il numero della tabella e' la sola radice). Due misure insieme nello stesso albero si contendono `dunitx-results.xml` e una finisce a 0%.
- **Qvm**: sotto CodeCoverage la misura e' rimasta bloccata 47 minuti (CodeCoverage a CPU piena, il test a 22 s) ed e' stata fermata; il numero resta quello precedente. Senza copertura la suite passa (237 su 237).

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
- **L5 (2026-12-19), numeri misurati in questa sessione a Win32 (prima -> dopo)**: **XcomBattlescape** 2333 / 2623 (88%) -> **2513 (95%)** con `TTestXcomUnitSprite` (102 test, nessun dato di gioco: unita' fatte a mano con regole YAML e set di fotogrammi dove ogni fotogramma ha un pixel o un colore che dice quale e'; la fixture dice quale fotogramma e' stato disegnato, dove e quale per ultimo; routine 0, 4, 10-21 di `UnitSprite`, 1-9 e 22 di `UnitSpriteUfo`, ricolorazione, routine non portata); **XcomBattle (Battle)** 9616 / 10668 (90,1%) -> **9636 (90,3%)** con `TTestXcomKillStatistics` (8) e `TTestXcomShotRanges` (3); suite 410 -> 523 test, 0 falliti. Una mutazione delle costanti di `UnitSpriteUfo` (`RARM_1H`, `OFF_X3`) fa fallire 3 test. **Q3Render** 5112 / 5723 (89%) -> **5178 (90%)** con `GlStateBits` (25), `TextureStoreEdges` (11) e `AdapterEdges` (8); 220 test. **Quake3** 4137 / 4519 (**91%**), 473 test, 0 ignorati (compresi quelli della categoria OpenArena: i dati si trovano), nessun test nuovo: il 88% della tabella precedente era su 3794 righe, la cartella e' cresciuta. **Q3Host** 6811 / 7877 (86%) -> **7092 (90%)**, margine di 3 righe, con `DownloadDiskFiles` (19, cartelle temporanee), `BotNullRouter` (8), `ReferencingFiles` (11), `LanServers` (20), `BotEntitySource` (4), `SoundAdapterCalls` (7), `PureVerifierEdges` (18) e in piu' test nelle fixture `ClientDemo` (3 argomenti nil) e `GameWorld` (3: dimensioni fuori limite, modello di brush, modello ruotato); 466 test. **D3Game**: unione D3Game + D3Host sulla cartella `IdTech4\D3Game` misurata ora: **85%** (14918 / 17500, mancano 832 righe), non toccata: restano `renderpresenter` (160 righe, 34%), `physicsrigidbody` (150), `ai` (103), le unit `af.*` della figura articolata (circa 700 righe, vincoli e corpi: servono corpi rigidi e contatti veri), `physics.monster`, `ai.movement`, `ai.pathpredictor`. **GameHost** (53%, finestra e dispositivi) e **Common** (4%, codice storico del motore) non toccate per i motivi della tabella; **Aas** non rimisurata (95% con i dati di OpenArena). Misurare piu' progetti insieme fa collidere `dunitx-results.xml`: una misura alla volta. Nessun difetto di produzione trovato, nessun sorgente di produzione toccato.