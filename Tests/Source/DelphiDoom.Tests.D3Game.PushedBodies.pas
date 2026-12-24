{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - what idPush moves besides    }
{  the player, on a game that loads synthetic maps                             }
{                                                                              }
{  A door that opens pushes a moveable and the body of a monster in its way;   }
{  pushed against a wall the monster blocks the door, which goes back and      }
{  tells its companion door; a blocked func_mover hurts what blocks it; a      }
{  projectile that blocks a push explodes and a moveable item with "gib"       }
{  gibs.                                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PushedBodies;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Door, DelphiDoom.D3Game.Physics.Monster,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePushedBodies = class
  strict private
    FRig: TD3MapRig;
    FWalker: TD3PhysicsMonster;
    class function BoxBrush(const AHalfX, AHalfY, AHalfZ: Integer): AnsiString; static;
    class function DoorText(const AName, AOrigin, AKeys: AnsiString; const AHalfZ: Integer): AnsiString; static;
    class function PointText(const AClassName, AName, AOrigin, AKeys: AnsiString): AnsiString; static;
    function BoxModelFile: AnsiString;
    procedure Load(const AEntities: AnsiString);
    function Door(const AName: AnsiString): TD3Door;
    function Find(const AName: AnsiString): TD3Entity;
    procedure GiveWalkerMonsterPhysics(const AName: AnsiString);
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The door that opens pushes the moveable at rest in its way and gets to its open position</summary>
    [Test]
    procedure LaPortaDovrebbeSpingereUnMoveable;
    /// <summary>A moveable without impact (<c>notPushable</c>) is not pushed: the door goes through it</summary>
    [Test]
    procedure LaPortaNonDovrebbeSpingereUnMoveableNonSpingibile;
    /// <summary>The door that opens pushes the body of a monster in its way</summary>
    [Test]
    procedure LaPortaDovrebbeSpingereIlCorpoDiUnMostro;
    /// <summary>
    ///   The monster pushed against the wall blocks the door: the door goes back, the monster stays where it was
    ///   pushed to, and the companion door is told (blocked, it opens)
    /// </summary>
    [Test]
    procedure IlMostroControIlMuroDovrebbeBloccareLaPortaEAvvisareLaCompagna;
    /// <summary>The <c>damage</c> of a func_mover hurts the entity that blocks it (<c>damage_moverCrush</c>)</summary>
    [Test]
    procedure IlMoverBloccatoDovrebbeDanneggiareChiLoBlocca;
    /// <summary>A func_mover with no <c>damage</c> hurts nobody</summary>
    [Test]
    procedure IlMoverSenzaDannoNonDovrebbeDanneggiare;
    /// <summary>A projectile that blocks a push explodes (EV_Explode)</summary>
    [Test]
    procedure IlProiettileCheBloccaDovrebbeEsplodere;
    /// <summary>A moveable item with <c>gib</c> that blocks a push gibs (EV_Gib) and goes</summary>
    [Test]
    procedure LOggettoMobileConGibDovrebbeAndarsene;
    /// <summary>
    ///   The gib of a moveable item with <c>smoke_gib</c> draws the number of EmitSmoke (the puff is not emitted);
    ///   without the key it draws nothing
    /// </summary>
    [Test]
    procedure IlGibConFumoDovrebbeEstrarreUnNumero;
    [Test]
    procedure LaPortaNascostaDovrebbeNascondereEPoiMostrareLaCompagna;
    /// <summary>
    ///   idDoor::SetAASAreaState (Mover.cpp): a locked or untouchable door closes its AAS areas from the spawn
    ///   (Event_ClosePortal, Lock); unlocking or hiding it opens them; Show closes them again with the lock of the
    ///   door; a lock on a hidden door does not close them
    /// </summary>
    [Test]
    procedure LaPortaDovrebbeChiudereEAprireLeSueAreeAas;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types,
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.TraceModel, DelphiDoom.Collision.Types,
  DelphiDoom.Collision.Model, DelphiDoom.Collision.Builder, DelphiDoom.Collision.Factory,
  DelphiDoom.Collision.CmFile.Writer, DelphiDoom.MapFile.Intf, DelphiDoom.MapFile.Map, DelphiDoom.MapFile.Factory,
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.MoverBinary, DelphiDoom.D3Game.Mover, DelphiDoom.D3Game.Moveable,
  DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.Push.Intf, DelphiDoom.D3Game.PushWorld;

const
  SMapName = 'pb';
  SNoScript = 'void main() {}'#10;
  SModel: AnsiString = 'models/box.lwo';
  SModelFile: AnsiString = 'models/box.cm';
  // the door moves along +x by its size (16, plus the clip epsilons) less the lip: about 130 units in a second
  SDoorKeys = '"angle" "0"'#10'"lip" "-112"'#10'"time" "1"'#10'"no_touch" "1"'#10;
  DOOR_HALF_X = 8;
  DOOR_HALF_Y = 32;
  FRAMES_TO_SETTLE = 2;
  // a second and a half: the door gets to pos2
  FRAMES_TO_OPEN = 100;
  // the open door is at x = -48 + 130, its front face 8 units further: what it pushed is beyond that
  PUSHED_X = 80.0;
  // the box of the monster
  WALKER_HALF = 16.0;
  WALKER_HEIGHT = 72.0;
  // the face of the wall the test puts in the way (the room of the rig is only a floor)
  WALL_X = 532.0;
  SPlayerHealth = '100';
  // damage_moverCrush (10) with the scale of the mover (2) on a player with the armor of 50: 6 to the armor
  PLAYER_HEALTH_AFTER_CRUSH = 86;

class function TTestD3GamePushedBodies.BoxBrush(const AHalfX, AHalfY, AHalfZ: Integer): AnsiString;

  function Side(const ANormal: AnsiString; const ADistance: Integer): AnsiString;
  begin
    Result := '( ' + ANormal + ' ' + AnsiString(IntToStr(-ADistance))
      + ' ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10;
  end;

begin
  // the planes of the brush of an entity are relative to its origin
  Result := '{'#10'brushDef3'#10'{'#10 + Side('1 0 0', AHalfX) + Side('-1 0 0', AHalfX) + Side('0 1 0', AHalfY)
    + Side('0 -1 0', AHalfY) + Side('0 0 1', AHalfZ) + Side('0 0 -1', AHalfZ) + '}'#10'}'#10;
end;

class function TTestD3GamePushedBodies.DoorText(const AName, AOrigin, AKeys: AnsiString;
  const AHalfZ: Integer): AnsiString;
begin
  Result := '{'#10'"classname" "func_door"'#10'"name" "' + AName + '"'#10'"model" "' + AName + '"'#10'"origin" "' +
    AOrigin + '"'#10'"wait" "-1"'#10 + AKeys + BoxBrush(DOOR_HALF_X, DOOR_HALF_Y, AHalfZ) + '}'#10;
end;

class function TTestD3GamePushedBodies.PointText(const AClassName, AName, AOrigin, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClassName + '"'#10'"name" "' + AName + '"'#10'"origin" "' + AOrigin + '"'#10 +
    AKeys + '}'#10;
end;

// a .cm with the box of side 16 around the origin, written by the collision library
function TTestD3GamePushedBodies.BoxModelFile: AnsiString;
var
  LReader: IMapFileReader;
  LMap: TMapFile;
  LBuilder: TCollisionModelBuilder;
  LModel: TCollisionModel;
begin
  LReader := TMapFileFactory.CreateReader(FRig.Scripts.Files, FRig.Scripts.Log);
  LMap := LReader.ParseText('Version 2'#10'{'#10'"classname" "func_static"'#10'"name" "' + SModel + '"'#10 +
    BoxBrush(8, 8, 8) + '}'#10, 'box');
  try
    LBuilder := TCollisionFactory.CreateBuilder(nil);
    try
      LModel := LBuilder.BuildFromEntity(LMap.GetEntity(0), FRig.Catalog, 0);
      try
        Result := AnsiString(TCollisionFileWriter.ToText([LModel], 0));
      finally
        LModel.Free;
      end;
    finally
      LBuilder.Free;
    end;
  finally
    LMap.Free;
  end;
end;

procedure TTestD3GamePushedBodies.Setup;
begin
  FRig := TD3MapRig.Create;
  FWalker := nil;
end;

procedure TTestD3GamePushedBodies.TearDown;
begin
  // the entity holds the physics of the walker by its interface
  FWalker := nil;
  FreeAndNil(FRig);
end;

procedure TTestD3GamePushedBodies.Load(const AEntities: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile(SModelFile, BoxModelFile);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(FRAMES_TO_SETTLE);
end;

function TTestD3GamePushedBodies.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FRig.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName));
end;

function TTestD3GamePushedBodies.Door(const AName: AnsiString): TD3Door;
begin
  Assert.IsTrue(Find(AName) is TD3Door, string(AName));
  Result := TD3Door(Find(AName));
end;

// the walker is a func_static that gets the physics of a monster: the push sees idPhysics_Monster
procedure TTestD3GamePushedBodies.GiveWalkerMonsterPhysics(const AName: AnsiString);
var
  LEntity: TD3Entity;
  LHost: TD3PhysicsHost;
  LTraceModel: TTraceModel;
  LOrigin: TIdVec3;
  LRig: TD3MapRig;
begin
  LEntity := Find(AName);
  LOrigin := LEntity.GetPhysics.GetOrigin;
  LRig := FRig;
  LHost := Default(TD3PhysicsHost);
  LHost.GetTime :=
    function: Integer
    begin
      Result := LRig.Game.GetTime;
    end;
  FWalker := TD3PhysicsMonster.Create(LHost, FRig.Game, FRig.Game.GetClip, LEntity);
  LEntity.SetPhysics(FWalker);
  LTraceModel := TTraceModel.CreateBox(TGeoBounds.Make(TGeoVec3.Make(-WALKER_HALF, -WALKER_HALF, 0),
    TGeoVec3.Make(WALKER_HALF, WALKER_HALF, WALKER_HEIGHT)));
  try
    FWalker.SetClipModel(TD3ClipModel.Create(FRig.Collision, LTraceModel));
  finally
    LTraceModel.Free;
  end;
  FWalker.SetClipMask(CONTENTS_SOLID or CONTENTS_BODY);
  FWalker.SetContents(CONTENTS_BODY);
  FWalker.SetGravity(TIdVec3.Create(0, 0, -1066));
  FWalker.SetOrigin(LOrigin);
end;

procedure TTestD3GamePushedBodies.LaPortaDovrebbeSpingereUnMoveable;
var
  LBox: TD3Entity;
begin
  Load(DoorText('door2', '-48 200 33', SDoorKeys, 32) +
    PointText('moveable_box', 'm1', '0 200 8.25', '"model" "' + SModel + '"'#10'"nodrop" "1"'#10));
  LBox := Find('m1');
  Assert.IsTrue((LBox is TD3Moveable) and Assigned(TD3Moveable(LBox).Body), 'a moveable with a body');
  Door('door2').Open;
  FRig.Frames(FRAMES_TO_OPEN);
  Assert.IsTrue(Door('door2').MoverState = msPos2, 'the door is open');
  Assert.IsFalse(Door('door2').IsBlocked, 'not blocked');
  Assert.IsTrue(LBox.GetPhysics.GetOrigin.X > PUSHED_X, Format('the box was pushed to x %.2f',
    [LBox.GetPhysics.GetOrigin.X]));
  Assert.AreEqual(200.0, Double(LBox.GetPhysics.GetOrigin.Y), 1.0);
end;

procedure TTestD3GamePushedBodies.LaPortaNonDovrebbeSpingereUnMoveableNonSpingibile;
var
  LBox: TD3Entity;
begin
  Load(DoorText('door2', '-48 200 33', SDoorKeys, 32) +
    PointText('moveable_box', 'm1', '0 200 8.25', '"model" "' + SModel + '"'#10'"nodrop" "1"'#10 +
    '"notPushable" "1"'#10));
  LBox := Find('m1');
  Door('door2').Open;
  FRig.Frames(FRAMES_TO_OPEN);
  Assert.IsTrue(Door('door2').MoverState = msPos2, 'the door is open');
  Assert.AreEqual(0.0, Double(LBox.GetPhysics.GetOrigin.X), 0.01);
end;

procedure TTestD3GamePushedBodies.LaPortaDovrebbeSpingereIlCorpoDiUnMostro;
var
  LWalker: TD3Entity;
begin
  Load(DoorText('door3', '-48 300 37', SDoorKeys, 36) + PointText('func_static', 'walker', '0 300 0.25', ''));
  GiveWalkerMonsterPhysics('walker');
  LWalker := Find('walker');
  Door('door3').Open;
  FRig.Frames(FRAMES_TO_OPEN);
  Assert.IsTrue(Door('door3').MoverState = msPos2, 'the door is open');
  Assert.IsTrue(LWalker.GetPhysics.GetOrigin.X > PUSHED_X + WALKER_HALF, Format('the walker was pushed to x %.2f',
    [LWalker.GetPhysics.GetOrigin.X]));
  Assert.AreEqual(300.0, Double(LWalker.GetPhysics.GetOrigin.Y), 0.01);
end;

procedure TTestD3GamePushedBodies.IlMostroControIlMuroDovrebbeBloccareLaPortaEAvvisareLaCompagna;
var
  LWalker: TD3Entity;
  LCompanion: TD3Door;
  LIndex: Integer;
  LBlocked: Boolean;
begin
  // the walker stands 8 units from the wall (a solid func_static): the door, 130 units a way, crushes it there
  Load(DoorText('door3', '440 300 37', SDoorKeys, 36) +
    PointText('func_static', 'walker', AnsiString(Format('%.0f 300 0.25', [WALL_X - WALKER_HALF - 8])), '') +
    '{'#10'"classname" "func_static"'#10'"name" "wall1"'#10'"model" "wall1"'#10'"solid" "1"'#10'"origin" "' +
    AnsiString(Format('%.0f 300 64', [WALL_X + 8])) + '"'#10 + BoxBrush(8, 64, 64) + '}'#10 +
    DoorText('door4', '0 -300 37', SDoorKeys, 36));
  GiveWalkerMonsterPhysics('walker');
  LWalker := Find('walker');
  LCompanion := Door('door4');
  Door('door3').SetCompanion(LCompanion);
  Assert.AreSame(LCompanion, Door('door3').GetCompanion);
  Door('door3').Open;
  LBlocked := False;
  for LIndex := 1 to FRAMES_TO_OPEN do
  begin
    FRig.Frames(1);
    if Door('door3').IsBlocked then
      LBlocked := True;
  end;
  Assert.IsTrue(LBlocked, Format('the door was blocked by the walker (the walker at x %.2f, the door at x %.2f)',
    [LWalker.GetPhysics.GetOrigin.X, Door('door3').GetPhysics.GetOrigin.X]));
  Assert.IsTrue(Door('door3').MoverState in [ms2To1, msPos1], 'the door went back');
  // the walker against the wall: pushed until its box touched it, not through it
  Assert.IsTrue(LWalker.GetPhysics.GetOrigin.X <= WALL_X - WALKER_HALF + 0.5, Format('the walker at x %.2f',
    [LWalker.GetPhysics.GetOrigin.X]));
  Assert.IsTrue(LWalker.GetPhysics.GetOrigin.X > WALL_X - WALKER_HALF - 8 + 1, 'the walker was pushed');
  // idDoor::Event_TeamBlocked of the companion: blocked, then it reverses (it was closed: it opens)
  Assert.IsTrue(LCompanion.MoverState in [ms1To2, msPos2], 'the companion door moves');
end;

procedure TTestD3GamePushedBodies.IlMoverBloccatoDovrebbeDanneggiareChiLoBlocca;
var
  LMover, LPlayer: TD3Entity;
  LArgs: TDoomScriptEventArgs;
begin
  Load(PointText('func_mover', 'mover1', '0 200 40', '"size" "32 32 32"'#10'"damage" "2"'#10) +
    PointText('player_doommarine', 'p1', '0 -300 76', '"size" "32 32 64"'#10'"health" "' + SPlayerHealth + '"'#10));
  LMover := Find('mover1');
  LPlayer := Find('p1');
  Assert.AreEqual(2.0, Double(TD3Mover(LMover).CrushDamage), 0.0001);
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(LPlayer);
  Assert.IsTrue(LMover.ProcessEvent(FRig.Scripts.Machine.Events.FindEvent('<partblocked>'), LArgs));
  Assert.AreEqual(PLAYER_HEALTH_AFTER_CRUSH, LPlayer.Health);
end;

procedure TTestD3GamePushedBodies.IlMoverSenzaDannoNonDovrebbeDanneggiare;
var
  LMover, LPlayer: TD3Entity;
  LArgs: TDoomScriptEventArgs;
begin
  Load(PointText('func_mover', 'mover1', '0 200 40', '"size" "32 32 32"'#10) +
    PointText('player_doommarine', 'p1', '0 -300 76', '"size" "32 32 64"'#10'"health" "' + SPlayerHealth + '"'#10));
  LMover := Find('mover1');
  LPlayer := Find('p1');
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(LPlayer);
  Assert.IsTrue(LMover.ProcessEvent(FRig.Scripts.Machine.Events.FindEvent('<partblocked>'), LArgs));
  Assert.AreEqual(StrToInt(string(SPlayerHealth)), LPlayer.Health);
end;

procedure TTestD3GamePushedBodies.IlProiettileCheBloccaDovrebbeEsplodere;
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
  LWorld: ID3PushWorld;
begin
  Load('');
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', 'projectile_test');
    LArgs.SetValue('origin', '0 200 40');
    Assert.IsTrue(FRig.Game.SpawnEntityDef(LArgs, LEntity), 'spawn');
  finally
    LArgs.Free;
  end;
  LWorld := TD3GamePushWorld.Create(FRig.Game, FRig.Game);
  Assert.IsTrue(LWorld.IsProjectile(LEntity));
  Assert.IsTrue(Supports(LWorld.GetBody(LEntity), ID3PushBody), 'the rigid body of the projectile is pushed by itself');
  LWorld.Explode(LEntity);
  Assert.IsTrue(TD3Projectile(LEntity).State = TD3ProjectileState.Exploded);
end;

procedure TTestD3GamePushedBodies.LOggettoMobileConGibDovrebbeAndarsene;
var
  LWorld: ID3PushWorld;
begin
  Load(PointText('item_moveable', 'i1', '0 200 40', '"model" "' + SModel + '"'#10'"gib" "1"'#10) +
    PointText('item_moveable', 'i2', '0 260 40', '"model" "' + SModel + '"'#10));
  LWorld := TD3GamePushWorld.Create(FRig.Game, FRig.Game);
  Assert.IsTrue(LWorld.IsGibbingMoveableItem(Find('i1')), 'gib');
  Assert.IsFalse(LWorld.IsGibbingMoveableItem(Find('i2')), 'no gib');
  LWorld.Gib(Find('i1'));
  FRig.Frames(2);
  Assert.IsNull(FRig.Game.FindEntity('i1'), 'the item gibbed and went');
  Assert.IsNotNull(FRig.Game.FindEntity('i2'));
end;

procedure TTestD3GamePushedBodies.IlGibConFumoDovrebbeEstrarreUnNumero;
const
  SEED = 1234;
var
  LWorld: ID3PushWorld;
  LFirst, LSecond, LAfterSmoke, LAfterPlain: Single;
begin
  Load(PointText('item_moveable', 'i1', '0 200 40', '"model" "' + SModel + '"'#10'"gib" "1"'#10 +
    '"smoke_gib" "smoke_test"'#10) + PointText('item_moveable', 'i2', '0 260 40', '"model" "' + SModel + '"'#10 +
    '"gib" "1"'#10));
  LWorld := TD3GamePushWorld.Create(FRig.Game, FRig.Game);
  FRig.Game.SetRandomSeed(SEED);
  LFirst := FRig.Game.CRandomFloat;
  LSecond := FRig.Game.CRandomFloat;

  FRig.Game.SetRandomSeed(SEED);
  LWorld.Gib(Find('i1'));
  LAfterSmoke := FRig.Game.CRandomFloat;
  FRig.Game.SetRandomSeed(SEED);
  LWorld.Gib(Find('i2'));
  LAfterPlain := FRig.Game.CRandomFloat;
  Assert.AreEqual(Double(LSecond), Double(LAfterSmoke), 0.0, 'one number drawn by the smoke');
  Assert.AreEqual(Double(LFirst), Double(LAfterPlain), 0.0, 'nothing drawn without smoke_gib');
end;

procedure TTestD3GamePushedBodies.LaPortaNascostaDovrebbeNascondereEPoiMostrareLaCompagna;
var
  LDoor, LCompanion: TD3Door;
begin
  // idDoor::Hide and idDoor::Show (Mover.cpp): the companion of another team goes with the door, and so do the
  // clip models
  Load(DoorText('door3', '-48 300 37', SDoorKeys, 36) + DoorText('door4', '0 -300 37', SDoorKeys, 36));
  LDoor := Door('door3');
  LCompanion := Door('door4');
  LDoor.SetCompanion(LCompanion);
  LDoor.Hide;
  Assert.IsTrue(LDoor.IsHidden, 'the door is hidden');
  Assert.IsTrue(LCompanion.IsHidden, 'the companion is hidden');
  Assert.IsFalse(LDoor.GetPhysics.GetClipModel.IsEnabled, 'the clip model of the door');
  Assert.IsFalse(LCompanion.GetPhysics.GetClipModel.IsEnabled, 'the clip model of the companion');
  LDoor.Show;
  Assert.IsFalse(LDoor.IsHidden, 'the door is shown');
  Assert.IsFalse(LCompanion.IsHidden, 'the companion is shown');
  Assert.IsTrue(LDoor.GetPhysics.GetClipModel.IsEnabled, 'the clip model of the door again');
  Assert.IsTrue(LCompanion.GetPhysics.GetClipModel.IsEnabled, 'the clip model of the companion again');
end;

procedure TTestD3GamePushedBodies.LaPortaDovrebbeChiudereEAprireLeSueAreeAas;
const
  SLockedKeys = '"angle" "0"'#10'"lip" "-112"'#10'"time" "1"'#10'"locked" "1"'#10;
  SPlainKeys = '"angle" "0"'#10'"lip" "-112"'#10'"time" "1"'#10;
var
  LLocked, LNoTouch, LPlain: TD3Door;
begin
  Load(DoorText('locked1', '-48 300 37', SLockedKeys, 36) + DoorText('notouch1', '0 -300 37', SDoorKeys, 36) +
    DoorText('plain1', '200 0 37', SPlainKeys, 36));
  LLocked := Door('locked1');
  LNoTouch := Door('notouch1');
  LPlain := Door('plain1');
  Assert.IsTrue(LLocked.AasAreaClosed, 'the locked door closes its areas');
  Assert.IsTrue(LNoTouch.AasAreaClosed, 'the door with no_touch closes its areas');
  Assert.IsFalse(LPlain.AasAreaClosed, 'a door neither locked nor untouchable');
  LLocked.Lock(0);
  Assert.IsFalse(LLocked.AasAreaClosed, 'unlocked');
  LLocked.Lock(1);
  Assert.IsTrue(LLocked.AasAreaClosed, 'locked again at pos1');
  LNoTouch.Hide;
  Assert.IsFalse(LNoTouch.AasAreaClosed, 'a hidden door opens its areas');
  LNoTouch.Show;
  Assert.IsTrue(LNoTouch.AasAreaClosed, 'shown again, no_touch closes them');
  LPlain.Hide;
  LPlain.Lock(1);
  Assert.IsFalse(LPlain.AasAreaClosed, 'a lock on a hidden door leaves them open');
  LPlain.Show;
  Assert.IsTrue(LPlain.AasAreaClosed, 'shown, the lock closes them');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePushedBodies);

end.
