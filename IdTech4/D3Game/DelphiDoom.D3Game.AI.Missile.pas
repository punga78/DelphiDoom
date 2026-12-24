{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the missiles of idAI                      }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (the projectile of idAI::Spawn,}
{  CreateProjectileClipModel, GetAimDir, BeginAttack, EndAttack,              }
{  CreateProjectile, RemoveProjectile, LaunchProjectile, GetMuzzle,            }
{  TriggerWeaponEffects) and game\ai\AI_events.cpp (Event_CreateMissile,       }
{  Event_LaunchMissile, Event_MuzzleFlash, the traces of                       }
{  Event_CanHitEnemyFromJoint with lastHitCheckTime, of Event_CanHitEnemy and   }
{  of the far branch of Event_CanHitEnemyFromAnim). The light of the muzzle    }
{  flash is not ported.                                                        }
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
unit DelphiDoom.D3Game.AI.Missile;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   <c>hit->IsType( idAI::Type ) &amp;&amp; hit->team != team</c> of idAI::Event_CanHitEnemy: the entity hit is
  ///   an AI of another team
  /// </summary>
  TD3FoeFunc = reference to function(const AEntity: TObject): Boolean;

  /// <summary>
  ///   The missiles of an idAI: the projectile of <c>def_projectile</c> (measured at the spawn, then made when the
  ///   monster aims and launched), the aim at a target with the trajectory of the projectile, the spread and the
  ///   inaccuracy of the attack, the muzzle flash. The enemy is aimed at where it was last seen.
  /// </summary>
  TD3AIMissile = class
  strict private
    FWorld: ID3ShotWorld;
    FShooter: ID3MissileShooter;
    FProjectileDefName: AnsiString;
    FProjectile: ID3MissileProjectile;
    FProjectileClipModel: TObject;
    FProjectileClipBounds: TGeoBounds;
    FProjectileRadius: Single;
    FProjectileVelocity: TIdVec3;
    FProjectileGravity: TIdVec3;
    FProjectileSpeed: Single;
    FHeightToDistanceRatio: Single;
    FAttack: AnsiString;
    FLastAttackTime: Integer;
    FEnemySight: TD3EnemySightFunc;
    FLastHitCheckTime: Integer;
    FLastHitCheckResult: Boolean;
    FLaunched: Integer;
    procedure WarnNoProjectile;
    procedure CreateProjectileClipModel;
    function StartInsideOwner(const AMuzzle: TIdVec3; const AProjectileBounds: TGeoBounds): TIdVec3;
    procedure AimPoints(const AAimAtEntity: TObject; const ATarget: TD3AimTarget; out AHeadPos, AChestPos: TIdVec3);
    function CanHitFromLaunchOffset(const ALaunchOffset, ATargetPosition: TIdVec3; const ATarget: TObject): Boolean;
  public
    /// <summary>The missiles of the shooter, in the world</summary>
    constructor Create(const AWorld: ID3ShotWorld; const AShooter: ID3MissileShooter);
    /// <summary>Frees the clip model of the aim</summary>
    destructor Destroy; override;
    /// <summary>
    ///   The part of idAI::Spawn about the projectile: with <c>def_projectile</c> the projectile is spawned once (an
    ///   entity number, a spawn id and what its spawn draws) to measure its radius, then deleted; velocity, gravity
    ///   and speed come from the entityDef. Also reads <c>projectile_height_to_distance_ratio</c>.
    /// </summary>
    procedure Spawn;
    /// <summary>idAI::CreateProjectile: spawns the projectile if there is none, then idProjectile::Create</summary>
    function CreateProjectile(const APos, ADir: TIdVec3): ID3MissileProjectile;
    /// <summary>idAI::RemoveProjectile: the projectile that is not launched goes</summary>
    procedure RemoveProjectile;
    /// <summary>
    ///   idAI::LaunchProjectile: the projectiles of <c>num_projectiles</c> from the muzzle of the joint (the box of
    ///   the monster when it has none) toward the target (or along the view), with the aim of the trajectory, the
    ///   inaccuracy of <c>attack_accuracy</c> (a sine of the time), the clamp to <c>attack_cone</c> and the spread
    ///   of <c>projectile_spread</c> (two random numbers per projectile); nil with no <c>def_projectile</c>
    /// </summary>
    function LaunchProjectile(const AJointName: AnsiString; const ATarget: TObject;
      const AClampToAttackCone: Boolean): ID3MissileProjectile;
    /// <summary>idAI::GetAimDir: false and the view direction with no target or projectile</summary>
    function GetAimDir(const AFirePos: TIdVec3; const AAimAtEntity, AIgnore: TObject;
      out AAimDir: TIdVec3): Boolean;
    /// <summary>idAI::GetMuzzle: the joint, or in front of the box when the name is empty</summary>
    procedure GetMuzzle(const AJointName: AnsiString; var AMuzzle: TIdVec3; var AAxis: TIdMat3);
    /// <summary>idAI::TriggerWeaponEffects (g_muzzleFlash on): the shader parms of the flash, a random number</summary>
    procedure TriggerWeaponEffects(const AMuzzle: TIdVec3);
    /// <summary>idAI::Event_CreateMissile: the projectile bound to the monster; nil without <c>def_projectile</c></summary>
    function CreateMissile(const AJointName: AnsiString): ID3MissileProjectile;
    /// <summary>idAI::Event_LaunchMissile: one projectile from the origin along the angles</summary>
    function LaunchMissile(const AOrigin: TIdVec3; const AAngles: TIdVec3): ID3MissileProjectile;
    /// <summary>idAI::Event_MuzzleFlash</summary>
    procedure MuzzleFlash(const AJointName: AnsiString);
    /// <summary>idAI::BeginAttack</summary>
    procedure BeginAttack(const AName: AnsiString);
    /// <summary>idAI::EndAttack</summary>
    procedure EndAttack;
    /// <summary>
    ///   The guard of Event_CanHitEnemyFromJoint (and of the other hit checks): true, with the result, when a check
    ///   was made at this time of the game
    /// </summary>
    function TryLastHitCheck(out AResult: Boolean): Boolean;
    /// <summary>
    ///   The traces of idAI::Event_CanHitEnemyFromJoint: the muzzle is the joint (in the space of the model, at
    ///   this time) moved by the offset of the model and turned as the monster looks; the projectile box goes from
    ///   inside the monster (from its origin along the view) to the muzzle, then to the point; true if nothing is
    ///   hit or the target is. The result is the check of this time of the game.
    /// </summary>
    function CanHitFromJoint(const AJointOrigin, AModelOffset, AToPosition: TIdVec3; const ATarget: TObject): Boolean;
    /// <summary>
    ///   The trace of idAI::Event_CanHitEnemy (after its guards): a ray from the eyes through the eyes of the target to
    ///   the edge of the world; true if nothing is hit, the target is, or an AI of another team (<c>AIsFoe</c>) is.
    ///   The result is the check of this time of the game, which a second call at the same time gives again.
    /// </summary>
    function CanHitEnemy(const AEye, ATargetEye: TIdVec3; const ATarget: TObject; const AIsFoe: TD3FoeFunc): Boolean;
    /// <summary>
    ///   idAI::Event_CanHitEnemyFromAnim after its guards (the enemy is visible, the animation exists): close to the
    ///   target (the boxes 16 units apart) the ray of CanHitEnemy; else the launch position of the animation turned
    ///   toward where the target was seen (only its yaw), reached by the projectile box from inside the monster,
    ///   and the aim of GetAimDir from there, which does not use the check of this time of the game
    /// </summary>
    function CanHitFromAnim(const ALaunchOffset, ATargetPosition, AEye, ATargetEye: TIdVec3; const ATarget: TObject;
      const AIsFoe: TD3FoeFunc): Boolean;
    /// <summary>
    ///   The launch position of an attack animation from a point: the offset turned toward the target, only by its
    ///   yaw in the gravity axis (Event_CanHitEnemyFromAnim, idAASFindAttackPosition::TestArea)
    /// </summary>
    class function LaunchPosition(const AFrom, ATargetPosition: TIdVec3; const AGravityAxis: TIdMat3;
      const ALaunchOffset: TIdVec3): TIdVec3; static;
    /// <summary>The enemy and where it was last seen (idAI::enemy, lastVisibleEnemyPos); nil: no enemy</summary>
    property EnemySight: TD3EnemySightFunc read FEnemySight write FEnemySight;
    /// <summary>The monster that shoots</summary>
    property Shooter: ID3MissileShooter read FShooter;
    /// <summary>The entityDef of the projectile; empty with none</summary>
    property ProjectileDefName: AnsiString read FProjectileDefName;
    /// <summary>The projectile made and not launched yet</summary>
    property Projectile: ID3MissileProjectile read FProjectile;
    /// <summary>projectileRadius</summary>
    property ProjectileRadius: Single read FProjectileRadius;
    /// <summary>projectileSpeed</summary>
    property ProjectileSpeed: Single read FProjectileSpeed;
    /// <summary>projectileGravity</summary>
    property ProjectileGravity: TIdVec3 read FProjectileGravity;
    /// <summary>The name of the attack (attackBegin)</summary>
    property Attack: AnsiString read FAttack;
    /// <summary>lastAttackTime</summary>
    property LastAttackTime: Integer read FLastAttackTime write FLastAttackTime;
    /// <summary>The projectiles this AI has launched (a count of the port, for the summary of -headless)</summary>
    property Launched: Integer read FLaunched;
    /// <summary>
    ///   The part of idAI::Save of the missiles (T33): the attack, the time of the last attack, the last check of a
    ///   hit and its result, the height to distance ratio and the count of the launched projectiles. The projectile
    ///   def, its bounds, speed and gravity are those of the spawn; a projectile made and not launched yet is an
    ///   entity born after the map: the AI names it as a state that cannot be saved (<c>HasUnlaunchedProjectile</c>),
    ///   and a call here anyway is an error.
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>Whether a projectile is made (CreateProjectile) and not launched yet</summary>
    function HasUnlaunchedProjectile: Boolean;
    /// <summary>The same part of idAI::Restore</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Conversions, DelphiDoom.Geometry.Vec3, DelphiDoom.Scanner.IdDict,
  DelphiDoom.Collision.Types, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.AI.Trajectory, DelphiDoom.D3Game.Types;

const
  SSaveProjectile: AnsiString = 'idAI::Save: a projectile is made and not launched yet (an entity born after the map)';
  SNoProjectile = '%s (%s) doesn''t have a projectile specified';
  SUnknownJoint = 'Unknown joint ''%s'' on %s';
  SProjectileKey = 'def_projectile';
  MASK_SHOT_RENDERMODEL = CONTENTS_SOLID or CONTENTS_RENDERMODEL;
  MASK_SHOT_BOUNDINGBOX = CONTENTS_SOLID or CONTENTS_BODY;
  MUZZLE_FORWARD: Single = 14.0;
  HALF: Single = 0.5;
  // MS2SEC
  MS_TO_SEC: Single = 0.001;
  ENTITY_TIME_SCALE = 497;
  PITCH_FREQUENCY: Double = 5.1;
  YAW_FREQUENCY: Double = 6.7;
  FULL_CIRCLE: Single = 360.0;
  // MAX_WORLD_SIZE of Lib.h: MAX_WORLD_COORD - MIN_WORLD_COORD
  MAX_WORLD_SIZE: Single = 262144.0;
  // the bounds of Event_CanHitEnemyFromAnim are expanded by this much to just do the ray test of CanHitEnemy
  CLOSE_DISTANCE: Single = 16.0;

// idVec3::ToMat3
function VectorToMat3(const AVector: TIdVec3): TIdMat3;
var
  LDistance: Single;
  LLeft: TIdVec3;
begin
  LDistance := AVector.X * AVector.X + AVector.Y * AVector.Y;
  if LDistance = 0 then
    LLeft := TIdVec3.Create(1, 0, 0)
  else
  begin
    LDistance := TIdMath.InvSqrt(LDistance);
    LLeft := TIdVec3.Create(-AVector.Y * LDistance, AVector.X * LDistance, 0);
  end;
  Result := TIdMat3.Create(AVector, LLeft, AVector.Cross(LLeft));
end;

// idVec3::ToAngles
function VectorToAngles(const AVector: TIdVec3): TIdAngles;
begin
  AVector.ToAngles(Result.Pitch, Result.Yaw, Result.Roll);
end;

// the cone points up by default: axis[2] = axis[0], axis[0] = -axis[2]
function RotateCone(const AAxis: TIdMat3): TIdMat3;
begin
  Result := TIdMat3.Create(-AAxis.Rows[2], AAxis.Rows[1], AAxis.Rows[0]);
end;

// the owner bounds are bigger than the projectile bounds on every axis
function Wider(const AOwner, AProjectile: TGeoBounds): Boolean;
begin
  Result := ((AOwner.Maxs.X - AOwner.Mins.X) > (AProjectile.Maxs.X - AProjectile.Mins.X)) and
    ((AOwner.Maxs.Y - AOwner.Mins.Y) > (AProjectile.Maxs.Y - AProjectile.Mins.Y)) and
    ((AOwner.Maxs.Z - AOwner.Mins.Z) > (AProjectile.Maxs.Z - AProjectile.Mins.Z));
end;

// idBounds::operator-( idBounds )
function Shrink(const AOwner, AProjectile: TGeoBounds): TGeoBounds;
begin
  Result := TGeoBounds.Make(
    TGeoVec3.Make(AOwner.Mins.X + AProjectile.Maxs.X, AOwner.Mins.Y + AProjectile.Maxs.Y,
      AOwner.Mins.Z + AProjectile.Maxs.Z),
    TGeoVec3.Make(AOwner.Maxs.X + AProjectile.Mins.X, AOwner.Maxs.Y + AProjectile.Mins.Y,
      AOwner.Maxs.Z + AProjectile.Mins.Z));
end;

constructor TD3AIMissile.Create(const AWorld: ID3ShotWorld; const AShooter: ID3MissileShooter);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  if not Assigned(AShooter) then
    raise EArgumentNilException.Create('AShooter');
  FWorld := AWorld;
  FShooter := AShooter;
  FHeightToDistanceRatio := 1.0;
end;

destructor TD3AIMissile.Destroy;
begin
  FreeAndNil(FProjectileClipModel);
  FProjectile := nil;
  inherited Destroy;
end;

procedure TD3AIMissile.Spawn;
var
  LDef: TIdDict;
  LGravity: Single;
begin
  FHeightToDistanceRatio := FShooter.GetSpawnArgs.GetFloat('projectile_height_to_distance_ratio', '1');
  FProjectile := nil;
  FProjectileDefName := '';
  FreeAndNil(FProjectileClipModel);
  if not FShooter.GetSpawnArgs.GetString(SProjectileKey, '', FProjectileDefName) or (FProjectileDefName = '') then
  begin
    FProjectileDefName := '';
    Exit;
  end;
  LDef := FWorld.FindEntityDefDict(FProjectileDefName);
  CreateProjectile(TIdVec3.Create(0, 0, 0), FShooter.GetViewAxis.Rows[0]);
  FProjectileRadius := FProjectile.GetBounds.GetRadius;
  FProjectileVelocity.Zero;
  LGravity := 0;
  if Assigned(LDef) then
  begin
    // idProjectile::GetVelocity, idProjectile::GetGravity
    FProjectileVelocity := LDef.GetVector('velocity', '0 0 0');
    LGravity := LDef.GetFloat('gravity');
  end;
  FProjectileGravity := TIdVec3.Create(0, 0, -LGravity);
  FProjectileSpeed := FProjectileVelocity.Length;
  FProjectile.Delete;
  FProjectile := nil;
end;

procedure TD3AIMissile.WarnNoProjectile;
begin
  FWorld.Warning(AnsiString(Format(SNoProjectile, [string(FShooter.GetName), string(FShooter.GetEntityDefName)])));
end;

procedure TD3AIMissile.CreateProjectileClipModel;
begin
  if Assigned(FProjectileClipModel) then
    Exit;
  FProjectileClipBounds := TGeoBounds.Make(TGeoVec3.Make(0, 0, 0), TGeoVec3.Make(0, 0, 0));
  FProjectileClipBounds.ExpandSelf(FProjectileRadius);
  FProjectileClipModel := FWorld.CreateBoxModel(FProjectileClipBounds);
end;

function TD3AIMissile.GetAimDir(const AFirePos: TIdVec3; const AAimAtEntity, AIgnore: TObject;
  out AAimDir: TIdVec3): Boolean;
var
  LTarget: TD3AimTarget;
  LTargetPos1, LTargetPos2, LDelta: TIdVec3;
  LMaxHeight: Single;
begin
  // if no aimAtEnt or projectile set
  if not Assigned(AAimAtEntity) or (FProjectileDefName = '') then
  begin
    AAimDir := FShooter.GetViewAxis.Rows[0] * FShooter.GetGravityAxis;
    Exit(False);
  end;

  CreateProjectileClipModel;

  LTarget := FWorld.DescribeTarget(AAimAtEntity);
  if LTarget.IsActor then
    AimPoints(AAimAtEntity, LTarget, LTargetPos1, LTargetPos2)
  else
  begin
    LTargetPos1 := TD3ClipConvert.ToId(LTarget.AbsBounds.GetCenter);
    LTargetPos2 := LTargetPos1;
  end;

  // try aiming for chest
  LDelta := AFirePos - LTargetPos1;
  LMaxHeight := LDelta.LengthFast * FHeightToDistanceRatio;
  Result := TD3AITrajectory.PredictTrajectory(FWorld, AFirePos, LTargetPos1, FProjectileSpeed, FProjectileGravity,
    FProjectileClipModel, FProjectileClipBounds, MASK_SHOT_RENDERMODEL, LMaxHeight, AIgnore, LTarget.AbsBounds,
    LTarget.Entity, AAimDir);
  if Result or not LTarget.IsActor then
    Exit;

  // try aiming for head
  LDelta := AFirePos - LTargetPos2;
  LMaxHeight := LDelta.LengthFast * FHeightToDistanceRatio;
  Result := TD3AITrajectory.PredictTrajectory(FWorld, AFirePos, LTargetPos2, FProjectileSpeed, FProjectileGravity,
    FProjectileClipModel, FProjectileClipBounds, MASK_SHOT_RENDERMODEL, LMaxHeight, AIgnore, LTarget.AbsBounds,
    LTarget.Entity, AAimDir);
end;

// idActor::GetAIAimTargets( lastVisibleEnemyPos ) for the enemy, from its origin for another actor
procedure TD3AIMissile.AimPoints(const AAimAtEntity: TObject; const ATarget: TD3AimTarget;
  out AHeadPos, AChestPos: TIdVec3);
var
  LLastSight: TIdVec3;
begin
  AHeadPos := ATarget.HeadPos;
  AChestPos := ATarget.ChestPos;
  if not (Assigned(FEnemySight) and (FEnemySight(LLastSight) = AAimAtEntity)) then
    Exit;
  if ATarget.IsPlayer then
  begin
    // idPlayer::GetAIAimTargets moves its joints by the offset from its origin
    AHeadPos := AHeadPos + (LLastSight - ATarget.Origin);
    AChestPos := AChestPos + (LLastSight - ATarget.Origin);
  end
  else
  begin
    AHeadPos := LLastSight + ATarget.EyeOffset;
    AChestPos := (AHeadPos + LLastSight + ATarget.BoundsCenter) * HALF;
  end;
end;

function TD3AIMissile.TryLastHitCheck(out AResult: Boolean): Boolean;
begin
  AResult := FLastHitCheckResult;
  Result := FWorld.GetTime = FLastHitCheckTime;
end;

function TD3AIMissile.CanHitFromJoint(const AJointOrigin, AModelOffset, AToPosition: TIdVec3;
  const ATarget: TObject): Boolean;
var
  LStart, LMuzzle: TIdVec3;
  LTrace: TD3ShotTrace;
begin
  FLastHitCheckTime := FWorld.GetTime;
  LMuzzle := FShooter.GetOrigin + (AJointOrigin + AModelOffset) * FShooter.GetViewAxis * FShooter.GetGravityAxis;
  CreateProjectileClipModel;
  LStart := StartInsideOwner(FShooter.GetOrigin, FProjectileClipBounds);
  LTrace := FWorld.Translation(LStart, LMuzzle, FProjectileClipModel, TIdMat3.Identity, MASK_SHOT_BOUNDINGBOX,
    FShooter.GetEntity);
  LMuzzle := LTrace.EndPos;
  LTrace := FWorld.Translation(LMuzzle, AToPosition, FProjectileClipModel, TIdMat3.Identity, MASK_SHOT_BOUNDINGBOX,
    FShooter.GetEntity);
  FLastHitCheckResult := (LTrace.Fraction >= 1.0) or (Assigned(LTrace.Entity) and (LTrace.Entity = ATarget));
  Result := FLastHitCheckResult;
end;

function TD3AIMissile.CanHitEnemy(const AEye, ATargetEye: TIdVec3; const ATarget: TObject;
  const AIsFoe: TD3FoeFunc): Boolean;
var
  LDir, LToPos: TIdVec3;
  LTrace: TD3ShotTrace;
begin
  // don't check twice per frame
  if TryLastHitCheck(Result) then
    Exit;
  FLastHitCheckTime := FWorld.GetTime;
  // expand the ray out as far as possible so we can detect anything behind the enemy
  LDir := ATargetEye - AEye;
  LDir.Normalize;
  LToPos := AEye + LDir * MAX_WORLD_SIZE;
  LTrace := FWorld.Translation(AEye, LToPos, nil, TIdMat3.Identity, MASK_SHOT_BOUNDINGBOX, FShooter.GetEntity);
  if (LTrace.Fraction >= 1.0) or (LTrace.Entity = ATarget) then
    FLastHitCheckResult := True
  else
    FLastHitCheckResult := Assigned(LTrace.Entity) and AIsFoe(LTrace.Entity);
  Result := FLastHitCheckResult;
end;

function TD3AIMissile.CanHitFromAnim(const ALaunchOffset, ATargetPosition, AEye, ATargetEye: TIdVec3;
  const ATarget: TObject; const AIsFoe: TD3FoeFunc): Boolean;
var
  LTargetBounds: TGeoBounds;
begin
  // just do a ray test if close enough
  LTargetBounds := FWorld.DescribeTarget(ATarget).AbsBounds;
  if LTargetBounds.IntersectsBounds(FShooter.GetAbsBounds.Expand(CLOSE_DISTANCE)) then
    Result := CanHitEnemy(AEye, ATargetEye, ATarget, AIsFoe)
  else
    Result := CanHitFromLaunchOffset(ALaunchOffset, ATargetPosition, ATarget);
end;

class function TD3AIMissile.LaunchPosition(const AFrom, ATargetPosition: TIdVec3; const AGravityAxis: TIdMat3;
  const ALaunchOffset: TIdVec3): TIdVec3;
var
  LDir, LLocalDir: TIdVec3;
  LFlat: TIdVec2;
begin
  LDir := ATargetPosition - AFrom;
  AGravityAxis.ProjectVector(LDir, LLocalDir);
  LLocalDir.Z := 0;
  // local_dir.ToVec2().Normalize()
  LFlat := LLocalDir.ToVec2;
  LFlat.Normalize;
  LLocalDir.X := LFlat.X;
  LLocalDir.Y := LFlat.Y;
  Result := AFrom + ALaunchOffset * VectorToMat3(LLocalDir);
end;

function TD3AIMissile.CanHitFromLaunchOffset(const ALaunchOffset, ATargetPosition: TIdVec3;
  const ATarget: TObject): Boolean;
var
  LOrigin, LFromPos, LStart, LAimDir: TIdVec3;
  LTrace: TD3ShotTrace;
begin
  // calculate the world transform of the launch position
  LOrigin := FShooter.GetOrigin;
  LFromPos := LaunchPosition(LOrigin, ATargetPosition, FShooter.GetGravityAxis, ALaunchOffset);
  CreateProjectileClipModel;
  LStart := StartInsideOwner(LOrigin, FProjectileClipBounds);
  LTrace := FWorld.Translation(LStart, LFromPos, FProjectileClipModel, TIdMat3.Identity, MASK_SHOT_RENDERMODEL,
    FShooter.GetEntity);
  Result := GetAimDir(LTrace.EndPos, ATarget, FShooter.GetEntity, LAimDir);
end;

procedure TD3AIMissile.BeginAttack(const AName: AnsiString);
begin
  FAttack := AName;
  FLastAttackTime := FWorld.GetTime;
end;

procedure TD3AIMissile.EndAttack;
begin
  FAttack := '';
end;

function TD3AIMissile.CreateProjectile(const APos, ADir: TIdVec3): ID3MissileProjectile;
begin
  if not Assigned(FProjectile) then
    FProjectile := FWorld.SpawnProjectile(FProjectileDefName);
  FProjectile.CreateAt(FShooter.GetEntity, APos, ADir);
  Result := FProjectile;
end;

procedure TD3AIMissile.RemoveProjectile;
begin
  if Assigned(FProjectile) then
  begin
    FProjectile.PostRemove;
    FProjectile := nil;
  end;
end;

// make sure the projectile starts inside the monster bounding box
function TD3AIMissile.StartInsideOwner(const AMuzzle: TIdVec3; const AProjectileBounds: TGeoBounds): TIdVec3;
var
  LOwnerBounds: TGeoBounds;
  LForward: TIdVec3;
  LDistance: Single;
begin
  LOwnerBounds := FShooter.GetAbsBounds;
  LForward := FShooter.GetViewAxis.Rows[0];
  // check if the owner bounds is bigger than the projectile bounds
  if Wider(LOwnerBounds, AProjectileBounds) then
  begin
    if Shrink(LOwnerBounds, AProjectileBounds).RayIntersection(TD3ClipConvert.ToGeo(AMuzzle),
      TD3ClipConvert.ToGeo(LForward), LDistance) then
      Result := AMuzzle + LDistance * LForward
    else
      Result := TD3ClipConvert.ToId(LOwnerBounds.GetCenter);
  end
  else
    // projectile bounds bigger than the owner bounds, so just start it from the center
    Result := TD3ClipConvert.ToId(LOwnerBounds.GetCenter);
end;

function TD3AIMissile.LaunchProjectile(const AJointName: AnsiString; const ATarget: TObject;
  const AClampToAttackCone: Boolean): ID3MissileProjectile;
var
  LMuzzle, LDir, LStart, LTemp: TIdVec3;
  LTrace: TD3ShotTrace;
  LProjectileBounds, LTargetBounds: TGeoBounds;
  LAccuracy, LCone, LSpread, LDiff, LAngle, LSpin, LTime, LSpreadRad, LRandom: Single;
  LPhase: Double;
  LAngles: TIdAngles;
  LNumProjectiles, LIndex: Integer;
  LAxis: TIdMat3;
  LLast: ID3MissileProjectile;
begin
  if FProjectileDefName = '' then
  begin
    WarnNoProjectile;
    Exit(nil);
  end;

  LAccuracy := FShooter.GetSpawnArgs.GetFloat('attack_accuracy', '7');
  LCone := FShooter.GetSpawnArgs.GetFloat('attack_cone', '70');
  LSpread := FShooter.GetSpawnArgs.GetFloat('projectile_spread', '0');
  LNumProjectiles := FShooter.GetSpawnArgs.GetInt('num_projectiles', '1');

  LMuzzle.Zero;
  LAxis := TIdMat3.Identity;
  GetMuzzle(AJointName, LMuzzle, LAxis);

  if not Assigned(FProjectile) then
    CreateProjectile(LMuzzle, LAxis.Rows[0]);

  LLast := FProjectile;

  if Assigned(ATarget) then
  begin
    LTargetBounds := FWorld.DescribeTarget(ATarget).AbsBounds;
    LTemp := TD3ClipConvert.ToId(LTargetBounds.GetCenter) - LMuzzle;
    LTemp.Normalize;
    LAxis := VectorToMat3(LTemp);
  end
  else
    LAxis := FShooter.GetViewAxis;

  // rotate it because the cone points up by default
  LAxis := RotateCone(LAxis);

  // make sure the projectile starts inside the monster bounding box
  LProjectileBounds := LLast.GetBounds.Rotate(TD3ClipConvert.ToGeo(LAxis));
  LStart := StartInsideOwner(LMuzzle, LProjectileBounds);

  LTrace := FWorld.Translation(LStart, LMuzzle, LLast.GetClipModel, LAxis, MASK_SHOT_RENDERMODEL,
    FShooter.GetEntity);
  LMuzzle := LTrace.EndPos;

  // set aiming direction
  GetAimDir(LMuzzle, ATarget, FShooter.GetEntity, LDir);
  LAngles := VectorToAngles(LDir);

  // adjust his aim so it's not perfect.  uses sine based movement so the tracers appear less random in their spread.
  LTime := (FWorld.GetTime + FShooter.GetEntityNumber * ENTITY_TIME_SCALE) * MS_TO_SEC;
  // t * 5.1 is a product in double, given to Sin16( float )
  LPhase := LTime * PITCH_FREQUENCY;
  LAngles.Pitch := LAngles.Pitch + TIdMath.Sin16(LPhase) * LAccuracy;
  LPhase := LTime * YAW_FREQUENCY;
  LAngles.Yaw := LAngles.Yaw + TIdMath.Sin16(LPhase) * LAccuracy;

  if AClampToAttackCone then
  begin
    // clamp the attack direction to be within monster's attack cone so he doesn't do
    // things like throw the missile backwards if you're behind him
    LDiff := TIdMath.AngleDelta(LAngles.Yaw, FShooter.GetCurrentYaw);
    if LDiff > LCone then
      LAngles.Yaw := FShooter.GetCurrentYaw + LCone
    else if LDiff < -LCone then
      LAngles.Yaw := FShooter.GetCurrentYaw - LCone;
  end;

  LAxis := TIdRotationConversions.AnglesToMat(LAngles);

  LSpreadRad := LSpread * ID_DEG2RAD;
  for LIndex := 0 to LNumProjectiles - 1 do
  begin
    // spread the projectiles out: the two numbers in the order of the original
    LRandom := FWorld.RandomFloat;
    LAngle := TIdMath.Sin(LSpreadRad * LRandom);
    LRandom := FWorld.RandomFloat;
    LSpin := Single(FULL_CIRCLE * ID_DEG2RAD) * LRandom;
    LDir := LAxis.Rows[0] + LAxis.Rows[2] * (LAngle * TIdMath.Sin(LSpin)) -
      LAxis.Rows[1] * (LAngle * TIdMath.Cos(LSpin));
    LDir.Normalize;

    // launch the projectile
    if not Assigned(FProjectile) then
      CreateProjectile(LMuzzle, LDir);
    LLast := FProjectile;
    LLast.Launch(LMuzzle, LDir, TIdVec3.Create(0, 0, 0), 0, 1, 1);
    Inc(FLaunched);
    FProjectile := nil;
  end;

  TriggerWeaponEffects(LMuzzle);

  FLastAttackTime := FWorld.GetTime;

  Result := LLast;
end;

procedure TD3AIMissile.GetMuzzle(const AJointName: AnsiString; var AMuzzle: TIdVec3; var AAxis: TIdMat3);
begin
  if AJointName = '' then
  begin
    AMuzzle := FShooter.GetOrigin + FShooter.GetViewAxis.Rows[0] * FShooter.GetGravityAxis * MUZZLE_FORWARD;
    AMuzzle := AMuzzle - FShooter.GetGravityNormal * FShooter.GetBounds.Maxs.Z * HALF;
  end
  else if not FShooter.GetJointWorldTransform(AJointName, AMuzzle, AAxis) then
    FWorld.Error(AnsiString(Format(SUnknownJoint, [string(AJointName), string(FShooter.GetEntityDefName)])));
end;

procedure TD3AIMissile.TriggerWeaponEffects(const AMuzzle: TIdVec3);
var
  LTimeOffset, LDiversity: Single;
begin
  // g_muzzleFlash is on; offset the shader parms so muzzle flashes show up
  LTimeOffset := -(FWorld.GetTime * MS_TO_SEC);
  LDiversity := FWorld.CRandomFloat;
  FShooter.SetMuzzleFlashParms(LTimeOffset, LDiversity);
  // the light of the flash joint (worldMuzzleFlash) is not ported
end;

function TD3AIMissile.CreateMissile(const AJointName: AnsiString): ID3MissileProjectile;
var
  LMuzzle: TIdVec3;
  LAxis: TIdMat3;
begin
  if FProjectileDefName = '' then
  begin
    WarnNoProjectile;
    Exit(nil);
  end;

  LMuzzle.Zero;
  LAxis := TIdMat3.Identity;
  GetMuzzle(AJointName, LMuzzle, LAxis);
  CreateProjectile(LMuzzle, FShooter.GetViewAxis.Rows[0] * FShooter.GetGravityAxis);
  if Assigned(FProjectile) then
    FShooter.BindProjectile(FProjectile.GetEntity, AJointName);
  Result := FProjectile;
end;

function TD3AIMissile.LaunchMissile(const AOrigin: TIdVec3; const AAngles: TIdVec3): ID3MissileProjectile;
var
  LStart: TIdVec3;
  LTrace: TD3ShotTrace;
  LProjectileBounds: TGeoBounds;
  LAxis: TIdMat3;
begin
  if FProjectileDefName = '' then
  begin
    WarnNoProjectile;
    Exit(nil);
  end;

  LAxis := TIdRotationConversions.AnglesToMat(TIdAngles.FromVec3(AAngles));
  if not Assigned(FProjectile) then
    CreateProjectile(AOrigin, LAxis.Rows[0]);

  // make sure the projectile starts inside the monster bounding box
  LProjectileBounds := FProjectile.GetBounds.Rotate(TD3ClipConvert.ToGeo(FProjectile.GetClipModelAxis));
  LStart := StartInsideOwner(AOrigin, LProjectileBounds);

  LTrace := FWorld.Translation(LStart, AOrigin, FProjectile.GetClipModel, FProjectile.GetClipModelAxis,
    MASK_SHOT_RENDERMODEL, FShooter.GetEntity);

  // launch the projectile: the answer of the event is given before the launch, as in the original
  Result := FProjectile;
  FProjectile.Launch(LTrace.EndPos, LAxis.Rows[0], TIdVec3.Create(0, 0, 0), 0, 1, 1);
  Inc(FLaunched);
  FProjectile := nil;

  TriggerWeaponEffects(LTrace.EndPos);

  FLastAttackTime := FWorld.GetTime;
end;

procedure TD3AIMissile.MuzzleFlash(const AJointName: AnsiString);
var
  LMuzzle: TIdVec3;
  LAxis: TIdMat3;
begin
  LMuzzle.Zero;
  LAxis := TIdMat3.Identity;
  GetMuzzle(AJointName, LMuzzle, LAxis);
  TriggerWeaponEffects(LMuzzle);
end;

function TD3AIMissile.HasUnlaunchedProjectile: Boolean;
begin
  Result := Assigned(FProjectile);
end;

procedure TD3AIMissile.SaveTo(const ASave: ID3SaveGame);
begin
  // TD3AI.UnsavedState refuses the save before anything is written: here the save is already half written
  if HasUnlaunchedProjectile then
    raise ED3GameException.Create(string(SSaveProjectile));
  ASave.WriteString(FAttack);
  ASave.WriteInt(FLastAttackTime);
  ASave.WriteInt(FLastHitCheckTime);
  ASave.WriteBool(FLastHitCheckResult);
  ASave.WriteFloat(FHeightToDistanceRatio);
  ASave.WriteInt(FLaunched);
end;

procedure TD3AIMissile.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FAttack := ARestore.ReadString;
  FLastAttackTime := ARestore.ReadInt;
  FLastHitCheckTime := ARestore.ReadInt;
  FLastHitCheckResult := ARestore.ReadBool;
  FHeightToDistanceRatio := ARestore.ReadFloat;
  FLaunched := ARestore.ReadInt;
end;

end.
