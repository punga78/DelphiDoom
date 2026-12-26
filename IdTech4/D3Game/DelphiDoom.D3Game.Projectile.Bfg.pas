{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idBFGProjectile                           }
{                                                                              }
{  Port of Doom 3 (id Software): game\Projectile.h, Projectile.cpp             }
{  (idBFGProjectile: Spawn, Save, Restore, Think, Launch, Explode,             }
{  Event_RemoveBeams). The beams are targets that take damage: their render    }
{  entities, the second model, the BFG vision of the player, the projectile    }
{  hits and the power ups of the player are not ported.                        }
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
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.ProjectileStats.Intf, DelphiDoom.D3Game.SmokeEmitter.Intf,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.Projectile;

type
  /// <summary>
  ///   idBFGProjectile: at the launch every actor that is alive, active, takes damage and can be reached within
  ///   <c>damageRadius</c> (512) of the projectile becomes a target of a beam (one random number each, the diversity
  ///   of the beam); in the air the projectile turns and every 333 ms a target takes <c>def_damageFreq</c>; when it
  ///   explodes every target it reaches takes <c>def_damage</c>, and the projectile does no splash damage when it
  ///   explodes on its own (fuse, death).
  ///   <para>Differences: the beams and the second model are not drawn (their render entities are not kept), the
  ///   player sees no BFG vision, the hits and the power ups of the player are not counted.</para>
  /// </summary>
  TD3BFGProjectile = class(TD3Projectile)
  strict private
    // beamTargets: only the targets, the render entities of the beams are not ported
    FBeamTargets: TList<TD3EntityPtr>;
    FNextDamageTime: Integer;
    FDamageFreq: AnsiString;
    FRemoveBeamsEvent: TDoomScriptEventDef;
    function CanDamage(const ATarget: TD3Entity; out ADamagePoint: TIdVec3): Boolean;
    procedure EventRemoveBeams;
  public
    /// <summary>A BFG projectile of the game (the arguments of TD3Projectile)</summary>
    constructor Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
      const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats = nil;
      const ASmoke: ID3SmokeEmitter = nil);
    destructor Destroy; override;
    /// <summary>idBFGProjectile::Spawn (after idProjectile::Spawn): no targets, no damage yet</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> line of <c>&lt;removeBeams&gt;</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry); static;
    /// <summary>
    ///   idBFGProjectile::Think: in the air the targets that are still there take <c>def_damageFreq</c> when the
    ///   time of the damage has come (only the first one: the time moves on with it), the projectile turns with the
    ///   time of the game; then idProjectile::Think
    /// </summary>
    procedure Think; override;
    /// <summary>
    ///   idBFGProjectile::Launch: idProjectile::Launch with no time since the fire, then the targets, the sound
    ///   <c>snd_beam</c> when the box of the radius touched any entity, <c>def_damageFreq</c> and its time
    /// </summary>
    procedure Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire: Single;
      const ALaunchPower: Single = 1.0; const ADamagePower: Single = 1.0); override;
    /// <summary>
    ///   idBFGProjectile::Explode: every target that is still there and reached takes <c>def_damage</c> from the
    ///   projectile and its owner (none without an owner); no splash damage when nothing was hit; the beams go 750 ms
    ///   later (at once when nothing was hit); then idProjectile::Explode
    /// </summary>
    procedure Explode(const ACollision: TCollisionTrace; const AIgnore: TD3Entity); override;
    /// <summary>
    ///   idBFGProjectile::Save: the targets as entity pointers, the time of the next damage and
    ///   <c>def_damageFreq</c> (the render entities of the beams and of the second model are not ported)
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idBFGProjectile::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>The targets of the beams that are still in the game</summary>
    function BeamTargets: TArray<TD3Entity>;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Angles, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Clip,
  DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.JointClipIds, DelphiDoom.D3Game.RadiusDamage.Intf;

const
  SRemoveBeams = '<removeBeams>';
  SDamageRadiusKey = 'damageRadius';
  SDefaultDamageRadius = '512';
  SDamageFreqKey = 'def_damageFreq';
  SDamageKey = 'def_damage';
  SBeamSound = 'snd_beam';
  SSaveTargets = 'idBFGProjectile::Restore: invalid number of beam targets (%d)';
  BFG_DAMAGE_FREQUENCY = 333;
  // PostEventMS( &EV_RemoveBeams, 750 ) when the projectile hit something
  REMOVE_BEAMS_DELAY = 750;
  // gameLocal.numClients is 1 in a game of one player: the local player is not damaged by the explosion
  NUM_CLIENTS = 1;
  // the time of the game turns the projectile: ( time & 4095 ) * 360 / -4096
  ANGLE_PERIOD_MASK = 4095;
  ANGLE_PERIOD: Single = -4096.0;
  FULL_CIRCLE: Single = 360.0;

constructor TD3BFGProjectile.Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
  const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats; const ASmoke: ID3SmokeEmitter);
begin
  inherited Create(AGame, ARegistry, AGravity, AStats, ASmoke);
  FBeamTargets := TList<TD3EntityPtr>.Create;
  FRemoveBeamsEvent := ARegistry.Define(SRemoveBeams);
end;

destructor TD3BFGProjectile.Destroy;
begin
  // FreeBeams: the render entities of the beams and the BFG vision of the player are not ported
  FreeAndNil(FBeamTargets);
  inherited Destroy;
end;

class procedure TD3BFGProjectile.SpawnClass(const AInstance: TD3Class);
var
  LProjectile: TD3BFGProjectile;
begin
  LProjectile := TD3BFGProjectile(AInstance);
  LProjectile.FBeamTargets.Clear;
  // model_two (the second model) is a render entity: not ported
  LProjectile.FNextDamageTime := 0;
  LProjectile.FDamageFreq := '';
end;

class procedure TD3BFGProjectile.DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define(SRemoveBeams),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3BFGProjectile(ATarget).EventRemoveBeams;
    end);
end;

function TD3BFGProjectile.CanDamage(const ATarget: TD3Entity; out ADamagePoint: TIdVec3): Boolean;
var
  LRadiusDamage: ID3RadiusDamage;
begin
  ADamagePoint.Zero;
  LRadiusDamage := Game.GetRadiusDamage;
  Result := Assigned(LRadiusDamage) and LRadiusDamage.CanDamage(ATarget, GetPhysics.GetOrigin, ADamagePoint);
end;

procedure TD3BFGProjectile.EventRemoveBeams;
begin
  // FreeBeams and UpdateVisuals: the render entities of the beams are not ported (the targets stay, as in the
  // original, which frees only the beams)
end;

function TD3BFGProjectile.BeamTargets: TArray<TD3Entity>;
var
  LTargets: TList<TD3Entity>;
  LPointer: TD3EntityPtr;
  LEntity: TD3Entity;
begin
  LTargets := TList<TD3Entity>.Create;
  try
    for LPointer in FBeamTargets do
    begin
      LEntity := LPointer.GetEntity(Game);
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
  LPoint: TIdVec3;
  LScale: Single;
  LAngles: TIdAngles;
begin
  if State = TD3ProjectileState.Launched then
  begin
    // update beam targets
    for LIndex := 0 to FBeamTargets.Count - 1 do
    begin
      LTarget := FBeamTargets[LIndex].GetEntity(Game);
      if not Assigned(LTarget) then
        Continue;
      // the end of the beam (the centre of the box of the target) is a parameter of the render entity: not ported
      if Game.GetTime > FNextDamageTime then
      begin
        if (FDamageFreq <> '') and CanDamage(LTarget, LPoint) then
        begin
          LPoint := LTarget.GetPhysics.GetOrigin - GetPhysics.GetOrigin;
          LPoint.Normalize;
          LScale := DamagePower;
          if LScale = 0 then
            LScale := 1.0;
          LTarget.Damage(Self, GetOwner, LPoint, FDamageFreq, LScale, D3_INVALID_JOINT);
        end;
        // the beam that does not reach is hidden (its colour) and the BFG vision of the player: not ported
        FNextDamageTime := Game.GetTime + BFG_DAMAGE_FREQUENCY;
      end;
    end;

    // the second model follows the projectile: not ported
    LAngles.Pitch := (Game.GetTime and ANGLE_PERIOD_MASK) * FULL_CIRCLE / ANGLE_PERIOD;
    LAngles.Yaw := LAngles.Pitch;
    LAngles.Roll := 0.0;
    SetAngles(LAngles);
    // the axis of the second model and UpdateVisuals: not ported
  end;

  inherited Think;
end;

procedure TD3BFGProjectile.Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire: Single;
  const ALaunchPower: Single; const ADamagePower: Single);
var
  LRadius: Single;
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
  LBounds := TGeoBounds.Make(TD3ClipConvert.ToGeo(GetPhysics.GetOrigin), TD3ClipConvert.ToGeo(GetPhysics.GetOrigin));
  LBounds.ExpandSelf(LRadius);

  // beam_WidthFly, skin_beam and model_two are of the render entities of the beams: not ported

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
      // the BFG vision of a player target is not ported
      // SHADERPARM_DIVERSITY of the render entity of the beam: the number is drawn, the beam is not drawn
      Game.CRandomFloat;
      FBeamTargets.Add(TD3EntityPtr.Make(Game, LEntity));
    end;
  finally
    LList.Free;
  end;
  if LCount <> 0 then
    StartSound(SBeamSound, D3_SND_CHANNEL_BODY2, 0, LLength);
  FDamageFreq := SpawnArgs.GetString(SDamageFreqKey);
  FNextDamageTime := Game.GetTime + BFG_DAMAGE_FREQUENCY;
end;

procedure TD3BFGProjectile.Explode(const ACollision: TCollisionTrace; const AIgnore: TD3Entity);
var
  LIndex, LJoint: Integer;
  LOwner, LTarget: TD3Entity;
  LDamage: AnsiString;
  LDamagePoint, LDir: TIdVec3;
  LScale: Single;
begin
  LOwner := GetOwner;
  // beam_WidthExplode is of the render entities of the beams: not ported
  LDamage := SpawnArgs.GetString(SDamageKey);
  for LIndex := 0 to FBeamTargets.Count - 1 do
  begin
    LTarget := FBeamTargets[LIndex].GetEntity(Game);
    if not Assigned(LTarget) or not Assigned(LOwner) then
      Continue;
    if not CanDamage(LTarget, LDamagePoint) then
      Continue;
    LScale := DamagePower;
    if LScale = 0 then
      LScale := 1.0;
    // the hits and the power ups of a player owner are not ported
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

  // the second model is a render entity: not ported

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
  LPointer: TD3EntityPtr;
begin
  LProjectile := TD3BFGProjectile(AInstance);
  ASave.WriteInt(LProjectile.FBeamTargets.Count);
  // the render entity and the handle of each beam, and the second model, are not ported
  for LPointer in LProjectile.FBeamTargets do
    ASave.WriteInt(LPointer.Value);
  ASave.WriteInt(LProjectile.FNextDamageTime);
  ASave.WriteString(LProjectile.FDamageFreq);
end;

class procedure TD3BFGProjectile.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LProjectile: TD3BFGProjectile;
  LCount, LIndex: Integer;
begin
  LProjectile := TD3BFGProjectile(AInstance);
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > D3_MAX_GENTITIES) then
    ARestore.Error(AnsiString(Format(SSaveTargets, [LCount])));
  LProjectile.FBeamTargets.Clear;
  for LIndex := 0 to LCount - 1 do
    LProjectile.FBeamTargets.Add(TD3EntityPtr.FromValue(ARestore.ReadInt));
  LProjectile.FNextDamageTime := ARestore.ReadInt;
  LProjectile.FDamageFreq := ARestore.ReadString;
end;

end.
