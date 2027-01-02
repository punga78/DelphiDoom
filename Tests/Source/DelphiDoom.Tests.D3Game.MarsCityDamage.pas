{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the damage of the actors of  }
{  mars_city1 (the real data)                                                  }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. The sentry            }
{  tim_char_sentry_1 shoots the soldier marscity_soldier_young_pda_1 beside   }
{  it: the bullet hits the combat model of the soldier (the triangles of its   }
{  md5 model), at a joint, and takes its health.                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityDamage;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.Engine;

type
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameMarsCityDamage = class
  strict private
    FSave: string;
    FEngine: TD3Engine;
    class function Base: string; static;
    function StartEngine: Boolean;
  public
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   The bullet of the sentry hits the soldier (the triangles of its md5 model): one hit of 5 (damage_sentry_bullet),
    ///   the soldier of health 1 is killed
    /// </summary>
    [Test]
    procedure LaSentinellaDovrebbeColpireIlSoldato;
    /// <summary>
    ///   With a wound material (no character of mars_city1 has one, as in the data of the original) the hit puts an
    ///   overlay on the model of the soldier: the joint of the combat model reaches idAnimatedEntity::AddDamageEffect
    /// </summary>
    [Test]
    procedure IlColpoDovrebbeProiettareLaFeritaSulModello;
    /// <summary>A rocket fired at the soldier explodes on it and its splash damages what is around (damage_rocketSplash)</summary>
    [Test]
    procedure IlRazzoDovrebbeDanneggiareCioCheEIntorno;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.Doom3.Types,
  DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SSentry = 'tim_char_sentry_1';
  SSoldier = 'marscity_soldier_young_pda_1';
  // no joint: the projectile starts where GetMuzzle puts it without one (as the +script of Doom3 -headless, whose
  // arguments cannot be literal strings); from the joint Barrel the shot explodes on the PDA of the soldier (an
  // idMoveablePDAItem: its body is CONTENTS_RENDERMODEL and takes no damage)
  SJoint = '';
  SWound = 'textures/decals/hurt02';
  START_FRAMES = 100;
  FLIGHT_FRAMES = 60;
  SENTRY_BULLET_DAMAGE = 5;

class function TTestD3GameMarsCityDamage.Base: string;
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

function TTestD3GameMarsCityDamage.StartEngine: Boolean;
var
  LBase: string;
  LEnvironment: TD3EngineEnvironment;
  LIndex: Integer;
begin
  LBase := Base;
  if LBase = '' then
    Exit(False);
  FSave := TPath.Combine(TPath.GetTempPath, 'dd255damage' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(FSave);
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := TGameDisk.Create;
  LEnvironment.DiskWriter := TGameDiskWriter.Create;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
    end;
  LEnvironment.BasePath := LBase;
  LEnvironment.SavePath := FSave;
  FEngine := TD3Engine.Create(LEnvironment);
  // the sentry and the soldier are out of the PVS of the player: dormant they do not think, and the shot of the
  // sentry explodes without reaching the soldier; here the damage is on trial, not the dormancy
  FEngine.Init(['+set', 'fs_basepath', AnsiString(LBase), '+set', 'fs_savepath', AnsiString(FSave), '+set',
    'g_dormancy', '0', '+map', SMap]);
  // the player has its box: it would start the intro cinematic and stay frozen in it
  TD3MarsCityIntro.Cancel(FEngine);
  for LIndex := 1 to START_FRAMES do
    FEngine.RunFrame;
  Assert.IsNotNull(FEngine.Game, 'game');
  Result := True;
end;

procedure TTestD3GameMarsCityDamage.TearDown;
begin
  FreeAndNil(FEngine);
  if (FSave <> '') and TDirectory.Exists(FSave) then
    TDirectory.Delete(FSave, True);
  FSave := '';
end;

procedure TTestD3GameMarsCityDamage.LaSentinellaDovrebbeColpireIlSoldato;
var
  LSentry: TD3AI;
  LSoldier: TD3Entity;
  LProjectile: ID3MissileProjectile;
  LIndex, LHealth: Integer;
begin
  if not StartEngine then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSentry := FEngine.Game.Game.FindEntity(SSentry) as TD3AI;
  LSoldier := FEngine.Game.Game.FindEntity(SSoldier);
  Assert.IsNotNull(LSoldier, SSoldier);
  LHealth := LSoldier.Health;
  Assert.AreEqual(0, FEngine.Game.DamageStats.GetHits, 'no hit before');

  LProjectile := LSentry.Missile.LaunchProjectile(SJoint, LSoldier, False);
  Assert.IsNotNull(LProjectile);
  LProjectile := nil;
  for LIndex := 1 to FLIGHT_FRAMES do
    FEngine.RunFrame;
  System.Writeln(Format('mars_city1: %d hits, %d health, %d killed; the soldier from %d to %d',
    [FEngine.Game.DamageStats.GetHits, FEngine.Game.DamageStats.GetHealth, FEngine.Game.DamageStats.GetKilled, LHealth,
    LSoldier.Health]));
  Assert.AreEqual(1, FEngine.Game.ProjectileStats.GetExploded, 'exploded');
  Assert.AreEqual(1, FEngine.Game.DamageStats.GetHits, 'hits');
  Assert.AreEqual(SENTRY_BULLET_DAMAGE, FEngine.Game.DamageStats.GetHealth, 'health taken');
  Assert.AreEqual(LHealth - SENTRY_BULLET_DAMAGE, LSoldier.Health, 'health of the soldier');
  Assert.AreEqual(1, FEngine.Game.DamageStats.GetKilled, 'killed');
end;

procedure TTestD3GameMarsCityDamage.IlColpoDovrebbeProiettareLaFeritaSulModello;
var
  LSentry: TD3AI;
  LSoldier: TD3Entity;
  LIndex, LOverlays: Integer;
begin
  if not StartEngine then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSentry := FEngine.Game.Game.FindEntity(SSentry) as TD3AI;
  LSoldier := FEngine.Game.Game.FindEntity(SSoldier);
  Assert.IsTrue(LSoldier.SpawnArgs.GetBool('bleed'), 'the soldier bleeds');
  // the surface type of the skin of the soldier is flesh
  LSoldier.SpawnArgs.SetValue('mtr_wound_flesh', SWound);
  LOverlays := FEngine.Game.Game.ProjectedOverlays;
  LSentry.Missile.LaunchProjectile(SJoint, LSoldier, False);
  for LIndex := 1 to FLIGHT_FRAMES do
    FEngine.RunFrame;
  System.Writeln(Format('mars_city1: %d overlays projected by the hit', [FEngine.Game.Game.ProjectedOverlays - LOverlays]));
  Assert.AreEqual(1, FEngine.Game.DamageStats.GetHits, 'hits');
  // the body and its head: idActor::ProjectOverlay projects also on the bound team entities that take damage and
  // bleed (the head, presented since the heads have their entity definition)
  Assert.AreEqual(LOverlays + 2, FEngine.Game.Game.ProjectedOverlays, 'the wound');
end;

procedure TTestD3GameMarsCityDamage.IlRazzoDovrebbeDanneggiareCioCheEIntorno;
var
  LSentry, LSoldier, LEntity: TD3Entity;
  LArgs: TIdDict;
  LRocket: TD3Projectile;
  LStart, LDir: TIdVec3;
  LIndex: Integer;
begin
  if not StartEngine then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSentry := FEngine.Game.Game.FindEntity(SSentry);
  LSoldier := FEngine.Game.Game.FindEntity(SSoldier);
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', 'projectile_rocket');
    Assert.IsTrue(FEngine.Game.Game.SpawnEntityDef(LArgs, LEntity), 'rocket');
  finally
    LArgs.Free;
  end;
  LRocket := LEntity as TD3Projectile;
  // from above the sentry down to the middle of the soldier
  LStart := LSentry.GetPhysics.GetOrigin + TIdVec3.Create(0, 0, 60);
  LDir := (LSoldier.GetPhysics.GetAbsBoundsMin + LSoldier.GetPhysics.GetAbsBoundsMax) * 0.5 - LStart;
  LDir.Normalize;
  LRocket.CreateProjectile(LSentry, LStart, LDir);
  LRocket.Launch(LStart, LDir, TIdVec3.Create(0, 0, 0), 0);
  for LIndex := 1 to FLIGHT_FRAMES do
    FEngine.RunFrame;
  System.Writeln(Format('mars_city1: the rocket: %d hits, %d health, %d killed, %d splash, %d splash victims',
    [FEngine.Game.DamageStats.GetHits, FEngine.Game.DamageStats.GetHealth, FEngine.Game.DamageStats.GetKilled,
    FEngine.Game.DamageStats.GetRadiusDamages, FEngine.Game.DamageStats.GetRadiusVictims]));
  Assert.AreEqual(1, FEngine.Game.ProjectileStats.GetExploded, 'exploded');
  Assert.AreEqual(1, FEngine.Game.DamageStats.GetRadiusDamages, 'one splash');
  Assert.IsTrue(FEngine.Game.DamageStats.GetRadiusVictims >= 1, 'victims of the splash');
  Assert.IsTrue(LSoldier.Health <= 0, 'the soldier');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityDamage);

end.
