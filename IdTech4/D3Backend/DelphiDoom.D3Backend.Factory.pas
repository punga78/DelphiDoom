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
  DelphiDoom.D3Backend.Backend;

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
      const AViewPasses: ID3BackendViewPasses; const AWindow: ID3BackendWindow): TD3Backend;
    /// <summary>The GL state</summary>
    property State: ID3GlState read FState;
    /// <summary>The state of the view shared by the passes (tr.viewportOffset is set here)</summary>
    property ViewState: TD3BackendViewState read FViewState;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.Image,
  DelphiDoom.D3Backend.Images;

resourcestring
  SFactoryDrawSettingsNil = 'The backend needs the settings of the drawing';
  SFactoryBackendMade = 'The backend of this factory is already made';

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
  FStageTexturing := TD3StageTexturing.Create(FDevice, FDrawSettings, FViewState);
end;

destructor TD3BackendFactory.Destroy;
begin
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
  if Assigned(FBackend) then
    raise ED3BackendException.Create(SFactoryBackendMade);
  FDepthPass := TD3DepthPass.Create(FDevice, FState, FDrawSettings, AImages, AVertexCache, FViewState, FSurfaceList,
    FElements, FStageTexturing, FLog);
  try
    FBackend := TD3Backend.Create(FDevice, FState, FDrawSettings, FConfig, FViewState, FDepthPass, AViewPasses,
      AWindow);
  except
    FreeAndNil(FDepthPass);
    raise;
  end;
  Result := FBackend;
end;

end.
