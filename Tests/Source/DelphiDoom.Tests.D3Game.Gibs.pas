{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the gibs of the figures      }
{                                                                              }
{  idAFEntity_Gibbable::Gib, SpawnGibs, Event_Gib, idActor::Gib and            }
{  idAFEntity_Base::DropAFs on a game that loads a synthetic map: an idAI with }
{  "gib" killed under -20 drops its gib figure and its gib item, which are     }
{  blown away and removed 4 s later with it; a second gib in the same frame    }
{  waits for GIB_DELAY; gibNonSolid leaves nothing solid; the event gib that   }
{  idPush sends gibs a corpse that blocks a door. The expected values are      }
{  worked out from the source (no oracle of the whole game).                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Gibs;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AI, DelphiDoom.D3Game.Door, DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameGibs = class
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
    function CountOfClass(const AClassName: AnsiString): Integer;
    function FirstOfClass(const AClassName: AnsiString): TD3Entity;
  public
    /// <summary>Loads the map with the actors that gib</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   Killed under -20 by a damage with <c>gib</c>, an actor with <c>gib</c> drops its gib figure (where it is) and
    ///   its gib item, blown away as corpses; 4 s later they and the actor are gone
    /// </summary>
    [Test]
    procedure LaMorteSottoMenoVentiDovrebbeFareAPezziIlMostro;
    /// <summary>A second gib before GIB_DELAY spawns no gibs and the actor is not gibbed, but it goes all the same</summary>
    [Test]
    procedure IlSecondoGibNelloStessoFotogrammaDovrebbeAspettare;
    /// <summary>With <c>gibNonSolid</c> the figure and the gibs touch nothing and are at rest</summary>
    [Test]
    procedure IlGibNonSolidoNonDovrebbeLasciareNullaDiSolido;
    /// <summary>A damage that leaves the actor above -20, or a damage without <c>gib</c>, does not gib</summary>
    [Test]
    procedure NonDovrebbeFareAPezziSopraMenoVentiOSenzaGib;
    /// <summary>
    ///   The event <c>gib</c> of idPush (EV_Gib, "damage_Gib") gibs the corpse that blocks a door against a wall;
    ///   4 s later the corpse is gone and the door opens
    /// </summary>
    [Test]
    procedure IlCadavereCheBloccaLaPortaDovrebbeAndareAPezzi;
    /// <summary>
    ///   Three copies of the same figure in the same place (the corpse and its two pieces) have edges that coincide:
    ///   with the floating point exceptions masked, as the program runs, the game goes on like the original
    /// </summary>
    [Test]
    procedure TreFigureUgualiNelloStessoPuntoDovrebberoProseguireComeIlCpp;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.MoverBinary,
  DelphiDoom.D3Game.AFEntity.Gibbable, DelphiDoom.D3Game.AFEntity.Generic, DelphiDoom.D3Game.Physics.AF,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.D3Backend.FloatMask,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  // 10 s at 16 ms a frame: the corpse falls 40 units and comes to rest well before
  REST_FRAMES = 625;
  // 4 s and a little more: the gibs and the gibbed entity are removed (EV_Remove, EV_Gibbed)
  REMOVE_FRAMES = 260;
  // a second and a half: the door gets to pos2
  FRAMES_TO_OPEN = 100;
  WALL_X = 40.0;
  SGibFigureClass = 'af_gib_test';
  SGibItemClass = 'item_gib_test';
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim af_pose models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_ragdoll { "spawnclass" "idAI" "model" "test_cube" "ragdoll" "test_figure" "health" "100" }'#10 +
    'entityDef ai_gib { "inherit" "ai_ragdoll" "gib" "1" "def_dropgibAF1" "' + SGibFigureClass + '" ' +
    '"def_dropgibItem1" "' + SGibItemClass + '" "dropgibItem1Joint" "arm" "dropgibItem1Offset" "0 0 16" }'#10 +
    'entityDef ai_gibsame { "inherit" "ai_ragdoll" "gib" "1" "def_dropgibAF1" "af_same" ' +
    '"def_dropgibItem1" "af_same" "dropgibItem1Joint" "arm" "dropgibItem1Offset" "0 0 16" }'#10 +
    'entityDef af_same { "spawnclass" "idAFEntity_Generic" "model" "test_cube" ' +
    '"articulatedFigure" "test_figure" }'#10 +
    'entityDef ' + SGibFigureClass + ' { "spawnclass" "idAFEntity_Generic" "model" "test_cube" ' +
    '"articulatedFigure" "test_gib" }'#10 +
    'entityDef ' + SGibItemClass + ' { "spawnclass" "idAFEntity_Generic" "model" "test_cube" ' +
    '"articulatedFigure" "test_gib" }'#10 +
    'entityDef damage_gib { "damage" "200" "gib" "1" }'#10 +
    'entityDef damage_gibnonsolid { "damage" "200" "gib" "1" "gibNonSolid" "1" }'#10 +
    'entityDef damage_nogib { "damage" "200" }'#10 +
    'entityDef damage_small { "damage" "110" "gib" "1" }'#10 +
    'entityDef damage_test { "damage" "40" }'#10 +
    'entityDef damage_Gib { "damage" "0" }'#10;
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
  // the gib pieces: one small box. Three copies of test_figure in the same place (ai_gibsame) have edges that
  // coincide: the translation of the collision library then does an invalid operation, which the program masks
  SGibFigure =
    'articulatedFigure test_gib {'#10 +
    'settings { model "test_cube" }'#10 +
    'body "base" { joint "origin" mod orientation model box( ( -2, -2, -2 ), ( 2, 2, 2 ) ) origin ( 0, 0, 0 ) ' +
    'density 0.5 containedJoints "origin arm" }'#10 +
    '}'#10;
  SDoorKeys = '"angle" "0"'#10'"lip" "-112"'#10'"time" "1"'#10'"no_touch" "1"'#10'"wait" "-1"'#10;

function BoxBrush(const AHalfX, AHalfY, AHalfZ: Integer): AnsiString;

  function Side(const ANormal: AnsiString; const ADistance: Integer): AnsiString;
  begin
    Result := '( ' + ANormal + ' ' + AnsiString(IntToStr(-ADistance)) +
      ' ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10;
  end;

begin
  Result := '{'#10'brushDef3'#10'{'#10 + Side('1 0 0', AHalfX) + Side('-1 0 0', AHalfX) + Side('0 1 0', AHalfY) +
    Side('0 -1 0', AHalfY) + Side('0 0 1', AHalfZ) + Side('0 0 -1', AHalfZ) + '}'#10'}'#10;
end;

function EntityText(const AClassName, AName, AOrigin: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClassName + '"'#10'"name" "' + AName + '"'#10'"origin" "' + AOrigin + '"'#10 +
    '}'#10;
end;

function DoorText(const AName, AOrigin: AnsiString; const AHalfX, AHalfY, AHalfZ: Integer): AnsiString;
begin
  Result := '{'#10'"classname" "func_door"'#10'"name" "' + AName + '"'#10'"model" "' + AName + '"'#10'"origin" "' +
    AOrigin + '"'#10 + SDoorKeys + BoxBrush(AHalfX, AHalfY, AHalfZ) + '}'#10;
end;

procedure TTestD3GameGibs.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameGibs.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
  LEntities: AnsiString;
begin
  // the wall is a door that never opens (SyntheticData.DECLS has no entityDef for func_static)
  LEntities := EntityText('ai_gib', 'gib1', '0 -200 40') + EntityText('ai_gib', 'gib2', '200 -200 40') +
    EntityText('ai_gib', 'gib3', '-200 -200 40') + EntityText('ai_gib', 'gib4', '0 -400 40') +
    EntityText('ai_ragdoll', 'plain1', '200 -400 40') + EntityText('ai_gibsame', 'same1', '0 200 40') +
    EntityText('ai_gib', 'blocker1', '0 400 40') + DoorText('gbdoor1', '-48 400 33', 8, 32, 32) +
    DoorText('gbwall1', AnsiString(Format('%.0f 400 64', [WALL_X + 8])), 8, 64, 64);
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
  LSource.Add('af/test_gib.af', SGibFigure);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
  FFrame := 0;
  Frames(3);
end;

procedure TTestD3GameGibs.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameGibs.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameGibs.AI(const AName: AnsiString): TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' ' + FLog.Entries.Text);
  Result := LEntity as TD3AI;
end;

function TTestD3GameGibs.Door(const AName: AnsiString): TD3Door;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsTrue(LEntity is TD3Door, string(AName));
  Result := TD3Door(LEntity);
end;

function TTestD3GameGibs.CountOfClass(const AClassName: AnsiString): Integer;
var
  LNumber: Integer;
  LEntity: TD3Entity;
begin
  Result := 0;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FComposition.Game.GetEntityByNumber(LNumber);
    if Assigned(LEntity) and (LEntity.SpawnArgs.GetString('classname') = AClassName) then
      Inc(Result);
  end;
end;

function TTestD3GameGibs.FirstOfClass(const AClassName: AnsiString): TD3Entity;
var
  LNumber: Integer;
begin
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    Result := FComposition.Game.GetEntityByNumber(LNumber);
    if Assigned(Result) and (Result.SpawnArgs.GetString('classname') = AClassName) then
      Exit;
  end;
  Result := nil;
end;

procedure TTestD3GameGibs.LaMorteSottoMenoVentiDovrebbeFareAPezziIlMostro;
var
  LActor: TD3AI;
  LFigure, LItem: TD3Entity;
  LOrigin: TIdVec3;
begin
  LActor := AI('gib1');
  Assert.AreEqual(0, CountOfClass(SGibFigureClass), 'no gib before');
  LActor.Damage('damage_gib', 1.0);
  Assert.IsTrue(LActor.Health < -20, 'under -20');
  Assert.IsTrue(LActor.Gibbed, 'gibbed ' + FLog.Entries.Text);
  Assert.AreEqual(1, CountOfClass(SGibFigureClass), 'the gib figure');
  Assert.AreEqual(1, CountOfClass(SGibItemClass), 'the gib item');
  LOrigin := LActor.GetPhysics.GetOrigin;
  LFigure := FirstOfClass(SGibFigureClass);
  LItem := FirstOfClass(SGibItemClass);
  // DropAFs: the figure where the entity is
  Assert.AreEqual(Double(LOrigin.X), Double(LFigure.GetPhysics.GetOrigin.X), 0.01, 'figure x');
  Assert.AreEqual(Double(LOrigin.Y), Double(LFigure.GetPhysics.GetOrigin.Y), 0.01, 'figure y');
  // blown away as corpses that collide with the solid
  Assert.AreEqual(CONTENTS_CORPSE, LFigure.GetPhysics.GetContents, 'the figure is a corpse');
  Assert.AreEqual(CONTENTS_CORPSE, LItem.GetPhysics.GetContents, 'the item is a corpse');
  Assert.AreEqual(CONTENTS_CORPSE, LActor.GetPhysics.GetContents, 'the gibbed figure is a corpse');
  Assert.IsTrue(TD3AFEntityGeneric(LFigure).IsActiveAF, 'the gib figure moves');
  // blown away from the center: the item, at the arm 16 units up, goes up and away along the arm
  Assert.IsTrue(TD3PhysicsAF(LItem.GetPhysics as TObject).GetBody(0).LinearVelocity.Length > 1.0,
    'the gib item is blown away');
  Frames(REMOVE_FRAMES);
  Assert.AreEqual(0, CountOfClass(SGibFigureClass), 'the gib figure went');
  Assert.AreEqual(0, CountOfClass(SGibItemClass), 'the gib item went');
  Assert.IsNull(FComposition.Game.FindEntity('gib1'), 'the actor went');
end;

procedure TTestD3GameGibs.IlSecondoGibNelloStessoFotogrammaDovrebbeAspettare;
begin
  AI('gib1').Damage('damage_gib', 1.0);
  AI('gib2').Damage('damage_gib', 1.0);
  Assert.IsTrue(AI('gib1').Gibbed, 'the first');
  Assert.IsFalse(AI('gib2').Gibbed, 'the second waits for GIB_DELAY');
  Assert.AreEqual(1, CountOfClass(SGibFigureClass), 'only the gibs of the first');
  Frames(REMOVE_FRAMES);
  Assert.IsNull(FComposition.Game.FindEntity('gib2'), 'the second went all the same');
end;

procedure TTestD3GameGibs.IlGibNonSolidoNonDovrebbeLasciareNullaDiSolido;
var
  LActor: TD3AI;
  LFigure: TD3Entity;
begin
  LActor := AI('gib3');
  LActor.Damage('damage_gibnonsolid', 1.0);
  Assert.IsTrue(LActor.Gibbed, 'gibbed');
  Assert.AreEqual(0, LActor.GetPhysics.GetContents, 'the figure touches nothing');
  Assert.IsTrue(LActor.GetPhysics.IsAtRest, 'at rest');
  LFigure := FirstOfClass(SGibFigureClass);
  Assert.IsNotNull(LFigure, 'the gib figure');
  Assert.AreEqual(0, LFigure.GetPhysics.GetContents, 'the gib touches nothing');
  Assert.IsTrue(LFigure.GetPhysics.IsAtRest, 'the gib at rest');
end;

procedure TTestD3GameGibs.NonDovrebbeFareAPezziSopraMenoVentiOSenzaGib;
begin
  // 110 of 100: -10, above -20
  AI('gib4').Damage('damage_small', 1.0);
  Assert.IsTrue(AI('gib4').Health <= 0, 'dead');
  Assert.IsFalse(AI('gib4').Gibbed, 'above -20');
  // under -20 but the damage has no gib
  AI('gib1').Damage('damage_nogib', 1.0);
  Assert.IsFalse(AI('gib1').Gibbed, 'no gib in the damage');
  // under -20, a damage with gib, an actor without gib
  AI('plain1').Damage('damage_gib', 1.0);
  Assert.IsFalse(AI('plain1').Gibbed, 'no gib in the actor');
  Assert.AreEqual(0, CountOfClass(SGibFigureClass), 'no gibs');
end;

procedure TTestD3GameGibs.TreFigureUgualiNelloStessoPuntoDovrebberoProseguireComeIlCpp;
var
  LActor: TD3AI;
  LFloatMask: TD3FloatMask;
begin
  // as the composition root of the program (TD3Engine): without it this is an invalid operation
  LFloatMask := TD3FloatMask.Create;
  try
    LActor := AI('same1');
    LActor.Damage('damage_gib', 1.0);
    Assert.IsTrue(LActor.Gibbed, 'gibbed ' + FLog.Entries.Text);
    Assert.AreEqual(2, CountOfClass('af_same'), 'the two pieces');
    Frames(REMOVE_FRAMES);
    Assert.AreEqual(0, CountOfClass('af_same'), 'the pieces went');
  finally
    LFloatMask.Free;
  end;
end;

procedure TTestD3GameGibs.IlCadavereCheBloccaLaPortaDovrebbeAndareAPezzi;
var
  LBlocker: TD3AI;
  LIndex: Integer;
  LBlocked: Boolean;
begin
  LBlocker := AI('blocker1');
  // the pain puts the figure to rest first: started from there it falls and rests on the floor
  LBlocker.Damage('damage_test', 1.0);
  LBlocker.Damage('damage_test', 2.0);
  Frames(REST_FRAMES);
  Assert.IsTrue(LBlocker.Ragdoll.Physics.IsAtRest, 'at rest');
  Door('gbdoor1').Open;
  LBlocked := False;
  for LIndex := 1 to FRAMES_TO_OPEN do
  begin
    Frames(1);
    if Door('gbdoor1').IsBlocked then
      LBlocked := True;
    if LBlocker.Gibbed then
      Break;
  end;
  Assert.IsTrue(LBlocked, 'the corpse blocked the door');
  Assert.IsTrue(LBlocker.Gibbed, 'EV_Gib of idPush gibbed the corpse ' + FLog.Entries.Text);
  Frames(REMOVE_FRAMES);
  Assert.IsNull(FComposition.Game.FindEntity('blocker1'), 'the corpse went');
  Door('gbdoor1').Open;
  Frames(FRAMES_TO_OPEN * 2);
  Assert.IsTrue(Door('gbdoor1').MoverState = msPos2, 'the door is open');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameGibs);

end.
