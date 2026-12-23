# Facciate storiche e chiamanti (issue #130, aggiornato dopo le ondate 3 e 4)

Aggiornato dalla #185 (ondata 13, 2026-11-19): tolte `I_Sleep` e `I_ClearInterface` (le sole funzioni delle tabelle senza alcun riferimento) e le routine, gli alias e i tipi senza riferimenti elencati nel par. 11.35 del piano; **le righe a 0 chiamate non sono codice morto** (il conteggio non conta la unit stessa e dopo le ondate 7-12 molti chiamanti stanno dentro le classi). I conteggi non sono stati rigenerati.

Aggiornato dalla #163: tolte le routine senza alcun riferimento (13 righe delle tabelle e le voci corrispondenti delle sezioni in fondo); il resto e invariato.

Aggiornato dalla #185 (passo 2c-1): `p_map` e in copia unica in `IdTech1\Base\p_map.pas`; cio che era proprio di un gioco sta in `<Gioco>\DelphiDoom.Engine.World.MapRules.pas` (`TMapGameRules` e le routine proprie) e le liste dei settori toccati in `IdTech1\Base\p_secnodes.pas`. Dove le tabelle dicono `IdTech1\Doom\p_map`, `IdTech1\Heretic\p_map`, `IdTech1\Hexen\p_map` o `IdTech1\Strife\p_map` si legga una di queste unit: i conteggi non sono stati rigenerati.

Aggiornato dalla #185 (passo 2f-3): `p_pspr` e in copia unica in `IdTech1\Base\p_pspr.pas` (`P_SetPsprite`, `P_SetupPsprites`, `P_MovePsprites`, `A_Light0`, `P_DropWeapon`, `A_ReFire`, `A_Lower`, `A_Raise`); armi e `A_*` di ogni gioco stanno in `<Gioco>\DelphiDoom.Engine.World.PspriteRules.pas` (`TPspriteGameRules`): dove le tabelle dicono `IdTech1\Doom\p_pspr`, `IdTech1\Heretic\p_pspr`, `IdTech1\Hexen\p_pspr` o `IdTech1\Strife\p_pspr` si legga una di queste unit. Passo 2f-2: `p_inter` e in copia unica in `IdTech1\Base\p_inter.pas` (`P_TouchSpecialThing`, `P_DamageMobj`, `P_CmdSuicide`, `P_GiveBody`); cio che era proprio di un gioco sta in `<Gioco>\DelphiDoom.Engine.World.InterRules.pas` (`TInterGameRules` e le routine proprie), `P_GiveArmor` e `P_SpawnDroppedMobj` in `IdTech1\Base\DelphiDoom.Engine.World.PickupGivers.pas`, le routine di Heretic e Hexen in `SpecialRespawn`, `MinotaurSlam` e `PlayerArtifacts`. Dove le tabelle dicono `IdTech1\Doom\p_inter`, `IdTech1\Heretic\p_inter`, `IdTech1\Hexen\p_inter` o `IdTech1\Strife\p_inter` si legga una di queste unit: i conteggi non sono stati rigenerati.

Elenco delle unit storiche che erano facciate (hanno una `*_Configure*` o sono citate nei `<Modulo>\<Nome>\CLAUDE.md` (indice in `CLAUDE.md`) come facciata sopra una libreria di `<Modulo>\`), con le funzioni pubbliche e i loro chiamanti. Serve a decidere quali migrare a mano. Rigenerato dal sorgente (master 0f6ff81c) dopo le ondate 1 (#132-#137), 2 (#145) e 3-4 (#142-#144, #146, #148-#156, #41, #48, #83) della fase 2: le unit tolte restano nell'elenco con la nota di chi ne ha preso il posto; dalle ondate 3 e 4 sono entrate le facciate dei thinker (luci, porte, pavimenti, soffitti, piattaforme, teletrasporti), dei thread (`i_threads`, `mt_utils`) e del midi stream (`i_midi_new`). Il conteggio e stato rifatto con uno script che, applicato al commit 094a89bd, riproduce le tabelle del file precedente (572 righe su 573 uguali: `I_Warning` dava una chiamata in meno).

**Come leggerlo**
- Le unit sono ordinate per numero totale di chiamate crescente (prima quelle cancellate o senza funzioni pubbliche); dentro ogni unit le funzioni sono ordinate per chiamate crescente.
- "Chiamate" e il numero di occorrenze del nome in codice (commenti esclusi, stringhe incluse: copre `ps_import` e le registrazioni per nome) nei file che compilano insieme alla unit (le unit di un gioco non contano i file degli altri giochi), esclusi la unit stessa, `<Modulo>\` e `Tests\` (contano anche i file `.inc`, `Strumenti\DD_IDE\`, `Strumenti\Launcher\` e i `.dpr`, questi ultimi come "n .dpr"). Una voce `DelphiDoom.Engine.Composition` e il cablaggio (`*_Configure*`), non un chiamante di dominio.
- "[test: n]" sono i riferimenti nei test (di solito nomi omonimi: non sono chiamanti).
- Le unit `w_wadreader.pas` e `w_wadwriter.pas` hanno solo classi (`TWadReader`, `TWadWriter`), nessuna funzione: per toglierle i chiamanti (`w_pak`, `r_data`, `vx_*`, `s_pk3sounds`) dovrebbero usare `IWadDirectory` e `IWadBuilder`.
- Il conteggio e statico, non sostituisce una lettura del chiamante.

### `IdTech1\Base\sc_evaluate.pas` - cancellata

**Tolta (#132)**: nessun chiamante (DD_IDE non la usava); `TEvaluator` non esiste piu.

### `IdTech1\Base\i_exec.pas` - cancellata

**Tolta (#133)**: `I_ExecProgram` non aveva chiamanti; dalla #145 non c'e piu nemmeno `TProcessRunner` in `Framework\Sistema\Platform`.

### `IdTech1\OpenGl\Legacy\gl_frustum.pas` - cancellata

**Tolta (#134)**: i piani del frustum non li leggeva nessuno; dalla #145 non c'e piu nemmeno `TGlFrustum` in `IdTech1\GlMath`.

### `IdTech1\Base\vx_voxelsprite.pas` - cancellata

**Tolta (#134)**: gli sprite dei voxel li scrive `TEngineVoxelSpriteGenerator` (`IEngineVoxelSprites`), dato da `ComposeEngine` a `r_data`.

### `IdTech1\Base\v_palettes.pas` - cancellata

**Tolta (#135)**: `#CREATEPALETTE` (`TEnginePaletteGenerator`) usa `IPaletteBuilder` di `Framework\Formati\Palette`.

### `IdTech1\OpenGl\Legacy\mdl_base.pas` - nessuna funzione pubblica

**Non piu facciata (#134)**: resta solo con i tipi dei modelli.

### `IdTech1\Base\m_sha1.pas` - cancellata

**Tolta (#145)**: codice morto, l'ultimo chiamante (`vx_voxelsprite`) era stato cancellato dalla #134; chi calcola uno SHA-1 usa `TSha1` di `Framework\Matematica\MathCore`.

### `IdTech1\Base\m_bbox.pas` - cancellata

**Tolta (#133)**: i chiamanti usano `TBoundingBoxMath` di `Framework\Matematica\MathCore`.

### `IdTech1\Base\r_flatinfo.pas` - nessuna funzione pubblica

**Non piu facciata (#135)**: restano i tipi e i dati del motore.

### `IdTech1\Base\s_externalmusic.pas` - cancellata

**Tolta (issue #137)**: `s_sound` riceve `IExternalMusicCache` (`S_ConfigureExternalMusic`).

### `IdTech1\Base\r_palette.pas` - cancellata

**Tolta (#145)**: non era codice morto (`r_colormaps`, `r_data` e `r_voxels` la chiamavano): la palette di base e `TEngineDefaultPalette` (`IEngineDefaultPalette`), data da `ComposeEngine` a `R_ConfigureColormaps`, `R_ConfigureCustomColormaps` e `R_ConfigureVoxelPalette`.

### `IdTech1\Heretic\p_terrain.pas` - cancellata

**Tolta (#136)**: `r_data` chiama `TTerrainTables.KindForName` (statica).

### `IdTech1\Doom\p_terrain.pas` - cancellata

**Tolta (#136)**: `r_data` chiama `TTerrainTables.KindForName` (statica).

### `IdTech1\Base\p_blockmap.pas` - cancellata

**Tolta (#136)**: `p_setup` usa `TBlockmapFactory`.

### `IdTech1\Hexen\p_terrain.pas` - cancellata

**Tolta (#136)**: `r_data` chiama `TTerrainTables.KindForName` (statica).

### `IdTech1\Base\mn_screenshot.pas` - nessuna funzione pubblica

**Non piu facciata (#135)**: resta il record `menuscreenbuffer_t` del savegame; la miniatura e di `Framework\Formati\Imaging`.

### `IdTech1\Base\r_grow.pas` - cancellata

**Tolta (#135)**: `r_cache_flats` riceve `IImagingSpanGrower` (`R_ConfigureFlatCache`).

### `IdTech1\Base\i_mp3.pas` - cancellata

**Tolta (issue #137)**: `TMp3MusicBackend` riceve `IMp3` dal costruttore e tiene il proprio `TMp3Player`.

### `IdTech1\Base\sc_evaluate_actor.pas` - cancellata

**Tolta (#132)**: `TContextExpressionEvaluator` (`Framework\Base\Scanner`) con `TEngineActorExpressionFunctions` e `TEngineActorExpressionVariables`, dato da `ComposeEngine` a `SC_ConfigureParams` di `sc_params`.

### `IdTech1\Base\w_autoload.pas` - cancellata

**Tolta (issue #137)**: i quattro `d_main` ricevono `IAutoLoadReader` (`D_ConfigureAutoLoad`).

### `IdTech1\Base\sc_engine.pas` - cancellata

**Tolta (#132)**: i chiamanti usano `TScriptScanner` e `TScannerText` di `Framework\Base\Scanner`.

### `IdTech1\Strife\p_terrain.pas` - cancellata

**Tolta (#136)**: `r_data` chiama `TTerrainTables.KindForName` (statica).

### `IdTech1\Base\m_hash.pas` - cancellata

**Tolta (#133)**: `r_data` riceve `IStringHashTable` (`R_ConfigureNameHash`).

### `IdTech1\Base\m_vectors.pas` - cancellata

**Tolta (#133)**: i chiamanti usano `TVectorMath` di `Framework\Matematica\MathCore`.

### `IdTech1\Base\p_gender.pas` - nessuna funzione pubblica

**Non piu facciata (#136)**: resta solo il tipo `gender_t`.

### `IdTech1\Base\i_displaymodes.pas` - cancellata

**Tolta (issue #137)**: `i_video`, `gl_main` e i quattro `m_menu` ricevono `IDisplayModeCatalog`.

### `IdTech1\Base\m_crc32.pas` - cancellata

**Tolta (#145)**: l'ultimo chiamante, `p_udmf`, chiama `W_LumpCRC32` (stessa funzione: `GetLumpCRC32` la richiamava e basta).

### `IdTech1\Base\i_input.pas` - cancellata

**Tolta (issue #137)**: un solo `IInputPoller` dato a `i_system`, `i_main`/`gl_main` e ai quattro `g_game`.

### `IdTech1\Base\e_endoom.pas` - cancellata

**Tolta (issue #137)**: `IEngineEndoomScreen` (`TEngineEndoomScreen`) dato a `d_main`, `g_game` e `gl_main`; dalla #145 il suo tic lo fa `TEngineNetGame`.

### `IdTech1\Base\c_con.pas` - nessuna funzione pubblica

**Tolta come facciata (#145)**: la console e `TEngineConsoleScreen` (`IEngineConsole`), data da `ComposeEngine` a `d_main`, `gl_main`, `v_displaymode`, `p_tick`, `p_common`, `psi_system` e al ciclo della rete; l'unit resta con le sole opzioni (`ConsoleColormap`, `mirror_stdout`, `autoexecfile`, `DEFAUTOEXEC`), lette dalla tabella dei default.

### `IdTech1\Base\d_net.pas` - nessuna funzione pubblica

**Tolta come facciata (#145)**: il ciclo della rete e `TEngineNetGame` (`IEngineNetGame`), dato da `ComposeEngine` a `d_main`, `g_game`, `r_main` e `i_system`; l'unit resta con i dati letti dal gioco (`ticdup`, `firstinterpolation`, `S_ERR_DIF_NET`).

### `IdTech1\Base\m_misc.pas` - nessuna funzione pubblica

**Tolta come facciata (#145)**: i default del file di configurazione sono `TEngineDefaults` (`IEngineDefaults`; la tabella `defaults` resta in `m_defs`, dalla #185 fetta 1c solo come dichiarazione delle voci: le righe sono `IConfigurationItem` di `Framework\Base\Configuration`, costruite da `TEngineConfigurationTable`), gli screenshot `TEngineScreenshotService` (`IEngineScreenshot`) e i file interi `TEngineFiles` (`IEngineFiles`), dati da `ComposeEngine` ai loro chiamanti; l'unit resta con le opzioni degli screenshot e i testi dei booleani.

### `IdTech1\Base\hu_stuff.pas` - 12 funzioni pubbliche (facciata sopra `IdTech1\Hud`, #185 fetta 1a)

**Facciata (#185)**: `HU_Init`, `HU_Start`, `HU_Responder`, `HU_Ticker`, `HU_Drawer`, `HU_Erase`, `HU_dequeueChatChar`, `HU_DoFPSStuff`, `HU_FPS` (e `HU_Height`, `HU_TITLE`, `HU_DrawYellowText` dove il gioco li ha) hanno le firme di prima e sono righe che chiamano `IHeadsUp` (modello: `IdTech1\Hud`, classe `THeadsUp`) o `IHudScreen` (disegno: `DelphiDoom.Engine.Hud.Drawer`); li dà `ComposeHud` con `HU_Configure`, senza la configurazione danno `I_Error`. Restano nell'unit, perche' legati a globali che altri possiedono o che le patch Dehacked cambiano: i font (`hu_font*`, `yfont`, `m_font3`) e il loro caricamento, le tabelle dei nomi delle mappe (`mapnames*`), `player_names`, `chat_macros`, `destination_keys`/`key_multi_msgplayer`, `shiftxform` (la riempie `HU_Init` dalla libreria), `chat_on` e `message_dontfuckwithme` (li scrive `m_menu`), `drawfps`, `drawcrosshair`, `amdrawstats`, la geometria dei widget (`HU_TITLEY`, `HU_LEVELTIMEY`) e la scelta del titolo con le tabelle. Tolti perche' senza chiamanti fuori dall'unit: `message_on`, `message_nottobefuckedwith`, `always_off`, `HU_Stop`.

### `IdTech1\Base\hu_lib.pas` - 1 funzione pubblica (Strife)

**Quasi svuotata (#185)**: i widget a record (`hu_textline_t`, `hu_stext_t`, `hu_itext_t`) e le routine `HUlib_*` erano usati solo da `hu_stuff`; sono diventati `THudTextLine`, `THudScrollingText`, `THudInputText` di `IdTech1\Hud` e il disegno e' in `DelphiDoom.Engine.Hud.Drawer`. Resta `HUlib_drawYellowText` (Strife, chiamata da `st_stuff`), che chiama `HU_DrawYellowText`.

### `IdTech1\Base\sc_tokens.pas`, `IdTech1\Base\sc_consts.pas`, `IdTech1\Base\sc_params.pas`, `IdTech1\Base\sc_states.pas` (facciate sopra `Framework\Base\Scanner`, `IdTech1\ActorDef` e `IdTech1\Info`, #185 fetta 1b)

**Facciate (#185)**: `TTokenList` (resta una `TDStringList`; `IndexOfToken` e `AllTokensWithIndex` usano `TScannerTokenEntry`), `SC_EvalueateIntToken`, `SC_InitConsts`/`SC_ShutDownConsts`/`SC_AddConst`/`SC_GetConst` (`TScannerConstTable`; i dati di `SC_InitConsts` restano), `TCustomParamList` (stesse proprieta', sopra `TActorDefParamList`) e `SC_EvalString` (`TActorDefParamString`) hanno le firme di prima. `P_GetStateFromName` e `P_GetStateFromNameWithOffsetCheck` chiamano `IEngineStateNames` (`TInfoStateNames` di `IdTech1\Info`), dato da `ComposeInfoTables` con `SC_ConfigureStateNames`; senza configurazione `I_Error`. Restano nell'unit di `sc_states` la lettura del lump `STATEDEF` e `SC_DefaultStatedefLump`/`SC_FillStateNames` (riempiono la lista globale `statenames`). Righe: `sc_tokens` 161 -> 119, `sc_consts` 326 -> 290, `sc_params` 998 -> 224, `sc_states` 358 -> 238.

### `IdTech1\Base\info_common.pas`, `IdTech1\Base\info_fnd.pas`, `IdTech1\Base\info_rnd.pas`, `IdTech1\Base\info_export.pas` (facciate sopra `IdTech1\Info` e `IdTech1\TableExport`, #185 fetta 1b)

**Facciate (#185)**: le ricerche (`Info_GetMobjNumForDoomNum`, `Info_GetMobjNumForName`, `Info_AddMobjNameAlias`, `Info_GetInheritance`, `Info_GetStatesForMobjInfo`, `Info_CheckStates`, `Info_FindStatesFromSprite`), i nomi dei gruppi (`Info_*GroupToString/ToInt`), i mostri a caso (`Info_InitRandom`, `Info_SelectRandomMonster`, `Info_IsMonster`) e il salvataggio di `Info_SavePascal` chiamano i servizi dati da `ComposeInfoTables` (`Info_ConfigureThings`, `Info_ConfigureStates`, `Info_ConfigureGroups`, `Info_ConfigureRandom`) e da `ComposeTableExport` (`Info_ConfigureExport` ha un parametro in piu'); senza configurazione `I_Error`. Restano storiche, perche' scrivono le tabelle o leggono i loro array: `Info_GetNewState`, `Info_GetNewMobjInfo`, `Info_GetSpriteNumForName`, `Info_CheckSpriteNumForName`, `Info_SetMobjName`, `Info_GetMobjName`, `Info_ShutDown`, `Info_AddStateOwner`, `Info_InitStateOwners`, `Info_SaveActions`, `Info_RestoreActions`, `Info_CheckStatesArgs`. Righe: `info_common` 1160 -> 858, `info_fnd` 126 -> 66, `info_rnd` 243 -> 150, `info_export` 233 -> 220 (i comandi di console restano).

### `IdTech1\Base\deh_base.pas` (facciata sopra `IdTech1\Dehacked` e `IdTech1\TableExport`, #185 fetta 1b)

**Facciata (#185)**: i sette `DEH_Save*` chiamano `ITableExportSaver` (dato da `DEH_ConfigureExport`, che ha un parametro in piu'), `DEH_ParseFile` prende i nomi da `TDehackedFileNames`, `DEH_AmmoType`/`DEH_WeaponType`/`DEH_PlayerClass` il prefisso da `TDehackedTokenName`, `DEH_CStringToString`/`DEH_StringValue` chiamano `TDehackedText`. Restano nell'unit i lump e i PAK (`DEH_ParseLumpName*`, `DEH_ParseLumpNum`, il flusso del file), la stampa a console e il registro delle azioni. Righe 1321 -> 1204 (le funzioni d'appoggio dei salvataggi ne aggiungono una cinquantina).

### `IdTech1\Base\f_wipe.pas` (facciata sopra `Framework\Formati\Imaging`, #185 chiusura della fase 1)

**Facciata (#185)**: `wipe_StartScreen`, `wipe_EndScreen`, `wipe_Ticker` (e `wipe_ClearMemory`, `w_screen32`, `WIPESCREENWIDTH/HEIGHT` negli eseguibili OpenGL) hanno le firme di prima. Il melt (`wipe_initMelt`, `wipe_doMelt`) e' `TImagingMeltWipe` di `Framework\Formati\Imaging`, che lavora sui buffer del motore con `StartOnBuffers`; lo da' `ComposeImaging` con `wipe_Configure` (senza configurazione `I_Error` al primo wipe). Restano nell'unit la lettura dello schermo (`I_ReadScreen32`, `I_ReverseScreen`), i due buffer e lo stato "wipe in corso". Strife non usa l'unit (`IdTech1\Strife\f_fade.pas`). Righe 354 -> 260.

### `IdTech1\Base\s_sound.pas` (regole in `Framework\Audio`, #185 chiusura della fase 1)

**In parte facciata (#185)**: `S_AdjustSoundParams` chiama `TSfxAttenuation.Adjust` (la regola per gioco del livello 8 resta qui, e' un booleano passato alla classe), `S_GetChannel` chiama `TSfxChannelPicker.Pick` e poi ferma e riempie il canale, i ritocchi del pitch di `S_StartSoundAtVolume` chiamano `TSfxAttenuation.PerturbPitch`, la lista dei nomi mp3 di `S_DoChangeMusic` e' `TExternalMusicNames.Candidates` (`S_GetListFromAlias` non c'e' piu'). Sono classi di funzioni statiche: non c'e' una `S_Configure*` nuova, le costanti e le due tabelle (`R_PointToAngle2`, `finesine`) le riempie `S_Init` in `sound_attenuation`. Restano nell'unit, perche' legati ai record del motore e diversi per gioco: `S_StartSoundAtVolume`, `S_StartVoiceAtVolume`, `S_UpdateSounds`, `S_StopChannel`, la ricerca del lump della musica, `S_DefaultMusicForMap`, `S_Init`, `S_PrecacheSounds`, i comandi di console. Righe 2297 -> 2135.

### `IdTech1\Base\am_map.pas`: `AM_drawFline` (#185 chiusura della fase 1)

**Delegata (#185)**: nel renderer software `AM_drawFline` riempie un `TAutomapRasterTarget` (buffer a 8 o a 32 bit, larghezza, finestra della vista per l'overlay) e chiama `TAutomapLineRasterizer.Draw8/Draw32` di `IdTech1\Automap`; il ramo OpenGL (`gld_AddAutomapLine`) non cambia. Righe 2315 -> 2263.

### `IdTech1\Base\mt_utils.pas`, `IdTech1\Base\c_utils.pas`, `IdTech1\Base\d_notifications.pas` (#185, fetta 1e)

`c_utils`: `C_RegisterUtilityCommands` chiama il gruppo `IConsoleCommandGroup` (`TConsoleUtilityCommands` di `Framework\Base\Console`: `dir`, `cd`, `cat`, le pagine web; file e browser dietro `IConsoleFileLister` e `IConsoleBrowser`, adattatori `DelphiDoom.Engine.Console.FileLister` e `.Browser`) che `ComposeConsole` da' con `C_ConfigureUtilityCommands`. `d_notifications`: `D_NotifyVideoModeChange`, `D_NotifyGLDisplayMode` (solo GL) e `D_RunNotifications` chiamano `IDeferredNotifications` (`TDeferredNotifications` di `Framework\Sistema\Video`, applicatore `DelphiDoom.Engine.Video.DisplayModeApplier` con gli `{$IFDEF OPENGL}`), dato da `ComposeDisplayModes` con `D_ConfigureNotifications`. Senza configurazione `I_Error`.

### `IdTech1\Base\sc_utils.pas` - cancellata

**Tolta (#144)**: il preprocessore dei testi e `IScriptTextPreprocessor` (`TScriptTextPreprocessor`, `ComposeScanner`), dato ai costruttori di chi legge script; `SC_Preprocess` non esiste piu.

### `IdTech1\Base\p_udmf.pas` - nessuna funzione pubblica

**Non piu facciata (#142)**: il caricamento delle mappe UDMF e `TEngineUdmfMapLoader` (`ILevelUdmf`, dato a `TLevelLoader`); restano solo i dati (record `extra*_t`, variabili `udmf*`, costanti alias della libreria).

### `IdTech1\Base\i_sound.pas` - cancellata

**Tolta (#143)**: `s_sound` riceve la fabbrica del player degli effetti da `ComposeEngine` (`S_ConfigureSound`); la cache dei campioni (il vecchio `I_CacheSFX`) e `TEngineSfxSampleSource`.

### `IdTech1\Base\i_music.pas` - cancellata

**Tolta (#143)**: `s_sound` riceve `IMusicPlayer` (`S_ConfigureMusic`) e chiama i backend (`IdTech1\Base\DelphiDoom.Engine.Music.*`); `I_SelectDefaultMidiDevice` sta in `i_midi`.

### `TEXLIB\t_main.pas` - cancellata (e con lei `t_draw.pas`, `t_png.pas`: classi `TEngineDrawTextures` e `TEngineTextureSettings`, issue #171; `TEXLIB` non esiste più)

**Tolta (#146)**, con `TEXLIB\t_detect.pas`: `T_LoadHiResImage` e i caricatori sono `TEngineTextureFiles` (`IEngineTextureFiles`, dato da `ComposeTexture`); la classe `TTexture` e in `IdTech1\Base\DelphiDoom.Engine.Texture.Item.pas`; il riconoscimento di patch, PCX e flat lo fanno `TTexturePatchInspector`, `TTexturePcxDecoder` e `TTextureFlatDecoder` di `Framework\Formati\Texture`.

### `IdTech1\Base\sc_actordef.pas` - cancellata

**Tolta (#144)**: i lump ACTORDEF/DECORATE/SNDINFO e le costanti sono `TEngineActorDefLumps` (`IEngineActorDefLumps`, dato ai `d_main` da `D_ConfigureActorDef`); `SC_GetActordefDeclaration` sta in `deh_base`.

### `IdTech1\Base\sc_defines.pas` - cancellata

**Tolta (#144)**: i define di gioco sono `TScriptGameDefines` (`IScriptGameDefines`), dati ai `d_main` con `D_ConfigureGameDefines` e al preprocessore da `ComposeScanner`.

### `IdTech1\Base\p_serializer.pas` - 1 funzioni pubbliche, 1 chiamate

Per toglierla: savegame: il formato non puo cambiare, resta facciata.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_ConfigureSerializer` | 1 | DelphiDoom.Engine.Composition |

### `IdTech1\OpenGl\Legacy\gl_voxels.pas` - 2 funzioni pubbliche, 2 chiamate

**Non piu facciata (#134)**: resta il disegno dei voxel in OpenGL (`gld_InitVoxels`, `gld_VoxelsDone`), legato al contesto GL.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `gld_InitVoxels` | 1 | gl_render |
| `gld_VoxelsDone` | 1 | gl_render |

### `IdTech1\Base\r_dynlights.pas` - 1 funzioni pubbliche, 2 chiamate

**Non più facciata (issue #137)**: le funzioni sono di `IDynLightRenderCache` (ricevuto da `r_main`, `r_softlights`, `gl_render`); l'unit resta con i buffer dei renderer.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `R_FreeDynamicLightItems` | 2 | gl_render, r_main |

### `IdTech1\Heretic\p_telept.pas` - 2 funzioni pubbliche, 4 chiamate

Per toglierla: i teletrasporti non sono thinker (#154, `P_ConfigureTeleport`): la geometria e le uscite sono di `IdTech1\Thinkers` (`TTeleportGeometry`, `TTeleportLineExit`, `TTeleportPlacement`); restano qui il giro dei thinker per trovare l'arrivo, `P_TeleportMove` e le scritture sul mobj e sul giocatore (campi diversi per gioco).

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_Teleport` | 1 | p_user |
| `EV_Teleport` | 3 | p_spec (2), udmf_telept |

### `IdTech1\Base\p_obituaries.pas` - 1 funzioni pubbliche, 5 chiamate

**Non piu facciata (#136)**: resta `P_Obituary`, logica del motore che chiama `IdTech1\Obituary`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_Obituary` | 5 | IdTech1\Doom\p_inter, IdTech1\Heretic\p_inter, IdTech1\Hexen\p_inter (2), IdTech1\Strife\p_inter |

### `IdTech1\OpenGl\Legacy\gl_clipper.pas` - 5 funzioni pubbliche, 7 chiamate

Per toglierla: percorso caldo OpenGL: resta sopra `IGlAngleClipper`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `GL_ConfigureClipper` | 1 | DelphiDoom.Engine.Composition |
| `gld_ClipperAddViewRange` | 1 | r_main |
| `gld_ClipperDone` | 1 | gl_render |
| `gld_clipper_SafeCheckRange` | 2 | r_bsp (2) |
| `gld_clipper_SafeAddClipRange` | 2 | r_bsp (2) |

### `IdTech1\Base\nd_main.pas` - 3 funzioni pubbliche, 7 chiamate

**Non piu facciata (#142)**: i nodi del livello sono `TEngineLevelNodes`; restano i record GL letti da `IdTech1\OpenGl\Legacy\gl_setup.pas` e `gld_GetGLVertexes`. **#158**: `gld_BuildNodes` e `ND_RunGlbsp` sono `TEngineGlbspRunner` (`IEngineGlbspRunner`), data a `TEngineLevelNodes` e, in OpenGL, a `TEngineGlRendererStartup` (il `.GWA` di `D_AddFile`, #252 fetta 3).

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `gld_GetGLVertexes` | 1 | gl_setup |

### `IdTech1\Base\vx_base.pas` - 7 funzioni pubbliche, 9 chiamate

**Resta storica (#185, fetta 1e)**: e' il registro (`voxelmanager`, `voxelstates`) che i renderer leggono per ogni voxel disegnato, piu' `VX_CheckVoxelSprite` che scrive in `voxelspritenames` una lista che nessuno legge (dato morto: vedi `docs\PENDING_ISSUES.md`). Il parser e il sink sono gia' a classi (`IdTech1\Voxel`).

Per toglierla: il registro dei voxel di VOXELDEF: voxel, poche chiamate, iniettare il servizio.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `VX_ConfigureVoxels` | 1 | DelphiDoom.Engine.Composition |
| `VX_FindVoxel` | 1 | DelphiDoom.Engine.Voxel.DefinitionSink |
| `VX_AddVoxel` | 1 | DelphiDoom.Engine.Voxel.DefinitionSink |
| `VX_AddVoxelState` | 1 | DelphiDoom.Engine.Voxel.DefinitionSink |
| `VX_CheckVoxelSprite` | 1 | DelphiDoom.Engine.Voxel.DefinitionSink |
| `VX_InitVoxels` | 2 | gl_voxels, r_voxels |
| `VX_VoxelsDone` | 2 | gl_voxels, r_voxels |

### `IdTech1\Base\udmf_telept.pas` - 2 funzioni pubbliche, 9 chiamate

Per toglierla: teletrasporto di Hexen e UDMF (#154): usa `TTeleportGeometry` e `TTeleportLineExit` di `IdTech1\Thinkers`; restano il giro dei thinker e le scritture sul mobj e sul giocatore.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `EVH_Teleport` | 4 | IdTech1\Hexen\p_spec (2), udmf_spec (2) |
| `PH_Teleport` | 5 | IdTech1\Hexen\p_enemy (2), IdTech1\Hexen\p_user (3) |

### `IdTech1\Base\r_voxels.pas` - 4 funzioni pubbliche, 9 chiamate

**Non piu facciata (#134, #145)**: e il disegno dei voxel del renderer software; riceve la palette di base (`R_ConfigureVoxelPalette`).

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `R_ConfigureVoxelPalette` | 1 | DelphiDoom.Engine.Composition |
| `R_InitVoxels` | 2 | r_main (2) |
| `R_VoxelsDone` | 2 | r_main (2) |
| `R_DrawVoxel` | 4 | r_things (4) |

### `IdTech1\Base\p_musinfo.pas` - 3 funzioni pubbliche, 9 chiamate

Per toglierla: `P_InitMusInfo` non esiste piu (#142: `TLevelLoader.Initialize` carica con `IMusInfoLoader`); resta `A_MusicChanger` (azione di stato); `P_FindMusinfoMusic`, che nessuno chiamava da fuori, dalla #158 non e piu pubblica.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_FindMusinfoMusic` | 0 | - |
| `P_ConfigureMusInfo` | 1 | DelphiDoom.Engine.Composition |
| `A_MusicChanger` | 8 | IdTech1\Doom\deh_main (2), IdTech1\Heretic\deh_main (2), IdTech1\Hexen\deh_main (2), IdTech1\Strife\deh_main (2) |

### `IdTech1\Base\i_midi_new.pas` - cancellata

**Tolta (#158)**: il corpo e `TEngineMidiSongPlayer` (`IEngineMidiSongPlayer`), creata da `ComposeMusic` e data a `i_midi` con `I_ConfigureMidi`. Storia: dalla #83 il sequencer dei buffer di stream e `Framework\Audio\Midi\Midi` (`IMidiStreamSequencer`) e il dispositivo e `TEngineMidiStreamPlayer` (`I_ConfigureMidiStream`, dato da `ComposeMusic`); resta la vecchia API `I_*Midi_New` che `i_midi` chiama. Scritta senza compilatore, vedi `RUN-83.md`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `I_ConfigureMidiStream` | 1 | DelphiDoom.Engine.Composition |
| `I_PlayMidi_New` | 1 | i_midi |
| `I_StopMidi_New` | 1 | i_midi |
| `I_PauseMidi_New` | 1 | i_midi |
| `I_ResumeMidi_New` | 1 | i_midi |
| `I_InitMidi_New` | 1 | i_midi |
| `I_ShutDownMidi_New` | 1 | i_midi |
| `I_SetMusicVolumeMidi_New` | 1 | i_midi |
| `I_ProcessMidi_New` | 1 | i_midi |

### `IdTech1\Hexen\deh_main.pas` - 2 funzioni pubbliche, 10 chiamate

**Valutata nella #159, lasciata** (vale per i quattro `deh_main`): non e una facciata ma i dati del gioco. `DEH_Init` costruisce le liste dei nomi (`mobj_tokens`, `state_tokens`, i flag...) e registra le circa 1900 azioni, e le liste sono variabili di unit che leggono `ActorDef.Catalog`, `TableExport.Names/Settings`, `info_common`, `p_common`, `r_renderstyle` e, in Strife, 12 moduli del gioco per `DEH_GetString`. Spostare il corpo in una classe cambierebbe solo il nome dell'unit e le liste restano globali; servirebbe prima dare le liste a quei lettori (un `IDehackedTables`) e a `deh_base`, e portare a dati le registrazioni (stima L, come in `PENDING_ISSUES.md`). Per toglierla: dalla #144 la patch la applica `TEngineDehackedApplier` (una classe per gioco, `DelphiDoom.Engine.Dehacked.Applier`) e `DEH_Parse` e `DEH_Configure` non esistono piu; restano le tabelle dei nomi (`DEH_Init`/`DEH_ShutDown`) e le azioni.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `DEH_ShutDown` | 3 | dd_compiler, d_main (2) |
| `DEH_Init` | 7 | dd_compiler, deh_base (3), DelphiDoom.Engine.Dehacked.Applier, d_main (2) |

### `IdTech1\Heretic\deh_main.pas` - 2 funzioni pubbliche, 10 chiamate

Vedi `IdTech1\Hexen\deh_main.pas` (#159, lasciata). Per toglierla: dalla #144 la patch la applica `TEngineDehackedApplier` (una classe per gioco, `DelphiDoom.Engine.Dehacked.Applier`) e `DEH_Parse` e `DEH_Configure` non esistono piu; restano le tabelle dei nomi (`DEH_Init`/`DEH_ShutDown`) e le azioni.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `DEH_ShutDown` | 3 | dd_compiler, d_main (2) |
| `DEH_Init` | 7 | dd_compiler, deh_base (3), DelphiDoom.Engine.Dehacked.Applier, d_main (2) |

### `IdTech1\Doom\deh_main.pas` - 2 funzioni pubbliche, 10 chiamate

Vedi `IdTech1\Hexen\deh_main.pas` (#159, lasciata). Per toglierla: dalla #144 la patch la applica `TEngineDehackedApplier` (una classe per gioco, `DelphiDoom.Engine.Dehacked.Applier`) e `DEH_Parse` e `DEH_Configure` non esistono piu; restano le tabelle dei nomi (`DEH_Init`/`DEH_ShutDown`) e le azioni.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `DEH_ShutDown` | 3 | dd_compiler, d_main (2) |
| `DEH_Init` | 7 | dd_compiler, deh_base (3), DelphiDoom.Engine.Dehacked.Applier, d_main (2) |

### `IdTech1\Doom\p_switch.pas` - 2 funzioni pubbliche, 12 chiamate

**Valutata nella #159, lasciata**: non e una facciata ma codice dei bottoni di Doom (`P_UseSpecialLine`, `P_ChangeSwitchTexture`, il thinker `button_t`), legato ai thinker. `P_InitSwitchList` e `P_ConfigureSwitches` non esistono piu (#142: `TEngineSwitchListLoader` e le regole di livello di Doom); `P_UseSpecialLine` e `P_ChangeSwitchTexture` sono legati ai thinker dei bottoni: restano.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_UseSpecialLine` | 4 | p_common, p_enemy (2), p_map |
| `P_ChangeSwitchTexture` | 8 | p_spec (7), udmf_spec |

### `IdTech1\Base\r_patch.pas` - 5 funzioni pubbliche, 13 chiamate

**Non piu facciata (#135)**: e la cache delle colonne fisse del motore (`fixedcolumns[]`), che chiama gia la libreria. **Valutata nella #159, lasciata**: `R_EnableFixedColumn`/`R_DisableFixedColumn` sono chiamate dal percorso caldo (`r_plane`, `r_segs`) e `R_GetFixedColumn` da `r_data`; non c'e un oggetto a cui darle senza una chiamata a interfaccia per colonna.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `R_ConfigureFixedColumn` | 1 | DelphiDoom.Engine.Composition |
| `R_GetFixedColumn` | 2 | r_data (2) |
| `R_InitFixedColumn` | 3 | r_data (3) |
| `R_EnableFixedColumn` | 3 | r_plane (2), r_segs |
| `R_DisableFixedColumn` | 4 | r_plane (3), r_segs |

### `IdTech1\Base\i_tmp.pas` - 4 funzioni pubbliche, 12 chiamate

**Ridotta (#159)**: `TEnginePaletteGenerator` e `TEngineVoxelSpriteGenerator` ricevono `ITempFiles` dal costruttore (`ComposeEngine`). Restano i salvataggi (`p_saveg` di Doom, Heretic, Strife e `IdTech1\Hexen\sv_save`: lo stato PascalScript della mappa passa da un file) (`ps_dll` dalla #172 fetta 2e riceve `ITempFiles` da `TEngineScriptDllSource`), procedure storiche senza un oggetto a cui darlo, e `i_system` per la chiusura.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `I_ConfigureTempFiles` | 1 | DelphiDoom.Engine.Composition |
| `I_DeclareTempFile` | 0 | - |
| `I_ShutDownTempFiles` | 2 | i_system (2) |
| `I_NewTempFile` | 8 | IdTech1\Doom\p_saveg (2), IdTech1\Heretic\p_saveg (2), IdTech1\Hexen\sv_save (2), IdTech1\Strife\p_saveg (2) |

### `IdTech1\Heretic\p_ceilng.pas` - 4 funzioni pubbliche, 15 chiamate

Per toglierla: soffitti: non migrati (#153 ha portato a classi solo il passo, `TPlaneMover`): `T_MoveCeiling` e `EV_DoCeiling` intrecciano suoni, special ed enum per gioco e chiamano `T_MovePlane`; i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_AddActiveCeiling` | 1 | p_saveg |
| `T_MoveCeiling` | 2 | p_saveg (2) |
| `EV_CeilingCrushStop` | 2 | p_spec (2) |
| `EV_DoCeiling` | 10 | p_spec (7), p_switch (3) |

### `IdTech1\Base\p_animdefs.pas` - 1 funzioni pubbliche, 3 chiamate

**Ridotta (#159)**: `P_InitAnimations` e `P_ShutDownAnimations` non esistono piu: le liste delle immagini animate le crea `TEngineAnimDefsLoader.Load` e le libera `IEngineAnimDefsLoader.Release` (le regole di livello di Doom, Heretic e Strife). Resta `P_AnimateSurfaces` (chiamata a ogni tic da `p_tick`) con i dati delle animazioni (`AnimDefs[]`, `FrameDefs[]`, le due liste), che il renderer legge; `IdTech1\Hexen\p_anim` ha una copia propria.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_AnimateSurfaces` | 3 | IdTech1\Hexen\p_anim (2), p_tick |

### `IdTech1\Base\p_umapinfo.pas` - nessuna funzione pubblica

**Non piu facciata (#159)**: `U_ParseMapInfo`, `U_FreeMapInfo`, `U_ConfigureMapInfo` e `ubigstringtostring` non esistono piu: li fa `TEngineMapInfoRecords` (`DelphiDoom.Engine.MapInfo.Records`, `IEngineMapInfoRecords`), dato da `ComposeEngine` ai tre `d_main` (`D_ConfigureMapInfo`); `f_finale` chiama `TEngineMapInfoRecords.BigStringToString` (statica). L'unit resta con i record `mapentry_t` e le variabili `u_mapinfo` e `default_mapinfo`, letti da circa 20 moduli (vedi `PENDING_ISSUES.md`).

### `IdTech1\Base\i_threads.pas` - 4 funzioni pubbliche, 19 chiamate

Per toglierla: dalla #148 e una facciata sottile `TDThread` sopra `IWorkerThread` di `Framework\Base\Threading` (`I_ConfigureThreads`) per chi si crea i propri thread (muri software, `r_fake3d`, `r_depthbuffer`, `am_textured`, `m_menu`): passare un `IWorkerThreadFactory` a quei moduli. `TestActiveThreads` non fa piu nulla.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `I_ConfigureThreads` | 1 | DelphiDoom.Engine.Composition |
| `ThreadInc` | 4 | r_flat32, r_flat8, r_wall32, r_wall8 |
| `ThreadSet` | 4 | r_flat32, r_flat8, r_wall32, r_wall8 |
| `TestActiveThreads` | 10 | r_main (10) |

### `IdTech1\Heretic\p_plats.pas` - 6 funzioni pubbliche, 21 chiamate

Per toglierla: facciata delle piattaforme (#154, `P_ConfigurePlats`): il tic e i tipi sono di `IdTech1\Thinkers` (`TPlatMachine`); restano le liste `activeplats` e la ricerca dei settori; i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_ActivateInStasis` | 0 | - |
| `P_AddActivePlat` | 1 | p_saveg |
| `P_RemoveActivePlat` | 1 | DelphiDoom.Engine.Plat.Host |
| `T_PlatRaise` | 2 | p_saveg (2) |
| `EV_StopPlat` | 2 | p_spec (2) |
| `EV_DoPlat` | 15 | p_spec (7), p_switch (8) |

### `IdTech1\Heretic\p_doors.pas` - 5 funzioni pubbliche, 21 chiamate

Per toglierla: facciata delle porte verticali (#152, `P_ConfigureDoors`): il tic e i valori delle porte nuove sono di `IdTech1\Thinkers` (`TDoorRunner`, `TDoorSpawner`); restano qui la ricerca dei settori, le chiavi e i messaggi (dipendono da `player_t`); i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `EV_VerticalDoor` | 1 | p_switch |
| `P_SpawnDoorCloseIn30` | 1 | p_spec |
| `P_SpawnDoorRaiseIn5Mins` | 1 | p_spec |
| `T_VerticalDoor` | 2 | p_saveg (2) |
| `EV_DoDoor` | 16 | p_spec (10), p_switch (6) |

### `IdTech1\Doom\p_telept.pas` - 3 funzioni pubbliche, 21 chiamate

Per toglierla: i teletrasporti non sono thinker (#154, `P_ConfigureTeleport`): la geometria e le uscite sono di `IdTech1\Thinkers` (`TTeleportGeometry`, `TTeleportLineExit`, `TTeleportPlacement`); restano qui il giro dei thinker per trovare l'arrivo, `P_TeleportMove` e le scritture sul mobj e sul giocatore (campi diversi per gioco).

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `EV_SilentTeleport` | 6 | p_spec (4), p_switch (2) |
| `EV_Teleport` | 7 | p_spec (4), p_switch (2), udmf_telept |
| `EV_SilentLineTeleport` | 8 | p_spec (8) |

### `IdTech1\Base\r_colormaps.pas` - 6 funzioni pubbliche, 23 chiamate

**Non piu facciata (#135)**: e la cache delle colormap personalizzate del motore (lette dal renderer e da `p_saveg`); riceve preparatore e palette di base da `ComposeEngine`. **Valutata nella #159, lasciata**: `R_CustomColorMapForName` e chiamata da `p_saveg` di Doom e Strife (12 volte) e dalle linee colormap; sono le cache in zone memory del motore e i salvataggi, senza un oggetto a cui darle.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `R_ConfigureCustomColormaps` | 1 | DelphiDoom.Engine.Composition |
| `R_InitCustomColormaps` | 2 | r_main (2) |
| `R_ShutDownCustomColormaps` | 2 | r_main (2) |
| `R_RecalcColormaps` | 2 | r_main (2) |
| `R_CustomColorMapForName` | 16 | DelphiDoom.Engine.Level.ColormapLines (3), IdTech1\Doom\p_saveg (6), r_data, IdTech1\Strife\p_saveg (6) |

### `IdTech1\Strife\p_telept.pas` - 3 funzioni pubbliche, 24 chiamate

Per toglierla: i teletrasporti non sono thinker (#154, `P_ConfigureTeleport`): la geometria e le uscite sono di `IdTech1\Thinkers` (`TTeleportGeometry`, `TTeleportLineExit`, `TTeleportPlacement`); restano qui il giro dei thinker per trovare l'arrivo, `P_TeleportMove` e le scritture sul mobj e sul giocatore (campi diversi per gioco).

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `EV_SilentTeleport` | 6 | p_spec (4), p_switch (2) |
| `EV_SilentLineTeleport` | 8 | p_spec (8) |
| `EV_Teleport` | 10 | p_spec (7), p_switch (2), udmf_telept |

### `IdTech1\Base\udmf_doors.pas` - 3 funzioni pubbliche, 25 chiamate

Per toglierla: facciata delle porte a script (#152, Hexen e UDMF): `TDoorRunner` e `TDoorSpawner` di `IdTech1\Thinkers` con il profilo della famiglia UDMF; i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `EVH_VerticalDoor` | 6 | IdTech1\Hexen\p_spec (3), udmf_spec (3) |
| `TH_VerticalDoor` | 7 | IdTech1\Doom\p_saveg (2), IdTech1\Heretic\p_saveg (2), IdTech1\Hexen\sv_save, IdTech1\Strife\p_saveg (2) |
| `EVH_DoDoor` | 12 | IdTech1\Hexen\p_spec (4), DelphiDoom.Engine.Script.SectorSpecials (4), udmf_spec (4) |

### `IdTech1\Heretic\p_lights.pas` - 11 funzioni pubbliche, 28 chiamate

Per toglierla: facciata dei thinker delle luci (#149, P_ConfigureLights): il calcolo e di `IdTech1\Thinkers` (`TLightFireFlicker`, `TLightFlash`, `TLightStrobe`, `TLightGlow`); i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_SpawnFireFlicker` | 1 | p_spec |
| `P_SpawnLightFlash` | 1 | p_spec |
| `EV_StartLightStrobing` | 1 | p_spec |
| `P_SpawnGlowingLight` | 1 | p_spec |
| `T_StrobeFlash` | 2 | p_saveg (2) |
| `T_Glow` | 2 | p_saveg (2) |
| `T_LightFlash` | 2 | p_saveg (2) |
| `T_FireFlicker` | 2 | p_saveg (2) |
| `EV_TurnTagLightsOff` | 3 | DelphiDoom.Engine.Door.Thinker (2), p_spec |
| `P_SpawnStrobeFlash` | 5 | p_spec (5) |
| `EV_LightTurnOn` | 8 | DelphiDoom.Engine.Door.Thinker (2), p_spec (6) |

### `IdTech1\Base\r_translations.pas` - 5 funzioni pubbliche, 28 chiamate

**Valutata nella #159, lasciata**: `R_InitMobjTranslation` e `R_SetMobjBloodTranslation` sono chiamate dai `p_mobj`, `p_map`, `p_saveg`/`sv_save` dei giochi, da `p_common` e da `psi_game` (thinker, salvataggi, PascalScript): vanno con la fase dei thinker. Per toglierla: dalla #146 `R_GetTranslationTable` e le funzioni del sangue non esistono piu (il sangue e `TTranslationBlood`, statica; le tabelle dei PK3 passano dal file system PAK); restano `R_InitMobjTranslation` e `R_SetMobjBloodTranslation`: passare `ITranslationNames` a chi chiede le tabelle degli sprite.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `R_ConfigureTranslations` | 1 | DelphiDoom.Engine.Composition |
| `R_InitTranslations` | 2 | r_main (2) |
| `R_ShutDownTranslations` | 2 | r_main (2) |
| `R_InitMobjTranslation` | 10 | IdTech1\Doom\p_mobj, IdTech1\Doom\p_saveg, IdTech1\Heretic\p_mobj, IdTech1\Heretic\p_saveg, IdTech1\Hexen\p_mobj, IdTech1\Hexen\sv_save, psi_game, p_common, +2 altri |
| `R_SetMobjBloodTranslation` | 13 | IdTech1\Doom\p_map (3), IdTech1\Doom\p_mobj, IdTech1\Heretic\p_map, IdTech1\Heretic\p_mobj (2), IdTech1\Hexen\p_map, IdTech1\Hexen\p_mobj (2), IdTech1\Strife\p_enemy, IdTech1\Strife\p_map, +1 altri |

### `IdTech1\Base\udmf_plats.pas` - 5 funzioni pubbliche, 33 chiamate

Per toglierla: facciata delle piattaforme a script (#154, Hexen e UDMF): `TUdmfPlatMachine` di `IdTech1\Thinkers`; restano `hactiveplats` e la ricerca dei settori; i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `PH_RemoveActivePlat` | 1 | DelphiDoom.Engine.Plat.UdmfHost |
| `EVH_StopPlat` | 2 | IdTech1\Hexen\p_spec, udmf_spec |
| `PH_AddActivePlat` | 4 | IdTech1\Doom\p_saveg, IdTech1\Heretic\p_saveg, IdTech1\Hexen\sv_save, IdTech1\Strife\p_saveg |
| `TH_PlatRaise` | 8 | IdTech1\Doom\p_saveg (2), IdTech1\Heretic\p_saveg (2), IdTech1\Hexen\sv_save (2), IdTech1\Strife\p_saveg (2) |
| `EVH_DoPlat` | 18 | IdTech1\Hexen\p_spec (5), DelphiDoom.Engine.Script.SectorSpecials (8), udmf_spec (5) |

### `IdTech1\Hexen\d_main.pas` - 25 funzioni pubbliche, 37 chiamate

Per toglierla: ciclo principale di gioco: resta. Dalla #145 riceve console, rete, default e screenshot (`D_Configure*`); dalle #142-#144 anche livello, ACTORDEF e define di gioco (`D_ConfigureLevel`, `D_ConfigureActorDef`, `D_ConfigureGameDefines`). **#160**: i file di risposta (`@file`), le liste `wads_autoload`/`paks_autoload`, la parte dimensioni di `D_CheckCommonParams` e il ciclo delle cartelle di `D_IdentifyGameDirectories` sono classi (`IResponseFileExpander`, `TCommandLineFileList`, `IScreenSizeResolver`, `TPakGameDirectories`, date da `D_ConfigureStartup`); restano `D_AddFile` (una per gioco, con il GWA in OpenGL), `D_AddWADFiles/PAKFiles/DEHFiles`, `D_CmdAddPakFile`, `D_CheckCommonParams` (opzioni che scrivono i globali del gioco) e `D_DoomMain`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `D_AddFile` | 0 | - |
| `D_PageDrawer` | 0 | - |
| `D_FileInDoomPath` | 0 | - |
| `D_ProcessEvents` | 1 | DelphiDoom.Engine.Net.Services |
| `D_PostEvent` | 1 | DelphiDoom.Engine.Input.Sink |
| `D_PageTicker` | 1 | g_game |
| `D_AdvanceDemo` | 1 | g_demo |
| `D_Configure` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureIwad` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureGameDefines` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureActorDef` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureAutoLoad` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureConsole` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureNetGame` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureDefaults` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureScreenshot` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureLevel` | 1 | DelphiDoom.Engine.Composition |
| `D_DoAdvanceDemo` | 2 | DelphiDoom.Engine.Net.Game (2) |
| `D_DoomMain` | 2 | gl_main, i_main |
| `D_StartTitle` | 2 | g_game, m_menu |
| `D_ShutDown` | 2 | i_system (2) |
| `D_EngineVersion` | 3 | DelphiDoom.Engine.Configuration.Defaults (2), DelphiDoom.Engine.Net.Game |
| `D_Display` | 4 | DelphiDoom.Engine.Net.Game (4) |
| `D_Version` | 4 | DelphiDoom.Engine.TableExport.Settings, gl_main, i_main, i_startup |
| `D_VersionBuilt` | 4 | DelphiDoom.Engine.TableExport.Settings, gl_main, i_main, i_startup |

### `IdTech1\Heretic\d_main.pas` - 26 funzioni pubbliche, 38 chiamate

Per toglierla: ciclo principale di gioco: resta. Dalla #145 riceve console, rete, default e screenshot (`D_Configure*`); dalle #142-#144 anche livello, ACTORDEF e define di gioco (`D_ConfigureLevel`, `D_ConfigureActorDef`, `D_ConfigureGameDefines`). **#160**: i file di risposta (`@file`), le liste `wads_autoload`/`paks_autoload`, la parte dimensioni di `D_CheckCommonParams` e il ciclo delle cartelle di `D_IdentifyGameDirectories` sono classi (`IResponseFileExpander`, `TCommandLineFileList`, `IScreenSizeResolver`, `TPakGameDirectories`, date da `D_ConfigureStartup`); restano `D_AddFile` (una per gioco, con il GWA in OpenGL), `D_AddWADFiles/PAKFiles/DEHFiles`, `D_CmdAddPakFile`, `D_CheckCommonParams` (opzioni che scrivono i globali del gioco) e `D_DoomMain`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `D_AddFile` | 0 | - |
| `D_PageDrawer` | 0 | - |
| `D_FileInDoomPath` | 0 | - |
| `D_ProcessEvents` | 1 | DelphiDoom.Engine.Net.Services |
| `D_PostEvent` | 1 | DelphiDoom.Engine.Input.Sink |
| `D_PageTicker` | 1 | g_game |
| `D_AdvanceDemo` | 1 | g_game |
| `D_Configure` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureIwad` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureGameDefines` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureActorDef` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureAutoLoad` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureConsole` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureNetGame` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureDefaults` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureScreenshot` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureEndoom` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureLevel` | 1 | DelphiDoom.Engine.Composition |
| `D_DoAdvanceDemo` | 2 | DelphiDoom.Engine.Net.Game (2) |
| `D_DoomMain` | 2 | gl_main, i_main |
| `D_StartTitle` | 2 | g_game, m_menu |
| `D_ShutDown` | 2 | i_system (2) |
| `D_EngineVersion` | 3 | DelphiDoom.Engine.Configuration.Defaults (2), DelphiDoom.Engine.Net.Game |
| `D_Display` | 4 | DelphiDoom.Engine.Net.Game (4) |
| `D_Version` | 4 | DelphiDoom.Engine.TableExport.Settings, gl_main, i_main, i_startup |
| `D_VersionBuilt` | 4 | DelphiDoom.Engine.TableExport.Settings, gl_main, i_main, i_startup |

### `IdTech1\Doom\d_main.pas` - 26 funzioni pubbliche, 38 chiamate

Per toglierla: ciclo principale di gioco: resta. Dalla #145 riceve console, rete, default e screenshot (`D_Configure*`); dalle #142-#144 anche livello, ACTORDEF e define di gioco (`D_ConfigureLevel`, `D_ConfigureActorDef`, `D_ConfigureGameDefines`). **#160**: i file di risposta (`@file`), le liste `wads_autoload`/`paks_autoload`, la parte dimensioni di `D_CheckCommonParams` e il ciclo delle cartelle di `D_IdentifyGameDirectories` sono classi (`IResponseFileExpander`, `TCommandLineFileList`, `IScreenSizeResolver`, `TPakGameDirectories`, date da `D_ConfigureStartup`); restano `D_AddFile` (una per gioco, con il GWA in OpenGL), `D_AddWADFiles/PAKFiles/DEHFiles`, `D_CmdAddPakFile`, `D_CheckCommonParams` (opzioni che scrivono i globali del gioco) e `D_DoomMain`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `D_AddFile` | 0 | - |
| `D_PageDrawer` | 0 | - |
| `D_FileInDoomPath` | 0 | - |
| `D_ProcessEvents` | 1 | DelphiDoom.Engine.Net.Services |
| `D_PostEvent` | 1 | DelphiDoom.Engine.Input.Sink |
| `D_PageTicker` | 1 | g_game |
| `D_AdvanceDemo` | 1 | g_game |
| `D_Configure` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureIwad` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureGameDefines` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureActorDef` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureAutoLoad` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureConsole` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureNetGame` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureDefaults` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureScreenshot` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureEndoom` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureLevel` | 1 | DelphiDoom.Engine.Composition |
| `D_DoAdvanceDemo` | 2 | DelphiDoom.Engine.Net.Game (2) |
| `D_DoomMain` | 2 | gl_main, i_main |
| `D_StartTitle` | 2 | g_game, m_menu |
| `D_ShutDown` | 2 | i_system (2) |
| `D_EngineVersion` | 3 | DelphiDoom.Engine.Configuration.Defaults (2), DelphiDoom.Engine.Net.Game |
| `D_Display` | 4 | DelphiDoom.Engine.Net.Game (4) |
| `D_Version` | 4 | DelphiDoom.Engine.TableExport.Settings, gl_main, i_main, i_startup |
| `D_VersionBuilt` | 4 | DelphiDoom.Engine.TableExport.Settings, gl_main, i_main, i_startup |

### `IdTech1\Doom\p_plats.pas` - 6 funzioni pubbliche, 39 chiamate

Per toglierla: facciata delle piattaforme (#154, `P_ConfigurePlats`): il tic e i tipi sono di `IdTech1\Thinkers` (`TPlatMachine`); restano le liste `activeplats` e la ricerca dei settori; i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_ActivateInStasis` | 1 | p_genlin |
| `P_RemoveActivePlat` | 1 | DelphiDoom.Engine.Plat.Host |
| `P_AddActivePlat` | 2 | p_genlin, p_saveg |
| `T_PlatRaise` | 4 | p_doors, p_genlin, p_saveg (2) |
| `EV_StopPlat` | 4 | p_spec (2), p_switch (2) |
| `EV_DoPlat` | 27 | p_spec (14), p_switch (13) |

### `IdTech1\Strife\p_lights.pas` - 11 funzioni pubbliche, 40 chiamate

Per toglierla: facciata dei thinker delle luci (#149, P_ConfigureLights): il calcolo e di `IdTech1\Thinkers` (`TLightFireFlicker`, `TLightFlash`, `TLightStrobe`, `TLightGlow`); i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_SpawnFireFlicker` | 1 | p_spec |
| `P_SpawnLightFlash` | 1 | p_spec |
| `P_SpawnGlowingLight` | 1 | p_spec |
| `T_StrobeFlash` | 2 | p_saveg (2) |
| `T_Glow` | 2 | p_saveg (2) |
| `T_LightFlash` | 2 | p_saveg (2) |
| `T_FireFlicker` | 2 | p_saveg (2) |
| `EV_StartLightStrobing` | 4 | p_spec (2), p_switch (2) |
| `P_SpawnStrobeFlash` | 5 | p_spec (5) |
| `EV_TurnTagLightsOff` | 6 | DelphiDoom.Engine.Door.Thinker (2), p_spec (2), p_switch (2) |
| `EV_LightTurnOn` | 14 | DelphiDoom.Engine.Door.Thinker (2), p_spec (6), p_switch (6) |

### `IdTech1\Strife\d_main.pas` - 26 funzioni pubbliche, 40 chiamate

Per toglierla: ciclo principale di gioco: resta. Dalla #145 riceve console, rete, default e screenshot (`D_Configure*`); dalle #142-#144 anche livello, ACTORDEF e define di gioco (`D_ConfigureLevel`, `D_ConfigureActorDef`, `D_ConfigureGameDefines`). **#160**: i file di risposta (`@file`), le liste `wads_autoload`/`paks_autoload`, la parte dimensioni di `D_CheckCommonParams` e il ciclo delle cartelle di `D_IdentifyGameDirectories` sono classi (`IResponseFileExpander`, `TCommandLineFileList`, `IScreenSizeResolver`, `TPakGameDirectories`, date da `D_ConfigureStartup`); restano `D_AddFile` (una per gioco, con il GWA in OpenGL), `D_AddWADFiles/PAKFiles/DEHFiles`, `D_CmdAddPakFile`, `D_CheckCommonParams` (opzioni che scrivono i globali del gioco) e `D_DoomMain`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `D_AddFile` | 0 | - |
| `D_PageDrawer` | 0 | - |
| `D_FileInDoomPath` | 0 | - |
| `D_ProcessEvents` | 1 | DelphiDoom.Engine.Net.Services |
| `D_PostEvent` | 1 | DelphiDoom.Engine.Input.Sink |
| `D_AdvanceDemo` | 1 | g_game |
| `D_Configure` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureIwad` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureGameDefines` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureActorDef` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureAutoLoad` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureConsole` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureNetGame` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureDefaults` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureScreenshot` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureEndoom` | 1 | DelphiDoom.Engine.Composition |
| `D_ConfigureLevel` | 1 | DelphiDoom.Engine.Composition |
| `D_DoAdvanceDemo` | 2 | DelphiDoom.Engine.Net.Game (2) |
| `D_DoomMain` | 2 | gl_main, i_main |
| `D_PageTicker` | 2 | g_game (2) |
| `D_ShutDown` | 2 | i_system (2) |
| `D_StartTitle` | 3 | f_finale, g_game, m_menu |
| `D_EngineVersion` | 3 | DelphiDoom.Engine.Configuration.Defaults (2), DelphiDoom.Engine.Net.Game |
| `D_Display` | 4 | DelphiDoom.Engine.Net.Game (4) |
| `D_Version` | 4 | DelphiDoom.Engine.TableExport.Settings, gl_main, i_main, i_startup |
| `D_VersionBuilt` | 4 | DelphiDoom.Engine.TableExport.Settings, gl_main, i_main, i_startup |

### `IdTech1\Doom\p_lights.pas` - 11 funzioni pubbliche, 40 chiamate

Per toglierla: facciata dei thinker delle luci (#149, P_ConfigureLights): il calcolo e di `IdTech1\Thinkers` (`TLightFireFlicker`, `TLightFlash`, `TLightStrobe`, `TLightGlow`); i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_SpawnFireFlicker` | 1 | p_spec |
| `P_SpawnLightFlash` | 1 | p_spec |
| `P_SpawnGlowingLight` | 1 | p_spec |
| `T_StrobeFlash` | 2 | p_saveg (2) |
| `T_Glow` | 2 | p_saveg (2) |
| `T_LightFlash` | 2 | p_saveg (2) |
| `T_FireFlicker` | 2 | p_saveg (2) |
| `EV_StartLightStrobing` | 4 | p_spec (2), p_switch (2) |
| `P_SpawnStrobeFlash` | 5 | p_spec (5) |
| `EV_TurnTagLightsOff` | 6 | DelphiDoom.Engine.Door.Thinker (2), p_spec (2), p_switch (2) |
| `EV_LightTurnOn` | 14 | DelphiDoom.Engine.Door.Thinker (2), p_spec (6), p_switch (6) |

### `IdTech1\Doom\p_doors.pas` - 6 funzioni pubbliche, 40 chiamate

Per toglierla: facciata delle porte verticali (#152, `P_ConfigureDoors`): il tic e i valori delle porte nuove sono di `IdTech1\Thinkers` (`TDoorRunner`, `TDoorSpawner`); restano qui la ricerca dei settori, le chiavi e i messaggi (dipendono da `player_t`); i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `EV_VerticalDoor` | 1 | p_switch |
| `P_SpawnDoorCloseIn30` | 1 | p_spec |
| `P_SpawnDoorRaiseIn5Mins` | 1 | p_spec |
| `EV_DoLockedDoor` | 2 | p_switch (2) |
| `T_VerticalDoor` | 4 | p_genlin (2), p_saveg (2) |
| `EV_DoDoor` | 31 | p_enemy (2), p_spec (15), p_switch (14) |

### `IdTech1\Strife\p_plats.pas` - 6 funzioni pubbliche, 42 chiamate

Per toglierla: facciata delle piattaforme (#154, `P_ConfigurePlats`): il tic e i tipi sono di `IdTech1\Thinkers` (`TPlatMachine`); restano le liste `activeplats` e la ricerca dei settori; i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_ActivateInStasis` | 1 | p_genlin |
| `P_RemoveActivePlat` | 1 | DelphiDoom.Engine.Plat.Host |
| `P_AddActivePlat` | 2 | p_genlin, p_saveg |
| `T_PlatRaise` | 3 | p_genlin, p_saveg (2) |
| `EV_StopPlat` | 4 | p_spec (2), p_switch (2) |
| `EV_DoPlat` | 31 | p_spec (14), p_switch (17) |

### `IdTech1\Base\udmf_lights.pas` - 5 funzioni pubbliche, 44 chiamate

Per toglierla: facciata degli special a script delle luci (#149, Hexen e UDMF): `TLightScripted`, `TLightPhase` e `TLightSequence` di `IdTech1\Thinkers`; i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_SpawnPhasedLight` | 2 | DelphiDoom.Engine.Light.PhaseSpawner, IdTech1\Hexen\p_spec |
| `P_SpawnLightSequence` | 4 | IdTech1\Doom\p_spec, IdTech1\Heretic\p_spec, IdTech1\Hexen\p_spec, IdTech1\Strife\p_spec |
| `TH_Light` | 7 | IdTech1\Doom\p_saveg (2), IdTech1\Heretic\p_saveg (2), IdTech1\Hexen\sv_save, IdTech1\Strife\p_saveg (2) |
| `TH_Phase` | 7 | IdTech1\Doom\p_saveg (2), IdTech1\Heretic\p_saveg (2), IdTech1\Hexen\sv_save, IdTech1\Strife\p_saveg (2) |
| `EVH_SpawnLight` | 24 | IdTech1\Hexen\p_spec (7), DelphiDoom.Engine.Script.SectorSpecials (10), udmf_spec (7) |

### `IdTech1\Base\udmf_ceilng.pas` - 4 funzioni pubbliche, 44 chiamate

Per toglierla: soffitti a script: non migrati (#153 ha portato a classi solo il passo); i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `EVH_CeilingCrushStop` | 3 | IdTech1\Hexen\p_spec, DelphiDoom.Engine.Script.SectorSpecials, udmf_spec |
| `PH_AddActiveCeiling` | 4 | IdTech1\Doom\p_saveg, IdTech1\Heretic\p_saveg, IdTech1\Hexen\sv_save, IdTech1\Strife\p_saveg |
| `TH_MoveCeiling` | 8 | IdTech1\Doom\p_saveg (2), IdTech1\Heretic\p_saveg (2), IdTech1\Hexen\sv_save (2), IdTech1\Strife\p_saveg (2) |
| `EVH_DoCeiling` | 29 | IdTech1\Hexen\p_spec (6), DelphiDoom.Engine.Script.SectorSpecials (15), udmf_floor (2), udmf_spec (6) |

### `IdTech1\Strife\p_ceilng.pas` - 5 funzioni pubbliche, 45 chiamate

Per toglierla: soffitti: non migrati (#153 ha portato a classi solo il passo, `TPlaneMover`): `T_MoveCeiling` e `EV_DoCeiling` intrecciano suoni, special ed enum per gioco e chiamano `T_MovePlane`; i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_ActivateInStasisCeiling` | 1 | p_genlin |
| `P_AddActiveCeiling` | 3 | p_genlin (2), p_saveg |
| `T_MoveCeiling` | 4 | p_genlin (2), p_saveg (2) |
| `EV_CeilingCrushStop` | 4 | p_spec (2), p_switch (2) |
| `EV_DoCeiling` | 33 | p_spec (16), p_switch (17) |

### `IdTech1\Doom\p_ceilng.pas` - 5 funzioni pubbliche, 45 chiamate

Per toglierla: soffitti: non migrati (#153 ha portato a classi solo il passo, `TPlaneMover`): `T_MoveCeiling` e `EV_DoCeiling` intrecciano suoni, special ed enum per gioco e chiamano `T_MovePlane`; i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_ActivateInStasisCeiling` | 1 | p_genlin |
| `P_AddActiveCeiling` | 3 | p_genlin (2), p_saveg |
| `T_MoveCeiling` | 4 | p_genlin (2), p_saveg (2) |
| `EV_CeilingCrushStop` | 4 | p_spec (2), p_switch (2) |
| `EV_DoCeiling` | 33 | p_spec (17), p_switch (16) |

### `IdTech1\Heretic\p_floor.pas` - 4 funzioni pubbliche, 47 chiamate

Per toglierla: facciata dei pavimenti (#153, `P_ConfigurePlanes`): `T_MovePlane` chiama `TPlaneMover` di `IdTech1\Thinkers`; `T_MoveFloor`, `EV_DoFloor`, scale, donut e ascensori intrecciano suoni, special ed enum per gioco e restano qui (non migrati); i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `T_MovePlane` | 4 | DelphiDoom.Engine.Door.Host, DelphiDoom.Engine.Plat.Host, p_ceilng (2) |
| `T_MoveFloor` | 4 | p_saveg (2), p_spec (2) |
| `EV_BuildStairs` | 4 | p_spec (2), p_switch (2) |
| `EV_DoFloor` | 35 | p_enemy (3), p_spec (20), p_switch (12) |

### `IdTech1\Base\am_map.pas` - 8 funzioni pubbliche, 51 chiamate

**Non piu facciata (#145)**: le funzioni che passavano il modello (`FTOM`, `CXMTOF`, `CYMTOF`, `M_ZOOMIN`, `M_ZOOMOUT`, `AM_rotate`, `AM_GetWindow`) non esistono piu: `am_map` e `am_textured` chiamano `IAutomapView`, `TAutomapTransform` e `TAutomapRotation`. Resta il disegno dell'automap (per fotogramma) con i suoi tasti, che riceve il modello da `AM_Configure`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `AM_Configure` | 1 | DelphiDoom.Engine.Composition |
| `AM_Start` | 2 | gl_main, v_displaymode |
| `AM_Responder` | 4 | IdTech1\Doom\g_game, IdTech1\Heretic\g_game, IdTech1\Hexen\g_game, IdTech1\Strife\g_game |
| `AM_Ticker` | 4 | IdTech1\Doom\g_game, IdTech1\Heretic\g_game, IdTech1\Hexen\g_game, IdTech1\Strife\g_game |
| `AM_Init` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `AM_ShutDown` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `AM_Drawer` | 12 | IdTech1\Doom\d_main (3), IdTech1\Heretic\d_main (3), IdTech1\Hexen\d_main (3), IdTech1\Strife\d_main (3) |
| `AM_Stop` | 12 | IdTech1\Doom\g_game, IdTech1\Doom\p_inter, gl_main, IdTech1\Heretic\g_game, IdTech1\Heretic\in_stuff, IdTech1\Heretic\p_inter, IdTech1\Hexen\g_game, IdTech1\Hexen\in_stuff, +4 altri |

### `IdTech1\Base\r_draw.pas` - 10 funzioni pubbliche, 60 chiamate

Per toglierla: renderer software: resta.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `R_InitBuffer` | 1 | r_main |
| `R_InitTranslationTables` | 1 | r_main |
| `R_FillBackStatusbar` | 1 | v_video |
| `R_ConfigurePlayerTranslations` | 3 | DelphiDoom.Engine.Composition (3) |
| `R_DrawDiskBusy` | 4 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `R_VideoBlanc` | 5 | IdTech1\Doom\st_stuff (2), IdTech1\Strife\st_stuff (3) |
| `R_VideoErase` | 6 | hu_lib (6) |
| `R_DrawViewBorder` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `R_FillBackScreen` | 14 | IdTech1\Doom\d_main (2), IdTech1\Doom\g_game (2), IdTech1\Heretic\d_main (2), IdTech1\Heretic\g_game (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2), IdTech1\Strife\g_game (2) |
| `R_PlayerViewBlanc` | 17 | IdTech1\Doom\d_main (4), IdTech1\Heretic\d_main (4), IdTech1\Hexen\d_main (4), r_camera, IdTech1\Strife\d_main (4) |

### `IdTech1\Base\w_pak.pas` - 11 funzioni pubbliche, 67 chiamate

Per toglierla: dalla #146 e la vecchia API procedurale sopra `TPakFileSystem` (`IPakFileSystem`, creata da `ComposePak`); `PAK_AddDirectory` e `PAK_GetMatchingEntries` non esistono piu e `PAK_GetGlobalHash` non ha piu chiamanti. Restano i chiamanti `PAK_*` di `d_main`, degli script e dei lettori di testi: passare `IPakFileSystem` ai moduli.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `PAK_Configure` | 1 | DelphiDoom.Engine.Composition |
| `PAK_FileNameIterator` | 1 | s_pk3sounds |
| `PAK_ReadAllFilesAsString` | 2 | DelphiDoom.Engine.ActorDef.Hooks, DelphiDoom.Engine.Scanner.IncludeSource |
| `PAK_GetDirectoryListFromString` | 4 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `PAK_LoadPendingPaks` | 4 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `PAK_ReadFileAsString` | 6 | DelphiDoom.Engine.ActorDef.Hooks (2), DelphiDoom.Engine.Scanner.IncludeSource, ps_import, ps_main (2) |
| `PAK_InitFileSystem` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `PAK_ShutDown` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `PAK_StringIterator` | 9 | deh_base (3), DelphiDoom.Engine.ActorDef.Lumps, DelphiDoom.Engine.MapInfo.TextSource, gl_models (2), vx_base (2) |
| `PAK_AddFile` | 24 | IdTech1\Doom\d_main (6), IdTech1\Heretic\d_main (6), IdTech1\Hexen\d_main (6), IdTech1\Strife\d_main (6) |

### `IdTech1\Base\i_video.pas` - 10 funzioni pubbliche, 73 chiamate

Per toglierla: DirectDraw/blit legati a `screens[]` e al renderer (#41, #42); resta finche non c'e una superficie astratta.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `I_ConfigureDisplayModes` | 1 | DelphiDoom.Engine.Composition |
| `I_BlitBuffer` | 1 | r_main |
| `I_SetPalette64` | 1 | r_main |
| `I_InitGraphics` | 5 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main, v_displaymode |
| `I_ShutDownGraphics` | 5 | gl_main (2), i_system (2), v_displaymode |
| `I_FinishUpdate` | 6 | IdTech1\Doom\d_main, gl_main (2), IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `IV_SetPalette` | - | **tolta (#252, fetta 4)**: era `I_SetPalette` seguita da `V_SetPalette`; i sette chiamanti di Doom e Strife chiamano `TVideoRoutines.V_SetDisplayPalette` (strategia `IEngineRendererPalette`) e `V_SetPalette`. Anche le chiamate a `I_SetPalette` dei moduli di gioco (`d_main`, `m_menu`, `st_stuff`, `sb_bar`, `f_finale`, `in_stuff`, regole di Hexen) e a `I_ReadScreen32` di `f_wipe` passano ora per le strategie della fetta 4 (`docs\EXE_UNICO.md` par. 3.4): i conteggi di questa tabella non sono stati rigenerati |
| `I_ReadScreen32` | 8 | DelphiDoom.Engine.Screenshot.Service, f_wipe (2), gl_main (2), r_main, IdTech1\Strife\f_fade (2) |
| `I_ChangeFullScreen` | 10 | c_utils, IdTech1\Doom\m_menu (2), IdTech1\Heretic\m_menu (2), IdTech1\Hexen\m_menu (2), r_hires, IdTech1\Strife\m_menu (2) |
| `I_SetPalette` | 29 | DelphiDoom.Engine.Video.Screens, IdTech1\Doom\d_main, IdTech1\Doom\m_menu, IdTech1\Doom\st_stuff (2), gl_main (2), IdTech1\Heretic\d_main, IdTech1\Heretic\f_finale (2), IdTech1\Heretic\in_stuff, +12 altri |

### `IdTech1\Base\p_acs.pas` - 14 funzioni pubbliche, 75 chiamate

Per toglierla: l'interprete ACS lavora sullo stato del gioco; servirebbe un `IAcsHost` completo (gia in parte) e togliere i globali `ACS*`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_CheckACSStore` | 1 | IdTech1\Hexen\sv_save |
| `P_ConfigureAcs` | 1 | DelphiDoom.Engine.Composition |
| `P_SuspendACS` | 2 | IdTech1\Hexen\p_spec, udmf_spec |
| `P_TerminateACS` | 2 | IdTech1\Hexen\p_spec, udmf_spec |
| `P_StartLockedACS` | 2 | IdTech1\Hexen\p_spec, udmf_spec |
| `P_LoadACScripts` | 2 | DelphiDoom.Engine.Level.Loader (2) |
| `P_PolyobjFinished` | 4 | po_man (4) |
| `P_ACSInitNewGame` | 4 | IdTech1\Doom\g_game, IdTech1\Heretic\g_game, IdTech1\Hexen\g_game, IdTech1\Strife\g_game |
| `TH_InterpretACS` | 8 | DelphiDoom.Engine.Acs.Host, IdTech1\Doom\p_saveg (2), IdTech1\Heretic\p_saveg (2), IdTech1\Hexen\sv_save, IdTech1\Strife\p_saveg (2) |
| `P_ACSInit` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `P_ACSShutDown` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `P_TagFinished` | 9 | udmf_ceilng (2), udmf_doors, udmf_floor (4), udmf_plats (2) |
| `P_StartACS` | 12 | IdTech1\Hexen\p_enemy (7), IdTech1\Hexen\p_inter, IdTech1\Hexen\p_map (2), IdTech1\Hexen\p_spec, udmf_spec [test: 1] |
| `P_ACSMachine` | 12 | IdTech1\Hexen\sv_save (12) |

### `IdTech1\Strife\p_doors.pas` - 11 funzioni pubbliche, 76 chiamate

Per toglierla: facciata delle porte verticali (#152, `P_ConfigureDoors`): il tic e i valori delle porte nuove sono di `IdTech1\Thinkers` (`TDoorRunner`, `TDoorSpawner`); restano qui la ricerca dei settori, le chiavi e i messaggi (dipendono da `player_t`); i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `EV_VerticalDoor` | 1 | p_switch |
| `EV_SlidingDoor` | 1 | p_switch |
| `P_SpawnDoorCloseIn30` | 1 | p_spec |
| `P_SpawnDoorRaiseIn5Mins` | 1 | p_spec |
| `P_InitSlidingDoorFrames` | 1 | p_spec |
| `T_SlidingDoor` | 1 | p_saveg |
| `EV_ClearForceFields` | 2 | p_spec, p_switch |
| `EV_RemoteSlidingDoor` | 2 | p_switch (2) |
| `T_VerticalDoor` | 5 | p_genlin (2), p_saveg (3) |
| `EV_DoLockedDoor` | 8 | p_switch (8) |
| `EV_DoDoor` | 53 | p_dialog (4), p_enemy (3), p_inter (4), p_spec (23), p_switch (19) |

### `IdTech1\Base\udmf_floor.pas` - 11 funzioni pubbliche, 101 chiamate

Per toglierla: `TH_MovePlane` e `TH_FloorWaggle` chiamano `TPlaneMover` e `TPlaneWaggle` (#153); `EVH_DoFloor`, scale, pilastri e `TH_MoveFloor` non sono migrati; i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `EVH_OpenPillar` | 3 | IdTech1\Hexen\p_spec, DelphiDoom.Engine.Script.SectorSpecials, udmf_spec |
| `EVH_FloorCrushStop` | 3 | IdTech1\Hexen\p_spec, DelphiDoom.Engine.Script.SectorSpecials, udmf_spec |
| `EVH_StartFloorWaggle` | 3 | IdTech1\Hexen\p_spec, DelphiDoom.Engine.Script.SectorSpecials, udmf_spec |
| `TH_MovePlane` | 4 | DelphiDoom.Engine.Door.Host, DelphiDoom.Engine.Plat.UdmfHost, udmf_ceilng (2) |
| `EVH_BuildPillar` | 6 | IdTech1\Hexen\p_spec (2), DelphiDoom.Engine.Script.SectorSpecials (2), udmf_spec (2) |
| `EVH_DoFloorAndCeiling` | 6 | IdTech1\Hexen\p_spec (2), DelphiDoom.Engine.Script.SectorSpecials (2), udmf_spec (2) |
| `TH_MoveFloor` | 7 | IdTech1\Doom\p_saveg (2), IdTech1\Heretic\p_saveg (2), IdTech1\Hexen\sv_save, IdTech1\Strife\p_saveg (2) |
| `TH_BuildPillar` | 7 | IdTech1\Doom\p_saveg (2), IdTech1\Heretic\p_saveg (2), IdTech1\Hexen\sv_save, IdTech1\Strife\p_saveg (2) |
| `TH_FloorWaggle` | 7 | IdTech1\Doom\p_saveg (2), IdTech1\Heretic\p_saveg (2), IdTech1\Hexen\sv_save, IdTech1\Strife\p_saveg (2) |
| `EVH_BuildStairs` | 8 | IdTech1\Hexen\p_spec (4), udmf_spec (4) |
| `EVH_DoFloor` | 47 | IdTech1\Hexen\p_enemy (2), IdTech1\Hexen\p_spec (12), DelphiDoom.Engine.Script.SectorSpecials (21), udmf_spec (12) |

### `IdTech1\Doom\p_floor.pas` - 8 funzioni pubbliche, 104 chiamate

Per toglierla: facciata dei pavimenti (#153, `P_ConfigurePlanes`): `T_MovePlane` chiama `TPlaneMover` di `IdTech1\Thinkers`; `T_MoveFloor`, `EV_DoFloor`, scale, donut e ascensori intrecciano suoni, special ed enum per gioco e restano qui (non migrati); i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `T_MoveElevator` | 2 | p_saveg (2) |
| `T_MovePlane` | 4 | DelphiDoom.Engine.Door.Host, DelphiDoom.Engine.Plat.Host, p_ceilng (2) |
| `EV_DoDonut` | 4 | p_spec (2), p_switch (2) |
| `T_MoveFloor` | 5 | p_genlin (3), p_saveg (2) |
| `EV_BuildStairs` | 8 | p_spec (4), p_switch (4) |
| `EV_DoChange` | 8 | p_spec (4), p_switch (4) |
| `EV_DoElevator` | 12 | p_spec (6), p_switch (6) |
| `EV_DoFloor` | 61 | p_enemy (4), p_spec (29), p_switch (28) |

### `IdTech1\Base\udmf_spec.pas` - 12 funzioni pubbliche, 117 chiamate

Per toglierla: gli esecutori `EVH_*` dei thinker non si possono astrarre (savegame): resta.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `P_LineToArgs` | 0 | - |
| `P_ArgsToLine` | 0 | - |
| `P_ConfigureLineSpecials` | 1 | DelphiDoom.Engine.Composition |
| `P_ForceLightning` | 5 | IdTech1\Hexen\p_anim (2), IdTech1\Hexen\p_spec, DelphiDoom.Engine.Script.SectorSpecials (2) |
| `P_LightningFlash` | 5 | IdTech1\Doom\p_spec, IdTech1\Heretic\p_spec, IdTech1\Hexen\p_anim (2), IdTech1\Strife\p_spec |
| `P_InitLightning` | 6 | IdTech1\Doom\DelphiDoom.Engine.Level.DoomRules, IdTech1\Heretic\DelphiDoom.Engine.Level.HereticRules, IdTech1\Hexen\DelphiDoom.Engine.Level.HexenRules, IdTech1\Hexen\p_anim (2), IdTech1\Strife\DelphiDoom.Engine.Level.StrifeRules |
| `P_FindSectorFromTag2` | 7 | DelphiDoom.Engine.Acs.Host (2), IdTech1\Hexen\p_spec (3), udmf_lights, udmf_plats |
| `P_FindLine` | 8 | DelphiDoom.Engine.Acs.Host (6), IdTech1\Hexen\p_spec (2) |
| `P_FindSectorFromTag` | 12 | IdTech1\Hexen\p_spec (3), udmf_ceilng, udmf_doors, udmf_floor (7) |
| `P_ExecuteLineSpecial` | 12 | DelphiDoom.Engine.Acs.Host, IdTech1\Hexen\p_enemy, IdTech1\Hexen\p_inter (6), IdTech1\Hexen\p_spec (3), IdTech1\Hexen\p_user |
| `P_ExecuteActorSpecial` | 27 | IdTech1\Doom\p_inter (8), IdTech1\Heretic\p_inter (15), IdTech1\Strife\p_inter (4) |
| `P_ActivateLine` | 34 | IdTech1\Doom\p_enemy, IdTech1\Doom\p_map (7), IdTech1\Heretic\p_enemy, IdTech1\Heretic\p_map (7), IdTech1\Hexen\p_enemy, IdTech1\Hexen\p_map (7), IdTech1\Hexen\p_spec (2), IdTech1\Strife\p_enemy, +1 altri |

### `IdTech1\Strife\p_floor.pas` - 8 funzioni pubbliche, 121 chiamate

Per toglierla: facciata dei pavimenti (#153, `P_ConfigurePlanes`): `T_MovePlane` chiama `TPlaneMover` di `IdTech1\Thinkers`; `T_MoveFloor`, `EV_DoFloor`, scale, donut e ascensori intrecciano suoni, special ed enum per gioco e restano qui (non migrati); i thinker restano record nella zone memory con il puntatore a funzione salvato grezzo da `p_saveg`/`sv_save` (il formato dei salvataggi non puo cambiare): non si portano a classi.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `T_MoveElevator` | 2 | p_saveg (2) |
| `EV_DoDonut` | 4 | p_spec (2), p_switch (2) |
| `T_MoveFloor` | 5 | p_genlin (3), p_saveg (2) |
| `T_MovePlane` | 8 | DelphiDoom.Engine.Door.Host, DelphiDoom.Engine.Plat.Host, p_ceilng (2), p_doors (4) |
| `EV_DoChange` | 8 | p_spec (4), p_switch (4) |
| `EV_BuildStairs` | 11 | p_spec (5), p_switch (6) |
| `EV_DoElevator` | 12 | p_spec (6), p_switch (6) |
| `EV_DoFloor` | 71 | p_enemy (5), p_inter, p_spec (33), p_switch (32) |

### `IdTech1\Strife\deh_main.pas` - 3 funzioni pubbliche, 164 chiamate

Vedi `IdTech1\Hexen\deh_main.pas` (#159, lasciata). Per toglierla: dalla #144 la patch la applica `TEngineDehackedApplier` (una classe per gioco, `DelphiDoom.Engine.Dehacked.Applier`) e `DEH_Parse` e `DEH_Configure` non esistono piu; restano le tabelle dei nomi (`DEH_Init`/`DEH_ShutDown`) e le azioni.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `DEH_ShutDown` | 3 | dd_compiler, d_main (2) |
| `DEH_Init` | 7 | dd_compiler, deh_base (3), DelphiDoom.Engine.Dehacked.Applier, d_main (2) |
| `DEH_GetString` | 154 | d_check (4), d_main (19), f_finale (42), g_game, m_menu (5), p_dialog (11), p_doors (41), p_enemy (3), +5 altri |

### `IdTech1\Base\r_precalc.pas` - 5 funzioni pubbliche, 182 chiamate

Per toglierla: tabelle del renderer: resta.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `R_ConfigurePrecalc` | 1 | DelphiDoom.Engine.Composition |
| `R_InitPrecalc` | 2 | r_main (2) |
| `R_ShutDownPrecalc` | 2 | r_main (2) |
| `R_GetFogPrecalc32Tables` | 48 | IdTech1\Hexen\r_col_fog (3), IdTech1\Hexen\r_col_ms_fog (4), IdTech1\Hexen\r_span32_fog, IdTech1\Hexen\r_span32_fog_ripple, r_tallcolumn (3), R_Wall32_BatchFuncs (36) |
| `R_GetPrecalc32Tables` | 129 | r_batchcolumn (2), r_colorcolumn (9), r_column (4), r_col_ms (6), R_DrawColorColumnHi_bc (60), r_flat32, r_flat32_ripple, r_span32, +5 altri |

### `IdTech1\Base\m_cheat.pas` - 3 funzioni pubbliche, 185 chiamate

Per toglierla: i giochi chiamano `cht_CheckCheat` per ogni cheat: servirebbe la `TCheatTable` della libreria e una tabella per gioco. **#185 fetta 1c**: `get_cheatseq_string` chiama `TCheatSequenceReader.FromChars`/`FromString` di `Framework\Base\Console` (una sequenza senza `$FF` ora e' `I_Error`: prima si leggeva oltre la fine); `cht_CheckCheat`/`cht_GetParam` erano gia' sopra `TCheatSequence`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `cht_CheckCheat` | 4 | IdTech1\Doom\st_stuff, IdTech1\Heretic\sb_bar, IdTech1\Hexen\sb_bar, IdTech1\Strife\st_stuff |
| `cht_GetParam` | 9 | IdTech1\Doom\st_stuff (2), IdTech1\Heretic\sb_bar (2), IdTech1\Hexen\sb_bar (2), IdTech1\Strife\st_stuff (3) |
| `get_cheatseq_string` | 172 | am_map (2), IdTech1\Doom\st_stuff (34), IdTech1\Heretic\sb_bar (44), IdTech1\Hexen\sb_bar (50), IdTech1\Strife\st_stuff (42) |

### `IdTech1\Base\mt_utils.pas` - 18 funzioni pubbliche, 207 chiamate

**Facciata (#185, fetta 1e)**: dalla #148 i tre gruppi di thread sono `IWorkerPool` creati da `MT_Init`; ora il lavoro e' di `TWorkerJobRunner` (`MT_Execute*`, `MT_Iterate`), `TWorkerMemoryRunner` (`MT_ZeroMemory`, `MT_memset`, `MT_memseti`, `MT_memcpy`) e `TWorkerTaskScheduler` (i task) di `Framework\Base\Threading`, che `MT_Init` crea (`MT_ConfigureThreads(fabbrica, messaggi, primitive di memoria)`; adattatore `DelphiDoom.Engine.Threading.Services`). Le routine pubbliche hanno le firme di prima (anche i 6 overload di `MT_Execute` e `MT_Execute4/6/8/12/16`): ognuna e' una chiamata al runner. Restano i tipi `iterator_t`, `mt_range_t` e `NUMEXECTHREADS`. Chiamate per fotogramma o per blocco, mai per elemento.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `MT_ConfigureThreads` | 1 | DelphiDoom.Engine.Composition |
| `MT_memset` | 2 | am_map (2) |
| `MT_memseti` | 3 | am_map, psi_overlay (2) |
| `MT_WaitTask` | 4 | r_main (4) |
| `MT_WaitTasks` | 4 | DelphiDoom.Engine.Level.Loader (2), gl_main, v_displaymode |
| `MT_memcpy` | 6 | f_wipe, i_video, psi_overlay (2), r_cache_flats, IdTech1\Strife\f_fade |
| `MT_ScheduleTask` | 6 | r_main (6) |
| `MT_ExecutePendingTask` | 6 | r_main (6) |
| `MT_Execute12` | 7 | psi_overlay (2), r_flat32 (2), r_flat8 (2), r_sprite |
| `MT_Execute16` | 7 | psi_overlay (2), r_flat32 (2), r_flat8 (2), r_sprite |
| `MT_Init` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `MT_ShutDown` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `MT_Execute8` | 8 | psi_overlay (2), r_flat32 (2), r_flat8 (2), r_hires, r_sprite |
| `MT_Execute6` | 9 | psi_overlay (2), r_flat32 (2), r_flat8 (2), r_intrpl (2), r_sprite |
| `MT_Iterate` | 10 | r_pk3textures, r_softlights, v_video (8) |
| `MT_Execute4` | 12 | psi_overlay (2), r_flat32 (2), r_flat8 (2), r_hires, r_intrpl (2), r_sprite, r_voxels (2) |
| `MT_ZeroMemory` | 25 | IdTech1\Doom\d_main, IdTech1\Doom\m_menu (2), gl_main, gl_tex (3), IdTech1\Heretic\d_main, IdTech1\Heretic\in_stuff, IdTech1\Heretic\m_menu (2), IdTech1\Heretic\sb_bar, +9 altri |
| `MT_Execute` | 81 | i_video (5), psi_overlay (22), r_depthbuffer (2), r_flat32 (20), r_flat8 (20), r_sprite (10), r_trans8, IdTech1\Strife\f_fade |

### `IdTech1\Base\r_data.pas` - 24 funzioni pubbliche, 215 chiamate

Per toglierla: renderer: texture e lookup, percorso caldo; resta come facciata. `R_GenerateLookup` usa `IRendererTextureLookup` (#156, `R_ConfigureTextureLookup`); FLATINFO e le texture PK3 passano dal file system PAK (#146).

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `R_ConfigureTextureDefs` | 1 | DelphiDoom.Engine.Composition |
| `R_ConfigureFlatInfo` | 1 | DelphiDoom.Engine.Composition |
| `R_ConfigureColormaps` | 1 | DelphiDoom.Engine.Composition |
| `R_ConfigureComposite` | 1 | DelphiDoom.Engine.Composition |
| `R_ConfigureVoxelSprites` | 1 | DelphiDoom.Engine.Composition |
| `R_ConfigureNameHash` | 1 | DelphiDoom.Engine.Composition |
| `R_ConfigureTextureLookup` | 1 | DelphiDoom.Engine.Composition |
| `R_ChangeColormap` | 1 | IdTech1\Hexen\DelphiDoom.Engine.Level.HexenRules |
| `R_GetDSs` | 2 | r_plane, r_slopes |
| `R_InitData` | 2 | r_main (2) |
| `R_FreeMemory` | 2 | r_main (2) |
| `R_SafeFlatNumForName` | 2 | psi_game (2) |
| `R_NewFlatNumForLump` | 2 | IdTech1\Doom\p_spec, IdTech1\Strife\p_spec |
| `R_SetupLevel` | 2 | DelphiDoom.Engine.Level.Loader (2) |
| `R_PrecacheLevel` | 3 | DelphiDoom.Engine.Level.Loader (3) |
| `R_NameForSideTexture` | 13 | IdTech1\Doom\p_saveg (3), IdTech1\Heretic\p_saveg (3), IdTech1\Hexen\sv_save (3), psi_game, IdTech1\Strife\p_saveg (3) |
| `R_GetLumpForFlat` | 15 | am_textured (3), IdTech1\Doom\m_menu, gl_render (6), IdTech1\Heretic\m_menu, IdTech1\Hexen\m_menu, r_cache_flats, IdTech1\Strife\m_menu, v_video |
| `R_GetDCs` | 16 | r_3dfloors (8), r_plane (6), r_segs (2) |
| `R_CheckTextureNumForName` | 19 | DelphiDoom.Engine.Definitions.AnimCatalog, DelphiDoom.Engine.Definitions.TextureLookup, IdTech1\Doom\g_game (4), IdTech1\Doom\p_spec, IdTech1\Heretic\g_game, IdTech1\Heretic\p_spec, IdTech1\Hexen\p_anim, IdTech1\Hexen\p_mapinfo, +6 altri |
| `R_GetColumn` | 21 | IdTech1\Hexen\r_cache_sky1, IdTech1\Hexen\r_cache_sky1_dbl, IdTech1\Hexen\r_cache_sky2 (2), r_3dfloors (4), r_cache_walls (4), r_plane (3), R_RenderSegLoop8 (5), r_segs |
| `R_SafeTextureNumForName` | 27 | DelphiDoom.Engine.Level.ColormapLines (3), IdTech1\Doom\p_saveg (6), IdTech1\Heretic\p_saveg (6), IdTech1\Hexen\sv_save (6), IdTech1\Strife\p_saveg (6) |
| `R_TextureNumForName` | 40 | DelphiDoom.Engine.Acs.Host, DelphiDoom.Engine.Definitions.AnimDefsLoader, IdTech1\Doom\g_game (5), IdTech1\Doom\p_spec (2), IdTech1\Heretic\DelphiDoom.Engine.Level.HereticRules (3), IdTech1\Heretic\g_game (5), IdTech1\Heretic\p_spec (2), IdTech1\Heretic\p_switch (2), +6 altri |
| `R_FlatNumForName` | 41 | DelphiDoom.Engine.Acs.Host, DelphiDoom.Engine.Definitions.AnimDefsLoader, DelphiDoom.Engine.Level.MapReader (2), IdTech1\Doom\g_game, IdTech1\Doom\m_menu (2), IdTech1\Doom\p_saveg (4), IdTech1\Doom\p_spec (2), IdTech1\Heretic\g_game, +12 altri |

### `IdTech1\Base\r_main.pas` - 29 funzioni pubbliche, 282 chiamate

Per toglierla: renderer: resta. Dalla #145 riceve la rete (`R_ConfigureNetGame`) per i `NetUpdate` durante il disegno.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `R_ApplyColormap` | 1 | DelphiDoom.Engine.Console.Screen |
| `R_PointOnSideVanilla` | 1 | IdTech1\Doom\p_map |
| `R_PointInSubsectorClassic` | 1 | r_subsectors |
| `R_ConfigureLightTables` | 1 | DelphiDoom.Engine.Composition |
| `R_ConfigureMenuThumbnail` | 1 | DelphiDoom.Engine.Composition |
| `R_ConfigureDynamicLights` | 1 | DelphiDoom.Engine.Composition |
| `R_SetPalette64` | 1 | r_data |
| `R_ConfigureNetGame` | 1 | DelphiDoom.Engine.Composition |
| `R_PointOnSide` | 2 | r_bsp (2) |
| `R_PointOnLineSide` | 2 | p_bouncing (2) |
| `R_PointToDist` | 2 | ps_import (2) |
| `R_StOff` | 2 | IdTech1\Heretic\sb_bar, IdTech1\Hexen\sb_bar |
| `R_Ticker` | 2 | DelphiDoom.Engine.Net.Game (2) |
| `R_SetViewAngleOffset` | 3 | i_net (3) |
| `R_RenderPlayerView` | 4 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `R_FullStOn` | 4 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\sb_bar, IdTech1\Strife\d_main |
| `R_SetRenderingFunctions` | 5 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, r_data, IdTech1\Strife\d_main |
| `R_PointToAngleEx` | 7 | r_bsp (6), r_voxels |
| `R_PointToAngle` | 8 | ps_import (2), r_bsp (2), r_softlights, r_things (3) |
| `R_Init` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `R_ShutDown` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `R_ExecuteSetViewSize` | 8 | IdTech1\Doom\d_main, IdTech1\Doom\g_game, gl_main, IdTech1\Heretic\d_main, IdTech1\Heretic\g_game, IdTech1\Hexen\d_main, IdTech1\Strife\d_main, IdTech1\Strife\g_game |
| `R_PointOnSegSide` | 11 | R_DrawColumnLightmap32FF_Main, R_DrawColumnLightmap32Masked_Main, R_DrawColumnLightmap32_Main, R_DrawColumnLightmap8FF_Main, R_DrawColumnLightmap8Masked_Main, R_DrawColumnLightmap8_Main, r_subsectors, r_things (3), +1 altri |
| `R_SetViewSize` | 15 | IdTech1\Doom\m_menu (2), IdTech1\Heretic\m_menu (2), IdTech1\Hexen\m_menu (2), r_hires (7), IdTech1\Strife\m_menu (2) |
| `R_GetColormap32` | 16 | r_3dfloors (10), R_RenderSegLoop32 (2), r_segs (2), r_things, r_voxels |
| `R_GetColormapLightLevel` | 19 | r_3dfloors (4), r_plane (4), R_RenderSegLoop32 (2), r_segs, r_slopes (6), r_things, r_voxels |
| `R_PointInSubsector` | 45 | IdTech1\Doom\p_map, gl_lightmaps, IdTech1\Heretic\g_game, IdTech1\Heretic\p_map (3), IdTech1\Heretic\p_mobj (4), IdTech1\Heretic\p_pspr, IdTech1\Hexen\g_game, IdTech1\Hexen\p_map (3), +15 altri |
| `R_PointToAngle2` | 103 | DelphiDoom.Engine.Level.Nodes, IdTech1\Doom\p_enemy (4), IdTech1\Doom\p_inter, IdTech1\Doom\p_map (2), IdTech1\Doom\p_mobj (2), IdTech1\Doom\p_pspr (2), IdTech1\Doom\p_spec (3), IdTech1\Doom\p_telept (3), +34 altri |

### `IdTech1\Base\c_cmds.pas` - 3 funzioni pubbliche, 307 chiamate

Per toglierla: migrare le circa 270 chiamate `C_AddCmd` a un registratore per area (ogni modulo riceve `ICommandRegistry` dal composition root); poi `C_ExecuteCmd` diventa un metodo dell'interprete. `C_BoolEval` e `C_GetMachingList` non esistono piu (#150: `TConsoleNumbers.EvaluateBoolean`).

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `C_ConfigureCommands` | 1 | DelphiDoom.Engine.Composition |
| `C_ExecuteCmd` | 34 | c_utils, IdTech1\Doom\g_game (3), IdTech1\Doom\m_menu (4), IdTech1\Doom\p_inter, IdTech1\Doom\st_stuff, IdTech1\Heretic\g_game (2), IdTech1\Heretic\m_menu (4), IdTech1\Heretic\p_inter, +10 altri |
| `C_AddCmd` | 272 | am_map, c_utils (8), DelphiDoom.Engine.Console.Screen (6), IdTech1\Doom\deh_main (8), IdTech1\Doom\d_main (5), IdTech1\Doom\m_menu (21), IdTech1\Doom\p_mobj (2), IdTech1\Doom\st_stuff (9), +33 altri |

### `IdTech1\Base\m_argv.pas` - 5 funzioni pubbliche, 459 chiamate

Per toglierla: `M_CheckParm` ha ~380 chiamanti e `myargv`/`myargc` sono letti direttamente: servirebbe passare `ICommandLine` ai moduli. Dalla #150 `M_CheckParm` chiede all'`ICommandLine` (`M_ConfigureArgv`), le classi del motore ricevono `ICommandLine`/`IQueriedCommandLine`/`ISaveFileNames` e `M_CmdShowCmdline`/`M_CmdShowCommandLineParams` non esistono piu (sono comandi di `TEngineConsoleScreen`). **#185 fetta 1c**: `M_InitArgv` chiede la riga di comando a `ICommandLineStartup` (`TCommandLineStartup` di `Framework\Base\CommandLine`: argomenti del processo, `Doom32.cmd`, CD-ROM, sopra `IProgramEnvironment` = `TEngineProgramEnvironment`), data da `ComposeEngine` con `M_ConfigureArgv`; nell'unit restano la copia `myargv`/`myargc`, la stampa e `ChDir`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `M_ConfigureArgv` | 1 | DelphiDoom.Engine.Composition |
| `M_InitArgv` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `M_CheckParmCDROM` | 10 | IdTech1\Doom\d_main, IdTech1\Doom\g_game, IdTech1\Heretic\d_main, IdTech1\Heretic\g_game, IdTech1\Hexen\d_main, IdTech1\Hexen\g_demo, i_io, r_draw, +2 altri |
| `M_SaveFileName` | 61 | deh_base (9), IdTech1\Doom\d_check (3), IdTech1\Doom\d_main (2), IdTech1\Doom\g_game, IdTech1\Doom\m_menu (2), IdTech1\Heretic\d_check (3), IdTech1\Heretic\d_main (2), IdTech1\Heretic\g_game, +12 altri |
| `M_CheckParm` | 379 | IdTech1\Doom\d_main (95), IdTech1\Doom\g_game, IdTech1\Doom\info (2), IdTech1\Doom\p_spec (2), IdTech1\Heretic\d_main (86), IdTech1\Heretic\g_game, IdTech1\Heretic\p_spec (2), IdTech1\Hexen\d_main (85), +9 altri |

### `IdTech1\Base\v_video.pas` - 44 funzioni pubbliche, 579 chiamate

Per toglierla: disegno sullo schermo (`screens[]`): resta.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `V_PreserveX` | 0 | - |
| `V_PreserveW` | 0 | - |
| `V_PreserveH` | 0 | - |
| `V_NeedsPreserve` | 0 | - |
| `V_CalcPreserveTables` | 0 | - |
| `V_CopyCustomScreen` | 1 | DelphiDoom.Engine.Video.Screens |
| `V_CopyAddRect` | 1 | DelphiDoom.Engine.Console.Screen |
| `V_CopyScreenTransparent` | 1 | r_draw |
| `V_CopyRawDataToScreen` | 1 | DelphiDoom.Engine.Console.Screen |
| `V_DrawPatchFullScreenTMP426x200` | 1 | IdTech1\Doom\wi_stuff |
| `V_ConfigureGamma` | 1 | DelphiDoom.Engine.Composition |
| `V_ConfigureFlatShrink` | 1 | DelphiDoom.Engine.Composition |
| `V_StatusBarStretch` | 1 | IdTech1\Doom\st_stuff |
| `V_CalcColorMapPalette` | 2 | r_main (2) |
| `V_RemoveTransparency` | 2 | r_draw (2) |
| `V_DrawPatchTransparentMT` | 2 | IdTech1\Strife\st_stuff (2) |
| `V_DrawPatchFlipped` | 2 | IdTech1\Doom\f_finale, IdTech1\Strife\f_finale |
| `V_PreserveGLX` | 2 | hu_lib (2) |
| `V_FindAproxColorIndexExcluding` | 2 | r_trans8 (2) |
| `V_PreserveGLY` | 3 | hu_lib (3) |
| `V_ReInit` | 4 | gl_main, i_video (2), v_displaymode |
| `V_ScreensSize` | 6 | IdTech1\Doom\d_main, IdTech1\Doom\f_finale, IdTech1\Heretic\d_main, IdTech1\Heretic\f_finale, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `V_DrawPatchTransparent` | 6 | hu_stuff (2), p_simpledialog, IdTech1\Strife\st_stuff (3) |
| `V_TileScreen8` | 6 | IdTech1\Doom\f_finale, IdTech1\Heretic\f_finale, IdTech1\Heretic\in_stuff (4) |
| `V_Init` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `V_ShutDown` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `V_CopyRectTransparentEx` | 8 | IdTech1\Doom\m_menu (2), IdTech1\Heretic\m_menu (2), IdTech1\Hexen\m_menu (2), IdTech1\Strife\m_menu (2) |
| `V_DrawPatchZoomed` | 10 | am_map, IdTech1\Heretic\m_menu (2), IdTech1\Hexen\m_menu (3), IdTech1\Strife\m_menu (4) |
| `V_ShadeBackground` | 12 | IdTech1\Doom\m_menu (3), IdTech1\Heretic\m_menu (3), IdTech1\Hexen\m_menu (3), IdTech1\Strife\m_menu (3) |
| `V_ShadeScreen` | 12 | IdTech1\Doom\m_menu (3), IdTech1\Heretic\m_menu (3), IdTech1\Hexen\m_menu (3), IdTech1\Strife\m_menu (3) |
| `V_DrawPatchFullScreenTMP320x200` | 12 | DelphiDoom.Engine.Console.Screen (2), IdTech1\Doom\f_finale, IdTech1\Doom\wi_stuff, IdTech1\Heretic\in_stuff (3), IdTech1\Strife\f_finale (5) |
| `V_FullScreenStretch` | 15 | IdTech1\Doom\f_finale (3), IdTech1\Doom\wi_stuff, IdTech1\Heretic\f_finale (3), IdTech1\Heretic\in_stuff, IdTech1\Hexen\f_finale, IdTech1\Hexen\in_stuff, IdTech1\Strife\f_finale (5) |
| `V_PreserveY` | 18 | gl_main (4), hu_lib (3), r_draw (6), r_main (5) |
| `V_FindAproxColorIndex` | 19 | DelphiDoom.Engine.Video.Screens (2), IdTech1\Doom\r_diher (2), IdTech1\Hexen\in_stuff, psi_overlay (3), r_pk3textures (2), r_trans8 (5), r_voxels, IdTech1\Strife\r_diher (2), +1 altri |
| `V_CopyRect` | 23 | am_map (2), DelphiDoom.Engine.Console.Screen, IdTech1\Doom\f_finale (3), IdTech1\Doom\st_stuff (2), IdTech1\Doom\wi_stuff (2), IdTech1\Heretic\f_finale (3), IdTech1\Heretic\in_stuff, IdTech1\Hexen\f_finale, +4 altri |
| `V_CopyRectTransparent` | 25 | IdTech1\Doom\m_menu (2), IdTech1\Doom\st_stuff (2), IdTech1\Heretic\m_menu (2), IdTech1\Heretic\sb_bar, IdTech1\Hexen\m_menu (2), IdTech1\Hexen\sb_bar, IdTech1\Strife\m_menu (2), IdTech1\Strife\p_dialog, +1 altri |
| `V_SetPalette` | 26 | DelphiDoom.Engine.Video.Screens, IdTech1\Doom\d_main, IdTech1\Doom\m_menu, IdTech1\Doom\st_stuff (2), IdTech1\Heretic\d_main, IdTech1\Heretic\f_finale (2), IdTech1\Heretic\in_stuff, IdTech1\Heretic\m_menu, +11 altri |
| `V_PageDrawer` | 30 | IdTech1\Doom\d_main, IdTech1\Doom\f_finale (5), IdTech1\Doom\m_menu (5), IdTech1\Heretic\d_main, IdTech1\Heretic\f_finale (6), IdTech1\Heretic\m_menu (3), IdTech1\Hexen\d_main, IdTech1\Hexen\m_menu (3), +2 altri |
| `V_GetScreenWidth` | 38 | DelphiDoom.Engine.Console.Screen (2), IdTech1\Doom\d_main, IdTech1\Doom\m_menu (4), gl_main, IdTech1\Heretic\d_main, IdTech1\Heretic\m_menu (4), IdTech1\Hexen\d_main, IdTech1\Hexen\m_menu (4), +7 altri |
| `V_GetScreenHeight` | 41 | DelphiDoom.Engine.Console.Screen (4), IdTech1\Doom\d_main, IdTech1\Doom\m_menu (4), gl_main, IdTech1\Heretic\d_main, IdTech1\Heretic\m_menu (4), IdTech1\Hexen\d_main, IdTech1\Hexen\m_menu (4), +6 altri |
| `V_DrawPatch` | 229 | DelphiDoom.Engine.Console.Screen (7), IdTech1\Doom\d_main (2), IdTech1\Doom\f_finale (5), IdTech1\Doom\m_menu (41), IdTech1\Doom\st_lib (3), IdTech1\Doom\st_stuff (3), IdTech1\Doom\wi_stuff (2), IdTech1\Heretic\d_main (3), +18 altri |

### `IdTech1\Base\z_zone.pas` - 16 funzioni pubbliche, 644 chiamate

Per toglierla: zone memory: `Z_Malloc` e il cuore del motore (migliaia di chiamanti), resta. Dalla #151 le classi del motore ricevono `IZoneAllocator` (`TEngineZoneAllocator`: un puntatore che non e della zone e un `I_Error`, non un'eccezione) e non chiamano piu `Z_*`.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `Z_DumpHeap` | 0 | - |
| `Z_FileDumpHeapf` | 0 | - |
| `Z_FileDumpHeap` | 0 | - |
| `Z_ConfigureZone` | 1 | DelphiDoom.Engine.Composition |
| `Z_MoveUsers` | 1 | w_wad |
| `Z_Size` | 2 | DelphiDoom.Engine.Zone.Allocator, w_sprite |
| `Z_CheckMemory` | 2 | IdTech1\Doom\g_game, IdTech1\Strife\g_game |
| `Z_FreeTags` | 3 | DelphiDoom.Engine.Level.Loader, r_main (2) |
| `Z_CheckHeap` | 4 | IdTech1\Doom\g_game, IdTech1\Heretic\g_game, IdTech1\Hexen\g_game, IdTech1\Strife\g_game |
| `Z_Init` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `Z_ShutDown` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `Z_Malloc2` | 18 | IdTech1\Doom\g_game (3), gl_render (7), IdTech1\Heretic\g_game (3), IdTech1\Hexen\g_demo (2), IdTech1\Strife\g_game (3) |
| `Z_Realloc` | 34 | DelphiDoom.Engine.Zone.Allocator, IdTech1\Doom\p_map (2), IdTech1\Doom\p_saveg (2), gl_render (11), IdTech1\Heretic\p_map (2), IdTech1\Heretic\p_saveg (2), IdTech1\Hexen\p_map (2), IdTech1\Hexen\sv_save (2), +7 altri |
| `Z_Free` | 100 | DelphiDoom.Engine.Audio.SfxSampleSource (2), DelphiDoom.Engine.Zone.Allocator, IdTech1\Doom\DelphiDoom.Engine.Level.DoomRules, IdTech1\Doom\g_game (7), IdTech1\Doom\p_map, IdTech1\Doom\p_saveg (6), IdTech1\Doom\p_spec (2), IdTech1\Doom\wi_stuff, +31 altri |
| `Z_ChangeTag` | 168 | am_map, DelphiDoom.Engine.Console.Screen, DelphiDoom.Engine.Renderer.PatchSource, IdTech1\Doom\d_main (2), IdTech1\Doom\f_finale, IdTech1\Doom\m_menu (3), IdTech1\Doom\st_lib, IdTech1\Doom\st_stuff (12), +30 altri |
| `Z_Malloc` | 295 | DelphiDoom.Audio.SoundLibrary, DelphiDoom.Engine.Audio.SfxSampleSource, IdTech1\Doom\DelphiDoom.Engine.Definitions.SwitchListLoader, IdTech1\Doom\DelphiDoom.Engine.Level.DoomRules (2), IdTech1\Doom\DelphiDoom.Engine.Level.VanillaNodes (3), IdTech1\Doom\p_ceilng, IdTech1\Doom\p_doors (4), IdTech1\Doom\p_floor (8), +71 altri |

### `IdTech1\Base\w_wad.pas` - 26 funzioni pubbliche, 834 chiamate

Per toglierla: circa mille chiamanti `W_*`: facciata voluta, non si migrano una per una. Dalla #151 le classi del motore ricevono `IEngineLumps` (`TEngineLumps`, `DelphiDoom.Engine.Wad.Lumps`) invece di chiamare `W_*`: per questo le chiamate sono scese.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `W_Configure` | 1 | DelphiDoom.Engine.Composition |
| `W_AddPendingWADfromPAK` | 1 | DelphiDoom.Pak.FileSystem |
| `W_CheckFirstNumForName` | 1 | r_data |
| `W_GetFirstNumForName` | 1 | r_data |
| `W_Reload` | 2 | DelphiDoom.Engine.Level.Loader, DelphiDoom.Engine.Wad.Lumps |
| `W_CheckNumForName2` | 2 | r_data (2) |
| `W_LumpFlags` | 2 | DelphiDoom.Engine.Renderer.PatchSource, r_data |
| `ExtractFileBase8` | 4 | IdTech1\Doom\g_game, IdTech1\Heretic\g_game, IdTech1\Hexen\g_demo, IdTech1\Strife\g_game |
| `W_RuntimeLoad` | 6 | DelphiDoom.Engine.Wad.Lumps, r_pk3textures (4), s_pk3sounds |
| `W_TextLumpName` | 7 | IdTech1\Hexen\f_finale, IdTech1\Hexen\in_stuff, IdTech1\Hexen\p_anim, IdTech1\Hexen\p_mapinfo, IdTech1\Hexen\s_sndseq, IdTech1\Strife\f_finale, IdTech1\Strife\p_dialog |
| `W_ShutDown` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `W_LumpCRC32` | 8 | DelphiDoom.Engine.Wad.Lumps, IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_check (3), IdTech1\Strife\d_main |
| `W_InitMultipleFiles` | 13 | IdTech1\Doom\d_main (4), IdTech1\Heretic\d_main (3), IdTech1\Hexen\d_main (3), IdTech1\Strife\d_main (3) |
| `W_TextLumpNum` | 13 | deh_base (2), DelphiDoom.Engine.Wad.Lumps, gl_models, gl_render, p_acs, p_obituaries, p_simpledialog, r_data, +3 altri |
| `W_ReadLump` | 14 | DelphiDoom.Engine.Wad.Lumps, IdTech1\Doom\DelphiDoom.Engine.Definitions.SwitchListLoader, nd_main, r_colormaps, r_data (4), r_draw (2), r_translations, IdTech1\Strife\p_dialog (2), +1 altri |
| `W_NumLumps` | 17 | acs, deh_base, DelphiDoom.Engine.Wad.Lumps, gl_models, gl_tex (3), p_acs, r_colormaps, r_data (4), +4 altri |
| `stringtochar8` | 24 | IdTech1\Doom\g_game (2), IdTech1\Heretic\g_game (2), IdTech1\Hexen\g_game (2), p_levelinfo, p_musinfo, r_data (3), r_pk3textures, r_translations, +2 altri |
| `W_GetNameForNum` | 37 | acs (2), deh_base, DelphiDoom.Engine.Console.Screen, DelphiDoom.Engine.Wad.Lumps, IdTech1\Doom\DelphiDoom.Engine.Level.VanillaNodes (3), IdTech1\Doom\m_menu, gl_models, gl_tex (2), +16 altri |
| `char8tostring` | 41 | deh_base, DelphiDoom.Engine.Console.Screen, DelphiDoom.Engine.TextureDefs.FlatCatalog, DelphiDoom.Engine.Wad.Lumps, IdTech1\Doom\DelphiDoom.Engine.Level.VanillaNodes (3), IdTech1\Doom\g_game, IdTech1\Doom\m_menu, gl_models, +18 altri |
| `W_LumpLength` | 53 | acs, am_map, DelphiDoom.Engine.Audio.SfxSampleSource, DelphiDoom.Engine.Wad.Lumps, IdTech1\Doom\DelphiDoom.Engine.Definitions.SwitchListLoader, IdTech1\Doom\g_game, IdTech1\Doom\p_spec, gl_setup (9), +21 altri |
| `W_GetNumForName` | 89 | am_map (4), DelphiDoom.Engine.Audio.SfxSampleSource, DelphiDoom.Engine.Level.Loader, DelphiDoom.Engine.Wad.Lumps, IdTech1\Doom\g_game, IdTech1\Doom\st_stuff (5), gl_render, IdTech1\Heretic\g_game, +21 altri |
| `W_CacheLumpNum` | 144 | am_map (5), am_textured (2), DelphiDoom.Engine.Audio.SfxSampleSource, DelphiDoom.Engine.Renderer.PatchSource, DelphiDoom.Engine.Wad.Lumps, IdTech1\Doom\d_main, IdTech1\Doom\f_finale, IdTech1\Doom\g_game, +37 altri |
| `W_CheckNumForName` | 163 | am_map (2), deh_base, DelphiDoom.Engine.Audio.SfxSampleSource (2), DelphiDoom.Engine.Wad.Lumps, IdTech1\Doom\DelphiDoom.Engine.Definitions.SwitchListLoader, IdTech1\Doom\d_main (15), IdTech1\Doom\g_game (5), IdTech1\Doom\m_menu (7), +39 altri |
| `W_CacheLumpName` | 183 | DelphiDoom.Engine.Console.Screen, IdTech1\Doom\f_finale (2), IdTech1\Doom\m_menu, IdTech1\Doom\st_lib, IdTech1\Doom\st_stuff (15), IdTech1\Doom\wi_stuff (33), IdTech1\Heretic\d_main, IdTech1\Heretic\f_finale (4), +17 altri |

### `IdTech1\Base\m_rnd.pas` - 16 funzioni pubbliche, 1112 chiamate

Per toglierla: `P_Random` e il percorso caldo di ogni thinker (migliaia di chiamanti): chiamata indiretta gia presente; resta come facciata. Dalla #150 le classi (`TEngineAcsHost`, `TLevelLoader`, regole di livello, luci, porte, piattaforme) ricevono `IGameRandom` e non chiamano piu le funzioni `*_Random`. **#185 fetta 1c**: resta cosi' (la classe c'e' gia'; senza una misura valida non si tocca), parita' su 10 milioni di chiamate in `DelphiDoom.Tests.MathCore.RandomParity`; vedi `docs\PIANO_TUTTO_A_CLASSI.md` par. 9. Lo stesso per `m_fixed` (`asm` a 32 bit: la versione Pascal misurata una volta, misura rifiutata per dispersione).

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `M_ConfigureRandom` | 1 | DelphiDoom.Engine.Composition |
| `I_Random` | 1 | f_wipe |
| `P_RandomFromSeed` | 2 | r_main (2) |
| `P_RandomHitscanAngle` | 2 | p_common (2) |
| `P_RandomHitscanSlope` | 2 | p_common (2) |
| `Sys_Random` | 3 | DelphiDoom.Engine.Scanner.ActorFunctions (3) |
| `M_ClearRandom` | 4 | IdTech1\Doom\g_game, IdTech1\Heretic\g_game, IdTech1\Hexen\g_game, IdTech1\Strife\g_game |
| `M_GetMenuRandomIndex` | 4 | IdTech1\Doom\g_game, IdTech1\Heretic\g_game, IdTech1\Hexen\g_game, IdTech1\Strife\g_game |
| `M_GetSystemRandomSeed` | 5 | IdTech1\Doom\g_game, IdTech1\Heretic\g_game, IdTech1\Hexen\g_demo, info_rnd, IdTech1\Strife\g_game |
| `C_Random` | 6 | IdTech1\Doom\p_user, r_earthquake (4), IdTech1\Strife\p_user |
| `M_SetSystemRandomSeed` | 6 | IdTech1\Doom\g_game (2), IdTech1\Heretic\g_game, IdTech1\Hexen\g_demo (2), IdTech1\Strife\g_game |
| `P_SaveRandom` | 10 | IdTech1\Doom\p_map, IdTech1\Doom\p_mobj (2), IdTech1\Heretic\p_map, IdTech1\Heretic\p_mobj (2), IdTech1\Hexen\p_map, IdTech1\Strife\p_map, IdTech1\Strife\p_mobj (2) |
| `P_RestoreRandom` | 10 | IdTech1\Doom\p_map, IdTech1\Doom\p_mobj (2), IdTech1\Heretic\p_map, IdTech1\Heretic\p_mobj (2), IdTech1\Hexen\p_map, IdTech1\Strife\p_map, IdTech1\Strife\p_mobj (2) |
| `M_Random` | 14 | IdTech1\Doom\st_stuff, IdTech1\Doom\wi_stuff (3), IdTech1\Hexen\m_menu, IdTech1\Hexen\p_user, IdTech1\Hexen\s_sndseq, IdTech1\Strife\p_dialog (2), s_sound (5) |
| `N_Random` | 118 | DelphiDoom.Engine.Scanner.ActorFunctions (10), IdTech1\Doom\p_extra (15), IdTech1\Doom\p_genlin, IdTech1\Doom\p_inter (2), IdTech1\Doom\p_map (2), IdTech1\Doom\p_mobj (9), IdTech1\Doom\p_spec, IdTech1\Heretic\p_extra (2), +16 altri |
| `P_Random` | 924 | DelphiDoom.Engine.Scanner.ActorFunctions, IdTech1\Doom\g_game, IdTech1\Doom\p_enemy (44), IdTech1\Doom\p_extra (6), IdTech1\Doom\p_inter (3), IdTech1\Doom\p_map (9), IdTech1\Doom\p_mobj (31), IdTech1\Doom\p_pspr (17), +37 altri |

### `IdTech1\Base\i_net.pas`, `i_mikplay.pas`, `i_midi_legacy.pas`, `i_crashlog.pas` - facciate sopra `IdTech1\EngineSystem` (#185 fetta 1d)

**Facciate (#185)**: `I_InitNetwork` legge le opzioni con `INetCommandLineReader` (`I_ConfigureNetOptions`) e le scrive nelle variabili `net_*`, in `netgame` e in `R_SetViewAngleOffset` (la lettura della riga di comando e' `TNetCommandLineReader`). `I_InitMik` e le altre `I_*Mik` (`I_ConfigureMik`) chiamano `IModuleMusicPlayer` (chiamante: `TModuleMusicBackend`). Le `I_*Midi_Legacy`, `AddMidiFileToPlayList_Legacy` e `ClearMidiFilePlayList_Legacy` (`I_ConfigureLegacyMidi`) chiamano `ILegacyMidiPlayer` (chiamante: `i_midi`). `I_InstallCrashLogger` e' `TWindowsCrashLogger.Install` (chiamanti: i dieci `.dpr` dei giochi). Per toglierle: `Engine.Music.ModuleBackend` e `Engine.Music.MidiFileBackend` possono ricevere i player dal costruttore invece di passare dalle facciate; `i_net` si toglie quando `TEngineNetGame` riceve `INetCommandLineReader` e scrive lui le variabili `net_*`.

### `IdTech1\Base\i_io.pas` - ridotta (#185 fetta 1d)

**Ridotta (#185)**: `stdoutbuffer` e' un `TStdoutBuffer` (stesse proprieta' `Text`, `Count` e `[i]` di prima, quindi `i_startup` e la console di gioco non cambiano) e `I_IOprintf` e' una riga; `I_InitializeIO` prende i nomi dei tre file da `TLogFileNames`. Restano le finestre di messaggio, i `TFile` dei log e `I_IOSetWindowHandle`.

### `IdTech1\Base\i_midi.pas` - ridotta (#185 fetta 1d)

**Ridotta (#185)**: la scelta del player (`-uselegacymidiplayer`, `-nouselegacymidiplayer`, `-internalmidiplayer`) e della periferica (`-mididevice`) e' `TMidiPlayerSelection` (`I_ConfigureMidiOptions`); resta lo smistamento tra il player legacy e quello interno (`I_ConfigureMidi`) e le costanti `MThd`, `MTrk` e `midivolumecontrol`.
### `IdTech1\Base\i_system.pas` - 46 funzioni pubbliche, 1121 chiamate

**Ridotta (#185 fetta 1d)**: `I_Destroy` esegue la `IShutdownSequence` (`I_ConfigureShutdown`; i passi sono in `IdTech1\Base\DelphiDoom.Engine.System.ShutdownPlan`), `I_Error` chiama l'`IFatalErrorHandler` (`I_ConfigureFatalError`; i passi sono in `...FatalErrorSteps`; `in_i_error` resta qui perche' la legge `r_data`) e `I_DetectCPU` usa `TMachineProfileBuilder`. Le altre routine erano gia' una riga su una libreria o una chiamata a Windows e restano.

Per toglierla: e il punto di ingresso di log, clock e piattaforma (`I_Error`, `I_Warning`, `I_GetTime`, ~700 chiamanti): migrare a mano i chiamanti ai servizi iniettati, o tenerla come facciata definitiva. Dalla #155 le classi del motore ricevono `ILog`, `IClock` e `IEngineShutdown` (le chiamate di classe sono scese); `I_CreateProcess`, `I_WaitForProcess` e `I_Sleep` non hanno piu chiamanti.

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `I_DetectOS` | 0 | - |
| `I_ConfigureInput` | 1 | DelphiDoom.Engine.Composition |
| `I_ConfigureLog` | 1 | DelphiDoom.Engine.Composition |
| `I_ConfigureClock` | 1 | DelphiDoom.Engine.Composition |
| `I_ConfigureVideo` | 1 | DelphiDoom.Engine.Composition |
| `I_ProcessWindows` | 1 | DelphiDoom.Engine.Net.Services |
| `I_GetExeImageSize` | 1 | z_zone |
| `I_ConfigurePlatform` | 1 | DelphiDoom.Engine.Composition |
| `I_ConfigureNetGame` | 1 | DelphiDoom.Engine.Composition |
| `I_ConfigureDefaults` | 1 | DelphiDoom.Engine.Composition |
| `I_Destroy` | 2 | gl_main, i_main |
| `I_DirectoryExists` | 2 | DelphiDoom.Pak.FileSystem (2) |
| `I_StartTic` | 3 | DelphiDoom.Engine.Net.Services (3) |
| `I_GetSysTime` | 4 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `I_StartFrame` | 4 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `I_BaseTiccmd` | 4 | IdTech1\Doom\g_game, IdTech1\Heretic\g_game, IdTech1\Hexen\g_game, IdTech1\Strife\g_game |
| `I_SetCriticalCPUPriority` | 4 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `I_SetNormalCPUPriority` | 4 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `I_GoToWebPage` | 4 | c_utils, Launcher_main, Launcher_utils (2) |
| `I_SetDPIAwareness` | 4 | gl_main, i_main, Launcher_utils (2) |
| `I_GetWindowDPI` | 4 | i_video (2), Launcher_utils (2) |
| `I_GetFracTime` | 5 | hu_stuff, r_intrpl (4) |
| `I_WaitVBL` | 5 | IdTech1\Doom\m_menu, gl_main, IdTech1\Heretic\m_menu, IdTech1\Hexen\m_menu, IdTech1\Strife\m_menu |
| `I_VideoServices` | 6 | gl_main (2), i_video (4) |
| `I_IsCDRomDrive` | 7 | DelphiDoom.Engine.Composition, Launcher_main, Launcher_utils (2), m_argv (3) |
| `I_Init` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `I_FlashCachedOutput` | 8 | 8 .dpr |
| `I_DetectCPU` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `I_ScreenWidth` | 8 | IdTech1\Doom\d_main, gl_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, i_main, Launcher_utils (2), IdTech1\Strife\d_main |
| `I_ScreenHeight` | 8 | IdTech1\Doom\d_main, gl_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, i_main, Launcher_utils (2), IdTech1\Strife\d_main |
| `I_GetTickCount` | 8 | IdTech1\Doom\d_main (2), IdTech1\Heretic\d_main (2), IdTech1\Hexen\d_main (2), IdTech1\Strife\d_main (2) |
| `I_VersionBuilt` | 9 | DelphiDoom.Ide.Composition, IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, ide_version (2), Launcher_about (2), IdTech1\Strife\d_main |
| `I_BeginDiskBusy` | 11 | deh_base, DelphiDoom.Audio.SoundLibrary (2), DelphiDoom.Engine.Audio.SfxSampleSource, DelphiDoom.Engine.Texture.Files, DelphiDoom.Wad.ReloadableSource, r_translations, s_sound, w_wad (3) |
| `I_Quit` | 13 | DelphiDoom.Engine.Shutdown, IdTech1\Doom\g_game (2), IdTech1\Doom\m_menu, IdTech1\Heretic\g_game (2), IdTech1\Heretic\m_menu, IdTech1\Hexen\g_demo, IdTech1\Hexen\m_menu (2), IdTech1\Strife\g_game (2), +1 altri |
| `I_GameFinished` | 17 | DelphiDoom.Engine.Input.Gate, DelphiDoom.Engine.Net.Game, DelphiDoom.Engine.Net.Services, IdTech1\Doom\d_main (2), IdTech1\Doom\m_menu, gl_main, IdTech1\Heretic\d_main (2), IdTech1\Heretic\m_menu, +5 altri |
| `I_DevWarning` | 22 | DelphiDoom.Engine.Midi.StreamPlayer (2), DelphiDoom.Engine.Scanner.Log, IdTech1\Doom\p_inter (2), gl_render, IdTech1\Heretic\p_inter (2), r_data (2), r_intrpl (3), r_things (4), +2 altri |
| `I_DevError` | 23 | IdTech1\Doom\d_main (7), gl_render, IdTech1\Heretic\d_main (2), IdTech1\Heretic\p_ambient, IdTech1\Hexen\d_main, m_rnd, r_things (2), IdTech1\Strife\d_main (2), +3 altri |
| `I_GetNumCPUs` | 24 | am_textured, i_video (3), Launcher_main, Launcher_utils (2), mt_utils (2), psi_overlay (2), r_depthbuffer, r_flat32 (2), +6 altri |
| `I_GetTime` | 83 | IdTech1\Doom\d_main (4), IdTech1\Doom\g_game (2), IdTech1\Doom\m_menu (14), gl_main (2), IdTech1\Heretic\d_main (4), IdTech1\Heretic\g_game (2), IdTech1\Heretic\m_menu (14), IdTech1\Hexen\d_main (4), +7 altri |
| `I_Warning` | 375 | am_map, deh_base (2), DelphiDoom.Engine.Scanner.Log (3), DelphiDoom.Pak.FileSystem (6), DelphiDoom.Pak.Stream, IdTech1\Doom\DelphiDoom.Engine.Dehacked.Applier (17), IdTech1\Doom\d_main (12), IdTech1\Doom\g_game (12), +73 altri [test: 26] |
| `I_Error` | 418 | am_map (2), c_cmds, deh_base (10), DelphiDoom.Engine.Composition (7), DelphiDoom.Engine.Door.Services, DelphiDoom.Engine.Light.Services, DelphiDoom.Engine.Midi.StreamPlayer (5), DelphiDoom.Engine.Plane.Services, +120 altri [test: 2] |

### `IdTech1\Base\deh_base.pas` - 43 funzioni pubbliche, 2053 chiamate

Per toglierla: le liste dei flag e dei token servono ai dump; servirebbe un catalogo iniettato in `IdTech1\Dehacked` invece delle liste globali. Dalla #144 l'applicazione delle patch e `TEngineDehackedApplier` (`DEH_ConfigureApplier`).

| Funzione | Chiamate | Moduli chiamanti |
|---|---:|---|
| `DEH_CurrentSettings` | 0 | - |
| `DEH_CurrentActordef` | 0 | - |
| `DEH_CurrentWeapondef` | 0 | - |
| `DEH_CurrentStateOwners` | 0 | - |
| `DEH_ConfigureApplier` | 1 | DelphiDoom.Engine.Composition |
| `DEH_ConfigureExport` | 1 | DelphiDoom.Engine.Composition |
| `DEH_ActorDeclaration` | 1 | dd_compiler |
| `DEH_MobjInfoCSV` | 1 | dd_compiler |
| `DEH_StatesCSV` | 1 | dd_compiler |
| `DEH_SpritesCSV` | 1 | dd_compiler |
| `DEH_ActionName` | 1 | DelphiDoom.Engine.TableExport.States |
| `DEH_ConfigureActions` | 1 | DelphiDoom.Engine.Composition |
| `DEH_ActionDeclaration` | 1 | dd_compiler |
| `DEH_ActionEntry` | 1 | p_common |
| `DEH_PrintActordef` | 2 | DelphiDoom.Engine.ActorDef.Lumps (2) |
| `DEH_SaveActordef` | 2 | DelphiDoom.Engine.ActorDef.Lumps (2) |
| `DEH_PrintWeapondef` | 2 | DelphiDoom.Engine.ActorDef.Lumps (2) |
| `DEH_SaveWeapondef` | 2 | DelphiDoom.Engine.ActorDef.Lumps (2) |
| `DEH_PrintStateOwners` | 2 | DelphiDoom.Engine.ActorDef.Lumps (2) |
| `DEH_SaveStateOwners` | 2 | DelphiDoom.Engine.ActorDef.Lumps (2) |
| `DEH_PlayerClass` | 2 | DelphiDoom.Engine.ActorDef.Catalog, IdTech1\Hexen\DelphiDoom.Engine.Dehacked.Applier |
| `DEH_ParseText` | 3 | DelphiDoom.Engine.ActorDef.Hooks (3) |
| `DEH_ParseLumpNames` | 4 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `DEH_ParseLumpNum` | 4 | IdTech1\Doom\d_main, IdTech1\Heretic\d_main, IdTech1\Hexen\d_main, IdTech1\Strife\d_main |
| `DEH_AddNullAction` | 4 | IdTech1\Doom\deh_main, IdTech1\Heretic\deh_main, IdTech1\Hexen\deh_main, IdTech1\Strife\deh_main |
| `DEH_SearchActionFromHash` | 4 | IdTech1\Doom\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Heretic\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Hexen\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Strife\DelphiDoom.Engine.Dehacked.Applier |
| `DEH_FindActionByName` | 4 | IdTech1\Doom\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Heretic\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Hexen\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Strife\DelphiDoom.Engine.Dehacked.Applier |
| `DEH_AmmoType` | 5 | DelphiDoom.Engine.ActorDef.Catalog, IdTech1\Doom\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Heretic\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Hexen\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Strife\DelphiDoom.Engine.Dehacked.Applier |
| `DEH_WeaponType` | 5 | DelphiDoom.Engine.ActorDef.Catalog, IdTech1\Doom\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Heretic\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Hexen\DelphiDoom.Engine.Dehacked.Applier, IdTech1\Strife\DelphiDoom.Engine.Dehacked.Applier |
| `DEH_CStringToString` | 8 | IdTech1\Doom\DelphiDoom.Engine.Dehacked.Applier (2), IdTech1\Heretic\DelphiDoom.Engine.Dehacked.Applier (2), IdTech1\Hexen\DelphiDoom.Engine.Dehacked.Applier (2), IdTech1\Strife\DelphiDoom.Engine.Dehacked.Applier (2) |
| `DEH_PrintCurrentSettings` | 8 | IdTech1\Doom\deh_main (2), IdTech1\Heretic\deh_main (2), IdTech1\Hexen\deh_main (2), IdTech1\Strife\deh_main (2) |
| `DEH_SaveCurrentSettings` | 8 | IdTech1\Doom\deh_main (2), IdTech1\Heretic\deh_main (2), IdTech1\Hexen\deh_main (2), IdTech1\Strife\deh_main (2) |
| `DEH_PrintActions` | 8 | IdTech1\Doom\deh_main (2), IdTech1\Heretic\deh_main (2), IdTech1\Hexen\deh_main (2), IdTech1\Strife\deh_main (2) |
| `DEH_SaveMobjInfoCSV` | 8 | IdTech1\Doom\deh_main (2), IdTech1\Heretic\deh_main (2), IdTech1\Hexen\deh_main (2), IdTech1\Strife\deh_main (2) |
| `DEH_SaveStatesCSV` | 8 | IdTech1\Doom\deh_main (2), IdTech1\Heretic\deh_main (2), IdTech1\Hexen\deh_main (2), IdTech1\Strife\deh_main (2) |
| `DEH_SaveSpritesCSV` | 8 | IdTech1\Doom\deh_main (2), IdTech1\Heretic\deh_main (2), IdTech1\Hexen\deh_main (2), IdTech1\Strife\deh_main (2) |
| `DEH_StringValue` | 9 | IdTech1\Doom\DelphiDoom.Engine.Dehacked.Applier (3), IdTech1\Heretic\DelphiDoom.Engine.Dehacked.Applier (2), IdTech1\Hexen\DelphiDoom.Engine.Dehacked.Applier (2), IdTech1\Strife\DelphiDoom.Engine.Dehacked.Applier (2) |
| `DEH_ParseFile` | 12 | IdTech1\Doom\deh_main (2), IdTech1\Doom\d_main, IdTech1\Heretic\deh_main (2), IdTech1\Heretic\d_main, IdTech1\Hexen\deh_main (2), IdTech1\Hexen\d_main, IdTech1\Strife\deh_main (2), IdTech1\Strife\d_main |
| `DEH_ActionCount` | 13 | dd_compiler, IdTech1\Doom\DelphiDoom.Engine.Dehacked.Applier (3), IdTech1\Heretic\DelphiDoom.Engine.Dehacked.Applier (3), IdTech1\Hexen\DelphiDoom.Engine.Dehacked.Applier (3), IdTech1\Strife\DelphiDoom.Engine.Dehacked.Applier (3) |
| `DEH_ActionProc` | 16 | IdTech1\Doom\DelphiDoom.Engine.Dehacked.Applier (4), IdTech1\Heretic\DelphiDoom.Engine.Dehacked.Applier (4), IdTech1\Hexen\DelphiDoom.Engine.Dehacked.Applier (4), IdTech1\Strife\DelphiDoom.Engine.Dehacked.Applier (4) |
| `DEH_ParseLumpName` | 18 | IdTech1\Doom\deh_main, IdTech1\Doom\d_main (6), IdTech1\Heretic\deh_main, IdTech1\Heretic\d_main (4), IdTech1\Hexen\deh_main, IdTech1\Hexen\d_main (2), IdTech1\Strife\deh_main, IdTech1\Strife\d_main (2) |
| `DEH_AddAction` | 1872 | IdTech1\Doom\deh_main (420), IdTech1\Heretic\deh_main (448), IdTech1\Hexen\deh_main (549), IdTech1\Strife\deh_main (455) |

## Funzioni pubbliche senza chiamanti lasciate di proposito

Nessun chiamante fuori dalla unit (riferimenti in `Tests\` e `<Modulo>\` esclusi), non cancellate perche sono renderer, FixedMul/angoli, API storiche (W_*) o libreria di terzi (_clipper). BoolToStr, IsZeroes, parsefirstword, A_Fall, AngleToFixed, FloatMul, DEG2RAD hanno solo riferimenti omonimi in test o librerie: da verificare a mano.

- `IdTech1\Base\deh_base.pas`: DEH_StringToCString
- `IdTech1\Base\i_system.pas`: I_Sleep, I_WaitForProcess
- `IdTech1\Base\m_fixed.pas`: FixedDivLW, FixedDiv_fast, FixedMulDiv16, FixedMulDiv8, FixedMulShl10, FixedMulShl14, FixedMulShl3, FixedMulShl4, FixedMulShl5, FixedMulShl8, FloatMul
- `IdTech1\Base\r_bsp.pas`: R_UnderWater
- `IdTech1\Base\r_clipper.pas`: CleanPolygons, ClosedPathsFromPolyTree, DoublePoint, MinkowskiDiff, MinkowskiSum, OpenPathsFromPolyTree, PolyTreeToPaths, ReversePaths, SimplifyPolygon, SimplifyPolygons
- `IdTech1\Base\r_colorcolumn.pas`: R_DrawColorColumnAverageMedium_Batch
- `IdTech1\Base\r_colormaps.pas`: R_CustomColorMapColor32
- `IdTech1\Base\r_column.pas`: R_DrawColumnBase32
- `IdTech1\Base\r_data.pas`: R_CacheFlat
- `IdTech1\Base\r_hires.pas`: R_ColorBoost, R_FuzzLight, R_InverseLightAverage
- `IdTech1\Base\r_main.pas`: R_AddPointToBox
- `IdTech1\Base\r_tallcolumn.pas`: R_DrawTallColumnBase32
- `IdTech1\Base\r_trans8.pas`: R_FastApproxColorIndex
- `IdTech1\Base\r_utils.pas`: R_PointToScreenBufferEx2
- `IdTech1\Base\r_zbuffer.pas`: R_StartZBuffer
- `IdTech1\Base\tables.pas`: AngleToFixed
- `IdTech1\Base\v_video.pas`: V_GetBlock
- `IdTech1\Base\w_pak.pas`: PAK_GetGlobalHash
- `IdTech1\Base\w_sprite.pas`: W_CacheSpriteName
- `IdTech1\Base\w_wad.pas`: W_LumpIsNamed
- `IdTech1\Common\d_delphi.pas`: RightStr (IsZeroes, lastword, parsefirstword e secondword: deleghe tolte dalla #273, i metodi restano in `TDelphiRoutines`)
- `IdTech1\Doom\p_spec.pas`: P_FindMinSurroundingLight
- `IdTech1\Heretic\p_enemy.pas`: A_Fall
- `IdTech1\Heretic\p_spec.pas`: P_InitLava
- `IdTech1\OpenGl\Legacy\gl_ambient.pas`: gld_AmbientExecute
- `IdTech1\OpenGl\Legacy\gl_misc.pas`: gl_f_max
- `IdTech1\OpenGl\Legacy\gl_render.pas`: gld_DrawLine
- `IdTech1\OpenGl\Legacy\gl_tex.pas`: gld_LoadExternalTextureAlpha
- `IdTech1\OpenGl\Legacy\gl_types.pas`: MakeGLVertex
- `IdTech1\OpenGl\Legacy\mdl_script_proclist.pas`: MDL_Procs
- `IdTech1\Strife\p_spec.pas`: P_FindMinSurroundingLight


## Funzioni pubbliche usate solo dentro la propria unit

Nessun chiamante esterno ma usate internamente: si possono togliere dalla sezione interface (diventano locali). Non fatto in questo lavoro: e una modifica di visibilita, non una cancellazione.

- `IdTech1\Base\deh_base.pas`: DEH_CurrentActordef, DEH_CurrentSettings, DEH_CurrentStateOwners, DEH_CurrentWeapondef
- `IdTech1\Base\hu_lib.pas`: HUlib_addLineToSText, HUlib_clearTextLine, HUlib_delCharFromIText
- `IdTech1\Base\hu_stuff.pas`: HU_FPS, HU_TITLE
- `IdTech1\Base\info_common.pas`: Info_ShutDownDnLookUp
- `IdTech1\Base\info_export.pas`: Info_GetMobjinfoPascal, Info_GetMobjinfoPascalConst, Info_GetStatesPascal
- `IdTech1\Base\i_system.pas`: I_DetectOS
- `IdTech1\Base\p_common.pas`: P_CheckCustomMeleeRange, P_CheckFov, P_CopyFriendliness, P_HealCorpse, P_LocalEarthQuake, P_NoiseAlertEx, P_RaiseActor, P_RoughTargetSearch, P_SeekerMissileEx
- `IdTech1\Base\p_musinfo.pas`: P_FindMusinfoMusic
- `IdTech1\Base\p_sight.pas`: P_CheckVisibility, P_SightPathTraverse
- `IdTech1\Base\r_cache_flats.pas`: R_Get_ds32
- `IdTech1\Base\r_clipper.pas`: CleanPolygon, GetBounds, IntPoint, PointInPolygon, ReversePath
- `IdTech1\Base\r_depthbuffer.pas`: R_DrawSpanToDepthBuffer, R_StoreSpanToDepthBufferMT
- `IdTech1\Base\r_plane.pas`: R_MapPlane, R_MapPlaneAngle
- `IdTech1\Base\r_things.pas`: R_NewVisSprite
- `IdTech1\Base\r_zbuffer.pas`: R_ClearZBuffer, R_DrawVoxelColumnToZBuffer
- `IdTech1\Base\s_sound.pas`: S_ShutDownSound, S_StartVoiceAtVolume, S_StopMusic
- `IdTech1\Base\udmf_spec.pas`: P_ArgsToLine, P_LineToArgs
- `IdTech1\Base\v_displaymode.pas`: V_DoSetDisplayMode
- `IdTech1\Base\v_video.pas`: V_CalcPreserveTables, V_NeedsPreserve, V_PreserveH, V_PreserveW, V_PreserveX
- `IdTech1\Base\z_zone.pas`: Z_DumpHeap, Z_FileDumpHeap, Z_FileDumpHeapf
- `IdTech1\Common\d_delphi.pas`: direxists, QSortFloats, QSortIntegers
- `IdTech1\Doom\d_main.pas`: D_AddFile, D_FileInDoomPath, D_PageDrawer
- `IdTech1\Doom\g_game.pas`: G_DoLoadGame
- `IdTech1\Doom\p_mobj.pas`: P_SpawnMissileAngleZSpeed
- `IdTech1\Doom\p_spec.pas`: P_SpawnFriction, P_SpawnPushers, twoSidedS
- `IdTech1\Heretic\d_main.pas`: D_AddFile, D_FileInDoomPath, D_PageDrawer
- `IdTech1\Heretic\g_game.pas`: G_DoLoadGame
- `IdTech1\Heretic\m_menu.pas`: M_WriteText2
- `IdTech1\Heretic\p_mobj.pas`: P_SpawnMissileAngleZSpeed
- `IdTech1\Heretic\p_plats.pas`: P_ActivateInStasis
- `IdTech1\Heretic\p_pspr.pas`: A_FireMacePL1B
- `IdTech1\Heretic\p_user.pas`: P_PlayerNextArtifact, P_UndoPlayerChicken, P_UseArtifact
- `IdTech1\Hexen\a_action.pas`: A_TeloSpawn
- `IdTech1\Hexen\d_main.pas`: D_AddFile, D_FileInDoomPath, D_PageDrawer
- `IdTech1\Hexen\g_game.pas`: G_DoLoadGame
- `IdTech1\Hexen\m_menu.pas`: M_StringWidth2, M_WriteText2
- `IdTech1\Hexen\p_enemy.pas`: A_AccelBalls, A_CastSorcererSpell, A_DecelBalls, A_FiredSpawnRock, A_KSpiritSeeker, A_KSpiritWeave, A_SlowBalls, A_SorcOffense1, A_SorcOffense2, A_SorcUpdateBallAngle, A_StopBalls, A_WraithFX4, DragonSeek, FaceMovementDirection, KoraxFire1, KoraxFire2, KoraxFire3, KoraxFire4, KoraxFire5, KoraxFire6, KSpiritInit, P_CheckMeleeRange2, P_CheckMissileRange, P_NewChaseDir, P_UpdateMorphedMonster
- `IdTech1\Hexen\p_inter.pas`: P_ActiveMinotaur, P_AutoUseHealth, P_GiveKey, P_HideSpecialThing, P_MinotaurSlam, P_MorphMonster, P_PoisonPlayer, P_SetDormantArtifact, P_SpawnDroppedMobj, P_TryPickupArtifact, P_TryPickupWeapon, P_TryPickupWeaponPiece
- `IdTech1\Base\p_map.pas` (copia unica dalla #185, passo 2c-1; prima `IdTech1\Hexen\p_map.pas`): PIT_CheckLine, PIT_CheckOnmobjZ, PIT_RadiusAttack, PTR_ShootTraverse, PTR_SlideTraverse, PTR_UseTraverse, P_FakeZMovement, P_HitSlideLine; `IdTech1\Hexen\DelphiDoom.Engine.World.MapRules.pas`: PIT_ThrustStompThing, PTR_BounceTraverse, PTR_PuzzleItemTraverse (PIT_ChangeSector e P_ThingHeightClip ora hanno chiamanti fuori dalla unit)
- `IdTech1\Hexen\p_mobj.pas`: P_FloorBounceMissile, P_PlayerLandedOnThing, P_SpawnMissileAngleZSpeed, P_ZMovement
- `IdTech1\Hexen\p_pspr.pas`: A_CHolyWeave, A_MLightningAttack2, P_AdjustPlayerAngle, P_CheckMana, P_CHolyFindTarget, P_CHolySeekerMissile, P_CHolyTailFollow, P_CHolyTailRemove, P_FireWeapon, P_MStaffSpawn, P_MStaffSpawn2
- `IdTech1\Hexen\p_spec.pas`: EVH_LineSearchForPuzzleItem
- `IdTech1\Hexen\p_user.pas`: P_PlayerNextArtifact
- `IdTech1\Hexen\sv_save.pas`: P_ArchiveScreenShot, P_UnArchiveScreenShot
- `IdTech1\OpenGl\Legacy\gl_render.pas`: gld_DrawBackgroundFrame, gld_StaticLight
- `IdTech1\OpenGl\Legacy\gl_tex.pas`: gld_AddFlatToTexture, gld_AddNewGLPatchTexture, gld_AddNewGLTexture, gld_AddPatchToTexture, gld_AddPatchToTexture_UnTranslated, gld_GetTexDimension, gld_SetTexturePalette
- `Framework\Scripting\ScriptHost\psi_game.pas`: PS_GetMobjInfoGravity
- `IdTech1\Strife\d_main.pas`: D_AddFile, D_FileInDoomPath, D_PageDrawer
- `IdTech1\Strife\g_game.pas`: G_DoLoadGame
- `IdTech1\Strife\m_menu.pas`: M_StringWidth2, M_StringWidth3, M_WriteText2, M_WriteText3
- `IdTech1\Strife\m_saves.pas`: M_ClearSlotNum
- `IdTech1\Strife\p_mobj.pas`: P_SpawnMissileAngleZSpeed
- `IdTech1\Strife\p_spec.pas`: P_SpawnFriction, P_SpawnPushers, twoSidedS
- `IdTech1\Strife\p_user.pas`: P_DropInventoryItem, P_ItemBehavior

**Nota (issue #177, fetta 3)**: `gld_ConfigureModelDefinitions` di `gl_models.pas` riceve preprocessore, parser (`IModelDefinitionParser`) e sink (`TEngineModelDefinitionSink`) da `ComposeModels`; `gld_AddModel`, `gld_AddModelState` e `gld_AddModelTexture` sono ora esposte dall'unit e chiamate solo da quel sink.

**Nota (issue #177, fetta 4 parziale)**: `gld_FlatEdgeClipper`, `gld_FlatConvexCarver`, `gld_CarveFlats` e `gld_GetSubSectorVertices` di `gl_render.pas` non esistono piu: le sostituisce `IGlFlatCarver` (`gld_ConfigureFlatCarver`, dato da `ComposeLevelGeometry`) e `gld_AddFlatLoop`. Dalla fetta 5, le routine di buffer di `gl_tex.pas` (`gld_AddPatchToTexture*`, `gld_AddFlatToTexture`, `gld_RippleTransform`, `gld_CheckTextureTransparency`, `gld_InitPalettedTextures`, `gld_SetTexturePalette`) restano con la stessa firma e chiamano le classi di `IdTech1\GlTexture`.

**Nota (issue #177, fetta 9)**: `gld_AddWall`, `gld_AddPlane`, `gld_AddSprite` e `gld_PreprocessSegs` di `gl_render.pas` restano con la stessa firma e chiamano `TEngineGlSceneWallCollector`, `TEngineGlSceneFlatCollector` e `TEngineGlSceneSpriteCollector` (classi semplici date da `ComposeGlScene` e `ComposeDynLights` con `gld_ConfigureDrawList`, `gld_ConfigureFlatCollector`, `gld_ConfigureWallCollector`, `gld_ConfigureSpriteCollector`); `gld_drawinfo`, `gld_AddDrawItem`, `gld_AddFlat*`, `gld_AddMidWall`, `gld_MarkDLights`, `gld_MarkDShadow` e le `CALC_*` non esistono piu'.

## Ondata 7 del residuo a classi (#266): deleghe rimaste in `IdTech1`

Le routine libere portate a classi dalle ondate 1-6 avevano lasciato il nome storico come delega di 1-3 righe. L'ondata 7 ha tolto quelle con al massimo 5 file chiamanti (520 nomi per unit, chiamanti qualificati sulla classe) e ha lasciato le altre 553, elencate qui sotto con il primo motivo che vale (in quest'ordine: indirizzo, callback, stringa, omonimia, `Tools\`, molti chiamanti). Il conteggio dei chiamanti e' quello dei file fuori dalle unit che hanno la delega (`IdTech1`, `Framework`, `Games`, `Strumenti`, `IdTech4`, `Tests`, `Tools`), sulle copie per gioco insieme. Restano facciate anche i nomi che non sono deleghe a un metodo statico con lo stesso nome (servizi iniettati e routine libere `*_Configure*` del composition root, per esempio `gld_Configure*`: tabelle qui sopra).

**Aggiornamento (#273, 2026-12-15)**: tolte altre **91** deleghe, con i chiamanti qualificati sulla classe (`Tools\Verifica\247\Togli-Deleghe.ps1 -MaxCallers 1000`, con `-Isolated` per le copie isolate); ne restano **462**. Tolte: 25 con piu' di 5 chiamanti; 50 "omonimo" il cui omonimo era in una copia che non vede la unit (vecchio codice nei test: `Tests.EngineSystem.Legacy`, `Threading.Legacy`, `Hud.Legacy`, `Audio.OldSoundTables`, `Serializer.SaveGameName`; `Launcher_utils`; banchi `Tools\Verifica\83`, `168`, `175-world`), nella copia di un altro gioco (le `G_*` delle demo: `g_game` di Doom, Heretic e Strife, `g_demo` di Hexen; `D_GetSavePath`) o in uno shim di `Tests\Shim\Rules` (che ora ha la classe: `C_ExecuteCmd`, `G_IsOldDemoPlaying`); le 16 citate da `Tools\` fuori da `d_delphi` (banchi con il vecchio nome dietro `{$IF NOT DECLARED}`: `HarnessGl`, `HarnessScriptHost`, `ScriptHostDump`, `HarnessCompat.inc`; `hook-gl.patch`, `opengl\Genera-Patch.ps1`, `scripthost\Genera-Patch.ps1` e `Dump-L1.ps1` accettano il nome qualificato; `Prova-PUser.ps1` non cambia (la stringa con `P_GetMapNoJump` e' il testo vecchio, letto dal commit c6c8903c); le patch `hook-save-*`/`hook-scripthost*` di `scripthost` non si applicavano gia' prima, vedi `PIANO_RESIDUO_A_CLASSI.md` par. 4.4). Un sito dimenticato non compila: nessuno dei nomi tolti e' dichiarato altrove in un file che vede la unit. Restano, oltre a indirizzo, callback e stringa (non toccati): `d_delphi` (39: 33 omonimi, 6 molti) e `p_saveg`/`sv_save` (6), in lavoro su altri rami della #273; **`G_InitNew`, `R_NameForSideTexture`, `R_InitMobjTranslation`, `S_StartSequence` e `Z_Malloc`**, che si potrebbero togliere ma li chiamano `p_saveg`/`sv_save` (da togliere dopo l'integrazione di quei rami); gli omonimi voluti, scelti dalla `uses` tra software e OpenGL o tra giochi (`DoomMain` di `i_main` e `gl_main`, `I_FinishUpdate`, `I_ReadScreen32`, `I_ShutDownGraphics` di `i_video` e `gl_main`, `P_AnimateSurfaces` di `p_animdefs` e `p_anim`, `P_InitLightning` di `udmf_spec` e `p_anim`, `EVH_Thing*` di `udmf_things` e `p_things`) e i serializzatori `SV_InitializeSerializers`/`SV_ShutDownSerializers` dei quattro `sv_<gioco>` (accanto ai salvataggi).

**Aggiornamento (#273, parte 2, 2026-12-15)**: i motivi "stringa", "callback", "omonimo", "`Tools\`" e "molti" delle colonne qui sotto contavano il nome nel testo, senza distinguere i campi, le variabili e i metodi omonimi; il censimento e' stato rifatto con il compilatore (metodo della sezione "Residuo #273" in fondo: tutte le deleghe marcate `deprecated`, modifica non committata, build Win32 di 42 progetti, ogni `W1000` un sito; per ogni sito la riga dice se e' una chiamata, un `@Nome` o un valore procedurale). Le deleghe trovate erano **457** per unit (397 nomi; 36 in `d_delphi`), piu' 11 con la firma su piu' di due righe che il censimento non vedeva (`MT_Execute`, `MT_Execute4`, `MT_Execute6`, `MT_Execute8`, `MT_Execute12`, `MT_Execute16`, `DEH_ConfigureExport`, `PS_ConfigureWorldFunctions`, e tre di `psi_map` prese per indirizzo): 468 in tutto (408 nomi). Tolte: **229** per unit (194 nomi), tutte quelle i cui siti sono solo chiamate, con i chiamanti qualificati sul posto (nessun sito senza qualifica): i cinque nomi rimasti per i salvataggi (`G_InitNew`, `R_NameForSideTexture`, `R_InitMobjTranslation`, `S_StartSequence`, `Z_Malloc`), 158 nomi di `IdTech1` (tutti gli ex "stringa", "molti", "`Tools\`", gli omonimi in copie dei test, i gemelli di `gl_main` che ormai sono solo metodi, `EVH_Thing*`, `P_InitLightning`, `P_ForceLightning`), 23 di `d_delphi` e le 8 a firma lunga non prese per indirizzo. Restano **239** per unit (214 nomi), ognuna con un vincolo vero: tabella qui sotto, che sostituisce quella dell'ondata 7.

**Aggiornamento (#273, parte 3, 2026-12-16): le deleghe prese per indirizzo.** Censimento con `Tools\Verifica\273\Censisci-Indirizzi.ps1` (sola lettura: ogni delega di `IdTech1` con almeno un `@Nome` fuori dalla sua unit; dove va l'indirizzo, se il metodo e' `static`, se la firma e' quella della delega, se l'indirizzo e' confrontato o preso in una unit che questo lavoro non tocca): **199** deleghe per unit (181 nomi): le 196 della parte 2 fuori da `d_delphi` (comprese le tre di `psi_map` con la firma su piu' righe) meno `SH_ScoreTable` (il suo `@` e' di un campo del risultato, il censimento non la conta) piu' le 4 di `d_delphi`. Per tabella: 140 script (`ATable.Add` di `ps_import`, `DelphiDoom.Engine.Script.Routines`), 27 console (`C_AddCmd`), 25 azioni (`DEH_AddAction`), 3 variabili procedurali (`outproc`), 4 `C_AddCmd` scritte su piu' righe, 1 confrontata. Tutti i metodi erano gia' `static` con la firma della delega (l'unico avviso di firma, `R_CmdLightBoostFactor`, e' il valore di default del parametro scritto solo nell'interfaccia). Il vincolo 'indirizzo' non era tecnico: `@TClasse.Metodo` di un metodo `static` e' un puntatore a una routine con la stessa convenzione, e l'interprete, la console e il registro delle azioni la chiamano allo stesso modo (e senza il salto in piu' della delega). Il rischio vero e' un indirizzo **confrontato**: un sito con il nome vecchio e uno con il nuovo darebbero due puntatori diversi; togliere la delega lo esclude, perche' un sito dimenticato non compila.

**Tolte 195** con `Togli-Deleghe.ps1 -MaxCallers 1000` (a mano le tre a firma lunga), in cinque commit annullabili: gruppo A 13 (console, `outproc`, `A_SimpleDialog`), gruppo B 139 (tabelle degli script: `psi_map` 77, `psi_system` 36, `psi_globals` 12, `psi_game` 3, `psi_overlay` 10, `A_RunScript`), gruppo C 29 per unit (`g_game` dei quattro giochi, `g_demo` e `p_mapinfo` di Hexen; il comando `playdemo` sceglie `TGameDemoRoutines` o `TGameRoutines` con `{$IFDEF HEXEN}` in `DelphiDoom.Engine.Console.Screen`, come gia' faceva la `uses`), gruppo D 13 (armi di Radix), piu' `SH_ScoreTable` di `speed_race` (l'indirizzo era di un campo del risultato, non della routine). **Restano 5** (nel conteggio della parte 2 le prese per indirizzo erano 200 per unit, 196 fuori da `d_delphi` e 4 dentro: 200 - 195), per l'unit in cui stanno i siti o la delega, non per l'indirizzo in se': `TH_InterpretACS` (`p_acs`), il cui indirizzo e' scritto nel thinker e **confrontato** da `p_saveg` dei tre giochi e scritto da `sv_save` di Hexen (unit di un altro ramo della #273: si toglie con loro, 8 siti in 5 file); `IsDoubleInRange`, `IsExtendedInRange`, `IsFloatInRange`, `IsLongWordInRange`, deleghe di `d_delphi` (anch'essa di un altro ramo; l'unico sito e' `DelphiDoom.Engine.Script.Routines`). Dopo la parte 3, nel conteggio della parte 2, restano **44** deleghe per unit (239 - 195): 5 per indirizzo, 15 callback, 8 array aperto, 6 omonimi della RTL o di Windows, 10 omonimi voluti scelti dalla `uses`. Lo schema di `Togli-Deleghe.ps1` (una routine il cui corpo e' solo la chiamata al metodo omonimo, firme su piu' righe comprese) ne trova in `IdTech1` 248 alla base `e86abd60b` e 53 dopo: conta anche alcune `*_Configure*` e routine del composition root non elencate qui.

**Le variabili prese per indirizzo dalla tabella delle opzioni (#273, parte 3)**: non sono deleghe (le 199 sono tutte routine), ma il loro vincolo e' quello che ha prodotto il difetto di `usegamma` (un `byte` letto e scritto come `Integer` attraverso un puntatore senza tipo). Ora `default_t` (`DelphiDoom.Engine.Configuration.Defs.Types`) ha un campo per tipo (`integerlocation`, `cardinallocation`, `booleanlocation`, `stringlocation`) e `m_defs` e' compilata con `{$TYPEDADDRESS ON}`: una variabile di un altro tipo non compila (provato: `usegamma: byte` da' E2010 in `m_defs`); `TEngineConfigurationRows` rifiuta una riga il cui campo non e' del suo `_type` e una variabile del renderer di un altro tipo (le variabili dei renderer portano il tipo del campo del loro record, `TEngineConfigurationLocation.Kind`); `{$TYPEDADDRESS ON}` anche nelle quattro unit delle opzioni dei renderer e intorno a `RegisterExtraKey` di Radix e Speed. `lightboostfactor` e' un `Cardinal`: riga `cardinallocation`, letta e scritta come intero come prima. `Controlla-Defs.ps1` resta come conferma sul `.map`. Le variabili restano globali: il legame per indirizzo e' ora tipizzato, non tolto (vale anche per i menu, `pmi.pBoolVal := @...`, non toccati).

| Motivo | Nomi (ondata 7) | Nomi (#273) | Per unit (#273, parte 2) |
|---|---:|---:|---:|
| preso per indirizzo (`@Nome`: tabelle di azioni, comandi, DeHackEd, script, interprete) | 200 | 200 | 196 |
| passato come valore procedurale (callback del composition root di Radix e Speed, `OnExportCheck`) | 27 | 27 | 15 |
| array aperto (`I_Error`, `I_Warning`, `I_DevError`, `I_DevWarning`, `DEH_AddAction`) | - | - | 5 |
| il nome compare da solo in una stringa | 155 | 155 | 0 |
| omonimo voluto, scelto dalla `uses` per gioco da un chiamante comune (`G_CheckDemoStatus` e `G_ConfigureFiles` di `g_game` e `g_demo`, `P_AnimateSurfaces` di `p_animdefs` e `p_anim`) | 115 | 65 | 10 |
| citato da patch, script o harness di `Tools\` | 21 | 5 | 0 |
| piu' di 5 file chiamanti | 35 | 10 | 0 |
| **totale `IdTech1` fuori da `d_delphi`** | **553** | **462** | **226** |
| `d_delphi` (sezione "Residuo #273" in fondo) | | 36 | 13 |

Note del censimento: dcc scrive il percorso troncato per i nomi di file lunghi (`...GlLightmap.Calculator.p`, senza riga) e per i sorgenti trovati nel percorso di ricerca solo il nome del file (`d_main.pas(2015)`, da risolvere con la cartella del progetto); per le chiamate con un array aperto su piu' righe la riga del `W1000` e' quella della chiusura. Le copie del vecchio codice nei test (`Tests.*.Old*`, `*.Legacy`) dichiarano i nomi per conto loro e non si toccano; gli shim (`Tests\Shim\Rules\z_zone`, `g_game`; `Tests\Shim\OpenGlGame\d_delphi`) hanno i metodi delle classi; `HarnessScriptHost` tiene `R_NameForSideTexture` e `PS_AddSourceScript` dietro `{$IF NOT DECLARED}`. Gli omonimi voluti si potrebbero qualificare con `{$IFDEF HEXEN}` sul posto (come `P_ForceLightning` in `DelphiDoom.Engine.Script.SectorSpecials`), ma i siti stanno in unit comuni (`DelphiDoom.Engine.Net.Services`, `Parity.Adapter`, `System.FatalErrorSteps`, `Composition`, `p_tick`): restano.

| Unit (classe) | Motivo (#273, parte 2) | Nomi |
|---|---|---|
| `d_delphi` (`TDelphiRoutines`) | array aperto: **tolte (#275)** | `fprintf`, `printf`, `sprintf` |
| `d_delphi` (`TDelphiRoutines`) | omonimo della RTL o di Windows | `FreeAndNil`, `ZeroMemory`, `tan` |
| `deh_base` (`TDehBaseRoutines`) | array aperto | `DEH_AddAction` |
| `deh_base` (`TDehBaseRoutines`) | indirizzo: **tolte (parte 3)** | `DEH_ParseFile`, `DEH_ParseLumpName`, `DEH_PrintActions`, `DEH_PrintCurrentSettings`, `DEH_SaveCurrentSettings`, `DEH_SaveMobjInfoCSV`, `DEH_SaveSpritesCSV`, `DEH_SaveStatesCSV` |
| `g_demo` (`TGameDemoRoutines`) | indirizzo: **tolte (parte 3)** | `G_CmdPlayDemo` |
| `g_demo` (`TGameDemoRoutines`) | omonimo voluto | `G_CheckDemoStatus`, `G_ConfigureFiles` |
| `g_game` (`TGameRoutines`) | indirizzo: **tolte (parte 3)** | `G_CmdNewGame`, `G_CmdPlayDemo`, `G_CmdSaveGame`, `G_CmdTestMap`, `G_Completed` (Hexen), `G_ExitLevel`, `G_LoadGame`, `G_ScreenShot`, `G_SecretExitLevel` |
| `g_game` (`TGameRoutines`) | omonimo voluto | `G_CheckDemoStatus`, `G_ConfigureFiles` (Doom, Heretic, Strife) |
| `i_io` (`TIoRoutines`) | indirizzo: **tolte (parte 3)** | `I_IOMessageBox` |
| `i_startup` (`TStartupConsoleRoutines`) | indirizzo: **tolte (parte 3)** | `SUC_Outproc` |
| `i_system` (`TSystemRoutines`) | array aperto | `I_DevError`, `I_DevWarning`, `I_Error`, `I_Warning` |
| `i_system` (`TSystemRoutines`) | indirizzo: **tolte (parte 3)** | `I_Quit` |
| `p_acs` (`TAcsScriptRoutines`) | indirizzo, confrontato da `p_saveg` (resta) | `TH_InterpretACS` |
| `p_anim` (`THexenAnimationRoutines`) | omonimo voluto | `P_AnimateSurfaces` |
| `p_animdefs` (`TAnimDefsRoutines`) | omonimo voluto | `P_AnimateSurfaces` |
| `p_mapinfo` (`TMapInfoRoutines`) | indirizzo: **tolte (parte 3)** | `P_GetMapNextMap`, `P_TranslateMap` |
| `p_simpledialog` (`TSimpleDialogRoutines`) | indirizzo: **tolte (parte 3)** | `A_SimpleDialog` |
| `ps_main` (`TScriptMainRoutines`) | callback | `ScriptOnExportCheck` |
| `ps_main` (`TScriptMainRoutines`) | indirizzo: **tolte (parte 3)** | `A_RunScript` |
| `psi_game` (`TScriptGameImports`) | indirizzo: **tolte (parte 3)** | `PS_P_PointOnLineSide`, `PS_R_PointInSector`, `PS_R_PointInSubSector` |
| `psi_globals` (`TScriptGlobalImports`) | indirizzo: **tolte (parte 3)** | i 12 `PS_Get*`/`PS_Set*` di `Map` e `World` |
| `psi_map` (`TScriptMapImports`) | indirizzo: **tolte (parte 3)** | i 77 `PS_*` delle funzioni di mappa (soffitti, pavimenti, porte, luci, piattaforme, pilastri, polyobj; con `PS_Floor_Waggle`, `PS_Light_Strobe`, `PS_Polyobj_DoorSlide`) |
| `psi_overlay` (`TScriptOverlayImports`) | indirizzo: **tolte (parte 3)** | i 10 `A_Overlay*` |
| `psi_system` (`TScriptSystemImports`) | indirizzo: **tolte (parte 3)** | i 36 `PS_*` di sistema (console, matematica, `PS_Merge*Arrays`, `PS_Write*`, `PS_Format`) |
| `r_lights` (`TRendererLights`) | indirizzo: **tolte (parte 3)** | `R_CmdLightBoostFactor` |
| `radix_controls`, `radix_intermission`, `radix_saveg`, `radix_wipe` | callback | `RX_TiccmdKeys`, `RX_Intermission_Start`, `RX_LoadGame`, `RX_SaveGame`, `RX_ScriptLoadGame`, `RX_ScriptSaveGame`, `RX_WipeFade` |
| `radix_weapons` (`TRadixWeaponsRoutines`) | indirizzo: **tolte (parte 3)** | i 13 `A_*` delle armi |
| `speed_controls`, `speed_intermission`, `speed_race`, `speed_saveg` | callback | `SH_TiccmdKeys`, `SH_Intermission_Start`, `SH_StartLevel`, `SH_LoadGame`, `SH_SaveGame`, `SH_ScriptLoadGame`, `SH_ScriptSaveGame` |
| `speed_race` (`TSpeedRaceRoutines`) | indirizzo: **tolte (parte 3)** | `SH_ScoreTable` |

La tabella dell'ondata 7 (prima della parte 2), con i motivi contati sul testo:

| Unit (classe) | Motivo | Nomi (per i molti chiamanti: numero di file) |
|---|---|---|
| `c_utils` (`TConsoleUtilityRoutines`) | stringa | `C_RegisterUtilityCommands` |
| `deh_base` (`TDehBaseRoutines`) | indirizzo | `DEH_ParseFile`, `DEH_ParseLumpName`, `DEH_PrintActions`, `DEH_PrintCurrentSettings`, `DEH_SaveCurrentSettings`, `DEH_SaveMobjInfoCSV`, `DEH_SaveSpritesCSV`, `DEH_SaveStatesCSV` |
| `deh_base` (`TDehBaseRoutines`) | callback | `DEH_ParseText` |
| `deh_base` (`TDehBaseRoutines`) | stringa | `DEH_ActorDeclaration`, `DEH_AddAction`, `DEH_CurrentActordef`, `DEH_CurrentSettings`, `DEH_CurrentStateOwners`, `DEH_CurrentWeapondef`, `DEH_SpritesCSV` |
| `g_demo` (`TGameDemoRoutines`) | indirizzo | `G_CmdPlayDemo` |
| `g_demo` (`TGameDemoRoutines`) | stringa | `G_CheckDemoStatus`, `G_ConfigureFiles`, `G_DeferedPlayDemo`, `G_DoPlayDemo` |
| `g_game` (`TGameRoutines`) | indirizzo | `G_CmdNewGame`, `G_CmdPlayDemo`, `G_CmdSaveGame`, `G_CmdTestMap`, `G_Completed`, `G_ExitLevel`, `G_LoadGame`, `G_NeedsCompatibilityMode`, `G_PlayingEngineVersion`, `G_ScreenShot`, `G_SecretExitLevel` |
| `g_game` (`TGameRoutines`) | stringa | `G_CheckDemoStatus`, `G_ConfigureEndoom`, `G_ConfigureFiles`, `G_ConfigureInput`, `G_ConfigureLevel`, `G_ConfigureNetGame`, `G_ConfigureScreenshot`, `G_DeathMatchSpawnPlayer`, `G_DeferedPlayDemo`, `G_DoLoadGame`, `G_Ticker` |
| `g_game` (`TGameRoutines`) | molti | `G_InitNew` (6; la chiamano `p_saveg`/`sv_save`) |
| `gl_main` (`TGlMainRoutines`) | stringa | `I_SetPalette` |
| `gl_main` (`TGlMainRoutines`) | omonimo | `DoomMain`, `I_FinishUpdate`, `I_ReadScreen32`, `I_ShutDownGraphics` |
| `i_io` (`TIoRoutines`) | indirizzo | `I_IOMessageBox` |
| `i_main` (`TEntryPointRoutines`) | stringa | `I_ConfigureWindowMessages` |
| `i_main` (`TEntryPointRoutines`) | omonimo | `DoomMain` |
| `i_midi` (`TMidiRoutines`) | stringa | `I_PlayMidi` |
| `i_mikplay` (`TMikRoutines`) | stringa | `I_InitMik`, `I_PlayMik` |
| `i_net` (`TNetOptionRoutines`) | stringa | `I_InitNetwork` |
| `i_startup` (`TStartupConsoleRoutines`) | indirizzo | `SUC_Outproc` |
| `i_system` (`TSystemRoutines`) | indirizzo | `I_Quit` |
| `i_system` (`TSystemRoutines`) | callback | `I_GetExeImageSize`, `I_IsCDRomDrive`, `I_VersionBuilt` |
| `i_system` (`TSystemRoutines`) | stringa | `I_DevError`, `I_DevWarning`, `I_Error`, `I_Warning` |
| `i_tmp` (`TTempFileRoutines`) | stringa | `I_DeclareTempFile`, `I_NewTempFile` |
| `i_video` (`TVideoOutputRoutines`) | stringa | `I_ChangeFullScreen`, `I_ConfigureDisplayModes`, `I_ConfigureVideoOutput`, `I_SetPalette` |
| `i_video` (`TVideoOutputRoutines`) | omonimo | `I_FinishUpdate`, `I_ReadScreen32`, `I_ShutDownGraphics` |
| `info_common` (`TInfoCommonRoutines`) | stringa | `Info_CheckSpriteNumForName`, `Info_CheckStates`, `Info_GetSpriteNumForName`, `Info_InitStateOwners`, `Info_States` |
| `m_argv` (`TArgvRoutines`) | stringa | `M_CheckParmCDROM`, `M_InitArgv`, `M_SaveFileName` |
| `mt_utils` (`TWorkerRoutines`) | stringa | `MT_Init`, `MT_Iterate`, `MT_WaitTasks` |
| `p_acs` (`TAcsScriptRoutines`) | indirizzo | `TH_InterpretACS` |
| `p_acs` (`TAcsScriptRoutines`) | stringa | `P_ConfigureAcs`, `P_LoadACScripts`, `P_StartACS` |
| `p_ambient` (`TAmbientSoundRoutines`) | stringa | `P_AddAmbientSfx`, `P_AmbientSound` |
| `p_anim` (`THexenAnimationRoutines`) | callback | `P_ForceLightning` |
| `p_anim` (`THexenAnimationRoutines`) | stringa | `P_InitFTAnims` |
| `p_anim` (`THexenAnimationRoutines`) | omonimo | `P_AnimateSurfaces`, `P_InitLightning` |
| `p_animdefs` (`TAnimDefsRoutines`) | omonimo | `P_AnimateSurfaces` |
| `p_mapinfo` (`TMapInfoRoutines`) | indirizzo | `P_GetMapNextMap`, `P_TranslateMap` |
| `p_saveg` (`TSaveGameRoutines`) | stringa | `P_ConfigureFiles`, `P_UnArchivePlayers`, `P_UnArchiveSpecials`, `P_UnArchiveThinkers`, `P_UnArchiveWorld` |
| `p_saveg` (`TSaveGameRoutines`) | omonimo | `P_ArchiveScreenShot`, `P_DeclareSaveRecords`, `P_UnArchiveScreenShot` |
| `p_serializer` (`TSerializer`) | stringa | `P_ReserveRecord`, `P_SaveRecords` |
| `p_simpledialog` (`TSimpleDialogRoutines`) | indirizzo | `A_SimpleDialog` |
| `p_things` (`THexenThingRoutines`) | omonimo | `EVH_ThingActivate`, `EVH_ThingDeactivate`, `EVH_ThingDestroy`, `EVH_ThingProjectile`, `EVH_ThingRemove`, `EVH_ThingSpawn` |
| `ps_import` (`TScriptImportRoutines`) | stringa | `PS_ConfigureGameFunctions`, `PS_ConfigureHostServices` |
| `ps_main` (`TScriptMainRoutines`) | indirizzo | `A_RunScript` |
| `ps_main` (`TScriptMainRoutines`) | callback | `ScriptOnExportCheck` |
| `ps_main` (`TScriptMainRoutines`) | stringa | `PS_AddCompiledScript`, `PS_AddSourceScript`, `PS_ConfigureStateServices`, `PS_Init`, `PS_LinkScriptEvents` |
| `psi_game` (`TScriptGameImports`) | indirizzo | `PS_P_PointOnLineSide`, `PS_R_PointInSector`, `PS_R_PointInSubSector` |
| `psi_game` (`TScriptGameImports`) | stringa | `PS_ConfigureActorFunctions`, `PS_ConfigureMobjFunctions` |
| `psi_globals` (`TScriptGlobalImports`) | indirizzo | `PS_GetMapFloat`, `PS_GetMapInt`, `PS_GetMapStr`, `PS_GetWorldFloat`, `PS_GetWorldInt`, `PS_GetWorldStr`, `PS_SetMapFloat`, `PS_SetMapInt`, `PS_SetMapStr`, `PS_SetWorldFloat`, `PS_SetWorldInt`, `PS_SetWorldStr` |
| `psi_globals` (`TScriptGlobalImports`) | stringa | `PS_ConfigureVariables` |
| `psi_map` (`TScriptMapImports`) | indirizzo | `PS_Ceiling_CrushAndRaise`, `PS_Ceiling_CrushRaiseAndStay`, `PS_Ceiling_CrushStop`, `PS_Ceiling_LowerAndCrush`, `PS_Ceiling_LowerByValue`, `PS_Ceiling_LowerByValueTimes8`, `PS_Ceiling_LowerToFloor`, `PS_Ceiling_LowerToHighestFloor`, `PS_Ceiling_LowerToLowest`, `PS_Ceiling_MoveToValue`, `PS_Ceiling_MoveToValueAndCrush`, `PS_Ceiling_MoveToValueTimes8`, `PS_Ceiling_RaiseByValue`, `PS_Ceiling_RaiseByValueTimes8`, `PS_Ceiling_RaiseToHighestFloor`, `PS_Door_Close`, `PS_Door_CloseWaitOpen`, `PS_Door_Open`, `PS_Door_Raise`, `PS_Floor_CrushStop`, `PS_Floor_LowerByValue`, `PS_Floor_LowerByValueTimes8`, `PS_Floor_LowerInstant`, `PS_Floor_LowerToHighest`, `PS_Floor_LowerToLowest`, `PS_Floor_LowerToLowestCeiling`, `PS_Floor_LowerToNearest`, `PS_Floor_MoveToValue`, `PS_Floor_MoveToValueTimes8`, `PS_Floor_RaiseAndCrush`, `PS_Floor_RaiseAndCrushDoom`, `PS_Floor_RaiseByTexture`, `PS_Floor_RaiseByValue`, `PS_Floor_RaiseByValueTimes8`, `PS_Floor_RaiseInstant`, `PS_Floor_RaiseToCeilingNoChange`, `PS_Floor_RaiseToHighest`, `PS_Floor_RaiseToLowestCeiling`, `PS_Floor_RaiseToNearest`, `PS_Floor_ToCeilingInstantNoChange`, `PS_FloorAndCeiling_LowerByValue`, `PS_FloorAndCeiling_LowerRaise`, `PS_FloorAndCeiling_RaiseByValue`, `PS_Light_ChangeToValue`, `PS_Light_Fade`, `PS_Light_Flicker`, `PS_Light_ForceLightning`, `PS_Light_ForceLightningTics`, `PS_Light_Glow`, `PS_Light_LowerByValue`, `PS_Light_MaxNeighbor`, `PS_Light_MinNeighbor`, `PS_Light_RaiseByValue`, `PS_Light_StrobeDoom`, `PS_Pillar_Build`, `PS_Pillar_BuildAndCrush`, `PS_Pillar_Open`, `PS_Plat_DownByValue`, `PS_Plat_DownWaitUpStay`, `PS_Plat_DownWaitUpStayLip`, `PS_Plat_PerpetualRaise`, `PS_Plat_PerpetualRaiseLip`, `PS_Plat_UpByValue`, `PS_Plat_UpNearestWaitDownStay`, `PS_Plat_UpWaitDownStay`, `PS_Polyobj_DoorSwing`, `PS_Polyobj_Move`, `PS_Polyobj_MoveTimes8`, `PS_Polyobj_OR_Move`, `PS_Polyobj_OR_MoveTimes8`, `PS_Polyobj_OR_RotateLeft`, `PS_Polyobj_OR_RotateRight`, `PS_Polyobj_RotateLeft`, `PS_Polyobj_RotateRight` |
| `psi_map` (`TScriptMapImports`) | stringa | `PS_ConfigureSectorSpecials` |
| `psi_overlay` (`TScriptOverlayImports`) | indirizzo | `A_OverlayClear`, `A_OverlayDrawCenterText`, `A_OverlayDrawLeftText`, `A_OverlayDrawLine`, `A_OverlayDrawPatch`, `A_OverlayDrawPatchStretched`, `A_OverlayDrawPixel`, `A_OverlayDrawRect`, `A_OverlayDrawRightText`, `A_OverlayDrawText` |
| `psi_overlay` (`TScriptOverlayImports`) | stringa | `PS_CreateOverlayDrawer`, `PS_OverlayFunctions` |
| `psi_system` (`TScriptSystemImports`) | indirizzo | `PS_BreakPoint`, `PS_ConsoleCommand`, `PS_Cos360`, `PS_Even`, `PS_FineCosine`, `PS_FineSine`, `PS_FineTangent`, `PS_Format`, `PS_GetConsoleBool`, `PS_GetConsoleInt`, `PS_GetConsoleStr`, `PS_IFF`, `PS_IFI`, `PS_IFS`, `PS_IsPrime`, `PS_LevelTime`, `PS_MergeDoubleArrays`, `PS_MergeExtendedArrays`, `PS_MergeInt64Arrays`, `PS_MergeIntegerArrays`, `PS_MergeLongWordArrays`, `PS_MergeSingleArrays`, `PS_Odd`, `PS_OutputDebugString`, `PS_OutputDebugStringFmt`, `PS_RandomRange`, `PS_SetConsoleBool`, `PS_SetConsoleInt`, `PS_SetConsoleStr`, `PS_Sin360`, `PS_Tan`, `PS_Tan360`, `PS_Write`, `PS_WriteFmt`, `PS_Writeln`, `PS_WritelnFmt` |
| `psi_system` (`TScriptSystemImports`) | stringa | `PS_ConfigureSystem` |
| `r_aspect` (`TRendererAspect`) | stringa | `R_InitAspect` |
| `r_cache_main` (`TRendererCacheMain`) | stringa | `R_Clear32Cache`, `R_Init32Cache`, `R_ShutDown32Cache` |
| `r_colormaps` (`TRendererColormaps`) | stringa | `R_InitCustomColormaps`, `R_ShutDownCustomColormaps` |
| `r_data` (`TRendererData`) | stringa | `R_FlatNumForName`, `R_FreeMemory`, `R_InitData`, `R_NewFlatNumForLump`, `R_PrecacheLevel`, `R_SafeTextureNumForName`, `R_SetupLevel`, `R_TextureNumForName` |
| `r_data` (`TRendererData`) | molti | `R_NameForSideTexture` (7; la chiamano `p_saveg`/`sv_save`) |
| `r_debug` (`TRendererDebug`) | stringa | `R_CheckClipItem`, `R_CheckClipTable`, `R_DebugCheckVisPlane` |
| `r_fake3d` (`TRendererFake3D`) | stringa | `R_InitFake3D`, `R_ShutDownFake3D` |
| `r_lights` (`TRendererLights`) | indirizzo | `R_CmdLightBoostFactor` |
| `r_lights` (`TRendererLights`) | stringa | `R_ShutDownLightBoost` |
| `r_pk3textures` (`TRendererPk3Textures`) | stringa | `R_ConfigurePK3Flats`, `R_InitPK3Textures` |
| `r_precalc` (`TRendererPrecalc`) | stringa | `R_InitPrecalc`, `R_ShutDownPrecalc` |
| `r_things_sortvissprites` (`TRendererSpriteSort`) | stringa | `R_SortVisSprites`, `R_SortVisSpritesMT` |
| `r_translations` (`TRendererTranslations`) | stringa | `R_InitTranslations`, `R_ShutDownTranslations` |
| `r_translations` (`TRendererTranslations`) | molti | `R_InitMobjTranslation` (7; la chiamano `p_saveg`/`sv_save`) |
| `radix_codepointers` (`TRadixCodePointersRoutines`) | indirizzo | `A_AmbientSound`, `A_AmbientSoundFV`, `A_BarrelExplosion`, `A_CanSpawnChildren`, `A_CheckPlayerAndExplode`, `A_DroneExplosion`, `A_DropFarTarget`, `A_IdleExplode`, `A_LimitBounceControl`, `A_NoBobing`, `A_NoCanSpawnChildren`, `A_PlayerFloorSlide`, `A_PlayerPain`, `A_SpawnChildEx`, `A_VericalLookForPlayers`, `A_VerticalMissileDown`, `A_VerticalMissileUp`, `A_WallBounceFactor` |
| `radix_controls` (`TRadixControlsRoutines`) | callback | `RX_TiccmdKeys` |
| `radix_intermission` (`TRadixIntermissionRoutines`) | callback | `RX_Intermission_Start` |
| `radix_logic` (`TRadixLogicRoutines`) | stringa | `RX_LoadLevelLogic`, `RX_ReadThingExtras` |
| `radix_map_extra` (`TRadixMapExtraRoutines`) | stringa | `RX_LoadRadixMapInfo` |
| `radix_pickups` (`TRadixPickupsRoutines`) | stringa | `RX_InitActors` |
| `radix_saveg` (`TRadixSaveGameRoutines`) | callback | `RX_LoadGame`, `RX_SaveGame`, `RX_ScriptLoadGame`, `RX_ScriptSaveGame` |
| `radix_saveg` (`TRadixSaveGameRoutines`) | stringa | `RX_ConfigureSaveGame` |
| `radix_score` (`TRadixScoreRoutines`) | stringa | `RX_LoadScoreTable`, `RX_SaveScoreTable` |
| `radix_version` (`TRadixVersionRoutines`) | stringa | `RX_RadixVersion` |
| `radix_weapons` (`TRadixWeaponsRoutines`) | indirizzo | `A_FireRadixEnhancedEPC`, `A_FireRadixGravityWave`, `A_FireRadixNuke`, `A_FireRadixPhaseTorpedo`, `A_FireRadixPlasma`, `A_FireRadixPlasmaSpread`, `A_FireRadixSeekingMissiles`, `A_FireRadixStandardEPC`, `A_FireRadixSuperEPC1`, `A_FireRadixSuperEPC2`, `A_LowerRadixWeapon`, `A_PhaseTorpedoSplit`, `A_RaiseRadixWeapon` |
| `radix_wipe` (`TRadixWipeRoutines`) | callback | `RX_WipeFade` |
| `s_pk3sounds` (`TPk3SoundRoutines`) | stringa | `W_InitPK3Sounds` |
| `s_sndseq` (`TSoundSequenceRoutines`) | stringa | `S_InitSequenceScript` |
| `s_sndseq` (`TSoundSequenceRoutines`) | molti | `S_StartSequence` (6; la chiama `sv_save`) |
| `sc_consts` (`TScriptConstRoutines`) | stringa | `SC_AddConst` |
| `sc_states` (`TStateNamesRoutines`) | stringa | `P_GetStateFromName` |
| `sounds` (`TSoundsRoutines`) | stringa | `S_GetMusicNumForName`, `S_GetSoundNameForNum`, `S_GetSoundNumForName` |
| `speed_controls` (`TSpeedControlsRoutines`) | callback | `SH_TiccmdKeys` |
| `speed_intermission` (`TSpeedIntermissionRoutines`) | callback | `SH_Intermission_Start` |
| `speed_race` (`TSpeedRaceRoutines`) | indirizzo | `SH_ScoreTable` |
| `speed_race` (`TSpeedRaceRoutines`) | callback | `SH_StartLevel` |
| `speed_saveg` (`TSpeedSaveGameRoutines`) | callback | `SH_LoadGame`, `SH_SaveGame`, `SH_ScriptLoadGame`, `SH_ScriptSaveGame` |
| `sv_doom` (`TWorldSerializerRoutines`) | omonimo | `SV_InitializeSerializers`, `SV_ShutDownSerializers` |
| `sv_heretic` (`TWorldSerializerRoutines`) | omonimo | `SV_InitializeSerializers`, `SV_ShutDownSerializers` |
| `sv_hexen` (`TWorldSerializerRoutines`) | omonimo | `SV_InitializeSerializers`, `SV_ShutDownSerializers` |
| `sv_save` (`THexenSaveRoutines`) | stringa | `SV_ConfigureFiles`, `SV_LoadGame` |
| `sv_save` (`THexenSaveRoutines`) | omonimo | `P_ArchiveScreenShot`, `P_DeclareSaveRecords`, `P_UnArchiveScreenShot` |
| `sv_strife` (`TWorldSerializerRoutines`) | omonimo | `SV_InitializeSerializers`, `SV_ShutDownSerializers` |
| `v_displaymode` (`TDisplayModeRoutines`) | stringa | `V_ConfigureConsole` |
| `v_video` (`TVideoRoutines`) | callback | `V_ScreensSize`, `V_ShadeBackground` |
| `v_video` (`TVideoRoutines`) | stringa | `V_ConfigureGamma`, `V_CopyRawDataToScreen`, `V_InitDrawTextures`, `V_PageDrawer`, `V_ShrinkFlatTo64x64`, `V_TileScreen8` |
| `z_zone` (`TZoneRoutines`) | stringa | `Z_ChangeTag`, `Z_CheckHeap`, `Z_CheckMemory`, `Z_ConfigureZone`, `Z_FileDumpHeap`, `Z_Free`, `Z_FreeTags`, `Z_Realloc`, `Z_Size` |
| `z_zone` (`TZoneRoutines`) | omonimo | `Z_Malloc` (omonimo solo nello shim di `Tests\Shim\Rules`: si toglie dopo `p_saveg`/`sv_save`, che lo chiamano) |

## Residuo #273: deleghe di `d_delphi`

**Metodo**: i motivi dell'ondata 7 (sopra) contavano il nome nel testo, senza distinguere maiuscole: `fname`, `fpath`, `fsize` e `intval` erano "callback" per campi e variabili omonimi (`FPath`, `FSize`, `fname`); `_SH*`, `tolower` e `fabs` erano "stringa" per le etichette dei test di parita'; molti "omonimi" erano metodi di altre classi. Qui il censimento e' quello del compilatore: tutte le 70 deleghe marcate `deprecated` (modifica non committata) e build Win32 dei 10 giochi, dei 4 `ddc_*` e delle 16 suite che compilano `d_delphi`; ogni `W1000` e' un sito che si lega alla delega. Attenzione per chi lo rifa': dcc tronca i percorsi lunghi (`...GlLightmap.Calculator.pWarning: W1000 ...`, senza riga), quelle righe vanno lette a mano.

**Tolte** (34, commit della #273): senza nessun sito, 21 (`_SHL`, `_SHR`, `_SHR1`, `_SHR2`, `_SHR3`, `_SHR4`, `_SHR7`, `_SHR8`, `_SHR14`, `_SHRW`, `memmove`, `pDiff`, `MinI`, `IsZeroes`, `isdigit`, `fixpathname`, `firstword`, `firstword_ch`, `secondword`, `lastword`, `parsefirstword`); con al piu' 4 file chiamanti, qualificati `TDelphiRoutines.X` sul posto, 13 (`GetIntegerInRange`, `fpath`, `intval`, `_SHLW`, `memcpy`, `memset`, `StringVal`, `IsIntegerInRange`, `tolower`, `wordstolist`, `strlower`, `findfile`, `fabs`). `fpath` in `m_argv` e' poi `ExtractFilePath` (corpo identico, provato). `Tests\Shim\OpenGlGame\d_delphi.pas` ha `TDelphiRoutines.StringVal` per le suite `OpenGl.<Gioco>`.

**Restano** (36), numero di file dal censimento del compilatore:

| Motivo | Nomi |
|---|---|
| preso per indirizzo (tabella `DelphiDoom.Engine.Script.Routines`) | `IsDoubleInRange`, `IsExtendedInRange`, `IsFloatInRange`, `IsLongWordInRange` |
| array aperto (non si toccano: decisione della #273) | `sprintf` (42), `printf` (92), `fprintf` (5) |
| omonimo della RTL o di Windows: un sito dimenticato si legherebbe a quello senza errore | `FreeAndNil` (SysUtils, 20), `StrLCopy` (SysUtils, 1: `Tests.AsmParity.Text`), `ZeroMemory` (Windows, 9), `MkDir` (System, 14), `tan` (Math, 1), `CopyFile` (Windows, 1: `Hexen\sv_save`) |
| chiamanti nei salvataggi (`p_saveg`, `sv_save`: lavoro a parte della #273) | `fsize` (4, tutti nei salvataggi) |
| piu' di 5 file chiamanti | `splitstring` (6), `StrIsInteger` (6), `Pos1` (7), `fopen` (7), `findfiles` (7), `decide` (9), `atof` (9), `splitstring_ch` (10), `strtrim` (10), `fname` (10), `fext` (11), `CharPos` (13), `fexists` (25, anche nei salvataggi), `mallocz` (25), `IntToStrZfill` (28), `toupper` (28), `malloc` (29), `realloc` (29), `atoi` (38), `itoa` (50), `memfree` (51), `strupper` (62) |

**Equivalenti della RTL**: `fexists`, `fext`, `fname` e `fpath` hanno il corpo uguale a `FileExists`, `ExtractFileExt`, `ExtractFileName`, `ExtractFilePath` (stessi risultati su 14 percorsi, programma di prova fuori dal repository); `memcpy`/`memmove` sono `Move` (calde: non si sostituiscono). Solo `fpath` e' stata sostituita: per `fext` e `fname` 11 dei chiamanti non hanno `SysUtils` nella `uses` e aggiungerla cambierebbe a quale unit si legano `FreeAndNil` e `StrLCopy`; `fexists` ha chiamanti nei salvataggi e due classi con un metodo `FileExists` (`TEngineProgramEnvironment`, `TEngineConsoleFileSystem`: dentro, il nome semplice chiamerebbe il metodo).

**Parte 2 (#273, 2026-12-15)**: tolte altre **23** deleghe, chiamanti qualificati `TDelphiRoutines.X` solo nei siti dati dal compilatore (circa 1290 chiamate in 200 file), mai sul testo: `fname`, `fsize`, `fext` sono anche campi e variabili (`FSize` di `TDMemoryStream`, il parametro `fname` di molte routine), e una sostituzione testuale li avrebbe toccati. Tolte: `fsize` e `fexists` (con i salvataggi), poi `CharPos`, `IntToStrZfill`, `Pos1`, `StrIsInteger`, `atof`, `atoi`, `decide`, `fext`, `findfiles`, `fname`, `fopen`, `itoa`, `malloc`, `mallocz`, `memfree`, `realloc`, `splitstring`, `splitstring_ch`, `strtrim`, `strupper`, `toupper`. Le copie del vecchio codice nei test (`OldSoundTables`, `MapInfo.MapName`, `Configuration.Legacy`, `Voxel.OldMeshOptimizer`...) hanno le loro routine e non cambiano; `Tests\Shim\OpenGlGame\d_delphi` ha `TDelphiRoutines.realloc` e `strupper` per `GlInitializer` e `GlScene.LightMarker`. **Restano 13**: indirizzo 4 (`IsDoubleInRange`, `IsExtendedInRange`, `IsFloatInRange`, `IsLongWordInRange`), array aperto 3 (`sprintf`, `printf`, `fprintf`), omonime della RTL o di Windows 6 (`FreeAndNil`, `StrLCopy`, `ZeroMemory`, `MkDir`, `tan`, `CopyFile`: un sito dimenticato in una configurazione non compilata si legherebbe a quella senza errore).

**Equivalenti della RTL, valutazione della parte 2**: `fexists`, `fext` e `fname` restano `TDelphiRoutines.X` e non diventano `FileExists`, `ExtractFileExt`, `ExtractFileName`. Su 25, 11 e 10 file chiamanti, 17, 9 e 6 non hanno `SysUtils` nella `uses`. Controllato solo questo: tra quei file, chiamate nude di `FreeAndNil` o `StrLCopy` (le routine che `d_delphi` ha in comune con `SysUtils`) ci sono solo in `ps_main`; non sono stati controllati i tipi e le costanti in comune ne' la posizione di `SysUtils` nella `uses`. La qualifica sulla classe non cambia nessun legame e nessun byte chiamato; la sostituzione con la RTL, se si vuole, va fatta file per file con `Controlla-Rebinding` (qui non e' stata fatta, quindi `Controlla-Rebinding` non e' stato eseguito per lei).

**Parte 3 (#273, 2026-12-16)**: tolte altre **7** deleghe di `d_delphi` (da 13 a **6**) e **nessuna** nei salvataggi (`p_saveg` di Doom, Heretic, Strife e `sv_save` non hanno piu' routine libere dalla parte 2: i corpi sono in classi statiche, `TSaveGameRoutines` e le sorelle). Tolte: `IsLongWordInRange`, `IsFloatInRange`, `IsDoubleInRange`, `IsExtendedInRange` (l'unico sito per indirizzo era `DelphiDoom.Engine.Script.Routines`: `@TDelphiRoutines.X`, come gia' `IsIntegerInRange`), `CopyFile` (3 siti in `sv_save`), `StrLCopy` (nessun sito nel motore: solo `Tests.AsmParity.Text`, che dichiarava `d_delphi.StrLCopy`), `MkDir` (11 file, 30 siti, tutti con `d_delphi` nella `uses`; nudo, un sito dimenticato si legherebbe senza errore a `System.MkDir` quando il risultato non e' usato: i siti sono quelli di una ricerca sul nome in tutto il repository, escluse le copie del vecchio codice). **Restano 6**: `sprintf`, `printf`, `fprintf` (array aperto: 50, 138 e 21 file, nessuna ragione tecnica ma una sostituzione di massa a basso valore e alto rischio di omonimi con metodi e campi), `FreeAndNil` (397 file; omonima di `SysUtils`), `ZeroMemory` (86 file; omonima di `Windows`), `tan`: **non si toglie** perche' `TDelphiRoutines.tan` calcola seno e coseno in `single` e `Math.tan` no; in `r_main` (`Math` nella `uses` dell'implementazione) e in `mdl_script_functions` (`Math` dopo `d_delphi`) la chiamata nuda si lega **gia' a `Math.tan`**, e qualificarla con la classe cambierebbe i risultati. Verifica: Doom32, GLDoom32, Heretic32, Hexen32, Strife32, Radix32 e SpeedHaste32 a Win32 e Win64; `Prova-Costo.ps1` su Doom32 e GLDoom32 (nessuna routine cambia dimensione).

**Parte 4 (#275, 2026-12-16)**: tolte le ultime tre deleghe con array aperto, `printf`, `sprintf` e `fprintf` (da 6 a **3** in `d_delphi`: restano `FreeAndNil`, `ZeroMemory` e `tan`, omonime della RTL o di Windows, o con risultati diversi). Metodo: `Tools\Verifica\275\Qualifica-Printf.ps1` (sola scrittura dove si dice `-Scrivi`; lettura e scrittura a byte, BOM e CRLF intatti), che maschera commenti e stringhe e qualifica `TDelphiRoutines.` solo le chiamate `nome(` non precedute da punto, `@` o lettera; un file resta com'e' (e lo dice) se dichiara per conto suo il nome (`OMONIMO`), se nomina una unit che lo dichiara (`OMONIMO-USES`), se non nomina `d_delphi` (`SENZA-DELPHI`) o se ne prende l'indirizzo (`INDIRIZZO`; nessun caso). Un commit per cartella: Doom 10 file e 163 chiamate, Heretic 7 e 156, Hexen 11 e 181, Strife 10 e 141, `Base` 53 e 280, `OpenGl` 15 e 52, Radix 6 e 7, Speed 1 e 2, `ScriptEngine` 3 e 16, `Tests` 3 e 23 (con il banco `Tests\Shim\OpenGlGame\d_delphi`, che ha ora `TDelphiRoutines.printf` al posto della routine libera): **119 file e 1021 chiamate** (Common, `EngineSystem`, `Games`, `Strumenti`, `Framework` e `IdTech4` non ne hanno). Nessun omonimo nel codice del motore; lasciati i file che dichiarano la loro routine o la prendono da un'altra unit: `DelphiDoom.Tests.Hud.Legacy`, `Serializer.SaveGameName` (+ `old_sn.inc`), `Voxel.OldMeshOptimizer`, `Tools\Verifica\168\Racing\OldRacing`, `Tools\Verifica\83\OldMidiNew`/`OldMidiShims`, e i `.inc` di `Tools\Verifica` che sono sorgenti C (`123`, `176`, `194`). Nessuna chiamata in un ciclo per colonna o pixel (le 53 di `r_main` e le altre `r_*` stanno nel caricamento e nei comandi). `Controlla-Rebinding.ps1 -Base 824b95887`: 0 nuove (le 3 segnalazioni A stampate, `ACS_Machine` di `p_acs`, `G_FinishedDemoPlayback` di `g_demo` di Hexen, `SH_IsChampionship` di `speed_intermission`, sono righe che il diff non tocca: il membro c'era gia').

**Parte 5 (#275, S8, 2026-12-23)**: `printf`, `sprintf` e `fprintf` non sono piu' metodi di `TDelphiRoutines`: sono tre classi `sealed`, una per unit, in `IdTech1\Common`, con interfaccia, parametri `A*` e documentazione XML. `TTextFormatter` (`DelphiDoom.Text.Formatter`: `Sprintf(var AText, AFormat, AArguments)` e `Format(...)`, entrambi `FmtStr`; `sfmt`, `itoa`, `uitoa`, `StringVal` e `TDStrings.Add` di `d_delphi` la usano), `TConsolePrinter` (`DelphiDoom.Text.ConsolePrinter`: `Printf(AText)` e `Printf(AFormat, AArguments)`; la procedura di uscita e' ora il suo `class var` `OutputProc`, e `TDelphiRoutines.outproc` resta come **proprieta' di classe che inoltra** (`GetOutProc`/`SetOutProc`), cosi' le assegnazioni dei quattro `d_main` e di `Console.Screen` e `oldoutproc: TOutProc` non cambiano; `TOutProc` e' un alias di `TPrintOutputProc`) e `TTextFileWriter` (`DelphiDoom.Text.FileWriter`: `Fprintf` per `var file` e per `TFile`; `TFile.FileVariable` restituisce `@FFile`). `TTextFormatter` e `TConsolePrinter` sono visibili dalle unit che usano `d_delphi` come **alias di tipo** (`TTextFormatter = DelphiDoom.Text.Formatter.TTextFormatter`), quindi i chiamanti **non hanno avuto una unit in piu' nella `uses`**; `TTextFileWriter` no, perche' `Fprintf(TFile)` ha bisogno di `d_delphi`: i 9 file che la chiamano (`z_zone`, `Console.Screen`, `Log.Sink`, `Net.Services`, `Script.Output` e i quattro `d_main`) hanno una riga `DelphiDoom.Text.FileWriter` in piu' nella `uses`. **Chiamanti**: `Tools\Verifica\275\Requalifica-Printf.ps1` cambia solo il testo `TDelphiRoutines.printf|sprintf|fprintf` in `TConsolePrinter.Printf`, `TTextFormatter.Sprintf`, `TTextFileWriter.Fprintf` sulla riga della chiamata (a byte, BOM e CRLF intatti): 1022 occorrenze in 120 file; `Tests\Shim\OpenGlGame\d_delphi` ha ora una sua `TConsolePrinter` che scrive in `EventLog`. In `d_delphi` restano `FreeAndNil`, `ZeroMemory` e `tan` come deleghe. **Difetti conservati** (le classi fanno quello che faceva la routine, documentati nei commenti e provati dai test): i formati sono quelli di Delphi, non di C (`%i`, `%c`, `%o`, `%lu` sollevano `EConvertError` come un argomento mancante o di tipo sbagliato); `%x` da' sempre cifre maiuscole; il separatore decimale e' quello di `FormatSettings` globale (`ftoa` lo cambia per tutto il programma); un argomento `AnsiString` diventa testo con la pagina di codici del sistema; `Fprintf` scrive `AnsiString(AText)` (un carattere fuori dalla pagina diventa quello di sostituzione), non scrive nulla per un testo vuoto, e con `{$I-}` un file non aperto non solleva ma lascia l'errore in `IOResult`; `Printf` senza procedura di uscita scrive sulla console solo se il programma ne ha una. **Parita'**: 243 righe di corpus (`Tests\Source\DelphiDoom.Tests.Common.TextFormatter`: flag, larghezza, precisione, `*`, indici, `%d %u %x %s %e %f %g %n %m %%`, specificatori di C che sollevano, argomenti mancanti, in piu', testi di 5000 caratteri, Unicode, caratteri nulli, i formati veri del motore) prodotte dal **vecchio** `TDelphiRoutines.sprintf` prima di spostarlo (`Tests\Data\Common\TextFormatter.golden.txt`, Win32); a Win64 il vecchio codice da' un testo diverso in 4 righe (`%.2f` di 1.005, 2.675 e -1.005 e `%f` di 1E300: `Extended` e' di 8 byte) e il golden ha un file di sostituzioni (`TextFormatter.golden.win64.txt`, anch'esso prodotto dal vecchio codice a Win64); `%p` (8 o 16 cifre) e la conversione di `AnsiString` (pagina di codici) sono provati a parte. **Test**: `DelphiDoom.Tests.Common` da 52 a **84** (+32: 11 `TextFormatter`, 11 `ConsolePrinter`, 10 `TextFileWriter`; il file e' scritto in `%TEMP%` e cancellato). **Verifica** (base `1b43aa558`, nessun gioco eseguito): `build.bat all Release both` 74 su 74 (37 progetti a Win32 e a Win64, 0 FALLITA); le suite compilate ed eseguite a Win32 e Win64 (le tocca `d_delphi`, il banco o una chiamata): `Common` 84, `EngineSystem` 132/129, `Hud` 168, `OpenGl` 260, `OpenGl.Doom` 46, `.Heretic` 46, `.Hexen` 46, `.Strife` 47, `AsmParity` 48, `InfoTables` 83, `Win64` 5, `Radix` 807, `Rules` 55, `Rules.Heretic` 47, `Rules.Hexen` 42, `Rules.Strife` 33, `Speed` 214, `Mikmod` 315: tutte verdi. `Prova-Costo.ps1` su `Doom32` (Release, Win32, build pulite di base e nuovo): nessuna routine di `p_*`, `r_*`, `v_video` o `m_fixed` con dimensione o byte diversi; di dimensione diversa solo `d_delphi` `TFile` (+52, il metodo nuovo `FileVariable`) e `TAttachableMemoryStream` (+24, non spiegata: nessuna routine nuova, forse il simbolo seguente), `D_DoomMain` (-8, avvio) e `TMp3Player.Run` (apparente: stesso indirizzo nelle due mappe, cambia il simbolo che la segue); i byte diversi sono indirizzi assoluti e salti di routine spostate, come nelle ondate precedenti. Avvisi di `Doom32`: stesso insieme per file, codice e testo (il conteggio di `build.bat` e' 150 contro 154 solo perche' il `.log` della base sta in un percorso piu' lungo e le righe di avviso escono troncate e doppie).
