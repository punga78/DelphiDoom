{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the renderer of the frames                     }
{                                                                              }
{  The composition of the whole backend for a game (slice 9 of                 }
{  docs\DOOM3_BACKEND_ARB2.md): the table of the images on the files, the ARB  }
{  programs, the vertex and shadow caches of the frame, the scene adapter, the }
{  light loop with the stencil shadows and the interactions, the passes of the }
{  shaders, the copies of the subviews, the cinematics of the stages and the   }
{  backend; and the frame: the scenes of the frontend through the adapter,     }
{  executed by the backend on the device it is given. Written for the          }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later, as the   }
{  units derived from the Doom 3 GPL source code that it puts together         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Renderer;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Intf,
  DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Window.Intf,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.ViewPasses.Intf,
  DelphiDoom.D3Backend.ProgramSource.Intf,
  DelphiDoom.D3Backend.ArbPrograms.Intf,
  DelphiDoom.D3Backend.ImageFileLoader.Intf,
  DelphiDoom.D3Backend.ImageManager.Intf,
  DelphiDoom.D3Backend.DynamicStageImages.Intf,
  DelphiDoom.D3Backend.DynamicImageSettings.Intf,
  DelphiDoom.D3Backend.MegaTextureFiles.Intf,
  DelphiDoom.D3Backend.MegaTextureSettings.Intf,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.ShadowCache,
  DelphiDoom.D3Backend.ShadowAdapter,
  DelphiDoom.D3Backend.SceneAdapter,
  DelphiDoom.D3Backend.StageCinematics,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.Backend,
  DelphiDoom.D3Backend.Renderer.Types;

type
  /// <summary>
  ///   The backend of a game on a device: made once with the files, the declarations and the render world of the
  ///   game, then one RenderFrame for every frame (RB_ExecuteBackEndCommands of the commands that R_AddDrawViewCmd
  ///   and R_RenderView would give for the scenes). It owns every part; free it before the engine whose
  ///   declarations and render world it holds
  /// </summary>
  TD3BackendRenderer = class
  strict private
    FFactory: TD3BackendFactory;
    FImages: ID3ImageManager;
    FPrograms: ID3ArbPrograms;
    FCache: TD3VertexCache;
    FCacheReference: IInterface;
    FShadowCache: TD3ShadowCache;
    FShadowCacheReference: IInterface;
    FShadows: TD3BackendShadowAdapter;
    FShadowsReference: IInterface;
    FCinematics: TD3StageCinematics;
    FCinematicsReference: IInterface;
    FDynamicStages: ID3BackendDynamicStageImages;
    FDynamicSettings: ID3DynamicImageSettings;
    FViewImages: ID3BackendImages;
    FPasses: ID3BackendViewPasses;
    FAdapter: TD3BackendSceneAdapter;
    FBackend: TD3Backend;
    FMegaTextureSettings: ID3MegaTextureSettings;
    FDevice: ID3GlDevice;
    function ExecuteFrame(const AScenes: TArray<TD3SceneResult>; const AFrame: Integer;
      const ASwap: Boolean): TD3BackendFrameStats;
    procedure Assemble(const ADevice: ID3GlDevice; const AConfig: TD3BackendRendererConfig; const ALog: ILog;
      const AImageFiles: ID3ImageFileLoader; const APrograms: ID3ProgramSource;
      const ACinematics: TD3CinematicOpener; const AMaterials: IDeclFinder; const ADefs: ID3RenderDefs;
      const AWindow: ID3BackendWindow; const AMegaTextureFiles: ID3MegaTextureFiles);
    function RequireImage(const AName: AnsiString): ID3BackendImage;
  public
    /// <summary>
    ///   The backend of the game on ADevice, with the cvars of the original by default: the images of the materials
    ///   from AImageFiles, the ARB programs from APrograms (R_ARB2_Init and the programs of the table loaded now),
    ///   the cinematics of the stages from ACinematics, the materials of AMaterials, the spaces of ADefs, the swap
    ///   of AWindow. EArgumentNilException if a dependency is nil. No material has a mega texture
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AConfig: TD3BackendRendererConfig; const ALog: ILog;
      const AImageFiles: ID3ImageFileLoader; const APrograms: ID3ProgramSource;
      const ACinematics: TD3CinematicOpener; const AMaterials: IDeclFinder; const ADefs: ID3RenderDefs;
      const AWindow: ID3BackendWindow); overload;
    /// <summary>
    ///   The same with the mega textures of the megaTexture stages read from AMegaTextureFiles (2026-12-24); nil
    ///   gives none (a megaTexture stage is then an ED3BackendException of the shader passes)
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AConfig: TD3BackendRendererConfig; const ALog: ILog;
      const AImageFiles: ID3ImageFileLoader; const APrograms: ID3ProgramSource;
      const ACinematics: TD3CinematicOpener; const AMaterials: IDeclFinder; const ADefs: ID3RenderDefs;
      const AWindow: ID3BackendWindow; const AMegaTextureFiles: ID3MegaTextureFiles); overload;
    destructor Destroy; override;
    /// <summary>
    ///   One frame: RC_SET_BUFFER (the back buffer, AFrame), the commands of every scene (its subviews first, then
    ///   the view), RC_SWAP_BUFFERS, executed; the vertex and shadow caches of the frame are released after. An
    ///   ED3BackendException is counted, not raised (a scene whose commands cannot be made is left out; an execution
    ///   that fails leaves the rest of the frame); any other exception goes up
    /// </summary>
    function RenderFrame(const AScenes: TArray<TD3SceneResult>; const AFrame: Integer): TD3BackendFrameStats;
    /// <summary>
    ///   The frame of a capture (CaptureRenderToFile after the draw of the game in a crop): RC_SET_BUFFER and the
    ///   commands of the scenes, executed without RC_SWAP_BUFFERS, then glReadBuffer(GL_BACK) and glReadPixels of
    ///   AWidth x AHeight from the corner (0, 0) as RGB; the pixels as RGBA with the alpha at 255, as
    ///   TD3TgaFile.RgbaFromRead makes them. AStats gets what RenderFrame gives. A device that gives no pixels (the
    ///   recorder) leaves them at 0
    /// </summary>
    function CaptureFrame(const AScenes: TArray<TD3SceneResult>; const AFrame, AWidth, AHeight: Integer;
      out AStats: TD3BackendFrameStats): TBytes;
    /// <summary>
    ///   globalImages->PurgeAllImages of vid_restart: every texture of the table given back to the device, with the
    ///   floating point exceptions masked; for a renderer freed while its device stays (a new one on the same context)
    /// </summary>
    procedure PurgeImages;
    /// <summary>The table of the images (idImageManager)</summary>
    property Images: ID3ImageManager read FImages;
    /// <summary>The ARB programs (progs[])</summary>
    property Programs: ID3ArbPrograms read FPrograms;
    /// <summary>The scene adapter (its counters: the surfaces with partial vertexes, the gui surfaces)</summary>
    property Adapter: TD3BackendSceneAdapter read FAdapter;
    /// <summary>The shadows of the views (its counter of the shadows left out)</summary>
    property Shadows: TD3BackendShadowAdapter read FShadows;
    /// <summary>The cinematics of the stages (the ones opened)</summary>
    property Cinematics: TD3StageCinematics read FCinematics;
    /// <summary>The cvars of the mega textures (nil without the mega texture files)</summary>
    property MegaTextureSettings: ID3MegaTextureSettings read FMegaTextureSettings;
  end;

implementation

uses
  System.Generics.Collections,
  dglOpenGL,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.FloatMask,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.CopyImage.Intf,
  DelphiDoom.D3Backend.ImageResolver.Intf,
  DelphiDoom.D3Backend.InteractionImages.Intf,
  DelphiDoom.D3Backend.InteractionDrawer.Intf,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.ImageSettings,
  DelphiDoom.D3Backend.LightPassSettings,
  DelphiDoom.D3Backend.InteractionSettings,
  DelphiDoom.D3Backend.ShaderPassSettings,
  DelphiDoom.D3Backend.DynamicImageSettings,
  DelphiDoom.D3Backend.DynamicStageImages,
  DelphiDoom.D3Backend.ShaderPassImages,
  DelphiDoom.D3Backend.VariableStageImages,
  DelphiDoom.D3Backend.ArbPrograms,
  DelphiDoom.D3Backend.ArbProgramNumbers,
  DelphiDoom.D3Backend.ImageManager,
  DelphiDoom.D3Backend.DeclMaterials,
  DelphiDoom.D3Backend.MegaTextureLoader.Intf,
  DelphiDoom.D3Backend.MegaTextureSettings,
  DelphiDoom.D3Backend.MegaTextureGl,
  DelphiDoom.D3Backend.MegaTextureImages,
  DelphiDoom.D3Backend.MegaTextureLoader,
  DelphiDoom.D3Backend.LightInteractionPass,
  DelphiDoom.D3Backend.TgaFile;

resourcestring
  SRendererDeviceNil = 'The renderer needs a device';
  SRendererLogNil = 'The renderer needs a log';
  SRendererImageFilesNil = 'The renderer needs the loading of the image files';
  SRendererProgramsNil = 'The renderer needs the files of the programs';
  SRendererCinematicsNil = 'The renderer needs an opener of the cinematics';
  SRendererMaterialsNil = 'The renderer needs the declarations of the materials';
  SRendererDefsNil = 'The renderer needs the definitions of the render world';
  SRendererWindowNil = 'The renderer needs a window';
  SRendererNoImage = 'The table of the images has no %s';
  SRendererNoCopyImage = 'The image %s of the table cannot be copied into';

{ TD3BackendRenderer }

constructor TD3BackendRenderer.Create(const ADevice: ID3GlDevice; const AConfig: TD3BackendRendererConfig;
  const ALog: ILog; const AImageFiles: ID3ImageFileLoader; const APrograms: ID3ProgramSource;
  const ACinematics: TD3CinematicOpener; const AMaterials: IDeclFinder; const ADefs: ID3RenderDefs;
  const AWindow: ID3BackendWindow);
begin
  Create(ADevice, AConfig, ALog, AImageFiles, APrograms, ACinematics, AMaterials, ADefs, AWindow, nil);
end;

constructor TD3BackendRenderer.Create(const ADevice: ID3GlDevice; const AConfig: TD3BackendRendererConfig;
  const ALog: ILog; const AImageFiles: ID3ImageFileLoader; const APrograms: ID3ProgramSource;
  const ACinematics: TD3CinematicOpener; const AMaterials: IDeclFinder; const ADefs: ID3RenderDefs;
  const AWindow: ID3BackendWindow; const AMegaTextureFiles: ID3MegaTextureFiles);
var
  LMask: TD3FloatMask;
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SRendererDeviceNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SRendererLogNil);
  if not Assigned(AImageFiles) then
    raise EArgumentNilException.Create(SRendererImageFilesNil);
  if not Assigned(APrograms) then
    raise EArgumentNilException.Create(SRendererProgramsNil);
  if not Assigned(ACinematics) then
    raise EArgumentNilException.Create(SRendererCinematicsNil);
  if not Assigned(AMaterials) then
    raise EArgumentNilException.Create(SRendererMaterialsNil);
  if not Assigned(ADefs) then
    raise EArgumentNilException.Create(SRendererDefsNil);
  if not Assigned(AWindow) then
    raise EArgumentNilException.Create(SRendererWindowNil);
  FDevice := ADevice;
  LMask := TD3FloatMask.Create;
  try
    Assemble(ADevice, AConfig, ALog, AImageFiles, APrograms, ACinematics, AMaterials, ADefs, AWindow,
      AMegaTextureFiles);
  finally
    LMask.Free;
  end;
end;

destructor TD3BackendRenderer.Destroy;
var
  LMask: TD3FloatMask;
begin
  // the textures and the programs are deleted by the driver
  LMask := TD3FloatMask.Create;
  try
    // the passes and the adapter hold images, materials and declarations; the factory owns the passes and the backend
    FPasses := nil;
    FViewImages := nil;
    FDynamicStages := nil;
    FAdapter.Free;
    FFactory.Free;
    FDynamicSettings := nil;
    FMegaTextureSettings := nil;
    FCinematicsReference := nil;
    FShadowsReference := nil;
    FShadowCacheReference := nil;
    FCacheReference := nil;
    FPrograms := nil;
    FImages := nil;
  finally
    LMask.Free;
  end;
  inherited Destroy;
end;

function TD3BackendRenderer.RequireImage(const AName: AnsiString): ID3BackendImage;
begin
  Result := FImages.GetImage(AName);
  if not Assigned(Result) then
    raise ED3BackendException.CreateFmt(SRendererNoImage, [string(AName)]);
end;

procedure TD3BackendRenderer.Assemble(const ADevice: ID3GlDevice; const AConfig: TD3BackendRendererConfig;
  const ALog: ILog; const AImageFiles: ID3ImageFileLoader; const APrograms: ID3ProgramSource;
  const ACinematics: TD3CinematicOpener; const AMaterials: IDeclFinder; const ADefs: ID3RenderDefs;
  const AWindow: ID3BackendWindow; const AMegaTextureFiles: ID3MegaTextureFiles);
var
  LMegaTextures: ID3MegaTextureLoader;
  LManager: TD3ImageManager;
  LResolver: ID3BackendImageResolver;
  LInteractionImages: ID3BackendInteractionImages;
  LCurrentRender: ID3BackendCopyImage;
  LCinematic: ID3BackendCopyImage;
  LScratch: ID3BackendImage;
  LScratch2: ID3BackendImage;
  LInteractions: ID3BackendInteractionDrawer;
  LLightPass: TD3LightInteractionPass;
begin
  FFactory := TD3BackendFactory.Create(ADevice, TD3BackendSettings.Create, TD3BackendDrawSettings.Create, ALog,
    AConfig.Gl);
  LManager := TD3ImageManager.Create(ADevice, FFactory.State, TD3ImageSettings.Create, ALog, AConfig.Images,
    AImageFiles);
  FImages := LManager;
  LResolver := LManager;
  LInteractionImages := LManager;
  if not Supports(RequireImage('_currentRender'), ID3BackendCopyImage, LCurrentRender) then
    raise ED3BackendException.CreateFmt(SRendererNoCopyImage, ['_currentRender']);
  if not Supports(RequireImage('_cinematic'), ID3BackendCopyImage, LCinematic) then
    raise ED3BackendException.CreateFmt(SRendererNoCopyImage, ['_cinematic']);
  LScratch := RequireImage('_scratch');
  LScratch2 := RequireImage('_scratch2');

  // R_ARB2_Init and the programs of the table, when the renderer starts
  FPrograms := TD3ArbPrograms.Create(ADevice, APrograms, ALog, AConfig.Programs);
  FPrograms.InitArb2Path;
  FPrograms.ReloadPrograms;

  FCache := TD3VertexCache.Create;
  FCacheReference := FCache;
  FShadowCache := TD3ShadowCache.Create;
  FShadowCacheReference := FShadowCache;
  FShadows := TD3BackendShadowAdapter.Create(FShadowCache);
  FShadowsReference := FShadows;
  FCinematics := TD3StageCinematics.Create(ACinematics);
  FCinematicsReference := FCinematics;
  FDynamicSettings := TD3DynamicImageSettings.Create;
  FDynamicStages := TD3DynamicStageImages.Create(LScratch, LScratch2);
  // the mega textures of the materials (made with the materials, as ParseStage does)
  LMegaTextures := nil;
  if Assigned(AMegaTextureFiles) then
  begin
    FMegaTextureSettings := TD3MegaTextureSettings.Create;
    LMegaTextures := TD3MegaTextureLoader.Create(AMegaTextureFiles, TD3MegaTextureImages.Create(FImages),
      TD3MegaTextureGl.Create(ADevice, FFactory.State), FMegaTextureSettings, ALog);
  end;
  FAdapter := TD3BackendSceneAdapter.Create(TD3BackendDeclMaterials.Create(AMaterials, LResolver, LMegaTextures),
    ADefs, FCache, FShadows, FDynamicStages);

  // the order the factory asks: the interactions, the light loop, the passes after it, the backend
  FViewImages := FFactory.CreateImages(RequireImage('_white'), RequireImage('_alphaNotch'));
  LInteractions := FFactory.CreateInteractionPass(FViewImages, LInteractionImages, FCache,
    TD3InteractionSettings.Create);
  LLightPass := FFactory.CreateLightInteractionPass(FViewImages, FShadowCache, TD3LightPassSettings.Create,
    LInteractions);
  FPasses := FFactory.CreateViewPasses(FViewImages, FCache, TD3ShaderPassImages.Create(LScratch, LScratch2,
    RequireImage('_fog'), RequireImage('_fogEnter'), LCurrentRender, FDynamicSettings),
    TD3ArbProgramNumbers.Create(FPrograms), TD3ShaderPassSettings.Create,
    procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
    begin
      LLightPass.Draw(AView, ALightPasses);
    end,
    FDynamicSettings, TD3VariableStageImages.Create(FDynamicStages, FCinematics, RequireImage('_default'),
    RequireImage('_black'), LCinematic));
  FBackend := FFactory.CreateBackend(FViewImages, FCache, FPasses, AWindow, FDynamicSettings);
end;

procedure TD3BackendRenderer.PurgeImages;
var
  LMask: TD3FloatMask;
begin
  LMask := TD3FloatMask.Create;
  try
    FImages.PurgeAllImages;
  finally
    LMask.Free;
  end;
end;

function TD3BackendRenderer.RenderFrame(const AScenes: TArray<TD3SceneResult>;
  const AFrame: Integer): TD3BackendFrameStats;
begin
  Result := ExecuteFrame(AScenes, AFrame, True);
end;

function TD3BackendRenderer.CaptureFrame(const AScenes: TArray<TD3SceneResult>; const AFrame, AWidth,
  AHeight: Integer; out AStats: TD3BackendFrameStats): TBytes;
var
  LRead: TBytes;
  LMask: TD3FloatMask;
begin
  AStats := ExecuteFrame(AScenes, AFrame, False);
  // include extra space for OpenGL padding to word boundaries
  SetLength(LRead, TD3TgaFile.ReadBufferSize(AWidth, AHeight));
  if Length(LRead) > 0 then
    FillChar(LRead[0], Length(LRead), 0);
  LMask := TD3FloatMask.Create;
  try
    FDevice.ReadBuffer(GL_BACK);
    if Length(LRead) > 0 then
      FDevice.ReadPixels(0, 0, AWidth, AHeight, GL_RGB, GL_UNSIGNED_BYTE, @LRead[0]);
  finally
    LMask.Free;
  end;
  Result := TD3TgaFile.RgbaFromRead(LRead, AWidth, AHeight);
end;

function TD3BackendRenderer.ExecuteFrame(const AScenes: TArray<TD3SceneResult>; const AFrame: Integer;
  const ASwap: Boolean): TD3BackendFrameStats;
var
  LCommands: TList<TD3BackendCommand>;
  LCommand: TD3BackendCommand;
  LScene: TD3SceneResult;
  LMask: TD3FloatMask;

  procedure Fail(const AException: Exception);
  begin
    if Result.Failures = 0 then
      Result.FirstFailure := AException.Message;
    Inc(Result.Failures);
  end;

begin
  Result := Default(TD3BackendFrameStats);
  Result.Scenes := Length(AScenes);
  // the original runs with every floating point exception masked (the default of its compiler): a division by zero
  // of the data gives an infinity, as in the parity harnesses
  LMask := TD3FloatMask.Create;
  LCommands := TList<TD3BackendCommand>.Create;
  try
    FAdapter.BeginFrame;
    try
      LCommands.Add(TD3BackendCommand.MakeSetBuffer(GL_BACK, AFrame));
      for LScene in AScenes do
        try
          LCommands.AddRange(FAdapter.Commands(LScene));
        except
          on E: ED3BackendException do
            Fail(E);
        end;
      if ASwap then
        LCommands.Add(TD3BackendCommand.Make(TD3BackendCommandKind.SwapBuffers));
      for LCommand in LCommands do
        if LCommand.Kind = TD3BackendCommandKind.DrawView then
          Inc(Result.Views);
      Result.Commands := LCommands.Count;
      try
        FBackend.ExecuteCommands(LCommands.ToArray);
      except
        on E: ED3BackendException do
          Fail(E);
      end;
    finally
      LCommands.Clear;
      // idVertexCache::EndFrame: the vertexes of the frame are released
      FCache.EndFrame;
      FShadowCache.EndFrame;
    end;
  finally
    LCommands.Free;
    LMask.Free;
  end;
end;

end.
