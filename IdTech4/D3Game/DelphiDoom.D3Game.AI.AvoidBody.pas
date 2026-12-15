{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - an AI as the obstacle avoidance sees it   }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_pathing.cpp, the part of           }
{  GetObstacles that reads the physics of the walker and chooses the           }
{  obstacles by their entities.                                                }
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
unit DelphiDoom.D3Game.AI.AvoidBody;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Aas.D3.Avoid.Types,
  DelphiDoom.Aas.D3.Avoid.Intf, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Physics.Monster;

type
  /// <summary>
  ///   The body of a walking AI and the obstacles around it. An obstacle is the trace model of another living actor
  ///   (a player too) that does not move the same way as the AI, or of a moveable. The AI has no enemy here, so
  ///   none is ignored for it. The id of an obstacle is the number of its entity plus one: entity 0 is a player and
  ///   the id 0 means a wall.
  /// </summary>
  TD3AvoidBody = class(TInterfacedObject, IAvoidBody)
  strict private
    FClip: TD3Clip;
    FSelf: TD3Entity;
    FPhysics: TD3PhysicsMonster;
    FModels: TList<TD3ClipModel>;
    function IsObstacle(const AEntity: TD3Entity): Boolean;
    function MovesAlong(const AEntity: TD3Entity): Boolean;
  public
    /// <summary>A body over the clip of the game; nothing is owned</summary>
    /// <param name="ASelf">the AI, which is never its own obstacle</param>
    constructor Create(const AClip: TD3Clip; const ASelf: TD3Entity; const APhysics: TD3PhysicsMonster);
    /// <summary>Frees the list of the queries</summary>
    destructor Destroy; override;
    /// <summary>The id of the obstacle that an entity is</summary>
    class function ObstacleId(const AEntityNumber: Integer): Integer; static;
    /// <summary>The number of the entity of an obstacle; -1 for a wall (<c>AVOID_NO_ENTITY</c>)</summary>
    class function EntityNumberOf(const AObstacleId: Integer): Integer; static;
    /// <summary>The box of the clip model in its own space</summary>
    function GetBounds: TGeoBounds;
    /// <summary>The box of the clip model in the world</summary>
    function GetAbsBounds: TGeoBounds;
    /// <summary>The direction of the gravity, zero without it</summary>
    function GetGravityNormal: TGeoVec3;
    /// <summary>The position</summary>
    function GetOrigin: TGeoVec3;
    /// <summary>The velocity of the last move</summary>
    function GetLinearVelocity: TGeoVec3;
    /// <summary>The obstacles that the clip finds in the bounds, in the order of its walk</summary>
    function ObstaclesTouchingBounds(const ABounds: TGeoBounds): TArray<TAvoidClipModel>;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.Moveable;

const
  // the square of the speed of 10 units per second above which an actor is moving
  D3_MOVING_SPEED_SQUARED: Single = 100.0;

constructor TD3AvoidBody.Create(const AClip: TD3Clip; const ASelf: TD3Entity; const APhysics: TD3PhysicsMonster);
begin
  inherited Create;
  FClip := AClip;
  FSelf := ASelf;
  FPhysics := APhysics;
  FModels := TList<TD3ClipModel>.Create;
end;

destructor TD3AvoidBody.Destroy;
begin
  FreeAndNil(FModels);
  inherited Destroy;
end;

class function TD3AvoidBody.ObstacleId(const AEntityNumber: Integer): Integer;
begin
  Result := AEntityNumber + 1;
end;

class function TD3AvoidBody.EntityNumberOf(const AObstacleId: Integer): Integer;
begin
  Result := AObstacleId - 1;
end;

function TD3AvoidBody.GetBounds: TGeoBounds;
begin
  Result := FPhysics.GetClipModel.Bounds;
end;

function TD3AvoidBody.GetAbsBounds: TGeoBounds;
begin
  Result := FPhysics.GetClipModel.AbsBounds;
end;

function TD3AvoidBody.GetGravityNormal: TGeoVec3;
begin
  Result := TD3ClipConvert.ToGeo(FPhysics.GetGravityNormal);
end;

function TD3AvoidBody.GetOrigin: TGeoVec3;
begin
  Result := TD3ClipConvert.ToGeo(FPhysics.GetOrigin);
end;

function TD3AvoidBody.GetLinearVelocity: TGeoVec3;
begin
  Result := TD3ClipConvert.ToGeo(FPhysics.GetLinearVelocity);
end;

// an actor that goes about the same way as the AI is not in its way
function TD3AvoidBody.MovesAlong(const AEntity: TD3Entity): Boolean;
var
  LMoving: ID3LinearVelocity;
  LOther, LOwn: TIdVec3;
begin
  if not Supports(AEntity.GetPhysics, ID3LinearVelocity, LMoving) then
    Exit(False);
  LOther := LMoving.GetLinearVelocity;
  LOwn := FPhysics.GetLinearVelocity;
  Result := (LOther.LengthSqr > D3_MOVING_SPEED_SQUARED) and (LOwn.LengthSqr > D3_MOVING_SPEED_SQUARED) and
    (LOther * LOwn > 0);
end;

function TD3AvoidBody.IsObstacle(const AEntity: TD3Entity): Boolean;
begin
  // idPlayer is an idActor in the original
  if (AEntity is TD3Actor) or AEntity.IsPlayer then
    Result := (AEntity <> FSelf) and (AEntity.Health > 0) and not MovesAlong(AEntity)
  else
    Result := AEntity is TD3Moveable;
end;

function TD3AvoidBody.ObstaclesTouchingBounds(const ABounds: TGeoBounds): TArray<TAvoidClipModel>;
var
  LModel: TD3ClipModel;
  LEntity: TD3Entity;
  LObstacle: TAvoidClipModel;
  LCount: Integer;
begin
  FClip.ClipModelsTouchingBounds(ABounds, FPhysics.GetClipMask, FModels, D3_MAX_GENTITIES);
  SetLength(Result, FModels.Count);
  LCount := 0;
  for LModel in FModels do
  begin
    if not (LModel.IsTraceModel and (LModel.Entity is TD3Entity)) then
      Continue;
    LEntity := TD3Entity(LModel.Entity);
    if not IsObstacle(LEntity) then
      Continue;
    LObstacle.EntityId := ObstacleId(LEntity.EntityNumber);
    LObstacle.Bounds := LModel.Bounds;
    LObstacle.AbsBounds := LModel.AbsBounds;
    LObstacle.Origin := LModel.Origin;
    LObstacle.Axis := LModel.Axis;
    Result[LCount] := LObstacle;
    Inc(LCount);
  end;
  SetLength(Result, LCount);
end;

end.
