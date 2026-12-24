{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the articulated figures that }
{  idPush moves, on a game that loads synthetic maps                           }
{                                                                              }
{  The corpse of an idAI (the figure test_figure as ragdoll, on the cube       }
{  model) at rest on the floor: a door that opens pushes it, against a wall    }
{  it blocks the door, which goes back; without impact the door goes through   }
{  it; an active figure with "gib" is the one idPush gibs. The expected        }
{  values are worked out from the source (no oracle of the whole game).        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PushedFigures;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.Door, DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePushedFigures = class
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
    function Door(const AName: AnsiString): TD3Door;
    procedure KillAndRest(const AName: AnsiString);
  public
    /// <summary>Loads the map with the corpses, the doors and the wall</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The door that opens pushes the corpse at rest in its way and gets to its open position</summary>
    [Test]
    procedure LaPortaDovrebbeSpingereIlCadavere;
    /// <summary>The corpse pushed against a wall blocks the door, which goes back; the corpse is not in the wall</summary>
    [Test]
    procedure IlCadavereControIlMuroDovrebbeBloccareLaPorta;
    /// <summary>A figure without impact is not pushable: the door goes through it</summary>
    [Test]
    procedure LaPortaNonDovrebbeSpingereUnaFiguraSenzaImpatto;
    /// <summary>
    ///   IsActiveGibbingFigure: an actor with <c>gib</c> whose figure is started; not while it lives, not without the
    ///   key, not without a figure
    /// </summary>
    [Test]
    procedure DovrebbeRiconoscereLaFiguraAttivaCheSiFaAPezzi;
    /// <summary>
    ///   A corpse at rest on a lift stands on it (IsGroundClipModel of its contacts) and is carried up with it: the
    ///   branch of idPush for the entities that stand on the pusher
    /// </summary>
    [Test]
    procedure LAscensoreDovrebbePortareSuIlCadavere;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.MoverBinary, DelphiDoom.D3Game.Push.Intf, DelphiDoom.D3Game.PushWorld,
  DelphiDoom.D3Game.Physics.AF, DelphiDoom.Collision.Types, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData;

const
  // 10 s at 16 ms a frame: the corpse falls 40 units and comes to rest well before
  REST_FRAMES = 625;
  // a second and a half: the door gets to pos2
  FRAMES_TO_OPEN = 100;
  // the door moves along +x by about 130 units; its front face ends at x = -48 + 8 + 130
  PUSHED_X = 80.0;
  // the face of the wall in front of the second corpse
  WALL_X = 40.0;
  // the boxes of the figure are 8 units
  HALF = 4.0;
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim af_pose models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_ragdoll { "spawnclass" "idAI" "model" "test_cube" "ragdoll" "test_figure" "health" "100" }'#10 +
    'entityDef ai_gib { "inherit" "ai_ragdoll" "gib" "1" }'#10 +
    'entityDef ai_plain { "spawnclass" "idAI" "model" "test_cube" "health" "100" "gib" "1" }'#10 +
    'entityDef damage_test { "damage" "40" }'#10;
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
  SDoorKeys = '"angle" "0"'#10'"lip" "-112"'#10'"time" "1"'#10'"no_touch" "1"'#10'"wait" "-1"'#10;
  // a door that moves up (angle -1) by its height (16) less the lip: a lift of about 64 units in a second
  SLiftKeys = '"angle" "-1"'#10'"lip" "-48"'#10'"time" "1"'#10'"no_touch" "1"'#10'"wait" "-1"'#10;
  // the top of the lift at rest and how far it rises: the height of its box plus the lip, less the epsilons
  LIFT_TOP = 16.0;
  LIFT_RISE = 64.0;

function BoxBrush(const AHalfX, AHalfY, AHalfZ: Integer): AnsiString;

  function Side(const ANormal: AnsiString; const ADistance: Integer): AnsiString;
  begin
    Result := '( ' + ANormal + ' ' + AnsiString(IntToStr(-ADistance)) +
      ' ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10;
  end;

begin
  // the planes of the brush of an entity are relative to its origin
  Result := '{'#10'brushDef3'#10'{'#10 + Side('1 0 0', AHalfX) + Side('-1 0 0', AHalfX) + Side('0 1 0', AHalfY) +
    Side('0 -1 0', AHalfY) + Side('0 0 1', AHalfZ) + Side('0 0 -1', AHalfZ) + '}'#10'}'#10;
end;

function EntityText(const AClassName, AName, AOrigin, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClassName + '"'#10'"name" "' + AName + '"'#10'"origin" "' + AOrigin + '"'#10 +
    AKeys + '}'#10;
end;

function DoorText(const AName, AOrigin: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "func_door"'#10'"name" "' + AName + '"'#10'"model" "' + AName + '"'#10'"origin" "' +
    AOrigin + '"'#10 + SDoorKeys + BoxBrush(8, 32, 32) + '}'#10;
end;

procedure TTestD3GamePushedFigures.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GamePushedFigures.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
  LEntities: AnsiString;
begin
  LEntities := EntityText('ai_ragdoll', 'dead1', '0 200 40', '') + DoorText('pfdoor1', '-48 200 33') +
    EntityText('ai_ragdoll', 'dead2', '0 400 40', '') + DoorText('pfdoor2', '-48 400 33') +
    // the wall is a door that never opens: TD3SyntheticData.DECLS has no entityDef for func_static (the map rig has
    // one), so a func_static here is not an idStaticEntity in the clip
    '{'#10'"classname" "func_door"'#10'"name" "pfwall1"'#10'"model" "pfwall1"'#10'"wait" "-1"'#10'"origin" "' +
    AnsiString(Format('%.0f 400 64', [WALL_X + 8])) + '"'#10 + BoxBrush(8, 64, 64) + '}'#10 +
    EntityText('ai_ragdoll', 'dead3', '0 -300 40', '') + DoorText('pfdoor3', '-48 -300 33') +
    EntityText('ai_ragdoll', 'dead4', '250 200 40', '') +
    '{'#10'"classname" "func_door"'#10'"name" "pflift1"'#10'"model" "pflift1"'#10'"origin" "250 200 8"'#10 +
    SLiftKeys + BoxBrush(32, 32, 8) + '}'#10 +
    EntityText('ai_gib', 'gib1', '400 200 40', '') + EntityText('ai_ragdoll', 'nogib1', '400 400 40', '') +
    EntityText('ai_plain', 'plain1', '400 -300 40', '');
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + LEntities);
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

procedure TTestD3GamePushedFigures.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GamePushedFigures.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GamePushedFigures.AI(const AName: AnsiString): TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' ' + FLog.Entries.Text);
  Result := LEntity as TD3AI;
end;

function TTestD3GamePushedFigures.Door(const AName: AnsiString): TD3Door;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsTrue(LEntity is TD3Door, string(AName) + ' ' + FLog.Entries.Text);
  Result := TD3Door(LEntity);
end;

procedure TTestD3GamePushedFigures.KillAndRest(const AName: AnsiString);
var
  LDead: TD3AI;
begin
  LDead := AI(AName);
  // the pain puts the figure to rest first: started from there it falls
  LDead.Damage('damage_test', 1.0);
  LDead.Damage('damage_test', 2.0);
  Assert.IsTrue(LDead.Ragdoll.IsActive, 'the figure moves the entity');
  Frames(REST_FRAMES);
  Assert.IsTrue(LDead.Ragdoll.Physics.IsAtRest, 'at rest');
  Assert.AreEqual(HALF + 1.0, Double(LDead.Ragdoll.Physics.GetBody(0).WorldOrigin.Z), 1.5, 'on the floor');
end;

procedure TTestD3GamePushedFigures.LaPortaDovrebbeSpingereIlCadavere;
var
  LDead: TD3AI;
  LBase: TIdVec3;
begin
  KillAndRest('dead1');
  LDead := AI('dead1');
  Door('pfdoor1').Open;
  Frames(FRAMES_TO_OPEN);
  Assert.IsTrue(Door('pfdoor1').MoverState = msPos2, 'the door is open');
  Assert.IsFalse(Door('pfdoor1').IsBlocked, 'not blocked');
  LBase := LDead.Ragdoll.Physics.GetBody(0).WorldOrigin;
  Assert.IsTrue(LBase.X > PUSHED_X, Format('the corpse was pushed to x %.2f', [LBase.X]));
  Assert.AreEqual(200.0, Double(LBase.Y), 8.0);
end;

procedure TTestD3GamePushedFigures.IlCadavereControIlMuroDovrebbeBloccareLaPorta;
var
  LDead: TD3AI;
  LIndex: Integer;
  LBlocked: Boolean;
  LBody: Integer;
  LX: Single;
  LTrace: TCollisionTrace;
begin
  KillAndRest('dead2');
  LDead := AI('dead2');
  // idPhysics_AF::ClipTranslation against everything: the wall is in the way of the figure
  LTrace := Default(TCollisionTrace);
  (LDead.Ragdoll.Physics as ID3PushBody).ClipTranslation(LTrace, TIdVec3.Create(80, 0, 0), nil);
  Assert.IsTrue(LTrace.Fraction < 1.0, Format('the wall is in the way (fraction %.3f)', [LTrace.Fraction]));
  Assert.AreEqual(Door('pfwall1').EntityNumber, LTrace.C.EntityNum, 'the wall');
  Door('pfdoor2').Open;
  LBlocked := False;
  for LIndex := 1 to FRAMES_TO_OPEN do
  begin
    Frames(1);
    if Door('pfdoor2').IsBlocked then
      LBlocked := True;
  end;
  Assert.IsTrue(LBlocked, Format('the door was blocked by the corpse (the corpse at x %.2f, the door at x %.2f)',
    [LDead.Ragdoll.Physics.GetBody(0).WorldOrigin.X, Door('pfdoor2').GetPhysics.GetOrigin.X]));
  Assert.IsTrue(Door('pfdoor2').MoverState in [ms2To1, msPos1], 'the door went back');
  for LBody := 0 to LDead.Ragdoll.Physics.GetNumBodies - 1 do
  begin
    LX := LDead.Ragdoll.Physics.GetBody(LBody).WorldOrigin.X;
    Assert.IsTrue(LX <= WALL_X - HALF + 0.5, Format('body %d at x %.2f, not in the wall', [LBody, LX]));
  end;
end;

procedure TTestD3GamePushedFigures.LaPortaNonDovrebbeSpingereUnaFiguraSenzaImpatto;
var
  LDead: TD3AI;
  LBefore: TIdVec3;
begin
  KillAndRest('dead3');
  LDead := AI('dead3');
  LDead.Ragdoll.Physics.DisableImpact;
  Assert.IsFalse(LDead.Ragdoll.Physics.IsPushable, 'not pushable');
  LBefore := LDead.Ragdoll.Physics.GetBody(0).WorldOrigin;
  Door('pfdoor3').Open;
  Frames(FRAMES_TO_OPEN);
  Assert.IsTrue(Door('pfdoor3').MoverState = msPos2, 'the door is open');
  Assert.AreEqual(Double(LBefore.X), Double(LDead.Ragdoll.Physics.GetBody(0).WorldOrigin.X), 0.01, 'not pushed');
end;

procedure TTestD3GamePushedFigures.DovrebbeRiconoscereLaFiguraAttivaCheSiFaAPezzi;
var
  LWorld: ID3PushWorld;
begin
  LWorld := TD3GamePushWorld.Create(FComposition.Game, FComposition.Game);
  Assert.IsFalse(LWorld.IsActiveGibbingFigure(AI('gib1')), 'alive: the figure is not started');
  AI('gib1').Damage('damage_test', 3.0);
  AI('nogib1').Damage('damage_test', 3.0);
  AI('plain1').Damage('damage_test', 3.0);
  Assert.IsTrue(AI('gib1').Ragdoll.IsActive, 'dead: the figure is started');
  Assert.IsTrue(LWorld.IsActiveGibbingFigure(AI('gib1')), 'an active figure with gib');
  Assert.IsFalse(LWorld.IsActiveGibbingFigure(AI('nogib1')), 'no gib');
  Assert.IsFalse(LWorld.IsActiveGibbingFigure(AI('plain1')), 'no figure');
  Assert.IsTrue(LWorld.GetBody(AI('gib1')) = (AI('gib1').Ragdoll.Physics as ID3PushBody),
    'the figure is pushed by itself');
end;

procedure TTestD3GamePushedFigures.LAscensoreDovrebbePortareSuIlCadavere;
var
  LDead: TD3AI;
  LBody: ID3PushBody;
  LBefore: Single;
  LIndex: Integer;
  LBlocked: Boolean;
begin
  LDead := AI('dead4');
  LDead.Damage('damage_test', 1.0);
  LDead.Damage('damage_test', 2.0);
  Frames(REST_FRAMES);
  Assert.IsTrue(LDead.Ragdoll.Physics.IsAtRest, 'at rest');
  LBefore := LDead.Ragdoll.Physics.GetBody(0).WorldOrigin.Z;
  Assert.AreEqual(LIFT_TOP + HALF + 1.0, Double(LBefore), 1.5, 'on the lift');
  LBody := LDead.Ragdoll.Physics as ID3PushBody;
  Assert.IsTrue(LBody.IsGroundClipModel(Door('pflift1').EntityNumber, 0), 'the lift is under the corpse');
  Assert.IsTrue(LBody.IsGroundEntity(Door('pflift1').EntityNumber), 'the lift is the ground');
  LBody := nil;
  Door('pflift1').Open;
  LBlocked := False;
  for LIndex := 1 to FRAMES_TO_OPEN do
  begin
    Frames(1);
    if Door('pflift1').IsBlocked then
      LBlocked := True;
  end;
  Assert.IsTrue(Door('pflift1').MoverState = msPos2, 'the lift is up');
  Assert.IsFalse(LBlocked, 'the corpse did not block the lift');
  Assert.AreEqual(Double(LBefore + LIFT_RISE), Double(LDead.Ragdoll.Physics.GetBody(0).WorldOrigin.Z), 3.0,
    Format('carried up (from %.2f to %.2f)', [LBefore, LDead.Ragdoll.Physics.GetBody(0).WorldOrigin.Z]));
  Assert.AreEqual(250.0, Double(LDead.Ragdoll.Physics.GetBody(0).WorldOrigin.X), 8.0, 'still on the lift');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePushedFigures);

end.
