# Copertura dei test (issue #270)

Misura a Win32, Debug, con DelphiCodeCoverage (`Tools\Copertura.ps1 -Test <Nome>`, mappa Detailed, solo le unit della cartella della libreria). La data di ogni misura e' nell'ultima colonna. Le righe sono quelle eseguibili che il linker mette nella mappa (non le righe di testo). Un progetto di test per libreria: la riga e' il nome del progetto `Tests\DelphiDoom.Tests.<Nome>`.

Per rifare una misura: `Tools\Compila-Interbloccato.ps1 -Progetti Tests/DelphiDoom.Tests.<Nome> -Configurazione Debug`, poi `Tools\Copertura.ps1 -Test <Nome> -SenzaCompilare`. Un solo CodeCoverage alla volta, e nessun altro eseguibile di test della stessa cartella in esecuzione (scrivono tutti `dunitx-results.xml`). `Copertura.ps1` ricava la cartella dal nome del progetto in `docs\Strati.psd1`: per le librerie `Xcom*` (cartella `Games\Xcom\<Nome>`) e per le righe "suite ..." va passata con `-Cartella`.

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
| Common | 93% | 2091 / 2237 | 221 | verde | 2026-12-24 |
| Compression | 96% | 1066 / 1101 | 21 | verde | 2026-12-24 |
| Configuration | 99% | 359 / 362 | 66 | verde | 2026-12-24 |
| Console | 98% | 3104 / 3158 | 439 | verde | 2026-12-25 |
| D3Game | 90% | 22625 / 25116 (unione D3Game + D3Host sulla cartella) | 271 + 679 (D3Host) | verde | 2026-12-24 |
| D3Host | 95% | 2075 / 2171 | 679 | verde | 2026-12-24 |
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
| GameHost | 67% | 454 / 671 | 112 | verde | 2026-12-25 |
| Geometry | 92% | 5004 / 5384 | 294 | verde | 2026-12-24 |
| Glbsp | 94% | 3155 / 3333 | 146 | verde | 2026-12-24 |
| GlMath | 100% | 159 / 159 | 19 | verde | 2026-12-24 |
| Greed | 90% | 15395 / 16990 | 1308 | verde | 2026-12-25 |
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
| MathCore | 95% | 9085 / 9471 | 408 | verde | 2026-12-25 |
| Midi | 94% | 223 / 235 | 55 | verde | 2026-12-24 |
| Mikmod | 93% | 2196 / 2345 | 315 | verde | 2026-12-24 |
| Models | 97% | 8400 / 8613 | 742 | verde | 2026-12-24 |
| Mp3 | 92% | 2190 / 2378 | 96 | verde | 2026-12-24 |
| MusInfo | 98% | 129 / 131 | 60 | verde | 2026-12-24 |
| Net | 97% | 1305 / 1336 | 322 | verde | 2026-12-25 |
| Nodes | 98% | 559 / 566 | 136 | verde | 2026-12-24 |
| Obituary | 100% | 96 / 96 | 44 | verde | 2026-12-24 |
| Ogg | 95% | 762 / 794 | 66 | verde | 2026-12-24 |
| Opl | 95% | 1175 / 1224 | 44 | verde | 2026-12-24 |
| Palette | 99% | 676 / 681 | 130 | verde | 2026-12-24 |
| Parity | 97% | 875 / 895 | 229 | verde | 2026-12-24 |
| Platform | 90% | 416 / 460 | 123 | verde | 2026-12-24 |
| Pmove | 98% | 1353 / 1371 | 85 | verde | 2026-12-25 |
| Png | 94% | 1045 / 1102 | 158 | verde | 2026-12-24 |
| Q3Host | 90% | 8223 / 9039 | 595 | verde | 2026-12-25 |
| Q3Render | 91% | 6470 / 7108 | 303 | verde | 2026-12-24 |
| Quake3 | 92% | 4425 / 4807 | 522 | verde | 2026-12-24 |
| Qvm | 95% | 935 / 984 (senza `Fuzz`, vedi Note) | 230 | verde | 2026-12-25 |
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
| War | 97% | 16917 / 17317 | 1990 | verde | 2026-12-25 |
| XcomBattle | 90% | 9658 / 10686 (Battle) + 2513 / 2623 (Battlescape, 95%) | 525 | verde | 2026-12-25 |
| XcomBattleStates | 90% | 3950 / 4363 | 230 | verde | 2026-12-25 |
| XcomDebriefing | 90% | 1529 / 1681 | 57 | verde | 2026-12-25 |
| XcomEngine | 90% | 4877 / 5406 | 1362 | verde | 2026-12-25 |
| XcomGeoscape | 90% | 5329 / 5905 (unione XcomTour + XcomGeoscape + XcomDebriefing) | 192 + 228 | verde | 2026-12-24 |
| XcomMod | 90% | 4085 / 4535 | 130 | verde | 2026-12-25 |
| XcomSave | 91% | 3890 / 4258 (unione XcomSave + XcomStrategy + XcomDebriefing + XcomGeoscape + XcomTour sulla cartella; 78% con la sola XcomSave) | 102 + 68 + 57 + 228 + 194 | verde | 2026-12-25 |
| XcomStrategy | 90% | 2084 / 2315 | 68 | verde | 2026-12-25 |
| XcomSurface | 93% | 3859 / 4112 (tutta la cartella) | 298 | verde | 2026-12-25 |
| XcomUfopaedia | 93% | 1023 / 1091 | 82 | verde | 2026-12-25 |
| Xmi | 98% | 987 / 1005 | 126 | verde | 2026-12-24 |
| Yaml | 92% | 4341 / 4668 | 95 | verde | 2026-12-24 |
| Zlib | 97% | 234 / 239 | 56 | verde | 2026-12-25 |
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
| XcomAudio | 98% | 1056 / 1069 (suite XcomEngine) | 1362 | verde | 2026-12-25 |
| XcomBasescape | 91% | 5121 / 5602 (unione XcomTour + XcomGeoscape + XcomDebriefing) | 192 + 228 + 55 | verde | 2026-12-24 |
| XcomFormats | 99% | 743 / 749 (suite Xcom) | 240 | verde | 2026-12-24 |
| XcomMenu | 91% | 2664 / 2926 (suite XcomEngine) | 1362 | verde | 2026-12-25 |
| XcomUi | 92% | 2465 / 2665 (suite XcomEngine) | 1362 | verde | 2026-12-25 |
| D3Backend | 96% | 4645 / 4790 (unione D3Backend + D3BackendScene; 4176 / 4310 con la sola D3Backend) | 224 + 44 (D3BackendScene, 1 ignorato) | verde | 2026-12-24 |
| Doom3 | 90% | 2107 / 2322 (suite D3Host) | 743 | verde | 2026-12-24 |
| Ddc | 96% | 314 / 326 | 54 | verde | 2026-12-24 |
| OpenGlBinding\Recorder | 98% | 1119 / 1132 (suite OpenGl) | 372 | verde | 2026-12-25 |
| Base | 0% | nessuna unit di `IdTech1\Base` collegata | 18 | verde | 2026-12-24 |

## Non misurate

| Cosa | Motivo |
|---|---|
| ScriptEngine | nessun progetto di test: richiede il motore |
| GameState | nessuna riga eseguibile (solo un'interfaccia) |
| OpenGlBinding | binding di terzi (`dglOpenGL`); il `Recorder` ha la sua riga |
| PascalScript | codice di terzi |
| Heretic, Hexen, Strife (`IdTech1\`) | codice storico di gioco, non librerie: le regole sono provate da `Rules.*` |
| `Games\OpenXcom` | programma (composition root), non libreria |
| AsmParity, Win64 (progetti di test) | parita' dell'assembler e dimensioni dei record: nessuna libreria |

## Sotto il 90% e perche'

| Libreria | Motivo |
|---|---|
| Base | `IdTech1\Base` e' codice storico del motore: le unit non sono collegate al progetto di test, che prova solo cio' che ne e' stato estratto |
| GameHost | piattaforma dei giochi: finestra, GDI/OpenGL su schermo e dispositivo audio veri non si provano senza finestra ne' audio |
| OpenGl\Legacy | renderer OpenGL storico: 67 unit richiedono il motore e un contesto GL |

## Note

- **EngineSystem**: sotto il debugger di CodeCoverage fallisce `TTestWindowsCrashLogger.DovrebbeScrivereIlRapportoDiUnCrashVero` (il debugger intercetta il crash provocato dal test). Senza copertura la suite passa.
- **Dati non versionati**: Aas, Q3Host, Quake3 (OpenArena) e le librerie Xcom (TFTD) usano `Reference\`, cercata risalendo dall'eseguibile; senza, i test sono ignorati e la copertura scende.
- **Unioni**: le righe "unione ..." si ricalcolano con `Tools\CoperturaUnione.ps1` dopo aver misurato ogni progetto.
- **Durata**: Greed, XcomBattle (circa un'ora ciascuna a macchina carica) e War (36 minuti) sono le misure lunghe: lanciarle senza `timeout` brevi.
- **Qvm**: i programmi casuali della fixture `Fuzz` sollevano decine di migliaia di eccezioni, che il debugger di CodeCoverage gestisce una per una e la misura non finisce in tempi utili. La cifra e' presa con `--run` sulle altre dieci fixture (comando di `Copertura.ps1 -SoloComando` con `-a "^-^-run:..."` in piu'); `Fuzz` passa senza copertura.
- **Cifre cambiate senza che cambi il codice**: XcomSurface e XcomSave sono ora misurate su tutta la cartella (prima un sottoinsieme delle unit).
