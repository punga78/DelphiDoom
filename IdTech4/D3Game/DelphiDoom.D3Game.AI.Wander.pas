{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - an AI that wanders towards a point        }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (idAI::NewWanderDir,           }
{  idAI::StepDirection).                                                       }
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
unit DelphiDoom.D3Game.AI.Wander;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Aas.D3.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI.Move.Types,
  DelphiDoom.D3Game.AI.PathPredictor;

type
  /// <summary>What the wandering asks of the AI that wanders</summary>
  TD3WanderBody = record
    GetEntity: TFunc<TD3Entity>;
    /// <summary>idAI::current_yaw</summary>
    GetCurrentYaw: TFunc<Single>;
  end;

  /// <summary>
  ///   How an AI that has no path to its goal feels its way: <c>idAI::NewWanderDir</c> tries the directions towards
  ///   the destination and then the others, <c>idAI::StepDirection</c> asks the path prediction whether a step of 48
  ///   units that way is free. The direction and the time of the next choice are in the move state.
  /// </summary>
  // stile-ok: S05 il record dei parametri della sola classe
  TD3AIWander = class
  strict private
    FGame: ID3EntityGame;
    FBody: TD3WanderBody;
    FPredictor: TD3PathPredictor;
    function FlyAround(var AState: TD3MoveState; const AAas: IAasNavigator; const AEntity: TD3Entity;
      const AOrigin: TIdVec3; var APath: TD3PredictedPath): Boolean;
    function CurrentEntity: TD3Entity;
    function CurrentYaw: Single;
    function SearchAround(var AState: TD3MoveState; const AAas: IAasNavigator;
      const ATurnAround: Single): Boolean;
  public
    /// <summary>A wandering on the game and the predictor</summary>
    /// <param name="AGame">the game; nil makes every step blocked</param>
    /// <param name="ABody">the AI that wanders</param>
    /// <param name="APredictor">the path prediction; owned by the caller</param>
    constructor Create(const AGame: ID3EntityGame; const ABody: TD3WanderBody; const APredictor: TD3PathPredictor);
    /// <summary>idAI::StepDirection: false if the step is blocked</summary>
    /// <param name="ADirection">the yaw in degrees</param>
    function StepDirection(var AState: TD3MoveState; const AAas: IAasNavigator; const ADirection: Single): Boolean;
    /// <summary>
    ///   idAI::NewWanderDir: picks a direction towards the destination, writes it into the state and returns true;
    ///   false if no direction is free (the caller stops the move)
    /// </summary>
    function NewWanderDir(var AState: TD3MoveState; const AAas: IAasNavigator; const ADestination: TIdVec3): Boolean;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.D3Game.Physics.Intf;

const
  // DI_NODIR
  D3_NO_DIRECTION: Single = -1.0;
  D3_STEP_LENGTH: Single = 48.0;
  D3_STEP_TIME = 1000;
  D3_WANDER_BASE_MS = 500;
  D3_FLY_CEILING_STEP: Single = 64.0;
  D3_FLY_CEILING_REACH: Single = 256.0;
  D3_FLY_FLOOR_REACH: Single = 1024.0;
  D3_DIRECTION_STEP: Single = 45.0;
  D3_DELTA_LIMIT: Single = 10.0;

constructor TD3AIWander.Create(const AGame: ID3EntityGame; const ABody: TD3WanderBody;
  const APredictor: TD3PathPredictor);
begin
  inherited Create;
  FGame := AGame;
  FBody := ABody;
  FPredictor := APredictor;
end;

// the part of StepDirection for a flying AI that was blocked: tries to go down to the floor or over the obstacle
function TD3AIWander.FlyAround(var AState: TD3MoveState; const AAas: IAasNavigator; const AEntity: TD3Entity;
  const AOrigin: TIdVec3; var APath: TD3PredictedPath): Boolean;
var
  LFloorPosition, LCeilingPosition, LStart: TIdVec3;
  LHeight: Single;
begin
  AState.MoveDir := APath.EndVelocity * (1.0 / D3_STEP_LENGTH);

  // trace down to the floor and see if we can go forward
  FPredictor.PredictPath(AEntity, AAas, AOrigin, TIdVec3.Create(0, 0, -D3_FLY_FLOOR_REACH), D3_STEP_TIME,
    D3_STEP_TIME, D3_SE_BLOCKED, APath);
  LFloorPosition := APath.EndPos;
  FPredictor.PredictPath(AEntity, AAas, LFloorPosition, AState.MoveDir * D3_STEP_LENGTH, D3_STEP_TIME, D3_STEP_TIME,
    D3_SE_BLOCKED, APath);
  if APath.EndEvent = 0 then
  begin
    AState.MoveDir.Z := -1.0;
    Exit(True);
  end;

  // trace up to see if we can go over something and go forward
  FPredictor.PredictPath(AEntity, AAas, AOrigin, TIdVec3.Create(0, 0, D3_FLY_CEILING_REACH), D3_STEP_TIME,
    D3_STEP_TIME, D3_SE_BLOCKED, APath);
  LCeilingPosition := APath.EndPos;

  LHeight := AOrigin.Z;
  while LHeight <= LCeilingPosition.Z + D3_FLY_CEILING_STEP do
  begin
    if LHeight <= LCeilingPosition.Z then
      LStart := TIdVec3.Create(AOrigin.X, AOrigin.Y, LHeight)
    else
      LStart := LCeilingPosition;
    FPredictor.PredictPath(AEntity, AAas, LStart, AState.MoveDir * D3_STEP_LENGTH, D3_STEP_TIME, D3_STEP_TIME,
      D3_SE_BLOCKED, APath);
    if APath.EndEvent = 0 then
    begin
      AState.MoveDir.Z := 1.0;
      Exit(True);
    end;
    LHeight := LHeight + D3_FLY_CEILING_STEP;
  end;
  Result := False;
end;

function TD3AIWander.StepDirection(var AState: TD3MoveState; const AAas: IAasNavigator;
  const ADirection: Single): Boolean;
var
  LPath: TD3PredictedPath;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LStopEvent: Integer;
  LRadians: Single;
begin
  AState.WanderYaw := ADirection;
  LRadians := ADirection * ID_DEG2RAD;
  AState.MoveDir := TIdVec3.Create(TIdMath.Cos(LRadians), TIdMath.Sin(LRadians), 0);
  LEntity := CurrentEntity;
  // without the clip nothing can be predicted
  if not (Assigned(FGame) and Assigned(FGame.GetClip) and Assigned(LEntity) and
    (LEntity.GetPhysics.GetNumClipModels > 0)) then
    Exit(False);

  LOrigin := LEntity.GetPhysics.GetOrigin;
  if AState.MoveType = TD3MoveType.Fly then
    LStopEvent := D3_SE_BLOCKED
  else
    LStopEvent := D3_SE_ENTER_OBSTACLE or D3_SE_BLOCKED or D3_SE_ENTER_LEDGE_AREA;
  FPredictor.PredictPath(LEntity, AAas, LOrigin, AState.MoveDir * D3_STEP_LENGTH, D3_STEP_TIME, D3_STEP_TIME,
    LStopEvent, LPath);

  if Assigned(LPath.BlockingEntity) and (AState.Command in [TD3MoveCommand.ToEnemy, TD3MoveCommand.ToEntity]) and
    (LPath.BlockingEntity = AState.GoalEntity.GetEntity(FGame)) then
    // don't report being blocked if we ran into our goal entity
    Exit(True);

  if (AState.MoveType = TD3MoveType.Fly) and (LPath.EndEvent = D3_SE_BLOCKED) then
    Exit(FlyAround(AState, AAas, LEntity, LOrigin, LPath));

  Result := LPath.EndEvent = 0;
end;

function TD3AIWander.CurrentEntity: TD3Entity;
begin
  Result := nil;
  if Assigned(FBody.GetEntity) then
    Result := FBody.GetEntity();
end;

function TD3AIWander.CurrentYaw: Single;
begin
  Result := 0;
  if Assigned(FBody.GetCurrentYaw) then
    Result := FBody.GetCurrentYaw();
end;

// the eight directions in a random order of search, the way back last
function TD3AIWander.SearchAround(var AState: TD3MoveState; const AAas: IAasNavigator;
  const ATurnAround: Single): Boolean;
var
  LIndex: Integer;
  LDirection: Single;
begin
  if FGame.RandomInt(2) <> 0 then
  begin
    for LIndex := 0 to 7 do
    begin
      LDirection := LIndex * D3_DIRECTION_STEP;
      if (LDirection <> ATurnAround) and StepDirection(AState, AAas, LDirection) then
        Exit(True);
    end;
  end
  else
  begin
    for LIndex := 7 downto 0 do
    begin
      LDirection := LIndex * D3_DIRECTION_STEP;
      if (LDirection <> ATurnAround) and StepDirection(AState, AAas, LDirection) then
        Exit(True);
    end;
  end;
  Result := StepDirection(AState, AAas, ATurnAround);
end;

function TD3AIWander.NewWanderDir(var AState: TD3MoveState; const AAas: IAasNavigator;
  const ADestination: TIdVec3): Boolean;
var
  LFirst, LSecond, LTemporary, LOldDirection, LTurnAround, LDirection: Single;
  LDeltaX, LDeltaY: Single;
  LOrigin: TIdVec3;
  LEntity: TD3Entity;
begin
  LEntity := CurrentEntity;
  if not (Assigned(FGame) and Assigned(LEntity)) then
    Exit(False);
  AState.NextWanderTime := FGame.GetTime + Trunc(FGame.RandomFloat * D3_WANDER_BASE_MS + D3_WANDER_BASE_MS);

  LOldDirection := TIdMath.AngleNormalize360(Trunc(CurrentYaw / D3_DIRECTION_STEP) * D3_DIRECTION_STEP);
  LTurnAround := TIdMath.AngleNormalize360(LOldDirection - 180);

  LOrigin := LEntity.GetPhysics.GetOrigin;
  LDeltaX := ADestination.X - LOrigin.X;
  LDeltaY := ADestination.Y - LOrigin.Y;
  if LDeltaX > D3_DELTA_LIMIT then
    LFirst := 0
  else if LDeltaX < -D3_DELTA_LIMIT then
    LFirst := 180
  else
    LFirst := D3_NO_DIRECTION;
  if LDeltaY < -D3_DELTA_LIMIT then
    LSecond := 270
  else if LDeltaY > D3_DELTA_LIMIT then
    LSecond := 90
  else
    LSecond := D3_NO_DIRECTION;

  // try the direct route
  if (LFirst <> D3_NO_DIRECTION) and (LSecond <> D3_NO_DIRECTION) then
  begin
    if LFirst = 0 then
    begin
      if LSecond = 90 then
        LDirection := 45
      else
        LDirection := 315;
    end
    else if LSecond = 90 then
      LDirection := 135
    else
      LDirection := 215;
    if (LDirection <> LTurnAround) and StepDirection(AState, AAas, LDirection) then
      Exit(True);
  end;

  // try the other directions
  if (FGame.RandomInt(2) <> 0) or (Abs(LDeltaY) > Abs(LDeltaX)) then
  begin
    LTemporary := LFirst;
    LFirst := LSecond;
    LSecond := LTemporary;
  end;
  if (LFirst <> D3_NO_DIRECTION) and (LFirst <> LTurnAround) and StepDirection(AState, AAas, LFirst) then
    Exit(True);
  if (LSecond <> D3_NO_DIRECTION) and (LSecond <> LTurnAround) and StepDirection(AState, AAas, LSecond) then
    Exit(True);

  // there is no direct path to the goal, so pick another direction
  if StepDirection(AState, AAas, LOldDirection) then
    Exit(True);

  Result := SearchAround(AState, AAas, LTurnAround);
end;

end.
