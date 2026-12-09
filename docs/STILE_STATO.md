# Stato dello stile del codice

File generato da `Tools\Verifica\Controlla-Stile.ps1 -Completo` il 2026-12-09 (commit di partenza 52770e842): non si modifica a mano. Regole, modi ed eccezioni: [STILE.md](STILE.md) (issue #260).

## Riepilogo

| Voce | Valore |
|---|---:|
| Unit scansionate (.pas e .dpr) | 7111 |
| Unit conformi (nessuna violazione, escluse le informative) | 48 (0.7%) |
| Unit con violazioni | 7063 |
| Violazioni (escluse le informative) | 83790 |
| Violazioni informative (S17) | 10118 |
| Unit enormi (oltre 3000 righe o in docs\StileEnormi.txt) | 31 |
| Unit escluse (terze parti, docs\StileEsclusi.txt) | 178 |
| Unit non analizzate (errore dello strumento) | 0 |

## Violazioni per regola

| Regola | Gravita | Cosa chiede | Violazioni | Unit coinvolte | di cui procedurali |
|---|---|---|---:|---:|---:|
| S02 | media | intestazione di licenza {****...} nelle prime righe | 613 | 613 | - |
| S03 | media | {$I <file>} subito dopo la riga unit | 6853 | 6853 | - |
| S04 | bassa | direttive {$IFDEF/IFNDEF/ELSE/ENDIF/IF} a colonna 0 | 2907 | 305 | - |
| S05 | alta | una sola classe, record o interfaccia principale per unit | 1155 | 1155 | - |
| S06 | media | nomi dei tipi T/I/E + PascalCase (eccezioni E...) | 575 | 195 | - |
| S07 | media | campi privati e protetti con prefisso F | 200 | 33 | - |
| S08 | media | parametri con prefisso A | 23467 | 695 | 9964 |
| S09 | media | variabili locali con prefisso L | 16149 | 575 | 6405 |
| S10 | media | string e record per valore con const, var o out | 133 | 37 | 61 |
| S11 | alta | "except end" vuoto | 3 | 3 | - |
| S12 | media | begin su riga propria | 1203 | 184 | - |
| S13 | bassa | membri pubblici con /// <summary> | 26170 | 3648 | - |
| S14 | media | Assigned() al posto di = nil e <> nil | 3662 | 671 | - |
| S15 | bassa | nessun TAB nei sorgenti | 3 | 2 | - |
| S16 | alta | niente asm ne {$L} nel codice | 91 | 8 | - |
| S17 | bassa | righe fino a 120 colonne (informativa) | 10118 | 2082 | - |
| S18 | media | messaggi delle eccezioni in costanti S..., non stringhe letterali | 606 | 298 | - |

Nota su S05: la regola e' applicata alla lettera (classi, record e interfacce di primo livello, escluse eccezioni, dichiarazioni anticipate, tipi annidati e unit `*.Types`); 233 unit `*.Intf` su 1155 hanno piu' interfacce e rientrano nel conteggio: se vanno ammesse, si decide qui e si aggiorna docs\STILE.md.

Nota su S13: la regola copre i membri pubblici di classi, record e interfacce di primo livello della sezione interface; le violazioni sono 22034 in classi, 877 in record e 3259 in interfacce (per chiedere solo le classi si restringe la regola e si aggiorna docs\STILE.md).

## Per cartella di primo livello

| Cartella | Unit | Conformi | Violazioni |
|---|---:|---:|---:|
| `(radice)` | 2 | 1 | 1 |
| `Framework` | 1161 | 10 | 9841 |
| `Games` | 1229 | 2 | 7458 |
| `IdTech1` | 1401 | 25 | 43567 |
| `IdTech4` | 809 | 0 | 4771 |
| `Strumenti` | 146 | 3 | 1707 |
| `Tests` | 2219 | 2 | 13663 |
| `Tools` | 144 | 5 | 2782 |

## Per cartella di secondo livello

| Cartella | Unit | Conformi | Violazioni |
|---|---:|---:|---:|
| `(radice)` | 2 | 1 | 1 |
| `Framework\Audio` | 54 | 0 | 206 |
| `Framework\AudioMix` | 11 | 0 | 30 |
| `Framework\Bytes` | 4 | 0 | 19 |
| `Framework\Cinematic` | 30 | 0 | 113 |
| `Framework\Clock` | 8 | 0 | 35 |
| `Framework\CommandLine` | 14 | 0 | 65 |
| `Framework\Compression` | 12 | 0 | 38 |
| `Framework\Configuration` | 10 | 0 | 95 |
| `Framework\Console` | 58 | 0 | 347 |
| `Framework\Ddc` | 3 | 1 | 84 |
| `Framework\Flic` | 2 | 0 | 12 |
| `Framework\GameHost` | 25 | 0 | 87 |
| `Framework\GameMath` | 19 | 0 | 355 |
| `Framework\Geometry` | 17 | 0 | 238 |
| `Framework\IdLib` | 26 | 0 | 521 |
| `Framework\Imaging` | 26 | 0 | 83 |
| `Framework\Input` | 11 | 0 | 71 |
| `Framework\Jpeg` | 37 | 1 | 116 |
| `Framework\Logging` | 5 | 0 | 16 |
| `Framework\M2m` | 10 | 0 | 21 |
| `Framework\MathCore` | 89 | 0 | 1455 |
| `Framework\Midi` | 9 | 0 | 25 |
| `Framework\Mikmod` | 28 | 1 | 149 |
| `Framework\Models` | 121 | 0 | 906 |
| `Framework\Mp3` | 24 | 1 | 500 |
| `Framework\NetTransport` | 5 | 0 | 12 |
| `Framework\Ogg` | 7 | 0 | 35 |
| `Framework\OpenGlBinding` | 12 | 0 | 247 |
| `Framework\Opl` | 13 | 0 | 99 |
| `Framework\Palette` | 25 | 0 | 81 |
| `Framework\Platform` | 21 | 0 | 91 |
| `Framework\Png` | 26 | 1 | 80 |
| `Framework\Scanner` | 48 | 0 | 346 |
| `Framework\Screenshot` | 11 | 0 | 28 |
| `Framework\Script` | 13 | 1 | 130 |
| `Framework\ScriptHost` | 78 | 0 | 1418 |
| `Framework\Serializer` | 14 | 0 | 73 |
| `Framework\Sndfile` | 6 | 1 | 20 |
| `Framework\Sound` | 49 | 0 | 158 |
| `Framework\Texture` | 33 | 0 | 92 |
| `Framework\Threading` | 10 | 0 | 36 |
| `Framework\Video` | 26 | 0 | 131 |
| `Framework\Wad` | 58 | 1 | 483 |
| `Framework\Xmi` | 20 | 1 | 58 |
| `Framework\Yaml` | 25 | 0 | 599 |
| `Framework\Zlib` | 8 | 1 | 37 |
| `Games\Greed` | 172 | 1 | 983 |
| `Games\Keen` | 113 | 0 | 1063 |
| `Games\OpenXcom` | 25 | 0 | 117 |
| `Games\Racing` | 23 | 0 | 129 |
| `Games\War` | 294 | 1 | 1108 |
| `Games\XcomAudio` | 20 | 0 | 137 |
| `Games\XcomBasescape` | 51 | 0 | 198 |
| `Games\XcomBattle` | 48 | 0 | 631 |
| `Games\XcomBattleStates` | 34 | 0 | 198 |
| `Games\XcomBattlescape` | 11 | 0 | 93 |
| `Games\XcomDebriefing` | 18 | 0 | 73 |
| `Games\XcomEngine` | 86 | 0 | 433 |
| `Games\XcomFormats` | 28 | 0 | 98 |
| `Games\XcomGeoscape` | 51 | 0 | 234 |
| `Games\XcomMenu` | 42 | 0 | 183 |
| `Games\XcomMod` | 56 | 0 | 788 |
| `Games\XcomSave` | 54 | 0 | 553 |
| `Games\XcomStrategy` | 30 | 0 | 135 |
| `Games\XcomSurface` | 23 | 0 | 74 |
| `Games\XcomUfopaedia` | 26 | 0 | 48 |
| `Games\XcomUi` | 24 | 0 | 182 |
| `IdTech1\Acs` | 22 | 0 | 228 |
| `IdTech1\Actions` | 5 | 0 | 16 |
| `IdTech1\ActorDef` | 25 | 0 | 78 |
| `IdTech1\Automap` | 11 | 0 | 66 |
| `IdTech1\Base` | 462 | 8 | 19436 |
| `IdTech1\Blockmap` | 6 | 0 | 11 |
| `IdTech1\Common` | 1 | 0 | 1197 |
| `IdTech1\Definitions` | 9 | 0 | 28 |
| `IdTech1\Dehacked` | 35 | 0 | 101 |
| `IdTech1\Demo` | 5 | 0 | 5 |
| `IdTech1\Doom` | 47 | 3 | 3281 |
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
| `IdTech1\Heretic` | 43 | 3 | 3264 |
| `IdTech1\Hexen` | 52 | 3 | 4666 |
| `IdTech1\Hud` | 18 | 0 | 54 |
| `IdTech1\IdTech` | 4 | 0 | 26 |
| `IdTech1\Info` | 12 | 0 | 34 |
| `IdTech1\Iwad` | 15 | 0 | 59 |
| `IdTech1\MapInfo` | 16 | 0 | 55 |
| `IdTech1\MusInfo` | 6 | 0 | 26 |
| `IdTech1\Net` | 11 | 0 | 196 |
| `IdTech1\Nodes` | 16 | 0 | 49 |
| `IdTech1\Obituary` | 6 | 0 | 7 |
| `IdTech1\OpenGl` | 57 | 0 | 1681 |
| `IdTech1\Parity` | 19 | 1 | 54 |
| `IdTech1\Radix` | 109 | 1 | 1896 |
| `IdTech1\Renderer` | 30 | 0 | 151 |
| `IdTech1\ScriptEngine` | 9 | 0 | 1547 |
| `IdTech1\Specials` | 3 | 0 | 11 |
| `IdTech1\Speed` | 44 | 2 | 454 |
| `IdTech1\Strife` | 46 | 3 | 3700 |
| `IdTech1\TableExport` | 16 | 0 | 76 |
| `IdTech1\TextureDefs` | 10 | 0 | 29 |
| `IdTech1\Thinkers` | 54 | 0 | 122 |
| `IdTech1\Udmf` | 32 | 0 | 212 |
| `IdTech1\Voxel` | 22 | 0 | 182 |
| `IdTech1\Zone` | 5 | 0 | 23 |
| `IdTech4\Aas` | 100 | 0 | 571 |
| `IdTech4\BotAi` | 124 | 0 | 476 |
| `IdTech4\Collision` | 54 | 0 | 207 |
| `IdTech4\D3Game` | 34 | 0 | 366 |
| `IdTech4\D3Host` | 20 | 0 | 266 |
| `IdTech4\Decl` | 104 | 0 | 641 |
| `IdTech4\DoomScript` | 21 | 0 | 256 |
| `IdTech4\Gui` | 88 | 0 | 622 |
| `IdTech4\MapFile` | 93 | 0 | 352 |
| `IdTech4\NetQ3` | 19 | 0 | 88 |
| `IdTech4\Pmove` | 21 | 0 | 55 |
| `IdTech4\Q3Host` | 72 | 0 | 477 |
| `IdTech4\Q3Render` | 32 | 0 | 237 |
| `IdTech4\Quake3` | 15 | 0 | 33 |
| `IdTech4\Qvm` | 12 | 0 | 124 |
| `Strumenti\DD_IDE` | 29 | 1 | 717 |
| `Strumenti\DD_Tools` | 21 | 1 | 115 |
| `Strumenti\EndoomEditor` | 3 | 0 | 67 |
| `Strumenti\Font` | 13 | 0 | 42 |
| `Strumenti\FontEditor` | 3 | 0 | 58 |
| `Strumenti\Ide` | 40 | 0 | 196 |
| `Strumenti\Launcher` | 9 | 1 | 311 |
| `Strumenti\ToolsCore` | 9 | 0 | 71 |
| `Strumenti\VoxelEditor` | 19 | 0 | 130 |
| `Tests` | 127 | 0 | 256 |
| `Tests\Shim` | 67 | 0 | 349 |
| `Tests\Source` | 2025 | 2 | 13058 |
| `Tools\Verifica` | 144 | 5 | 2782 |

## Le 50 unit con piu' violazioni

| Unit | Righe | Violazioni | Regole principali |
|---|---:|---:|---|
| `IdTech1\Base\p_common.pas` | 12561 | 2051 | S08 x 814, S09 x 556, S13 x 314 |
| `IdTech1\Common\d_delphi.pas` | 6812 | 1197 | S08 x 788, S09 x 223, S13 x 109 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.EnemyRules.pas` | 6355 | 876 | S08 x 362, S09 x 248, S13 x 161 |
| `IdTech1\Base\r_clipper.pas` | 7168 | 874 | S08 x 452, S09 x 324, S04 x 56 |
| `IdTech1\Base\v_video.pas` | 3629 | 796 | S08 x 468, S09 x 241, S04 x 73 |
| `Tests\Source\DelphiDoom.Tests.ScriptHost.OldSectorSpecials.pas` | 1512 | 579 | S08 x 496, S09 x 76, S10 x 6 |
| `IdTech1\Strife\DelphiDoom.Engine.World.EnemyRules.pas` | 4195 | 540 | S08 x 230, S09 x 151, S13 x 100 |
| `IdTech1\Strife\m_menu.pas` | 7663 | 512 | S08 x 293, S09 x 137, S04 x 42 |
| `IdTech1\Heretic\m_menu.pas` | 7448 | 486 | S08 x 280, S09 x 131, S04 x 42 |
| `IdTech1\Hexen\m_menu.pas` | 7545 | 483 | S08 x 276, S09 x 131, S04 x 42 |
| `IdTech1\Doom\m_menu.pas` | 7927 | 479 | S08 x 278, S09 x 118, S04 x 45 |
| `IdTech1\ScriptEngine\psi_map.pas` | 1464 | 453 | S08 x 450, S02 x 1, S03 x 1 |
| `IdTech1\Heretic\DelphiDoom.Engine.World.EnemyRules.pas` | 3214 | 449 | S08 x 218, S09 x 102, S13 x 88 |
| `IdTech1\Base\r_segs2.pas` | 5073 | 446 | S08 x 404, S09 x 28, S13 x 9 |
| `IdTech1\ScriptEngine\psi_game.pas` | 4202 | 443 | S08 x 392, S13 x 22, S09 x 13 |
| `IdTech1\Base\mt_utils.pas` | 765 | 441 | S08 x 422, S14 x 9, S09 x 5 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.PspriteRules.pas` | 2496 | 435 | S08 x 188, S09 x 132, S13 x 57 |
| `IdTech1\Base\r_sprite.pas` | 3285 | 418 | S09 x 316, S08 x 58, S13 x 30 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.MobjRules.pas` | 2947 | 410 | S08 x 254, S09 x 85, S14 x 56 |
| `IdTech1\Doom\DelphiDoom.Engine.World.EnemyRules.pas` | 3058 | 399 | S08 x 156, S09 x 112, S13 x 60 |
| `IdTech1\Base\r_things.pas` | 3070 | 380 | S09 x 192, S08 x 84, S04 x 53 |
| `IdTech1\Base\r_softlights.pas` | 1751 | 344 | S09 x 237, S08 x 69, S14 x 26 |
| `IdTech1\Base\p_maputl.pas` | 2103 | 342 | S09 x 152, S08 x 144, S14 x 27 |
| `IdTech1\Base\po_man.pas` | 1956 | 339 | S09 x 121, S08 x 110, S04 x 61 |
| `IdTech1\Base\r_voxels.pas` | 2129 | 331 | S09 x 195, S08 x 76, S14 x 24 |
| `IdTech1\Heretic\DelphiDoom.Engine.World.MobjRules.pas` | 1832 | 329 | S08 x 246, S09 x 44, S14 x 26 |
| `IdTech1\Strife\DelphiDoom.Engine.World.MobjRules.pas` | 1674 | 326 | S08 x 276, S09 x 24, S14 x 17 |
| `IdTech1\Radix\radix_actions.pas` | 2792 | 321 | S09 x 163, S08 x 84, S06 x 41 |
| `IdTech1\Base\r_main.pas` | 2963 | 320 | S08 x 128, S09 x 96, S04 x 52 |
| `IdTech1\Base\r_batchcolumn.pas` | 2576 | 312 | S09 x 278, S13 x 27, S04 x 4 |
| `IdTech1\Heretic\DelphiDoom.Engine.World.PspriteRules.pas` | 1934 | 297 | S08 x 152, S09 x 80, S13 x 47 |
| `IdTech1\Doom\DelphiDoom.Engine.World.MobjRules.pas` | 1508 | 290 | S08 x 248, S14 x 21, S09 x 17 |
| `IdTech1\Base\udmf_spec.pas` | 2175 | 287 | S09 x 180, S08 x 66, S04 x 18 |
| `IdTech1\Base\p_map.pas` | 2957 | 284 | S09 x 135, S08 x 109, S14 x 25 |
| `Games\Keen\DelphiDoom.Keen.Intf.pas` | 826 | 281 | S13 x 279, S03 x 1, S05 x 1 |
| `IdTech1\Base\r_slopes.pas` | 2182 | 277 | S09 x 156, S08 x 50, S14 x 34 |
| `IdTech1\Base\s_sound.pas` | 2128 | 269 | S08 x 115, S09 x 60, S14 x 48 |
| `IdTech1\Base\r_hires.pas` | 1440 | 255 | S09 x 129, S08 x 62, S04 x 41 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.InterRules.pas` | 2459 | 238 | S08 x 122, S09 x 60, S14 x 34 |
| `Games\XcomBattle\DelphiDoom.XcomBattle.Model.pas` | 3026 | 234 | S13 x 230, S18 x 2, S03 x 1 |
| `IdTech1\Base\p_sight.pas` | 1947 | 234 | S09 x 123, S08 x 92, S14 x 11 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.MapRules.pas` | 1533 | 231 | S08 x 168, S09 x 34, S14 x 22 |
| `IdTech1\Hexen\a_action.pas` | 1579 | 223 | S08 x 104, S09 x 53, S13 x 49 |
| `IdTech1\Base\am_textured.pas` | 957 | 215 | S08 x 76, S09 x 74, S04 x 51 |
| `Tools\Verifica\167\HarnessVoxel.dpr` | 1126 | 215 | S09 x 194, S08 x 19, S14 x 2 |
| `Framework\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Thunks.pas` | 612 | 207 | S08 x 206, S03 x 1 |
| `IdTech1\Base\r_plane.pas` | 1861 | 206 | S08 x 108, S09 x 47, S04 x 30 |
| `IdTech1\Base\p_slopes.pas` | 704 | 203 | S08 x 116, S09 x 60, S13 x 10 |
| `Tests\Source\DelphiDoom.Tests.Hud.Legacy.pas` | 1328 | 201 | S08 x 114, S09 x 51, S04 x 15 |
| `IdTech1\Base\r_data.pas` | 2275 | 199 | S09 x 117, S08 x 40, S04 x 24 |

## Unit enormi (controllate funzione per funzione nel diff)

| Unit | Righe | Violazioni |
|---|---:|---:|
| `IdTech1\Hexen\info.pas` | 67613 | 8 |
| `IdTech1\Strife\info.pas` | 45515 | 8 |
| `IdTech1\Heretic\info.pas` | 28100 | 8 |
| `IdTech1\Doom\info.pas` | 25303 | 8 |
| `IdTech1\Base\p_common.pas` | 12561 | 2051 |
| `Framework\GameMath\DelphiDoom.MathCore.TableFixedSine.pas` | 10262 | 1 |
| `Framework\GameMath\DelphiDoom.MathCore.TableTanToAngleEx.pas` | 8215 | 1 |
| `IdTech1\Doom\m_menu.pas` | 7927 | 479 |
| `IdTech1\Strife\m_menu.pas` | 7663 | 512 |
| `IdTech1\Hexen\m_menu.pas` | 7545 | 483 |
| `IdTech1\Heretic\m_menu.pas` | 7448 | 486 |
| `IdTech1\Base\r_clipper.pas` | 7168 | 874 |
| `IdTech1\Common\d_delphi.pas` | 6812 | 1197 |
| `IdTech1\Hexen\DelphiDoom.Engine.World.EnemyRules.pas` | 6355 | 876 |
| `IdTech1\Base\r_segs2.pas` | 5073 | 446 |
| `IdTech1\ScriptEngine\psi_game.pas` | 4202 | 443 |
| `IdTech1\Strife\DelphiDoom.Engine.World.EnemyRules.pas` | 4195 | 540 |
| `IdTech1\Hexen\info_h.pas` | 3749 | 5 |
| `IdTech1\Base\p_mobj_h.pas` | 3639 | 18 |
| `IdTech1\Base\v_video.pas` | 3629 | 796 |
| `IdTech1\Strife\sounddata.pas` | 3582 | 5 |
| `IdTech1\Doom\g_game.pas` | 3404 | 181 |
| `IdTech1\Base\r_sprite.pas` | 3285 | 418 |
| `IdTech1\Heretic\g_game.pas` | 3259 | 173 |
| `IdTech1\Strife\g_game.pas` | 3242 | 186 |
| `IdTech1\Heretic\DelphiDoom.Engine.World.EnemyRules.pas` | 3214 | 449 |
| `IdTech1\Doom\d_main.pas` | 3199 | 182 |
| `IdTech1\Base\r_things.pas` | 3070 | 380 |
| `IdTech1\Doom\DelphiDoom.Engine.World.EnemyRules.pas` | 3058 | 399 |
| `Games\XcomBattle\DelphiDoom.XcomBattle.Model.pas` | 3026 | 234 |
| `IdTech1\Strife\d_main.pas` | 3020 | 179 |

## Esclusioni (terze parti, docs\StileEsclusi.txt)

| Voce | Unit escluse |
|---|---:|
| `Framework\OpenGlBinding\dglOpenGL.pas` | 1 |
| `Framework\PascalScript` | 8 |
| `Strumenti\DD_IDE\SynEdit` | 32 |
| `Tests\Data\Stile` | 89 |
| `**\Win32` | 1 |
| `Tests\Data\Strati` | 47 |

## Unit conformi (48)

Registro delle unit senza violazioni (escluse le informative): il codice toccato di queste unit resta a norma.

- `Framework\Ddc\ddc.dpr`
- `Framework\Jpeg\DDJpeg.dpr`
- `Framework\Mikmod\DDMikmod.dpr`
- `Framework\Mp3\DDMp3.dpr`
- `Framework\Png\DDPng.dpr`
- `Framework\Script\DDScript.dpr`
- `Framework\Sndfile\DDSndfile.dpr`
- `Framework\Wad\DDWad.dpr`
- `Framework\Xmi\DDXmi.dpr`
- `Framework\Zlib\DDZlib.dpr`
- `Games\Greed\Greed32.dpr`
- `Games\War\Warcraft32.dpr`
- `IdTech1\Base\DelphiDoom.Engine.Configuration.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Console.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Hud.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Hud.Rules.pas`
- `IdTech1\Base\DelphiDoom.Engine.Net.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Palette.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Platform.Intf.pas`
- `IdTech1\Base\DelphiDoom.Engine.Screenshot.Intf.pas`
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
- `IdTech1\Parity\ParityTool.dpr`
- `IdTech1\Radix\Radix32.dpr`
- `IdTech1\Speed\Speed32.dpr`
- `IdTech1\Speed\SpeedHaste32.dpr`
- `IdTech1\Strife\GLStrife32.dpr`
- `IdTech1\Strife\Strife32.dpr`
- `IdTech1\Strife\ddc_strife.dpr`
- `Quake3Server.dpr`
- `Strumenti\DD_IDE\DD_IDE.dpr`
- `Strumenti\DD_Tools\DD_Tools.dpr`
- `Strumenti\Launcher\Launcher.dpr`
- `Tests\Source\DelphiDoom.Tests.Midi.Parity.pas`
- `Tests\Source\DelphiDoom.Tests.Midi.StreamSequencer.pas`
- `Tools\Verifica\169\RadixDiff.dpr`
- `Tools\Verifica\169\RadixDiffLevels.dpr`
- `Tools\Verifica\175-world\WorldLibrary.dpr`
- `Tools\Verifica\244\Sonda2\P2.dpr`
- `Tools\Verifica\41\BenchAsm.dpr`

Tempo di esecuzione dell'analisi: 14.4 s.
