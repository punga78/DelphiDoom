# IdTech4\D3Render — note per Claude

Mondo di rendering di Doom 3 senza OpenGL (issue #255, fase 8, prima fetta). Descrizione, classi, differenze dal C++ e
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

## Cosa resta (fase 8)

- **Frontend**: modelli di rendering (`idRenderModelStatic` dal `.proc`, MD5, LWO/ASE, particelle), `R_AddModelSurfaces`,
  interazioni luce/superficie (`idInteraction`), ombre (shadow volume, `R_CreateShadowCache`, modelli di prelight e
  `FlowLightThroughPortals`), luci proiettate (`R_SetLightProject`, `R_SetLightFrustum`, `R_PolytopeSurface`), luci di
  nebbia e `PortalIsFoggedOut`, decalcomanie e overlay, `GuiTrace`/`ModelTrace`/`Trace`, sotto-viste (specchi, camere),
  `R_ConstrainViewFrustum`.
- **Backend ARB2** su `Framework\OpenGlBinding`: shader ARB, stadi dei materiali, immagini (TGA/DDS), stencil delle
  ombre.
- **Gioco**: `idPVS` (`Pvs.cpp`: usera' `NumPortalsInArea`/`GetPortal` nell'ordine conservato),
  `idVacuumSeparatorEntity` e `idVacuumEntity` (`PS_BLOCK_AIR`, `vacuumAreaNum`), le entita' come definizioni del
  mondo (`Present`/`UpdateVisuals`). Gia' collegati: porte e mover, `SpreadLocations`/`LocationForPoint`,
  `idLocationSeparatorEntity` (`IdTech4\D3Game\CLAUDE.md`, ondata 54).
- **`-viewmap`**: puo' usare `FindView` per scartare le aree non viste (non fatto: va provato con la finestra).
