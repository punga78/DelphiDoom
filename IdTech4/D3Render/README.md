# IdTech4\D3Render — mondo di rendering di Doom 3 senza OpenGL

Prima, seconda, terza e quarta fetta della fase 8 di `docs\DOOM3_CENSIMENTO.md` (issue #255): la logica di `idRenderWorldLocal` che serve al
gioco e al futuro renderer, **senza disegnare nulla**. Legge il `.proc` di una mappa (con i lettori di
`IdTech4\MapFile`), costruisce l'albero delle aree, i portali e il loro stato, tiene le definizioni di entita' e luci
con le aree in cui stanno e dice quali aree, entita' e luci vede una vista attraverso i portali aperti.

## Uso

```pascal
LWorld := TD3RenderFactory.CreateWorld(Files, Log);       // renderSystem->AllocRenderWorld
LWorld.InitFromMap('maps/game/mars_city1');               // legge maps/game/mars_city1.proc
LArea := LWorld.Areas.PointInArea(Punto);
LWorld.Portals.SetPortalState(LWorld.Portals.FindPortal(BoxDellaPorta), D3_PS_BLOCK_ALL);
LHandle := LWorld.Defs.AddEntityDef(Parametri);           // le aree in LWorld.Defs.EntityAreas(LHandle)
LVista := LWorld.Views.FindView(Vista);                   // aree, rettangoli, entita' e luci visibili
```

Seconda fetta (frontend, sempre senza OpenGL): con i materiali delle dichiarazioni il mondo dice che cosa una vista
disegna.

```pascal
LWorld := TD3RenderFactory.CreateWorld(Files, Log, TD3RenderFactory.CreateDeclMaterials(Decls));
Supports(LWorld, ID3RenderScenes, LScenes);
LScena := LScenes.RenderScene(Vista);                     // R_RenderView senza backend
// LScena.DrawSurfs: superfici ambiente ordinate per sort; LScena.ViewLights[i]: liste di luce e d'ombra
```

Terza fetta (geometria, sempre senza OpenGL): con la pulizia delle superfici del `.proc` (strategia iniettata: il mondo
non usa `Framework\Formati\Models`) ogni superficie di luce porta i suoi triangoli e ogni ombra il suo volume.

```pascal
LWorld := TD3RenderFactory.CreateWorld(Files, Log, TD3RenderFactory.CreateDeclMaterials(Decls),
  TD3RenderModelFactory.CreateSurfaceCleanup(Log));
// LScena.ViewLights[i].GlobalInteractions[j]: Ambient (vertici), LightTris (indici e limiti)
// LScena.ViewLights[i].GlobalShadows[j]: ShadowVolume (vertici o i doppi di Ambient, indici, NoCaps, cap bits)
```

Quarta fetta: gli MD5 posati hanno i triangoli della posa (deform info fatto una volta sulla posa di riferimento, come
`ParseMesh`; posizioni di `UpdateSurface`), quindi le ombre dei personaggi hanno il loro volume; le superfici del
`.proc` con un materiale `ShouldCreateBackSides` hanno la copia rovesciata (`FinishSurfaces`). Il mondo del gioco
(`TD3GameComposition`) usa i materiali delle dichiarazioni e, in `Doom3 -headless`, la pulizia delle superfici; la sonda riepilogo (`IdTech4\Doom3`, `TD3RenderProbe`) mette luci e modelli del gioco nel mondo e conta cio' che il frontend.

## Contratti (interfacce piccole, un solo oggetto dietro)

| Interfaccia | Metodi (C++) |
|---|---|
| `ID3RenderWorld` | `InitFromMap`, `MapName`, e gli accessi `Areas`, `Portals`, `Defs`, `Views` |
| `ID3RenderAreas` | `NumAreas`, `PointInArea`, `BoundsInAreas`, `NumPortalsInArea`, `GetPortal`, `CheckAreaForPortalSky` |
| `ID3RenderPortals` | `NumPortals`, `FindPortal`, `SetPortalState`, `GetPortalState`, `AreasAreConnected` |
| `ID3RenderDefs` | `AddEntityDef`, `UpdateEntityDef`, `FreeEntityDef`, `GetRenderEntity`, `AddLightDef`, `UpdateLightDef`, `FreeLightDef`, `GetRenderLight`, piu' `EntityAreas`, `LightAreas`, `LightArea` |
| `ID3RenderViews` | `FindView` (`FindViewLightsAndEntities` senza modelli) |
| `ID3RenderScenes` | `RenderScene` (`R_RenderView` fino a `R_SortDrawSurfs`), `NumInteractions`, `FindProcModel` (modelli e `_prelight_` del `.proc`) |
| `ID3RenderMaterial`, `ID3RenderMaterials` | cio' che il frontend legge di `idMaterial` (flag, `sort`, coverage, spettro, test degli stadi di una luce) e `FindMaterial` |
| `ID3RenderModelSurfaces`, `ID3DynamicRenderModel` | superfici di un modello (materiale, limiti, indici, silhouette) e `IsDynamicModel`/`InstantiateDynamicModel` |

## Classi (una per unit, `DelphiDoom.D3Render.*`)

| Unit | C++ |
|---|---|
| `Types` | costanti di `RenderWorld.h`/`RenderWorld_local.h`, `renderEntity_t`, `renderLight_t`, `renderView_t` ridotti, `exitPortal_t`, `areaNode_t`, `ED3RenderException` |
| `ScreenRect` | `idScreenRect` |
| `Transform` | `R_AxisToModelMatrix`, `R_LocalPointToGlobal`, `R_CullLocalBox` (raggio e spigoli) |
| `AreaTree` | `PointInArea`, `BoundsInAreas`, `CommonChildrenArea_r`, `ClearWorld`, `PushVolumeIntoTree` |
| `Portal`, `PortalGraph` | `portal_t`, `doublePortal_t`, le liste dei portali, `ClearPortalStates`, `FloodConnectedAreas`, `SetPortalState`, `GetPortalState`, `AreasAreConnected`, `FindPortal`, `GetPortal`, `BuildConnectedAreas` |
| `ViewSetup` | `R_SetViewMatrix`, `R_SetupProjection` (senza jitter), `R_SetupViewFrustum`, `R_GlobalToNormalizedDeviceCoordinates`, `ScreenRectFromWinding` |
| `PortalFlood` | `FlowViewThroughPortals`, `FloodViewThroughArea_r` |
| `EntityDef`, `EntityDefs` | `idRenderEntityLocal` ridotto, `AddEntityDef`, `UpdateEntityDef`, `FreeEntityDef`, `R_CreateEntityRefs`, `AddWorldModelEntities` |
| `LightDef`, `LightDefs` | `idRenderLightLocal` ridotto, `R_DeriveLightData` (forma), `R_CreateLightRefs`, `AddLightDef`, `UpdateLightDef`, `FreeLightDef` |
| `AreaRefs` | `entityRefs`/`lightRefs` delle aree, `AddEntityRefToArea`, `AddLightRefToArea` |
| `ViewFinder` | `FindViewLightsAndEntities`, `AddAreaEntityRefs`, `CullEntityByPortals`, `AddAreaLightRefs`, `CullLightByPortals` |
| `ProcAreaModel` | i limiti, le superfici e il cielo-portale di un modello del `.proc` (`_areaN` e modelli inline), i lati posteriori di `FinishSurfaces` (`R_ReverseTriangles`) |
| `ProcShadowModel` | nome e limiti di un modello d'ombra `_prelight_NOME` |
| `World`, `Factory` | `idRenderWorldLocal` (`InitFromMap`, `FreeWorld`) e il punto di creazione |
| `Frontend.Types` | `materialCoverage_t`, le parti lette di `idMaterial`, `modelSurface_t`, `dynamicModel_t`, `drawSurf_t`, `viewLight_t` e `viewDef_t` del risultato |
| `RenderState` | i contatori di `tr` (`viewCount`, `frameCount`, `sortOffset`): un oggetto del mondo, nessun globale |
| `Frontend` | `R_RenderView`, `R_ConstrainViewFrustum`, `R_AddLightSurfaces`, `R_AddModelSurfaces`, `R_AddAmbientDrawsurfs`, `R_AddDrawSurf`, `R_RemoveUnecessaryViewLights` |
| `FrontendView`, `ViewEntity`, `ViewLight` | `viewDef_t`, `R_SetEntityDefViewEntity`, `R_SetLightDefViewLight`, `R_TestPointInViewLight`, `R_PointInFrustum`, `viewEntity_t`, `viewLight_t`, `R_LinkLightSurf`, `ambientViewCount` |
| `Interaction`, `Interactions` | `idInteraction`, `surfaceInteraction_t`, `AllocAndLink`, `MakeEmpty`, `UnlinkAndFree`, la tabella delle interazioni, `R_ClearEntityDefDynamicModel` (superfici) |
| `InteractionBuilder` | `CreateLightDefInteractions`, `CreateInteraction`, `AddActiveInteraction`, `CullInteractionByViewFrustum`, `CalcInteractionScissorRectangle`, `R_PotentiallyInsideInfiniteShadow` |
| `DynamicModels` | `R_EntityDefDynamicModel`, `R_ClearEntityDefDynamicModel` |
| `FrustumAreas` | `FloodFrustumAreas`, `FloodFrustumAreas_r` |
| `LightScissor` | `R_ScreenRectFromViewFrustumBounds`, `R_CalcLightScissorRectangle` (luci puntiformi) |
| `DrawSurfSorter` | `R_SortDrawSurfs` (stabile) |
| `DeclMaterial`, `DeclMaterials`, `FixedMaterial`, `DefaultMaterials` | i materiali di `IdTech4\Decl` per il frontend, un materiale con flag dati, tutti opachi senza dichiarazioni |
| `Geometry.Types`, `TriSurface.Intf`, `ModelGeometry.Intf`, `ShadowModel.Intf`, `SurfaceCleanup.Intf` | `silEdge_t`, `shadowCache_t`, `srfCullInfo_t`, `shadowFrustum_t`, le superfici di luce e i volumi d'ombra come record; i triangoli di una superficie (`srfTriangles_t` ridotto), il modello che li ha, il volume `_prelight_`, la strategia di pulizia (terza fetta) |
| `DeformedSurface` | la parte di `idMD5Mesh::UpdateSurface` che fa lo `srfTriangles_t` di una posa dal `deformInfo_t` (indici, silhouette e bordi del riferimento, posizioni della posa, cucitura speculare replicata, `perfectHull` falso) |, `R_DeriveFacePlanes` (`DeriveTriPlanes` con `RSqrt` approssimato), piani fatti alla prima richiesta |
| `ModelsSurfaceCleanup` | `R_CleanupTriangles` per la parte che cambia i triangoli (`R_CreateSilIndexes`, `R_RemoveDegenerateTriangles`, `R_IdentifySilEdges`, `R_DuplicateMirroredVertexes`) con le classi di `Framework\Formati\Models`; la dà `TD3RenderModelFactory.CreateSurfaceCleanup` |
| `InteractionCull` | `R_CalcInteractionFacing`, `R_CalcInteractionCullBits` |
| `LightTrisBuilder` | `R_CreateLightTris` (senza `r_usePreciseTriangleInteractions`, 0 di default) |
| `TurboShadowBuilder` | `R_CreateVertexProgramTurboShadowVolume` (predefinito) e `R_CreateTurboShadowVolume` con `CreateShadowCache` |
| `ShadowFrustumBuilder` | `R_MakeShadowFrustums` (luci puntiformi, proiezione esatta) |
| `ShadowVolumeBuilder` | `R_CreateShadowVolume` del percorso statico (senza ottimizzatore di dmap): `R_CreateShadowVolumeInFrustum`, `R_CalcPointCull`, `R_ClipTriangleToLight`, `R_ChopWinding` con i bordi, `R_ClipLineToLight`, `R_AddSilEdges`, `R_AddClipSilEdges`, `R_ProjectPointsToFarPlane`, `R_LightProjectionMatrix`, `PointsOrdered` |
| `Md5RenderModel`, `SurfaceModel`, `ModelFactory` | `idRenderModelMD5` (`InstantiateDynamicModel` dai giunti con i triangoli della posa, `ParseMesh` per il deform info), un modello di superfici con i triangoli facoltativi, la fabbrica dei modelli (separata: chi usa solo il mondo non ha bisogno di `Framework\Formati\Models`) |

## Differenze dal C++ (volute o dichiarate)

- **Errori**: nodo, area o portale fuori intervallo, un albero con un ciclo sono `ED3RenderException` (il C++ legge
  fuori dagli array). `AreasAreConnected` e `GetPortal` rifiutano anche l'area uguale al numero delle aree (il C++
  controlla `>` e legge dopo l'array). Un `.proc` senza `nodes` ma con aree ha un albero vuoto (il C++ si ferma in
  `CommonChildrenArea_r`). Un id sbagliato in testa al `.proc` e' `EProcFileException` (il C++ stampa e restituisce
  falso).
- **Rilettura**: la mappa si rilegge sempre (il C++ tiene la stessa mappa se il file non e' cambiato).
- **Modelli**: un'entita' porta un `ID3RenderModel` (nome e limiti); le superfici, se ci sono, vengono da
  `ID3RenderModelSurfaces` (materiale per nome, limiti, numero di indici, silhouette), mai i vertici. Con
  `HasCallback` i limiti sono quelli dei parametri, come per i modelli fatti tardi, ma la callback del gioco non c'e':
  il modello e' quello dei parametri e i giunti di un MD5 arrivano in `Parms.Joints`. Niente skin
  (`R_RemapShaderBySkin`), `customShader`, decalcomanie, overlay, demo. I lati posteriori di `ShouldCreateBackSides`
  si fanno per i modelli del `.proc` (con e senza pulizia delle superfici, quando il mondo ha i materiali), non per
  gli MD5, come nell'originale ("won't work with animated models"). Un MD5 posato non deriva le tangenti
  (`r_useDeferredTangents` 1: le fa il backend) ne' i triangoli dominanti (`UseUnsmoothedTangents` serve solo a loro).
- **Luci**: solo le luci puntiformi hanno un volume (gli 8 spigoli della scatola e le 6 facce, ricavati dalla scatola e
  non da `R_SetLightFrustum`/`R_PolytopeSurface`: stessa scatola, ultimi bit forse diversi); le proiettate non sono in
  nessuna area, quindi non entrano mai in una vista. Il materiale della luce e' quello dei parametri, altrimenti
  quello che la luce aveva, altrimenti `lights/defaultPointLight`/`defaultProjectedLight`; senza dichiarazioni
  (`CreateWorld` senza materiali) ogni materiale e' opaco, illuminato e fa ombra. Non portati: luci di nebbia
  (`PortalIsFoggedOut` e' sempre falso), `FlowLightThroughPortals`, `r_lightSourceRadius`.
- **Frontend senza geometria** (mondo creato senza pulizia delle superfici, o modello senza
  `ID3RenderModelGeometry`, come i finti dei test; gli MD5 posati hanno i triangoli dalla quarta fetta): una superficie di luce sta per la superficie
  intera quando riceve luce e un'ombra per una superficie che fa ombra e ha silhouette, con i limiti della superficie
  (la decisione della seconda fetta). **Con la geometria** (terza fetta) sono quelle dell'originale: la superficie di
  luce di `R_CreateLightTris` (senza triangoli resta fuori, i suoi limiti tagliano), il volume di
  `R_CreateShadowVolume` (senza volume resta fuori). Le ombre dei modelli larghi oltre 3000 unita' (percorso statico)
  hanno limiti vuoti **anche nell'originale** (`newTri->bounds.Clear()`): la frase della seconda fetta che diceva il
  contrario era sbagliata, e nessuna ombra creata dal frontend viene tagliata dai suoi limiti (solo il prelight).
  Il rettangolo dell'interazione usa `FloodFrustumAreas` (`r_useInteractionScissors` 2). Profondita' dei rettangoli
  (`r_useDepthBoundsTest`), registri delle superfici, deform, gui, `R_GlobalShaderOverride`, gruppi di tempo, xray,
  sotto-viste e cache dei vertici non ci sono. Ogni `RenderScene` e' un fotogramma nuovo (`tr.frameCount`).
- **Ordinamento**: `qsort` dell'originale non e' stabile; qui l'ordinamento e' stabile per ordine di aggiunta. Con
  `tr.sortOffset` (singola precisione, provato bit per bit contro `Tools\Verifica\255\sort_offset.c` compilato con
  bcc32c) due superfici hanno lo stesso `sort` solo quando l'offset si perde nella precisione di un `sort` grande: li'
  l'originale puo' scambiarle, questo no.
- **Ordine delle liste del frontend**: le entita' e le luci della vista e le cinque liste di ogni luce sono date nel
  verso dell'originale (l'ultima aggiunta in testa); `TD3SceneResult.View` resta nell'ordine del primo incontro.
- **`R_ConstrainViewFrustum`** somma i limiti di riferimento delle entita' nello spazio del modello, come
  l'originale.
- **Cvar**: valori predefiniti fissi (`r_usePortals` 1 salvo `NoPortals` della vista, `r_useEntityCulling` 1,
  `r_useCulling` 2, `r_useLightCulling` 3, `r_useNodeCommonChildren` 1, niente `r_singleArea`/`r_singleEntity`/
  `r_singleLight`/`r_jitter`).
- **Ordine delle entita' e luci viste** di `FindView`: quello in cui la vista le incontra per la prima volta (il C++ le
  mette in testa alla lista della vista, quindi al contrario; il frontend le ripercorre nel verso del C++).

## Prove

`Tests\DelphiDoom.Tests.D3Render` (89 test, `Tools\build.bat DelphiDoom.Tests.D3Render`; verdi a Win32 e Win64):

- **Geometria, parita' col C++ vero** (terza e quarta fetta, `DelphiDoom.Tests.D3Render.ShadowParity`, 13 test):
  `Tools\Verifica\255\Build-Harness-Shadow.ps1` taglia dal sorgente al momento della costruzione (mai copiati nel
  repository) i tipi di `Model.h`/`Interaction.h`/`tr_local.h`, le funzioni di `tr_main.cpp`, `tr_trisurf.cpp`
  (`R_CreateSilIndexes`, `R_RemoveDegenerateTriangles`, `R_IdentifySilEdges`, `R_DeriveFacePlanes`,
  `R_BoundTriSurf`), di `Interaction.cpp` (facing, cull bits, `R_CreateLightTris`) e i file interi
  `tr_stencilshadow.cpp` e `tr_turboshadow.cpp`, li compila con bcc32c (x87) sopra la idlib vera della ricetta di
  `Tools\Verifica\108` e li esegue su 8 scenari scritti per i test (`Tests\Data\D3Render\shadow\scenarios`: cubo
  dentro la luce, a meta', illuminato sul retro, stanza con la luce dentro, cubo girato con il centro della luce
  fuori dal box, due cubi di cui uno fuori, quadrato aperto con un triangolo degenere verso la luce e di spalle).
  Golden in `...\shadow\golden`: frustum d'ombra, pulizia, facing, cull bits, superficie di luce, volume turbo VP e
  CPU, volume statico, superficie di luce differita dopo l'ombra. **Zero differenze a Win32 e Win64**: indici, byte e
  conteggi uguali, float entro 4 ULP. Si confrontano come insiemi (righe ordinate prima del confronto) **tutte** le
  righe `EDGE` e **tutte** le quad di silhouette di ogni volume (i primi `noCaps` indici, sei per bordo): il `qsort`
  dell'originale non tiene in ordine i bordi con gli stessi due piani (bcc32c e MSVC differiscono) e
  `Framework\Formati\Models` tiene l'ordine di definizione; l'ordine dei bordi a piani diversi e' provato a parte dal golden
  `SilEdgeParity` di `Framework\Formati\Models`. **Quarta fetta** (4 scenari in piu', il harness compila anche i veri
  `R_BuildDeformInfo`, `R_DuplicateMirroredVertexes`, `R_CreateDupVerts` e `R_ReverseTriangles`; righe `DEFORM`,
  `MIRROR`, `DUP`): `md5_cube_posed` (il cubo deformato: deform info sul riferimento, posizioni della posa),
  `md5_split` (un vertice coincidente nel riferimento e separato nella posa: silhouette e bordi restano quelli del
  riferimento, come nell'originale), `md5_mirror` (texture specchiata: due vertici duplicati), `quad_reversed` (il lato
  posteriore di `quad_front`); il lato Delphi e' `TStaticDeformBuilder` + `TD3DeformedSurface` (gli stessi di
  `TD3Md5RenderModel`) e `TD3ProcAreaModel.ReverseTriangles`. Zero differenze a Win32 e Win64, golden di prima
  invariati. **Non coperto**: `R_DuplicateMirroredVertexes` dentro la pulizia statica (il harness la fa senza; gli
  scenari statici non hanno polarita' miste). Piu' un test di chiusura: il volume CPU del cubo e' chiuso.
- **Sonda di `Doom3 -headless`** (`IdTech4\Doom3`, `TD3RenderProbe`, non e' il `Present` del gioco): su `mars_city1`
  dopo 600 fotogrammi mette nel mondo del gioco 459 luci puntiformi (258 con prelight) e 6 proiettate, 420 modelli del
  `.proc` e 64 MD5 posati dall'animator (562 entita' hanno un modello senza modello di rendering qui: LWO/ASE e altri)
  e rende 8 viste dall'occhio del giocatore: 337 superfici ambiente, 52 luci, 459 superfici di luce tutte con i
  triangoli (80193 indici illuminati), 46 ombre tutte con volume (24 turbo, 22 prelight, 17 di modelli MD5), 453
  interazioni. Uguale a Win32 e Win64; il resto del riepilogo non cambia (2055 entita', 1 avviso). Invarianti, non un
  oracolo.
- **Geometria su mars_city1 vero**: un secondo mondo con `TD3RenderModelFactory.CreateSurfaceCleanup`, nelle 8
  direzioni: 1360 superfici di luce (2170 senza geometria; 1203 e 1999 prima dei lati posteriori) con 52776 dei 156015 indici delle loro superfici, 90
  ombre (273 senza geometria): 18 volumi turbo, tutti chiusi per posizione, 0 statici, 72 prelight con il volume del
  file; 945 interazioni come senza geometria; 1 modello d'area su 56 e' largo oltre 3000 unita' (percorso statico),
  ma non fa ombre nelle viste provate. Uscita uguale a Win32 e a Win64. Invarianti, non un oracolo.

- **Parita' col C++**: i piani dei due lati di ogni portale e le liste dei portali per area, bit per bit, contro
  `Tests\Data\MapFile\proc_parse.golden.txt` (uscita dei veri `ParseInterAreaPortals`/`SetupAreaRefs` con
  `idWinding::GetPlane`/`Reverse`).
- **Stanze sintetiche** (`Tests\Source\DelphiDoom.Tests.D3Render.Sample.pas`, quattro stanze e tre portali): aree dei
  punti e dei riquadri, ordine dei portali, `FindPortal`, connessioni per bit, entita' su due aree, riuso delle
  maniglie, luci, flusso della vista avanti, indietro, di lato e fuori dal mondo, una stanza tolta da un portale
  chiuso, rettangoli dello schermo, culling di entita' e luci dietro una porta. Attesi ricavati a mano dal sorgente.
- **mars_city1 vero** (`DELPHIDOOM_DOOM3_BASE` o `Reference\_dati\doom3\base`, `pak000.pk4`; senza dati i test passano
  dicendolo): 56 aree, 55 portali, 56 modelli di area; gli occhi di `info_player_start` (-3632 -3416 192, piu' 68)
  sono nell'area 2; guardando lungo `angle` (0) si vede 1 area, la direzione migliore (90 gradi) ne vede 3 e chiudere
  il portale 51 ne lascia 2; riaperto la vista torna uguale. Nessun oracolo C++: sono invarianti e valori osservati.
- **Frontend su stanze sintetiche** (`DelphiDoom.Tests.D3Render.Frontend`, materiali finti
  `DelphiDoom.Tests.D3Render.FakeMaterials`): un pavimento per area vista, un portale chiuso che lascia solo l'area
  dell'occhio, ordinamento per `sort` con il traslucido in fondo, stesso risultato due volte, luce puntiforme che
  illumina e fa ombra (luce predefinita chiesta), luce spenta dai registri e luce soppressa nella vista tolte, luce
  `NoShadows` senza ombre, superfici traslucide e `MF_NOSELFSHADOW` nelle loro liste, prelight in spazio mondo al posto
  delle ombre delle aree, entita' dietro una porta chiusa tenuta solo per l'ombra, interazioni liberate quando cambia
  un'entita' o sparisce la luce, MD5 posato dai giunti (e niente senza giunti), ordinamento stabile degli uguali.
- **Oracolo C**: `Tools\Verifica\255\sort_offset.c` (scritto da zero, compilato con bcc32c a 32 bit x87) da' i bit dei
  primi 2000 `sort` per i materiali con `sort` 0, 2 e 10 (`Tests\Data\D3Render\sort_offset.golden.txt`); il test li
  confronta con `TD3RenderState.NextSort`, uguali a Win32 e a Win64.
- **Frontend su mars_city1 vero** (`DelphiDoom.Tests.D3Render.MarsCityFrontend`: materiali di tutti i PK4 con
  `TDeclFactory.CreateStandardManagerOnDisk`, le 460 luci puntiformi della mappa come le costruisce
  `ParseSpawnArgsToRenderLight`, 259 con un `_prelight_`, il materiale `texture` solo se dichiarato come
  `FindMaterial(texture, false)`; le 6 proiettate restano fuori; le 412 entita' il cui `model` e' un modello inline del
  `.proc`, con `origin` e `rotation`/`angle`): dall'occhio di `info_player_start` verso 90 gradi 3 aree, 35 entita' di
  vista (16 disegnate, 19 solo per le ombre), 148 superfici ambiente (132 prima dei lati posteriori), 32 luci, 945
  interazioni; chiudendo il portale 51 restano 2 aree, 29 entita' (13 e 16), 98 superfici (84), 30 luci. Nelle 8 direzioni 71 entita' non-area disegnate e 31
  loro ombre con rettangolo, tutte dentro il rettangolo della loro luce (il ramo dei modelli non statici:
  `CullInteractionByViewFrustum`, `FloodFrustumAreas`, `CalcInteractionScissorRectangle`). Ordinamento non
  decrescente, ogni superficie di un'entita' con rettangolo, ogni luce del frontend trovata dal flusso, nessuna ombra
  per una luce senza superfici illuminate, stesso ordine di disegno due volte; l'uscita stampata e' identica a Win32 e
  Win64. Nessun oracolo C++ del frontend intero: invarianti e valori osservati.

## Licenza

Le unit derivate da `RenderWorld*.cpp`, `tr_main.cpp`, `tr_light.cpp`, `tr_lightrun.cpp`, `Interaction.cpp`,
`Model_md5.cpp` sono **GPL v3 o successiva con gli Additional Terms** di `Reference\doom3\COPYING.txt` (decisione in
`docs\LICENZE.md`), come `DeformedSurface` (da `Model_md5.cpp`/`tr_trisurf.cpp`); le interfacce `*.Intf`, `FixedMaterial`, `DefaultMaterials`, `DeclMaterials`, `SurfaceModel`,
`ProcShadowModel`, i test e `Tools\Verifica\255\sort_offset.c` sono GPL v2 o successiva; `Factory` e `ModelFactory`
sono GPL v3 perche' collegano le unit derivate.
