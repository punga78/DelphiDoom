{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the inputs of the view of the player      }
{                                                                              }
{  Port of Doom 3 (id Software): the defaults of the cvars of                  }
{  game\gamesys\SysCvar.cpp that the first person view reads, the constants    }
{  of game\Player.h, game\Player.cpp and game\PlayerView.cpp, the answers of   }
{  idPhysics_Player that the view asks for, the gravity axis of                }
{  idPhysics_Actor::SetClipModelAxis and the offsets of the view weapon of     }
{  idWeapon::GetWeaponDef.                                                     }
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
unit DelphiDoom.D3Game.PlayerView.Types;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.SaveGame.Intf;

const
  /// <summary>LAND_DEFLECT_TIME of Player.h</summary>
  D3_LAND_DEFLECT_TIME = 150;
  /// <summary>LAND_RETURN_TIME of Player.h</summary>
  D3_LAND_RETURN_TIME = 300;
  /// <summary>STEPUP_TIME of Player.cpp</summary>
  D3_STEPUP_TIME = 200;
  /// <summary>MIN_BOB_SPEED of Player.cpp</summary>
  D3_MIN_BOB_SPEED: Single = 5.0;
  /// <summary>IMPULSE_DELAY of PlayerView.cpp</summary>
  D3_IMPULSE_DELAY = 150;
  /// <summary>idPlayer::NUM_LOGGED_VIEW_ANGLES</summary>
  D3_NUM_LOGGED_VIEW_ANGLES = 64;
  /// <summary>idPlayer::NUM_LOGGED_ACCELS</summary>
  D3_NUM_LOGGED_ACCELS = 16;
  /// <summary>MAX_SCREEN_BLOBS of PlayerView.h</summary>
  D3_MAX_SCREEN_BLOBS = 8;
  /// <summary>BUTTON_ZOOM of UsercmdGen.h</summary>
  D3_BUTTON_ZOOM = 1 shl 2;
  /// <summary>BUTTON_MLOOK of UsercmdGen.h</summary>
  D3_BUTTON_MLOOK = 1 shl 4;

type
  /// <summary>
  ///   The cvars the view of the player reads, with the defaults of SysCvar.cpp (they are not registered: the values
  ///   are the ones of a console that nobody touched)
  /// </summary>
  TD3PlayerViewSettings = record
    /// <summary>pm_walkbob, pm_runbob, pm_crouchbob</summary>
    WalkBob, RunBob, CrouchBob: Single;
    /// <summary>pm_runpitch, pm_runroll</summary>
    RunPitch, RunRoll: Single;
    /// <summary>pm_bobup, pm_bobpitch, pm_bobroll</summary>
    BobUp, BobPitch, BobRoll: Single;
    /// <summary>pm_stepsize</summary>
    StepSize: Single;
    /// <summary>pm_normalviewheight, pm_crouchviewheight, pm_deadviewheight</summary>
    NormalViewHeight, CrouchViewHeight, DeadViewHeight: Single;
    /// <summary>pm_crouchrate</summary>
    CrouchRate: Single;
    /// <summary>pm_minviewpitch, pm_maxviewpitch</summary>
    MinViewPitch, MaxViewPitch: Single;
    /// <summary>pm_thirdPersonDeath</summary>
    ThirdPersonDeath: Boolean;
    /// <summary>g_viewNodalX, g_viewNodalZ</summary>
    ViewNodalX, ViewNodalZ: Single;
    /// <summary>g_gunX, g_gunY, g_gunZ</summary>
    GunX, GunY, GunZ: Single;
    /// <summary>g_fov (an integer cvar read with GetFloat)</summary>
    Fov: Single;
    /// <summary>g_kickTime, g_kickAmplitude</summary>
    KickTime, KickAmplitude: Single;
    /// <summary>g_dvTime, g_blobTime, g_blobSize</summary>
    DvTime, BlobTime, BlobSize: Single;
    /// <summary>The defaults of SysCvar.cpp</summary>
    class function Defaults: TD3PlayerViewSettings; static;
  end;

  /// <summary>What idPhysics_Player tells the view in a frame</summary>
  TD3PlayerMotion = record
    /// <summary>GetOrigin</summary>
    Origin: TIdVec3;
    /// <summary>GetLinearVelocity</summary>
    LinearVelocity: TIdVec3;
    /// <summary>GetPushedLinearVelocity</summary>
    PushedLinearVelocity: TIdVec3;
    /// <summary>GetGravityNormal</summary>
    GravityNormal: TIdVec3;
    /// <summary>GetGravityAxis (the clip model axis of idPhysics_Actor)</summary>
    GravityAxis: TIdMat3;
    /// <summary>HasGroundContacts</summary>
    HasGroundContacts: Boolean;
    /// <summary>IsCrouching</summary>
    IsCrouching: Boolean;
    /// <summary>HasSteppedUp</summary>
    HasSteppedUp: Boolean;
    /// <summary>GetStepUp</summary>
    StepUp: Single;
    /// <summary>idPhysics_Player::OnLadder (false with no physics of the player)</summary>
    OnLadder: Boolean;
    /// <summary>idPhysics_Player::HasJumped (false with no physics of the player)</summary>
    HasJumped: Boolean;
    /// <summary>
    ///   idPhysics_Base::SetGravity and idPhysics_Actor::SetClipModelAxis: the normal of the gravity and the axis
    ///   aligned to it (identity for a gravity straight down)
    /// </summary>
    procedure SetGravity(const AGravity: TIdVec3);
    /// <summary>A player who stands still on the ground at that origin, with the gravity given</summary>
    class function Standing(const AOrigin, AGravity: TIdVec3): TD3PlayerMotion; static;
  end;

  /// <summary>idWeapon::GetWeaponAngleOffsets, GetWeaponTimeOffsets and GetZoomFov</summary>
  TD3WeaponViewOffsets = record
    /// <summary>weaponAngleOffsetAverages, weaponAngleOffsetScale, weaponAngleOffsetMax</summary>
    AngleOffsetAverages: Integer;
    AngleOffsetScale, AngleOffsetMax: Single;
    /// <summary>weaponOffsetTime, weaponOffsetScale</summary>
    OffsetTime, OffsetScale: Single;
    /// <summary>zoomFov</summary>
    ZoomFov: Integer;
    /// <summary>The keys of idWeapon::GetWeaponDef with their defaults</summary>
    class function FromWeaponDef(const ADef: TIdDict): TD3WeaponViewOffsets; static;
    /// <summary>The values of idWeapon::Clear</summary>
    class function Cleared: TD3WeaponViewOffsets; static;
  end;

  /// <summary>
  ///   idInterpolate&lt;float&gt; (zoomFov, centerView), with the arithmetic written inline as the template of the
  ///   original is: the partial results stay in the precision of the expression (TIdInterpolate rounds them)
  /// </summary>
  TD3ViewInterpolate = record
  strict private
    FStartTime: Single;
    FDuration: Single;
    FStartValue: Single;
    FEndValue: Single;
    FCurrentTime: Single;
    FCurrentValue: Single;
  public
    /// <summary>idInterpolate::Init</summary>
    procedure Init(const AStartTime, ADuration, AStartValue, AEndValue: Single);
    /// <summary>idInterpolate::GetCurrentValue (the last value is kept by time)</summary>
    function GetCurrentValue(const ATime: Single): Single;
    /// <summary>idInterpolate::IsDone</summary>
    function IsDone(const ATime: Single): Boolean;
    /// <summary>idSaveGame::WriteFloat of the six members, in the order of idInterpolate</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

  /// <summary>loggedAccel_t of Player.h: a change of the moves of the usercmd and its time</summary>
  TD3LoggedAccel = record
    Time: Integer;
    // scaled larger for running
    Dir: TIdVec3;
  end;

  /// <summary>screenBlob_t of PlayerView.h: a claw mark of the damage on the screen (the material by name)</summary>
  TD3ScreenBlob = record
    MaterialName: AnsiString;
    X, Y, W, H: Single;
    S1, T1, S2, T2: Single;
    FinishTime: Integer;
    StartFadeTime: Integer;
    DriftAmount: Single;
  end;

  /// <summary>idPlayer::CalculateViewWeaponPos as the weapons of the player call it</summary>
  TD3ViewWeaponPosProc = reference to procedure(const AOffsets: TD3WeaponViewOffsets; out AOrigin: TIdVec3;
    out AAxis: TIdMat3);

  /// <summary>The part of usercmd_t the view reads</summary>
  TD3ViewUsercmd = record
    ForwardMove: Integer;
    RightMove: Integer;
    Angles: array[0..2] of Integer;
    Buttons: Integer;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math;

{ TD3PlayerViewSettings }

class function TD3PlayerViewSettings.Defaults: TD3PlayerViewSettings;
begin
  Result := Default(TD3PlayerViewSettings);
  Result.WalkBob := 0.3;
  Result.RunBob := 0.4;
  Result.CrouchBob := 0.5;
  Result.RunPitch := 0.002;
  Result.RunRoll := 0.005;
  Result.BobUp := 0.005;
  Result.BobPitch := 0.002;
  Result.BobRoll := 0.002;
  Result.StepSize := 16;
  Result.NormalViewHeight := 68;
  Result.CrouchViewHeight := 32;
  Result.DeadViewHeight := 10;
  Result.CrouchRate := 0.87;
  Result.MinViewPitch := -89;
  Result.MaxViewPitch := 89;
  Result.ThirdPersonDeath := False;
  Result.ViewNodalX := 0;
  Result.ViewNodalZ := 0;
  Result.GunX := 0;
  Result.GunY := 0;
  Result.GunZ := 0;
  Result.Fov := 90;
  Result.KickTime := 1;
  Result.KickAmplitude := 0.0001;
  Result.DvTime := 1;
  Result.BlobTime := 1;
  Result.BlobSize := 1;
end;

{ TD3PlayerMotion }

procedure TD3PlayerMotion.SetGravity(const AGravity: TIdVec3);
var
  LDown: TIdVec3;
  LLeft: TIdVec3;
  LLengthSquared: Single;
begin
  GravityNormal := AGravity;
  GravityNormal.Normalize;
  // align clip model to gravity direction
  if (GravityNormal.Z = -1.0) or (GravityNormal = TIdVec3.Create(0, 0, 0)) then
    GravityAxis := TIdMat3.Identity
  else
  begin
    GravityAxis.Rows[2] := -GravityNormal;
    // idVec3::NormalVectors
    LDown := GravityAxis.Rows[2];
    LLengthSquared := LDown.X * LDown.X + LDown.Y * LDown.Y;
    if LLengthSquared = 0 then
      LLeft := TIdVec3.Create(1, 0, 0)
    else
    begin
      LLengthSquared := TIdMath.InvSqrt(LLengthSquared);
      LLeft := TIdVec3.Create(-LDown.Y * LLengthSquared, LDown.X * LLengthSquared, 0);
    end;
    GravityAxis.Rows[0] := LLeft;
    GravityAxis.Rows[1] := -LLeft.Cross(LDown);
  end;
end;

class function TD3PlayerMotion.Standing(const AOrigin, AGravity: TIdVec3): TD3PlayerMotion;
begin
  Result := Default(TD3PlayerMotion);
  Result.Origin := AOrigin;
  Result.SetGravity(AGravity);
  Result.HasGroundContacts := True;
end;

{ TD3ViewInterpolate }

procedure TD3ViewInterpolate.Init(const AStartTime, ADuration, AStartValue, AEndValue: Single);
begin
  FStartTime := AStartTime;
  FDuration := ADuration;
  FStartValue := AStartValue;
  FEndValue := AEndValue;
  FCurrentTime := AStartTime - 1;
  FCurrentValue := AStartValue;
end;

function TD3ViewInterpolate.GetCurrentValue(const ATime: Single): Single;
var
  LDeltaTime: Single;
begin
  LDeltaTime := ATime - FStartTime;
  if ATime <> FCurrentTime then
  begin
    FCurrentTime := ATime;
    if LDeltaTime <= 0 then
      FCurrentValue := FStartValue
    else if LDeltaTime >= FDuration then
      FCurrentValue := FEndValue
    else
      FCurrentValue := FStartValue + (FEndValue - FStartValue) * (LDeltaTime / FDuration);
  end;
  Result := FCurrentValue;
end;

function TD3ViewInterpolate.IsDone(const ATime: Single): Boolean;
begin
  Result := ATime >= FStartTime + FDuration;
end;

procedure TD3ViewInterpolate.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteFloat(FStartTime);
  ASave.WriteFloat(FDuration);
  ASave.WriteFloat(FStartValue);
  ASave.WriteFloat(FEndValue);
  ASave.WriteFloat(FCurrentTime);
  ASave.WriteFloat(FCurrentValue);
end;

procedure TD3ViewInterpolate.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FStartTime := ARestore.ReadFloat;
  FDuration := ARestore.ReadFloat;
  FStartValue := ARestore.ReadFloat;
  FEndValue := ARestore.ReadFloat;
  FCurrentTime := ARestore.ReadFloat;
  FCurrentValue := ARestore.ReadFloat;
end;

{ TD3WeaponViewOffsets }

class function TD3WeaponViewOffsets.FromWeaponDef(const ADef: TIdDict): TD3WeaponViewOffsets;
begin
  Result.ZoomFov := ADef.GetInt('zoomFov', '70');
  Result.AngleOffsetAverages := ADef.GetInt('weaponAngleOffsetAverages', '10');
  Result.AngleOffsetScale := ADef.GetFloat('weaponAngleOffsetScale', '0.25');
  Result.AngleOffsetMax := ADef.GetFloat('weaponAngleOffsetMax', '10');
  Result.OffsetTime := ADef.GetFloat('weaponOffsetTime', '400');
  Result.OffsetScale := ADef.GetFloat('weaponOffsetScale', '0.005');
end;

class function TD3WeaponViewOffsets.Cleared: TD3WeaponViewOffsets;
begin
  Result := Default(TD3WeaponViewOffsets);
  Result.ZoomFov := 90;
end;

end.
