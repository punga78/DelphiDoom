{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the damage groups and of the death drops of the   }
{  actors of the Doom 3 game library (idActor::SetupDamageGroups,              }
{  GetDamageForLocation, GetDamageGroup, idMoveableItem::DropItems; synthetic  }
{  data, no renderer)                                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ActorDamageGroups;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.AI,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   idAI on the cube model (joints <c>origin</c> and <c>arm</c>) with the zones <c>legs</c> (origin) and
  ///   <c>head</c> (arm, scale 2): a hit on the joint of the head takes twice the damage, the pain animation is the
  ///   one of the zone; at the death the figure starts and the items of <c>def_dropDeathItem</c> are dropped at their
  ///   joint. The parity of the zones with the C++ is in <c>TTestD3GameRadiusParity</c>; here the expected values
  ///   are worked out by hand from the source.
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameActorDamageGroups = class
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
    procedure Hit(const AAI: TD3AI; const ADamageDefName: AnsiString; const AJoint: Integer);
    function CountDrops: Integer;
    procedure TestDamage(const AText: AnsiString);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereLeZoneDeiGiunti;
    [Test]
    procedure UnColpoAllaTestaDovrebbeFareIlDoppioDelDanno;
    [Test]
    procedure UnGiuntoFuoriDalModelloDovrebbeAvereLaScalaUno;
    [Test]
    procedure IlDoloreDovrebbeUsareLAnimazioneDellaZona;
    [Test]
    procedure SenzaZoneOgniGiuntoDovrebbeValereUno;
    [Test]
    procedure AllaMorteDovrebbeLasciareLOggettoSulGiunto;
    [Test]
    procedure SenzaRagdollNonDovrebbeLasciareNulla;
    [Test]
    procedure UnGiuntoSbagliatoDovrebbeAvvisareEUsareLOrigine;
    [Test]
    procedure IlMostroMortoDovrebbeRestareMorto;
    [Test]
    procedure IlComandoTestDamageDovrebbeColpireIlGiunto;
    [Test]
    procedure IlComandoTestDamageNonDovrebbeColpireUnGiuntoCheNonCE;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.MathCore.Float.Mat3, DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.SysCmds.TestDamage,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  JOINT_ORIGIN = 0;
  JOINT_ARM = 1;
  SDropDef = 'drop_thing';
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim af_pose models/test/cube.md5anim'#10 +
    '  anim pain_head models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_zones { "spawnclass" "idAI" "model" "test_cube" "ragdoll" "test_figure" "health" "100" ' +
    '"damage_zone head" "arm" "damage_zone legs" "origin" "damage_scale head" "2" ' +
    '"def_dropDeathItem" "drop_thing" "dropDeathItemJoint" "arm" "dropDeathItemOffset" "0 0 5" ' +
    '"def_dropDeathItemXJoint" "drop_thing" }'#10 +
    'entityDef ai_badjoint { "inherit" "ai_zones" "dropDeathItemJoint" "nothing" }'#10 +
    'entityDef ai_plain { "spawnclass" "idAI" "model" "test_cube" "health" "100" ' +
    '"def_dropDeathItem" "drop_thing" "dropDeathItemJoint" "arm" }'#10 +
    'entityDef drop_thing { "spawnclass" "idStaticEntity" }'#10 +
    'entityDef damage_ten { "damage" "10" }'#10 +
    'entityDef damage_kill { "damage" "200" }'#10 +
    'entityDef damage_moverCrush { "damage" "1" }'#10;
  SFigure =
    'articulatedFigure test_figure {'#10 +
    'settings { model "test_cube" }'#10 +
    'body "base" { joint "origin" mod orientation model box( ( -4, -4, -4 ), ( 4, 4, 4 ) ) origin ( 0, 0, 0 ) ' +
    'density 0.5 containedJoints "origin" }'#10 +
    'body "arm" { joint "arm" mod orientation model box( ( -4, -4, -4 ), ( 4, 4, 4 ) ) origin ( 6, 0, 0 ) ' +
    'density 0.5 containedJoints "arm" }'#10 +
    'ballAndSocketJoint "link" { body1 "arm" body2 "base" anchor ( 3, 0, 0 ) }'#10 +
    '}'#10;
  SEntities =
    '// entity 3'#10 +
    '{'#10 +
    '"classname" "ai_zones"'#10 +
    '"name" "zones1"'#10 +
    '"origin" "0 200 40"'#10 +
    '}'#10 +
    '// entity 4'#10 +
    '{'#10 +
    '"classname" "ai_plain"'#10 +
    '"name" "plain1"'#10 +
    '"origin" "0 120 40"'#10 +
    '}'#10 +
    '// entity 5'#10 +
    '{'#10 +
    '"classname" "ai_badjoint"'#10 +
    '"name" "bad1"'#10 +
    '"origin" "200 200 40"'#10 +
    '}'#10;

procedure TTestD3GameActorDamageGroups.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameActorDamageGroups.Setup;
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
  LSource.Add('af/test_figure.af', SFigure);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
  FFrame := 0;
  Frames(3);
end;

procedure TTestD3GameActorDamageGroups.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameActorDamageGroups.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameActorDamageGroups.AI(const AName: AnsiString): TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' ' + FLog.Entries.Text);
  Result := LEntity as TD3AI;
end;

procedure TTestD3GameActorDamageGroups.Hit(const AAI: TD3AI; const ADamageDefName: AnsiString;
  const AJoint: Integer);
begin
  AAI.Damage(nil, nil, TIdVec3.Create(1, 0, 0), ADamageDefName, 1.0, AJoint);
end;

function TTestD3GameActorDamageGroups.CountDrops: Integer;
var
  LEntity: TD3Entity;
begin
  Result := 0;
  LEntity := FComposition.Game.FindEntityUsingDef(nil, SDropDef);
  while Assigned(LEntity) do
  begin
    Inc(Result);
    LEntity := FComposition.Game.FindEntityUsingDef(LEntity, SDropDef);
  end;
end;

procedure TTestD3GameActorDamageGroups.DovrebbeLeggereLeZoneDeiGiunti;
var
  LAI: TD3AI;
begin
  LAI := AI('zones1');
  Assert.AreEqual(2, LAI.DamageGroups.NumJoints, 'un posto per giunto del modello');
  Assert.AreEqual<AnsiString>('legs', LAI.DamageGroups.GetDamageGroup(JOINT_ORIGIN));
  Assert.AreEqual<AnsiString>('head', LAI.DamageGroups.GetDamageGroup(JOINT_ARM));
  Assert.AreEqual(Double(1.0), Double(LAI.DamageGroups.Scale(JOINT_ORIGIN)));
  Assert.AreEqual(Double(2.0), Double(LAI.DamageGroups.Scale(JOINT_ARM)));
  Assert.AreEqual(JOINT_ARM, LAI.DamageGroups.HeadDamageJoint(JOINT_ORIGIN), 'il giunto del danno della testa');
end;

procedure TTestD3GameActorDamageGroups.UnColpoAllaTestaDovrebbeFareIlDoppioDelDanno;
var
  LAI: TD3AI;
begin
  LAI := AI('zones1');
  Hit(LAI, 'damage_ten', JOINT_ORIGIN);
  Assert.AreEqual(90, LAI.Health, 'le gambe: scala 1');
  Hit(LAI, 'damage_ten', JOINT_ARM);
  Assert.AreEqual(70, LAI.Health, 'la testa: scala 2');
end;

procedure TTestD3GameActorDamageGroups.UnGiuntoFuoriDalModelloDovrebbeAvereLaScalaUno;
var
  LAI: TD3AI;
begin
  LAI := AI('zones1');
  Hit(LAI, 'damage_ten', D3_INVALID_JOINT);
  Assert.AreEqual(90, LAI.Health, 'nessun giunto');
  Hit(LAI, 'damage_ten', 7);
  Assert.AreEqual(80, LAI.Health, 'oltre i giunti');
  Assert.AreEqual<AnsiString>('', LAI.DamageGroups.GetDamageGroup(7));
end;

procedure TTestD3GameActorDamageGroups.IlDoloreDovrebbeUsareLAnimazioneDellaZona;
var
  LAI: TD3AI;
begin
  LAI := AI('zones1');
  LAI.Anims.AllowPain := True;
  Hit(LAI, 'damage_ten', JOINT_ARM);
  Assert.AreEqual<AnsiString>('pain_head', LAI.PainAnim, 'l''animazione della zona della testa');
  // the legs never choose their own animation, and pain_legs does not exist anyway
  Frames(100);
  Hit(LAI, 'damage_ten', JOINT_ORIGIN);
  Assert.AreEqual<AnsiString>('pain', LAI.PainAnim, 'le gambe danno il dolore generico');
end;

procedure TTestD3GameActorDamageGroups.SenzaZoneOgniGiuntoDovrebbeValereUno;
var
  LAI: TD3AI;
begin
  LAI := AI('plain1');
  Assert.AreEqual(2, LAI.DamageGroups.NumJoints);
  Assert.AreEqual<AnsiString>('', LAI.DamageGroups.GetDamageGroup(JOINT_ARM));
  Hit(LAI, 'damage_ten', JOINT_ARM);
  Assert.AreEqual(90, LAI.Health);
end;

procedure TTestD3GameActorDamageGroups.AllaMorteDovrebbeLasciareLOggettoSulGiunto;
var
  LAI: TD3AI;
  LDrop: TD3Entity;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  LAI := AI('zones1');
  Assert.AreEqual(0, CountDrops, 'nulla prima della morte');
  Hit(LAI, 'damage_kill', JOINT_ORIGIN);
  Assert.IsTrue(LAI.Health <= 0, 'morto');
  Assert.IsTrue(LAI.Ragdoll.IsActive, 'la figura e'' partita');
  // the key that ends in Joint is not an item: one drop only
  Assert.AreEqual(1, CountDrops, FLog.Entries.Text);
  LDrop := FComposition.Game.FindEntityUsingDef(nil, SDropDef);
  Assert.IsTrue(LDrop.SpawnArgs.GetBool('dropped'), 'dropped');
  Assert.IsTrue(LDrop.SpawnArgs.GetBool('nodrop'), 'nodrop');
  LOrigin.Zero;
  LAxis := TIdMat3.Identity;
  Assert.IsTrue(LAI.GetJointWorldTransform(JOINT_ARM, LOrigin, LAxis));
  // the offset is added in world space
  Assert.AreEqual(Double(LOrigin.X), Double(LDrop.GetPhysics.GetOrigin.X), 0.01);
  Assert.AreEqual(Double(LOrigin.Y), Double(LDrop.GetPhysics.GetOrigin.Y), 0.01);
  Assert.AreEqual(Double(LOrigin.Z + 5), Double(LDrop.GetPhysics.GetOrigin.Z), 0.01);
  Assert.IsFalse(FLog.Entries.Text.Contains('WARNING'), FLog.Entries.Text);
  // removed after 5 minutes, not before
  Frames(100);
  Assert.AreEqual(1, CountDrops, 'resta dopo 100 fotogrammi');
end;

procedure TTestD3GameActorDamageGroups.SenzaRagdollNonDovrebbeLasciareNulla;
var
  LAI: TD3AI;
begin
  LAI := AI('plain1');
  Hit(LAI, 'damage_kill', JOINT_ORIGIN);
  Assert.IsTrue(LAI.Health <= 0, 'morto');
  // as in the original: idActor::StartRagdoll drops the items, without a figure nothing is dropped
  Assert.AreEqual(0, CountDrops);
end;

procedure TTestD3GameActorDamageGroups.UnGiuntoSbagliatoDovrebbeAvvisareEUsareLOrigine;
var
  LAI: TD3AI;
  LDrop: TD3Entity;
  LOrigin: TIdVec3;
begin
  LAI := AI('bad1');
  LOrigin := LAI.GetPhysics.GetOrigin;
  Hit(LAI, 'damage_kill', JOINT_ORIGIN);
  Assert.IsTrue(FLog.Entries.Text.Contains('dropDeathItemJoint refers to invalid joint ''nothing'' on entity ''bad1'''),
    FLog.Entries.Text);
  Assert.AreEqual(1, CountDrops);
  LDrop := FComposition.Game.FindEntityUsingDef(nil, SDropDef);
  Assert.AreEqual(Double(LOrigin.X), Double(LDrop.GetPhysics.GetOrigin.X), 0.01);
  Assert.AreEqual(Double(LOrigin.Y), Double(LDrop.GetPhysics.GetOrigin.Y), 0.01);
  Assert.AreEqual(Double(LOrigin.Z + 5), Double(LDrop.GetPhysics.GetOrigin.Z), 0.01);
end;

procedure TTestD3GameActorDamageGroups.IlMostroMortoDovrebbeRestareMorto;
var
  LAI: TD3AI;
  LHealth: Integer;
begin
  LAI := AI('zones1');
  Hit(LAI, 'damage_ten', JOINT_ARM);
  Hit(LAI, 'damage_kill', JOINT_ARM);
  Assert.AreEqual(80 - 400, LAI.Health, 'morto dalla testa: 200 per 2');
  Frames(300);
  LHealth := LAI.Health;
  Assert.IsTrue(LHealth <= 0, 'resta morto');
  Assert.IsTrue(LAI.Ragdoll.IsActive, 'resta una figura');
  // killed again: the damage counts, the figure does not start again and nothing more is dropped
  Hit(LAI, 'damage_ten', JOINT_ARM);
  Assert.AreEqual(LHealth - 20, LAI.Health);
  Assert.IsTrue(LAI.Ragdoll.IsActive);
  Assert.AreEqual(1, CountDrops, 'un solo oggetto');
end;

procedure TTestD3GameActorDamageGroups.TestDamage(const AText: AnsiString);
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(AText, False);
    TD3TestDamageCommand.Execute(FComposition.Game, LArgs);
  finally
    LArgs.Free;
  end;
end;

procedure TTestD3GameActorDamageGroups.IlComandoTestDamageDovrebbeColpireIlGiunto;
var
  LAI: TD3AI;
begin
  LAI := AI('zones1');
  Assert.IsNotNull(FComposition.Game.GetLocalPlayer, 'the command waits for the player');
  // damage_moverCrush is 1 times the number, the zone of the arm doubles it
  TestDamage('testDamage zones1 10 arm');
  Assert.AreEqual(80, LAI.Health, 'la testa: 10 per 2');
  TestDamage('testDamage zones1 10 origin');
  Assert.AreEqual(70, LAI.Health, 'le gambe: 10');
end;

procedure TTestD3GameActorDamageGroups.IlComandoTestDamageNonDovrebbeColpireUnGiuntoCheNonCE;
var
  LAI: TD3AI;
begin
  LAI := AI('zones1');
  TestDamage('testDamage zones1 10 nothing');
  Assert.AreEqual(100, LAI.Health);
  TestDamage('testDamage zones1 10');
  Assert.AreEqual(100, LAI.Health, 'senza il giunto il comando dice come si usa');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameActorDamageGroups);

end.
