{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the composition of the backend                 }
{                                                                              }
{  The only unit that knows the concrete classes of the backend: it makes the  }
{  GL state, the images of a texture, the depth pass and the backend, and owns }
{  the objects without a reference count. Written for the repository.          }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later, as the   }
{  units derived from the Doom 3 GPL source code that it puts together         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Factory;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.ViewPasses.Intf,
  DelphiDoom.D3Backend.Window.Intf,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.SurfaceListRenderer,
  DelphiDoom.D3Backend.ElementsDrawer,
  DelphiDoom.D3Backend.StageTexturing,
  DelphiDoom.D3Backend.DepthPass,
  DelphiDoom.D3Backend.Backend,
  DelphiDoom.D3Backend.LightPassSettings.Intf,
  DelphiDoom.D3Backend.ShadowCache.Intf,
  DelphiDoom.D3Backend.InteractionDrawer.Intf,
  DelphiDoom.D3Backend.SurfaceChainRenderer,
  DelphiDoom.D3Backend.StencilShadowPass,
  DelphiDoom.D3Backend.LightInteractionPass,
  DelphiDoom.D3Backend.ShaderPassSettings.Intf,
  DelphiDoom.D3Backend.ShaderPassImages.Intf,
  DelphiDoom.D3Backend.ProgramNumbers.Intf,
  DelphiDoom.D3Backend.DynamicImageSettings.Intf,
  DelphiDoom.D3Backend.VariableStageImages.Intf,
  DelphiDoom.D3Backend.ShaderPass,
  DelphiDoom.D3Backend.FogLightPass,
  DelphiDoom.D3Backend.LightScalePass,
  DelphiDoom.D3Backend.ViewPasses,
  DelphiDoom.D3Backend.InteractionSettings.Intf,
  DelphiDoom.D3Backend.InteractionImages.Intf,
  DelphiDoom.D3Backend.SingleInteractions;

type
  /// <summary>
  ///   The composition root of the backend on a device: the GL state at once, the backend when its collaborators
  ///   are known (the images and the vertex cache of the frame, the passes after the depth, the window). The factory
  ///   owns the backend and its parts; the interfaces are counted
  /// </summary>
  TD3BackendFactory = class sealed
  strict private
    FDevice: ID3GlDevice;
    FSettings: ID3BackendSettings;
    FDrawSettings: ID3BackendDrawSettings;
    FLog: ILog;
    FConfig: TD3GlConfig;
    FState: ID3GlState;
    FViewState: TD3BackendViewState;
    FSurfaceList: TD3SurfaceListRenderer;
    FElements: TD3ElementsDrawer;
    FStageTexturing: TD3StageTexturing;
    FDepthPass: TD3DepthPass;
    FBackend: TD3Backend;
    FSurfaceChain: TD3SurfaceChainRenderer;
    FShadowPass: TD3StencilShadowPass;
    FLightPass: TD3LightInteractionPass;
    FShaderPass: TD3ShaderPass;
    FFogPass: TD3FogLightPass;
    FLightScalePass: TD3LightScalePass;
    FStageImages: ID3BackendImages;
    FStageCache: ID3VertexCache;
    FStageShaderImages: ID3BackendShaderPassImages;
    FSingleInteractions: TD3SingleInteractions;
    FInteractionPass: ID3BackendInteractionDrawer;
    function StageTexturing(const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache;
      const AShaderImages: ID3BackendShaderPassImages): TD3StageTexturing;
    function SurfaceChain: TD3SurfaceChainRenderer;
  public
    /// <summary>
    ///   The GL state on the device; EArgumentNilException if a dependency is nil, EArgumentOutOfRangeException for
    ///   the texture units of AConfig (TD3GlState)
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendSettings;
      const ADrawSettings: ID3BackendDrawSettings; const ALog: ILog; const AConfig: TD3GlConfig);
    destructor Destroy; override;
    /// <summary>An image already uploaded, that binds through the GL state of the factory</summary>
    function CreateImage(const AName: AnsiString; const ATextureType: TD3TextureType;
      const ATexture: Cardinal): ID3BackendImage;
    /// <summary>The images of every view</summary>
    function CreateImages(const AWhiteImage, AAlphaNotchImage: ID3BackendImage): ID3BackendImages;
    /// <summary>
    ///   The backend, made once (ED3BackendException the second time); EArgumentNilException if a collaborator is nil
    /// </summary>
    function CreateBackend(const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache;
      const AViewPasses: ID3BackendViewPasses; const AWindow: ID3BackendWindow): TD3Backend; overload;
    /// <summary>
    ///   The backend with the cvars of the copies of RC_COPY_RENDER (slice 8); the overload without them takes their
    ///   defaults
    /// </summary>
    function CreateBackend(const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache;
      const AViewPasses: ID3BackendViewPasses; const AWindow: ID3BackendWindow;
      const ADynamicSettings: ID3DynamicImageSettings): TD3Backend; overload;
    /// <summary>
    ///   The light loop with the stencil shadows (slice 3), made once (ED3BackendException the second time):
    ///   the passes of ID3BackendViewPasses.DrawInteractions; EArgumentNilException if a collaborator is nil
    /// </summary>
    function CreateLightInteractionPass(const AImages: ID3BackendImages; const AShadowCache: ID3ShadowCache;
      const ASettings: ID3LightPassSettings; const AInteractions: ID3BackendInteractionDrawer): TD3LightInteractionPass;
    /// <summary>
    ///   The passes after the light loop (slice 6, 2026-12-20): the light scale, the shader passes, the fog and blend
    ///   lights, with AInteractions as the light loop (TD3LightInteractionPass.Draw); made once (ED3BackendException
    ///   the second time). The texturing of the stages is made here with AShaderImages, so call it before
    ///   CreateBackend, with the same images and vertex cache (ED3BackendException otherwise). AShaderImages and
    ///   APrograms may be nil (a pass that needs them is then an ED3BackendException)
    /// </summary>
    function CreateViewPasses(const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache;
      const AShaderImages: ID3BackendShaderPassImages; const APrograms: ID3BackendProgramNumbers;
      const ASettings: ID3ShaderPassSettings;
      const AInteractions: TD3BackendInteractionsProcedure): ID3BackendViewPasses; overload;
    /// <summary>
    ///   The passes after the light loop with the variable images of the stages (slice 8, 2026-12-20): the images
    ///   the subviews left in their stages and the cinematics (AVariableImages may be nil: such a stage is then an
    ///   ED3BackendException), with the cvars of the dynamic images; the overload without them takes the defaults
    ///   and nil
    /// </summary>
    function CreateViewPasses(const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache;
      const AShaderImages: ID3BackendShaderPassImages; const APrograms: ID3BackendProgramNumbers;
      const ASettings: ID3ShaderPassSettings; const AInteractions: TD3BackendInteractionsProcedure;
      const ADynamicSettings: ID3DynamicImageSettings;
      const AVariableImages: ID3BackendVariableStageImages): ID3BackendViewPasses; overload;
    /// <summary>
    ///   The interactions of the lights (slice 5, 2026-12-20): the ID3BackendInteractionDrawer to give to
    ///   CreateLightInteractionPass, on the vertex cache of the frame; made once (ED3BackendException the second time),
    ///   EArgumentNilException if a collaborator is nil
    /// </summary>
    function CreateInteractionPass(const AImages: ID3BackendImages;
      const AInteractionImages: ID3BackendInteractionImages; const AVertexCache: ID3VertexCache;
      const ASettings: ID3InteractionSettings): ID3BackendInteractionDrawer;
    /// <summary>The GL state</summary>
    property State: ID3GlState read FState;
    /// <summary>The state of the view shared by the passes (tr.viewportOffset is set here)</summary>
    property ViewState: TD3BackendViewState read FViewState;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.DynamicImageSettings,
  DelphiDoom.D3Backend.Image,
  DelphiDoom.D3Backend.Images,
  DelphiDoom.D3Backend.InteractionPass;

resourcestring
  SFactoryDrawSettingsNil = 'The backend needs the settings of the drawing';
  SFactoryBackendMade = 'The backend of this factory is already made';
  SFactoryLightPassMade = 'The light loop of this factory is already made';
  SFactoryViewPassesMade = 'The passes after the light loop of this factory are already made';
  SFactoryStageImages = 'The texturing of the stages of this factory has other images or another vertex cache';
  SFactoryInteractionsMade = 'The interactions of this factory are already made';

{ TD3BackendFactory }

constructor TD3BackendFactory.Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendSettings;
  const ADrawSettings: ID3BackendDrawSettings; const ALog: ILog; const AConfig: TD3GlConfig);
begin
  inherited Create;
  if not Assigned(ADrawSettings) then
    raise EArgumentNilException.Create(SFactoryDrawSettingsNil);
  // TD3GlState checks the device, the settings and the log
  FState := TD3GlState.Create(ADevice, ASettings, ALog, AConfig);
  FDevice := ADevice;
  FSettings := ASettings;
  FDrawSettings := ADrawSettings;
  FLog := ALog;
  FConfig := AConfig;
  FViewState := TD3BackendViewState.Create;
  FSurfaceList := TD3SurfaceListRenderer.Create(FDevice, FSettings, FViewState);
  FElements := TD3ElementsDrawer.Create(FDevice, FDrawSettings);
end;

destructor TD3BackendFactory.Destroy;
begin
  FLightScalePass.Free;
  FFogPass.Free;
  FShaderPass.Free;
  FLightPass.Free;
  // the drawer of the interactions uses the decomposition and the elements of the factory
  FInteractionPass := nil;
  FSingleInteractions.Free;
  FShadowPass.Free;
  FSurfaceChain.Free;
  FBackend.Free;
  FDepthPass.Free;
  FStageTexturing.Free;
  FElements.Free;
  FSurfaceList.Free;
  FViewState.Free;
  inherited Destroy;
end;

function TD3BackendFactory.CreateImage(const AName: AnsiString; const ATextureType: TD3TextureType;
  const ATexture: Cardinal): ID3BackendImage;
begin
  Result := TD3BackendImage.Create(FState, AName, ATextureType, ATexture);
end;

function TD3BackendFactory.CreateImages(const AWhiteImage, AAlphaNotchImage: ID3BackendImage): ID3BackendImages;
begin
  Result := TD3BackendImages.Create(FState, AWhiteImage, AAlphaNotchImage);
end;

function TD3BackendFactory.CreateBackend(const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache;
  const AViewPasses: ID3BackendViewPasses; const AWindow: ID3BackendWindow): TD3Backend;
begin
  Result := CreateBackend(AImages, AVertexCache, AViewPasses, AWindow, TD3DynamicImageSettings.Create);
end;

function TD3BackendFactory.CreateBackend(const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache;
  const AViewPasses: ID3BackendViewPasses; const AWindow: ID3BackendWindow;
  const ADynamicSettings: ID3DynamicImageSettings): TD3Backend;
begin
  if Assigned(FBackend) then
    raise ED3BackendException.Create(SFactoryBackendMade);
  FDepthPass := TD3DepthPass.Create(FDevice, FState, FDrawSettings, AImages, AVertexCache, FViewState, FSurfaceList,
    FElements, StageTexturing(AImages, AVertexCache, nil), FLog);
  try
    FBackend := TD3Backend.Create(FDevice, FState, FDrawSettings, FConfig, FViewState, FDepthPass, AViewPasses,
      AWindow, ADynamicSettings);
  except
    FreeAndNil(FDepthPass);
    raise;
  end;
  Result := FBackend;
end;

function TD3BackendFactory.CreateLightInteractionPass(const AImages: ID3BackendImages;
  const AShadowCache: ID3ShadowCache; const ASettings: ID3LightPassSettings;
  const AInteractions: ID3BackendInteractionDrawer): TD3LightInteractionPass;
begin
  if Assigned(FLightPass) then
    raise ED3BackendException.Create(SFactoryLightPassMade);
  try
    FShadowPass := TD3StencilShadowPass.Create(FDevice, FState, FDrawSettings, ASettings, AImages, AShadowCache,
      FConfig, FViewState, SurfaceChain);
    FLightPass := TD3LightInteractionPass.Create(FDevice, FState, FSettings, ASettings, FViewState, FShadowPass,
      AInteractions);
  except
    FreeAndNil(FShadowPass);
    raise;
  end;
  Result := FLightPass;
end;

function TD3BackendFactory.CreateInteractionPass(const AImages: ID3BackendImages;
  const AInteractionImages: ID3BackendInteractionImages; const AVertexCache: ID3VertexCache;
  const ASettings: ID3InteractionSettings): ID3BackendInteractionDrawer;
begin
  if Assigned(FInteractionPass) then
    raise ED3BackendException.Create(SFactoryInteractionsMade);
  FSingleInteractions := TD3SingleInteractions.Create(FDevice, FSettings, ASettings, AInteractionImages, FViewState);
  try
    FInteractionPass := TD3InteractionPass.Create(FDevice, FState, ASettings, AImages, AInteractionImages,
      AVertexCache, FViewState, FElements, FSingleInteractions);
  except
    FreeAndNil(FSingleInteractions);
    raise;
  end;
  Result := FInteractionPass;
end;

function TD3BackendFactory.SurfaceChain: TD3SurfaceChainRenderer;
begin
  if not Assigned(FSurfaceChain) then
    FSurfaceChain := TD3SurfaceChainRenderer.Create(FDevice, FSettings, FViewState);
  Result := FSurfaceChain;
end;

function TD3BackendFactory.StageTexturing(const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache;
  const AShaderImages: ID3BackendShaderPassImages): TD3StageTexturing;
begin
  if Assigned(FStageTexturing) then
  begin
    if (FStageImages <> AImages) or (FStageCache <> AVertexCache) or
      (Assigned(AShaderImages) and (FStageShaderImages <> AShaderImages)) then
      raise ED3BackendException.Create(SFactoryStageImages);
    Exit(FStageTexturing);
  end;
  FStageTexturing := TD3StageTexturing.Create(FDevice, FState, FDrawSettings, FViewState, AVertexCache, AImages,
    AShaderImages);
  FStageImages := AImages;
  FStageShaderImages := AShaderImages;
  FStageCache := AVertexCache;
  Result := FStageTexturing;
end;

function TD3BackendFactory.CreateViewPasses(const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache;
  const AShaderImages: ID3BackendShaderPassImages; const APrograms: ID3BackendProgramNumbers;
  const ASettings: ID3ShaderPassSettings;
  const AInteractions: TD3BackendInteractionsProcedure): ID3BackendViewPasses;
begin
  Result := CreateViewPasses(AImages, AVertexCache, AShaderImages, APrograms, ASettings, AInteractions,
    TD3DynamicImageSettings.Create, nil);
end;

function TD3BackendFactory.CreateViewPasses(const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache;
  const AShaderImages: ID3BackendShaderPassImages; const APrograms: ID3BackendProgramNumbers;
  const ASettings: ID3ShaderPassSettings; const AInteractions: TD3BackendInteractionsProcedure;
  const ADynamicSettings: ID3DynamicImageSettings;
  const AVariableImages: ID3BackendVariableStageImages): ID3BackendViewPasses;
var
  LTexturing: TD3StageTexturing;
begin
  if Assigned(FShaderPass) then
    raise ED3BackendException.Create(SFactoryViewPassesMade);
  LTexturing := StageTexturing(AImages, AVertexCache, AShaderImages);
  try
    FShaderPass := TD3ShaderPass.Create(FDevice, FState, FSettings, FDrawSettings, ASettings, AImages, AShaderImages,
      APrograms, AVertexCache, FViewState, FElements, LTexturing, FLog, ADynamicSettings, AVariableImages);
    FFogPass := TD3FogLightPass.Create(FDevice, FState, ASettings, AImages, AShaderImages, AVertexCache, FViewState,
      FElements, SurfaceChain, LTexturing);
    FLightScalePass := TD3LightScalePass.Create(FDevice, FState, FSettings, ASettings, AImages, FViewState);
    Result := TD3BackendViewPasses.Create(AInteractions, FLightScalePass, FShaderPass, FFogPass);
  except
    FreeAndNil(FLightScalePass);
    FreeAndNil(FFogPass);
    FreeAndNil(FShaderPass);
    raise;
  end;
end;

end.
