{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the missiles of idAI in the  }
{  composed game (synthetic data: the cube md5 model, the room of the rig)    }
{                                                                              }
{  The arithmetic of the aim and of the spread has its parity on the C++ in    }
{  MissileParity; here the classes of the game: the projectile measured at the }
{  spawn, launched by an AI, exploding on the floor with its decal, counted.   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIMissile;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.AI,
  DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAIMissile = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    FFrame: Integer;
    procedure SetDataFile(const AName, AFile: string);
    procedure Frames(const ACount: Integer);
    function AI(const AName: AnsiString): TD3AI;
    function CountProjectiles: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>idAI::Spawn spawns the projectile to measure it and deletes it: none is left in the game</summary>
    [Test]
    procedure DovrebbeMisurareIlProiettileAlloSpawnESenzaLasciarlo;
    /// <summary>launchMissile down: the projectile is launched, explodes on the floor, projects its decal</summary>
    [Test]
    procedure DovrebbeLanciareUnMissileCheEsplodeSulPavimento;
    /// <summary>attackMissile with no enemy: along the view of the AI</summary>
    [Test]
    procedure DovrebbeSparareLungoLaVistaSenzaNemico;
    /// <summary>An AI without def_projectile does not shoot and warns</summary>
    [Test]
    procedure SenzaProiettileDovrebbeAvvisareENonSparare;
    /// <summary>The gravity axis of idPhysics_Actor: identity for the gravity down, else the axes of the normal</summary>
    [Test]
    procedure DovrebbeDareGliAssiDellaGravita;
    /// <summary>A dead AI removes the projectile it made and did not launch (createMissile, then killed)</summary>
    [Test]
    procedure DovrebbeTogliereIlProiettileNonLanciatoAllaMorte;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Projectile,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.ActorShooter, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_shooter { "spawnclass" "idAI" "model" "test_cube" "health" "100" ' +
    '"def_projectile" "projectile_ai_test" "attack_accuracy" "0" }'#10 +
    'entityDef ai_unarmed { "spawnclass" "idAI" "model" "test_cube" "health" "100" }'#10 +
    'entityDef projectile_ai_test { "spawnclass" "idProjectile" "size" "2 2 2" "mass" "1" "velocity" "400 0 0" ' +
    '"gravity" "0" "detonate_on_world" "1" "detonate_on_actor" "1" "impact_damage_effect" "1" ' +
    '"mtr_detonate" "textures/decals/bullet" "remove_time" "100" }'#10 +
    'entityDef damage_test { "damage" "200" }'#10;
  SEntities =
    '// entity 3'#10 +
    '{'#10 +
    '"classname" "ai_shooter"'#10 +
    '"name" "shooter1"'#10 +
    '"origin" "0 200 40"'#10 +
    '}'#10 +
    '// entity 4'#10 +
    '{'#10 +
    '"classname" "ai_unarmed"'#10 +
    '"name" "unarmed1"'#10 +
    '"origin" "0 120 40"'#10 +
    '}'#10;
  FLIGHT_FRAMES = 30;
  EXPECTED_SPEED = 400.0;
  SPEED_TOLERANCE = 0.01;

procedure TTestD3GameAIMissile.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameAIMissile.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  LSource.Add('def/anims.def', SModels);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
  FFrame := 0;
  Frames(3);
end;

procedure TTestD3GameAIMissile.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameAIMissile.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameAIMissile.AI(const AName: AnsiString): TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' ' + FLog.Entries.Text);
  Result := LEntity as TD3AI;
end;

function TTestD3GameAIMissile.CountProjectiles: Integer;
var
  LEntity: TD3Entity;
begin
  Result := 0;
  LEntity := FComposition.Game.GetSpawnedEntities.Next;
  while Assigned(LEntity) do
  begin
    if LEntity is TD3Projectile then
      Inc(Result);
    LEntity := LEntity.SpawnNode.Next;
  end;
end;

procedure TTestD3GameAIMissile.DovrebbeMisurareIlProiettileAlloSpawnESenzaLasciarlo;
var
  LShooter: TD3AI;
begin
  LShooter := AI('shooter1');
  Assert.IsNotNull(LShooter.Missile);
  Assert.AreEqual('projectile_ai_test', string(LShooter.Missile.ProjectileDefName));
  // "size" 2: from (-1, -1, 0) to (1, 1, 2) (InitDefaultPhysics), the radius of its farthest corner
  Assert.AreEqual(Sqrt(6.0), Double(LShooter.Missile.ProjectileRadius), 0.001);
  Assert.AreEqual(EXPECTED_SPEED, Double(LShooter.Missile.ProjectileSpeed), SPEED_TOLERANCE);
  Assert.AreEqual(0.0, Double(LShooter.Missile.ProjectileGravity.Z), 0.0);
  Assert.IsNull(LShooter.Missile.Projectile, 'the measured projectile is not kept');
  Assert.AreEqual(0, CountProjectiles, 'the measured projectile is deleted');
  Assert.AreEqual(0, FComposition.ProjectileStats.GetLaunched);
end;

procedure TTestD3GameAIMissile.DovrebbeLanciareUnMissileCheEsplodeSulPavimento;
var
  LShooter: TD3AI;
  LProjectile: ID3MissileProjectile;
  LDecals: Integer;
begin
  LShooter := AI('shooter1');
  LDecals := FComposition.Game.ProjectedDecals;
  // pitch 90: straight down, from above the floor in front of the AI
  LProjectile := LShooter.Missile.LaunchMissile(TIdVec3.Create(0, 160, 40), TIdVec3.Create(90, 0, 0));
  Assert.IsNotNull(LProjectile);
  Assert.IsTrue(LProjectile.GetEntity is TD3Projectile);
  Assert.IsTrue(TD3Projectile(LProjectile.GetEntity).State = TD3ProjectileState.Launched, 'launched');
  Assert.AreEqual(1, FComposition.ProjectileStats.GetLaunched);
  Assert.AreEqual(FComposition.Game.GetTime, LShooter.Missile.LastAttackTime);
  Frames(FLIGHT_FRAMES);
  Assert.AreEqual(1, FComposition.ProjectileStats.GetExploded, FLog.Entries.Text);
  Assert.AreEqual(0, FComposition.ProjectileStats.GetFizzled);
  Assert.AreEqual(LDecals + 1, FComposition.Game.ProjectedDecals, 'the decal of the default damage effect');
end;

procedure TTestD3GameAIMissile.DovrebbeSparareLungoLaVistaSenzaNemico;
var
  LShooter: TD3AI;
  LProjectile: ID3MissileProjectile;
  LVelocity, LForward: TIdVec3;
begin
  LShooter := AI('shooter1');
  LProjectile := LShooter.Missile.LaunchProjectile('', nil, True);
  Assert.IsNotNull(LProjectile);
  Assert.AreEqual(1, FComposition.ProjectileStats.GetLaunched);
  LVelocity := TD3Projectile(LProjectile.GetEntity).Body.GetLinearVelocity;
  LForward := LShooter.ViewAxis.Rows[0];
  // attack_accuracy 0 and no spread: the velocity is the view times the speed
  Assert.AreEqual(Double(EXPECTED_SPEED), Double(LVelocity.Length), 0.5);
  LVelocity.Normalize;
  Assert.IsTrue(LVelocity * LForward > 0.999, 'along the view');
end;

procedure TTestD3GameAIMissile.SenzaProiettileDovrebbeAvvisareENonSparare;
var
  LUnarmed: TD3AI;
begin
  LUnarmed := AI('unarmed1');
  Assert.AreEqual('', string(LUnarmed.Missile.ProjectileDefName));
  Assert.IsNull(LUnarmed.Missile.LaunchProjectile('', nil, True));
  Assert.IsNull(LUnarmed.Missile.LaunchMissile(TIdVec3.Create(0, 0, 40), TIdVec3.Create(0, 0, 0)));
  Assert.Contains(FLog.Entries.Text, 'doesn''t have a projectile specified');
  Assert.AreEqual(0, FComposition.ProjectileStats.GetLaunched);
end;

procedure TTestD3GameAIMissile.DovrebbeDareGliAssiDellaGravita;
var
  LAxis: TIdMat3;
begin
  Assert.IsTrue(TD3ActorShooter.GravityAxis(TIdVec3.Create(0, 0, -1)) = TIdMat3.Identity);
  Assert.IsTrue(TD3ActorShooter.GravityAxis(TIdVec3.Create(0, 0, 0)) = TIdMat3.Identity);
  // gravity along +x: up is -x, the left of NormalVectors and minus its down
  LAxis := TD3ActorShooter.GravityAxis(TIdVec3.Create(1, 0, 0));
  Assert.IsTrue(LAxis.Rows[2] = TIdVec3.Create(-1, 0, 0), 'up');
  Assert.IsTrue(LAxis.Rows[0] = TIdVec3.Create(0, -1, 0), 'left');
  Assert.IsTrue(LAxis.Rows[1] = TIdVec3.Create(0, 0, 1), 'minus down');
end;

procedure TTestD3GameAIMissile.DovrebbeTogliereIlProiettileNonLanciatoAllaMorte;
var
  LShooter: TD3AI;
  LProjectile: ID3MissileProjectile;
begin
  LShooter := AI('shooter1');
  LProjectile := LShooter.Missile.CreateMissile('');
  Assert.IsNotNull(LProjectile);
  Assert.AreEqual(1, CountProjectiles);
  Assert.IsTrue(TD3Entity(LProjectile.GetEntity).GetBindMaster = LShooter, 'bound to the AI');
  LShooter.Damage('damage_test', 1);
  Assert.IsNull(LShooter.Missile.Projectile);
  Frames(2);
  Assert.AreEqual(0, CountProjectiles, 'removed at the death');
  Assert.AreEqual(0, FComposition.ProjectileStats.GetLaunched);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAIMissile);

end.
