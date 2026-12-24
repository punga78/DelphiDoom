{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the turning of idAI                       }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (idAI::Turn, FacingIdeal,      }
{  TurnToward) and AI_events.cpp (Event_AnimTurn, Event_GetTurnDelta).         }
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
unit DelphiDoom.D3Game.AI.Turn;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The yaw of an AI in degrees: the current one, the ideal one and how the first reaches the second, either at a
  ///   limited speed or following the rotation of a turn animation.
  /// </summary>
  TD3AITurn = class
  strict private
    FCurrentYaw: Single;
    FIdealYaw: Single;
    FRate: Single;
    FVelocity: Single;
    FAnimYaw: Single;
    FAnimAmount: Single;
    FAnimAngles: Single;
  public
    /// <summary>idAI(): turn rate 360, yaw 0</summary>
    constructor Create;
    /// <summary>idAI::Spawn: the yaw of the view axis and the <c>turn_rate</c> key</summary>
    procedure Reset(const AYaw, ARate: Single);
    /// <summary>idAI::TurnToward( float ): the ideal yaw; true if the AI already faces it</summary>
    function TurnToward(const AYaw: Single): Boolean;
    /// <summary>
    ///   idAI::TurnToward( pos ): the direction from the AI, flattened; a point closer than 0.1 units (2 units when
    ///   the AI has an enemy) leaves the ideal yaw as it is
    /// </summary>
    function TurnTowardDirection(const ADirection: TIdVec3; const AHasEnemy: Boolean = False): Boolean;
    /// <summary>idAI::FacingIdeal: within 0.01 degrees the current yaw becomes the ideal one</summary>
    function FacingIdeal: Boolean;
    /// <summary>idAI::Event_GetTurnDelta; 0 if the AI does not turn</summary>
    function Delta: Single;
    /// <summary>The part of idAI::Turn without a turn animation, over a frame of the given milliseconds</summary>
    procedure Advance(const AMilliseconds: Integer);
    /// <summary>
    ///   The head of idAI::Think: the yaw a rotating pusher gave (<c>deltaViewAngles.yaw</c>) added to the current
    ///   yaw and to the ideal one
    /// </summary>
    procedure AddPushedYaw(const AYaw: Single);
    /// <summary>idAI::Event_AnimTurn: an angle of 0 ends the animated turn</summary>
    procedure BeginAnimTurn(const AAngles: Single);
    /// <summary>The weight of the full turn animation against the one that does not turn</summary>
    function AnimFraction: Single;
    /// <summary>The part of idAI::Turn with a turn animation: its total rotation since it started</summary>
    procedure FollowAnim(const ADeltaYaw: Single);
    /// <summary>idAI::current_yaw</summary>
    property CurrentYaw: Single read FCurrentYaw;
    /// <summary>idAI::ideal_yaw</summary>
    property IdealYaw: Single read FIdealYaw;
    /// <summary>idAI::turnRate, degrees per second; 0 = the AI does not turn</summary>
    property Rate: Single read FRate write FRate;
    /// <summary>idAI::anim_turn_angles: not 0 while a turn animation drives the yaw</summary>
    property AnimAngles: Single read FAnimAngles;
    /// <summary>The part of idAI::Save of the turn (T33): current and ideal yaw, rate, velocity, the animated turn</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The same part of idAI::Restore</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math;

const
  // AI_TURN_SCALE
  TURN_SCALE = 60.0;
  DEFAULT_TURN_RATE = 360.0;
  SNAP_AFTER_TURN = 0.1;
  SNAP_FACING = 0.01;
  MINIMUM_DISTANCE = 0.1;
  // the threshold of TurnToward when the AI has an enemy
  ENEMY_MINIMUM_DISTANCE = 2.0;
  SECONDS_PER_MILLISECOND = 0.001;

constructor TD3AITurn.Create;
begin
  inherited Create;
  FRate := DEFAULT_TURN_RATE;
end;

procedure TD3AITurn.Reset(const AYaw, ARate: Single);
begin
  FCurrentYaw := AYaw;
  FIdealYaw := TIdMath.AngleNormalize180(AYaw);
  FRate := ARate;
  FVelocity := 0;
  FAnimAngles := 0;
  FAnimAmount := 0;
end;

function TD3AITurn.TurnToward(const AYaw: Single): Boolean;
begin
  FIdealYaw := TIdMath.AngleNormalize180(AYaw);
  Result := FacingIdeal;
end;

function TD3AITurn.TurnTowardDirection(const ADirection: TIdVec3; const AHasEnemy: Boolean): Boolean;
var
  LDirection: TIdVec3;
  LLengthSqr: Single;
begin
  LDirection := ADirection;
  LDirection.Z := 0;
  LLengthSqr := Sqr(LDirection.X) + Sqr(LDirection.Y);
  if (LLengthSqr > Sqr(ENEMY_MINIMUM_DISTANCE)) or ((LLengthSqr > Sqr(MINIMUM_DISTANCE)) and not AHasEnemy) then
    FIdealYaw := TIdMath.AngleNormalize180(LDirection.ToYaw);
  Result := FacingIdeal;
end;

function TD3AITurn.FacingIdeal: Boolean;
begin
  if FRate = 0 then
    Exit(True);
  Result := Abs(TIdMath.AngleNormalize180(FCurrentYaw - FIdealYaw)) < SNAP_FACING;
  // force it to be exact
  if Result then
    FCurrentYaw := FIdealYaw;
end;

function TD3AITurn.Delta: Single;
begin
  Result := 0;
  if FRate <> 0 then
    Result := TIdMath.AngleNormalize180(FIdealYaw - FCurrentYaw);
end;

procedure TD3AITurn.Advance(const AMilliseconds: Integer);
var
  LSeconds, LDifference, LAmount: Single;
begin
  LSeconds := AMilliseconds * SECONDS_PER_MILLISECOND;
  LDifference := TIdMath.AngleNormalize180(FIdealYaw - FCurrentYaw);
  FVelocity := FVelocity + TURN_SCALE * LDifference * LSeconds;
  if FVelocity > FRate then
    FVelocity := FRate
  else if FVelocity < -FRate then
    FVelocity := -FRate;
  LAmount := FVelocity * LSeconds;
  if ((LDifference >= 0) and (LAmount >= LDifference)) or ((LDifference <= 0) and (LAmount <= LDifference)) then
  begin
    FVelocity := LDifference / LSeconds;
    LAmount := LDifference;
  end;
  FCurrentYaw := TIdMath.AngleNormalize180(FCurrentYaw + LAmount);
  if Abs(TIdMath.AngleNormalize180(FIdealYaw - FCurrentYaw)) < SNAP_AFTER_TURN then
    FCurrentYaw := FIdealYaw;
end;

procedure TD3AITurn.AddPushedYaw(const AYaw: Single);
begin
  // idAI::Think: current_yaw += deltaViewAngles.yaw (not normalized), the ideal yaw normalized
  FCurrentYaw := FCurrentYaw + AYaw;
  FIdealYaw := TIdMath.AngleNormalize180(FIdealYaw + AYaw);
end;

procedure TD3AITurn.BeginAnimTurn(const AAngles: Single);
begin
  FVelocity := 0;
  FAnimAngles := AAngles;
  FAnimAmount := 0;
  if AAngles = 0 then
    Exit;
  FAnimYaw := FCurrentYaw;
  FAnimAmount := Abs(TIdMath.AngleNormalize180(FCurrentYaw - FIdealYaw));
  if FAnimAmount > FAnimAngles then
    FAnimAmount := FAnimAngles;
end;

function TD3AITurn.AnimFraction: Single;
begin
  Result := 0;
  if FAnimAngles <> 0 then
    Result := FAnimAmount / FAnimAngles;
end;

procedure TD3AITurn.FollowAnim(const ADeltaYaw: Single);
begin
  FCurrentYaw := TIdMath.AngleNormalize180(FAnimYaw + ADeltaYaw);
end;

procedure TD3AITurn.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteFloat(FCurrentYaw);
  ASave.WriteFloat(FIdealYaw);
  ASave.WriteFloat(FRate);
  ASave.WriteFloat(FVelocity);
  ASave.WriteFloat(FAnimYaw);
  ASave.WriteFloat(FAnimAmount);
  ASave.WriteFloat(FAnimAngles);
end;

procedure TD3AITurn.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FCurrentYaw := ARestore.ReadFloat;
  FIdealYaw := ARestore.ReadFloat;
  FRate := ARestore.ReadFloat;
  FVelocity := ARestore.ReadFloat;
  FAnimYaw := ARestore.ReadFloat;
  FAnimAmount := ARestore.ReadFloat;
  FAnimAngles := ARestore.ReadFloat;
end;

end.
