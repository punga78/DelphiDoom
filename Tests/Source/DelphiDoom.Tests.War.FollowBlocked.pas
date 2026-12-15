{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - a follow whose move is blocked in    }
{  range of its target                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.FollowBlocked;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.War.Model.Types, DelphiDoom.Tests.War.ConstructionRig;

type
  /// <summary>
  ///   Issue #253 (humans 2, orcs 2): a worker sent to build stops on a tile next to a corner of the site, in range by
  ///   tiles (the test of the repair) but farther than 16 pixels from the closest point (the test of the follow). The
  ///   avoidance keeps it there, the move ends blocked and the original pushed a new move for ever: the building never
  ///   started. A steering that gives no velocity stands for the avoidance
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarFollowBlocked = class(TObject)
  strict private
    FRig: TConstructionRig;
    /// <summary>A peasant centered on the pixel, the order to build barracks at the tile 10, 10; the worker</summary>
    function OrderBarracks(ACenterX, ACenterY: Single; out ABuilding: Integer): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCominciareACostruireSeBloccatoAccantoAllAngolo;
    [Test]
    procedure DovrebbeContinuareASeguireSeBloccatoFuoriPortata;
    [Test]
    procedure DovrebbeCostruireAncoraSeNonEBloccato;
  end;

implementation

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Model.Math, DelphiDoom.War.Model.UnitGeometry,
  DelphiDoom.War.Model.TargetGeometry, DelphiDoom.War.Model.StateMachine, DelphiDoom.War.Model.State.Types,
  DelphiDoom.Tests.War.PushingSteering;

const
  // the barracks cover the tiles 10..12 x 10..12, pixels 160..207 x 160..207
  SITE_TILE = 10;
  // the center of a peasant on the tile 9, 13 (diagonal to the corner 10, 12), pushed to the left of the middle
  CORNER_X = 146;
  CORNER_Y = 216;

{ TTestWarFollowBlocked }

procedure TTestWarFollowBlocked.Setup;
begin
  FRig := TConstructionRig.Create;
end;

procedure TTestWarFollowBlocked.TearDown;
begin
  FRig.Free;
end;

function TTestWarFollowBlocked.OrderBarracks(ACenterX, ACenterY: Single; out ABuilding: Integer): Integer;
begin
  Result := FRig.AddDude(WAR_UNIT_PEASANT, Trunc(ACenterX / WAR_MODEL_MEGA_TILE),
    Trunc(ACenterY / WAR_MODEL_MEGA_TILE));
  TWarUnitGeometry.SetCenterPosition(FRig.Entity(Result), TWarModelMath.Vec(ACenterX, ACenterY));
  Assert.IsTrue(FRig.Commands.PlaceBuilding(Result, WAR_UNIT_BARRACKS_HUMANS, SITE_TILE, SITE_TILE));
  ABuilding := FRig.FirstOfType(WAR_UNIT_BARRACKS_HUMANS);
  Assert.AreNotEqual(0, ABuilding);
end;

procedure TTestWarFollowBlocked.DovrebbeCominciareACostruireSeBloccatoAccantoAllAngolo;
var
  LWorker: Integer;
  LBuilding: Integer;
  LPoint: TWarVec2;
begin
  FRig.World.Context.Steering := TPushingSteering.Create(FRig.Machine, TWarModelMath.Vec(0, 0));
  // from two tiles away the repair sends the worker with a follow; then the avoidance has brought it next to the corner
  LWorker := OrderBarracks(CORNER_X - 2 * WAR_MODEL_MEGA_TILE, CORNER_Y, LBuilding);
  FRig.Tick(5);
  Assert.IsTrue(FRig.Machine.Contains(LWorker, WAR_STATE_FOLLOW));
  TWarUnitGeometry.SetCenterPosition(FRig.Entity(LWorker), TWarModelMath.Vec(CORNER_X, CORNER_Y));
  // the case: in range for the repair, out of the distance of the follow
  Assert.IsTrue(TWarTargetGeometry.UnitInRange(FRig.Entity(LWorker), FRig.Entity(LBuilding), 1));
  LPoint := TWarTargetGeometry.PointOnTarget(FRig.Entity(LWorker), FRig.Entity(LBuilding));
  Assert.IsTrue(TWarModelMath.DistanceSqr(TWarUnitGeometry.CenterPosition(FRig.Entity(LWorker)), LPoint) >
    Sqr(WAR_MODEL_MEGA_TILE));
  // a blocked move lasts 3 seconds: several of them
  FRig.Run(12);
  Assert.AreEqual(WAR_STATE_REPAIRING, FRig.ActiveType(LWorker));
  Assert.IsTrue(FRig.Entity(LBuilding)^.UnitData.BuildPercent > 0);
end;

procedure TTestWarFollowBlocked.DovrebbeContinuareASeguireSeBloccatoFuoriPortata;
var
  LWorker: Integer;
  LBuilding: Integer;
begin
  // three tiles away and stuck: the follow goes on as in the original (nothing is built)
  FRig.World.Context.Steering := TPushingSteering.Create(FRig.Machine, TWarModelMath.Vec(0, 0));
  LWorker := OrderBarracks(CORNER_X - 2 * WAR_MODEL_MEGA_TILE, CORNER_Y, LBuilding);
  FRig.Run(12);
  Assert.IsTrue(FRig.Machine.Contains(LWorker, WAR_STATE_FOLLOW));
  Assert.AreEqual(Single(0), FRig.Entity(LBuilding)^.UnitData.BuildPercent, 0);
end;

procedure TTestWarFollowBlocked.DovrebbeCostruireAncoraSeNonEBloccato;
var
  LWorker: Integer;
  LBuilding: Integer;
begin
  // without the avoidance the worker walks the last pixels, as before
  LWorker := OrderBarracks(CORNER_X, CORNER_Y, LBuilding);
  FRig.Run(3);
  Assert.AreEqual(WAR_STATE_REPAIRING, FRig.ActiveType(LWorker));
end;

end.
