{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - a moving unit stays inside the map   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.MoveMapEdge;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.War.Model.Types, DelphiDoom.Tests.War.ModelRig;

type
  [TestFixture]
  [Category('war')]
  TTestWarMoveMapEdge = class(TObject)
  strict private
    FRig: TModelRig;
    function PushAndCheck(AStartX, AStartY: Integer; const AVelocity: TWarVec2): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRestareNellaMappaSeSpintoOltreIlBordoDestro;
    [Test]
    procedure DovrebbeRestareNellaMappaSeSpintoOltreIlBordoInBasso;
    [Test]
    procedure DovrebbeRestareNellaMappaSeSpintoOltreLAngoloInAltoASinistra;
    [Test]
    procedure DovrebbeLasciareLaPosizioneSeLaCasellaEDentro;
    [Test]
    procedure DovrebbeRiprendereLaCoordinataPrecedenteSeLaCasellaEFuori;
  end;

implementation

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Map.Types, DelphiDoom.War.Model.Math, DelphiDoom.War.Model.UnitGeometry,
  DelphiDoom.Tests.War.PushingSteering;

const
  MAP_PIXELS = WAR_MAP_TILES_WIDTH * WAR_MEGA_TILE_SIZE;

function TileCenter(ATileX, ATileY: Integer): TWarVec2;
begin
  Result := TWarModelMath.Vec(ATileX * WAR_MEGA_TILE_SIZE + 8, ATileY * WAR_MEGA_TILE_SIZE + 8);
end;

{ TTestWarMoveMapEdge }

procedure TTestWarMoveMapEdge.Setup;
begin
  FRig := TModelRig.Create;
end;

procedure TTestWarMoveMapEdge.TearDown;
begin
  FRig.Free;
end;

function TTestWarMoveMapEdge.PushAndCheck(AStartX, AStartY: Integer; const AVelocity: TWarVec2): Integer;
var
  LSlot: Integer;
  LTic: Integer;
  LEntity: PWarEntity;
  LTile: TWarVec2;
begin
  LSlot := FRig.AddDude(WAR_UNIT_FOOTMAN, AStartX, AStartY);
  FRig.World.Context.Steering := TPushingSteering.Create(FRig.World.Machine, AVelocity);
  // a goal far away (the middle of the map): the overshoot clamp does not cut the step
  Assert.IsTrue(FRig.Move(LSlot, [TileCenter(AStartX, AStartY), TileCenter(32, 32)]));
  for LTic := 1 to 120 do
  begin
    FRig.Tick;
    LEntity := FRig.Entity(LSlot);
    LTile := TWarUnitGeometry.CenterTile(LEntity);
    Assert.IsTrue((LTile.X >= 0) and (LTile.X < WAR_MAP_TILES_WIDTH) and (LTile.Y >= 0) and
      (LTile.Y < WAR_MAP_TILES_HEIGHT), Format('tic %d: center tile %g, %g', [LTic, LTile.X, LTile.Y]));
  end;
  Result := LSlot;
end;

procedure TTestWarMoveMapEdge.DovrebbeRestareNellaMappaSeSpintoOltreIlBordoDestro;
var
  LSlot: Integer;
begin
  // the case of issue #253: x = 64, y = 2 (the pushed unit was then looked up in the flow field)
  LSlot := PushAndCheck(62, 2, TWarModelMath.Vec(300, 0));
  Assert.AreEqual(Single(WAR_MAP_TILES_WIDTH - 1), TWarUnitGeometry.CenterTile(FRig.Entity(LSlot)).X, 0);
  Assert.AreEqual(Single(2), TWarUnitGeometry.CenterTile(FRig.Entity(LSlot)).Y, 0);
end;

procedure TTestWarMoveMapEdge.DovrebbeRestareNellaMappaSeSpintoOltreIlBordoInBasso;
begin
  PushAndCheck(10, 62, TWarModelMath.Vec(0, 300));
end;

procedure TTestWarMoveMapEdge.DovrebbeRestareNellaMappaSeSpintoOltreLAngoloInAltoASinistra;
begin
  PushAndCheck(1, 1, TWarModelMath.Vec(-300, -300));
end;

procedure TTestWarMoveMapEdge.DovrebbeLasciareLaPosizioneSeLaCasellaEDentro;
var
  LResult: TWarVec2;
begin
  // the edge tiles keep every position the original has (the corner of a unit can be outside, as there)
  LResult := TWarUnitGeometry.KeepCenterTileInMap(TWarModelMath.Vec(1000, 40), TWarModelMath.Vec(1023.5, 0.25));
  Assert.AreEqual(Single(1023.5), LResult.X, 0);
  Assert.AreEqual(Single(0.25), LResult.Y, 0);
  LResult := TWarUnitGeometry.KeepCenterTileInMap(TWarModelMath.Vec(20, 20), TWarModelMath.Vec(0, MAP_PIXELS - 0.5));
  Assert.AreEqual(Single(0), LResult.X, 0);
  Assert.AreEqual(Single(MAP_PIXELS - 0.5), LResult.Y, 0);
end;

procedure TTestWarMoveMapEdge.DovrebbeRiprendereLaCoordinataPrecedenteSeLaCasellaEFuori;
var
  LResult: TWarVec2;
begin
  LResult := TWarUnitGeometry.KeepCenterTileInMap(TWarModelMath.Vec(1020, 40), TWarModelMath.Vec(MAP_PIXELS, 41));
  Assert.AreEqual(Single(1020), LResult.X, 0);
  Assert.AreEqual(Single(41), LResult.Y, 0);
  LResult := TWarUnitGeometry.KeepCenterTileInMap(TWarModelMath.Vec(5, 6), TWarModelMath.Vec(-0.1, MAP_PIXELS + 3));
  Assert.AreEqual(Single(5), LResult.X, 0);
  Assert.AreEqual(Single(6), LResult.Y, 0);
end;

end.

