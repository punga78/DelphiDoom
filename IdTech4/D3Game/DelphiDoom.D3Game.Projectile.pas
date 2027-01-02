{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idProjectile                              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Projectile.h, Projectile.cpp             }
{  (idProjectile: Spawn, Create, Launch, Think, Collide, DefaultDamageEffect,  }
{  AddDefaultDamageEffect, Killed, Fizzle, Explode, Event_RadiusDamage, Save,  }
{  Restore and the events; the fly smoke over ID3SmokeEmitter). The light of   }
{  the projectile and of the explosion, the thruster, the debris (idDebris),    }
{  the network are not ported; the guided and soul cube projectiles neither    }
{  (idBFGProjectile: Projectile.Bfg).                                          }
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
unit DelphiDoom.D3Game.Projectile;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.PhysicsRigidBody,
  DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.DamageEffect.Intf,
  DelphiDoom.D3Game.ProjectileStats.Intf, DelphiDoom.Decl.Particle.Intf, DelphiDoom.D3Game.SmokeEmitter.Intf,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>projectileState_t</summary>
  TD3ProjectileState = (Spawned, Created, Launched, Fizzled, Exploded);

  /// <summary>
  ///   idProjectile: a missile (bullet, rocket, plasma bolt, grenade) on a rigid body. The owner (a weapon of the
  ///   player, a monster) calls <c>Create</c> and <c>Launch</c>; the body calls <c>Collide</c> when it hits something,
  ///   which damages it, leaves the damage effect (the wound of an entity that bleeds, or the impact sound and the
  ///   decal of the surface) and explodes.
  ///   <para>Differences: a projectile with no clip model (no <c>size</c>, <c>mins</c>/<c>maxs</c> or collision
  ///   model) has no body and does not fly; a player's noclip and the doors that a projectile opens in multiplayer
  ///   are not ported (a hit of an actor counts for a player owner, with its power ups); the volume of the bounce
  ///   sound is not set
  ///   (there is no mixer volume per sound here).</para>
  /// </summary>
  TD3Projectile = class(TD3Entity)
  strict private
    FGravity: ID3GravityCVar;
    // nil: nothing counts the projectiles
    FStats: ID3ProjectileStats;
    FBody: TD3PhysicsRigidBody;
    // the physics object is owned by the entity; the interface keeps it alive while it is the entity's physics
    FBodyReference: ID3Physics;
    FOwner: TD3EntityPtr;
    FState: TD3ProjectileState;
    FDamagePower: Single;
    FThrust: Single;
    FThrustEnd: Integer;
    FDetonateOnWorld: Boolean;
    FDetonateOnActor: Boolean;
    FRandomShaderSpin: Boolean;
    FIsTracer: Boolean;
    FNoSplashDamage: Boolean;
    FSmokeFly: Boolean;
    // nil: the smoke is not emitted (the number of EmitSmoke is drawn all the same)
    FSmoke: ID3SmokeEmitter;
    FSmokeFlyParticle: IDeclParticle;
    FSmokeFlyTime: Integer;
    FLightStartTime: Integer;
    FLightEndTime: Integer;
    FExplodeEvent: TDoomScriptEventDef;
    FFizzleEvent: TDoomScriptEventDef;
    FRadiusDamageEvent: TDoomScriptEventDef;
    FProjectileStateEvent: TDoomScriptEventDef;
    procedure SpawnProjectile;
    function GameGravity: TIdVec3;
    function IsActorEntity(const AEntity: TD3Entity): Boolean;
    function ZeroCollision: TCollisionTrace;
    procedure EventExplode;
    procedure EventTouch(const AOther: TD3Entity);
    procedure EventGetProjectileState;
    class function EventDefs(const ARegistry: TDoomScriptEventRegistry): TArray<TDoomScriptEventDef>; static;
  protected
    /// <summary>idVec3::ToMat3: the vector as the first row, a perpendicular left and their cross product</summary>
    class function VectorToMat3(const AVector: TIdVec3): TIdMat3; static;
    /// <summary>The axis of the model with its z axis along the direction (the swap of idProjectile::Launch)</summary>
    class function ModelAxis(const ADir: TIdVec3): TIdMat3; static;
    /// <summary>The state set by a subclass without the rest of Fizzle or Explode (idSoulCubeMissile)</summary>
    procedure SetProjectileState(const AState: TD3ProjectileState);
    /// <summary>projectileFlags.noSplashDamage: Explode does no splash damage (idBFGProjectile sets it)</summary>
    property NoSplashDamage: Boolean read FNoSplashDamage write FNoSplashDamage;
    /// <summary>smokeFlyTime: 0 stops the fly smoke (idSoulCubeMissile::ReturnToOwner)</summary>
    property SmokeFlyTime: Integer read FSmokeFlyTime write FSmokeFlyTime;
    /// <summary>The smoke of the game; nil when the game emits none</summary>
    property Smoke: ID3SmokeEmitter read FSmoke;
  public
    /// <summary>
    ///   A projectile of the game. <c>AGravity</c> may be nil (the default gravity), <c>AStats</c> too (nothing counts
    ///   the launches and the explosions), <c>ASmoke</c> too (the fly smoke is not emitted)
    /// </summary>
    constructor Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
      const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats = nil;
      const ASmoke: ID3SmokeEmitter = nil);
    /// <summary>idProjectile::Spawn (the spawn of idEntity runs first): the body at rest, with no contents</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines of idProjectile</summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry); static;
    /// <summary>Declares <c>idProjectile</c> (superclass <c>idEntity</c>) with its events</summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
      const AStats: ID3ProjectileStats = nil; const ASmoke: ID3SmokeEmitter = nil);
    /// <summary>
    ///   idProjectile::Create: the projectile at <c>AStart</c> with the z axis of its model along <c>ADir</c>, with
    ///   its owner (whose clip model it does not hit)
    /// </summary>
    procedure CreateProjectile(const AOwner: TD3Entity; const AStart, ADir: TIdVec3);
    /// <summary>
    ///   idProjectile::Launch: the body takes the mass, frictions, bounce, gravity, contents and velocity of the
    ///   spawn arguments; with no fuse the physics runs once and the projectile goes after <c>remove_time</c>,
    ///   otherwise it explodes or fizzles after the fuse (less the time since the fire)
    /// </summary>
    procedure Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire: Single;
      const ALaunchPower: Single = 1.0; const ADamagePower: Single = 1.0); virtual;
    /// <summary>idProjectile::Think: the physics and the fly smoke (the thruster and the light are not ported)</summary>
    procedure Think; override;
    /// <summary>All the projectiles go</summary>
    function GoesForCinematic: Boolean; override;
    /// <summary>
    ///   idProjectile::Collide: on a surface that asks for no impact the projectile goes; on an actor or the world
    ///   it detonates if its keys say so (otherwise it bounces); it damages what takes damage, leaves the damage
    ///   effect if <c>impact_damage_effect</c> and explodes
    /// </summary>
    function Collide(const ACollision: TCollisionTrace; const AVelocity: TIdVec3): Boolean; override;
    /// <summary>idProjectile::AddDefaultDamageEffect: DefaultDamageEffect on the projectile itself</summary>
    procedure AddDefaultDamageEffect(const ACollision: TCollisionTrace; const AVelocity: TIdVec3);
    /// <summary>idProjectile::Killed: explodes with <c>detonate_on_death</c>, fizzles otherwise</summary>
    procedure Killed(const ADamage: Integer); override;
    /// <summary>idProjectile::Fizzle: the fizzle sound, the projectile hides and goes after <c>remove_time</c></summary>
    procedure Fizzle;
    /// <summary>
    ///   idProjectile::Explode: the explosion sound, the projectile hides 2 units off the surface, takes the
    ///   detonation model of the surface type (and shows it), binds to the entity hit with <c>bindOnImpact</c> and goes
    ///   after <c>remove_time</c> (3 seconds at least with a model)
    /// </summary>
    procedure Explode(const ACollision: TCollisionTrace; const AIgnore: TD3Entity); virtual;
    /// <summary>
    ///   idProjectile::Event_RadiusDamage: the splash damage of <c>def_splash_damage</c> around the projectile, by
    ///   the projectile and its owner, with the damage scale of the launch; nothing in a game with no splash damage
    /// </summary>
    procedure RadiusDamage(const AIgnore: TD3Entity);
    /// <summary>idProjectile::GetOwner</summary>
    function GetOwner: TD3Entity;
    /// <summary>
    ///   idProjectile::Save: the owner, the flags, the thrust, the times of the light, the fly smoke, the state, the
    ///   damage power and the body (the light itself and the thruster are not ported)
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idProjectile::Restore over the projectile spawned again by the restore (a projectile is born after the map):
    ///   the body of the spawn takes the state of the save and the owner of its clip model.
    ///   <para>Difference: with a fly smoke the original emits one particle with gameLocal.random.RandomFloat() (after
    ///   the seed of the save: the restored game drew one number more); here no particle and no number, as no
    ///   restore of the port draws.</para>
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>True: a projectile in the air or in a hand at the save is spawned again by the restore</summary>
    function RespawnsForRestore: Boolean; override;
    /// <summary>The state of the projectile</summary>
    property State: TD3ProjectileState read FState;
    /// <summary>The body; nil if the projectile has no clip model</summary>
    property Body: TD3PhysicsRigidBody read FBody;
    /// <summary>The damage scale of the launch</summary>
    property DamagePower: Single read FDamagePower;
    /// <summary>The tracer model was taken (key <c>tracers</c> and a random number above one half)</summary>
    property IsTracer: Boolean read FIsTracer;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.IdLib.Math.Math, DelphiDoom.Decl.Material.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Clip,
  DelphiDoom.D3Game.SurfaceTypes, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.AFAttachment,
  DelphiDoom.D3Game.JointClipIds, DelphiDoom.D3Game.RadiusDamage.Intf, DelphiDoom.D3Game.AIAlert,
  DelphiDoom.D3Game.PlayerPowerUps;

const
  SProjectileClass = 'idProjectile';
  SExplode = '<explode>';
  SFizzle = '<fizzle>';
  SRadiusDamage = '<radiusdmg>';
  SGetProjectileState = 'getProjectileState';
  SInvalidMass = 'Invalid mass on ''%s''' + #10;
  SNoImpact = 'Projectile collision no impact' + #10;
  SRemoveTime = 'remove_time';
  SDefaultRemoveTime = '1500';
  BOUNCE_SOUND_MIN_VELOCITY: Single = 200.0;
  DETONATION_OFFSET: Single = 2.0;
  MODEL_REMOVE_TIME = 3000;
  DIVERSITY_SCALE: Single = 0.5;
  HALF: Single = 0.5;
  // the 0.10 of ( delay + 0.10 ) * 1000 in idProjectile::Explode
  SPLASH_REMOVE_DELAY: Double = 0.10;
  // the default of g_gravity
  DEFAULT_GRAVITY = 1066.0;
  SSaveBody: AnsiString = 'idProjectile::Restore: the rigid body differs from the save';
  SSaveState = 'idProjectile::Restore: invalid state (%d)';

constructor TD3Projectile.Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
  const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats; const ASmoke: ID3SmokeEmitter);
var
  LEvents: TArray<TDoomScriptEventDef>;
begin
  inherited Create(AGame, AGame);
  FGravity := AGravity;
  FStats := AStats;
  FSmoke := ASmoke;
  FState := TD3ProjectileState.Spawned;
  FDamagePower := 1.0;
  LEvents := EventDefs(ARegistry);
  FExplodeEvent := LEvents[0];
  FFizzleEvent := LEvents[1];
  FRadiusDamageEvent := LEvents[2];
  FProjectileStateEvent := LEvents[3];
end;

class function TD3Projectile.EventDefs(const ARegistry: TDoomScriptEventRegistry): TArray<TDoomScriptEventDef>;
begin
  // a definition that exists (the event catalog of the game) is shared
  Result := [
    ARegistry.Define(SExplode),
    ARegistry.Define(SFizzle),
    ARegistry.Define(SRadiusDamage, 'e'),
    ARegistry.Define(SGetProjectileState, '', 'd')];
end;

class procedure TD3Projectile.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
  const AStats: ID3ProjectileStats; const ASmoke: ID3SmokeEmitter);
var
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
  LGravity: ID3GravityCVar;
  LStats: ID3ProjectileStats;
  LSmoke: ID3SmokeEmitter;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  LGravity := AGravity;
  LStats := AStats;
  LSmoke := ASmoke;
  DeclareEvents(AClasses.Declare(SProjectileClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Projectile.Create(LGame, LRegistry, LGravity, LStats, LSmoke);
    end, TD3Projectile.SpawnClass), AEvents, ARegistry);
end;

class procedure TD3Projectile.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry);
var
  LDefs: TArray<TDoomScriptEventDef>;
begin
  LDefs := EventDefs(ARegistry);
  AType.AddEvent(LDefs[0],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Projectile(ATarget).EventExplode;
    end);
  AType.AddEvent(LDefs[1],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Projectile(ATarget).Fizzle;
    end);
  AType.AddEvent(LDefs[2],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Projectile(ATarget).RadiusDamage(TD3Projectile(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(LDefs[3],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Projectile(ATarget).EventGetProjectileState;
    end);
  AType.AddEvent(AEvents.Touch,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Projectile(ATarget).EventTouch(TD3Projectile(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

class procedure TD3Projectile.SpawnClass(const AInstance: TD3Class);
begin
  TD3Projectile(AInstance).SpawnProjectile;
end;

procedure TD3Projectile.SpawnProjectile;
var
  LClip: TD3Clip;
  LModel: TD3ClipModel;
begin
  LClip := nil;
  if Assigned(Game) then
    LClip := Game.GetClip;
  if not Assigned(LClip) or not Assigned(GetPhysics.GetClipModel) then
    Exit;

  LModel := TD3ClipModel.Create(GetPhysics.GetClipModel);
  FBody := TD3PhysicsRigidBody.Create(CreatePhysicsHost, Game, LClip, Self);
  FBodyReference := FBody;
  FBody.SetBody(LModel, 1.0);
  FBody.SetOrigin(GetPhysics.GetOrigin);
  FBody.SetAxis(GetPhysics.GetAxis);
  FBody.SetContents(0);
  FBody.SetClipMask(0);
  FBody.PutToRest;
  SetPhysics(FBody);
end;

procedure TD3Projectile.SetProjectileState(const AState: TD3ProjectileState);
begin
  FState := AState;
end;

function TD3Projectile.GetOwner: TD3Entity;
begin
  Result := FOwner.GetEntity(Game);
end;

class procedure TD3Projectile.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LProjectile: TD3Projectile;
  LSmokeName: AnsiString;
begin
  LProjectile := TD3Projectile(AInstance);
  ASave.WriteInt(LProjectile.FOwner.Value);
  // projectileFlags
  ASave.WriteBool(LProjectile.FDetonateOnWorld);
  ASave.WriteBool(LProjectile.FDetonateOnActor);
  ASave.WriteBool(LProjectile.FRandomShaderSpin);
  ASave.WriteBool(LProjectile.FIsTracer);
  ASave.WriteBool(LProjectile.FNoSplashDamage);
  ASave.WriteFloat(LProjectile.FThrust);
  ASave.WriteInt(LProjectile.FThrustEnd);
  ASave.WriteInt(LProjectile.FLightStartTime);
  ASave.WriteInt(LProjectile.FLightEndTime);
  // WriteParticle writes the name of the declaration; the flag is the smokeFly != NULL of the original, which the
  // port keeps also when the game has no smoke (the random number of EmitSmoke is drawn all the same)
  ASave.WriteBool(LProjectile.FSmokeFly);
  LSmokeName := '';
  if LProjectile.FSmokeFly then
    LSmokeName := LProjectile.SpawnArgs.GetString('smoke_fly');
  ASave.WriteString(LSmokeName);
  ASave.WriteInt(LProjectile.FSmokeFlyTime);
  ASave.WriteInt(Ord(LProjectile.FState));
  ASave.WriteFloat(LProjectile.FDamagePower);
  ASave.WriteBool(Assigned(LProjectile.FBody));
  if Assigned(LProjectile.FBody) then
    LProjectile.FBody.SaveTo(ASave);
end;

class procedure TD3Projectile.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LProjectile: TD3Projectile;
  LSmokeName: AnsiString;
  LState: Integer;
begin
  LProjectile := TD3Projectile(AInstance);
  LProjectile.FOwner := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LProjectile.FDetonateOnWorld := ARestore.ReadBool;
  LProjectile.FDetonateOnActor := ARestore.ReadBool;
  LProjectile.FRandomShaderSpin := ARestore.ReadBool;
  LProjectile.FIsTracer := ARestore.ReadBool;
  LProjectile.FNoSplashDamage := ARestore.ReadBool;
  LProjectile.FThrust := ARestore.ReadFloat;
  LProjectile.FThrustEnd := ARestore.ReadInt;
  LProjectile.FLightStartTime := ARestore.ReadInt;
  LProjectile.FLightEndTime := ARestore.ReadInt;
  LProjectile.FSmokeFly := ARestore.ReadBool;
  LSmokeName := ARestore.ReadString;
  LProjectile.FSmokeFlyParticle := nil;
  if (LSmokeName <> '') and Assigned(LProjectile.FSmoke) then
    LProjectile.FSmokeFlyParticle := LProjectile.FSmoke.FindSmoke(LSmokeName);
  LProjectile.FSmokeFlyTime := ARestore.ReadInt;
  LState := ARestore.ReadInt;
  if (LState < Ord(Low(TD3ProjectileState))) or (LState > Ord(High(TD3ProjectileState))) then
    ARestore.Error(AnsiString(Format(SSaveState, [LState])));
  LProjectile.FState := TD3ProjectileState(LState);
  LProjectile.FDamagePower := ARestore.ReadFloat;
  // the spawn made the body (SpawnProjectile): a projectile with no clip model has none, in the save and here
  if ARestore.ReadBool <> Assigned(LProjectile.FBody) then
    ARestore.Error(SSaveBody);
  if Assigned(LProjectile.FBody) then
  begin
    LProjectile.FBody.RestoreFrom(ARestore);
    // physicsObj.GetClipModel()->SetOwner( owner ) of Create: the clip model does not hit its owner
    LProjectile.FBody.GetClipModel.Owner := LProjectile.GetOwner;
  end;
  // the original emits here one particle of the fly smoke with gameLocal.random.RandomFloat(): not done, the restore
  // of the port draws no number (TD3GameSaveGame checks it); the next Think emits the smoke
end;

function TD3Projectile.RespawnsForRestore: Boolean;
begin
  Result := True;
end;

function TD3Projectile.GameGravity: TIdVec3;
var
  LGravity: Single;
begin
  LGravity := DEFAULT_GRAVITY;
  if Assigned(FGravity) then
    LGravity := FGravity.GetGravity;
  Result := TIdVec3.Create(0, 0, -LGravity);
end;

class function TD3Projectile.VectorToMat3(const AVector: TIdVec3): TIdMat3;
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

class function TD3Projectile.ModelAxis(const ADir: TIdVec3): TIdMat3;
var
  LAxis: TIdMat3;
begin
  LAxis := VectorToMat3(ADir);
  Result := TIdMat3.Create(-LAxis.Rows[2], LAxis.Rows[1], LAxis.Rows[0]);
end;

function TD3Projectile.IsActorEntity(const AEntity: TD3Entity): Boolean;
begin
  // IsType( idActor::Type ): idPlayer is an idActor in the original
  Result := AEntity.IsActor or
    ((AEntity is TD3AFAttachment) and (TD3AFAttachment(AEntity).GetBody is TD3Actor));
end;

procedure TD3Projectile.CreateProjectile(const AOwner: TD3Entity; const AStart, ADir: TIdVec3);
var
  LAxis: TIdMat3;
begin
  Unbind;

  // align z-axis of model with the direction
  LAxis := ModelAxis(ADir);
  if Assigned(FBody) then
  begin
    FBody.SetOrigin(AStart);
    FBody.SetAxis(LAxis);
    FBody.GetClipModel.Owner := AOwner;
  end;

  FOwner := TD3EntityPtr.Make(Game, AOwner);

  // the light of the projectile (mtr_light_shader) is not ported
  FLightStartTime := 0;
  FLightEndTime := 0;
  FSmokeFlyTime := 0;
  FDamagePower := 1.0;

  UpdateModelTransform;

  FState := TD3ProjectileState.Created;
end;

procedure TD3Projectile.Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire: Single;
  const ALaunchPower: Single; const ADamagePower: Single);
var
  LFuse, LEndThrust, LSpeed: Single;
  LLinearFriction, LAngularFriction, LContactFriction, LBounce, LMass, LGravity: Single;
  LVelocity, LGravityVector: TIdVec3;
  LAngularVelocity: TIdAngles;
  LAxis: TIdMat3;
  LContents, LClipMask, LLength: Integer;
  LTracers: Boolean;
begin
  FThrust := SpawnArgs.GetFloat('thrust');
  LEndThrust := SpawnArgs.GetFloat('thrust_end');

  LVelocity := SpawnArgs.GetVector('velocity', '0 0 0');
  LSpeed := LVelocity.Length * ALaunchPower;

  FDamagePower := ADamagePower;

  LAngularVelocity := SpawnArgs.GetAngles('angular_velocity', '0 0 0');

  LLinearFriction := SpawnArgs.GetFloat('linear_friction');
  LAngularFriction := SpawnArgs.GetFloat('angular_friction');
  LContactFriction := SpawnArgs.GetFloat('contact_friction');
  LBounce := SpawnArgs.GetFloat('bounce');
  LMass := SpawnArgs.GetFloat('mass');
  LGravity := SpawnArgs.GetFloat('gravity');
  LFuse := SpawnArgs.GetFloat('fuse');

  FDetonateOnWorld := SpawnArgs.GetBool('detonate_on_world');
  FDetonateOnActor := SpawnArgs.GetBool('detonate_on_actor');
  FRandomShaderSpin := SpawnArgs.GetBool('random_shader_spin');

  if LMass <= 0 then
    World.Error(AnsiString(Format(SInvalidMass, [string(GetEntityDefName)])));

  FThrust := FThrust * LMass;
  // SEC2MS is idMath::FtoiFast: round to nearest
  FThrustEnd := TIdMath.FtoiFast(LEndThrust * D3_SEC2MS) + Game.GetTime;

  FLightStartTime := 0;
  FLightEndTime := 0;

  if Health <> 0 then
    TakeDamage := True;

  LGravityVector := GameGravity;
  LGravityVector.NormalizeFast;

  Unbind;

  // align z-axis of model with the direction
  LAxis := ModelAxis(ADir);

  LContents := 0;
  LClipMask := CONTENTS_SOLID or CONTENTS_RENDERMODEL;
  if SpawnArgs.GetBool('detonate_on_trigger') then
    LContents := LContents or CONTENTS_TRIGGER;
  if not SpawnArgs.GetBool('no_contents') then
  begin
    LContents := LContents or CONTENTS_PROJECTILE;
    LClipMask := LClipMask or CONTENTS_PROJECTILE;
  end;

  // the random number only with the key, as the && of the original
  LTracers := SpawnArgs.GetBool('tracers');
  if LTracers and (Game.RandomFloat > HALF) then
  begin
    SetModel(SpawnArgs.GetString('model_tracer'));
    FIsTracer := True;
  end;

  if Assigned(FBody) then
  begin
    FBody.SetMass(LMass);
    FBody.SetFriction(LLinearFriction, LAngularFriction, LContactFriction);
    if LContactFriction = 0 then
      FBody.NoContact;
    FBody.SetBouncyness(LBounce);
    FBody.SetGravity(LGravityVector * LGravity);
    FBody.SetContents(LContents);
    FBody.SetClipMask(LClipMask);
    FBody.SetLinearVelocity(LAxis.Rows[2] * LSpeed + APushVelocity);
    FBody.SetAngularVelocity(TIdRotationConversions.AnglesToAngularVelocity(LAngularVelocity) * LAxis);
    FBody.SetOrigin(AStart);
    FBody.SetAxis(LAxis);
  end;

  if LFuse <= 0 then
  begin
    // run physics for 1 second
    RunPhysics;
    PostEventMS(Game.GetEvents.Remove, SpawnArgs.GetInt(SRemoveTime, SDefaultRemoveTime));
  end
  else
  begin
    LFuse := LFuse - ATimeSinceFire;
    if LFuse < 0 then
      LFuse := 0;
    if SpawnArgs.GetBool('detonate_on_fuse') then
      PostEventSec(FExplodeEvent, LFuse)
    else
      PostEventSec(FFizzleEvent, LFuse);
  end;

  if FIsTracer then
    StartSound('snd_tracer', D3_SND_CHANNEL_BODY, 0, LLength)
  else
    StartSound('snd_fly', D3_SND_CHANNEL_BODY, 0, LLength);

  FSmokeFlyTime := 0;
  FSmokeFlyParticle := nil;
  FSmokeFly := SpawnArgs.GetString('smoke_fly') <> '';
  if FSmokeFly then
  begin
    if Assigned(FSmoke) then
      FSmokeFlyParticle := FSmoke.FindSmoke(SpawnArgs.GetString('smoke_fly'));
    FSmokeFlyTime := Game.GetTime;
  end;

  // used for the plasma bolts but may have other uses as well
  if FRandomShaderSpin then
    SetShaderParm(D3_SHADERPARM_ACTIVE, Game.RandomFloat * DIVERSITY_SCALE);

  UpdateModelTransform;

  FState := TD3ProjectileState.Launched;
  if Assigned(FStats) then
    FStats.NoteLaunched;
end;

function TD3Projectile.GoesForCinematic: Boolean;
begin
  Result := True;
end;

procedure TD3Projectile.Think;
var
  LDiversity: Single;
  LDir: TIdVec3;
begin
  // the thruster (idForce_Constant) is not ported: thrust does nothing
  RunPhysics;

  // add the particles; without the smoke of the game the number of EmitSmoke is drawn all the same
  if FSmokeFly and (FSmokeFlyTime <> 0) and not IsHidden then
  begin
    LDiversity := Game.RandomFloat;
    if Assigned(FSmoke) then
    begin
      LDir.Zero;
      if Assigned(FBody) then
        LDir := -FBody.GetLinearVelocity;
      LDir.Normalize;
      if not FSmoke.EmitSmoke(FSmokeFlyParticle, FSmokeFlyTime, LDiversity, GetPhysics.GetOrigin,
        VectorToMat3(LDir)) then
        FSmokeFlyTime := Game.GetTime;
    end;
  end;
end;

function TD3Projectile.Collide(const ACollision: TCollisionTrace; const AVelocity: TIdVec3): Boolean;
var
  LEntity: TD3Entity;
  LIgnore: TD3Entity;
  LOwner: TD3Entity;
  LDamageDefName: AnsiString;
  LDir: TIdVec3;
  LPush, LDamageScale: Single;
  LLength: Integer;
begin
  Result := True;
  if FState in [TD3ProjectileState.Exploded, TD3ProjectileState.Fizzled] then
    Exit;

  // remove projectile when a 'noimpact' surface is hit
  if TD3SurfaceTypes.IsNoImpact(ACollision.C.Material) then
  begin
    PostEventMS(Game.GetEvents.Remove, 0);
    Game.Printf(SNoImpact);
    Exit;
  end;

  // get the entity the projectile collided with
  LEntity := Game.GetEntityByNumber(ACollision.C.EntityNum);
  if (LEntity = GetOwner) or not Assigned(LEntity) then
    Exit;

  // direction of projectile
  LDir := AVelocity;
  LDir.Normalize;

  // projectiles can apply an additional impulse next to the rigid body physics impulse
  if SpawnArgs.GetFloat('push', '0', LPush) and (LPush > 0) then
    LEntity.ApplyImpulse(ACollision.C.Id, ACollision.C.Point, LDir * LPush);

  if IsActorEntity(LEntity) then
  begin
    if not FDetonateOnActor then
      Exit(False);
  end
  else if not FDetonateOnWorld then
  begin
    if not StartSound('snd_ricochet', D3_SND_CHANNEL_ITEM, 0, LLength) and
      (AVelocity.Length > BOUNCE_SOUND_MIN_VELOCITY) then
      StartSound('snd_bounce', D3_SND_CHANNEL_ANY, 0, LLength);
    Exit(False);
  end;

  SetOrigin(ACollision.EndPos);
  SetAxis(ACollision.EndAxis);

  // unlink the clip model because we no longer need it
  GetPhysics.UnlinkClip;

  LDamageDefName := SpawnArgs.GetString('def_damage');

  LIgnore := nil;

  // if the hit entity takes damage
  if LEntity.TakeDamage then
  begin
    if FDamagePower <> 0 then
      LDamageScale := FDamagePower
    else
      LDamageScale := 1.0;
    // if the projectile owner is a player and the projectile hit an actor
    LOwner := GetOwner;
    if Assigned(LOwner) and LOwner.IsPlayer and LEntity.IsActor then
    begin
      LOwner.AddProjectileHits(1);
      LDamageScale := LDamageScale * LOwner.PowerUpModifier(D3_POWERUP_MODIFIER_PROJECTILE_DAMAGE);
    end;
    if LDamageDefName <> '' then
    begin
      LEntity.Damage(Self, GetOwner, LDir, LDamageDefName, LDamageScale,
        TD3JointClipIds.ToJoint(ACollision.C.Id));
      LIgnore := LEntity;
    end;
  end;

  // if the projectile causes a damage effect
  if SpawnArgs.GetBool('impact_damage_effect') then
  begin
    // if the hit entity has a special damage effect
    if LEntity.SpawnArgs.GetBool('bleed') then
      LEntity.AddDamageEffect(ACollision, AVelocity, LDamageDefName)
    else
      AddDefaultDamageEffect(ACollision, AVelocity);
  end;

  Explode(ACollision, LIgnore);
end;

procedure TD3Projectile.AddDefaultDamageEffect(const ACollision: TCollisionTrace; const AVelocity: TIdVec3);
var
  LEffects: ID3DamageEffects;
begin
  LEffects := Game.GetDamageEffects;
  if Assigned(LEffects) then
    LEffects.DefaultEffect(DamageEffectTarget, SpawnArgs, ACollision, AVelocity);
end;

function TD3Projectile.ZeroCollision: TCollisionTrace;
begin
  Result := Default(TCollisionTrace);
  Result.EndAxis := GetPhysics.GetAxis;
  Result.EndPos := GetPhysics.GetOrigin;
  Result.C.Point := Result.EndPos;
  Result.C.Normal.Z := 1;
end;

procedure TD3Projectile.Killed(const ADamage: Integer);
begin
  if SpawnArgs.GetBool('detonate_on_death') then
  begin
    Explode(ZeroCollision, nil);
    // the ClearContacts of the original is private to the rigid body here: PutToRest only
    if Assigned(FBody) then
      FBody.PutToRest;
  end
  else
    Fizzle;
end;

procedure TD3Projectile.Fizzle;
var
  LLength: Integer;
begin
  if FState in [TD3ProjectileState.Exploded, TD3ProjectileState.Fizzled] then
    Exit;

  StopSound(D3_SND_CHANNEL_BODY);
  StartSound('snd_fizzle', D3_SND_CHANNEL_BODY, 0, LLength);

  // we need to work out how long the effects last and then remove them at that time
  FSmokeFlyTime := 0;

  TakeDamage := False;
  if Assigned(FBody) then
  begin
    FBody.SetContents(0);
    FBody.UnlinkClip;
    FBody.PutToRest;
  end;

  Hide;

  FState := TD3ProjectileState.Fizzled;
  if Assigned(FStats) then
    FStats.NoteFizzled;

  CancelEvent(FFizzleEvent);
  PostEventMS(Game.GetEvents.Remove, SpawnArgs.GetInt(SRemoveTime, SDefaultRemoveTime));
end;

procedure TD3Projectile.Explode(const ACollision: TCollisionTrace; const AIgnore: TD3Entity);
var
  LExplodeSound, LFxName, LLightShader: AnsiString;
  LNormal: TIdVec3;
  LRemoveTime, LSurfaceType, LLength: Integer;
  LHit: TD3Entity;
  LDelay, LDelayTime: Single;
  LRemoveDelay: Double;
begin
  if FState in [TD3ProjectileState.Exploded, TD3ProjectileState.Fizzled] then
    Exit;

  // stop sound
  StopSound(D3_SND_CHANNEL_BODY2);

  // play explode sound
  case Trunc(FDamagePower) of
    2: LExplodeSound := 'snd_explode2';
    3: LExplodeSound := 'snd_explode3';
    4: LExplodeSound := 'snd_explode4';
  else
    LExplodeSound := 'snd_explode';
  end;
  StartSound(LExplodeSound, D3_SND_CHANNEL_BODY, 0, LLength);

  FSmokeFlyTime := 0;

  Hide;

  if SpawnArgs.GetVector('detonation_axis', '', LNormal) then
    GetPhysics.SetAxis(VectorToMat3(LNormal));
  GetPhysics.SetOrigin(ACollision.EndPos +
    ACollision.C.Normal * DETONATION_OFFSET);

  // default remove time
  LRemoveTime := SpawnArgs.GetInt(SRemoveTime, SDefaultRemoveTime);

  // change the model, usually to a PRT
  LFxName := SpawnArgs.GetString('model_detonate');
  LSurfaceType := TD3SurfaceTypes.OfMaterialOr(ACollision.C.Material, SURFTYPE_METAL);
  if LFxName = '' then
  begin
    if (LSurfaceType = SURFTYPE_NONE) or (LSurfaceType = SURFTYPE_METAL) or (LSurfaceType = SURFTYPE_STONE) then
      LFxName := SpawnArgs.GetString('model_smokespark')
    else if LSurfaceType = SURFTYPE_RICOCHET then
      LFxName := SpawnArgs.GetString('model_ricochet')
    else
      LFxName := SpawnArgs.GetString('model_smoke');
  end;

  if LFxName <> '' then
  begin
    SetModel(LFxName);
    SetShaderParm(D3_SHADERPARM_RED, 1.0);
    SetShaderParm(D3_SHADERPARM_GREEN, 1.0);
    SetShaderParm(D3_SHADERPARM_BLUE, 1.0);
    SetShaderParm(D3_SHADERPARM_ALPHA, 1.0);
    SetShaderParm(D3_SHADERPARM_TIMEOFFSET, -Game.GetTime * D3_MS2SEC);
    SetShaderParm(D3_SHADERPARM_ACTIVE, Game.CRandomFloat);
    Show;
    if LRemoveTime < MODEL_REMOVE_TIME then
      LRemoveTime := MODEL_REMOVE_TIME;
  end;

  // explosion light: only its times (the light is not ported)
  LLightShader := SpawnArgs.GetString('mtr_explode_light_shader');
  if LLightShader <> '' then
  begin
    FLightStartTime := Game.GetTime;
    FLightEndTime := Game.GetTime + TIdMath.FtoiFast(SpawnArgs.GetFloat('explode_light_fadetime', '0.5') * D3_SEC2MS);
    BecomeActive(D3_TH_THINK);
  end;

  TakeDamage := False;
  if Assigned(FBody) then
  begin
    FBody.SetContents(0);
    FBody.PutToRest;
  end;

  FState := TD3ProjectileState.Exploded;
  if Assigned(FStats) then
    FStats.NoteExploded;

  // alert the ai
  TD3AIAlert.Notify(Game, GetOwner);

  // bind the projectile to the impact entity if necesary
  LHit := Game.GetEntityByNumber(ACollision.C.EntityNum);
  if Assigned(LHit) and SpawnArgs.GetBool('bindOnImpact') then
    Bind(LHit, True);

  // splash damage
  if not FNoSplashDamage then
  begin
    LDelay := SpawnArgs.GetFloat('delay_splash');
    if LDelay <> 0 then
    begin
      // ( delay + 0.10 ) * 1000 is a double of the original, truncated
      LDelayTime := LDelay * D3_SEC2MS;
      if LRemoveTime < LDelayTime then
      begin
        LRemoveDelay := LDelay;
        LRemoveDelay := (LRemoveDelay + SPLASH_REMOVE_DELAY) * D3_SEC2MS;
        LRemoveTime := Trunc(LRemoveDelay);
      end;
      PostEventSec(FRadiusDamageEvent, LDelay, [EntityArg(AIgnore)]);
    end
    else
      RadiusDamage(AIgnore);
  end;

  // the debris (idDebris) are not ported

  CancelEvent(FExplodeEvent);
  PostEventMS(Game.GetEvents.Remove, LRemoveTime);
end;

procedure TD3Projectile.RadiusDamage(const AIgnore: TD3Entity);
var
  LSplashDamage: AnsiString;
  LRadiusDamage: ID3RadiusDamage;
begin
  LSplashDamage := SpawnArgs.GetString('def_splash_damage');
  if LSplashDamage = '' then
    Exit;
  LRadiusDamage := Game.GetRadiusDamage;
  if Assigned(LRadiusDamage) then
    LRadiusDamage.RadiusDamage(GetPhysics.GetOrigin, Self, GetOwner, AIgnore, Self, LSplashDamage, FDamagePower);
end;

procedure TD3Projectile.EventExplode;
var
  LCollision: TCollisionTrace;
begin
  LCollision := ZeroCollision;
  AddDefaultDamageEffect(LCollision, LCollision.C.Normal);
  Explode(LCollision, nil);
end;

procedure TD3Projectile.EventTouch(const AOther: TD3Entity);
var
  LCollision: TCollisionTrace;
begin
  if IsHidden then
    Exit;
  if AOther <> GetOwner then
  begin
    LCollision := ZeroCollision;
    AddDefaultDamageEffect(LCollision, LCollision.C.Normal);
    Explode(LCollision, nil);
  end;
end;

procedure TD3Projectile.EventGetProjectileState;
begin
  if Assigned(Game.GetScriptThreads) then
    Game.GetScriptThreads.ReturnInteger(Ord(FState));
end;

end.
