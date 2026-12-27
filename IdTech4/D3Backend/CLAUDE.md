# IdTech4\D3Backend — note per Claude

Backend ARB2 di Doom 3 (issue #255, fase 8; progetto e fette in `docs\DOOM3_BACKEND_ARB2.md`). Strato: modulo
`IdTech4` (`docs\Strati.psd1`); usa `Framework\Sistema\OpenGlBinding` e il suo `Recorder` (L3), `Framework\Base\Logging`
(L0), `IdTech4\Decl` (i `GLS_*`, `TMaterialCullType`, `TMaterialStage`) e, dalla fetta 2, `IdTech4\D3Render`
(`TD3ScreenRect`, `TD3Matrix4`, `TD3Transform`, `TD3MatrixProduct`, `TD3DrawPass`; `D3_SS_SUBVIEW` di `Frontend.Types`). **Collegato dalla fetta 9** (2026-12-23):
`Doom3 -record` (dispositivo che registra) e `Doom3 -glwindow` (contesto vero, mai eseguito) lo usano attraverso
`TD3BackendRenderer`; dalla fetta 9 usa anche `Framework\Formati\Texture` (`R_LoadImage`), `Framework\Formati\Imaging`
(programmi delle immagini), `Framework\Formati\Cinematic` (RoQ) e `Framework\Matematica\IdLib` (file system).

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
  `TD3BackendShadowSurface`; dal 2026-12-20 scissor, origine e `viewInsideLight` sono solo in `Parms`: vedi fetta 5). `ID3GlDevice` + 5 funzioni (45): `StencilOp`, `BindProgram`, `ProgramEnvParameter4fv`,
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
## Adattatore della scena (2026-12-19, ondata P2): da `TD3SceneResult` a `TD3BackendView`

- **Cosa c'e'**: `TD3BackendSceneAdapter` (`SceneAdapter`, GPL v3): `View(Scene)` e `Commands(Scene)` (le sottoviste con
  una vista prima, in profondita', con `RC_COPY_RENDER` dopo uno stadio remoto, specchio o xray e niente dopo lo specchio
  di una superficie `SS_SUBVIEW`, poi `RC_DRAW_VIEW` della vista), `BeginFrame` (dimentica le maniglie della cache del
  fotogramma prima). `TD3BackendViewSpaces` (`ViewSpaces`, GPL v3): **uno spazio per ogni entita' della vista** (anche
  i modelli `_areaN`, ognuno il suo `viewEntity_t`: il backend ricarica la matrice a ogni cambio di spazio) con
  `R_AxisToModelMatrix` e `myGlMultMatrix` sulla matrice del mondo, e lo spazio del mondo (prelight) aggiunto dopo, la
  prima volta che serve, con `modelMatrix[15]` a 0 come il `memset` di `R_SetViewMatrix`. `TD3BackendDeclMaterial(s)`
  (`DeclMaterial` GPL v3, `DeclMaterials`): `ID3BackendMaterial` e `ID3BackendLightMaterial` sopra `IdTech4\Decl`
  (`FindType` con `MakeDefault`, un oggetto per nome), immagini degli stadi e immagine di attenuazione (`TR_CLAMP`)
  chieste a un `ID3BackendImageResolver` (il caricamento e' la fetta 4: oggi il chiamante da' le immagini gia' caricate;
  i nomi sono quelli del materiale, `.tga` compreso, e uno stadio senza mappa ha `_default` come lo da' `ParseStage`).
  `TD3DrawVertConverter` (`DrawVertConverter`): i vertici del frontend nei 60 byte di `TD3DrawVert`, campo per campo.
- **Contratti nuovi**: `ID3BackendMaterials`, `ID3BackendImageResolver`, `ID3BackendLightMaterial`, `ID3VertexCacheAllocator`
  (lo implementa `TD3VertexCache`: il lato che scrive il frontend), `ID3BackendSpaceMap`, `ID3BackendShadowAdapter`;
  `TD3BackendLightParms` (`LightParms.Types`). **`View.Types` cambiata** (in coda a `TD3BackendLight`): le tre liste
  `LocalInteractions`, `GlobalInteractions`, `TranslucentInteractions` (`TD3BackendSurface` sui triangoli di luce, con la
  maniglia della cache della superficie ambiente: `lightTris->ambientCache = ambientTris->ambientCache`) e `Parms`
  (scissor, `viewInsideLight`, `viewSeesGlobalLightOrigin`, proiettata, nebbia, fusione, `globalLightOrigin`,
  `lightProject[4]` rifatti da `TD3RenderLightLocal.Derive` sui parametri della luce, `fogPlane`, `frustumTris` nella
  cache per una luce di nebbia come `R_AddLightSurfaces`).
- **Ombre**: non sono dell'adattatore. Il punto e' `ID3BackendShadowAdapter.AdaptShadows(SceneLight, Spaces, var Light)`,
  chiamato per ogni luce dopo il resto; senza adattatore una luce con ombre e' `ED3BackendException` (scelta voluta:
  nessun ripiego silenzioso). **Sovrapposizione da risolvere all'unione** con la fetta 3 (altro agente, in corso):
  `TD3BackendLight.Shadows` della fetta 3 ha anche scissor, origine della luce e `viewInsideLight`, che qui sono in
  `Parms`; uno dei due va tolto, e la fetta 3 implementa `ID3BackendShadowAdapter` con `TD3ShadowCache`. **Risolta il
  2026-12-20** (fetta 5): una sola copia in `Parms`, `TD3BackendShadowAdapter` di produzione.
- **Vertici**: una superficie con `ID3SurfaceVertexes` (i `.proc` e i modelli dei file con i vertici interi da questa
  ondata, MD5, particelle) da' i vertici interi; una senza (finti, `TD3SurfaceModel`) posizioni e `st` con il resto a 0
  (contate in `PartialSurfaces`); una decalcomania ha i suoi vertici in ogni vista (i colori della vista); un blocco
  della cache per superficie e per fotogramma (chiave l'indirizzo dell'`ID3TriSurface`, tenuta viva fino a `BeginFrame`).
- **Non fatto** (dichiarato): `modelDepthHack` e `weaponDepthHack` restano spenti (non sono in `TD3RenderEntityParms`).
  Il C++ calcola il primo in `R_AddModelSurfaces` per un modello dinamico con `depthHack` (`depthHack * (1 - ndc.z)`
  dell'origine) e la `viewEntity` lo copia quando nasce, cioe' **prima** del calcolo della vista: vale quello della vista
  precedente, e un `UpdateEntityDef` del gioco lo rimette a quello del gioco. Va portato nel frontend (stato della
  definizione), non nell'adattatore. **Su mars_city1 conta**: 4 superfici di particelle con `depthHack` nelle 8 viste
  (`mc1_*` di `chang.prt` ne hanno); il C++ le disegnerebbe con `RB_EnterModelDepthHack` (una matrice di proiezione in
  piu' a ogni cambio di spazio, anche nel riempimento della profondita'), quindi l'uguaglianza delle 2461 righe vale per
  la scena con `modelDepthHack` 0, non per il gioco vero; le gui (`GuiSurfaces`) non sono
  superfici del frontend e non si disegnano (contate in `GuiSurfaces`); `RC_COPY_RENDER` resta l'eccezione della fetta
  8; i vertici di una superficie MD5 non illuminata hanno comunque le tangenti (il C++ le deriva solo se illuminata: non
  cambia nulla per profondita' e passate degli shader); il colore dei vertici di un `.proc` e' 0 (nel C++ memoria non
  inizializzata); nessuna fabbrica: l'adattatore si crea con le sue dipendenze (il composition root e' la fetta 9).
- **Prova con finti**: `Tests\DelphiDoom.Tests.D3BackendScene` (progetto nuovo, in `build.bat` e nel gruppo: ha i percorsi
  del motore intero; 29 test) `D3Backend.SceneAdapter` 17, `DeclMaterial` 7, `DrawVertConverter` 4, `SceneMarsCity` 1:
  **29 verdi a Win32 e a Win64**, con i tre confronti col C++ di mars_city1 uguali a entrambe. I test delle librerie
  toccate stanno nei loro progetti: `D3Render.DrawVertTriSurface` 6 e `D3Render.ProcAreaModelDrawVerts` 3 in
  `Tests.D3Render` (209), `Models.DeformBuilderPolarity` 2 in `Tests.Models` (741).
- **Prova su mars_city1** (`D3Backend.SceneMarsCity`, salta senza dati): motore di `Doom3 -headless`, 100 fotogrammi, le
  8 viste del riepilogo dall'occhio del giocatore: 386 spazi (378 entita' e uno del mondo per vista), 587 superfici ambiente (0 senza vertici interi), 54 luci,
  736 interazioni, 337 ombre (non disegnate: fetta 3), 32 gui, 0 copie di stadi, 4 superfici di particelle con
  `depthHack` (disegnate senza: vedi sopra), 195 blocchi di vertici, 2461 righe GL.
  (1) **Lo scenario esportato** (`TTestD3BackendScenarioWriter`) rigiocato da `TTestD3BackendScenario` da' le stesse 2461
  righe del backend sui comandi dell'adattatore. (2) Con `DD_D3BACKEND_SCENE_FOLDER=<cartella fuori dal repository>`
  (dati commerciali) e `Build-Harness-Backend.ps1 -NoBuild -External <cartella>`: **il vero backend** sullo scenario da'
  le stesse 2461 righe (impronte di indici, posizioni e `st` di ogni `glDrawElements`, matrici, scala della luce dalle
  luci vere). (3) `Build-Harness-BackendScene.ps1 -External <cartella>` (+ `harness_backendscene.cpp`, ricetta della 108,
  circa 3 minuti): il `.proc` letto dal **vero `idLexer`** come `ParseModel`, `FinishSurfaces` (lati posteriori) e il vero
  `R_CleanupTriangles` su ogni `_areaN`: **1788 superfici, 66487 righe, vertici interi (posizione, st, normale, due
  tangenti, colore) uguali bit per bit**; `R_SetViewMatrix`, `R_AxisToModelMatrix` e `myGlMultMatrix` sugli 8 occhi e
  sulle 378 entita' delle viste: matrici dei modelli esatte, vista e model view entro 4 ULP di 4096 (316 righe non
  esatte, scarto massimo 0,00098: nelle viste a 45 gradi la traslazione cancella prodotti di migliaia; bcc32c arrotonda
  a float il primo prodotto, Delphi no; MSVC non provato). Stessi numeri a Win32 e a Win64.
- **Cosa e' provato con dati indipendenti e cosa no**: indipendenti dal Delphi sono il `.proc` (il C++ lo legge da se') e
  le operazioni del C++ (pulizia, tangenti, matrici); **condivisi** sono i flag dei materiali (`ShouldCreateBackSides`,
  `UseUnsmoothedTangents` scritti dal Delphi in `materials.txt`), gli occhi e le posizioni delle entita' (`spaces.in.txt`)
  e l'intero scenario del backend (la logica del frontend, quali superfici e luci, registri, scissor, sort, non e'
  confrontata col C++ qui: ha le sue parita' in `IdTech4\D3Render`). Le liste delle luci (interazioni) e i loro `Parms`
  non sono consumate dal backend della fetta 2: provate solo con i finti. I vertici confrontati col C++ sono quelli delle
  `_areaN`: quelli dei modelli dei file (`Keep`), degli MD5 e delle particelle no. L'esportazione della fetta 2
  (`TTestD3RenderMarsCityBackend`, solo aree in un solo spazio: meno caricamenti di matrice del gioco vero) resta com'era;
  la prova di questa ondata la sostituisce come prova della scena.
- **Difetto trovato** (in `Framework\Formati\Models`, corretto): `TStaticDeformBuilder.NegativePolarity` non arrotondava
  a `Single` le differenze delle coordinate di texture (nel C++ sono `float d0[5], d1[5]`): una faccia con le `st`
  allineate (`_area12`, superficie 43, `stainwallfade`) aveva area negativa invece di 0 e separava 3 vertici speculari in
  piu'. Ora differenze in `Single`, prodotti in `Double` (segno esatto a Win32 e Win64). Test che fallisce senza.
- **Trappola Win64 trovata** (in `TD3ProcAreaModel`, corretta): `0 - n` di `R_ReverseTriangles` con lo zero letterale e'
  fuso da dcc64 in `-n` e dava `-0` nelle normali dei lati posteriori (1515 righe di vertici diverse dal C++ a Win64,
  nessuna a Win32); lo zero e' una costante tipizzata. Il test `D3Render.ProcAreaModelDrawVerts` fallisce a Win64 con lo zero letterale
  (provato: `-2147483648` invece di 0) e passa con la correzione.

## Fetta 4 (2026-12-20, ondata Q1): programmi ARB e immagini come texture

- **Cosa c'e'** (unit nuove; GPL v3 quelle portate dal C++): `TD3ArbPrograms` (`ArbPrograms`, contratto
  `ID3ArbPrograms`: la tabella `progs[]` come stato dell'oggetto con i 18 programmi dell'originale, `R_LoadARBProgram`,
  `R_FindARBProgram`, `R_ReloadARBPrograms_f`, `R_ARB2_Init`; `SetConfig` perche' l'originale legge `glConfig` a ogni
  chiamata), `ID3ProgramSource` (`fileSystem->ReadFile`), `TD3ConsolePrinter` (`common->Printf` a pezzi: una riga al log a
  ogni a capo, il resto aspetta), `Programs.Types` (`program_t`, `progDef_t`, `TD3ProgramConfig`); `TD3GlImage` (`GlImage`:
  `GenerateImage`, `GenerateCubeImage`, `GetDownsize`, `SetImageFilterAndRepeat`, `PurgeImage`, `Bind` con il caricamento su
  richiesta del generatore come `ActuallyLoadImage`, `MakeDefault`), `TD3ImageFormatSelector` (`SelectInternalFormat`),
  `TD3ImageGenerators` (le funzioni di `Image_init.cpp` delle immagini di `idImageManager::Init`), `TD3GlErrorCheck`
  (`GL_CheckErrors`), `ID3ImageSettings`/`TD3ImageSettings` (le cvar `image_*`, i filtri di `ChangeTextureFilter`,
  `r_ignoreGLErrors`, `com_developer`), `ID3GeneratedImage` + `TD3ImageGenerator` (il `generatorFunction`: anche i file
  arriveranno cosi', da un generatore che legge i pixel), `Image.Types` (`TD3ImageConfig`, `D3_TEXTURE_NOT_LOADED`).
  `ID3GlState.ForgetTextureBindings` (fine di `PurgeImage`). `ID3GlDevice` + 10 funzioni (55): `GetError`, `GetIntegerv`,
  `GetString`, `ProgramString`, `GenTextures`, `DeleteTextures`, `TexImage2D`, `TexParameterf`, `TexParameteri`,
  `TexParameterfv`; le prime che **rispondono**: `TD3RecordingGlDevice` le chiede a un `ID3GlDriverAnswers` iniettato
  (`TD3GlDriverAnswers`: code di risposte, altrimenti nessun errore, posizione -1 per `GL_PROGRAM_ERROR_POSITION_ARB`, testo
  vuoto, texture 1, 2, 3...; il costruttore con il solo registratore usa questo). Registratore: thunk di `glGetError` e
  `glTexParameterfv` (`Genera-Thunks.ps1`, 106; una funzione senza argomenti ora e' chiamata con `()`); nessuna regola nuova
  dell'encoder (`glTexParameterfv` resta `ptr`).
- **Oracoli**: `Tools\Verifica\255\Build-Harness-Programs.ps1` + `harness_programs.cpp` (tagliati `program_t`,
  `progDef_t`, `MAX_GLPROGS`, `progs[]`, le quattro funzioni di `draw_arb2.cpp`, `idStr::StripFileExtension` e `idStr::Icmp`;
  file system sul disco, console a righe come `TD3ConsolePrinter`, `\r` scritto come testo); scenari in
  `Tests\Data\D3Backend\programs\scenarios` (`builtin`, `errors`, `find`, `config`) su programmi **scritti per il test** in
  `programs\glprogs` (due programmi in un file, solo `\n`, `END` dentro `BLENDING`, file senza programma di frammento, file
  vuoto, uno 0 prima dell'`END`, intestazione senza `END`, cartella con un punto; `-text` in `.gitattributes`: i byte sono
  nelle impronte). `Build-Harness-Images.ps1` + `harness_images.cpp` (tagliati gli enum, `glstate_t`, `GL_SelectTexture`,
  `mipBlendColors`, `MakePowerOfTwo` e otto membri di `idImage` di `Image_load.cpp`, le funzioni da `R_RampImage` a
  `R_QuadraticImage` di `Image_init.cpp`, `R_SetBorderTexels`/`R_MipMap`/`R_BlendOverTexture`, `GL_CheckErrors`, la tabella
  e `idMath::Init/InvSqrt/Sqrt/Fabs`; `idImage` e' una classe finta con i membri letti; `ActuallyLoadImage` e' il solo ramo
  del generatore); scenari in `Tests\Data\D3Backend\images\scenarios` (`builtin`: le 18 immagini del motore piu' i casi di
  `com_developer` e `image_useNormalCompression`; `generate`: formato di ogni profondita' e tipo di pixel con e senza
  compressione, `image_useAllFormats`, riduzioni, limite dell'hardware, bordi, filtri, anisotropia, LOD bias, livelli
  colorati, senza contesto; `cube`; `bind`: unita' fisse e di immagine, `PurgeImage`, `GL_CheckErrors` con 10 errori).
  `TTestD3BackendProgramsParity` **4 scenari** e `TTestD3BackendImagesParity` **4 scenari uguali riga per riga** (1683 righe;
  ogni `glTexImage2D` con l'impronta FNV-1a dei pixel del livello) a Win32 e a Win64; entrambi visti fallire cambiando una
  cifra di un'impronta del golden.
- **Programmi veri** (dati commerciali, solo a richiesta): `Build-Harness-Programs.ps1 -NoBuild -External <cartella>` estrae
  `glprogs/*` da `pak000.pk4` (lettore zip di .NET) e fa girare il C++ vero su `programs\real\real.scn` (avvio del renderer,
  i programmi che i materiali nominano, le dimensioni dei file); con `DD_D3PROGRAMS_FOLDER=<cartella>`
  `TTestD3BackendArbProgramsRealData` (Tests.D3BackendScene) legge gli stessi programmi **dal pk4 con il file system di
  `Framework\Formati\Wad`** (`TTestD3GameFsProgramSource`) e confronta: **235 righe uguali a Win32 e a Win64**: i 15 testi
  dati a `glProgramStringARB` (impronta e lunghezza di ognuno: 2856 byte il vertex program di `test.vfp`, 413 `shadow.vp`...),
  `File not found` per `arbVP_glasswarp.txt`, `arbFP_glasswarp.txt` e `megaTexture.vfp`, gli identificativi (37..44 per gli
  otto programmi di `heatHaze*` e `colorProcess`), e per i 15 file byte, righe e `;` (un controllo incrociato dei due lettori,
  non codice dell'originale). Cancellare la cartella dopo.
- **Difetti conservati** (nei golden): un programma nuovo ha `PROG_USER + indice` **prima** del controllo
  dell'estensione e dell'intestazione: senza `GL_VERTEX_PROGRAM_ARB`, o con un file senza `!!ARBvp`, `FindProgram` da' un
  identificativo diverso da 0 di un programma mai caricato; senza contesto (`isInitialized` falso) l'identificativo resta 0
  e il nome resta sulla riga della console (i nomi si accodano); un file mancante resta in tabella con 0 e un `reload` lo
  rilegge; `END` e' il primo `strstr` anche dentro una parola; uno 0 nel file chiude il testo; un nome di oltre 63
  caratteri e' troncato in tabella e non si ritrova mai (ogni ricerca aggiunge una riga); `StripFileExtension` taglia anche
  a un punto di una cartella (`old.v2/glow` si trova come `old`); dopo l'errore, `error at %i:` stampa il resto del
  programma senza a capo finale (si attacca alla riga dopo). `_alphaRamp` ha `R_RampImage` (`R_AlphaRampImage` non e' mai
  usata); un'immagine 16 x 2 con `maxTextureSize` 4 scende a 4 x 0 in `GetDownsize` e arriva a `R_MipMap` di 1 x 1
  (`common->FatalError`); `Bind` senza contesto lega `TEXTURE_NOT_LOADED` (4294967295); i `(byte)` delle immagini della
  nebbia tengono gli 8 bit bassi (`LowByte`).
- **Differenze dall'originale**: con la tabella piena il C++ legge `progs[200]` (fuori dall'array) prima del controllo di
  `MAX_GLPROGS`: nell'harness ha proseguito scrivendo oltre la tabella, senza errore; qui il 183esimo programma dei materiali
  e' `ED3BackendException` (test con finti, nessun golden); un target che non e' di programma e' `ED3BackendException` (il C++
  legge `start` non inizializzato); la tavolozza a 8 bit delle normal map (`GL_COLOR_INDEX8_EXT`, solo con
  `image_useNormalCompression` 1 e `sharedTexturePaletteAvailable`, percorsi NV) e' `ED3BackendException` su entrambi i lati;
  `R_MipMap` di 1 x 1 e' `ED3BackendException` con il testo del C++ (il controllo e' in `TD3GlImage`: il messaggio di
  `TImagingRgbaSampler` ha uno spazio in piu'); `R_SetBorderTexels` e' riscritta in `TD3GlImage` (privata in
  `TImagingRgbaSampler`).
- **Non fatto (dichiarato)**: `idImageManager` (tabella dei nomi, `ImageFromFunction` con `image_preload`,
  `ImageFromFile`, `GetImage`, `ChangeTextureFilter`, `BindNull` resta in `TD3GlState`): le immagini si creano con
  `TD3GlImage.Create` e `TD3ImageGenerators.ByName`, il composition root (fetta 9) le mettera' in una tabella; il caricamento
  dei file (`R_LoadImageProgram`, TGA/JPG, programmi delle immagini), le DDS precompresse (`CheckPrecompressedImage`,
  `UploadPrecompressedImage`, `glCompressedTexImage2DARB`), le immagini parziali, i caricamenti in background e la LRU, le
  statistiche (`frameUsed`, `bindCount`), `com_purgeAll`, `image_writeTGA` e simili; `Generate3DImage` (nessun chiamante nel
  sorgente); `BindFragment`, `CopyFramebuffer`, `UploadScratch` (fette 6 e 8). `TD3ArbPrograms` non e' ancora usato dalle
  passate (fette 5 e 6) ne' dalla fabbrica.
- **Programmi che il brief nominava e che non esistono**: `progs[]` del sorgente GPL non ha programmi `diffuse` ne' `skybox` (i 18: `test`, `interaction`, `bumpyEnvironment`, `ambientLight` vertex e fragment, `shadow.vp`, `R200_interaction.vp`, quattro `nv20_*.vp`, `environment` vertex e fragment, `arbVP_glasswarp.txt`/`arbFP_glasswarp.txt`, che `pak000.pk4` non ha); il cielo e la mappa diffusa delle passate degli shader sono stato fisso e texgen (fetta 6), i programmi degli stadi (`heatHaze*`, `colorProcess`, `megaTexture`, che il pk4 non ha) arrivano da `FindProgram`.
- **Lavoro in parallelo**: la coda di `ID3GlDevice`/`TD3RecordingGlDevice`/`TD3GlDevice`, `backendNames` di `Genera-Thunks.ps1` e `Thunks.pas` sono toccati anche da altre fette: all'unione si uniscono gli elenchi e si rilancia `Genera-Thunks.ps1` (mai `Thunks.pas` a mano).
- **Rischio per le fette 5, 6 e 9**: gli identificativi dei programmi dei materiali (`PROG_USER + indice`) dipendono
  dall'ordine delle prime `FindProgram`, che nel C++ e' l'ordine di analisi dei materiali (`Material.cpp` chiama
  `R_FindARBProgram` quando legge lo stadio): un backend che li cercasse al disegno darebbe numeri diversi dal gioco.
  `TD3GlImage` passa `Self` al generatore come `ID3GeneratedImage`: va tenuta da un riferimento a interfaccia
  (`ID3BackendImage`), altrimenti il conteggio dei riferimenti la libera durante il primo `Bind`.
- **Precisione**: le immagini con float (`_fog` con `idMath::Sqrt` a tabella, `_fogEnter`, `_quadratic`, `_specularTable`,
  `_specular2DTable` con `pow`, `_normalCubeMap` con `InvSqrt`, `_ambient`) hanno impronte dei pixel uguali al C++ a Win32
  e a Win64 (bcc32c con le opzioni di default dello script); i valori sono scritti variabile per variabile in `Single` dove il C++ ha un `float`. MSVC non
  provato.
- **Non provato**: nessun contesto GL vero ne' driver (i programmi non sono mai stati compilati da un driver: gli errori
  sono le risposte scritte negli scenari), nessuna texture vera, nessun collegamento a `Doom3` (`Doom3 -headless` non
  rilanciato: nessuna unit di questa fetta e' nel programma).
- **Test**: `Tests.D3Backend` 155 (51 nuovi: parita' dei programmi 4 e delle immagini 4, `ArbPrograms` 11, `GlImage` 9,
  `ImageFormatSelector` 6, `ImageGenerators` 4, `GlErrorCheck` 3, `GlDeviceResources` 4, `ConsolePrinter` 3,
  `GlDriverAnswers` 2, `ImageSettings` 1), Win32 e Win64; `Tests.D3BackendScene` 30 (1 nuovo, salta senza
  `DD_D3PROGRAMS_FOLDER`), `Tests.OpenGl` 258 a Win32 e Win64.
## Fetta 6 (2026-12-20, ondata Q2): passate degli shader, texgen, nebbia, fusione e scala della luce

- **Cosa c'e'**: `TD3ShaderPass` (`ShaderPass`: `RB_STD_DrawShaderPasses`, `RB_STD_T_RenderShaderPasses`,
  `RB_SetProgramEnvironment`, `RB_SetProgramEnvironmentSpace`, `RB_BindVariableStageImage`), `TD3FogLightPass`
  (`FogLightPass`: `RB_STD_FogAllLights`, `RB_FogPass`, `RB_T_BasicFog`, `RB_BlendLight`, `RB_T_BlendLight`,
  `RB_RenderTriangleSurface`), `TD3LightScalePass` (`LightScalePass`: `RB_STD_LightScale`), `TD3BackendViewPasses`
  (`ViewPasses`: `ID3BackendViewPasses` sulle tre classi e sul ciclo delle luci dato come `TD3BackendInteractionsProcedure`,
  cioe' `TD3LightInteractionPass.Draw` o un finto), `TD3SkyTexGen` (`SkyTexGen`: `R_SkyboxTexGen`, `R_WobbleskyTexGen` e
  l'impacchettamento delle coordinate nei blocchi della cache), `TD3ShaderPassSettings` (`r_skipAmbient`,
  `r_skipPostProcess`, `r_skipNewAmbient`, `r_skipFogLights`, `r_skipBlendLights`, `r_skipLightScale`), e
  `TD3BackendFactory.CreateViewPasses(Images, Cache, ShaderImages, Programs, Settings, Interactions)` (da chiamare prima di
  `CreateBackend` con le stesse immagini e la stessa cache: la tessitura degli stadi e' condivisa con la profondita').
  `TD3StageTexturing` ha ora **tutti i texgen del percorso ARB2**: cielo e cielo ondulato (`TexCoordPointer(3, GL_FLOAT,
  0, dynamicTexCoords)`), schermo e schermo2, vetro (programma frammento `FPROG_GLASSWARP` 18 sulle immagini scratch, la
  matrice ricaricata sull'unita' 1 alla fine), riflesso senza bump (`VPROG/FPROG_ENVIRONMENT` 2/12) e con bump
  (`..._BUMPY_ENVIRONMENT` 3/13, tangenti come attributi 9 e 10); le `ED3BackendException` della fetta 2 per questi texgen
  (anche negli stadi perforati della profondita') non ci sono piu'. I numeri dei programmi fissi sono quelli di `program_t`
  (come `VPROG_STENCIL_SHADOW` della fetta 3): si legano, il caricamento e' la fetta 4.
- **Il numero di superfici fatte** (il limite del contratto della fetta 2): `ID3BackendViewPasses.DrawShaderPasses(Vista,
  Prima, Quante): Integer` e' `RB_STD_DrawShaderPasses`; `TD3Backend` la chiama con tutte le superfici e poi con il resto se
  il numero e' minore, come `RB_STD_DrawView` (non piu' con le passate `ShaderPasses` del piano). `FogAllLights` scorre
  tutte le luci della vista come l'originale (le passate `FogLight`/`BlendLight` del piano restano un argomento non letto).
  Il finto `TTestD3BackendViewPasses` calcola il numero come lo stub di `harness_backend.cpp`: i 5 golden della fetta 2,
  mars_city1 della fetta 2 e la scena dell'adattatore sono rimasti uguali.
- **Contratti nuovi** (unit nuove): `ID3BackendShaderMaterial` (`ShaderMaterial.Intf`, letto con `Supports`: `HasAmbient`,
  `IsPortalSky`, `SuppressInSubview`, `CullType`, `BumpStageIndex`, `TexGenRegister`, `FragmentProgramImage`; un materiale
  senza e' `ED3BackendException`, mai un default; lo implementano `TD3BackendDeclMaterial` e il finto),
  `ID3BackendShaderPassImages` (`ShaderPassImages.Intf`: scratch, scratch2, fog, fogEnter, la copia in `_currentRender` e la
  sua dimensione di upload), `ID3BackendProgramNumbers` (`ProgramNumbers.Intf`: `R_FindARBProgram` per nome; **la
  realizzazione e' della fetta 4**, altro agente), `ID3ShaderPassSettings`. **`ID3GlDevice` + 13 funzioni in coda** (58):
  `ColorPointer`, `NormalPointer`, `VertexAttribPointer`, `EnableVertexAttribArray`, `DisableVertexAttribArray`,
  `ProgramLocalParameter4fv`, `TexEnvfv`, `Color3fv`, `PushMatrix`, `PopMatrix`, `BeginPrimitives` (`glBegin`),
  `EndPrimitives` (`glEnd`), `Vertex2f`; provate sotto i thunk del registratore come le altre. **Registratore**:
  `glColor3fv` (12 byte) e `glTexEnvfv` (16 byte per `GL_TEXTURE_ENV_COLOR`, 4 altrimenti) hanno una regola dell'encoder
  (35) e un thunk (`Genera-Thunks.ps1` rilanciato: 106).
- **`View.Types` cambiata** (campi in coda): `TD3BackendSpace.HasEntityDef`/`XrayIndex`, `TD3BackendSurface.DynamicTexCoords`
  (maniglia di `numVerts` `idVec3` impacchettati), `TD3BackendLight.FalloffImage`, `TD3BackendView.IsXraySubview`,
  `ViewOrigin`, `HasWorldSpace`/`WorldSpace`. **Adattatore**: coordinate del cielo calcolate come `R_AddDrawSurf`
  (`idMaterial::Texgen`, il primo stadio con un texgen; tempo `renderView.time * 0.001f`), occhio, xray della vista e indice
  xray delle entita', falloff dal materiale della luce, spazio del mondo aggiunto per una luce di nebbia
  (`TD3BackendViewSpaces.WorldSpace`).
- **Oracolo**: `Tools\Verifica\255\Build-Harness-ShaderPasses.ps1` + `harness_shaderpasses.cpp` (copia di
  `harness_backend.cpp`, non condiviso: la grammatica e' un soprainsieme) tagliano dal sorgente vero l'intero
  `RB_STD_DrawView` con le funzioni elencate sopra, `R_SkyboxTexGen` di `tr_light.cpp`, `RB_RenderDrawSurfChainWithFunction`,
  `RB_BindVariableStageImage`, `R_GlobalPointToLocal` e le costanti `DEFAULT_FOG_DISTANCE`/`FOG_ENTER` di `tr_local.h`; solo
  `RB_ARB2_DrawInteractions` e' uno stub (`PASS`), `idImage::CopyFramebuffer` scrive `COPYFRAMEBUFFER` (la copia e' della
  fetta 4). Scenari in `Tests\Data\D3Backend\shaderpasses\scenarios` (grammatica in `README.txt`): `stages` (condizione,
  stadio di luce, maschera (GL_ZERO, GL_ONE), add nero, blend trasparente, matrice, offset privato, colore dei vertici
  modulato e inverso con la seconda unita' e `glTexEnvfv`, stadio senza immagine, due facce e dietro, senza ambiente, portal
  sky, soppresso nella sottovista, spazi, scissor, depth hack, senza indici, senza cache, sottovista xray), `texgens`,
  `newstages` (parametri locali, immagini del programma con uno slot NULL, `r_skipNewAmbient`), `postprocess` (prima
  chiamata fino al primo post process, copia e seconda chiamata, prima superficie post process, `r_skipPostProcess`,
  `r_skipAmbient`, vista 2D, viewport non all'origine), `fog` (nebbia con frustum, distanza dall'alfa e di default, frustum
  senza cache, fusione con matrice e stadio spento, fusione senza superfici globali, `r_skipFogLights`, xray,
  `r_skipBlendLights`), `lightscale` (overbright da una luce oltre 999, specchio, `r_useScissor` 0, `r_skipLightScale`).
  `TTestD3BackendShaderPassParity` (con `TTestD3BackendScenario.Create(Linee, True)`: le passate vere di
  `CreateViewPasses`): **6 scenari uguali riga per riga (3305 righe) a Win32 e Win64**; il test e' stato visto fallire
  cambiando un bit di un `glTexGenfv` della nebbia e dell'impronta delle coordinate del cielo (`texcoord=.../36` dopo
  `glTexCoordPointer(3,$1406,0,ptr)`, la riga che prova `R_SkyboxTexGen`).
- **mars_city1** (dati commerciali, solo a richiesta): `TTestD3BackendSceneMarsCity` (Tests.D3BackendScene) rifa' le 8 viste
  della partenza e 8 viste dalle due piccole luci di nebbia della mappa (`light_5610`/`light_5614`, `fogs/basicfog`, raggio
  18 20 38; la mappa ha 3 luci `fogs/basicfog` e nessuna luce di fusione su 465 contate nel `.map`): 4 viste da 120 unita'
  e 4 dall'origine di `light_5610`; con un secondo backend con le passate vere (fattoria propria: le immagini dei materiali
  si legano allo stato della loro fattoria) le confronta con lo scenario scritto da `TTestD3BackendScenarioWriter` in modo
  shader (comandi della fetta 6, vertici interi) e rigiocato dal runner: 12967 righe uguali. Con
  `DD_D3SHADERPASSES_FOLDER=<cartella fuori dal repository>` (una cartella sua: l'harness esegue ogni `.scn` della
  cartella) scrive `mars_city1_shaderpasses.scn`, `Build-Harness-ShaderPasses.ps1 -NoBuild -External <cartella>` scrive il
  golden del C++: **12922 righe su 12967 uguali; le 45 diverse sono 34 `glProgramEnvParameter4fvARB($8620,5,...)`**
  (l'occhio nello spazio dell'entita' di `RB_SetProgramEnvironmentSpace`) **e 11 `glTexGenfv(GL_S,GL_OBJECT_PLANE)` di
  `RB_T_BasicFog`** (il piano dell'attenuazione nello spazio della superficie): somme di prodotti di migliaia, dove l'x87 di
  Delphi e il codice di bcc32c arrotondano in modo diverso. Misurato con una stampa (tolta): sulle prime 8 viste 30
  componenti dell'occhio su 387 diverse, scarto massimo 2,4E-5 su un valore di 2,67; i piani della nebbia diversi solo
  nella distanza, di 1-3 ULP. Provati anche l'occhio con ogni operazione in float (18 righe diverse su 22) e con il primo
  prodotto in float (12): nessuno coincide; il compilatore dell'originale non e' bcc32c e `TD3Transform` resta quello
  comune. Il confronto conta queste righe a parte (al massimo 34 e 11: i dati sono fissi) e fallisce su ogni altra. Stesso
  esito a Win32 e Win64, ognuno con il golden del proprio scenario. Contenuto: 5 superfici di cielo
  (`textures/skies/commoutside`, skybox: coordinate calcolate dal C++ e dal Delphi ognuno per se'), 22 superfici post
  process (`glass2`, `vp1`: copia in `_currentRender` e seconda chiamata), riflessi (`glass2`, `outfactory_new2`,
  `dropshipglassns`), programmi `heatHaze`/`heatHazeWithMask`, colore dei vertici, 7 luci di nebbia nelle viste con 19
  superfici illuminate e il loro frustum.
- **Difetto trovato e corretto** (in `TD3ElementsDrawer`, fetta 2): una superficie senza indici non si disegnava ("i
  chiamanti saltano le superfici senza indici"); le catene della nebbia e della fusione non lo controllano e il C++ chiama
  `glDrawElements(GL_TRIANGLES, 0, GL_UNSIGNED_INT, NULL)`: su mars_city1 7 righe in meno. Ora `DrawElements` senza array
  di indici; lo scenario `fog` ha una superficie illuminata senza indici e falliva prima della correzione (riga 191). Le
  passate della profondita' e degli shader saltano ancora quelle superfici prima di disegnare: i golden delle fette 2 e 3
  non cambiano.
- **Trovato e non corretto** (fuori da questa fetta, `IdTech4\D3Render`): le normali e le tangenti dei vertici di
  `models/mapobjects/base/chairs/chair3` (4 superfici) cambiano da un'esecuzione all'altra della stessa build (due
  esportazioni Win32 di seguito: 1900 righe `vertx` diverse, posizioni e `st` uguali): memoria non inizializzata o un ordine
  non deterministico nel calcolo dei vertici del modello. Le righe GL non cambiano (quei materiali non leggono normali e
  tangenti), ma un materiale con riflesso o programmi su quel modello le leggerebbe. Le viste dalle luci di nebbia (yaw
  multipli di 90 gradi) hanno assi della vista diversi tra Win32 e Win64 (`Sin`/`Cos` del test in `Extended` e in
  `Double`): ogni piattaforma e' confrontata col golden del proprio scenario.
- **Cosa e' provato con dati indipendenti e cosa no**: indipendenti dal Delphi sono le operazioni del C++ (piani dei
  texgen, piani della nebbia, coordinate del cielo, ambiente dei programmi, matrici delle texture, scala della luce, numero
  di superfici e seconda chiamata); **condivisi** sono gli stadi, i registri, i vertici, le superfici e le luci della scena
  (scritti dal Delphi nello scenario: la logica del frontend e dei materiali non e' confrontata qui) e i numeri dei
  programmi (`TTestD3BackendProgramNumbers`: un numero per nome da 100).
- **Difetti conservati** (nei golden): `RB_BlendLight` esce se non ci sono superfici globali anche con superfici locali;
  il colore dei vertici con colore 1 non attiva la seconda unita'; uno stadio senza immagine non lega nulla (la profondita'
  lo rifiuta); la matrice di uno spazio si carica solo dopo `HasAmbient`/`IsPortalSky` ma prima del controllo degli indici e
  della cache; il vetro ricarica la matrice dello stadio sull'unita' 1 alla fine; con `r_skipPostProcess` e una prima
  superficie post process la seconda chiamata riparte da 0 e da' ancora 0; una vista 2D segna `_currentRender` copiato
  senza copiarlo; la nebbia in una sottovista xray non si disegna.
- **Differenze dall'originale** (eccezioni dichiarate, `ED3BackendException`): uno stadio con cinematica
  (`RB_BindVariableStageImage`: le cinematiche non sono portate), uno stadio con immagine dinamica (specchio, remoto, xray:
  la loro immagine e' quella copiata dalla sottovista, fetta 8), un `megaTexture`, uno stadio con programmi senza
  `ID3BackendProgramNumbers` (fetta 4), un cielo senza coordinate dinamiche, un vetro o una copia di `_currentRender` senza
  `ID3BackendShaderPassImages`, un riflesso con un bump senza immagine, una luce di fusione senza falloff o con uno stadio
  senza immagine (il C++ dereferenzia NULL), una nebbia senza spazio del mondo, una superficie di nebbia senza cache
  (`RB_DrawElementsImmediate` non portata). `glConfig.ARBVertexProgramAvailable` e `tr.backEndRenderer == BE_ARB2` sono veri
  (i rami degli altri backend non ci sono). Il falloff di default di `R_DeriveLightData` (il materiale di default se la
  luce non ne ha) non c'e': l'adattatore da' il falloff del materiale o nil.
- **Non provato**: nessun contesto GL vero; `R_WobbleskyTexGen` non e' nell'harness (vuole `idMath::InvSqrt` e gli
  operatori di `idVec3`): provato solo con attesi calcolati a mano (senza ondulazione e rotazione da' il cielo, un quarto di
  giro in 15 secondi ruota gli assi) e nessun cielo ondulato in mars_city1; la copia vera di `_currentRender`
  (`idImage::CopyFramebuffer`) e la sua dimensione di upload (data dal chiamante); i programmi veri; la fusione su dati
  veri (mars_city1 non ha luci di fusione); `Doom3 -headless` non usa il backend (nessun eseguibile lo collega: fetta 9).
- **Test**: `Tests.D3Backend` 133 (106 prima; nuovi: parita' 6, passate con finti, cielo 4, impostazioni 2; tessitura degli stadi
  cambiata: 8 al posto di 6 che rifiutavano i texgen), `Tests.D3BackendScene` 32 (3 nuovi: membri delle passate del
  materiale delle dichiarazioni, cielo e spazio del mondo dell'adattatore; mars_city1 esteso), `Tests.OpenGl` 260 (2 nuovi:
  regole di `glColor3fv` e `glTexEnvfv`), a Win32 e Win64. `Doom3 -headless -frames 600` su mars_city1: stesse righe a
  Win32 e Win64 salvo le dimensioni in byte dei programmi degli script (puntatori), come prima.
## Fetta 8 (2026-12-20, ondata R2): RC_COPY_RENDER, copie del framebuffer, immagini delle sottoviste, cinematiche

- **Cosa c'e'**: `TD3Backend` esegue `RC_COPY_RENDER` (`RB_CopyRender`: `r_skipCopyTexture`, poi `image->CopyFramebuffer(x,
  y, w, h, false)`; un comando senza immagine non fa nulla, un'immagine che non e' `ID3BackendCopyImage` e'
  `ED3BackendException`); `TD3BackendCommand` porta in coda `CopyX/CopyY/CopyWidth/CopyHeight/CopyImage`
  (`MakeCopyRender`). `TD3GlImage` ha `idImage::CopyFramebuffer` e `idImage::UploadScratch` (contratto nuovo
  `ID3BackendCopyImage` in `CopyImage.Intf`, con `GetUploadWidth/Height`). `TD3ShaderPass.BindVariableStageImage` e' tutto
  `RB_BindVariableStageImage`: cinematica (`r_skipDynamicTextures` -> `_default`; tempo `(int)(1000 * (floatTime +
  shaderParms[11]))`; un fotogramma -> `_cinematic.UploadScratch`, nessuna immagine -> `_black`) e, per uno stadio
  remoto/specchio/xray, l'immagine che la sua sottovista ha lasciato nello stadio. Unit nuove: `DynamicImageSettings(.Intf)`
  (`r_skipCopyTexture`, `r_skipDynamicTextures`, `g_lowresFullscreenFX`), `DynamicStageImages(.Intf)` (`TD3DynamicStageImages`:
  `stage->image` della coda di `R_RemoteRender`/`R_MirrorRender`/`R_XrayRender`, per nome del materiale e indice dello stadio,
  mai azzerato), `VariableStageImages(.Intf)` (`TD3VariableStageImages`: immagini delle sottoviste, cinematiche, `_default`,
  `_black`, `_cinematic`), `Cinematic.Types` (`TD3BackendCinematicFrame` = `cinData_t`), `Cinematic.Intf`
  (`ID3BackendCinematic.ImageForTime`), `Cinematics.Intf` (`ID3BackendCinematics`: `texture->cinematic` per stadio),
  `ShaderPassImages` (`TD3ShaderPassImages`: la prima realizzazione di `ID3BackendShaderPassImages`; la copia di
  `_currentRender` e' `CopyFramebuffer(..., true)` vera e la dimensione di upload e' quella dell'immagine dopo la copia).
- **Adattatore**: per ogni sottovista di uno stadio (non per lo specchio di una superficie `SS_SUBVIEW`) dopo i comandi della
  sottovista il `RC_COPY_RENDER` del crop (0, 0, larghezza e altezza del viewport della sottovista: `FCrops.FullViewport` del
  frontend e' il crop intero) nell'immagine che `ID3BackendDynamicStageImages.CaptureImage` da' allo stadio; senza
  `ID3BackendDynamicStageImages` (costruttore vecchio) una copia e' `ED3BackendException`. `TD3BackendView.FloatTime` dal
  `TD3ViewSetup`, `CinematicTimeOffset` 0.
- **Costruttori**: overload in coda, i vecchi delegano con i valori di default delle cvar e nil: `TD3Backend.Create` e
  `TD3BackendFactory.CreateBackend` (+ `ID3DynamicImageSettings`), `TD3ShaderPass.Create` e `CreateViewPasses` (+ impostazioni e
  `ID3BackendVariableStageImages`), `TD3BackendSceneAdapter.Create` (+ `ID3BackendDynamicStageImages`). `ID3GlDevice` + 4 in
  coda (62): `ReadBuffer`, `CopyTexImage2D` (formato interno `GLenum`), `CopyTexSubImage2D`, `TexSubImage2D`; registratore:
  thunk di `glReadBuffer` e `glCopyTexImage2D` (`Genera-Thunks.ps1`, 110), nessuna regola nuova dell'encoder.
- **Oracoli**: (1) `Build-Harness-Images.ps1` taglia anche `idImage::CopyFramebuffer` e `UploadScratch`; `harness_images.cpp` ha
  `copy`, `scratch` e `cvar lowresfx`; scenario `images\scenarios\copy.scn` (277 righe: prima copia in un'immagine non caricata
  dopo `R_RGBA8Image` 16 x 16, potenze di due e non, buffer sovradimensionato che cresce solo, `g_lowresFullscreenFX`, limite
  dell'hardware, `UploadScratch` 2D e cubo nuovi e sub, cambio di tipo). (2) `Build-Harness-Subviews.ps1` + `harness_subviews.cpp`
  (copia di `harness_shaderpasses.cpp`: il vero `RB_STD_DrawView` con `RB_CopyRender`, `RB_BindVariableStageImage` e i veri
  `CopyFramebuffer`, `UploadScratch`, `GetDownsize`, `MakePowerOfTwo`; `idCinematic` finto; la coda di `R_*Render` che assegna
  `stage->image` e' **riscritta** nel driver (`Capture`): quelle funzioni vogliono il frontend intero); scenari in
  `Tests\Data\D3Backend\subviews` (grammatica in `README.txt`): `mirrors` (979 righe: specchio, xray, remota senza e con mappa,
  remota mai resa che non lega nulla, due specchi che condividono `_scratch`, fotogramma dopo senza catture, `r_skipCopyTexture`,
  copia senza immagine, `g_lowresFullscreenFX`), `cinematics` (1025: 2D nuovo e sub, cubo, senza immagine, `r_skipDynamicTextures`, cinque tempi non esatti,
  stadio con cinematica e mappa), `postprocess` (659: `_currentRender` vera su quattro viste). `TTestD3BackendImagesParity`
  (5 scenari) e `TTestD3BackendSubviewParity` (3) **uguali riga per riga a Win32 e Win64**; visti fallire cambiando un'impronta,
  un tempo e una dimensione del golden. Il runner (`TTestD3BackendScenario.Create(Linee, True, True)`) ha i comandi `glimage`,
  `cinematic`, `time`, `capture`, `copyrender`; le sei scene della fetta 6 restano sul finto `TTestD3BackendShaderPassImages`
  (golden invariati).
- **mars_city1** (dati commerciali, solo a richiesta): `TTestD3BackendSceneMarsCitySubviews` (Tests.D3BackendScene, salta senza
  dati) rifa' le 8 viste della partenza e 3 viste dello specchio `textures/washroom/mirror` (la sola sottovista della mappa:
  `mirror`, quindi `SS_SUBVIEW`, nessuna copia di stadio) con i `TD3GlImage` veri per `_currentRender`, `_scratch`, `_scratch2`,
  `_cinematic`: 14 comandi di vista, 3 viste nello specchio (piano di taglio e scissor), 18 superfici post process, 0 copie di
  stadi, 9713 righe GL; lo scenario rigiocato dal runner da' le stesse righe. Con `DD_D3SUBVIEWS_FOLDER=<cartella>` e
  `Build-Harness-Subviews.ps1 -NoBuild -External <cartella>` il vero backend da' **9713 righe, uguali salvo 27
  `glProgramEnvParameter4fvARB($8620,5,...)` e 31 `glTexGenfv(GL_S,GL_OBJECT_PLANE)` della nebbia**, le stesse due categorie
  x87/bcc32c della fetta 6 (contate a parte, al piu' 27 e 31: i dati sono fissi); a Win32 e Win64, ognuno col golden del proprio
  scenario. **Misurato** con una stampa temporanea dei quattro float su entrambi i lati (tolta): i 31 piani sono tutti nelle 3 viste
  nello specchio (11, 10, 10: la model view specchiata non e' ad assi allineati) e differiscono **solo nella distanza, di 1-2
  ULP** (325,662445 contro 325,662415); i 27 occhi sono 21 nelle viste della partenza e 6 in quelle nello specchio, al piu' 2 ULP
  sulle componenti grandi (2028,54736 contro 2028,54749), scarto assoluto massimo 0,00098 (MSVC non provato). La copia vera si
  vede: 16 x 16 -> 1024 x 512 alla prima vista, poi sub copie.
- **Difetti conservati** (nei golden): `stage->image` non si azzera mai: uno stadio tiene l'immagine dell'ultima cattura nei
  fotogrammi che non lo rendono; due stadi specchio condividono `_scratch` (la seconda cattura sovrascrive la prima prima che la
  vista li disegni); uno stadio remoto con una mappa copia nella mappa (vedi sotto); `UploadScratch` di un cubo mette i filtri sul bersaglio
  `GL_TEXTURE_2D`; `CopyFramebuffer` non cambia il tipo dell'immagine (un'immagine diventata cubo con `UploadScratch` copia nel 2D
  legando il cubo); il buffer di `_currentRender` cresce soltanto (sovradimensionato); con `g_lowresFullscreenFX` ogni copia e'
  512 x 512 qualunque sia il crop; `r_skipCopyTexture` lascia l'immagine dello stadio assegnata.
- **Differenze dall'originale**: un fotogramma di cinematica piu' corto di `colonne x righe x 4` e' `ED3BackendException` (il C++
  legge oltre); uno stadio con cinematica senza `ID3BackendCinematics` o senza una cinematica per lo stadio e' `ED3BackendException`
  (nessun ripiego); `CinematicTimeOffset` e' `renderView.shaderParms[11]` (`D3_SHADERPARM_CINEMATIC_TIME`; la vista del frontend ha ora i 12 parametri
  globali del C++, `D3_MAX_GLOBAL_SHADER_PARMS` = 12; le espressioni dei materiali leggono solo `global0..7`, come `Material.cpp`;
  una vista remota non copia i parametri dalla camera: non portato); una sottovista con il viewport vuoto
  (un crop di 1 pixel) non fa la copia (il frontend non da' la scena, il C++ copia comunque: caso non raggiungibile con le misure
  vere degli stadi); `g_lowresFullscreenFX` e' un parametro di `CopyFramebuffer` (il C++ lo legge dentro).
  `CaptureRenderToImage` copia nell'immagine che `ImageFromFile(stage->image->imgName, TF_DEFAULT, true, TR_REPEAT, TD_DEFAULT)`
  trova: per i nomi `_...` e per una mappa con i parametri di default dello stadio e' l'immagine dello stadio (le tre remote dei pk4,
  `textures/cameraImg1/2` con `textures/dynamic/camera1/2.tga` e `shaderDemos/remoteCamera` senza mappa, sono in questo caso);
  una mappa con un altro filtro o un'altra ripetizione darebbe nel C++ un'immagine **nuova** (la copia andrebbe in un'immagine che
  lo stadio non lega): qui si copia sempre nell'immagine dello stadio, e l'oracolo non lo vede (la coda di `R_*Render` e' riscritta
  con `cmd->image = ts->image`). La profondita' di uno stadio perforato con `*RenderMap` legherebbe nel C++ la scratch catturata:
  qui `TD3DepthPass` legge l'immagine del materiale (nil: `ED3BackendException`); nessun materiale dei pk4 ha `alphaTest` in uno
  stadio con `*RenderMap` (contato). Il tempo delle cinematiche: la somma `floatTime + shaderParms[11]` resta in `Double` prima del
  prodotto per 1000, come fanno l'x87 e bcc32c (con la somma in `Single` 7,777 + 0,001 dava 7778 invece di 7777: lo scenario
  `cinematics` ha cinque tempi non esatti e falliva prima della correzione); MSVC non provato.
- **Non fatto (dichiarato)**: le cinematiche dei materiali veri: `TD3BackendDeclMaterial` non crea `texture->cinematic`
  (`idCinematic::Alloc`/`InitFromFile` di `videoMap`, `idSndWindow` di `soundMap`); un `ID3BackendCinematics` sopra `IRoqPlayer` di
  `Framework\Formati\Cinematic` e' del collegamento (fetta 9) e **non avra' la parita' dei pixel**: `TRoqPlayer` sceglie il
  fotogramma diversamente da Doom 3 e mette alfa `$FF`/0 (vedi `Framework\Formati\Cinematic\CLAUDE.md`). Qui la cinematica e' un
  finto su entrambi i lati: e' provata la parte GL. `megaTexture` era l'eccezione della fetta 6: portata il 2026-12-24
  (sezione "Mega texture" sotto; nessun dato di Doom 3 la usa, `pak000.pk4` non ha `megaTexture.vfp`). `CopyDepthbuffer` non
  ha chiamanti nel percorso ARB2.
- **Non provato**: nessun contesto GL vero; nessuno stadio remoto, specchio a stadio o xray su dati veri (mars_city1 non ne ha:
  materiali `textures/sfx/*reflect*`, `textures/cameraImg*` esistono nei pk4 ma non nella mappa); la logica di `capture` del
  driver e' riscritta (non tagliata) dal sorgente; il frontend non e' confrontato col C++ in questa fetta (le sottoviste hanno le
  loro parita' in `IdTech4\D3Render`).
- **Test**: `Tests.D3Backend` 209 (184 prima di questa fetta; nuovi: parita' copy 1 e sottoviste 3, `DynamicStageImages` 8,
  `VariableStageImages` 4, `ShaderPassImages` 4, `DynamicImageSettings` 2, `GlImage` 1, `ShaderPass` 2; `Backend` e `ShaderPass`
  cambiati: la copia senza immagine e le immagini variabili senza le immagini degli stadi), `Tests.D3BackendScene` 36 (2 nuovi
  nell'adattatore, 1 mars_city1), `Tests.OpenGl` 260, a Win32 e Win64.

## Fetta 5 (2026-12-20, ondata R1): interazioni, e ombre dell'adattatore di scena

- **Duplicazione tolta** (`TD3BackendLight.Shadows` e `.Parms`): scissor, `globalLightOrigin` e `viewInsideLight` stanno
  solo in `TD3BackendLightParms`; `TD3BackendLightShadows` tiene `viewSeesShadowPlaneBits` e le due liste.
  `TD3StencilShadowPass.Draw(Superfici, Luce)` riceve la luce intera, `TD3LightInteractionPass` legge lo scissor da
  `Parms`. **Era un difetto latente**: l'adattatore scriveva `Parms` e il ciclo leggeva `Shadows`, quindi una luce con
  ombre dall'adattatore avrebbe pulito lo stencil allo scissor vuoto e dato al programma delle ombre l'origine 0, e
  nessuno scriveva `viewSeesShadowPlaneBits` (sempre 0: scelta dei tappi sbagliata). Il test
  `TTestD3BackendSceneShadows.DovrebbeDareAlCicloDelleLuciScissorEOrigineDiUnaLuceConOmbre` (Tests.D3BackendScene) e'
  stato visto fallire prima della correzione (`glScissor(100,50,1,1)`, origine 0, nessun tappo).
- **`TD3BackendShadowAdapter`** (`ShadowAdapter`, GPL v3, l'`ID3BackendShadowAdapter` di produzione): le ombre di
  `TD3SceneLight.GlobalShadows`/`LocalShadows` nell'ordine, con spazio (`D3_WORLD_SPACE` per il prelight), scissor,
  `DSF_VIEW_INSIDE_SHADOW` e volume; un volume turbo del vertex program ha la cache dei vertici raddoppiati della sua
  superficie ambiente (`R_CreateVertexProgramShadowCache`, **una volta per fotogramma**: chiave l'indirizzo
  dell'`ID3TriSurface`, tenuta viva fino a `BeginFrame`), un volume con vertici propri la sua (`R_CreatePrivateShadowCache`).
  Un'ombra senza volume (`HasGeometry` falso), turbo senza superficie ambiente o senza vertici e' **saltata** come
  l'originale salta un'interazione di cui non puo' fare la cache (`Interaction.cpp`, `if ( !shadowTris->shadowCache )
  continue`; contata in `Skipped`: 0 su mars_city1). Contratto nuovo `ID3ShadowCacheAllocator` (lo implementa
  `TD3ShadowCache`); `ID3BackendShadowAdapter.BeginFrame` (nuovo) lo chiama `TD3BackendSceneAdapter.BeginFrame`.
- **Interazioni** (contratto `ID3BackendInteractionDrawer` riempito): `TD3InteractionPass` (`InteractionPass`:
  `RB_ARB2_CreateDrawInteractions`, `RB_ARB2_DrawInteraction`, `GL_SelectTextureNoClient`), `TD3SingleInteractions`
  (`SingleInteractions`: `RB_CreateSingleDrawInteractions`, `RB_SubmittInteraction`, `R_SetDrawInteraction`,
  `RB_BakeTextureMatrixIntoTexgen`), `Interaction.Types` (`drawInteraction_t`, `D3_PP_*`), `ID3BackendInteractionImages`
  (`_normalCubeMap`, `_ambient`, `_specularTable`, `_specular2DTable`, `_black`, `_flat`: la stessa istanza a ogni
  chiamata, `_black` si confronta per identita'), `ID3InteractionSettings`/`TD3InteractionSettings` (`r_skipInteractions`,
  `r_skipDiffuse`, `r_skipSpecular`, `r_skipBump`, `r_testARBProgram`), `TD3BackendFactory.CreateInteractionPass`.
  I programmi si legano per numero di `program_t` (`VPROG/FPROG_INTERACTION` 1/11, `_TEST` 10/14) come l'originale: un
  test prova che sono gli identificativi che `TD3ArbPrograms` da' a `interaction.vfp` e `test.vfp`. `ID3GlState` +
  `SelectTextureNoClient` e `ForgetTextureUnit` (`currenttmu = -1`) in coda; `ID3GlDevice` non e' cambiato (le
  funzioni c'erano dalla fetta 6).
- **Adattatore**: una luce il cui shader non ha `lightFalloffImage` prende quello dello shader di default del suo tipo
  (`R_DeriveLightData`; prima `FalloffImage` restava nil e l'interazione avrebbe legato un'immagine NULL).
- **Oracolo**: `Tools\Verifica\255\Build-Harness-Interactions.ps1` + `harness_interactions.cpp` (copia di
  `harness_stencilshadow.cpp`, non condiviso): il ciclo delle luci, le ombre a stencil e le interazioni sono **tutti il
  codice vero** (elenco nell'intestazione), con `RB_DetermineLightScale` vero (la scala della luce e' calcolata dal C++).
  **Unica modifica dichiarata** al codice vero: `memset( &inter, 0, sizeof( inter ) )` dopo la dichiarazione in
  `RB_CreateSingleDrawInteractions` (lo script controlla che la riga sia una sola): l'originale lascia sullo stack cio'
  che nessuno stadio scrive (`vertexColor`, la matrice di un diffuse o di uno specular che la superficie non ha) e il
  Delphi parte da 0; `idVertexCache::Position(NULL)` e' il `FatalError` dell'originale (`common->FatalError`: il comando
  si ferma). Scenari in `Tests\Data\D3Backend\interactions\scenarios` (grammatica in `README.txt`): `basic` (una luce e
  una luce ambiente), `stages` (due bump, due diffuse di seguito, condizioni false, nessun bump, diffuse `_black`, stadio
  senza immagine, colori limitati, scorrimenti oltre 40, solo specular, tre stadi di luce con la matrice cotta in S e T,
  spazi ruotati di 90 gradi), `lists` (liste locali, globali e traslucide di due luci tra le ombre vp e private, una luce
  di nebbia saltata, quattro spazi, i due depth hack, scissor, cache condivise, `r_skipTranslucent`,
  `r_useShadowVertexProgram` 0, `r_useScissor` 0, vista specchio), `cvars` (le cinque cvar, `r_singleTriangle`,
  `r_lightScale` 3, una luce oltre 999, superficie senza cache), `units4` (unita' 4-6 senza abilitazione del tipo).
  `TTestD3BackendInteractionParity` (runner `TTestD3BackendInteractionScenario`): **5 scenari uguali riga per riga (3588
  righe) a Win32 e Win64**; visto fallire cambiando una cifra di un'impronta del golden.
- **mars_city1** (dati commerciali, solo a richiesta): `TTestD3BackendInteractionMarsCity` (Tests.D3BackendScene) rifa' le
  8 viste della partenza dopo 100 fotogrammi con l'adattatore di scena e **`TD3BackendShadowAdapter`**, fa girare il ciclo
  delle luci sul dispositivo che registra, scrive lo scenario (`TTestD3BackendInteractionScenarioWriter`: superfici
  illuminate con i vertici della cache una volta per vista, ombre con i vertici della loro cache fino all'ultimo indice
  usato, luci di nebbia con le superfici senza vertici perche' contano solo per la scala) e lo rigioca: **33359 righe
  uguali**; 54 luci (51 nel ciclo), 795 superfici illuminate, 390 ombre (0 saltate), 800 interazioni primitive disegnate.
  Con `DD_D3INTERACTIONS_FOLDER=<cartella fuori dal repository>` e `Build-Harness-Interactions.ps1 -NoBuild -External
  <cartella>`: **33359 righe, uguali salvo 187 `glProgramEnvParameter4fvARB($8620,4..8,...)`**: `PP_LIGHT_ORIGIN` 117 (di
  1077, interazioni e ombre), `PP_VIEW_ORIGIN` 50 (di 800), `PP_LIGHT_PROJECT_S/T/Q` 6, 10 e 4 (di 800). Misurato con una
  stampa dei valori (tolta): scarti al massimo 1,5E-5 su 147, 3,1E-5 su 349, 3,4E-6 su 0,41 (la distanza del piano, somma
  dei prodotti delle traslazioni delle entita'), 6,1E-5 su 340, 4,9E-4 su 5687 (1 ULP): somme di prodotti dove l'x87 di
  Delphi e il codice di bcc32c arrotondano in modo diverso (come la fetta 6). Il confronto conta queste righe per
  parametro con un tetto fisso e fallisce su ogni altra. **Stesso scenario byte per byte e stesso esito a Win64.**
  Cancellare la cartella dopo.
- **Cosa e' provato con dati indipendenti e cosa no**: indipendenti dal Delphi sono le operazioni del C++ (ciclo delle
  luci, scelta dei tappi, scala della luce, decomposizione degli stadi, matrici, origini e piani nello spazio, immagini
  legate, parametri, impronte dei vertici e degli indici); **condivisi** sono i dati della scena (materiali, stadi,
  registri, liste, scissor, spazi, origini globali e `lightProject` delle luci, vertici, volumi d'ombra: scritti dal
  Delphi nello scenario). L'adattatore delle ombre e' provato sul C++ solo per come il C++ consuma cio' che da' (le sue
  scelte, cache condivisa e ombre saltate, sono provate dai test con finti e dal confronto con l'esportazione della
  fetta 3, rimasta uguale: 860 righe a Win32 e Win64).
- **Difetti conservati** (nei golden): `RB_SubmittInteraction` cambia l'interazione che riceve: un diffuse o uno
  specular mancante diventa `_black` e resta tale, quindi il diffuse o lo specular dopo fanno un invio in piu' con
  `_black` (in `stages` 4 disegni per stadio di luce invece di 3); un nuovo bump azzera le immagini ma non colori e
  matrici; i puntatori dei vertici si danno anche con `r_skipInteractions` e prima del controllo della cache; un'ambiente
  fa lo specular `_black`; le unita' 4-6 legano senza abilitare il tipo di texture con 4 unita' fisse.
- **Differenze dall'originale**: `inter` parte da 0 (vedi l'oracolo); una superficie senza cache e' `ED3BackendException`
  con il testo del `FatalError`; un'interazione da disegnare senza una delle sue immagini (falloff, luce, bump...) e una
  luce il cui materiale non e' `ID3BackendLightMaterial` sono `ED3BackendException` (il C++ dereferenzia NULL); nessun
  `RB_LogComment`, nessun contatore.
- **Non provato**: nessun contesto GL vero e nessun programma compilato da un driver (`interaction.vfp` si lega per
  numero); nessun collegamento a `Doom3` (fetta 9: nessun eseguibile usa `IdTech4\D3Backend`, quindi `Doom3 -headless`
  non e' toccato e non e' stato rilanciato); le rotazioni arbitrarie degli spazi sono su dati veri solo attraverso le 187
  righe sopra; `r_testARBProgram` e `r_skip*` solo sugli scenari sintetici; un materiale con `diffusemap _black` vero
  non e' stato cercato in mars_city1.
- **Test**: `Tests.D3Backend` 199 (15 nuovi: parita' 5, `InteractionPass` 10), `Tests.D3BackendScene` 41 (8 nuovi:
  `SceneShadows` 6, falloff di default 1, mars_city1 1), Win32 e Win64.

## Fetta 9 (2026-12-23, ondata S2): il collegamento al gioco, la tabella delle immagini, i file

- **Cosa c'e'** (unit nuove): `TD3BackendRenderer` (`Renderer`, GPL v3: il composition root del backend di un gioco,
  nell'ordine che la fabbrica chiede: interazioni, ciclo delle luci, passate dopo il ciclo, backend; `R_ARB2_Init` e
  `ReloadPrograms` alla creazione; `RenderFrame(scene, fotogramma)`: `RC_SET_BUFFER`, i comandi dell'adattatore per ogni
  scena, `RC_SWAP_BUFFERS`, `ExecuteCommands`, poi `EndFrame` delle due cache), `TD3BackendRendererConfig` e
  `TD3BackendFrameStats` (`Renderer.Types`), `TD3ImageManager` (`ImageManager`, GPL v3: `idImageManager::Init` con le 22
  immagini nell'ordine dell'originale, `ImageFromFunction`, `ImageFromFile`, `GetImage`; un'immagine di file e' un
  `TD3GlImage` il cui generatore e' la parte dei file di `ActuallyLoadImage`; e' anche `ID3BackendImageResolver` e
  `ID3BackendInteractionImages`, cosi' `_black` e' la stessa istanza per i materiali e per le interazioni),
  `ID3ImageManager`, `TD3ImageEntryInfo` (`ImageManager.Types`), `TD3ImageFileLoader` (`ImageFileLoader`, GPL v3:
  `R_LoadImageProgram` su `TImagingImageProgram` e `R_LoadCubeImages` con le rotazioni delle facce della camera),
  `TD3ImageProgramSource` (`R_LoadImage(..., makePowerOf2 = true)` su `TIdImageLoader`), `TD3BackendGameFiles` (`GameFiles`:
  `ID3ProgramSource` e `IIdImageSource` su `IIdLibFileSystem`), `TD3ArbProgramNumbers` (`ID3BackendProgramNumbers` su
  `FindProgram`), `TD3StageCinematics` (`ID3BackendCinematics`: la cinematica di uno stadio aperta al primo disegno e tenuta;
  un'apertura nil e' `ED3BackendException`) e `TD3RoqCinematic` (`ID3BackendCinematic` su `IRoqPlayer`; senza player, cioe'
  file mancante o `soundMap`, nessuna immagine: lo stadio lega `_black`), `TD3GlDriverConfig` (`R_CheckPortableExtensions`
  sulle risposte del driver: unita' limitate a 1..8, estensioni trovate come `strstr`, `glVersion` in `float`),
  `ID3GlContext` (`GlContext.Intf`: finestra e contesto; l'implementazione Windows e' `TD3RenderGlWindow` di
  `IdTech4\Doom3`). Il programma: `IdTech4\Doom3\README.md` (`-record`, `-glwindow`).
- **Oracolo della tabella e dei file**: `Tools\Verifica\255\Build-Harness-ImageFiles.ps1` + `harness_imagefiles.cpp` (ricetta
  della 108: il vero idlib, quindi il **vero `idLexer`** per i programmi delle immagini, mai confrontato prima col C++) tagliano
  gli enum di `Material.h` e `Image.h`, **interi** `Image_process.cpp` e `Image_program.cpp`, i caricatori di `Image_files.cpp`
  (`LoadBMP`, `LoadPCX`, `LoadPCX32`, `LoadTGA`, `R_LoadImage`, `R_LoadCubeImages`; `LoadJPG` e' uno stub: libjpeg non e'
  compilata e i pk4 di Doom 3 non hanno `.jpg`) e `idImageManager::AllocImage`, `ImageFromFunction`, `ImageFromFile`,
  `GetImage` di `Image_init.cpp`, con un `idImage` finto (i membri letti e scritti; `ShouldImageBePartialCached` falso come
  con `image_useCache 0`, `image_preload` 0, `image_roundDown` 1). Con `DD_D3IMAGEFILES_FOLDER=<cartella fuori dal
  repository>` `TTestD3BackendImageFilesMarsCity` (Tests.D3BackendScene) rifa' le 8 viste della partenza dopo 100 fotogrammi
  con l'adattatore di scena e la tabella di produzione, scrive i riferimenti dei materiali (`refs.txt`, nell'ordine delle
  chiamate) e i file letti (`files\`), e confronta: **360 riferimenti, 331 immagini (309 di file), 978 righe uguali a Win32
  e a Win64** (a quale immagine va ogni riferimento, nome, filtro, ripetizione, `allowDownSize` e profondita' finali di ogni
  immagine, misura, profondita' e impronta FNV-1a dei pixel di ogni caricamento, cubi compresi) **salvo i pixel di 23
  normal map `addnormals( _local, heightmap( _bmp, n ) )` su 90**: misurati con i pixel scritti dal C++ (`pixels\`),
  **39835 byte diversi su 15171584 (0,26%), al piu' di 1, 19917 sopra e 19918 sotto** (la normalizzazione: precisione
  x87 contro `Double`). **Difetto trovato e corretto** in `Framework\Formati\Imaging` (`AddNormalMaps`): prima erano
  1442450 byte (9,5%), **1441025 sopra e 1425 sotto**, perche' `(byte)(n * 127 + 128)` arrotondava a `Single` prodotto e
  somma prima di troncare (dettagli nel `CLAUDE.md` di Imaging). Il test conta queste righe a parte con un tetto (23 mappe,
  39835 byte, scarto 1) e fallisce su ogni altra riga. Cancellare la cartella dopo.
- **Prova del programma** (`Doom3 -record`, dati commerciali, `Tests.D3BackendScene` `Doom3.RecordMarsCity` due volte):
  0 fallimenti, 0 immagini non caricate, 22 programmi caricati; numeri e impronte in `IdTech4\Doom3\README.md`.
- **Difetti conservati**: una cinematica di un file che non si apre non ha immagine (lo stadio lega `_black`, come
  `idCinematicLocal` senza file); `glVersion` e' un `float` confrontato con il `double` 1.4: un driver di esattamente 1.4
  senza `GL_EXT_texture_lod` non ha il LOD bias (test); `RB_StencilShadowPass` riabilita `GL_TEXTURE_COORD_ARRAY` e le
  interazioni disegnano con il puntatore delle coordinate di una superficie precedente (nel C++ l'attributo 8 lo copre, e la
  lettura resta nella memoria del fotogramma di `idVertexCache`).
- **`TD3VertexCache` cambiata** (fetta 9, trovato con `Doom3 -record`): prima ogni copia era un array suo, e la lettura qui
  sopra (il registratore che fa l'impronta dell'array delle coordinate per gli indici del disegno) andava **oltre il blocco,
  nella memoria del heap**: l'impronta `sum` di un fotogramma cambiava tra due esecuzioni (e la lettura poteva toccare una
  pagina non mappata). Ora le copie di un fotogramma si seguono in blocchi di memoria di 2 MB (`FRAME_MEMORY_BYTES` di
  `VertexCache.cpp`, che ha `tempBuffers` contigui) fatti una volta, azzerati, tenuti tra i fotogrammi, con 2 MB azzerati in
  coda: la lettura trova i vertici che seguono, o zeri. **Provato**: `Doom3 -record -frames 160 -from 101` due volte a Win32
  da' lo stesso file di chiamate byte per byte (prima: 373 righe `glDrawElements` con `attrib8` diverse tra due esecuzioni
  di `-frames 10` e del riepilogo, tutte nel solo campo `texcoord=`); le parita' delle fette 1-8 sono rimaste uguali
  (`Tests.D3Backend` e `Tests.D3BackendScene` interi, Win32 e Win64). Limite: una lettura piu' lunga di 2 MB oltre l'ultima
  copia di un blocco uscirebbe ancora dal blocco (nessuna su mars_city1).
- **Differenze dall'originale (dichiarate)**: le immagini dei file si caricano al primo `Bind` (come `image_preload 0`; con 1
  l'originale le carica alla fine del caricamento del livello: i nomi delle texture del driver arrivano in un altro ordine);
  le `.dds` precompresse non si leggono (come `image_usePrecompressedTextures 0`: l'originale con 1 usa le DXT di
  `pak001.pk4`, 8116 file; `glCompressedTexImage2DARB` non e' in `ID3GlDevice`); un cubo con una faccia mancante dopo la
  prima o di un'altra misura non si carica (`Couldn't load cube image`, il C++ manda a `GenerateCubeImage` puntatori NULL);
  i numeri dei programmi degli stadi vengono da `FindProgram` al primo disegno (nel C++ all'analisi del materiale: i
  `PROG_USER + indice` possono essere altri); `soundMap` senza immagine (`idSndWindow` non portato); le eccezioni in virgola
  mobile sono mascherate dentro `TD3BackendRenderer` (creazione e `RenderFrame`) come gira l'originale e come giravano le
  parita' delle fette 1-8 (i test linkano `dglOpenGL`, che le maschera): senza, mars_city1 da' `EZeroDivide` nel primo
  fotogramma (**dove non e' stato cercato**); una `ED3BackendException` di una scena o dell'esecuzione e' contata in
  `TD3BackendFrameStats` e il fotogramma continua (nessun fallimento su mars_city1); `glConfig.vidWidth` resta quello
  dell'avvio se la finestra cambia misura.
- **Non provato**: nessun contesto GL vero (`-glwindow` e `TD3GlDriverConfig` su un driver vero), nessun programma compilato
  da un driver, nessuno stadio con cinematica disegnato (mars_city1 nelle viste provate non ne apre: `0 cinematics opened`;
  l'apertura di produzione `TD3RenderBackend.OpenRoq` e' provata da sola su `video/data.roq` di `pak000.pk4`: 4 fotogrammi
  128 x 64 a 0, 40, 500 e 2000 ms, nessun avviso; i pixel non sono confrontati con l'originale), nessuna gui (le superfici
  gui restano non disegnate), nessuna immagine guardata, nessuna DDS.
- **Test**: `Tests.D3Backend` **258** (`ImageManager` 14, `ImageFileLoader` 8, `GlDriverConfig` 3, `StageCinematics` 4,
  `RoqCinematic` 3, `ArbProgramNumbers` 2; `GlDriverConfig` ha trovato due difetti prima di passare: `1.4.0` letto come 0 e il
  confronto in `double`), `Tests.D3BackendScene` **59** (58 passati, 1 ignorato come prima; nuovi `D3Backend.Renderer` 3,
  `Doom3.FrameCallCounter` 5, `Doom3.RenderCommandLine` 4, `Doom3.RecordMarsCity` 1, `D3Backend.ImageFilesMarsCity` 1,
  `Doom3.RealRoq` 1), a Win32 e a Win64.

## Correzioni da revisione (2026-12-24)

- `TD3FloatMask` (`FloatMask`): maschera FPU **e** SSE e le rimette. A Win32 `SetExceptionMask` cambia solo l'x87 e i
  driver calcolano in SSE. La usa `TD3BackendRenderer` (creazione, `RenderFrame`, distruzione) e, in `-glwindow`,
  `TD3RenderGlWindow` (dentro i suoi metodi, non per tutta la sua vita: la logica del gioco gira come in `-record`) e
  `TD3GlWindowApplication` attorno alle domande al driver. `Doom3 -viewmap` (`Gl.Context`) non e' stato cambiato.
- `TD3GlDriverConfig` chiede `GL_MAX_TEXTURE_IMAGE_UNITS_ARB` solo con `GL_ARB_multitexture` **e**
  `GL_ARB_fragment_program`. Differenza dall'originale: il C++ la chiede con il solo multitexture.
- `TD3ImageManager`: un nome rimasto vuoto (`.tga`) non legge piu' `LName[1]`; alla distruzione chiama
  `TD3GlImage.DetachGenerator` su ogni immagine, quindi un'immagine tenuta oltre la tabella e mai caricata da'
  `ED3BackendException` al `Bind` invece di leggere memoria liberata.
- Test: `Tests.D3Backend` 261, `Tests.D3BackendScene` 61 (60 passati, 1 ignorato), a Win32 e Win64. I 4 nuovi
  falliscono senza le correzioni (quello delle maschere provato a Win32; a Win64 la maschera FPU e' gia' la SSE).

## Un renderer per mappa (2026-12-27, #255)

- `ID3ImageManager.PurgeAllImages` (`idImageManager::PurgeAllImages`: `PurgeImage` di ogni immagine, anche di quelle
  incorporate; un `Bind` dopo la ricarica e `LoadedFileCount` la conta di nuovo) e `TD3BackendRenderer.PurgeImages`
  (la stessa con le eccezioni in virgola mobile mascherate). Le chiama `TD3MapBackend` di `IdTech4\Doom3` prima di
  liberare il renderer di una mappa e farne uno nuovo sullo stesso dispositivo (come `vid_restart`). **Non portati**
  `BeginLevelLoad`/`EndLevelLoad` delle immagini: il backend risolve i materiali al disegno e non sa quali immagini il
  livello nuovo nominera'. Test `D3Backend.ImageManager` +1 (15); `Tests.D3Backend` 291.

## Mega texture (2026-12-24)

Port di `renderer\MegaTexture.cpp`/`.h` (GPL v3, come le altre unit derivate): `idMegaTexture` e `idTextureLevel` a classi,
collegati alla dichiarazione dei materiali e alle passate degli shader. Nessun dato di Doom 3 usa una mega texture: e' provata
su file sintetici.

- **Unit**: `MegaTexture.Types` (costanti, `TD3MegaTextureHeader` packed di 12 byte, parametri, mappatura), `MegaTextureFile.Intf`
  (`ID3MegaTextureFile.ReadAt`), `MegaTextureFiles.Intf` (`OpenRead`), `MegaTextureMemoryFile`, `MegaTextureGameFiles` (sul file
  system del motore: il file intero in memoria, il motore non apre file a flusso), `MegaTextureSettings(.Intf)` (le cvar
  statiche), `MegaTextureGl(.Intf)` (`GL_SelectTexture`, `BindNull`, `qglProgramLocalParameter4fvARB`, `qglTexSubImage2D` sul
  dispositivo e sullo stato), `MegaTextureImages(.Intf)` (`_borderClamp`, `_white`, `_black`, `ImageFromFunction` della tabella),
  `MegaTextureLevel` (`TD3MegaTextureLevel`: `UpdateForCenter`, `UpdateTile`, `Invalidate`), `MegaTexture(.Intf)`
  (`TD3MegaTexture`: livelli di `InitFromMegaFile`, `SetMappingForSurface`, `BindForViewOrigin`, `Unbind`, `SetViewOrigin`,
  `R_EmptyLevelImage`), `MegaTextureLoader(.Intf)` (`TD3MegaTextureLoader`: nome del file, intestazione, messaggi),
  `MegaTextureMaterial.Intf` (`ID3BackendMegaTextureMaterial.StageMegaTexture`, chiesta con `Supports`: nessun finto di
  `ID3BackendShaderMaterial` cambia).
- **Proprieta'**: il materiale tiene la sua `ID3MegaTexture` (interfaccia); la mega texture tiene il file aperto e possiede i
  livelli (`TObjectList`); un livello riceve file, GL e cvar dal costruttore (il C++ ha un puntatore alla mega texture).
- **Collegamento**: `TD3BackendDeclMaterial`/`TD3BackendDeclMaterials` hanno un costruttore con `ID3MegaTextureLoader` (nil:
  nessuna); la mega texture nasce con il materiale, come `ParseStage`. `TD3ShaderPass.DrawNewStage` la usa nell'ordine di
  `draw_common.cpp`: dopo `glEnable(GL_VERTEX_PROGRAM_ARB)` `SetMappingForSurface` (i vertici della cache ambientale: il C++
  legge `tri->verts`) e `BindForViewOrigin` con l'origine della vista nello spazio della superficie, prima dei `vertexParm`;
  `Unbind` dopo i `BindNull` delle immagini del programma. `TD3BackendRenderer` ha un costruttore con `ID3MegaTextureFiles` (le
  cvar in `MegaTextureSettings`); `Doom3` gli passa `TD3MegaTextureGameFiles` sul file system del gioco.
- **Oracolo**: `Tools\Verifica\255\Build-Harness-MegaTexture.ps1` + `harness_megatexture.cpp` sulla build di
  `Tools\Verifica\108` (idlib vera: `idMath::Sqrt`, `idVec3`, `idDrawVert`, `idFile_Permanent`); taglia `MegaTexture.h` e
  `MegaTexture.cpp` dalle cvar alla riga prima di `TargaHeader`, compilati con bcc32c. Patch della copia (nessuna logica):
  `private:` reso `public:` (il driver stampa i membri), l'`_alloca` di 1 MB di `R_EmptyLevelImage` reso `malloc`, due cast
  `(byte)` nel colore delle etichette (il C++11 rifiuta il restringimento), lo stub `idCVar` con valore intero e flag modificato.
  GL e immagini sono stub che scrivono le righe dei finti Delphi (`TTestD3FakeMegaTextureGl`, `TTestD3FakeMegaTextureImages`:
  `select`, `bind`, `bindnull`, `vplocal` con i bit, `texsub` con FNV-1a 32 dei pixel, `generate`); `ImageFromFunction` genera
  subito (`image_preload` 1, il default). Scenari in `Tests\Data\D3Backend\megatexture\scenarios` (grammatica in
  `DelphiDoom.Tests.D3Backend.MegaTextureScenario`; i `.mega` li sintetizzano i due lati con la stessa formula):
  `header` (file mancante, `tileSize` 32/64, lati 0 e negativi, estensione e punto nella cartella; immagini dei livelli condivise tra mega texture con lo stesso nome dopo la regola di `ImageFromFunction`, `.tga` tolto e maiuscole ignorate, che i due finti delle immagini seguono come `TD3ImageManager`),
  `single` (un livello 4 x 4, stessa origine), `odd` (9 x 5: livelli 9 x 5, 5 x 3, 3 x 2; spostamento di un tile, angolo, centro
  negativo troncato verso zero, oltre la texture), `cvars` (etichette modificate all'avvio, `r_showMegaTexture`,
  `r_skipMegaTexture`, `r_terrainScale`), `deep` (512 x 32 con la sola intestazione: 8 livelli, i 7 piu' sfocati legati, letture
  corte a 128), `mapping` (pareggi al vertice successivo, lunghezze non quadrate, griglia inclinata e traslata, valori non
  diadici). `TTestD3BackendMegaTextureParity`: **6 scenari uguali riga per riga (3917 righe) a Win32 e Win64**, compreso il
  non diadico; le eccezioni in virgola mobile sono mascherate come nel renderer.
- **Difetti e comportamenti conservati** (nei golden): le cvar nascono modificate, quindi il primo `SetViewOrigin` invalida tutti
  i livelli e sposta l'origine di 0.1 (in `double`); la stessa origine non aggiorna nulla (`==` esatto); `r_skipMegaTexture`
  esce prima di salvare l'origine; il passo dei tile nel file e' sempre `TILE_SIZE` (128) qualunque sia il `tileSize`
  dell'intestazione (64 e' accettato); un tile fuori mappa e' di zeri, uno oltre la fine del file di 128; la mip map e' fatta sul
  posto, 8 `glTexSubImage2D` per tile; il ramo dei livelli grandi usa `parms[3]` (della larghezza) per entrambi gli assi, quello
  dei livelli piccoli mette 0.25 in `parms[0]`, `[1]`, `[3]` e lascia `[2]`; `Unbind` slega solo le unita' 1..numLevels;
  `(int)(global + 0.5)` tronca verso zero.
- **Differenze dall'originale** (fuori dai golden): oltre 12 livelli `ED3BackendException` (il C++ scrive oltre `levels[12]`);
  il colore dei livelli da 7 in su legge `colors[8+]` oltre la tabella: qui la tabella ricomincia (`LevelColor`), e l'oracolo
  scrive `ub` al posto dell'impronta; il colore e' copiato nel generatore di ogni livello (il C++ legge una statica quando il
  generatore gira: con il caricamento pigro della tabella Delphi tutti i livelli prenderebbero l'ultimo colore); la posizione
  del tile e' a 64 bit (l'`int` del C++ trabocca da 32768 tile); un'intestazione piu' corta di 12 byte e' a zeri (il C++ legge
  memoria non inizializzata); origine e assi di `SetMappingForSurface` senza vertici adatti sono a zero (non inizializzati nel
  C++); un centro senza `int` (NaN, oltre 2^31) da' `Low(Integer)` come l'"intero indefinito" del processore, dove `Trunc`
  solleverebbe; la mappatura si rifa' a ogni chiamata (il C++ salta lo stesso `tri`: e' una funzione dei soli vertici); uno
  stadio `megaTexture` senza mega texture caricata (file mancante o intestazione cattiva) e' `ED3BackendException` nelle passate:
  il C++ lascia nello stadio il puntatore liberato (e, senza programmi espliciti, fa uno stadio vecchio stile con
  `MF_DEFAULTED`; la `Decl` imposta sempre `megaTexture.vfp`). `r_megaTextureLevel` non c'e' (dichiarata e mai letta).
- **Non portato**: `MakeMegaTexture_f`, `GenerateMegaMipMaps`, `GenerateMegaPreview` (lo strumento che fa i `.mega` da un TGA:
  non serve al rendering; hanno difetti propri: `memset(newBlock, 0, sizeof(newBlock))` di un puntatore, `tx > width`, `width < 1`
  controllato sulla variabile sbagliata).
- **Non provato**: nessun contesto GL vero, nessun `.mega` vero (nessun dato), il programma `megaTexture.vfp` (non e' in
  `pak000.pk4`); il collegamento in `TD3BackendRenderer` e `Doom3` e' solo compilato (mars_city1 non ha stadi `megaTexture`).
- **Test**: `Tests.D3Backend` **290** (nuovi: `MegaTextureParity` 6, `MegaTexture` 16, `MegaTextureGl` 4,
  `MegaTextureShaderPass` 3 sull'ordine delle chiamate nel dispositivo che registra), `Tests.D3BackendScene` **62** (61 passati,
  1 ignorato come prima; nuovo `DeclMaterial` 1), a Win32 e Win64.

## La schermata dei salvataggi (2026-12-27, #297)

- `ID3GlDevice` + `ReadPixels` in coda (63 funzioni; il thunk di `glReadPixels` c'era gia' tra quelli del renderer
  storico: `Genera-Thunks.ps1` non rilanciato); `TD3RecordingGlDevice` scrive la riga e non tocca il buffer (nessun
  pixel). `TD3BackendRenderer.CaptureFrame` (la coda di `CaptureRenderToFile`): `RC_SET_BUFFER` e i comandi delle
  scene **senza** `RC_SWAP_BUFFERS` (`RenderFrame` e `CaptureFrame` passano da `ExecuteFrame`), poi
  `glReadBuffer(GL_BACK)` e `glReadPixels` di `( larghezza + 3 ) * altezza` pixel RGB, con le eccezioni in virgola
  mobile mascherate. `TD3TgaFile` (`TgaFile`, GPL v3): `R_WriteTGA` (tipo 2, 32 bit, RGBA scritti BGRA con l'alfa dei
  pixel, bit di flip solo senza `flipVertical`) e la conversione a RGBA con alfa 255 copiata pixel per pixel come il C++
  (il riempimento delle righe non si toglie: con una larghezza la cui riga di 3 byte non e' multipla di 4 le righe
  scivolano, come nell'originale). Non e' l'encoder di `Framework\Sistema\Screenshot` (righe BGRA, alfa forzato).
- Chi la usa: `TD3MapScreenshot` di `IdTech4\Doom3` (sezione "Schermata `.tga` dei salvataggi" del suo `CLAUDE.md`).
- **Test**: `D3Backend.TgaFile` (4 test, 5 casi), `D3Backend.GlDevice` (la riga sotto i thunk uguale a quella del
  registratore). **Non provato**: `glReadPixels` su un driver vero.
