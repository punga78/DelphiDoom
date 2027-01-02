{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idMoveable                                }
{                                                                              }
{  Port of Doom 3 (id Software): game\Moveable.h, Moveable.cpp (idMoveable:    }
{  Spawn, Hide, Show, Collide, Killed, BecomeNonSolid, EnableDamage, Think and }
{  the events). The collision model is read from a .cm file (the render        }
{  models .lwo and .ase are not converted), so a model with no .cm leaves the  }
{  entity with the static physics and a warning. The initial spline, the fx,  }
{  the volume of the bounce sound, the broken model and the snapshots are not  }
{  ported (Save, Restore: T33; idBarrel and idExplodingBarrel: own units).     }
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
unit DelphiDoom.D3Game.Moveable;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.GravityCVar.Intf,
  DelphiDoom.D3Game.CollisionModels.Intf, DelphiDoom.D3Game.PhysicsRigidBody, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idMoveable: a thing of a map that falls, can be pushed and thrown (barrels, chairs, cans). Its body is a rigid
  ///   body whose trace model is taken from the collision model of the entity.
  /// </summary>
  TD3Moveable = class(TD3Entity)
  strict private
    FGravity: ID3GravityCVar;
    FCollisionModels: ID3CollisionModels;
    // the rigid body; nil for a game with no clip or a model that cannot be loaded. The reference counts the object
    FBody: TD3PhysicsRigidBody;
    FBodyReference: IInterface;
    FBrokenModel: AnsiString;
    FDamageDefName: AnsiString;
    FMinDamageVelocity: Single;
    FMaxDamageVelocity: Single;
    FNextDamageTime: Integer;
    FNextSoundTime: Integer;
    FExplode: Boolean;
    FUnbindOnDeath: Boolean;
    FAllowStep: Boolean;
    FCanDamage: Boolean;
    FBecomeNonSolidEvent: TDoomScriptEventDef;
    FSetOwnerEvent: TDoomScriptEventDef;
    FIsAtRestEvent: TDoomScriptEventDef;
    FEnableDamageEvent: TDoomScriptEventDef;
    FSetOwnerScriptEvent: TDoomScriptEventDef;
    FSetLinearVelocityEvent: TDoomScriptEventDef;
    FSetAngularVelocityEvent: TDoomScriptEventDef;
    procedure SpawnMoveable;
    procedure SpawnBody;
    function GravityVector: TIdVec3;
    procedure BecomeNonSolid;
    procedure EventActivate;
    procedure EventSetOwnerFromSpawnArgs;
    procedure EventSetOwner(const AOwner: TD3Entity);
    procedure EventIsAtRest;
    procedure EventEnableDamage(const AEnable: Single);
    class function EventDefs(const ARegistry: TDoomScriptEventRegistry): TArray<TDoomScriptEventDef>; static;
  public
    /// <summary>A moveable of the world. <c>AGravity</c> may be nil (the default gravity)</summary>
    constructor Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
      const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels);
    /// <summary>idMoveable::Spawn (the spawn of idEntity runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   The <c>EVENT</c> lines, with <c>setOwner</c> and <c>setAngularVelocity</c> of idEntity, which only this class
    ///   answers to here, and its own <c>setLinearVelocity</c>
    /// </summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry); static;
    /// <summary>
    ///   Declares <c>idMoveable</c> (superclass <c>idEntity</c>) with its events; call it before
    ///   <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
      const ACollisionModels: ID3CollisionModels); static;
    /// <summary>idMoveable::Think: there is no initial spline to follow</summary>
    procedure Think; override;
    /// <summary>idMoveable::Hide: not solid either</summary>
    procedure Hide; override;
    /// <summary>idMoveable::Show</summary>
    procedure Show; override;
    /// <summary>idMoveable::Collide: the bounce sound and the damage to what is hit; never puts the body to rest</summary>
    function Collide(const ACollision: TCollisionTrace; const AVelocity: TIdVec3): Boolean; override;
    /// <summary>idMoveable::Killed</summary>
    procedure Killed(const ADamage: Integer); override;
    /// <summary>idMoveable::EnableDamage: with a duration, the opposite comes back after it (seconds)</summary>
    procedure EnableDamage(const AEnable: Boolean; const ADuration: Single);
    /// <summary>idMoveable::AllowStep: the key <c>allowStep</c></summary>
    property AllowStep: Boolean read FAllowStep;
    /// <summary>canDamage: it hurts what it hits</summary>
    property CanDamage: Boolean read FCanDamage;
    /// <summary>The rigid body; nil if the entity has none</summary>
    property Body: TD3PhysicsRigidBody read FBody;
    /// <summary>
    ///   idMoveable::Save (T33): the broken model, the damage def, the velocities and times of the damage and the
    ///   sound, explode, unbindOnDeath, allowStep, canDamage and the rigid body (when the entity has one). The
    ///   initial spline is not ported.
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idMoveable::Restore over the body the spawn made</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   True: a gib or an item dropped (TD3DeathDrops.DropItem, SpawnGibs) is made by its spawn; what is done to it
    ///   after (origin, axis, contents, clip mask, velocity, rest, the time of death, the removal) is in the save of
    ///   its body, of the entity and of the event queue
    /// </summary>
    function RespawnsForRestore: Boolean; override;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.IdLib.Math.Math, DelphiDoom.DoomScript.Types,
  DelphiDoom.Geometry.TraceModel, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.Types;

const
  SMoveableClass = 'idMoveable';
  SSaveBody: AnsiString = 'idMoveable::Restore: the rigid body differs from the save';
  SBecomeNonSolid = 'becomeNonSolid';
  SSetOwnerFromSpawnArgs = '<setOwnerFromSpawnArgs>';
  SIsAtRest = 'isAtRest';
  SEnableDamage = 'enableDamage';
  SSetOwner = 'setOwner';
  SSetLinearVelocity = 'setLinearVelocity';
  SSetAngularVelocity = 'setAngularVelocity';
  SNoCollisionModel = 'idMoveable ''%s'': cannot load collision model %s' + #10;

  D3_DEFAULT_GRAVITY: Single = 1066.0;
  D3_BOUNCE_SOUND_MIN_VELOCITY: Single = 80.0;
  D3_BOUNCE_SOUND_DELAY_MSEC = 500;
  D3_DAMAGE_DELAY_MSEC = 1000;
  D3_EXPLODE_REMOVE_MSEC = 1000;

constructor TD3Moveable.Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
  const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels);
var
  LEvents: TArray<TDoomScriptEventDef>;
begin
  inherited Create(AGame, AGame);
  FGravity := AGravity;
  FCollisionModels := ACollisionModels;
  FMinDamageVelocity := 100.0;
  FMaxDamageVelocity := 200.0;
  LEvents := EventDefs(ARegistry);
  FBecomeNonSolidEvent := LEvents[0];
  FSetOwnerEvent := LEvents[1];
  FIsAtRestEvent := LEvents[2];
  FEnableDamageEvent := LEvents[3];
  FSetOwnerScriptEvent := LEvents[4];
  FSetLinearVelocityEvent := LEvents[5];
  FSetAngularVelocityEvent := LEvents[6];
end;

class function TD3Moveable.EventDefs(const ARegistry: TDoomScriptEventRegistry): TArray<TDoomScriptEventDef>;
begin
  // a definition that exists (the event catalog of the game) is shared
  Result := [
    ARegistry.Define(SBecomeNonSolid),
    ARegistry.Define(SSetOwnerFromSpawnArgs),
    ARegistry.Define(SIsAtRest, '', 'd'),
    ARegistry.Define(SEnableDamage, 'f'),
    ARegistry.Define(SSetOwner, 'e'),
    ARegistry.Define(SSetLinearVelocity, 'v'),
    ARegistry.Define(SSetAngularVelocity, 'v')];
end;

class procedure TD3Moveable.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
  const ACollisionModels: ID3CollisionModels);
var
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
  LGravity: ID3GravityCVar;
  LCollisionModels: ID3CollisionModels;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  LGravity := AGravity;
  LCollisionModels := ACollisionModels;
  DeclareEvents(AClasses.Declare(SMoveableClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Moveable.Create(LGame, LRegistry, LGravity, LCollisionModels);
    end, TD3Moveable.SpawnClass), AEvents, ARegistry);
end;

class procedure TD3Moveable.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry);
var
  LDefs: TArray<TDoomScriptEventDef>;
begin
  LDefs := EventDefs(ARegistry);
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Moveable(ATarget).EventActivate;
    end);
  AType.AddEvent(LDefs[0],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Moveable(ATarget).BecomeNonSolid;
    end);
  AType.AddEvent(LDefs[1],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Moveable(ATarget).EventSetOwnerFromSpawnArgs;
    end);
  AType.AddEvent(LDefs[2],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Moveable(ATarget).EventIsAtRest;
    end);
  AType.AddEvent(LDefs[3],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Moveable(ATarget).EventEnableDamage(AArgs[0].FloatValue);
    end);
  AType.AddEvent(LDefs[4],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Moveable(ATarget).EventSetOwner(TD3Moveable(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(LDefs[5],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(TD3Moveable(ATarget).FBody) then
        TD3Moveable(ATarget).FBody.SetLinearVelocity(AArgs[0].VectorValue);
    end);
  AType.AddEvent(LDefs[6],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(TD3Moveable(ATarget).FBody) then
        TD3Moveable(ATarget).FBody.SetAngularVelocity(AArgs[0].VectorValue);
    end);
end;

class procedure TD3Moveable.SpawnClass(const AInstance: TD3Class);
begin
  TD3Moveable(AInstance).SpawnMoveable;
end;

function TD3Moveable.GravityVector: TIdVec3;
var
  LGravity: Single;
begin
  LGravity := D3_DEFAULT_GRAVITY;
  if Assigned(FGravity) then
    LGravity := FGravity.GetGravity;
  Result := TIdVec3.Create(0, 0, -LGravity);
end;

procedure TD3Moveable.SpawnMoveable;
begin
  FExplode := SpawnArgs.GetBool('explode');
  FUnbindOnDeath := SpawnArgs.GetBool('unbindondeath');

  TakeDamage := True;
  FDamageDefName := SpawnArgs.GetString('def_damage', '');
  FCanDamage := not SpawnArgs.GetBool('damageWhenActive');
  FMinDamageVelocity := SpawnArgs.GetFloat('minDamageVelocity', '100');
  FMaxDamageVelocity := SpawnArgs.GetFloat('maxDamageVelocity', '200');
  FNextDamageTime := 0;
  FNextSoundTime := 0;
  SpawnArgs.GetString('broken', '', FBrokenModel);

  SpawnBody;

  FAllowStep := SpawnArgs.GetBool('allowStep', '1');

  PostEventMS(FSetOwnerEvent, 0);
end;

procedure TD3Moveable.SpawnBody;
var
  LClip: TD3Clip;
  LClipModelName: AnsiString;
  LTraceModel: TTraceModel;
  LModel: TD3ClipModel;
  LHandle: Integer;
  LShrink: Integer;
  LDensity, LFriction, LBouncyness, LMass: Single;
  LOrigin: TIdVec3;
  LLoaded: Boolean;
begin
  LClip := nil;
  if Assigned(Game) then
    LClip := Game.GetClip;
  if (not Assigned(LClip)) or (not Assigned(FCollisionModels)) then
    Exit;

  // check if a clip model is set, else use the visual model
  LClipModelName := SpawnArgs.GetString('clipmodel', '');
  if LClipModelName = '' then
    LClipModelName := SpawnArgs.GetString('model');

  LTraceModel := TTraceModel.Create;
  try
    LHandle := FCollisionModels.LoadModel(LClipModelName);
    LLoaded := (LHandle <> 0) and LClip.Manager.TrmFromModel(LHandle, LTraceModel);
    if not LLoaded then
    begin
      // the original stops the game here
      Game.Warning(AnsiString(Format(SNoCollisionModel, [string(GetName), string(LClipModelName)])));
      Exit;
    end;

    // if the model should be shrunk
    LShrink := SpawnArgs.GetInt('clipshrink');
    if LShrink <> 0 then
      LTraceModel.Shrink(LShrink * CM_CLIP_EPSILON);
    LModel := TD3ClipModel.Create(LClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;

  // get the rigid body properties
  LDensity := EnsureRange(SpawnArgs.GetFloat('density', '0.5'), 0.001, 1000.0);
  LFriction := EnsureRange(SpawnArgs.GetFloat('friction', '0.05'), 0.0, 1.0);
  LBouncyness := EnsureRange(SpawnArgs.GetFloat('bouncyness', '0.6'), 0.0, 1.0);

  // the origin and axis of the default physics, before it loses its clip model
  LOrigin := GetPhysics.GetOrigin;

  FBody := TD3PhysicsRigidBody.Create(CreatePhysicsHost, Game, LClip, Self);
  FBodyReference := FBody;
  FBody.SetGravity(GravityVector);
  FBody.SetBody(LModel, LDensity);
  FBody.SetOrigin(LOrigin);
  FBody.SetAxis(GetPhysics.GetAxis);
  FBody.SetBouncyness(LBouncyness);
  FBody.SetFriction(0.6, 0.6, LFriction);
  FBody.SetContents(CONTENTS_SOLID);
  FBody.SetClipMask(CONTENTS_SOLID or CONTENTS_BODY or CONTENTS_CORPSE or CONTENTS_MOVEABLECLIP);
  SetPhysics(FBody);

  if SpawnArgs.GetFloat('mass', '10', LMass) then
    FBody.SetMass(LMass);

  if SpawnArgs.GetBool('nodrop') then
    FBody.PutToRest
  else
    FBody.DropToFloor;

  if SpawnArgs.GetBool('noimpact') or SpawnArgs.GetBool('notPushable') then
    FBody.DisableImpact;

  if SpawnArgs.GetBool('nonsolid') then
    BecomeNonSolid;
end;

procedure TD3Moveable.Think;
begin
  if (ThinkFlags and D3_TH_THINK) <> 0 then
    BecomeInactive(D3_TH_THINK);
  inherited Think;
end;

procedure TD3Moveable.Hide;
begin
  inherited Hide;
  GetPhysics.SetContents(0);
end;

procedure TD3Moveable.Show;
begin
  inherited Show;
  if not SpawnArgs.GetBool('nonsolid') then
    GetPhysics.SetContents(CONTENTS_SOLID);
end;

procedure TD3Moveable.BecomeNonSolid;
begin
  if not Assigned(FBody) then
    Exit;
  // CONTENTS_RENDERMODEL so that bullets still collide with the moveable
  FBody.SetContents(CONTENTS_CORPSE or CONTENTS_RENDERMODEL);
  FBody.SetClipMask(CONTENTS_SOLID or CONTENTS_CORPSE or CONTENTS_MOVEABLECLIP);
end;

function TD3Moveable.Collide(const ACollision: TCollisionTrace; const AVelocity: TIdVec3): Boolean;
var
  LSpeed: Single;
  LScale: Single;
  LRoot: Single;
  LRange: Single;
  LOther: TD3Entity;
  LAttacker: TD3Entity;
  LModel: TD3ClipModel;
  LLength: Integer;
  LNormal: TIdVec3;
  LDir: TIdVec3;
begin
  LNormal := TIdVec3.Create(ACollision.C.Normal.X, ACollision.C.Normal.Y, ACollision.C.Normal.Z);
  LSpeed := -(AVelocity * LNormal);
  if (LSpeed > D3_BOUNCE_SOUND_MIN_VELOCITY) and (Game.GetTime > FNextSoundTime) then
  begin
    // the original sets the volume from the speed: there is no audio here
    StartSound('snd_bounce', D3_SND_CHANNEL_ANY, 0, LLength);
    FNextSoundTime := Game.GetTime + D3_BOUNCE_SOUND_DELAY_MSEC;
  end;

  if FCanDamage and (FDamageDefName <> '') and (Game.GetTime > FNextDamageTime) then
  begin
    LOther := Game.GetEntityByNumber(ACollision.C.EntityNum);
    if Assigned(LOther) and (LSpeed > FMinDamageVelocity) then
    begin
      if LSpeed > FMaxDamageVelocity then
        LScale := 1.0
      else
      begin
        LRoot := TIdMath.Sqrt(LSpeed - FMinDamageVelocity);
        LRange := TIdMath.Sqrt(FMaxDamageVelocity - FMinDamageVelocity);
        LScale := LRoot * (1.0 / LRange);
      end;
      LDir := AVelocity;
      LDir.NormalizeFast;
      // the attacker is the owner of the clip model (the thrower), nil (the world) if none
      LModel := GetPhysics.GetClipModel;
      LAttacker := nil;
      if Assigned(LModel) and (LModel.Owner is TD3Entity) then
        LAttacker := TD3Entity(LModel.Owner);
      LOther.Damage(Self, LAttacker, LDir, FDamageDefName, LScale, D3_INVALID_JOINT);
      FNextDamageTime := Game.GetTime + D3_DAMAGE_DELAY_MSEC;
    end;
  end;

  Result := False;
end;

procedure TD3Moveable.Killed(const ADamage: Integer);
begin
  if FUnbindOnDeath then
    Unbind;

  // the broken model is not set (no renderer): an entity that explodes and has none goes away
  if FExplode and (FBrokenModel = '') and Assigned(Game) then
    PostEventMS(Game.GetEvents.Remove, D3_EXPLODE_REMOVE_MSEC);

  ActivateTargets(Self);

  TakeDamage := False;
end;

procedure TD3Moveable.EnableDamage(const AEnable: Boolean; const ADuration: Single);
var
  LOpposite: TDoomScriptEventArg;
begin
  FCanDamage := AEnable;
  if ADuration = 0 then
    Exit;
  LOpposite := Default(TDoomScriptEventArg);
  LOpposite.Kind := DS_EVENT_FLOAT;
  LOpposite.FloatValue := Ord(not AEnable);
  PostEventSec(FEnableDamageEvent, ADuration, [LOpposite]);
end;

procedure TD3Moveable.EventEnableDamage(const AEnable: Single);
begin
  FCanDamage := AEnable <> 0;
end;

procedure TD3Moveable.EventIsAtRest;
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := Game.GetScriptThreads;
  if Assigned(LThreads) then
    LThreads.ReturnInteger(Ord(Assigned(FBody) and FBody.IsAtRest));
end;

procedure TD3Moveable.EventActivate;
var
  LVelocity: TIdVec3;
  LAngularVelocity: TIdVec3;
  LDelay: Single;
  LArg: TDoomScriptEventArg;
begin
  Show;

  if not Assigned(FBody) then
    Exit;

  if SpawnArgs.GetInt('notPushable') = 0 then
    FBody.EnableImpact;

  FBody.Activate;

  LVelocity := SpawnArgs.GetVector('init_velocity', '0 0 0');
  LAngularVelocity := SpawnArgs.GetVector('init_avelocity', '0 0 0');

  LArg := Default(TDoomScriptEventArg);
  LArg.Kind := DS_EVENT_VECTOR;

  LDelay := SpawnArgs.GetFloat('init_velocityDelay', '0');
  if LDelay = 0 then
    FBody.SetLinearVelocity(LVelocity)
  else
  begin
    LArg.VectorValue := LVelocity;
    PostEventSec(FSetLinearVelocityEvent, LDelay, [LArg]);
  end;

  LDelay := SpawnArgs.GetFloat('init_avelocityDelay', '0');
  if LDelay = 0 then
    FBody.SetAngularVelocity(LAngularVelocity)
  else
  begin
    LArg.VectorValue := LAngularVelocity;
    PostEventSec(FSetAngularVelocityEvent, LDelay, [LArg]);
  end;
end;

procedure TD3Moveable.EventSetOwnerFromSpawnArgs;
var
  LOwnerName: AnsiString;
begin
  if SpawnArgs.GetString('owner', '', LOwnerName) and Assigned(Game) then
    ProcessEntityEvent(FSetOwnerScriptEvent, Game.FindEntity(LOwnerName));
end;

// idEntity::Event_SetOwner
procedure TD3Moveable.EventSetOwner(const AOwner: TD3Entity);
var
  LModel: TD3ClipModel;
begin
  if GetPhysics.GetNumClipModels = 0 then
    Exit;
  LModel := GetPhysics.GetClipModel;
  LModel.Owner := AOwner;
end;

class procedure TD3Moveable.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LMoveable: TD3Moveable;
begin
  LMoveable := TD3Moveable(AInstance);
  ASave.WriteString(LMoveable.FBrokenModel);
  ASave.WriteString(LMoveable.FDamageDefName);
  ASave.WriteFloat(LMoveable.FMinDamageVelocity);
  ASave.WriteFloat(LMoveable.FMaxDamageVelocity);
  ASave.WriteInt(LMoveable.FNextDamageTime);
  ASave.WriteInt(LMoveable.FNextSoundTime);
  ASave.WriteBool(LMoveable.FExplode);
  ASave.WriteBool(LMoveable.FUnbindOnDeath);
  ASave.WriteBool(LMoveable.FAllowStep);
  ASave.WriteBool(LMoveable.FCanDamage);
  ASave.WriteBool(Assigned(LMoveable.FBody));
  if Assigned(LMoveable.FBody) then
    LMoveable.FBody.SaveTo(ASave);
end;

class procedure TD3Moveable.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LMoveable: TD3Moveable;
begin
  LMoveable := TD3Moveable(AInstance);
  LMoveable.FBrokenModel := ARestore.ReadString;
  LMoveable.FDamageDefName := ARestore.ReadString;
  LMoveable.FMinDamageVelocity := ARestore.ReadFloat;
  LMoveable.FMaxDamageVelocity := ARestore.ReadFloat;
  LMoveable.FNextDamageTime := ARestore.ReadInt;
  LMoveable.FNextSoundTime := ARestore.ReadInt;
  LMoveable.FExplode := ARestore.ReadBool;
  LMoveable.FUnbindOnDeath := ARestore.ReadBool;
  LMoveable.FAllowStep := ARestore.ReadBool;
  LMoveable.FCanDamage := ARestore.ReadBool;
  if ARestore.ReadBool <> Assigned(LMoveable.FBody) then
    ARestore.Error(SSaveBody);
  if Assigned(LMoveable.FBody) then
    LMoveable.FBody.RestoreFrom(ARestore);
end;

function TD3Moveable.RespawnsForRestore: Boolean;
begin
  Result := True;
end;

end.
