{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idExplodingBarrel                         }
{                                                                              }
{  Port of Doom 3 (id Software): game\Moveable.h, Moveable.cpp                 }
{  (idExplodingBarrel: Spawn, Save, Restore, Think, AddParticles, AddLight,    }
{  ExplodingEffects, Killed, Damage and the events). The snapshots and the     }
{  events of the clients are not ported; the damaged model goes to SetModel,  }
{  which draws nothing without a renderer.                                     }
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
unit DelphiDoom.D3Game.ExplodingBarrel;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.World.Intf,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.GravityCVar.Intf,
  DelphiDoom.D3Game.CollisionModels.Intf, DelphiDoom.D3Game.Barrel, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>explode_state_t of idExplodingBarrel</summary>
  TD3ExplodeState = (desNormal, desBurning, desBurnExpired, desExploding);

  /// <summary>
  ///   idExplodingBarrel: a barrel that, killed, burns for <c>burn</c> seconds (if it has the key) and then explodes:
  ///   it hides, does the splash damage of <c>def_splash_damage</c>, starts the sound, the particles and the light of
  ///   the explosion, projects the burn mark, throws the debris of the <c>def_debris</c> keys and goes away after 5
  ///   seconds (or comes back after <c>respawn</c> seconds). Splash damage on it makes it explode 400 ms later. The
  ///   particles and the light go to the render world when the game has one; their state (and every random number of
  ///   the original) is kept without it.
  /// </summary>
  TD3ExplodingBarrel = class(TD3Barrel)
  strict private
    FRenderWorld: ID3RenderWorld;
    FState: TD3ExplodeState;
    FSpawnOrigin: TIdVec3;
    FSpawnAxis: TIdMat3;
    // particleModelDefHandle >= 0 and lightDefHandle >= 0 of the original: on also without a render world
    FParticleOn: Boolean;
    FLightOn: Boolean;
    FParticleHandle: Integer;
    FLightHandle: Integer;
    FParticleName: AnsiString;
    FParticleShaderParms: TD3ShaderParms;
    FParticleOrigin: TIdVec3;
    FParticleModel: ID3RenderModel;
    FLight: TD3RenderLightParms;
    FParticleTime: Integer;
    FLightTime: Integer;
    FTime: Single;
    FExplodeEvent: TDoomScriptEventDef;
    FRespawnEvent: TDoomScriptEventDef;
    FTriggerTargetsEvent: TDoomScriptEventDef;
    procedure SpawnExplodingBarrel;
    function AbsBoundsCenter: TIdVec3;
    procedure FreeParticles;
    procedure FreeLight;
    function ParticleParms: TD3RenderEntityParms;
    procedure AddParticleDef;
    procedure AddLightDef;
    procedure AddParticles(const AName: AnsiString; const ABurn: Boolean);
    procedure AddLight(const AName: AnsiString);
    procedure ExplodingEffects;
    procedure ThrowDebris;
    procedure EventExplode;
    procedure EventRespawn;
    class function EventDefs(const ARegistry: TDoomScriptEventRegistry): TArray<TDoomScriptEventDef>; static;
  public
    /// <summary>
    ///   A barrel of the world; <c>ARenderWorld</c> (no particle and no light drawn) may be nil, the other arguments
    ///   are those of <c>TD3Moveable</c>
    /// </summary>
    constructor Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
      const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels;
      const ARenderWorld: ID3RenderWorld);
    /// <summary>idExplodingBarrel::~idExplodingBarrel: the particles and the light leave the render world</summary>
    destructor Destroy; override;
    /// <summary>idExplodingBarrel::Spawn (the spawns of idMoveable and idBarrel run first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   Declares <c>idExplodingBarrel</c> (superclass <c>idBarrel</c>) with <c>activate</c>, <c>&lt;respawn&gt;</c>,
    ///   <c>&lt;explode&gt;</c> and <c>&lt;triggertargets&gt;</c>; call it after <c>TD3Barrel.Declare</c> and before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
      const ACollisionModels: ID3CollisionModels; const ARenderWorld: ID3RenderWorld); static;
    /// <summary>
    ///   idExplodingBarrel::Think: the barrel, then the light that ramps up while burning (and goes 250 ms after an
    ///   explosion) and the particles that follow the body; inactive when it neither burns nor explodes
    /// </summary>
    procedure Think; override;
    /// <summary>
    ///   idExplodingBarrel::Damage: a def with a <c>radius</c> on a solid barrel that is not bound posts
    ///   <c>&lt;explode&gt;</c> in 400 ms; any other damage is the one of idEntity
    /// </summary>
    procedure Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const AScale: Single; const ALocation: Integer); override;
    /// <summary>idExplodingBarrel::Killed: burns first if it has <c>burn</c>, else explodes (see the class)</summary>
    procedure Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer); override;
    /// <summary>
    ///   idExplodingBarrel::Save: the place of the spawn, the state, whether the particles and the light are on and
    ///   their render parameters, their times and <c>time</c>. The handles are not written: the restore adds the
    ///   definitions that were on to the render world again
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idExplodingBarrel::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>state</summary>
    property State: TD3ExplodeState read FState;
    /// <summary>particleModelDefHandle &gt;= 0: the particles of the burn or of the explosion are on</summary>
    property ParticleOn: Boolean read FParticleOn;
    /// <summary>lightDefHandle &gt;= 0: the light of the explosion is on</summary>
    property LightOn: Boolean read FLightOn;
    /// <summary>particleModelDefHandle in the render world (-1: none, or no render world or no model)</summary>
    property ParticleHandle: Integer read FParticleHandle;
    /// <summary>lightDefHandle in the render world (-1: none, or no render world)</summary>
    property LightHandle: Integer read FLightHandle;
    /// <summary>The name of the particle model that is on (empty for none)</summary>
    property ParticleName: AnsiString read FParticleName;
    /// <summary>particleRenderEntity.shaderParms</summary>
    property ParticleShaderParms: TD3ShaderParms read FParticleShaderParms;
    /// <summary>light.shaderParms</summary>
    property LightShaderParms: TD3ShaderParms read FLight.ShaderParms;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.Collision.Types, DelphiDoom.Scanner.IdDict,
  DelphiDoom.IdLib.Math.Math, DelphiDoom.D3Render.Scenes.Intf, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.RadiusDamage.Intf, DelphiDoom.D3Game.Debris;

const
  SExplodingBarrelClass = 'idExplodingBarrel';
  SBarrelClass = 'idBarrel';
  SExplode = '<explode>';
  SRespawn = '<respawn>';
  STriggerTargets = '<triggertargets>';
  SUnknownDamageDef = 'Unknown damageDef ''%s''' + #10;
  SNotDebris: AnsiString = '''projectile_debris'' is not an idDebris';
  SSaveState = 'idExplodingBarrel::Restore: invalid state (%d)';
  SDefaultSplash: AnsiString = 'damage_explosion';
  D3_SHADERPARM_DIVERSITY = 5;
  D3_SHADERPARM_TIME_OF_DEATH = 7;
  // the light ramps up over 250 ms and goes 250 ms after an explosion
  D3_LIGHT_RAMP_MSEC = 250;
  D3_RADIUS_EXPLODE_MSEC = 400;
  D3_REMOVE_MSEC = 5000;
  D3_DEBRIS_DEATH_MSEC = 1500;
  D3_LIGHT_HEIGHT: Single = 128.0;
  D3_LIGHT_PARM: Single = 2.0;
  D3_DECAL_DEPTH: Single = 128.0;
  D3_DECAL_SIZE: Single = 96.0;
  D3_DEBRIS_SPREAD: Single = 4.0;
  D3_DIVERSITY_RANGE = 90;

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

constructor TD3ExplodingBarrel.Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
  const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels; const ARenderWorld: ID3RenderWorld);
var
  LEvents: TArray<TDoomScriptEventDef>;
begin
  inherited Create(AGame, ARegistry, AGravity, ACollisionModels);
  FRenderWorld := ARenderWorld;
  FParticleHandle := -1;
  FLightHandle := -1;
  FSpawnAxis.Zero;
  LEvents := EventDefs(ARegistry);
  FExplodeEvent := LEvents[0];
  FRespawnEvent := LEvents[1];
  FTriggerTargetsEvent := LEvents[2];
end;

destructor TD3ExplodingBarrel.Destroy;
begin
  FreeParticles;
  FreeLight;
  inherited Destroy;
end;

class function TD3ExplodingBarrel.EventDefs(const ARegistry: TDoomScriptEventRegistry): TArray<TDoomScriptEventDef>;
begin
  Result := [ARegistry.Define(SExplode), ARegistry.Define(SRespawn), ARegistry.Define(STriggerTargets)];
end;

class procedure TD3ExplodingBarrel.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
  const ACollisionModels: ID3CollisionModels; const ARenderWorld: ID3RenderWorld);
var
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
  LGravity: ID3GravityCVar;
  LCollisionModels: ID3CollisionModels;
  LRenderWorld: ID3RenderWorld;
  LDefs: TArray<TDoomScriptEventDef>;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  LGravity := AGravity;
  LCollisionModels := ACollisionModels;
  LRenderWorld := ARenderWorld;
  LType := AClasses.Declare(SExplodingBarrelClass, SBarrelClass,
    function: TD3Class
    begin
      Result := TD3ExplodingBarrel.Create(LGame, LRegistry, LGravity, LCollisionModels, LRenderWorld);
    end, TD3ExplodingBarrel.SpawnClass);
  LDefs := EventDefs(ARegistry);
  LType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LActivator: TD3Entity;
    begin
      LActivator := TD3ExplodingBarrel(ATarget).EntityFromArg(AArgs[0]);
      TD3ExplodingBarrel(ATarget).Killed(LActivator, LActivator, 0, TIdVec3.Create(0, 0, 0), 0);
    end);
  LType.AddEvent(LDefs[0],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3ExplodingBarrel(ATarget).EventExplode;
    end);
  LType.AddEvent(LDefs[1],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3ExplodingBarrel(ATarget).EventRespawn;
    end);
  LType.AddEvent(LDefs[2],
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3ExplodingBarrel(ATarget).ActivateTargets(TD3ExplodingBarrel(ATarget));
    end);
end;

class procedure TD3ExplodingBarrel.SpawnClass(const AInstance: TD3Class);
begin
  TD3ExplodingBarrel(AInstance).SpawnExplodingBarrel;
end;

procedure TD3ExplodingBarrel.SpawnExplodingBarrel;
begin
  ChangeHealth(SpawnArgs.GetInt('health', '5'));
  TakeDamage := True;
  FSpawnOrigin := GetPhysics.GetOrigin;
  FSpawnAxis := GetPhysics.GetAxis;
  FState := desNormal;
  FreeParticles;
  FreeLight;
  FLightTime := 0;
  FParticleTime := 0;
  FTime := SpawnArgs.GetFloat('time');
  FParticleName := '';
  FParticleShaderParms := Default(TD3ShaderParms);
  FLight := Default(TD3RenderLightParms);
end;

function TD3ExplodingBarrel.AbsBoundsCenter: TIdVec3;
begin
  Result := (GetPhysics.GetAbsBoundsMin + GetPhysics.GetAbsBoundsMax) * 0.5;
end;

procedure TD3ExplodingBarrel.FreeParticles;
begin
  if (FParticleHandle >= 0) and Assigned(FRenderWorld) then
    FRenderWorld.Defs.FreeEntityDef(FParticleHandle);
  FParticleHandle := -1;
  FParticleModel := nil;
  FParticleOn := False;
end;

procedure TD3ExplodingBarrel.FreeLight;
begin
  if (FLightHandle >= 0) and Assigned(FRenderWorld) then
    FRenderWorld.Defs.FreeLightDef(FLightHandle);
  FLightHandle := -1;
  FLightOn := False;
end;

function TD3ExplodingBarrel.ParticleParms: TD3RenderEntityParms;
begin
  Result := Default(TD3RenderEntityParms);
  Result.Model := FParticleModel;
  Result.Bounds := FParticleModel.Bounds;
  Result.Origin := TD3ClipConvert.ToGeo(FParticleOrigin);
  Result.Axis := TD3ClipConvert.ToGeo(TIdMat3.Identity);
  Result.ShaderParms := FParticleShaderParms;
end;

procedure TD3ExplodingBarrel.AddParticleDef;
var
  LScenes: ID3RenderScenes;
begin
  FParticleHandle := -1;
  FParticleModel := nil;
  if not Assigned(FRenderWorld) then
    Exit;
  if Supports(FRenderWorld, ID3RenderScenes, LScenes) then
    FParticleModel := LScenes.FindProcModel(FParticleName);
  // the original always has a model (the default one): here a name with none adds nothing to draw
  if not Assigned(FParticleModel) then
    Exit;
  FParticleHandle := FRenderWorld.Defs.AddEntityDef(ParticleParms);
end;

procedure TD3ExplodingBarrel.AddLightDef;
begin
  FLightHandle := -1;
  if Assigned(FRenderWorld) then
    FLightHandle := FRenderWorld.Defs.AddLightDef(FLight);
end;

procedure TD3ExplodingBarrel.AddParticles(const AName: AnsiString; const ABurn: Boolean);
var
  LValue: Single;
begin
  if AName = '' then
    Exit;
  FreeParticles;
  // declManager->FindType( DECL_MODELDEF ) makes a default declaration: there is always a model
  FParticleName := AName;
  FParticleOrigin := AbsBoundsCenter;
  FParticleShaderParms := Default(TD3ShaderParms);
  if ABurn then
    LValue := 0.0
  else
    LValue := 1.0;
  FParticleShaderParms[D3_SHADERPARM_RED] := LValue;
  FParticleShaderParms[D3_SHADERPARM_GREEN] := LValue;
  FParticleShaderParms[D3_SHADERPARM_BLUE] := LValue;
  FParticleShaderParms[D3_SHADERPARM_ALPHA] := LValue;
  FParticleShaderParms[D3_SHADERPARM_TIMEOFFSET] := -(Game.GetTime * D3_MS2SEC);
  if ABurn then
    FParticleShaderParms[D3_SHADERPARM_DIVERSITY] := 1.0
  else
    FParticleShaderParms[D3_SHADERPARM_DIVERSITY] := Game.RandomInt(D3_DIVERSITY_RANGE);
  FParticleOn := True;
  AddParticleDef;
  if ABurn then
    BecomeActive(D3_TH_THINK);
  FParticleTime := Game.GetTime;
end;

procedure TD3ExplodingBarrel.AddLight(const AName: AnsiString);
var
  LRadius: Single;
  LOrigin: TIdVec3;
begin
  FreeLight;
  FLight := Default(TD3RenderLightParms);
  FLight.Axis := TD3ClipConvert.ToGeo(TIdMat3.Identity);
  LRadius := SpawnArgs.GetFloat('light_radius');
  FLight.LightRadius := TD3ClipConvert.ToGeo(TIdVec3.Create(LRadius, LRadius, LRadius));
  LOrigin := GetPhysics.GetOrigin;
  LOrigin.Z := LOrigin.Z + D3_LIGHT_HEIGHT;
  FLight.Origin := TD3ClipConvert.ToGeo(LOrigin);
  FLight.PointLight := True;
  FLight.Shader := AName;
  FLight.ShaderParms[D3_SHADERPARM_RED] := D3_LIGHT_PARM;
  FLight.ShaderParms[D3_SHADERPARM_GREEN] := D3_LIGHT_PARM;
  FLight.ShaderParms[D3_SHADERPARM_BLUE] := D3_LIGHT_PARM;
  FLight.ShaderParms[D3_SHADERPARM_ALPHA] := D3_LIGHT_PARM;
  FLightOn := True;
  AddLightDef;
  FLightTime := Game.GetTime;
  BecomeActive(D3_TH_THINK);
end;

procedure TD3ExplodingBarrel.Think;
var
  LPercent: Single;
begin
  BarrelThink;

  if FLightOn then
  begin
    if FState = desBurning then
    begin
      // ramp the color up over 250 ms
      LPercent := (Game.GetTime - FLightTime) / D3_LIGHT_RAMP_MSEC;
      if LPercent > 1.0 then
        LPercent := 1.0;
      FLight.Origin := TD3ClipConvert.ToGeo(AbsBoundsCenter);
      FLight.Axis := TD3ClipConvert.ToGeo(TIdMat3.Identity);
      FLight.ShaderParms[D3_SHADERPARM_RED] := LPercent;
      FLight.ShaderParms[D3_SHADERPARM_GREEN] := LPercent;
      FLight.ShaderParms[D3_SHADERPARM_BLUE] := LPercent;
      FLight.ShaderParms[D3_SHADERPARM_ALPHA] := LPercent;
      if (FLightHandle >= 0) and Assigned(FRenderWorld) then
        FRenderWorld.Defs.UpdateLightDef(FLightHandle, FLight);
    end
    else
    begin
      if Game.GetTime - FLightTime > D3_LIGHT_RAMP_MSEC then
        FreeLight;
      Exit;
    end;
  end;

  if (FState <> desBurning) and (FState <> desExploding) then
  begin
    BecomeInactive(D3_TH_THINK);
    Exit;
  end;

  if FParticleOn then
  begin
    FParticleOrigin := AbsBoundsCenter;
    if (FParticleHandle >= 0) and Assigned(FRenderWorld) then
      FRenderWorld.Defs.UpdateEntityDef(FParticleHandle, ParticleParms);

  end;
end;

procedure TD3ExplodingBarrel.ExplodingEffects;
var
  LLength: Integer;
  LName: AnsiString;
  LBodyGravity: TIdVec3;
begin
  StartSound('snd_explode', D3_SND_CHANNEL_ANY, 0, LLength);

  LName := SpawnArgs.GetString('model_damage');
  if LName <> '' then
  begin
    SetModel(LName);
    Show;
  end;

  LName := SpawnArgs.GetString('model_detonate');
  if LName <> '' then
    AddParticles(LName, False);

  LName := SpawnArgs.GetString('mtr_lightexplode');
  if LName <> '' then
    AddLight(LName);

  LName := SpawnArgs.GetString('mtr_burnmark');
  if LName <> '' then
  begin
    // GetPhysics()->GetGravity(): a barrel with no body has the static physics, whose gravity is the default one
    LBodyGravity := TIdVec3.Create(0, 0, -1);
    if Assigned(Body) then
      LBodyGravity := Body.GetGravity;
    Game.ProjectDecal(GetPhysics.GetOrigin, LBodyGravity, D3_DECAL_DEPTH, True, D3_DECAL_SIZE, LName, 0);
  end;
end;

procedure TD3ExplodingBarrel.ThrowDebris;
var
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
  LDef: ID3EntityDef;
  LEntity: TD3Entity;
  LDir: TIdVec3;
  LDebris: TD3Debris;
begin
  //FIXME: need to precache all the debris stuff here and in the projectiles
  LIndex := SpawnArgs.MatchPrefix('def_debris');
  while LIndex >= 0 do
  begin
    if SpawnArgs.TryGetKeyVal(LIndex, LKeyValue) then
    begin
      LDef := World.FindEntityDef(LKeyValue.Value);
      if Assigned(LDef) then
      begin
        LDir := GetPhysics.GetAxis.Rows[1];
        // the draws are in the order of the original: x, then y
        LDir.X := LDir.X + Game.CRandomFloat * D3_DEBRIS_SPREAD;
        LDir.Y := LDir.Y + Game.CRandomFloat * D3_DEBRIS_SPREAD;
        LDir.Normalize;

        LEntity := nil;
        if (not Game.SpawnEntityDef(LDef.GetDict, LEntity)) or not (LEntity is TD3Debris) then
          World.Error(SNotDebris);

        LDebris := TD3Debris(LEntity);
        LDebris.CreateDebris(Self, GetPhysics.GetOrigin, VectorToMat3(LDir));
        LDebris.Launch;
        LDebris.SetShaderParm(D3_SHADERPARM_TIME_OF_DEATH, (Game.GetTime + D3_DEBRIS_DEATH_MSEC) * D3_MS2SEC);
        LDebris.UpdateFromPhysics(False);
      end;
    end;
    LIndex := SpawnArgs.MatchPrefix('def_debris', LIndex);
  end;
end;

procedure TD3ExplodingBarrel.Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer;
  const ADir: TIdVec3; const ALocation: Integer);
var
  LBurn: Single;
  LRespawn: Single;
  LLength: Integer;
  LSplash: AnsiString;
  LRadiusDamage: ID3RadiusDamage;
begin
  if IsHidden or (FState = desExploding) or (FState = desBurning) then
    Exit;

  LBurn := SpawnArgs.GetFloat('burn');
  if (LBurn > 0.0) and (FState = desNormal) then
  begin
    FState := desBurning;
    PostEventSec(FExplodeEvent, LBurn);
    StartSound('snd_burn', D3_SND_CHANNEL_ANY, 0, LLength);
    AddParticles(SpawnArgs.GetString('model_burn', ''), True);
    Exit;
  end;
  // the event of the clients (EVENT_EXPLODE) is not ported: there is no network
  FState := desExploding;

  // do this before applying radius damage so the ent can trace to any damagable ents nearby
  Hide;
  GetPhysics.SetContents(0);

  LSplash := SpawnArgs.GetString('def_splash_damage', SDefaultSplash);
  LRadiusDamage := Game.GetRadiusDamage;
  if (LSplash <> '') and Assigned(LRadiusDamage) then
    LRadiusDamage.RadiusDamage(GetPhysics.GetOrigin, Self, AAttacker, Self, Self, LSplash, 1.0);

  ExplodingEffects;

  ThrowDebris;

  if Assigned(Body) then
    Body.PutToRest;
  CancelEvent(FExplodeEvent);
  CancelEvent(Game.GetEvents.Activate);

  LRespawn := SpawnArgs.GetFloat('respawn');
  if LRespawn > 0.0 then
    PostEventSec(FRespawnEvent, LRespawn)
  else
    PostEventMS(Game.GetEvents.Remove, D3_REMOVE_MSEC);

  if SpawnArgs.GetBool('triggerTargets') then
    ActivateTargets(Self);
end;

procedure TD3ExplodingBarrel.Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer);
var
  LDef: ID3EntityDef;
  LMaster: TD3Entity;
begin
  LDef := World.FindEntityDef(ADamageDefName);
  if not Assigned(LDef) then
    World.Error(AnsiString(Format(SUnknownDamageDef, [string(ADamageDefName)])));
  LMaster := GetBindMaster;
  if (LDef.GetDict.FindKeyIndex('radius') >= 0) and (GetPhysics.GetContents <> 0) and not Assigned(LMaster) then
    PostEventMS(FExplodeEvent, D3_RADIUS_EXPLODE_MSEC)
  else
    inherited Damage(AInflictor, AAttacker, ADir, ADamageDefName, AScale, ALocation);
end;

procedure TD3ExplodingBarrel.EventExplode;
begin
  if (FState = desNormal) or (FState = desBurning) then
  begin
    FState := desBurnExpired;
    Killed(nil, nil, 0, TIdVec3.Create(0, 0, 0), 0);
  end;
end;

procedure TD3ExplodingBarrel.EventRespawn;
var
  LMinRespawnDistance: Integer;
  LMinDistance, LDistance: Single;
  LPlayer: TD3Entity;
  LModel: AnsiString;
begin
  LMinRespawnDistance := SpawnArgs.GetInt('respawn_range', '256');
  if LMinRespawnDistance <> 0 then
  begin
    // gameLocal.numClients is 1 in a game of one player: the local player is the only client
    LMinDistance := -1;
    LPlayer := Game.GetLocalPlayer;
    if Assigned(LPlayer) and LPlayer.IsPlayer then
    begin
      LDistance := (LPlayer.GetPhysics.GetOrigin - GetPhysics.GetOrigin).Length;
      if (LMinDistance < 0) or (LDistance < LMinDistance) then
        LMinDistance := LDistance;
    end;
    if LMinDistance < LMinRespawnDistance then
    begin
      PostEventSec(FRespawnEvent, SpawnArgs.GetInt('respawn_again', '10'));
      Exit;
    end;
  end;
  LModel := SpawnArgs.GetString('model');
  if LModel <> '' then
    SetModel(LModel);
  ChangeHealth(SpawnArgs.GetInt('health', '5'));
  TakeDamage := True;
  GetPhysics.SetOrigin(FSpawnOrigin);
  GetPhysics.SetAxis(FSpawnAxis);
  GetPhysics.SetContents(CONTENTS_SOLID);
  if Assigned(Body) then
    Body.DropToFloor;
  FState := desNormal;
  Show;
  UpdateFromPhysics(False);
end;

class procedure TD3ExplodingBarrel.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LBarrel: TD3ExplodingBarrel;
  LParm: Integer;
begin
  LBarrel := TD3ExplodingBarrel(AInstance);
  ASave.WriteVec3(LBarrel.FSpawnOrigin);
  ASave.WriteMat3(LBarrel.FSpawnAxis);
  ASave.WriteInt(Ord(LBarrel.FState));
  // WriteRenderEntity and WriteRenderLight: what of them changes (the rest comes from the keys)
  ASave.WriteBool(LBarrel.FParticleOn);
  ASave.WriteString(LBarrel.FParticleName);
  ASave.WriteVec3(LBarrel.FParticleOrigin);
  for LParm := Low(LBarrel.FParticleShaderParms) to High(LBarrel.FParticleShaderParms) do
    ASave.WriteFloat(LBarrel.FParticleShaderParms[LParm]);
  ASave.WriteBool(LBarrel.FLightOn);
  ASave.WriteString(LBarrel.FLight.Shader);
  ASave.WriteVec3(TD3ClipConvert.ToId(LBarrel.FLight.Origin));
  ASave.WriteVec3(TD3ClipConvert.ToId(LBarrel.FLight.LightRadius));
  for LParm := Low(LBarrel.FLight.ShaderParms) to High(LBarrel.FLight.ShaderParms) do
    ASave.WriteFloat(LBarrel.FLight.ShaderParms[LParm]);
  ASave.WriteInt(LBarrel.FParticleTime);
  ASave.WriteInt(LBarrel.FLightTime);
  ASave.WriteFloat(LBarrel.FTime);
end;

class procedure TD3ExplodingBarrel.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LBarrel: TD3ExplodingBarrel;
  LParm: Integer;
  LState: Integer;
  LParticleOn: Boolean;
  LLightOn: Boolean;
begin
  LBarrel := TD3ExplodingBarrel(AInstance);
  LBarrel.FSpawnOrigin := ARestore.ReadVec3;
  LBarrel.FSpawnAxis := ARestore.ReadMat3;
  LState := ARestore.ReadInt;
  if (LState < Ord(Low(TD3ExplodeState))) or (LState > Ord(High(TD3ExplodeState))) then
    ARestore.Error(AnsiString(Format(SSaveState, [LState])));
  LBarrel.FState := TD3ExplodeState(LState);
  // the barrel of the map populated again has none of them in the render world
  LBarrel.FreeParticles;
  LBarrel.FreeLight;
  LParticleOn := ARestore.ReadBool;
  LBarrel.FParticleName := ARestore.ReadString;
  LBarrel.FParticleOrigin := ARestore.ReadVec3;
  for LParm := Low(LBarrel.FParticleShaderParms) to High(LBarrel.FParticleShaderParms) do
    LBarrel.FParticleShaderParms[LParm] := ARestore.ReadFloat;
  LLightOn := ARestore.ReadBool;
  LBarrel.FLight := Default(TD3RenderLightParms);
  LBarrel.FLight.Axis := TD3ClipConvert.ToGeo(TIdMat3.Identity);
  LBarrel.FLight.PointLight := True;
  LBarrel.FLight.Shader := ARestore.ReadString;
  LBarrel.FLight.Origin := TD3ClipConvert.ToGeo(ARestore.ReadVec3);
  LBarrel.FLight.LightRadius := TD3ClipConvert.ToGeo(ARestore.ReadVec3);
  for LParm := Low(LBarrel.FLight.ShaderParms) to High(LBarrel.FLight.ShaderParms) do
    LBarrel.FLight.ShaderParms[LParm] := ARestore.ReadFloat;
  LBarrel.FParticleTime := ARestore.ReadInt;
  LBarrel.FLightTime := ARestore.ReadInt;
  LBarrel.FTime := ARestore.ReadFloat;
  if LParticleOn then
  begin
    LBarrel.FParticleOn := True;
    LBarrel.AddParticleDef;
  end;
  if LLightOn then
  begin
    LBarrel.FLightOn := True;
    LBarrel.AddLightDef;
  end;
end;

end.
