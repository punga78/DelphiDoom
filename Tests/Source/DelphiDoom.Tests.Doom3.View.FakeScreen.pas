{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - a screen without a window                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.FakeScreen;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Imaging.Rgba.Image, DelphiDoom.Doom3.View.Types, DelphiDoom.Doom3.View.Scene,
  DelphiDoom.Doom3.View.Screen.Intf;

type
  /// <summary>Counts what it is asked; the player leaves after the given number of frames</summary>
  TD3ViewFakeScreen = class(TInterfacedObject, ID3ViewScreen)
  strict private
    FFrames: Integer;
    FUploads: Integer;
    FDraws: Integer;
    FSceneTriangles: Integer;
    FClosed: Boolean;
    FLastPose: TD3ViewPose;
  public
    /// <summary>Leaves after <c>AFrames</c> frames</summary>
    constructor Create(const AFrames: Integer);
    /// <inheritdoc/>
    function UploadTexture(const AImage: TImagingRgbaImage; const AClamp: Boolean): Integer;
    /// <inheritdoc/>
    procedure SetScene(const AScene: TD3ViewScene);
    /// <inheritdoc/>
    function Pump: Boolean;
    /// <inheritdoc/>
    function ReadInput: TD3ViewInput;
    /// <inheritdoc/>
    procedure Draw(const APose: TD3ViewPose);
    /// <summary>The window has been closed: the next Pump says so</summary>
    property Closed: Boolean read FClosed write FClosed;
    /// <summary>Textures received</summary>
    property Uploads: Integer read FUploads;
    /// <summary>Frames drawn</summary>
    property Draws: Integer read FDraws;
    /// <summary>Triangles of the scene received</summary>
    property SceneTriangles: Integer read FSceneTriangles;
    /// <summary>The pose of the last frame</summary>
    property LastPose: TD3ViewPose read FLastPose;
  end;

implementation

constructor TD3ViewFakeScreen.Create(const AFrames: Integer);
begin
  inherited Create;
  FFrames := AFrames;
end;

function TD3ViewFakeScreen.UploadTexture(const AImage: TImagingRgbaImage; const AClamp: Boolean): Integer;
begin
  Inc(FUploads);
  Result := FUploads;
end;

procedure TD3ViewFakeScreen.SetScene(const AScene: TD3ViewScene);
begin
  FSceneTriangles := AScene.TriangleCount;
end;

function TD3ViewFakeScreen.Pump: Boolean;
begin
  Result := not FClosed;
end;

function TD3ViewFakeScreen.ReadInput: TD3ViewInput;
begin
  Result := Default(TD3ViewInput);
  Result.Quit := FDraws >= FFrames;
end;

procedure TD3ViewFakeScreen.Draw(const APose: TD3ViewPose);
begin
  Inc(FDraws);
  FLastPose := APose;
end;

end.
