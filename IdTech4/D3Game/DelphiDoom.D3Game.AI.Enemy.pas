{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the enemy of an idAI                      }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (idAI::SetEnemy, ClearEnemy,   }
{  EnemyDead, UpdateEnemyPosition, SetEnemyPosition, EnemyPositionValid,      }
{  FaceEnemy, PointReachableAreaNum with its scale, the check of the enemy's  }
{  health in Think), game\ai\AI_events.cpp (Event_FindEnemy,                  }
{  Event_FindEnemyAI, Event_CanSeeEntity, Event_LookAtEnemy, Event_EnemyRange, }
{  Event_EnemyRange2D) and game\Actor.cpp (idActor::GetAASLocation). Not      }
{  ported: the enemy list of the actors (enemyNode), the alert entity of the  }
{  hearing, the destination of MOVE_TO_ENEMY (moveToEnemy is not ported), the }
{  focus of the head and of the eyes.                                          }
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
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI.Movement,
  DelphiDoom.D3Game.AI.Sight.Intf;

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
    FGame: ID3EntityGame;
    FWorld: ID3SightWorld;
    FMovement: TD3AIMovement;
    FOwner: TD3EnemyOwner;
    FEnemy: TD3EntityPtr;
    FLastReachableEnemyPos: TIdVec3;
    FLastVisibleReachableEnemyPos: TIdVec3;
    FLastVisibleEnemyPos: TIdVec3;
    FLastVisibleEnemyEyeOffset: TIdVec3;
    FFocusEntity: TD3EntityPtr;
    FFocusTime: Integer;
    FAlignHeadTime: Integer;
    FForceAlignHeadTime: Integer;
    function IsMovingToEnemy: Boolean;
    function IsFlying: Boolean;
    function EnemyFloorPos(const AEnemy: TD3Entity; out APosition: TIdVec3): Boolean;
    procedure SetEnemyPosition;
    procedure GetAasLocation(const AEnemy: TD3Entity; var APosition: TIdVec3);
    procedure PushIntoArea(const AAreaNum: Integer; var APosition: TIdVec3);
  public
    /// <summary>No enemy</summary>
    /// <param name="AGame">the game, for the references to the entities</param>
    /// <param name="AWorld">what the AI can see</param>
    /// <param name="AMovement">the move state and the navigation of the AI</param>
    /// <param name="AOwner">the AI</param>
    constructor Create(const AGame: ID3EntityGame; const AWorld: ID3SightWorld; const AMovement: TD3AIMovement;
      const AOwner: TD3EnemyOwner);
    /// <summary>idAI::enemy.GetEntity(): nil for none or for one that is gone</summary>
    function GetEnemy: TD3Entity;
    /// <summary>idActor::CanSee from the eyes of the AI</summary>
    function CanSee(const AEntity: TObject; const AUseFov: Boolean): Boolean;
    /// <summary>
    ///   idAI::Event_FindEnemy: when the AI is in the PVS of the players, the first living client it reacts to on
    ///   sight and can see; nil if none
    /// </summary>
    function FindEnemy(const AUseFov: Boolean): TD3Entity;
    /// <summary>
    ///   idAI::Event_FindEnemyAI: among the active actors that are shown and awake, the closest living one it
    ///   reacts to on sight and can see; nil if none
    /// </summary>
    function FindEnemyAI(const AUseFov: Boolean): TD3Entity;
    /// <summary>
    ///   idAI::SetEnemy: a dead AI has none; a new enemy that is dead counts as dead at once, otherwise its
    ///   position is taken (the chatter of the combat starts, which draws a number)
    /// </summary>
    procedure SetEnemy(const ANewEnemy: TD3Entity);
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
    /// <summary>idAI::Event_EnemyRange: the distance to the enemy, idMath::INFINITY without one</summary>
    function EnemyRange: Single;
    /// <summary>idAI::Event_EnemyRange2D: the same across the gravity of the world (x and y)</summary>
    function EnemyRange2D: Single;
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
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Aas.D3.Intf,
  DelphiDoom.Aas.D3.Types, DelphiDoom.MapFile.Aas.Types, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.AI.Move.Types, DelphiDoom.D3Game.AI.Sight;

const
  SEnemyVisible = 'AI_ENEMY_VISIBLE';
  SEnemyInFov = 'AI_ENEMY_IN_FOV';
  SEnemyDead = 'AI_ENEMY_DEAD';
  SDead = 'AI_DEAD';
  SDestinationUnreachable = 'AI_DEST_UNREACHABLE';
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

constructor TD3AIEnemy.Create(const AGame: ID3EntityGame; const AWorld: ID3SightWorld;
  const AMovement: TD3AIMovement; const AOwner: TD3EnemyOwner);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  if not Assigned(AMovement) then
    raise EArgumentNilException.Create('AMovement');
  FGame := AGame;
  FWorld := AWorld;
  FMovement := AMovement;
  FOwner := AOwner;
  FEnemy := TD3EntityPtr.Make(FGame, nil);
  FFocusEntity := TD3EntityPtr.Make(FGame, nil);
end;

function TD3AIEnemy.GetEnemy: TD3Entity;
begin
  Result := FEnemy.GetEntity(FGame);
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

function TD3AIEnemy.FindEnemy(const AUseFov: Boolean): TD3Entity;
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
      Exit(TD3Entity(LClient));
  end;
end;

function TD3AIEnemy.FindEnemyAI(const AUseFov: Boolean): TD3Entity;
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
      Result := TD3Entity(LEntity);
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

// idActor::GetAASLocation of the enemy, with the navigation of this AI; the area is not kept
procedure TD3AIEnemy.GetAasLocation(const AEnemy: TD3Entity; var APosition: TIdVec3);
var
  LSize: TGeoVec3;
  LBounds: TGeoBounds;
  LAreaNum: Integer;
begin
  FWorld.GetFloorPos(AEnemy, FLOOR_DISTANCE, APosition);
  if not Assigned(FMovement.Aas) then
    Exit;
  LSize := FMovement.Aas.GetSettings.BoundingBoxes[0].Maxs;
  LBounds.Mins := TGeoVec3.Make(-LSize.X, -LSize.Y, -LSize.Z);
  LBounds.Maxs := TGeoVec3.Make(LSize.X, LSize.Y, SEARCH_HEIGHT);
  LAreaNum := FMovement.Aas.PointReachableAreaNum(TD3ClipConvert.ToGeo(APosition), LBounds, AREA_REACHABLE_WALK);
  if LAreaNum <> 0 then
    PushIntoArea(LAreaNum, APosition);
end;

function TD3AIEnemy.EnemyFloorPos(const AEnemy: TD3Entity; out APosition: TIdVec3): Boolean;
begin
  if IsFlying then
  begin
    APosition := AEnemy.GetPhysics.GetOrigin;
    Exit(True);
  end;
  Result := FWorld.GetFloorPos(AEnemy, FLOOR_DISTANCE, APosition);
  if FWorld.OnLadder(AEnemy) then
    Result := False;
end;

procedure TD3AIEnemy.SetEnemyPosition;
var
  LEnemy: TD3Entity;
  LEnemyAreaNum, LAreaNum: Integer;
  LPosition, LOrigin: TIdVec3;
  LPath: TAasPath;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
    Exit;
  FLastVisibleReachableEnemyPos := FLastReachableEnemyPos;
  FLastVisibleEnemyEyeOffset := FWorld.Describe(LEnemy).EyeOffset;
  FLastVisibleEnemyPos := LEnemy.GetPhysics.GetOrigin;
  if not EnemyFloorPos(LEnemy, LPosition) then
  begin
    if IsMovingToEnemy then
      FOwner.SetFlag(SDestinationUnreachable, True);
    Exit;
  end;

  // when we don't have an AAS, we can't tell if an enemy is reachable or not, so just assume that he is
  if not Assigned(FMovement.Aas) then
  begin
    FLastVisibleReachableEnemyPos := FLastVisibleEnemyPos;
    if IsMovingToEnemy then
      FOwner.SetFlag(SDestinationUnreachable, False);
  end
  else
  begin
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
        if IsMovingToEnemy then
          FOwner.SetFlag(SDestinationUnreachable, False);
      end
      else if IsMovingToEnemy then
        FOwner.SetFlag(SDestinationUnreachable, True);
    end;
  end;
  // the destination of MOVE_TO_ENEMY comes with moveToEnemy, which is not ported
end;

procedure TD3AIEnemy.UpdateEnemyPosition;
var
  LEnemy: TD3Entity;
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
    if TD3AISight.CheckFov(LEye, LEnemy.GetPhysics.GetOrigin) then
      FOwner.SetFlag(SEnemyInFov, True);
    SetEnemyPosition;
  end;
  // the sounds heard in the last frame (gameLocal.GetAlertEntity) are not ported
end;

procedure TD3AIEnemy.SetEnemy(const ANewEnemy: TD3Entity);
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
    FEnemy := TD3EntityPtr.Make(FGame, ANewEnemy);
    if ANewEnemy.Health <= 0 then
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
  FEnemy := TD3EntityPtr.Make(FGame, nil);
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

procedure TD3AIEnemy.CheckEnemyDead;
var
  LEnemy: TD3Entity;
begin
  LEnemy := GetEnemy;
  if Assigned(LEnemy) and (LEnemy.Health <= 0) then
    EnemyDead;
end;

function TD3AIEnemy.EnemyPositionValid: Boolean;
var
  LTrace: TD3ShotTrace;
  LEnemy: TD3Entity;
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
  LEnemy: TD3Entity;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
  begin
    FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
    Exit(False);
  end;
  FOwner.TurnToward(FLastVisibleEnemyPos);
  FMovement.FaceEntity(TD3MoveCommand.FaceEnemy, LEnemy);
  Result := True;
end;

procedure TD3AIEnemy.LookAtEnemy(const ADuration: Single);
var
  LEnemy: TD3Entity;
  LTime: Integer;
begin
  LEnemy := GetEnemy;
  LTime := FWorld.GetTime;
  if (LEnemy <> FFocusEntity.GetEntity(FGame)) or (FFocusTime < LTime) then
  begin
    FFocusEntity := TD3EntityPtr.Make(FGame, LEnemy);
    FAlignHeadTime := LTime;
    FForceAlignHeadTime := LTime + Round(MILLISECONDS_PER_SECOND);
    FOwner.ForceBlink();
  end;
  // SEC2MS: idMath::FtoiFast rounds to the nearest
  FFocusTime := LTime + Round(ADuration * MILLISECONDS_PER_SECOND);
end;

function TD3AIEnemy.EnemyRange: Single;
var
  LEnemy: TD3Entity;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
    Exit(ID_INFINITY);
  Result := (LEnemy.GetPhysics.GetOrigin - FOwner.GetEye().Origin).Length;
end;

function TD3AIEnemy.EnemyRange2D: Single;
var
  LEnemy: TD3Entity;
  LDelta: TIdVec3;
begin
  LEnemy := GetEnemy;
  if not Assigned(LEnemy) then
    Exit(ID_INFINITY);
  LDelta := LEnemy.GetPhysics.GetOrigin - FOwner.GetEye().Origin;
  Result := Sqrt(LDelta.X * LDelta.X + LDelta.Y * LDelta.Y);
end;

end.
