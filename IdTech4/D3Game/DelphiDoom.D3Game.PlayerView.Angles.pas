{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the view angles of idPlayer               }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (UpdateDeltaViewAngles,      }
{  SetViewAngles, UpdateViewAngles, GunTurningOffset, the centerView of        }
{  Think). The influence of level 3 turns the view by one degree at most per   }
{  frame; noclip and the objective system are not ported: they are never on.   }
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
unit DelphiDoom.D3Game.PlayerView.Angles;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.PlayerView.Types;

type
  /// <summary>
  ///   viewAngles, deltaViewAngles, cmdAngles, centerView and loggedViewAngles of idPlayer: the angles of the view
  ///   from the usercmd and the deltas that keep them where they are when the usercmd does not drive them
  /// </summary>
  TD3PlayerViewAngles = class
  strict private
    FSettings: TD3PlayerViewSettings;
    FViewAngles: TIdAngles;
    FDeltaViewAngles: TIdAngles;
    FCmdAngles: TIdAngles;
    FCenterView: TD3ViewInterpolate;
    FLoggedViewAngles: array[0..D3_NUM_LOGGED_VIEW_ANGLES - 1] of TIdAngles;
  public
    /// <summary>Zero angles, a centerView that is done</summary>
    constructor Create(const ASettings: TD3PlayerViewSettings);
    destructor Destroy; override;
    /// <summary>SHORT2ANGLE</summary>
    class function ShortToAngle(const AValue: Integer): Single; static;
    /// <summary>idPlayer::UpdateDeltaViewAngles: the deltas that give those angles with the usercmd</summary>
    procedure UpdateDeltaViewAngles(const AAngles: TIdAngles; const AUsercmd: TD3ViewUsercmd);
    /// <summary>idPlayer::SetViewAngles</summary>
    procedure SetViewAngles(const AAngles: TIdAngles; const AUsercmd: TD3ViewUsercmd);
    /// <summary>SetDeltaViewAngles</summary>
    procedure SetDeltaViewAngles(const ADelta: TIdAngles);
    /// <summary>The <c>viewAngles = ang_zero</c> of idPlayer::SpawnToPoint</summary>
    procedure ClearViewAngles;
    /// <summary>
    ///   idPlayer::UpdateViewAngles. <c>AFrozen</c>: a cinematic, a camera, the private camera or an influence of
    ///   level 2 (the view does not change, the deltas follow the usercmd); <c>ASlowed</c>: an influence of level 3
    ///   (each angle moves toward the usercmd by one degree at most). True if the angles were updated from the
    ///   usercmd: the caller orients the body along the yaw (<c>SetAngles( idAngles( 0, viewAngles.yaw, 0 ) )</c>).
    /// </summary>
    function Update(const AUsercmd: TD3ViewUsercmd; const AFrozen: Boolean; const AHealth, ATime,
      AFrameNum: Integer; const ASlowed: Boolean = False): Boolean;
    /// <summary>The centerView of idPlayer::Think: the pitch goes back to 0 in 200 ms</summary>
    procedure StartCenterView(const ATime: Integer);
    /// <summary>idPlayer::GunTurningOffset: the lag of the gun from the history of the angles</summary>
    function GunTurningOffset(const AFrameNum: Integer; const AOffsets: TD3WeaponViewOffsets): TIdAngles;
    /// <summary>viewAngles</summary>
    property ViewAngles: TIdAngles read FViewAngles;
    /// <summary>deltaViewAngles</summary>
    property DeltaViewAngles: TIdAngles read FDeltaViewAngles;
    /// <summary>cmdAngles</summary>
    property CmdAngles: TIdAngles read FCmdAngles;
    /// <summary>
    ///   The part of idPlayer::Save: viewAngles, deltaViewAngles, cmdAngles, centerView and loggedViewAngles
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math;

const
  // SHORT2ANGLE: 360.0f / 65536.0f
  SHORT_TO_ANGLE: Single = 360.0 / 65536.0;
  DEAD_ROLL: Single = 40.0;
  DEAD_PITCH: Single = -15.0;
  THIRD_PERSON_DEAD_PITCH: Single = 30.0;
  CENTER_VIEW_TIME: Single = 200;

constructor TD3PlayerViewAngles.Create(const ASettings: TD3PlayerViewSettings);
begin
  inherited Create;
  FSettings := ASettings;
  FCenterView.Init(0, 0, 0, 0);
end;

destructor TD3PlayerViewAngles.Destroy;
begin
  inherited Destroy;
end;

class function TD3PlayerViewAngles.ShortToAngle(const AValue: Integer): Single;
begin
  Result := AValue * SHORT_TO_ANGLE;
end;

procedure TD3PlayerViewAngles.SaveTo(const ASave: ID3SaveGame);
var
  LIndex: Integer;
begin
  ASave.WriteAngles(FViewAngles);
  ASave.WriteAngles(FDeltaViewAngles);
  ASave.WriteAngles(FCmdAngles);
  FCenterView.SaveTo(ASave);
  for LIndex := 0 to D3_NUM_LOGGED_VIEW_ANGLES - 1 do
    ASave.WriteAngles(FLoggedViewAngles[LIndex]);
end;

procedure TD3PlayerViewAngles.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LIndex: Integer;
begin
  FViewAngles := ARestore.ReadAngles;
  FDeltaViewAngles := ARestore.ReadAngles;
  FCmdAngles := ARestore.ReadAngles;
  FCenterView.RestoreFrom(ARestore);
  for LIndex := 0 to D3_NUM_LOGGED_VIEW_ANGLES - 1 do
    FLoggedViewAngles[LIndex] := ARestore.ReadAngles;
end;

procedure TD3PlayerViewAngles.UpdateDeltaViewAngles(const AAngles: TIdAngles; const AUsercmd: TD3ViewUsercmd);
var
  LDelta: TIdAngles;
  LIndex: Integer;
begin
  // set the delta angle
  for LIndex := 0 to 2 do
    LDelta[LIndex] := AAngles[LIndex] - ShortToAngle(AUsercmd.Angles[LIndex]);
  SetDeltaViewAngles(LDelta);
end;

procedure TD3PlayerViewAngles.SetViewAngles(const AAngles: TIdAngles; const AUsercmd: TD3ViewUsercmd);
begin
  UpdateDeltaViewAngles(AAngles, AUsercmd);
  FViewAngles := AAngles;
end;

procedure TD3PlayerViewAngles.SetDeltaViewAngles(const ADelta: TIdAngles);
begin
  FDeltaViewAngles := ADelta;
end;

procedure TD3PlayerViewAngles.ClearViewAngles;
begin
  FViewAngles.Zero;
end;

function TD3PlayerViewAngles.Update(const AUsercmd: TD3ViewUsercmd; const AFrozen: Boolean; const AHealth, ATime,
  AFrameNum: Integer; const ASlowed: Boolean): Boolean;
var
  LIndex: Integer;
  LAngle: Single;
begin
  Result := False;
  if AFrozen then
  begin
    // no view changes at all, but we still want to update the deltas or else when
    // we get out of this mode, our view will snap to a kind of random angle
    UpdateDeltaViewAngles(FViewAngles, AUsercmd);
    Exit;
  end;

  // if dead
  if AHealth <= 0 then
  begin
    if FSettings.ThirdPersonDeath then
    begin
      FViewAngles.Roll := 0.0;
      FViewAngles.Pitch := THIRD_PERSON_DEAD_PITCH;
    end
    else
    begin
      FViewAngles.Roll := DEAD_ROLL;
      FViewAngles.Pitch := DEAD_PITCH;
    end;
    Exit;
  end;

  // circularly clamp the angles with deltas
  for LIndex := 0 to 2 do
  begin
    FCmdAngles[LIndex] := ShortToAngle(AUsercmd.Angles[LIndex]);
    LAngle := ShortToAngle(AUsercmd.Angles[LIndex]) + FDeltaViewAngles[LIndex];
    if ASlowed then
      FViewAngles[LIndex] := FViewAngles[LIndex] + TIdMath.ClampFloat(-1.0, 1.0,
        TIdMath.AngleDelta(TIdMath.AngleNormalize180(LAngle), FViewAngles[LIndex]))
    else
      FViewAngles[LIndex] := TIdMath.AngleNormalize180(LAngle);
  end;
  if not FCenterView.IsDone(ATime) then
    FViewAngles.Pitch := FCenterView.GetCurrentValue(ATime);

  // clamp the pitch
  if FViewAngles.Pitch > FSettings.MaxViewPitch then
    // don't let the player look down enough to see the shadow of his (non-existant) feet
    FViewAngles.Pitch := FSettings.MaxViewPitch
  else if FViewAngles.Pitch < FSettings.MinViewPitch then
    // don't let the player look up more than 89 degrees
    FViewAngles.Pitch := FSettings.MinViewPitch;

  UpdateDeltaViewAngles(FViewAngles, AUsercmd);

  // orient the model towards the direction we're looking (by the caller)
  Result := True;

  // save in the log for analyzing weapon angle offsets
  FLoggedViewAngles[AFrameNum and (D3_NUM_LOGGED_VIEW_ANGLES - 1)] := FViewAngles;
end;

procedure TD3PlayerViewAngles.StartCenterView(const ATime: Integer);
begin
  FCenterView.Init(ATime, CENTER_VIEW_TIME, FViewAngles.Pitch, 0);
end;

function TD3PlayerViewAngles.GunTurningOffset(const AFrameNum: Integer;
  const AOffsets: TD3WeaponViewOffsets): TIdAngles;
var
  LCurrent: TIdAngles;
  LAverage: TIdAngles;
  LOther: TIdAngles;
  LDelta: TIdAngles;
  LStep: Integer;
  LIndex: Integer;
  LWeight: Single;
begin
  Result.Zero;
  if AFrameNum < D3_NUM_LOGGED_VIEW_ANGLES then
    Exit;

  LCurrent := FLoggedViewAngles[AFrameNum and (D3_NUM_LOGGED_VIEW_ANGLES - 1)];
  LAverage := LCurrent;

  // calcualte this so the wrap arounds work properly
  for LStep := 1 to AOffsets.AngleOffsetAverages - 1 do
  begin
    LOther := FLoggedViewAngles[(AFrameNum - LStep) and (D3_NUM_LOGGED_VIEW_ANGLES - 1)];
    LDelta := LOther - LCurrent;
    if LDelta.Yaw > 180 then
      LDelta.Yaw := LDelta.Yaw - 360
    else if LDelta.Yaw < -180 then
      LDelta.Yaw := LDelta.Yaw + 360;
    LWeight := 1.0 / AOffsets.AngleOffsetAverages;
    LAverage := LAverage + LDelta * LWeight;
  end;

  Result := (LAverage - LCurrent) * AOffsets.AngleOffsetScale;

  for LIndex := 0 to 2 do
    if Result[LIndex] < -AOffsets.AngleOffsetMax then
      Result[LIndex] := -AOffsets.AngleOffsetMax
    else if Result[LIndex] > AOffsets.AngleOffsetMax then
      Result[LIndex] := AOffsets.AngleOffsetMax;
end;

end.
