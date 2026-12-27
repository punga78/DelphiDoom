# IdTech4\Q3Render

Renderer di Quake III Arena **senza OpenGL**, fasi R0 e R1 (issue #254; piano e censimento: `docs\Q3RENDER_CENSIMENTO.md`, numeri sui `.qvm` di OpenArena: `docs\QUAKE3_CENSIMENTO.md` par. 9). Quello che cgame e ui chiedono al renderer (`re.RegisterShader`, `re.RegisterModel`, `re.LoadWorld`, `re.ModelBounds`, `re.LerpTag`, `re.inPVS`) si serve da dati veri: immagini decodificate, script `.shader` letti, md3 letti, BSP in liste di superfici. Non disegna e non apre nessun contesto. Una classe per unit, `DelphiDoom.Q3Render.*`, dipendenze iniettate, `TQ3RenderFactory` come composition root. **Nessun chiamante nel motore.**

```pascal
LSystem := TQ3RenderFactory.CreateSystem(LFileSystem);                       // IGameFileSystem di Framework\Formati\Wad
LRenderer := TQ3RenderFactory.CreateHostRenderer(LRecordingRenderer, LSystem); // IQ3HostRenderer per IQ3HostClientServices
// dopo CG_INIT:
LSystem.Shaders.RegisteredCount; LSystem.Images.MissingNames; LSystem.Models.LoadedCount;
```

## Mappa C -> Pascal

| C (`renderer\`) | Pascal | Note |
|---|---|---|
| `LoadTGA` (`tr_image.c`) | `TQ3TgaReader` (`Image.TgaReader`) | tipi 2, 3, 10; zero differenze dal C vero (23 file, tutti gli errori) |
| `LoadJPG` (`tr_image.c`) | `TQ3JpegReader` (`Image.JpegReader`) sopra `Framework\Formati\Jpeg` | IDCT float, filtro triangolare, RGB, alfa 255; tolleranza sotto |
| `R_LoadImage` | `TQ3ImageLoader` (`Image.Loader`) | `.tga` poi `.jpg`; con `AExtensionSearch` la ricerca di ioquake3 (OpenArena) |
| `R_FindImageFile` (senza GL) | `TQ3ImageCatalog` (`Image.Catalog`) | nome -> handle, mancanti ricordati |
| `R_FindShader`, `RE_RegisterShader` | `TQ3ShaderRegistry` (`Shader.Registry`) sopra `IdTech4\Decl` | le immagini degli stage; difettosa = handle 0 |
| `RE_RegisterModel`, `R_LoadMD3` (parte dei dati), `R_ModelBounds`, `R_LerpTag` | `TQ3ModelRegistry` (`Model.Registry`) sopra `Framework\Formati\Models` | LOD, shader delle superfici, modelli `*N` del mondo |
| `RE_RegisterSkin`, il ramo `customSkin` di `R_AddMD3Surfaces` | `TQ3SkinRegistry` di `Framework\Formati\Models` (testo letto da `Files.TextSource`), `TQ3HostRendererAdapter.RegisterSkin`, `TQ3FrontEnd` | skin senza superfici = handle 0; le shader della skin si registrano con lei |
| `RE_LoadWorldMap`, `R_LoadSurfaces` e le altre `R_Load*` | `TQ3WorldLoader` (`World.Loader`) sopra `IdTech4\MapFile` | ordine del C; superfici per tipo |
| `world_t`, `R_PointInLeaf`, `R_inPVS` | `TQ3RenderWorld` (`World.Data`) | |
| `re.*` di `cl_cgame.c` e `cl_ui.c` | `TQ3HostRendererAdapter` (`Host.Adapter`), decora un `IQ3HostRenderer` | il registratore di `Q3Host` resta sotto |
| `ri.FS_ReadFile` | `IQ3RenderFiles`, `TQ3RenderGameFiles` (`Files.GameFs`) | |

## Parita'

- **TGA e JPEG col C vero**: `Tools\Verifica\254\imagegen.c` include senza modifiche `LoadTGA` e `LoadJPG` ritagliate da `tr_image.c` e il `jpeg-6` di Quake III; `Make-Image-Golden.ps1` scrive `Tests\Data\Q3Render\image.golden.txt` (23 file del repository in `Tests\Data\IdImages\tga`, `Tests\Data\Q3Render\tga` e `Tests\Data\Jpeg`, piu' 34 JPEG e 35 TGA di `pak0.pk3` di OpenArena letti da `Reference`, il test relativo e' ignorato se manca). TGA: **zero differenze**. JPEG dei file del repository (4:4:4): zero. JPEG di OpenArena: 33 su 34 uguali; uno ha 36 byte su 262 144 che differiscono di 1-2: l'IDCT float del C non e' stabile tra compilazioni (tre compilazioni del C danno due risultati diversi per quel file), la tolleranza del test e' dichiarata (`SameWithinFloatDct`: al piu' 3 JPEG, somma dei byte entro 128).
- **Il resto** non ha una risposta del C compilabile da solo e si prova con test sul comportamento letto dal C: shader (la lettura ha la sua parita' in `Tests.Decl`), md3 (letto da `Framework\Formati\Models`, parita' sul C in `Tests.Models`), BSP (parita' in `Tests.MapFile`). `TQ3WorldLoader` e' provato sui BSP di `Tests\Source\DelphiDoom.Tests.MapFile.BspSample` (nessun BSP nel repository) e su `oa_dm1` di OpenArena.
- **Prova sui dati veri** (`TTestQ3RenderReach`, saltata senza OpenArena): `qagame` fa `GAME_INIT`, `cgame` fa `CG_INIT` e un fotogramma, `ui` il menu, con l'adattatore al posto del registratore (stessi 12 `.qvm`, stesse chiamate): `reach.golden.txt`, Win32 = Win64.

## Differenze volute dal C

1. **Ricerca delle immagini di ioquake3** (opzione `AExtensionSearch`, attiva in `CreateSystem`): OpenArena scrive `clampmap menu/art/skill1` senza estensione e il suo motore (ioquake3) prova `.png`, `.tga`, `.jpg`, `.pcx`, `.bmp`; il `R_LoadImage` di Quake III 1.32 dice "nessuna immagine". Con `False` il comportamento e' quello di 1.32 (test).
2. PNG, PCX e BMP non si decodificano (contati in `TQ3ImageLoader.UnsupportedFound`).
3. Un file TGA che finisce prima dell'immagine, una larghezza o altezza negativa (il C la legge `short` con segno) o sopra 8192 sono `EQ3RenderException` (il C legge oltre il buffer o alloca gigabyte). Un JPEG in scala di grigi e' R = G = B (il C scrive 4 byte per pixel in un buffer da 1: testato sul C vero, un file del repository lo manda in un ciclo), un JPEG rovinato o troncato e' `False` (il C chiama `exit`).
4. Un'immagine che non carica (o che solleva) e' **mancante** e ricordata: non si rilegge (il C la cerca a ogni richiesta). I pixel si tengono solo con `AKeepPixels` (le immagini di un gioco sono centinaia di megabyte).
5. **`R_inPVS`** come `CM_ClusterPVS`: senza dati di visibilita' la riga e' tutta uno (si vede tutto); con i dati, un cluster fuori tabella ha la riga del cluster 0; un punto in una foglia solida (cluster -1) legge il byte prima della riga (`vis[-1 >> 3]`, bit 7: l'ultimo byte della riga precedente; per la prima riga il C legge memoria dell'heap prima del blocco, qui zero). Nessuna divergenza voluta se non quest'ultima.
6. Una superficie che i caricatori rifiutano (vertici o indici oltre i lump) e' contata in `RefusedCount` e lasciata fuori (il C legge fuori dal lump): `IdTech4\MapFile` le segnala.
7. Le shader di un md3 si registrano per ogni LOD letto, anche se solo il LOD 0 si tiene. Il modello che non carica non e' un modello difettoso nella tabella (il C tiene una voce `MOD_BAD`): qui e' ricordato come mancante e `Register` da' 0.
8. Le numerazioni dei handle sono quelle della libreria (1, 2, ...), **non** quelle del registratore di `Q3Host`: l'adattatore tiene la corrispondenza e ai moduli da' i numeri del registratore, **tranne che per un modello che non si carica**: `RegisterModel` da' 0 come `RE_RegisterModel`, perche' cgame decide cosa disegnare su quello 0 (canna di un'arma solo se c'e', mani di riserva, giocatore di default); con un numero aggiungeva un'entita' senza modello, disegnata come i tre assi (#254).

## Difetti del C conservati

- `LoadTGA` accetta il tipo 3 con 24 o 32 bit (lo `switch` e' sulla profondita'), un'esecuzione RLE puo' passare da una riga all'altra e finisce all'ultima riga, il bit "origine in alto" e' solo un avviso (non capovolge): tutto conservato e nel golden.
- `LoadJPG` termina con `jpeg_destroy_compress` su un decompressore, e legge un blocco intero di 4096 byte oltre la fine del file.
- `R_ModelBounds` di un modello a maglia dice i limiti del **primo** fotogramma.

## R1: la lista di disegno e il backend sul registratore di chiamate GL (ondata 13, 2026-11-19)

Fase R1 del renderer (piano: `docs\Q3RENDER_CENSIMENTO.md` par. 2 e 4). Quello che cgame costruisce con `re.ClearScene`, `re.AddRefEntityToScene`, `re.AddPolyToScene`, `re.AddLightToScene`, `re.RenderScene`, `re.SetColor`, `re.DrawStretchPic` diventa una **lista di `drawSurf_t` ordinata per shader** (il fronte) e, tra `BeginFrame` e `EndFrame` dell'adattatore, un **flusso di chiamate GL scritte come testo** nel registratore di `Framework\Sistema\OpenGlBinding\Recorder` (il backend). Nessun contesto OpenGL, nessuna texture: i numeri di texture sono 1, 2, 3... nell'ordine in cui le immagini si legano la prima volta.

```pascal
LGl := TGlCallRecorder.Create(LStream);                                  // IGlCallRecorder
LRenderer := TQ3RenderFactory.CreateRenderingHostRenderer(LRecorder, LSystem, LGl);
LAdapter := LRenderer as TQ3HostRendererAdapter;
LAdapter.BeginFrame;  { ...CG_DRAW_ACTIVE_FRAME, i re.* di cgame... }  LAdapter.EndFrame('cgame frame');
LAdapter.Renderer.Front.Stats; LAdapter.Renderer.Backend.Stats;         // drawSurf, batch, superfici non portate
```

| C (`renderer\`) | Pascal | Prova |
|---|---|---|
| `RE_ClearScene`, `RE_AddRefEntityToScene`, `RE_AddDynamicLightToScene`, `RE_AddPolyToScene` (limiti, fog dei poligoni) | `TQ3SceneBuffers` (`Scene.Buffers`) | test sul comportamento |
| `refEntity_t`, `refdef_t`, `polyVert_t` dalla memoria del modulo | `TQ3SceneReader` (`Scene.Reader`), tipi in `Scene.Types` | dimensioni e offset |
| `R_RotateForViewer`, `R_RotateForEntity`, `R_SetupFrustum`, `SetFarClip`, `R_SetupProjection` | `TQ3ViewSetup` (`View.Setup`) | **C vero** |
| `R_CullLocalBox`, `R_CullPointAndRadius`, `R_CullLocalPointAndRadius` | `TQ3ViewCuller` (`View.Culler`) | **C vero** (via `R_RecursiveWorldNode`) |
| `R_MarkLeaves`, `R_RecursiveWorldNode`, `R_CullSurface` (`R_CullGrid`, `R_CullTriSurf`), `R_DlightSurface`, `R_AddWorldSurface`, `R_AddWorldSurfaces`, `R_AddBrushModelSurfaces` | `TQ3WorldSurfaceAdder` (`World.Surfaces`) | **C vero** (brush model e griglie: solo test sul comportamento) |
| `R_AddDrawSurf`, `R_DecomposeSort` | `TQ3DrawList` (`Draw.List`) | **C vero** |
| `qsortFast`, `shortsort` | `TQ3DrawSurfSorter` (`Draw.Sorter`), passo per passo | **C vero** (l'ordine dei pari merito) |
| `R_GenerateDrawSurfs`, `R_AddEntitySurfaces`, `R_AddPolygonSurfaces`, `R_AddMD3Surfaces` (`R_CullModel`, `R_ComputeFogNum`), `R_SortDrawSurfs`, `R_RenderView`, `RE_RenderScene` | `TQ3FrontEnd` (`Scene.FrontEnd`) | **C vero** per mondo e ordinamento; entita' e md3: test sul comportamento |
| `R_FindShader` (chiave nome + indice di lightmap, shader di sola immagine), `CreateInternalShaders`, `SortNewShader` | `TQ3ShaderTable` (`Shader.Table`) | test sul comportamento |
| `renderCommandList_t`, `RE_BeginFrame`, `RE_SetColor`, `RE_StretchPic`, `R_AddDrawSurfCmd`, `RE_EndFrame` | `TQ3CommandList` (`Frame.Commands`), `TQ3Renderer` (`Frame.Renderer`) | test sul comportamento |
| `GL_Bind`, `GL_SelectTexture`, `GL_TexEnv`, `GL_Cull`, `GL_State` | `TQ3GlState` (`Backend.State`) | test sul comportamento |
| `RB_ExecuteRenderCommands`, `RB_DrawSurfs`, `RB_RenderDrawSurfList`, `RB_BeginDrawingView`, `RB_SetGL2D`, `RB_StretchPic`, `RB_BeginSurface`, `RB_EndSurface`, `RB_StageIteratorGeneric`, `RB_StageIteratorVertexLitTexture`, `RB_StageIteratorLightmappedMultitexture`, `DrawMultitextured`, `RB_SurfaceFace`, `RB_SurfaceTriangles` | `TQ3Backend` (`Backend.Executor`), `IQ3GlSink`/`TQ3GlRecordingSink` (`Backend.Gl`) | **golden di regressione, nessun oracolo** |

**Parita' (e dove non c'e')**. Il fronte e' provato contro il **vero** `tr_main.c` e `tr_world.c` di Quake III compilati con gcc (`Tools\Verifica\254\build-front.sh`: `frontgen.c` carica `maps/oa_dm1.bsp` come `R_LoadNodesAndLeafs`, `R_LoadMarksurfaces`, `R_LoadVisibility` e le `Parse*` di `tr_bsp.c` e fa girare `R_RenderView` su 6 viste di `Tests\Data\Q3Render\front.views.txt`, 2 con dlight): frustum, matrice di proiezione, limiti del visibile, e per ogni vista la lista ordinata di `(chiave di sort, superficie)` (600 drawSurf, 83 con i bit dei dlight) uguali **bit per bit** a Win32 e a Win64 (`front.golden.txt`, `TTestQ3Front`). Le shader della prova non sono quelle del gioco: la shader k del BSP ha `cullType = k mod 3`, `sort = SS_OPAQUE`, `sortedIndex = (3k mod 8) + 1` (pochi valori, molti pari merito: prova che l'ordine di `qsortFast` e' lo stesso). **Il backend non ha un oracolo**: il C disegna in un contesto vero e qui non c'e' ne' un contesto ne' un C che giri senza. `backend.golden.txt` (somma FNV di ogni fotogramma del registratore, contatori e superfici non portate su `oa_dm1`, 6 fotogrammi di una vista e di un 2D piu' uno solo 2D) dice solo che il flusso non cambia per caso: **non e' parita' con il C**. Win32 e Win64 danno lo stesso flusso.

**Numeri sul primo fotogramma di cgame di OpenArena** (`reach.render.golden.txt`, stesso pilota della R0: `oa_dm1`, uno snapshot finto): `CG_INIT` non fa nessuna scena; il primo fotogramma ne fa **una e produce 57 drawSurf**, tutte facce del mondo (nessuna entita': lo snapshot finto non ne ha), disegnate dal backend in **37 batch** con 53 `StretchPic` (HUD) e 24 texture; la ui fa altre 3 scene (nove superfici md3, col mondo spento: `RDF_NOWORLDMODEL`) e 897 `StretchPic`.

**Differenze volute dal C (R1)**
1. **Shader**: una shader che non carica non e' una voce propria della tabella (il C ne fa una con `defaultShader`): e' la voce 0. Cambia solo il numero assoluto di `sortedIndex`, non l'ordine di quelle disegnate. Le chiavi sono nome + indice di lightmap (`LIGHTMAP_2D` per `RE_RegisterShader`, `LIGHTMAP_NONE` per le shader dei md3 e della nebbia, `LIGHTMAP_BY_VERTEX` per le soup e i flare). Il collasso del multitexture e' applicato alle shader che il registro ha letto senza (la scheda ha due unita' e `GL_ADD`). **Ordine di registrazione**: le shader delle superfici di un md3 entrano nella tabella quando l'adattatore registra il modello (come `R_LoadMD3`), ma solo quelle del LOD 0 (le altre sono nel registro, non nella tabella); `sortedIndex` tiene i pari merito nell'ordine di registrazione, quindi un LOD con shader diverse puo' dare un ordine diverso di shader con la stessa `sort`. Nella prova col C vero la tabella e' finta e il problema non c'e'.
2. **Viste in specchio o portale** (`R_MirrorViewBySurface`): non fatte. Le superfici con `sort == SS_PORTAL` restano nella lista e sono contate in `Stats.PortalSurfaces`.
3. **md3**: l'illuminazione (`R_SetupEntityLighting`) e' della sezione "L'illuminazione dei modelli"; gli MD4 nella sezione "I modelli MD4".
4. `R_AddWorldSurfaces` con 32 dlight: `(1 << 32) - 1` e' 0 a x86 (shift mascherato), come il C. `r_showcluster` non c'e': il primo `R_MarkLeaves` marca sempre (il flag `modified` della cvar nuova).
5. Un fog che il BSP non rende possibile (mattone fuori dai lump) ha una scatola vuota (il C si ferma con un errore).
6. `RE_AddRefEntityToScene` con `reType` che non esiste, e `RE_RenderScene` senza mondo e senza `RDF_NOWORLDMODEL`, sono `EQ3RenderException` (il C: `ERR_DROP`); l'adattatore le prende e le segnala all'`ILog`.
7. **Backend non portato** (contato in `Backend.Stats`): ombre con lo stencil, `RB_Hyperspace`, `RB_ShowImages`, video map e le superfici flare del mondo (`RB_SurfaceFlare` del C e' vuota); i flare di `tr_flares.c` sono nella sezione "I flare". Griglie, poligoni, sprite, raggi, md3, cielo, passo dei dlight e della nebbia sono della R1b. La scheda e' quella di OpenGL 1.x con `glLockArraysEXT` e due unita' di texture; `r_overBrightBits` di default 1 (luce di identita' 0,5; in finestra 0, vedi R2, quarto passo). L'ordine di `glDrawElements`: l'indice, i vertici, le coordinate e i colori che il C legge dai puntatori sono impronte nella stessa chiamata (i puntatori delle `gl*Pointer` sono simbolici: il numero dice quale buffer).
8. Le texture si numerano al primo `glBindTexture` (il C le numera alla creazione).

**Difetti del C conservati**: `needDlights` come 0/1 passato come maschera (solo il dlight 0 per i brush model), `R_MarkLeaves` che scorre anche i nodi di decisione con cluster e area 0, `qsortFast` non stabile (e' l'ordine dei pari merito), `tr.viewCount` incrementato due volte per vista.

## R1b: le superfici del backend, il cielo e i passi (ondata 14, 2026-11-19)

Quello che la R1 contava soltanto ora e' disegnato sul registratore, **con parita' sul C vero dove il C e' autonomo**. Il C si compila con gcc a 32 bit (SSE, `-D__STRICT_ANSI__`) in `Tools\Verifica\254\surfgen.c` + `build-surf.sh`: `tr_surface.c`, `tr_curve.c`, `tr_shade_calc.c` e `tr_noise.c` come sono (l'unica modifica e' il taglio dell'assembler x86 di `myftol` in `tr_shade_calc.c`), e **inclusi** nello stesso file `tr_bsp.c` (`ParseMesh`, `R_StitchAllPatches`, `R_FixSharedVertexLodError`), `tr_sky.c` e `tr_shade.c` (cosi' `ProjectDlightTexture` e `RB_FogPass` girano davvero). I comandi stanno in `Tests\Data\Q3Render\surf.cases.txt` (letto dal C e dal test) e `surf.map.cases.txt` (le 42 patch di `maps/oa_ctf2.bsp` di `pak1-maps.pk3` da quattro punti di vista); le risposte in `surf.golden.txt` (1479 righe) e `surf.map.golden.txt` (340). `TTestQ3Surfaces` le rifa' con la libreria e le confronta riga per riga: **zero differenze a Win32 e a Win64**.

| C (`renderer\`) | Pascal | Prova |
|---|---|---|
| `RB_SurfaceGrid` (`LodErrorForVolume`, righe e colonne del LOD, passate multiple), `RB_SurfacePolychain`, `RB_SurfaceSprite` (`RB_AddQuadStamp`), `RB_SurfaceBeam` (i vertici della striscia), `RB_SurfaceRailCore`, `RB_SurfaceRailRings`, `RB_SurfaceLightningBolt`, `RB_SurfaceMesh` con `LerpMeshVertexes`, `RB_CheckOverflow` | `TQ3SurfaceTessellator` (`Backend.Surfaces`) | **C vero** (i comandi di `surf.cases.txt`: griglie da 3x3 a 65x65 con `r_lodCurveError` 250, 0, negativo e enorme, orientamento dell'entita' e specchio, poligoni da 3 a 64 vertici, md3 con LOD e `backlerp`, overflow con il flush) |
| griglie di una mappa vera | `TQ3WorldLoader` + `TQ3SurfaceTessellator` | **C vero** (`ParseMesh`, cucitura, errori di LOD: 42 patch x 4 viste) |
| `R_InitSkyTexCoords`, `RB_ClipSkyPolygons`, `MakeSkyVec`, `DrawSkyBox`, `R_BuildCloudData`, `RB_StageIteratorSky`, `RB_DrawSun` | `TQ3SkyBox` (`Backend.Sky`) | **C vero** (tabelle delle nuvole, facce toccate, strisce, nuvole in `tess`, sole) |
| `ProjectDlightTexture`, `RB_FogPass` (con `RB_CalcFogTexCoords` di `IdTech4\Decl`), `R_TransformDlights` | `TQ3ShadingPasses` (`Backend.Passes`) | **C vero** (`ProjectDlightTexture` e `RB_FogPass` di `tr_shade.c`: texture, stato, indici e impronte degli array del `glDrawElements`) / `R_TransformDlights` test sul comportamento |
| `R_LoadFogs` (colore, `tcScale`, piano di superficie) | `TQ3Backend.BuildFogs` | test sul comportamento (le nebbie di `oa_dm1` partecipano al golden del backend) |
| `R_ComputeLOD`, `ProjectRadius`, il LOD in `R_AddMD3Surfaces` e in `R_CullModel`, i livelli di `RE_RegisterModel` | `TQ3FrontEnd.ComputeLod`, `TQ3ModelRegistry.LodCount/GetModelLod` | test sul comportamento (vicino: livello 0, lontano: 2), **nessun oracolo**: il C vero di `tr_mesh.c` non e' stato compilato |
| `RB_SurfaceAxis` (modello nullo), `RB_SurfaceEntity` | `TQ3Backend` | test sul comportamento |

**Misure** (`reach.render.golden.txt`, `backend.golden.txt`): il primo fotogramma di cgame su `oa_dm1` e' sempre **57 drawSurf, 37 batch**; `oa_dm1` non ha patch (0 griglie), le 3 scene della ui disegnano 9 superfici md3 (prima contate), i 6 fotogrammi del golden del backend con le luci delle viste fanno **18 draw del passo dei dlight e 6 della nebbia**, 230 batch e 48 texture. Le superfici delle entita' e i poligoni sono provati con una scena fatta a mano (`TTestQ3Entities`, senza OpenArena): poligono, sprite, raggio, rail core e rings, lightning, md3, modello nullo, cielo di una shader `skyParms`, tre livelli di detail.

**Differenze volute dal C (R1b)**
1. **Le tabelle delle nuvole** (`s_cloudTexCoords`, `s_cloudTexP`) sono globali nel C e le riscrive ogni shader sky letta (vale l'ultima per tutti i cieli); qui `TQ3SkyBox` le calcola per l'altezza delle nuvole della shader che disegna. Con un solo cielo per mappa e' lo stesso.
2. **Il box esterno** si disegna se la shader nomina un'immagine per `outerbox[0]`; il C lo salta anche se l'immagine e' `tr.defaultImage` (non trovata): qui il catalogo non e' interrogato.
3. **Le maschere dei dlight** per superficie stanno nel `drawSurf` (`TQ3SurfaceRef.DlightMask`) e non nella superficie, dove il C le lascia da un fotogramma all'altro (una luce spenta puo' lasciare un bit vecchio: nessun test lo dipende). `R_TransformDlights` si fa a ogni cambio di entita', non solo per i brush model con `needDlights`.
4. **I modelli md3** con un frame fuori dal modello sono un'eccezione (il C legge oltre la superficie); il front end rimette a 0 i frame invalidi e li **scrive nell'entita'** (il C li scrive in `ent->e`), cosi' il backend li trova. Un livello di detail che i file non hanno e' quello piu' dettagliato che c'e' (il C ha un puntatore NULL e si ferma); `r_lodbias` non anticipa l'uscita del ciclo dei livelli.
5. **NaN**: alcune patch di `oa_ctf2` hanno coordinate della lightmap che sono NaN gia' nel file (una patch senza lightmap); le impronte sono uguali solo se tutti i NaN sono lo stesso valore: il confronto (C e Delphi) porta ogni NaN a `7fc00000`, perche' il payload dipende dall'istruzione (x87 o SSE). `TQ3Backend.Execute` maschera le eccezioni della FPU come fa il C.
6. **Flare** (superfici del mondo; `tr_flares.c` e' nella sezione "I flare"): il C non li disegna con i default: `r_flares` vale 0, `RB_AddDlightFlares` e' commentata in `RB_RenderFlares` e `RB_SurfaceFlare` (la superficie del mondo) e' vuota. Le 10 superfici flare di `oa_dm1` sono contate in `Backend.Stats.SkippedFlares` e non disegnano nulla, come nel C. `RB_DrawSun` e' portato (con parita') ma, come nel C (`#if 0` in `RB_RenderDrawSurfList`), non e' chiamato.
7. **Specchi e portali**, ombre con lo stencil e `RB_ShadowFinish`: come nella R1.

**Difetti del C conservati**: `R_BuildCloudData` che riempie `tess` una volta per stage senza svuotarlo e con tre stage e un cielo ampio supera `SHADER_MAX_VERTEXES` (il C si ferma con `ri.Error`: qui `EQ3RenderException`); `RB_SurfaceBeam` che non disegna nulla per un raggio lungo zero; `FillCloudBox` con `if ( 1 )` al posto di `fullClouds` (il ramo che cambia `MIN_T` per faccia e' codice morto); `RB_SurfaceMesh` e `RB_SurfacePolychain` che non scrivono il secondo set di coordinate di texture.

## R2, primo passo: il sink di un contesto GL (2026-12-11)

Le chiamate del backend possono andare a un OpenGL vero. Chi fa il contesto e' il secondo passo (sotto).

| C | Pascal | Cosa fa |
|---|---|---|
| i puntatori `qgl*` usati dal backend | `IQ3GlApi` (`Backend.Gl.Api`), `TQ3OpenGlApi` (`Backend.Gl.OpenGlApi`, su `dglOpenGL`) | metodi tipizzati; il test ha un finto |
| (le chiamate come testo di `IQ3GlSink`) | `TQ3GlDispatchSink` (`Backend.Gl.DispatchSink`) | nome e argomenti -> chiamata di `IQ3GlApi`; nome sconosciuto o argomenti di altro tipo: `EQ3RenderException` |
| `GL_SetDefaultState` (`tr_init.c`) | `TQ3GlDefaultState.Apply` (`Backend.Gl.DefaultState`) | da applicare una volta sul contesto nuovo, prima del primo frame (accende `GL_VERTEX_ARRAY`: senza, `glDrawElements` non disegna) |

`TQ3Renderer.Create` ha un ultimo parametro facoltativo `ASink`: senza, le chiamate vanno al registratore come prima (il golden del backend non cambia).

Differenze volute dal C: i puntatori del backend sono simbolici, quelli veri si danno a `glDrawElements` dai blocchi della chiamata (compattati, stride 0); un array di coordinate di texture o di colori acceso ma senza dati si spegne per quel disegno; `glLockArraysEXT` e `glUnlockArraysEXT` si scartano; `GL_TextureMode` non c'e' (e' delle texture).

**Texture**: nel primo passo i numeri di `glBindTexture` non avevano un oggetto con un'immagine; dal terzo passo (sotto) l'hanno.

## R2, secondo passo: il contesto WGL di una finestra (2026-12-11)

| C | Pascal | Cosa fa |
|---|---|---|
| `GLimp_Init`, `GLimp_Shutdown` (`win_glimp.c`, solo in finestra) | `TQ3WglContext` (`Context.Wgl`, `IQ3GlContext`) | su una finestra che esiste: formato pixel (colore 32, depth 24, stencil 8, doppio buffer), contesto, corrente, api, `GL_SetDefaultState`; un passo fallito e' `EQ3RenderException` con la ragione e si rilascia solo cio' che e' stato fatto |
| le chiamate di Windows e WGL | `IQ3WglPlatform` (`Context.Platform.Intf`), `TQ3WglPlatform` (`Context.WglPlatform`) | nei test un finto |
| `GLimp_EndFrame` | `TQ3PresentingFrames` (`Context.PresentingFrames`) | `SwapBuffers` dopo `EndFrame`, non dopo `AbortFrame` |
| | `TQ3GlCountingSink` (`Backend.Gl.CountingSink`) | le chiamate al contesto restano contate (solo il nome) |

La factory del contesto e' `TQ3GlContextFactory` (`Context.Factory`), separata da `TQ3RenderFactory` perche' chi non apre finestre non linki `dglOpenGL`. La finestra non e' della libreria (la libreria riceve un `HWND`): la da' `Quake3Server -cgame -glwindow`. `CreateRenderingHostRenderer` ha un ultimo parametro facoltativo `ASink`.

Differenze dal C: solo in finestra (niente schermo intero, gamma, CDS), un solo formato pixel chiesto (il C ripiega su depth 16 e senza stencil), nessun controllo del driver miniport.

## R2, terzo passo: le texture (`R_CreateImage`)

| C (`renderer\tr_image.c`) | Pascal | Cosa fa |
|---|---|---|
| `ResampleTexture`, `R_MipMap` (`r_simpleMipMaps 1`), `Upload32` | `TQ3TextureProcessor` (`Texture.Processor`), puro | potenza di 2 (`r_roundImagesDown 1`), `r_picmip 1`, massimo della scheda, catena dei mipmap, formato 3 o 4, filtri e wrap |
| `R_CreateDefaultImage`, `R_CreateBuiltinImages`, `R_CreateDlightImage`, `R_CreateFogImage` | `TQ3BuiltinImages` (`Texture.Builtins`) | `*default`, `*white`, `*dlight`, `*fog` |
| `R_FindImageFile`, `R_CreateImage` | `IQ3TextureStore` (`Texture.Intf`), `TQ3GlTextureStore` (`Texture.Store`) | immagine dal caricatore (con la ricerca di ioquake3) o lightmap del mondo, poi `glTexImage2D` e `glTexParameter` su `IQ3GlApi` |
| `RE_RegisterShaderNoMip` (`mipRawImage` falso) | `IQ3ShaderTable.FindShader(..., False)` | lo shader di sola immagine non ha mipmap ne' picmip e fa clamp |

`TQ3Backend` chiama il deposito **la prima volta che lega un numero nuovo** (`TextureNumber`), prima del `glBindTexture`; senza deposito (il registratore) il flusso di chiamate e' quello di prima. Le chiamate di creazione vanno a `IQ3GlApi` e non al sink: non sono contate nel riepilogo ne' scritte nel golden. Lo passa `TQ3RenderFactory.CreateTextureStore` a `CreateRenderingHostRenderer` (`Quake3Server -cgame -glwindow`).

Prova: casi calcolati a mano dal C (`TTestQ3TextureProcessor`, `TTestQ3BuiltinImages`, `TTestQ3TextureStore`, un test in `TTestQ3Entities`); **nessun C compilato** ha dato valori di riferimento.

**Differenze dal C**
1. La texture nasce al **primo disegno**, non alla registrazione: l'immagine si rilegge dai `.pk3` (nessun pixel tenuto in memoria), con un costo al primo fotogramma che la usa; tra due richieste dello stesso nome con parametri diversi vince la prima disegnata.
2. (tolta nel quarto passo: `clampmap` fa `GL_CLAMP`, `TQ3TextureBundle.IsClampMap` di `IdTech4\Decl`.)
3. Non portati: `R_MipMap2` (`r_simpleMipMaps 0`), `r_texturebits` 16 e 32, compressione, `r_colorMipLevels`, `GL_TextureMode` a runtime (`GL_LINEAR_MIPMAP_NEAREST` fisso). `R_LightScaleTexture` e' portata (`TQ3TextureProcessor.LightScale`, con le tabelle di `R_SetColorMappings` senza rampa gamma): con `r_gamma 1` e `r_intensity 1`, i valori predefiniti, non cambia i pixel.
4. Il ciclo del massimo della scheda ferma i lati a 1 (il C puo' portarne uno a 0 e non finire).
5. I numeri di texture sono 1, 2, ... (il C: 1024 + n) e non si ridanno dopo la cancellazione.
6. La libreria non tocca la rampa gamma: la mette il programma (`Quake3.Video.*`, #286) a schermo intero; in finestra o con `r_ignorehwgamma 1` `r_gamma` agisce solo sui texel, come il C su una scheda senza rampa (le immagini senza mipmap gia' alla loro misura, lightmap comprese, non cambiano).

## R2, quarto passo: overbright, clampmap, cambio di mondo (2026-12-11)

| C | Pascal | Cosa fa |
|---|---|---|
| `R_SetColorMappings` (`tr.overbrightBits`, `identityLight`) | `TQ3RenderSettings.OverBrightBits`, `TQ3Backend` | luce di identita' 1 / (1 shl bit): colori degli stage, delle nebbie e del cielo |
| `r_mapOverBrightBits - tr.overbrightBits` (`R_ColorShiftLightingBytes`) | `TQ3RenderSettings.ColorShiftOf`, parametro `AColorShift` di `CreateSystem` | lightmap e colori dei vertici |
| `!glConfig.isFullscreen` -> 0 | `Quake3Server -glwindow`: `Q3_WINDOWED_OVERBRIGHT_BITS` | in finestra identita' 1 e shift 2; senza finestra il default 1 dei golden |
| `clampmap` (`GL_CLAMP`) | `TQ3TextureBundle.IsClampMap`, `TQ3Backend.StageParams` | vince l'ultimo tra `map` e `clampmap`; per uno stesso nome vince la prima texture disegnata (anche il C riusa la prima, con un avviso) |
| `R_DeleteTextures` (a ogni cambio di mappa) | `IQ3TextureStore.DeleteAll`, `IQ3GlApi.DeleteTexture` | tutte le texture, al cambio da un mondo caricato; si ricreano al primo disegno. Il C lega anche 0 sulle due unita': qui no (il deposito non cambia unita') |

## L'illuminazione dei modelli (`tr_light.c`, 2026-12-12)

Senza questa i modelli (arma in mano, giocatori) erano **neri**: la shader di sola immagine di un md3 ha `rgbGen lightingDiffuse` e la luce dell'entita' restava a zero.

| C | Pascal | Cosa fa |
|---|---|---|
| `R_SetupEntityLightingGrid` | `TQ3EntityLighting` (`Scene.EntityLighting`) | le otto celle del light grid attorno al punto, i muri saltati, `r_ambientScale` 0,6 e `r_directedScale` 1, direzione dai due angoli |
| `R_SetupEntityLighting` | `TQ3EntityLighting.Compute` | `RF_LIGHTING_ORIGIN`; senza mondo luce fissa 150 e il sole; minimo 32; dlight; ambiente limitato alla luce di identita'; direzione nello spazio del modello |

Differenze dal C: la chiama il **backend** al cambio di entita' (non `R_AddMD3Surfaces` nel fronte), solo per `RT_MODEL`; il campione oltre l'ultima cella (il C legge fuori dal lump) vale come un muro; la direzione del sole di una shader `q3map_sun` non si usa (resta quella di default di `R_LoadEntities`: conta solo per le scene con `RDF_NOWORLDMODEL` e le mappe senza grid). Prova: valori calcolati a mano dalle formule (`TTestQ3EntityLighting`), **nessun oracolo** col C compilato.

## RE_Shutdown e R_Init sullo stesso renderer (`vid_restart`, 2026-12-18)

`IQ3RenderRestart` (`Intf`) dell'adattatore: `Shutdown` lascia cadere il frame aperto e cancella ogni texture (`R_DeleteTextures`: `TQ3Renderer.Shutdown` -> `TQ3Backend.DeleteTextures` -> `IQ3TextureStore.DeleteAll`); `Startup` dimentica il mondo e cio' che i moduli avevano registrato (le tre mappe degli handle) e, con il creatore di tabelle dato da `TQ3RenderFactory.CreateRestartingHostRenderer`, chiede di nuovo le cvar (`TFunc<TQ3RenderStartup>` del chiamante: `r_gamma`, `r_intensity`, `r_picmip`, `r_overBrightBits` e la scheda), passa da `R_SetColorMappings` (`TQ3ColorMappings`, `Texture.ColorMappings`) e rifa' sistema (immagini, shader con gli script riletti, modelli, skin, caricatore del mondo con lo shift di colore dell'overbright), tabella degli shader (`RegisterExternalShaders`) e deposito delle texture (gamma, intensity, picmip). **Gli oggetti restano**: l'adattatore che cgame, ui, console e filmati tengono, il `TQ3Renderer` e il suo backend (`TQ3Renderer.Restart`: un front end nuovo, il backend prende le tabelle e tiene lo stato del contesto; il record delle tabelle e il tipo del creatore sono in `Host.Tables`). Senza creatore (`CreateHostRenderer`, `CreateRenderingHostRenderer`) le tabelle restano e si dimenticano solo mondo e handle.

| C | Delphi | Note |
|---|---|---|
| `R_SetColorMappings` (`tr_image.c`) | `TQ3ColorMappings.Compute`, `GammaTable`, `IntensityTable` | **oracolo**: la funzione vera tagliata da `tr_image.c` e compilata con bcc32c (`Tools\Verifica\254\build-colormap.sh`, `colormapgen.c`) -> `Tests\Data\Q3Render\colormap.golden.txt`: 40 casi dell'overbright (bit, rampa, schermo intero, colori) e 135 tabelle (3 shift, 9 gamma, 5 intensity) uguali al byte a Win32 e Win64 |
| `R_LightScaleTexture` | `TQ3TextureProcessor.LightScale` | ora con le tabelle di `TQ3ColorMappings` |
| `R_Init` (tabelle), `RE_BeginRegistration` | `TQ3HostRendererAdapter.Startup` | le tabelle di funzione (`sinTable` & c.) non dipendono dalle cvar e non si rifanno |
| `RE_Shutdown(qfalse)` | `TQ3HostRendererAdapter.Shutdown` | |

**Difetto corretto (con test)**: `s_intensitytable` del C tronca `i * r_intensity->value` direttamente dal registro dell'x87 (MSVC e bcc32c): `10 * 1.3f` vale 12.9999995 e da' 12; il vecchio `LightScale` arrotondava prima a `Single` e dava 13. Ora il prodotto passa da un `Double` (esatto).

**Differenze dal C**: (1) finestra e contesto non si rifanno (`r_mode`, `r_fullscreen` non cambiano; `GLimp_Shutdown`/`InitOpenGL` non ci sono); (2) i numeri delle texture continuano a crescere dopo il riavvio (il C riparte da 1024): lo stato di `TQ3GlState` e del contesto resta lo stesso e un numero non va mai ridato; (3) la rampa gamma non si tocca mai: con una scheda che l'avrebbe (`DeviceSupportsGamma`) il gamma non va nei texel e si perde (nel programma non succede: in finestra il gamma va nei texel, senza schermo non ci sono texture); (4) il C rifa' il renderer anche a ogni gamestate (`CL_DownloadsComplete` -> `CL_FlushMemory` -> `CL_ShutdownAll`/`CL_StartHunkUsers`: `re.Shutdown` e `R_Init` a ogni mappa), quindi un `r_picmip` latch vale gia' alla mappa successiva; qui solo con `vid_restart` (rifarlo a ogni gamestate tocca l'ordine con l'avvio di cgame e i golden); (5) `RE_BeginFrame` richiama `R_SetColorMappings` quando `r_gamma` cambia: il limite si riscrive subito e, senza rampa, le texture create dopo prendono il gamma nuovo anche senza `vid_restart`; qui `r_gamma` si legge solo a `R_Init`.

## I modelli MD4 (issue #251)

`R_LoadMD4`, il ramo MD4 di `RE_RegisterModel`, `R_AddAnimSurfaces` e `RB_SurfaceAnim`. Lettore e skinning sono in `Framework\Formati\Models` (`DelphiDoom.Models.Md4.*`); `Model.Registry` riconosce il file dall'identificativo `IDP4` (il modello del handle e' quello del nome stesso: i livelli `_1`, `_2` sono sempre `.md3`), `GetMd4` lo da'; il fronte mette le superfici del **primo** livello di dettaglio nella lista (`skMd4`), il backend le deforma con `TQ3SurfaceTessellator.SkinnedMesh`. Gli MDR di ioquake3 sono nella sezione seguente.

**Parita'**: `md4.golden.txt` dal C vero (`sh Tools/Verifica/254/build-md4.sh <cartella> > Tests/Data/Q3Render/md4.golden.txt`: `tr_model.c` e `tr_animation.c` non modificati, gcc 32 bit SSE), al bit per posizioni, normali, coordinate e indici, a Win32 e Win64. I modelli li fa `Make-Q3Md4.ps1` (nessun dato di un gioco).

**Come il C**: nessun culling, nebbia, skin, `customShader` o ombra; anche un'entita' `RF_THIRD_PERSON` si disegna nella vista principale; le normali non si normalizzano; `R_ModelBounds` e `R_LerpTag` non danno nulla (`md3[0]` e' NULL).

**Differenze volute**: (1) gli indici si spostano del numero dei vertici del tess, non di `tess.numIndexes` come nel C, che dalla seconda superficie di un batch legge vertici sbagliati o inesistenti (ioquake3 ha la stessa correzione); (2) un fotogramma che il modello non ha diventa 0, come per un md3 (il C legge oltre il file); (3) il lettore controlla conteggi, offset, numeri di osso e di vertice e rifiuta il file; (4) il C non calcola l'illuminazione di un'entita' MD4 (`R_SetupEntityLighting` e' chiamata solo per gli md3: restano i campi del fotogramma prima), qui il backend la calcola come per ogni modello.

**Non provato**: nessun file MD4 di un gioco vero (OpenArena non ne ha) e nessun contesto GL vero.

## I modelli MDR di ioquake3 (issue #288)

Port di `R_RegisterMDR`, del ramo `mdr` della tabella dei caricatori di `RE_RegisterModel`, di `R_LoadMDR`, `R_GetAnimTag`, del ramo `MOD_MDR` di `R_LerpTag`, `R_ModelBounds` e `R_ComputeLOD`, di `R_MDRCullModel`, `R_MDRComputeFogNum`, `R_MDRAddAnimSurfaces`, `RB_MDRSurfaceAnim` e `MC_UnCompress` di `renderergl1` di ioquake3 (GPL v2 o successive). Lettore, ossa compresse, skinning e tag sono in `Framework\Formati\Models` (`DelphiDoom.Models.Mdr.*`, `TMdrFactory`).

| C (ioquake3) | Pascal |
|---|---|
| `R_RegisterMDR`, ramo `mdr` di `RE_RegisterModel` | `TQ3ModelRegistry.Register`/`LoadMdr` (parametri facoltativi `AMdrReader`, `AMdrTags` del costruttore, dati da `TQ3RenderFactory`), `GetMdr` |
| `R_ModelBounds`, `R_LerpTag` (`MOD_MDR`) | `TQ3ModelRegistry.ModelBounds`, `.LerpTag` -> `IMdrTagLerper` |
| `R_MDRAddAnimSurfaces`, `R_MDRCullModel`, `R_MDRComputeFogNum`, `R_ComputeLOD` | `TQ3FrontEnd.AddMdrSurfaces` (`skMdr`, `Lod` nel riferimento); `CullModel`, `ModelFogNumber`, `ComputeLod` sono ora comuni a md3 e mdr (record `TFrameVolume`: stesse operazioni di prima) |
| `RB_MDRSurfaceAnim` | `TQ3SurfaceTessellator.MdrMesh` -> `IMdrSkinner`; `TQ3Backend.SurfaceMdr`, `Stats.MdrDrawn`/`SkippedMdr` |
| `R_FindShader` delle superfici in `R_LoadMDR` | `RegisterMdrShaders` del registro, `TQ3HostRendererAdapter.RegisterModel` |

**Nomi**: un nome che finisce in `.mdr` passa da `R_RegisterMDR` (il file deve cominciare con `RDM5`); se fallisce si prova il nome senza estensione con `.md3`, come ioquake3 (IQM non e' portato). Ogni altro nome segue il percorso di 1.32 e, solo se non trova nulla, prova lo stesso nome con `.mdr`. ioquake3 per un nome senza estensione proverebbe `nome.mdr` prima di `nome.md3` e mai il nome nudo: il percorso di 1.32 resta quello di prima (golden md4 e degli md3 invariati).

**Parita'**: non esiste nessun file `.mdr` vero (ne' in `Reference\` ne' in OpenArena): i modelli sono sintetici. `Tools\Verifica\288\mdrgen.c` costruisce i modelli dalle righe di `Tests\Data\Q3Render\mdr.cases.txt` (generatore congruenziale, ogni float un intero piccolo diviso per una potenza di due) e li passa alle funzioni vere di ioquake3, ritagliate per intervalli di righe da `tr_model.c` e `tr_animation.c` e compilate con `q_shared.c` e `q_math.c` (gcc di w64devkit, 32 bit SSE):

```
sh Tools/Verifica/288/build-mdr.sh <cartella di lavoro> > Tests/Data/Q3Render/mdr.golden.txt
$env:DELPHIDOOM_Q3RENDER_MDR_OUT='<file>'; <exe di Tests.Q3Render>   # le righe della libreria
```

Il golden (116 righe) ha le dimensioni delle struct (`sizeof`) e la costante `MC_SCALE_VECT`, la misura e l'FNV-1a di ogni modello (il test li costruisce in memoria con `TMdrSampleBuilder` e prova che i byte sono gli stessi), il caricamento (17 file: fotogrammi compressi e no, 0-3 livelli, nomi di 64, 16 e 32 caratteri senza NUL, e le 12 varianti che il C rifiuta o accetta per un byte: versione, `ofsEnd` oltre il file e piu' corto, nessun fotogramma, ossa negative, troppi fotogrammi, vertici, triangoli, pesi e tag negativi, livelli negativi), 11 deformazioni (interpolazione, ossa compresse, piu' pesi, tess gia' pieno), 9 `R_LerpTag` (fotogramma oltre l'ultimo, tag doppio, tag mancante, nome di 31 caratteri) e 4 `MC_UnCompress`: **zero differenze a Win32 e Win64**, al bit.

**Differenze volute** (il C legge o scrive fuori dai buffer): un blocco fuori dal file, un `ofsEnd` negativo, un osso di un peso o di un tag e un vertice di un triangolo che non esistono rifiutano il file (`EMdrException` con `Reason`); un fotogramma negativo in `R_GetAnimTag` non da' il tag; l'interpolazione delle ossa non ha il limite di 128 della pila del C; le shader di un mdr si registrano dopo aver letto tutto il file (il C le registra mentre legge, anche per un file che poi rifiuta).

**Non provato**: nessun MDR vero, nessun contesto GL; l'illuminazione dell'entita' e' quella del backend per ogni modello (`R_SetupEntityLighting`).

## Cosa non c'e' (R2)

Cinematiche (`videoMap`), ombre con lo stencil, specchi e portali, `R_LightForPoint` (i dati del light grid ci sono: `IQ3RenderWorld.GetLightGrid`), `RE_MarkFragments`, `RE_RegisterFont`; input, suono e menu (sono dei moduli `Framework\Sistema\GameHost` e del composition root `Quake3`). Il piano e' in `docs\Q3RENDER_CENSIMENTO.md`.

## Licenza

GPL v2 o successiva (intestazione "Based on the Quake III Arena GPL Source Code (id Software)" nelle unit portate). **Dipendenze da codice di Doom 3 (GPL v3 o successiva con i termini aggiuntivi, `docs\LICENZE.md`)**: il lettore md3 (`Framework\Formati\Models`, `Models.Static.Md3.*`, #105, da `Model_md3.cpp`), il gestore delle dichiarazioni (`IdTech4\Decl`, `TDeclManager` da `DeclManager.cpp`, da cui passa la tabella delle shader) e `Framework\Matematica\IdLib`: un eseguibile che include `Q3Render` e' quindi GPL v3 o successiva, non v2. La libreria stessa e' v2 o successiva. Per un eseguibile solo v2 andrebbero riscritti il lettore md3 e il gestore delle shader dal C di Quake III; non e' stato fatto (decisione sulle licenze del 2026-11-17: v3 o successiva accettata).

## RE_MarkFragments: i segni sul mondo (2026-12-20)

Supera la voce `RE_MarkFragments` di "Cosa non c'e' (R2)". `cgame` chiede al renderer i frammenti di mondo su cui cade un segno: l'ombra a macchia di ogni giocatore a terra (`CG_PlayerShadow` con `cg_shadows 1`, a ogni fotogramma), i fori dei colpi, le bruciature, il sangue (`CG_ImpactMark`, `cg_marks 1`). Prima il registratore rispondeva 0 frammenti: nessun segno, nessun poligono di segno nella scena.

| C (`renderer\tr_marks.c`) | Pascal | Prova |
|---|---|---|
| `R_ChopPolyBehindPlane`, `R_BoxSurfaces_r`, `R_AddMarkFragments`, `R_MarkFragments` | `TQ3MarkFragments` (`Mark.Fragments`); tipi `TQ3MarkFragment`, `TQ3MarkSurfaceFlags`, `TQ3MarkResult` (`Mark.Types`) | **C vero** (sotto) |
| `surf->shader->surfaceFlags`, `contentFlags` delle superfici del mondo (`ShaderForShaderNum`) | `TQ3MarkFragments.SurfaceFlagsOf` (sulla tabella degli shader, con le stesse chiavi del fronte: nessuna voce nuova) | test sul comportamento |
| `re.MarkFragments` di `cl_cgame.c` (`CG_CM_MARKFRAGMENTS`) | `TQ3HostRendererAdapter.MarkFragments`: legge punti e proiezione dalla memoria del modulo, scrive punti (12 byte l'uno) e `markFragment_t` (8 byte), passa comunque la chiamata al registratore (i suoi contatori non cambiano) | test con una memoria finta (`Tests.Q3Render.AdapterMarks`) e sul programma (`Tests.Quake3.MarkReach`, sotto) |

**Parita' sul C vero** (`Tools\Verifica\254\marksgen.c` + `build-marks.sh`): `tr_marks.c` e `tr_curve.c` compilati come sono, il mondo caricato dai veri `R_LoadShaders`, `R_LoadPlanes`, `R_LoadSurfaces` (con `ParseMesh`, `R_StitchAllPatches`, `R_FixSharedVertexLodError`, `R_MovePatchSurfacesToHunk`), `R_LoadMarksurfaces`, `R_LoadNodesAndLeafs` di `tr_bsp.c`. Gli shader sono inventati allo stesso modo nel C e nel test (indice k del primo shader con quel nome: `SURF_NOIMPACT` se k mod 5 = 1, `SURF_NOMARKS` se k mod 5 = 4, `CONTENTS_FOG` se k mod 7 = 4; lo shader di default senza flag). I casi (`Tests\Data\Q3Render\marks.<mappa>.cases.txt`, scritti dal C in modo `gen`) sono i poligoni di `CG_ImpactMark` sulle facce (una su tre) e sulle griglie (da tutti e due i lati) con raggi 4, 24, 64, 96, piu' i bordi: raggio 2048 (le 64 superfici), 512 con `maxPoints` 7, con `maxFragments` 1 e 0, un poligono di 70 punti, una proiezione nulla. Le risposte (`marks.<mappa>.golden.txt`: per caso frammenti, punti e FNV-1a dei punti; per frammento primo punto, numero e FNV-1a) sono **uguali riga per riga a Win32 e a Win64**: `oa_dm1` 301 casi, 1061 frammenti (solo facce); `oa_ctf2` di `pak1-maps.pk3` 521 casi, 10 186 frammenti (42 griglie). **Controprove**: con `R_MarkFragments` senza griglie fallisce `oa_ctf2` (riga 1); con l'epsilon del taglio a 0,25 invece di 0,5 falliscono tutte e due le mappe.

**Il compilatore dell'oracolo**: bcc32c (gcc non c'e'). Il codice x87 normale tiene i risultati intermedi a 64 bit e da' 607 e 1212 righe diverse; con la precisione dell'FPU a 24 bit (`_control87(PC_24, MCW_PC)` in `marksgen.c`) ogni operazione e' arrotondata a un float, come in SSE e come il port Pascal (ogni risultato parziale in un `Single`): l'uscita e' identica byte per byte a quella di bcc32c con `-march=pentium3` (float in SSE) sui casi della prima versione. SSE non si usa per il golden perche' il codice di bcc32c presume uno stack allineato a 16 byte che il suo runtime non da' (un `movaps` ferma il programma a seconda della disposizione del codice).

**Differenze dichiarate**: (1) nessun punto (o un numero negativo) non da' frammenti (il C legge `points[0]` per i piani vicino e lontano); (2) un indice di superficie, di faccia o di triangolo fuori dai lump si salta (il C legge oltre); (3) le superfici rifiutate dai caricatori sono come quelle che non sono facce ne' griglie (fuori); (4) il "gia' nella lista" del C sta in `msurface_t.viewCount` con `tr.viewCount++`, condiviso col fronte: qui un contatore proprio, che da' le stesse liste (un numero nuovo non e' mai quello che una superficie ha gia'); (5) senza il renderer di R1 (`CreateHostRenderer`) la risposta resta quella del registratore (0: i flag degli shader vengono dalla tabella di R1). **Non e' una differenza**: uno shader difettoso del mondo ha flag 0 qui (voce 0 della tabella) e nel C (`ShaderForShaderNum` da' `tr.defaultShader`, senza flag, per ogni shader con `defaultShader`), anche se il C ha letto i `surfaceparm` prima dello stage che manca. **Difetti del C conservati**: i limiti si calcolano con tutti i punti prima di tagliare il poligono a 64; `R_ChopPolyBehindPlane` non da' punti per un poligono di 62 o piu'; la lista si ferma a 64 superfici; `maxFragments` si guarda solo dopo aver scritto un frammento, quindi 0 (o meno) non ferma la scrittura (con un `cgame` vero e' sempre 128); un frammento che non sta in `maxPoints` si lascia fuori e si provano i seguenti; le griglie si tagliano in triangoli senza il LOD. L'FPU non e' mascherata nella libreria (lo e' nel client di `Quake3Server`; il caricamento di `oa_ctf2` senza maschera da' un'operazione non valida, gia' noto, R1b).

**Misura sul programma** (`Tests.Quake3.MarkReach`, server del processo, `oa_dm1`, due bot, `-cgame`, 300 frame, orologio manuale): `cgame` chiede **501** `MarkFragments`; prima rispondevano tutte 0 e `AddPolyToScene` era **0**; ora tutte e 501 hanno risposta, **1738 frammenti**, **3973 `AddPolyToScene`**; Win32 = Win64. Con due programmi in memoria (`Tests.Quake3.NetMarks`, server con due bot e client `-cgame -glwindow` finto): 1531 chiamate, 5912 frammenti, 22 540 `AddPolyToScene`. **Non visto**: il disegno dei segni in una finestra (M1, voce "Segni e ombre sul mondo").

## Specchi e portali (2026-12-19)

Supera "Viste in specchio o portale: non fatte" (R1, differenza 2; R1b, differenza 7) e la voce di "Cosa non c'e' (R2)". Una superficie la cui shader ha `sort == SS_PORTAL` (la parola `portal` dello script: `textures/common/portal`, `textures/common/mirror`, `textures/proto2/mirrorfloor`, `textures/acc_dm3/fx_portal` di OpenArena) e che il fronte trova nella lista ordinata fa **una vista in piu'**, resa prima di quella che la vede: lo specchio quando l'entita' `RT_PORTALSURFACE` che `cgame` mette vicino (entro 64 unita' dal piano, `CG_Portal` da un `misc_portal_surface`) ha le due origini uguali, la camera di un `misc_portal_camera` altrimenti.

| C | Pascal | Prova |
|---|---|---|
| `R_PlaneForSurface`, `R_GetPortalOrientations` (rotazione continua, oscillazione con `sin(time * 0.003)`, `skinNum`), `IsMirror`, `SurfIsOffscreen` (con `RB_BeginSurface`, `RB_SurfaceFace`, `RB_SurfaceTriangles`, `R_TransformModelToClip`), `R_MirrorPoint`, `R_MirrorVector`, `R_MirrorViewBySurface` | `TQ3PortalView` (`View.Portal`) | **C vero** (sotto); 9 test con finti (`Tests.Q3Render.Portal`) |
| `R_SortDrawSurfs` (il ciclo delle superfici `<= SS_PORTAL`, `r_portalOnly`), `R_RenderView` ricorsivo (un livello: `viewParms.isPortal`), `R_AddDrawSurfCmd` della vista nel portale prima di quella principale | `TQ3FrontEnd.SortDrawSurfs`, `.RenderView`, `SceneViews`, `Stats.PortalViews`, `Portal.Stats` | **C vero** |
| `RB_BeginDrawingView` (`glLoadMatrixf(s_flipMatrix)`, `glClipPlane(GL_CLIP_PLANE0, plane2)`, `glEnable`), `DrawMultitextured` (`glPolygonMode` per il difetto dei driver GeForce) | `TQ3Backend.BeginDrawingView`, `.DrawMultitextured`; `TQ3PortalView.ClipPlane`; `glClipPlane` nel `DispatchSink` e in `IQ3GlApi` | il piano (`clip` del golden) **col C vero**; le chiamate GL: senza oracolo |
| `r_noportals`, `r_portalOnly`, `r_fastsky 1` | `TQ3RenderSettings.NoPortals`, `.PortalOnly`, `.FastSky` | **C vero** |

**Parita' sul C vero** (`Tools\Verifica\254\portalgen.c` + `build-portal.sh`): `tr_main.c`, `tr_world.c`, `tr_bsp.c` (i caricatori veri) e `q_math.c` inclusi come sono in un'unica unita' di traduzione, `RB_BeginSurface` (`tr_shade.c`), `RB_SurfaceFace` e `RB_SurfaceTriangles` (`tr_surface.c`) tagliati dai loro file con awk. **bcc32c sull'x87 a 24 bit** come per i segni, con due cose in piu': `sin`, `cos` e `tan` della libreria girano a 53 bit (`pg_sin` & c.: sono funzioni su `double`) e `M_PI` e' la costante float di `q_shared.h` (il `math.h` di bcc32c ne definisce prima una `double`); senza i 53 bit 21 righe di `front.golden.txt` cambiano, col `M_PI` double 6. **Controllo dell'oracolo**: la stessa unita' di traduzione con `frontgen.c` rifa' `front.golden.txt` (fatto con gcc a SSE, che non c'e' piu') **byte per byte**. Gli shader sono inventati nel C e nel test (`TPortalFakeShaders`): k mod 3 per il culling e posizione `P + (3k mod 8) + 1` per le altre, le shader portale del file `portal.<mappa>.spec.txt` con culling 0, `SS_PORTAL`, il loro `portalRange` e posizione 1, 2, ... Per ogni `R_AddDrawSurfCmd` il golden ha `isPortal`, `isMirror`, origine e assi della vista, `pvsOrigin`, `portalPlane`, il piano di `glClipPlane`, frustum, proiezione, `zFar`, limiti del visibile e la lista ordinata (chiave e superficie). **Uguale a Win32 e a Win64**:

- `oa_dm1` (lo specchio di `textures/common/portal`, `portalRange` 0: passa solo come specchio): 14 casi scritti dal C in modo `gen` (davanti alla faccia a quattro distanze, di lato, girati, da dietro, con le tre cvar, due tempi), **23 viste, 10 nello specchio**, 3472 drawSurf.
- `oa_dm3` (due portali `fx_portal` con `alphaGen portal 1024` e camera che oscilla: `powerups` 1, `skinNum` 180 e 90): 28 casi, **40 viste, 14 nel portale** (gli altri lontani oltre il raggio o fuori), 11 555 drawSurf.
- `oa_dm2` (sei specchi `mirrorfloor`): **100 scene del client di due programmi in memoria con l'entita' di uno specchio** (una su 30 di quelle che l'hanno, `Tests.Quake3.NetPortal`, sotto), con le entita' come le ha fatte il `cgame` di OpenArena (una o due per scena): il client ha reso una vista nello specchio in 17 e il C **nelle stesse 17**, 117 viste, 18 675 drawSurf. Le scene vengono da 4 punti di vista soltanto (il client non si muove: cambia posto solo quando muore); le altre 83 sono specchi fuori schermo.
- **Controprova**: con 3 unita' invece di 64 per l'entita' vicina al piano falliscono tutti e tre.

`oa_ctf2` non ha portali (nessun `misc_portal_surface`, nessuna shader `portal`): al suo posto `oa_dm3` e `oa_dm2`. `oa_dm1`, `oa_dm2` e `oa_dm3` vengono da `pak1-maps.pk3` e nessun pak successivo li sostituisce.

**Due programmi in memoria** (`Tests.Quake3.NetPortal`, server `-noclient -listen` con due bot e client `-cgame -glwindow` con schermo, contesto e audio finti su `oa_dm2`): il `cgame` di OpenArena aggiunge le entita' `RT_PORTALSURFACE` (asse 0 = `ByteToDir(0)`, come lo fa `portalgen.c`), il fronte del client trova le superfici dello specchio e rende la vista nello specchio quando e' sullo schermo: in 3000 giri, 3502 entita' di specchi in 3000 scene, 3005 superfici specchio nelle liste, **503 viste nello specchio** (149 258 drawSurf), 2497 superfici fuori schermo; il backend ha chiamato `glClipPlane` una volta per ognuna delle 503 viste (contato sul GL finto). Una scena su 30 con l'entita' di uno specchio, con la vista o senza, e' un caso: i 100 casi sono gli stessi a ogni esecuzione (orologio manuale) e **a Win32 e a Win64**, e sono quelli di `portal.oa_dm2.live.cases.txt`: il test li confronta riga per riga e controlla che le viste siano 17 come quelle del C, `TTestQ3PortalParity` li rifa' contro il C. Il numero di superfici delle viste del programma (shader veri, md3, poligoni dei segni) non e' confrontato col C: l'oracolo ha solo il mondo e le shader inventate. **Su `oa_dm1` il client non vede lo specchio**: dal punto in cui nasce (280, 1416, -94) e girato verso lo specchio il C non da' nessuna vista (lo specchio e' in un angolo visibile solo davanti), come da nessun altro punto di nascita della mappa (provato con `portalgen point`); per arrivarci bisognerebbe guidare il client fra i muri.

**Differenze dal C**: (1) `SurfIsOffscreen` conosce i punti delle **facce e delle triangle soup** del mondo; una superficie portale di altro tipo (griglia, poligono, md3, sprite) non ha punti e si scarta come una `tess` vuota (contata in `Portal.Stats.NotTessellated`; nell'oracolo le altre voci di `rb_surfaceTable` non fanno nulla, quindi e' provato lo stesso comportamento). Nessuna mappa di OpenArena guardata ha un portale che non sia una faccia. (2) `PlaneFromPoints` di un triangolo degenere lascia nel C la distanza non inizializzata: qui 0. **Difetti del C conservati**: `SurfIsOffscreen` usa la matrice del mondo anche per una superficie di un'entita' (un portale su un brush model mobile), `pointOr` calcolato e mai letto, la distanza dal vertice piu' vicino invece che dalla superficie, un solo specchio per vista, niente ricorsione (un portale visto in uno specchio non si rende), `IsMirror` prende la prima entita' entro 64 unita' come `R_GetPortalOrientations`. `needsNormal` e' vero per ogni shader di 1.32 (`R_FindShader` lo mette sempre): le normali di `tess` che `SurfIsOffscreen` legge sono quelle della superficie.

**Non provato**: come si vede lo specchio in una finestra vera (il piano di taglio, il culling invertito, `glPolygonMode`): M1. Il flusso delle chiamate GL della vista nel portale non ha un oracolo (come il resto del backend).

## Ombre con lo stencil (`cg_shadows 2`, 2026-12-20)

Supera la voce "ombre con lo stencil" di "Cosa non c'e' (R2)". Con `r_shadows` 2 (la cvar e' `cg_shadows`, la stessa di `cgame`) il fronte aggiunge per ogni superficie md3 opaca di un'entita' (non in prima persona, senza nebbia, senza `RF_NOSHADOW`/`RF_DEPTHHACK`) una superficie con la shader segnaposto `<stencil shadow>` (gia' cosi' dalla R1); il backend proietta il volume del batch nello stencil e alla fine di ogni vista scurisce cio' che lo stencil ha diverso da zero.

| C (`renderer\tr_shadows.c`, `tr_shade.c`, `tr_backend.c`) | Pascal | Prova |
|---|---|---|
| `R_AddEdgeDef`, `R_RenderShadowEdges`, `RB_ShadowTessEnd`, `RB_ShadowFinish` | `TQ3StencilShadows` (`Backend.Shadows`): le tabelle statiche del C sono campi (`edgeDefs`, `numEdgeDefs`, `facing`), `GL_Bind(tr.whiteImage)` e `GL_State` sono due procedure del costruttore (nel backend: la cache delle texture e `TQ3GlState`) | **C vero** (sotto) e 8 test con un sink finto (`Tests.Q3Render.Shadows`) |
| `RB_EndSurface`: `if (tess.shader == tr.shadowShader) { RB_ShadowTessEnd(); return; }` | `TQ3Backend.EndSurface` (shader 1), con la direzione della luce dell'entita' (`TQ3EntityLighting`) e `isMirror` della vista | `Tests.Q3Render.BackendShadows` (5) e `Tests.Quake3.NetShadow` |
| `RB_BeginDrawingView`: `GL_STENCIL_BUFFER_BIT` nel `glClear` con `r_shadows` 2 | `TQ3Backend.BeginDrawingView` | idem (`glClear(1280)`) |
| `RB_RenderDrawSurfList`: `RB_ShadowFinish()` dopo `glLoadMatrixf(world)` e `glDepthRange(0, 1)` | `TQ3Backend.RenderDrawSurfList` (una volta per vista, portali compresi) | idem |
| `glConfig.stencilBits` | `TQ3RenderSettings.StencilBits` (default 8: quello che il pixel format chiede, `r_stencilbits`) | test sul comportamento |
| `r_shadows = ri.Cvar_Get("cg_shadows", "1", 0)`, letta dove serve | `TQ3RenderStartup.ShadowsOf` (data da `TQ3RendererCvars.Read` di `IdTech4\Quake3`), `TQ3RenderTables.ShadowsOf`, `TQ3Renderer.ShadowsOf`: il fronte la legge a ogni `RenderScene` (`R_AddMD3Surfaces`), il backend a ogni `EndFrame` (`RB_ExecuteRenderCommands`) | `DovrebbeLeggereCgShadowsAOgniFotogramma`, `Tests.Quake3.NetShadow` |
| `RB_ProjectionShadowDeform` (`cg_shadows 3`) | gia' `TQ3ShadowDeform` di `IdTech4\Decl`; **corretto** il collegamento: `PrepareTessEntity` non passava `e.shadowPlane` dell'entita' (ogni pavimento era 0) | `ConCgShadows3DovrebbeSchiacciareIlModelloSulPianoDellOmbra` (fallisce senza la correzione: provato) |
| `qglColorMask`, `qglStencilFunc`, `qglStencilOp`, `qglColor4f` | nuove in `IQ3GlApi`, `TQ3OpenGlApi`, `DispatchSink` (firme `iiii`, `eii`, `eee`, `ffff`) e nel finto dei test; costanti `GL_STENCIL_TEST`, `GL_ALWAYS`, `GL_NOTEQUAL`, `GL_KEEP`, `GL_INCR`, `GL_DECR` in `Backend.Gl` | `Tests.Quake3.NetShadow` (le chiamate arrivano al GL finto) |

**Parita' sul C vero** (`Tools\Verifica\254\shadowgen.c` + `build-shadow.sh`): `tr_shadows.c` compilato com'e' (bcc32c, x87 a 24 bit come i segni), i `qgl*` stampano ogni chiamata nel formato di `TQ3GlRecordingSink` e `GL_Bind`/`GL_State` due righe segnaposto che il test da' con le stesse due procedure; ogni serie di strisce (`glBegin($0005)` ... `glEnd()`) e' riassunta in `strips <numero> h:<FNV-1a 64 delle righe>` (`SHADOWGEN_FULL=1` le stampa tutte). I casi (`Tests\Data\Q3Render\shadow.<nome>.cases.txt`: tess, direzione della luce, specchio, bit dello stencil; e `finish` con `r_shadows`) li scrive il test Delphi e girano nello stesso ordine in un solo processo (le tabelle restano da un caso all'altro, come le statiche del C). **Uguali riga per riga a Win32 e a Win64**:

- `synthetic` (17 batch e 6 `finish`): cubo, cubo nello specchio, lontano, luce dal basso, tetraedro (anche con 4 bit), ventaglio aperto, ventaglio di 40 triangoli (8 spigoli oltre `MAX_EDGE_DEFS`, anche nello specchio), triangoli degeneri (vertice doppio, punti allineati, luce di taglio), striscia di 499 vertici, il tetraedro dopo la striscia (le tabelle oltre i vertici non si azzerano), 500 vertici (saltato), 3 e 0 bit di stencil (saltati), batch vuoto, `RB_ShadowFinish` con `r_shadows` 0..3 e 3, 4, 8 bit.
- `sarge` (9 batch): le superfici di `lower`, `upper` e `head.md3` di sarge (`pak0.pk3`) tassellate da `RB_SurfaceMesh` (`TQ3SurfaceTessellator.Mesh`, parita' gia' provata nella R1b) a tre fotogrammi e `backlerp`, con cinque direzioni della luce, uno su quattro nello specchio.
- `oa_dm1` e `oa_ctf2` (24 batch ciascuna): facce consecutive delle due mappe di `pak1-maps.pk3` (al piu' 40 facce e 400 vertici), che hanno spigoli in comune tra facce diverse.
- `oa_dm1.live` (24 batch): un batch d'ombra su 97 di una partita a due programmi in memoria (`Tests.Quake3.NetShadow`, sotto), con la geometria e la luce che il client ha davvero messo in tess (uno da 659 vertici, saltato come nel C).

I casi che vengono dai dati di OpenArena si rifanno e si confrontano col file se OpenArena c'e' (`TTestQ3ShadowParity`, categoria `OpenArena`); il confronto con il C usa solo i file. **Controprove**: con `>= 0` al posto di `> 0` per le facce verso la luce falliscono `synthetic`, `oa_dm1` e `oa_ctf2`; con -511 al posto di -512 falliscono tutti e cinque.

**Due programmi in memoria** (`Tests.Quake3.NetShadow`, server `-noclient -listen` con due bot su `oa_dm1`, client `-cgame -glwindow +set cg_shadows 2` con schermo, contesto e audio finti): (1) **il `cgame` di OpenArena riporta `cg_shadows` a 1** a ogni fotogramma (anche dopo un `set cg_shadows 2` dalla console); dal comportamento visto, lo fa dopo la sua scena: in quel fotogramma il fronte ha letto 2 e ha aggiunto le superfici d'ombra, il backend legge 1, quindi i volumi vanno in uno stencil che nessuno pulisce ne' usa e nessuna vista e' scurita; lo stesso farebbe il C, che legge `r_shadows` negli stessi due punti. Con il `cgame` di `baseoa` di OpenArena 0.8.8 le ombre con lo stencil non si vedono mai. **Chi la rimette a 1** (i sorgenti di OpenArena non sono in `Reference`): per esclusione, il modulo; il programma non ha nessuna regola su `cg_shadows` (cercata: la nominano solo il renderer, che la legge, e `TQ3RendererCvars`, che la registra) e nello stesso fotogramma `cg_drawFPS` 1, messa nello stesso modo, resta (controllo nel test). Con `devmap` (`sv_cheats` 1) si potrebbe vedere se dipende dai trucchi: `Quake3Server` non ha `devmap`, non provato. (2) Per vederle il test da' 2 al renderer (`TQ3Renderer.ShadowsOf`, come la cvar di un `cgame` che la tiene, quello di 1.32): in 600 giri ogni volume arriva al GL finto con due `StencilOp` e due `ColorMask`, ogni vista 3D ha un `Clear 0500` e un `RB_ShadowFinish`, e i batch presi come casi sono uguali a ogni esecuzione e a Win32 e Win64 (`shadow.oa_dm1.live.cases.txt`); il `cgame` resta a `cg_shadows` 1 e continua a fare le ombre a macchia (`CG_PlayerShadow`), che con un `cgame` a 2 non ci sarebbero.

**Difetti del C conservati**: (1) `RB_EndSurface` esce dopo `RB_ShadowTessEnd` senza azzerare `tess.numIndexes`: se l'ultimo batch di una vista e' un'ombra, il prossimo `RB_EndSurface` senza `RB_BeginSurface` (un `StretchPic` 2D, la vista seguente, lo swap) lo ridisegna, con la vista e l'entita' di prima (test: `TessEnds` 2 per una sola entita'); prima la libreria azzerava gli indici. (2) `qglEnable(GL_CULL_FACE)`, `qglCullFace` e `qglDisable(GL_CULL_FACE)` di `RB_ShadowTessEnd`/`RB_ShadowFinish` passano sotto la cache di `GL_Cull` (`glState.faceCulling` non lo sa): il batch seguente con la stessa faccia non la rimette (test `DovrebbeScavalcareLaCacheDelCullingComeIlC`: un modello a due facce, la sua ombra e un poligono a due facce dopo: nessun `glDisable(GL_CULL_FACE)` prima del poligono, che quindi e' tagliato come nel C). (3) `Com_Memset` azzera solo i contatori dei primi `numVertexes` vertici; una tabella piena di un caso resta per il seguente. **Differenze**: (1) un indice di tess fuori da `SHADER_MAX_VERTEXES` si salta (il C scrive oltre le tabelle); (2) `glConfig.stencilBits` e' il valore chiesto (8), non quello che la scheda ha dato (il contesto non legge `DescribePixelFormat`); (3) la sequenza delle chiamate GL fuori da `tr_shadows.c` (lo stato di `GL_State`, i bind) non ha un oracolo, come il resto del backend; (4) la direzione della luce dei casi `live` e' quella di `TQ3EntityLighting` (`R_SetupEntityLighting`), che non ha un oracolo (sezione "L'illuminazione dei modelli"): la parita' copre `tr_shadows.c` dato tess e la luce, non la luce. Le facce dei mondi sono una prova di geometria: in gioco il mondo non proietta ombre con lo stencil (solo i md3).

**Difetto trovato** (corretto il 2026-12-23, sezione "FixRenderCommandList" qui sotto; il test del culling non registra piu' la shader prima della scena): `TQ3ShaderTable.AddEntry` rifa' i `sortedIndex` di tutte le shader quando una nuova entra in mezzo (`SortNewShader`), ma le drawSurf gia' nella lista tengono il vecchio indice nella chiave: il C le corregge con `FixRenderCommandList`, qui no. Con una shader registrata per la prima volta durante una scena (nei test: la shader di un md3 cercata dal fronte) una drawSurf precedente puo' puntare alla shader accanto (nel test del culling il poligono finiva nel batch dell'ombra). Nel programma le shader dei md3 entrano alla registrazione del modello, quindi non e' stato visto; da correggere a parte.

**Non provato**: come si vedono le ombre in una finestra vera (M1); con OpenArena non si vedrebbero comunque (sopra).

## FixRenderCommandList, R_RemapShader, R_LightForPoint, RE_RegisterFont (2026-12-23)

Le voci 5-7 di `docs\QUAKE3_CENSIMENTO.md` par. 23 e il difetto della sezione sopra. Test: `Tests.Q3Render.ShaderSort` (7), `.RemapShader` (8), `.LightForPoint` (7), `.FontRegistrar` (8).

| C | Pascal | Test |
|---|---|---|
| `SortNewShader` -> `FixRenderCommandList(i + 1)` (`tr_shader.c`) | `TQ3ShaderTable.AddEntry` avvisa con la posizione della shader nuova chi si e' iscritto a `IQ3ShaderSortNotice` (`Intf`; interfaccia a parte, i finti di `IQ3ShaderTable` dei test non la hanno); `TQ3Renderer` si iscrive alla tabella che riceve (costruttore e `Restart`, si toglie in `Destroy`) e sposta di uno ogni indice ordinato `>=` la posizione: nei comandi del fotogramma (`TQ3CommandList.ShiftSortedShaders`) **e nelle drawSurf del fronte** (`TQ3DrawList.ShiftSortedShaders`); la chiave nuova e' `TQ3DrawList.ShiftedSort` | `DovrebbeDisegnareUgualeSeLaShaderDelModelloEntraDuranteLaScena`, `...TraLaScenaELaFineDelFotogramma` (falliscono senza la correzione: provato), le chiavi, l'avviso, il distacco |
| `R_RemapShader` (`tr_shader.c`) | `TQ3ShaderRemapper` di `IdTech4\Decl` (gia' in parita' sul vero `tr_shader.c`, `Tools\Verifica\119`, `remap.golden.txt`) sopra `TQ3ShaderTableCatalog` (`Shader.Catalog`: `R_FindShaderByName` = la voce piu' recente con quel nome, `RE_RegisterShaderLightMap(name, 0)` = `FindShader(name, 0)`, la catena dell'hash = le voci con quel nome); posseduto da `TQ3Renderer` (rifatto a ogni `Restart`: `R_Init` dimentica le shader), dato al backend (`TQ3Backend.Remapper`); l'adattatore lo chiama da `RemapShader` | il poligono di una shader rimappata disegna le stesse chiamate della shader nuova; `timeOffset` (lo scorrimento a 1000 ms con 0.5 e' quello a 500 ms) |
| `RB_BeginSurface`: `shader->remappedShader`, `tess.shaderTime = floatTime - timeOffset`; lo stesso tempo al cambio di entita' (`RB_RenderDrawSurfList`) | `TQ3Backend.BeginSurface` prende la voce rimappata e il suo `timeOffset` (`FTessTimeOffset`), sottratto anche ai due cambi di entita'; l'ordine resta quello della shader della superficie (`sortedIndex` di prima) | come sopra; i golden del backend non cambiano (scostamento 0) |
| `R_LightForPoint` + `R_SetupEntityLightingGrid` (`tr_light.c`) | `TQ3EntityLighting.LightForPoint` (il `SampleGrid` gia' usato per le entita': nessun minimo di 32, nessuna luce dinamica, nessun limite, direzione nel mondo); `TQ3Backend.LightForPoint`, `TQ3Renderer.LightForPoint`; l'adattatore scrive i tre vettori nella memoria del modulo (`ModelBounds` fa lo stesso) | **parita' sul C vero**: 544 punti di `oa_dm1` (361 con luce) uguali al bit a Win32 e Win64; `oa_ctf2` risponde 0 come il C |
| `RE_RegisterFont` (`tr_font.c`, il ramo dei `.dat`) | `TQ3FontRegistrar` (`Font.Registrar`) sopra `TGuiFontRegistry` di `IdTech4\Gui` (lettura del file, sei font, 12 punti se la grandezza non e' positiva, copia di un font gia' letto: gia' in parita' sul C con `Tools\Verifica\125`); `TQ3FontAssets` (`Font.Assets`) gli da' i file del sistema (`IQ3RenderSystem.Files`, nuovo), `RE_RegisterShaderNoMip` dell'adattatore (gli handle dei glifi sono quelli che il modulo avrebbe) e il log; `FontBytes` scrive i 20548 byte di `fontInfo_t` (glifi, `glyphScale`, nome con `Q_strncpyz`) | file `.dat` fatto nel test: campi, handle, nome, i sei font, la copia, la memoria non toccata senza file; i tre font di `mp-pak0.pk3` |

**Oracolo di `R_LightForPoint`** (`Tools\Verifica\254\lightgen.c` + `build-light.sh`, bcc32c): `tr_light.c` compilato com'e', `tr_bsp.c` incluso (i veri `R_LoadEntities`, `R_LoadSubmodels`, `R_LoadLightGrid` con lo spostamento dei colori), `tr.sinTable` fatto come `R_Init` alla precisione normale dell'x87, poi `_control87(PC_24)` come per i segni. Si rifanno con le mappe di `pak1-maps.pk3`:

```
sh Tools/Verifica/254/build-light.sh <cartella di lavoro> <oa_dm1.bsp> gen > Tests/Data/Q3Render/light.oa_dm1.cases.txt
sh Tools/Verifica/254/build-light.sh <cartella di lavoro> <oa_dm1.bsp> run <i casi> > Tests/Data/Q3Render/light.oa_dm1.golden.txt
$env:DELPHIDOOM_Q3RENDER_LIGHT_OUT='<file>'; <exe dei test>   # le righe di Delphi
```

**Differenze volute dal C**: (1) **`FixRenderCommandList` rimette il numero dell'entita' senza lo spostamento** (`tr_shader.c` 1901: `| entityNum`, che `R_DecomposeSort` ha gia' spostato in giu': finisce nei bit della nebbia e delle luci): qui l'entita' torna al suo posto (`DovrebbeTenereEntitaNebbiaELuciNellaChiaveSpostata`); il port letterale darebbe all'entita' del mondo nebbia 31, luci 3 ed entita' 7 per un fotogramma. (2) **La correzione tocca anche le drawSurf della vista in corso**: nel C una shader entra solo tra una scena e l'altra (i md3 e le skin la registrano al caricamento), qui il fronte cerca la shader di una superficie md3 o di una skin durante la scena (`TQ3FrontEnd.Md3SurfaceShader`) e puo' essere la prima volta. (3) `R_RemapShader` di una shader **difettosa** (immagine mancante): il C la trova alla seconda chiamata (ha una sua `shader_t` di default) e la rimappa; qui una shader difettosa e' la voce 0 (la shader di default di tutti) e non si rimappa: "not found" a ogni chiamata. (4) Un terzo argomento nullo di `CG_R_REMAP_SHADER` (`timeOffset` NULL, il tempo resta) arriva come testo vuoto e mette il tempo a 0 (l'interfaccia di `Q3Host` passa testi; il `cgame` di 1.32 passa sempre una stringa). (5) Senza mondo `R_LightForPoint` del C legge `tr.world` nullo; qui risponde 0. (6) Gli avvisi di `R_RemapShader` non vanno al log (il remapper riceve un log nil). (7) `COM_StripExtension` taglia dal primo punto, `TQ3ShaderTable.Key` dall'ultimo dopo l'ultima barra (difetto di prima, non toccato: per i nomi senza punti nel percorso e' lo stesso).

**Effetto misurato**: `reach.golden.txt` rifatto (righe 7-12, `missionpack` di OpenArena): il `cgame` e la `ui` di Team Arena leggono ora i loro font e registrano 4 shader in piu' (le pagine `fonts/fontImage_*`, tutte caricate). **Attenzione a come si legge**: sono registrazioni del renderer (`RE_RegisterFont` chiama `RE_RegisterShaderNoMip` per i 255 glifi), passate dal registratore perche' gli handle dei glifi siano del modulo e `HostShaderEntry` li sappia tradurre; quindi la riga "asked by the module" di `reach.golden.txt` e i contatori del registratore (`CallCount('RegisterShaderNoMip')`, 255 per font) contano anche chiamate che il modulo non ha fatto. Le chiamate di sistema del modulo (`served=`) non cambiano. Per `baseoa` nulla cambia: le tre chiamate sono 0 (`Tests.Quake3.MarkReach`). **Numeri**: `Tests.Q3Render` 297 (+30), verdi a Win32 e Win64 con i dati di OpenArena. **Non provato**: come appaiono i font, un remap e la luce in una finestra vera (M1); Team Arena non ha un `Quake3Server -glwindow` provato con `missionpack`. **Flare (`r_flares 1`) non fatti**: `RB_RenderFlares` legge la profondita' con `qglReadPixels` e il sink e' solo in uscita; serve prima una lettura nel contratto di `IQ3GlSink`/`IQ3GlApi` (con una risposta finta nei test).

## I flare (`tr_flares.c`, `r_flares`, 2026-12-24)

`Backend.Flares` (`TQ3Flares`): `R_ClearFlares`, `RB_AddFlare`, `RB_AddDlightFlares`, `RB_TestFlare`, `RB_RenderFlare`, `RB_RenderFlares`. Il backend chiama `Render` alla fine di ogni vista (dopo `RB_ShadowFinish`), disegna il quadrato con `tr.flareShader` (`RB_BeginSurface` / `RB_EndSurface`; z resta quella che tess teneva, come nel C) e svuota i flare al cambio di mondo e a `Restart`. Cvar `r_flares` (0, archive), `r_flareSize` (40, cheat), `r_flareFade` (7, cheat), lette a ogni `EndFrame` (`TQ3RenderStartup.FlaresOf`).

**Nel C `r_flares 1` non disegna nulla**, e nemmeno qui: nessuno chiama `RB_AddFlare`. `RB_SurfaceFlare` e' vuota (`#if 0`) e la sola chiamata di `RB_AddDlightFlares`, in `RB_RenderFlares`, e' commentata. La catena resta vuota e il flusso GL e' identico a quello di `r_flares 0` (c'e' il test). Chi li volesse vedere deve aggiungere quelle due chiamate (ioquake3 attiva almeno quella delle superfici): e' una differenza dal C che non e' stata fatta.

**La profondita'**: `IQ3GlSink.ReadDepth` e `IQ3GlApi.ReadDepth` (`glReadPixels` di un `GL_DEPTH_COMPONENT` `GL_FLOAT`), la sola chiamata che rende un valore. Il registratore scrive la riga `glReadPixels(...)` e risponde con la funzione data al costruttore (senza: 1, il buffer pulito).

**Parita' sul C vero** (`Tools\Verifica\254\flaresgen.c`, `build-flares.sh`, bcc32c): `tr_flares.c` compilato com'e', `glReadPixels` simulato; 36 scenari casuali (flare di superfici con e senza normale, di luci con la nebbia, lista piena, portali, fotogrammi saltati), confronto di chiamate GL, quadrati (posizioni, coordinate, colori al byte), stato di ogni flare (intensita' al bit) e contatori, a Win32 e Win64.

```
sh Tools/Verifica/254/build-flares.sh <cartella di lavoro> gen > Tests/Data/Q3Render/flares.cases.txt
sh Tools/Verifica/254/build-flares.sh <cartella di lavoro> run <i casi, assoluto> > Tests/Data/Q3Render/flares.golden.txt
```

**Differenze dal C**: (1) la chiave di un flare di una luce e' l'indice nella scena (il C usa il puntatore in `backEndData->dlights`, che cambia anche con le luci delle scene precedenti del fotogramma); (2) le somme di `R_TransformClipToWindow` (`window + 0.5`, in `double` nel C compilato con SSE) sono in `float`, come nell'oracolo.

**Non provato**: `glReadPixels` su un contesto vero (M1).
