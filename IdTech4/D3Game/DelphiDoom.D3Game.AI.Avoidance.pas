{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - how an AI goes around what is in its way  }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp, CheckObstacleAvoidance.       }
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
unit DelphiDoom.D3Game.AI.Avoidance;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Aas.D3.Intf,
  DelphiDoom.Aas.D3.Avoid.Types, DelphiDoom.Aas.D3.Avoid.Intf, DelphiDoom.Aas.D3.Avoid.PathFinder,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI.Movement, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAI::CheckObstacleAvoidance: looks for a path around the obstacles to the point where the AI is heading,
  ///   writes <c>AI_OBSTACLE_IN_PATH</c>, <c>move.obstacle</c> and the status of a blocked move, and says where to
  ///   turn. Entities that the AI could push (<c>KickObstacles</c>) are not moved.
  /// </summary>
  TD3AIAvoidance = class
  strict private
    FGame: ID3EntityGame;
    FMovement: TD3AIMovement;
    FSetFlag: TProc<AnsiString, Boolean>;
    FFinder: TAvoidPathFinder;
    FFailed: Boolean;
    function EntityOf(const AObstacleId: Integer): TD3Entity;
    function TouchedBy(const ABody: IAvoidBody; const AEntity: TD3Entity): Boolean;
    function BlockingEntity(const ABody: IAvoidBody; const APath: TAvoidPath): TD3Entity;
    function PastPushedGoal(const ABody: IAvoidBody; const APath: TAvoidPath; const AGoal: TIdVec3): TD3Entity;
    procedure ReportFailure(const AText: string);
  public
    /// <summary>The avoidance of one AI</summary>
    /// <param name="AGame">the game; not owned</param>
    /// <param name="AMovement">the move state of the AI; not owned</param>
    /// <param name="ASetFlag">writes a flag of the script object</param>
    /// <param name="ANavigator">the navigation of the AI; nil makes every path free</param>
    constructor Create(const AGame: ID3EntityGame; const AMovement: TD3AIMovement;
      const ASetFlag: TProc<AnsiString, Boolean>; const ANavigator: IAasNavigator);
    /// <summary>Frees the path finder</summary>
    destructor Destroy; override;
    /// <summary>
    ///   Where to turn to reach the goal: a point around the obstacles, or the obstacle that is in the way. A search
    ///   that cannot go on (the original loops forever or reads outside its arrays) warns once and gives the goal
    /// </summary>
    function Check(const ABody: IAvoidBody; const AGoal: TIdVec3): TIdVec3;
    /// <summary>What <c>Check</c> does with the answer of the search</summary>
    /// <param name="AFound">there is a path all the way to the goal</param>
    function Apply(const ABody: IAvoidBody; const AFound: Boolean; const APath: TAvoidPath;
      const AGoal: TIdVec3): TIdVec3;
    /// <summary>The part of idAI::Save of the avoidance (T33): whether the last search failed</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The same part of idAI::Restore</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.AI.Move.Types,
  DelphiDoom.D3Game.AI.AvoidBody, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.Types;

const
  SObstacleInPath = 'AI_OBSTACLE_IN_PATH';
  SAvoidanceFailed = 'idAI: the obstacle avoidance cannot go on: %s';
  // how near the obstacle has to be to block the AI
  D3_BLOCK_EXPAND: Single = 2.0;

constructor TD3AIAvoidance.Create(const AGame: ID3EntityGame; const AMovement: TD3AIMovement;
  const ASetFlag: TProc<AnsiString, Boolean>; const ANavigator: IAasNavigator);
begin
  inherited Create;
  FGame := AGame;
  FMovement := AMovement;
  FSetFlag := ASetFlag;
  FFinder := TAvoidPathFinder.Create(ANavigator);
end;

destructor TD3AIAvoidance.Destroy;
begin
  FreeAndNil(FFinder);
  inherited Destroy;
end;

procedure TD3AIAvoidance.ReportFailure(const AText: string);
begin
  if FFailed then
    Exit;
  FFailed := True;
  FGame.Warning(AnsiString(Format(SAvoidanceFailed, [AText])));
end;

function TD3AIAvoidance.Check(const ABody: IAvoidBody; const AGoal: TIdVec3): TIdVec3;
var
  LPath: TAvoidPath;
  LFound: Boolean;
begin
  FSetFlag(SObstacleInPath, False);
  try
    LFound := FFinder.FindPathAroundObstacles(ABody, ABody.GetOrigin, TD3ClipConvert.ToGeo(AGoal), LPath);
  except
    on LError: EAasAvoidException do
    begin
      ReportFailure(LError.Message);
      Exit(AGoal);
    end;
  end;
  Result := Apply(ABody, LFound, LPath, AGoal);
end;

function TD3AIAvoidance.EntityOf(const AObstacleId: Integer): TD3Entity;
var
  LNumber: Integer;
begin
  Result := nil;
  LNumber := TD3AvoidBody.EntityNumberOf(AObstacleId);
  if (LNumber >= 0) and (LNumber < D3_MAX_GENTITIES) then
    Result := FGame.GetEntityByNumber(LNumber);
end;

function TD3AIAvoidance.TouchedBy(const ABody: IAvoidBody; const AEntity: TD3Entity): Boolean;
var
  LBounds: TGeoBounds;
begin
  if not Assigned(AEntity) then
    Exit(False);
  LBounds.Mins := TD3ClipConvert.ToGeo(AEntity.GetPhysics.GetAbsBoundsMin);
  LBounds.Maxs := TD3ClipConvert.ToGeo(AEntity.GetPhysics.GetAbsBoundsMax);
  Result := ABody.GetAbsBounds.Expand(D3_BLOCK_EXPAND).IntersectsBounds(LBounds);
end;

// there is no way around: the obstacle that the AI touches, or the wall
function TD3AIAvoidance.BlockingEntity(const ABody: IAvoidBody; const APath: TAvoidPath): TD3Entity;
var
  LId: Integer;
begin
  Result := nil;
  LId := APath.FirstObstacle;
  if LId = AVOID_NO_ENTITY then
    LId := APath.StartPosObstacle;
  if LId = AVOID_NO_ENTITY then
  begin
    FMovement.SetStatus(TD3MoveStatus.BlockedByWall);
    Exit;
  end;
  FSetFlag(SObstacleInPath, True);
  if TouchedBy(ABody, EntityOf(LId)) then
    Result := EntityOf(LId);
end;

// the goal is inside an obstacle: it blocks once the AI is past where the goal was pushed out of it
function TD3AIAvoidance.PastPushedGoal(const ABody: IAvoidBody; const APath: TAvoidPath;
  const AGoal: TIdVec3): TD3Entity;
var
  LOrigin, LDirection: TIdVec3;
begin
  Result := nil;
  FSetFlag(SObstacleInPath, True);
  LOrigin := TD3ClipConvert.ToId(ABody.GetOrigin);
  LDirection := AGoal - LOrigin;
  LDirection.Normalize;
  if (TD3ClipConvert.ToId(APath.SeekPos) - LOrigin) * LDirection < 1.0 then
    Result := EntityOf(APath.SeekPosObstacle);
end;

function TD3AIAvoidance.Apply(const ABody: IAvoidBody; const AFound: Boolean; const APath: TAvoidPath;
  const AGoal: TIdVec3): TIdVec3;
var
  LObstacle: TD3Entity;
begin
  LObstacle := nil;
  if not AFound then
    LObstacle := BlockingEntity(ABody, APath)
  else if APath.SeekPosObstacle <> AVOID_NO_ENTITY then
    LObstacle := PastPushedGoal(ABody, APath, AGoal);
  FMovement.SetObstacle(LObstacle);
  if not Assigned(LObstacle) then
    Exit(TD3ClipConvert.ToId(APath.SeekPos));

  if (LObstacle is TD3Actor) or LObstacle.IsPlayer then
    FMovement.SetStatus(TD3MoveStatus.BlockedByMonster)
  else
    FMovement.SetStatus(TD3MoveStatus.BlockedByObject);
  Result := LObstacle.GetPhysics.GetOrigin;
end;

procedure TD3AIAvoidance.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteBool(FFailed);
end;

procedure TD3AIAvoidance.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FFailed := ARestore.ReadBool;
end;

end.
