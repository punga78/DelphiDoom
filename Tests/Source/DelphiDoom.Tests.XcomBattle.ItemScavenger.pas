{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the aliens that     }
{  pick up the items dropped on the ground (ItemScavenger), on a saved battle   }
{  of the scenarios                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.ItemScavenger;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.XcomMod.MapBlock,
  DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.Action, DelphiDoom.XcomBattle.ItemScavenger, DelphiDoom.Tests.XcomBattle.Scene;

type
  [TestFixture]
  [Category('xcom-battle')]
  [Category('xcom-battle-state')]
  TTestXcomItemScavenger = class(TObject)
  strict private
    FScene: TXcomBattleScene;
    FAction: TXcomBattleAction;
    FScavenger: TXcomItemScavenger;
    FActor: TXcomBattleUnit;
    FRifle: TXcomRuleItem;
    FClip: TXcomRuleItem;
    function Ready: Boolean;
    function FreeNeighbour: TXcomPosition;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRaccogliereUnArmaConLeMunizioniSeCiStaSopra;
    [Test]
    procedure DovrebbeCamminareVersoUnOggettoPreziosoVicino;
    [Test]
    procedure DovrebbeIgnorareUnArmaSenzaMunizioniCompatibili;
    [Test]
    procedure DovrebbeIgnorareLOggettoSeVedeUnNemico;
    [Test]
    procedure DovrebbeIgnorareLeMunizioniSenzaUnArmaCompatibile;
    [Test]
    procedure DovrebbeCaricareLArmaInManoConLeMunizioniRaccolte;
    [Test]
    procedure DovrebbeNonFareNullaPerUnTerrorista;
    [Test]
    procedure DovrebbeRifiutareSeNonHaTempoUnita;
    [Test]
    procedure DovrebbeRifiutareSeNonHaPostoNelloZaino;
    [Test]
    procedure DovrebbeMettereUnaGranataNellaCintura;
    [Test]
    procedure DovrebbeMettereUnaMedikitNelloZaino;
    [Test]
    procedure DovrebbeMettereUnaSondaMentaleNellaManoSinistra;
    [Test]
    procedure DovrebbeMettereUnArmaNellaManoDestra;
    [Test]
    procedure DovrebbeRifiutareUnArmaSeLaManoDestraEPiena;
    [Test]
    procedure DovrebbeMettereLeMunizioniNellaCinturaSeLArmaECarica;
    [Test]
    procedure DovrebbeRifiutareUnOggettoDiUnTipoCheNonSiRaccoglie;
  end;

implementation

function TTestXcomItemScavenger.Ready: Boolean;
begin
  Result := Assigned(FScene);
  if not Result then
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
end;

procedure TTestXcomItemScavenger.Setup;
begin
  FScene := TXcomBattleScene.TryCreate('g03_2');
  if not Assigned(FScene) then
    Exit;
  // the attraction of the items of TFTD is 4 at most (never worth a step): rules made by hand
  FRifle := FScene.MakeRules('{type: T_RIFLE, battleType: 1, clipSize: -1, compatibleAmmo: [T_CLIP], attraction: 20, ' +
    'invWidth: 2, invHeight: 3}');
  FClip := FScene.MakeRules('{type: T_CLIP, battleType: 2, clipSize: 20, attraction: 10, invWidth: 1, invHeight: 2}');
  FScavenger := TXcomItemScavenger.Create(FScene.Battlescape);
  FActor := FScene.FindWalker(FACTION_HOSTILE);
  FAction := TXcomBattleAction.Create;
  if Assigned(FActor) then
  begin
    // an alien with empty hands, belt and backpack, that sees nobody and has time units
    FActor.Inventory.Clear;
    FActor.ClearVisibleUnits;
    FActor.SetTimeUnits(60);
    FAction.Actor := FActor;
  end;
end;

procedure TTestXcomItemScavenger.TearDown;
begin
  FAction.Free;
  FScavenger.Free;
  FScene.Free;
end;

function TTestXcomItemScavenger.FreeNeighbour: TXcomPosition;
var
  LOffsetX: Integer;
  LTile: TXcomTile;
begin
  for LOffsetX := 1 to 3 do
  begin
    Result := FActor.Position + TXcomPosition.Make(LOffsetX, 0, 0);
    LTile := FScene.Battle.TileAt(Result);
    if Assigned(LTile) and (not Assigned(LTile.CurrentUnit)) then
      Exit;
  end;
  Result := FActor.Position + TXcomPosition.Make(-1, 0, 0);
end;

procedure TTestXcomItemScavenger.DovrebbeRaccogliereUnArmaConLeMunizioniSeCiStaSopra;
var
  LWeapon: TXcomRuleItem;
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LWeapon := FRifle;
  FScene.Give(FClip, FActor, 'STR_BELT');
  LDropped := FScene.DropOnGround(LWeapon, FActor.Position);
  FScavenger.FindItem(FAction);
  Assert.AreSame(FActor, LDropped.Owner, 'the alien took the weapon');
  Assert.AreEqual(BA_NONE, FAction.ActionType, 'no need to walk');
end;

procedure TTestXcomItemScavenger.DovrebbeCamminareVersoUnOggettoPreziosoVicino;
var
  LWeapon: TXcomRuleItem;
  LDropped: TXcomBattleItem;
  LPosition: TXcomPosition;
begin
  if not Ready then
    Exit;
  LWeapon := FRifle;
  FScene.Give(FClip, FActor, 'STR_BELT');
  LPosition := FreeNeighbour;
  LDropped := FScene.DropOnGround(LWeapon, LPosition);
  FScavenger.FindItem(FAction);
  Assert.AreEqual(BA_WALK, FAction.ActionType);
  Assert.IsTrue(LPosition = FAction.Target);
  Assert.IsNull(LDropped.Owner);
end;

procedure TTestXcomItemScavenger.DovrebbeIgnorareUnArmaSenzaMunizioniCompatibili;
var
  LWeapon: TXcomRuleItem;
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LWeapon := FRifle;
  LDropped := FScene.DropOnGround(LWeapon, FActor.Position);
  LDropped.SetAmmoItem(nil);
  FScavenger.FindItem(FAction);
  Assert.IsNull(LDropped.Owner, 'a gun with no clip and no clip to put in it is left');
  Assert.AreEqual(BA_NONE, FAction.ActionType);
end;

procedure TTestXcomItemScavenger.DovrebbeIgnorareLOggettoSeVedeUnNemico;
var
  LWeapon: TXcomRuleItem;
  LDropped: TXcomBattleItem;
  LEnemy: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  LWeapon := FRifle;
  FScene.Give(FClip, FActor, 'STR_BELT');
  LDropped := FScene.DropOnGround(LWeapon, FActor.Position);
  LEnemy := FScene.FindWalker(FACTION_PLAYER);
  Assert.IsNotNull(LEnemy);
  FActor.AddToVisibleUnits(LEnemy);
  FScavenger.FindItem(FAction);
  Assert.IsNull(LDropped.Owner, 'with a target in sight nothing is worth a detour');
end;

procedure TTestXcomItemScavenger.DovrebbeIgnorareLeMunizioniSenzaUnArmaCompatibile;
var
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LDropped := FScene.DropOnGround(FClip, FActor.Position);
  FScavenger.FindItem(FAction);
  Assert.IsNull(LDropped.Owner, 'a clip without a gun is left');
end;

procedure TTestXcomItemScavenger.DovrebbeCaricareLArmaInManoConLeMunizioniRaccolte;
var
  LWeapon: TXcomRuleItem;
  LHeld: TXcomBattleItem;
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LWeapon := FRifle;
  LHeld := FScene.Give(LWeapon, FActor, 'STR_RIGHT_HAND');
  LHeld.SetAmmoItem(nil);
  LDropped := FScene.DropOnGround(FClip, FActor.Position);
  Assert.AreEqual(0, FScavenger.TakeItemFromGround(LDropped, FAction));
  Assert.AreSame(LDropped, LHeld.AmmoItem, 'the clip went into the gun');
  Assert.AreEqual(54, FActor.TimeUnits, 'six time units spent');
end;

procedure TTestXcomItemScavenger.DovrebbeNonFareNullaPerUnTerrorista;
var
  LUnit: TXcomBattleUnit;
  LTerrorist: TXcomBattleUnit;
  LWeapon: TXcomRuleItem;
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LTerrorist := nil;
  for LUnit in FScene.Battle.Units do
    if LUnit.RankString = 'STR_LIVE_TERRORIST' then
      LTerrorist := LUnit;
  LUnit := LTerrorist;
  if not Assigned(LUnit) then
  begin
    TTestSkip.Ignore('The scenario has no terrorist');
    Exit;
  end;
  LWeapon := FRifle;
  LDropped := FScene.DropOnGround(LWeapon, LUnit.Position);
  FAction.Actor := LUnit;
  FScavenger.FindItem(FAction);
  Assert.IsNull(LDropped.Owner);
end;

procedure TTestXcomItemScavenger.DovrebbeRifiutareSeNonHaTempoUnita;
var
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LDropped := FScene.DropOnGround(FClip,
    FActor.Position);
  FActor.SetTimeUnits(5);
  Assert.AreEqual(1, FScavenger.TakeItemFromGround(LDropped, FAction));
  Assert.IsNull(LDropped.Owner);
end;

procedure TTestXcomItemScavenger.DovrebbeRifiutareSeNonHaPostoNelloZaino;
var
  LDropped: TXcomBattleItem;
  LIndex: Integer;
begin
  if not Ready then
    Exit;
  LDropped := FScene.DropOnGround(FRifle, FActor.Position);
  // thirty clips fill the 25 squares of the inventory
  for LIndex := 1 to 30 do
    FScene.Give(FClip, FActor, 'STR_BELT');
  Assert.AreEqual(2, FScavenger.TakeItemFromGround(LDropped, FAction));
  Assert.IsNull(LDropped.Owner);
end;

procedure TTestXcomItemScavenger.DovrebbeMettereUnaGranataNellaCintura;
var
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LDropped := FScene.DropOnGround(FScene.BestRules(TXcomRuleItem.BT_GRENADE), FActor.Position);
  Assert.AreEqual(0, FScavenger.TakeItemFromGround(LDropped, FAction));
  Assert.AreSame(FActor, LDropped.Owner);
  Assert.AreEqual('STR_BELT', LDropped.Slot.Id);
end;

procedure TTestXcomItemScavenger.DovrebbeMettereUnaMedikitNelloZaino;
var
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LDropped := FScene.DropOnGround(FScene.BestRules(TXcomRuleItem.BT_MEDIKIT), FActor.Position);
  Assert.AreEqual(0, FScavenger.TakeItemFromGround(LDropped, FAction));
  Assert.AreEqual('STR_BACK_PACK', LDropped.Slot.Id);
end;

procedure TTestXcomItemScavenger.DovrebbeMettereUnaSondaMentaleNellaManoSinistra;
var
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LDropped := FScene.DropOnGround(FScene.BestRules(TXcomRuleItem.BT_MINDPROBE), FActor.Position);
  Assert.AreEqual(0, FScavenger.TakeItemFromGround(LDropped, FAction));
  Assert.AreEqual('STR_LEFT_HAND', LDropped.Slot.Id);
end;

procedure TTestXcomItemScavenger.DovrebbeMettereUnArmaNellaManoDestra;
var
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LDropped := FScene.DropOnGround(FRifle, FActor.Position);
  Assert.AreEqual(0, FScavenger.TakeItemFromGround(LDropped, FAction));
  Assert.AreEqual('STR_RIGHT_HAND', LDropped.Slot.Id);
end;

procedure TTestXcomItemScavenger.DovrebbeRifiutareUnArmaSeLaManoDestraEPiena;
var
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  FScene.Give(FRifle, FActor, 'STR_RIGHT_HAND');
  LDropped := FScene.DropOnGround(FRifle, FActor.Position);
  Assert.AreEqual(3, FScavenger.TakeItemFromGround(LDropped, FAction), 'it does not fit');
  Assert.IsNull(LDropped.Owner);
end;

procedure TTestXcomItemScavenger.DovrebbeMettereLeMunizioniNellaCinturaSeLArmaECarica;
var
  LHeld: TXcomBattleItem;
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LHeld := FScene.Give(FRifle, FActor, 'STR_RIGHT_HAND');
  LHeld.SetAmmoItem(FScene.Give(FClip, FActor, 'STR_BELT'));
  LDropped := FScene.DropOnGround(FClip, FActor.Position);
  Assert.AreEqual(0, FScavenger.TakeItemFromGround(LDropped, FAction));
  Assert.AreEqual('STR_BELT', LDropped.Slot.Id);
end;

procedure TTestXcomItemScavenger.DovrebbeRifiutareUnOggettoDiUnTipoCheNonSiRaccoglie;
var
  LDropped: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LDropped := FScene.DropOnGround(FScene.BestRules(TXcomRuleItem.BT_FLARE), FActor.Position);
  Assert.AreEqual(3, FScavenger.TakeItemFromGround(LDropped, FAction));
  Assert.IsNull(LDropped.Owner);
end;

end.
