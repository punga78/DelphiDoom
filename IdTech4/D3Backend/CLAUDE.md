# IdTech4\D3Backend — note per Claude

Backend ARB2 di Doom 3 (issue #255, fase 8; progetto e fette in `docs\DOOM3_BACKEND_ARB2.md`). Strato: modulo
`IdTech4` (`docs\Strati.psd1`); usa `Framework\Sistema\OpenGlBinding` e il suo `Recorder` (L3), `Framework\Base\Logging`
(L0), `IdTech4\Decl` (i `GLS_*`, `TMaterialCullType`, `TMaterialStage`) e, dalla fetta 2, `IdTech4\D3Render`
(`TD3ScreenRect`, `TD3Matrix4`, `TD3Transform`, `TD3MatrixProduct`, `TD3DrawPass`; `D3_SS_SUBVIEW` di `Frontend.Types`). **Non e' collegato a nulla**: nessun eseguibile lo usa ancora
(il collegamento e' la fetta 9).

## Fetta 1 (2026-12-19): dispositivo GL e macchina a stati

- **Cosa c'e'**: `ID3GlDevice` (23 funzioni: quelle di `RB_SetDefaultGLState`, `GL_SelectTexture`, `GL_Cull`,
  `GL_TexEnv`, `GL_State`, `RB_SetGL2D`), `TD3GlDevice` su `dglOpenGL`, `TD3RecordingGlDevice` sul registratore,
  `ID3BackendSettings`/`TD3BackendSettings`, `ID3GlState`/`TD3GlState`. Le funzioni delle fette successive (programmi
  ARB, attributi, `glDrawElements`, stencil, texture) si aggiungono a `ID3GlDevice` quando servono, con lo stesso
  criterio: il tipo di ogni argomento in `TD3RecordingGlDevice` e' quello del thunk generato
  (`DelphiDoom.OpenGl.Recorder.Thunks`), altrimenti le righe non coincidono (un `GLboolean` e' un intero, un
  `GLclampd` un double, il terzo argomento di `glTexGenf` un float: `GL_OBJECT_LINEAR` diventa `#46100400`).
- **Oracolo**: `Tools\Verifica\255\Build-Harness-GlState.ps1` taglia da `Reference\doom3\neo` (mai copiato nel
  repository) `textureType_t`, `cullType_t`, `tmu_t`/`glstate_t`/`GLS_*` e le sette funzioni di `tr_backend.cpp`,
  le compila con bcc32c (nessuna idlib) dentro `harness_glstate.cpp`, i cui `qgl*` scrivono la riga di
  `TGlCallEncoder`. Scenari in `Tests\Data\D3Backend\glstate\scenarios\*.scn` (13: reset con 1, 4 e 8 unita',
  stato prima del reset, percorso forzato, fattori di fusione, errori, facce e specchi, scelta dell'unita' con poche e
  molte unita' di immagine, ambienti, vista 2D, e `random.scn` di 1500 comandi con seme 255 rifatto da `-Random`);
  golden in `golden\*.golden.txt`. Il test `TTestD3BackendGlStateParity` esegue gli stessi scenari su `TD3GlState` con
  `TD3RecordingGlDevice` e confronta riga per riga: **13 scenari uguali** (Win32 e Win64).
- **TD3GlDevice provato senza contesto**: `TTestD3BackendGlDevice` mette funzioni finte nelle 23 variabili di
  `dglOpenGL`, ci installa sopra i thunk del registratore e verifica che `TD3GlDevice` scriva **le stesse righe** (con la
  riga `FRAME` e la sua somma) di `TD3RecordingGlDevice`, sia chiamando ogni metodo sia facendo girare `TD3GlState`;
  verifica anche che passi `GL_TRUE` come 1 (un `ByteBool` fatto dal letterale `True` varrebbe `$FF`).
- **Difetti conservati** (provati dai golden): dopo il reset `faceCulling` e' 0 (front sided) ma `glCullFace` e'
  `GL_FRONT_AND_BACK`, quindi `Cull(FrontSided)` non chiama nulla; con una sola unita' il `GL_SelectTexture(0)` del
  ciclo non chiama nulla; prima del reset `forceGlState` e' falso e lo stato e' confrontato con 0; `GL_TexEnv` scrive
  l'ambiente non valido prima dell'errore (la seconda chiamata uguale non da' errore); `GL_State` con fattori di fusione
  non validi ha gia' chiamato `glDepthFunc` e non aggiorna `glStateBits`; un test alfa con piu' bit non fa nulla
  (l'`assert(0)` dell'originale, assente nella build di rilascio: l'oracolo e' compilato con `NDEBUG`); la profondita'
  senza bit e' `GL_LEQUAL`, non `GL_LESS`; `GLS_DEPTHFUNC_EQUAL` vince su `ALWAYS`.
- **Differenze dall'originale**: `common->Error` e' `ED3BackendException`, `common->Warning` va all'`ILog` iniettato;
  `GL_TexEnv` su un'unita' >= `MAX_MULTITEXTURE_UNITS` (permessa da `GL_SelectTexture` fino a
  `maxTextureImageUnits`) da' `ED3BackendException` invece di scrivere oltre l'array `tmu[8]` del C++ (comportamento
  indefinito, non nei golden); `TD3GlConfig.MaxTextureUnits` fuori da 1..8 e' rifiutato dal costruttore (l'originale lo
  limita quando crea il contesto); i campi `current2DMap`/`current3DMap`/`currentCubeMap`/`textureType` di `tmu_t`
  restano alla fetta 4 (immagini).
- **Non provato**: nessun contesto GL vero (ne' finestra ne' driver), nessun dato di `mars_city1` (la fetta 1 non ne ha
  bisogno: la macchina a stati non dipende dalla scena; le sequenze di `GL_State` di una scena vera arrivano con le
  passate, dalla fetta 2). `RB_LogComment` e' vuota come nell'originale senza `r_logFile`.

## Fetta 2 (2026-12-19): comandi del fotogramma, vista e riempimento della profondita'

- **Cosa c'e'**: `TD3Backend` (`RB_ExecuteBackEndCommands`, `RB_SetBuffer`, `RB_SwapBuffers`, `RB_DrawView`,
  `RB_STD_DrawView`, `RB_BeginDrawingView`, la parte di `RB_RenderDebugTools` che gira con gli strumenti spenti),
  `TD3DepthPass` (`RB_STD_FillDepthBuffer`, `RB_T_FillDepthBuffer`), `TD3SurfaceListRenderer`
  (`RB_RenderDrawSurfListWithFunction` e i tre depth hack), `TD3ElementsDrawer` (`RB_DrawElementsWithCounters` senza
  index buffer e senza contatori), `TD3StageTexturing` (`RB_Get/LoadShaderTextureMatrix`, `RB_Prepare/
  FinishStageTexturing`), `TD3LightScale` (`RB_DetermineLightScale`, `tr.backEndRendererMaxLight` 999 di ARB2),
  `TD3VertexCache` (cache temporanea del fotogramma in memoria client, maniglie da 1), `TD3BackendViewState` (i membri
  di `backEnd` condivisi), `TD3BackendImage`/`TD3BackendImages` (immagini gia' caricate: la parte GL di
  `idImage::Bind` e `BindNull` e' in `TD3GlState`), `TD3BackendFactory` (composition root). Contratti nuovi:
  `ID3BackendMaterial`, `ID3BackendImage`, `ID3BackendImages`, `ID3VertexCache`, `ID3BackendViewPasses`,
  `ID3BackendWindow`, `ID3BackendDrawSettings`. Ingresso: `TD3BackendView` (`View.Types`: `viewDef_t` con spazi,
  superfici con maniglia della cache, luci per la scala e le passate di `TD3DrawViewPlan`) e `TD3BackendCommand`.
- **Le passate dopo la profondita'** (interazioni, scala della luce, passate degli shader, nebbia e fusione: fette 3-7)
  sono `ID3BackendViewPasses`, chiamate **nell'ordine di `RB_STD_DrawView` e sempre** (anche senza passate, come il
  C++ chiama le sue funzioni): `DrawInteractions` riceve le passate di luce del piano, `DrawShaderPasses` la prima e
  la seconda `ShaderPasses`, `FogAllLights` le `FogLight`/`BlendLight`. Le `SubviewView` del piano sono comandi
  propri (prima della vista), la vista non le disegna.
- **Oracolo**: `Tools\Verifica\255\Build-Harness-Backend.ps1` + `harness_backend.cpp` tagliano il codice vero
  (elenco nell'intestazione del driver: 11 funzioni di `tr_backend.cpp`, 10 di `tr_render.cpp`, 5 di
  `draw_common.cpp`, `RB_RenderDebugTools`, `idImage::Bind`, `idImageManager::BindNull`, 4 di `tr_main.cpp`, tipi di
  `Material.h`, `tr_local.h`, `Image.h`) e li compilano con bcc32c senza idlib (finti di `idDrawVert` a 60 byte,
  `idMaterial`, `idImage`, `viewDef_t`, `backEndState_t`...). I `qgl*` scrivono la riga di `TGlCallEncoder`;
  **l'encoder e' riscritto in C** (array client per unita', ordine di `EnabledStates`, FNV-1a dei blocchi e degli
  elementi di `glDrawElements`): l'impronta di un `glDrawElements` copre indici, posizioni e coordinate di texture.
  Le passate delle fette successive sono stub che scrivono `PASS ...` (con i bit di `lightScale`/`overBright` e le
  superfici delle passate degli shader); gli strumenti di `RB_RenderDebugTools` sono stub vuoti (ogni `r_show*` e'
  spento di default: controllato sul sorgente). Scenari in `Tests\Data\D3Backend\backend\scenarios` (grammatica in
  `README.txt`): `commands` (NOP, `r_clear` 0/1/2/2.5/"r g b"/"3 4"/x/xy, swap con `r_finish` e `r_frontBuffer`),
  `depth_opaque` (due spazi, scissor, non disegnata, senza indici, traslucida, senza cache con `PRINTF`, stadi
  spenti, offset del poligono, post process), `depth_perforated` (stadi alfa con alfa 0, solo stadi spenti, matrice
  delle texture con scorrimento oltre 40, offset privato con e senza `MF_POLYGONOFFSET`, texgen diffuse cube, screen e
  screen2, immagini 2D e cubo), `depth_mirror` (piano di taglio e alpha notch sulla seconda unita', specchio, sottovista
  `SS_SUBVIEW` con overbright da una luce oltre 999, luce senza interazioni e di nebbia ignorate, due viste in un
  fotogramma), `depth_hacks` (weapon e model depth hack, `r_singleTriangle`, `r_useScissor` 0, `r_useStateCaching` 0,
  `tr.viewportOffset`, stencil a 7 bit, vista 2D, `r_skipRender`, vista senza superfici). `TTestD3BackendParity`:
  **5 scenari uguali riga per riga** (1689 righe) a Win32 e Win64.
- **mars_city1** (dati commerciali, solo a richiesta): con `DD_D3BACKEND_FOLDER=<cartella fuori dal repository>`
  `TTestD3RenderMarsCityBackend` (Tests.D3Render) scrive `mars_city1.scn` (due viste di `info_player_start`, 0 e 180
  gradi, con le sole aree del `.proc`: 60 superfici, 37 materiali, 109 immagini; float come bit), `Build-Harness-
  Backend.ps1 -NoBuild -External <cartella>` scrive il golden del C++, `TTestD3BackendMarsCity` lo confronta: **434
  righe uguali a Win32 e Win64** (60 `glDrawElements`); lo scenario esportato e' identico a Win32 e Win64. Cosa prova:
  la logica del backend su una scena di forma vera (materiali, registri, scissor, vertici e indici del frontend);
  **non** prova l'estrazione dei vertici (i due lati leggono lo stesso file esportato dal Delphi) ne' le luci (il
  mondo esportato non ne ha: `overBright` 1). Solo 3 stadi alfa perforati, tutti `TG_EXPLICIT`. Cancellare la
  cartella dopo.
- **`TD3GlDevice`**: 17 funzioni nuove (40), provate sotto i thunk del registratore come quelle della fetta 1, con le
  impronte dei dati (matrice, colore, piano, elementi) e non degli indirizzi. Il registratore ha ora anche
  `glClearStencil`, `glDepthRange`, `glDrawBuffer` (`Genera-Thunks.ps1`, 104 thunk; `Tests.OpenGl` 258 verdi a Win32 e Win64).
- **Difetti conservati** (nei golden): la matrice di ogni spazio si carica anche per le superfici che poi non
  disegnano nulla; il piano di taglio si aggiorna prima dei controlli, anche per una superficie non disegnata
  (`depth_mirror`); `RB_RenderDebugTools` rimette `GL_State(GLS_DEFAULT)` e lo scissor della vista a ogni vista 3D;
  `faceCulling = -1` di `RB_BeginDrawingView` non riabilita `GL_CULL_FACE`: dopo due facce, invalidazione e una faccia
  il culling resta spento (scenario `cull_invalidate` della fetta 1, comando `invalidatecull` aggiunto al driver: 14
  scenari; dalla fetta 3 una passata che lascia due facce lo lascia spento per il resto del fotogramma); alla fine dei
  comandi `tmu[0].current2DMap` diventa -1 qualunque sia l'unita' corrente (provato da un test con finti, non dai
  golden: il reset dei comandi seguenti lo azzera); `r_clear`
  "2.5" e' nero (`GetInteger` e' `(int)atof`), "3 4" (due numeri soli) e "xy" puliscono in viola, "x" non pulisce.
- **Differenze dall'originale**: i texgen `TG_SKYBOX_CUBE`/`TG_WOBBLESKY_CUBE` (coordinate dinamiche del frontend),
  `TG_GLASSWARP` e `TG_REFLECT_CUBE` (programmi ARB) di uno stadio perforato danno `ED3BackendException` (fetta 6; il
  C++ li disegna); uno stadio alfa senza immagine da' `ED3BackendException` (il C++ dereferenzia NULL);
  `RC_COPY_RENDER` da' `ED3BackendException` (fetta 8); `BindImage`/`BindNullImage` su un'unita' >= 8 (permessa da
  `GL_SelectTexture` fino a `maxTextureImageUnits`) da' `ED3BackendException` dove il C++ scrive oltre `tmu[8]`; una maniglia della cache sconosciuta o un'allocazione vuota da'
  `ED3BackendException`; nessun contatore `backEnd.pc` (solo `MaxLightValue` di `TD3LightScale`), nessun
  `Sys_Milliseconds`, nessun `r_debugRenderToTexture`, `r_skipRenderContext`, `r_showOverDraw`, `r_showImages`,
  `r_lockSurfaces`, `r_singleArea` (spenti), nessun index buffer (`r_useIndexBuffers` 0, il default), nessun
  caricamento d'immagine (le immagini arrivano gia' con il loro texnum: fetta 4). `TD3ShadowCache` (`R_Create*
  ShadowCache`) e' rinviata alla fetta 3: nella fetta 2 non ha un consumatore da confrontare.
- **Precisione**: le impronte dei blocchi sono esatte (nessuna tolleranza): ogni float che il C++ consuma arriva dallo
  scenario come bit. Calcoli: `R_GlobalPlaneToLocal` del piano di taglio, `1/overBright`, `RB_GetShaderTextureMatrix`,
  `myGlMultMatrix` del texgen di schermo (`TD3MatrixProduct`), le scale della luce. Piano di taglio e texgen di
  schermo negli scenari sintetici hanno valori esatti (assi allineati, traslazioni intere); le scale della luce di
  `depth_mirror` no: `overBright` = 1200/999 (`#3F99C0F6`), `lightScale` `#3FD51EB8` e il colore `1/overBright` nell'
  impronta di `glColor4fv` coincidono a Win32 e Win64. Un piano o una matrice non esatti potrebbero differire
  nell'ultimo bit tra l'x87 del C++ e l'SSE di Win64 (non provato).
- **Limite del contratto per la fetta 6**: `ID3BackendViewPasses.DrawShaderPasses` non restituisce nulla; nel C++
  `RB_STD_DrawShaderPasses` restituisce le superfici fatte e decide la seconda chiamata (`r_skipAmbient`,
  `r_skipPostProcess`): qui la seconda chiamata viene dalla seconda passata `ShaderPasses` del piano.
- **Non provato**: nessun contesto GL vero (ne' finestra ne' driver), nessun collegamento al gioco (fetta 9),
  nessuna luce reale, nessun texgen di schermo o cubo su dati veri (mars_city1 non ne ha negli stadi perforati).
  **Nessun adattatore di produzione** da `TD3SceneResult` a `TD3BackendView`: quello che c'e' e' nel test
  `TTestD3RenderMarsCityBackend.AddView` e copre le sole aree (matrice identita': niente entita', luci, piani di
  taglio); va scritto con il collegamento. `DelphiDoom.OpenGl.Recorder.Thunks.pas` e' generato: in caso di conflitto
  di unione si rilancia `Genera-Thunks.ps1`, non si unisce a mano.
- **Test**: `Tests.D3Backend` 84 (40 nuovi: `cull_invalidate`, parita' 5 + mars_city1 1, dispositivo, cache, scala, texturing, immagini
  nello stato, backend, impostazioni, tipi), Win32 e Win64; i 13 scenari della fetta 1 sono rimasti uguali con i campi
  nuovi di `tmu_t` nello stato. `Tests.D3Render` (che ha l'esportazione di mars_city1) 190 verdi a Win32.

## Fetta 3 (2026-12-19): ciclo delle luci e ombre a stencil

- **Cosa c'e'**: `TD3LightInteractionPass` (`RB_ARB2_DrawInteractions`: per ogni passata `BeginLight` del piano lo
  stencil pulito allo scissor della luce se ha ombre, altrimenti `glStencilFunc(GL_ALWAYS, 128, 255)`; con
  `r_useShadowVertexProgram` `glEnable`/`glBindProgramARB(VPROG_STENCIL_SHADOW = 5)` prima di **ognuna** delle due
  passate d'ombra anche senza ombre, come il C++; ombre globali, interazioni locali, ombre locali, interazioni globali,
  traslucide con `GLS_DEPTHFUNC_LESS`, `r_skipTranslucent`), `TD3StencilShadowPass` (`RB_StencilShadowPass`,
  `RB_T_Shadow`, `RB_DrawShadowElementsWithCounters` senza index buffer e contatori), `TD3ShadowCache`
  (`R_CreateVertexProgramShadowCache` con `idSIMD_Generic::CreateVertexProgramShadowCache`, `R_CreatePrivateShadowCache`;
  blocchi di `TD3ShadowCacheVertex` a 16 byte, maniglie da 1, come `TD3VertexCache`), `TD3SurfaceChainRenderer`
  (`RB_RenderDrawSurfChainWithFunction` su `TD3SurfaceChainLink`, riusabile dalla fetta 5), `TD3DepthHack` (i tre depth
  hack, ora condivisi: `TD3SurfaceListRenderer` li chiama, i 5 golden della fetta 2 sono rimasti uguali),
  `ID3LightPassSettings`/`TD3LightPassSettings` (`r_shadows`, `r_useExternalShadows`, `r_showShadows`,
  `r_shadowPolygonFactor`/`Offset`, `r_useDepthBoundsTest`, `r_useShadowVertexProgram`, `r_useTwoSidedStencil`,
  `r_skipTranslucent`), `TD3BackendFactory.CreateLightInteractionPass`. Contratto nuovo:
  `ID3BackendInteractionDrawer.CreateDrawInteractions(Vista, Luce, Lista)` = `RB_ARB2_CreateDrawInteractions` (fetta 5),
  chiamato per ogni lista anche vuota come il C++. Ingresso: `TD3BackendLight.Shadows` (`TD3BackendLightShadows` di
  `Shadow.Types`: scissor, `globalLightOrigin`, `viewInsideLight`, `viewSeesShadowPlaneBits`, ombre globali e locali come
  `TD3BackendShadowSurface`). `ID3GlDevice` + 5 funzioni (45): `StencilOp`, `BindProgram`, `ProgramEnvParameter4fv`,
  `DepthBounds`, `Color3f` (i thunk c'erano gia': `Genera-Thunks.ps1` non rilanciato); `TD3GlConfig` +
  `DepthBoundsTestAvailable` (falso in `Make`) e `StencilWrapAvailable` (vero: `tr.stencilIncr/Decr`).
- **Il doppio stencil non esiste nel sorgente GPL**: `qglActiveStencilFaceEXT` e' solo caricato in
  `RenderSystem_init.cpp`, `r_useTwoSidedStencil` serve solo a un messaggio all'avvio; `RB_T_Shadow` disegna le due facce
  in due chiamate (`GL_Cull` davanti e dietro). La "scelta del metodo" e' il flag `external`: senza tappi (o senza i
  tappi davanti) e senza precarico se la vista non e' nella proiezione dell'ombra o, per un volume non infinito, fuori
  dalla luce; altrimenti il "patent-free work around" (precarico con `stencilDecr` davanti e `stencilIncr` dietro sul
  depth fail e pass, poi depth pass). `r_useTwoSidedStencil` e' una cvar inerte: lo scenario `stencil` ha due disegni con
  0 e 1 e il test `DovrebbeIgnorareIlDoppioStencilComeLOriginale` prova che il golden del C++ li ha uguali. La tabella §3
  di `docs\DOOM3_BACKEND_ARB2.md` (due facce con `glActiveStencilFaceEXT`) non corrispondeva al sorgente.
- **Oracolo**: `Tools\Verifica\255\Build-Harness-StencilShadow.ps1` + `harness_stencilshadow.cpp` tagliano il codice vero
  (`RB_ARB2_DrawInteractions`, `RB_StencilShadowPass`, `RB_T_Shadow`, `RB_DrawShadowElementsWithCounters`,
  `RB_RenderDrawSurfChainWithFunction`, i tre depth hack, `R_Create*ShadowCache`, `idSIMD_Generic::
  CreateVertexProgramShadowCache`, le sei funzioni di stato di `tr_backend.cpp`, `BindNull`, `idScreenRect::Equals`,
  `R_GlobalPointToLocal`, `program_t`, `programParameter_t`); l'encoder e gli stub `qgl*` sono **copiati** da
  `harness_backend.cpp` (non tagliati: un altro agente puo' aggiungere gli stessi stub li') con `glStencilOp`,
  `glProgramEnvParameter4fvARB`, `glDepthBoundsEXT`; `RB_ARB2_CreateDrawInteractions` e' uno stub `PASS` con luce, lista,
  numero di superfici e `backEnd.depthFunc`. Scenari in `Tests\Data\D3Backend\shadow\scenarios` (grammatica in
  `README.txt`): `external` (`r_useExternalShadows` 0/1/2, dentro e fuori dalla proiezione e dalla luce, turbo e statico,
  piani visti si' e no, locale), `spaces` (quattro spazi con traslazione e rotazione esatte per l'origine della luce del
  programma, stesso spazio di seguito, weapon e model depth hack, scissor che cambia, ombra senza cache con l'origine gia'
  scritta, zero indici senza tappi, `r_singleTriangle`, `r_useScissor` 0, vista specchio), `stencil` (senza stencil wrap,
  depth bounds con e senza `r_useDepthBoundsTest`, offset spento, solo fattore, entrambi, doppio stencil 0 e 1, vertex
  program spento, `r_shadows` 0), `show` (`r_showShadows` 1/2/3 con `overBright` 1, 2 e 1200/999, ogni ramo dei colori),
  `lights` (luci di nebbia e fusione e senza interazioni saltate, senza ombre, solo locali, solo traslucide, solo ombre
  locali, `r_skipTranslucent`, vertex program spento, vista senza luci). `TTestD3BackendShadowParity`: **5 scenari uguali
  riga per riga** (2511 righe) a Win32 e Win64; il test e' stato visto fallire cambiando un bit di un colore del golden.
- **mars_city1** (dati commerciali, solo a richiesta): con `DD_D3SHADOW_FOLDER=<cartella fuori dal repository>`
  `TTestD3RenderMarsCityFrontend.DovrebbeScrivereUnaVistaConOmbrePerIlBackend` (Tests.D3Render) scrive `mars_city1.scn`:
  dal mondo con la geometria, le 460 luci puntiformi e i modelli del `.proc`, la vista di `info_player_start` (delle otto
  direzioni) con piu' volumi, 135 gradi: 32 luci, 25 volumi di 21 luci (4 sui vertici raddoppiati del programma, 21 con
  vertici propri), con le cvar di default 22 esterni (5 senza tappi, 17 senza i tappi davanti) e 3 con precarico; uno
  spazio per entita' con la matrice della sua definizione (`GetRenderEntity`, `AxisToModelMatrix`). `Build-Harness-
  StencilShadow.ps1 -NoBuild -External <cartella>` scrive il golden, `TTestD3BackendMarsCityShadows` lo confronta: **860
  righe uguali a Win32 e Win64** (56 `glDrawElements`, 25 origini della luce); lo scenario esportato a Win64 e' identico
  byte per byte a quello a Win32. Cancellare la cartella dopo. Cosa prova: la logica del backend su volumi, luci,
  scissor e spazi veri del frontend; **non** prova il calcolo dei volumi (gia' provato in D3Render) ne' le profondita'
  dei rettangoli (zmin/zmax sono 0 dal frontend, non portati: la configurazione esportata non ha il depth bounds test).
- **Frontend (D3Render)**: `TD3SceneLight.ViewSeesShadowPlaneBits` (prima non calcolato) e `GlobalLightOrigin`;
  `TD3FrontendView.ViewSeesShadowPlaneBits` porta il ciclo di `R_SetLightDefViewLight` sui piani 5 dei frustum d'ombra
  (`INSIDE_LIGHT_FRUSTUM_SLOP` 32, 63 dentro la luce). **Non confrontato con il C++**: il valore entra nello scenario di
  mars_city1 e i due lati leggono lo stesso numero (17 dei 25 volumi scelgono 'senza tappi davanti' su di lui); e' il
  ciclo del sorgente sui frustum di `TD3ShadowFrustumBuilder` (con la loro parita'), provato da
  `TTestD3RenderShadowPlaneBits` (4 test, attesi calcolati a mano: dentro la luce 63, un piano oltre l'occhio, un piano a
  12 unita', un piano a 32 unita' esatte non acceso). `Doom3 -headless` su mars_city1: cifre invariate (337 ombre, 25505 e
  25488 aggiornamenti a Win32 e Win64 come prima).
- **Difetti conservati** (nei golden): `PP_LIGHT_ORIGIN` si scrive prima del controllo della cache (anche per una
  superficie che poi non disegna) e solo quando lo spazio cambia; lo stencil si pulisce anche con `r_shadows` 0; con
  `r_showShadows` gli stati di stencil del precarico non si fanno e il colore e' `0.1/overBright` in double;
  `GL_Cull(CT_FRONT_SIDED)` a fine passata; `r_shadowPolygonOffset` -1 (default) da' sempre `glPolygonOffset(0, 1)` e
  `GL_POLYGON_OFFSET_FILL`.
- **Differenze dall'originale**: una luce di una passata fuori da `View.Lights` e una maniglia della cache d'ombra
  sconosciuta danno `ED3BackendException`; nessun index buffer per le ombre (`r_useIndexBuffers` 0), nessun contatore
  `backEnd.pc`; il ciclo e' guidato dalle passate `BeginLight` del piano (che ha gia' saltato nebbia, fusione e luci
  senza interazioni) e lo stencil si pulisce secondo le ombre di `TD3BackendLight.Shadows` (non secondo
  `TD3DrawPass.ClearStencil`, che dice la stessa cosa dal frontend); `tr.backEndRendererHasVertexPrograms` e' vero (ARB2).
- **Precisione**: l'origine della luce nello spazio della superficie (`R_GlobalPointToLocal` = `TD3Transform`) e' esatta
  negli scenari sintetici (assi allineati, traslazioni intere) e su mars_city1 (25 su 25 uguali bit per bit a Win32 e
  Win64); i 5 spazi della vista di mars_city1 sono **tutti ad assi allineati** (identita', con un -0 in 4: entita' con
  ngle 0), quindi su dati veri la rotazione arbitraria non e' provata: potrebbe differire nell'ultimo bit tra l'x87
  del C++ e l'SSE di Win64.
- **Non provato**: nessun contesto GL vero, nessun `shadow.vp` (i programmi sono della fetta 4: qui si lega il nome 5),
  nessun collegamento a `Doom3` (fetta 9), le interazioni (fetta 5: stub). Il percorso CPU (`r_useShadowVertexProgram`
  0) e' provato solo nel backend: il frontend fa i volumi del vertex program per default.
- **Test**: `Tests.D3Backend` 104 (20 nuovi: parita' 6, cache d'ombra 6, ciclo e ombre con finti 7, mars_city1 1; il
  conteggio del dispositivo e' 45), Win32 e Win64; `Tests.D3Render` 205 (5 nuovi) e `Tests.D3Game` 202 a Win32 e Win64.
