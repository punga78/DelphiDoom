{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - where an AI goes                          }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (StopMove, ReachedPos,         }
{  PointReachableAreaNum, TravelDistance, PathToGoal, MoveToEntity,            }
{  MoveToPosition, MoveToEnemy, MoveToAttackPosition, the destination of        }
{  MOVE_TO_ENEMY of                                                            }
{  SetEnemyPosition, GetMovePos, WanderAround, the move state of FaceEnemy and  }
{  FaceEntity, MoveToCover, SlideToPosition, the slide of AnimMove) and         }
{  AI_events.cpp (SaveMove, RestoreMove). The wandering is in                   }
{  AI.Wander; the other commands are not ported.                               }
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
unit DelphiDoom.D3Game.AI.Movement;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Aas.D3.Intf,
  DelphiDoom.Aas.D3.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.AI.Move.Types,
  DelphiDoom.D3Game.AI.PathPredictor, DelphiDoom.D3Game.AI.Wander, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>idEntity::GetFloorPos( 64 ) of another entity</summary>
  TD3FloorPosFunc = reference to function(const AEntity: TD3Entity): TIdVec3;

  /// <summary>What the movement asks of the AI it moves</summary>
  TD3MoveBody = record
    GetPhysics: TFunc<ID3Physics>;
    /// <summary>Writes a flag of the script object (<c>AI_MOVE_DONE</c> and the others)</summary>
    SetFlag: TProc<AnsiString, Boolean>;
    GetFloorPos: TD3FloorPosFunc;
    /// <summary>The AI itself, for the prediction of a step; may be nil (no wandering)</summary>
    GetEntity: TFunc<TD3Entity>;
    /// <summary>idAI::current_yaw; may be nil</summary>
    GetCurrentYaw: TFunc<Single>;
    /// <summary>gameLocal.time outside a game (the scenarios of the tests); nil: the time of the game, 0 without one</summary>
    GetTime: TFunc<Integer>;
  end;

  /// <summary>
  ///   The move state of an <c>idAI</c> and the path to its goal through the navigation of the map. Where the
  ///   original wanders around because there is no path (or no navigation), the move ends here with
  ///   <c>DestinationUnreachable</c>.
  /// </summary>
  // stile-ok: S05 il record dei parametri della sola classe
  TD3AIMovement = class
  strict private
    FGame: ID3EntityGame;
    FBody: TD3MoveBody;
    FAas: IAasNavigator;
    FState: TD3MoveState;
    FSavedState: TD3MoveState;
    FPredictor: TD3PathPredictor;
    FWander: TD3AIWander;
    FFlySpeed: Single;
    FFlyOffset: Integer;
    function TravelFlags: Integer;
    function CurrentTime: Integer;
    function Wander(const ADestination: TIdVec3): Boolean;
    function AheadOf(const AOrigin: TIdVec3): TIdVec3;
    function FollowPath(const AOrigin: TIdVec3; out ASeekPosition: TIdVec3): Boolean;
    procedure StartMove(const AEntity: TD3Entity; const APosition: TIdVec3);
    function FindPath(var APosition: TIdVec3): Boolean;
    function GoalOf(const AEntity: TObject): TD3EntityPtr;
    function FindGoal(const AEntity: TObject; const AEntityBounds: TGeoBounds; const ATargetPosition: TIdVec3;
      const AFinder: IAasAreaCallback; out AGoal: TAasGoal): Boolean;
    procedure StartGoalMove(const ACommand: TD3MoveCommand; const AEntity: TObject; const AGoal: TAasGoal);
  public
    /// <summary>A state with no command</summary>
    /// <param name="AGame">the game; nil for an AI that is not in one</param>
    /// <param name="ABody">the AI that moves</param>
    constructor Create(const AGame: ID3EntityGame; const ABody: TD3MoveBody);
    /// <summary>Frees the wandering</summary>
    destructor Destroy; override;
    /// <summary>idAI::StopMove</summary>
    procedure StopMove(const AStatus: TD3MoveStatus);
    /// <summary>idAI::ReachedPos (a monster that does not slide)</summary>
    function ReachedPos(const APosition: TIdVec3; const ACommand: TD3MoveCommand): Boolean;
    /// <summary>idAI::PointReachableAreaNum; 0 without navigation</summary>
    function PointReachableAreaNum(const APosition: TIdVec3): Integer; overload;
    /// <summary>idAI::PointReachableAreaNum with the scale of the bounds of the search (2 by default)</summary>
    function PointReachableAreaNum(const APosition: TIdVec3; const ABoundsScale: Single): Integer; overload;
    /// <summary>
    ///   The move state of idAI::FaceEnemy and FaceEntity: the AI waits where it is, facing that entity (the
    ///   turn itself is the caller's)
    /// </summary>
    procedure FaceEntity(const ACommand: TD3MoveCommand; const AEntity: TD3Entity);
    /// <summary>
    ///   idAI::TravelDistance: the travel time of the navigation between the points; the distance in the plane
    ///   (LengthFast) without navigation or in the same area; -1 if a point has no area or there is no route
    /// </summary>
    function TravelDistance(const AStart, AEnd: TIdVec3): Single;
    /// <summary>
    ///   The prediction of idAI::Event_TestAnimMove: idAI::PredictPath of a second (one frame) from the origin with
    ///   the move of the animation as velocity, stopped by a block, a ledge or an obstacle (only a block for a flying
    ///   AI); true if nothing stopped it
    /// </summary>
    function PredictMove(const AOrigin, AMove: TIdVec3): Boolean;
    /// <summary>
    ///   The prediction of idAI::Event_PredictEnemyPos: where idAI::PredictPath brings another entity from the
    ///   origin with the velocity in the milliseconds (one frame), on the navigation of this AI; stopped by a block
    ///   or a ledge (only a block for a flying AI)
    /// </summary>
    function PredictPosition(const AEntity: TD3Entity; const AOrigin, AVelocity: TIdVec3;
      const AMilliseconds: Integer): TIdVec3;
    /// <summary>idAI::PathToGoal</summary>
    function PathToGoal(out APath: TAasPath; const AAreaNum: Integer; const AOrigin: TIdVec3;
      const AGoalAreaNum: Integer; const AGoalOrigin: TIdVec3): Boolean;
    /// <summary>idAI::MoveToEntity</summary>
    function MoveToEntity(const AEntity: TD3Entity): Boolean;
    /// <summary>idAI::MoveToPosition</summary>
    function MoveToPosition(const APosition: TIdVec3): Boolean;
    /// <summary>
    ///   idAI::MoveToEnemy for an AI that has an enemy (the caller stops the move without one): where the enemy was
    ///   last seen and could be reached, through the navigation; there already, the move is done if the enemy is
    ///   seen there too, else the destination is unreachable. Without an area the AI wanders toward it, unless it is
    ///   already moving to the enemy (only the destination is kept up to date, without navigation).
    /// </summary>
    /// <param name="AEnemy">the enemy (the goal entity of the move)</param>
    /// <param name="AReachablePosition">lastVisibleReachableEnemyPos</param>
    /// <param name="AVisiblePosition">lastVisibleEnemyPos</param>
    /// <param name="AEnemyVisible">AI_ENEMY_VISIBLE</param>
    function MoveToEnemy(const AEnemy: TObject; const AReachablePosition, AVisiblePosition: TIdVec3;
      const AEnemyVisible: Boolean): Boolean;
    /// <summary>
    ///   idAI::MoveToAttackPosition: the nearest area, by the navigation, that the finder accepts, with the entity as
    ///   an obstacle; false (and the destination is unreachable) without navigation, entity or such an area
    /// </summary>
    /// <param name="AEntity">the entity to attack (the goal entity of the move)</param>
    /// <param name="AEntityBounds">its absolute bounds</param>
    /// <param name="AAnim">the attack animation, kept in the move</param>
    /// <param name="ATargetPosition">where it is aimed at (lastVisibleEnemyPos for the enemy)</param>
    /// <param name="AFinder">idAASFindAttackPosition</param>
    function MoveToAttackPosition(const AEntity: TObject; const AEntityBounds: TGeoBounds; const AAnim: Integer;
      const ATargetPosition: TIdVec3; const AFinder: IAasAreaCallback): Boolean;
    /// <summary>
    ///   idAI::MoveToCover: the nearest area, by the navigation, that the finder accepts, with the entity as an
    ///   obstacle; the move is done at once if the AI is there already. False (and the destination is unreachable)
    ///   without navigation, entity or such an area
    /// </summary>
    /// <param name="AEntity">the entity to hide from (the goal entity of the move)</param>
    /// <param name="AEntityBounds">its absolute bounds</param>
    /// <param name="AHideFromPosition">where it sees from</param>
    /// <param name="AFinder">idAASFindCover</param>
    function MoveToCover(const AEntity: TObject; const AEntityBounds: TGeoBounds; const AHideFromPosition: TIdVec3;
      const AFinder: IAasAreaCallback): Boolean;
    /// <summary>
    ///   idAI::MoveOutOfRange: the nearest area, by the navigation, that the finder accepts, with the entity as an
    ///   obstacle; the move is done at once if the AI is there already. False (and the destination is unreachable)
    ///   without navigation, entity or such an area
    /// </summary>
    /// <param name="AEntity">the entity to go away from (the goal entity of the move)</param>
    /// <param name="AEntityBounds">its absolute bounds</param>
    /// <param name="ATargetPosition">where it is (lastVisibleEnemyPos for the enemy)</param>
    /// <param name="ARange">how far to go, kept in the move</param>
    /// <param name="AFinder">idAASFindAreaOutOfRange</param>
    function MoveOutOfRange(const AEntity: TObject; const AEntityBounds: TGeoBounds; const ATargetPosition: TIdVec3;
      const ARange: Single; const AFinder: IAasAreaCallback): Boolean;
    /// <summary>
    ///   idAI::DirectMoveToPosition: straight to the position, without navigation nor avoidance; a flying AI has the
    ///   velocity toward it at once
    /// </summary>
    function DirectMoveToPosition(const APosition: TIdVec3): Boolean;
    /// <summary>
    ///   idAI::MoveToEnemyHeight: only the height of the destination changes, to the height of the eyes of the enemy
    ///   and the fly offset; false (and the move stops) for an AI that does not fly or without an enemy
    /// </summary>
    /// <param name="AEnemy">the enemy; nil for none</param>
    /// <param name="AEyeHeight">the height in the world of its eyes, where it was last seen</param>
    function MoveToEnemyHeight(const AEnemy: TObject; const AEyeHeight: Single): Boolean;
    /// <summary>
    ///   idAI::SlideToPosition: in that time (in seconds, on whole frames of the physics) the AI is at the position,
    ///   whatever its animation does and even if its movement is not allowed; only a flying one changes its height
    /// </summary>
    procedure SlideToPosition(const APosition: TIdVec3; const ASeconds: Single);
    /// <summary>
    ///   The move of this frame of an AI that slides to a position (the slide of idAI::AnimMove, never vertical);
    ///   when the time is over it goes the rest of the way and the move is done
    /// </summary>
    function SlideDelta(const AOrigin: TIdVec3): TIdVec3;
    /// <summary>The end of idAI::SetEnemyPosition while moving to the enemy without navigation: the destination</summary>
    procedure SetEnemyDestination(const ADestination: TIdVec3); overload;
    /// <summary>The end of idAI::SetEnemyPosition while moving to the enemy: the destination and its area</summary>
    procedure SetEnemyDestination(const ADestination: TIdVec3; const AToAreaNum: Integer); overload;
    /// <summary>
    ///   The end of idAI::SetEnemyPosition for a flying AI: from the destination up by the offset of the eyes of the
    ///   enemy and the fly offset, as far as the way is free, with its area
    /// </summary>
    procedure RaiseEnemyDestination(const AEyeOffset: Single);
    /// <summary>
    ///   idAI::PredictPath of the AI itself in a second, in one frame: a body that is not an entity is blocked where
    ///   it is
    /// </summary>
    procedure PredictPath(const AOrigin, AVelocity: TIdVec3; const AStopEvents: Integer; out APath: TD3PredictedPath);
    /// <summary>idAI::Event_SetFlySpeed: a move at the old speed goes on at the new one</summary>
    procedure ChangeFlySpeed(const ASpeed: Single);
    /// <summary>
    ///   <c>move.blockTime</c>: until then the AI feels its way instead of following the path (idAI::FlyMove)
    /// </summary>
    procedure SetBlockTime(const ATime: Integer);
    /// <summary>idAI::MoveDone: there is no command</summary>
    function MoveDone: Boolean;
    /// <summary>idAI::Event_SetMoveType: a flying AI may also use the flying reachabilities</summary>
    procedure SetMoveType(const AMoveType: TD3MoveType);
    /// <summary>What the obstacle avoidance says of this frame: <c>move.moveStatus</c></summary>
    procedure SetStatus(const AStatus: TD3MoveStatus);
    /// <summary><c>move.obstacle</c>; nil for none</summary>
    procedure SetObstacle(const AEntity: TD3Entity);
    /// <summary>idAI::Event_SaveMove</summary>
    procedure SaveMove;
    /// <summary>
    ///   idAI::Event_RestoreMove: asks again for the saved command. Only the ported commands (none, to an entity,
    ///   to a position also straight, the slide, the wandering) come back; those that need the enemy are asked by the AI. As in the original the
    ///   duration of a slide, kept in milliseconds, is given as seconds: the restored slide hardly moves
    /// </summary>
    procedure RestoreMove;
    /// <summary>idAI::WanderAround</summary>
    function WanderAround: Boolean;
    /// <summary>idAI::GetMovePos: where to head now; false if there is nowhere to go</summary>
    function GetMovePos(out ASeekPosition: TIdVec3): Boolean;
    /// <summary>idAI::aas: nil for an AI with no navigation</summary>
    property Aas: IAasNavigator read FAas write FAas;
    /// <summary>idAI::fly_speed: the speed of the moves (only a flying AI reads it)</summary>
    property FlySpeed: Single read FFlySpeed write FFlySpeed;
    /// <summary>idAI::fly_offset: how far over the eyes of its enemy a flying AI stays</summary>
    property FlyOffset: Integer read FFlyOffset write FFlyOffset;
    /// <summary>idAI::move</summary>
    property State: TD3MoveState read FState;
    /// <summary>idAI::savedMove</summary>
    property SavedState: TD3MoveState read FSavedState;
    /// <summary>
    ///   The part of idAI::Save of the movement (T33): move and savedMove (idMoveState::Save: command, status,
    ///   destination, goal entity and its origin, area, times and duration, speed, range, type, obstacle, the
    ///   wandering and the anim), fly_speed and fly_offset.
    ///   The navigation, the predictor and the wandering are those of the spawn.
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The same part of idAI::Restore</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.MapFile.Aas.Types, DelphiDoom.MapFile.Aas.Reachability, DelphiDoom.IdLib.Math.Math,
  DelphiDoom.IdLib.Math.Vec2, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.PhysicsTime;

const
  // PredictPath( ..., 1000, 1000, ... ) of idAI::Event_TestAnimMove
  D3_PREDICT_MOVE_TIME = 1000;
  SSaveMoveValue = 'idMoveState::Restore: bad value %d';
  SMoveDone = 'AI_MOVE_DONE';
  SForward = 'AI_FORWARD';
  SDestinationUnreachable = 'AI_DEST_UNREACHABLE';
  SObstacleInPath = 'AI_OBSTACLE_IN_PATH';
  SBlocked = 'AI_BLOCKED';
  // travelFlags of idAI for a monster that walks
  D3_AI_TRAVEL_FLAGS = TFL_WALK or TFL_AIR;
  // the box of ReachedPos for a sliding monster
  D3_SLIDE_SIDE: Single = 4.0;
  // the box of ReachedPos
  D3_REACHED_SIDE: Single = 16.0;
  D3_REACHED_BELOW: Single = 8.0;
  D3_REACHED_ABOVE: Single = 64.0;
  D3_REACHED_EXPAND: Single = 8.0;
  D3_SEARCH_HEIGHT: Single = 32.0;
  // boundsScale of PointReachableAreaNum (the default of AI.h)
  D3_SEARCH_SCALE: Single = 2.0;
  // the boundsScale for the raised destination of a flying AI
  D3_RAISED_SEARCH_SCALE: Single = 1.0;
  // the default of the key fly_speed
  D3_DEFAULT_FLY_SPEED: Single = 100.0;
  // the distance ahead of the AI that a wandering destination is (viewAxis[ 0 ] * 256)
  D3_WANDER_AHEAD: Single = 256.0;
  // how far ahead of the AI the point to seek is while wandering
  D3_WANDER_SEEK: Single = 2048.0;

constructor TD3AIMovement.Create(const AGame: ID3EntityGame; const ABody: TD3MoveBody);
var
  LWanderBody: TD3WanderBody;
begin
  inherited Create;
  FGame := AGame;
  FBody := ABody;
  FState := Default(TD3MoveState);
  FState.MoveType := TD3MoveType.Anim;
  FSavedState := FState;
  FFlySpeed := D3_DEFAULT_FLY_SPEED;
  FPredictor := TD3PathPredictor.Create(AGame);
  LWanderBody.GetEntity := ABody.GetEntity;
  LWanderBody.GetCurrentYaw := ABody.GetCurrentYaw;
  FWander := TD3AIWander.Create(AGame, LWanderBody, FPredictor);
end;

destructor TD3AIMovement.Destroy;
begin
  FreeAndNil(FWander);
  FreeAndNil(FPredictor);
  inherited Destroy;
end;

function TD3AIMovement.TravelFlags: Integer;
begin
  Result := D3_AI_TRAVEL_FLAGS;
  if FState.MoveType = TD3MoveType.Fly then
    Result := Result or TFL_FLY;
end;

function TD3AIMovement.MoveDone: Boolean;
begin
  Result := FState.Command = TD3MoveCommand.None;
end;

procedure TD3AIMovement.SetMoveType(const AMoveType: TD3MoveType);
begin
  FState.MoveType := AMoveType;
end;

procedure TD3AIMovement.SetStatus(const AStatus: TD3MoveStatus);
begin
  FState.Status := AStatus;
end;

procedure TD3AIMovement.SetObstacle(const AEntity: TD3Entity);
begin
  FState.Obstacle := TD3EntityPtr.Make(FGame, AEntity);
end;

procedure TD3AIMovement.SaveMove;
begin
  FSavedState := FState;
end;

procedure TD3AIMovement.RestoreMove;
begin
  case FSavedState.Command of
    TD3MoveCommand.None:
      StopMove(FSavedState.Status);
    TD3MoveCommand.ToEntity:
      MoveToEntity(FSavedState.GoalEntity.GetEntity(FGame));
    TD3MoveCommand.ToPosition:
      MoveToPosition(FSavedState.Destination);
    TD3MoveCommand.ToPositionDirect:
      DirectMoveToPosition(FSavedState.Destination);
    TD3MoveCommand.SlideToPosition:
      SlideToPosition(FSavedState.Destination, FSavedState.Duration);
    TD3MoveCommand.Wander:
      WanderAround;
  end;
end;

function TD3AIMovement.CurrentTime: Integer;
begin
  if Assigned(FBody.GetTime) then
    Result := FBody.GetTime()
  else if Assigned(FGame) then
    Result := FGame.GetTime
  else
    Result := 0;
end;

procedure TD3AIMovement.StopMove(const AStatus: TD3MoveStatus);
begin
  FBody.SetFlag(SMoveDone, True);
  FBody.SetFlag(SForward, False);
  FState.Command := TD3MoveCommand.None;
  FState.Status := AStatus;
  FState.ToAreaNum := 0;
  FState.GoalEntity := TD3EntityPtr.Make(FGame, nil);
  FState.Destination := FBody.GetPhysics().GetOrigin;
  FBody.SetFlag(SDestinationUnreachable, False);
  FBody.SetFlag(SObstacleInPath, False);
  FBody.SetFlag(SBlocked, False);
  FState.StartTime := CurrentTime;
  FState.Speed := 0;
  FState.Anim := 0;
end;

// idAI::NewWanderDir: the direction towards the destination; false (the move is stopped) if none is free
function TD3AIMovement.Wander(const ADestination: TIdVec3): Boolean;
begin
  Result := FWander.NewWanderDir(FState, FAas, ADestination);
  if not Result then
  begin
    StopMove(TD3MoveStatus.DestinationUnreachable);
    FBody.SetFlag(SDestinationUnreachable, True);
  end;
end;

function TD3AIMovement.ReachedPos(const APosition: TIdVec3; const ACommand: TD3MoveCommand): Boolean;
var
  LOrigin, LMins, LMaxs: TIdVec3;
begin
  if FState.MoveType = TD3MoveType.Slide then
  begin
    LOrigin := FBody.GetPhysics().GetOrigin;
    Result := (Abs(APosition.X - LOrigin.X) <= D3_SLIDE_SIDE) and
      (Abs(APosition.Y - LOrigin.Y) <= D3_SLIDE_SIDE) and (APosition.Z >= LOrigin.Z - D3_REACHED_BELOW) and
      (APosition.Z <= LOrigin.Z + D3_REACHED_ABOVE);
  end
  else if ACommand in [TD3MoveCommand.ToEnemy, TD3MoveCommand.ToEntity] then
  begin
    LMins := FBody.GetPhysics().GetAbsBoundsMin;
    LMaxs := FBody.GetPhysics().GetAbsBoundsMax;
    Result := (APosition.X + D3_REACHED_EXPAND >= LMins.X) and (APosition.X - D3_REACHED_EXPAND <= LMaxs.X) and
      (APosition.Y + D3_REACHED_EXPAND >= LMins.Y) and (APosition.Y - D3_REACHED_EXPAND <= LMaxs.Y) and
      (APosition.Z + D3_REACHED_EXPAND >= LMins.Z) and (APosition.Z - D3_REACHED_EXPAND <= LMaxs.Z);
  end
  else
  begin
    LOrigin := FBody.GetPhysics().GetOrigin;
    Result := (Abs(APosition.X - LOrigin.X) <= D3_REACHED_SIDE) and
      (Abs(APosition.Y - LOrigin.Y) <= D3_REACHED_SIDE) and (APosition.Z >= LOrigin.Z - D3_REACHED_BELOW) and
      (APosition.Z <= LOrigin.Z + D3_REACHED_ABOVE);
  end;
end;

function TD3AIMovement.PredictMove(const AOrigin, AMove: TIdVec3): Boolean;
var
  LStopEvents: Integer;
  LPath: TD3PredictedPath;
begin
  if FState.MoveType = TD3MoveType.Fly then
    LStopEvents := D3_SE_BLOCKED
  else
    LStopEvents := D3_SE_ENTER_OBSTACLE or D3_SE_BLOCKED or D3_SE_ENTER_LEDGE_AREA;
  PredictPath(AOrigin, AMove, LStopEvents, LPath);
  Result := LPath.EndEvent = 0;
end;

procedure TD3AIMovement.PredictPath(const AOrigin, AVelocity: TIdVec3; const AStopEvents: Integer;
  out APath: TD3PredictedPath);
var
  LEntity: TD3Entity;
begin
  LEntity := nil;
  if Assigned(FBody.GetEntity) then
    LEntity := FBody.GetEntity();
  if not Assigned(LEntity) then
  begin
    // a body that is not an entity has no clip model to move: blocked
    APath := Default(TD3PredictedPath);
    APath.EndPos := AOrigin;
    APath.EndEvent := D3_SE_BLOCKED;
    Exit;
  end;
  FPredictor.PredictPath(LEntity, FAas, AOrigin, AVelocity, D3_PREDICT_MOVE_TIME, D3_PREDICT_MOVE_TIME, AStopEvents,
    APath);
end;

procedure TD3AIMovement.ChangeFlySpeed(const ASpeed: Single);
begin
  if FState.Speed = FFlySpeed then
    FState.Speed := ASpeed;
  FFlySpeed := ASpeed;
end;

procedure TD3AIMovement.SetBlockTime(const ATime: Integer);
begin
  FState.BlockTime := ATime;
end;

function TD3AIMovement.PredictPosition(const AEntity: TD3Entity; const AOrigin, AVelocity: TIdVec3;
  const AMilliseconds: Integer): TIdVec3;
var
  LStopEvents: Integer;
  LPath: TD3PredictedPath;
begin
  if FState.MoveType = TD3MoveType.Fly then
    LStopEvents := D3_SE_BLOCKED
  else
    LStopEvents := D3_SE_BLOCKED or D3_SE_ENTER_LEDGE_AREA;
  FPredictor.PredictPath(AEntity, FAas, AOrigin, AVelocity, AMilliseconds, AMilliseconds, LStopEvents, LPath);
  Result := LPath.EndPos;
end;

function TD3AIMovement.TravelDistance(const AStart, AEnd: TIdVec3): Single;
var
  LFromArea, LToArea, LTravelTime: Integer;
  LReach: TAasReachability;
begin
  if not Assigned(FAas) then
    // no aas, so just take the straight line distance
    Exit(TIdVec2.Create(AEnd.X - AStart.X, AEnd.Y - AStart.Y).LengthFast);

  LFromArea := PointReachableAreaNum(AStart);
  LToArea := PointReachableAreaNum(AEnd);
  if (LFromArea = 0) or (LToArea = 0) then
    // can't seem to get there
    Exit(-1);

  if LFromArea = LToArea then
    // same area, so just take the straight line distance
    Exit(TIdVec2.Create(AEnd.X - AStart.X, AEnd.Y - AStart.Y).LengthFast);

  if not FAas.RouteToGoalArea(LFromArea, AStart, LToArea, TravelFlags, LTravelTime, LReach) then
    Exit(-1);
  Result := LTravelTime;
end;

function TD3AIMovement.PointReachableAreaNum(const APosition: TIdVec3): Integer;
begin
  Result := PointReachableAreaNum(APosition, D3_SEARCH_SCALE);
end;

function TD3AIMovement.PointReachableAreaNum(const APosition: TIdVec3; const ABoundsScale: Single): Integer;
var
  LSize: TIdVec3;
  LBounds: TGeoBounds;
  LAreaFlags: Integer;
begin
  if not Assigned(FAas) then
    Exit(0);
  LSize := FAas.GetSettings.BoundingBoxes[0].Maxs;
  LSize := TIdVec3.Create(LSize.X * ABoundsScale, LSize.Y * ABoundsScale, LSize.Z * ABoundsScale);
  LBounds.Mins := TIdVec3.Create(-LSize.X, -LSize.Y, -LSize.Z);
  LBounds.Maxs := TIdVec3.Create(LSize.X, LSize.Y, D3_SEARCH_HEIGHT);
  LAreaFlags := AREA_REACHABLE_WALK;
  if FState.MoveType = TD3MoveType.Fly then
    LAreaFlags := LAreaFlags or AREA_REACHABLE_FLY;
  Result := FAas.PointReachableAreaNum(APosition, LBounds, LAreaFlags);
end;

function TD3AIMovement.PathToGoal(out APath: TAasPath; const AAreaNum: Integer; const AOrigin: TIdVec3;
  const AGoalAreaNum: Integer; const AGoalOrigin: TIdVec3): Boolean;
var
  LOrigin, LGoal: TIdVec3;
begin
  APath := Default(TAasPath);
  if (not Assigned(FAas)) or (AAreaNum = 0) or (AGoalAreaNum = 0) then
    Exit(False);
  LOrigin := AOrigin;
  FAas.PushPointIntoAreaNum(AAreaNum, LOrigin);
  LGoal := AGoalOrigin;
  FAas.PushPointIntoAreaNum(AGoalAreaNum, LGoal);
  if FState.MoveType = TD3MoveType.Fly then
    Result := FAas.FlyPathToGoal(APath, AAreaNum, LOrigin, AGoalAreaNum, LGoal, TravelFlags)
  else
    Result := FAas.WalkPathToGoal(APath, AAreaNum, LOrigin, AGoalAreaNum, LGoal, TravelFlags);
end;

procedure TD3AIMovement.FaceEntity(const ACommand: TD3MoveCommand; const AEntity: TD3Entity);
begin
  FState.GoalEntity := TD3EntityPtr.Make(FGame, AEntity);
  FState.Destination := FBody.GetPhysics().GetOrigin;
  FState.Command := ACommand;
  FState.Status := TD3MoveStatus.Waiting;
  FState.StartTime := CurrentTime;
  FState.Speed := 0;
  FBody.SetFlag(SMoveDone, True);
  FBody.SetFlag(SForward, False);
  FBody.SetFlag(SDestinationUnreachable, False);
end;

procedure TD3AIMovement.StartMove(const AEntity: TD3Entity; const APosition: TIdVec3);
begin
  if (FState.Command <> TD3MoveCommand.ToEntity) or (FState.GoalEntity.GetEntity(FGame) <> AEntity) then
  begin
    FState.StartTime := CurrentTime;
    FState.GoalEntity := TD3EntityPtr.Make(FGame, AEntity);
    FState.Command := TD3MoveCommand.ToEntity;
  end;
  FState.Destination := APosition;
  FState.GoalEntityOrigin := AEntity.GetPhysics.GetOrigin;
  FState.Status := TD3MoveStatus.Moving;
  FState.Speed := FFlySpeed;
  FBody.SetFlag(SMoveDone, False);
  FBody.SetFlag(SDestinationUnreachable, False);
  FBody.SetFlag(SForward, True);
end;

// the area of the goal and the path to it; false if the goal cannot be reached
function TD3AIMovement.FindPath(var APosition: TIdVec3): Boolean;
var
  LPoint: TIdVec3;
  LOrigin: TIdVec3;
  LPath: TAasPath;
begin
  FState.ToAreaNum := PointReachableAreaNum(APosition);
  LPoint := APosition;
  FAas.PushPointIntoAreaNum(FState.ToAreaNum, LPoint);
  APosition := LPoint;
  LOrigin := FBody.GetPhysics().GetOrigin;
  Result := PathToGoal(LPath, PointReachableAreaNum(LOrigin), LOrigin, FState.ToAreaNum, APosition);
end;

function TD3AIMovement.MoveToEntity(const AEntity: TD3Entity): Boolean;
var
  LPosition: TIdVec3;
begin
  if not Assigned(AEntity) then
  begin
    StopMove(TD3MoveStatus.DestinationNotFound);
    Exit(False);
  end;
  LPosition := AEntity.GetPhysics.GetOrigin;
  if (FState.MoveType <> TD3MoveType.Fly) and ((FState.Command <> TD3MoveCommand.ToEntity) or
    (FState.GoalEntityOrigin.X <> LPosition.X) or (FState.GoalEntityOrigin.Y <> LPosition.Y) or
    (FState.GoalEntityOrigin.Z <> LPosition.Z)) then
    LPosition := FBody.GetFloorPos(AEntity);

  if ReachedPos(LPosition, TD3MoveCommand.ToEntity) then
  begin
    StopMove(TD3MoveStatus.Done);
    Exit(True);
  end;

  FState.ToAreaNum := 0;
  if Assigned(FAas) and not FindPath(LPosition) then
  begin
    FBody.SetFlag(SDestinationUnreachable, True);
    Exit(False);
  end;

  if FState.ToAreaNum = 0 then
  begin
    // only trying to update the position of the entity
    if FState.Command = TD3MoveCommand.ToEntity then
    begin
      if not Assigned(FAas) then
        // keep the move destination up to date for wandering
        FState.Destination := LPosition;
      Exit(False);
    end;
    if not Wander(LPosition) then
      Exit(False);
  end;

  StartMove(AEntity, LPosition);
  Result := True;
end;

function TD3AIMovement.MoveToPosition(const APosition: TIdVec3): Boolean;
var
  LPosition: TIdVec3;
begin
  if ReachedPos(APosition, FState.Command) then
  begin
    StopMove(TD3MoveStatus.Done);
    Exit(True);
  end;

  LPosition := APosition;
  FState.ToAreaNum := 0;
  if Assigned(FAas) and not FindPath(LPosition) then
  begin
    StopMove(TD3MoveStatus.DestinationUnreachable);
    FBody.SetFlag(SDestinationUnreachable, True);
    Exit(False);
  end;
  // without an area the AI looks for a direction to wander to
  if (FState.ToAreaNum = 0) and not Wander(LPosition) then
    Exit(False);

  FState.Destination := LPosition;
  FState.GoalEntity := TD3EntityPtr.Make(FGame, nil);
  FState.Command := TD3MoveCommand.ToPosition;
  FState.Status := TD3MoveStatus.Moving;
  FState.StartTime := CurrentTime;
  FState.Speed := FFlySpeed;
  FBody.SetFlag(SMoveDone, False);
  FBody.SetFlag(SDestinationUnreachable, False);
  FBody.SetFlag(SForward, True);
  Result := True;
end;

// idEntityPtr of an entity of the game; none outside a game
function TD3AIMovement.GoalOf(const AEntity: TObject): TD3EntityPtr;
begin
  if Assigned(FGame) and (AEntity is TD3Entity) then
    Result := TD3EntityPtr.Make(FGame, TD3Entity(AEntity))
  else
    Result := TD3EntityPtr.Make(FGame, nil);
end;

function TD3AIMovement.MoveToEnemy(const AEnemy: TObject; const AReachablePosition, AVisiblePosition: TIdVec3;
  const AEnemyVisible: Boolean): Boolean;
var
  LPosition: TIdVec3;
begin
  if ReachedPos(AReachablePosition, TD3MoveCommand.ToEnemy) then
  begin
    if (not ReachedPos(AVisiblePosition, TD3MoveCommand.ToEnemy)) or (not AEnemyVisible) then
    begin
      StopMove(TD3MoveStatus.DestinationUnreachable);
      FBody.SetFlag(SDestinationUnreachable, True);
      Exit(False);
    end;
    StopMove(TD3MoveStatus.Done);
    Exit(True);
  end;

  LPosition := AReachablePosition;
  FState.ToAreaNum := 0;
  if Assigned(FAas) and not FindPath(LPosition) then
  begin
    FBody.SetFlag(SDestinationUnreachable, True);
    Exit(False);
  end;

  if FState.ToAreaNum = 0 then
  begin
    // if only trying to update the enemy position
    if FState.Command = TD3MoveCommand.ToEnemy then
    begin
      if not Assigned(FAas) then
        // keep the move destination up to date for wandering
        FState.Destination := LPosition;
      Exit(False);
    end;
    if not Wander(LPosition) then
      Exit(False);
  end;

  if FState.Command <> TD3MoveCommand.ToEnemy then
  begin
    FState.Command := TD3MoveCommand.ToEnemy;
    FState.StartTime := CurrentTime;
  end;
  FState.Destination := LPosition;
  FState.GoalEntity := GoalOf(AEnemy);
  FState.Speed := FFlySpeed;
  FState.Status := TD3MoveStatus.Moving;
  FBody.SetFlag(SMoveDone, False);
  FBody.SetFlag(SDestinationUnreachable, False);
  FBody.SetFlag(SForward, True);
  Result := True;
end;

// the nearest area the finder accepts; without one the move stops there
function TD3AIMovement.FindGoal(const AEntity: TObject; const AEntityBounds: TGeoBounds;
  const ATargetPosition: TIdVec3; const AFinder: IAasAreaCallback; out AGoal: TAasGoal): Boolean;
var
  LOrigin: TIdVec3;
  LObstacles: array[0..0] of TAasObstacle;
begin
  Result := False;
  if Assigned(FAas) and Assigned(AEntity) then
  begin
    LOrigin := FBody.GetPhysics().GetOrigin;
    // consider the entity the monster is getting close to, or hides from, as an obstacle (FindNearestGoal may not
    // fill the expanded bounds: they start at zero)
    LObstacles[0] := Default(TAasObstacle);
    LObstacles[0].AbsBounds := AEntityBounds;
    Result := FAas.FindNearestGoal(AGoal, PointReachableAreaNum(LOrigin), LOrigin, ATargetPosition, TravelFlags,
      LObstacles, AFinder);
  end;
  if not Result then
  begin
    StopMove(TD3MoveStatus.DestinationUnreachable);
    FBody.SetFlag(SDestinationUnreachable, True);
  end;
end;

procedure TD3AIMovement.StartGoalMove(const ACommand: TD3MoveCommand; const AEntity: TObject; const AGoal: TAasGoal);
begin
  FState.Destination := AGoal.Origin;
  FState.ToAreaNum := AGoal.AreaNum;
  FState.GoalEntity := GoalOf(AEntity);
  FState.Command := ACommand;
  FState.Status := TD3MoveStatus.Moving;
  FState.StartTime := CurrentTime;
  FState.Speed := FFlySpeed;
  FBody.SetFlag(SMoveDone, False);
  FBody.SetFlag(SDestinationUnreachable, False);
  FBody.SetFlag(SForward, True);
end;

function TD3AIMovement.MoveToAttackPosition(const AEntity: TObject; const AEntityBounds: TGeoBounds;
  const AAnim: Integer; const ATargetPosition: TIdVec3; const AFinder: IAasAreaCallback): Boolean;
var
  LGoal: TAasGoal;
begin
  if not FindGoal(AEntity, AEntityBounds, ATargetPosition, AFinder, LGoal) then
    Exit(False);
  StartGoalMove(TD3MoveCommand.ToAttackPosition, AEntity, LGoal);
  FState.Anim := AAnim;
  Result := True;
end;

function TD3AIMovement.MoveToCover(const AEntity: TObject; const AEntityBounds: TGeoBounds;
  const AHideFromPosition: TIdVec3; const AFinder: IAasAreaCallback): Boolean;
var
  LGoal: TAasGoal;
begin
  if not FindGoal(AEntity, AEntityBounds, AHideFromPosition, AFinder, LGoal) then
    Exit(False);
  if ReachedPos(LGoal.Origin, FState.Command) then
    // already in the best hiding place
    StopMove(TD3MoveStatus.Done)
  else
    StartGoalMove(TD3MoveCommand.ToCover, AEntity, LGoal);
  Result := True;
end;

function TD3AIMovement.MoveOutOfRange(const AEntity: TObject; const AEntityBounds: TGeoBounds;
  const ATargetPosition: TIdVec3; const ARange: Single; const AFinder: IAasAreaCallback): Boolean;
var
  LGoal: TAasGoal;
begin
  if not FindGoal(AEntity, AEntityBounds, ATargetPosition, AFinder, LGoal) then
    Exit(False);
  if ReachedPos(LGoal.Origin, FState.Command) then
    StopMove(TD3MoveStatus.Done)
  else
  begin
    StartGoalMove(TD3MoveCommand.OutOfRange, AEntity, LGoal);
    FState.Range := ARange;
  end;
  Result := True;
end;

function TD3AIMovement.DirectMoveToPosition(const APosition: TIdVec3): Boolean;
var
  LBody: ID3BodyVelocity;
  LDirection: TIdVec3;
begin
  Result := True;
  if ReachedPos(APosition, FState.Command) then
  begin
    StopMove(TD3MoveStatus.Done);
    Exit;
  end;
  FState.Destination := APosition;
  FState.GoalEntity := GoalOf(nil);
  FState.Command := TD3MoveCommand.ToPositionDirect;
  FState.Status := TD3MoveStatus.Moving;
  FState.StartTime := CurrentTime;
  FState.Speed := FFlySpeed;
  FBody.SetFlag(SMoveDone, False);
  FBody.SetFlag(SDestinationUnreachable, False);
  FBody.SetFlag(SForward, True);
  if (FState.MoveType = TD3MoveType.Fly) and Supports(FBody.GetPhysics(), ID3BodyVelocity, LBody) then
  begin
    LDirection := APosition - FBody.GetPhysics().GetOrigin;
    LDirection.Normalize;
    LBody.SetBodyLinearVelocity(LDirection * FFlySpeed, 0);
  end;
end;

function TD3AIMovement.MoveToEnemyHeight(const AEnemy: TObject; const AEyeHeight: Single): Boolean;
begin
  if (not Assigned(AEnemy)) or (FState.MoveType <> TD3MoveType.Fly) then
  begin
    StopMove(TD3MoveStatus.DestinationNotFound);
    Exit(False);
  end;
  FState.Destination.Z := AEyeHeight + FFlyOffset;
  FState.GoalEntity := GoalOf(AEnemy);
  FState.Command := TD3MoveCommand.ToEnemyHeight;
  FState.Status := TD3MoveStatus.Moving;
  FState.StartTime := CurrentTime;
  FState.Speed := 0;
  FBody.SetFlag(SMoveDone, False);
  FBody.SetFlag(SDestinationUnreachable, False);
  FBody.SetFlag(SForward, False);
  Result := True;
end;

procedure TD3AIMovement.SlideToPosition(const APosition: TIdVec3; const ASeconds: Single);
begin
  StopMove(TD3MoveStatus.Done);
  FState.Destination := APosition;
  FState.GoalEntity := GoalOf(nil);
  FState.Command := TD3MoveCommand.SlideToPosition;
  FState.Status := TD3MoveStatus.Moving;
  FState.StartTime := CurrentTime;
  // SEC2MS: idMath::FtoiFast rounds to the nearest
  FState.Duration := TD3PhysicsTime.SnapToFrame(Round(ASeconds * D3_SEC2MS));
  FBody.SetFlag(SMoveDone, False);
  FBody.SetFlag(SDestinationUnreachable, False);
  FBody.SetFlag(SForward, False);
  if FState.Duration <= 0 then
    Exit;
  FState.MoveDir := (APosition - FBody.GetPhysics().GetOrigin) * (1.0 / (FState.Duration * D3_MS2SEC));
  if FState.MoveType <> TD3MoveType.Fly then
    FState.MoveDir.Z := 0;
  FState.Speed := FState.MoveDir.LengthFast;
end;

function TD3AIMovement.SlideDelta(const AOrigin: TIdVec3): TIdVec3;
var
  LTimeLeft: Integer;
begin
  LTimeLeft := FState.StartTime + FState.Duration - CurrentTime;
  Result := FState.Destination - AOrigin;
  if LTimeLeft > 0 then
    Result := Result - FState.MoveDir * (LTimeLeft * D3_MS2SEC)
  else
    StopMove(TD3MoveStatus.Done);
  Result.Z := 0;
end;

procedure TD3AIMovement.SetEnemyDestination(const ADestination: TIdVec3);
begin
  FState.Destination := ADestination;
end;

procedure TD3AIMovement.SetEnemyDestination(const ADestination: TIdVec3; const AToAreaNum: Integer);
begin
  FState.ToAreaNum := AToAreaNum;
  FState.Destination := ADestination;
end;

procedure TD3AIMovement.RaiseEnemyDestination(const AEyeOffset: Single);
var
  LRise: TIdVec3;
  LPath: TD3PredictedPath;
begin
  LRise := TIdVec3.Create(0, 0, AEyeOffset + FFlyOffset);
  PredictPath(FState.Destination, LRise, D3_SE_BLOCKED, LPath);
  FState.Destination := LPath.EndPos;
  FState.ToAreaNum := PointReachableAreaNum(FState.Destination, D3_RAISED_SEARCH_SCALE);
end;

// the point 256 units in front of the AI (viewAxis[ 0 ] * 256)
function TD3AIMovement.AheadOf(const AOrigin: TIdVec3): TIdVec3;
var
  LRadians: Single;
begin
  LRadians := 0;
  if Assigned(FBody.GetCurrentYaw) then
    LRadians := FBody.GetCurrentYaw() * ID_DEG2RAD;
  Result := AOrigin + TIdVec3.Create(TIdMath.Cos(LRadians), TIdMath.Sin(LRadians), 0) * D3_WANDER_AHEAD;
end;

function TD3AIMovement.WanderAround: Boolean;
begin
  StopMove(TD3MoveStatus.Done);
  FState.Destination := AheadOf(FBody.GetPhysics().GetOrigin);
  if not Wander(FState.Destination) then
    Exit(False);
  FState.Command := TD3MoveCommand.Wander;
  FState.Status := TD3MoveStatus.Moving;
  FState.StartTime := CurrentTime;
  FState.Speed := FFlySpeed;
  FBody.SetFlag(SMoveDone, False);
  FBody.SetFlag(SForward, True);
  Result := True;
end;

// the path to the goal; false if the way is not known and the AI has to feel it
function TD3AIMovement.FollowPath(const AOrigin: TIdVec3; out ASeekPosition: TIdVec3): Boolean;
var
  LPath: TAasPath;
begin
  Result := False;
  if not (Assigned(FAas) and (FState.ToAreaNum <> 0)) then
    Exit;
  if PathToGoal(LPath, PointReachableAreaNum(AOrigin), AOrigin, FState.ToAreaNum, FState.Destination) then
  begin
    ASeekPosition := LPath.MoveGoal;
    FState.NextWanderTime := 0;
    Result := True;
  end
  else
    FBody.SetFlag(SDestinationUnreachable, True);
end;

function TD3AIMovement.GetMovePos(out ASeekPosition: TIdVec3): Boolean;
var
  LOrigin: TIdVec3;
begin
  LOrigin := FBody.GetPhysics().GetOrigin;
  ASeekPosition := LOrigin;
  case FState.Command of
    TD3MoveCommand.None, TD3MoveCommand.FaceEnemy, TD3MoveCommand.FaceEntity:
      begin
        ASeekPosition := FState.Destination;
        Exit(False);
      end;
    TD3MoveCommand.ToPositionDirect:
      begin
        ASeekPosition := FState.Destination;
        if ReachedPos(FState.Destination, FState.Command) then
          StopMove(TD3MoveStatus.Done);
        Exit(False);
      end;
    TD3MoveCommand.SlideToPosition:
      Exit(False);
  end;

  if FState.Command = TD3MoveCommand.ToEntity then
    MoveToEntity(FState.GoalEntity.GetEntity(FGame));

  FState.Status := TD3MoveStatus.Moving;
  Result := False;
  if CurrentTime > FState.BlockTime then
  begin
    if FState.Command = TD3MoveCommand.Wander then
      FState.Destination := AheadOf(LOrigin)
    else if ReachedPos(FState.Destination, FState.Command) then
    begin
      StopMove(TD3MoveStatus.Done);
      ASeekPosition := LOrigin;
      Exit(False);
    end;
    Result := FollowPath(LOrigin, ASeekPosition);
  end;

  if Result then
  begin
    FBody.SetFlag(SDestinationUnreachable, False);
    Exit;
  end;

  // feel the way: keep the direction until it is time to choose another or it is blocked
  if (CurrentTime <= FState.NextWanderTime) and FWander.StepDirection(FState, FAas, FState.WanderYaw) then
    Result := True
  else
    Result := FWander.NewWanderDir(FState, FAas, FState.Destination);
  if not Result then
  begin
    StopMove(TD3MoveStatus.DestinationUnreachable);
    FBody.SetFlag(SDestinationUnreachable, True);
    ASeekPosition := LOrigin;
    Exit;
  end;
  ASeekPosition := LOrigin + FState.MoveDir * D3_WANDER_SEEK;
end;

procedure TD3AIMovement.SaveTo(const ASave: ID3SaveGame);

  procedure SaveState(const AState: TD3MoveState);
  begin
    ASave.WriteInt(Ord(AState.Command));
    ASave.WriteInt(Ord(AState.Status));
    ASave.WriteVec3(AState.Destination);
    ASave.WriteInt(AState.GoalEntity.Value);
    ASave.WriteVec3(AState.GoalEntityOrigin);
    ASave.WriteInt(AState.ToAreaNum);
    ASave.WriteInt(AState.StartTime);
    ASave.WriteInt(AState.Duration);
    ASave.WriteFloat(AState.Speed);
    ASave.WriteFloat(AState.Range);
    ASave.WriteInt(AState.BlockTime);
    ASave.WriteInt(Ord(AState.MoveType));
    ASave.WriteInt(AState.Obstacle.Value);
    ASave.WriteFloat(AState.WanderYaw);
    ASave.WriteInt(AState.NextWanderTime);
    ASave.WriteVec3(AState.MoveDir);
    ASave.WriteInt(AState.Anim);
  end;

begin
  SaveState(FState);
  SaveState(FSavedState);
  ASave.WriteFloat(FFlySpeed);
  ASave.WriteInt(FFlyOffset);
end;

procedure TD3AIMovement.RestoreFrom(const ARestore: ID3RestoreGame);

  function ReadEnum(const ALow, AHigh: Integer): Integer;
  begin
    Result := ARestore.ReadInt;
    if (Result < ALow) or (Result > AHigh) then
      ARestore.Error(AnsiString(Format(SSaveMoveValue, [Result])));
  end;

  procedure RestoreState(var AState: TD3MoveState);
  begin
    AState.Command := TD3MoveCommand(ReadEnum(Ord(Low(TD3MoveCommand)), Ord(High(TD3MoveCommand))));
    AState.Status := TD3MoveStatus(ReadEnum(Ord(Low(TD3MoveStatus)), Ord(High(TD3MoveStatus))));
    AState.Destination := ARestore.ReadVec3;
    AState.GoalEntity := TD3EntityPtr.FromValue(ARestore.ReadInt);
    AState.GoalEntityOrigin := ARestore.ReadVec3;
    AState.ToAreaNum := ARestore.ReadInt;
    AState.StartTime := ARestore.ReadInt;
    AState.Duration := ARestore.ReadInt;
    AState.Speed := ARestore.ReadFloat;
    AState.Range := ARestore.ReadFloat;
    AState.BlockTime := ARestore.ReadInt;
    AState.MoveType := TD3MoveType(ReadEnum(Ord(Low(TD3MoveType)), Ord(High(TD3MoveType))));
    AState.Obstacle := TD3EntityPtr.FromValue(ARestore.ReadInt);
    AState.WanderYaw := ARestore.ReadFloat;
    AState.NextWanderTime := ARestore.ReadInt;
    AState.MoveDir := ARestore.ReadVec3;
    AState.Anim := ARestore.ReadInt;
  end;

begin
  RestoreState(FState);
  RestoreState(FSavedState);
  FFlySpeed := ARestore.ReadFloat;
  FFlyOffset := ARestore.ReadInt;
end;

end.
