{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the ragdoll of the actors of the Doom 3 game      }
{  library (idActor::LoadAF, StartRagdoll, idAF::StartFromCurrentPose,         }
{  idAI::Killed; synthetic data, no renderer)                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Ragdoll;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.AI,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   An idAI on the cube model with the figure <c>test_figure</c> as <c>ragdoll</c>, another without: the figure is
  ///   loaded at the spawn and not started, the death starts it from the pose and it falls to rest. The expected
  ///   values are worked out by hand from the source (no oracle of the original).
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameRagdoll = class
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
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCaricareIlRagdollSenzaAvviarlo;
    [Test]
    procedure DovrebbeRestareSenzaRagdollSenzaLaChiave;
    [Test]
    procedure DovrebbePartireDallaPosaAllaMorte;
    [Test]
    procedure DovrebbeCadereEAndareARiposo;
    [Test]
    procedure DovrebbeMorireConLEventoKill;
    [Test]
    procedure DovrebbeFermarsiSubitoSenzaRiposoPrima;
    [Test]
    procedure DovrebbeCadereConVelocityTime;
    [Test]
    procedure DovrebbeMorireUnaVoltaSola;
    [Test]
    procedure DovrebbeMorireSenzaRagdoll;
    [Test]
    procedure DovrebbeMettereARiposoConUnDannoNullo;
    [Test]
    procedure ConModelDeathDovrebbeFermarsiEIgnorareGliImpulsi;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.DoomScript.Types,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.AI.Move.Types,
  DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  // 10 s at 16 ms a frame: the figure falls 40 units and comes to rest well before
  REST_FRAMES = 625;
  START_HEIGHT = 40.0;
  // the boxes of the figure are 8 units: at rest their centers are 4 units up, plus the 2 of the contacts
  HALF = 4.0;
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim af_pose models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_ragdoll { "spawnclass" "idAI" "model" "test_cube" "ragdoll" "test_figure" "health" "100" }'#10 +
    'entityDef ai_plain { "spawnclass" "idAI" "model" "test_cube" "health" "100" }'#10 +
    'entityDef ai_velocity { "inherit" "ai_ragdoll" "velocityTime" "100" }'#10 +
    'entityDef ai_lostsoul { "inherit" "ai_plain" "model_death" "test_cube" "size" "16 16 32" }'#10 +
    'entityDef damage_test { "damage" "40" }'#10 +
    'entityDef damage_none { "damage" "0" }'#10;
  // a figure of two boxes tied by a ball joint, for the model of the cube (joints "origin" and "arm")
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
    '"classname" "ai_ragdoll"'#10 +
    '"name" "dead1"'#10 +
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
    '"classname" "ai_velocity"'#10 +
    '"name" "fast1"'#10 +
    '"origin" "200 200 40"'#10 +
    '}'#10;
  // a map of its own: an AI with a size has the monster physics and warns that the map has no AAS file
  SLostSoulEntities =
    '// entity 3'#10 +
    '{'#10 +
    '"classname" "ai_lostsoul"'#10 +
    '"name" "soul1"'#10 +
    '"origin" "-200 120 40"'#10 +
    '}'#10;

procedure TTestD3GameRagdoll.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameRagdoll.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
  FFiles.SetFile('maps/b.map', TD3MapRig.MapText(True) + SLostSoulEntities);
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

procedure TTestD3GameRagdoll.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameRagdoll.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameRagdoll.AI(const AName: AnsiString): TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' ' + FLog.Entries.Text);
  Result := LEntity as TD3AI;
end;

procedure TTestD3GameRagdoll.DovrebbeCaricareIlRagdollSenzaAvviarlo;
var
  LDead: TD3AI;
begin
  LDead := AI('dead1');
  Assert.IsNotNull(LDead.Ragdoll, FLog.Entries.Text);
  Assert.IsTrue(LDead.Ragdoll.IsLoaded, FLog.Entries.Text);
  Assert.IsFalse(LDead.Ragdoll.IsActive, 'la figura non e'' avviata allo spawn');
  Assert.AreEqual(2, LDead.Ragdoll.Physics.GetNumBodies);
  Assert.IsFalse(LDead.GetPhysics = LDead.Ragdoll.Physics as ID3Physics, 'la fisica resta quella dell''attore');
  Assert.IsFalse(FLog.Entries.Text.Contains('WARNING'), FLog.Entries.Text);
end;

procedure TTestD3GameRagdoll.DovrebbeRestareSenzaRagdollSenzaLaChiave;
begin
  Assert.IsNull(AI('plain1').Ragdoll);
end;

procedure TTestD3GameRagdoll.DovrebbePartireDallaPosaAllaMorte;
var
  LDead: TD3AI;
  LBase, LArm: TD3AFBody;
begin
  LDead := AI('dead1');
  LDead.Damage('damage_test', 3.0);
  Assert.IsTrue(LDead.Health <= 0, 'morto');
  Assert.IsTrue(LDead.Ragdoll.IsActive, 'la figura guida l''entita''');
  Assert.IsTrue(LDead.GetPhysics = LDead.Ragdoll.Physics as ID3Physics, 'la fisica e'' quella della figura');
  // the pose of the animation, where the entity is: the base on the joint origin, the arm 6 units away
  LBase := LDead.Ragdoll.Physics.GetBody(0);
  LArm := LDead.Ragdoll.Physics.GetBody(1);
  Assert.AreEqual(0.0, Double(LBase.WorldOrigin.X), 0.5);
  Assert.AreEqual(200.0, Double(LBase.WorldOrigin.Y), 0.5);
  Assert.AreEqual(START_HEIGHT, Double(LBase.WorldOrigin.Z), 0.5);
  Assert.AreEqual(6.0, Double((LArm.WorldOrigin - LBase.WorldOrigin).Length), 0.01);
  Assert.AreEqual(Ord(TD3MoveType.Dead), Ord(LDead.Movement.State.MoveType));
end;

procedure TTestD3GameRagdoll.DovrebbeCadereEAndareARiposo;
var
  LDead: TD3AI;
  LIndex: Integer;
  LBody: TD3AFBody;
begin
  LDead := AI('dead1');
  // the pain puts the figure to rest: started from there, Activate adds the gravity
  LDead.Damage('damage_test', 1.0);
  Assert.AreEqual(60, LDead.Health);
  LDead.Damage('damage_test', 2.0);
  Frames(REST_FRAMES);
  Assert.IsTrue(LDead.Ragdoll.Physics.IsAtRest, 'a riposo');
  for LIndex := 0 to LDead.Ragdoll.Physics.GetNumBodies - 1 do
  begin
    LBody := LDead.Ragdoll.Physics.GetBody(LIndex);
    // from 40 to the floor: anywhere from it to 2 units above, as the contacts of the original
    Assert.IsTrue(LBody.WorldOrigin.Z < START_HEIGHT - 20.0, 'caduto');
    Assert.AreEqual(HALF + 1.0, Double(LBody.WorldOrigin.Z), 1.5, 'sul pavimento');
  end;
  Assert.IsFalse(FLog.Entries.Text.Contains('WARNING'), FLog.Entries.Text);
end;

procedure TTestD3GameRagdoll.DovrebbeMorireConLEventoKill;
var
  LDead: TD3AI;
  LArgs: TDoomScriptEventArgs;
begin
  LDead := AI('dead1');
  LArgs := Default(TDoomScriptEventArgs);
  Assert.IsTrue(LDead.ProcessEvent(FComposition.Machine.Events.FindEvent('kill'), LArgs), 'kill');
  // kill posts <kill>, which runs with the events of the next frame
  Assert.IsFalse(LDead.Ragdoll.IsActive, 'non ancora');
  Frames(1);
  Assert.AreEqual(0, LDead.Health);
  Assert.IsTrue(LDead.Ragdoll.IsActive, 'la figura guida l''entita''');
  // Event_RealKill puts the figure to rest first: it falls
  Frames(REST_FRAMES);
  Assert.IsTrue(LDead.Ragdoll.Physics.IsAtRest, 'a riposo');
  Assert.AreEqual(HALF + 1.0, Double(LDead.Ragdoll.Physics.GetBody(0).WorldOrigin.Z), 1.5, 'sul pavimento');
end;

procedure TTestD3GameRagdoll.DovrebbeFermarsiSubitoSenzaRiposoPrima;
var
  LDead: TD3AI;
begin
  LDead := AI('dead1');
  // killed at once: the figure was never at rest, Activate adds no gravity, and with no velocity the first step
  // puts it to rest where it is (as idPhysics_AF::TestIfAtRest; a figure with minMoveTime would fall)
  LDead.Damage('damage_test', 3.0);
  Frames(5);
  Assert.IsTrue(LDead.Ragdoll.Physics.IsAtRest, 'a riposo');
  Assert.AreEqual(START_HEIGHT, Double(LDead.Ragdoll.Physics.GetBody(0).WorldOrigin.Z), 0.5, 'dove era');
end;

procedure TTestD3GameRagdoll.DovrebbeCadereConVelocityTime;
var
  LFast: TD3AI;
begin
  LFast := AI('fast1');
  // velocityTime: PutToRest, the pose of 100 ms ago, then ChangePose; started from rest, Activate adds the gravity
  LFast.Damage('damage_test', 3.0);
  Assert.IsTrue(LFast.Ragdoll.IsActive);
  Frames(REST_FRAMES);
  Assert.IsTrue(LFast.Ragdoll.Physics.IsAtRest, 'a riposo');
  Assert.AreEqual(HALF + 1.0, Double(LFast.Ragdoll.Physics.GetBody(0).WorldOrigin.Z), 1.5, 'sul pavimento');
  Assert.IsFalse(FLog.Entries.Text.Contains('WARNING'), FLog.Entries.Text);
end;

procedure TTestD3GameRagdoll.DovrebbeMorireUnaVoltaSola;
var
  LDead: TD3AI;
begin
  LDead := AI('dead1');
  LDead.Damage('damage_test', 3.0);
  Frames(10);
  // killed again: the figure goes on, it does not start a second time from the pose
  LDead.Damage('damage_test', 1.0);
  Assert.IsTrue(LDead.Ragdoll.IsActive);
  Assert.AreEqual(-60, LDead.Health);
end;

procedure TTestD3GameRagdoll.DovrebbeMorireSenzaRagdoll;
var
  LPlain: TD3AI;
begin
  LPlain := AI('plain1');
  LPlain.Damage('damage_test', 3.0);
  Assert.AreEqual(-20, LPlain.Health);
  Assert.AreEqual(Ord(TD3MoveType.Dead), Ord(LPlain.Movement.State.MoveType));
  Assert.AreEqual(0, LPlain.GetPhysics.GetContents, 'non piu'' solido');
  Frames(10);
  Assert.IsNotNull(FComposition.Game.FindEntity('plain1'));
end;

procedure TTestD3GameRagdoll.DovrebbeMettereARiposoConUnDannoNullo;
var
  LDead: TD3AI;
begin
  LDead := AI('dead1');
  LDead.Damage('damage_none', 1.0);
  Assert.AreEqual(100, LDead.Health);
  Assert.IsFalse(LDead.Ragdoll.IsActive);
  Assert.IsTrue(LDead.Ragdoll.Physics.IsAtRest, 'la figura e'' a riposo');
end;

procedure TTestD3GameRagdoll.ConModelDeathDovrebbeFermarsiEIgnorareGliImpulsi;
var
  LSoul: TD3AI;
  LOrigin: TIdVec3;
begin
  // idAI::Killed with model_death (the lost soul, AI.cpp): SetLinearVelocity( vec3_zero ), PutToRest,
  // DisableImpact: it stays where it died, also in the air, and an explosion does not move it
  FComposition.Loader.UnloadMap;
  FComposition.Loader.LoadMap('maps/b');
  Frames(3);
  LSoul := AI('soul1');
  // with a size the AI has the monster physics, which falls from the spawn
  Assert.IsFalse(LSoul.GetPhysics.IsAtRest, 'it falls before it dies');
  LSoul.Damage('damage_test', 3.0);
  Assert.IsTrue(LSoul.GetPhysics.IsAtRest, 'at rest at the death');
  LOrigin := LSoul.GetPhysics.GetOrigin;
  LSoul.ApplyImpulse(0, LOrigin, TIdVec3.Create(100000, 0, 0));
  Frames(10);
  Assert.AreEqual(Double(LOrigin.X), Double(LSoul.GetPhysics.GetOrigin.X), 0.0001, 'the impulse is ignored');
  Assert.AreEqual(Double(LOrigin.Z), Double(LSoul.GetPhysics.GetOrigin.Z), 0.0001, 'it does not fall');
end;

end.
