{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a shot at the head of a      }
{  zombie in mars_city1 (the real data)                                        }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. A                     }
{  monster_zombie_jumpsuit (damage_zone head *Neck, damage_scale head 2,       }
{  ragdoll) is spawned behind the player; a bullet at its head takes twice     }
{  the damage of a bullet at its chest; killed, it stays dead.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityHeadShot;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityHeadShot = class
  strict private
    class function Base: string; static;
  public
    /// <summary>
    ///   The zones of the zombie are read from its joints; a projectile_sentry_bullet (5) that hits a joint of the zone
    ///   head takes 10, one at the chest 5
    /// </summary>
    [Test]
    procedure UnColpoAllaTestaDovrebbeFareIlDoppioDelDanno;
    /// <summary>
    ///   Killed by a shot at the head, the zombie is dead with its figure running; for 10 s it stays dead (health
    ///   at most 0, the figure on), it is not removed (monster_zombie_base::state_Killed waits for the action dead
    ///   and stops thinking, it has no state_Dead) and it never hurts the player again
    /// </summary>
    [Test]
    procedure IlMostroMortoDovrebbeRestareMorto;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, System.Math, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk,
  DelphiDoom.Wad.Fs.DiskWriter, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.SysCmds.Spawn, DelphiDoom.D3Game.Types, DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine,
  DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SZombie = 'headshot_zombie';
  SBullet = 'projectile_sentry_bullet';
  SHeadGroup = 'head';
  SChestGroup = 'chest';
  START_FRAMES = 100;
  FLIGHT_FRAMES = 10;
  // 10 s at 16 ms a frame
  DEAD_FRAMES = 625;
  SENTRY_BULLET_DAMAGE = 5;
  HEAD_SCALE = 2;
  // the bullet starts this far from the joint, on the side of the player and level with the joint
  SHOT_DISTANCE = 48;
  // the zombie behind the player and to his right, on the floor of the room
  ZOMBIE_BEHIND = 240.0;
  ZOMBIE_SIDE = 240.0;

class function TTestD3GameMarsCityHeadShot.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

// GetPhysics gives an interface: a temporary of the test method would outlive the engine and free the physics after it
function OriginOf(const AEntity: TD3Entity): TIdVec3;
begin
  Result := AEntity.GetPhysics.GetOrigin;
end;

function Zombie(const AEngine: TD3Engine): TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := AEngine.Game.Game.FindEntity(SZombie);
  if LEntity is TD3AI then
    Result := TD3AI(LEntity)
  else
    Result := nil;
end;

// the first joint of that zone; -1 if the zone has none
function JointOfGroup(const AZombie: TD3AI; const AGroup: AnsiString): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to AZombie.DamageGroups.NumJoints - 1 do
    if AZombie.DamageGroups.GetDamageGroup(LIndex) = AGroup then
      Exit(LIndex);
  Result := -1;
end;

// mars_city1 without the intro, after the frames of the start, with the zombie spawned behind the player
function StartWithZombie(const ABase, ASave: string; out APlayer: TD3Entity): TD3Engine;
var
  LEnvironment: TD3EngineEnvironment;
  LIndex: Integer;
  LOrigin: TIdVec3;
  LArgs: TIdCmdArgs;
begin
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := TGameDisk.Create;
  LEnvironment.DiskWriter := TGameDiskWriter.Create;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
    end;
  LEnvironment.BasePath := ABase;
  LEnvironment.SavePath := ASave;
  Result := TD3Engine.Create(LEnvironment);
  try
    Result.Init(['+set', 'fs_basepath', AnsiString(ABase), '+set', 'fs_savepath', AnsiString(ASave), '+map', SMap]);
    TD3MarsCityIntro.Cancel(Result);
    for LIndex := 1 to START_FRAMES do
      Result.RunFrame;
    APlayer := Result.Game.Game.GetLocalPlayer;
    Assert.IsNotNull(APlayer, 'player');
    LOrigin := OriginOf(APlayer);
    LArgs := TIdCmdArgs.Create;
    try
      LArgs.TokenizeString(AnsiString(Format('spawn monster_zombie_jumpsuit name %s origin "%.2f %.2f %.2f" angle %.2f',
        [SZombie, LOrigin.X - ZOMBIE_BEHIND, LOrigin.Y - ZOMBIE_SIDE, LOrigin.Z + 1,
        RadToDeg(ArcTan2(ZOMBIE_SIDE, ZOMBIE_BEHIND))], TFormatSettings.Invariant)), False);
      TD3SpawnCommand.Execute(Result.Game.Game, LArgs);
    finally
      LArgs.Free;
    end;
    Assert.IsNotNull(Zombie(Result), SZombie);
    // the combat model is linked after the presentation of the frame
    Result.RunFrame;
  except
    Result.Free;
    raise;
  end;
end;

// a bullet of the player at the joint, from the side of the player: the damage it does to the zombie
function ShootJoint(const AEngine: TD3Engine; const APlayer: TD3Entity; const AJoint: Integer): Integer;
var
  LZombie: TD3AI;
  LTarget, LStart, LDir: TIdVec3;
  LAxis: TIdMat3;
  LArgs: TIdDict;
  LEntity: TD3Entity;
  LBullet: TD3Projectile;
  LIndex, LHealth, LExploded: Integer;
begin
  LZombie := Zombie(AEngine);
  LHealth := LZombie.Health;
  LTarget.Zero;
  LAxis := TIdMat3.Identity;
  Assert.IsTrue(LZombie.GetJointWorldTransform(AJoint, LTarget, LAxis), 'joint');
  LDir := OriginOf(APlayer) - LTarget;
  LDir.Z := 0;
  LDir.Normalize;
  LStart := LTarget + LDir * SHOT_DISTANCE;
  LDir := LTarget - LStart;
  LDir.Normalize;
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', SBullet);
    Assert.IsTrue(AEngine.Game.Game.SpawnEntityDef(LArgs, LEntity), SBullet);
  finally
    LArgs.Free;
  end;
  LBullet := LEntity as TD3Projectile;
  LExploded := AEngine.Game.ProjectileStats.GetExploded;
  LBullet.CreateProjectile(APlayer, LStart, LDir);
  LBullet.Launch(LStart, LDir, TIdVec3.Create(0, 0, 0), 0);
  for LIndex := 1 to FLIGHT_FRAMES do
    AEngine.RunFrame;
  Assert.AreEqual(LExploded + 1, AEngine.Game.ProjectileStats.GetExploded, 'exploded');
  Result := LHealth - Zombie(AEngine).Health;
end;

procedure TTestD3GameMarsCityHeadShot.UnColpoAllaTestaDovrebbeFareIlDoppioDelDanno;
var
  LBase, LSave: string;
  LEngine: TD3Engine;
  LPlayer: TD3Entity;
  LZombie: TD3AI;
  LHeadJoint, LChestJoint, LHeadDamage, LChestDamage: Integer;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255headshot' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  try
    LEngine := StartWithZombie(LBase, LSave, LPlayer);
    try
      LZombie := Zombie(LEngine);
      Assert.IsTrue(LZombie.DamageGroups.NumJoints > 0, 'the joints of the model');
      LHeadJoint := JointOfGroup(LZombie, SHeadGroup);
      LChestJoint := JointOfGroup(LZombie, SChestGroup);
      Assert.IsTrue(LHeadJoint >= 0, 'a joint of the head');
      Assert.IsTrue(LChestJoint >= 0, 'a joint of the chest');
      Assert.AreEqual(Double(HEAD_SCALE), Double(LZombie.DamageGroups.Scale(LHeadJoint)), 'damage_scale head');
      LChestDamage := ShootJoint(LEngine, LPlayer, LChestJoint);
      LHeadDamage := ShootJoint(LEngine, LPlayer, LHeadJoint);
      System.Writeln(Format('mars_city1: zombie of %d joints, head joint %d, chest joint %d: ' +
        'the chest shot takes %d, the head shot %d, health %d', [LZombie.DamageGroups.NumJoints, LHeadJoint,
        LChestJoint, LChestDamage, LHeadDamage, Zombie(LEngine).Health]));
      Assert.AreEqual(SENTRY_BULLET_DAMAGE, LChestDamage, 'the chest: scale 1');
      Assert.AreEqual(SENTRY_BULLET_DAMAGE * HEAD_SCALE, LHeadDamage, 'the head: scale 2');
    finally
      LEngine.Free;
    end;
  finally
    TDirectory.Delete(LSave, True);
  end;
end;

procedure TTestD3GameMarsCityHeadShot.IlMostroMortoDovrebbeRestareMorto;
var
  LBase, LSave: string;
  LEngine: TD3Engine;
  LPlayer: TD3Entity;
  LZombie: TD3AI;
  LIndex, LPlayerHealth, LRemovedFrame, LZombieHealth: Integer;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255headshot' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  try
    LEngine := StartWithZombie(LBase, LSave, LPlayer);
    try
      LZombie := Zombie(LEngine);
      LZombieHealth := LZombie.Health;
      // a shot at the head with the damage of 50 bullets: 500, killed at once
      LZombie.Damage(LPlayer, LPlayer, TIdVec3.Create(1, 0, 0), 'damage_sentry_bullet', 50,
        JointOfGroup(LZombie, SHeadGroup));
      Assert.AreEqual(Max(-999, LZombieHealth - 50 * SENTRY_BULLET_DAMAGE * HEAD_SCALE), LZombie.Health,
        'health of the zombie');
      Assert.IsTrue(LZombie.Health <= 0, 'dead');
      Assert.IsNotNull(LZombie.Ragdoll, 'the figure of the ragdoll key');
      Assert.IsTrue(LZombie.Ragdoll.IsActive, 'the figure runs');
      LPlayerHealth := LPlayer.Health;
      LRemovedFrame := -1;
      for LIndex := 1 to DEAD_FRAMES do
      begin
        LEngine.RunFrame;
        LZombie := Zombie(LEngine);
        if not Assigned(LZombie) then
        begin
          if LRemovedFrame < 0 then
            LRemovedFrame := LIndex;
          Continue;
        end;
        Assert.IsTrue(LRemovedFrame < 0, 'removed and back again');
        Assert.IsTrue(LZombie.Health <= 0, Format('alive again at frame %d', [LIndex]));
        Assert.IsTrue(LZombie.Ragdoll.IsActive, Format('the figure stopped at frame %d', [LIndex]));
      end;
      System.Writeln(Format('mars_city1: the dead zombie: removed at frame %d after the death (-1: never), ' +
        'the player from %d to %d', [LRemovedFrame, LPlayerHealth, LPlayer.Health]));
      Assert.AreEqual(-1, LRemovedFrame, 'the corpse of the zombie stays');
      // the death animation has finished the action dead and the script has called stopThinking
      Assert.AreEqual(0, Zombie(LEngine).ThinkFlags and D3_TH_THINK, 'the zombie no longer thinks');
      Assert.AreEqual(LPlayerHealth, LPlayer.Health, 'the dead zombie does not hurt the player');
    finally
      LEngine.Free;
    end;
  finally
    TDirectory.Delete(LSave, True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityHeadShot);

end.
