{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the backend of the engine                      }
{                                                                              }
{  The composition of the ARB2 backend over the engine of Doom3 (slice 9 of    }
{  docs\DOOM3_BACKEND_ARB2.md): the files of the game for the images, the      }
{  programs and the cinematics, the declarations of the materials and the      }
{  render world of the game, on the device and the window it is given; and     }
{  the frames of the program: the view of the player, and the eight views of   }
{  the render summary. Written for this repository.                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later, as the   }
{  units derived from the Doom 3 GPL source code that it puts together         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.RenderBackend;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Window.Intf,
  DelphiDoom.D3Backend.Cinematic.Intf,
  DelphiDoom.D3Backend.ImageFileLoader.Intf,
  DelphiDoom.Texture.IdImage.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.D3Backend.Renderer.Types,
  DelphiDoom.D3Backend.Renderer,
  DelphiDoom.Doom3.Engine;

type
  /// <summary>
  ///   The backend of a running engine: made after the map is loaded (it holds the declarations and the render world
  ///   of the game, and must be freed before the game goes), then a frame at a time. Owns the renderer
  /// </summary>
  TD3RenderBackend = class
  strict private
    FEngine: TD3Engine;
    FLog: ILog;
    FRenderer: TD3BackendRenderer;
    function OpenCinematic(const AFileName: AnsiString; const ALoop, AIsSoundMap: Boolean): ID3BackendCinematic;
  public
    /// <summary>
    ///   The loading of the image files of the renderer of the program over the files: R_LoadImage with
    ///   image_roundDown 1, the image programs, the cube maps (the tests of the images give it a source that keeps
    ///   what it reads)
    /// </summary>
    class function ImageFileLoader(const AImages: IIdImageSource; const ALog: ILog): ID3ImageFileLoader; static;
    /// <summary>
    ///   The cinematic of a videoMap of the renderer of the program: the RoQ file of the game on the player of
    ///   Framework\Formati\Cinematic (with the JPEG frames of Doom 3); a file that is not there or not a RoQ is a
    ///   warning and a cinematic without an image, a soundMap is always one
    /// </summary>
    class function OpenRoq(const AFiles: IIdLibFileSystem; const ALog: ILog; const AFileName: AnsiString;
      const ALoop, AIsSoundMap: Boolean): ID3BackendCinematic; static;
    /// <summary>
    ///   The renderer of the game of AEngine (which must have a map) on ADevice and AWindow; EArgumentNilException if
    ///   a dependency is nil, ED3BackendException without a game or a render world
    /// </summary>
    constructor Create(const AEngine: TD3Engine; const ADevice: ID3GlDevice; const AConfig: TD3BackendRendererConfig;
      const ALog: ILog; const AWindow: ID3BackendWindow);
    destructor Destroy; override;
    /// <summary>
    ///   The view of the local player at the time of the game (idPlayer::CalculateRenderView of this frame: the
    ///   camera of a cinematic, else the first person eye) on a viewport of AWidth x AHeight; False without a player
    /// </summary>
    function PlayerView(const AWidth, AHeight: Integer; out AView: TD3RenderView): Boolean;
    /// <summary>One frame of the view of the player; a frame without a player has no scene</summary>
    function RenderPlayerFrame(const AWidth, AHeight, AFrame: Integer): TD3BackendFrameStats;
    /// <summary>
    ///   The view of the player drawn in the corner of AWidth x AHeight and read back without a swap (game->Draw in
    ///   the crop, then CaptureRenderToFile): RGBA pixels from the bottom row, TD3BackendRenderer.CaptureFrame
    /// </summary>
    function CapturePlayerFrame(const AWidth, AHeight, AFrame: Integer; out AStats: TD3BackendFrameStats): TBytes;
    /// <summary>One frame of the eight views of the render summary of Doom3 -headless (TD3RenderSummary)</summary>
    function RenderSummaryFrame(const AFrame: Integer): TD3BackendFrameStats;
    /// <summary>The renderer</summary>
    property Renderer: TD3BackendRenderer read FRenderer;
  end;

implementation

uses
  System.Generics.Collections,
  DelphiDoom.IdLib.IdLibFileData,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Cinematic.Types,
  DelphiDoom.Cinematic.RoqDecoder.Intf,
  DelphiDoom.Cinematic.RoqPlayer.Intf,
  DelphiDoom.Cinematic.Factory,
  DelphiDoom.Cinematic.Jpeg.Factory,
  DelphiDoom.Texture.IdImage.Loader,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.D3Render.Scenes.Intf,
  DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Player,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.GameFiles,
  DelphiDoom.D3Backend.MegaTextureGameFiles,
  DelphiDoom.D3Backend.ImageProgramSource,
  DelphiDoom.D3Backend.ImageFileLoader,
  DelphiDoom.D3Backend.RoqCinematic,
  DelphiDoom.Doom3.RenderSummary;

resourcestring
  SRenderBackendEngineNil = 'The backend needs the engine';
  SRenderBackendNoGame = 'The backend needs a game with a render world';
  SRenderBackendNoCinematic = 'cinematic %s: %s';
  SRenderBackendCinematicMissing = 'file not found';

const
  // pm_normalviewheight of the player, as the render summary
  EYE_HEIGHT = 68;
  // the default of the cvar image_roundDown
  IMAGE_ROUND_DOWN = True;

{ TD3RenderBackend }

constructor TD3RenderBackend.Create(const AEngine: TD3Engine; const ADevice: ID3GlDevice;
  const AConfig: TD3BackendRendererConfig; const ALog: ILog; const AWindow: ID3BackendWindow);
var
  LFiles: TD3BackendGameFiles;
  LImageSource: IIdImageSource;
  LDefs: ID3RenderDefs;
begin
  inherited Create;
  if not Assigned(AEngine) then
    raise EArgumentNilException.Create(SRenderBackendEngineNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create('ALog');
  if not Assigned(AEngine.Game) or not Assigned(AEngine.Game.Game.RenderWorld) or
    not Supports(AEngine.Game.Game.RenderWorld, ID3RenderDefs, LDefs) then
    raise ED3BackendException.Create(SRenderBackendNoGame);
  FEngine := AEngine;
  FLog := ALog;
  LFiles := TD3BackendGameFiles.Create(AEngine.Files);
  LImageSource := LFiles;
  FRenderer := TD3BackendRenderer.Create(ADevice, AConfig, ALog, ImageFileLoader(LImageSource, ALog), LFiles,
    OpenCinematic, AEngine.DeclManager, LDefs, AWindow, TD3MegaTextureGameFiles.Create(AEngine.Files));
end;

class function TD3RenderBackend.ImageFileLoader(const AImages: IIdImageSource; const ALog: ILog): ID3ImageFileLoader;
begin
  // image_roundDown 1 (the default): a side that is not a power of two goes down; no .jpg in the packs of Doom 3
  Result := TD3ImageFileLoader.Create(TD3ImageProgramSource.Create(TIdImageLoader.Create(AImages, nil,
    IMAGE_ROUND_DOWN)), ALog);
end;

destructor TD3RenderBackend.Destroy;
begin
  FRenderer.Free;
  inherited Destroy;
end;

function TD3RenderBackend.OpenCinematic(const AFileName: AnsiString; const ALoop,
  AIsSoundMap: Boolean): ID3BackendCinematic;
begin
  Result := OpenRoq(FEngine.Files, FLog, AFileName, ALoop, AIsSoundMap);
end;

class function TD3RenderBackend.OpenRoq(const AFiles: IIdLibFileSystem; const ALog: ILog;
  const AFileName: AnsiString; const ALoop, AIsSoundMap: Boolean): ID3BackendCinematic;
var
  LFile: TIdLibFileData;
  LDecoder: IRoqDecoder;
  LPlayer: IRoqPlayer;
begin
  // idSndWindow (the waveform of a soundMap) is not ported: a cinematic without an image
  LPlayer := nil;
  if not AIsSoundMap then
  begin
    if not AFiles.TryReadFile(AFileName, False, LFile) then
      ALog.Warning(Format(SRenderBackendNoCinematic, [string(AFileName), SRenderBackendCinematicMissing]))
    else
      try
        LDecoder := TCinematicFactory.CreateDecoder(TCinematicFactory.CreateMemorySource(LFile.Data), nil,
          ROQ_ALPHA_OPAQUE, TRoqJpegFactory.CreateDecoder);
        LPlayer := TCinematicFactory.CreatePlayer(LDecoder, ALoop);
      except
        on E: ECinematicException do
          ALog.Warning(Format(SRenderBackendNoCinematic, [string(AFileName), E.Message]));
      end;
  end;
  Result := TD3RoqCinematic.Create(LPlayer);
end;

function TD3RenderBackend.PlayerView(const AWidth, AHeight: Integer; out AView: TD3RenderView): Boolean;
var
  LEntity: TD3Entity;
  LPlayer: TD3Player;
begin
  AView := Default(TD3RenderView);
  LEntity := FEngine.Game.Game.GetLocalPlayer;
  if not (LEntity is TD3Player) then
    Exit(False);
  LPlayer := TD3Player(LEntity);
  if LPlayer.HasRenderViewAt(FEngine.Game.Game.GetTime) then
  begin
    AView.ViewOrigin := TIdVec3.Create(LPlayer.RenderView.Origin.X, LPlayer.RenderView.Origin.Y,
      LPlayer.RenderView.Origin.Z);
    AView.ViewAxis := TIdMat3.Create(LPlayer.RenderView.Axis.Rows[0].X, LPlayer.RenderView.Axis.Rows[0].Y,
      LPlayer.RenderView.Axis.Rows[0].Z, LPlayer.RenderView.Axis.Rows[1].X, LPlayer.RenderView.Axis.Rows[1].Y,
      LPlayer.RenderView.Axis.Rows[1].Z, LPlayer.RenderView.Axis.Rows[2].X, LPlayer.RenderView.Axis.Rows[2].Y,
      LPlayer.RenderView.Axis.Rows[2].Z);
    AView.FovX := LPlayer.RenderView.FovX;
    AView.FovY := LPlayer.RenderView.FovY;
  end
  else
  begin
    // before the first CalculateRenderView: the eye of the render summary, yaw 0
    AView.ViewOrigin := TIdVec3.Create(LPlayer.GetPhysics.GetOrigin.X, LPlayer.GetPhysics.GetOrigin.Y,
      LPlayer.GetPhysics.GetOrigin.Z + EYE_HEIGHT);
    AView.ViewAxis := TIdMat3.Create(1, 0, 0, 0, 1, 0, 0, 0, 1);
    AView.FovX := 90;
    AView.FovY := 90;
  end;
  AView.InitialViewAreaOrigin := AView.ViewOrigin;
  AView.Viewport := TD3ScreenRect.Make(0, 0, AWidth - 1, AHeight - 1);
  AView.ZNear := D3_DEFAULT_ZNEAR;
  AView.Time := FEngine.Game.Game.GetTime;
  // idPlayer::CalculateRenderView: the view of the player suppresses its own body (viewID = clientNum + 1)
  AView.ViewId := LPlayer.EntityNumber + 1;
  Result := True;
end;

function TD3RenderBackend.RenderPlayerFrame(const AWidth, AHeight, AFrame: Integer): TD3BackendFrameStats;
var
  LScenes: ID3RenderScenes;
  LView: TD3RenderView;
  LFrameScenes: TArray<TD3SceneResult>;
begin
  LFrameScenes := nil;
  if PlayerView(AWidth, AHeight, LView) and Supports(FEngine.Game.Game.RenderWorld, ID3RenderScenes, LScenes) then
    LFrameScenes := [LScenes.RenderScene(LView)];
  Result := FRenderer.RenderFrame(LFrameScenes, AFrame);
end;

function TD3RenderBackend.CapturePlayerFrame(const AWidth, AHeight, AFrame: Integer;
  out AStats: TD3BackendFrameStats): TBytes;
var
  LScenes: ID3RenderScenes;
  LView: TD3RenderView;
  LFrameScenes: TArray<TD3SceneResult>;
begin
  LFrameScenes := nil;
  if PlayerView(AWidth, AHeight, LView) and Supports(FEngine.Game.Game.RenderWorld, ID3RenderScenes, LScenes) then
    LFrameScenes := [LScenes.RenderScene(LView)];
  Result := FRenderer.CaptureFrame(LFrameScenes, AFrame, AWidth, AHeight, AStats);
end;

function TD3RenderBackend.RenderSummaryFrame(const AFrame: Integer): TD3BackendFrameStats;
var
  LSummary: TD3RenderSummary;
  LScenes: TList<TD3SceneResult>;
begin
  LScenes := TList<TD3SceneResult>.Create;
  try
    LSummary := TD3RenderSummary.Create(FEngine.Game.Game, FEngine.Game.Presenter, FEngine.Game.RenderMaterials);
    try
      LSummary.OnScene :=
        procedure(const AView: TD3RenderView; const AScene: TD3SceneResult)
        begin
          LScenes.Add(AScene);
        end;
      LSummary.Run;
    finally
      LSummary.Free;
    end;
    Result := FRenderer.RenderFrame(LScenes.ToArray, AFrame);
  finally
    LScenes.Free;
  end;
end;

end.
