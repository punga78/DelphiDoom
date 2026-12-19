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
  `Parms`; uno dei due va tolto, e la fetta 3 implementa `ID3BackendShadowAdapter` con `TD3ShadowCache`.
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
