{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the backend of the map that is in game         }
{                                                                              }
{  The backend of -record and -glwindow made again when the session loads a    }
{  map (a new map, the next level, the restart of the restart menu): the old   }
{  renderer gives its textures back to the device (PurgeAllImages, as          }
{  vid_restart does), then a new one is made on the same device and window,    }
{  on the declarations and on the render world of the new map. Written for     }
{  this repository.                                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later, as the   }
{  units derived from the Doom 3 GPL source code that it puts together         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.MapBackend;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Window.Intf,
  DelphiDoom.D3Backend.Renderer.Types,
  DelphiDoom.Doom3.Engine,
  DelphiDoom.Doom3.RenderBackend;

type
  /// <summary>
  ///   The backend of the map the session has in game. <c>NeedsPreparation</c> says when the map changed since the
  ///   backend was made (or there is none yet); <c>Prepare</c> makes it again. Owns the backend: free it before the
  ///   engine and, in a window, while the context is there. The device and the window are not owned
  /// </summary>
  TD3MapBackend = class
  strict private
    FEngine: TD3Engine;
    FDevice: ID3GlDevice;
    FConfig: TD3BackendRendererConfig;
    FLog: ILog;
    FWindow: ID3BackendWindow;
    FBackend: TD3RenderBackend;
    // the map load of the session (TD3Session.MapLoads) the backend was made on
    FMapLoad: Integer;
    FPreparations: Integer;
  public
    /// <summary>The backend of the maps of AEngine on ADevice and AWindow; EArgumentNilException for a nil</summary>
    constructor Create(const AEngine: TD3Engine; const ADevice: ID3GlDevice; const AConfig: TD3BackendRendererConfig;
      const ALog: ILog; const AWindow: ID3BackendWindow);
    destructor Destroy; override;
    /// <summary>True when the session is in game on a map the backend was not made on</summary>
    function NeedsPreparation: Boolean;
    /// <summary>
    ///   The backend made on the map in game: the one before gives its textures back and goes; ED3BackendException
    ///   when the session is not in game
    /// </summary>
    procedure Prepare;
    /// <summary>The backend (nil before the first Prepare)</summary>
    property Backend: TD3RenderBackend read FBackend;
    /// <summary>The backends made so far</summary>
    property Preparations: Integer read FPreparations;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Host.Session,
  DelphiDoom.D3Backend.Types;

resourcestring
  SMapBackendEngineNil = 'The backend of the maps needs the engine';
  SMapBackendDeviceNil = 'The backend of the maps needs a device';
  SMapBackendLogNil = 'The backend of the maps needs a log';
  SMapBackendWindowNil = 'The backend of the maps needs a window';
  SMapBackendNotInGame = 'The backend of the maps needs a map in game';

{ TD3MapBackend }

constructor TD3MapBackend.Create(const AEngine: TD3Engine; const ADevice: ID3GlDevice;
  const AConfig: TD3BackendRendererConfig; const ALog: ILog; const AWindow: ID3BackendWindow);
begin
  inherited Create;
  if not Assigned(AEngine) then
    raise EArgumentNilException.Create(SMapBackendEngineNil);
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SMapBackendDeviceNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SMapBackendLogNil);
  if not Assigned(AWindow) then
    raise EArgumentNilException.Create(SMapBackendWindowNil);
  FEngine := AEngine;
  FDevice := ADevice;
  FConfig := AConfig;
  FLog := ALog;
  FWindow := AWindow;
end;

destructor TD3MapBackend.Destroy;
begin
  // the textures and the programs of the last backend are deleted by the driver with the context
  FBackend.Free;
  inherited Destroy;
end;

function TD3MapBackend.NeedsPreparation: Boolean;
begin
  Result := (FEngine.Session.Status = TD3SessionState.ssInGame) and
    (not Assigned(FBackend) or (FMapLoad <> FEngine.Session.MapLoads));
end;

procedure TD3MapBackend.Prepare;
begin
  if FEngine.Session.Status <> TD3SessionState.ssInGame then
    raise ED3BackendException.Create(SMapBackendNotInGame);
  if Assigned(FBackend) then
  begin
    // the device stays: what the old renderer gave it goes back before a new one starts on it
    FBackend.Renderer.PurgeImages;
    FreeAndNil(FBackend);
  end;
  FBackend := TD3RenderBackend.Create(FEngine, FDevice, FConfig, FLog, FWindow);
  FMapLoad := FEngine.Session.MapLoads;
  Inc(FPreparations);
end;

end.
