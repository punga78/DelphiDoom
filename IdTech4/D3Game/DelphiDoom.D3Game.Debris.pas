{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idDebris                                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Projectile.h, Projectile.cpp (idDebris:  }
{  Spawn, Create, Launch, Think, Killed, Collide, Fizzle, Explode, the events, }
{  Save and Restore). A model with no collision model gets a box of the keys   }
{  mins and maxs (the original takes the bounds of the render model).          }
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
unit DelphiDoom.D3Game.Debris;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Collision.Types,
  DelphiDoom.Decl.Particle.Intf, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.CollisionModels.Intf, DelphiDoom.D3Game.SmokeEmitter.Intf,
  DelphiDoom.D3Game.PhysicsRigidBody, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idDebris: a piece thrown by an explosion (the barrels): a rigid body that flies with the velocity of its def,
  ///   trails its smoke and, at the end of the fuse, explodes or fizzles and goes away. Each think that trails smoke
  ///   draws one number of the game, also without the smoke of the game (the number is part of the sequence).
  /// </summary>
  TD3Debris = class(TD3Entity)
  strict private
    FGravity: ID3GravityCVar;
    FCollisionModels: ID3CollisionModels;
    FSmokeEmitter: ID3SmokeEmitter;
    FBody: TD3PhysicsRigidBody;
    FBodyReference: IInterface;
    FOwner: TD3EntityPtr;
    FSmokeFlyName: AnsiString;
    FSmokeFly: IDeclParticle;
    FSmokeFlyTime: Integer;
    FBounceSound: AnsiString;
    FExplodeEvent: TDoomScriptEventDef;
    FFizzleEvent: TDoomScriptEventDef;
    procedure SpawnDebris;
    procedure CreateBody;
    procedure StartSmoke(const AName: AnsiString);
    function EmitSmoke: Boolean;
    function GravityValue: Single;
    class function EventDefs(const ARegistry: TDoomScriptEventRegistry): TArray<TDoomScriptEventDef>; static;
  public
    /// <summary>
    ///   A debris of the world. <c>AGravity</c> (the default gravity), <c>ACollisionModels</c> (a box) and
    ///   <c>ASmokeEmitter</c> (no particle, the numbers are drawn) may be nil
    /// </summary>
    constructor Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
      const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels;
      const ASmokeEmitter: ID3SmokeEmitter);
    /// <summary>idDebris::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   Declares <c>idDebris</c> (superclass <c>idEntity</c>) with <c>&lt;explode&gt;</c> and <c>&lt;fizzle&gt;</c>;
    ///   call it before <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal; const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels;
      const ASmokeEmitter: ID3SmokeEmitter); static;
    /// <summary>idDebris::Create: the debris of the owner at that place, not solid</summary>
    procedure CreateDebris(const AOwner: TD3Entity; const AStart: TIdVec3; const AAxis: TIdMat3);
    /// <summary>
    ///   idDebris::Launch: the rigid body with the velocities of the def (scaled by random numbers with
    ///   <c>random_velocity</c>), then the fuse: removed at once (0), <c>&lt;explode&gt;</c> or
    ///   <c>&lt;fizzle&gt;</c> after it; the smoke of <c>smoke_fly</c> starts
    /// </summary>
    procedure Launch;
    /// <summary>idDebris::Think: the physics and the smoke</summary>
    procedure Think; override;
    /// <summary>idDebris::Killed: explodes with <c>detonate_on_death</c>, else fizzles</summary>
    procedure Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer); override;
    /// <summary>idDebris::Collide: the bounce sound, once</summary>
    function Collide(const ACollision: TCollisionTrace; const AVelocity: TIdVec3): Boolean; override;
    /// <summary>idDebris::Fizzle: the debris hides and goes away (nothing if hidden)</summary>
    procedure Fizzle;
    /// <summary>idDebris::Explode: the debris hides and goes away (nothing if hidden)</summary>
    procedure Explode;
    /// <summary>idDebris::Save: the owner, the rigid body, the smoke and the bounce sound</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idDebris::Restore; the rigid body of the save is made first when the debris has none (spawned again by the
    ///   restore, without Launch)
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>True: a debris spawned again by the restore gets the body of the save (RestoreClass)</summary>
    function RespawnsForRestore: Boolean; override;
    /// <summary>The rigid body; nil until <c>Launch</c> or without the clip of the game</summary>
    property Body: TD3PhysicsRigidBody read FBody;
    /// <summary>smokeFlyTime: the start of the smoke, 0 when there is none</summary>
    property SmokeFlyTime: Integer read FSmokeFlyTime;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Conversions, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.TraceModel,
  DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.Types;

const
  SDebrisClass = 'idDebris';
  SExplode = '<explode>';
  SFizzle = '<fizzle>';
  SInvalidMass = 'Invalid mass on ''%s''' + #10;
  SSaveBody: AnsiString = 'idDebris::Restore: the rigid body differs from the save';
  D3_DEFAULT_GRAVITY: Single = 1066.0;
  D3_RANDOM_VELOCITY_BASE: Single = 0.5;
  MASK_SOLID = CONTENTS_SOLID;

constructor TD3Debris.Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
  const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels; const ASmokeEmitter: ID3SmokeEmitter);
var
  LEvents: TArray<TDoomScriptEventDef>;
begin
  inherited Create(AGame, AGame);
  FGravity := AGravity;
  FCollisionModels := ACollisionModels;
  FSmokeEmitter := ASmokeEmitter;
  LEvents := EventDefs(ARegistry);
  FExplodeEvent := LEvents[0];
  FFizzleEvent := LEvents[1];
end;

class function TD3Debris.EventDefs(const ARegistry: TDoomScriptEventRegistry): TArray<TDoomScriptEventDef>;
begin
  Result := [ARegistry.Define(SExplode), ARegistry.Define(SFizzle)];
end;

class procedure TD3Debris.Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal; const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels;
  const ASmokeEmitter: ID3SmokeEmitter);
var
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
  LGravity: ID3GravityCVar;
  LCollisionModels: ID3CollisionModels;
  LSmokeEmitter: ID3SmokeEmitter;
  LDefs: TArray<TDoomScriptEventDef>;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  LGravity := AGravity;
  LCollisionModels := ACollisionModels;
  LSmokeEmitter := ASmokeEmitter;
  LType := AClasses.Declare(SDebrisClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Debris.Create(LGame, LRegistry, LGravity, LCollisionModels, LSmokeEmitter);
    end, TD3Debris.SpawnClass);
  LDefs := EventDefs(ARegistry);
  LType.AddEvent(LDefs[0],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Debris(ATarget).Explode;
    end);
  LType.AddEvent(LDefs[1],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Debris(ATarget).Fizzle;
    end);
end;

class procedure TD3Debris.SpawnClass(const AInstance: TD3Class);
begin
  TD3Debris(AInstance).SpawnDebris;
end;

procedure TD3Debris.SpawnDebris;
begin
  FOwner := TD3EntityPtr.Make(Game, nil);
  FSmokeFly := nil;
  FSmokeFlyName := '';
  FSmokeFlyTime := 0;
end;

procedure TD3Debris.CreateDebris(const AOwner: TD3Entity; const AStart: TIdVec3; const AAxis: TIdMat3);
begin
  Unbind;
  GetPhysics.SetOrigin(AStart);
  GetPhysics.SetAxis(AAxis);
  GetPhysics.SetContents(0);
  FOwner := TD3EntityPtr.Make(Game, AOwner);
  FSmokeFly := nil;
  FSmokeFlyName := '';
  FSmokeFlyTime := 0;
  FBounceSound := '';
  UpdateFromPhysics(False);
end;

function TD3Debris.GravityValue: Single;
begin
  Result := D3_DEFAULT_GRAVITY;
  if Assigned(FGravity) then
    Result := FGravity.GetGravity;
end;

procedure TD3Debris.CreateBody;
var
  LClip: TD3Clip;
  LClipModelName: AnsiString;
  LTraceModel: TTraceModel;
  LHandle: Integer;
  LMins, LMaxs: TIdVec3;
  LModel: TD3ClipModel;
begin
  LClip := Game.GetClip;
  // check if a clip model is set, else use the visual model
  LClipModelName := SpawnArgs.GetString('clipmodel', '');
  if LClipModelName = '' then
    LClipModelName := SpawnArgs.GetString('model');

  LTraceModel := TTraceModel.Create;
  try
    LHandle := 0;
    if Assigned(FCollisionModels) then
      LHandle := FCollisionModels.LoadModel(LClipModelName);
    if (LHandle = 0) or not LClip.Manager.TrmFromModel(LHandle, LTraceModel) then
    begin
      // default to a box: the original takes the bounds of the render model, here the keys of the def
      LMins := SpawnArgs.GetVector('mins', '-1 -1 -1');
      LMaxs := SpawnArgs.GetVector('maxs', '1 1 1');
      LTraceModel.SetupBox(TGeoBounds.Make(TD3ClipConvert.ToGeo(LMins), TD3ClipConvert.ToGeo(LMaxs)));
    end;
    LModel := TD3ClipModel.Create(LClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
  FBody := TD3PhysicsRigidBody.Create(CreatePhysicsHost, Game, LClip, Self);
  FBodyReference := FBody;
  FBody.SetBody(LModel, 1.0);
end;

procedure TD3Debris.Launch;
var
  LFuse: Single;
  LVelocity: TIdVec3;
  LAngularVelocity: TIdAngles;
  LLinearFriction, LAngularFriction, LContactFriction, LBounce, LMass, LGravityScale: Single;
  LGravity: TIdVec3;
  LRandomVelocity: Boolean;
  LAxis: TIdMat3;
  LOrigin: TIdVec3;
  LLength: Integer;
  LSmokeName: AnsiString;
begin
  SetShaderParm(D3_SHADERPARM_TIMEOFFSET, -(Game.GetTime * D3_MS2SEC));

  LVelocity := SpawnArgs.GetVector('velocity', '0 0 0');
  LAngularVelocity := SpawnArgs.GetAngles('angular_velocity', '0 0 0');

  LLinearFriction := SpawnArgs.GetFloat('linear_friction');
  LAngularFriction := SpawnArgs.GetFloat('angular_friction');
  LContactFriction := SpawnArgs.GetFloat('contact_friction');
  LBounce := SpawnArgs.GetFloat('bounce');
  LMass := SpawnArgs.GetFloat('mass');
  LGravityScale := SpawnArgs.GetFloat('gravity');
  LFuse := SpawnArgs.GetFloat('fuse');
  LRandomVelocity := SpawnArgs.GetBool('random_velocity');

  if LMass <= 0 then
    World.Error(AnsiString(Format(SInvalidMass, [string(GetEntityDefName)])));

  if LRandomVelocity then
  begin
    LVelocity.X := LVelocity.X * (Game.RandomFloat + D3_RANDOM_VELOCITY_BASE);
    LVelocity.Y := LVelocity.Y * (Game.RandomFloat + D3_RANDOM_VELOCITY_BASE);
    LVelocity.Z := LVelocity.Z * (Game.RandomFloat + D3_RANDOM_VELOCITY_BASE);
  end;

  if Health <> 0 then
    TakeDamage := True;

  LGravity := TIdVec3.Create(0, 0, -GravityValue);
  LGravity.NormalizeFast;
  LAxis := GetPhysics.GetAxis;
  LOrigin := GetPhysics.GetOrigin;

  Unbind;

  if Assigned(Game.GetClip) then
  begin
    CreateBody;
    FBody.GetClipModel.Owner := FOwner.GetEntity(Game);
    FBody.SetMass(LMass);
    FBody.SetFriction(LLinearFriction, LAngularFriction, LContactFriction);
    if LContactFriction = 0.0 then
      FBody.NoContact;
    FBody.SetBouncyness(LBounce);
    FBody.SetGravity(LGravity * LGravityScale);
    FBody.SetContents(0);
    FBody.SetClipMask(MASK_SOLID or CONTENTS_MOVEABLECLIP);
    FBody.SetLinearVelocity(LAxis.Rows[0] * LVelocity.X + LAxis.Rows[1] * LVelocity.Y + LAxis.Rows[2] * LVelocity.Z);
    FBody.SetAngularVelocity(TIdRotationConversions.AnglesToAngularVelocity(LAngularVelocity) * LAxis);
    FBody.SetOrigin(LOrigin);
    FBody.SetAxis(LAxis);
    SetPhysics(FBody);
  end;

  if LFuse <= 0 then
  begin
    // run physics for 1 second
    RunPhysics;
    PostEventMS(Game.GetEvents.Remove, 0);
  end
  else if SpawnArgs.GetBool('detonate_on_fuse') then
  begin
    RunPhysics;
    PostEventSec(FExplodeEvent, LFuse);
  end
  else
    PostEventSec(FFizzleEvent, LFuse);

  StartSound('snd_fly', D3_SND_CHANNEL_BODY, 0, LLength);

  FSmokeFly := nil;
  FSmokeFlyName := '';
  FSmokeFlyTime := 0;
  LSmokeName := SpawnArgs.GetString('smoke_fly');
  if LSmokeName <> '' then
  begin
    StartSmoke(LSmokeName);
    EmitSmoke;
  end;

  FBounceSound := SpawnArgs.GetString('snd_bounce');

  UpdateFromPhysics(False);
end;

procedure TD3Debris.StartSmoke(const AName: AnsiString);
begin
  // declManager->FindType( DECL_PARTICLE ) gives a default declaration: a name is always a smoke
  FSmokeFlyName := AName;
  FSmokeFly := nil;
  if Assigned(FSmokeEmitter) then
    FSmokeFly := FSmokeEmitter.FindSmoke(AName);
  FSmokeFlyTime := Game.GetTime;
end;

function TD3Debris.EmitSmoke: Boolean;
var
  LDiversity: Single;
begin
  LDiversity := Game.CRandomFloat;
  Result := True;
  if Assigned(FSmokeEmitter) and Assigned(FSmokeFly) then
    Result := FSmokeEmitter.EmitSmoke(FSmokeFly, FSmokeFlyTime, LDiversity, GetPhysics.GetOrigin, GetPhysics.GetAxis);
end;

procedure TD3Debris.Think;
begin
  // run physics
  RunPhysics;

  if (FSmokeFlyName <> '') and (FSmokeFlyTime <> 0) then
    if not EmitSmoke then
      FSmokeFlyTime := 0;
end;

procedure TD3Debris.Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
  const ALocation: Integer);
begin
  if SpawnArgs.GetBool('detonate_on_death') then
    Explode
  else
    Fizzle;
end;

function TD3Debris.Collide(const ACollision: TCollisionTrace; const AVelocity: TIdVec3): Boolean;
var
  LLength: Integer;
begin
  if FBounceSound <> '' then
    StartSoundShader(FBounceSound, D3_SND_CHANNEL_BODY, 0, LLength);
  FBounceSound := '';
  Result := False;
end;

procedure TD3Debris.Fizzle;
var
  LLength: Integer;
  LSmokeName: AnsiString;
begin
  // already exploded
  if IsHidden then
    Exit;

  StopSound(D3_SND_CHANNEL_ANY);
  StartSound('snd_fizzle', D3_SND_CHANNEL_BODY, 0, LLength);

  // fizzle FX
  LSmokeName := SpawnArgs.GetString('smoke_fuse');
  if LSmokeName <> '' then
  begin
    StartSmoke(LSmokeName);
    EmitSmoke;
  end;

  TakeDamage := False;
  GetPhysics.SetContents(0);
  if Assigned(FBody) then
    FBody.PutToRest;

  Hide;

  CancelEvent(FFizzleEvent);
  PostEventMS(Game.GetEvents.Remove, 0);
end;

procedure TD3Debris.Explode;
var
  LLength: Integer;
  LSmokeName: AnsiString;
begin
  // already exploded
  if IsHidden then
    Exit;

  StopSound(D3_SND_CHANNEL_ANY);
  StartSound('snd_explode', D3_SND_CHANNEL_BODY, 0, LLength);

  Hide;

  // these must not be "live forever" particle systems
  FSmokeFly := nil;
  FSmokeFlyName := '';
  FSmokeFlyTime := 0;
  LSmokeName := SpawnArgs.GetString('smoke_detonate');
  if LSmokeName <> '' then
  begin
    StartSmoke(LSmokeName);
    EmitSmoke;
  end;

  TakeDamage := False;
  GetPhysics.SetContents(0);
  if Assigned(FBody) then
    FBody.PutToRest;

  CancelEvent(FExplodeEvent);
  PostEventMS(Game.GetEvents.Remove, 0);
end;

class procedure TD3Debris.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LDebris: TD3Debris;
begin
  LDebris := TD3Debris(AInstance);
  ASave.WriteInt(LDebris.FOwner.Value);
  ASave.WriteBool(Assigned(LDebris.FBody));
  if Assigned(LDebris.FBody) then
    LDebris.FBody.SaveTo(ASave);
  // WriteParticle writes the name of the declaration
  ASave.WriteString(LDebris.FSmokeFlyName);
  ASave.WriteInt(LDebris.FSmokeFlyTime);
  ASave.WriteString(LDebris.FBounceSound);
end;

class procedure TD3Debris.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LDebris: TD3Debris;
  LHasBody: Boolean;
  LThinkFlags: Integer;
begin
  LDebris := TD3Debris(AInstance);
  LDebris.FOwner := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LHasBody := ARestore.ReadBool;
  // a debris born after the map is spawned again by the restore, without the Launch that made its body: the body
  // of the save is made here, as the member physicsObj of the original is there before ReadStaticObject
  if LHasBody and (not Assigned(LDebris.FBody)) and Assigned(LDebris.Game.GetClip) then
  begin
    LThinkFlags := LDebris.ThinkFlags;
    LDebris.CreateBody;
    LDebris.FBody.GetClipModel.Owner := LDebris.FOwner.GetEntity(LDebris.Game);
    LDebris.SetPhysics(LDebris.FBody);
    // the Activate of SetPhysics wakes the entity up: the flags of the save (read by idEntity) stay, a body at rest
    // does not think (BecomeInactive would count one more entity to deactivate in the game restored already)
    LDebris.RestoreThinkFlags(LThinkFlags);
  end;
  if LHasBody <> Assigned(LDebris.FBody) then
    ARestore.Error(SSaveBody);
  if Assigned(LDebris.FBody) then
    LDebris.FBody.RestoreFrom(ARestore);
  LDebris.FSmokeFlyName := ARestore.ReadString;
  LDebris.FSmokeFly := nil;
  if (LDebris.FSmokeFlyName <> '') and Assigned(LDebris.FSmokeEmitter) then
    LDebris.FSmokeFly := LDebris.FSmokeEmitter.FindSmoke(LDebris.FSmokeFlyName);
  LDebris.FSmokeFlyTime := ARestore.ReadInt;
  LDebris.FBounceSound := ARestore.ReadString;
end;

function TD3Debris.RespawnsForRestore: Boolean;
begin
  Result := True;
end;

end.
