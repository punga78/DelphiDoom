{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the overlap of     }
{  items against a copy of the method that InventoryState had                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.OverlapItemsParity;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('XcomBattle')]
  TTestXcomOverlapItemsParity = class
  public
    [Test]
    procedure DovrebbeDareLaStessaRispostaDellaSchermata;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Yaml.Types, DelphiDoom.Yaml.Intf,
  DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomMod.Armor,
  DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomMod.RuleInventory, DelphiDoom.XcomMod.RuleUnit,
  DelphiDoom.XcomMod.ModOffsets, DelphiDoom.XcomMod.UnitStats, DelphiDoom.XcomMod.RulesetSettings,
  DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Intf, DelphiDoom.XcomBattle.Context,
  DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.InventoryRules, DelphiDoom.Tests.XcomBattle.Model;

type
  /// <summary>The sizes of the shared sets that the rules ask for</summary>
  TOverlapShared = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

function TOverlapShared.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TOverlapShared.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 30;
end;

/// <summary>TXcomInventoryState.OverlapItems before it was removed</summary>
function OldOverlapItems(const AUnit: TXcomBattleUnit; const AItem: TXcomBattleItem;
  const ASlot: TXcomRuleInventory; AX, AY: Integer): Boolean;
var
  LItem: TXcomBattleItem;
begin
  Result := False;
  if ASlot.InventoryType <> INV_GROUND then
  begin
    for LItem in AUnit.Inventory do
      if (LItem.Slot = ASlot) and LItem.OccupiesSlot(AX, AY, AItem) then
        Exit(True);
  end
  else if Assigned(AUnit.Tile) then
    for LItem in AUnit.Tile.Inventory do
      if LItem.OccupiesSlot(AX, AY, AItem) then
        Exit(True);
end;

function Yaml(const AText: string): IYamlNode;
begin
  Result := TYamlFactory.CreateParser.Load(YamlStringToText(AText));
end;

procedure TTestXcomOverlapItemsParity.DovrebbeDareLaStessaRispostaDellaSchermata;
const
  ITEMS = 5;
  ROUNDS = 3000;
var
  LOffsets: TXcomModOffsets;
  LRules: TObjectList<TXcomRuleItem>;
  LSlots: TObjectList<TXcomRuleInventory>;
  LItems: TObjectList<TXcomBattleItem>;
  LArmor: TXcomArmor;
  LUnitRules: TXcomRuleUnit;
  LUnit: TXcomBattleUnit;
  LTile: TXcomTile;
  LContext: IXcomBattleContext;
  LItem, LProbe: TXcomBattleItem;
  LSlot: TXcomRuleInventory;
  LRule: TXcomRuleItem;
  LAdjustment: TXcomStatAdjustment;
  LNode: IYamlNode;
  LId, LRound, LIndex, LX, LY, LTrue, LFalse: Integer;
  LExpected: Boolean;
begin
  RandSeed := 259;
  LTrue := 0;
  LFalse := 0;
  LId := 1;
  LOffsets := TXcomModOffsets.Create([TXcomModData.Make('master', 0, 1000)], 0, TOverlapShared.Create);
  LRules := TObjectList<TXcomRuleItem>.Create(True);
  LSlots := TObjectList<TXcomRuleInventory>.Create(True);
  LItems := TObjectList<TXcomBattleItem>.Create(True);
  LArmor := TXcomArmor.Create('STR_TEST_ARMOR');
  LUnitRules := TXcomRuleUnit.Create('STR_TEST_UNIT');
  LUnit := nil;
  LTile := nil;
  try
    for LIndex := 1 to 3 do
    begin
      LNode := Yaml(Format('{type: I%d, battleType: 4, invWidth: %d, invHeight: %d}', [LIndex, LIndex, 4 - LIndex]));
      LRule := TXcomRuleItem.Create(Format('I%d', [LIndex]));
      LRules.Add(LRule);
      LRule.Load(LNode, LOffsets, 1);
    end;
    // two slots of the body, a hand and the ground
    for LIndex := 0 to 3 do
    begin
      LSlot := TXcomRuleInventory.Create(Format('S%d', [LIndex]));
      LSlots.Add(LSlot);
      LSlot.Load(Yaml(Format('{id: S%d, type: %d}', [LIndex, Ord(LIndex = 2) + 2 * Ord(LIndex = 3)])), 1);
    end;
    Assert.AreEqual(INV_GROUND, LSlots[3].InventoryType);
    LArmor.Load(Yaml('{type: A, size: 1, loftempsSet: [1], stats: {tu: 0}}'));
    LUnitRules.Load(Yaml('{type: U, stats: {tu: 50}}'), LOffsets);
    LAdjustment := Default(TXcomStatAdjustment);
    LContext := TXcomBattleContext.Create(TScriptedRandom.Create([]));
    LUnit := TXcomBattleUnit.Create(LContext, LUnitRules, FACTION_PLAYER, 1, LArmor, LAdjustment, 0);
    LTile := TXcomTile.Create(TXcomPosition.Make(0, 0, 0), LContext);
    for LIndex := 0 to ITEMS do
      LItems.Add(TXcomBattleItem.Create(LRules[LIndex mod LRules.Count], LId));
    LProbe := LItems[ITEMS];
    for LRound := 1 to ROUNDS do
    begin
      LUnit.Inventory.Clear;
      LTile.Inventory.Clear;
      // without a tile the ground is empty
      if Random(4) = 0 then
        LUnit.SetTile(nil)
      else
        LUnit.SetTile(LTile);
      for LIndex := 0 to ITEMS - 1 do
      begin
        LItem := LItems[LIndex];
        LItem.Slot := LSlots[Random(LSlots.Count)];
        LItem.SlotX := Random(5);
        LItem.SlotY := Random(5);
        case Random(3) of
          0: LUnit.Inventory.Add(LItem);
          1: LTile.Inventory.Add(LItem);
        end;
      end;
      LSlot := LSlots[Random(LSlots.Count)];
      LX := Random(6);
      LY := Random(6);
      LExpected := OldOverlapItems(LUnit, LProbe, LSlot, LX, LY);
      Assert.AreEqual(LExpected, TXcomInventoryRules.OverlapItems(LUnit, LProbe, LSlot, LX, LY),
        Format('giro %d', [LRound]));
      if LExpected then
        Inc(LTrue)
      else
        Inc(LFalse);
    end;
    Assert.IsTrue((LTrue > 300) and (LFalse > 300), Format('%d veri, %d falsi', [LTrue, LFalse]));
  finally
    if Assigned(LUnit) then
      LUnit.Inventory.Clear;
    if Assigned(LTile) then
      LTile.Inventory.Clear;
    LItems.Free;
    LTile.Free;
    LUnit.Free;
    LUnitRules.Free;
    LArmor.Free;
    LSlots.Free;
    LRules.Free;
    LOffsets.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomOverlapItemsParity);

end.
