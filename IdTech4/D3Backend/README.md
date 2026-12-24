# IdTech4\D3Backend — backend ARB2 di Doom 3

Il backend che disegna con OpenGL cio' che il frontend di `IdTech4\D3Render` decide (`TD3SceneResult`,
`TD3DrawViewPlan`). Progetto e fette in `docs\DOOM3_BACKEND_ARB2.md` (issue #255, fase 8). **Fetta 1** (2026-12-19):
il dispositivo GL e la macchina a stati di `tr_backend.cpp`, nient'altro (niente cache dei vertici, immagini, programmi,
passate).

## Unit

| Unit | Contenuto |
|---|---|
| `DelphiDoom.D3Backend.Types` | `GLS_POLYMODE_LINE`, `GLS_ATEST_*`, `GLS_DEFAULT` (gli altri `GLS_*` sono in `DelphiDoom.Decl.Material.Types`), `MAX_MULTITEXTURE_UNITS`, `ED3BackendException`, `TD3GlConfig` (i campi di `glconfig_t` che lo stato legge) |
| `DelphiDoom.D3Backend.GlDevice.Intf` | `ID3GlDevice`: le 23 funzioni GL della fetta 1 e le 17 della fetta 2, un metodo per funzione, tipi Delphi |
| `DelphiDoom.D3Backend.GlDevice` | `TD3GlDevice`: `ID3GlDevice` sul contesto corrente, l'unica unit del backend che usa `dglOpenGL` per chiamare |
| `DelphiDoom.D3Backend.RecordingGlDevice` | `TD3RecordingGlDevice`: `ID3GlDevice` senza contesto, ogni chiamata diventa la riga di `TGlCallEncoder` su un `IGlCallRecorder` |
| `DelphiDoom.D3Backend.Settings.Intf` / `.Settings` | `ID3BackendSettings` (`r_useStateCaching`, `r_useScissor`) e `TD3BackendSettings` con i valori di default dell'originale |
| `DelphiDoom.D3Backend.GlState.Intf` / `.GlState` | `ID3GlState` / `TD3GlState`: `RB_SetDefaultGLState`, `GL_SelectTexture`, `GL_Cull`, `GL_TexEnv`, `GL_ClearStateDelta`, `GL_State`, `RB_SetGL2D` e il vettore `glstate_t`; dalla fetta 2 anche la parte GL di `idImage::Bind` e `BindNull` |
| `DelphiDoom.D3Backend.DrawSettings.Intf` / `.DrawSettings` | `ID3BackendDrawSettings` (`r_offsetfactor`, `r_offsetunits`, `r_lightScale`, `r_singleTriangle`, `r_skipRender`, `r_clear`, `r_finish`, `r_frontBuffer`) con i default dell'originale (fetta 2) |
| `DelphiDoom.D3Backend.View.Types` | `TD3DrawVert` (`idDrawVert`, 60 byte), `TD3BackendSpace`, `TD3BackendTriangles`, `TD3BackendSurface`, `TD3BackendLight`, `TD3BackendView` (`viewDef_t` con le passate di `TD3DrawViewPlan`), `TD3BackendCommand` |
| `DelphiDoom.D3Backend.Material.Intf`, `.Image.Intf`, `.Images.Intf`, `.VertexCache.Intf`, `.ViewPasses.Intf`, `.Window.Intf` | i contratti di materiale, immagine, immagini di ogni vista, cache dei vertici, passate dopo la profondita' (fette 3-7) e finestra |
| `DelphiDoom.D3Backend.Image` / `.Images` | un'immagine gia' caricata (`idImage::Bind` sullo stato) e le immagini `_white`/`_alphaNotch` con `BindNull` |
| `DelphiDoom.D3Backend.VertexCache` | `TD3VertexCache`: la cache temporanea del fotogramma in memoria client |
| `DelphiDoom.D3Backend.ViewState` | `TD3BackendViewState`: i membri di `backEnd` condivisi dalle passate |
| `DelphiDoom.D3Backend.ElementsDrawer` / `.SurfaceListRenderer` / `.StageTexturing` / `.LightScale` | `RB_DrawElementsWithCounters`; `RB_RenderDrawSurfListWithFunction` e depth hack; matrice e texgen di uno stadio; `RB_DetermineLightScale` |
| `DelphiDoom.D3Backend.DepthPass` | `TD3DepthPass`: `RB_STD_FillDepthBuffer`, `RB_T_FillDepthBuffer` |
| `DelphiDoom.D3Backend.Backend` | `TD3Backend`: `RB_ExecuteBackEndCommands`, `RB_SetBuffer`, `RB_SwapBuffers`, `RB_DrawView`, `RB_STD_DrawView`, `RB_BeginDrawingView` |
| `DelphiDoom.D3Backend.Factory` | `TD3BackendFactory`: il composition root del backend |

## Uso

```pascal
LDevice := TD3GlDevice.Create;                                  // o TD3RecordingGlDevice.Create(Recorder)
LState := TD3GlState.Create(LDevice, TD3BackendSettings.Create, Log, TD3GlConfig.Make(1024, 768, 4, 16));
LState.SetDefaultState;                                         // RB_SetDefaultGLState
LState.SetMirrorView(View.IsMirror);
LState.State(GLS_SRCBLEND_ONE or GLS_DSTBLEND_ONE or GLS_DEPTHMASK or GLS_DEPTHFUNC_EQUAL);
LState.Cull(Material.GetCullType);
```

Test: `Tests\DelphiDoom.Tests.D3Backend` (84, Win32 e Win64). Oracoli C++: `Tools\Verifica\255\Build-Harness-GlState.ps1`
(fetta 1) e `Build-Harness-Backend.ps1` (fetta 2; con `-External` anche su mars_city1, dati fuori dal repository).

**Fetta 2** (2026-12-19): i comandi del fotogramma, la vista e il riempimento della profondita' (dettagli in
`CLAUDE.md`):

```pascal
LFactory := TD3BackendFactory.Create(Device, Settings, TD3BackendDrawSettings.Create, Log, Config);
LImages := LFactory.CreateImages(LFactory.CreateImage('_white', TD3TextureType.Texture2D, 5),
  LFactory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, 6));
LBackend := LFactory.CreateBackend(LImages, VertexCache, ViewPasses, Window);
LBackend.ExecuteCommands([TD3BackendCommand.MakeSetBuffer(GL_BACK, Frame), TD3BackendCommand.MakeDrawView(View),
  TD3BackendCommand.Make(TD3BackendCommandKind.SwapBuffers)]);
```

**Fetta 3** (2026-12-19): il ciclo delle luci e le ombre a stencil (dettagli in `CLAUDE.md`):

| Unit | Contenuto |
|---|---|
| `DelphiDoom.D3Backend.Shadow.Types` | `TD3ShadowCacheVertex` (`shadowCache_t`, 16 byte), `TD3BackendShadowTriangles`, `TD3BackendShadowSurface`, `TD3BackendLightShadows` (campo `Shadows` di `TD3BackendLight`), `D3_SHADOW_CAP_INFINITE`, `D3_VPROG_STENCIL_SHADOW`, `D3_PP_LIGHT_ORIGIN` |
| `DelphiDoom.D3Backend.ShadowCache.Intf` / `.ShadowCache` | `ID3ShadowCache` / `TD3ShadowCache`: `R_CreateVertexProgramShadowCache`, `R_CreatePrivateShadowCache` |
| `DelphiDoom.D3Backend.LightPassSettings.Intf` / `.LightPassSettings` | le cvar delle ombre e del ciclo delle luci con i default dell'originale |
| `DelphiDoom.D3Backend.DepthHack` | i tre depth hack, condivisi dalla lista e dalla catena |
| `DelphiDoom.D3Backend.SurfaceChain.Types` / `.SurfaceChainRenderer` | `TD3SurfaceChainLink`; `RB_RenderDrawSurfChainWithFunction` |
| `DelphiDoom.D3Backend.StencilShadowPass` | `RB_StencilShadowPass`, `RB_T_Shadow`, `RB_DrawShadowElementsWithCounters` |
| `DelphiDoom.D3Backend.InteractionDrawer.Intf` | `ID3BackendInteractionDrawer`: `RB_ARB2_CreateDrawInteractions` (fetta 5) |
| `DelphiDoom.D3Backend.LightInteractionPass` | `RB_ARB2_DrawInteractions` |

```pascal
LLightPass := LFactory.CreateLightInteractionPass(LImages, TD3ShadowCache.Create, TD3LightPassSettings.Create,
  Interactions);                                                // ID3BackendInteractionDrawer della fetta 5
LLightPass.Draw(View, LightPasses);                             // dentro ID3BackendViewPasses.DrawInteractions
```

Test: `Tests\DelphiDoom.Tests.D3Backend` 104 (Win32 e Win64). Oracolo: `Tools\Verifica\255\Build-Harness-StencilShadow.ps1`
(con `-External` anche su mars_city1, dati fuori dal repository).
**Adattatore della scena** (2026-12-19, dettagli in `CLAUDE.md`): la vista del backend e i comandi di un fotogramma da
una scena del frontend.

| Unit | Contenuto |
|---|---|
| `DelphiDoom.D3Backend.SceneAdapter` | `TD3BackendSceneAdapter`: `TD3SceneResult` -> `TD3BackendView` (spazi, superfici, luci con interazioni e `Parms`, passate) e comandi (sottoviste prima, `RC_COPY_RENDER` per gli stadi) |
| `DelphiDoom.D3Backend.ViewSpaces` | `TD3BackendViewSpaces` (`ID3BackendSpaceMap`): uno spazio per entita' della vista e lo spazio del mondo |
| `DelphiDoom.D3Backend.DeclMaterial` / `.DeclMaterials` | `ID3BackendMaterial`/`ID3BackendLightMaterial` sopra `IdTech4\Decl`, per nome (`ID3BackendMaterials`) |
| `DelphiDoom.D3Backend.DrawVertConverter` | vertici del frontend nei 60 byte di `TD3DrawVert` |
| `DelphiDoom.D3Backend.LightParms.Types` | `TD3BackendLightParms`: scissor, origine, proiezione, nebbia, `frustumTris` di una luce |
| `.Materials.Intf`, `.ImageResolver.Intf`, `.LightMaterial.Intf`, `.VertexCacheAllocator.Intf`, `.SpaceMap.Intf`, `.ShadowAdapter.Intf` | i contratti dell'adattatore (immagini per nome: fetta 4; ombre: fetta 3) |

```pascal
LCache := TD3VertexCache.Create;
LAdapter := TD3BackendSceneAdapter.Create(TD3BackendDeclMaterials.Create(DeclManager, ImageResolver),
  World as ID3RenderDefs, LCache, ShadowAdapter);   // ShadowAdapter nil: una luce con ombre e' ED3BackendException
LAdapter.BeginFrame;
LCommands := [TD3BackendCommand.MakeSetBuffer(GL_BACK, Frame)] + LAdapter.Commands(Scenes.RenderScene(View)) +
  [TD3BackendCommand.Make(TD3BackendCommandKind.SwapBuffers)];
LBackend.ExecuteCommands(LCommands);
LCache.EndFrame;
```

Test: `Tests\DelphiDoom.Tests.D3BackendScene` (29, Win32 e Win64). Oracoli C++: `Build-Harness-Backend.ps1 -External` sullo scenario di
mars_city1 e `Build-Harness-BackendScene.ps1` (vertici interi del `.proc`, matrici della vista e degli spazi).

**Fetta 4** (2026-12-20, dettagli in `CLAUDE.md`): i programmi ARB e le immagini come texture.

| Unit | Contenuto |
|---|---|
| `DelphiDoom.D3Backend.Programs.Types` | `program_t` (`D3_VPROG_*`, `D3_FPROG_*`, `D3_PROG_USER`), `TD3ProgramEntry` (`progDef_t`), `TD3ProgramConfig` |
| `DelphiDoom.D3Backend.ProgramSource.Intf` | `ID3ProgramSource`: i byte di un file di `glprogs/` |
| `DelphiDoom.D3Backend.ConsolePrinter` | `TD3ConsolePrinter`: `common->Printf` a pezzi, una riga del log a ogni a capo |
| `DelphiDoom.D3Backend.ArbPrograms.Intf` / `.ArbPrograms` | `ID3ArbPrograms` / `TD3ArbPrograms`: `R_LoadARBProgram`, `R_FindARBProgram`, `R_ReloadARBPrograms_f`, `R_ARB2_Init` |
| `DelphiDoom.D3Backend.GlDriverAnswers.Intf` / `.GlDriverAnswers` | le risposte di `glGetError`, `glGetIntegerv`, `glGetString`, `glGenTextures` senza contesto (per `TD3RecordingGlDevice`) |
| `DelphiDoom.D3Backend.Image.Types` | `TD3ImageConfig` (i membri di `glconfig_t` delle immagini), `D3_TEXTURE_NOT_LOADED` |
| `DelphiDoom.D3Backend.ImageSettings.Intf` / `.ImageSettings` | le cvar `image_*`, i filtri, `r_ignoreGLErrors`, `com_developer` |
| `DelphiDoom.D3Backend.ImageFormatSelector` | `SelectInternalFormat` |
| `DelphiDoom.D3Backend.GeneratedImage.Intf` | `ID3GeneratedImage` (`GenerateImage`, `GenerateCubeImage`, `MakeDefault`) e `TD3ImageGenerator` |
| `DelphiDoom.D3Backend.GlImage` | `TD3GlImage`: un'immagine e la sua texture (`ID3BackendImage` e `ID3GeneratedImage`) |
| `DelphiDoom.D3Backend.ImageGenerators` | `TD3ImageGenerators`: le immagini di `idImageManager::Init` per nome |
| `DelphiDoom.D3Backend.GlErrorCheck` | `GL_CheckErrors` |

```pascal
LPrograms := TD3ArbPrograms.Create(Device, ProgramSource, Log, TD3ProgramConfig.Make);
LPrograms.InitArb2Path;                                         // R_ARB2_Init
LPrograms.ReloadPrograms;                                       // all'avvio del renderer
LIdent := LPrograms.FindProgram(GL_FRAGMENT_PROGRAM_ARB, 'heatHaze.vfp');   // quando un materiale lo nomina

LGenerators := TD3ImageGenerators.Create(Device, ImageSettings, TD3ImageConfig.Make);
LWhite := TD3GlImage.Create(Device, GlState, ImageSettings, Log, TD3ImageConfig.Make, '_white',
  LGenerators.ByName('_white'));                                // LWhite: ID3BackendImage, mai un oggetto
LWhite.Bind;                                                    // al primo bind il generatore da' i pixel
```

Test: `Tests\DelphiDoom.Tests.D3Backend` 155 (Win32 e Win64). Oracoli C++: `Tools\Verifica\255\Build-Harness-Programs.ps1`
(con `-External` anche sui `glprogs` di `pak000.pk4`, dati fuori dal repository) e `Build-Harness-Images.ps1`.
**Fetta 6** (2026-12-20): le passate degli shader, i texgen degli stadi, la nebbia, la fusione e la scala della luce
(dettagli in `CLAUDE.md`).

| Unit | Contenuto |
|---|---|
| `DelphiDoom.D3Backend.ShaderPass` | `TD3ShaderPass`: `RB_STD_DrawShaderPasses` (il numero di superfici fatte), `RB_STD_T_RenderShaderPasses`, l'ambiente dei programmi |
| `DelphiDoom.D3Backend.FogLightPass` | `TD3FogLightPass`: `RB_STD_FogAllLights`, `RB_FogPass`, `RB_BlendLight` |
| `DelphiDoom.D3Backend.LightScalePass` | `TD3LightScalePass`: `RB_STD_LightScale` |
| `DelphiDoom.D3Backend.ViewPasses` | `TD3BackendViewPasses`: `ID3BackendViewPasses` sulle passate, con il ciclo delle luci dato |
| `DelphiDoom.D3Backend.SkyTexGen` | `TD3SkyTexGen`: `R_SkyboxTexGen`, `R_WobbleskyTexGen` (usate dall'adattatore) |
| `.ShaderPassSettings.Intf` / `.ShaderPassSettings` | i `r_skip*` delle passate con i default dell'originale |
| `.ShaderMaterial.Intf`, `.ShaderPassImages.Intf`, `.ProgramNumbers.Intf` | i membri del materiale delle passate, le immagini di `globalImages` e la copia di `_currentRender`, i numeri dei programmi (fetta 4) |

```pascal
LPasses := LFactory.CreateViewPasses(LImages, LCache, ShaderImages, Programs, TD3ShaderPassSettings.Create,
  procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
  begin
    LLightPass.Draw(AView, ALightPasses);                       // la fetta 3
  end);
LBackend := LFactory.CreateBackend(LImages, LCache, LPasses, Window);   // stesse immagini e stessa cache
```

Test: `Tests\DelphiDoom.Tests.D3Backend` 133 e `Tests\DelphiDoom.Tests.D3BackendScene` 32 (Win32 e Win64). Oracolo:
`Tools\Verifica\255\Build-Harness-ShaderPasses.ps1` (con `-External` anche su mars_city1, dati fuori dal repository).
**Fetta 8** (2026-12-20): `RC_COPY_RENDER`, le copie del framebuffer, le immagini delle sottoviste e le cinematiche (dettagli in
`CLAUDE.md`).

| Unit | Contenuto |
|---|---|
| `DelphiDoom.D3Backend.CopyImage.Intf` | `ID3BackendCopyImage`: `CopyFramebuffer`, `UploadScratch`, dimensione di upload (`TD3GlImage` lo implementa) |
| `.DynamicImageSettings.Intf` / `.DynamicImageSettings` | `r_skipCopyTexture`, `r_skipDynamicTextures`, `g_lowresFullscreenFX` |
| `.DynamicStageImages.Intf` / `.DynamicStageImages` | `stage->image` degli stadi remoti, specchio e xray dopo la cattura |
| `.Cinematic.Types`, `.Cinematic.Intf`, `.Cinematics.Intf` | `cinData_t`, `idCinematic::ImageForTime`, la cinematica di uno stadio |
| `.VariableStageImages.Intf` / `.VariableStageImages` | cio' che `RB_BindVariableStageImage` lega oltre allo stadio |
| `.ShaderPassImages` | `TD3ShaderPassImages`: `ID3BackendShaderPassImages` con la copia vera di `_currentRender` |

```pascal
LStages := TD3DynamicStageImages.Create(Scratch, Scratch2);
LAdapter := TD3BackendSceneAdapter.Create(Materials, Defs, Cache, Shadows, LStages);
LPasses := LFactory.CreateViewPasses(LImages, Cache, TD3ShaderPassImages.Create(Scratch, Scratch2, Fog, FogEnter,
  CurrentRender, Settings), Programs, ShaderSettings, Interactions, Settings,
  TD3VariableStageImages.Create(LStages, Cinematics, DefaultImage, BlackImage, CinematicImage));
LBackend := LFactory.CreateBackend(LImages, Cache, LPasses, Window, Settings);
```

Test: `Tests\DelphiDoom.Tests.D3Backend` 209 e `Tests\DelphiDoom.Tests.D3BackendScene` 36 (Win32 e Win64). Oracoli:
`Tools\Verifica\255\Build-Harness-Images.ps1` (scenario `copy`) e `Build-Harness-Subviews.ps1` (con `-External` anche su
mars_city1, dati fuori dal repository).
**Fetta 5** (2026-12-20, ondata R1): le interazioni e le ombre dell'adattatore di scena (dettagli in `CLAUDE.md`).

| Unit | Contenuto |
|---|---|
| `DelphiDoom.D3Backend.InteractionPass` | `TD3InteractionPass` (`ID3BackendInteractionDrawer` del ciclo delle luci): `RB_ARB2_CreateDrawInteractions`, `RB_ARB2_DrawInteraction` |
| `DelphiDoom.D3Backend.SingleInteractions` | `TD3SingleInteractions`: `RB_CreateSingleDrawInteractions`, `RB_SubmittInteraction`, `R_SetDrawInteraction`, `RB_BakeTextureMatrixIntoTexgen` |
| `DelphiDoom.D3Backend.Interaction.Types` | `TD3DrawInteraction` (`drawInteraction_t`), `D3_PP_*` dei parametri del vertex program |
| `.InteractionImages.Intf`, `.InteractionSettings.Intf` / `.InteractionSettings` | le immagini di `globalImages` delle interazioni (`_black` confrontata per identita'), `r_skipInteractions`, `r_skipDiffuse`, `r_skipSpecular`, `r_skipBump`, `r_testARBProgram` |
| `DelphiDoom.D3Backend.ShadowAdapter` | `TD3BackendShadowAdapter`: l'`ID3BackendShadowAdapter` di produzione (ombre nelle liste, cache delle ombre del fotogramma) |
| `DelphiDoom.D3Backend.ShadowCacheAllocator.Intf` | `ID3ShadowCacheAllocator`: il lato che scrive la cache delle ombre (lo implementa `TD3ShadowCache`) |

```pascal
LShadowCache := TD3ShadowCache.Create;                          // tenuta da un riferimento a interfaccia
LAdapter := TD3BackendSceneAdapter.Create(Materials, Defs, LCache, TD3BackendShadowAdapter.Create(LShadowCache));
LInteractions := LFactory.CreateInteractionPass(LImages, InteractionImages, LCache, TD3InteractionSettings.Create);
LLightPass := LFactory.CreateLightInteractionPass(LImages, LShadowCache, TD3LightPassSettings.Create, LInteractions);
```

Test: `Tests\DelphiDoom.Tests.D3Backend` 199 e `Tests\DelphiDoom.Tests.D3BackendScene` 41 (Win32 e Win64). Oracolo:
`Tools\Verifica\255\Build-Harness-Interactions.ps1` (ciclo delle luci, ombre e interazioni veri; con `-External` anche su
mars_city1, dati fuori dal repository).
**Fetta 9** (2026-12-23): il collegamento al gioco, la tabella delle immagini e il caricamento dei file (dettagli in
`CLAUDE.md`; il programma: `IdTech4\Doom3\README.md`, `-record` e `-glwindow`).

| Unit | Contenuto |
|---|---|
| `DelphiDoom.D3Backend.Renderer` / `.Renderer.Types` | `TD3BackendRenderer`: il backend intero di un gioco (immagini, programmi, cache, adattatore, ciclo delle luci, passate, copie, cinematiche) e `RenderFrame` (le scene di un fotogramma -> comandi -> `ExecuteCommands`); `TD3BackendRendererConfig`, `TD3BackendFrameStats` |
| `.ImageManager.Intf` / `.ImageManager` / `.ImageManager.Types` | `ID3ImageManager` / `TD3ImageManager`: `idImageManager::Init`, `ImageFromFunction`, `ImageFromFile`, `GetImage` e la parte dei file di `ActuallyLoadImage`; e' anche `ID3BackendImageResolver` e `ID3BackendInteractionImages` |
| `.ImageFileLoader.Intf` / `.ImageFileLoader` | `ID3ImageFileLoader` / `TD3ImageFileLoader`: `R_LoadImageProgram` (su `TImagingImageProgram`) e `R_LoadCubeImages` |
| `.ImageProgramSource` | `TD3ImageProgramSource`: `R_LoadImage(..., makePowerOf2)` per i programmi, su `TIdImageLoader` di `Framework\Formati\Texture` |
| `.GameFiles` | `TD3BackendGameFiles`: `ID3ProgramSource` e `IIdImageSource` sul file system di id Tech 4 |
| `.ArbProgramNumbers` | `TD3ArbProgramNumbers`: `ID3BackendProgramNumbers` su `ID3ArbPrograms.FindProgram` |
| `.StageCinematics` / `.RoqCinematic` | `TD3StageCinematics` (`ID3BackendCinematics`: la cinematica di uno stadio, aperta una volta) e `TD3RoqCinematic` (`ID3BackendCinematic` su `IRoqPlayer`) |
| `.GlDriverConfig` | `TD3GlDriverConfig.Read`: `R_CheckPortableExtensions` sulle risposte del driver |
| `.GlContext.Intf` | `ID3GlContext`: finestra e contesto (scambio, messaggi, misura); l'implementazione Windows e' in `IdTech4\Doom3` |

```pascal
LRenderer := TD3BackendRenderer.Create(Device, TD3BackendRendererConfig.Make(640, 480), Log, ImageFiles, Programs,
  Cinematics, DeclManager, World as ID3RenderDefs, Window);   // R_ARB2_Init e i programmi caricati qui
LStats := LRenderer.RenderFrame([Scenes.RenderScene(View)], Frame);   // LStats.Failures: ED3BackendException contate
```

Test: `Tests\DelphiDoom.Tests.D3Backend` 261 e `Tests\DelphiDoom.Tests.D3BackendScene` (Win32 e Win64; numeri in
`CLAUDE.md`). Oracolo C++: `Tools\Verifica\255\Build-Harness-ImageFiles.ps1` (`ImageFromFile`, `R_LoadImageProgram`,
`R_LoadImage`, `LoadTGA`, `R_LoadCubeImages` veri, con il vero `idLexer`; con `-External` sulle immagini di mars_city1, dati
fuori dal repository).

**Mega texture** (2026-12-24): `renderer\MegaTexture.cpp` a classi (dettagli in `CLAUDE.md`, sezione "Mega texture").

| Unit | Contenuto |
|---|---|
| `.MegaTexture.Intf` / `.MegaTexture` | `ID3MegaTexture` / `TD3MegaTexture` (`idMegaTexture`): livelli, `SetMappingForSurface`, `BindForViewOrigin`, `Unbind`, `R_EmptyLevelImage` |
| `.MegaTextureLevel` | `TD3MegaTextureLevel` (`idTextureLevel`): la finestra di 4 x 4 tile attorno alla vista, lettura e mip map dei tile |
| `.MegaTextureLoader.Intf` / `.MegaTextureLoader` | `ID3MegaTextureLoader` / `TD3MegaTextureLoader`: `InitFromMegaFile` (nome del file, intestazione, messaggi) |
| `.MegaTexture.Types` | costanti, `TD3MegaTextureHeader` (12 byte), parametri e mappatura |
| `.MegaTextureFile.Intf`, `.MegaTextureFiles.Intf`, `.MegaTextureMemoryFile`, `.MegaTextureGameFiles` | il file `.mega` aperto, il file system, un file in memoria, i file del gioco |
| `.MegaTextureGl(.Intf)`, `.MegaTextureImages(.Intf)`, `.MegaTextureSettings(.Intf)` | chiamate GL, immagini della tabella, cvar (`r_showMegaTexture`, `r_showMegaTextureLabels`, `r_skipMegaTexture`, `r_terrainScale`) |
| `.MegaTextureMaterial.Intf` | `ID3BackendMegaTextureMaterial`: la mega texture di uno stadio (`TD3BackendDeclMaterial`), chiesta dalle passate degli shader |

```pascal
LRenderer := TD3BackendRenderer.Create(Device, Config, Log, ImageFiles, Programs, Cinematics, DeclManager, Defs, Window,
  TD3MegaTextureGameFiles.Create(Files));   // le mega texture nascono con i materiali
```

Test: `Tests\DelphiDoom.Tests.D3Backend` 290. Oracolo C++: `Tools\Verifica\255\Build-Harness-MegaTexture.ps1` (il vero
`MegaTexture.cpp` sui `.mega` sintetici degli scenari di `Tests\Data\D3Backend\megatexture`; rifa' i golden).
