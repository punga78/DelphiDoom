# Doom 3: progetto del backend ARB2 (issue #255, fase 8)

Documento di progetto, **nessun codice scritto**. Descrive che cosa serve per disegnare con OpenGL cio' che il
frontend di `IdTech4\D3Render` gia' decide (`TD3SceneResult`, `TD3DrawViewPlan`), come provarlo senza finestra e in
quali fette farlo. Riferimenti: `Reference\doom3\neo\renderer\` (`tr_backend.cpp`, `tr_render.cpp`,
`draw_common.cpp`, `draw_arb2.cpp`, `Image_*.cpp`, `VertexCache.cpp`, `tr_local.h`), solo lettura.

## 1. Punto di partenza

| Gia' fatto (frontend, fette 1-8) | Dove |
|---|---|
| Viste, aree, entita' e luci visibili, superfici ambiente ordinate per `sort` (`R_SortDrawSurfs`) | `TD3RenderFrontend.RenderView`, `TD3SceneResult.DrawSurfs` |
| Le cinque liste di ogni luce (interazioni local/global/translucent, ombre local/global), scissor di luci e superfici | `TD3SceneLight` |
| Triangoli delle superfici di luce (`R_CreateLightTris`), volumi d'ombra turbo/statici/prelight, frustum d'ombra | `TD3DrawSurf.LightTris`, `ShadowVolume` |
| L'ordine delle passate di `RB_STD_DrawView` con ARB2 e `r_useShadowVertexProgram` | `TD3DrawViewPlan.Plan` (`TD3DrawPassKind`) |
| Decalcomanie e overlay come superfici, gui decise, sottoviste come viste annidate dello stesso fotogramma | `TD3DrawSurf.IsDecal`, `GuiSurfaces`, `SubviewScenes` (ottava fetta) |
| Materiali: stadi, registri, espressioni, programmi nominati, immagini nominate (non caricate) | `IdTech4\Decl` (`IDeclMaterial`, `TMaterialStage`, `IMaterialRegisters`) |
| Lettura delle immagini TGA, DDS (con blocchi DXT), JPG, PNG; programmi delle immagini (`addnormals`, `heightmap`...) | `Framework\Formati\Texture`, `Framework\Formati\Imaging` (`TImagingImageProgram`) |
| Binding OpenGL con le estensioni ARB/EXT necessarie (vedi sotto) | `Framework\Sistema\OpenGlBinding\dglOpenGL.pas` |
| Registratore delle chiamate GL (81 funzioni, righe con bit dei float e impronte FNV-1a dei buffer) | `Framework\Sistema\OpenGlBinding\Recorder` |
| Un contesto WGL e una finestra (visualizzatore `-viewmap`, immediate mode e liste) | `IdTech4\Doom3` (`View.Gl.Context`, `View.Gl.Renderer`) |

Manca tutto cio' che e' dopo `R_AddDrawViewCmd`: la cache dei vertici, le immagini come texture, i programmi ARB e lo
stato GL (i registri per superficie, le tangenti degli MD5 e il registratore esteso sono della nona fetta).

## 2. Cosa serve da OpenGL

Funzioni chiamate dal backend ARB2 (conteggio delle chiamate nel sorgente di `draw_arb2.cpp` e `draw_common.cpp`),
tutte presenti in `dglOpenGL.pas`:

| Gruppo | Funzioni | Nel registratore oggi |
|---|---|---|
| Programmi ARB | `glGenProgramsARB`, `glBindProgramARB`, `glProgramStringARB`, `glProgramEnvParameter4fvARB` (32 chiamate), `glProgramLocalParameter4fvARB`, `GL_VERTEX_PROGRAM_ARB`/`GL_FRAGMENT_PROGRAM_ARB` | **no** |
| Attributi dei vertici | `glVertexAttribPointerARB`, `glEnable/DisableVertexAttribArrayARB`, `glVertexPointer`, `glTexCoordPointer`, `glNormalPointer`, `glColorPointer`, `glClientActiveTextureARB`, `glDrawElements` | in parte (`glVertexPointer`, `glTexCoordPointer`); **no** `glDrawElements` |
| Stencil delle ombre | `glStencilFunc`, `glStencilOp`, `glStencilMask`, `glActiveStencilFaceEXT` (`r_useTwoSidedStencil`, `GL_EXT_stencil_two_side`), `GL_INCR_WRAP`/`GL_DECR_WRAP` (`EXT_stencil_wrap`), `glPolygonOffset` (`r_shadowPolygonOffset`) | in parte (`glStencilFunc`, `glStencilOp`) |
| Profondita' e taglio | `glDepthFunc`, `glDepthMask`, `glDepthBoundsEXT` (`r_useDepthBoundsTest`), `glScissor`, `glColorMask`; il piano di taglio degli specchi (`numClipPlanes`) non usa `glClipPlane`: e' un texgen sulla seconda unita' con l'immagine `_alphaNotch` (alpha test) in `RB_STD_FillDepthBuffer` e `RB_T_FillDepthBuffer` | in parte; **no** `glDepthBoundsEXT` |
| Texture | `glActiveTextureARB`, `glBindTexture`, `glTexImage2D`, `glCompressedTexImage2DARB` (DXT), `glTexImage3D` (immagini di falloff), cubi (`GL_TEXTURE_CUBE_MAP_ARB`), `glTexParameteri`, `glCopyTexSubImage2D` (`CaptureRenderToImage`, `_currentRender` per heat haze), `glTexGenfv` (stadi non programmabili), `glTexEnvi` | in parte; **no** `glCompressedTexImage2DARB`, `glTexImage3D`, `glCopyTexSubImage2D` |
| Matrici e stato fisso | `glMatrixMode`, `glLoadMatrixf`, `glLoadIdentity`, `glBlendFunc`, `glAlphaFunc`, `glEnable/glDisable`, `glColor4fv`, `glClear` | quasi tutte; **no** `glLoadMatrixf` |
| Interrogazione | `glGetString(GL_EXTENSIONS)`, `glGetIntegerv`, `glGetError` | - |

Estensioni richieste dal percorso ARB2 (`R_ARB2_Init`, `R_CheckPortableExtensions`): `GL_ARB_vertex_program`,
`GL_ARB_fragment_program`, `GL_ARB_multitexture`, `GL_ARB_texture_cube_map`, `GL_ARB_texture_compression` con
`GL_EXT_texture_compression_s3tc`, `GL_EXT_stencil_wrap`, facoltative `GL_EXT_stencil_two_side`/
`GL_ATI_separate_stencil` e `GL_EXT_depth_bounds_test`. Non serve un contesto core: tutto e' profilo di
compatibilita' (stato fisso piu' programmi ARB).

## 3. Le passate (mappa su `TD3DrawViewPlan`)

| `TD3DrawPassKind` | Funzioni C++ | Programmi | Cosa disegna |
|---|---|---|---|
| `SubviewView` | `R_AddDrawViewCmd` della sottovista prima della vista; per gli stadi `CropRenderSize`, `CaptureRenderToImage` (`glCopyTexSubImage2D` nell'immagine dello stadio, `_scratch`/`_scratch2`), `UnCrop` | quelli della sottovista | una vista intera (ricorsiva: `SubviewScenes`) |
| `FillDepth` | `RB_STD_FillDepthBuffer`, `RB_T_FillDepthBuffer` (colore nero, `GL_State(GLS_DEPTHFUNC_LESS)`, alpha test per i perforati, `polygonOffset` delle superfici) | nessuno (stato fisso) | le superfici ambiente con `sort` < `SS_POST_PROCESS`, solo profondita' |
| `BeginLight` | `RB_ARB2_DrawInteractions` (inizio luce: `glScissor` della luce, `glClear(GL_STENCIL_BUFFER_BIT)` a 128 se ha ombre, `glDepthBoundsEXT` se acceso) | - | stato |
| `StencilShadows` | `RB_StencilShadowPass`, `RB_T_Shadow` (z-fail o z-pass secondo `ViewInsideShadow`/`R_PotentiallyInsideInfiniteShadow`, due facce con `glActiveStencilFaceEXT` o due passate, `RB_DrawShadowElementsWithCounters`) | `shadow.vp` (vertex program: proietta i vertici con W 0 all'infinito) | `GlobalShadows`/`LocalShadows`, nessun colore |
| `Interactions`, `TranslucentInteractions` | `RB_ARB2_CreateDrawInteractions`, `RB_CreateSingleDrawInteractions`, `RB_SubmittInteraction`, `RB_ARB2_DrawInteraction` (32 `glProgramEnvParameter4fvARB`: `PP_LIGHT_ORIGIN`, `PP_VIEW_ORIGIN`, `PP_LIGHT_PROJECT_S/T/Q`, `PP_LIGHT_FALLOFF_S`, matrici di bump, diffuse, specular, `PP_COLOR_MODULATE/ADD`), `GL_State(GLS_SRCBLEND_ONE | GLS_DSTBLEND_ONE | GLS_DEPTHMASK | GLS_DEPTHFUNC_EQUAL)`, stencil `GL_GEQUAL 128` | `interaction.vfp` (vertex e fragment) | le superfici di luce con le loro tre immagini (bump, diffuse, specular) piu' falloff e proiezione della luce |
| `LightScale` | `RB_STD_LightScale` (`r_lightScale` con `tr.overBright`) | - | rettangoli moltiplicativi |
| `ShaderPasses` | `RB_STD_DrawShaderPasses`, `RB_STD_T_RenderShaderPasses`, `RB_PrepareStageTexturing`/`RB_FinishStageTexturing` (texgen di schermo, riflessi a cubo, skybox, `glTexGenfv`), `RB_SetProgramEnvironment` per gli stadi con `vertexProgram`/`fragmentProgram` | per stadio (`heatHaze*.vfp`, `environment.vfp`, `bumpyEnvironment.vfp`, `ambientLight.vfp`, `colorProcess.vfp`...) | ogni stadio non di luce delle superfici fino al primo `sort` >= `SS_POST_PROCESS`, poi il resto dopo nebbia e fusione |
| `FogLight` | `RB_STD_FogAllLights`, `RB_FogPass`, `RB_T_BasicFog` (immagini `_fog` e `_fogEnter`, texgen dal piano della nebbia, tappo del volume `frustumTris`) | - | superfici globali e locali della luce di nebbia |
| `BlendLight` | `RB_BlendLight`, `RB_T_BlendLight` (texgen dalla proiezione della luce) | - | superfici globali e locali della luce di fusione |

Contorno di ogni vista: `RB_BeginDrawingView` (viewport, scissor, matrice di proiezione, `glClear`, `GL_Cull`
invertito con `isMirror`; il piano di taglio degli specchi e' il texgen `_alphaNotch` della passata di profondita'), `RB_DrawView` per la vista, `RB_SetDefaultGLState` all'inizio del
fotogramma, `GL_State` come macchina a stati con il delta (`GL_ClearStateDelta`). Le gui (`R_RenderGuiSurf`) sono una
superficie 2D a parte e non sono in questo backend: servono `idUserInterface` (fuori da questo documento).

Programmi: i file `glprogs/*.vfp` e `*.vp` di `pak000.pk4` (ambientLight, bumpyEnvironment, colorProcess,
environment, heatHaze, heatHazeWithMask, heatHazeWithMaskAndVertex, interaction, shadow, test e i `nv20_*`/`R200_*`
che il percorso ARB2 non usa) si **leggono come testo** dal file system di id Tech 4 e si danno a
`glProgramStringARB` cosi' come sono (`R_LoadARBProgram`: taglia il testo da `!!ARBvp`/`!!ARBfp` a `END`). Nessun
programma va nel repository; i test usano programmi minimi scritti per il test.

## 4. Classi proposte (una per unit, `DelphiDoom.D3Backend.*` in una cartella nuova `IdTech4\D3Backend`)

- `ID3GlDevice` (interfaccia piccola delle chiamate GL usate, con tipi Delphi; **nessuna** chiamata diretta a
  `dglOpenGL` fuori da un'unica classe): `TD3GlDevice` sopra `dglOpenGL`, `TD3RecordingGlDevice` (finto: scrive le
  righe del registratore senza contesto, con lo stesso `TGlCallEncoder`), cosi' i test girano senza finestra e senza
  driver. Strato: `IdTech4` (modulo) che usa `Framework\Sistema\OpenGlBinding` (L3): ammesso.
- `TD3GlState` (`GL_State`, `GL_Cull`, `GL_SelectTexture`, `GL_TexEnv`, `GL_ClearStateDelta`: la macchina a stati
  con i bit `GLS_*` di `IdTech4\Decl`).
- `TD3VertexCache` (`idVertexCache` senza VBO al primo passo: array client; con `GL_ARB_vertex_buffer_object` dopo),
  `TD3ShadowCache` (`R_CreateShadowCache`/`R_CreateVertexProgramShadowCache`: i vertici raddoppiati con W 0/1 del
  volume turbo).
- `TD3ImageManager` (`idImageManager`: nome -> texture, immagini generate `_white`, `_black`, `_flat`, `_fog`,
  `_fogEnter`, `_noFalloff`, `_quadratic`, `_scratch`, `_currentRender`, cubi; caricamento con
  `Framework\Formati\Texture` e `TImagingImageProgram`; DDS gia' compresse con `glCompressedTexImage2DARB`).
- `TD3ArbPrograms` (`R_ARB2_Init`, `R_LoadARBProgram`, tabella `progs[]`; la sorgente e' un'interfaccia
  `ID3ProgramSource` sul file system).
- `TD3StageEvaluator` (`R_AddDrawSurf`: registri valutati per superficie con `IMaterialRegisters`, `shaderParms`
  dell'entita' e della vista; oggi il frontend non li valuta).
- `TD3InteractionPass` (`RB_ARB2_DrawInteractions`, `RB_CreateSingleDrawInteractions`, `RB_SubmittInteraction`,
  `RB_ARB2_DrawInteraction`), `TD3ShadowPass` (`RB_StencilShadowPass`), `TD3DepthPass`, `TD3ShaderPass`,
  `TD3FogBlendPass`, `TD3LightScalePass`: una classe per gruppo di passate, chiamate nell'ordine di
  `TD3DrawViewPlan` (che resta la sola fonte dell'ordine).
- `TD3Backend` (`RB_DrawView`, `RB_BeginDrawingView`, `RB_ExecuteBackEndCommands` per le viste di un fotogramma:
  prima le `SubviewScenes`, in profondita', poi la vista); `TD3BackendFactory` come composition root.

## 5. Come si prova senza finestra (parita')

1. **Golden del C++ vero**: come per le ombre e le decalcomanie (`Tools\Verifica\255\Build-Harness-*.ps1`), un harness
   bcc32c compila **interi** `draw_common.cpp`, `draw_arb2.cpp`, `tr_render.cpp` e `tr_backend.cpp` con `qgl*` che
   puntano a stub: ogni stub scrive la riga che scriverebbe `TGlCallEncoder` (stesso formato: nome, interi, enum in
   esadecimale, float con i bit, impronta FNV-1a dei buffer di vertici e indici al momento di `glDrawElements`). Il
   driver costruisce `viewDef_t`/`drawSurf_t`/`viewLight_t` da scenari scritti per il test (gli stessi formati delle
   golden delle ombre: cubi, stanze, luci puntiformi e proiettate) e chiama `RB_DrawView`.
2. **Lato Delphi**: `TD3Backend` con `TD3RecordingGlDevice` sugli stessi scenari (via `TD3SceneResult` costruito dal
   frontend sugli stessi dati); confronto riga per riga, float entro 4 ULP dove l'x87 conta (matrici
   `PP_LIGHT_PROJECT_*`), interi e impronte uguali. Nessun contesto, nessun driver: gira nella suite DUnitX a Win32 e
   Win64.
3. **Con un contesto vero** (prova a mano, finestra nascosta come in `Tools\Verifica\opengl`): `Doom3 -viewmap` (o un
   `-render` nuovo) con il registratore agganciato (`GLRECORD`) per controllare che `TD3GlDevice` emetta lo stesso
   flusso del finto; immagini a schermo confrontate a occhio con il gioco originale. **Da verificare**: il GL software di
   Windows (GDI, OpenGL 1.1) non ha i programmi ARB; nella VM serve un driver che li abbia (per esempio Mesa
   `llvmpipe` accanto all'eseguibile) o una scheda vera.
4. **Prerequisito (fetta 0)**: estendere il registratore (`Genera-Thunks.ps1`) alle funzioni marcate "no" in tabella
   e `TGlCallEncoder` all'impronta di `glDrawElements` (indici e array client attivi, come fa gia' per
   `glDrawArrays` in `ClientArrays`).

## 6. Fette, in ordine (stime in giorni di lavoro di un agente)

| Fetta | Contenuto | Prova | Stima |
|---|---|---|---|
| 0 | Registratore esteso (programmi ARB, attributi, `glDrawElements`, stencil a due facce, depth bounds, texture compresse e 3D, copia del framebuffer) | test del registratore con funzioni finte, `Tests\DelphiDoom.Tests.OpenGl` | 1 (**fatta**, nona fetta: `Framework\Sistema\OpenGlBinding\Recorder\CLAUDE.md`) |
| 1 | `ID3GlDevice`, `TD3GlDevice`, `TD3RecordingGlDevice`, `TD3GlState`; harness bcc32c con gli stub `qgl*` (solo `tr_backend.cpp`) | golden di `GL_State` su sequenze di stati | 2 (**fatta**, 2026-12-19: vedi §8) |
| 2 | `TD3VertexCache` (array client) e `TD3ShadowCache`; `FillDepth` (`RB_STD_FillDepthBuffer`) | golden: profondita' di stanze e cubi | 2 (**fatta**, 2026-12-19, senza `TD3ShadowCache` che passa alla fetta 3: vedi §9) |
| 3 | `TD3ShadowPass` (z-pass/z-fail, due facce e due passate, `shadow.vp` di prova) | golden degli scenari delle ombre esistenti | 2-3 (**fatta**, 2026-12-19: vedi Â§10) |
| 4 | `TD3ImageManager` (immagini generate e da file, DDS compresse) e `TD3ArbPrograms` | test con finti; golden del caricamento dei programmi | 3 (**fatta in parte**, 2026-12-20: programmi e immagini generate, senza file, DDS e tabella dei nomi: vedi §11) |
| 5 | `TD3InteractionPass` (`interaction.vfp`, i 32 parametri, `RB_CreateSingleDrawInteractions` con gli stadi di bump/diffuse/specular) e `TD3StageEvaluator` | golden delle interazioni (luci puntiformi e proiettate) | 4-5 (**fatta**, 2026-12-20, senza `TD3StageEvaluator`: i registri arrivano dal frontend; vedi §12) |
| 6 | `TD3ShaderPass` (stadi, texgen, programmi degli stadi, specchi a texgen di schermo), `LightScale` | golden per stadio | 4 (**fatta**, 2026-12-20, con la nebbia e la fusione della fetta 7: vedi §11) |
| 7 | `TD3FogBlendPass` (nebbia e fusione) | golden con una luce di nebbia e una di fusione | 2 (**fatta con la fetta 6**: `TD3FogLightPass`, §11) |
| 8 | Sottoviste: crop, `CaptureRenderToImage`, piano di taglio (`_alphaNotch`), `GL_Cull` invertito | golden di uno specchio e di uno stadio | 2 (**fatta**, 2026-12-20: copie, immagini delle sottoviste e cinematiche, vedi §12) |
| 9 | Collegamento: `Doom3 -render` (finestra) e mars_city1 a occhio; misure solo dopo | prova a mano (`docs\PROVE_A_MANO.md`) | 3 (**fatta**, 2026-12-23: `Doom3 -record` e `-glwindow`, tabella delle immagini e file, vedi §13; la finestra non e' mai stata aperta) |

Totale indicativo: 25-30 giorni. Licenza: le unit derivate dai `.cpp` del renderer sono GPL v3 o successiva con gli
Additional Terms; `ID3GlDevice`, il finto e i test GPL v2 o successiva.

## 7. Rischi e decisioni aperte

- **Registri per superficie**: fatti nella nona fetta (`TD3DrawSurf.ShaderRegisters`, `TD3SceneLight.ShaderRegisters`,
  `ID3RenderMaterialRegisters`; vedi `IdTech4\D3Render\CLAUDE.md`); mancano i gruppi di tempo e l'ampiezza del suono.
- **Cache dei vertici**: il frontend da' i vertici per superficie (`ID3TriSurface`); il backend li copia; con i VBO la
  vita della cache per fotogramma va progettata (il C++ usa `R_FrameAlloc` e la cache temporanea).
- **Tangenti**: fatte nella nona fetta per gli MD5 posati (`ID3SurfaceVertexes`, derivate alla prima richiesta come `R_CreateAmbientCache`; parita' sul vero `R_DeriveTangents` nell'harness delle ombre); le superfici del `.proc` non danno ancora i loro vertici interi (`ID3TriSurface` ha solo le posizioni): serve prima della fetta 2.
- **Precisione**: le matrici dei parametri dei programmi sono `float` del C++ calcolate in x87: golden con 4 ULP.
- **Gui**: `R_RenderGuiSurf` e `idUserInterface` (2D) restano fuori; la superficie della gui si disegna come le altre
  solo se il materiale ha stadi.
- **Non si fa**: i percorsi NV10, NV20, R200, CG (`draw_nv10.cpp`, `draw_nv20.cpp`, `draw_r200.cpp`, `draw_exp.cpp`),
  `r_useShadowVertexProgram 0` (volumi CPU: gia' fatti nel frontend, non serve un secondo backend).

## 8. Fetta 1 fatta (2026-12-19): dispositivo GL e macchina a stati

Cartella nuova `IdTech4\D3Backend` (riga in `docs\Strati.psd1`, modulo `IdTech4`): `ID3GlDevice` (23 funzioni, solo
quelle della macchina a stati), `TD3GlDevice` su `dglOpenGL`, `TD3RecordingGlDevice` (stesso `TGlCallEncoder` e stessi
tipi degli argomenti dei thunk), `ID3BackendSettings` (`r_useStateCaching`, `r_useScissor`), `ID3GlState`/`TD3GlState`
(`RB_SetDefaultGLState`, `GL_SelectTexture`, `GL_Cull`, `GL_TexEnv`, `GL_ClearStateDelta`, `GL_State`, `RB_SetGL2D`).
Oracolo: `Tools\Verifica\255\Build-Harness-GlState.ps1` (le sette funzioni vere tagliate da `tr_backend.cpp`, bcc32c,
`qgl*` che scrivono le righe dell'encoder, nessuna idlib); 13 scenari in `Tests\Data\D3Backend\glstate`, uguali riga
per riga a Win32 e Win64; `TD3GlDevice` provato sotto i thunk del registratore con funzioni finte (stesse righe del
dispositivo che registra). Suite `Tests\DelphiDoom.Tests.D3Backend`: 44 test. Difetti conservati, differenze e cose
non provate (nessun contesto vero, nessuna scena reale) in `IdTech4\D3Backend\CLAUDE.md`. Rispetto al §4: `TD3GlState`
ha anche un'interfaccia (`ID3GlState`) perche' le passate delle fette successive dipendano dal contratto; i campi delle
immagini di `tmu_t` restano alla fetta 4.

## 9. Fetta 2 fatta (2026-12-19): comandi del fotogramma, vista, riempimento della profondita'

Unit nuove in `IdTech4\D3Backend`: `TD3Backend` (`RB_ExecuteBackEndCommands`, `RB_SetBuffer`, `RB_SwapBuffers`,
`RB_DrawView`, `RB_STD_DrawView`, `RB_BeginDrawingView`), `TD3DepthPass` (`RB_STD_FillDepthBuffer`,
`RB_T_FillDepthBuffer`), `TD3SurfaceListRenderer`, `TD3ElementsDrawer`, `TD3StageTexturing`, `TD3LightScale`,
`TD3VertexCache` (array client), `TD3BackendViewState`, immagini gia' caricate (`idImage::Bind`/`BindNull` in
`TD3GlState`), `TD3BackendFactory`; ingresso `TD3BackendView`/`TD3BackendCommand` (`View.Types`). Le passate dopo la
profondita' (fette 3-7) sono il contratto `ID3BackendViewPasses`, chiamato nell'ordine di `RB_STD_DrawView` con le
passate di `TD3DrawViewPlan`. Rispetto al §4: `TD3ShadowCache` passa alla fetta 3 (suo unico consumatore); il §5.1
diceva di compilare **interi** i `.cpp`: l'harness ne taglia le funzioni (come quelli delle fette precedenti),
senza idlib, con finti dei tipi; l'encoder del registratore e' riscritto in C, quindi anche le impronte di
`glDrawElements` (indici, posizioni, coordinate) sono confrontate. Le immagini non aspettano la fetta 4: la parte GL di
`Bind` e' qui, il caricamento resta alla fetta 4. Oracolo `Tools\Verifica\255\Build-Harness-Backend.ps1`: 5 scenari
sintetici (1689 righe) e mars_city1 (`-External`, 434 righe, due viste della partenza) uguali riga per riga a Win32 e
Win64. Difetti conservati, differenze (texgen di cielo, vetro e riflesso negli stadi perforati, `RC_COPY_RENDER`:
eccezione) e cose non provate in `IdTech4\D3Backend\CLAUDE.md`. Suite `Tests\DelphiDoom.Tests.D3Backend`: 84 test (con `cull_invalidate`, 14 scenari della macchina a stati). Limite noto per la fetta 6: `ID3BackendViewPasses.DrawShaderPasses` non restituisce le superfici fatte (nel C++ decidono la seconda chiamata con `r_skipAmbient`/`r_skipPostProcess`); la seconda chiamata viene dal piano.
**Passo successivo**: fetta 3 (`TD3ShadowPass`, `TD3ShadowCache`, `glStencilOp`/`glActiveStencilFaceEXT`, il
programma `shadow.vp` di prova), dentro `ID3BackendViewPasses.DrawInteractions`.

## 10. Fetta 3 fatta (2026-12-19): ciclo delle luci e ombre a stencil

Unit nuove in `IdTech4\D3Backend`: `TD3LightInteractionPass` (`RB_ARB2_DrawInteractions`), `TD3StencilShadowPass`
(`RB_StencilShadowPass`, `RB_T_Shadow`, `RB_DrawShadowElementsWithCounters`), `TD3ShadowCache` (`R_Create*ShadowCache`),
`TD3SurfaceChainRenderer`, `TD3DepthHack`, `ID3LightPassSettings`; le interazioni sono il contratto
`ID3BackendInteractionDrawer` (fetta 5). Rispetto al Â§3 e al Â§4: **non esiste un disegno a due facce** nel sorgente GPL
(`glActiveStencilFaceEXT` solo caricato, `r_useTwoSidedStencil` solo stampato; `RB_T_Shadow` fa due chiamate con
`GL_Cull`), e non c'e' uno z-fail di Carmack: la scelta e' tra "esterno" (depth pass, con meno tappi) e il precarico
"patent-free" piu' depth pass. `TD3ShadowPass` si chiama `TD3StencilShadowPass`; il ciclo delle luci (che il Â§4 metteva
in `TD3InteractionPass`) e' in questa fetta perche' decide le passate d'ombra; `shadow.vp` non serve qui (si lega solo
il nome 5: il caricamento dei programmi e' la fetta 4). Oracolo `Tools\Verifica\255\Build-Harness-StencilShadow.ps1`: 5
scenari sintetici (2511 righe) e mars_city1 (`-External`, 860 righe, una vista con 25 volumi di 21 luci) uguali riga per
riga a Win32 e Win64. Il frontend da' ora `viewSeesShadowPlaneBits` e `globalLightOrigin` delle luci. Difetti conservati,
differenze e cose non provate in `IdTech4\D3Backend\CLAUDE.md`. Suite `Tests\DelphiDoom.Tests.D3Backend`: 104 test.
**Passo successivo**: fetta 4 (immagini e programmi ARB) o 5 (interazioni, dentro `ID3BackendInteractionDrawer`).
## 10. Adattatore della scena fatto (2026-12-19, ondata P2): prerequisito della fetta 9

`TD3BackendSceneAdapter` (`IdTech4\D3Backend\DelphiDoom.D3Backend.SceneAdapter`) fa di un `TD3SceneResult` la
`TD3BackendView` e i comandi del fotogramma: un `viewEntity_t` per entita' della vista (e lo spazio del mondo per il
prelight), superfici ambiente, decalcomanie e di luce con materiale (`TD3BackendDeclMaterials` sopra `IdTech4\Decl`),
registri, scissor e vertici interi nella cache (`ID3VertexCacheAllocator`), luci con materiale, registri, scissor,
proiezione, nebbia e le tre liste di interazioni (`TD3BackendLight` in `View.Types` ha ora le liste e `Parms`), le
passate di `TD3DrawViewPlan`, le sottoviste prima della vista (`RC_COPY_RENDER` dopo uno stadio: fetta 8). Le ombre
entrano da `ID3BackendShadowAdapter` (fetta 3; senza: `ED3BackendException` per una luce con ombre); le immagini da
`ID3BackendImageResolver` (fetta 4). Per i vertici, `IdTech4\D3Render` tiene ora i vertici interi delle superfici
statiche (`ID3SurfaceDrawVertsCleanup`, normali del `.proc` e tangenti di `R_CleanupTriangles`).
**Prova su mars_city1** (8 viste del riepilogo di `Doom3 -headless` dopo 100 fotogrammi: 587 superfici, 54 luci, 736
interazioni): lo scenario esportato dall'adattatore da' 2461 righe GL uguali con il vero backend (`Build-Harness-
Backend.ps1 -External`); i vertici interi delle 1788 superfici delle aree sono uguali bit per bit al vero
`R_CleanupTriangles` sul `.proc` letto dal vero `idLexer` (`Build-Harness-BackendScene.ps1`, nuovo); matrici dei modelli
esatte, vista e model view entro 4 ULP di 4096. Trovato e corretto un difetto di `Framework\Formati\Models`
(`NegativePolarity`). Cosa e' provato su dati indipendenti e cosa su scenari condivisi: `IdTech4\D3Backend\CLAUDE.md`.
L'uguaglianza delle righe GL vale per la scena con `modelDepthHack` 0: 4 superfici di particelle con `depthHack`
nelle 8 viste che il C++ disegnerebbe con `RB_EnterModelDepthHack` (da portare nel frontend). **Resta per la fetta 9**:
il composition root (fabbrica del backend con l'adattatore), il caricamento delle immagini (fetta 4), `modelDepthHack`,
le gui (le superfici di `R_RenderGuiSurf` non entrano nelle `DrawSurfs` del frontend).
## 11. Fetta 4 fatta (2026-12-20, ondata Q1): programmi ARB e immagini come texture

Unit nuove in `IdTech4\D3Backend`: `TD3ArbPrograms` (`R_LoadARBProgram`, `R_FindARBProgram`, `R_ReloadARBPrograms_f`,
`R_ARB2_Init`; la tabella `progs[]` e' lo stato dell'oggetto; i file da `ID3ProgramSource`), `TD3ConsolePrinter`,
`TD3GlImage` (`GenerateImage`, `GenerateCubeImage`, `GetDownsize`, `SetImageFilterAndRepeat`, `PurgeImage`, `Bind` con il
generatore, `MakeDefault`), `TD3ImageFormatSelector`, `TD3ImageGenerators` (le immagini di `idImageManager::Init`),
`TD3GlErrorCheck`, `ID3ImageSettings`; `ID3GlDevice` ha 10 funzioni nuove (le prime che rispondono: `TD3RecordingGlDevice`
chiede le risposte a un `ID3GlDriverAnswers`). Rispetto al §4: `TD3ImageManager` **non** c'e' (tabella dei nomi,
`ImageFromFunction`/`ImageFromFile`, `ChangeTextureFilter`): le immagini nascono da `TD3GlImage` con il loro generatore, la
tabella e' della fetta 9; il caricamento dei file, le DDS precompresse (`glCompressedTexImage2DARB`) e le immagini parziali
restano da fare (un file entrera' come generatore che legge i pixel); `Generate3DImage` non ha chiamanti nel sorgente.
Rispetto al §3: `R_LoadARBProgram` non taglia "da `!!ARBvp`/`!!ARBfp` a `END`" in senso stretto: prende il **primo**
`END` dopo l'intestazione, anche dentro una parola, e il testo si ferma al primo 0 del file. Oracoli
`Tools\Verifica\255\Build-Harness-Programs.ps1` (4 scenari sintetici, 625 righe; `-External` sui 15 `glprogs` di
`pak000.pk4`, letti dal pk4 lato Delphi: 235 righe uguali) e `Build-Harness-Images.ps1` (4 scenari, 1683 righe, i pixel di
ogni livello delle mip map come impronta), uguali riga per riga a Win32 e Win64. Difetti conservati, differenze e cose non
provate in `IdTech4\D3Backend\CLAUDE.md`. Suite `Tests\DelphiDoom.Tests.D3Backend`: 155 test. **Rischio per le fette 5, 6
e 9**: gli identificativi dei programmi dei materiali dipendono dall'ordine delle prime ricerche (nel C++ l'analisi dei
materiali). Il compito nominava programmi `diffuse` e `skybox`: in `progs[]` del sorgente GPL non ci sono (vedi
`IdTech4\D3Backend\CLAUDE.md`).
## 11. Fetta 6 fatta (2026-12-20, ondata Q2): passate degli shader, texgen, nebbia, fusione, scala della luce

Unit nuove in `IdTech4\D3Backend`: `TD3ShaderPass` (`RB_STD_DrawShaderPasses`, `RB_STD_T_RenderShaderPasses`,
`RB_SetProgramEnvironment(Space)`), `TD3FogLightPass` (`RB_STD_FogAllLights`, `RB_FogPass`, `RB_BlendLight`: la fetta 7),
`TD3LightScalePass` (`RB_STD_LightScale`), `TD3BackendViewPasses` (il contratto `ID3BackendViewPasses` sulle passate, con il
ciclo delle luci della fetta 3 dato), `TD3SkyTexGen` (`R_SkyboxTexGen`, `R_WobbleskyTexGen`, chiamate dall'adattatore come
`R_AddDrawSurf`), `ID3ShaderPassSettings`; contratti `ID3BackendShaderMaterial`, `ID3BackendShaderPassImages` (immagini di
`globalImages` e copia di `_currentRender`: fetta 4), `ID3BackendProgramNumbers` (`R_FindARBProgram`: fetta 4). Rispetto al
§2 e al §4: `TD3StageTexturing` ha tutti i texgen del percorso ARB2 (i programmi fissi si legano con i numeri di
`program_t`); `DrawShaderPasses` restituisce il numero di superfici fatte e `TD3Backend` decide la seconda chiamata come
`RB_STD_DrawView` (non piu' dal piano); `FogAllLights` scorre le luci della vista come l'originale; `ID3GlDevice` + 13
funzioni (58), il registratore + `glColor3fv` e `glTexEnvfv` (regole dell'encoder e thunk). Oracolo
`Tools\Verifica\255\Build-Harness-ShaderPasses.ps1` (il vero `RB_STD_DrawView` intero, solo il ciclo delle luci e' uno
stub): 6 scenari sintetici (3305 righe) uguali a Win32 e Win64; mars_city1 (`-External`, 16 viste: le 8 della partenza e
8 dalle luci di nebbia `fogs/basicfog`; 12967 righe: 5 cieli, 22 superfici post process, riflessi, `heatHaze`, 7 luci di
nebbia con 19 superfici) uguale salvo 34 righe dell'occhio nello spazio dell'entita' (`PP 5`) e 11 piani della nebbia di
`RB_T_BasicFog` (somme di prodotti di migliaia: x87 di Delphi e bcc32c differiscono nell'ultimo bit). mars_city1 non ha luci
di fusione: la fusione e' provata sugli scenari sintetici. Trovato e corretto un difetto di `TD3ElementsDrawer` (una
superficie senza indici delle catene della nebbia non si disegnava). Restano eccezioni dichiarate: cinematiche, immagini
dinamiche (fetta 8), `megaTexture` (portata il 2026-12-24, §14), stadi con programmi senza numeri (fetta 4);
`R_WobbleskyTexGen` non e' nell'harness.
Dettagli, difetti conservati e cose non provate in `IdTech4\D3Backend\CLAUDE.md`. Suite: `Tests.D3Backend` 133,
`Tests.D3BackendScene` 32, `Tests.OpenGl` 260.
## 12. Fetta 8 fatta (2026-12-20, ondata R2): sottoviste, copie del framebuffer, cinematiche

`RC_COPY_RENDER` (`RB_CopyRender`) con il comando che porta crop e immagine; `idImage::CopyFramebuffer` e
`idImage::UploadScratch` in `TD3GlImage` (`ID3BackendCopyImage`); `RB_BindVariableStageImage` intero in `TD3ShaderPass`
(cinematiche e immagini degli stadi delle sottoviste, `ID3BackendVariableStageImages`); `TD3DynamicStageImages` (`stage->image`
di `R_RemoteRender`/`R_MirrorRender`/`R_XrayRender`, condiviso e mai azzerato come nel materiale dell'originale);
`TD3ShaderPassImages` (la prima realizzazione di `ID3BackendShaderPassImages`: `_currentRender` vera); l'adattatore emette la
copia del crop della sottovista nell'immagine dello stadio. Rispetto al §3 e al §6: crop, piano di taglio (`_alphaNotch`) e
`GL_Cull` invertito erano gia' della fetta 2 (scenario `depth_mirror`) e del frontend (`TD3RenderCrops`); la fetta 7 (nebbia e
fusione) era stata fatta con la 6. Le eccezioni `ED3BackendException` lasciate per `RC_COPY_RENDER`, le immagini dinamiche e le
cinematiche non ci sono piu'; resta `megaTexture` (nessun dato la usa; portata il 2026-12-24, §14). Oracoli: `Build-Harness-Images.ps1` (scenario `copy`, 277
righe) e il nuovo `Build-Harness-Subviews.ps1` (3 scenari, 2663 righe), uguali riga per riga a Win32 e Win64; mars_city1 (8 viste
della partenza e 3 dello specchio del bagno, `SS_SUBVIEW`: 9713 righe) uguale al vero backend salvo 27 occhi nello spazio
dell'entita' e 31 piani della nebbia (le categorie x87 della fetta 6, misurate: 1-2 ULP). **Non provato**: stadi remoti, specchio a stadio e xray
su dati veri (mars_city1 non ne ha), le cinematiche vere (nei test sono un finto su entrambi i lati; un adattatore su
`IRoqPlayer` e' della fetta 9 e non avra' la parita' dei pixel), un contesto GL vero. Dettagli in `IdTech4\D3Backend\CLAUDE.md`.
Suite: `Tests.D3Backend` 209, `Tests.D3BackendScene` 36, `Tests.OpenGl` 260.
## 12. Fetta 5 fatta (2026-12-20, ondata R1): interazioni e ombre dell'adattatore di scena

Unit nuove in `IdTech4\D3Backend`: `TD3InteractionPass` (`RB_ARB2_CreateDrawInteractions`, `RB_ARB2_DrawInteraction`:
l'`ID3BackendInteractionDrawer` della fetta 3), `TD3SingleInteractions` (`RB_CreateSingleDrawInteractions`,
`RB_SubmittInteraction`, `R_SetDrawInteraction`, `RB_BakeTextureMatrixIntoTexgen`), `Interaction.Types`,
`ID3BackendInteractionImages`, `ID3InteractionSettings`, `TD3BackendShadowAdapter` (l'`ID3BackendShadowAdapter` di
produzione) e `ID3ShadowCacheAllocator`; `TD3BackendFactory.CreateInteractionPass`; `ID3GlState` + `SelectTextureNoClient` e
`ForgetTextureUnit`. Rispetto al §3 e al §4: il nome della classe e' `TD3InteractionPass` come proposto, ma il ciclo delle
luci resta `TD3LightInteractionPass` (fetta 3); `RB_SubmittInteraction` non e' una classe a parte; `TD3StageEvaluator` non
serve (i registri delle superfici e delle luci arrivano gia' valutati dal frontend, nona fetta); i 32
`glProgramEnvParameter4fvARB` del §3 sono 14 del vertex program e 2 del fragment program per interazione (piu' 2 con
`r_testARBProgram`). **Duplicazione tolta**: scissor, origine e `viewInsideLight` della luce sono solo in
`TD3BackendLightParms` (prima anche in `TD3BackendLightShadows`, che il ciclo leggeva e nessuno scriveva: test che falliva
prima). Oracolo `Tools\Verifica\255\Build-Harness-Interactions.ps1` (ciclo, ombre e interazioni veri; un solo cambio
dichiarato: `memset` di `drawInteraction_t inter`): 5 scenari sintetici (3588 righe) uguali a Win32 e Win64; mars_city1
(`-External`, le 8 viste della partenza con l'adattatore delle ombre di produzione: 33359 righe, 800 interazioni, 390 ombre)
uguale salvo 187 parametri del vertex program `PP 4..8` (somme di prodotti, al massimo 1 ULP sui valori grandi, 3,4E-6 sulla
distanza di un piano), contati con un tetto. Dettagli, difetti conservati e cose non provate in
`IdTech4\D3Backend\CLAUDE.md`. Suite: `Tests.D3Backend` 199, `Tests.D3BackendScene` 41.
## 13. Fetta 9 fatta (2026-12-23, ondata S2): il collegamento al gioco

`TD3BackendRenderer` (`IdTech4\D3Backend\DelphiDoom.D3Backend.Renderer`) e' il backend intero di un gioco: la tabella delle
immagini (`TD3ImageManager`, `idImageManager::Init/ImageFromFunction/ImageFromFile/GetImage`, i file con `R_LoadImageProgram`
e `R_LoadCubeImages` su `Framework\Formati\Imaging` e `Framework\Formati\Texture`), i programmi ARB letti da `glprogs/`, le
cache del fotogramma, l'adattatore di scena con le ombre di produzione, il ciclo delle luci, le passate degli shader, le
copie delle sottoviste e le cinematiche RoQ degli stadi; `RenderFrame` fa i comandi di un fotogramma dalle scene del
frontend e li esegue. `IdTech4\Doom3` lo collega al motore (`TD3RenderBackend`) in due modi: `Doom3 -record <file>` (il
dispositivo che registra: le chiamate GL di ogni fotogramma in un file, con conteggi e impronte nel riepilogo) e
`Doom3 -glwindow` (`TD3GlDevice` nel contesto di una finestra di `Framework\Sistema\GameHost`, `ID3GlContext` iniettato:
**mai eseguito**, prova a mano N1 di `docs\PROVE_A_MANO.md`). Rispetto al §6: il nome del modo e' `-glwindow` (come
`Quake3Server`), non `-render`; il §4 `TD3ImageManager` c'e' ora, senza le DDS precompresse (dichiarato); il §5.3 (lo stesso
flusso da `TD3GlDevice` con il registratore agganciato) non e' fatto.
**Prova** (mars_city1, dati commerciali): 60 fotogrammi della vista del giocatore e le 8 viste del riepilogo, **0
`ED3BackendException`, 0 immagini non caricate, 22 programmi**; il file delle chiamate dei 60 fotogrammi e' uguale byte per
byte in due esecuzioni e a Win32 e Win64 (le 8 viste del riepilogo dopo 160 fotogrammi differiscono a Win64 in 18 impronte
dei vertici dei volumi d'ombra, presumibilmente l'ultimo bit di modelli animati tra x87 e SSE). Per arrivarci
`TD3VertexCache` mette le copie di un fotogramma in blocchi contigui azzerati, come la memoria del fotogramma dell'originale:
le interazioni disegnano con l'array delle coordinate di una superficie precedente lasciato acceso da `RB_StencilShadowPass`
(come l'originale) e il registratore lo legge oltre la copia, prima nella memoria del heap. **Oracolo** `Tools\Verifica\255\Build-Harness-ImageFiles.ps1` (vero `ImageFromFile`
e vero caricamento con il vero `idLexer`): 978 righe uguali, salvo i pixel di 23 normal map di `addnormals` (39835 byte
su 15171584 diversi di 1 al piu', in pari numero sopra e sotto: precisione x87; un arrotondamento a `Single` di
`AddNormalMaps` che dava 1442450 byte quasi tutti uno sopra e' stato trovato cosi' e corretto in `Framework\Formati\Imaging`). Dettagli, difetti conservati, differenze e cose non provate in `IdTech4\D3Backend\CLAUDE.md`
(fetta 9) e `IdTech4\Doom3\README.md`. **Resta**: la prova con la finestra e un driver veri, le DDS precompresse
(`glCompressedTexImage2DARB`), le gui (`R_RenderGuiSurf` nel backend), `soundMap`, il punto della divisione per zero che le
maschere coprono, le misure.

## 14. Mega texture fatta (2026-12-24)

`idMegaTexture` e `idTextureLevel` di `renderer\MegaTexture.cpp` in `IdTech4\D3Backend` (`TD3MegaTexture`, `TD3MegaTextureLevel`,
`TD3MegaTextureLoader`, contratti piccoli per file, GL, immagini e cvar); collegate alla dichiarazione dei materiali
(`TD3BackendDeclMaterial` con un `ID3MegaTextureLoader`: la mega texture nasce con il materiale, come `ParseStage`) e a
`RB_STD_T_RenderShaderPasses` (`TD3ShaderPass`: mappatura e legame prima dei `vertexParm`, slegamento dopo le immagini del
programma); `TD3BackendRenderer` le riceve con `ID3MegaTextureFiles`, `Doom3` sul file system del gioco. L'eccezione della
fetta 6 non c'e' piu'; resta per uno stadio la cui mega texture non si e' caricata (il C++ tiene un puntatore liberato).
Oracolo: `Tools\Verifica\255\Build-Harness-MegaTexture.ps1` (il vero `MegaTexture.cpp` sulla idlib vera di
`Tools\Verifica\108`, bcc32c), 6 scenari con `.mega` sintetici, 3916 righe uguali a Win32 e Win64 (anche una mappatura non
diadica). Non portato: lo strumento `MakeMegaTexture_f` (con `GenerateMegaMipMaps` e `GenerateMegaPreview`). Non provato:
nessun `.mega` vero (nessun dato di Doom 3 ne ha), il programma `megaTexture.vfp`, un contesto GL vero. Dettagli in
`IdTech4\D3Backend\CLAUDE.md` (sezione "Mega texture").
