# IdTech4\D3Render — note per Claude

Mondo di rendering di Doom 3 e frontend del renderer senza OpenGL (issue #255, fase 8, prima e seconda fetta). Descrizione, classi, differenze dal C++ e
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

## Cosa resta (fase 8)

- **Frontend, geometria**: superfici di luce (`R_CreateLightTris` con facing e cull bits), volumi d'ombra
  (`R_CreateShadowVolume`, turboshadow, `R_CreateShadowCache`, limiti delle ombre statiche), `R_DeformDrawSurf`,
  registri delle superfici (`R_AddDrawSurf`), `R_ClippedLightScissorRectangle` per le luci non puntiformi, profondita'
  dei rettangoli. Poi: luci proiettate (`R_SetLightProject`, `R_SetLightFrustum`, `R_PolytopeSurface`), luci di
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
