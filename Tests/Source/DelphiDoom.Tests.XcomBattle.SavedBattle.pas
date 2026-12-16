{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the saved battle    }
{  in progress: fire and smoke that spread at the turn, the revival of the      }
{  unconscious, the placing of the units, the nodes and the morale, on a        }
{  saved battle of the scenarios                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.SavedBattle;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.XcomMod.MapBlock,
  DelphiDoom.XcomMod.MapData, DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomSave.Node,
  DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Model, DelphiDoom.Tests.XcomBattle.Scene;

type
  [TestFixture]
  [Category('xcom-battle')]
  TTestXcomSavedBattleTurn = class(TObject)
  strict private
    FScene: TXcomBattleScene;
    FSoldier: TXcomBattleUnit;
    FAlien: TXcomBattleUnit;
    function Ready: Boolean;
    function FindOpenTile(out APosition: TXcomPosition): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeSpegnereIlFuocoEFarloAvanzareAlTurno;
    [Test]
    procedure DovrebbeFarSvanireIlFumoEPassarloAiVicini;
    [Test]
    procedure DovrebbeDistruggereLeParteCheBruciano;
    [Test]
    procedure DovrebbeFarRiprendereConoscenzaUnUnitaStordita;
    [Test]
    procedure DovrebbeMettereUnUnitaVicinoSeLaTegolaEOccupata;
    [Test]
    procedure DovrebbeRifiutareDiMettereUnUnitaDoveNonCEPosto;
    [Test]
    procedure DovrebbeToglierePiuVolteLoStessoOggettoSenzaErrori;
    [Test]
    procedure DovrebbeDareIlBonusDelMoraleDelComandante;
    [Test]
    procedure DovrebbeDareIlBonusDelMoraleDellUnitaGiocatrice;
    [Test]
    procedure DovrebbeTrovareUnNodoDiPattuglia;
    [Test]
    procedure DovrebbeTrovareUnNodoDOriginePerUnaUnita;
    [Test]
    procedure DovrebbeCambiareLatoEContareITurni;
  end;

implementation

function TTestXcomSavedBattleTurn.Ready: Boolean;
begin
  Result := Assigned(FScene);
  if not Result then
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
end;

procedure TTestXcomSavedBattleTurn.Setup;
begin
  FScene := TXcomBattleScene.TryCreate('g03_2');
  if Assigned(FScene) then
  begin
    FSoldier := FScene.FindWalker(FACTION_PLAYER);
    FAlien := FScene.FindWalker(FACTION_HOSTILE);
  end;
end;

procedure TTestXcomSavedBattleTurn.TearDown;
begin
  FreeAndNil(FScene);
end;

function TTestXcomSavedBattleTurn.FindOpenTile(out APosition: TXcomPosition): Boolean;
var
  LX: Integer;
  LY: Integer;
  LTile: TXcomTile;
begin
  // a tile with a floor, no wall and no object: the fire has nothing to burn but the floor
  for LX := 5 to FScene.Battle.MapSizeX - 5 do
    for LY := 5 to FScene.Battle.MapSizeY - 5 do
    begin
      APosition := TXcomPosition.Make(LX, LY, 0);
      LTile := FScene.Battle.TileAt(APosition);
      if Assigned(LTile.MapData[XCOM_PART_FLOOR]) and (not Assigned(LTile.MapData[XCOM_PART_OBJECT])) and
        (not Assigned(LTile.CurrentUnit)) and (LTile.Fire = 0) and (LTile.Smoke = 0) and
        (not Assigned(LTile.MapData[XCOM_PART_NORTHWALL])) and (not Assigned(LTile.MapData[XCOM_PART_WESTWALL])) then
        Exit(True);
    end;
  Result := False;
end;

procedure TTestXcomSavedBattleTurn.DovrebbeSpegnereIlFuocoEFarloAvanzareAlTurno;
var
  LPosition: TXcomPosition;
  LTile: TXcomTile;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindOpenTile(LPosition));
  LTile := FScene.Battle.TileAt(LPosition);
  LTile.SetFire(3);
  LTile.SetSmoke(8);
  FScene.Battle.PrepareNewTurn;
  Assert.AreEqual(2, LTile.Fire, 'the fire loses one turn');
  Assert.IsTrue(LTile.Smoke > 0, 'it still smokes');
  FScene.Battle.PrepareNewTurn;
  FScene.Battle.PrepareNewTurn;
  Assert.AreEqual(0, LTile.Fire, 'the fire is out');
end;

procedure TTestXcomSavedBattleTurn.DovrebbeFarSvanireIlFumoEPassarloAiVicini;
var
  LPosition: TXcomPosition;
  LTile: TXcomTile;
  LNeighbour: TXcomTile;
  LSpread: Boolean;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindOpenTile(LPosition));
  LTile := FScene.Battle.TileAt(LPosition);
  LTile.SetSmoke(8);
  FScene.Battle.PrepareNewTurn;
  Assert.AreEqual(7, LTile.Smoke, 'the smoke thins out');
  LSpread := False;
  for LNeighbour in [FScene.Battle.TileAt(LPosition + TXcomPosition.Make(0, -1, 0)),
    FScene.Battle.TileAt(LPosition + TXcomPosition.Make(1, 0, 0)), FScene.Battle.TileAt(LPosition + TXcomPosition.Make(0, 1, 0)),
    FScene.Battle.TileAt(LPosition + TXcomPosition.Make(-1, 0, 0))] do
    if LNeighbour.Smoke > 0 then
      LSpread := True;
  Assert.IsTrue(LSpread, 'the smoke reached a neighbour');
end;

procedure TTestXcomSavedBattleTurn.DovrebbeDistruggereLeParteCheBruciano;
var
  LX: Integer;
  LY: Integer;
  LTile: TXcomTile;
  LFound: TXcomTile;
  LOriginal: TXcomMapData;
  LCount: Integer;
begin
  if not Ready then
    Exit;
  LFound := nil;
  for LX := 0 to FScene.Battle.MapSizeX - 1 do
    for LY := 0 to FScene.Battle.MapSizeY - 1 do
    begin
      LTile := FScene.Battle.TileAt(TXcomPosition.Make(LX, LY, 0));
      if (not Assigned(LFound)) and Assigned(LTile.MapData[XCOM_PART_FLOOR]) and
        Assigned(LTile.MapData[XCOM_PART_OBJECT]) and (LTile.MapData[XCOM_PART_OBJECT].Flammable <> 255) and
        (LTile.MapData[XCOM_PART_OBJECT].Armor <> 255) and (not Assigned(LTile.CurrentUnit)) then
        LFound := LTile;
    end;
  if not Assigned(LFound) then
  begin
    TTestSkip.Ignore('No flammable object in the scenario');
    Exit;
  end;
  LOriginal := LFound.MapData[XCOM_PART_OBJECT];
  LFound.SetFire(1);
  LFound.SetSmoke(5);
  for LCount := 1 to 2 do
    FScene.Battle.PrepareNewTurn;
  Assert.AreEqual(0, LFound.Fire);
  Assert.AreEqual(0, LFound.Smoke, 'the smoke goes out with the fire');
  Assert.IsTrue(LFound.MapData[XCOM_PART_OBJECT] <> LOriginal, 'the object burnt');
end;

procedure TTestXcomSavedBattleTurn.DovrebbeFarRiprendereConoscenzaUnUnitaStordita;
begin
  if not Ready then
    Exit;
  FAlien.KnockOut;
  FScene.Battlescape.CheckForCasualties(nil, nil);
  FScene.RunStates;
  Assert.AreEqual(STATUS_UNCONSCIOUS, FAlien.Status);
  FAlien.HealStun(10000);
  FScene.Battle.PrepareNewTurn;
  Assert.IsTrue(FAlien.Status <> STATUS_UNCONSCIOUS, 'the unit came to');
end;

procedure TTestXcomSavedBattleTurn.DovrebbeMettereUnUnitaVicinoSeLaTegolaEOccupata;
var
  LPosition: TXcomPosition;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindOpenTile(LPosition));
  Assert.IsTrue(FScene.Battle.PlaceUnitNearPosition(FAlien, LPosition, False));
  Assert.IsTrue(FScene.Battle.PlaceUnitNearPosition(FSoldier, LPosition, False), 'next to it');
  Assert.IsFalse(FSoldier.Position = FAlien.Position);
  Assert.IsTrue(FScene.Engine.Distance(FSoldier.Position, FAlien.Position) <= 3);
end;

procedure TTestXcomSavedBattleTurn.DovrebbeRifiutareDiMettereUnUnitaDoveNonCEPosto;
begin
  if not Ready then
    Exit;
  Assert.IsFalse(FScene.Battle.PlaceUnitNearPosition(FSoldier, TXcomPosition.Make(-50, -50, 0), False));
end;

procedure TTestXcomSavedBattleTurn.DovrebbeToglierePiuVolteLoStessoOggettoSenzaErrori;
var
  LItem: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LItem := FScene.DropOnGround(FScene.BestRules(TXcomRuleItem.BT_GRENADE), FSoldier.Position);
  FScene.Battle.RemoveItem(LItem);
  Assert.IsFalse(FScene.Battle.Items.Contains(LItem));
  FScene.Battle.RemoveItem(LItem);
  Assert.IsTrue(FScene.Battle.TileAt(FSoldier.Position).Inventory.IndexOf(LItem) < 0);
end;

procedure TTestXcomSavedBattleTurn.DovrebbeDareIlBonusDelMoraleDelComandante;
var
  LUnit: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  for LUnit in FScene.Battle.Units do
    LUnit.RankInt := 0;
  Assert.AreEqual(100, FScene.Battle.GetMoraleModifier);
  FSoldier.RankInt := 2;
  Assert.AreEqual(110, FScene.Battle.GetMoraleModifier);
  FSoldier.RankInt := 3;
  Assert.AreEqual(115, FScene.Battle.GetMoraleModifier);
  FSoldier.RankInt := 4;
  Assert.AreEqual(125, FScene.Battle.GetMoraleModifier);
  FSoldier.RankInt := 5;
  Assert.AreEqual(150, FScene.Battle.GetMoraleModifier);
end;

procedure TTestXcomSavedBattleTurn.DovrebbeDareIlBonusDelMoraleDellUnitaGiocatrice;
var
  LUnit: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  for LUnit in FScene.Battle.Units do
    LUnit.RankInt := 0;
  Assert.AreEqual(100, FScene.Battle.GetMoraleModifier(FSoldier));
  FSoldier.RankInt := 2;
  Assert.AreEqual(120, FScene.Battle.GetMoraleModifier(FSoldier));
  FSoldier.RankInt := 3;
  Assert.AreEqual(130, FScene.Battle.GetMoraleModifier(FSoldier));
  FSoldier.RankInt := 4;
  Assert.AreEqual(150, FScene.Battle.GetMoraleModifier(FSoldier));
  FSoldier.RankInt := 5;
  Assert.AreEqual(175, FScene.Battle.GetMoraleModifier(FSoldier));
end;

procedure TTestXcomSavedBattleTurn.DovrebbeTrovareUnNodoDiPattuglia;
var
  LNode: TXcomNode;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FScene.Battle.Nodes.Count > 0, 'the scenario has nodes');
  LNode := FScene.Battle.GetPatrolNode(True, FAlien, nil);
  Assert.IsNotNull(LNode);
  Assert.IsNotNull(FScene.Battle.GetPatrolNode(False, FAlien, LNode), 'the next node from there');
end;

procedure TTestXcomSavedBattleTurn.DovrebbeTrovareUnNodoDOriginePerUnaUnita;
var
  LRank: Integer;
  LFound: Integer;
begin
  if not Ready then
    Exit;
  LFound := 0;
  for LRank := 0 to 8 do
    if Assigned(FScene.Battle.GetSpawnNode(LRank, FAlien)) then
      Inc(LFound);
  Assert.IsTrue(LFound > 0, 'some rank has a place to spawn');
end;

procedure TTestXcomSavedBattleTurn.DovrebbeCambiareLatoEContareITurni;
var
  LTurn: Integer;
  LRounds: Integer;
begin
  LRounds := 0;
  if not Ready then
    Exit;
  LTurn := FScene.Battle.Turn;
  FScene.Battle.EndTurn;
  Assert.AreEqual(FACTION_HOSTILE, FScene.Battle.Side);
  while (FScene.Battle.Turn = LTurn) and (LRounds < 4) do
  begin
    FScene.Battle.EndTurn;
    Inc(LRounds);
  end;
  Assert.IsTrue(FScene.Battle.Turn > LTurn, 'a full round is a new turn');
  Assert.AreEqual(FACTION_PLAYER, FScene.Battle.Side);
end;

end.
