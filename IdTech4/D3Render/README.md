# IdTech4\D3Render — mondo di rendering di Doom 3 senza OpenGL

Prima fetta della fase 8 di `docs\DOOM3_CENSIMENTO.md` (issue #255): la logica di `idRenderWorldLocal` che serve al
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

## Contratti (interfacce piccole, un solo oggetto dietro)

| Interfaccia | Metodi (C++) |
|---|---|
| `ID3RenderWorld` | `InitFromMap`, `MapName`, e gli accessi `Areas`, `Portals`, `Defs`, `Views` |
| `ID3RenderAreas` | `NumAreas`, `PointInArea`, `BoundsInAreas`, `NumPortalsInArea`, `GetPortal`, `CheckAreaForPortalSky` |
| `ID3RenderPortals` | `NumPortals`, `FindPortal`, `SetPortalState`, `GetPortalState`, `AreasAreConnected` |
| `ID3RenderDefs` | `AddEntityDef`, `UpdateEntityDef`, `FreeEntityDef`, `GetRenderEntity`, `AddLightDef`, `UpdateLightDef`, `FreeLightDef`, `GetRenderLight`, piu' `EntityAreas`, `LightAreas`, `LightArea` |
| `ID3RenderViews` | `FindView` (`FindViewLightsAndEntities` senza modelli) |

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
| `ProcAreaModel` | i limiti e il cielo-portale di un modello `_areaN` |
| `World`, `Factory` | `idRenderWorldLocal` (`InitFromMap`, `FreeWorld`) e il punto di creazione |

## Differenze dal C++ (volute o dichiarate)

- **Errori**: nodo, area o portale fuori intervallo, un albero con un ciclo sono `ED3RenderException` (il C++ legge
  fuori dagli array). `AreasAreConnected` e `GetPortal` rifiutano anche l'area uguale al numero delle aree (il C++
  controlla `>` e legge dopo l'array). Un `.proc` senza `nodes` ma con aree ha un albero vuoto (il C++ si ferma in
  `CommonChildrenArea_r`). Un id sbagliato in testa al `.proc` e' `EProcFileException` (il C++ stampa e restituisce
  falso).
- **Rilettura**: la mappa si rilegge sempre (il C++ tiene la stessa mappa se il file non e' cambiato).
- **Modelli**: un'entita' porta un `ID3RenderModel` (nome e limiti), niente superfici; con `HasCallback` i limiti sono
  quelli dei parametri, come per i modelli fatti tardi. Niente modelli dinamici, decalcomanie, interazioni, demo.
- **Luci**: solo le luci puntiformi hanno un volume (gli 8 spigoli della scatola e le 6 facce, ricavati dalla scatola e
  non da `R_SetLightFrustum`/`R_PolytopeSurface`: stessa scatola, ultimi bit forse diversi); le proiettate non sono in
  nessuna area. Ogni luce e' trattata come una che fa ombra (i materiali delle luci non ci sono), salvo `NoShadows`.
  Non portati: luci di nebbia (`PortalIsFoggedOut` e' sempre falso), `FlowLightThroughPortals` e i modelli di
  prelight, `FloodFrustumAreas`.
- **Cvar**: valori predefiniti fissi (`r_usePortals` 1 salvo `NoPortals` della vista, `r_useEntityCulling` 1,
  `r_useCulling` 2, `r_useLightCulling` 3, `r_useNodeCommonChildren` 1, niente `r_singleArea`/`r_singleEntity`/
  `r_singleLight`/`r_jitter`).
- **Ordine delle entita' e luci viste**: quello in cui la vista le incontra per la prima volta (il C++ le mette in testa
  alla lista della vista, quindi al contrario).

## Prove

`Tests\DelphiDoom.Tests.D3Render` (51 test, `Tools\build.bat DelphiDoom.Tests.D3Render`):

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

## Licenza

Le unit derivate da `RenderWorld*.cpp`, `tr_main.cpp`, `tr_lightrun.cpp` sono **GPL v3 o successiva con gli
Additional Terms** di `Reference\doom3\COPYING.txt` (decisione in `docs\LICENZE.md`); le interfacce `*.Intf` e i test
sono GPL v2 o successiva; `Factory` e' GPL v3 perche' collega le unit derivate.
