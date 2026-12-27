{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the flow field of a goal that sticks }
{  out of the map                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.FlowSteeringMapEdge;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.FlowSteering,
  DelphiDoom.Tests.War.ModelRig;

type
  /// <summary>
  ///   Issue #253 (a long game of orcs 10 with another seed): an idle or moving unit attacks an enemy at its position,
  ///   the top left corner of the unit, as the original; with the center of the enemy on the first row the corner is
  ///   above the map. When the enemy died the attacker went to that point and the flow field of tile -1 was an
  ///   EWarException (the program closed). TWarFlowSteering asks now for the field of the tile on the edge
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarFlowSteeringMapEdge = class(TObject)
  strict private
    FRig: TModelRig;
    FSteering: TWarFlowSteering;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeMuoversiVersoUnPuntoAMezzaCasellaFuoriDallaMappa;
    [Test]
    procedure DovrebbeAndareSulPuntoDiUnBersaglioMortoSullaPrimaRiga;
    [Test]
    procedure DovrebbeRifareIlCampoDellaCasellaDelBordoPerUnPuntoFuoriDallaMappa;
  end;

implementation

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Model.Factory, DelphiDoom.War.Model.Math,
  DelphiDoom.War.Model.State.Types, DelphiDoom.War.Model.StateMachine, DelphiDoom.War.Model.UnitGeometry;

{ TTestWarFlowSteeringMapEdge }

procedure TTestWarFlowSteeringMapEdge.Setup;
begin
  FRig := TModelRig.Create;
  TWarModelFactory.AttachFlowSteering(FRig.World, FRig.Grid);
  FSteering := FRig.World.Context.Steering as TWarFlowSteering;
end;

procedure TTestWarFlowSteeringMapEdge.TearDown;
begin
  FSteering := nil;
  FRig.Free;
end;

procedure TTestWarFlowSteeringMapEdge.DovrebbeMuoversiVersoUnPuntoAMezzaCasellaFuoriDallaMappa;
var
  LSlot: Integer;
begin
  // the next waypoint is in tile 30, -1
  LSlot := FRig.AddDude(WAR_UNIT_FOOTMAN, 30, 4);
  Assert.IsTrue(FRig.Move(LSlot, [TWarUnitGeometry.CenterPosition(FRig.Entity(LSlot)), TWarModelMath.Vec(488, -5)]));
  FRig.RunAll(5);
  Assert.IsNotNull(FSteering.Fields.Get(30, 0), 'il campo della casella del bordo');
  Assert.AreEqual(Single(0), TWarUnitGeometry.CenterTile(FRig.Entity(LSlot)).Y, 0, 'sulla prima riga');
end;

procedure TTestWarFlowSteeringMapEdge.DovrebbeAndareSulPuntoDiUnBersaglioMortoSullaPrimaRiga;
const
  // an id that no entity has: the enemy is dead
  DEAD_ENEMY_ID = 4000;
var
  LSlot: Integer;
  LAttack: PWarStateAttack;
begin
  LSlot := FRig.AddDude(WAR_UNIT_FOOTMAN, 30, 4);
  LAttack := FRig.World.Machine.CreateAttack(LSlot, DEAD_ENEMY_ID, TWarModelMath.Vec(482, -5));
  Assert.IsTrue(FRig.World.Machine.ResetState(LSlot, PWarStateBase(LAttack), WAR_CAUSE_PLAYER_ORDER));
  // four tiles at the speed of a footman, then the move gives up at the edge after 3 seconds
  FRig.RunAll(12);
  Assert.AreEqual(Single(0), TWarUnitGeometry.CenterTile(FRig.Entity(LSlot)).Y, 0, 'sulla prima riga');
  Assert.IsFalse(FRig.World.Machine.Contains(LSlot, WAR_STATE_ATTACK), Format('arrivato a una casella dal punto: %d',
    [FRig.ActiveType(LSlot)]));
end;

procedure TTestWarFlowSteeringMapEdge.DovrebbeRifareIlCampoDellaCasellaDelBordoPerUnPuntoFuoriDallaMappa;
begin
  FSteering.RefreshFlowField(TWarModelMath.Vec(-3, 1030));
  Assert.IsNotNull(FSteering.Fields.Get(0, WAR_MAP_TILES_HEIGHT - 1));
  FSteering.PlanMove(TWarModelMath.Vec(1030, -3));
  Assert.IsNotNull(FSteering.Fields.Get(WAR_MAP_TILES_WIDTH - 1, 0));
  Assert.AreEqual(2, FSteering.Fields.ComputeCount);
end;

end.
