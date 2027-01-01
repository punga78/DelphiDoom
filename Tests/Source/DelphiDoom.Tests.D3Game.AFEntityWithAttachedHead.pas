{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idAFEntity_WithAttachedHead  }
{  in a game of the composition root (synthetic data: the cube of              }
{  Tests\Data\Models\md5 with the joints origin and arm). Expected values      }
{  worked out by hand from AFEntity.cpp: no C++ parity.                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AFEntityWithAttachedHead;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition,
  DelphiDoom.D3Game.AFEntity.WithAttachedHead, DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAFEntityWithAttachedHead = class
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
    function Compose: TD3GameComposition;
    procedure Frames(const AComposition: TD3GameComposition; const ACount: Integer);
    function Ragdoll(const AComposition: TD3GameComposition; const AName: AnsiString): TD3AFEntityWithAttachedHead;
  public
    /// <summary>The files of a map with two ragdolls, one with a head and one without</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the games</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   SetupHead: an idAFAttachment named <c>&lt;name&gt;_head</c> with the model of <c>def_head</c>, its body is the
    ///   ragdoll and it is bound to the joint of <c>head_joint</c>; the figure is loaded and the ragdoll takes damage
    /// </summary>
    [Test]
    procedure DovrebbeAttaccareLaTestaAlGiuntoDelCorpo;
    /// <summary>Without <c>def_head</c> there is no head, the figure all the same</summary>
    [Test]
    procedure SenzaDefHeadNonDovrebbeAvereTesta;
    /// <summary>Hide and Show of the ragdoll hide and show the head</summary>
    [Test]
    procedure LaTestaDovrebbeNascondersiEMostrarsiColCorpo;
    /// <summary>The gib hides the head, once</summary>
    [Test]
    procedure IlGibDovrebbeNascondereLaTesta;
    /// <summary>The ragdoll that goes removes its head at the next frame</summary>
    [Test]
    procedure LaRimozioneDovrebbePortarViaLaTesta;
    /// <summary>The head goes through the save (idAFEntity_WithAttachedHead::Save)</summary>
    [Test]
    procedure LaTestaDovrebbePassareDalSalvataggio;
    /// <summary>idAFEntity_Base::AddForce: the body of the clip model takes the force for the next step</summary>
    [Test]
    procedure LaForzaDovrebbeMuovereIlCorpoDellaFigura;
    /// <summary>idAFAttachment::AddForce: a force on the head goes to the body it is on, at the joint of the head</summary>
    [Test]
    procedure LaForzaSullaTestaDovrebbeMuovereIlBraccio;
  end;

implementation

uses
  System.Classes, System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AFAttachment, DelphiDoom.D3Game.GameSaveGame, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData, DelphiDoom.D3Game.Physics.AF,
  DelphiDoom.D3Game.JointClipIds;

const
  FORCE: Single = 1000000;
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim af_pose models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef env_ragdoll_test { "spawnclass" "idAFEntity_WithAttachedHead" "model" "test_cube" ' +
    '"articulatedFigure" "test_figure" "def_head" "test_cube" "head_joint" "arm" }'#10 +
    'entityDef env_ragdoll_nohead { "spawnclass" "idAFEntity_WithAttachedHead" "model" "test_cube" ' +
    '"articulatedFigure" "test_figure" }'#10 +
    'entityDef damage_gib { "damage" "200" "gib" "1" }'#10;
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
    '{'#10'"classname" "env_ragdoll_test"'#10'"name" "rag1"'#10'"origin" "0 -200 40"'#10'}'#10 +
    '{'#10'"classname" "env_ragdoll_nohead"'#10'"name" "rag2"'#10'"origin" "200 -200 40"'#10'}'#10;

procedure TTestD3GameAFEntityWithAttachedHead.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameAFEntityWithAttachedHead.Setup;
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
  FComposition := Compose;
  FFrame := 0;
end;

procedure TTestD3GameAFEntityWithAttachedHead.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

function TTestD3GameAFEntityWithAttachedHead.Compose: TD3GameComposition;
begin
  Result := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  Result.Loader.LoadMap('maps/a');
end;

procedure TTestD3GameAFEntityWithAttachedHead.Frames(const AComposition: TD3GameComposition; const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    AComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameAFEntityWithAttachedHead.Ragdoll(const AComposition: TD3GameComposition;
  const AName: AnsiString): TD3AFEntityWithAttachedHead;
var
  LEntity: TD3Entity;
begin
  LEntity := AComposition.Game.FindEntity(AName);
  Assert.IsTrue(LEntity is TD3AFEntityWithAttachedHead, string(AName) + ' ' + FLog.Entries.Text);
  Result := TD3AFEntityWithAttachedHead(LEntity);
end;

procedure TTestD3GameAFEntityWithAttachedHead.DovrebbeAttaccareLaTestaAlGiuntoDelCorpo;
var
  LRagdoll: TD3AFEntityWithAttachedHead;
  LHead: TD3AFAttachment;
begin
  LRagdoll := Ragdoll(FComposition, 'rag1');
  LHead := LRagdoll.GetHead;
  Assert.IsNotNull(LHead, FLog.Entries.Text);
  Assert.AreEqual('rag1_head', string(LHead.GetName));
  Assert.AreEqual<TObject>(FComposition.Game.FindEntity('rag1_head'), LHead);
  Assert.AreEqual<TObject>(LRagdoll, LHead.GetBody, 'the body of the head');
  Assert.AreEqual<TObject>(LRagdoll, LHead.GetBindMaster, 'bound to the ragdoll');
  Assert.IsTrue(LRagdoll.TakeDamage);
end;

procedure TTestD3GameAFEntityWithAttachedHead.SenzaDefHeadNonDovrebbeAvereTesta;
begin
  Assert.IsNull(Ragdoll(FComposition, 'rag2').GetHead);
  Assert.IsNull(FComposition.Game.FindEntity('rag2_head'));
  Assert.IsTrue(Ragdoll(FComposition, 'rag2').TakeDamage);
end;

procedure TTestD3GameAFEntityWithAttachedHead.LaTestaDovrebbeNascondersiEMostrarsiColCorpo;
var
  LRagdoll: TD3AFEntityWithAttachedHead;
begin
  LRagdoll := Ragdoll(FComposition, 'rag1');
  Assert.IsFalse(LRagdoll.GetHead.IsHidden);
  LRagdoll.Hide;
  Assert.IsTrue(LRagdoll.GetHead.IsHidden, 'hidden with the body');
  LRagdoll.Show;
  Assert.IsFalse(LRagdoll.GetHead.IsHidden, 'shown with the body');
end;

procedure TTestD3GameAFEntityWithAttachedHead.IlGibDovrebbeNascondereLaTesta;
var
  LRagdoll: TD3AFEntityWithAttachedHead;
begin
  LRagdoll := Ragdoll(FComposition, 'rag1');
  Frames(FComposition, 3);
  LRagdoll.Gib(TIdVec3.Create(0, 0, 1), 'damage_gib');
  Assert.IsTrue(LRagdoll.Gibbed);
  Assert.IsTrue(LRagdoll.GetHead.IsHidden, FLog.Entries.Text);
  // only gib once: a head shown again stays shown
  LRagdoll.GetHead.Show;
  LRagdoll.Gib(TIdVec3.Create(0, 0, 1), 'damage_gib');
  Assert.IsFalse(LRagdoll.GetHead.IsHidden);
end;

procedure TTestD3GameAFEntityWithAttachedHead.LaRimozioneDovrebbePortarViaLaTesta;
begin
  Ragdoll(FComposition, 'rag1').Free;
  Assert.IsNotNull(FComposition.Game.FindEntity('rag1_head'), 'until the next frame (EV_Remove)');
  Frames(FComposition, 2);
  Assert.IsNull(FComposition.Game.FindEntity('rag1_head'));
end;

procedure TTestD3GameAFEntityWithAttachedHead.LaForzaDovrebbeMuovereIlCorpoDellaFigura;
var
  LPhysics: TD3PhysicsAF;
begin
  Frames(FComposition, 1);
  LPhysics := Ragdoll(FComposition, 'rag2').GetAFPhysics;
  Assert.AreEqual(Single(0), LPhysics.GetBody(0).LinearVelocity.Y, Single(1), 'still');
  Ragdoll(FComposition, 'rag2').AddForce(0, LPhysics.GetBody(0).WorldOrigin, TIdVec3.Create(0, FORCE, 0));
  Frames(FComposition, 1);
  Assert.IsTrue(LPhysics.GetBody(0).LinearVelocity.Y > 1, 'pushed: ' +
    FloatToStr(LPhysics.GetBody(0).LinearVelocity.Y));
end;

procedure TTestD3GameAFEntityWithAttachedHead.LaForzaSullaTestaDovrebbeMuovereIlBraccio;
var
  LPhysics: TD3PhysicsAF;
  LRagdoll: TD3AFEntityWithAttachedHead;
  LArm: Integer;
begin
  Frames(FComposition, 1);
  LRagdoll := Ragdoll(FComposition, 'rag1');
  LPhysics := LRagdoll.GetAFPhysics;
  LArm := LRagdoll.BodyForClipModelId(TD3JointClipIds.ToClipModelId(LRagdoll.GetHead.AttachJoint));
  Assert.AreEqual(1, LArm, 'the body of the joint of the head');
  LRagdoll.GetHead.AddForce(0, LPhysics.GetBody(LArm).WorldOrigin, TIdVec3.Create(0, FORCE, 0));
  Frames(FComposition, 1);
  Assert.IsTrue(LPhysics.GetBody(LArm).LinearVelocity.Y > 1, 'the arm is pushed');
  Assert.IsTrue(LPhysics.GetBody(LArm).LinearVelocity.Y > LPhysics.GetBody(0).LinearVelocity.Y,
    'more than the base that it pulls');
end;

procedure TTestD3GameAFEntityWithAttachedHead.LaTestaDovrebbePassareDalSalvataggio;
var
  LRestored: TD3GameComposition;
  LStream: TMemoryStream;
  LSaver: TD3GameSaveGame;
begin
  Frames(FComposition, 5);
  LStream := TMemoryStream.Create;
  LRestored := nil;
  try
    LSaver := FComposition.CreateSaveGame;
    try
      LSaver.Save(LStream);
    finally
      LSaver.Free;
    end;
    LRestored := Compose;
    LSaver := LRestored.CreateSaveGame;
    try
      LStream.Position := 0;
      LSaver.Restore(LStream);
    finally
      LSaver.Free;
    end;
    Assert.AreEqual<TObject>(LRestored.Game.FindEntity('rag1_head'), Ragdoll(LRestored, 'rag1').GetHead);
    Assert.IsNull(Ragdoll(LRestored, 'rag2').GetHead);
  finally
    LRestored.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAFEntityWithAttachedHead);

end.
