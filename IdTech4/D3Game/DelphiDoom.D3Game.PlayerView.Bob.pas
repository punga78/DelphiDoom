{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the bob and the eye of idPlayer           }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (BobCycle, the height of the  }
{  eye of Move, the landing of CrashLand as state) and                         }
{  idActor::GetEyePosition of game\Actor.cpp. Multiplayer, the spectator      }
{  follow and the influences are not ported: they are never on.                }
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
unit DelphiDoom.D3Game.PlayerView.Bob;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.PlayerView.Types;

type
  /// <summary>
  ///   The walking effects of idPlayer: bobCycle, bobFoot, bobfracsin, xyspeed, viewBobAngles, viewBob, the step up
  ///   and the landing, and the height of the eye (eyeOffset.z) that goes down smoothly when the player crouches
  /// </summary>
  TD3PlayerViewBob = class
  strict private
    FSettings: TD3PlayerViewSettings;
    FBobCycle: Integer;
    FBobFoot: Integer;
    FBobFracSin: Single;
    FBobFrac: Single;
    FXySpeed: Single;
    FViewBobAngles: TIdAngles;
    FViewBob: TIdVec3;
    FStepUpTime: Integer;
    FStepUpDelta: Single;
    FLandChange: Integer;
    FLandTime: Integer;
    FEyeHeight: Single;
  public
    /// <summary>No bob, the eye at <c>pm_normalviewheight</c> (idPlayer::Init)</summary>
    constructor Create(const ASettings: TD3PlayerViewSettings);
    /// <summary>The <c>bobfracsin</c> of a bob cycle: <c>fabs( sin( ( cycle &amp; 127 ) / 127.0 * PI ) )</c></summary>
    class function BobFracSinOf(const ACycle: Integer): Single; static;
    /// <summary>
    ///   idPlayer::BobCycle: the speed in the plane of the gravity and the cycle of the walk (from the moves of the
    ///   usercmd), the angles and the offset of the view from the speed, the bob, the step up and the landing
    /// </summary>
    procedure Cycle(const AMotion: TD3PlayerMotion; const AUsercmd: TD3ViewUsercmd; const AViewAngles: TIdAngles;
      const ATime, AMsec: Integer);
    /// <summary>
    ///   The height of the eye of idPlayer::Move: 0 for a spectator, <c>pm_deadviewheight</c> for a dead player,
    ///   <c>pm_crouchviewheight</c> crouched, else <c>pm_normalviewheight</c>; it moves there at
    ///   <c>pm_crouchrate</c> (at once for a spectator)
    /// </summary>
    procedure UpdateEyeHeight(const ASpectating: Boolean; const AHealth: Integer; const ACrouching: Boolean);
    /// <summary>idActor::GetEyePosition: the origin moved against the gravity by the height of the eye</summary>
    function EyePosition(const AMotion: TD3PlayerMotion): TIdVec3;
    /// <summary>landChange and landTime (written by idPlayer::CrashLand, which is not ported)</summary>
    procedure Land(const AChange, ATime: Integer);
    /// <summary>bobFrac: 0 walking, 1 running (written by idPlayer::AdjustSpeed, which is not ported)</summary>
    property BobFrac: Single read FBobFrac write FBobFrac;
    /// <summary>bobCycle</summary>
    property BobCycle: Integer read FBobCycle;
    /// <summary>bobFoot</summary>
    property BobFoot: Integer read FBobFoot;
    /// <summary>bobfracsin</summary>
    property BobFracSin: Single read FBobFracSin;
    /// <summary>xyspeed</summary>
    property XySpeed: Single read FXySpeed;
    /// <summary>viewBobAngles</summary>
    property ViewBobAngles: TIdAngles read FViewBobAngles;
    /// <summary>viewBob</summary>
    property ViewBob: TIdVec3 read FViewBob;
    /// <summary>stepUpTime</summary>
    property StepUpTime: Integer read FStepUpTime;
    /// <summary>stepUpDelta</summary>
    property StepUpDelta: Single read FStepUpDelta;
    /// <summary>landChange</summary>
    property LandChange: Integer read FLandChange;
    /// <summary>landTime</summary>
    property LandTime: Integer read FLandTime;
    /// <summary>EyeHeight (eyeOffset.z)</summary>
    property EyeHeight: Single read FEyeHeight write FEyeHeight;
    /// <summary>
    ///   The part of idPlayer::Save: bobCycle, bobFoot, bobfracsin, bobFrac, xyspeed, viewBobAngles, viewBob,
    ///   stepUpTime, stepUpDelta, landChange, landTime and the height of the eye
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Conversions;

const
  // idMath::PI is a float
  D3_PI: Single = 3.14159265358979323846;
  MIN_SPEED_FOR_BOB: Single = 200;
  MAX_BOB: Single = 6;

constructor TD3PlayerViewBob.Create(const ASettings: TD3PlayerViewSettings);
begin
  inherited Create;
  FSettings := ASettings;
  FEyeHeight := ASettings.NormalViewHeight;
end;

procedure TD3PlayerViewBob.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteInt(FBobCycle);
  ASave.WriteInt(FBobFoot);
  ASave.WriteFloat(FBobFracSin);
  ASave.WriteFloat(FBobFrac);
  ASave.WriteFloat(FXySpeed);
  ASave.WriteAngles(FViewBobAngles);
  ASave.WriteVec3(FViewBob);
  ASave.WriteInt(FStepUpTime);
  ASave.WriteFloat(FStepUpDelta);
  ASave.WriteInt(FLandChange);
  ASave.WriteInt(FLandTime);
  ASave.WriteFloat(FEyeHeight);
end;

procedure TD3PlayerViewBob.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FBobCycle := ARestore.ReadInt;
  FBobFoot := ARestore.ReadInt;
  FBobFracSin := ARestore.ReadFloat;
  FBobFrac := ARestore.ReadFloat;
  FXySpeed := ARestore.ReadFloat;
  FViewBobAngles := ARestore.ReadAngles;
  FViewBob := ARestore.ReadVec3;
  FStepUpTime := ARestore.ReadInt;
  FStepUpDelta := ARestore.ReadFloat;
  FLandChange := ARestore.ReadInt;
  FLandTime := ARestore.ReadInt;
  FEyeHeight := ARestore.ReadFloat;
end;

class function TD3PlayerViewBob.BobFracSinOf(const ACycle: Integer): Single;
var
  LQuotient: Double;
  LAngle: Double;
  LSine: Double;
begin
  // doubles: the int divided by 127.0, times the float PI; sin( double ), then the float of idMath::Fabs
  LQuotient := (ACycle and 127) / 127.0;
  LAngle := LQuotient * D3_PI;
  LSine := System.Sin(LAngle);
  Result := Abs(LSine);
end;

procedure TD3PlayerViewBob.Cycle(const AMotion: TD3PlayerMotion; const AUsercmd: TD3ViewUsercmd;
  const AViewAngles: TIdAngles; const ATime, AMsec: Integer);
var
  LBobMove: Single;
  LOld: Integer;
  LDeltaTime: Integer;
  LVelocity: TIdVec3;
  LPlaneVelocity: TIdVec3;
  LGravity: TIdVec3;
  LViewAxis: TIdMat3;
  LBob: Single;
  LDelta: Single;
  LSpeed: Single;
  LFraction: Single;
  LCycle: Single;
  LPartial: Single;
begin
  // calculate speed and cycle to be used for
  // all cyclic walking effects
  LVelocity := AMotion.LinearVelocity - AMotion.PushedLinearVelocity;

  LGravity := AMotion.GravityNormal;
  LPlaneVelocity := LVelocity - (LVelocity * LGravity) * LGravity;
  FXySpeed := LPlaneVelocity.LengthFast;

  if not AMotion.HasGroundContacts then
  begin
    // airborne
    FBobCycle := 0;
    FBobFoot := 0;
    FBobFracSin := 0;
  end
  else if ((AUsercmd.ForwardMove = 0) and (AUsercmd.RightMove = 0)) or (FXySpeed <= D3_MIN_BOB_SPEED) then
  begin
    // start at beginning of cycle again
    FBobCycle := 0;
    FBobFoot := 0;
    FBobFracSin := 0;
  end
  else
  begin
    if AMotion.IsCrouching then
      LBobMove := FSettings.CrouchBob
      // ducked characters never play footsteps
    else
      // vary the bobbing based on the speed of the player
    begin
      // the first product is kept in a float while the second cvar is read (a call)
      LPartial := FSettings.WalkBob * (1.0 - FBobFrac);
      LBobMove := LPartial + FSettings.RunBob * FBobFrac;
    end;

    // check for footstep / splash sounds
    LOld := FBobCycle;
    LCycle := LOld + LBobMove * AMsec;
    FBobCycle := Trunc(LCycle) and 255;
    FBobFoot := (FBobCycle and 128) shr 7;
    FBobFracSin := BobFracSinOf(FBobCycle);
  end;

  // calculate angles for view bobbing
  FViewBobAngles.Zero;

  LViewAxis := TIdRotationConversions.AnglesToMat(AViewAngles) * AMotion.GravityAxis;

  // add angles based on velocity
  LDelta := LVelocity * LViewAxis.Rows[0];
  FViewBobAngles.Pitch := FViewBobAngles.Pitch + LDelta * FSettings.RunPitch;

  LDelta := LVelocity * LViewAxis.Rows[1];
  FViewBobAngles.Roll := FViewBobAngles.Roll - LDelta * FSettings.RunRoll;

  // add angles based on bob
  // make sure the bob is visible even at low speeds
  if FXySpeed > MIN_SPEED_FOR_BOB then
    LSpeed := FXySpeed
  else
    LSpeed := MIN_SPEED_FOR_BOB;

  LDelta := FBobFracSin * FSettings.BobPitch * LSpeed;
  if AMotion.IsCrouching then
    // crouching
    LDelta := LDelta * 3;
  FViewBobAngles.Pitch := FViewBobAngles.Pitch + LDelta;
  LDelta := FBobFracSin * FSettings.BobRoll * LSpeed;
  if AMotion.IsCrouching then
    // crouching accentuates roll
    LDelta := LDelta * 3;
  if (FBobFoot and 1) <> 0 then
    LDelta := -LDelta;
  FViewBobAngles.Roll := FViewBobAngles.Roll + LDelta;

  // calculate position for view bobbing
  FViewBob.Zero;

  if AMotion.HasSteppedUp then
  begin
    // check for stepping up before a previous step is completed
    LDeltaTime := ATime - FStepUpTime;
    if LDeltaTime < D3_STEPUP_TIME then
    begin
      // the partial is kept in a float while the step of the physics is read (a call)
      LPartial := FStepUpDelta * (D3_STEPUP_TIME - LDeltaTime) / D3_STEPUP_TIME;
      FStepUpDelta := LPartial + AMotion.StepUp;
    end
    else
      FStepUpDelta := AMotion.StepUp;
    if FStepUpDelta > 2.0 * FSettings.StepSize then
      FStepUpDelta := 2.0 * FSettings.StepSize;
    FStepUpTime := ATime;
  end;

  // if the player stepped up recently
  LDeltaTime := ATime - FStepUpTime;
  if LDeltaTime < D3_STEPUP_TIME then
    FViewBob := FViewBob + LGravity * (FStepUpDelta * (D3_STEPUP_TIME - LDeltaTime) / D3_STEPUP_TIME);

  // add bob height after any movement smoothing
  // the partial is kept in a float while the cvar is read (a call)
  LPartial := FBobFracSin * FXySpeed;
  LBob := LPartial * FSettings.BobUp;
  if LBob > MAX_BOB then
    LBob := MAX_BOB;
  FViewBob.Z := FViewBob.Z + LBob;

  // add fall height
  LDelta := ATime - FLandTime;
  if LDelta < D3_LAND_DEFLECT_TIME then
  begin
    LFraction := LDelta / D3_LAND_DEFLECT_TIME;
    FViewBob := FViewBob - LGravity * (FLandChange * LFraction);
  end
  else if LDelta < D3_LAND_DEFLECT_TIME + D3_LAND_RETURN_TIME then
  begin
    LDelta := LDelta - D3_LAND_DEFLECT_TIME;
    LFraction := 1.0 - (LDelta / D3_LAND_RETURN_TIME);
    FViewBob := FViewBob - LGravity * (FLandChange * LFraction);
  end;
end;

procedure TD3PlayerViewBob.UpdateEyeHeight(const ASpectating: Boolean; const AHealth: Integer;
  const ACrouching: Boolean);
var
  LNewEyeOffset: Single;
  LPartial: Single;
begin
  // a vehicle that the player is bound to (idAFEntity_Vehicle) is not ported
  if ASpectating then
    LNewEyeOffset := 0.0
  else if AHealth <= 0 then
    LNewEyeOffset := FSettings.DeadViewHeight
  else if ACrouching then
    LNewEyeOffset := FSettings.CrouchViewHeight
  else
    LNewEyeOffset := FSettings.NormalViewHeight;

  if FEyeHeight <> LNewEyeOffset then
  begin
    if ASpectating then
      FEyeHeight := LNewEyeOffset
    else
      // smooth out duck height changes
    begin
      // the first product is kept in a float while the cvar is read again (a call)
      LPartial := FEyeHeight * FSettings.CrouchRate;
      FEyeHeight := LPartial + LNewEyeOffset * (1.0 - FSettings.CrouchRate);
    end;
  end;
end;

function TD3PlayerViewBob.EyePosition(const AMotion: TD3PlayerMotion): TIdVec3;
begin
  Result := AMotion.Origin + (AMotion.GravityNormal * -FEyeHeight);
end;

procedure TD3PlayerViewBob.Land(const AChange, ATime: Integer);
begin
  FLandChange := AChange;
  FLandTime := ATime;
end;

end.
