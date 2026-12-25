{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the enemy of an idAI                      }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (idAI::SetEnemy, ClearEnemy,   }
{  EnemyDead, UpdateEnemyPosition, SetEnemyPosition, EnemyPositionValid,      }
{  FaceEnemy, PointReachableAreaNum with its scale, the check of the enemy's  }
{  health in Think), game\ai\AI_events.cpp (Event_FindEnemy,                  }
{  Event_FindEnemyAI, Event_CanSeeEntity, Event_LookAtEnemy, Event_EnemyRange, }
{  Event_EnemyRange2D, Event_ClosestReachableEnemyOfEntity), the enemyNode    }
{  of SetEnemy, ClearEnemy, DormantBegin and DormantEnd, Event_MoveToEnemy,     }
{  Event_CanReachEnemy, Event_LocateEnemy, Event_LookAtEntity,                  }
{  Event_CanReachEntity, and game\Actor.cpp                                    }
{  (idActor::GetAASLocation). Not ported: the height of the destination of a    }
{  flying AI moving to its enemy, the focus of the head and of the eyes.        }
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
unit DelphiDoom.D3Game.AI.Enemy;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.AI.Movement,
  DelphiDoom.D3Game.AI.Sight.Intf, DelphiDoom.D3Game.EnemyList.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>What the enemy asks of the AI that has it</summary>
  TD3EnemyOwner = record
    /// <summary>Its eyes, view, team and rank now</summary>
    GetEye: TFunc<TD3SightEye>;
    /// <summary>Writes a flag of the script object (<c>AI_ENEMY_VISIBLE</c> and the others)</summary>
    SetFlag: TProc<AnsiString, Boolean>;
    /// <summary>Reads a flag of the script object (<c>AI_DEAD</c>)</summary>
    GetFlag: TFunc<AnsiString, Boolean>;
    /// <summary>idAI::SetChatSound, which reads the enemy</summary>
    SetChatSound: TProc;
    /// <summary>idAI::TurnToward( pos )</summary>
    TurnToward: TProc<TIdVec3>;
    /// <summary><c>blink_time = 0</c></summary>
    ForceBlink: TProc;
  end;

  /// <summary>
  ///   idAI::enemy and what the AI knows of it: found by sight among the players (<c>findEnemy</c>) or among the
  ///   active actors (<c>findEnemyAI</c>), followed every frame (<c>AI_ENEMY_VISIBLE</c>, <c>AI_ENEMY_IN_FOV</c>
  ///   and the last visible and reachable positions), cleared when it dies (<c>AI_ENEMY_DEAD</c>)
  /// </summary>
  // stile-ok: S05 il record di cio' che il nemico chiede all'IA e' della sola classe
  TD3AIEnemy = class
  strict private
    FWorld: ID3SightWorld;
    FMovement: TD3AIMovement;
    FOwner: TD3EnemyOwner;
    FLists: ID3EnemyLists;
    // the references of the world (idEntityPtr)
    FEnemy: Integer;
    FLastReachableEnemyPos: TIdVec3;
    FLastVisibleReachableEnemyPos: TIdVec3;
    FLastVisibleEnemyPos: TIdVec3;
    FLastVisibleEnemyEyeOffset: TIdVec3;
    FFocusEntity: Integer;
    FFocusTime: Integer;
    FAlignHeadTime: Integer;
    FForceAlignHeadTime: Integer;
    function IsMovingToEnemy: Boolean;
    function IsFlying: Boolean;
    function EnemyFloorPos(const AEnemy: TObject; out APosition: TIdVec3): Boolean;
    procedure SetEnemyPosition;
    function GetAasLocation(const AEnemy: TObject; var APosition: TIdVec3): Integer;
    procedure PushIntoArea(const AAreaNum: Integer; var APosition: TIdVec3);
    function SelfReference: Integer;
    procedure Focus(const AEntity: TObject; const ADuration: Single);
  public
    /// <summary>No enemy</summary>
    /// <param name="AWorld">
    ///   what the AI can see; its references follow the enemy. A world that supports <c>ID3EnemyLists</c> gives the
    ///   enemy lists of the actors (<c>enemyNode</c>); without, nobody knows who attacks him.
    /// </param>
    /// <param name="AMovement">the move state and the navigation of the AI</param>
    /// <param name="AOwner">the AI</param>
    constructor Create(const AWorld: ID3SightWorld; const AMovement: TD3AIMovement; const AOwner: TD3EnemyOwner);
    /// <summary>idAI::enemy.GetEntity(): nil for none or for one that is gone</summary>
    function GetEnemy: TObject;
    /// <summary>idActor::CanSee from the eyes of the AI</summary>
    function CanSee(const AEntity: TObject; const AUseFov: Boolean): Boolean;
    /// <summary>
    ///   idAI::Event_FindEnemy: when the AI is in the PVS of the players, the first living client it reacts to on
    ///   sight and can see; nil if none
    /// </summary>
    function FindEnemy(const AUseFov: Boolean): TObject;
    /// <summary>
    ///   idAI::Event_FindEnemyAI: among the active actors that are shown and awake, the closest living one it
    ///   reacts to on sight and can see; nil if none
    /// </summary>
    function FindEnemyAI(const AUseFov: Boolean): TObject;
    /// <summary>
    ///   The search of idAI::Event_FindEnemyInCombatNodes: when the AI is in the PVS of the players, the first living
    ///   client it reacts to on sight for which <c>AInView</c> (one of its combat nodes sees it) is true; nil if none
    /// </summary>
    function FindEnemyInView(const AInView: TFunc<TObject, Boolean>): TObject;
    /// <summary>
    ///   idAI::SetEnemy: a dead AI has none; a new enemy that is dead counts as dead at once, otherwise its
    ///   position is taken (the chatter of the combat starts, which draws a number)
    /// </summary>
    procedure SetEnemy(const ANewEnemy: TObject);
    /// <summary>idAI::ClearEnemy: no enemy, <c>AI_ENEMY_DEAD</c>, the chatter without enemy</summary>
    procedure ClearEnemy;
    /// <summary>idAI::EnemyDead</summary>
    procedure EnemyDead;
    /// <summary>The start of idAI::Think: the enemy is dead when its health is gone</summary>
    procedure CheckEnemyDead;
    /// <summary>
    ///   idAI::UpdateEnemyPosition: where the enemy can be reached, whether it is visible and in the field of view;
    ///   seen, its position is taken
    /// </summary>
    procedure UpdateEnemyPosition;
    /// <summary>idAI::EnemyPositionValid: the enemy is seen, or where it was seen is not in sight yet</summary>
    function EnemyPositionValid: Boolean;
    /// <summary>idAI::FaceEnemy: false (and the move stops) without an enemy</summary>
    function FaceEnemy: Boolean;
    /// <summary>idAI::Event_LookAtEnemy: the focus on the enemy for that many seconds (it forces a blink)</summary>
    procedure LookAtEnemy(const ADuration: Single);
    /// <summary>
    ///   idAI::Event_LookAtEntity: the focus on the entity (nil, or the AI itself, is no focus) for that many
    ///   seconds (it forces a blink when the focus changes or has ended)
    /// </summary>
    procedure LookAt(const AEntity: TObject; const ADuration: Single);
    /// <summary>
    ///   idAI::Event_CanReachEntity: there is a path from the AI to the area of the entity (its floor within 64
    ///   units, and not an actor on a ladder; for a flying AI its origin); false for nil and without navigation
    /// </summary>
    function CanReachEntity(const AEntity: TObject): Boolean;
    /// <summary>
    ///   idAI::Event_GetReachableEntityPosition: the floor of the entity within 64 units (for a flying AI its
    ///   origin) pushed into its reachable area; zero if there is no floor or the entity is an actor on a ladder.
    ///   Without navigation the floor is not pushed
    /// </summary>
    function ReachableEntityPosition(const AEntity: TObject): TIdVec3;
    /// <summary>
    ///   idAI::Event_HeardSound: the actor heard in the last frame (gameLocal.GetAlertEntity) within AI_HEARING_RANGE,
    ///   while the AI is in the PVS of the player; with <c>AIgnoreTeam</c> only an actor it attacks on sight
    /// </summary>
    function HeardSound(const AIgnoreTeam: Boolean): TObject;
    /// <summary>
    ///   The enemy of idAI::Pain: an actor that hurts the AI and that it attacks on damage is heard by the others
    ///   (AlertAI) and becomes its enemy
    /// </summary>
    procedure ReactToDamage(const AAttacker: TObject);
    /// <summary>
    ///   The enemy of idAI::Activate: the player becomes the enemy if the AI attacks it on activation
    ///   (<c>ReactionTo( player ) &amp; ATTACK_ON_ACTIVATE</c>); nothing for nil
    /// </summary>
    procedure ReactToActivation(const APlayer: TObject);
    /// <summary>idAI::Event_EnemyRange: the distance to the enemy, idMath::INFINITY without one</summary>
    function EnemyRange: Single;
    /// <summary>idAI::Event_EnemyRange2D: the same across the gravity of the world (x and y)</summary>
    function EnemyRange2D: Single;
    /// <summary>idAI::DormantBegin: the AI leaves the enemy list of its enemy</summary>
    procedure DormantBegin;
    /// <summary>idAI::DormantEnd: the AI goes back to the end of the enemy list of its enemy</summary>
    procedure DormantEnd;
    /// <summary>
    ///   idAI::Event_ClosestReachableEnemyOfEntity: of the shown enemies of the team mate (an actor), the closest one
    ///   the AI has a path to; nil if none (always without navigation)
    /// </summary>
    function ClosestReachableEnemyOf(const ATeamMate: TObject): TObject;
    /// <summary>
    ///   idAI::MoveToEnemy: toward where the enemy was last seen and could be reached; without an enemy the move
    ///   stops (destination not found) and the result is false
    /// </summary>
    function MoveToEnemy: Boolean;
    /// <summary>
    ///   idAI::Event_CanReachEnemy: there is a path from the AI to the area of its enemy (where it stands on the
    ///   floor; for a flying AI where it is); false without an enemy, for an enemy on a ladder, without navigation
    /// </summary>
    function CanReachEnemy: Boolean;
    /// <summary>
    ///   idAI::Event_LocateEnemy: the AI knows where its enemy is (seen or not): the floor of the enemy in its area,
    ///   then SetEnemyPosition and UpdateEnemyPosition
    /// </summary>
    procedure LocateEnemy;
    /// <summary>idAI::PointReachableAreaNum with its bounds scale; 0 without navigation</summary>
    function PointReachableAreaNum(const APosition: TIdVec3; const ABoundsScale: Single): Integer;
    /// <summary>lastVisibleEnemyPos</summary>
    property LastVisibleEnemyPos: TIdVec3 read FLastVisibleEnemyPos;
    /// <summary>lastVisibleEnemyEyeOffset</summary>
    property LastVisibleEnemyEyeOffset: TIdVec3 read FLastVisibleEnemyEyeOffset;
    /// <summary>lastReachableEnemyPos</summary>
    property LastReachableEnemyPos: TIdVec3 read FLastReachableEnemyPos;
    /// <summary>lastVisibleReachableEnemyPos</summary>
    property LastVisibleReachableEnemyPos: TIdVec3 read FLastVisibleReachableEnemyPos;
    /// <summary>focusTime of Event_LookAtEnemy</summary>
    property FocusTime: Integer read FFocusTime;
    /// <summary>The enemy lists of the game; nil for none</summary>
    property Lists: ID3EnemyLists read FLists;
    /// <summary>
    ///   The part of idAI::Save of the enemy (T33): the enemy, the last reachable and visible positions, the eye
    ///   offset, the focus and the head times, and the list of enemies the AI is in (enemyNode). The lists, in their
    ///   order, are saved by the game (as idActor::Save does with its enemyList) and restored before the entities.
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>
    ///   The same part of idAI::Restore: the list the AI is in must be the one the save names (the game has restored
    ///   the lists already)
    /// </summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Aas.D3.Intf,
  DelphiDoom.Aas.D3.Types, DelphiDoom.MapFile.Aas.Types, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI.Move.Types, DelphiDoom.D3Game.AI.Sight,
  DelphiDoom.D3Game.EnemyList.Rules;

const
  SEnemyVisible = 'AI_ENEMY_VISIBLE';
  SEnemyInFov = 'AI_ENEMY_IN_FOV';
  SEnemyDead = 'AI_ENEMY_DEAD';
  SDead = 'AI_DEAD';
  SDestinationUnreachable = 'AI_DEST_UNREACHABLE';
  SSaveEnemyList = 'idAI::Restore: the AI is not in the enemy list of the save (%d)';
  // idEntity::GetFloorPos( 64.0f ) of the enemy
  FLOOR_DISTANCE: Single = 64.0;
  // the boundsScale of PointReachableAreaNum for the enemy
  ENEMY_BOUNDS_SCALE: Single = 1.0;
  // the default boundsScale of PointReachableAreaNum
  DEFAULT_BOUNDS_SCALE: Single = 2.0;
  // the height of the bounds of PointReachableAreaNum and GetAASLocation
  SEARCH_HEIGHT: Single = 32.0;
  MASK_OPAQUE = CONTENTS_OPAQUE;
  MILLISECONDS_PER_SECOND: Single = 1000.0;

constructor TD3AIEnemy.Create(const AWorld: ID3SightWorld; const AMovement: TD3AIMovement;
  const AOwner: TD3EnemyOwner);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  if not Assigned(AMovement) then
    raise EArgumentNilException.Create('AMovement');
  FWorld := AWorld;
  FMovement := AMovement;
  FOwner := AOwner;
  if not Supports(FWorld, ID3EnemyLists, FLists) then
    FLists := nil;
  FEnemy := FWorld.TrackEntity(nil);
  FFocusEntity := FWorld.TrackEntity(nil);
end;

function TD3AIEnemy.GetEnemy: TObject;
begin
  Result := FWorld.ResolveEntity(FEnemy);
end;

function TD3AIEnemy.SelfReference: Integer;
begin
  Result := FWorld.TrackEntity(FOwner.GetEye().Entity);
end;

function TD3AIEnemy.IsMovingToEnemy: Boolean;
begin
  Result := FMovement.State.Command = TD3MoveCommand.ToEnemy;
end;

function TD3AIEnemy.IsFlying: Boolean;
begin
  Result := FMovement.State.MoveType = TD3MoveType.Fly;
end;

function TD3AIEnemy.CanSee(const AEntity: TObject; const AUseFov: Boolean): Boolean;
begin
  Result := TD3AISight.CanSee(FWorld, FOwner.GetEye(), FWorld.Describe(AEntity), AUseFov);
end;

function TD3AIEnemy.FindEnemy(const AUseFov: Boolean): TObject;
var
  LEye: TD3SightEye;
  LClient: TObject;
  LActor: TD3SightActor;
begin
  Result := nil;
  LEye := FOwner.GetEye();
  if not FWorld.InPlayerPVS(LEye.Entity) then
    Exit;
  for LClient in FWorld.GetClients do
  begin
    LActor := FWorld.Describe(LClient);
    if (not Assigned(LClient)) or (not LActor.IsActor) then
      Continue;
    if (LActor.Health <= 0) or ((TD3AISight.ReactionTo(LEye, LActor) and D3_ATTACK_ON_SIGHT) = 0) then
      Continue;
    if TD3AISight.CanSee(FWorld, LEye, LActor, AUseFov) then
      Exit(LClient);
  end;
end;

function TD3AIEnemy.FindEnemyInView(const AInView: TFunc<TObject, Boolean>): TObject;
var
  LEye: TD3SightEye;
  LClient: TObject;
  LActor: TD3SightActor;
begin
  Result := nil;
  LEye := FOwner.GetEye();
  // don't locate the player when we're not in his PVS
  if not FWorld.InPlayerPVS(LEye.Entity) then
    Exit;
  for LClient in FWorld.GetClients do
  begin
    LActor := FWorld.Describe(LClient);
    if (not Assigned(LClient)) or (not LActor.IsActor) then
      Continue;
    if (LActor.Health <= 0) or ((TD3AISight.ReactionTo(LEye, LActor) and D3_ATTACK_ON_SIGHT) = 0) then
      Continue;
    if AInView(LClient) then
      Exit(LClient);
  end;
end;

function TD3AIEnemy.FindEnemyAI(const AUseFov: Boolean): TObject;
var
  LEye: TD3SightEye;
  LEntity: TObject;
  LActor: TD3SightActor;
  LBestDistance, LDistance: Single;
  LDelta: TIdVec3;
begin
  LEye := FOwner.GetEye();
  LBestDistance := ID_INFINITY;
  Result := nil;
  for LEntity in FWorld.GetActiveEntities do
  begin
    LActor := FWorld.Describe(LEntity);
    if LActor.Hidden or LActor.Dormant or not LActor.IsActor then
      Continue;
    if (LActor.Health <= 0) or ((TD3AISight.ReactionTo(LEye, LActor) and D3_ATTACK_ON_SIGHT) = 0) then
      Continue;
    if not FWorld.InPVSOf(LEye.Entity, LEntity) then
      Continue;
    LDelta := LEye.Origin - LActor.Origin;
    LDistance := LDelta.LengthSqr;
    if (LDistance < LBestDistance) and TD3AISight.CanSee(FWorld, LEye, LActor, AUseFov) then
    begin
      LBestDistance := LDistance;
      Result := LEntity;
    end;
  end;
end;

function TD3AIEnemy.PointReachableAreaNum(const APosition: TIdVec3; const ABoundsScale: Single): Integer;
begin
  Result := FMovement.PointReachableAreaNum(APosition, ABoundsScale);
end;

procedure TD3AIEnemy.PushIntoArea(const AAreaNum: Integer; var APosition: TIdVec3);
var
  LPosition: TGeoVec3;
begin
  LPosition := TD3ClipConvert.ToGeo(APosition);
  FMovement.Aas.PushPointIntoAreaNum(AAreaNum, LPosition);
  APosition := TD3ClipConvert.ToId(LPosition);
end;

// idActor::GetAASLocation of the enemy, with the navigation of this AI: the area, 0 for none
function TD3AIEnemy.GetAasLocation(const AEnemy: TObject; var APosition: TIdVec3): Integer;
var
  LSize: TGeoVec3;
  LBounds: TGeoBounds;
  LAreaNum: Integer;
begin
  FWorld.GetFloorPos(AEnemy, FLOOR_DISTANCE, APosition);
  if not Assigned(FMovement.Aas) then
    Exit(0);
  LSize := FMovement.Aas.GetSettings.BoundingBoxes[0].Maxs;
  LBounds.Mins := TGeoVec3.Make(-LSize.X, -LSize.Y, -LSize.Z);
  LBounds.Maxs := TGeoVec3.Make(LSize.X, LSize.Y, SEARCH_HEIGHT);
  LAreaNum := FMovement.Aas.PointReachableAreaNum(TD3ClipConvert.ToGeo(APosition), LBounds, AREA_REACHABLE_WALK);
  if LAreaNum <> 0 then
    PushIntoArea(LAreaNum, APosition);
  Result := LAreaNum;
end;

function TD3AIEnemy.EnemyFloorPos(const AEnemy: TObject; out APosition: TIdVec3): Boolean;
begin
  if IsFlying then
  begin
    APosition := FWorld.Describe(AEnemy).Origin;
    Exit(True);
  end;
  Result := FWorld.GetFloorPos(AEnemy, FLOOR_DISTANCE, APosition);
  if FWorld.OnLadder(AEnemy) then
    Result := False;
end;

procedure TD3AIEnemy.SetEnemyPosition;
var
  LEnemy: TObject;
  LEnemyAreaNum, LAreaNum, LReachableAreaNum: Integer;
  LPosition, LOrigin: TIdVec3;
  LPath: TAasPath;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
    Exit;
  FLastVisibleReachableEnemyPos := FLastReachableEnemyPos;
  FLastVisibleEnemyEyeOffset := FWorld.Describe(LEnemy).EyeOffset;
  FLastVisibleEnemyPos := FWorld.Describe(LEnemy).Origin;
  if not EnemyFloorPos(LEnemy, LPosition) then
  begin
    if IsMovingToEnemy then
      FOwner.SetFlag(SDestinationUnreachable, True);
    Exit;
  end;

  // when we don't have an AAS, we can't tell if an enemy is reachable or not, so just assume that he is
  LEnemyAreaNum := 0;
  LReachableAreaNum := 0;
  if not Assigned(FMovement.Aas) then
  begin
    FLastVisibleReachableEnemyPos := FLastVisibleEnemyPos;
    if IsMovingToEnemy then
      FOwner.SetFlag(SDestinationUnreachable, False);
  end
  else
  begin
    LReachableAreaNum := FMovement.State.ToAreaNum;
    LEnemyAreaNum := PointReachableAreaNum(FLastVisibleEnemyPos, ENEMY_BOUNDS_SCALE);
    if LEnemyAreaNum = 0 then
    begin
      LEnemyAreaNum := PointReachableAreaNum(FLastReachableEnemyPos, ENEMY_BOUNDS_SCALE);
      LPosition := FLastReachableEnemyPos;
    end;
    if LEnemyAreaNum = 0 then
    begin
      if IsMovingToEnemy then
        FOwner.SetFlag(SDestinationUnreachable, True);
    end
    else
    begin
      LOrigin := FOwner.GetEye().Origin;
      LAreaNum := PointReachableAreaNum(LOrigin, DEFAULT_BOUNDS_SCALE);
      if FMovement.PathToGoal(LPath, LAreaNum, LOrigin, LEnemyAreaNum, LPosition) then
      begin
        FLastVisibleReachableEnemyPos := LPosition;
        LReachableAreaNum := LEnemyAreaNum;
        if IsMovingToEnemy then
          FOwner.SetFlag(SDestinationUnreachable, False);
      end
      else if IsMovingToEnemy then
        FOwner.SetFlag(SDestinationUnreachable, True);
    end;
  end;

  if IsMovingToEnemy then
  begin
    if not Assigned(FMovement.Aas) then
      // keep the move destination up to date for wandering
      FMovement.SetEnemyDestination(FLastVisibleReachableEnemyPos)
    else if LEnemyAreaNum <> 0 then
      FMovement.SetEnemyDestination(FLastVisibleReachableEnemyPos, LReachableAreaNum);
    // a flying AI would go to the height of the eyes of the enemy (PredictPath): not ported
  end;
end;

function TD3AIEnemy.MoveToEnemy: Boolean;
var
  LEnemy: TObject;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
  begin
    FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
    Exit(False);
  end;
  Result := FMovement.MoveToEnemy(LEnemy, FLastVisibleReachableEnemyPos, FLastVisibleEnemyPos,
    FOwner.GetFlag(SEnemyVisible));
end;

function TD3AIEnemy.CanReachEnemy: Boolean;
var
  LEnemy: TObject;
  LPosition, LOrigin: TIdVec3;
  LToAreaNum, LAreaNum: Integer;
  LPath: TAasPath;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
    Exit(False);
  if not IsFlying then
  begin
    if FWorld.OnLadder(LEnemy) then
      Exit(False);
    LToAreaNum := GetAasLocation(LEnemy, LPosition);
  end
  else
  begin
    LPosition := FWorld.Describe(LEnemy).Origin;
    LToAreaNum := PointReachableAreaNum(LPosition, DEFAULT_BOUNDS_SCALE);
  end;
  if LToAreaNum = 0 then
    Exit(False);
  LOrigin := FOwner.GetEye().Origin;
  LAreaNum := PointReachableAreaNum(LOrigin, DEFAULT_BOUNDS_SCALE);
  Result := FMovement.PathToGoal(LPath, LAreaNum, LOrigin, LToAreaNum, LPosition);
end;

procedure TD3AIEnemy.LocateEnemy;
var
  LEnemy: TObject;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
    Exit;
  GetAasLocation(LEnemy, FLastReachableEnemyPos);
  SetEnemyPosition;
  UpdateEnemyPosition;
end;

procedure TD3AIEnemy.UpdateEnemyPosition;
var
  LEnemy: TObject;
  LEnemyPosition, LOrigin: TIdVec3;
  LEnemyAreaNum, LAreaNum: Integer;
  LPath: TAasPath;
  LEye: TD3SightEye;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
    Exit;
  LEye := FOwner.GetEye();
  LOrigin := LEye.Origin;
  if EnemyFloorPos(LEnemy, LEnemyPosition) then
  begin
    // when we don't have an AAS, we can't tell if an enemy is reachable or not, so just assume that he is
    if not Assigned(FMovement.Aas) then
      FLastReachableEnemyPos := LEnemyPosition
    else
    begin
      LEnemyAreaNum := PointReachableAreaNum(LEnemyPosition, ENEMY_BOUNDS_SCALE);
      if LEnemyAreaNum <> 0 then
      begin
        LAreaNum := PointReachableAreaNum(LOrigin, DEFAULT_BOUNDS_SCALE);
        if FMovement.PathToGoal(LPath, LAreaNum, LOrigin, LEnemyAreaNum, LEnemyPosition) then
          FLastReachableEnemyPos := LEnemyPosition;
      end;
    end;
  end;

  FOwner.SetFlag(SEnemyInFov, False);
  FOwner.SetFlag(SEnemyVisible, False);
  if TD3AISight.CanSee(FWorld, LEye, FWorld.Describe(LEnemy), False) then
  begin
    FOwner.SetFlag(SEnemyVisible, True);
    if TD3AISight.CheckFov(LEye, FWorld.Describe(LEnemy).Origin) then
      FOwner.SetFlag(SEnemyInFov, True);
    SetEnemyPosition;
  end
  // check if we heard any sounds in the last frame
  else if LEnemy = FWorld.GetAlertEntity then
  begin
    if (FWorld.Describe(LEnemy).Origin - LOrigin).LengthSqr < D3_AI_HEARING_RANGE * D3_AI_HEARING_RANGE then
      SetEnemyPosition;
  end;
end;

function TD3AIEnemy.HeardSound(const AIgnoreTeam: Boolean): TObject;
var
  LEye: TD3SightEye;
  LActor: TObject;
  LDescribed: TD3SightActor;
begin
  Result := nil;
  // check if we heard any sounds in the last frame
  LActor := FWorld.GetAlertEntity;
  if not Assigned(LActor) then
    Exit;
  LEye := FOwner.GetEye();
  LDescribed := FWorld.Describe(LActor);
  if (AIgnoreTeam and ((TD3AISight.ReactionTo(LEye, LDescribed) and D3_ATTACK_ON_SIGHT) = 0)) or
    not FWorld.InPlayerPVS(LEye.Entity) then
    Exit;
  if (LDescribed.Origin - LEye.Origin).LengthSqr < D3_AI_HEARING_RANGE * D3_AI_HEARING_RANGE then
    Result := LActor;
end;

procedure TD3AIEnemy.ReactToDamage(const AAttacker: TObject);
var
  LDescribed: TD3SightActor;
begin
  if (GetEnemy = AAttacker) or not Assigned(AAttacker) then
    Exit;
  LDescribed := FWorld.Describe(AAttacker);
  if not LDescribed.IsActor then
    Exit;
  if (TD3AISight.ReactionTo(FOwner.GetEye(), LDescribed) and D3_ATTACK_ON_DAMAGE) <> 0 then
  begin
    FWorld.AlertAI(AAttacker);
    SetEnemy(AAttacker);
  end;
end;

procedure TD3AIEnemy.ReactToActivation(const APlayer: TObject);
begin
  if not Assigned(APlayer) then
    Exit;
  if (TD3AISight.ReactionTo(FOwner.GetEye(), FWorld.Describe(APlayer)) and D3_ATTACK_ON_ACTIVATE) <> 0 then
    SetEnemy(APlayer);
end;

procedure TD3AIEnemy.SetEnemy(const ANewEnemy: TObject);
var
  LEnemyAreaNum: Integer;
begin
  if FOwner.GetFlag(SDead) then
  begin
    ClearEnemy;
    Exit;
  end;
  FOwner.SetFlag(SEnemyDead, False);
  if not Assigned(ANewEnemy) then
    ClearEnemy
  else if GetEnemy <> ANewEnemy then
  begin
    FEnemy := FWorld.TrackEntity(ANewEnemy);
    if Assigned(FLists) then
      FLists.AddToEnd(SelfReference, FEnemy);
    if FWorld.Describe(ANewEnemy).Health <= 0 then
    begin
      EnemyDead;
      Exit;
    end;
    // let the monster know where the enemy is
    GetAasLocation(ANewEnemy, FLastReachableEnemyPos);
    SetEnemyPosition;
    FOwner.SetChatSound();

    FLastReachableEnemyPos := FLastVisibleEnemyPos;
    FLastVisibleReachableEnemyPos := FLastReachableEnemyPos;
    LEnemyAreaNum := PointReachableAreaNum(FLastReachableEnemyPos, ENEMY_BOUNDS_SCALE);
    if Assigned(FMovement.Aas) and (LEnemyAreaNum <> 0) then
    begin
      PushIntoArea(LEnemyAreaNum, FLastReachableEnemyPos);
      FLastVisibleReachableEnemyPos := FLastReachableEnemyPos;
    end;
  end;
end;

procedure TD3AIEnemy.ClearEnemy;
begin
  if IsMovingToEnemy then
    FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
  if Assigned(FLists) then
    FLists.Remove(SelfReference);
  FEnemy := FWorld.TrackEntity(nil);
  FOwner.SetFlag(SEnemyInFov, False);
  FOwner.SetFlag(SEnemyVisible, False);
  FOwner.SetFlag(SEnemyDead, True);
  FOwner.SetChatSound();
end;

procedure TD3AIEnemy.EnemyDead;
begin
  ClearEnemy;
  FOwner.SetFlag(SEnemyDead, True);
end;

procedure TD3AIEnemy.DormantBegin;
var
  LSelf: Integer;
begin
  // remove ourselves from the enemy's enemylist
  LSelf := SelfReference;
  if Assigned(FLists) and (FLists.ListHead(LSelf) <> 0) then
    FLists.Remove(LSelf);
end;

procedure TD3AIEnemy.DormantEnd;
var
  LSelf: Integer;
  LEnemy: TObject;
begin
  // let our enemy know we're back on the trail
  LSelf := SelfReference;
  LEnemy := GetEnemy;
  if Assigned(FLists) and Assigned(LEnemy) and (FLists.ListHead(LSelf) = 0) then
    FLists.AddToEnd(LSelf, FEnemy);
end;

function TD3AIEnemy.ClosestReachableEnemyOf(const ATeamMate: TObject): TObject;
var
  LOrigin: TIdVec3;
  LEnemyPosition: TIdVec3;
  LDelta: TIdVec3;
  LAreaNum: Integer;
  LEnemyAreaNum: Integer;
  LBestDistanceSquared: Single;
  LDistanceSquared: Single;
  LEnemy: TObject;
  LDescribed: TD3SightActor;
  LPath: TAasPath;
begin
  LOrigin := FOwner.GetEye().Origin;
  LAreaNum := PointReachableAreaNum(LOrigin, DEFAULT_BOUNDS_SCALE);
  LBestDistanceSquared := ID_INFINITY;
  Result := nil;
  for LEnemy in TD3EnemyListRules.Enemies(FWorld, FLists, ATeamMate) do
  begin
    LDescribed := FWorld.Describe(LEnemy);
    if LDescribed.Hidden then
      Continue;
    LDelta := LDescribed.Origin - LOrigin;
    LDistanceSquared := LDelta.LengthSqr;
    if LDistanceSquared < LBestDistanceSquared then
    begin
      LEnemyPosition := LDescribed.Origin;
      LEnemyAreaNum := PointReachableAreaNum(LEnemyPosition, DEFAULT_BOUNDS_SCALE);
      if (LAreaNum <> 0) and FMovement.PathToGoal(LPath, LAreaNum, LOrigin, LEnemyAreaNum, LEnemyPosition) then
      begin
        Result := LEnemy;
        LBestDistanceSquared := LDistanceSquared;
      end;
    end;
  end;
end;

procedure TD3AIEnemy.CheckEnemyDead;
var
  LEnemy: TObject;
begin
  LEnemy := GetEnemy;
  if Assigned(LEnemy) and (FWorld.Describe(LEnemy).Health <= 0) then
    EnemyDead;
end;

function TD3AIEnemy.EnemyPositionValid: Boolean;
var
  LTrace: TD3ShotTrace;
  LEnemy: TObject;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
    Exit(False);
  if FOwner.GetFlag(SEnemyVisible) then
    Exit(True);
  LTrace := FWorld.TracePoint(FOwner.GetEye().EyePosition, FLastVisibleEnemyPos + FLastVisibleEnemyEyeOffset,
    MASK_OPAQUE, FOwner.GetEye().Entity);
  // can't see the area yet, so don't know if he's there or not
  Result := LTrace.Fraction < 1.0;
end;

function TD3AIEnemy.FaceEnemy: Boolean;
var
  LEnemy: TObject;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
  begin
    FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
    Exit(False);
  end;
  FOwner.TurnToward(FLastVisibleEnemyPos);
  if LEnemy is TD3Entity then
    FMovement.FaceEntity(TD3MoveCommand.FaceEnemy, TD3Entity(LEnemy));
  Result := True;
end;

procedure TD3AIEnemy.LookAtEnemy(const ADuration: Single);
begin
  Focus(GetEnemy, ADuration);
end;

procedure TD3AIEnemy.LookAt(const AEntity: TObject; const ADuration: Single);
var
  LEntity: TObject;
begin
  LEntity := AEntity;
  if LEntity = FOwner.GetEye().Entity then
    LEntity := nil;
  Focus(LEntity, ADuration);
end;

function TD3AIEnemy.CanReachEntity(const AEntity: TObject): Boolean;
var
  LPosition, LOrigin: TIdVec3;
  LToAreaNum, LAreaNum: Integer;
  LPath: TAasPath;
begin
  if not Assigned(AEntity) then
    Exit(False);
  if not IsFlying then
  begin
    if not FWorld.GetFloorPos(AEntity, FLOOR_DISTANCE, LPosition) then
      Exit(False);
    if FWorld.Describe(AEntity).IsActor and FWorld.OnLadder(AEntity) then
      Exit(False);
  end
  else
    LPosition := FWorld.Describe(AEntity).Origin;
  LToAreaNum := PointReachableAreaNum(LPosition, DEFAULT_BOUNDS_SCALE);
  if LToAreaNum = 0 then
    Exit(False);
  LOrigin := FOwner.GetEye().Origin;
  LAreaNum := PointReachableAreaNum(LOrigin, DEFAULT_BOUNDS_SCALE);
  Result := FMovement.PathToGoal(LPath, LAreaNum, LOrigin, LToAreaNum, LPosition);
end;

function TD3AIEnemy.ReachableEntityPosition(const AEntity: TObject): TIdVec3;
var
  LToAreaNum: Integer;
begin
  // the original reads a null entity; here it is the zero vector
  if not Assigned(AEntity) then
    Exit(TIdVec3.Create(0, 0, 0));
  if not IsFlying then
  begin
    // the original tells 'false' with the zero vector
    if not FWorld.GetFloorPos(AEntity, FLOOR_DISTANCE, Result) then
      Exit(TIdVec3.Create(0, 0, 0));
    if FWorld.Describe(AEntity).IsActor and FWorld.OnLadder(AEntity) then
      Exit(TIdVec3.Create(0, 0, 0));
  end
  else
    Result := FWorld.Describe(AEntity).Origin;
  if Assigned(FMovement.Aas) then
  begin
    LToAreaNum := PointReachableAreaNum(Result, DEFAULT_BOUNDS_SCALE);
    PushIntoArea(LToAreaNum, Result);
  end;
end;

// the focus of Event_LookAtEnemy and Event_LookAtEntity
procedure TD3AIEnemy.Focus(const AEntity: TObject; const ADuration: Single);
var
  LTime: Integer;
begin
  LTime := FWorld.GetTime;
  if (AEntity <> FWorld.ResolveEntity(FFocusEntity)) or (FFocusTime < LTime) then
  begin
    FFocusEntity := FWorld.TrackEntity(AEntity);
    FAlignHeadTime := LTime;
    FForceAlignHeadTime := LTime + Round(MILLISECONDS_PER_SECOND);
    FOwner.ForceBlink();
  end;
  // SEC2MS: idMath::FtoiFast rounds to the nearest
  FFocusTime := LTime + Round(ADuration * MILLISECONDS_PER_SECOND);
end;

function TD3AIEnemy.EnemyRange: Single;
var
  LEnemy: TObject;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
    Exit(ID_INFINITY);
  Result := (FWorld.Describe(LEnemy).Origin - FOwner.GetEye().Origin).Length;
end;

function TD3AIEnemy.EnemyRange2D: Single;
var
  LEnemy: TObject;
  LDelta: TIdVec3;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
    Exit(ID_INFINITY);
  LDelta := FWorld.Describe(LEnemy).Origin - FOwner.GetEye().Origin;
  Result := Sqrt(LDelta.X * LDelta.X + LDelta.Y * LDelta.Y);
end;

procedure TD3AIEnemy.SaveTo(const ASave: ID3SaveGame);
var
  LHead: Integer;
begin
  ASave.WriteInt(FEnemy);
  ASave.WriteVec3(FLastReachableEnemyPos);
  ASave.WriteVec3(FLastVisibleReachableEnemyPos);
  ASave.WriteVec3(FLastVisibleEnemyPos);
  ASave.WriteVec3(FLastVisibleEnemyEyeOffset);
  ASave.WriteInt(FFocusEntity);
  ASave.WriteInt(FFocusTime);
  ASave.WriteInt(FAlignHeadTime);
  ASave.WriteInt(FForceAlignHeadTime);
  LHead := 0;
  if Assigned(FLists) then
    LHead := FLists.ListHead(SelfReference);
  ASave.WriteInt(LHead);
end;

procedure TD3AIEnemy.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LHead: Integer;
begin
  FEnemy := ARestore.ReadInt;
  FLastReachableEnemyPos := ARestore.ReadVec3;
  FLastVisibleReachableEnemyPos := ARestore.ReadVec3;
  FLastVisibleEnemyPos := ARestore.ReadVec3;
  FLastVisibleEnemyEyeOffset := ARestore.ReadVec3;
  FFocusEntity := ARestore.ReadInt;
  FFocusTime := ARestore.ReadInt;
  FAlignHeadTime := ARestore.ReadInt;
  FForceAlignHeadTime := ARestore.ReadInt;
  LHead := ARestore.ReadInt;
  // the lists were restored by the game in their order (adding to the end here would give the order of the table)
  if Assigned(FLists) and (FLists.ListHead(SelfReference) <> LHead) then
    ARestore.Error(AnsiString(Format(SSaveEnemyList, [LHead])));
end;

end.
