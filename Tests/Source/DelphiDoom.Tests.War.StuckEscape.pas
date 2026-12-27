{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - a unit that the avoidance keeps      }
{  still steps to the nearest free tile                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.StuckEscape;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.War.Model.Types, DelphiDoom.Tests.War.ConstructionRig;

type
  /// <summary>
  ///   Issue #253 (the long games, docs\WAR1_DIFFERENZE.md section 4 point 13): a worker between units that stand, to
  ///   which the avoidance gives no velocity, stood until the move gave up, and its follow pushed the same move again.
  ///   With the rules of the port (PortMovement) after 2 seconds it goes to the nearest free tile. A steering that gives
  ///   no velocity stands for the avoidance; the units that stand are static tiles of the grid
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarStuckEscape = class(TObject)
  strict private
    FRig: TConstructionRig;
    /// <summary>
    ///   A peasant centered on the pixel, with the steering that gives no velocity, the rules of the port as asked and a
    ///   move to the east, 20 tiles away; the static tiles are given as x, y pairs; the peasant
    /// </summary>
    function StuckPeasant(ACenterX, ACenterY: Single; APortMovement: Boolean; const AStatic: array of Integer): Integer;
    /// <summary>StuckPeasant for a unit of another type</summary>
    function StuckUnit(AUnitType: Integer; ACenterX, ACenterY: Single; APortMovement: Boolean;
      const AStatic: array of Integer): Integer;
    function Center(ASlot: Integer): TWarVec2;
    /// <summary>The x, y pairs of the eight tiles around the start tile, but AX, AY</summary>
    class function RingBut(AX, AY: Integer): TArray<Integer>; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAndareSullaCasellaLiberaPiuVicinaSeLEvitamentoLoTieneFermo;
    [Test]
    procedure DovrebbeScegliereTraLeVicineQuellaPiuVicinaAllaMeta;
    [Test]
    procedure DovrebbeGuardareADueCaselleSeLeOttoAccantoSonoOccupate;
    [Test]
    procedure DovrebbeRestareFermoSenzaLeRegoleDelPort;
    [Test]
    procedure DovrebbeRestareFermoSeNonCiSonoCaselleLibereVicine;
    [Test]
    procedure DovrebbeNonMuoversiPrimaDiDueSecondi;
    [Test]
    procedure DovrebbeSpostareAncheUnPeone;
    [Test]
    [TestCase('fante', '0')]
    [TestCase('grunt', '1')]
    procedure DovrebbeLasciareFermoUnSoldato(AUnitType: Integer);
  end;

implementation

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Model.Math, DelphiDoom.War.Model.UnitGeometry,
  DelphiDoom.War.Model.StateMachine, DelphiDoom.War.Model.State.Types, DelphiDoom.Tests.War.PushingSteering;

const
  // the peasant is on the tile 20, 20: its center is 328, 328
  START_TILE = 20;
  START_CENTER = 328;
  // an entity id for the static tiles that stand for the units that stand
  STATIC_ID = 900;

{ TTestWarStuckEscape }

procedure TTestWarStuckEscape.Setup;
begin
  FRig := TConstructionRig.Create;
end;

procedure TTestWarStuckEscape.TearDown;
begin
  FRig.Free;
end;

function TTestWarStuckEscape.Center(ASlot: Integer): TWarVec2;
begin
  Result := TWarUnitGeometry.CenterPosition(FRig.Entity(ASlot));
end;

class function TTestWarStuckEscape.RingBut(AX, AY: Integer): TArray<Integer>;
var
  LX: Integer;
  LY: Integer;
begin
  Result := [];
  for LY := START_TILE - 1 to START_TILE + 1 do
    for LX := START_TILE - 1 to START_TILE + 1 do
      if ((LX <> START_TILE) or (LY <> START_TILE)) and ((LX <> AX) or (LY <> AY)) then
        Result := Result + [LX, LY];
end;

function TTestWarStuckEscape.StuckPeasant(ACenterX, ACenterY: Single; APortMovement: Boolean;
  const AStatic: array of Integer): Integer;
begin
  Result := StuckUnit(WAR_UNIT_PEASANT, ACenterX, ACenterY, APortMovement, AStatic);
end;

function TTestWarStuckEscape.StuckUnit(AUnitType: Integer; ACenterX, ACenterY: Single; APortMovement: Boolean;
  const AStatic: array of Integer): Integer;
var
  LIndex: Integer;
  LMove: PWarStateMove;
begin
  FRig.World.Context.Steering := TPushingSteering.Create(FRig.Machine, TWarModelMath.Vec(0, 0));
  FRig.World.Context.PortMovement := APortMovement;
  Result := FRig.AddDude(AUnitType, START_TILE, START_TILE);
  TWarUnitGeometry.SetCenterPosition(FRig.Entity(Result), TWarModelMath.Vec(ACenterX, ACenterY));
  LIndex := 0;
  while LIndex < High(AStatic) do
  begin
    FRig.Grid.SetStaticEntity(AStatic[LIndex], AStatic[LIndex + 1], 1, 1, STATIC_ID);
    Inc(LIndex, 2);
  end;
  LMove := FRig.Machine.CreateMove(Result, [TWarModelMath.Vec(ACenterX, ACenterY),
    TWarModelMath.Vec(ACenterX + 20 * WAR_MODEL_MEGA_TILE, ACenterY)], False);
  Assert.IsTrue(FRig.Machine.PushState(Result, PWarStateBase(LMove), WAR_CAUSE_PLAYER_ORDER));
end;

procedure TTestWarStuckEscape.DovrebbeAndareSullaCasellaLiberaPiuVicinaSeLEvitamentoLoTieneFermo;
var
  LPeasant: Integer;
  LCenter: TWarVec2;
begin
  // the eight tiles around are taken but the one to the south: it goes there, and the move gives up there at 3 s
  LPeasant := StuckPeasant(START_CENTER, START_CENTER, True, RingBut(START_TILE, START_TILE + 1));
  FRig.Run(3.5);
  LCenter := Center(LPeasant);
  // the step ends closer than half a pixel to the center
  Assert.AreEqual(Single(START_CENTER), LCenter.X, 0.5, 'x');
  Assert.AreEqual(Single(START_CENTER + WAR_MODEL_MEGA_TILE), LCenter.Y, 0.5, 'y: il centro della casella a sud');
end;

procedure TTestWarStuckEscape.DovrebbeScegliereTraLeVicineQuellaPiuVicinaAllaMeta;
var
  LPeasant: Integer;
  LCenter: TWarVec2;
begin
  // north and south are taken; the goal is to the east: of the six free tiles around, the east one
  LPeasant := StuckPeasant(START_CENTER, START_CENTER, True,
    [START_TILE, START_TILE - 1, START_TILE, START_TILE + 1]);
  FRig.Run(3.5);
  LCenter := Center(LPeasant);
  Assert.AreEqual(Single(START_CENTER + WAR_MODEL_MEGA_TILE), LCenter.X, 0.5, 'x: il centro della casella a est');
  Assert.AreEqual(Single(START_CENTER), LCenter.Y, 0.5, 'y');
end;

procedure TTestWarStuckEscape.DovrebbeGuardareADueCaselleSeLeOttoAccantoSonoOccupate;
var
  LPeasant: Integer;
  LCenter: TWarVec2;
begin
  // the eight tiles around are taken: of the ring two tiles away the one nearest to the goal, 22, 20
  LPeasant := StuckPeasant(START_CENTER, START_CENTER, True, RingBut(-1, -1));
  FRig.Run(3.5);
  LCenter := Center(LPeasant);
  Assert.IsTrue(LCenter.X > START_CENTER + 8, Format('verso est: %.2f', [LCenter.X]));
  Assert.AreEqual(Single(START_CENTER), LCenter.Y, 0.5, 'y');
end;

procedure TTestWarStuckEscape.DovrebbeRestareFermoSenzaLeRegoleDelPort;
var
  LPeasant: Integer;
  LCenter: TWarVec2;
begin
  // as the C: the move gives up after 3 seconds where it is
  LPeasant := StuckPeasant(START_CENTER, START_CENTER, False,
    [START_TILE, START_TILE - 1, START_TILE - 1, START_TILE, START_TILE + 1, START_TILE]);
  FRig.Run(3.5);
  LCenter := Center(LPeasant);
  Assert.AreEqual(Single(START_CENTER), LCenter.X, 0, 'x');
  Assert.AreEqual(Single(START_CENTER), LCenter.Y, 0, 'y');
  Assert.IsFalse(FRig.Machine.Contains(LPeasant, WAR_STATE_MOVE), 'il movimento e'' finito bloccato');
end;

procedure TTestWarStuckEscape.DovrebbeRestareFermoSeNonCiSonoCaselleLibereVicine;
var
  LPeasant: Integer;
  LCenter: TWarVec2;
  LStatic: TArray<Integer>;
  LX: Integer;
  LY: Integer;
begin
  // every tile within two of it is taken: nowhere to go, the move gives up as in the C
  LStatic := [];
  for LY := START_TILE - 2 to START_TILE + 2 do
    for LX := START_TILE - 2 to START_TILE + 2 do
      if (LX <> START_TILE) or (LY <> START_TILE) then
        LStatic := LStatic + [LX, LY];
  LPeasant := StuckPeasant(START_CENTER, START_CENTER, True, LStatic);
  FRig.Run(3.5);
  LCenter := Center(LPeasant);
  Assert.AreEqual(Single(START_CENTER), LCenter.X, 0, 'x');
  Assert.AreEqual(Single(START_CENTER), LCenter.Y, 0, 'y');
  Assert.IsFalse(FRig.Machine.Contains(LPeasant, WAR_STATE_MOVE), 'il movimento e'' finito bloccato');
end;

procedure TTestWarStuckEscape.DovrebbeNonMuoversiPrimaDiDueSecondi;
var
  LPeasant: Integer;
  LCenter: TWarVec2;
begin
  // the recoveries of the remake (a new flow field at 0.5 s, a larger radius at 1.5 s) come first
  LPeasant := StuckPeasant(START_CENTER, START_CENTER, True,
    [START_TILE, START_TILE - 1, START_TILE - 1, START_TILE, START_TILE + 1, START_TILE]);
  FRig.Run(1.9);
  LCenter := Center(LPeasant);
  Assert.AreEqual(Single(START_CENTER), LCenter.Y, 0, 'y');
  Assert.IsTrue(FRig.Machine.Contains(LPeasant, WAR_STATE_MOVE));
end;

procedure TTestWarStuckEscape.DovrebbeSpostareAncheUnPeone;
var
  LPeon: Integer;
begin
  LPeon := StuckUnit(WAR_UNIT_PEON, START_CENTER, START_CENTER, True, RingBut(START_TILE, START_TILE + 1));
  FRig.Run(3.5);
  Assert.AreEqual(Single(START_CENTER + WAR_MODEL_MEGA_TILE), Center(LPeon).Y, 0.5,
    'y: il centro della casella a sud');
end;

procedure TTestWarStuckEscape.DovrebbeLasciareFermoUnSoldato(AUnitType: Integer);
var
  LSoldier: Integer;
  LCenter: TWarVec2;
begin
  // the decision of the user (issue #253): the step is only for the workers, a soldier stands as in the C
  LSoldier := StuckUnit(AUnitType, START_CENTER, START_CENTER, True, RingBut(START_TILE, START_TILE + 1));
  FRig.Run(3.5);
  LCenter := Center(LSoldier);
  Assert.AreEqual(Single(START_CENTER), LCenter.X, 0, 'x');
  Assert.AreEqual(Single(START_CENTER), LCenter.Y, 0, 'y');
  Assert.IsFalse(FRig.Machine.Contains(LSoldier, WAR_STATE_MOVE), 'il movimento e'' finito bloccato');
end;

end.
