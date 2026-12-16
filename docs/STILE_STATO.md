# Stato dello stile del codice

File generato da `Tools\Verifica\Controlla-Stile.ps1 -Completo` il 2026-12-11 (commit di partenza 64d4132be): non si modifica a mano. Regole, modi ed eccezioni: [STILE.md](STILE.md) (issue #260).

## Riepilogo

| Voce | Valore |
|---|---:|
| Unit scansionate (.pas e .dpr) | 7276 |
| Unit conformi (nessuna violazione, escluse le informative) | 397 (5.5%) |
| Unit con violazioni | 6879 |
| Violazioni (escluse le informative) | 78381 |
| Violazioni informative (S17) | 10065 |
| Unit enormi (oltre 3000 righe o in docs\StileEnormi.txt) | 31 |
| Unit escluse (terze parti, docs\StileEsclusi.txt) | 180 |
| Unit non analizzate (errore dello strumento) | 0 |

## Violazioni per regola

| Regola | Gravita | Cosa chiede | Violazioni | Unit coinvolte | di cui procedurali |
|---|---|---|---:|---:|---:|
| S02 | media | intestazione di licenza {****...} nelle prime righe | 1 | 1 | - |
| S03 | media | {$I <file>} subito dopo la riga unit | 6802 | 6802 | - |
| S04 | bassa | direttive {$IFDEF/IFNDEF/ELSE/ENDIF/IF} a colonna 0 | 0 | 0 | - |
| S05 | alta | una sola classe, record o interfaccia principale per unit | 1138 | 1138 | - |
| S06 | media | nomi dei tipi T/I/E + PascalCase (eccezioni E...) | 544 | 193 | - |
| S07 | media | campi privati e protetti con prefisso F | 200 | 33 | - |
| S08 | media | parametri con prefisso A | 23469 | 694 | 9970 |
| S09 | media | variabili locali con prefisso L | 16135 | 576 | 6390 |
| S10 | media | string e record per valore con const, var o out | 133 | 37 | 61 |
| S11 | alta | "except end" vuoto | 0 | 0 | - |
| S12 | media | begin su riga propria | 0 | 0 | - |
| S13 | bassa | membri pubblici con /// <summary> | 25761 | 3605 | - |
| S14 | media | Assigned() al posto di = nil e <> nil | 3641 | 664 | - |
| S15 | bassa | nessun TAB nei sorgenti | 0 | 0 | - |
| S16 | alta | niente asm ne {$L} nel codice | 91 | 8 | - |
| S17 | bassa | righe fino a 120 colonne (informativa) | 10065 | 2075 | - |
| S18 | media | messaggi delle eccezioni in costanti S..., non stringhe letterali | 466 | 231 | - |

Nota su S05: la regola e' applicata alla lettera (classi, record e interfacce di primo livello, escluse eccezioni, dichiarazioni anticipate, tipi annidati e unit `*.Types`); 229 unit `*.Intf` su 1138 hanno piu' interfacce e rientrano nel conteggio: se vanno ammesse, si decide qui e si aggiorna docs\STILE.md.

Nota su S13: la regola copre i membri pubblici di classi, record e interfacce di primo livello della sezione interface; le violazioni sono 21701 in classi, 869 in record e 3191 in interfacce (per chiedere solo le classi si restringe la regola e si aggiorna docs\STILE.md).

## Per cartella di primo livello

| Cartella | Unit | Conformi | Violazioni |
|---|---:|---:|---:|
| `(radice)` | 1 | 1 | 0 |
| `Framework` | 1164 | 10 | 9746 |
| `Games` | 1235 | 18 | 7233 |
| `IdTech1` | 1423 | 61 | 40688 |
| `IdTech4` | 889 | 112 | 4428 |
| `Strumenti` | 146 | 3 | 1669 |
| `Tests` | 2274 | 186 | 12043 |
| `Tools` | 144 | 6 | 2574 |

## Per cartella di secondo livello

| Cartella | Unit | Conformi | Violazioni |
|---|---:|---:|---:|
| `(radice)` | 1 | 1 | 0 |
| `Framework\Audio` | 54 | 0 | 206 |
| `Framework\AudioMix` | 11 | 0 | 30 |
| `Framework\Base\Bytes` | 4 | 0 | 19 |
| `Framework\Formati\Cinematic` | 30 | 0 | 113 |
| `Framework\Base\Clock` | 8 | 0 | 35 |
| `Framework\Base\CommandLine` | 14 | 0 | 65 |
| `Framework\Formati\Compression` | 12 | 0 | 38 |
| `Framework\Base\Configuration` | 10 | 0 | 95 |
| `Framework\Base\Console` | 58 | 0 | 347 |
| `Framework\Scripting\Ddc` | 3 | 1 | 82 |
| `Framework\Formati\Flic` | 2 | 0 | 12 |
| `Framework\Sistema\GameHost` | 25 | 0 | 87 |
| `Framework\Matematica\GameMath` | 19 | 0 | 350 |
| `Framework\Matematica\Geometry` | 17 | 0 | 238 |
| `Framework\Matematica\IdLib` | 26 | 0 | 521 |
| `Framework\Formati\Imaging` | 26 | 0 | 83 |
| `Framework\Sistema\Input` | 11 | 0 | 71 |
| `Framework\Formati\Jpeg` | 37 | 1 | 116 |
| `Framework\Base\Logging` | 5 | 0 | 16 |
| `Framework\Audio\Midi\M2m` | 10 | 0 | 21 |
| `Framework\Matematica\MathCore` | 89 | 0 | 1455 |
| `Framework\Audio\Midi\Midi` | 9 | 0 | 25 |
| `Framework\Audio\Formati\Mikmod` | 28 | 1 | 148 |
| `Framework\Formati\Models` | 121 | 0 | 906 |
| `Framework\Audio\Formati\Mp3` | 24 | 1 | 472 |
| `Framework\Sistema\NetTransport` | 5 | 0 | 12 |
| `Framework\Audio\Formati\Ogg` | 7 | 0 | 35 |
| `Framework\Sistema\OpenGlBinding` | 12 | 0 | 247 |
| `Framework\Audio\Midi\Opl` | 13 | 0 | 99 |
| `Framework\Formati\Palette` | 25 | 0 | 81 |
| `Framework\Sistema\Platform` | 21 | 0 | 91 |
| `Framework\Formati\Png` | 26 | 1 | 80 |
| `Framework\Base\Scanner` | 48 | 0 | 346 |
| `Framework\Sistema\Screenshot` | 11 | 0 | 28 |
| `Framework\Scripting\Script` | 13 | 1 | 128 |
| `Framework\Scripting\ScriptHost` | 78 | 0 | 1368 |
| `Framework\Base\Serializer` | 14 | 0 | 73 |
| `Framework\Audio\Formati\Sndfile` | 6 | 1 | 20 |
| `Framework\Audio\Formati\Sound` | 49 | 0 | 158 |
| `Framework\Formati\Texture` | 33 | 0 | 92 |
| `Framework\Base\Threading` | 10 | 0 | 36 |
| `Framework\Sistema\Video` | 29 | 0 | 140 |
| `Framework\Formati\Wad` | 58 | 1 | 483 |
| `Framework\Audio\Midi\Xmi` | 20 | 1 | 58 |
| `Framework\Base\Yaml` | 25 | 0 | 583 |
| `Framework\Formati\Zlib` | 8 | 1 | 37 |
| `Games\Greed` | 172 | 1 | 975 |
| `Games\Keen` | 113 | 1 | 1059 |
| `Games\OpenXcom` | 25 | 0 | 109 |
| `Games\Racing` | 23 | 0 | 127 |
| `Games\War` | 300 | 16 | 1030 |
| `Games\Xcom\Audio` | 20 | 0 | 137 |
| `Games\Xcom\Basescape` | 51 | 0 | 198 |
| `Games\Xcom\Battle` | 48 | 0 | 619 |
| `Games\Xcom\BattleStates` | 34 | 0 | 197 |
| `Games\Xcom\Battlescape` | 11 | 0 | 86 |
| `Games\Xcom\Debriefing` | 18 | 0 | 73 |
| `Games\Xcom\Engine` | 86 | 0 | 424 |
| `Games\Xcom\Formats` | 28 | 0 | 98 |
| `Games\Xcom\Geoscape` | 51 | 0 | 233 |
| `Games\Xcom\Menu` | 42 | 0 | 183 |
| `Games\Xcom\Mod` | 56 | 0 | 734 |
| `Games\Xcom\Save` | 54 | 0 | 526 |
| `Games\Xcom\Strategy` | 30 | 0 | 124 |
| `Games\Xcom\Surface` | 23 | 0 | 71 |
| `Games\Xcom\Ufopaedia` | 26 | 0 | 48 |
| `Games\Xcom\Ui` | 24 | 0 | 182 |
| `IdTech1\Acs` | 22 | 0 | 228 |
| `IdTech1\Actions` | 5 | 0 | 16 |
| `IdTech1\ActorDef` | 25 | 0 | 78 |
| `IdTech1\Automap` | 11 | 0 | 66 |
| `IdTech1\Base` | 475 | 36 | 17548 |
| `IdTech1\Blockmap` | 6 | 0 | 11 |
| `IdTech1\Common` | 1 | 0 | 1187 |
| `IdTech1\Definitions` | 9 | 0 | 28 |
| `IdTech1\Dehacked` | 35 | 0 | 101 |
| `IdTech1\Demo` | 5 | 0 | 5 |
| `IdTech1\Doom` | 47 | 3 | 3094 |
| `IdTech1\DynLights` | 11 | 0 | 56 |
| `IdTech1\Endoom` | 21 | 0 | 92 |
| `IdTech1\EngineSystem` | 23 | 0 | 103 |
| `IdTech1\GameData` | 6 | 0 | 35 |
| `IdTech1\GameState` | 1 | 0 | 4 |
| `IdTech1\GlAutomap` | 4 | 0 | 17 |
| `IdTech1\GlContext` | 4 | 0 | 5 |
| `IdTech1\GlLevel` | 6 | 0 | 20 |
| `IdTech1\GlMath` | 5 | 0 | 13 |
| `IdTech1\GlScene` | 6 | 0 | 16 |
| `IdTech1\GlTexture` | 6 | 0 | 7 |
| `IdTech1\Glbsp` | 25 | 1 | 178 |
| `IdTech1\Heretic` | 43 | 3 | 3139 |
| `IdTech1\Hexen` | 52 | 3 | 4527 |
| `IdTech1\Hud` | 18 | 0 | 54 |
| `IdTech1\IdTech` | 4 | 0 | 26 |
| `IdTech1\Info` | 12 | 0 | 34 |
| `IdTech1\Iwad` | 15 | 0 | 59 |
| `IdTech1\MapInfo` | 16 | 0 | 55 |
| `IdTech1\MusInfo` | 6 | 0 | 26 |
| `IdTech1\Net` | 11 | 0 | 196 |
| `IdTech1\Nodes` | 16 | 0 | 49 |
| `IdTech1\Obituary` | 6 | 0 | 7 |
| `IdTech1\OpenGl` | 66 | 8 | 1434 |
| `IdTech1\Parity` | 19 | 1 | 54 |
| `IdTech1\Radix` | 109 | 1 | 1879 |
| `IdTech1\Renderer` | 30 | 0 | 146 |
| `IdTech1\ScriptEngine` | 9 | 0 | 1518 |
| `IdTech1\Specials` | 3 | 0 | 11 |
| `IdTech1\Speed` | 44 | 2 | 441 |
| `IdTech1\Strife` | 46 | 3 | 3481 |
| `IdTech1\TableExport` | 16 | 0 | 76 |
| `IdTech1\TextureDefs` | 10 | 0 | 29 |
| `IdTech1\Thinkers` | 54 | 0 | 122 |
| `IdTech1\Udmf` | 32 | 0 | 212 |
| `IdTech1\Voxel` | 22 | 0 | 182 |
| `IdTech1\Zone` | 5 | 0 | 23 |
| `IdTech4\Aas` | 100 | 1 | 562 |
| `IdTech4\BotAi` | 124 | 0 | 476 |
| `IdTech4\Collision` | 54 | 0 | 207 |
| `IdTech4\D3Game` | 68 | 43 | 215 |
| `IdTech4\D3Host` | 21 | 6 | 224 |
| `IdTech4\Decl` | 104 | 0 | 629 |
| `IdTech4\Doom3` | 15 | 15 | 0 |
| `IdTech4\DoomScript` | 21 | 0 | 248 |
| `IdTech4\Gui` | 88 | 0 | 622 |
| `IdTech4\MapFile` | 93 | 0 | 352 |
| `IdTech4\NetQ3` | 19 | 0 | 88 |
| `IdTech4\Pmove` | 21 | 0 | 55 |
| `IdTech4\Q3Host` | 77 | 6 | 458 |
| `IdTech4\Q3Render` | 49 | 26 | 146 |
| `IdTech4\Quake3` | 23 | 15 | 22 |
| `IdTech4\Qvm` | 12 | 0 | 124 |
| `Strumenti\DD_IDE` | 29 | 1 | 687 |
| `Strumenti\DD_Tools` | 21 | 1 | 115 |
| `Strumenti\EndoomEditor` | 3 | 0 | 67 |
| `Strumenti\Font` | 13 | 0 | 42 |
| `Strumenti\FontEditor` | 3 | 0 | 58 |
| `Strumenti\Ide` | 40 | 0 | 196 |
| `Strumenti\Launcher` | 9 | 1 | 303 |
| `Strumenti\ToolsCore` | 9 | 0 | 71 |
| `Strumenti\VoxelEditor` | 19 | 0 | 130 |
| `Tests` | 127 | 127 | 0 |
| `Tests\Shim` | 67 | 0 | 338 |
| `Tests\Source` | 2080 | 59 | 11705 |
| `Tools\Verifica` | 144 | 6 | 2574 |

## Le 50 unit con piu' violazioni

| Unit | Righe | Violazioni | Regole principali |
|---|---:|---:|---|
| `IdTech1\Base\p_common.pas` | 12579 | 1859 | S08 x 814, S09 x 556, S13 x 314 |
| `IdTech1\Common\d_delphi.pas` | 6812 | 1187 | S08 x 788, S09 x 223, S13 x 109 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.EnemyRules.pas` | 6355 | 876 | S08 x 362, S09 x 248, S13 x 161 |
| `IdTech1\Base\r_clipper.pas` | 7204 | 817 | S08 x 452, S09 x 324, S13 x 31 |
| `IdTech1\Base\v_video.pas` | 3621 | 715 | S08 x 474, S09 x 226, S14 x 8 |
| `Tests\Source\DelphiDoom.Tests.ScriptHost.OldSectorSpecials.pas` | 1512 | 579 | S08 x 496, S09 x 76, S10 x 6 |
| `IdTech1\Strife\DelphiDoom.Engine.World.EnemyRules.pas` | 4195 | 537 | S08 x 230, S09 x 151, S13 x 100 |
| `IdTech1\Strife\m_menu.pas` | 7678 | 469 | S08 x 293, S09 x 137, S13 x 21 |
| `IdTech1\ScriptEngine\psi_map.pas` | 1464 | 452 | S08 x 450, S03 x 1, S14 x 1 |
| `IdTech1\Heretic\DelphiDoom.Engine.World.EnemyRules.pas` | 3214 | 449 | S08 x 218, S09 x 102, S13 x 88 |
| `IdTech1\Base\r_segs2.pas` | 5073 | 445 | S08 x 404, S09 x 28, S13 x 9 |
| `IdTech1\Heretic\m_menu.pas` | 7463 | 443 | S08 x 280, S09 x 131, S13 x 17 |
| `IdTech1\Base\mt_utils.pas` | 765 | 440 | S08 x 422, S14 x 9, S09 x 5 |
| `IdTech1\Hexen\m_menu.pas` | 7560 | 440 | S08 x 276, S09 x 131, S13 x 18 |
| `IdTech1\ScriptEngine\psi_game.pas` | 4202 | 439 | S08 x 392, S13 x 22, S09 x 13 |
| `IdTech1\Doom\m_menu.pas` | 7942 | 433 | S08 x 278, S09 x 118, S13 x 19 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.PspriteRules.pas` | 2496 | 432 | S08 x 188, S09 x 132, S13 x 57 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.MobjRules.pas` | 2947 | 410 | S08 x 254, S09 x 85, S14 x 56 |
| `IdTech1\Base\r_sprite.pas` | 3285 | 409 | S09 x 316, S08 x 58, S13 x 30 |
| `IdTech1\Doom\DelphiDoom.Engine.World.EnemyRules.pas` | 3058 | 372 | S08 x 156, S09 x 112, S13 x 60 |
| `IdTech1\Base\r_softlights.pas` | 1751 | 343 | S09 x 237, S08 x 69, S14 x 26 |
| `IdTech1\Base\p_maputl.pas` | 2103 | 341 | S09 x 152, S08 x 144, S14 x 27 |
| `IdTech1\Base\r_things.pas` | 3081 | 327 | S09 x 192, S08 x 84, S14 x 31 |
| `IdTech1\Strife\DelphiDoom.Engine.World.MobjRules.pas` | 1674 | 326 | S08 x 276, S09 x 24, S14 x 17 |
| `IdTech1\Heretic\DelphiDoom.Engine.World.MobjRules.pas` | 1838 | 323 | S08 x 246, S09 x 44, S14 x 26 |
| `IdTech1\Radix\radix_actions.pas` | 2792 | 321 | S09 x 163, S08 x 84, S06 x 41 |
| `IdTech1\Base\r_voxels.pas` | 2136 | 315 | S09 x 195, S08 x 76, S14 x 24 |
| `IdTech1\Base\r_batchcolumn.pas` | 2576 | 307 | S09 x 278, S13 x 27, S03 x 1 |
| `IdTech1\Heretic\DelphiDoom.Engine.World.PspriteRules.pas` | 1934 | 297 | S08 x 152, S09 x 80, S13 x 47 |
| `IdTech1\Doom\DelphiDoom.Engine.World.MobjRules.pas` | 1508 | 290 | S08 x 248, S14 x 21, S09 x 17 |
| `Games\Keen\DelphiDoom.Keen.Intf.pas` | 826 | 281 | S13 x 279, S03 x 1, S05 x 1 |
| `IdTech1\Base\po_man.pas` | 1962 | 277 | S09 x 121, S08 x 110, S14 x 28 |
| `IdTech1\Base\p_map.pas` | 2957 | 271 | S09 x 135, S08 x 109, S14 x 25 |
| `IdTech1\Base\s_sound.pas` | 2128 | 268 | S08 x 115, S09 x 60, S14 x 48 |
| `IdTech1\Base\udmf_spec.pas` | 2177 | 268 | S09 x 180, S08 x 66, S13 x 12 |
| `IdTech1\Base\r_main.pas` | 2971 | 267 | S08 x 128, S09 x 96, S13 x 30 |
| `IdTech1\Base\r_slopes.pas` | 2200 | 248 | S09 x 156, S08 x 50, S14 x 34 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.InterRules.pas` | 2459 | 238 | S08 x 122, S09 x 60, S14 x 34 |
| `IdTech1\Base\p_sight.pas` | 1947 | 233 | S09 x 123, S08 x 92, S14 x 11 |
| `Games\Xcom\Battle\DelphiDoom.XcomBattle.Model.pas` | 3028 | 232 | S13 x 230, S03 x 1, S05 x 1 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.MapRules.pas` | 1533 | 230 | S08 x 168, S09 x 34, S14 x 22 |
| `IdTech1\Hexen\a_action.pas` | 1579 | 222 | S08 x 104, S09 x 53, S13 x 49 |
| `Tools\Verifica\167\HarnessVoxel.dpr` | 1126 | 215 | S09 x 194, S08 x 19, S14 x 2 |
| `IdTech1\Base\r_hires.pas` | 1460 | 213 | S09 x 129, S08 x 62, S13 x 21 |
| `Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Thunks.pas` | 612 | 207 | S08 x 206, S03 x 1 |
| `IdTech1\Hexen\sv_save.pas` | 2922 | 196 | S09 x 129, S08 x 44, S14 x 18 |
| `IdTech1\Base\p_slopes.pas` | 704 | 193 | S08 x 116, S09 x 60, S13 x 10 |
| `IdTech1\Base\p_mobj.pas` | 1411 | 191 | S08 x 117, S09 x 62, S14 x 11 |
| `IdTech1\OpenGl\Legacy\gl_tex.pas` | 1650 | 191 | S08 x 96, S09 x 69, S14 x 25 |
| `IdTech1\Doom\DelphiDoom.Engine.World.MapRules.pas` | 1104 | 189 | S08 x 164, S14 x 11, S09 x 9 |

## Unit enormi (controllate funzione per funzione nel diff)

| Unit | Righe | Violazioni |
|---|---:|---:|
| `IdTech1\Hexen\info.pas` | 67613 | 7 |
| `IdTech1\Strife\info.pas` | 45515 | 7 |
| `IdTech1\Heretic\info.pas` | 28100 | 7 |
| `IdTech1\Doom\info.pas` | 25303 | 7 |
| `IdTech1\Base\p_common.pas` | 12579 | 1859 |
| `Framework\Matematica\GameMath\DelphiDoom.MathCore.TableFixedSine.pas` | 10262 | 1 |
| `Framework\Matematica\GameMath\DelphiDoom.MathCore.TableTanToAngleEx.pas` | 8215 | 1 |
| `IdTech1\Doom\m_menu.pas` | 7942 | 433 |
| `IdTech1\Strife\m_menu.pas` | 7678 | 469 |
| `IdTech1\Hexen\m_menu.pas` | 7560 | 440 |
| `IdTech1\Heretic\m_menu.pas` | 7463 | 443 |
| `IdTech1\Base\r_clipper.pas` | 7204 | 817 |
| `IdTech1\Common\d_delphi.pas` | 6812 | 1187 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.EnemyRules.pas` | 6355 | 876 |
| `IdTech1\Base\r_segs2.pas` | 5073 | 445 |
| `IdTech1\ScriptEngine\psi_game.pas` | 4202 | 439 |
| `IdTech1\Strife\DelphiDoom.Engine.World.EnemyRules.pas` | 4195 | 537 |
| `IdTech1\Hexen\info_h.pas` | 3749 | 4 |
| `IdTech1\Base\p_mobj_h.pas` | 3639 | 17 |
| `IdTech1\Base\v_video.pas` | 3621 | 715 |
| `IdTech1\Strife\sounddata.pas` | 3582 | 4 |
| `IdTech1\Doom\g_game.pas` | 3404 | 180 |
| `IdTech1\Base\r_sprite.pas` | 3285 | 409 |
| `IdTech1\Heretic\g_game.pas` | 3259 | 172 |
| `IdTech1\Doom\d_main.pas` | 3251 | 132 |
| `IdTech1\Strife\g_game.pas` | 3242 | 185 |
| `IdTech1\Heretic\DelphiDoom.Engine.World.EnemyRules.pas` | 3214 | 449 |
| `IdTech1\Base\r_things.pas` | 3081 | 327 |
| `IdTech1\Doom\DelphiDoom.Engine.World.EnemyRules.pas` | 3058 | 372 |
| `IdTech1\Strife\d_main.pas` | 3045 | 132 |
| `Games\Xcom\Battle\DelphiDoom.XcomBattle.Model.pas` | 3028 | 232 |

## Esclusioni (terze parti, docs\StileEsclusi.txt)

| Voce | Unit escluse |
|---|---:|
| `Framework\Sistema\OpenGlBinding\dglOpenGL.pas` | 1 |
| `Framework\Scripting\PascalScript` | 8 |
| `Strumenti\DD_IDE\SynEdit` | 32 |
| `Tests\Data\Stile` | 91 |
| `**\Win32` | 1 |
| `Tests\Data\Strati` | 47 |

## Unit conformi (397)

Registro delle unit senza violazioni (escluse le informative): il codice toccato di queste unit resta a norma.

- `Framework\Scripting\Ddc\ddc.dpr`
- `Framework\Formati\Jpeg\DDJpeg.dpr`
- `Framework\Audio\Formati\Mikmod\DDMikmod.dpr`
- `Framework\Audio\Formati\Mp3\DDMp3.dpr`
- `Framework\Formati\Png\DDPng.dpr`
- `Framework\Scripting\Script\DDScript.dpr`
- `Framework\Audio\Formati\Sndfile\DDSndfile.dpr`
- `Framework\Formati\Wad\DDWad.dpr`
- `Framework\Audio\Midi\Xmi\DDXmi.dpr`
- `Framework\Formati\Zlib\DDZlib.dpr`
- `Games\Greed\Greed32.dpr`
- `Games\Keen\Keen32.dpr`
- `Games\War\DelphiDoom.War.App.Session.pas`
- `Games\War\DelphiDoom.War.App.SessionTypes.pas`
- `Games\War\DelphiDoom.War.App.UiSessionGame.pas`
- `Games\War\DelphiDoom.War.Map.Fog.pas`
- `Games\War\DelphiDoom.War.Map.Grid.pas`
- `Games\War\DelphiDoom.War.Model.EntityPool.pas`
- `Games\War\DelphiDoom.War.Model.FlowSteering.pas`
- `Games\War\DelphiDoom.War.Model.Intf.pas`
- `Games\War\DelphiDoom.War.Model.Snapshot.pas`
- `Games\War\DelphiDoom.War.Model.StateStorage.pas`
- `Games\War\DelphiDoom.War.Path.FlowField.pas`
- `Games\War\DelphiDoom.War.Path.FlowFields.pas`
- `Games\War\DelphiDoom.War.Render.Blitter.pas`
- `Games\War\DelphiDoom.War.Sound.Intf.pas`
- `Games\War\DelphiDoom.War.Sound.SeededRandom.pas`
- `Games\War\Warcraft32.dpr`
- `IdTech1\Base\DelphiDoom.Engine.Composition.pas`
- `IdTech1\Base\DelphiDoom.Engine.Configuration.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Configuration.Locations.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Configuration.Locations.Types.pas`
- `IdTech1\Base\DelphiDoom.Engine.Configuration.Locations.pas`
- `IdTech1\Base\DelphiDoom.Engine.Configuration.Table.pas`
- `IdTech1\Base\DelphiDoom.Engine.Console.Browser.pas`
- `IdTech1\Base\DelphiDoom.Engine.Console.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Endoom.Presenter.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Endoom.Presenter.pas`
- `IdTech1\Base\DelphiDoom.Engine.Endoom.Screen.pas`
- `IdTech1\Base\DelphiDoom.Engine.Hud.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Hud.Rules.pas`
- `IdTech1\Base\DelphiDoom.Engine.Level.Loader.pas`
- `IdTech1\Base\DelphiDoom.Engine.Level.MapReader.pas`
- `IdTech1\Base\DelphiDoom.Engine.Level.Nodes.pas`
- `IdTech1\Base\DelphiDoom.Engine.Level.RendererSteps.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Level.RendererSteps.pas`
- `IdTech1\Base\DelphiDoom.Engine.Net.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Palette.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Parity.Adapter.pas`
- `IdTech1\Base\DelphiDoom.Engine.Parity.FrameSource.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Parity.FrameSource.pas`
- `IdTech1\Base\DelphiDoom.Engine.Platform.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Screenshot.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Screenshot.Service.pas`
- `IdTech1\Base\DelphiDoom.Engine.System.ShutdownPlan.pas`
- `IdTech1\Base\DelphiDoom.Engine.Video.DisplayModeApplier.pas`
- `IdTech1\Base\DelphiDoom.Engine.Video.DisplayOutput.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Video.DisplayOutput.pas`
- `IdTech1\Base\DelphiDoom.Engine.Video.Screens.pas`
- `IdTech1\Base\DelphiDoom.Engine.Voxel.DefinitionSink.pas`
- `IdTech1\Base\DelphiDoom.Engine.Voxel.ItemBuilder.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Voxel.ItemBuilder.pas`
- `IdTech1\Base\m_defs.pas`
- `IdTech1\Base\r_defs.pas`
- `IdTech1\Doom\Doom32.dpr`
- `IdTech1\Doom\GLDoom32.dpr`
- `IdTech1\Doom\ddc_doom.dpr`
- `IdTech1\Glbsp\DDGlbsp.dpr`
- `IdTech1\Heretic\GLHeretic32.dpr`
- `IdTech1\Heretic\Heretic32.dpr`
- `IdTech1\Heretic\ddc_heretic.dpr`
- `IdTech1\Hexen\GLHexen32.dpr`
- `IdTech1\Hexen\Hexen32.dpr`
- `IdTech1\Hexen\ddc_hexen.dpr`
- `IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlConfiguration.Locations.pas`
- `IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlConsoleBrowser.pas`
- `IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlDisplayModeApplier.pas`
- `IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlDisplayOutput.pas`
- `IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlEndoomPresenter.pas`
- `IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlLevel.RendererSteps.pas`
- `IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlParityFrameSource.pas`
- `IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlVoxelItemBuilder.pas`
- `IdTech1\Parity\ParityTool.dpr`
- `IdTech1\Radix\Radix32.dpr`
- `IdTech1\Speed\Speed32.dpr`
- `IdTech1\Speed\SpeedHaste32.dpr`
- `IdTech1\Strife\GLStrife32.dpr`
- `IdTech1\Strife\Strife32.dpr`
- `IdTech1\Strife\ddc_strife.dpr`
- `IdTech4\Aas\DelphiDoom.Aas.Route.CacheStore.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.CVars.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.ClipModel.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Composition.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Entity.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.EntityEvents.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.EventCatalog.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Intf.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.LevelScripts.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Light.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Local.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.MapCollision.Intf.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.MapCollision.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.MapRunner.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.MapScript.Intf.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.MapScript.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.MapSteps.Skill.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.MaterialCatalog.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.NightmareCVar.Intf.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.PlayerMapLoader.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.RenderLight.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.ScriptBridge.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.ScriptCVars.Intf.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.ScriptClock.Intf.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.ScriptHost.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.ScriptWorld.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.SkillCVar.Intf.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.StaticEntity.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.SysWorldEvents.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.Classes.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.Damage.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.EndLevel.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.FadeEntity.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.LightFadeIn.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.LightFadeOut.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.Remove.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.SessionCommand.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.SetShaderParm.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.SetShaderTime.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.Show.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Target.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Types.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.WorldClasses.pas`
- `IdTech4\D3Game\DelphiDoom.D3Game.Worldspawn.pas`
- `IdTech4\D3Host\DelphiDoom.D3Host.Input.Types.pas`
- `IdTech4\D3Host\DelphiDoom.D3Host.KeyInput.pas`
- `IdTech4\D3Host\DelphiDoom.D3Host.Lifecycle.pas`
- `IdTech4\D3Host\DelphiDoom.D3Host.Session.Intf.pas`
- `IdTech4\D3Host\DelphiDoom.D3Host.Session.pas`
- `IdTech4\D3Host\DelphiDoom.D3Host.SessionCommand.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.Application.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.CVars.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.ConsoleSubsystem.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.DeclSubsystem.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.Engine.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.EngineFile.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.EngineLinks.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.EngineLog.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.EngineSteps.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.Files.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.HeadlessStubs.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.HostControls.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.ProcessSystem.pas`
- `IdTech4\Doom3\DelphiDoom.Doom3.Types.pas`
- `IdTech4\Doom3\Doom3.dpr`
- `IdTech4\Q3Host\DelphiDoom.Q3Host.ClientGame.Intf.pas`
- `IdTech4\Q3Host\DelphiDoom.Q3Host.ClientGame.pas`
- `IdTech4\Q3Host\DelphiDoom.Q3Host.ClientNullCinematics.pas`
- `IdTech4\Q3Host\DelphiDoom.Q3Host.ClientNullSound.pas`
- `IdTech4\Q3Host\DelphiDoom.Q3Host.ClientNullSystem.pas`
- `IdTech4\Q3Host\DelphiDoom.Q3Host.ClientState.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Executor.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.Api.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.CountingSink.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.DefaultState.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.DispatchSink.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.OpenGlApi.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Context.Factory.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Context.Intf.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Context.Platform.Intf.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Context.PresentingFrames.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Context.Wgl.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Context.WglPlatform.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Factory.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Frame.GlCallCounter.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Frame.Renderer.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Host.Adapter.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Intf.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Scene.Types.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Shader.Table.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Texture.Builtins.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Texture.Intf.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Texture.Processor.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Texture.Store.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Texture.Types.pas`
- `IdTech4\Q3Render\DelphiDoom.Q3Render.Types.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.Application.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.ClientGameDriver.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.CommandLine.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.ConsoleLogSink.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.DedicatedServer.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.DummyClient.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.Factory.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.Input.Intf.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.Input.MouseLook.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.Input.State.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.Input.UserCmdBuilder.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.Screen.Gl.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.Screen.Intf.pas`
- `IdTech4\Quake3\DelphiDoom.Quake3.Types.pas`
- `IdTech4\Quake3\Quake3Server.dpr`
- `Quake3Server.dpr`
- `Strumenti\DD_IDE\DD_IDE.dpr`
- `Strumenti\DD_Tools\DD_Tools.dpr`
- `Strumenti\Launcher\Launcher.dpr`
- `Tests\DelphiDoom.Tests.Aas.dpr`
- `Tests\DelphiDoom.Tests.Acs.dpr`
- `Tests\DelphiDoom.Tests.Actions.dpr`
- `Tests\DelphiDoom.Tests.ActorDef.dpr`
- `Tests\DelphiDoom.Tests.AsmParity.dpr`
- `Tests\DelphiDoom.Tests.Audio.dpr`
- `Tests\DelphiDoom.Tests.AudioMix.dpr`
- `Tests\DelphiDoom.Tests.Automap.dpr`
- `Tests\DelphiDoom.Tests.Blockmap.dpr`
- `Tests\DelphiDoom.Tests.BotAi.dpr`
- `Tests\DelphiDoom.Tests.Bytes.dpr`
- `Tests\DelphiDoom.Tests.Cinematic.dpr`
- `Tests\DelphiDoom.Tests.Clock.dpr`
- `Tests\DelphiDoom.Tests.Collision.dpr`
- `Tests\DelphiDoom.Tests.CommandLine.dpr`
- `Tests\DelphiDoom.Tests.Common.dpr`
- `Tests\DelphiDoom.Tests.Compression.dpr`
- `Tests\DelphiDoom.Tests.Configuration.dpr`
- `Tests\DelphiDoom.Tests.Console.dpr`
- `Tests\DelphiDoom.Tests.D3Game.dpr`
- `Tests\DelphiDoom.Tests.D3Host.dpr`
- `Tests\DelphiDoom.Tests.Decl.dpr`
- `Tests\DelphiDoom.Tests.Definitions.dpr`
- `Tests\DelphiDoom.Tests.Dehacked.dpr`
- `Tests\DelphiDoom.Tests.Demo.dpr`
- `Tests\DelphiDoom.Tests.DoomScript.dpr`
- `Tests\DelphiDoom.Tests.DynLights.dpr`
- `Tests\DelphiDoom.Tests.Endoom.dpr`
- `Tests\DelphiDoom.Tests.EndoomEditor.dpr`
- `Tests\DelphiDoom.Tests.EngineSystem.dpr`
- `Tests\DelphiDoom.Tests.Flic.dpr`
- `Tests\DelphiDoom.Tests.Font.dpr`
- `Tests\DelphiDoom.Tests.FontEditor.dpr`
- `Tests\DelphiDoom.Tests.GameData.dpr`
- `Tests\DelphiDoom.Tests.GameHost.dpr`
- `Tests\DelphiDoom.Tests.Geometry.dpr`
- `Tests\DelphiDoom.Tests.GlMath.dpr`
- `Tests\DelphiDoom.Tests.Glbsp.dpr`
- `Tests\DelphiDoom.Tests.Greed.dpr`
- `Tests\DelphiDoom.Tests.Gui.dpr`
- `Tests\DelphiDoom.Tests.Hud.dpr`
- `Tests\DelphiDoom.Tests.IdLib.Containers.dpr`
- `Tests\DelphiDoom.Tests.IdLib.Hashing.dpr`
- `Tests\DelphiDoom.Tests.IdLib.Math.dpr`
- `Tests\DelphiDoom.Tests.IdLib.Text.dpr`
- `Tests\DelphiDoom.Tests.IdTech.dpr`
- `Tests\DelphiDoom.Tests.Ide.dpr`
- `Tests\DelphiDoom.Tests.Imaging.dpr`
- `Tests\DelphiDoom.Tests.InfoTables.dpr`
- `Tests\DelphiDoom.Tests.Input.dpr`
- `Tests\DelphiDoom.Tests.Iwad.dpr`
- `Tests\DelphiDoom.Tests.Jpeg.dpr`
- `Tests\DelphiDoom.Tests.Keen.dpr`
- `Tests\DelphiDoom.Tests.Launcher.dpr`
- `Tests\DelphiDoom.Tests.Logging.dpr`
- `Tests\DelphiDoom.Tests.M2m.dpr`
- `Tests\DelphiDoom.Tests.MapFile.dpr`
- `Tests\DelphiDoom.Tests.MapInfo.dpr`
- `Tests\DelphiDoom.Tests.MathCore.dpr`
- `Tests\DelphiDoom.Tests.Midi.dpr`
- `Tests\DelphiDoom.Tests.Mikmod.dpr`
- `Tests\DelphiDoom.Tests.Models.dpr`
- `Tests\DelphiDoom.Tests.Mp3.dpr`
- `Tests\DelphiDoom.Tests.MusInfo.dpr`
- `Tests\DelphiDoom.Tests.Net.dpr`
- `Tests\DelphiDoom.Tests.Nodes.dpr`
- `Tests\DelphiDoom.Tests.Obituary.dpr`
- `Tests\DelphiDoom.Tests.Ogg.dpr`
- `Tests\DelphiDoom.Tests.OpenGl.Doom.dpr`
- `Tests\DelphiDoom.Tests.OpenGl.Heretic.dpr`
- `Tests\DelphiDoom.Tests.OpenGl.Hexen.dpr`
- `Tests\DelphiDoom.Tests.OpenGl.Strife.dpr`
- `Tests\DelphiDoom.Tests.OpenGl.dpr`
- `Tests\DelphiDoom.Tests.Opl.dpr`
- `Tests\DelphiDoom.Tests.Palette.dpr`
- `Tests\DelphiDoom.Tests.Parity.dpr`
- `Tests\DelphiDoom.Tests.Platform.dpr`
- `Tests\DelphiDoom.Tests.Pmove.dpr`
- `Tests\DelphiDoom.Tests.Png.dpr`
- `Tests\DelphiDoom.Tests.Q3Host.dpr`
- `Tests\DelphiDoom.Tests.Q3Render.dpr`
- `Tests\DelphiDoom.Tests.Quake3.dpr`
- `Tests\DelphiDoom.Tests.Qvm.dpr`
- `Tests\DelphiDoom.Tests.Racing.dpr`
- `Tests\DelphiDoom.Tests.Radix.dpr`
- `Tests\DelphiDoom.Tests.Renderer.dpr`
- `Tests\DelphiDoom.Tests.Rules.Heretic.dpr`
- `Tests\DelphiDoom.Tests.Rules.Hexen.dpr`
- `Tests\DelphiDoom.Tests.Rules.Strife.dpr`
- `Tests\DelphiDoom.Tests.Rules.dpr`
- `Tests\DelphiDoom.Tests.Scanner.dpr`
- `Tests\DelphiDoom.Tests.Screenshot.dpr`
- `Tests\DelphiDoom.Tests.Script.dpr`
- `Tests\DelphiDoom.Tests.ScriptHost.dpr`
- `Tests\DelphiDoom.Tests.Serializer.dpr`
- `Tests\DelphiDoom.Tests.Sndfile.dpr`
- `Tests\DelphiDoom.Tests.Specials.dpr`
- `Tests\DelphiDoom.Tests.Speed.dpr`
- `Tests\DelphiDoom.Tests.TableExport.dpr`
- `Tests\DelphiDoom.Tests.Texture.dpr`
- `Tests\DelphiDoom.Tests.TextureDefs.dpr`
- `Tests\DelphiDoom.Tests.Thinkers.dpr`
- `Tests\DelphiDoom.Tests.Threading.dpr`
- `Tests\DelphiDoom.Tests.ToolsCore.dpr`
- `Tests\DelphiDoom.Tests.Udmf.dpr`
- `Tests\DelphiDoom.Tests.Video.dpr`
- `Tests\DelphiDoom.Tests.Voxel.dpr`
- `Tests\DelphiDoom.Tests.VoxelEditor.dpr`
- `Tests\DelphiDoom.Tests.Wad.dpr`
- `Tests\DelphiDoom.Tests.War.dpr`
- `Tests\DelphiDoom.Tests.Win64.dpr`
- `Tests\DelphiDoom.Tests.Xcom.dpr`
- `Tests\DelphiDoom.Tests.XcomBattle.dpr`
- `Tests\DelphiDoom.Tests.XcomBattleStates.dpr`
- `Tests\DelphiDoom.Tests.XcomDebriefing.dpr`
- `Tests\DelphiDoom.Tests.XcomEngine.dpr`
- `Tests\DelphiDoom.Tests.XcomGeoscape.dpr`
- `Tests\DelphiDoom.Tests.XcomMod.dpr`
- `Tests\DelphiDoom.Tests.XcomSave.dpr`
- `Tests\DelphiDoom.Tests.XcomStrategy.dpr`
- `Tests\DelphiDoom.Tests.XcomSurface.dpr`
- `Tests\DelphiDoom.Tests.XcomTour.dpr`
- `Tests\DelphiDoom.Tests.XcomUfopaedia.dpr`
- `Tests\DelphiDoom.Tests.Xmi.dpr`
- `Tests\DelphiDoom.Tests.Yaml.dpr`
- `Tests\DelphiDoom.Tests.Zone.dpr`
- `Tests\DelphiDoom.Tests.dpr`
- `Tests\Source\DelphiDoom.Tests.Aas.Route.Units.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.CVars.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.ClipModelKeys.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.Composition.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.EventCatalog.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.FakeLevelScripts.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.FakeNightmareCVar.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.FakeScriptClock.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.FakeWorldCVars.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.Light.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.MapCollision.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.MapRig.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.MapRunner.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.MaterialCatalog.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.PlayerMapLoader.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.ScriptHost.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.ScriptWorld.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.SessionCommands.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.ShaderParms.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.StaticEntity.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.SyntheticData.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.SysWorldEvents.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.Targets.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.WorldRig.pas`
- `Tests\Source\DelphiDoom.Tests.D3Game.Worldspawn.pas`
- `Tests\Source\DelphiDoom.Tests.D3Host.HostWorld.pas`
- `Tests\Source\DelphiDoom.Tests.Doom3.Application.pas`
- `Tests\Source\DelphiDoom.Tests.Doom3.CVars.pas`
- `Tests\Source\DelphiDoom.Tests.Midi.Parity.pas`
- `Tests\Source\DelphiDoom.Tests.Midi.StreamSequencer.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Host.ClientGame.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.CountingSink.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.Entities.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.FramesFake.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.Front.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.GlApiFake.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.GlCallCounter.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.GlContextFake.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.GlDispatch.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.PresentingFrames.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.Textures.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.WglContext.pas`
- `Tests\Source\DelphiDoom.Tests.Q3Render.WglPlatformFake.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.Calendar.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.ClientGameDriver.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.ClientRenderer.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.CommandLine.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.ConsoleLogSink.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.ConsoleOutput.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.GlWindow.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.InputState.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.MouseLook.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.Reach.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.ScreenFake.pas`
- `Tests\Source\DelphiDoom.Tests.Quake3.UserCmdBuilder.pas`
- `Tests\Source\DelphiDoom.Tests.War.AppSession.pas`
- `Tests\Source\DelphiDoom.Tests.War.AppSessionReal.pas`
- `Tests\Source\DelphiDoom.Tests.War.ModelSnapshot.pas`
- `Tests\Source\DelphiDoom.Tests.War.RenderDrawing.pas`
- `Tools\Verifica\169\RadixDiff.dpr`
- `Tools\Verifica\169\RadixDiffLevels.dpr`
- `Tools\Verifica\175-world\WorldLibrary.dpr`
- `Tools\Verifica\244\Sonda2\P2.dpr`
- `Tools\Verifica\247\R_SetRenderingFunctions.historic.pas`
- `Tools\Verifica\41\BenchAsm.dpr`

Tempo di esecuzione dell'analisi: 8.9 s.
