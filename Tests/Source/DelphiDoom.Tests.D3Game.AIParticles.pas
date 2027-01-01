{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the particle systems of an   }
{  AI (smokeParticleSystem, the smoke of burn, setSmokeVisibility), in a game  }
{  of the composition root (synthetic data). Expected values worked out by     }
{  hand from AI.cpp and AI_events.cpp: no C++ parity.                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIParticles;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.Tests.IdLib.Fakes,
  DelphiDoom.Tests.D3Game.FakeSmokeEmitter;

type
  /// <summary>An AI on the synthetic cube (joints <c>origin</c> and <c>arm</c>) with particles on its joints</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAIParticles = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    FSmoke: TD3FakeSmokeEmitter;
    FSmokeRef: ID3SmokeEmitter;
    procedure SetDataFile(const AName, AFile: string);
    procedure Compose(const AInit: AnsiString);
    function Smoker: TD3AI;
    function UpdatesParticles: Boolean;
    procedure Frames(const ACount: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>An emitter for each key: particle-joint, one name for both, an unknown joint with a warning</summary>
    [Test]
    procedure DovrebbeNascereConUnEmettitorePerChiave;
    /// <summary>numSmokeEmitters, setSmokeVisibility for one and for all, triggerParticles of a joint</summary>
    [Test]
    procedure GliEventiDelloScriptDovrebberoAccendereESpegnere;
    /// <summary>A number out of range is a warning and changes nothing</summary>
    [Test]
    procedure SetSmokeVisibilityFuoriDagliEmettitoriDovrebbeAvvisare;
    /// <summary>burn adds the emitters of smoke_burnParticleSystem</summary>
    [Test]
    procedure BurnDovrebbeAggiungereIlSuoFumo;
    /// <summary>The frame command triggerSmokeParticle starts the systems of its joint</summary>
    [Test]
    procedure IlComandoDelFotogrammaDovrebbeAccendereIlGiunto;
    /// <summary>The smoke leaves from the joint; a system that ends starts again while the AI lives</summary>
    [Test]
    procedure DovrebbeEmettereDalGiuntoERipartire;
    /// <summary>Once dead a system that ends is off, and with none left the AI stops updating them</summary>
    [Test]
    procedure DaMortoUnSistemaFinitoDovrebbeRestareSpento;
    /// <summary>A dormant AI emits nothing and starts again when it wakes</summary>
    [Test]
    procedure DaDormienteDovrebbeSpegnersiERipartireAlRisveglio;
    /// <summary>The emitters and the restart are read back, with the declarations looked up by name</summary>
    [Test]
    procedure DovrebbeSalvareERileggereGliEmettitori;
  end;

implementation

uses
  System.Classes, System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AI.Particles, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData, DelphiDoom.Tests.D3Game.FakeSaveClasses;

const
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent void setKey( string key, string value );'#10 +
    'scriptEvent float playCycle( float channel, string animation );'#10 +
    'scriptEvent void burn();'#10 +
    'scriptEvent void setSmokeVisibility( float particle_num, float on );'#10 +
    'scriptEvent float numSmokeEmitters();'#10 +
    'scriptEvent void triggerParticles( string joint );'#10 +
    'object smoker { void init(); };'#10 +
    'void smoker::init() {'#10'%s'#10'  while( 1 ) { sys.waitFrame(); }'#10'}'#10;
  SDefinitions =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim puff models/test/cube.md5anim {'#10'    frame 1 triggerSmokeParticle arm'#10'  }'#10 +
    '}'#10 +
    'entityDef ai_thing { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "20" "team" "1" ' +
    '"smokeParticleSystem" "puff.prt-arm" "smokeParticleSystem2" "origin" ' +
    '"smokeParticleSystem3" "puff.prt-tail" "smoke_burnParticleSystem" "burn.prt-origin" }'#10;
  SAllOff = '  setSmokeVisibility( -1, 0 );'#10;

procedure TTestD3GameAIParticles.Setup;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  FSmoke := TD3FakeSmokeEmitter.Create;
  FSmokeRef := FSmoke;
end;

procedure TTestD3GameAIParticles.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FSmokeRef := nil;
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameAIParticles.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameAIParticles.Compose(const AInit: AnsiString);
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN +
    AnsiString(Format(string(SScript), [string(AInit)])));
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) +
    '// entity 3'#10'{'#10'"classname" "ai_thing"'#10'"name" "smoker1"'#10'"origin" "-400 400 40"'#10 +
    '"angle" "90"'#10'"scriptobject" "smoker"'#10'}'#10);
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  LSource.Add('def/ai.def', SDefinitions);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
  Frames(4);
end;

function TTestD3GameAIParticles.Smoker: TD3AI;
begin
  Result := FComposition.Game.FindEntity('smoker1') as TD3AI;
  Assert.IsNotNull(Result, FLog.Entries.Text);
end;

function TTestD3GameAIParticles.UpdatesParticles: Boolean;
begin
  Result := (Smoker.ThinkFlags and D3_TH_UPDATEPARTICLES) <> 0;
end;

procedure TTestD3GameAIParticles.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FComposition.Runner.RunFrame(LIndex);
end;

procedure TTestD3GameAIParticles.DovrebbeNascereConUnEmettitorePerChiave;
begin
  Compose('');
  Assert.AreEqual(3, Smoker.Particles.Count, FLog.Entries.Text);
  Assert.AreEqual('puff.prt', string(Smoker.Particles[0].Name));
  Assert.AreEqual(Smoker.GetJointHandle('arm'), Smoker.Particles[0].Joint);
  Assert.AreEqual('origin', string(Smoker.Particles[1].Name), 'one name for both');
  Assert.AreEqual(Smoker.GetJointHandle('origin'), Smoker.Particles[1].Joint);
  Assert.AreEqual('', string(Smoker.Particles[2].Name), 'no joint');
  Assert.AreEqual(0, Smoker.Particles[2].Time);
  Assert.Contains(FLog.Entries.Text, 'Unknown particleJoint ''tail'' on ''smoker1''');
  // spawned at the time 0, which does not show
  Assert.AreEqual(1, Smoker.Particles[0].Time);
  Assert.IsTrue(UpdatesParticles);
end;

procedure TTestD3GameAIParticles.GliEventiDelloScriptDovrebberoAccendereESpegnere;
begin
  Compose('  setKey( "count", "" + numSmokeEmitters() );'#10 + SAllOff +
    '  setSmokeVisibility( 1, 1 );'#10'  triggerParticles( "arm" );'#10'  setSmokeVisibility( 1, 0 );');
  Assert.AreEqual(3, Smoker.SpawnArgs.GetInt('count'), FLog.Entries.Text);
  Assert.IsTrue(Smoker.Particles[0].Time > 1, 'triggered by the joint');
  Assert.AreEqual(0, Smoker.Particles[1].Time, 'turned off again');
end;

procedure TTestD3GameAIParticles.SetSmokeVisibilityFuoriDagliEmettitoriDovrebbeAvvisare;
begin
  Compose('  setSmokeVisibility( 3, 0 );');
  Assert.Contains(FLog.Entries.Text, 'Particle #3 out of range (3 particles) on entity ''smoker1''');
  Assert.AreEqual(1, Smoker.Particles[0].Time);
end;

procedure TTestD3GameAIParticles.BurnDovrebbeAggiungereIlSuoFumo;
begin
  Compose('  burn();');
  Assert.AreEqual(4, Smoker.Particles.Count, FLog.Entries.Text);
  Assert.AreEqual('burn.prt', string(Smoker.Particles[3].Name));
  Assert.AreEqual(Smoker.GetJointHandle('origin'), Smoker.Particles[3].Joint);
end;

procedure TTestD3GameAIParticles.IlComandoDelFotogrammaDovrebbeAccendereIlGiunto;
begin
  // ANIMCHANNEL_LEGS
  Compose(SAllOff + '  playCycle( 2, "puff" );');
  Frames(30);
  Assert.IsTrue(Smoker.Particles[0].Time > 0, 'the joint arm ' + FLog.Entries.Text);
  Assert.AreEqual(0, Smoker.Particles[1].Time, 'not the other joint');
end;

procedure TTestD3GameAIParticles.DovrebbeEmettereDalGiuntoERipartire;
var
  LParticles: TD3AIParticles;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  Compose('');
  FSmoke.Alive := False;
  LParticles := TD3AIParticles.Create(Smoker, FComposition.Game, FSmokeRef);
  try
    LParticles.Spawn('smokeParticleSystem');
    Assert.AreEqual('puff.prt;origin;', string(FSmoke.Names));
    Assert.AreEqual(2, FSmoke.Emissions, 'one at the spawn for each');
    LParticles.SetVisibility(1, False);
    Frames(3);
    LParticles.Update;
    Assert.AreEqual(3, FSmoke.Emissions, 'the one that is on');
    LOrigin.Zero;
    LAxis := TIdMat3.Identity;
    Assert.IsTrue(Smoker.GetJointWorldTransform(Smoker.GetJointHandle('arm'), LOrigin, LAxis));
    Assert.IsTrue(LOrigin.Compare(FSmoke.Origin, 0.01), 'the joint in the world');
    Assert.AreEqual(FComposition.Game.Time, LParticles[0].Time, 'ended: it starts again');
    Assert.IsTrue(UpdatesParticles);
  finally
    LParticles.Free;
  end;
end;

procedure TTestD3GameAIParticles.DaMortoUnSistemaFinitoDovrebbeRestareSpento;
var
  LParticles: TD3AIParticles;
begin
  Compose('');
  LParticles := TD3AIParticles.Create(Smoker, FComposition.Game, FSmokeRef);
  try
    LParticles.Spawn('smokeParticleSystem');
    LParticles.StopRestarting;
    FSmoke.Alive := True;
    LParticles.Update;
    Assert.AreNotEqual(0, LParticles[0].Time, 'it goes on to its end');
    FSmoke.Alive := False;
    LParticles.Update;
    Assert.AreEqual(0, LParticles[0].Time);
    Assert.AreEqual(0, LParticles[1].Time);
    Assert.IsFalse(UpdatesParticles);
  finally
    LParticles.Free;
  end;
  Assert.IsTrue(Smoker.Particles.Restart);
  Smoker.Killed(Smoker, Smoker, 100, TIdVec3.Create(0, 0, 0), D3_INVALID_JOINT);
  Assert.IsFalse(Smoker.Particles.Restart, 'idAI::Killed');
end;

procedure TTestD3GameAIParticles.DaDormienteDovrebbeSpegnersiERipartireAlRisveglio;
begin
  Compose('');
  Smoker.DormantBegin;
  Assert.AreEqual(0, Smoker.Particles[0].Time);
  Smoker.DormantEnd;
  Assert.AreEqual(FComposition.Game.Time, Smoker.Particles[0].Time);
end;

procedure TTestD3GameAIParticles.DovrebbeSalvareERileggereGliEmettitori;
var
  LStream: TMemoryStream;
  LParticles: TD3AIParticles;
begin
  Compose('  burn();'#10'  setSmokeVisibility( 1, 0 );');
  Smoker.Particles.StopRestarting;
  LParticles := nil;
  LStream := TMemoryStream.Create;
  try
    Smoker.Particles.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    LParticles := TD3AIParticles.Create(Smoker, FComposition.Game, FSmokeRef);
    LParticles.RestoreFrom(TD3FakeSaveClasses.CreateRestore(LStream));
    Assert.AreEqual(4, LParticles.Count);
    Assert.AreEqual('burn.prt', string(LParticles[3].Name));
    Assert.AreEqual(Smoker.Particles[3].Time, LParticles[3].Time);
    Assert.AreEqual(Smoker.Particles[3].Joint, LParticles[3].Joint);
    Assert.AreEqual(0, LParticles[1].Time);
    Assert.IsFalse(LParticles.Restart);
    Assert.AreEqual('puff.prt;origin;burn.prt;', string(FSmoke.Names));
  finally
    LParticles.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAIParticles);

end.
