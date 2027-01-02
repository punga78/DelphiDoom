{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - how an AI that flies steers               }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (the fly_ keys of idAI::Spawn, }
{  Seek, FlySeekGoal, AddFlyBob, AdjustFlySpeed, AdjustFlyingAngles).          }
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
unit DelphiDoom.D3Game.AI.Flight;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The numbers of the flight of an <c>idAI</c> (<c>MOVETYPE_FLY</c>): how hard it seeks its goal, how it bobs, how
  ///   it gets to the speed of its move and how it leans into its velocity. Where it goes, and with which speed and
  ///   offset, is of the movement (<c>TD3AIMovement</c>); the physics and the turn are of the AI
  /// </summary>
  TD3AIFlight = class
  strict private
    FBobStrength: Single;
    FBobVertical: Single;
    FBobHorizontal: Single;
    FSeekScale: Single;
    FRollScale: Single;
    FRollMaximum: Single;
    FRoll: Single;
    FPitchScale: Single;
    FPitchMaximum: Single;
    FPitch: Single;
    class function Lean(const AAmount, AMaximum: Single): Single; static;
  public
    /// <summary>The values of the constructor of idAI: it seeks and neither bobs nor leans</summary>
    constructor Create;
    /// <summary>
    ///   The keys <c>fly_bob_*</c>, <c>fly_seek_scale</c>, <c>fly_roll_*</c> and <c>fly_pitch_*</c> of idAI::Spawn. As
    ///   in the original <c>fly_bob_vert</c> is the frequency of the bob to the side and <c>fly_bob_horz</c> that of
    ///   the bob up and down
    /// </summary>
    procedure ReadKeys(const AArgs: TIdDict);
    /// <summary>
    ///   Seek: what a frame adds to the velocity to get to the goal, from where the velocity would bring in the time
    ///   <c>AI_SEEK_PREDICTION</c>
    /// </summary>
    class function Seek(const AVelocity, AOrigin, AGoal: TIdVec3): TIdVec3; static;
    /// <summary>idAI::FlySeekGoal: the velocity that seeks the goal with <c>fly_seek_scale</c></summary>
    function SeekGoal(const AVelocity, AOrigin, AGoal: TIdVec3): TIdVec3;
    /// <summary>idAI::AddFlyBob: the velocity that bobs in the view axis, each AI at its own time</summary>
    function Bob(const AVelocity: TIdVec3; const AViewAxis: TIdMat3; const ATime, AEntityNumber: Integer): TIdVec3;
    /// <summary>
    ///   idAI::AdjustFlySpeed: the velocity damped, whose length goes in a second to the speed of the move and never
    ///   over it (a speed of 0 slows down)
    /// </summary>
    class function AdjustSpeed(const AVelocity: TIdVec3; const AMoveSpeed: Single): TIdVec3; static;
    /// <summary>
    ///   The angles of idAI::AdjustFlyingAngles: <c>Roll</c> and <c>Pitch</c> go a little (one twentieth) toward the
    ///   lean of the velocity; who is slower than 5 units a second is straight
    /// </summary>
    procedure AdjustAngles(const AVelocity: TIdVec3; const AViewAxis: TIdMat3; const AFlySpeed: Single);
    /// <summary>The AI leans: its view axis, without a joint that tilts, is not upright</summary>
    function IsLeaning: Boolean;
    /// <summary>idAI::fly_roll, in degrees</summary>
    property Roll: Single read FRoll;
    /// <summary>idAI::fly_pitch, in degrees</summary>
    property Pitch: Single read FPitch;
    /// <summary>The fly_ fields of idAI::Save without fly_speed and fly_offset, which the movement saves</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The same fields of idAI::Restore</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.D3Game.Types;

const
  AI_SEEK_PREDICTION: Single = 0.3;
  AI_FLY_DAMPENING: Single = 0.15;
  // the shift of the bob between two AIs, in milliseconds
  BOB_SHIFT = 497;
  // who is slower does not lean
  LEAN_SPEED: Single = 5.0;
  LEAN_KEPT: Single = 0.95;
  LEAN_NEW: Single = 0.05;

constructor TD3AIFlight.Create;
begin
  inherited Create;
  FSeekScale := 1.0;
end;

procedure TD3AIFlight.ReadKeys(const AArgs: TIdDict);
begin
  FBobStrength := AArgs.GetFloat('fly_bob_strength', '50');
  // the two keys are swapped in the original
  FBobHorizontal := AArgs.GetFloat('fly_bob_vert', '2');
  FBobVertical := AArgs.GetFloat('fly_bob_horz', '2.7');
  FSeekScale := AArgs.GetFloat('fly_seek_scale', '4');
  FRollScale := AArgs.GetFloat('fly_roll_scale', '90');
  FRollMaximum := AArgs.GetFloat('fly_roll_max', '60');
  FPitchScale := AArgs.GetFloat('fly_pitch_scale', '45');
  FPitchMaximum := AArgs.GetFloat('fly_pitch_max', '30');
end;

class function TD3AIFlight.Seek(const AVelocity, AOrigin, AGoal: TIdVec3): TIdVec3;
var
  LPredicted: TIdVec3;
begin
  // predict our position
  LPredicted := AOrigin + AVelocity * AI_SEEK_PREDICTION;
  Result := (AGoal - LPredicted) * (D3_USERCMD_MSEC * D3_MS2SEC);
end;

function TD3AIFlight.SeekGoal(const AVelocity, AOrigin, AGoal: TIdVec3): TIdVec3;
begin
  Result := AVelocity + Seek(AVelocity, AOrigin, AGoal) * FSeekScale;
end;

function TD3AIFlight.Bob(const AVelocity: TIdVec3; const AViewAxis: TIdMat3;
  const ATime, AEntityNumber: Integer): TIdVec3;
var
  LTime: Single;
  LBob: TIdVec3;
begin
  Result := AVelocity;
  if FBobStrength = 0 then
    Exit;
  LTime := (ATime + AEntityNumber * BOB_SHIFT) * D3_MS2SEC;
  LBob := (AViewAxis.Rows[1] * TIdMath.Sin16(LTime * FBobHorizontal) +
    AViewAxis.Rows[2] * TIdMath.Sin16(LTime * FBobVertical)) * FBobStrength;
  Result := Result + LBob * (D3_USERCMD_MSEC * D3_MS2SEC);
end;

class function TD3AIFlight.AdjustSpeed(const AVelocity: TIdVec3; const AMoveSpeed: Single): TIdVec3;
var
  LSpeed: Single;
begin
  // apply dampening
  Result := AVelocity - AVelocity * (AI_FLY_DAMPENING * (D3_USERCMD_MSEC * D3_MS2SEC));

  // gradually speed up/slow down to desired speed
  LSpeed := Result.Normalize;
  LSpeed := LSpeed + (AMoveSpeed - LSpeed) * (D3_USERCMD_MSEC * D3_MS2SEC);
  if LSpeed < 0 then
    LSpeed := 0
  else if (AMoveSpeed <> 0) and (LSpeed > AMoveSpeed) then
    LSpeed := AMoveSpeed;
  Result := Result * LSpeed;
end;

class function TD3AIFlight.Lean(const AAmount, AMaximum: Single): Single;
begin
  Result := AAmount;
  if Result > AMaximum then
    Result := AMaximum
  else if Result < -AMaximum then
    Result := -AMaximum;
end;

procedure TD3AIFlight.AdjustAngles(const AVelocity: TIdVec3; const AViewAxis: TIdMat3; const AFlySpeed: Single);
var
  LRoll: Single;
  LPitch: Single;
begin
  LRoll := 0;
  LPitch := 0;
  // a fly speed of 0 divides by zero in the original: here it does not lean
  if (AVelocity.Length >= LEAN_SPEED) and (AFlySpeed <> 0) then
  begin
    LRoll := Lean((AVelocity * AViewAxis.Rows[1]) * -FRollScale / AFlySpeed, FRollMaximum);
    LPitch := Lean((AVelocity * AViewAxis.Rows[2]) * -FPitchScale / AFlySpeed, FPitchMaximum);
  end;
  FRoll := FRoll * LEAN_KEPT + LRoll * LEAN_NEW;
  FPitch := FPitch * LEAN_KEPT + LPitch * LEAN_NEW;
end;

function TD3AIFlight.IsLeaning: Boolean;
begin
  Result := (FRoll <> 0) or (FPitch <> 0);
end;

procedure TD3AIFlight.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteFloat(FBobStrength);
  ASave.WriteFloat(FBobVertical);
  ASave.WriteFloat(FBobHorizontal);
  ASave.WriteFloat(FSeekScale);
  ASave.WriteFloat(FRollScale);
  ASave.WriteFloat(FRollMaximum);
  ASave.WriteFloat(FRoll);
  ASave.WriteFloat(FPitchScale);
  ASave.WriteFloat(FPitchMaximum);
  ASave.WriteFloat(FPitch);
end;

procedure TD3AIFlight.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FBobStrength := ARestore.ReadFloat;
  FBobVertical := ARestore.ReadFloat;
  FBobHorizontal := ARestore.ReadFloat;
  FSeekScale := ARestore.ReadFloat;
  FRollScale := ARestore.ReadFloat;
  FRollMaximum := ARestore.ReadFloat;
  FRoll := ARestore.ReadFloat;
  FPitchScale := ARestore.ReadFloat;
  FPitchMaximum := ARestore.ReadFloat;
  FPitch := ARestore.ReadFloat;
end;

end.
