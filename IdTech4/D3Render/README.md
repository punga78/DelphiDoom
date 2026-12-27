# IdTech4\D3Render — mondo di rendering di Doom 3 senza OpenGL

Dalla prima all'ottava fetta della fase 8 di `docs\DOOM3_CENSIMENTO.md` (issue #255): la logica di `idRenderWorldLocal` che serve al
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
(`TD3GameComposition`) usa i materiali delle dichiarazioni e, in `Doom3 -headless`, la pulizia delle superfici.

Quinta fetta: le **luci proiettate** hanno il volume dell'originale (`R_SetLightProject`, `R_SetLightFrustum`,
`R_PolytopeSurface`), entrano nelle aree (`R_CreateLightRefs` con i vertici del poliedro), hanno il loro rettangolo
(`R_CalcLightScissorRectangle`, `R_ClippedLightScissorRectangle` quando un vertice e' tagliato dal piano vicino) e un
frustum d'ombra; i piani delle luci puntiformi sono quelli di `R_SetLightFrustum` (ordine -x, -y, +x, +y, -z, +z). Una
**luce di nebbia** chiude i portali che contiene (`R_CreateLightDefFogPortals`) quando la nebbia e' fitta per tutto il
portale (`PortalIsFoggedOut`, densita' dal registro alfa del primo stadio: `ID3RenderFogMaterial`); nebbia e fusione
non fanno ombre e restano nella vista anche se nessuno stadio aggiunge luce; come nell'originale hanno le loro
superfici di luce (globali e locali: le disegnano `RB_FogPass`/`RB_BlendLight`, sesta fetta, provato dal test
`Frontend` con una luce di nebbia e una di fusione) e la vista ne riceve piano di nebbia e triangoli del volume
(`TD3SceneLight`). Il **gioco presenta** luci e modelli al mondo dopo ogni fotogramma (`TD3RenderPresenter` di
`IdTech4\D3Game`); `Doom3 -headless` conta cio' che ne fa il frontend (`TD3RenderSummary`).

```pascal
LLight := LWorld.Defs.AddLightDef(Proiettata);      // Target/Right/Up/Start/EndPoint, PointLight falso
LWorld.Defs.LightAreas(LLight);                     // le aree del poliedro
```

Sesta fetta: una luce con un **prelight** e un materiale che fa ombra prende le aree dal **flusso dei portali** dal suo
centro (`FlowLightThroughPortals`, `r_useLightPortalFlow` 1: `ID3RenderSettings`), con i doppi riferimenti
dell'originale quando un'area e' raggiunta da due catene di portali; il **comando di disegno** di una vista e' una lista
di passate nell'ordine di `RB_STD_DrawView` (luci di nebbia e di fusione comprese, ancora senza OpenGL); le **skin** e
il `customShader` di un'entita' cambiano il materiale delle sue superfici (`R_RemapShaderBySkin`).

```pascal
Supports(LWorld, ID3RenderSettings, LSettings);
LSettings.SetUseLightPortalFlow(False);             // le luci aggiunte dopo: poliedro nell'albero
LPassate := TD3DrawViewPlan.Plan(LScena);           // FillDepth, BeginLight, StencilShadows, ..., FogLight, BlendLight
LParametri.CustomSkin := 'skins/rosso';              // entita' con skin (idDeclSkin delle dichiarazioni)
```

Settima fetta: **decalcomanie** (`idRenderModelDecal`: proiezione, taglio dei triangoli dei modelli statici, dissolvenza
per profondita' e nel tempo, catena di blocchi da 40/60) e **overlay** (`idRenderModelOverlay` sulle istantanee dei
modelli animati) con parita' sul C++ vero; la **gui** di ogni superficie disegnata (dell'entita' o globale, con il cull
preciso) e le **sottoviste** che una vista chiede (specchi, camere remote, xray) come decisione.

```pascal
Supports(LWorld, ID3RenderDecals, LDecals);
LDecals.ProjectDecalOntoWorld(Winding4Punti, Origine, True, 8, 'textures/decals/ballburn01', Tempo);
LDecals.ProjectOverlay(LHandle, Assi, 'textures/decals/blood');   // modello fatto per entita' (MD5)
LScena := LScenes.RenderScene(Vista);  // DrawSurfs[i].IsDecal, GuiSurfaces, Subviews
```

Ottava fetta: le **viste delle sottoviste** si fanno nello stesso fotogramma (`R_RenderView` ricorsivo dopo
l'ordinamento della vista padre: specchio di una superficie `SS_SUBVIEW`, stadi `mirrorRenderMap`, `remoteRenderMap`
con il `remoteRenderView` dell'entita', `xrayRenderMap` con `xrayIndex`), con la catena `superView`, uno stadio per
fotogramma e i crop di `CropRenderSize`; il **gioco proietta** decalcomanie e overlay (`idGameLocal::ProjectDecal`,
`idEntity::ProjectOverlay` in `IdTech4\D3Game`). Il progetto del backend ARB2 e' in
[docs/DOOM3_BACKEND_ARB2.md](../../docs/DOOM3_BACKEND_ARB2.md).

```pascal
LScena := LScenes.RenderScene(Vista);
LSpecchio := LScena.SubviewScenes[LScena.Subviews[0].SceneIndex];  // RenderView.IsMirror, HasClipPlane, Scissor
LParametri.HasRemoteView := True;                                   // camera remota di un'entita'
LParametri.RemoteView := VistaDellaCamera;
```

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
| `ID3RenderSettings` | `r_useLightPortalFlow` (sesta fetta) |
| `ID3RenderSkins` | `idDeclSkin::RemapShaderBySkin` per nome (sesta fetta; facoltativa sui materiali) |
| `ID3RenderDecals` | `ProjectDecalOntoWorld`, `ProjectDecal`, `ProjectOverlay`, `RemoveDecals`, piu' `DecalStats` (settima fetta) |
| `ID3RenderDecalMaterial` | `idMaterial::GetDecalInfo` (facoltativa: senza, 10 s, 4 s, da bianco a nero) |
| `ID3OverlaidModel` | l'istantanea sotto le superfici degli overlay (`NumBaseSurfaces`) |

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
| `LightProjection`, `LightPolytope` | `R_SetLightProject`, la proiezione di una luce puntiforme, `R_SetLightFrustum`; `R_PolytopeSurface` con `R_BoundTriSurf` (quinta fetta) |
| `PortalFog`, `FogMaterial.Intf` | `doublePortal_t::fogLight`, `WindingCompletelyInsideLight`, `R_CreateLightDefFogPortals`, la nebbia di `R_FreeLightDefDerivedData`, `PortalIsFoggedOut`; la densita' della nebbia chiesta al materiale |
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
| `LightScissor` | `R_ScreenRectFromViewFrustumBounds`, `R_CalcLightScissorRectangle`, `R_ClippedLightScissorRectangle` (`r_useClippedLightScissors` 1) |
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
| `LightPortalFlow` | `FloodLightThroughArea_r`, `FlowLightThroughPortals` (sesta fetta) |
| `DrawViewPlan`, `DrawPass.Types` | l'ordine di `RB_STD_DrawView`, `RB_ARB2_DrawInteractions`, `RB_STD_DrawShaderPasses`, `RB_STD_FogAllLights`, `SS_POST_PROCESS` (sesta fetta) |
| `SkinRemap`, `Skins.Intf`, `Settings.Intf` | `R_RemapShaderBySkin`; i contratti delle skin e dei cvar del mondo (sesta fetta) |
| `Decal.Types`, `DecalProjection` | `decalInfo_t`, `decalProjectionInfo_t`, `overlayVertex_t`, `overlaySurface_t`; `CreateProjectionInfo`, `GlobalProjectionInfoToLocal` (settima fetta) |
| `RenderModelDecal` | `idRenderModelDecal` (`AddWinding`, `AddDepthFadedWinding`, `CreateDecal`, `RemoveFadedDecals`, `AddDecalDrawSurf` senza cache) e `DecalPointCull` |
| `RenderModelOverlay`, `OverlaidModel` | `idRenderModelOverlay` (`CreateOverlay`, `AddOverlaySurfacesToModel` come record) e `OverlayPointCull`; l'istantanea decorata con le superfici degli overlay |
| `DecalProjector` | `ProjectDecalOntoWorld`, `ProjectDecal`, `ProjectOverlay`, `RemoveDecals` di `idRenderWorldLocal` |
| `PreciseCull`, `SubviewPlanner` | `R_PreciseCullSurface`; `R_GenerateSubViews`, `R_GenerateSurfaceSubview` (con la catena `superView`), `R_MirrorViewBySurface` (decisioni; le viste le fa `Frontend`: `R_RemoteRender`, `R_MirrorRender`, `R_XrayRender`) |
| `RenderCrops` | `RenderViewToViewport`, `CropRenderSize`, `UnCrop`, `RoundDownToPowerOfTwo` (ottava fetta, senza finestra) |
| `Framework\Matematica\Geometry`: `TexturedWinding`, `TexturedPoint` | `idFixedWinding` di `idVec5` (`ClipInPlace` e `Split` con s e t) |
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
  il modello e' quello dei parametri e i giunti di un MD5 arrivano in `Parms.Joints`. Skin e `customShader` per
  nome (`CustomSkin`, `CustomShader`, sesta fetta); decalcomanie e overlay dalla settima fetta; niente demo. I lati posteriori di `ShouldCreateBackSides`
  si fanno per i modelli del `.proc` (con e senza pulizia delle superfici, quando il mondo ha i materiali), non per
  gli MD5, come nell'originale ("won't work with animated models"). Un MD5 posato deriva normali e tangenti solo quando
  gli si chiedono i vertici interi (`ID3SurfaceVertexes.DrawVerts`, `TD3DeformedTriSurface`: `r_useDeferredTangents` 1,
  le chiede il backend), con i triangoli dominanti se il materiale ha `UseUnsmoothedTangents` (nona fetta).
- **Luci**: i piani del volume sono quelli di `R_SetLightFrustum` per ogni luce; una proiettata ha vertici e facce di
  `R_PolytopeSurface` (una faccia degenere ha il winding nil), una puntiforme tiene gli 8 spigoli della sua scatola e
  le 4 per faccia (l'originale passa ad aree e limiti i 24 vertici del poliedro: stessi punti, a meno del rumore del
  winding grande come il mondo, fino a 0,005 unita'). Il materiale della luce e' quello dei parametri, altrimenti
  quello che la luce aveva, altrimenti `lights/defaultPointLight`/`defaultProjectedLight`; senza dichiarazioni
  (`CreateWorld` senza materiali) ogni materiale e' opaco, illuminato e fa ombra. Una luce di nebbia chiude i portali
  che contiene; un materiale senza `ID3RenderFogMaterial` ha la distanza predefinita (500). Dalla sesta fetta le luci
  con prelight che fanno ombra prendono le aree dal flusso dei portali, come l'originale. Non portati:
  `r_lightSourceRadius`, falloff e immagini delle luci, la cache dei vertici del volume di nebbia.
- **Frontend senza geometria** (mondo creato senza pulizia delle superfici, o modello senza
  `ID3RenderModelGeometry`, come i finti dei test; gli MD5 posati hanno i triangoli dalla quarta fetta): una superficie di luce sta per la superficie
  intera quando riceve luce e un'ombra per una superficie che fa ombra e ha silhouette, con i limiti della superficie
  (la decisione della seconda fetta). **Con la geometria** (terza fetta) sono quelle dell'originale: la superficie di
  luce di `R_CreateLightTris` (senza triangoli resta fuori, i suoi limiti tagliano), il volume di
  `R_CreateShadowVolume` (senza volume resta fuori). Le ombre dei modelli larghi oltre 3000 unita' (percorso statico)
  hanno limiti vuoti **anche nell'originale** (`newTri->bounds.Clear()`): la frase della seconda fetta che diceva il
  contrario era sbagliata, e nessuna ombra creata dal frontend viene tagliata dai suoi limiti (solo il prelight).
  Il rettangolo dell'interazione usa `FloodFrustumAreas` (`r_useInteractionScissors` 2). Profondita' dei rettangoli
  (`r_useDepthBoundsTest`), deform, disegno delle gui (decise dalla settima fetta),
  `R_GlobalShaderOverride`, gruppi di tempo e cache dei vertici non ci sono (i registri delle superfici e delle luci ci sono dalla nona fetta: `TD3DrawSurf.ShaderRegisters`) (`xrayIndex` c'e' dall'ottava fetta). Ogni `RenderScene` e' un fotogramma nuovo (`tr.frameCount`); le viste delle sue
  sottoviste sono nello stesso fotogramma (ottava fetta).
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

`Tests\DelphiDoom.Tests.D3Render` (139 test, `Tools\build.bat DelphiDoom.Tests.D3Render`; verdi a Win32 e Win64):

- **Viste delle sottoviste** (ottava fetta, `DelphiDoom.Tests.D3Render.Subviews`, 6, attesi ricavati a mano): vista
  dello specchio nello stesso fotogramma (occhio riflesso, piano di taglio, scissor della superficie, area del flusso
  davanti allo specchio), due specchi affacciati fermati dalla catena `superView` alla seconda vista (occhio a -96),
  uno stadio fatto una volta nella vista e di nuovo nella vista figlia, crop dell'immagine di 256 (256x256, poi 64x128
  nella vista figlia), camera remota solo con `remoteRenderView`, entita' `xrayIndex` 1 e 2. `RenderCrops` (5):
  viewport della finestra, potenza di due, dimezzamento, nono crop e `UnCrop` di troppo.
- **Decalcomanie e overlay, parita' col C++ vero** (settima fetta, `DelphiDoom.Tests.D3Render.DecalParity`, 4 scenari):
  `Tools\Verifica\255\Build-Harness-Decal.ps1` compila interi i veri `ModelDecal.cpp` e `ModelOverlay.cpp`; scenari e
  golden in `Tests\Data\D3Render\decal` (proiezione parallela e da un punto, rampa nei piani di dissolvenza, triangolo
  girato, due blocchi pieni, due materiali, colori prima, durante e dopo la dissolvenza, `RemoveFadedDecals` con
  compattazione, entita' girata, overlay con due pose e piu' di 16 superfici). **Zero differenze a Win32 e Win64**
  (interi e colori uguali, float entro 4 ULP o 1e-6).
- **Mondo** (`DelphiDoom.Tests.D3Render.Decals`, 8, attesi ricavati a mano): decalcomania sul muro disegnata dopo il
  muro, dissolta a 13 s (colore 64) e tolta a 14,001 s, tenuta se il modello non cambia, doppia su un'entita' in due
  aree, ignorata dai modelli dinamici, overlay visibile dopo l'aggiornamento dell'entita', gui dell'entita' e globale,
  specchio (occhio riflesso a (136, 64, 32), piano -x + 100) e specchio girato dall'altra parte (nessuna sottovista).
- **mars_city1** (`MarsCityFrontend.DovrebbeMettereDecalcomanieEDecidereGuiESottoviste`, dall'ottava fetta con la
  geometria di `idGameLocal::ProjectDecal`: `TD3DecalWinding` di `IdTech4\D3Game`, angolo fisso 1): quattro proiezioni
  del gioco (`func_fx` ai piedi di `info_player_start`, 8 di profondita' e 32 di lato; proiettile a 512 unita' lungo +y,
  64, non parallelo; macchia di un oggetto che cade, 128 e 96; una di 1024 ai piedi) prendono **6 entita'**, **108
  blocchi**, **1463 triangoli**, disegnati in 492 superfici nelle 8 viste (con le proiezioni sintetiche della settima
  fetta erano 11, 144, 2160 e 702); 0 entita' con piu' triangoli dalla proiezione sul mondo che da `ProjectDecal` (nessuna entita' toccata sta in
  due aree della proiezione: il caso dei doppi e' provato solo dal test sintetico); nelle 8 viste **2 gui** (con e senza
  geometria) e **0 sottoviste** (0 viste fatte). Invarianti e valori osservati, uguali a Win32 e Win64.

- **Flusso delle luci nei portali, parita' col C++ vero** (sesta fetta, `DelphiDoom.Tests.D3Render.LightFlowParity`):
  `Build-Harness-Light.ps1` compila anche i veri `FloodLightThroughArea_r`, `FlowLightThroughPortals`,
  `ParseInterAreaPortals` e `ParseNodes` e legge un `.proc`. Scenario `Tests\Data\D3Render\lightflow\scenarios\ring`
  (quattro stanze ad anello, 9 luci: area raggiunta due volte, senza prelight, materiale che non fa ombra, scatola che
  non arriva ai portali, a mezza unita' da un portale, origine nel solido, centro spostato, proiettata, puntiforme
  girata): righe `LIGHT`, `REF` nell'ordine di `AddLightRefToArea`, `AREA`, **uguali**; il primo flusso (0 3 2 1 2)
  era stato ricavato a mano prima del harness. Le 5 golden della quinta fetta sono rimaste identiche. **mars_city1**:
  `MarsCityFrontend.DovrebbeFarFluireLeLuciConIlPrelightAttraversoIPortali` scrive le 460 luci e il `.proc` in
  `DD_D3RENDER_FLOW_FOLDER` (solo se la variabile c'e'; mai nel repository), il harness (`-External`) scrive il
  golden, il test lo confronta: **1558
  righe uguali a Win32 e Win64**. Prima e dopo (mondo con `r_useLightPortalFlow` 0): 638 riferimenti col flusso
  contro 672 col poliedro; delle 259 luci con prelight, 380 aree distinte contro 429, 44 con meno aree, 4 con piu'
  aree, 211 uguali, 10 con un'area due volte, 1 senza aree (origine fuori da ogni area: il poliedro gliene dava), 6
  con un'area che il poliedro non ha. **Perche'**: il flusso tiene solo le aree che il centro della luce vede
  attraverso i portali (le altre nel volume restano fuori: le loro ombre le fa il prelight); le aree in piu' vengono
  con ogni probabilita' dal ramo dei portali a meno di un'unita' dal centro, attraversati senza tagliare (non
  verificato luce per luce). Nelle 8 viste di `Doom3 -headless` il flusso non cambia luci, superfici ne' ombre.
- **Passate di disegno** (`DrawViewPlan`, 4) e **skin** (`SkinRemap`, 6): scene e materiali finti, attesi ricavati a
  mano dal sorgente (`RB_STD_DrawView`, `R_RemapShaderBySkin`); nessuna parita' col C++.

- **Volume delle luci, parita' col C++ vero** (quinta fetta, `DelphiDoom.Tests.D3Render.LightParity`, 5 scenari):
  `Tools\Verifica\255\Build-Harness-Light.ps1` taglia dal sorgente al momento della costruzione `R_SetLightProject`,
  `R_SetLightFrustum`, `R_DeriveLightData`, `R_CreateLightRefs`, `WindingCompletelyInsideLight` (`tr_lightrun.cpp`),
  `R_PolytopeSurface`, `R_BoundTriSurf`, `R_ClippedLightScissorRectangle`, `R_CalcLightScissorRectangle`, le funzioni di
  `tr_main.cpp` della vista (`R_SetViewMatrix`, `R_SetupProjection`, `R_SetupViewFrustum` con `sinl`/`cosl` al posto di
  `fsincos`), `idScreenRect`, e di `idRenderWorldLocal` `PointInArea`, `PushVolumeIntoTree(_r)`,
  `CommonChildrenArea_r` e `PortalIsFoggedOut`; `R_MakeShadowFrustums` e' vuota (ha il suo harness). Scenari in
  `Tests\Data\D3Render\light\scenarios` (proiettata verso il basso, girata con l'occhio dentro il volume, con il piano
  vicino sul vertice e la faccia vicina nil, di nebbia con portali vicini e lontani, puntiforme girata con il centro
  spostato), golden in `...\light\golden`: proiezione, piani, origine, matrice, poliedro (vertici, indici, facce),
  limiti, aree nell'ordine di `AddLightRefToArea`, area dell'origine, portali dentro la luce, e per ogni vista piani
  della vista, rettangolo, rettangolo tagliato, portali nella nebbia. **Interi uguali** (aree, rettangoli, nebbia);
  float entro 4 ULP o 1e-6 (rumore di componenti nulle); vertici, facce e limiti del poliedro entro 1/16 di unita' (il
  winding di partenza e' grande come il mondo, coordinate fino a 2^18 dove un float ha il passo di 1/32: il C++ e il
  Delphi arrotondano le intersezioni a uno o due passi di distanza; Win32 e Win64 del Delphi danno gli stessi bit). Per una puntiforme non si confrontano vertici e facce (scatola contro poliedro).
  Il harness delle ombre costruisce ora i piani della luce con i veri `R_SetLightFrustum` e `R_LocalPlaneToGlobal`:
  nei golden cambiano solo i bit di `CULLBITS` di `room_inside` e `two_cubes` (il bit 1, piano -y, ora e' il bit 2),
  perche' l'ordine dei piani delle puntiformi era quello della scatola (-x, +x, -y, ...), non quello dell'originale.
- **Luci nelle stanze** (`DelphiDoom.Tests.D3Render.LightVolumes`, 5): una proiettata sul muro tra le stanze 0 e 1 sta
  in entrambe e una nel mezzo della 2 solo li'; la vista dalla stanza la vede; una luce di nebbia (opaca a 100 unita')
  chiude il portale a 242 unita' dall'occhio e non da vicino, e lo riapre quando sparisce; il poliedro di una
  proiettata ha 24 vertici dentro i suoi piani. Attesi ricavati a mano.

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
- **`Present` del gioco in `Doom3 -headless`** (quinta fetta; la sonda della quarta non c'e' piu'): su `mars_city1`
  dopo 600 fotogrammi il gioco ha nel mondo 459 luci puntiformi (258 con prelight), 6 proiettate (tutte in qualche
  area), 420 modelli del `.proc` e 64 MD5 posati dall'animator (562 entita' hanno un modello senza modello di rendering
  qui: LWO/ASE e altri); 8 viste dall'occhio del giocatore: 337 superfici ambiente, 54 luci (2 proiettate), 463
  superfici di luce tutte con i triangoli (81105 indici; 4 di proiettate), 48 ombre tutte con volume (26 turbo, 22
  prelight, 19 di MD5, 2 di proiettate), 482 interazioni. Senza le proiettate (prova a mano) sono esattamente i numeri
  della sonda: 52 luci, 459 superfici di luce, 80193 indici, 46 ombre (24 turbo, 22 prelight, 17 di MD5), 453
  interazioni; il resto del riepilogo non cambia (2055 entita', 1 avviso, 112 emettitori). Invarianti, non un oracolo.
- **Geometria su mars_city1 vero**: un secondo mondo con `TD3RenderModelFactory.CreateSurfaceCleanup`, nelle 8
  direzioni: 1360 superfici di luce (2170 senza geometria; 1203 e 1999 prima dei lati posteriori) con 52776 dei 156015 indici delle loro superfici, 90
  ombre (273 senza geometria): 18 volumi turbo, tutti chiusi per posizione, 0 statici, 72 prelight con il volume del
  file; 929 interazioni come senza geometria; 1 modello d'area su 56 e' largo oltre 3000 unita' (percorso statico),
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
  vista (16 disegnate, 19 solo per le ombre), 148 superfici ambiente (132 prima dei lati posteriori), 32 luci, 929
  interazioni (il 945 scritto prima era vecchio: il codice della settima fetta da' gia' 929, verificato); chiudendo il portale 51 restano 2 aree, 29 entita' (13 e 16), 98 superfici (84), 30 luci. Nelle 8 direzioni 71 entita' non-area disegnate e 31
  loro ombre con rettangolo, tutte dentro il rettangolo della loro luce (il ramo dei modelli non statici:
  `CullInteractionByViewFrustum`, `FloodFrustumAreas`, `CalcInteractionScissorRectangle`). Ordinamento non
  decrescente, ogni superficie di un'entita' con rettangolo, ogni luce del frontend trovata dal flusso, nessuna ombra
  per una luce senza superfici illuminate, stesso ordine di disegno due volte; l'uscita stampata e' identica a Win32 e
  Win64. Nessun oracolo C++ del frontend intero: invarianti e valori osservati.

## Particelle (2026-12-19)

I modelli `.prt` (`idRenderModelPrt`) arrivano al mondo per nome: `FindProcModel` chiede alle strategie
`ID3RenderModelResolver` aggiunte con `ID3RenderModelResolution` (il programma `Doom3` aggiunge
`TD3ParticleFactory.CreateModelResolver`). Il modello e' continuo e si fa per la vista (`ID3ViewDynamicRenderModel`:
tempo e assi della vista): `TD3ParticleRenderModel` -> `TD3ParticleSnapshotModel` (una superficie per stadio) ->
`TD3ParticleTriSurface` (quadrati, indici, colori e coordinate per il backend; `ID3ParticleSurface`). Parita' sul vero
`Model_prt.cpp` e `DeclParticle.cpp` con `Tools\Verifica\255\Build-Harness-Particle.ps1` (scenari in
`Tests\Data\D3Render\particle`, e mars_city1 a richiesta). Dettagli, numeri e cosa non c'e': `CLAUDE.md`, sezione
"Particelle".

## Il modello `_BEAM` (2026-12-27)

`FindProcModel('_beam')` (in ogni maiuscola) da' il modello dei raggi del gestore del C++ (`idRenderModelBeam`):
`TD3BeamRenderModel` (continuo, per la vista) -> `TD3BeamSnapshotModel` (una superficie con `_default`, che la skin
dell'entita' rimappa) -> `TD3BeamTriSurface` (il quadrato rivolto all'occhio, dall'origine al punto finale dei parametri
8-10, largo il parametro 11). I limiti di un'entita' vengono dai suoi parametri (`ID3EntityBoundsRenderModel`). Lo usano
i raggi del BFG di `IdTech4\D3Game`. Unit GPL v3 (`BeamModel`, `BeamSnapshot`, `BeamTriSurface`), contratto GPL v2.
Dettagli: `CLAUDE.md`, sezione "Il modello `_BEAM`".

## Licenza

Le unit derivate da `RenderWorld*.cpp`, `tr_main.cpp`, `tr_light.cpp`, `tr_lightrun.cpp`, `Interaction.cpp`,
`Model_md5.cpp`, `tr_polytope.cpp`, `RenderWorld_portals.cpp` (`LightProjection`, `LightPolytope`, `PortalFog`,
`LightPortalFlow`), `draw_common.cpp`/`draw_arb2.cpp` (`DrawViewPlan`, `DrawPass.Types`), `SkinRemap` e
`RenderSystem.cpp` (`RenderCrops`, ottava fetta) sono
**GPL v3 o successiva con gli Additional Terms** di `Reference\doom3\COPYING.txt` (decisione in
`docs\LICENZE.md`), come `DeformedSurface` (da `Model_md5.cpp`/`tr_trisurf.cpp`); le interfacce `*.Intf`, `FixedMaterial`, `DefaultMaterials`, `DeclMaterials`, `SurfaceModel`,
`ProcShadowModel`, i test e `Tools\Verifica\255\sort_offset.c` sono GPL v2 o successiva; `Factory` e `ModelFactory`
sono GPL v3 perche' collegano le unit derivate.
