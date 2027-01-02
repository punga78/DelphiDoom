{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the animated entities of the Doom 3 game library  }
{  (idAnimated and the model declarations, synthetic data, no renderer)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Animated;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Animated, DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAnimated = class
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
    function Animated(const AName: AnsiString): TD3Animated;
    procedure Activate(const AName: AnsiString);
    procedure LaunchMissiles(const AProjectile: AnsiString; const ANumShots: Integer);
    function Missiles(out AFirst: TD3Entity): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCollegareIlModelloAllAnimator;
    [Test]
    procedure DovrebbeFinireLAnimazioneEAttivareIBersagli;
    [Test]
    procedure DovrebbeEseguireIlComandoDiFotogrammaTrigger;
    [Test]
    procedure DovrebbeCaricareLaFiguraArticolata;
    [Test]
    procedure DovrebbeNascereSenzaDichiarazioneDelModello;
    [Test]
    procedure DovrebbeRestituireLeArticolazioni;
    /// <summary>The key <c>wait</c>: the entity activates itself after it (the wires of delta2b and delta3)</summary>
    [Test]
    procedure DovrebbeAttivarsiDaSolaDopoLAttesa;
    /// <summary>
    ///   The key <c>ragdoll</c> (enpro_cin_female of enpro): the figure is loaded and waits; the frame command
    ///   <c>event startRagdoll</c> starts it and it falls
    /// </summary>
    [Test]
    procedure DovrebbeAfflosciarsiConLEventoStartRagdoll;
    /// <summary>
    ///   <c>launchMissiles</c> (the revenant of the cinematic of recycling1): the first missile goes at once from the
    ///   launch joint to the target joint, the others one every AFrameDelay frames of an animation
    /// </summary>
    [Test]
    procedure DovrebbeLanciareIMissiliDaUnGiuntoAllAltro;
    [Test]
    procedure DovrebbeScordareIMissiliRimastiAlLancioSuccessivo;
    [Test]
    procedure DovrebbeAvvisareDiUnProiettileSconosciuto;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Projectile,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  // at 16 ms a frame: far more than the 83 ms of the three frames of the cube
  ANIM_FRAMES = 30;
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim af_pose models/test/cube.md5anim'#10 +
    '  anim touch models/test/cube.md5anim {'#10 +
    '    frame 2 trigger thing2'#10 +
    '  }'#10 +
    '  anim drop models/test/cube.md5anim {'#10 +
    '    frame 2 event startRagdoll'#10 +
    '  }'#10 +
    '}'#10 +
    'entityDef projectile_slow_test { "spawnclass" "idProjectile" "size" "2 2 2" "mass" "1" "velocity" "10 0 0" ' +
    '"fuse" "30" }'#10 +
    'entityDef anim_thing { "spawnclass" "idAnimated" "model" "test_cube" }'#10 +
    'entityDef ragdoll_thing { "spawnclass" "idAFEntity_Generic" "model" "test_cube" }'#10;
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
    '"classname" "anim_thing"'#10 +
    '"name" "thing1"'#10 +
    '"anim" "idle"'#10 +
    '"target" "thing2"'#10 +
    '}'#10 +
    '// entity 4'#10 +
    '{'#10 +
    '"classname" "anim_thing"'#10 +
    '"name" "thing2"'#10 +
    '"hide" "1"'#10 +
    '"num_anims" "1"'#10 +
    '"anim1" "idle"'#10 +
    '"remove" "1"'#10 +
    '}'#10 +
    '// entity 5'#10 +
    '{'#10 +
    '"classname" "anim_thing"'#10 +
    '"name" "thing3"'#10 +
    '"anim" "touch"'#10 +
    '}'#10 +
    '// entity 6'#10 +
    '{'#10 +
    '"classname" "ragdoll_thing"'#10 +
    '"name" "body1"'#10 +
    '"articulatedFigure" "test_figure"'#10 +
    '}'#10 +
    '// entity 7'#10 +
    '{'#10 +
    '"classname" "anim_thing"'#10 +
    '"name" "thing4"'#10 +
    '"model" "no_such_model"'#10 +
    '}'#10 +
    '// entity 8'#10 +
    '{'#10 +
    '"classname" "anim_thing"'#10 +
    '"name" "thing5"'#10 +
    '"anim" "idle"'#10 +
    '"cycle" "-1"'#10 +
    '"wait" "0.25"'#10 +
    '}'#10 +
    '// entity 9'#10 +
    '{'#10 +
    '"classname" "anim_thing"'#10 +
    '"name" "thing6"'#10 +
    '"origin" "200 200 128"'#10 +
    '"anim" "drop"'#10 +
    '"ragdoll" "test_figure"'#10 +
    '"velocityTime" "100"'#10 +
    '}'#10 +
    '// entity 10'#10 +
    '{'#10 +
    '"classname" "anim_thing"'#10 +
    '"name" "thing7"'#10 +
    '"origin" "200 200 128"'#10 +
    '"anim" "idle"'#10 +
    '}'#10;
  // two frames of an animation, 83 ms: the sixth frame of the game
  MISSILE_DELAY = 2;
  MISSILE_FRAMES = 6;

procedure TTestD3GameAnimated.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameAnimated.Setup;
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
  // the targets are found by an event of the first frames
  Frames(3);
end;

procedure TTestD3GameAnimated.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameAnimated.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameAnimated.Animated(const AName: AnsiString): TD3Animated;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName));
  Result := LEntity as TD3Animated;
end;

procedure TTestD3GameAnimated.Activate(const AName: AnsiString);
var
  LArgs: TDoomScriptEventArgs;
  LEntity: TD3Animated;
begin
  LEntity := Animated(AName);
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(nil);
  Assert.IsTrue(LEntity.ProcessEvent(FComposition.Game.GetEvents.Activate, LArgs), 'activate');
end;

procedure TTestD3GameAnimated.DovrebbeCollegareIlModelloAllAnimator;
var
  LThing: TD3Animated;
begin
  LThing := Animated('thing1');
  Assert.IsNotNull(LThing.Animator.ModelDef, FLog.Entries.Text);
  Assert.AreEqual(2, LThing.Animator.NumJoints);
  Assert.AreNotEqual(0, LThing.Anim);
  Assert.IsFalse(LThing.Activated);
end;

procedure TTestD3GameAnimated.DovrebbeFinireLAnimazioneEAttivareIBersagli;
begin
  Activate('thing1');
  Assert.IsTrue(Animated('thing1').Activated);
  Frames(ANIM_FRAMES);
  Assert.IsFalse(Animated('thing1').Activated, 'la fine dell''animazione');
  Frames(ANIM_FRAMES);
  Assert.IsNull(FComposition.Game.FindEntity('thing2'), 'il bersaglio attivato finisce e si toglie');
end;

procedure TTestD3GameAnimated.DovrebbeEseguireIlComandoDiFotogrammaTrigger;
begin
  Activate('thing3');
  Frames(ANIM_FRAMES);
  Frames(ANIM_FRAMES);
  Assert.IsNull(FComposition.Game.FindEntity('thing2'), FLog.Entries.Text);
end;

procedure TTestD3GameAnimated.DovrebbeCaricareLaFiguraArticolata;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity('body1');
  Assert.IsNotNull(LEntity);
  // the physics of the entity is the one of the figure: a clip model for each body
  Assert.AreEqual(2, LEntity.GetPhysics.GetNumClipModels, FLog.Entries.Text);
  Assert.IsFalse(FLog.Entries.Text.Contains('not ported'), FLog.Entries.Text);
  Frames(ANIM_FRAMES);
  Assert.IsNotNull(FComposition.Game.FindEntity('body1'));
end;

procedure TTestD3GameAnimated.DovrebbeNascereSenzaDichiarazioneDelModello;
var
  LThing: TD3Animated;
begin
  LThing := Animated('thing4');
  Assert.IsNull(LThing.Animator.ModelDef);
  Assert.AreEqual(0, LThing.Anim);
end;

procedure TTestD3GameAnimated.DovrebbeAttivarsiDaSolaDopoLAttesa;
begin
  Assert.IsFalse(Animated('thing5').Activated, 'not yet');
  // 0.25 s at 16 ms a frame
  Frames(20);
  Assert.IsTrue(Animated('thing5').Activated, 'after the wait');
end;

procedure TTestD3GameAnimated.DovrebbeAfflosciarsiConLEventoStartRagdoll;
var
  LThing: TD3Animated;
  LHeight: Single;
begin
  LThing := Animated('thing6');
  Assert.IsNotNull(LThing.GetAFPhysics, 'the figure is loaded: ' + FLog.Entries.Text);
  Assert.IsFalse(LThing.IsActiveAF, 'and waits');
  LHeight := LThing.GetPhysics.GetOrigin.Z;
  Activate('thing6');
  Frames(ANIM_FRAMES);
  Assert.IsTrue(LThing.IsActiveAF, 'the frame command started it');
  Assert.IsTrue(LThing.GetPhysics.GetOrigin.Z < LHeight - 16, 'and it falls');
  Assert.IsTrue(LThing.StartRagdoll, 'a second start does nothing');
end;

procedure TTestD3GameAnimated.LaunchMissiles(const AProjectile: AnsiString; const ANumShots: Integer);
var
  LArgs: TDoomScriptEventArgs;
  LThing: TD3Animated;
begin
  LThing := Animated('thing7');
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TDoomScriptConvert.StringArg(AProjectile);
  LArgs[1] := TDoomScriptConvert.StringArg('snd_fire');
  LArgs[2] := TDoomScriptConvert.StringArg('origin');
  LArgs[3] := TDoomScriptConvert.StringArg('arm');
  LArgs[4] := TDoomScriptConvert.IntArg(ANumShots);
  LArgs[5] := TDoomScriptConvert.FloatArg(MISSILE_DELAY);
  Assert.IsTrue(LThing.ProcessEvent(FComposition.Machine.Events.FindEvent('launchMissiles'), LArgs),
    'launchMissiles');
end;

function TTestD3GameAnimated.Missiles(out AFirst: TD3Entity): Integer;
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  Result := 0;
  AFirst := nil;
  for LIndex := 0 to FComposition.Game.NumEntities - 1 do
  begin
    LEntity := FComposition.Game.GetEntityByNumber(LIndex);
    if not (LEntity is TD3Projectile) then
      Continue;
    if not Assigned(AFirst) then
      AFirst := LEntity;
    Inc(Result);
  end;
end;

procedure TTestD3GameAnimated.DovrebbeLanciareIMissiliDaUnGiuntoAllAltro;
var
  LMissile: TD3Entity;
  LFrom, LTo, LWay: TIdVec3;
  LAxis: TIdMat3;
begin
  LaunchMissiles('projectile_slow_test', 3);
  Assert.AreEqual(1, Missiles(LMissile), 'il primo subito');
  Assert.IsTrue(Animated('thing7').GetJointWorldTransform(0, LFrom, LAxis), 'origin');
  Assert.IsTrue(Animated('thing7').GetJointWorldTransform(1, LTo, LAxis), 'arm');
  Assert.IsTrue(TD3Projectile(LMissile).GetOwner = Animated('thing7'), 'di chi lo lancia');
  Assert.AreEqual(Double(0), Double((LMissile.GetPhysics.GetOrigin - LFrom).Length), 0.01, 'dal giunto di lancio');
  LWay := LTo - LFrom;
  LWay.Normalize;
  Assert.AreEqual(Double(10), Double(TD3Projectile(LMissile).Body.GetLinearVelocity * LWay), 0.01, 'verso l''altro');
  Frames(MISSILE_FRAMES - 1);
  Assert.AreEqual(1, Missiles(LMissile), 'il secondo non ancora');
  Frames(2);
  Assert.AreEqual(2, Missiles(LMissile), 'il secondo');
  Frames(MISSILE_FRAMES);
  Assert.AreEqual(3, Missiles(LMissile), 'il terzo');
  Frames(ANIM_FRAMES);
  Assert.AreEqual(3, Missiles(LMissile), 'e basta');
end;

procedure TTestD3GameAnimated.DovrebbeScordareIMissiliRimastiAlLancioSuccessivo;
var
  LMissile: TD3Entity;
begin
  LaunchMissiles('projectile_slow_test', 3);
  LaunchMissiles('projectile_slow_test', 1);
  Frames(ANIM_FRAMES);
  Assert.AreEqual(2, Missiles(LMissile), 'i due del primo lancio non partono');
end;

procedure TTestD3GameAnimated.DovrebbeAvvisareDiUnProiettileSconosciuto;
var
  LMissile: TD3Entity;
begin
  LaunchMissiles('no_such_projectile', 1);
  Assert.AreEqual(0, Missiles(LMissile));
  Assert.IsTrue(FLog.Entries.Text.Contains('unknown projectile ''no_such_projectile'''), FLog.Entries.Text);
end;

procedure TTestD3GameAnimated.DovrebbeRestituireLeArticolazioni;
var
  LThing: TD3Animated;
begin
  LThing := Animated('thing1');
  Assert.AreEqual(1, LThing.Animator.GetJointHandle('arm'));
  Assert.AreEqual(-1, LThing.Animator.GetJointHandle('tail'));
end;

end.
