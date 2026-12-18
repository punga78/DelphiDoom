{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the binds to the joints and of the head and the   }
{  attachments of idActor of the Doom 3 game library (synthetic data)          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Bind;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AnimatedEntity, DelphiDoom.D3Game.Actor,
  DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameBind = class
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
    function Entity(const AName: AnsiString): TD3Entity;
    function ArmPosition(const AName: AnsiString): TIdVec3;
    function Actor: TD3Actor;
    procedure AssertSameVector(const AExpected, AActual: TIdVec3; const AMessage: string);
    procedure AssertLogged(const AText: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLegareAlGiuntoSenzaSpostareLEntita;
    [Test]
    procedure DovrebbeSeguireIlGiunto;
    [Test]
    procedure DovrebbeAvvisareESeguireIlGenitorePerUnGiuntoMancante;
    [Test]
    procedure DovrebbeAvvisareESenzaErrorePerUnModelloMancante;
    [Test]
    procedure DovrebbePrendereIlPrimoFotogrammaDellAnimazioneDiBind;
    [Test]
    procedure DovrebbeAvvisarePerUnAnimazioneDiBindMancante;
    [Test]
    procedure DovrebbeLegareDalloScript;
    [Test]
    procedure DovrebbeSciogliereIlGiuntoConUnbind;
    [Test]
    procedure DovrebbeGenerareLaTestaELegarlaAlGiunto;
    [Test]
    procedure DovrebbeFarSeguireTestaEAllegatoAllAttore;
    [Test]
    procedure DovrebbeGenerareLAllegatoNonRaccoglibile;
    [Test]
    procedure DovrebbeGenerareLAllegatoPdaMobileLegatoAlGiunto;
    [Test]
    procedure DovrebbeNascondereLaTestaConLAttore;
    [Test]
    procedure DovrebbeRimuovereTestaEAllegatiConLAttore;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.DoomScript.Types, DelphiDoom.Models.Anim.Blend.Types, DelphiDoom.D3Game.AFAttachment,
  DelphiDoom.D3Game.Types, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData;

const
  // the joints of the cube of the test data: 0 "origin", 1 "arm"
  ARM_JOINT = 1;
  TOLERANCE = 0.01;
  SDefinitions =
    'model test_body {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim bind models/test/cube.md5anim'#10 +
    '}'#10 +
    'model test_head {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '}'#10 +
    'entityDef anim_thing { "spawnclass" "idAnimated" "model" "test_body" }'#10 +
    'entityDef lamp_thing { "spawnclass" "idStaticEntity" }'#10 +
    'entityDef prop_thing { "spawnclass" "idAnimated" "model" "test_head" "joint" "arm" "origin" "1 0 0" }'#10 +
    'entityDef pda_thing { "spawnclass" "idMoveablePDAItem" "joint" "arm" }'#10 +
    'entityDef actor_thing { "spawnclass" "idActor" "model" "test_body" "def_head" "test_head" "head_joint" "arm"' +
    ' "def_attach" "prop_thing" "def_attach2" "pda_thing" }'#10;

  function ParentEntity(const AName, AExtra: AnsiString; const AX: Integer): AnsiString;
  begin
    Result := '{'#10'"classname" "anim_thing"'#10'"name" "' + AName + '"'#10'"origin" "' +
      AnsiString(IntToStr(AX)) + ' 0 100"'#10 + AExtra + '}'#10;
  end;

  function LampEntity(const AName, AParent, AJoint: AnsiString; const AX: Integer): AnsiString;
  begin
    Result := '{'#10'"classname" "lamp_thing"'#10'"name" "' + AName + '"'#10'"origin" "' +
      AnsiString(IntToStr(AX)) + ' 0 90"'#10;
    if Length(AParent) > 0 then
      Result := Result + '"bind" "' + AParent + '"'#10'"bindToJoint" "' + AJoint + '"'#10;
    Result := Result + '}'#10;
  end;

procedure TTestD3GameBind.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameBind.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) +
    ParentEntity('parent1', '', 0) +
    ParentEntity('broken1', '"model" "no_such_model"'#10, 100) +
    ParentEntity('parent2', '"bindanim" "bind"'#10, 200) +
    ParentEntity('parent3', '"bindanim" "nope"'#10, 300) +
    LampEntity('lamp1', 'parent1', 'arm', 10) +
    LampEntity('lamp2', 'parent1', 'no_such_joint', 20) +
    LampEntity('lamp3', 'broken1', 'arm', 110) +
    LampEntity('lamp4', 'parent2', 'arm', 210) +
    LampEntity('lamp5', 'parent3', 'arm', 310) +
    LampEntity('lamp6', '', '', 30) +
    '{'#10'"classname" "actor_thing"'#10'"name" "actor1"'#10'"origin" "0 200 100"'#10'}'#10);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  LSource.Add('def/binds.def', SDefinitions);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
  FFrame := 0;
  // the binds are events of the first frames
  Frames(3);
end;

procedure TTestD3GameBind.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameBind.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameBind.Entity(const AName: AnsiString): TD3Entity;
begin
  Result := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName) + ' ' + FLog.Entries.Text);
end;

function TTestD3GameBind.ArmPosition(const AName: AnsiString): TIdVec3;
var
  LAxis: TIdMat3;
begin
  Result.Zero;
  LAxis := TIdMat3.Identity;
  Assert.IsTrue((Entity(AName) as TD3AnimatedEntity).GetJointWorldTransform(ARM_JOINT, Result, LAxis),
    string(AName));
end;

function TTestD3GameBind.Actor: TD3Actor;
begin
  Result := Entity('actor1') as TD3Actor;
end;

procedure TTestD3GameBind.AssertSameVector(const AExpected, AActual: TIdVec3; const AMessage: string);
begin
  Assert.AreEqual(Double(AExpected.X), Double(AActual.X), TOLERANCE, AMessage + ' x');
  Assert.AreEqual(Double(AExpected.Y), Double(AActual.Y), TOLERANCE, AMessage + ' y');
  Assert.AreEqual(Double(AExpected.Z), Double(AActual.Z), TOLERANCE, AMessage + ' z');
end;

procedure TTestD3GameBind.AssertLogged(const AText: string);
begin
  Assert.IsTrue(FLog.Entries.Text.Contains(AText), FLog.Entries.Text);
end;

procedure TTestD3GameBind.DovrebbeLegareAlGiuntoSenzaSpostareLEntita;
var
  LLamp: TD3Entity;
begin
  LLamp := Entity('lamp1');
  Assert.IsTrue(LLamp.GetBindMaster = Entity('parent1'));
  Assert.AreEqual(ARM_JOINT, LLamp.BindJoint);
  AssertSameVector(TIdVec3.Create(10, 0, 90), LLamp.GetPhysics.GetOrigin, 'lamp1');
end;

procedure TTestD3GameBind.DovrebbeSeguireIlGiunto;
var
  LParent: TD3AnimatedEntity;
  LBefore, LAfter, LStart, LMove: TIdVec3;
begin
  LParent := Entity('parent1') as TD3AnimatedEntity;
  LBefore := ArmPosition('parent1');
  LStart := Entity('lamp1').GetPhysics.GetOrigin;
  // only the joint moves: the origin of the parent stays
  LParent.Animator.SetJointPos(ARM_JOINT, jmWorldOverride, TIdVec3.Create(40, 50, 60));
  Frames(2);
  LAfter := ArmPosition('parent1');
  LMove := LAfter - LBefore;
  Assert.IsTrue(LMove.Length > 1, 'il giunto si e'' mosso');
  AssertSameVector(LStart + LMove, Entity('lamp1').GetPhysics.GetOrigin, 'lamp1');
end;

procedure TTestD3GameBind.DovrebbeAvvisareESeguireIlGenitorePerUnGiuntoMancante;
var
  LLamp: TD3Entity;
begin
  LLamp := Entity('lamp2');
  Assert.IsTrue(LLamp.GetBindMaster = Entity('parent1'));
  Assert.AreEqual(D3_INVALID_JOINT, LLamp.BindJoint);
  AssertLogged('joint ''no_such_joint'' not found on entity ''parent1''');
  Entity('parent1').SetOrigin(TIdVec3.Create(0, 0, 150));
  Frames(2);
  AssertSameVector(TIdVec3.Create(20, 0, 140), LLamp.GetPhysics.GetOrigin, 'lamp2');
end;

procedure TTestD3GameBind.DovrebbeAvvisareESenzaErrorePerUnModelloMancante;
begin
  Assert.IsTrue(Entity('lamp3').GetBindMaster = Entity('broken1'));
  Assert.AreEqual(D3_INVALID_JOINT, Entity('lamp3').BindJoint);
  AssertLogged('joint ''arm'' not found on entity ''broken1''');
end;

procedure TTestD3GameBind.DovrebbePrendereIlPrimoFotogrammaDellAnimazioneDiBind;
var
  LDefault, LPosed: TIdVec3;
begin
  // the cube has a different arm in the base frame and in the first frame of the animation
  LDefault := ArmPosition('parent1') - Entity('parent1').GetPhysics.GetOrigin;
  LPosed := ArmPosition('parent2') - Entity('parent2').GetPhysics.GetOrigin;
  Assert.IsTrue((LPosed - LDefault).Length > TOLERANCE, 'la posa del bind');
  Assert.AreEqual(ARM_JOINT, Entity('lamp4').BindJoint);
  AssertSameVector(TIdVec3.Create(210, 0, 90), Entity('lamp4').GetPhysics.GetOrigin, 'lamp4');
end;

procedure TTestD3GameBind.DovrebbeAvvisarePerUnAnimazioneDiBindMancante;
begin
  Assert.AreEqual(ARM_JOINT, Entity('lamp5').BindJoint);
  AssertLogged('Anim ''nope'' not found for bind on ''lamp5''');
end;

procedure TTestD3GameBind.DovrebbeLegareDalloScript;
var
  LArgs: TDoomScriptEventArgs;
  LLamp: TD3Entity;
begin
  LLamp := Entity('lamp6');
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(Entity('parent1'));
  LArgs[1] := TDoomScriptConvert.StringArg('arm');
  LArgs[2] := TDoomScriptConvert.FloatArg(1);
  Assert.IsTrue(LLamp.ProcessEvent(FComposition.Game.GetEvents.BindToJoint, LArgs), 'bindToJoint');
  Assert.IsTrue(LLamp.GetBindMaster = Entity('parent1'));
  Assert.AreEqual(ARM_JOINT, LLamp.BindJoint);
end;

procedure TTestD3GameBind.DovrebbeSciogliereIlGiuntoConUnbind;
var
  LLamp: TD3Entity;
begin
  LLamp := Entity('lamp1');
  LLamp.Unbind;
  Assert.IsNull(LLamp.GetBindMaster);
  Assert.AreEqual(D3_INVALID_JOINT, LLamp.BindJoint);
end;

procedure TTestD3GameBind.DovrebbeGenerareLaTestaELegarlaAlGiunto;
var
  LHead: TD3AFAttachment;
begin
  LHead := Actor.GetHead;
  Assert.IsNotNull(LHead, FLog.Entries.Text);
  Assert.AreEqual('actor1_head', string(LHead.GetName));
  Assert.IsTrue(LHead.GetBindMaster = Actor);
  Assert.AreEqual(ARM_JOINT, LHead.BindJoint);
  Assert.IsTrue(LHead.GetBody = Actor);
  Assert.IsTrue(LHead.TakeDamage);
  Assert.IsNotNull(LHead.Animator.ModelDef);
  AssertSameVector(ArmPosition('actor1'), LHead.GetPhysics.GetOrigin, 'testa');
end;

procedure TTestD3GameBind.DovrebbeFarSeguireTestaEAllegatoAllAttore;
var
  LHead, LProp, LMove: TIdVec3;
begin
  LHead := Actor.GetHead.GetPhysics.GetOrigin;
  LProp := Actor.GetAttachment(0).GetPhysics.GetOrigin;
  LMove := TIdVec3.Create(5, 6, 7);
  Actor.SetOrigin(Actor.GetPhysics.GetOrigin + LMove);
  Frames(2);
  AssertSameVector(LHead + LMove, Actor.GetHead.GetPhysics.GetOrigin, 'testa');
  AssertSameVector(LProp + LMove, Actor.GetAttachment(0).GetPhysics.GetOrigin, 'allegato');
end;

procedure TTestD3GameBind.DovrebbeGenerareLAllegatoNonRaccoglibile;
var
  LProp: TD3Entity;
begin
  Assert.AreEqual(2, Actor.NumAttachments, FLog.Entries.Text);
  LProp := Actor.GetAttachment(0);
  Assert.IsNotNull(LProp);
  Assert.AreEqual('1', string(LProp.SpawnArgs.GetString('no_touch')));
  Assert.AreEqual('0', string(LProp.SpawnArgs.GetString('dropToFloor')));
  Assert.IsTrue(LProp.GetBindMaster = Actor);
  Assert.AreEqual(ARM_JOINT, LProp.BindJoint);
end;

procedure TTestD3GameBind.DovrebbeGenerareLAllegatoPdaMobileLegatoAlGiunto;
var
  LPda: TD3Entity;
begin
  // idMoveablePDAItem is ported: the attachment is spawned and bound to the joint (the def has no model: a warning)
  LPda := Actor.GetAttachment(1);
  Assert.IsNotNull(LPda, FLog.Entries.Text);
  Assert.IsTrue(LPda.GetBindMaster = Actor);
  Assert.AreEqual(ARM_JOINT, LPda.BindJoint);
end;

procedure TTestD3GameBind.DovrebbeNascondereLaTestaConLAttore;
begin
  Actor.Hide;
  Assert.IsTrue(Actor.GetHead.IsHidden);
  Assert.IsTrue(Actor.GetAttachment(0).IsHidden);
  Actor.Show;
  Assert.IsFalse(Actor.GetHead.IsHidden);
  Assert.IsFalse(Actor.GetAttachment(0).IsHidden);
end;

procedure TTestD3GameBind.DovrebbeRimuovereTestaEAllegatiConLAttore;
var
  LPropName: AnsiString;
begin
  LPropName := Actor.GetAttachment(0).GetName;
  Assert.IsTrue(FComposition.Game.RemoveEntity(Actor.EntityNumber));
  Frames(2);
  Assert.IsNull(FComposition.Game.FindEntity('actor1_head'));
  Assert.IsNull(FComposition.Game.FindEntity(LPropName));
end;

end.
