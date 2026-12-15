# Un solo eseguibile per gioco: inventario e progetto a fette (issue #252)

Scopo della #252: un eseguibile per gioco (Doom, Heretic, Hexen, Strife) con il renderer software o OpenGL scelto all'avvio, al posto delle otto coppie `<Gioco>32` / `GL<Gioco>32` separate dal define `OPENGL` dei `.dproj`. Voci dell'inventario coperte: E18 (`{$IF...OPENGL}`), A1 (finestra e avvio: `i_main`, `i_startup`, `gl_main`), A36 (facciate che servono ancora alle due coppie), D5.

**Questo passo (2026-12-15, base `40dbf4a93`)** e' solo inventario misurato e progetto: **nessun sorgente Pascal e' cambiato**. Strumenti nuovi, a sola lettura, per rifare le misure: `Tools\Verifica\252\Censisci-OpenGl.ps1` (direttive, par. 1.1-1.3) e `Tools\Verifica\252\Omonimi-Renderer.ps1` con `Omonimi-Map.ps1` (nomi che oggi la `uses` risolve in una unit o nell'altra, dal sorgente e dai `.map`, par. 1.5). Il perche' della mancata "prima fetta" di codice e' nel par. 4.

## 1. Inventario

### 1.1 Regola di conteggio e confronto con E18

`Censisci-OpenGl.ps1` legge i `.pas`, `.inc` e `.dpr` del repository (esclusi `Reference`, `.claude`, `bin`, `dcu`, `__history`, `Tests`, `Tools`). Conta come **apertura** ogni riga `{$IFDEF ..}`, `{$IFNDEF ..}` o `{$IF ..}` la cui condizione nomina `OPENGL`; le `{$ELSE}`/`{$ELSEIF}` di quelle aperture sono contate a parte (**rami**), le `{$ENDIF}` mai. "Righe nei rami" sono le righe non vuote dentro almeno un ramo che nomina `OPENGL`. Ogni apertura e' classificata dal punto in cui sta (analisi lessicale, non un compilatore): `uses`, `tipo` (campi di record, `class var`, dichiarazioni di metodi), `corpo` (dentro `begin..end` di una routine), `decl-intf`/`decl-impl` (dichiarazioni a livello di unit).

| Misura | Valore |
|---|---:|
| file con almeno un'apertura | 86 |
| aperture | 893 |
| rami `ELSE` | 245 |
| righe nei rami | 12.856 |
| di cui in `IdTech1\Base` | 36 file, 470 aperture (271 in 16 unit `r_*`) |

**Perche' i numeri non sono quelli di E18.** E18 dice "34 unit di `Base`" (tabella delle voci) e "44 unit, 419 direttive" (tabella di dettaglio, con `r_main` 60, `r_things` 42, `v_video` 32, `r_plane` 30, `Composition` 25), senza dire la regola di conteggio. Questo censimento conta **36 file in `Base`** e, sommando aperture e `ELSE` come sembra fare E18, **586 righe di direttiva in `Base`** (`r_main` 81, `r_things` 54, `v_video` 65, `r_plane` 32, `Composition` 56). La regola di E18 non e' ricostruibile dal testo; le cifre per unit di oggi sono piu' alte in tutte le unit che le ondate 8-14 hanno diviso in classi (un blocco `{$IFDEF}` che copriva variabili e routine insieme ora e' ripetuto per ogni classe), quindi la differenza e' almeno in parte crescita, non errore. Da qui in avanti vale la regola scritta sopra, rifatta dallo script. Nessun `.inc` nomina `OPENGL`: le varianti del renderer software stanno tutte nelle unit `r_*` che il programma OpenGL non collega.

### 1.2 Per cartella e per categoria

| Cartella | File | Aperture | corpo | tipo | uses | decl-impl | decl-intf |
|---|---:|---:|---:|---:|---:|---:|---:|
| `IdTech1\Base` | 36 | 470 | 238 | 95 | 45 | 78 | 14 |
| `IdTech1\Doom` | 11 | 100 | 52 | 14 | 7 | 21 | 6 |
| `IdTech1\Heretic` | 12 | 90 | 42 | 14 | 8 | 20 | 6 |
| `IdTech1\Hexen` | 11 | 87 | 38 | 14 | 12 | 20 | 3 |
| `IdTech1\Strife` | 12 | 141 | 82 | 17 | 9 | 26 | 7 |
| `IdTech1\Radix`, `Speed`, `ScriptEngine`, `Framework\OpenGlBinding` | 4 | 5 | - | 1 | - | 2 | 2 |
| **Totale** | **86** | **893** | **452** | **155** | **81** | **167** | **38** |

Lettura: meta' delle aperture (452) e' **logica** dentro una routine; un sesto (155) sono **dati** (campi di record e `class var`, dichiarazioni di metodi che esistono in un solo programma); 81 sono `uses` (quale unit entra, e quale tra due omonime vince, par. 1.5).

### 1.3 Per file: cosa differisce, dati o logica, costo nel caldo, rischio

Le unit con almeno 5 aperture (aperture / righe nei rami). "Caldo": il ramo gira per colonna, span, seg, sprite o visplane; "tiepido": per fotogramma o per widget; "freddo": all'avvio, al caricamento del livello o nel menu.

| Unit | Aperture / righe | Cosa differisce | Dati o logica | Caldo | Rischio |
|---|---|---|---|---|---|
| `r_main` | 71 / 490 | `class var` dei puntatori ai disegnatori (solo software), tabelle `xfocallen`/pendenze, `viewpitch` (solo GL); `R_Init`/`R_ShutDown` (cache, trasparenze, voxel contro `gld_*`), `R_SetupFrame`, `R_RenderPlayerView` (BSP software, piani, mascherati, contro `gld_StartDrawScene`/`gld_DrawScene`) | entrambi | si' (regia per fotogramma; i cicli sono nelle unit chiamate) | alto |
| `v_video` | 50 / 523 | il software controlla `videomode = vm32bit` in ogni copia e disegno di patch; OpenGL e' sempre a 32 bit e ha routine sue (`V_ShadeBackground`, `V_PreserveGLY`, misure `GLDRAWWIDTH`), pagine con `draw_textures` | logica | tiepido (per patch/blit) | medio |
| `r_things` | 49 / 1856 | `R_ProjectSprite` (modelli e voxel GL, luce, `gld_AddSprite`), `R_DrawPSprite` (`gld_DrawWeapon`), ordinamento e cache degli sprite solo software | logica | si' (per sprite) | alto |
| `d_main` x4 | 43/40/36/34, circa 210 ciascuno | due `D_Display` intere (wipe, blit, barra contro `I_SetPalette`/GL), parametri `-fullscreen`/`-zaxisshift`/`-fake3d`, GWA automatico, `GL_InitGraphics`, define di script `OPENGL` | logica | tiepido (`D_Display`) | medio |
| `am_textured` | 40 / 456 | rasterizzatore dei triangoli software (thread, segmenti) contro l'automap GL | logica + `class var` | si' (per pixel dell'automap) | medio |
| `m_menu` x4 | 37-39, circa 905 ciascuno | menu delle opzioni video: voci GL (`od_opengl`, menu OpenGL) contro voci software (lightmap, fake3d, colonne ottimizzate); schermo intero `boolean` contro `integer` | dati (tabelle `menuitem_t`) e logica | freddo | medio (tabelle legate per indirizzo) |
| `DelphiDoom.Engine.Composition` | 35 / 201 | sceglie le classi gemelle (par. 1.4) e compone le scene GL | composition root | freddo | basso |
| `Strife\st_stuff` | 33 / 34 | schermo di destinazione (`SCN_ST` contro `SCN_FG`), palette, multithread | logica | tiepido | basso |
| `r_plane` | 32 / 1012 | tutta la gestione dei visplane e degli span (il GL non la usa) | dati + logica | si' | alto |
| `r_bsp` | 23 / 695 | ritaglio dei muri (`solidsegs` contro `gl_clipper` ad angoli), luce del settore, seg dei polyobject e miniseg GL | logica | si' (per seg) | alto |
| `r_draw` | 19 / 201 | `diskbusy_height`, `R_VideoErase` con le misure GL | logica | tiepido | basso |
| `r_data` | 19 / 241 | cache delle texture software, composizione delle colonne | logica | freddo/per colonna | medio |
| `Strife\f_fade` | 14 / 83 | dissolvenza su texture GL contro thread software | logica | tiepido | basso |
| `r_hires` | 13 / 345 | tabelle della palette a 32 bit del software | logica | per palette | medio |
| `r_defs` | 13 / 55 | campi dei record del livello e del renderer (par. 1.6) | **dati** | si' (passo dei cicli) | alto |
| `DelphiDoom.Engine.Hud.Drawer` | 12 / 58 | misure dello schermo (`V_GetScreenWidth(SCN_FG)` contro `SCREENWIDTH`) | logica | tiepido | basso |
| `hu_stuff` | 12 / 16 | coordinate scalate sulle misure GL | logica | tiepido | basso |
| `r_segs` | 12 / 1554 | unit solo software (non e' nei `GL*32.dpr` e non compare nel `.map` di `GLDoom32`): gli `{$IFNDEF}` non hanno effetto | logica | si' | basso (da togliere con la fetta 2) |
| `f_wipe` | 11 / 58 | buffer del wipe su texture GL | dati + logica | tiepido | basso |
| `am_map` | 9 / 109 | linee dell'automap: rasterizzatore software contro `gld_DrawAM*` | logica | si' (per linea) | medio |
| `r_visplanes` | 6 / 39 | campi di `visplane_t` | dati | si' | medio |
| `DelphiDoom.Engine.Texture.DrawTextures` | 6 / 1 | `uses` e pochi rami | logica | freddo | basso |
| `vx_base` | 6 / 16 | `scale` e `offset` dei voxel `float` (GL) contro `fixed_t` | dati | freddo (letti per sprite) | medio |
| `Doom\st_stuff` | 5 / 17 | palette e barra GL | logica | tiepido | basso |

Le altre 56 unit hanno da 1 a 4 aperture: le regole del renderer per gioco (`DelphiDoom.Engine.Renderer.*Rules`, colormap), `doomdef` x4, `info_h` x4, `g_game` x3, `sb_bar` x2, `in_stuff`/`f_finale` di Heretic e Hexen, le `PspriteRules`/`UserRules` di Hexen (solo la `uses` per `I_SetPalette`), `r_colormaps`, `r_lights`, `r_dynlights`, `r_diher`, `r_camera`, `r_debug`, `d_notifications`, `v_data`, `w_wad`, `i_io`, `i_system`, `info_common`, `psi_overlay`, i `.dpr` (controlli "questo progetto vuole / non vuole `OPENGL`") e `dglOpenGL` (una direttiva di terzi). Elenco completo: `Censisci-OpenGl.ps1`.

### 1.4 Unit che entrano in un solo programma e classi gemelle

Dai `.dpr` (Doom; gli altri giochi sono uguali a meno delle unit di gioco): **66 unit solo in `Doom32`** (67 Heretic, 72 Hexen, 67 Strife: il renderer software, `i_main`, `i_video`, `v_displaymode`, le classi `Engine.Video.*`) e **112 solo in `GLDoom32`** (le 66 di `IdTech1\OpenGl\Legacy`, `dglOpenGL`, `Framework\Models`, `IdTech1\GlMath`, `GlLevel`, `GlTexture`, `GlScene`, `GlAutomap`, `GlContext`, le unit di `Voxel` per le mesh). Il `.map` di Release (Win32, base) conta 80 unit solo software e 111 solo OpenGL, unit di sistema comprese.

Le **coppie gia' nella forma finale** (una interfaccia, due classi, scelta in `ComposeEngine`; passi 1-8 della #252, vedi `IdTech1\OpenGl\CLAUDE.md`):

| Interfaccia | Software (`Base`) | OpenGL (`OpenGl\Legacy`) |
|---|---|---|
| `IEngineConfigurationLocations` | `TEngineConfigurationLocations` | `TEngineGlConfigurationLocations` |
| `IDisplayModeApplier` | `DelphiDoom.Engine.Video.DisplayModeApplier` | `TEngineGlDisplayModeApplier` |
| `IConsoleBrowser` | `DelphiDoom.Engine.Console.Browser` | `TEngineGlConsoleBrowser` |
| `IEngineDisplayOutput` | `TEngineDisplayOutput` | `TEngineGlDisplayOutput` |
| `IEngineParityFrameSource` | `DelphiDoom.Engine.Parity.FrameSource` | `TEngineGlParityFrameSource` |
| `IEngineVoxelItemBuilder` | `DelphiDoom.Engine.Voxel.ItemBuilder` | `TEngineGlVoxelItemBuilder` |
| `IEngineEndoomPresenter` | `TEngineEndoomPresenter` | `TEngineGlEndoomPresenter` |
| `ILevelRendererSteps` | `TEngineLevelRendererSteps` | `TEngineGlLevelRendererSteps` |

In un eseguibile unico queste otto non cambiano: entrano tutte e due e `ComposeEngine` sceglie con un `if` invece che con un `{$IFDEF}`. **Le due `Locations` non vanno fuse in una unit**: oggi ognuna conserva in variabili proprie le opzioni dell'altro renderer (il file `.ini` e' lo stesso, `Doom32.ini`, per i due programmi); nell'eseguibile unico le opzioni dei due renderer sono tutte reali e resta da decidere solo dove vanno le cinque righe di schermo e finestra (par. 2.4). **Dopo la fetta 2** (par. 3.2) la tabella e' una sola (`TEngineConfigurationLocations`, comune) e le variabili arrivano da quattro classi senza `{$IFDEF}`: le vere di ogni renderer (`TEngineSoftwareOptions`, `TEngineGlOptions`) e le riserve dell'altro (`TEngineGlOptionReserve`, `TEngineSoftwareOptionReserve`); le riserve spariscono con la fetta 7.

**Coppie ancora scelte dalla `uses`** (nessuna interfaccia): `i_main` contro `gl_main` (finestra, `DoomMain`, `WindowProc`), `i_video` contro `gl_main` (le deleghe `I_SetPalette`, `I_FinishUpdate`, `I_ReadScreen32`, `I_ShutDownGraphics`), `r_voxels` contro `gl_voxels` (`TVoxelModel`), `f_wipe`/`f_fade` (rami interni). **Dopo la fetta 1** (par. 3.1) i nomi non coincidono piu': la parte OpenGL si chiama `TGlMainRoutines.DoomMain`/`TGlMainRoutines.I_*` e `TGlVoxelModel`, e la scelta e' scritta nel punto d'uso con un ramo `{$IFDEF OPENGL}` invece che dalla `uses`.

### 1.5 Omonimi tra le unit dei due programmi

`Omonimi-Renderer.ps1` interseca i nomi di primo livello dichiarati nell'`interface` delle unit solo software con quelli delle unit solo OpenGL. Risultato, **uguale nei quattro giochi: 10 nomi**.

| Nome | Software | OpenGL | Chi lo usa |
|---|---|---|---|
| `DoomMain` | `i_main` | `gl_main` | i `.dpr` |
| `I_SetPalette`, `I_FinishUpdate`, `I_ReadScreen32`, `I_ShutDownGraphics` | `i_video` | `gl_main` | 23 unit con `gl_main` nella `uses` (quasi tutte in un `{$IFDEF OPENGL} gl_main {$ELSE} i_video {$ENDIF}`): `d_main`, `st_stuff`, `sb_bar`, `f_finale`, `in_stuff`, le regole di Hexen, `m_menu`... |
| `fixstallhack` | `i_video` | `gl_main` | `Locations` (per indirizzo, da `m_defs`) |
| `NATIVEWIDTH`, `NATIVEHEIGHT` | `i_main` | `gl_main` | video e menu |
| `r_generatespritesfromvoxels` | `r_voxels` | `gl_voxels` | `Locations` (per indirizzo) |
| `TVoxelModel` | `r_voxels` | `gl_voxels` | `vx_base`, costruttori dei voxel |

Sono **la prima cosa da sistemare**: con le due unit nello stesso programma una unit che le nomina tutte e due lega senza errore ne' avviso quella che viene per ultima nella sua `uses` (lo stesso difetto gia' visto nelle ondate 11-12: nomi spostati omonimi che compilano e legano quello sbagliato). I membri delle classi non sono nell'elenco: le ondate 7-14 li hanno resi metodi statici chiamati sul nome della classe, e i nomi delle classi delle due parti sono diversi (lo strumento conta anche i tipi).

**Anche le unit comuni.** Un nome dichiarato in un ramo `{$IFDEF OPENGL}` di una unit comune ai due programmi (`v_video`, `v_data`, `r_plane`, `doomdef`...) e un omonimo in una unit dell'altro programma darebbero lo stesso difetto. Due prove, con lo stesso risultato:
- `Omonimi-Renderer.ps1` legge anche le unit comuni (1483-1553 per gioco) e conta i nomi dei soli rami `OPENGL` (per esempio `GLDRAWWIDTH`... di `v_data`, `V_ShadeBackground` di `v_video`, `TRendererPlaneMappers` di `r_plane`, `VERSIONSLOPES` di `doomdef`): **nessun omonimo in piu'** dei 10, e nessun nome dichiarato in tutti e due i rami della stessa unit (`fullscreen` ha il nome fuori dal ramo e il tipo dentro: par. 1.7, lo strumento non lo vede).
- `Tools\Verifica\252\Omonimi-Map.ps1` legge i simboli di primo livello dai `.map` di `Doom32` e `GLDoom32` (cioe' cio' che il compilatore ha davvero compilato in ogni ramo; routine e variabili, non tipi e costanti, che il `.map` non elenca) e cerca i nomi che nell'unione dei due programmi stanno in due unit che oggi non li hanno mai insieme: **9 da legare** (i 10 sopra meno il tipo `TVoxelModel`) e **40 privati** (le variabili di riserva delle due `Locations`, che hanno gli stessi nomi delle opzioni dell'altro renderer, e `Saved8087CW` dei due `.dpr`: sono nella sezione `implementation`, nessun'altra unit le vede). Solo Doom: gli altri giochi non sono stati compilati in questo passo.

### 1.6 Strutture dati che cambiano con il renderer

| Record (unit) | Software | OpenGL | Va su disco? | Caldo? |
|---|---|---|---|---|
| `sector_t` (`r_defs:224`) | - | `floorlightlevel`, `ceilinglightlevel`, `floor_validcount`, `ceil_validcount`, `highestfloor_*`, `lowestceil_*` (il blocco ha dentro un `{$IF NOT (HERETIC OR HEXEN)}`) | no: `P_ArchiveWorld` scrive i campi uno per uno; i salvataggi tengono solo l'indice (`(p - sectors) div SizeOf(sector_t)`) | letto per settore |
| `seg_t` (`r_defs:512`) | `map_length`, `inv_length`, `specialoffsets` | `length: single`, `iSegID` | no (indici) | si' (BSP, `R_StoreWallRange`) |
| `drawseg_t` (`r_defs:618`, `:642`) | `scale_dbl`, `scalestep_dbl`, `use_double`, `midvis`, `midsiderange`, `maskedquery` | - | no | si' |
| `vissprite_t` (`r_defs:678`-`:725`) | `gx`, `gy`, `gz`, `gzt`, `footclip`, `startfrac`, `xiscale`, `texturemid2`, `heightsec`, `colormap`, `renderflags` | `flip` | no | si' |
| `texture_t`, `flat_t` (`r_defs:871`, `:887`) | `texture32`, `flat32` (texture esterne) | - | no | per colonna |
| `visplane_t` (`r_visplanes`) | `minx`, `slope`... | `xoffs`/`yoffs` | no | si' |
| `state_t` (`info_h` x4) | `voxelradius: integer` | `models: TDNumberList` | no (i salvataggi tengono l'indice dello stato) | letto per thinker (campi dopo `voxels` cambiano offset) |
| luce dinamica (`r_dynlights`) | `radius: fixed_t` | `radius: float` | no | per luce |
| voxel (`vx_base`) | `scale`, `offset`: `fixed_t` | `float` | no | per sprite |
| `r_colormaps` | - | `fog_r`, `fog_g`, `fog_b` | no | freddo |
| `TGameDefState` (`doomdef` x4) | `WINDOWWIDTH`, `WINDOWHEIGHT` | - | no | freddo |

`line_t` e `side_t` non hanno campi che dipendono da `OPENGL` (nessuna direttiva tra `r_defs:326` e `:512`): la voce A34 dell'inventario ("cambia due campi di `seg_t` e `line_t`") e' imprecisa, i campi sono di `seg_t` e `sector_t`.

**Salvataggi.** I record che `p_saveg` (Doom, Heretic, Strife) e `sv_save` (Hexen) scrivono grezzi o con `SizeOf` sono `mobj_t` (e le versioni vecchie `mobj_t113`...), i thinker (`ceiling_t`, `floormove_t`, `vldoor_t`, `plat_t`, `light_t`, `strobe_t`, `glow_t`, `fireflicker_t`, `elevator_t`, `scroll_t`, `pusher_t`, `friction_t`, `pillar_t`, `floorWaggle_t`, `phase_t`, `polyevent_t`, `polydoor_t`, `slidedoor_t`, `acs_t`), `player_t` (Hexen) e i buffer delle variabili ACS: **nessuno ha campi sotto `OPENGL`** (le unit `p_mobj_h`, `d_player`, `p_spec_h` non compaiono nel censimento). `sector_t`, `line_t` e `state_t` compaiono solo come divisori per salvare un indice (`TDelphiRoutines.pDiff(..., SizeOf(sector_t))`, `(p - states) div SizeOf(state_t)`), che non dipende dalla dimensione del record. Quindi il formato dei salvataggi non cambia se questi record si allargano; resta da provare con un salvataggio vecchio per gioco (fetta 5). Cambiano invece **il passo dei cicli** (dimensione di `seg_t`, `sector_t`, `visplane_t`) e gli offset dei campi letti nel caldo: e' il rischio principale della parte dati.

### 1.7 Dichiarazioni con un tipo o un significato diverso

- `fullscreen` (`doomdef` x4): `boolean` in OpenGL, `integer = 0` nel software (i modi a schermo intero del software sono `NUMFULLSCREEN_MODES`, non due). `m_defs` la scrive per indirizzo: riga `soft_fullscreen` (`tInteger`) nel software, riga `gl_fullscreen` (`tBoolean`) in OpenGL (`Locations`). `Controlla-Defs.ps1` su `GLDoom32` da' `soft_fullscreen` come falso positivo noto (la variabile di riserva e' un `Integer`). **Dopo la fetta 2** (par. 3.2): due variabili, `soft_fullscreen: integer` e `gl_fullscreen: boolean`, in tutti e due i programmi; il falso positivo non c'e' piu'.
- `SCREENWIDTH`, `SCREENHEIGHT`, `windowxpos`, `windowypos`: stesso tipo, **significato diverso**: le righe `soft_screenwidth...` del `.ini` le scrivono nel software, le righe `gl_screenwidth...` in OpenGL.
- `VERSIONSLOPES` (`doomdef` di Doom, Heretic, Strife; in Hexen e' gia' senza condizione): costante dichiarata solo per OpenGL (la legge solo `GlScene.FlatPainter`).
- `viewpitch` (`r_main`, solo OpenGL), `diskbusy_height` (`r_draw`, solo OpenGL), `WINDOWWIDTH`/`WINDOWHEIGHT` (solo software).

### 1.8 Progetti, define e strumenti

- Define dei `.dproj`: software `<GIOCO>;OPTIMIZE_FOR_SPEED`, OpenGL `OPENGL;<GIOCO>`. `OPTIMIZE_FOR_SPEED` **non ha effetto**: in `Doom32.inc` toglie soltanto `NO_INLINE_LOOPS`, che e' definito solo da `OPTIMIZE_FOR_SIZE`, mai definito. Il `.dproj` unico puo' tenerlo o toglierlo senza cambiare il codice (da provare con `Prova-Costo`).
- I `.dpr` controllano il define (`{$Error This project uses software renderer...}`), e cosi' quelli di `ddc_*`, `Radix32`, `SpeedHaste32`.
- **Test e banchi fuori dal censimento** (che esclude `Tests` e `Tools`), da tenere allineati a ogni fetta che cambia dichiarazioni o record:
  - i quattro progetti `Tests\DelphiDoom.Tests.Rules*.dproj` compilano le unit vere di `Base` con `<GIOCO>;OPENGL` (`r_defs` nel ramo OpenGL: `seg_t` con `length`/`iSegID`, senza `r_range` e `r_visplanes`): la fetta 5 li tocca per primi;
  - gli shim `Tests\Shim\OpenGl` (`doomdef`, `d_delphi`, `gl_defs`, `gl_main`, `i_system`, `r_dynlights`, `r_lights`) e `Tests\Shim\OpenGlGame` (43 unit, tra cui `r_defs`, `r_main`, `r_things`, `info_h`, `p_mobj_h`, `gl_render`, `gl_main`) sono copie parziali delle unit vere nel ramo OpenGL: ogni campo o nome spostato va riportato anche li';
  - `Tests\Source\DelphiDoom.Tests.Hud.Legacy.pas` ha 8 aperture `OPENGL`;
  - `Tools\Verifica\scripthost\HarnessScriptHost.pas` ha 7 aperture `OPENGL` e 14 `{$IF DECLARED(...)}`, `Tools\Verifica\opengl\HarnessGl.pas` una `{$IF DECLARED}` e il `hook-gl.patch`; `Tools\Verifica\185\Verifica-Ramo.ps1`, `Condiziona-Dichiarazioni.ps1`, `Scansiona-Uses.ps1`, `Tools\Verifica\226\*` e `Controlla-Defs.ps1` nominano `OPENGL` o le due `Locations`.
- Altri punti che nominano i `GL*32`: `Tools\build.bat` (liste `GIOCHI`), `DelphiDoom.Games.groupproj` (10 righe), la tabella `Engines` del Launcher (`Strumenti\Launcher\DelphiDoom.Launcher.Engines.pas`: `OpenGlExecutable` e `HasOpenGl`), le icone `GL*32_Icon.rc`, `Tools\Misura-Finale.ps1`, `Tools\Misura-Coppie.ps1`, `Tools\Verifica\opengl` (l'harness compila `<Gioco>_GL_OLD/_NEW` e `hook-gl.patch` cerca il codice GL), `Tools\Verifica\185\Verifica-Ramo.ps1`, `Tools\Verifica\156\Avvisi.ps1`, `Tools\Verifica\48\Prova-Pk3.ps1`, README e una quindicina di `CLAUDE.md`/`WIRING.md` (49 file in tutto).

### 1.9 Dimensione, avvio e dipendenza da OpenGL

Misure su `Doom32` e `GLDoom32`, Win32 Release, build pulita della base (`40dbf4a93`), dai `.map`:

| | `Doom32` | `GLDoom32` | Stima dell'eseguibile unico |
|---|---:|---:|---:|
| `.exe` | 10.755.072 | 8.833.536 | circa 11,3 MB (+5% sul software) |
| codice (`CODE`) | 8.772.732 | 6.940.516 | circa 9,3 MB |
| - di cui unit solo di questo programma | 2.251.240 | 462.764 (`dglOpenGL` 155.532) | |
| dati inizializzati (`DATA`) | 1.129.316 | 1.126.548 | circa 1,14 MB |
| dati a zero (`BSS`) | 34.800.300 | 5.341.360 | circa 34,8 MB |

La stima somma il codice comune, le unit di un solo programma e i rami OpenGL delle unit comuni (meno di 0,5 MB). Il `BSS` del software (17 MB solo in unit software, 12,6 MB in `r_segs2`) entrerebbe anche quando gira OpenGL: e' memoria virtuale a zero, impegnata solo quando una pagina si tocca, quindi non costa all'avvio ma va misurata (working set) con il renderer OpenGL.

**OpenGL all'avvio**: nessuna dipendenza statica. Nessuna unit di `IdTech1` dichiara un `external` verso `opengl32` o `glu32`; `dglOpenGL` carica `OpenGL32.dll` e `GLU32.dll` con `LoadLibrary` in `InitOpenGL`, chiamata da `CreateRenderingContext` (cioe' da `GL_InitGraphics`). Un eseguibile unico che parte con il software non carica OpenGL; se OpenGL manca, l'errore arriva quando si crea il contesto e li' si puo' ripiegare sul software (par. 2.5). Le sezioni di inizializzazione delle unit solo OpenGL: `gl_main` e `gl_render` hanno solo una `finalization` (rilasciano classi create dal composition root: nil se non si e' usato OpenGL), `dglOpenGL` chiama `Set8087CW($133F)` nella `initialization`, **lo stesso valore** che i `.dpr` impostano all'avvio (`Set8087CW($133f)` prima di `DoomMain`), e a 64 bit `SetExceptionMask` sotto `DGL_64BIT`, gia' fatto dai `.dpr` con `exAllArithmeticExceptions`. Da provare con il `.map` dell'eseguibile unico: l'ordine delle unit in `.itext` (la `initialization` di `dglOpenGL` gira prima o dopo quelle che leggono la parola di controllo).

## 2. Progetto

### 2.1 Principio

- Il renderer si sceglie **una volta all'avvio** (cambio a caldo fuori ambito, come dice la #252). Ordine: opzione `-opengl`/`-software`, poi una voce del `.ini`, poi il valore predefinito del programma; il Launcher passa l'opzione al posto di scegliere un altro eseguibile.
- La scelta la conosce **solo il composition root** (`ComposeEngine`): crea le classi gemelle del renderer scelto e le da' alle facciate con i `*_Configure*` di oggi. Nessuna classe nuova legge un globale "renderer attivo".
- **Regola del caldo** (`docs\PIANO_TUTTO_A_CLASSI.md` par. 2.2): nessuna chiamata virtuale o a interfaccia per colonna, span, seg, visplane, sprite. La strategia si risolve una volta per fotogramma (`R_RenderPlayerView`, `D_Display`, `I_FinishUpdate`) o per livello (`ILevelRendererSteps`).
- `OPENGL` resta, ma **come define locale** di una unit che genera due varianti dallo stesso testo, non come define del programma (par. 2.3).

### 2.2 Le strategie

| Strategia | Dove si risolve | Contiene | Stato |
|---|---|---|---|
| `ILevelRendererSteps`, `IEngineDisplayOutput`, `IDisplayModeApplier`, `IConsoleBrowser`, `IEngineParityFrameSource`, `IEngineVoxelItemBuilder`, `IEngineEndoomPresenter`, `IEngineConfigurationLocations` | `ComposeEngine` | par. 1.4 | **fatte** (passi 1-8) |
| finestra e ciclo dei messaggi (`IEngineVideoBackend`, nome da decidere) | `DoomMain` unico | creazione della finestra GDI o WGL, `WindowProc`, `I_StartUpdate`/`I_FinishUpdate`, schermo intero, Alt+Tab, `NATIVEWIDTH` | da fare: A1, `i_main` + `gl_main` |
| fotogramma del renderer (`IEngineSceneRenderer`) | `R_RenderPlayerView`, una chiamata per fotogramma | inizio scena, BSP, piani, mascherati, fine scena | da fare: `r_main`, `r_bsp`, `r_things`, `r_plane` |
| disegno 2D (`v_video`, HUD, barre, menu, wipe) | per fotogramma o per widget | misure dello schermo, destinazione (`SCN_ST`/`SCN_FG`), 32 bit sempre in GL | da fare |
| inizializzazione e chiusura del renderer | `R_Init`, `R_ShutDown` | cache e tabelle software contro `gld_*` | da fare |

### 2.3 Il caldo: due varianti dallo stesso testo

Le unit comuni del caldo (`r_bsp`, `r_things`, `r_main`, `r_plane`, `r_draw`, `am_map`, `am_textured`, parti di `v_video`) hanno rami `OPENGL` **dentro** le routine per seg e per sprite. Un `if renderer = opengl` per seg aggiunge un confronto e un salto per seg; una strategia a interfaccia una chiamata: tutti e due vietati senza misura. Proposta: il corpo della routine va in un `.inc` incluso due volte in due classi `sealed` della stessa unit, una volta con `{$DEFINE RENDER_GL}` e una senza (la tecnica che i 76 `.inc` del renderer usano gia' per generare le varianti dei cicli, E16); il fotogramma sceglie la classe una volta (`R_RenderPlayerView`). Costo per seg zero, codice raddoppiato solo per quelle routine (stima: meno di 100 KB). Si prova come le ondate 8-14: `Prova-Costo.ps1` sulla variante software deve dare le stesse dimensioni e gli stessi byte delle routine di prima (stesso testo compilato), golden dei fotogrammi e misura a coppie.

### 2.4 Dati e dichiarazioni condivise

- **Record del livello e del renderer** (par. 1.6). Due forme possibili, da scegliere con `Prova-Costo` e la misura: (a) **unione dei campi** (il record ha i campi dei due renderer): semplice, formato dei salvataggi invariato (par. 1.6), ma cambia il passo di `seg_t`/`sector_t`/`visplane_t` e gli offset dei campi dopo quelli aggiunti; (b) **parte variante** sovrapposta (in un'esecuzione gira un solo renderer, quindi i campi dei due possono stare nello stesso posto): stessa dimensione del piu' grande, ma in Delphi la parte `case` deve stare in fondo al record, quindi i campi si spostano o si raccolgono in un sotto-record (cambiano i nomi di accesso: `seg.gl.length`). Per `state_t` (letto per thinker, ma `models`/`voxelradius` sono letti solo dal renderer) va bene (a) con i campi in fondo al record, cosi' gli offset dei campi letti dalla logica non cambiano. Per `seg_t` (piu' caldo) (b) o un array a parte indicizzato per numero di seg per i soli campi GL (`length`, `iSegID`, scritti da `TEngineGlLevelRendererSteps.CompleteSegs`).
- **Tipi diversi**: `radius` delle luci e `scale`/`offset` dei voxel diventano due campi (o la conversione si fa dove il renderer li legge, una volta per luce o per sprite); `VERSIONSLOPES`, `viewpitch`, `diskbusy_height`, `WINDOWWIDTH`/`WINDOWHEIGHT`, `fog_*` si dichiarano sempre (nessun codice generato; `BSS` +qualche byte).
- **`fullscreen`**: non si unifica il tipo. Diventano due variabili, `soft_fullscreen: integer` e `gl_fullscreen: boolean`, scritte per indirizzo dalle righe di `m_defs` di oggi (il `.ini` non cambia); il codice di ognuno dei due renderer legge la propria. `Controlla-Defs.ps1` sul `.map` dell'eseguibile unico deve dare 0 (il falso positivo `soft_fullscreen` sparisce).
- **Schermo e finestra** (`SCREENWIDTH`, `SCREENHEIGHT`, `windowxpos`, `windowypos`): le due `Locations` diventano una tabella sola con le variabili dei due renderer tutte reali (le opzioni `gl_*` puntano alle variabili di `gl_defs`, `gl_models`..., quelle software a `r_*`); per le cinque righe di schermo e finestra servono due copie (`soft_*` e `gl_*`) e il composition root copia quella del renderer scelto in `SCREENWIDTH`... all'avvio e la riscrive all'uscita. L'interfaccia `IEngineConfigurationLocations` non cambia.

### 2.5 Avvio senza OpenGL

`dglOpenGL` carica la libreria tardi (par. 1.9): se `InitOpenGL` o la creazione del contesto fallisce, l'eseguibile unico scrive l'avviso e riparte con il software (la scelta del renderer e' ancora nel composition root, prima che giri il primo fotogramma). Oggi `GL_InitGraphics` da' `I_Error`: il ripiego e' comportamento nuovo e va in una fetta propria, con la prova a mano (#239).

## 3. Fette

Ordine: prima cio' che rende possibile collegare le due parti nello stesso programma senza cambiare nulla (omonimi, dichiarazioni), poi il freddo, poi la scelta nel composition root, poi i dati e il caldo, per ultimo un solo `.dpr`. Fino alla fetta 7 i due programmi esistono ancora e ogni fetta si prova su tutti e due.

**Verifica comune a ogni fetta**: build degli 8 giochi, `Radix32`, `SpeedHaste32` e dei 4 `ddc_*` a Win32 e Win64, 0 errori, avvisi non aumentati; golden di parita' del software (`Confronta-Golden.ps1`, 88/88, stato e fotogrammi a 8 e 32 bit); flusso GL (`Tools\Verifica\opengl\Confronta.ps1`, cinque scenari dei quattro giochi, e `Impronte.ps1` sulle 57 mappe) uguale a prima; `Controlla-Defs.ps1` sui `.map` dei due programmi (0, salvo il falso positivo noto); `Omonimi-Renderer.ps1` e `Omonimi-Map.ps1` (sui `.map` di ogni gioco); `Tools\build.bat strati` e `stile`. Per le fette che toccano il caldo anche `Prova-Costo.ps1` (dimensioni delle routine) e la misura a coppie a macchina scarica (`Tools\Misura-Coppie.ps1`, entro il 5% su minimo e mediana). **Una fetta che non rispetta parita' o prestazioni si annulla.**

| Fetta | Contenuto | Parita' richiesta | Misura | Cosa si rompe se si sbaglia |
|---|---|---|---|---|
| **0** (fatta qui) | censimento e strumenti (`Censisci-OpenGl.ps1`, `Omonimi-Renderer.ps1`), questo documento | - | - | - |
| **1. Omonimi** (**fatta**, par. 3.1, in una forma diversa da quella scritta qui) | i 10 nomi del par. 1.5 diventano diversi: `TVoxelModel` di `gl_voxels` -> `TGlVoxelModel`, `r_generatespritesfromvoxels` e `fixstallhack` in una sola unit comune (sono opzioni del `.ini`), `NATIVEWIDTH`/`NATIVEHEIGHT` in una unit comune del video, le quattro deleghe `I_*` di `gl_main` e `i_video` chiamate attraverso `IEngineDisplayOutput` (gia' c'e': palette, lettura dello schermo, chiusura) e la nuova strategia del fine fotogramma; `DoomMain` resta nei `.dpr` fino alla fetta 6 | golden 88/88, flusso GL, `Controlla-Defs` (le opzioni spostate sono scritte per indirizzo) | `Prova-Costo`: `I_SetPalette` diventa una chiamata a interfaccia **per cambio di palette** (non per pixel), `I_FinishUpdate` una per fotogramma | un nome legato alla unit sbagliata compila e cambia il programma senza errori: `Omonimi-Renderer.ps1` a 0, `Omonimi-Map.ps1` a 0 da legare, lettura dei `.map` (ogni chiamante deve legare la unit del suo renderer); i banchi con `{$IF DECLARED}` (par. 1.8) compilano nel ramo sbagliato senza errore |
| **2. Dichiarazioni senza codice** (**fatta**, par. 3.2, senza `fog_*`, che sono campi di record: fetta 5) | `VERSIONSLOPES`, `viewpitch`, `diskbusy_height`, `WINDOWWIDTH`/`WINDOWHEIGHT`, `fog_*` dichiarate sempre; `r_segs` senza gli `{$IFNDEF}` ridondanti; `fullscreen` in due variabili (par. 2.4) | golden 88/88, flusso GL, `Controlla-Defs` | `Prova-Costo`: nessuna routine cambia dimensione (si spostano solo indirizzi di dati) | `fullscreen` scritto come `Integer` in uno spazio da un byte (difetto gia' visto con `usegamma` nell'ondata 11); il `.ini` scritto all'uscita deve restare uguale (prova a mano: `.ini` prima e dopo una partita); gli shim `Tests\Shim\OpenGl*` di `doomdef` vanno allineati |
| **3. Freddo** | `R_Init`/`R_ShutDown`, `d_main` (parametri, avvio del renderer, define di script `OPENGL` che diventa una scelta all'avvio), menu delle opzioni (le tabelle `menuitem_t` dei due renderer ci stanno tutte e due, si sceglie quale mostrare), `Composition` senza `{$IFDEF OPENGL}` ma ancora con un solo renderer collegato | golden 88/88, flusso GL, menu provati a mano | nessuna (freddo) | tabelle del menu legate per indirizzo: `Controlla-Defs` e prova a mano del menu video nei due programmi |
| **4. 2D tiepido** | `v_video` (32 bit sempre in GL come strategia del disegno 2D), HUD, barre di stato, `hu_stuff`, `Hud.Drawer`, wipe (`f_wipe`, `f_fade` di Strife), `am_map` (linee) | golden dei fotogrammi a 8 e 32 bit (88/88), flusso GL con automap (`-glautomap`) | misura a coppie (`V_DrawPatch` per patch) | coordinate dell'HUD in OpenGL (scalate sulle misure GL): flusso GL diverso |
| **5. Dati** | record del par. 1.6 nella forma scelta (par. 2.4), un record per passo | golden 88/88, flusso GL, `Impronte.ps1` (57 mappe: scrive `length` e `iSegID`), salvataggi vecchi che si caricano (formato invariato) | `Prova-Costo` e misura a coppie (passo dei cicli) | un offset cambiato in una routine calda costa prestazioni; un campo GL sovrapposto a uno software letto anche dalla logica rompe lo stato (`-statehash`); i quattro `Tests.Rules*` (compilano `r_defs` con `OPENGL`) e gli shim `Tests\Shim\OpenGlGame` di `r_defs`, `info_h`, `p_mobj_h` vanno cambiati nello stesso commit |
| **6. Caldo e finestra** | varianti dallo stesso testo (par. 2.3) per `r_main`, `r_bsp`, `r_things`, `r_plane`, `r_draw`, `am_textured`; `DoomMain` unico con la strategia della finestra (`i_main` + `gl_main`, A1) | golden 88/88 (la variante software e' lo stesso testo), flusso GL dei cinque scenari, prova a mano di finestra, schermo intero, Alt+Tab (#239) | `Prova-Costo` (routine della variante software uguali byte per byte), misura a coppie software **e** OpenGL (`Misura-Gl.ps1`) | la variante sbagliata scelta nel fotogramma; il ciclo dei messaggi (fuoco, tastiera) |
| **7. Collegare tutto** | le unit OpenGL entrano anche nel programma software (e viceversa) e `ComposeEngine` sceglie a runtime; opzione `-opengl`/`-software`, voce del `.ini`, ripiego sul software (par. 2.5) | `-statehash` uguale tra i due renderer dello stesso eseguibile; golden 88/88 con il software scelto; flusso GL con OpenGL scelto | dimensione dell'`.exe`, tempo di avvio, working set con OpenGL (`BSS` del software, par. 1.9), misura a coppie dei due renderer | ordine delle `initialization` (`.itext`), parola di controllo dell'FPU (par. 1.9), un `I_Error` dove prima c'era un programma diverso |
| **8. Un solo progetto** | un `.dpr`/`.dproj` per gioco (senza `OPENGL` nei define; `OPTIMIZE_FOR_SPEED` deciso con `Prova-Costo`), `GL*32` tolti o come alias; `Tools\build.bat`, groupproj, Launcher (`Engines`), harness `Tools\Verifica\opengl` (compila un solo programma con `-opengl`), `Misura-*`, icone, README, `CLAUDE.md` | tutte le verifiche sopra, Win32 e Win64, suite complete | dimensione e avvio riportati | gli strumenti che cercano `GL*32.exe`: elenco del par. 1.8 |

### 3.1 Fetta 1 fatta: gli omonimi (2026-12-15, base `4b246ba79`)

I 10 nomi del par. 1.5 sono stati cambiati **solo dalla parte OpenGL**; `i_video`, `i_main`, `r_voxels` e i `.dpr` del software non cambiano. Diversamente da quanto scritto nella riga della fetta 1 della tabella, **nessuna chiamata passa da `IEngineDisplayOutput` e nessuna opzione e' stata spostata in una unit comune**: la consegna chiedeva una pura riorganizzazione (codice generato invariato, nessuna delega nuova), e una chiamata a interfaccia o lo spostamento di un'opzione del software cambiano il codice. La scelta tra i due renderer, prima fatta dalla `uses`, e' scritta nel punto d'uso con un ramo `{$IFDEF OPENGL}`: la fetta 3 o 4 la trasforma in una scelta del composition root.

| Nome | OpenGL dopo | Chiamanti cambiati |
|---|---|---|
| `TVoxelModel` (`gl_voxels`) | `TGlVoxelModel` | `GlVoxelItemBuilder`; campo `voxel` di `voxelmanageritem_t` (`vx_base`) con il tipo nel ramo |
| `r_generatespritesfromvoxels` (`gl_voxels`) | `gl_generatespritesfromvoxels` (stesso tipo e valore iniziale) | `GlConfiguration.Locations` (riga del `.ini` invariata), `m_menu` x4 (ramo OpenGL, comando invariato), `ComposeVoxels` (ramo nel punto d'uso) |
| `fixstallhack` (`gl_main`) | `soft_fixstallhack` (opzione del software tenuta per il file e il menu, come le `soft_*` della `Locations`) | `GlConfiguration.Locations` (riga invariata), `m_menu` x4 (indirizzo della voce nel ramo) |
| `NATIVEWIDTH`, `NATIVEHEIGHT` (`gl_main`) | `GLNATIVEWIDTH`, `GLNATIVEHEIGHT` (come `GLDRAWWIDTH`) | nessuno: li scrive solo `TGlMainRoutines.DoomMain` |
| `I_SetPalette`, `I_FinishUpdate`, `I_ReadScreen32`, `I_ShutDownGraphics` (`gl_main`) | tolte le deleghe libere; si chiama `TGlMainRoutines.I_*` (gli stessi metodi statici, una chiamata in meno) | 38 siti: gia' nel ramo OpenGL (`GlDisplayOutput`, `d_main`/`m_menu`/`st_stuff` di Doom, `d_main`/`st_stuff` di Strife) qualificati; comuni ai due programmi (`d_main` x4, `f_wipe`, `f_fade`, `r_main`, `d_main`/`f_finale`/`in_stuff`/`m_menu`/`sb_bar` di Heretic e Hexen, `PspriteRules`/`UserRules` di Hexen, `m_menu` di Strife) con il ramo nel punto d'uso e il testo del software invariato |
| `DoomMain` (`gl_main`) | tolta la delega libera; i quattro `GL*32.dpr` chiamano `TGlMainRoutines.DoomMain` | `GL*32.dpr` |

**Effetto sul censimento** (`Censisci-OpenGl.ps1` rifatto): 927 aperture e 279 rami `ELSE` in 86 file (erano 893 e 245, par. 1.1): le 34 aperture in piu' sono i rami scritti nel punto d'uso al posto della scelta fatta dalla `uses`. Non e' debito nuovo: e' la stessa scelta resa visibile, e le fette 3 e 4 la portano nel composition root.

Un sito dimenticato non compila nel programma OpenGL: nessuna unit che il programma OpenGL vede dichiara piu' quei nomi. I banchi di `Tools\Verifica` (`HarnessGl.pas`, `HarnessScriptHost.pas`, i patch) e gli shim di `Tests\Shim\OpenGl*` non nominano nessuno dei dieci (cercati); `hook-gl.patch` si applica ancora (`git apply --check`). I `Tools\Verifica\175-*` ritagliano `I_SetPalette` da un'altra `i_video` (non di id Tech 1) e non sono toccati.

**Verifica (solo compilazione e strumenti a console; nessun gioco, test o golden eseguito):**
- **Build**: `Compila-Interbloccato.ps1 -Piattaforma both` (Release) di `Doom32`, `Heretic32`, `Hexen32`, `Strife32`, i quattro `GL*32`, `Radix32`, `SpeedHaste32`, `ddc_doom`, `ddc_heretic`, `ddc_hexen`, `ddc_strife` e delle suite `Tests.Rules` x4, `Tests.OpenGl` (e le quattro per gioco), `Tests.Voxel`, `Tests.Hud`, `Tests.EngineSystem`, `Tests.Renderer`, `Tests.Parity`: 0 errori a Win32 e a Win64, nessuna riga `FALLITA`. Avvisi a Win32 uguali alla base dove misurati (`Doom32` 154, `Heretic32` 143, `GLDoom32` 105); nei log di tutte le build (Win32 e Win64) nessun avviso cade su una riga aggiunta o cambiata (righe di `git diff -U0 4b246ba79 HEAD` intersecate con file e riga degli avvisi).
- **Omonimi**: `Omonimi-Renderer.ps1` 0 nomi nei quattro giochi (prima 10); `Omonimi-Map.ps1` sui `.map` Win32 di ogni gioco: 0 da legare (prima 9), restano i 40 privati delle `Locations` e dei `.dpr`. `Controlla-Rebinding.ps1 -Base 4b246ba79`: 0 segnalazioni A/B in 28 unit.
- **`Controlla-Defs.ps1`** sui 28 `.map` (14 programmi, Win32 e Win64): 0, salvo il falso positivo noto `soft_fullscreen` in `GLDoom32`, `GLHeretic32` e `GLStrife32` (le opzioni rinominate sono `boolean` come la riga che le scrive).
- **Costo** (`Prova-Costo.ps1`, Win32 Release, build pulite). Due build pulite della **stessa** base differiscono gia': `TEngineVoxelFileSource.TryReadFile` (228/224) in `Doom32`, `V_ShrinkFlatTo64x64` (384/388) in `Heretic32`, `TActorDefFlagReader.TryAdd` (272/268), con i byte delle routine dopo spostati (oscillazioni gia' viste nel par. 12 e 4.2 di `docs\PIANO_RESIDUO_A_CLASSI.md`). Contro una base ricompilata (`base2`): `Doom32` nessuna routine di dimensione diversa; `Heretic32` `V_ShrinkFlatTo64x64` +4 in una build e, ricompilato, solo `TryAdd` -4 (oscillazioni); `GLDoom32` nessuna routine di dimensione diversa, spariscono le cinque deleghe di `gl_main` e `TVoxelModel` diventa `TGlVoxelModel`. **Operandi** (confronto del par. 12 esteso: un operando diverso e' ammesso se punta, come indirizzo assoluto o come bersaglio di una chiamata, allo stesso simbolo con lo stesso scostamento nei due `.map`; script di prova nella cartella di lavoro dell'agente, non nel repository): tra le **due build della stessa base** `Doom32` ha 18 routine non spiegate (istruzioni scambiate di posto, per esempio `mov edx,[..]`/`lea eax,[..]` in `IdentifyVersion`) e `TryReadFile` di dimensione diversa: e' il rumore. Base contro nuovo: `Doom32` 16 non spiegate, lo stesso tipo e in gran parte le stesse routine del rumore, nessuna in una routine toccata; `Heretic32` 15, tutte di quel tipo; `GLDoom32` 25: 15 sono i siti cambiati di proposito (chiamata a `TGlMainRoutines.I_*` al posto della delega in `D_FinishUpdate`, `D_DisplayHU`, `wipe_StartScreen`/`wipe_EndScreen`, `R_MakeMenuThumbnail`, `M_Responder`, `ST_DoPaletteStuff`, `ST_Stop`, i tre metodi di `TEngineGlDisplayOutput`; indirizzo delle variabili rinominate in `M_InitMenus`, `TEngineGlConfigurationLocations.Locations` e in `ComposeVoxels`; costruttore di `TGlVoxelModel` in `TEngineGlVoxelItemBuilder.Build`), 10 sono rumore (`TryAdd`, `TryRemove`, `V_ShrinkFlatTo64x64`, decodificatori, `TList<>.ExtractItem`). In `GLDoom32` 7240 operandi puntano a una tabella senza nome in fondo a `.data` (dopo l'ultimo simbolo pubblico) le cui voci si sono spostate di qualche byte: non e' codice. Ordine di inizializzazione delle unit (`.itext`) invariato in `Doom32`, `Heretic32` e `GLDoom32`. Nessuna routine per colonna, span, seg o sprite cambia. Misura a coppie non eseguita (nessun ciclo caldo toccato).
- **Stile**: `Controlla-Stile.ps1 -Diff 4b246ba79..HEAD` segnala 1508 violazioni in 32 file, tutte preesistenti nelle unit storiche medie toccate (contate sulla base e sulla testa con `-Completo` sugli stessi file: S03 da 20 a 19, `vx_base`; S17 da 459 a 458; le altre regole invariate). `Tools\build.bat strati`: 0 violazioni nuove.
- **Da eseguire** (chi integra): golden di parita' del software (88/88), flusso GL (`Confronta.ps1`, cinque scenari) e `Impronte.ps1` (cambia `GlConfiguration.Locations` e il menu: provare anche che il `.ini` scritto all'uscita resti uguale), le suite compilate qui.

### 3.2 Fetta 2 fatta: dichiarazioni senza codice e una tabella sola delle opzioni (2026-12-15, base `97111ffb5`)

Pura riorganizzazione: le righe del `.ini`, i loro valori e le variabili vere di ogni programma non cambiano. Quattro commit, annullabili uno per uno:

| Commit | Cosa |
|---|---|
| `r_segs` | tolte le 12 coppie `{$IFNDEF OPENGL}`/`{$ENDIF}` (nessun ramo `{$ELSE}`): l'unit entra solo nei programmi software |
| dichiarazioni | `VERSIONSLOPES` sempre dichiarata (`doomdef` di Doom, Heretic, Strife); `TGameDefState.WINDOWWIDTH`/`WINDOWHEIGHT` anche in OpenGL, nello stesso posto; `TRendererMain.viewpitch`/`absviewpitch` e `TRendererDraw.diskbusy_height` anche nel software, **spostate in fondo al loro blocco di `class var`** (la disposizione delle variabili del software, il programma misurato nel caldo, non cambia; `diskbusy_height` resta sotto `{$IF NOT (HERETIC OR HEXEN)}`). **Il prezzo e' nei programmi OpenGL**: `TRendererMain` passa da `setsizeneeded, viewpitch, absviewpitch, fov, rendervalidcount` a `setsizeneeded, fov, rendervalidcount, viewpitch, absviewpitch`; in `GLStrife32` `diskbusy_height` e `xlatab` si scambiano; `TGameDefState` ha in piu' `WINDOWWIDTH`/`WINDOWHEIGHT` |
| `fullscreen` | al posto di `fullscreen` (`integer` nel software, `boolean` in OpenGL) due variabili in `doomdef` x4, dichiarate in tutti e due i programmi: `soft_fullscreen: integer` e `gl_fullscreen: boolean`. Il software legge la prima (`i_main`, `i_video`, `Console.Browser`, ramo software di `r_hires`, `d_main`, `m_menu`), OpenGL la seconda (`gl_main`, `GlContext`, `GlConsoleBrowser`, ramo GL degli stessi); in `d_main` x4 il ramo `{$IFDEF OPENGL}` dentro l'espressione diventa un ramo per istruzione |
| tabella | `TEngineConfigurationLocations` (`Base\`, comune) e' la **tabella unica** delle 52 righe di `m_defs` con `location: nil`: i nomi stanno li', le variabili arrivano da tre record di `Locations.Types` (`TEngineSoftwareOptionLocations`, `TEngineGlOptionLocations`, `TEngineSharedOptionLocations`). Variabili vere: `TEngineSoftwareOptions` (`Base\`, solo software) e `TEngineGlOptions` (`OpenGl\Legacy`, ex `GlConfiguration.Locations`, solo OpenGL); riserve per il file: `TEngineGlOptionReserve` (`Base\`, solo software) e `TEngineSoftwareOptionReserve` (`OpenGl\Legacy`, solo OpenGL), con gli stessi valori iniziali di prima. `r_fakecontrast` e `r_generatespritesfromvoxels` hanno una variabile vera in ognuno dei due renderer: le da' il renderer del programma (`SharedLocations`). La scelta e' in un punto solo, `ComposeEngine` (un `{$IFDEF OPENGL}` che diventa un `if` con la fetta 7). Un campo dimenticato resta nil (`Default` nelle sei funzioni) e la tabella da' `EEngineConfigurationException` all'avvio |

**Deviazioni dalla tabella del par. 3.** (1) `fog_r`, `fog_g`, `fog_b` **non** sono stati toccati: sono campi del record delle colormap (`r_colormaps:71`, letti come `customcolormaps[i].fog_r`, e copiati in `Tests\Shim\OpenGlGame\r_colormaps`), quindi vanno alla fetta 5 con gli altri record. (2) **`fullscreen` ha ancora un `{$IFDEF OPENGL}` sui valori iniziali**: la variabile dell'altro renderer era una riserva della tabella con un valore iniziale suo (`soft_fullscreen = 1` in OpenGL, `gl_fullscreen = True` nel software); i valori iniziali si vedono solo se il programma si ferma per un errore fatale tra `ComposeDefaults` e `TEngineDefaults.Load` (`I_Destroy` esegue il piano di chiusura, che salva il `.ini` con i valori correnti: `ResetAll` gira solo dentro `Load`). Per non cambiare il file scritto in quel caso i valori iniziali restano quelli di prima in ogni programma; `Omonimi-Renderer.ps1` elenca quindi `soft_fullscreen` e `gl_fullscreen` tra i nomi "dichiarati nei due rami della stessa unit (tipo o valore diverso)": e' voluto (stesso tipo, valore iniziale diverso). Nell'eseguibile unico si sceglie un valore solo (decisione della fetta 7). (3) La copia dello schermo del renderer scelto in `SCREENWIDTH`... (par. 2.4) **non** e' stata fatta: e' comportamento nuovo (fetta 7).

**Effetto sul censimento** (`Censisci-OpenGl.ps1` rifatto): 906 aperture e 279 rami `ELSE` in 85 file (erano 927 e 279 in 86 dopo la fetta 1): -12 di `r_segs` (non ha piu' direttive `OPENGL`), -3 di `VERSIONSLOPES`, -4 di `WINDOWWIDTH`, -1 di `r_main`, -1 di `r_draw`; `fullscreen` ha lo stesso numero di aperture (il tipo e' diventato il valore iniziale), `d_main` x4 lo stesso numero.

**Verifica (solo compilazione e strumenti a console; nessun gioco, test o golden eseguito):**
- **Build**: `Compila-Interbloccato.ps1 -Piattaforma both` (Release, `bin` e `dcu` cancellati prima) di `Doom32`, `Heretic32`, `Hexen32`, `Strife32`, i quattro `GL*32`, `Radix32`, `SpeedHaste32`, i quattro `ddc_*` e delle suite `Tests.Rules` x4, `Tests.OpenGl` (e le quattro per gioco), `Tests.Common`, `Tests.EngineSystem`, `Tests.Hud`, `Tests.Renderer`, `Tests.Voxel`, `Tests.Parity`, `Tests.Configuration`: 30 progetti per 2 piattaforme, 60 log con 0 errori, nessuna riga `FALLITA` (una prima build di `Tests.Common` a Win64 falliva su due `Assert` con tipi diversi a 64 bit, corretta). Avvisi: `Doom32` 310 e `GLDoom32` 212 a Win32, come la base; nei log di tutte le build (Win32 e Win64) nessun avviso cade su una riga aggiunta o cambiata (righe di `git diff -U0 97111ffb5` intersecate con file e riga degli avvisi: 0).
- **Tabella delle opzioni**: per `Doom32` e `GLDoom32` (Win32) ogni riga con `location: nil` e' stata risolta nel `.map` della base (vecchie tabelle) e del nuovo (tabella unica e quattro classi): le 52 righe puntano agli **stessi simboli** per tutte le variabili vere; le riserve cambiano solo unit (`...Configuration.Locations.x` -> `...Configuration.GlOptionReserve.x`, `...GlConfiguration.Locations.x` -> `...GlConfiguration.SoftwareOptionReserve.x`) con la stessa dimensione; `soft_fullscreen` punta a `doomdef.soft_fullscreen` (4 byte) e `gl_fullscreen` a `doomdef.gl_fullscreen` (1 byte) in tutti e due i programmi. Test `DelphiDoom.Tests.Common.ConfigurationLocations` (5, compilati, non eseguiti): righe, ordine e renderer di ogni riga uguali alle due tabelle di prima, ogni variabile dei tre record usata una volta (salvo `white_fog_density`, difetto conservato), eccezione con un campo nil.
- **`Controlla-Defs.ps1`** (riscritto per leggere la tabella unica e le quattro classi) sui `.map` Win32 degli otto giochi: 0 variabili troppo piccole; il falso positivo noto `soft_fullscreen` dei programmi OpenGL non c'e' piu'. Righe `NONTROVATO` (variabili dell'altro programma, attese): `Doom32` 41 -> 40, `GLDoom32` 34 -> 33 (sparisce in tutti e due la riserva di `fullscreen`).
- **Omonimi**: `Omonimi-Renderer.ps1` 0 nei quattro giochi (piu' i due nomi di `fullscreen` del punto (2)); `Omonimi-Map.ps1` sui `.map` Win32 di ogni gioco: 0 da legare, 39 privati (erano 40: sparisce `LOCATION_TABLE`, che stava nelle due vecchie `Locations`). `Controlla-Rebinding.ps1 -Base 97111ffb5`: 2 segnalazioni A in `i_video` (`I_FinishUpdate` -> `I_BlitBuffer`, `I_SetPalette` -> `I_SetPalette64`), **falsi positivi**: il diff di `i_video` cambia solo `fullscreen` in tre righe, e nella base quelle chiamate erano gia' dentro `TVideoOutputRoutines` e gia' legate ai suoi membri.
- **Ordine di inizializzazione** (`.itext` dei `.map` Win32): uguale; nel software `DelphiDoom.Engine.Configuration.Locations` e' sostituita nello stesso posto da `...Configuration.GlOptionReserve` (la riserva `gl_tex_filter_string: string` e' passata li' e porta con se' la `finalization`), in OpenGL `...GlConfiguration.Locations` sparisce dall'elenco (nessuna delle unit nuove ha variabili gestite).
- **Costo** (`Prova-Costo.ps1` e confronto degli operandi del par. 12, Win32 Release, build pulite; base e `base2` = due build pulite di `97111ffb5`). Rumore base/`base2`: 14 routine con byte diversi in `Doom32` e 14 in `GLDoom32`, nessuna di dimensione diversa. Base contro nuovo: **nessuna routine del renderer o del gioco cambia dimensione**; cambiano dimensione solo `ComposeEngine` (+52), le routine della tabella (`TEngineConfigurationLocations`, nuove classi), la `Finalization` del programma e quattro simboli il cui spazio fino al simbolo pubblico seguente cambia perche' cambia cio' che il compilatore ci mette dopo (`TEngineDefaults.ForceString` 108 -> 1628, `TDictionary<string,Pointer>.TPairEnumerator.MoveNext` 244 -> 148, `TEngineDefaultPalette.Colors` 300 -> 208 in `Doom32`, `TEngineGlVoxelItemBuilder.Build` 208 -> 116 in `GLDoom32`) e `StreamBufferSetup` (460 -> 464, oscillazione gia' vista nel par. 3.1). Le routine con byte diversi (7124 in `Doom32`, 9613 in `GLDoom32`) sono spiegate dagli operandi: un operando diverso e' ammesso se punta allo stesso simbolo con lo stesso scostamento nei due `.map` (indirizzo assoluto o bersaglio di `call`/`jmp`), oppure se tutti e due puntano nella **coda senza nome di `.data`** (dopo l'ultimo simbolo pubblico: le `class var` e le variabili di implementazione, che il `.map` non elenca). Nella coda gli indirizzi si spostano di +4/+8/+12 byte (1114, 159, 5 indirizzi in `Doom32`) per le `class var` aggiunte; ogni indirizzo della base ha una sola immagine nel nuovo; l'ordine e' conservato salvo 4 indirizzi in `Doom32` (-648, -4: le riserve passate da una unit all'altra) e 11 in `GLDoom32` (le riserve, e le `class var` di `TRendererMain` riordinate e quelle aggiunte a `TGameDefState`; in OpenGL anche `soft_fullscreen` e' nuova in `doomdef` e `gl_fullscreen` passa da `.bss` a `.data` per il valore iniziale). `GLHeretic32`, `GLHexen32`, `GLStrife32` e i programmi software diversi da `Doom32` non sono stati confrontati operando per operando. Non spiegate: `Doom32` 33, `GLDoom32` 25: le routine cambiate di proposito (`ComposeEngine`, la tabella, `Finalization`), i descrittori delle classi (`..TVorbisCodebook`, `..TEngineProgramEnvironment`: dati nel codice) e differenze dello stesso tipo del rumore della base, non tutte nelle stesse routine (`IdentifyVersion`, `TryAdd`/`TryRemove`, `Extract*` di `TList<>`, decodificatori, `r_clipper.TClipper.Simplify*`; in piu' del rumore, per esempio, `TAcsBehavior.Load`, `TAcsTokenizer.DoInclude`, `ReadReplaces`, `TryConvert`, `MinkowskiSum`, i decodificatori Ogg, FLAC e AIFF); **nessuna routine per colonna, span, seg, visplane o sprite**. Misura a coppie non eseguita (nessun ciclo caldo toccato). Il controllo degli operandi e' stato fatto sulla build prima dell'ultimo ritocco (`Result := Default(...)` nelle sei funzioni delle opzioni, freddo, una volta all'avvio); sulla build finale `Prova-Costo.ps1` contro quella: cambiano dimensione solo le sei funzioni delle opzioni (e `StreamBufferSetup` 464 -> 460 in `GLDoom32`, la stessa oscillazione).
- **Banchi**: `HarnessGl.pas`, `HarnessCompat.inc`, `hook-gl.patch` e gli shim `Tests\Shim\OpenGl*` non nominano nessuno dei nomi toccati (cercati); `git apply --check hook-gl.patch` riesce. `Tools\Verifica\opengl\Compila.ps1 -Which New -Game GLDoom` (patch applicato, `GLRECORD`, sotto il blocco delle build) compila con 0 errori e 105 avvisi; non compilati gli altri tre giochi e il vecchio (`-Which Old`), e non compilato `HarnessScriptHost`.
- **Stile**: `Controlla-Stile.ps1 -Diff master..HEAD`: 45 file, le violazioni sono quelle delle unit storiche toccate; nessuna violazione non informativa cade su una riga aggiunta (intersezione con `git diff -U0`), le unit nuove sono a norma; restano 10 violazioni preesistenti in `DelphiDoom.Engine.GlContext` (S03 e nove S09: locali senza prefisso in `Create` e `ApplyFullScreen`), unit toccata solo per il nome di `fullscreen`, non portate a norma in questa fetta. `Tools\build.bat strati`: 0 violazioni nuove.
- **Da eseguire** (chi integra): golden di parita' del software (88/88), flusso GL (`Confronta.ps1`, cinque scenari) e `Impronte.ps1`, `.ini` scritto all'uscita uguale a prima per un programma software e uno OpenGL (prova a mano: `.ini` prima e dopo), le suite compilate qui (`Tests.Common` ha 5 test nuovi).

## 4. Perche' nessuna fetta di codice in questo passo

La consegna chiedeva una prima fetta solo se dimostrabile con build e strumenti a console, senza eseguire giochi, test o golden. I candidati visti:

- **Fondere le due `Locations`**: sono gia' nella forma voluta (una interfaccia, due classi, scelta in `Composition`); fonderle oggi rimetterebbe un `{$IFDEF}` in `Base` o porterebbe le unit `gl_*` nel programma software, cioe' la fetta 7.
- **Unificare il tipo di `fullscreen`**: non e' una riorganizzazione pura (par. 2.4): cambia il significato di una variabile scritta per indirizzo da `m_defs`.
- **Dichiarazioni senza codice** (`VERSIONSLOPES`): stanno in `doomdef` x4, unit storiche medie; la regola "codice toccato = codice a norma" (`docs\STILE.md`) chiede di portarle a norma per intero nello stesso commit (nomi storici pubblici con `stile-ok`), un lavoro molto piu' grande della fetta e senza valore da solo. Le altre dichiarazioni (campi di record, `class var`) cambiano dimensioni o indirizzi nei due programmi: la prova richiede i golden, che qui non si eseguono.
- **Gli omonimi** (fetta 1) cambiano chiamate (le deleghe `I_*`) e quindi i byte di decine di routine: dimostrabili solo con golden e flusso GL.

Quindi questo passo si ferma all'inventario, al progetto e agli strumenti. La fetta 1 e la fetta 2 sono le prossime, con chi puo' eseguire i golden e il flusso GL.

## 5. Rischi

- **Nomi omonimi legati alla unit sbagliata** (par. 1.5): non danno errori di compilazione; si controllano con lo strumento e con i `.map`.
- **Variabili scritte per indirizzo** da `m_defs`, dal menu e dai `Locations` con un tipo piu' largo: `Controlla-Defs.ps1` su ogni `.map`, a 32 e 64 bit (gli eseguibili OpenGL e Win64 non sono mai stati controllati).
- **Test, shim e banchi fuori dal censimento** (par. 1.8): `Tests.Rules*` con `OPENGL`, shim `Tests\Shim\OpenGl*`, `Tests.Hud.Legacy`.
- **Banchi in `Tools\Verifica` con `{$IF DECLARED(...)}`** (`HarnessGl.pas`, `HarnessScriptHost.pas` con 14, `ScriptHostDump.pas`, `harness_sweep.pas`): un nome spostato li fa compilare nel ramo sbagliato senza errore; vanno riletti a ogni fetta che sposta nomi.
- **Prestazioni**: il software e' il percorso caldo misurato dalla #185; l'eseguibile unico non deve aggiungere nulla per colonna, span, seg o sprite (par. 2.3). La misura a coppie va fatta a macchina scarica.
- **Prove a mano** (#239): finestra, schermo intero, cambio di renderer dal Launcher, scheda grafica vera, ripiego senza OpenGL: nessuna si fa a console.
