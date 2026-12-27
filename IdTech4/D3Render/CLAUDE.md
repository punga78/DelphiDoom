# IdTech4\D3Render — note per Claude

Mondo di rendering di Doom 3 e frontend del renderer senza OpenGL (issue #255, fase 8, dalla prima all'ottava fetta). Descrizione, classi, differenze dal C++ e
prove: [README.md](README.md). Chiamanti: `IdTech4\D3Game` (`TD3GameServices.RenderWorld`, `TD3MapRunner`, porte e
mover), creato da `TD3GameComposition`.

## Regole che costano

- **Ordini che fanno parte della parita'**: i portali vanno in **testa** alla lista di ciascuna delle due aree (ordine
  inverso del file: `GetPortal` e il flusso della vista lo seguono); un'entita' va in **coda** alla lista dell'area,
  una luce in **testa**; i primi handle delle entita' sono i modelli `_areaN`, messi direttamente nella loro area; un
  handle libero si riusa (`FindNull`). `SetPortalState` rifa' il flood da `portals[1]->intoArea`, cioe' dalla prima
  area del portale.
- **Lato del portale**: `portals[0]` sta nella lista della prima area del file (l'area positiva), porta nella seconda e
  ha il winding come letto; `portals[1]` ha il winding rovesciato. Il piano e' `idWinding::GetPlane` (parita' bit per
  bit col golden del MapFile): la vista deve stare sul lato positivo per attraversare.
- **Piani della vista**: `frustum[0]` (`xs*avanti + xc*sinistra`, girato) e' il lato **destro**, `frustum[1]` il
  sinistro, `frustum[2]` il **basso**, `frustum[3]` l'alto, `frustum[4]` il piano vicino; il lato positivo e' fuori.
  Un bordo che sta esattamente su un piano (spigolo a 45 gradi) dipende dall'ultimo bit: i test non lo affermano.
- **Proprieta'**: il mondo e' contato (tutti i contratti sono lo stesso oggetto); possiede albero, grafo, riferimenti,
  liste delle definizioni (che liberano le definizioni) e il cercatore della vista. `FreeWorld` libera prima le
  definizioni, poi riferimenti, grafo e albero. `PortalGraph` possiede i portali; `PortalFlood` e `ViewFinder` non
  possiedono nulla. Una `TList` con `nil` al posto delle definizioni libere: non `TObjectList` (assegnare `nil` a una
  voce la libererebbe).
- **Contatore della vista**: `TD3AreaTree` ha il suo (`viewCount` delle aree e `tr.viewCount` solo per le spinte);
  il flusso della vista segna le aree raggiunte in un array suo. Nessun globale.
- I metodi dei contratti di `TD3RenderWorld` sono `protected` (si raggiungono dalle interfacce, documentate li').

## Frontend (seconda fetta, #255)

- **Ordini del C++ che il frontend conserva** (fanno l'ordine di disegno e delle liste): le entita' e le luci della
  vista sono messe in **testa** alle loro liste (`TD3FrontendView` le tiene in ordine di aggiunta e le percorre
  dall'ultima: `EntityAt(0)` e' la testa); le entita' aggiunte per le ombre da `CreateLightDefInteractions` vengono
  quindi percorse per prime; le aree di una luce si visitano dall'ultima (i riferimenti del proprietario sono in
  testa); un'interazione nuova va in testa alle due catene, una vuota in coda e `R_AddModelSurfaces` si ferma alla
  prima vuota (salvando `EntityNext` prima di `AddActiveInteraction`, che puo' svuotarla); `R_LinkLightSurf` collega
  in testa (le liste di `TD3ViewLight` sono in ordine di aggiunta, `ToScene` le rovescia).
- **`sort`**: `TD3RenderState.NextSort` = `Single(sort del materiale + sortOffset)`, poi `sortOffset` cresce di
  `0.000001` in singola precisione a ogni passo (mai `indice * 1e-6`): il golden di `sort_offset.c` lo prova bit per
  bit. L'ordinamento e' stabile (dichiarato: il `qsort` dell'originale no).
- **Chiavi dei dizionari che sono record**: niente buchi di allineamento (il confronto predefinito guarda tutti i
  byte): a 64 bit `(Pointer, Integer)` ha 4 byte di riempimento sporchi e la chiave non si ritrova mai. Si usa
  `NativeInt` (`TD3FrontendView.TSurfaceKey`); il bug si vede solo a Win64.
- **Proprieta'**: il mondo possiede `TD3RenderState` (dura tra un caricamento e l'altro) e, per ogni mappa, tabella
  delle interazioni, `TD3DynamicModels`, `TD3FrustumAreaFlood`, `TD3InteractionBuilder` e `TD3RenderFrontend`;
  `FreeWorld` libera prima frontend e costruttori, poi luci ed entita' (che liberano le loro interazioni), poi la
  tabella. Le interazioni sono della tabella; viste, entita' e luci di vista sono di `TD3FrontendView` (una per
  `RenderScene`). Il materiale di una luce e i modelli sono interfacce contate.
- **Invalidazione**: `UpdateEntityDef` (salvo la sola callback con gli stessi limiti, che libera solo le superfici
  delle interazioni e il modello dinamico) e `FreeEntityDef` liberano le interazioni dell'entita'; `UpdateLightDef`
  con una forma diversa e `FreeLightDef` quelle della luce. Un test lo prova con `NumInteractions`.
- **Materiali**: `TD3RenderFactory.CreateWorld` senza materiali usa `TD3DefaultMaterials` (tutto opaco, illuminato,
  fa ombra, le luci aggiungono sempre luce); con `CreateDeclMaterials(Decls)` i flag vengono da `IdTech4\Decl` e
  `AddsLight` valuta i registri al tempo della vista. `TD3RenderFactory` usa `Decl`, non `Framework\Formati\Models`: i modelli
  MD5 si fanno con `TD3RenderModelFactory` (chi usa solo il mondo, come `D3Game`, non ne ha bisogno).

## Geometria (terza fetta, #255)

- **Due modi, scelti dai dati**: una superficie con i triangoli (`ID3RenderModelGeometry.SurfaceGeometry` non nil) ha
  la superficie di luce di `R_CreateLightTris` e il volume di `R_CreateShadowVolume`, e resta fuori dalle liste quando
  non ne ha; una superficie senza (finti dei test, `TD3SurfaceModel`, MD5 posati) resta alla decisione della seconda
  fetta. I 73 test di prima non cambiano.
- **La pulizia e' una strategia** (`ID3SurfaceCleanup`): il mondo e `TD3RenderFactory` non usano `Framework\Models`
  (`Tests.D3Game` non ha quel percorso); `TD3RenderModelFactory.CreateSurfaceCleanup` la da' e
  `TD3RenderFactory.CreateWorld(..., Cleanup)` la passa ai modelli del `.proc`, che puliscono una superficie alla
  prima richiesta. Senza strategia: niente geometria. Il `-headless` di `Doom3` la passa a `D3Game` (quarta fetta).
- **Il facing e' condiviso**: `TD3Interaction.TSurface.CullInfo` resta finche' la superficie di luce e' differita; il
  volume turbo (con `r_useShadowProjectedCull` 1) segna come "rivolte" le facce fuori dalla luce e la superficie di
  luce fatta dopo le vede cosi', come nell'originale. Il golden `DEFERRED`/`LIGHTAFTER` lo prova.
- **Volume turbo predefinito** = quello del vertex program (`TD3TurboShadowKind.VertexProgram`, il gioco vero con
  ARB2): nessun vertice proprio, indici sui vertici della superficie raddoppiati (2i con W 1, 2i+1 proiettato); i
  tappi usano `indexes`, i bordi `silEdges`. La variante CPU (`R_CreateTurboShadowVolume`) usa `silIndexes` e ha i suoi
  vertici. Il percorso statico (modelli larghi oltre 3000) e' `TD3ShadowVolumeBuilder` (buffer suoi, posseduti dal
  costruttore delle interazioni) con i frustum di `R_MakeShadowFrustums`, calcolati da `TD3RenderLightLocal.Derive`.
- **Limiti delle ombre**: vuoti anche nell'originale per tutti i volumi del frontend (solo il prelight li ha); la
  vecchia nota che diceva il contrario era sbagliata.
- **Parita'**: `Tools\Verifica\255\Build-Harness-Shadow.ps1` (codice vero tagliato al momento, idlib della ricetta
  108, cartelle `%TEMP%\dd255shadow*`) rifa' i golden di `Tests\Data\D3Render\shadow`; zero differenze a Win32 e
  Win64 (float entro 4 ULP). I dati non devono avere punti entro 0.1 dai piani della luce (x87 contro SSE); tutte le
  righe `EDGE` e tutte le quad di silhouette dei volumi si confrontano come insiemi (`qsort` non stabile nel C++);
  `R_DuplicateMirroredVertexes` non e' coperto dal harness (scenari senza polarita' miste).
- **`noSelfShadow` dell'entita'** non e' nei parametri: `includeBackFaces` usa `LightEffectsBackSides` della luce,
  `ReceivesLightingOnBackSides` del materiale (nuovi campi di `TD3MaterialInfo`) e `noShadow`.

## MD5, lati posteriori e gioco (quarta fetta, #255)

- **Il deform info si fa sulla posa di riferimento, una volta** (`ParseMesh`): `silIndexes` e `silEdges` restano quelli
  del riferimento per ogni posa e i triangoli degeneri restano (`R_BuildDeformInfo` non li toglie). **Non passare la
  posa da `ID3SurfaceCleanup`**: rifarebbe silhouette e bordi sulle posizioni posate e divergerebbe (lo scenario
  `md5_split` del harness lo distingue). `TD3DeformedSurface` e' la sola strada (la usano il modello e il test di
  parita'). `perfectHull` di una posa e' falso (`UpdateSurface` non lo copia).
- **Lati posteriori**: la copia rovesciata va **in coda**, dopo tutte le superfici del file e nel loro ordine, con i
  vertici condivisi e gli indici scambiati (0 e 1 di ogni triangolo) **prima** della pulizia. Si fanno in entrambi i
  modi (anche senza pulizia: altrimenti i due mondi del test di mars_city1 avrebbero superfici ambiente diverse) quando
  il mondo ha i materiali; il mondo chiede i materiali delle superfici al caricamento.
- **Gioco**: `TD3GameComposition` crea il mondo con i materiali delle dichiarazioni (`RenderMaterials`) e con la
  pulizia che riceve (nil nei test: nessun golden cambia); `Doom3` (`TD3EngineSteps`) da'
  `TD3RenderModelFactory.CreateSurfaceCleanup(nil)` (i `DWarning` dei bordi tacciono: `developer` non collegato).
  Dalla quinta fetta il gioco presenta entita' e luci (sotto); la sonda `TD3RenderProbe` non c'e' piu'.

## Luci proiettate, nebbia e `Present` (quinta fetta, #255)

- **Piani di ogni luce da `R_SetLightFrustum`**, in mondo con `R_LocalPlaneToGlobal`: per una puntiforme l'ordine e'
  -x, -y, +x, +y, -z, +z (non quello della scatola). L'indice del piano e' il bit dei cull bits e l'ordine di taglio
  di `R_ChopWinding`: cambiarlo sposta i bit dei golden delle ombre (lo ha fatto: `CULLBITS` di `room_inside` e
  `two_cubes`). `FACE_CORNERS` segue lo stesso ordine (winding i sul piano i).
- **Una puntiforme tiene la scatola** per vertici (8 spigoli), facce e limiti; una proiettata ha `R_PolytopeSurface`
  (`TD3LightPolytope`: vertici di ogni faccia di seguito, ventaglio di triangoli, faccia degenere nil). Chi legge
  `FrustumWindings` controlla `Assigned` (`CullLightByPortals`, `ClippedLightScissorRectangle`). `R_CreateLightRefs`
  spinge `FrustumVerts` nell'albero (errore oltre 40, come l'originale).
- **Rumore del poliedro**: `BaseForPlane` parte da un winding grande come il mondo; le intersezioni hanno la precisione
  di un float fino a 2^18 (passo 1/32) e il C++ (bcc32c) e il Delphi (uguale a Win32 e Win64) arrotondano a uno o due
  passi: il test di parita' confronta vertici, facce e limiti entro 1/16 di unita', tutto il resto (aree, rettangoli,
  nebbia) uguale.
  Non mettere punti dei dati dei test vicini ai piani dei nodi o a meta' pixel.
- **Rettangolo di una proiettata**: i vertici del poliedro proiettati; se uno ha `w` del clip <= 1 si passa alle facce
  posteriori tagliate dai 5 piani della vista (`r_useClippedLightScissors` 1). Ha bisogno di `TD3ViewSetup`
  (`CalcLightScissorRectangle(Luce, Setup, ViewFrustum)`).
- **Nebbia**: `TD3PortalFog` (del mondo, creato con il grafo, liberato **dopo** le luci, che gli restituiscono i loro
  portali) tiene la luce di nebbia di ogni portale doppio; `TD3LightDefList.Fog` e `TD3ViewFinder`/`TD3PortalFlood`
  lo ricevono (nil: nessun portale nella nebbia). La densita' e' `ID3RenderFogMaterial.FogAlpha` (`TD3DeclMaterial` la
  valuta dal registro alfa dello stadio 0); senza l'interfaccia vale 1 (distanza 500). `MF_NOPORTALFOG` e' in
  `TD3MaterialInfo.NoPortalFog`.
- **Parita'**: `Tools\Verifica\255\Build-Harness-Light.ps1` (cartelle `%TEMP%\dd255light*`; circa 3 minuti; `-NoBuild`
  rifa solo i golden), 5 scenari in `Tests\Data\D3Render\light`. Il driver ridefinisce `declManager` con una macro (le
  stub del 108 hanno il loro) e ha finti di luce, mondo, vista e materiale con i soli membri letti dal codice vero.
- **`Present`** (`IdTech4\D3Game`, `TD3RenderPresenter`): vedi `IdTech4\D3Game\CLAUDE.md`, ondata della quinta fetta.

## Flusso delle luci, passate di disegno, skin (sesta fetta, #255)

- **`FlowLightThroughPortals`** (`TD3LightPortalFlow`, del mondo, creato con grafo e riferimenti, liberato dopo le
  luci): solo per le luci con `PrelightModel` e un materiale che fa ombra, dopo il controllo dei 40 vertici, come
  `R_CreateLightRefs`. **Non** e' il flusso della vista: niente stato dei portali (una porta chiusa non ferma la luce),
  niente nebbia, niente piano del portale nella pila; ogni portale si taglia con la pila e poi **di nuovo** con i 6
  piani della luce (la radice). **Ogni visita aggiunge un riferimento**: un'area raggiunta da due catene di portali ne
  ha due (`LightAreas` li da' entrambi; `RemoveLightRefs`, le interazioni e la vista li tollerano). Origine fuori da
  ogni area: nessun riferimento. Una luce che si muove perde il prelight (`LightHasMoved`) e torna al poliedro.
- **`r_useLightPortalFlow`** e' `ID3RenderSettings` (vale per le luci aggiunte o cambiate dopo); predefinito acceso.
- **Parita'**: `Build-Harness-Light.ps1` compila anche i veri `FloodLightThroughArea_r`, `FlowLightThroughPortals`,
  `ParseInterAreaPortals`, `ParseNodes` e `portalStack_t`; il driver legge un `.proc` (`proc <file>`) e piu' luci
  (`light`, `prelight`, `casts`). Le 5 golden della quinta fetta sono rimaste identiche. Scenario `lightflow\ring`
  (quattro stanze ad anello, 9 luci), interi uguali. **mars_city1**, solo a richiesta: con
  `DD_D3RENDER_FLOW_FOLDER=<cartella>` (fuori dal repository: contiene il `.proc` commerciale) il test
  `MarsCityFrontend` vi scrive `mars_city1.scn` e `.proc`, lo script (`-External`, predefinito la stessa variabile)
  scrive il golden accanto, il test lo confronta al giro dopo: **1558 righe uguali a Win32 e Win64**. Senza la
  variabile il test stampa solo i conteggi prima e dopo. Cancellare la cartella dopo la prova.
  Trappole del driver: l'idlib vuole `Swap_Init`, `idStr::InitMemory` e `idLib::common` prima del lexer (senza:
  violazione di accesso in `LoadMemory`), e vieta `strncmp` (macro `use_idStr_Cmpn`).
- **Passate di disegno** (`TD3DrawViewPlan`, tipi in `DrawPass.Types`): l'ordine di `RB_STD_DrawView` con ARB2 e
  `r_useShadowVertexProgram` (riempimento della profondita', per ogni luce normale con superfici illuminate: stencil
  se ha ombre, ombre globali, interazioni locali, ombre locali, interazioni globali, traslucide; scala della luce;
  passate degli shader fino al primo `sort` >= 100; **nebbia e fusione** nell'ordine della vista, anche senza
  superfici; il resto del post processo). Le luci di nebbia e fusione **hanno** le loro superfici di luce (come
  nell'originale `CreateInteraction` non le distingue): le disegnano `RB_FogPass`/`RB_BlendLight` con le liste
  globale e locale. Decisioni per superficie (`SuppressInSubview`, stadi, xray, `r_skip*`) restano al backend.
- **Skin** (`TD3SkinRemap`, `R_RemapShaderBySkin`): mai su un materiale non disegnato; `CustomShader` vince, e una
  superficie con deform diventa nil; poi `CustomSkin` attraverso `ID3RenderSkins` (lo implementa `TD3DeclMaterials`
  con `idDeclSkin` di `IdTech4\Decl`; i materiali senza l'interfaccia non hanno skin). Un risultato nil salta la
  superficie in `R_AddAmbientDrawsurfs` e in `CreateInteraction`. `UpdateEntityDef` confronta anche skin e shader.
  Il gioco presenta la chiave `skin` (non la skin predefinita della `modelDef`, ne' `customShader`).
- Decalcomanie e overlay: fatti nella settima fetta (sotto).

## Decalcomanie, overlay, gui e sottoviste (settima fetta, #255)

- **Catena, non coda circolare**: in Doom 3 (non BFG) le decalcomanie di un'entita' sono una **catena** di blocchi
  `idRenderModelDecal` da 40 vertici e 60 indici (limiti stretti: `<`). Un blocco senza materiale prende il primo
  winding; un winding che non entra, o di un altro materiale, scende la catena e un blocco nuovo va **in coda**.
  `TD3RenderModelDecal` non possiede il successivo: `FreeChain` libera la catena, `RemoveFadedDecals` (ricorsiva,
  dalla coda) libera i blocchi vuoti o senza materiale. La testa si crea **prima** di `CreateDecal`: una testa vuota
  resta fino a `RemoveFadedDecals` (`DecalStats.Blocks` la conta).
- **Bit di cull**: `DecalPointCull`/`OverlayPointCull` usano il **bit di segno** (`FLOATSIGNBITSET`): -0 conta come
  negativo. I bit delle decalcomanie sono poi invertiti (`xor $3F`). Costanti `0.99f` e `-0.1f` come `Single` tipizzate
  (un letterale `Extended` confronta diverso).
- **`textureAxis`**: la normale e' `temp * (1 / len)` con la lunghezza **prima** di normalizzare (la scala da' s e t
  da 0 a 1): non "correggere".
- **Colori**: `FtoiFast` (arrotonda al pari, `fistp`; `TIdMath.FtoiFast` = `Round`) del prodotto gia' in `Single`
  (il parametro `float` del C++ lo arrotonda). Il harness patcha `FtoiFast` a `rintf` (l'asm MSVC non passa da bcc32c).
  `MakeDrawSurf` **cambia i colori nel blocco** (come `AddDecalDrawSurf`): l'ordine delle chiamate conta.
- **Piani delle facce**: il C++ salta i triangoli girati solo se `facePlanesCalculated`; i `.proc` puliti li hanno
  (`R_DeriveTangents`), gli MD5 no (`R_DeriveUnsmoothedTangents` non li fa). Qui `ID3TriSurface.FacePlanes` li da'
  sempre (`R_DeriveFacePlanes`): **differenza dichiarata** per le superfici senza piani nel C++ (e i piani di
  `DeriveTangents` possono differire nell'ultimo bit da quelli di `DeriveTriPlanes`).
- **`ProjectDecalOntoWorld` non ricorda le entita' fatte**: un'entita' in due delle aree toccate prende la
  decalcomania due volte (conservato, provato dal test `DovrebbeProiettareDueVolteSuUnEntitaInDueAree`). Ignora i
  modelli dinamici e con callback; il `customShader` che non permette overlay salta l'entita' (solo li'), altrimenti
  `Force`.
- **Vita**: `UpdateEntityDef` con lo **stesso modello** tiene decalcomanie e overlay (`keepDecals`); un modello
  diverso, `FreeEntityDef` e `RemoveDecals` li liberano. `R_FreeEntityDefFadedDecals` e' in `AddAreaEntityRefs` di
  `TD3ViewFinder`, per ogni riferimento di ogni area visitata, prima della soppressione e del culling (anche
  `FindView` lo fa, come l'originale).
- **Overlay**: `TD3RenderModelOverlay` (della definizione) lavora sulla **istantanea senza overlay**
  (`NumBaseSurfaces`: `ID3OverlaidModel.BaseModel`); `TD3DynamicModels` decora l'istantanea con `TD3OverlaidModel`
  (le superfici dell'istantanea, poi una per materiale, id `-1 - k`) **senza cambiarla**. Come nel C++ un overlay
  creato dopo che l'istantanea esiste si vede solo quando l'istantanea si rifa (entita' aggiornata). L'id di superficie
  e' il suo indice (`overlaySurface_t.surfaceId`).
- **Disegno**: le superfici delle decalcomanie vanno **dopo** tutte le superfici dell'entita' (consumano `NextSort`
  dopo di loro), con il `sort` del loro materiale; `TD3DrawSurf.IsDecal`, `DecalVerts` (xyz, st, colore), `DecalIndexes`,
  `SurfaceIndex` = numero del blocco. Le superfici ambiente portano ora `Ambient` (i triangoli) quando il modello li ha.
- **Gui**: in `AddDrawSurf` (anche per le decalcomanie): la gui dell'entita' `EntityGui - 1` (`TD3RenderEntityParms.Guis`,
  per nome), altrimenti quella globale del materiale; poi `R_PreciseCullSurface` (`TD3PreciseCull`). Il punto va al mondo
  e poi nella vista (l'originale moltiplica prima le matrici: differenza di arrotondamento). **Un solo triangolo girato
  scarta tutta la superficie** (l'originale ritorna al primo). Senza triangoli la gui resta con limiti vuoti.
  `TD3SceneResult.GuiSurfaces` nell'ordine di `R_AddDrawSurf`; nulla si disegna.
- **Sottoviste**: `TD3SubviewPlanner.Plan` dopo l'ordinamento (`R_GenerateSubViews`): cull preciso, scissor ritagliato
  (`Expand`, intersezione con quello della vista), poi il tipo: `SS_SUBVIEW` = specchio della superficie
  (`R_MirrorViewBySurface`: occhio e assi riflessi, piano di taglio, `initialViewAreaOrigin` a 16 unita' dal centro);
  altrimenti per stadio (`TD3MaterialInfo.SubviewStages`) remoto, specchio o xray, ogni stadio **una volta per
  fotogramma** (`dynamicFrameCount`). Il remoto non ha la camera (`remoteRenderView` non e' nei parametri: `HasView`
  falso). Il comando di disegno di ogni sottovista con una vista e' una passata `SubviewView` in testa al piano
  (`TD3DrawViewPlan`, `SubviewIndex`); le gui non sono passate (servono `idUserInterface` e `R_RenderGuiSurf`). Le viste delle
  sottoviste: ottava fetta (sotto).
- **Parita'**: `Tools\Verifica\255\Build-Harness-Decal.ps1` (+ `harness_decal.cpp`; cartelle `%TEMP%\dd255decal*`,
  circa 3 minuti, `-NoBuild` rifa solo i golden) compila **interi** `ModelDecal.h/.cpp` e `ModelOverlay.h/.cpp` veri
  (con `#define private public` per stampare `vertDepthFade`, `indexStartTime`, `materials`), `R_BoundTriSurf`,
  `R_DeriveFacePlanes` e le funzioni di `tr_main.cpp` per i piani; finti di modello statico, materiale, vista e
  `R_AddDrawSurf` (che copia i triangoli). 4 scenari in `Tests\Data\D3Render\decal` (muro con rampa nei piani di
  dissolvenza, triangolo girato, griglia che riempie due blocchi, due materiali, due tempi, disegno prima, durante e
  dopo la dissolvenza, `RemoveFadedDecals` con compattazione; proiezione da un punto e forzata, winding di tre punti;
  cubo di un'entita' girata; overlay su un cubo con superficie fuori dagli assi, superficie senza overlay, due pose,
  piu' di 16 superfici). **Zero differenze a Win32 e Win64**: interi e colori uguali, float entro 4 ULP o 1e-6.
- **Licenza**: `Decal.Types`, `DecalProjection`, `RenderModelDecal`, `RenderModelOverlay`, `DecalProjector`,
  `PreciseCull`, `SubviewPlanner` e `Framework\Matematica\Geometry\DelphiDoom.Geometry.TexturedWinding` derivano dal
  sorgente di Doom 3 (GPL v3 o successiva con gli Additional Terms); `DecalMaterial.Intf`, `Decals.Intf`,
  `OverlaidModel(.Intf)`, `Geometry.TexturedPoint`, i test e `harness_decal.cpp` sono GPL v2 o successiva.

## Il gioco che proietta, viste delle sottoviste (ottava fetta, #255)

- **Un fotogramma, piu' viste**: `RenderScene` = `BeginFrame` (una volta) + `RenderViewDef` (`R_RenderView`:
  `BeginView`, `sortOffset` 0, ..., `MakeResult`, poi `GenerateSubviews`). Le viste delle sottoviste si fanno **dopo**
  che il risultato della vista padre e' pronto (come il C++: `R_GenerateSubViews` viene dopo l'ordinamento perche'
  cambia `tr.viewCount`); i campi per vista (finder, costruttore delle interazioni) si possono quindi riusare. Le gui
  sono ora di `TD3FrontendView` (prima un campo del frontend, che una vista annidata avrebbe svuotato).
  `isMirror` della vista principale viene dagli assi (`RenderWorld.cpp`: `cross(left, up) . forward <= 0`).
- **Ricorsione e limite**: il limite del C++ e' la catena `superView` (una superficie gia' attraversata non fa
  sottoviste: chiave entita', superficie, decalcomania; `TD3SubviewPlanner.Plan(..., AChain)`) piu', per gli stadi,
  `MAX_RENDER_CROPS` (otto crop spinti, il nono e' `ED3RenderException`: `TD3RenderCrops`, del frontend). Nessun
  contatore di profondita' esplicito, come l'originale.
- **`dynamicFrameCount` per stadio** sta in `TD3RenderState` (chiave `materiale#indice dello stadio`) ed e' segnato
  **dopo** la vista dello stadio: una vista figlia rifa' lo stesso stadio per un'altra superficie (provato), due
  superfici nella stessa vista no. Un remoto senza `remoteRenderView` non segna lo stadio.
- **Viste**: specchio di superficie (`SS_SUBVIEW`) = vista del padre con occhio e assi riflessi, `viewID` 0,
  `isMirror` = non quello del padre, piano di taglio, scissor della superficie, stesso viewport; stadio `mirror` =
  lo stesso con il viewport del crop e lo scissor intero; `remote` = `renderView` della camera (occhio, assi, fov,
  tempo, `InitialViewAreaOrigin` = occhio) sul resto della vista padre (piano di taglio e xray compresi, come la copia
  `*tr.viewDef`), `isMirror` falso; `xray` = copia della vista con `IsXraySubview`, `isMirror` sempre falso
  (l'originale fa lo xor del flag con se stesso). Crop: `RenderViewToViewport` e `CropRenderSize` (potenza di due
  inferiore, dimezzata finche' entra nella finestra; finestra = viewport della vista principale, headless).
- **`xrayIndex`** (`TD3RenderEntityParms.XrayIndex`, confrontato in `SameParms`): 1 fuori dalle viste xray, 2 fuori
  dalle altre; in una vista xray solo le entita' con 2 aggiungono le interazioni.
- **`remoteRenderView`**: `HasRemoteView`/`RemoteView` dei parametri; `SameParms` confronta solo `HasRemoteView`
  (l'originale confronta il puntatore, che resta lo stesso mentre la camera si muove) e `UpdateEntityDef` copia la
  vista anche quando il resto e' uguale. Il gioco la presenta per le entita' con `cameraTarget` (`IdTech4\D3Game`).
- **Risultato**: `TD3SceneResult.SubviewScenes` (albero: ogni scena ha le sue), `Subviews[i].SceneIndex` (-1 se nessuna
  vista: remoto senza camera, stadio gia' fatto nel fotogramma, viewport vuoto), `RenderView` (la vista con scissor,
  flag e piano di taglio); `TD3DrawViewPlan` mette una passata `SubviewView` per ogni richiesta con `SceneIndex` >= 0.
  `TD3MaterialInfo.SubviewStages` e' ora `TArray<TD3SubviewStage>` (tipo, indice dello stadio, dimensione
  dell'immagine di `remoteRenderMap`/`mirrorRenderMap`/`xrayRenderMap`; 0 = la dimensione del crop corrente).
- **Il gioco che proietta** e i suoi numeri: `IdTech4\D3Game\CLAUDE.md` (ottava fetta). Su mars_city1 il test
  `MarsCityFrontend` usa ora la geometria del gioco (`TD3DecalWinding`, che il progetto dei test compila dal suo
  percorso). In `Doom3 -headless` il gioco non proietta nulla in 600 fotogrammi (nessun `func_fx` con decalcomania
  parte, nessun `func_splat` nella mappa).
- **Non portato**: `CaptureRenderToImage` e le immagini degli stadi (backend), `r_subviewOnly`, `r_skipSubviews`, il
  `globalMaterial` e gli `shaderParms` della vista remota, la mira a un `target_null` di `Event_UpdateCameraTarget`.
- **Licenza**: `RenderCrops` (da `RenderSystem.cpp`) GPL v3 o successiva con gli Additional Terms; i test GPL v2 o
  successiva.

## Registri delle superfici e delle luci, tangenti degli MD5 (nona fetta, #255)

- **Ogni superficie ha i suoi registri** (`TD3DrawSurf.ShaderRegisters`): `R_AddDrawSurf` per le superfici ambiente e
  le decalcomanie (parametri dell'entita', o quelli del suo `referenceShader`), `R_LinkLightSurf` per le superfici di
  luce (parametri dell'entita'), `R_AddLightSurfaces` per la luce (`TD3SceneLight.ShaderRegisters`, con i colori sotto
  0.001 degli stadi provati messi a 0, fino al primo che aggiunge luce, come il C++ che li lascia cosi' in
  `vLight->shaderRegisters`). Il materiale risponde con `ID3RenderMaterialRegisters` (`MaterialRegisters.Intf`,
  implementata da `TD3DeclMaterial`; un materiale senza l'interfaccia, come i finti e i fissi, da' registri vuoti e la
  luce passa per `AddsLight` come prima). Nessun registro e' costante: `registersAreConstant` non e' mai vero nel C++.
- **Ingressi**: il tempo e' `TD3ViewSetup.FloatTime` = `renderView.time * 0.001f` in singola precisione (prima la prova
  della luce usava un `0.001` esteso: vale anche li' ora); i globali sono `TD3RenderView.ShaderParms` (nuovo, zeri di
  default: il gioco non ne presenta); l'ampiezza del suono e' 0 (nessun emettitore nel mondo); i gruppi di tempo
  (`timeGroup`) non sono portati. `TD3RenderEntityParms.ReferenceShader` (nome, nuovo, confrontato in `SameParms`): i
  parametri 0, 1 e 2 diventano i colori dello stadio 0 del materiale di riferimento (solo tre, come il C++; senza
  stadi i parametri restano). Il gioco non presenta ancora `referenceShader`.
- **Tangenti degli MD5** (nona fetta): un MD5 posato e' un `TD3DeformedTriSurface` (`DeformedTriSurface`, GPL v3), che
  oltre a `ID3TriSurface` da' `ID3SurfaceVertexes.DrawVerts` (`SurfaceVertexes.Intf`): coordinate di texture della
  mesh, posizioni della posa, cucitura replicata, poi `R_DeriveTangents` con `TStaticTangentDeriver` di
  `Framework\Formati\Models` (normali sommate sui vertici doppi, o triangolo dominante di ogni vertice), **alla prima
  richiesta** e poi tenuti (il C++ le fa in `R_CreateAmbientCache` se la superficie e' illuminata). Il deform info ha
  i triangoli dominanti quando il materiale ha `UseUnsmoothedTangents` (`TD3MaterialInfo.UseUnsmoothedTangents`, nuovo).
  **Parita'**: `Build-Harness-Shadow.ps1` compila anche i veri `R_DeriveTangents`, `R_DeriveUnsmoothedTangents`,
  `R_BuildDominantTris` (con le due `#define` in testa a `tr_trisurf.cpp`: senza `DERIVE_UNSMOOTHED_BITANGENT` il
  bitangente del harness era scalato di 1/lunghezza, un difetto **del harness** trovato con questo confronto); le righe
  `TANGENT` sono in coda ai golden dei tre scenari MD5 (le righe di prima sono identiche) e nel nuovo
  `md5_unsmoothed` (`deform 2`); `ShadowParity` 14 scenari, zero differenze entro 4 ULP a Win32 e Win64. Nessuno chiede
  ancora i vertici in `Doom3 -headless` (non c'e' il backend): le tangenti di mars_city1 non sono state derivate.
- **Prove**: `Tests.D3Render.SurfaceRegisters` (7, attesi ricavati a mano; la valutazione e' quella di `IdTech4\Decl`,
  con la sua parita' sul vero `Material.cpp`): registri di ogni superficie della scena con parametri, tempo e globale;
  riferimento; tempo a singola precisione bit per bit; espressioni `parm0 * 2`, `time`, `global1`; colori dello stadio
  0; luce con un colore azzerato; luce spenta. **Nessun harness del C++** per la scelta degli ingressi. `Doom3
  -headless` su mars_city1: numeri uguali a prima a Win32 e Win64.
## Particelle (2026-12-19, #255, ondata N3)

- **Collegamento senza toccare `D3Game`**: il presentatore cerca i modelli non MD5 con `ID3RenderScenes.FindProcModel`;
  il mondo, se il `.proc` non ha il nome, chiede alle **strategie** `ID3RenderModelResolver` (`ModelResolver.Intf`)
  aggiunte con `ID3RenderModelResolution.AddModelResolver` (`ModelResolution.Intf`, implementata da `TD3RenderWorld`;
  vince la prima che risponde). `TD3ParticleModelResolver` (`ParticleModels`, ramo `.prt` di `GetModel`) da' **una
  istanza per nome** (chiave in minuscolo: `SameModel` del presentatore confronta il puntatore) con
  `FindType(DECL_PARTICLE, nome, True)`; la crea `TD3ParticleFactory.CreateModelResolver(Finder, Log)` (`ParticleFactory`,
  unit a parte: chi usa solo il mondo non ha bisogno di `Framework\Formati\Models`). `Doom3` (`TD3EngineSteps.LoadGameDLL`)
  la aggiunge al mondo del gioco con il log nil (il C++ stampa il messaggio di `Integrate` di una tabella per ogni
  particella).
- **La vista arriva al modello**: `ID3ViewDynamicRenderModel.InstantiateForView(Parms, View)` (`ViewDynamicModel.Intf`);
  `TD3DynamicModels.BeginView`/`EndView` (chiamate da `RenderViewDef` del frontend) tengono `tr.viewDef`; fuori da una
  vista (decalcomanie, tracce) il modello di particelle da' nil, come il C++ con `viewDef` NULL. Il modello continuo si
  rifa' una volta per fotogramma (le sottoviste dello stesso fotogramma riusano l'istantanea della prima vista, come il C++).
- **Classi**: `TD3ParticleRenderModel` (`ParticleModel`, `idRenderModelPrt`: continuo, limiti e `depthHack` della
  dichiarazione, `SkipParticles` = `r_skipParticles`), `TD3ParticleSnapshotModel` (`ParticleSnapshot`,
  `_ParametricParticle_Snapshot_`: una superficie per stadio con materiale, ciclo e non nascosto, anche senza particelle
  vive, che il frontend salta), `TD3ParticleTriSurface` (`ParticleTriSurface`: `ID3TriSurface` con i quadrati, indici
  di silhouette uguali agli indici, nessun bordo, **limiti dello stadio** come il C++, piani delle facce alla prima
  richiesta; `ID3SurfaceVertexes.DrawVerts` con posizione, st e colore per il backend; `ID3ParticleSurface`
  (`ParticleSurface.Intf`) con stadio, particelle vive e vertici). `ID3ParticleRenderModel` (`ParticleModel.Intf`).
  Il calcolo e' quello di `IdTech4\Decl` (`TParticleModelBuilder`, `TParticleGenerator`).
- **Parita' sul C++ vero**: `Tools\Verifica\255\Build-Harness-Particle.ps1` + `harness_particle.cpp` (ricetta della 108,
  `FtoiFast` a `rintf`, cartelle `%TEMP%\dd255particle*`, circa 3 minuti; `-NoBuild` rifa' solo i golden) compila
  **interi** `DeclTable.h/.cpp`, `DeclParticle.h/.cpp` e, di `Model_prt.cpp`, `idRenderModelPrt::InstantiateDynamicModel`
  (tagliati dal sorgente a ogni costruzione), con finti di `idDecl`, del gestore, del modello statico, degli `R_Alloc*` e
  dei cvar. 4 scenari in `Tests\Data\D3Render\particle` (due stadi con vista, z e gravita' del mondo; tabella, scie
  `aimed`, strisce animate, colore dell'entita', `fadeIndex`, cilindro con anello, elica, mosche, `cycles`; spostamenti
  del tempo del gioco fino a 32766 s, diversita', tempo di arresto, `timeOffset` e `bunching` dello stadio; vite non
  esatte in un float), 1309 righe. `TTestD3RenderParticleParity` li rifa' con il risolutore e il modello di `D3Render`:
  **interi, colori, indici, nomi uguali; float entro 4 ULP o 2E-6 del float piu' grande della riga (almeno 1)**: la
  tolleranza relativa e' quella del golden delle particelle di `IdTech4\Decl`, la **scala per riga** (non per valore) e'
  stata introdotta dopo avere visto un vertice di mars_city1 (x 1,47101 contro 1,47103 con z 116: il C++ e' x87 e una
  componente piccola porta l'errore delle grandi). Scarti misurati (uguali a Win32 e Win64): `basic` 16 ULP e 1,6E-7 della
  riga (9 valori oltre 4 ULP), `effects` 16 ULP e 1,0E-7 (2), `offsets` 448 ULP e 3,6E-7 (5, il valore -0,049),
  `rounding` 4 ULP e 3,9E-7 (0); il test li stampa.
  **mars_city1** (solo a richiesta, dati commerciali): con `DD_D3RENDER_PARTICLE_FOLDER=<cartella>` il test scrive
  `mars_city1.scn` (le 18 `.prt` dei modelli della mappa con il loro testo, nessuna tabella, 144 istantanee con i parametri
  del gioco: `RandomInt( 32767 )` secondi di `idStaticEntity`, `-0.5` e diversita' 0,37 di un `func_emitter`, due assi),
  `Build-Harness-Particle.ps1 -NoBuild -External <cartella>` scrive il golden, il test lo confronta al giro dopo:
  **9452 righe uguali a Win32 e Win64**: scarto massimo 2048 ULP e 1,18E-6 della riga, 224 float oltre 4 ULP (vicino alla
  tolleranza: dichiarato). Le 18 `.prt` non usano tabelle (`speed`, `size`, `aspect`, `rotation` sono numeri:
  controllato sul testo), quindi il ramo delle tabelle e' provato solo dallo scenario `effects`. Cancellare la cartella dopo.
- **Difetto trovato da questo confronto** (in `IdTech4\Decl`, corretto): `(particleLife + deadTime) * 1000` e
  `particleLife * 1000` erano in `Single`: con `time 1.050` il prodotto (1049,99995 nel x87) arrotondava a 1050, quindi
  ciclo di 1050 ms invece di 1049 e limiti diversi (`bioscan_beam.prt`: 148,26 invece di 148,10). Ora in `Double`
  (`StageParser`, `Types.SetDefault`, `Generator.CalculateStageBounds`); lo scenario `rounding` e
  `TTestParticleModelBuilder.DovrebbeTroncareIlCicloDiUnaVitaNonEsattaInUnFloat` falliscono senza la correzione (provato).
  Anche `TParticleModelBuilder` calcola in `Double` l'eta' dello stadio, il `bunching`, la diversita' e il tempo di
  arresto (prima `Extended`, che a Win64 e' un `Double` e a Win32 no).
- **Misurato in `Doom3 -headless`** (mars_city1, 600 fotogrammi, uguale a Win32 e Win64): `render particles: 72 entities
  with a particle model; 37 particle surfaces in the views, 340 particles alive (2760 indexes)` (prima nessuna: i
  `func_emitter` erano tra i 562 modelli senza modello di rendering, ora 490). Cambiano solo le righe del rendering:
  le 72 entita' il presentatore le conta tra i "models of the .proc" (`InlineModels` di `D3Game`, non toccato), 556
  definizioni aggiunte (484), 374 superfici ambiente (337), 722 interazioni (482: le entita' di particelle hanno le loro
  interazioni con le luci; quelle con materiali traslucidi non illuminati restano vuote). Entita', avvisi, emettitori e
  aggiornamenti invariati (il rendering non estrae dal generatore del gioco). Tempo di una corsa da circa 25 a 19-36 s
  (indicativo, VM: le 1000 passate di `GetStageBounds` per stadio delle 18 `.prt`).
- **I `func_fx` danno 0 particelle**: le 72 entita' sono esattamente i 72 `"model" "*.prt"` della mappa (`func_emitter`);
  le particelle dei 9 `func_fx` nascono dalle azioni `FX_PARTICLE` di `idEntityFx`, non portate in
  `IdTech4\D3Game\DelphiDoom.D3Game.EntityFx` (altra area). Il punto di aggancio c'e': l'azione presenta un'entita' con il
  modello `.prt` per nome, che il mondo ora risolve.
- **Non portati**: ~~`idRenderModelBeam`~~ (portato il 2026-12-27, sezione "Il modello `_BEAM`" in fondo; `func_beam` no) e `idRenderModelLiquid` (nessuno in mars_city1: solo `.prt`),
  `idRenderModelSprite`, il riuso dell'istantanea (`cachedModel`, mai riusata per un modello continuo), `depthHack` nel
  disegno (e' nel modello per il backend), i fumi di `idSmokeParticles` del gioco (`func_smoke` e il fumo dei proiettili,
  lato `D3Game`), `r_skipParticles` come cvar (proprieta' del risolutore). Nessun disegno: i vertici sono pronti per il
  backend ARB2.
- **Licenza**: `ParticleModel`, `ParticleSnapshot`, `ParticleTriSurface`, `ParticleModels` derivano da `Model_prt.cpp` e
  `ModelManager.cpp` (GPL v3 o successiva con gli Additional Terms); `ParticleFactory` e' GPL v3 perche' le collega; le
  `*.Intf`, i test, `harness_particle.cpp` e `Build-Harness-Particle.ps1` sono GPL v2 o successiva.
- **Test**: `Tests.D3Render` 164 (+17: `ParticleModels` 12 con finti e sul mondo di `rooms`, `ParticleParity` 5 casi
  compreso mars_city1 che senza la variabile salta), `Tests.Decl` 592 (+2), `Tests.D3Game` 173 e `Tests.D3Host` 577
  invariati; tutti verdi a Win32 e Win64.
## Gui disegnate: gui model e R_RenderGuiSurf (2026-12-19, #255)

- **Unit** (GPL v3 con gli Additional Terms, tranne `RenderGui.Intf`, `SurfaceTextureCoordinates.Intf` e
  `TexturedTriSurface`, GPL v2 o successiva): `GuiModel` (`TD3GuiModel` = `idGuiModel` senza demo e senza
  `EmitFullScreen`), `GuiModel.Types`, `GuiModelDeviceContext` (`TD3GuiModelDeviceContext`: `IGuiDeviceContext` di
  `IdTech4\Gui` verso il gui model, come `idRenderSystemLocal::SetColor`/`DrawStretchPic`), `GuiSurfaceAxis`
  (`R_SurfaceToTextureAxis` e la matrice di `R_RenderGuiSurf`), `GuiSurfaceRenderer` (`R_RenderGuiSurf` senza
  `R_AddDrawSurf`: le superfici emesse si restituiscono, non entrano nella vista), `MatrixProduct` (`myGlMultMatrix`),
  `RenderGui.Intf` (`ID3RenderGui.Redraw`). `D3Render` usa ora `IdTech4\Gui` (stesso modulo: ammesso da `docs\Strati.psd1`).
- **Coordinate di texture**: `TD3ModelsSurfaceCleanup` da' ora un `TD3TexturedTriSurface` (`TD3TriSurface` piu'
  `ID3SurfaceTextureCoordinates`, le `st` dopo la separazione dei vertici speculari); gli MD5 (`TD3DeformedTriSurface`)
  non le danno: una gui su un MD5 conta come "senza coordinate".
- **Regole che costano**: con `clip` ogni triangolo passa dal winding anche se e' dentro lo schermo (un quad ruotato
  da' 6 vertici, uno dritto 4); il rettangolo e' quello dei default di `RenderSystem.h` (0, 0, 640, 480: la dichiarazione
  di `tr_local.h` ha `h = 0`, ma `idDeviceContext` chiama attraverso `idRenderSystem`); il materiale si confronta per
  identita' (chi da' i materiali deve dare lo stesso oggetto per lo stesso nome); `SetColor` dopo dei vertici apre una
  superficie; la superficie iniziale e' bianca con `_default`. `floor`, `1.0 / area` e `/ 640.0` in `Double`, un solo
  arrotondamento a `Single`. Con un primo triangolo senza area in texture gli assi sono zero e l'origine resta quella
  data (l'originale lascia quella non inizializzata di `R_RenderGuiSurf`: qui zero).
- **Deviazioni dichiarate**: il gui model si comporta come con un renderer inizializzato (`glConfig.isInitialized`: il
  Doom 3 vero senza renderer non disegna nulla); nessuna ricorsione (una gui di una gui non si raggiunge: le superfici
  emesse non passano da `R_AddDrawSurf`); un ultimo triangolo incompleto degli indici non si disegna (il C++ legge oltre).
- **Parita'**: `Tools\Verifica\255\Build-Harness-GuiModel.ps1` (+ `harness_guimodel.cpp`, ricetta della 108, cartelle
  `%TEMP%\dd255guimodel*`) compila il vero `GuiModel.cpp` (senza demo ed `EmitFullScreen`), `myGlMultMatrix`,
  `R_SurfaceToTextureAxis` e `R_RenderGuiSurf`; ingressi: 2 scenari scritti per il test (`Tests\Data\D3Render\guimodel\
  scenarios`: colori, materiali, ritaglio dentro, sui bordi e fuori, rettangoli, triangoli; gui su un muro, entita'
  girate, `st` spostate di cicli interi, triangolo degenere, `r_skipGuiShaders`, limite di ricorsione) **e le chiamate di
  disegno del codice vero della gui** gia' nei golden di `Tests\Data\Gui\draw` (righe `C` e `Q` del harness 111: 3198
  quad). `TTestD3RenderGuiModelParity` (11 casi) confronta riga per riga: interi, indici e materiali uguali, float entro
  4 ULP o 1e-6 vicino a 0, Win32 e Win64. Trappola del harness: le `idStr` oltre 20 caratteri vogliono `idStr::InitMemory`.
- **Test**: `Tests.D3Render` 172 (25 nuovi: `D3Render.GuiModel` 14 con finti, `GuiModelParity` 11), Win32 e Win64.
- **Collegamento**: `Doom3 -headless` (`IdTech4\Doom3\CLAUDE.md`, `TD3GuiSystem`).

## Modelli statici dei file (2026-12-19, #255, O2)

- **Collegamento senza toccare il presentatore**: come le particelle, un'altra strategia `ID3RenderModelResolver`.
  `TD3StaticFileModelResolver` (`StaticFileModels`, il ramo `.ase`/`.lwo`/`.ma` di
  `idRenderModelManagerLocal::GetModel`) da' **un modello per nome** (chiave in minuscolo) sopra un `IRenderModelManager`
  di `Framework\Formati\Models` gia' avviato (loader standard: lettura, `FinishSurfaces` con i lati posteriori dei
  materiali a due facce, cubo di default con avviso per un file che non si legge, come l'originale); un altro nome da'
  nil (gli MD5 arrivano dalla `modelDef`, le `.prt` dal risolutore delle particelle). `TD3StaticFileModel`
  (`StaticFileModel`): limiti del modello finito, superfici con materiale, limiti, indici e bordi di silhouette,
  triangoli alla prima richiesta con la pulizia iniettata sui vertici e indici **gia' finiti** (i passi di
  `R_CleanupTriangles` girano una seconda volta: stessi triangoli, e gli indici di silhouette che il frontend vuole);
  `ID3StaticFileModel` (`StaticFileModel.Intf`) dice cubo di default, vertici e indici. La crea
  `TD3StaticFileFactory.CreateModelResolver(Manager, Log)` (`StaticFileFactory`, unit a parte come `ParticleFactory`).
  `Doom3` la aggiunge al mondo del gioco dopo le particelle (`TD3StaticFileModels`, `IdTech4\Doom3`).
- **`ID3RenderEntityHandles`** (`EntityHandles.Intf`, implementata da `TD3RenderWorld`): `IsEntityDef` dice se una
  maniglia e' una definizione senza il messaggio `idRenderWorld::GetRenderEntity: handle %d is NULL` (gli effetti del
  gioco ora liberano le loro definizioni e lasciano buchi: il riepilogo di `Doom3` li salta).
- **Misurato in `Doom3 -headless`** (mars_city1, 600 fotogrammi, cifre uguali a Win32 e Win64 salvo gli aggiornamenti):
  `render static models: 490 entities with a static model of a file (.ase, .lwo, .ma); 153 distinct models (0 default
  cubes), 380 surfaces, 40176 vertexes, 86817 indexes`; i "models without a render model" del presentatore passano da
  490 a **0** (le 490 entita' il presentatore le conta tra i "models of the .proc", 492 -> 982); entita' aggiunte 556 ->
  1046, interazioni 722 -> 1193, superfici ambiente 374 -> 587; aggiornamenti 25505 a Win32 e 25488 a Win64 (la stessa
  differenza di 17 di prima, x87 contro SSE). Entita' 2055, avvisi 1, emettitori 112 invariati. Riepilogo intero
  confrontato riga per riga con l'eseguibile di `f13de32ae` (Win32): cambiano solo le righe del rendering; oltre alle
  cifre sopra, ombre 48 -> 337 (volumi turbo 26 -> 248, statici 0 -> 67), superfici di luce 463 -> 736, modelli con
  una skin 5 -> 32, passate di disegno 173 -> 222 (luci disegnate 41 -> 51), superfici gui 2 -> 32 (le gui delle
  entita' con un modello statico: quad disegnati 586 -> 3974, materiali delle gui 64 -> 132), stesso avviso delle gui
  (`idDict::FindKey: empty key`, 16 volte); le due righe nuove in coda.
- **Uguale alla prova della libreria**: il test sui dati veri `D3Game.MarsCityModels` (progetto `Tests.D3Host`) legge con
  questo risolutore, su un gestore senza materiali, i 154 modelli di `Tests\Data\Models\static\mars_city1.models.txt`:
  **154 modelli, 0 cubi, 365 superfici, 40004 vertici, 86559 indici**, i totali della parita' col C++ di
  `Framework\Formati\Models` (Win32 e Win64). Con i materiali delle dichiarazioni (come `Doom3`): 381 superfici, 40190
  vertici, 86853 indici (16 lati posteriori). In gioco i modelli distinti sono 153: il 154esimo e' nominato da
  un'entita' che non viene presentata (quale non e' stato guardato).
- **Non portati**: `fastLoad`, il riuso dei modelli tra le mappe (`BeginLevelLoad`/`EndLevelLoad` non chiamati: i
  modelli restano finche' vive il gioco), `ReloadModels`, MD3 (registrato dal gestore, non chiesto: Doom 3 non lo usa),
  i modelli `.lwo`/`.ase` presi da una `modelDef`, beam, liquid, sprite.
- **Licenza**: `StaticFileModel`, `StaticFileModels` derivano da `Model.cpp`/`ModelManager.cpp` (GPL v3 con gli
  Additional Terms), `StaticFileFactory` e' GPL v3 perche' le collega; `StaticFileModel.Intf`, `EntityHandles.Intf` e i
  test sono GPL v2 o successiva.
- **Test**: `Tests.D3Render` 199 (10 nuovi in `D3Render.StaticFileModels` con i cubi di `Tests\Data\Models\static` in memoria:
  stesso modello per lo stesso nome, altri nomi ignorati senza leggere file, superfici uguali a quelle del modello
  statico per LWO e ASE, cubo di default, senza pulizia nessun triangolo, gestore nil); verdi a Win32 e Win64.
- **Particelle dei `func_fx`**: il "punto di aggancio" della sezione "Particelle" e' collegato (`IdTech4\D3Game\CLAUDE.md`,
  "Modelli e particelle degli effetti"): 74 entita' con un modello di particelle, 64 particelle vive di
  `tim_func_fx_14` in una vista da lui.

## Cosa resta (fase 8)

- **Frontend, geometria**: `r_usePreciseTriangleInteractions`, ottimizzatore
  di dmap (`SG_OFFLINE`), `R_CreateShadowCache`/cache dei vertici (backend), `R_DeformDrawSurf`,
  profondita' dei rettangoli (i registri delle superfici sono fatti nella nona fetta, sotto). **Passo successivo** (nona fetta): il
  backend ARB2 secondo [docs/DOOM3_BACKEND_ARB2.md](../../docs/DOOM3_BACKEND_ARB2.md) (fetta 0 fatta nella nona fetta,
  con i registri per superficie e le tangenti degli MD5; resta la fetta 1: `ID3GlDevice` e harness degli stub `qgl*`)
  (`AddDamageEffect` e i proiettili, i chiamanti di `ProjectOverlay` e di `ProjectDecal` nel combattimento, sono fatti
  nella nona fetta: `IdTech4\D3Game\CLAUDE.md`; nessuno lancia ancora un proiettile); poi il disegno
  delle gui (`idUserInterface`, `R_RenderGuiSurf`), la skin predefinita della `modelDef` e
  `customShader` dal gioco, `Trace` (`GuiTrace` fatto il 2026-12-26, sezione in fondo; `ModelTrace` sta in
  `IdTech4\D3Game`, `TD3RenderModelTrace`), modelli LWO/ASE come `ID3RenderModelSurfaces` (fatto il
  2026-12-19, sezione "Modelli statici dei file") e particelle (`TParticleModelBuilder` di `IdTech4\Decl` come modello continuo: serve il tempo della vista
  e la dichiarazione: fatto il 2026-12-19, sezione "Particelle"; restano beam e liquid), la callback delle entita'
  (`R_IssueEntityDefCallback`) collegata al gioco.
- **Backend ARB2** su `Framework\Sistema\OpenGlBinding`: shader ARB, stadi dei materiali, immagini (TGA/DDS), stencil delle
  ombre.
- **Gioco**: `idPVS` (`Pvs.cpp`: usera' `NumPortalsInArea`/`GetPortal` nell'ordine conservato),
  `idVacuumSeparatorEntity` e `idVacuumEntity` (`PS_BLOCK_AIR`, `vacuumAreaNum`), `TH_UPDATEVISUALS` al posto del
  confronto dei parametri del `Present`. Gia' collegati: porte e mover, `SpreadLocations`/`LocationForPoint`,
  `idLocationSeparatorEntity` (`IdTech4\D3Game\CLAUDE.md`, ondata 55).
- **`-viewmap`**: puo' usare `FindView` per scartare le aree non viste (non fatto: va provato con la finestra).

## Ombre per il backend (2026-12-19, #255, fetta 3 del backend)

- `TD3SceneLight.ViewSeesShadowPlaneBits` e `GlobalLightOrigin` (nuovi): il ciclo di `R_SetLightDefViewLight` sui piani 5
  dei frustum d'ombra (`TD3FrontendView.ViewSeesShadowPlaneBits`, 63 con l'occhio dentro la luce); servono a `RB_T_Shadow`
  (tappi delle ombre statiche e prelight, origine della luce del programma). Nessun oracolo del C++, test con attesi a mano
  `TTestD3RenderShadowPlaneBits` (vedi
  `IdTech4\D3Backend\CLAUDE.md`, fetta 3); `Doom3 -headless` invariato a Win32 e Win64.
- `TTestD3RenderMarsCityFrontend.DovrebbeScrivereUnaVistaConOmbrePerIlBackend` (solo con `DD_D3SHADOW_FOLDER`) scrive la
  vista con piu' ombre per l'oracolo delle ombre del backend (`TTestD3RenderShadowScenarioWriter`). `Tests.D3Render` 205.
## r_skipParticles come cvar (2026-12-19, #255, P3)

- `TD3ParticleFactory.CreateModelResolver` ha il parametro facoltativo `ASkipParticles` (predefinito falso: nessun chiamante cambia); `Doom3` lo da' dalla cvar `r_skipParticles`, letta quando il gioco si carica (il C++ la legge a ogni `InstantiateDynamicModel`: rendere la cvar viva vuole una strategia letta da `TD3ParticleRenderModel` a ogni istanza, non fatto). Il fumo del gioco (`idSmokeParticles`, `IdTech4\D3Game`) usa `TD3ParticleSnapshotModel` per le sue istantanee e non legge la cvar, come il C++. `Tests.D3Render` 200 verdi a Win32 e Win64.
## Vertici interi delle superfici statiche per il backend (2026-12-19, #255, ondata P2)

- **`ID3SurfaceDrawVertsCleanup`** (`DrawVertsCleanup.Intf`, GPL v2; `DrawVertsCleanup.Types`: `TD3SurfaceTangents`
  Keep/WithoutNormals/Unsmoothed, `TD3SourceDrawVertex`) e' implementata anche da `TD3ModelsSurfaceCleanup` (i passi di pulizia sono in `Clean`, comuni
  a `Cleanup` e a `CleanupDrawVerts`): **gli stessi triangoli** (indici, silhouette, bordi, posizioni: provato) e in
  piu' i vertici interi dopo la separazione dei vertici speculari, in `TD3DrawVertTriSurface` (`DrawVertTriSurface`, GPL
  v3: `TD3TexturedTriSurface` + `ID3SurfaceVertexes`). Le tangenti sono l'ultimo passo di `R_CleanupTriangles` e si
  derivano **alla prima richiesta di `DrawVerts`** (il frontend non le chiede: `Doom3 -headless` non le paga).
- **`.proc`**: `TD3ProcAreaModel` passa le normali del file (`TProcVertex.Normal`; per un lato posteriore `0 - n`, come
  `R_ReverseTriangles`, prima della pulizia) e sceglie `WithoutNormals` (`generateNormals` falso:
  `R_DeriveTangentsWithoutNormals`) o `Unsmoothed` (materiale con `UseUnsmoothedTangents`, se il mondo ha i materiali).
  **Modelli dei file**: `TD3StaticFileModel` passa i vertici finiti di `FinishSurfaces` con `Keep` (normali, tangenti e
  colore del modello). Con una pulizia senza l'interfaccia (finti dei test) nulla cambia.
- **Parita'**: le 1788 superfici delle aree di mars_city1 uguali bit per bit al vero `R_CleanupTriangles`
  (`Build-Harness-BackendScene.ps1`, sezione "Adattatore della scena" di `IdTech4\D3Backend\CLAUDE.md`), dopo la
  correzione di `NegativePolarity` in `Framework\Formati\Models` (una superficie aveva 3 vertici speculari in piu').
  I modelli dei file (`Keep`) non hanno un confronto col C++ in questa ondata (i loro vertici finiti hanno la parita'
  di `Framework\Formati\Models` su file sintetici).
- **Trappola Win64**: `0 - n` con lo zero letterale e' fuso da dcc64 in `-n` (`-0` per una componente nulla): lo zero di
  `R_ReverseTriangles` e' una costante tipizzata (`VEC3_ORIGIN`), come `vec3_origin` in `IdTech4\Decl`.
- **Test**: `Tests.D3Render` 209 (9 nuovi: `D3Render.DrawVertTriSurface` 6, confronto con
  `TStaticSurfaceFinisher.Cleanup`; `D3Render.ProcAreaModelDrawVerts` 3, che a Win64 fallisce con lo zero letterale), Win32
  e Win64; i 200 di prima invariati.

## Parametri globali della vista a 12 (2026-12-23, #255)

- `D3_MAX_GLOBAL_SHADER_PARMS` = 12 come `MAX_GLOBAL_SHADER_PARMS` (era 8). `TD3RenderView.ShaderParms` ha 12 voci; le espressioni dei materiali leggono solo `global0..7` (`Material.cpp`: `EXP_REG_GLOBAL0..7`), quindi `TD3DeclMaterial.Evaluate` copia solo le prime 8 (`MAX_GLOBAL_SHADER_PARMS` di `IdTech4\Decl` vale 8 e resta: e il numero dei registri). `shaderParms[11]` (`D3_SHADERPARM_CINEMATIC_TIME`) lo legge ladattatore del backend (`CinematicTimeOffset`). Entita e luci avevano gia 12. `MAX_RENDERENTITY_GUI`, `MAX_RENDER_CROPS`, `MAX_PORTAL_PLANES`, `MAX_LIGHT_VERTS`, `MAX_DECAL_VERTS/INDEXES`, `MAX_OVERLAY_SURFACES`, `MAX_CLIP_SIL_EDGES`, `NUM_PORTAL_ATTRIBUTES`, `MAX_GLPROGS`, `MAX_MULTITEXTURE_UNITS` controllati: uguali al C++. Non portato: una vista remota non copia gli `shaderParms` della camera.

## `GuiTrace` del mondo di rendering (2026-12-26, #255)

- `TD3RenderGuiTrace` (`GuiTrace`, GPL v3) e il contratto `ID3RenderGuiTrace` con `TD3GuiPoint` (`GuiTrace.Intf`, `guiPoint_t`) portano `idRenderWorldLocal::GuiTrace` sulle definizioni delle entita' (`ID3RenderDefs`) e sui materiali: solo un modello statico senza callback, le superfici il cui materiale (della skin dell'entita', `TD3SkinRemap`) ha una gui (`EntityGui <> 0` o `HasGlobalGui`), `R_LocalTrace` con raggio 0, la prima superficie colpita da' il punto nello spazio della texture (`TD3GuiSurfaceAxis.SurfaceToTextureAxis`) e la gui del materiale (0 per una gui globale). Non e' un metodo di `ID3RenderWorld` (i finti del mondo non cambiano): lo fa il composition root del gioco sulle `Defs` del mondo.
- **`R_LocalTrace` spostato qui**: `DelphiDoom.D3Game.LocalTrace` e' diventato `DelphiDoom.D3Render.LocalTrace` (`tr_trace.cpp` e' del renderer; il gioco lo usa da `TD3RenderModelTrace`), stesso codice.
- **Differenze**: un handle fuori dalle definizioni stampa il messaggio del C++, uno libero quello di `GetRenderEntity` (`handle N is NULL` di `idRenderWorld::GetRenderEntity`); una superficie senza coordinate di texture (`ID3SurfaceTextureCoordinates`) e' saltata (nel C++ ci sono sempre). Come nel C++ un primo triangolo senza area nello spazio della texture divide per zero (il programma maschera le eccezioni).
- **Test**: `D3Render.GuiTrace` 9 (`Tests.D3Render`, finto delle definizioni e materiali finti; attesi ricavati a mano: il punto e' la coordinata di texture del punto colpito).

## Il modello `_BEAM` (2026-12-27, #255)

- **`TD3BeamRenderModel`** (`BeamModel`, GPL v3, `idRenderModelBeam` di `Model_beam.cpp` e il modello `_BEAM` di `idRenderModelManagerLocal::Init`): continuo, fuori da una vista nil (come il C++ con `viewDef` NULL); per la vista un quadrato dall'origine dell'entita' al punto finale dei parametri 8, 9, 10 (`D3_SHADERPARM_BEAM_END_*`), rivolto all'occhio (`minor = fine x (meta' - occhio)`, normalizzato, per meta' della larghezza del parametro 11 se non e' 0), vertici 0 e 1 all'inizio (st 0 0 e 0 1), 2 e 3 alla fine, indici `0 2 1 2 3 1`, colori `FtoiFast( parm * 255 )` tenuti in un byte. L'istantanea e' `TD3BeamSnapshotModel` (`BeamSnapshot`, `_beam_Snapshot_`, una superficie con `_default`, che la skin dell'entita' rimappa) su `TD3BeamTriSurface` (`BeamTriSurface`: `ID3TriSurface` e `ID3SurfaceVertexes`; indici di silhouette uguali agli indici come le particelle, nessun bordo: il C++ non li ha).
- **Limiti per l'entita'**: `ID3EntityBoundsRenderModel` (`EntityBoundsModel.Intf`, GPL v2: `idRenderModel::Bounds( const renderEntity_t * )`), chiesto da `TD3EntityDefList.CreateEntityRefs` per un'entita' senza callback; il raggio da' lo zero piu' il punto finale nello spazio dell'entita', allargati di meta' della larghezza; `Bounds` senza entita' e' lo zero allargato di 8.
- **Dove si trova**: `TD3RenderWorld.FindProcModel` risponde a `_beam` in ogni maiuscola (dopo i modelli del `.proc`, prima delle strategie; una sola istanza per mondo, fatta alla prima richiesta). Non e' una strategia `ID3RenderModelResolver`: il gestore del C++ lo ha sempre, e `NumModelResolvers` non cambia.
- **Chi lo usa**: i raggi del BFG (`IdTech4\D3Game`, `TD3BfgBeams`). `func_beam` (`idBeam`) non e' portato.
- **Test**: `D3Render.BeamModel` 7 (attesi ricavati a mano, nessun oracolo del C++): quadrato rivolto alla vista, entita' girata, colori, limiti, il mondo che lo trova, la superficie disegnata in una scena di `rooms`. `Tests.D3Render` 231 a Win32 e Win64.
