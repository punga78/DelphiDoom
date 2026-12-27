{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - free camera                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Camera;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Math, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Doom3.View.Types;

const
  /// <summary>Units per second</summary>
  D3_VIEW_SPEED = 250;
  /// <summary>Times the speed with Shift</summary>
  D3_VIEW_FAST_FACTOR = 4;
  /// <summary>Degrees per pixel of the mouse</summary>
  D3_VIEW_SENSITIVITY = 0.15;
  /// <summary>How far up or down the camera can look, in degrees</summary>
  D3_VIEW_MAX_PITCH = 89;

type
  /// <summary>
  ///   A camera that flies through the walls: forward goes where it looks, right stays level, up is +Z. Yaw grows
  ///   turning left, pitch looking up
  /// </summary>
  TD3ViewCamera = class
  strict private
    FPose: TD3ViewPose;
  public
    /// <summary>A camera in the given pose</summary>
    constructor Create(const APose: TD3ViewPose);
    /// <summary>The direction it looks, of length 1</summary>
    function Forward: TIdVec3;
    /// <summary>The direction to its right, level, of length 1</summary>
    function Right: TIdVec3;
    /// <summary>Turns by the mouse and moves by the keys for the given time</summary>
    procedure Update(const AInput: TD3ViewInput; const ASeconds: Double);
    /// <summary>Where it is and where it looks</summary>
    property Pose: TD3ViewPose read FPose;
  end;

implementation

constructor TD3ViewCamera.Create(const APose: TD3ViewPose);
begin
  inherited Create;
  FPose := APose;
end;

function TD3ViewCamera.Forward: TIdVec3;
var
  LYaw: Single;
  LPitch: Single;
begin
  LYaw := DegToRad(FPose.Yaw);
  LPitch := DegToRad(FPose.Pitch);
  Result := TIdVec3.Create(Cos(LYaw) * Cos(LPitch), Sin(LYaw) * Cos(LPitch), Sin(LPitch));
end;

function TD3ViewCamera.Right: TIdVec3;
var
  LYaw: Single;
begin
  LYaw := DegToRad(FPose.Yaw);
  Result := TIdVec3.Create(Sin(LYaw), -Cos(LYaw), 0);
end;

procedure TD3ViewCamera.Update(const AInput: TD3ViewInput; const ASeconds: Double);
var
  LStep: Single;
begin
  FPose.Yaw := FPose.Yaw - AInput.LookX * D3_VIEW_SENSITIVITY;
  while FPose.Yaw >= 360 do
    FPose.Yaw := FPose.Yaw - 360;
  while FPose.Yaw < 0 do
    FPose.Yaw := FPose.Yaw + 360;
  FPose.Pitch := EnsureRange(FPose.Pitch - AInput.LookY * D3_VIEW_SENSITIVITY, -D3_VIEW_MAX_PITCH,
    D3_VIEW_MAX_PITCH);
  LStep := D3_VIEW_SPEED * ASeconds;
  if AInput.Fast then
    LStep := LStep * D3_VIEW_FAST_FACTOR;
  FPose.Position := FPose.Position + Forward * (LStep * AInput.Forward) + Right * (LStep * AInput.Right) +
    TIdVec3.Create(0, 0, LStep * AInput.Up);
end;

end.
