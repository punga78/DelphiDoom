{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idBFGProjectile                           }
{                                                                              }
{  Port of Doom 3 (id Software): game\Projectile.h, Projectile.cpp             }
{  (idBFGProjectile: Spawn, Save, Restore, FreeBeams, Think, Launch, Explode,  }
{  Event_RemoveBeams). The beams and the second model are render entities of  }
{  the game (TD3BfgBeams); the hits and the power ups of a player owner are    }
{  those of idPlayer (SetLastHitTime, AddProjectileHits, PowerUpModifier).     }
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
unit DelphiDoom.D3Game.Projectile.Bfg;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.Collision.Types, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.ProjectileStats.Intf,
  DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.Projectile,
  DelphiDoom.D3Game.Projectile.BfgBeams;

type
  /// <summary>
  ///   idBFGProjectile: at the launch every actor that is alive, active, takes damage and can be reached within
  ///   <c>damageRadius</c> (512) of the projectile becomes a target of a beam (one random number each, the diversity
  ///   of the beam) and a player target sees the BFG vision; in the air the projectile turns, the beams follow it and
  ///   every 333 ms a target takes <c>def_damageFreq</c> (a target it cannot reach has a beam with no colour and no BFG
  ///   vision); when it explodes every target it reaches takes <c>def_damage</c> with the beams at
  ///   <c>beam_WidthExplode</c>, and the projectile does no splash damage when it explodes on its own (fuse, death).
  ///   The beams are entities of the render world on the model <c>_beam</c> with the skin <c>skin_beam</c>, the
  ///   second model <c>model_two</c> follows the projectile. A target that is an actor hit by the explosion of the
  ///   projectile of a player is a hit of that player, with the damage of its power ups.
  /// </summary>
  TD3BFGProjectile = class(TD3Projectile)
  strict private
    FBeams: TD3BfgBeams;
    FNextDamageTime: Integer;
    FDamageFreq: AnsiString;
    FRemoveBeamsEvent: TDoomScriptEventDef;
    function CanDamage(const ATarget: TD3Entity; out ADamagePoint: TIdVec3): Boolean;
    procedure FreeBeams;
    procedure EventRemoveBeams;
    procedure SpawnBfg;
    class procedure EnableBfgVision(const AEntity: TD3Entity; const AValue: Boolean); static;
  public
    /// <summary>
    ///   A BFG projectile of the game (the arguments of TD3Projectile) and the render world of its beams (nil: they are
    ///   not drawn)
    /// </summary>
    constructor Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
      const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats = nil;
      const ASmoke: ID3SmokeEmitter = nil; const ARenderWorld: ID3RenderWorld = nil);
    /// <summary>~idBFGProjectile: FreeBeams and the definition of the second model</summary>
    destructor Destroy; override;
    /// <summary>idBFGProjectile::Spawn (after idProjectile::Spawn): no targets, the second model not added</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> line of <c>&lt;removeBeams&gt;</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry); static;
    /// <summary>
    ///   idBFGProjectile::Think: in the air the beams of the targets that are still there go from the projectile to
    ///   their centre; when the time of the damage has come the target takes <c>def_damageFreq</c> (only the first
    ///   one: the time moves on with it); the second model follows, the projectile turns with the time of the game;
    ///   then idProjectile::Think
    /// </summary>
    procedure Think; override;
    /// <summary>
    ///   idBFGProjectile::Launch: idProjectile::Launch with no time since the fire, the second model, then the targets
    ///   and their beams, the sound <c>snd_beam</c> when the box of the radius touched any entity,
    ///   <c>def_damageFreq</c> and its time
    /// </summary>
    procedure Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire: Single;
      const ALaunchPower: Single = 1.0; const ADamagePower: Single = 1.0); override;
    /// <summary>
    ///   idBFGProjectile::Explode: every target that is still there and reached takes <c>def_damage</c> from the
    ///   projectile and its owner (none without an owner); the second model goes; no splash damage when nothing was
    ///   hit; the beams go 750 ms later (at once when nothing was hit); then idProjectile::Explode
    /// </summary>
    procedure Explode(const ACollision: TCollisionTrace; const AIgnore: TD3Entity); override;
    /// <summary>
    ///   idBFGProjectile::Save: the targets with the render entities of their beams, the second model, the time of the
    ///   next damage and <c>def_damageFreq</c>
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idBFGProjectile::Restore: the beams and the second model that were drawn are added again</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>The targets of the beams that are still in the game</summary>
    function BeamTargets: TArray<TD3Entity>;
    /// <summary>The beams and the second model</summary>
    property Beams: TD3BfgBeams read FBeams;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Conversions, DelphiDoom.Geometry.Bounds, DelphiDoom.DoomScript.Types,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.JointClipIds,
  DelphiDoom.D3Game.RadiusDamage.Intf, DelphiDoom.D3Game.PlayerPowerUps, DelphiDoom.D3Game.Player;

const
  SRemoveBeams = '<removeBeams>';
  SDamageRadiusKey = 'damageRadius';
  SDefaultDamageRadius = '512';
  SDamageFreqKey = 'def_damageFreq';
  SDamageKey = 'def_damage';
  SBeamSound = 'snd_beam';
  SBeamWidthFlyKey = 'beam_WidthFly';
  SBeamWidthExplodeKey = 'beam_WidthExplode';
  SBeamSkinKey = 'skin_beam';
  SSecondModelKey = 'model_two';
  BFG_DAMAGE_FREQUENCY = 333;
  // PostEventMS( &EV_RemoveBeams, 750 ) when the projectile hit something
  REMOVE_BEAMS_DELAY = 750;
  // gameLocal.numClients is 1 in a game of one player: the local player is not damaged by the explosion
  NUM_CLIENTS = 1;
  // the time of the game turns the projectile: ( time & 4095 ) * 360 / -4096
  ANGLE_PERIOD_MASK = 4095;
  ANGLE_PERIOD: Single = -4096.0;
  // and the second model: ( time & 2047 ) * 360 / -2048
  SECOND_ANGLE_PERIOD_MASK = 2047;
  SECOND_ANGLE_PERIOD: Single = -2048.0;
  FULL_CIRCLE: Single = 360.0;
  // CRandomFloat() * 0.75 is SHADERPARM_DIVERSITY of a beam
  DIVERSITY_SCALE: Double = 0.75;
  VISIBLE: Single = 1.0;
  INVISIBLE: Single = 0.0;

constructor TD3BFGProjectile.Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
  const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats; const ASmoke: ID3SmokeEmitter;
  const ARenderWorld: ID3RenderWorld);
begin
  inherited Create(AGame, ARegistry, AGravity, AStats, ASmoke);
  FBeams := TD3BfgBeams.Create(ARenderWorld);
  FRemoveBeamsEvent := ARegistry.Define(SRemoveBeams);
end;

destructor TD3BFGProjectile.Destroy;
begin
  // FreeBeams: the vision of the player only while the game runs (at the unload the player may be gone)
  if Assigned(FBeams) and Assigned(Game) and not Game.IsShuttingDown then
    FreeBeams;
  FreeAndNil(FBeams);
  inherited Destroy;
end;

class procedure TD3BFGProjectile.SpawnClass(const AInstance: TD3Class);
begin
  TD3BFGProjectile(AInstance).SpawnBfg;
end;

procedure TD3BFGProjectile.SpawnBfg;
begin
  FBeams.Clear;
  FBeams.SetupSecondModel(SpawnArgs.GetString(SSecondModelKey), False, GetPhysics.GetOrigin, GetPhysics.GetAxis);
  FNextDamageTime := 0;
  FDamageFreq := '';
end;

class procedure TD3BFGProjectile.DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define(SRemoveBeams),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3BFGProjectile(ATarget).EventRemoveBeams;
    end);
end;

class procedure TD3BFGProjectile.EnableBfgVision(const AEntity: TD3Entity; const AValue: Boolean);
begin
  if AEntity is TD3Player then
    TD3Player(AEntity).View.EnableBfgVision(AValue);
end;

function TD3BFGProjectile.CanDamage(const ATarget: TD3Entity; out ADamagePoint: TIdVec3): Boolean;
var
  LRadiusDamage: ID3RadiusDamage;
begin
  ADamagePoint.Zero;
  LRadiusDamage := Game.GetRadiusDamage;
  Result := Assigned(LRadiusDamage) and LRadiusDamage.CanDamage(ATarget, GetPhysics.GetOrigin, ADamagePoint);
end;

procedure TD3BFGProjectile.FreeBeams;
begin
  FBeams.FreeBeams;
  if Assigned(Game) then
    EnableBfgVision(Game.GetLocalPlayer, False);
end;

procedure TD3BFGProjectile.EventRemoveBeams;
begin
  // the targets stay, as in the original, which frees only the beams
  FreeBeams;
  UpdateModelTransform;
end;

function TD3BFGProjectile.BeamTargets: TArray<TD3Entity>;
var
  LTargets: TList<TD3Entity>;
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  LTargets := TList<TD3Entity>.Create;
  try
    for LIndex := 0 to FBeams.Count - 1 do
    begin
      LEntity := FBeams[LIndex].Target.GetEntity(Game);
      if Assigned(LEntity) then
        LTargets.Add(LEntity);
    end;
    Result := LTargets.ToArray;
  finally
    LTargets.Free;
  end;
end;

procedure TD3BFGProjectile.Think;
var
  LIndex: Integer;
  LTarget: TD3Entity;
  LCentre, LDir, LPoint: TIdVec3;
  LScale: Single;
  LAngles: TIdAngles;
  LBfgVision: Boolean;
begin
  if State = TD3ProjectileState.Launched then
  begin
    // update beam targets
    for LIndex := 0 to FBeams.Count - 1 do
    begin
      LTarget := FBeams[LIndex].Target.GetEntity(Game);
      if not Assigned(LTarget) then
        Continue;
      LCentre := (LTarget.GetPhysics.GetAbsBoundsMin + LTarget.GetPhysics.GetAbsBoundsMax) * 0.5;
      FBeams.SetBeam(LIndex, GetPhysics.GetOrigin, LCentre, VISIBLE);
      if Game.GetTime > FNextDamageTime then
      begin
        LBfgVision := True;
        if (FDamageFreq <> '') and CanDamage(LTarget, LPoint) then
        begin
          LDir := LTarget.GetPhysics.GetOrigin - GetPhysics.GetOrigin;
          LDir.Normalize;
          LScale := DamagePower;
          if LScale = 0 then
            LScale := 1.0;
          LTarget.Damage(Self, GetOwner, LDir, FDamageFreq, LScale, D3_INVALID_JOINT);
        end
        else
        begin
          FBeams.SetBeam(LIndex, GetPhysics.GetOrigin, LCentre, INVISIBLE);
          LBfgVision := False;
        end;
        EnableBfgVision(LTarget, LBfgVision);
        FNextDamageTime := Game.GetTime + BFG_DAMAGE_FREQUENCY;
      end;
      FBeams.PresentBeam(LIndex);
    end;

    FBeams.MoveSecondModel(GetPhysics.GetOrigin);

    LAngles.Pitch := (Game.GetTime and ANGLE_PERIOD_MASK) * FULL_CIRCLE / ANGLE_PERIOD;
    LAngles.Yaw := LAngles.Pitch;
    LAngles.Roll := 0.0;
    SetAngles(LAngles);

    LAngles.Pitch := (Game.GetTime and SECOND_ANGLE_PERIOD_MASK) * FULL_CIRCLE / SECOND_ANGLE_PERIOD;
    LAngles.Yaw := LAngles.Pitch;
    LAngles.Roll := 0.0;
    FBeams.SetSecondModelAxis(TIdRotationConversions.AnglesToMat(LAngles));

    UpdateModelTransform;
  end;

  inherited Think;
end;

procedure TD3BFGProjectile.Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire: Single;
  const ALaunchPower: Single; const ADamagePower: Single);
var
  LRadius, LBeamWidth, LDiversity: Single;
  LSkin: AnsiString;
  LBounds: TGeoBounds;
  LClip: TD3Clip;
  LList: TList<TObject>;
  LCount, LIndex, LLength: Integer;
  LEntity, LOwner: TD3Entity;
  LDamagePoint: TIdVec3;
begin
  inherited Launch(AStart, ADir, APushVelocity, 0.0, ALaunchPower, ADamagePower);

  // dmgPower * radius is the target acquisition area; damage is not applied until the projectile explodes
  LRadius := SpawnArgs.GetFloat(SDamageRadiusKey, SDefaultDamageRadius);
  LBounds := TGeoBounds.Make(GetPhysics.GetOrigin, GetPhysics.GetOrigin);
  LBounds.ExpandSelf(LRadius);

  LBeamWidth := SpawnArgs.GetFloat(SBeamWidthFlyKey);
  LSkin := SpawnArgs.GetString(SBeamSkinKey);

  FBeams.SetupSecondModel(SpawnArgs.GetString(SSecondModelKey), True, GetPhysics.GetOrigin, GetPhysics.GetAxis);

  LCount := 0;
  LClip := Game.GetClip;
  LOwner := GetOwner;
  LList := TList<TObject>.Create;
  try
    // get all entities touching the bounds
    if Assigned(LClip) then
      LCount := LClip.EntitiesTouchingBounds(LBounds, CONTENTS_BODY, LList, D3_MAX_GENTITIES);
    for LIndex := 0 to LList.Count - 1 do
    begin
      if not (LList[LIndex] is TD3Entity) then
        Continue;
      LEntity := TD3Entity(LList[LIndex]);
      if (LEntity = Self) or (LEntity = LOwner) or LEntity.IsHidden or (not LEntity.IsActive) or
        (not LEntity.TakeDamage) or (LEntity.Health <= 0) or (not LEntity.IsActor) then
        Continue;
      if not CanDamage(LEntity, LDamagePoint) then
        Continue;
      EnableBfgVision(LEntity, True);
      // the product in Double, one rounding to the float of the shader parameter
      LDiversity := Game.CRandomFloat * DIVERSITY_SCALE;
      FBeams.AddBeam(TD3EntityPtr.Make(Game, LEntity), GetPhysics.GetOrigin, GetPhysics.GetAxis, LBeamWidth,
        LDiversity, LSkin);
    end;
  finally
    LList.Free;
  end;
  if LCount <> 0 then
    StartSound(SBeamSound, D3_SND_CHANNEL_BODY2, 0, LLength);
  FDamageFreq := SpawnArgs.GetString(SDamageFreqKey);
  FNextDamageTime := Game.GetTime + BFG_DAMAGE_FREQUENCY;
  UpdateModelTransform;
end;

procedure TD3BFGProjectile.Explode(const ACollision: TCollisionTrace; const AIgnore: TD3Entity);
var
  LIndex, LJoint: Integer;
  LOwner, LTarget: TD3Entity;
  LDamage: AnsiString;
  LDamagePoint, LDir: TIdVec3;
  LScale, LBeamWidth: Single;
begin
  LOwner := GetOwner;
  LBeamWidth := SpawnArgs.GetFloat(SBeamWidthExplodeKey);
  LDamage := SpawnArgs.GetString(SDamageKey);
  for LIndex := 0 to FBeams.Count - 1 do
  begin
    LTarget := FBeams[LIndex].Target.GetEntity(Game);
    if not Assigned(LTarget) or not Assigned(LOwner) then
      Continue;
    if not CanDamage(LTarget, LDamagePoint) then
      Continue;
    FBeams.SetBeamWidth(LIndex, LBeamWidth);
    LScale := DamagePower;
    if LScale = 0 then
      LScale := 1.0;
    // if the projectile owner is a player and the projectile hit an actor
    if LOwner.IsPlayer and LTarget.IsActor then
    begin
      LOwner.SetLastHitTime(Game.GetTime);
      LOwner.AddProjectileHits(1);
      LScale := LScale * LOwner.PowerUpModifier(D3_POWERUP_MODIFIER_PROJECTILE_DAMAGE);
    end;
    if (LDamage <> '') and (LTarget.EntityNumber > NUM_CLIENTS - 1) then
    begin
      LDir := LTarget.GetPhysics.GetOrigin - GetPhysics.GetOrigin;
      LDir.Normalize;
      if ACollision.C.Id < 0 then
        LJoint := TD3JointClipIds.ToJoint(ACollision.C.Id)
      else
        LJoint := D3_INVALID_JOINT;
      LTarget.Damage(Self, LOwner, LDir, LDamage, LScale, LJoint);
    end;
  end;

  FBeams.FreeSecondModel;

  if not Assigned(AIgnore) then
    NoSplashDamage := True;

  if Assigned(AIgnore) then
    PostEventMS(FRemoveBeamsEvent, REMOVE_BEAMS_DELAY)
  else
    PostEventMS(FRemoveBeamsEvent, 0);

  inherited Explode(ACollision, AIgnore);
end;

class procedure TD3BFGProjectile.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LProjectile: TD3BFGProjectile;
begin
  LProjectile := TD3BFGProjectile(AInstance);
  LProjectile.FBeams.SaveTo(ASave);
  ASave.WriteInt(LProjectile.FNextDamageTime);
  ASave.WriteString(LProjectile.FDamageFreq);
end;

class procedure TD3BFGProjectile.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LProjectile: TD3BFGProjectile;
begin
  LProjectile := TD3BFGProjectile(AInstance);
  LProjectile.FBeams.RestoreFrom(ARestore);
  LProjectile.FNextDamageTime := ARestore.ReadInt;
  LProjectile.FDamageFreq := ARestore.ReadString;
end;

end.
