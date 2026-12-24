{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the areas of the   }
{  soldiers against copies of the two loops of AbortMissionState and of the    }
{  stage launcher                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.PlayerAreasParity;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('XcomBattle')]
  TTestXcomPlayerAreasParity = class
  public
    [Test]
    procedure DovrebbeContareComeLeDueSchermate;
  end;

implementation

uses
  System.SysUtils, System.Math, System.Rtti, System.Generics.Collections, DelphiDoom.Yaml.Types, DelphiDoom.Yaml.Intf,
  DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomMod.Armor,
  DelphiDoom.XcomMod.RuleUnit, DelphiDoom.XcomMod.MapData, DelphiDoom.XcomMod.MapDataSet,
  DelphiDoom.XcomMod.ModOffsets, DelphiDoom.XcomMod.UnitStats, DelphiDoom.XcomMod.RulesetSettings,
  DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Intf, DelphiDoom.XcomBattle.Context,
  DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.SavedBattleGame, DelphiDoom.XcomBattle.PlayerAreas,
  DelphiDoom.Tests.XcomBattle.Model;

type
  /// <summary>The sizes of the shared sets that the rules ask for</summary>
  TAreasShared = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

function TAreasShared.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TAreasShared.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 30;
end;

/// <summary>TXcomStageLauncher.UnitsInExit before it was removed</summary>
function OldUnitsInExit(const ABattle: TXcomSavedBattleGame): Integer;
var
  LUnit: TXcomBattleUnit;
  LTile: TXcomTile;
  LFloor: TXcomMapData;
begin
  Result := 0;
  for LUnit in ABattle.Units do
  begin
    if (LUnit.OriginalFaction <> FACTION_PLAYER) or (LUnit.Status = STATUS_DEAD) or
      (LUnit.Status = STATUS_IGNORE_ME) then
      Continue;
    LTile := ABattle.TileAt(LUnit.Position);
    if not Assigned(LTile) then
      Continue;
    LFloor := LTile.MapData[XCOM_PART_FLOOR];
    if Assigned(LFloor) and (LFloor.SpecialType = 13) then
      Inc(Result);
  end;
end;

/// <summary>TXcomAbortMissionState.CountUnits before it was replaced</summary>
procedure OldCountUnits(const ABattle: TXcomSavedBattleGame; var AEntrance, AExit, AOutside: Integer);
var
  LUnit: TXcomBattleUnit;
  LTile: TXcomTile;
  LFloor: TXcomMapData;
  LSpecial: Integer;
begin
  for LUnit in ABattle.Units do
  begin
    if (LUnit.OriginalFaction <> FACTION_PLAYER) or (LUnit.Status = STATUS_DEAD) or
      (LUnit.Status = STATUS_IGNORE_ME) then
      Continue;
    LSpecial := -1;
    LTile := ABattle.TileAt(LUnit.Position);
    if Assigned(LTile) then
    begin
      LFloor := LTile.MapData[XCOM_PART_FLOOR];
      if Assigned(LFloor) then
        LSpecial := LFloor.SpecialType;
    end;
    if LSpecial = 1 then
      Inc(AEntrance)
    else if LSpecial = 13 then
      Inc(AExit)
    else
      Inc(AOutside);
  end;
end;

function Yaml(const AText: string): IYamlNode;
begin
  Result := TYamlFactory.CreateParser.Load(YamlStringToText(AText));
end;

procedure TTestXcomPlayerAreasParity.DovrebbeContareComeLeDueSchermate;
const
  UNITS = 12;
  SIZE = 4;
  ROUNDS = 2000;
  SPECIALS: array[0..3] of Integer = (0, 1, 13, 5);
  STATUSES: array[0..3] of Integer = (0, STATUS_DEAD, STATUS_IGNORE_ME, STATUS_UNCONSCIOUS);
var
  LOffsets: TXcomModOffsets;
  LArmor: TXcomArmor;
  LUnitRules: TXcomRuleUnit;
  LSet: TXcomMapDataSet;
  LFloors: array[0..3] of TXcomMapData;
  LBattle: TXcomSavedBattleGame;
  LContext: IXcomBattleContext;
  LUnit: TXcomBattleUnit;
  LAdjustment: TXcomStatAdjustment;
  LRtti: TRttiContext;
  LStatus: TRttiField;
  LInEntrance, LInExit, LIsOutside, LRound, LIndex, LEntrance, LExit, LOutside, LTotalEntrance, LTotalExit, LTotalOutside: Integer;
begin
  RandSeed := 259;
  LTotalEntrance := 0;
  LTotalExit := 0;
  LTotalOutside := 0;
  LStatus := LRtti.GetType(TXcomBattleUnit).GetField('FStatus');
  Assert.IsNotNull(LStatus);
  LOffsets := TXcomModOffsets.Create([TXcomModData.Make('master', 0, 1000)], 0, TAreasShared.Create);
  LArmor := TXcomArmor.Create('STR_TEST_ARMOR');
  LUnitRules := TXcomRuleUnit.Create('STR_TEST_UNIT');
  LSet := TXcomMapDataSet.Create('TEST');
  LBattle := nil;
  try
    LArmor.Load(Yaml('{type: A, size: 1, loftempsSet: [1], stats: {tu: 0}}'));
    LUnitRules.Load(Yaml('{type: U, stats: {tu: 50}}'), LOffsets);
    for LIndex := 0 to High(LFloors) do
    begin
      LFloors[LIndex] := LSet.AddObject;
      LFloors[LIndex].SetSpecialType(SPECIALS[LIndex], XCOM_PART_FLOOR);
    end;
    LContext := TXcomBattleContext.Create(TScriptedRandom.Create([]));
    LBattle := TXcomSavedBattleGame.Create(LContext);
    LBattle.InitMap(SIZE, SIZE, 1);
    LAdjustment := Default(TXcomStatAdjustment);
    for LIndex := 1 to UNITS do
      LBattle.Units.Add(TXcomBattleUnit.Create(LContext, LUnitRules,
        IfThen(LIndex > 9, FACTION_HOSTILE, FACTION_PLAYER), LIndex, LArmor, LAdjustment, 0));
    for LRound := 1 to ROUNDS do
    begin
      // some tiles have no floor
      for LIndex := 0 to SIZE * SIZE - 1 do
        if Random(4) = 0 then
          LBattle.TileByIndex(LIndex).SetMapData(nil, -1, -1, XCOM_PART_FLOOR)
        else
          LBattle.TileByIndex(LIndex).SetMapData(LFloors[Random(Length(LFloors))], 0, 0, XCOM_PART_FLOOR);
      for LUnit in LBattle.Units do
      begin
        // one column and one row are off the map
        LUnit.SetPosition(TXcomPosition.Make(Random(SIZE + 1), Random(SIZE + 1), 0));
        LStatus.SetValue(LUnit, STATUSES[Random(Length(STATUSES))]);
      end;
      LEntrance := 0;
      LExit := 0;
      LOutside := 0;
      OldCountUnits(LBattle, LEntrance, LExit, LOutside);
      TXcomPlayerAreas.Count(LBattle, LInEntrance, LInExit, LIsOutside);
      Assert.AreEqual(LEntrance, LInEntrance);
      Assert.AreEqual(LExit, LInExit);
      Assert.AreEqual(LOutside, LIsOutside);
      Assert.AreEqual(OldUnitsInExit(LBattle), LInExit);
      Inc(LTotalEntrance, LEntrance);
      Inc(LTotalExit, LExit);
      Inc(LTotalOutside, LOutside);
    end;
    Assert.IsTrue((LTotalEntrance > 500) and (LTotalExit > 500) and (LTotalOutside > 500));
  finally
    // the battle owns its units
    LBattle.Free;
    LSet.Free;
    LUnitRules.Free;
    LArmor.Free;
    LOffsets.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomPlayerAreasParity);

end.
