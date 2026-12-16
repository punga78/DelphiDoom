# IdTech4\D3Render — note per Claude

Mondo di rendering di Doom 3 e frontend del renderer senza OpenGL (issue #255, fase 8, dalla prima alla quarta fetta). Descrizione, classi, differenze dal C++ e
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
  Il gioco non presenta ancora entita' e luci (`Present` non portato): i numeri del riepilogo li fa la **sonda**
  `TD3RenderProbe` di `IdTech4\Doom3`, che aggiunge le definizioni alla fine della corsa e rende 8 viste.

## Cosa resta (fase 8)

- **Frontend, geometria**: `r_usePreciseTriangleInteractions`, ottimizzatore
  di dmap (`SG_OFFLINE`), `R_CreateShadowCache`/cache dei vertici (backend), `R_DeformDrawSurf`,
  registri delle superfici (`R_AddDrawSurf`), `R_ClippedLightScissorRectangle` per le luci non puntiformi, profondita'
  dei rettangoli. **Passo successivo** (quinta fetta): luci proiettate (`R_SetLightProject`, `R_SetLightFrustum`,
  `R_PolytopeSurface`, poi le aree con `R_CreateLightRefs` e `R_ClippedLightScissorRectangle`: oggi le 6 proiettate di
  mars_city1 entrano nel mondo dalla sonda ma in nessuna area), con un harness come quello delle ombre; poi luci di
  nebbia e `PortalIsFoggedOut`, `FlowLightThroughPortals`, skin e `customShader`, decalcomanie e overlay, gui sulle
  superfici, sotto-viste (specchi, camere, `R_GenerateSubViews`), `GuiTrace`/`ModelTrace`/`Trace`, modelli LWO/ASE e
  particelle come `ID3RenderModelSurfaces`, la callback delle entita' (`R_IssueEntityDefCallback`) collegata al gioco.
- **Backend ARB2** su `Framework\Sistema\OpenGlBinding`: shader ARB, stadi dei materiali, immagini (TGA/DDS), stencil delle
  ombre.
- **Gioco**: `idPVS` (`Pvs.cpp`: usera' `NumPortalsInArea`/`GetPortal` nell'ordine conservato),
  `idVacuumSeparatorEntity` e `idVacuumEntity` (`PS_BLOCK_AIR`, `vacuumAreaNum`), le entita' come definizioni del
  mondo (`Present`/`UpdateVisuals`). Gia' collegati: porte e mover, `SpreadLocations`/`LocationForPoint`,
  `idLocationSeparatorEntity` (`IdTech4\D3Game\CLAUDE.md`, ondata 55).
- **`-viewmap`**: puo' usare `FindView` per scartare le aree non viste (non fatto: va provato con la finestra).
