{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - statistics the port adds to the C    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.PortUnitStats;

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>TWarPortUnitStats: the unit types the C has no statistics for and the levels of DATA.WAR use (issue 253)</summary>
  [TestFixture]
  [Category('war')]
  TTestWarPortUnitStats = class(TObject)
  public
    [Test]
    procedure DovrebbeDareLeStatisticheDellUnitaFerita;
    [Test]
    procedure DovrebbeDareFalsoPerUnTipoCheLeTabelleDelCConoscono;
    [Test]
    procedure DovrebbeDareFalsoPerUnTipoSenzaStatistiche;
    [Test]
    procedure DovrebbeNonAggiungereTipiOltreLeUnitaFerite;
  end;

implementation

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Map.Types, DelphiDoom.War.Map.PortUnitStats, DelphiDoom.War.Map.UnitData;

{ TTestWarPortUnitStats }

procedure TTestWarPortUnitStats.DovrebbeDareLeStatisticheDellUnitaFerita;
var
  LStats: TWarUnitStats;
begin
  Assert.IsTrue(TWarPortUnitStats.TryGet(WAR_UNIT_WOUNDED, LStats));
  Assert.AreEqual<Integer>(WAR_UNIT_WOUNDED, LStats.UnitType);
  Assert.AreEqual<Integer>(60, LStats.Hp);
  Assert.AreEqual<Integer>(0, LStats.Armor);
  Assert.AreEqual<Integer>(2, LStats.Sight);
  Assert.AreEqual<Integer>(-1, LStats.MinDamage);
  Assert.AreEqual<Integer>(-1, LStats.RndDamage);
  Assert.AreEqual<Integer>(-1, LStats.Mana);
  Assert.AreEqual<Integer>(-1, LStats.Decay);
end;

procedure TTestWarPortUnitStats.DovrebbeDareFalsoPerUnTipoCheLeTabelleDelCConoscono;
var
  LStats: TWarUnitStats;
begin
  Assert.IsFalse(TWarPortUnitStats.TryGet(WAR_UNIT_FOOTMAN, LStats));
  Assert.AreEqual<Integer>(0, LStats.Hp);
end;

procedure TTestWarPortUnitStats.DovrebbeDareFalsoPerUnTipoSenzaStatistiche;
var
  LStats: TWarUnitStats;
begin
  Assert.IsFalse(TWarPortUnitStats.TryGet(WAR_UNIT_DRAGON_CYCLOPS_GIANT, LStats));
  Assert.IsFalse(TWarPortUnitStats.TryGet(-1, LStats));
end;

procedure TTestWarPortUnitStats.DovrebbeNonAggiungereTipiOltreLeUnitaFerite;
var
  LIndex: Integer;
  LTable: Integer;
  LStats: TWarUnitStats;
  LInTables: Boolean;
  LOthers: Integer;
begin
  // the port table must not shadow the tables of the C: a type of both would be a second source of the same numbers
  LOthers := 0;
  for LIndex := 0 to WAR_UNIT_COUNT - 1 do
    if TWarPortUnitStats.TryGet(LIndex, LStats) then
    begin
      LInTables := False;
      for LTable := Low(WAR_UNIT_STATS) to High(WAR_UNIT_STATS) do
        if WAR_UNIT_STATS[LTable].UnitType = LIndex then
          LInTables := True;
      Assert.IsFalse(LInTables, 'tipo anche nelle tabelle del C');
      Inc(LOthers);
    end;
  Assert.AreEqual<Integer>(1, LOthers);
end;

end.
