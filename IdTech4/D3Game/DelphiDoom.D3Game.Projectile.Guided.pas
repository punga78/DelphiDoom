{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idGuidedProjectile                        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Projectile.h, Projectile.cpp             }
{  (idGuidedProjectile: Spawn, Save, Restore, GetSeekPos, Think, Launch).      }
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
unit DelphiDoom.D3Game.Projectile.Guided;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.GravityCVar.Intf,
  DelphiDoom.D3Game.ProjectileStats.Intf, DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.Projectile;

type
  /// <summary>
  ///   idGuidedProjectile: a projectile that turns towards its enemy (the enemy of the AI that launched it, or what the
  ///   player aims at within 1000 units, else the enemy of the player with the most health). At every think in the
  ///   air it turns at most <c>turn_max</c> degrees a second divided by 60 (USERCMD_HZ) towards the seek position, with
  ///   a random swing of <c>random</c> degrees drawn every 200 ms (three numbers) and scaled down closer than
  ///   <c>clamp_dist</c>; with <c>burstMode</c> it stops turning and speeds up by <c>burstVelocity</c> within
  ///   <c>burstDist</c>.
  /// </summary>
  TD3GuidedProjectile = class(TD3Projectile)
  strict private
    FRndScale: TIdAngles;
    FRndAng: TIdAngles;
    FAngles: TIdAngles;
    FRndUpdateTime: Integer;
    FTurnMax: Single;
    FClampDist: Single;
    FBurstMode: Boolean;
    FUnGuided: Boolean;
    FBurstDist: Single;
    FBurstVelocity: Single;
    function PlayerAimEnemy(const APlayer: TD3Entity): TD3Entity;
    class function ActorTeam(const AActor: TD3Entity): Integer; static;
  protected
    /// <summary>speed: the length of the velocity the projectile flies at</summary>
    FSpeed: Single;
    /// <summary>enemy: what the projectile seeks</summary>
    FEnemy: TD3EntityPtr;
    /// <summary>
    ///   idGuidedProjectile::GetSeekPos: 12 units below the eyes of an actor enemy, the origin of another enemy, two
    ///   seconds of velocity ahead without one
    /// </summary>
    procedure GetSeekPos(out AOut: TIdVec3); virtual;
  public
    /// <summary>A guided projectile of the game (the arguments of TD3Projectile)</summary>
    constructor Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
      const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats = nil;
      const ASmoke: ID3SmokeEmitter = nil);
    /// <summary>idGuidedProjectile::Think: the turn towards the seek position, then idProjectile::Think</summary>
    procedure Think; override;
    /// <summary>
    ///   idGuidedProjectile::Launch: idProjectile::Launch, the enemy, the angles and the speed of the velocity, the
    ///   keys of the guidance
    /// </summary>
    procedure Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire: Single;
      const ALaunchPower: Single = 1.0; const ADamagePower: Single = 1.0); override;
    /// <summary>idGuidedProjectile::Save</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idGuidedProjectile::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>The enemy that the projectile seeks; nil if none or gone</summary>
    function Enemy: TD3Entity;
    /// <summary>The angles of the flight</summary>
    property FlightAngles: TIdAngles read FAngles;
    /// <summary>The speed of the flight</summary>
    property Speed: Single read FSpeed;
    /// <summary>unGuided: the burst stopped the guidance</summary>
    property UnGuided: Boolean read FUnGuided;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.EnemyList.Intf, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Actor.Eyes;

const
  // the eyes of an actor enemy, 12 units lower
  SEEK_EYE_DROP: Single = 12.0;
  // without an enemy: two seconds of the velocity ahead
  SEEK_AHEAD_SECONDS: Single = 2.0;
  // the random swing is drawn again every 200 ms
  RANDOM_UPDATE_TIME = 200;
  // the nose of the projectile, 10 units ahead of its origin
  NOSE_DISTANCE: Single = 10.0;
  // the aim of the player: 1000 units along the view
  PLAYER_AIM_DISTANCE: Single = 1000.0;
  // USERCMD_HZ
  USERCMD_HZ: Single = 60.0;
  // the -9999 of idActor::EnemyWithMostHealth
  NO_HEALTH = -9999;
  MASK_SHOT_RENDERMODEL = CONTENTS_SOLID or CONTENTS_RENDERMODEL;
  SRandomKey = 'random';
  SDefaultRandom = '15 15 0';
  STurnMaxKey = 'turn_max';
  SDefaultTurnMax = '180';
  SClampDistKey = 'clamp_dist';
  SDefaultClampDist = '256';
  SBurstModeKey = 'burstMode';
  SBurstDistKey = 'burstDist';
  SDefaultBurstDist = '64';
  SBurstVelocityKey = 'burstVelocity';
  SDefaultBurstVelocity = '1.25';
  STeamKey = 'team';

constructor TD3GuidedProjectile.Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
  const AGravity: ID3GravityCVar; const AStats: ID3ProjectileStats; const ASmoke: ID3SmokeEmitter);
begin
  inherited Create(AGame, ARegistry, AGravity, AStats, ASmoke);
  FSpeed := 0.0;
  FTurnMax := 0.0;
  FClampDist := 0.0;
  FRndScale.Zero;
  FRndAng.Zero;
  FRndUpdateTime := 0;
  FAngles.Zero;
  FBurstMode := False;
  FBurstDist := 0;
  FBurstVelocity := 0.0;
  FUnGuided := False;
end;

function TD3GuidedProjectile.Enemy: TD3Entity;
begin
  Result := FEnemy.GetEntity(Game);
end;

procedure TD3GuidedProjectile.GetSeekPos(out AOut: TIdVec3);
var
  LEnemy: TD3Entity;
begin
  LEnemy := Enemy;
  if Assigned(LEnemy) then
  begin
    if LEnemy.IsActor then
    begin
      AOut := TD3ActorEyes.EyePosition(LEnemy);
      AOut.Z := AOut.Z - SEEK_EYE_DROP;
    end
    else
      AOut := LEnemy.GetPhysics.GetOrigin;
  end
  else if Assigned(Body) then
    AOut := GetPhysics.GetOrigin + Body.GetLinearVelocity * SEEK_AHEAD_SECONDS
  else
    AOut := GetPhysics.GetOrigin;
end;

procedure TD3GuidedProjectile.Think;
var
  LDir, LSeekPos, LVelocity, LNose: TIdVec3;
  LDirAng, LDiff: TIdAngles;
  LDist, LFrac: Single;
  LIndex: Integer;
begin
  if (State = TD3ProjectileState.Launched) and not FUnGuided and Assigned(Body) then
  begin
    GetSeekPos(LSeekPos);

    if FRndUpdateTime < Game.GetTime then
    begin
      FRndAng.Pitch := FRndScale.Pitch * Game.CRandomFloat;
      FRndAng.Yaw := FRndScale.Yaw * Game.CRandomFloat;
      FRndAng.Roll := FRndScale.Roll * Game.CRandomFloat;
      FRndUpdateTime := Game.GetTime + RANDOM_UPDATE_TIME;
    end;

    LNose := Body.GetOrigin + Body.GetAxis.Rows[0] * NOSE_DISTANCE;

    LDir := LSeekPos - LNose;
    LDist := LDir.Normalize;
    LDir.ToAngles(LDirAng.Pitch, LDirAng.Yaw, LDirAng.Roll);

    // make it more accurate as it gets closer
    LFrac := LDist / FClampDist;
    if LFrac > 1.0 then
      LFrac := 1.0;

    LDiff := LDirAng - FAngles + FRndAng * LFrac;

    // clamp the to the max turn rate
    LDiff.Normalize180;
    for LIndex := 0 to 2 do
      if LDiff[LIndex] > FTurnMax then
        LDiff[LIndex] := FTurnMax
      else if LDiff[LIndex] < -FTurnMax then
        LDiff[LIndex] := -FTurnMax;
    FAngles := FAngles + LDiff;

    // make the visual model always points the dir we're traveling
    LDir := FAngles.ToForward;
    LVelocity := LDir * FSpeed;

    if FBurstMode and (LDist < FBurstDist) then
    begin
      FUnGuided := True;
      LVelocity := LVelocity * FBurstVelocity;
    end;

    Body.SetLinearVelocity(LVelocity);

    // align z-axis of model with the direction
    GetPhysics.SetAxis(ModelAxis(LDir));
  end;

  inherited Think;
end;

class function TD3GuidedProjectile.ActorTeam(const AActor: TD3Entity): Integer;
begin
  // idActor::team: idActor::Spawn reads it; the player of the port is not a TD3Actor
  if AActor is TD3Actor then
    Result := TD3Actor(AActor).Team
  else
    Result := AActor.SpawnArgs.GetInt(STeamKey, '0');
end;

function TD3GuidedProjectile.PlayerAimEnemy(const APlayer: TD3Entity): TD3Entity;
var
  LTrace: TCollisionTrace;
  LStart, LEnd: TIdVec3;
  LClip: TD3Clip;
  LHit, LMaster: TD3Entity;
  LLists: ID3EnemyLists;
  LValue, LMost: Integer;
  LCandidate: TD3Entity;
begin
  Result := nil;
  LStart := TD3ActorEyes.EyePosition(APlayer);
  LEnd := LStart + TD3Player(APlayer).ViewAxis.Rows[0] * PLAYER_AIM_DISTANCE;
  LClip := Game.GetClip;
  LTrace := Default(TCollisionTrace);
  LTrace.Fraction := 1.0;
  if Assigned(LClip) then
    LClip.TracePoint(LTrace, LStart, LEnd, MASK_SHOT_RENDERMODEL or CONTENTS_BODY, APlayer);
  if LTrace.Fraction < 1.0 then
  begin
    // idGameLocal::GetTraceEntity: the master of the entity hit, or the entity
    LHit := Game.GetEntityByNumber(LTrace.C.EntityNum);
    if Assigned(LHit) then
    begin
      LMaster := LHit.GetBindMaster;
      if Assigned(LMaster) then
        Result := LMaster
      else
        Result := LHit;
    end;
  end;

  // ignore actors on the player's team
  if Assigned(Result) and Result.IsActor and (ActorTeam(Result) <> ActorTeam(APlayer)) then
    Exit;

  // idActor::EnemyWithMostHealth: the enemies of the player in the order of its list, not hidden
  Result := nil;
  if not Supports(Game, ID3EnemyLists, LLists) then
    Exit;
  LMost := NO_HEALTH;
  for LValue in LLists.GetEnemies(TD3EntityPtr.Make(Game, APlayer).Value) do
  begin
    LCandidate := TD3EntityPtr.FromValue(LValue).GetEntity(Game);
    if Assigned(LCandidate) and not LCandidate.IsHidden and (LCandidate.Health > LMost) then
    begin
      Result := LCandidate;
      LMost := LCandidate.Health;
    end;
  end;
end;

procedure TD3GuidedProjectile.Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire: Single;
  const ALaunchPower: Single; const ADamagePower: Single);
var
  LOwner, LEnemy: TD3Entity;
  LVelocity: TIdVec3;
begin
  inherited Launch(AStart, ADir, APushVelocity, ATimeSinceFire, ALaunchPower, ADamagePower);
  LOwner := GetOwner;
  if Assigned(LOwner) then
  begin
    LEnemy := nil;
    if LOwner is TD3AI then
      LEnemy := TD3AI(LOwner).EnemyOf
    else if LOwner is TD3Player then
      LEnemy := PlayerAimEnemy(LOwner);
    if (LOwner is TD3AI) or (LOwner is TD3Player) then
      FEnemy := TD3EntityPtr.Make(Game, LEnemy);
  end;
  LVelocity.Zero;
  if Assigned(Body) then
    LVelocity := Body.GetLinearVelocity;
  LVelocity.ToAngles(FAngles.Pitch, FAngles.Yaw, FAngles.Roll);
  FSpeed := LVelocity.Length;
  FRndScale := SpawnArgs.GetAngles(SRandomKey, SDefaultRandom);
  FTurnMax := SpawnArgs.GetFloat(STurnMaxKey, SDefaultTurnMax) / USERCMD_HZ;
  FClampDist := SpawnArgs.GetFloat(SClampDistKey, SDefaultClampDist);
  FBurstMode := SpawnArgs.GetBool(SBurstModeKey);
  FUnGuided := False;
  FBurstDist := SpawnArgs.GetFloat(SBurstDistKey, SDefaultBurstDist);
  FBurstVelocity := SpawnArgs.GetFloat(SBurstVelocityKey, SDefaultBurstVelocity);
  UpdateModelTransform;
end;

class procedure TD3GuidedProjectile.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LProjectile: TD3GuidedProjectile;
begin
  LProjectile := TD3GuidedProjectile(AInstance);
  ASave.WriteInt(LProjectile.FEnemy.Value);
  ASave.WriteFloat(LProjectile.FSpeed);
  ASave.WriteAngles(LProjectile.FRndScale);
  ASave.WriteAngles(LProjectile.FRndAng);
  ASave.WriteInt(LProjectile.FRndUpdateTime);
  ASave.WriteFloat(LProjectile.FTurnMax);
  ASave.WriteFloat(LProjectile.FClampDist);
  ASave.WriteAngles(LProjectile.FAngles);
  ASave.WriteBool(LProjectile.FBurstMode);
  ASave.WriteBool(LProjectile.FUnGuided);
  ASave.WriteFloat(LProjectile.FBurstDist);
  ASave.WriteFloat(LProjectile.FBurstVelocity);
end;

class procedure TD3GuidedProjectile.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LProjectile: TD3GuidedProjectile;
begin
  LProjectile := TD3GuidedProjectile(AInstance);
  LProjectile.FEnemy := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LProjectile.FSpeed := ARestore.ReadFloat;
  LProjectile.FRndScale := ARestore.ReadAngles;
  LProjectile.FRndAng := ARestore.ReadAngles;
  LProjectile.FRndUpdateTime := ARestore.ReadInt;
  LProjectile.FTurnMax := ARestore.ReadFloat;
  LProjectile.FClampDist := ARestore.ReadFloat;
  LProjectile.FAngles := ARestore.ReadAngles;
  LProjectile.FBurstMode := ARestore.ReadBool;
  LProjectile.FUnGuided := ARestore.ReadBool;
  LProjectile.FBurstDist := ARestore.ReadFloat;
  LProjectile.FBurstVelocity := ARestore.ReadFloat;
end;

end.
