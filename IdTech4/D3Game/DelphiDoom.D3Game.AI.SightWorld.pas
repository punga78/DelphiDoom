{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the game as the senses of the AIs see it  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp (idEntity::GetFloorPos) and   }
{  game\Game_local.cpp (gameLocal.entities of the clients, activeEntities,     }
{  InPlayerPVS) and game\ai\AI_events.cpp (the PVS between two entities of     }
{  idAI::Event_FindEnemyAI). The noclip of the player and the ladders are not  }
{  ported.                                                                     }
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
unit DelphiDoom.D3Game.AI.SightWorld;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Missile.Intf,
  DelphiDoom.D3Game.AI.Sight.Intf, DelphiDoom.D3Game.EnemyList.Intf;

type
  /// <summary>
  ///   The senses of the AIs in a game. The player is an actor of team and rank of its spawn arguments (0 by
  ///   default) with the eyes of its view; the only client is the local player. Without the PVS of the map
  ///   (<c>g_dormancy 0</c>) every entity is in the PVS of the player; the PVS between two entities is the one of the
  ///   AIs (<c>ID3MapPvs</c> on the game; without it, or in a map without areas, they always share a view). The
  ///   enemy lists are those of the game (<c>ID3EnemyLists</c> on the game; none without).
  /// </summary>
  TD3GameSightWorld = class(TInterfacedObject, ID3SightWorld, ID3EnemyLists)
  strict private
    FGame: ID3EntityGame;
    FWorld: ID3EntityWorld;
    FShots: ID3ShotWorld;
    FLists: ID3EnemyLists;
  public
    /// <summary>The senses in a game; both must be given</summary>
    constructor Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld);
    /// <inheritdoc/>
    function GetTime: Integer;
    /// <inheritdoc/>
    function TracePoint(const AStart, AEnd: TIdVec3; const AContentMask: Integer;
      const APassEntity: TObject): TD3ShotTrace;
    /// <inheritdoc/>
    function Describe(const AEntity: TObject): TD3SightActor;
    /// <inheritdoc/>
    function GetClients: TArray<TObject>;
    /// <inheritdoc/>
    function GetActiveEntities: TArray<TObject>;
    /// <inheritdoc/>
    function InPlayerPVS(const AEntity: TObject): Boolean;
    /// <inheritdoc/>
    function InPVSOf(const AFrom, ATo: TObject): Boolean;
    /// <inheritdoc/>
    function GetFloorPos(const AEntity: TObject; const AMaxDistance: Single; out AFloorPos: TIdVec3): Boolean;
    /// <inheritdoc/>
    function OnLadder(const AEntity: TObject): Boolean;
    /// <inheritdoc/>
    function TrackEntity(const AEntity: TObject): Integer;
    /// <inheritdoc/>
    function ResolveEntity(const AReference: Integer): TObject;
    /// <summary>The alert of the game (ID3AIAlerts); nothing in a game without it</summary>
    procedure AlertAI(const AEntity: TObject);
    /// <inheritdoc/>
    function GetAlertEntity: TObject;
    /// <summary>The enemy lists of the game; nil (the interface is not given) for a game without them</summary>
    property Lists: ID3EnemyLists read FLists implements ID3EnemyLists;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Dormancy.Intf, DelphiDoom.D3Game.MapPvs.Intf,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.ShotWorld,
  DelphiDoom.D3Game.Actor.Eyes, DelphiDoom.D3Game.AIAlert, DelphiDoom.D3Game.AIAlert.Intf;

const
  STeamKey = 'team';
  SRankKey = 'rank';

procedure TD3GameSightWorld.AlertAI(const AEntity: TObject);
begin
  if AEntity is TD3Entity then
    TD3AIAlert.Notify(FGame, TD3Entity(AEntity));
end;

function TD3GameSightWorld.GetAlertEntity: TObject;
var
  LAlerts: ID3AIAlerts;
begin
  Result := nil;
  if Supports(FGame, ID3AIAlerts, LAlerts) then
    Result := LAlerts.GetAlertEntity;
end;

constructor TD3GameSightWorld.Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  FGame := AGame;
  FWorld := AWorld;
  FShots := TD3GameShotWorld.Create(AGame, AWorld);
  if not Supports(AGame, ID3EnemyLists, FLists) then
    FLists := nil;
end;

function TD3GameSightWorld.GetTime: Integer;
begin
  Result := FGame.GetTime;
end;

function TD3GameSightWorld.TracePoint(const AStart, AEnd: TIdVec3; const AContentMask: Integer;
  const APassEntity: TObject): TD3ShotTrace;
begin
  Result := FShots.Translation(AStart, AEnd, nil, TIdMat3.Identity, AContentMask, APassEntity);
end;

function TD3GameSightWorld.Describe(const AEntity: TObject): TD3SightActor;
var
  LEntity: TD3Entity;
begin
  Result := Default(TD3SightActor);
  Result.Entity := AEntity;
  if not (AEntity is TD3Entity) then
    Exit;
  LEntity := TD3Entity(AEntity);
  Result.Hidden := LEntity.IsHidden;
  Result.Dormant := LEntity.IsDormant;
  Result.Health := LEntity.Health;
  Result.NoTarget := LEntity.NoTarget;
  Result.Origin := LEntity.GetPhysics.GetOrigin;
  Result.EyePosition := Result.Origin;
  if LEntity is TD3Actor then
  begin
    Result.IsActor := True;
    Result.Team := TD3Actor(LEntity).Team;
    Result.Rank := TD3Actor(LEntity).Rank;
  end
  else if LEntity is TD3Player then
  begin
    // idPlayer is an idActor: idActor::Spawn reads its team and rank
    Result.IsActor := True;
    Result.IsPlayer := True;
    Result.Team := LEntity.SpawnArgs.GetInt(STeamKey, '0');
    Result.Rank := LEntity.SpawnArgs.GetInt(SRankKey, '0');
  end
  else
    Exit;
  Result.EyeOffset := TD3ActorEyes.EyeOffset(LEntity);
  Result.EyePosition := Result.Origin + Result.EyeOffset;
end;

function TD3GameSightWorld.GetClients: TArray<TObject>;
var
  LPlayer: TD3Entity;
begin
  // gameLocal.numClients is 1 in a game of one player: the local one
  Result := nil;
  LPlayer := FGame.GetLocalPlayer;
  if Assigned(LPlayer) then
    Result := [LPlayer];
end;

function TD3GameSightWorld.GetActiveEntities: TArray<TObject>;
var
  LEntity: TD3Entity;
begin
  Result := nil;
  LEntity := FWorld.GetActiveEntities.Next;
  while Assigned(LEntity) do
  begin
    Result := Result + [TObject(LEntity)];
    LEntity := LEntity.ActiveNode.Next;
  end;
end;

function TD3GameSightWorld.InPlayerPVS(const AEntity: TObject): Boolean;
var
  LDormancy: ID3GameDormancy;
  LAreas: TArray<Integer>;
  LCount: Integer;
begin
  // without the PVS of the map (g_dormancy 0) the gate of the original is open
  if not (Supports(FGame, ID3GameDormancy, LDormancy) and LDormancy.IsDormancyEnabled) then
    Exit(True);
  if not (AEntity is TD3Entity) then
    Exit(False);
  LCount := TD3Entity(AEntity).GetPVSAreas(LAreas);
  Result := LDormancy.InPlayerPVS(LAreas, LCount);
end;

function TD3GameSightWorld.InPVSOf(const AFrom, ATo: TObject): Boolean;
var
  LPvs: ID3MapPvs;
  LFromAreas: TArray<Integer>;
  LToAreas: TArray<Integer>;
  LFromCount: Integer;
  LToCount: Integer;
begin
  if not Supports(FGame, ID3MapPvs, LPvs) then
    Exit(True);
  if not ((AFrom is TD3Entity) and (ATo is TD3Entity)) then
    Exit(False);
  LFromCount := TD3Entity(AFrom).GetPVSAreas(LFromAreas);
  LToCount := TD3Entity(ATo).GetPVSAreas(LToAreas);
  Result := LPvs.AreasShareView(LFromAreas, LFromCount, LToAreas, LToCount);
end;

function TD3GameSightWorld.GetFloorPos(const AEntity: TObject; const AMaxDistance: Single;
  out AFloorPos: TIdVec3): Boolean;
var
  LPhysics: ID3Physics;
  LGround: ID3GroundContacts;
  LModel: TD3ClipModel;
  LEnd: TIdVec3;
  LTrace: TD3ShotTrace;
begin
  AFloorPos.Zero;
  if not (AEntity is TD3Entity) then
    Exit(False);
  LPhysics := TD3Entity(AEntity).GetPhysics;
  AFloorPos := LPhysics.GetOrigin;
  if Supports(LPhysics, ID3GroundContacts, LGround) and LGround.HasGroundContacts then
    Exit(True);
  // the clip translation of the physics along its gravity (straight down, with the solid contents)
  LModel := nil;
  if LPhysics.GetNumClipModels > 0 then
    LModel := LPhysics.GetClipModel;
  LEnd := AFloorPos + TD3ActorEyes.GravityNormal(TD3Entity(AEntity)) * AMaxDistance;
  LTrace := FShots.Translation(AFloorPos, LEnd, LModel, LPhysics.GetAxis, CONTENTS_SOLID, AEntity);
  Result := LTrace.Fraction < 1.0;
  if Result then
    AFloorPos := LTrace.EndPos;
end;

function TD3GameSightWorld.OnLadder(const AEntity: TObject): Boolean;
begin
  // the ladders of idPhysics_Player are not ported
  Result := False;
end;

function TD3GameSightWorld.TrackEntity(const AEntity: TObject): Integer;
begin
  if AEntity is TD3Entity then
    Result := TD3EntityPtr.Make(FGame, TD3Entity(AEntity)).Value
  else
    Result := 0;
end;

function TD3GameSightWorld.ResolveEntity(const AReference: Integer): TObject;
var
  LNumber: Integer;
  LEntity: TD3Entity;
begin
  // idEntityPtr::GetEntity: the spawn id of the number must be the one of the reference
  Result := nil;
  if AReference = 0 then
    Exit;
  LNumber := AReference and (D3_MAX_GENTITIES - 1);
  LEntity := FGame.GetEntityByNumber(LNumber);
  if Assigned(LEntity) and (TD3EntityPtr.Make(FGame, LEntity).Value = AReference) then
    Result := LEntity;
end;

end.
