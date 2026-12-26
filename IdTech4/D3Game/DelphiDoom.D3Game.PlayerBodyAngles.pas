{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the body angles of idPlayer               }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (idPlayer::AdjustBodyAngles:  }
{  idealLegsYaw, legsYaw, legsForward, oldViewYaw, the turn flags and the      }
{  blends of the pitch).                                                       }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerBodyAngles;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.PlayerAnimation.Types, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The numbers of idPlayer::AdjustBodyAngles: where the legs point, the turn of the legs when the view turns more
  ///   than 45 degrees from them, and the weights of the pitch blends of the torso and the legs. No animator: the
  ///   caller writes the pose.
  /// </summary>
  TD3PlayerBodyAngles = class
  strict private
    FIdealLegsYaw: Single;
    FLegsYaw: Single;
    FLegsForward: Boolean;
    FOldViewYaw: Single;
  public
    /// <summary>idPlayer::Init: legs straight and forward, the old yaw 0</summary>
    constructor Create;
    /// <summary>The values of idPlayer::Init again</summary>
    procedure Reset;
    /// <summary>
    ///   idPlayer::Teleport: <c>legsYaw</c> and <c>idealLegsYaw</c> 0, <c>oldViewYaw</c> the yaw of the view;
    ///   <c>legsForward</c> stays
    /// </summary>
    procedure ResetLegsYaw(const AViewYaw: Single);
    /// <summary>idPlayer::AdjustBodyAngles; <c>Adjusted</c> false (nothing changes) with health below 0</summary>
    function Adjust(const AInput: TD3PlayerBodyInput): TD3PlayerBodyPose;
    /// <summary>The part of idPlayer::Save: idealLegsYaw, legsYaw, legsForward, oldViewYaw</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The part of idPlayer::Restore</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>idealLegsYaw</summary>
    property IdealLegsYaw: Single read FIdealLegsYaw;
    /// <summary>legsYaw</summary>
    property LegsYaw: Single read FLegsYaw;
    /// <summary>legsForward</summary>
    property LegsForward: Boolean read FLegsForward;
    /// <summary>oldViewYaw</summary>
    property OldViewYaw: Single read FOldViewYaw;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Math;

const
  // the float literals of the original
  TURN_LIMIT: Single = 45.0;
  SNAP_LIMIT: Single = 0.1;
  KEEP_LEGS: Single = 0.9;
  TAKE_IDEAL: Single = 0.1;
  PITCH_RANGE: Single = 90.0;

constructor TD3PlayerBodyAngles.Create;
begin
  inherited Create;
  Reset;
end;

procedure TD3PlayerBodyAngles.Reset;
begin
  FIdealLegsYaw := 0;
  FLegsYaw := 0;
  FLegsForward := True;
  FOldViewYaw := 0;
end;

procedure TD3PlayerBodyAngles.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteFloat(FIdealLegsYaw);
  ASave.WriteFloat(FLegsYaw);
  ASave.WriteBool(FLegsForward);
  ASave.WriteFloat(FOldViewYaw);
end;

procedure TD3PlayerBodyAngles.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FIdealLegsYaw := ARestore.ReadFloat;
  FLegsYaw := ARestore.ReadFloat;
  FLegsForward := ARestore.ReadBool;
  FOldViewYaw := ARestore.ReadFloat;
end;

procedure TD3PlayerBodyAngles.ResetLegsYaw(const AViewYaw: Single);
begin
  FLegsYaw := 0;
  FIdealLegsYaw := 0;
  FOldViewYaw := AViewYaw;
end;

function TD3PlayerBodyAngles.Adjust(const AInput: TD3PlayerBodyInput): TD3PlayerBodyPose;
var
  LBlend: Boolean;
  LDiff: Single;
  LFraction: Single;
  LKeep, LTake: Double;
begin
  Result := Default(TD3PlayerBodyPose);
  if AInput.Health < 0 then
    Exit;
  Result.Adjusted := True;

  LBlend := True;
  if not AInput.HasGroundContacts then
  begin
    FIdealLegsYaw := 0;
    FLegsForward := True;
  end
  else if AInput.ForwardMove < 0 then
  begin
    FIdealLegsYaw := TIdMath.AngleNormalize180(TIdVec3.Create(-AInput.ForwardMove, AInput.RightMove, 0).ToYaw);
    FLegsForward := False;
  end
  else if AInput.ForwardMove > 0 then
  begin
    FIdealLegsYaw := TIdMath.AngleNormalize180(TIdVec3.Create(AInput.ForwardMove, -AInput.RightMove, 0).ToYaw);
    FLegsForward := True;
  end
  else if (AInput.RightMove <> 0) and AInput.IsCrouching then
  begin
    if not FLegsForward then
      FIdealLegsYaw := TIdMath.AngleNormalize180(TIdVec3.Create(Abs(AInput.RightMove), AInput.RightMove, 0).ToYaw)
    else
      FIdealLegsYaw := TIdMath.AngleNormalize180(TIdVec3.Create(Abs(AInput.RightMove), -AInput.RightMove, 0).ToYaw);
  end
  else if AInput.RightMove <> 0 then
  begin
    FIdealLegsYaw := 0;
    FLegsForward := True;
  end
  else
  begin
    FLegsForward := True;
    LDiff := TIdMath.Fabs(FIdealLegsYaw - FLegsYaw);
    FIdealLegsYaw := FIdealLegsYaw - TIdMath.AngleNormalize180(AInput.ViewAngles.Yaw - FOldViewYaw);
    if LDiff < SNAP_LIMIT then
    begin
      FLegsYaw := FIdealLegsYaw;
      LBlend := False;
    end;
  end;

  if not AInput.IsCrouching then
    FLegsForward := True;

  FOldViewYaw := AInput.ViewAngles.Yaw;

  if FIdealLegsYaw < -TURN_LIMIT then
  begin
    FIdealLegsYaw := 0;
    Result.TurnRight := True;
    LBlend := True;
  end
  else if FIdealLegsYaw > TURN_LIMIT then
  begin
    FIdealLegsYaw := 0;
    Result.TurnLeft := True;
    LBlend := True;
  end;

  if LBlend then
  begin
    // the x87 of the original keeps the products and the sum in its registers: one rounding to float at the end
    // (the products of two floats are exact in a Double, the same at 32 and 64 bit)
    LKeep := FLegsYaw;
    LKeep := LKeep * KEEP_LEGS;
    LTake := FIdealLegsYaw;
    LTake := LTake * TAKE_IDEAL;
    FLegsYaw := LKeep + LTake;
  end;
  Result.LegsYaw := FLegsYaw;

  // calculate the blending between down, straight, and up
  LFraction := AInput.ViewAngles.Pitch / PITCH_RANGE;
  if LFraction > 0 then
  begin
    Result.DownBlend := LFraction;
    Result.ForwardBlend := 1 - LFraction;
    Result.UpBlend := 0;
  end
  else
  begin
    Result.DownBlend := 0;
    Result.ForwardBlend := 1 + LFraction;
    Result.UpBlend := -LFraction;
  end;
end;

end.
