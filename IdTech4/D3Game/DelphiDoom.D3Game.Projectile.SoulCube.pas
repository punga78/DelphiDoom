{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idSoulCubeMissile                         }
{                                                                              }
{  Port of Doom 3 (id Software): game\Projectile.h, Projectile.cpp             }
{  (idSoulCubeMissile: Spawn, Save, Restore, KillTarget, Think, GetSeekPos,    }
{  ReturnToOwner, Launch).                                                     }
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
unit DelphiDoom.D3Game.Projectile.SoulCube;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Particle.Intf, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.GravityCVar.Intf,
  DelphiDoom.D3Game.ProjectileStats.Intf, DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.Projectile.Guided;

type
  /// <summary>
  ///   idSoulCubeMissile: the soul cube of the player. It is launched <c>launchDist</c> ahead (plus
  ///   <c>launchOffset</c>), collides with nothing, speeds up from <c>startingVelocity</c> in <c>accelTime</c> seconds
  ///   and seeks its enemy (or a point 256 units ahead when it has no actor enemy). Within 32 units it kills the enemy
  ///   (<c>def_damage</c>, the health of the enemy into the health pool of the player, the figure of the enemy at a
  ///   quarter of the time, the smoke <c>smoke_kill</c> for 1.5 s around it) and returns to the eyes of its owner,
  ///   where it hides, goes 2 s later and frees the soul cube weapon of the player.
  /// </summary>
  TD3SoulCubeMissile = class(TD3GuidedProjectile)
  strict private
    FStartingVelocity: TIdVec3;
    FEndingVelocity: TIdVec3;
    FAccelTime: Single;
    FLaunchTime: Integer;
    FKillPhase: Boolean;
    FReturnPhase: Boolean;
    FDestOrg: TIdVec3;
    FOrbitOrg: TIdVec3;
    FOrbitTime: Integer;
    FSmokeKillTime: Integer;
    FSmokeKill: IDeclParticle;
    FSmokeKillName: AnsiString;
    procedure SpawnSoulCube;
    procedure ReturnToOwner;
    procedure KillTarget(const ADir: TIdVec3);
  protected
    /// <summary>
    ///   idSoulCubeMissile::GetSeekPos: the eyes of the owner when it returns, <c>destOrg</c> when it is set, else the
    ///   seek position of the guided projectile
    /// </summary>
    procedure GetSeekPos(out AOut: TIdVec3); override;
  public
    /// <summary>A soul cube of the game (the arguments of TD3Projectile)</summary>
    constructor Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
      const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats = nil;
      const ASmoke: ID3SmokeEmitter = nil);
    /// <summary>idSoulCubeMissile::Spawn: no velocities, no phase, no smoke</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   idSoulCubeMissile::Think, only in the air: the smoke of the kill (one random number a think in the first
    ///   1.5 s of the kill, emitted or not) or the acceleration, the guided think, then the kill or the return within
    ///   32 units of the seek position
    /// </summary>
    procedure Think; override;
    /// <summary>idSoulCubeMissile::Launch</summary>
    procedure Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire: Single;
      const ALaunchPower: Single = 1.0; const ADamagePower: Single = 1.0); override;
    /// <summary>idSoulCubeMissile::Save (the smoke by the name of its declaration)</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idSoulCubeMissile::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>killPhase: it orbits the enemy it killed</summary>
    property KillPhase: Boolean read FKillPhase;
    /// <summary>returnPhase: it goes back to its owner</summary>
    property ReturnPhase: Boolean read FReturnPhase;
    /// <summary>destOrg: the point it seeks without an actor enemy (zero with one)</summary>
    property DestOrg: TIdVec3 read FDestOrg;
    /// <summary>orbitOrg: the centre of the enemy it killed</summary>
    property OrbitOrg: TIdVec3 read FOrbitOrg;
    /// <summary>smokeKillTime</summary>
    property SmokeKillTime: Integer read FSmokeKillTime;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.Actor,
  DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Actor.Eyes, DelphiDoom.D3Game.Physics.AF;

const
  // the kill and the return start within 32 units of the seek position
  REACH_DISTANCE: Single = 32.0;
  // the smoke of the kill around the enemy for 1.5 s
  ORBIT_TIME = 1500;
  // without an actor enemy the cube seeks 256 units ahead
  DEST_DISTANCE: Single = 256.0;
  // the speed of the return
  RETURN_SPEED_SCALE: Single = 0.65;
  // the figure of the enemy killed slows down
  KILL_TIME_SCALE: Single = 0.25;
  // the cube goes 2 s after its return
  REMOVE_DELAY: Single = 2.0;
  ACCEL_TIME_SCALE: Single = 1000.0;
  SLaunchDistKey = 'launchDist';
  SLaunchOffsetKey = 'launchOffset';
  SDefaultLaunchOffset = '0 0 -4';
  SStartingVelocityKey = 'startingVelocity';
  SDefaultStartingVelocity = '15 0 0';
  SEndingVelocityKey = 'endingVelocity';
  SDefaultEndingVelocity = '1500 0 0';
  SAccelTimeKey = 'accelTime';
  SDefaultAccelTime = '5';
  SSmokeKillKey = 'smoke_kill';
  SDamageKey = 'def_damage';
  SBossKey = 'boss';
  SExplodeSound = 'snd_explode';
  SReturnSound = 'snd_return';

constructor TD3SoulCubeMissile.Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
  const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats; const ASmoke: ID3SmokeEmitter);
begin
  inherited Create(AGame, ARegistry, AGravity, AStats, ASmoke);
  FDestOrg.Zero;
  FOrbitOrg.Zero;
  FOrbitTime := 0;
end;

class procedure TD3SoulCubeMissile.SpawnClass(const AInstance: TD3Class);
begin
  TD3SoulCubeMissile(AInstance).SpawnSoulCube;
end;

procedure TD3SoulCubeMissile.SpawnSoulCube;
begin
  FStartingVelocity.Zero;
  FEndingVelocity.Zero;
  FAccelTime := 0.0;
  FLaunchTime := 0;
  FKillPhase := False;
  FReturnPhase := False;
  FSmokeKillTime := 0;
  FSmokeKill := nil;
  FSmokeKillName := '';
end;

procedure TD3SoulCubeMissile.KillTarget(const ADir: TIdVec3);
var
  LOwner, LEnemy: TD3Entity;
  LSmokeName: AnsiString;
  LLength: Integer;
  LPhysics: TD3PhysicsAF;
begin
  ReturnToOwner;
  LEnemy := Enemy;
  if not Assigned(LEnemy) or not LEnemy.IsActor then
    Exit;
  FKillPhase := True;
  FOrbitOrg := (LEnemy.GetPhysics.GetAbsBoundsMin + LEnemy.GetPhysics.GetAbsBoundsMax) * 0.5;
  FOrbitTime := Game.GetTime;
  FSmokeKillTime := 0;
  LSmokeName := SpawnArgs.GetString(SSmokeKillKey);
  if LSmokeName <> '' then
  begin
    FSmokeKillName := LSmokeName;
    FSmokeKill := nil;
    if Assigned(Smoke) then
      FSmokeKill := Smoke.FindSmoke(LSmokeName);
    FSmokeKillTime := Game.GetTime;
  end;
  LOwner := GetOwner;
  if (LEnemy.Health > 0) and (LOwner is TD3Player) and (LOwner.Health > 0) and
    not LEnemy.SpawnArgs.GetBool(SBossKey) then
    TD3Player(LOwner).GiveHealthPool(LEnemy.Health);
  LEnemy.Damage(Self, LOwner, ADir, SpawnArgs.GetString(SDamageKey), 1.0, D3_INVALID_JOINT);
  // GetAFPhysics()->SetTimeScale( 0.25 ): an actor of the port without a figure has no physics of a figure
  LPhysics := nil;
  if LEnemy is TD3Actor then
    LPhysics := TD3Actor(LEnemy).GetAFPhysics;
  if Assigned(LPhysics) then
    LPhysics.SetTimeScale(KILL_TIME_SCALE);
  StartSound(SExplodeSound, D3_SND_CHANNEL_BODY, 0, LLength);
end;

procedure TD3SoulCubeMissile.Think;
var
  LPercent, LDiversity: Single;
  LSeekPos: TIdVec3;
  LOwner: TD3Entity;
  LEmitted: Boolean;
  LLength: Integer;
begin
  if State <> TD3ProjectileState.Launched then
    Exit;
  if FKillPhase then
  begin
    // orbit the mob, cascading down
    if Game.GetTime < FOrbitTime + ORBIT_TIME then
    begin
      // the number is an argument of EmitSmoke: drawn also without a smoke
      LDiversity := Game.CRandomFloat;
      LEmitted := Assigned(Smoke) and
        Smoke.EmitSmoke(FSmokeKill, FSmokeKillTime, LDiversity, FOrbitOrg, TIdMat3.Identity);
      if not LEmitted then
        FSmokeKillTime := Game.GetTime;
    end;
  end
  else if (FAccelTime <> 0) and (Game.GetTime < FLaunchTime + FAccelTime * ACCEL_TIME_SCALE) then
  begin
    LPercent := (Game.GetTime - FLaunchTime) / (FAccelTime * ACCEL_TIME_SCALE);
    FSpeed := (FStartingVelocity + (FStartingVelocity + FEndingVelocity) * LPercent).Length;
  end;
  inherited Think;
  GetSeekPos(LSeekPos);
  if (LSeekPos - GetPhysics.GetOrigin).Length < REACH_DISTANCE then
  begin
    if FReturnPhase then
    begin
      StopSound(D3_SND_CHANNEL_ANY);
      StartSound(SReturnSound, D3_SND_CHANNEL_BODY2, 0, LLength);
      Hide;
      PostEventSec(Game.GetEvents.Remove, REMOVE_DELAY);
      LOwner := GetOwner;
      if LOwner is TD3Player then
        TD3Player(LOwner).SetSoulCubeProjectile(nil);
      SetProjectileState(TD3ProjectileState.Fizzled);
    end
    else if not FKillPhase then
      KillTarget(GetPhysics.GetAxis.Rows[0]);
  end;
end;

procedure TD3SoulCubeMissile.GetSeekPos(out AOut: TIdVec3);
var
  LOwner: TD3Entity;
begin
  LOwner := GetOwner;
  if FReturnPhase and Assigned(LOwner) and LOwner.IsActor then
  begin
    AOut := TD3ActorEyes.EyePosition(LOwner);
    Exit;
  end;
  if not FDestOrg.Compare(TIdVec3.Create(0, 0, 0)) then
  begin
    AOut := FDestOrg;
    Exit;
  end;
  inherited GetSeekPos(AOut);
end;

procedure TD3SoulCubeMissile.ReturnToOwner;
begin
  FSpeed := FSpeed * RETURN_SPEED_SCALE;
  FKillPhase := False;
  FReturnPhase := True;
  SmokeFlyTime := 0;
end;

procedure TD3SoulCubeMissile.Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire: Single;
  const ALaunchPower: Single; const ADamagePower: Single);
var
  LNewStart: TIdVec3;
  LEnemy, LOwner: TD3Entity;
begin
  // push it out a little
  LNewStart := AStart + ADir * SpawnArgs.GetFloat(SLaunchDistKey);
  LNewStart := LNewStart + SpawnArgs.GetVector(SLaunchOffsetKey, SDefaultLaunchOffset);
  inherited Launch(LNewStart, ADir, APushVelocity, ATimeSinceFire, ALaunchPower, ADamagePower);
  LEnemy := Enemy;
  if not Assigned(LEnemy) or not LEnemy.IsActor then
    FDestOrg := AStart + ADir * DEST_DISTANCE
  else
    FDestOrg.Zero;
  // never collide.. think routine will decide when to detonate
  if Assigned(Body) then
    Body.SetClipMask(0);
  FStartingVelocity := SpawnArgs.GetVector(SStartingVelocityKey, SDefaultStartingVelocity);
  FEndingVelocity := SpawnArgs.GetVector(SEndingVelocityKey, SDefaultEndingVelocity);
  FAccelTime := SpawnArgs.GetFloat(SAccelTimeKey, SDefaultAccelTime);
  if Assigned(Body) then
    Body.SetLinearVelocity(Body.GetAxis.Rows[2] * FStartingVelocity.Length);
  FLaunchTime := Game.GetTime;
  FKillPhase := False;
  UpdateModelTransform;

  LOwner := GetOwner;
  if LOwner is TD3Player then
    TD3Player(LOwner).SetSoulCubeProjectile(Self);
end;

class procedure TD3SoulCubeMissile.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LMissile: TD3SoulCubeMissile;
begin
  LMissile := TD3SoulCubeMissile(AInstance);
  ASave.WriteVec3(LMissile.FStartingVelocity);
  ASave.WriteVec3(LMissile.FEndingVelocity);
  ASave.WriteFloat(LMissile.FAccelTime);
  ASave.WriteInt(LMissile.FLaunchTime);
  ASave.WriteBool(LMissile.FKillPhase);
  ASave.WriteBool(LMissile.FReturnPhase);
  ASave.WriteVec3(LMissile.FDestOrg);
  ASave.WriteInt(LMissile.FOrbitTime);
  ASave.WriteVec3(LMissile.FOrbitOrg);
  ASave.WriteInt(LMissile.FSmokeKillTime);
  // WriteParticle: the name of the declaration ('' for none)
  ASave.WriteString(LMissile.FSmokeKillName);
end;

class procedure TD3SoulCubeMissile.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LMissile: TD3SoulCubeMissile;
begin
  LMissile := TD3SoulCubeMissile(AInstance);
  LMissile.FStartingVelocity := ARestore.ReadVec3;
  LMissile.FEndingVelocity := ARestore.ReadVec3;
  LMissile.FAccelTime := ARestore.ReadFloat;
  LMissile.FLaunchTime := ARestore.ReadInt;
  LMissile.FKillPhase := ARestore.ReadBool;
  LMissile.FReturnPhase := ARestore.ReadBool;
  LMissile.FDestOrg := ARestore.ReadVec3;
  LMissile.FOrbitTime := ARestore.ReadInt;
  LMissile.FOrbitOrg := ARestore.ReadVec3;
  LMissile.FSmokeKillTime := ARestore.ReadInt;
  LMissile.FSmokeKillName := ARestore.ReadString;
  LMissile.FSmokeKill := nil;
  if (LMissile.FSmokeKillName <> '') and Assigned(LMissile.Smoke) then
    LMissile.FSmokeKill := LMissile.Smoke.FindSmoke(LMissile.FSmokeKillName);
end;

end.
