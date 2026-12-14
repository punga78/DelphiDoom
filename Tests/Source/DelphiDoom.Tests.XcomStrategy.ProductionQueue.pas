{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom strategy library - the queue of the      }
{  productions of a base (issue 213), on a ruleset made here                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomStrategy.ProductionQueue;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomSave.Base,
  DelphiDoom.XcomSave.SavedGame, DelphiDoom.XcomSave.RulesetRules, DelphiDoom.XcomSave.ProductionOrder,
  DelphiDoom.XcomStrategy.ProductionQueue;

type
  [TestFixture]
  [Category('xcom-strategy')]
  TTestXcomProductionQueue = class(TObject)
  strict private
    FRuleset: TXcomRuleset;
    FRules: TXcomRulesetRules;
    FGame: TXcomSavedGame;
    FBase: TXcomBase;
    FQueue: TXcomProductionQueue;
    procedure Build(const AFacility: string);
    function Order(const AName: string; AAmount: Integer): TXcomProductionOrder;
  public
    /// <summary>A base with a workshop of ten places, eight engineers and money</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>An empty queue changes nothing</summary>
    [Test]
    procedure NonDovrebbeFareNullaSenzaOrdini;
    /// <summary>The first order starts with the engineers that fit, paying the first unit</summary>
    [Test]
    procedure DovrebbeAvviareIlPrimoOrdineConITecniciCheCiStanno;
    /// <summary>Without engineers the order waits</summary>
    [Test]
    procedure DovrebbeAspettareSenzaTecnici;
    /// <summary>Without materials the order waits, and the following ones wait behind it</summary>
    [Test]
    procedure DovrebbeAspettareSenzaMaterialiSenzaSaltareLaFila;
    /// <summary>Without money the order waits</summary>
    [Test]
    procedure DovrebbeAspettareSenzaFondi;
    /// <summary>A craft needs free hangars for all its units</summary>
    [Test]
    procedure DovrebbeAspettareUnHangarPerUnVelivolo;
    /// <summary>The sale and the infinite amount pass to the production</summary>
    [Test]
    procedure DovrebbePassareVenditaEQuantitaInfinita;
  end;

implementation

uses
  DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.ModOffsets,
  DelphiDoom.XcomSave.BaseFacility, DelphiDoom.XcomSave.Production;

type
  /// <summary>The sizes of the shared sets that a ruleset asks for (none of the rules of the test uses them)</summary>
  TQueueShared = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

const
  RULES =
    'facilities: [{type: STR_WORKSHOP, workshops: 10}, {type: STR_HANGAR, crafts: 1}], ' +
    'items: [{type: STR_METAL, size: 0.1}, {type: STR_WIDGET, size: 0.1}], ' +
    'crafts: [{type: STR_BOAT}], ' +
    'manufacture: [{name: STR_WIDGET, space: 3, time: 10, cost: 100}, ' +
    '{name: STR_HULL, space: 1, time: 10, cost: 100, requiredItems: {STR_METAL: 2}, producedItems: {STR_WIDGET: 1}}, ' +
    '{name: STR_BOAT, category: STR_CRAFT, space: 1, time: 10, cost: 100}]';

{ TQueueShared }

function TQueueShared.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TQueueShared.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 100;
end;

{ TTestXcomProductionQueue }

procedure TTestXcomProductionQueue.Setup;
begin
  FRuleset := TXcomRuleset.Create(TQueueShared.Create);
  FRuleset.SetMods(TArray<TXcomModData>.Create(TXcomModData.Make('master', 0, 1000)), 0);
  FRuleset.LoadFile(TYamlFactory.CreateParser.Load(TEncoding.UTF8.GetBytes('{' + RULES + '}')));
  FRules := TXcomRulesetRules.Create(FRuleset);
  FGame := TXcomSavedGame.Create;
  FGame.SetFunds(10000);
  FBase := TXcomBase.Create;
  FGame.Bases.Add(FBase);
  Build('STR_WORKSHOP');
  FBase.Engineers := 8;
  FQueue := TXcomProductionQueue.Create(FRuleset);
end;

procedure TTestXcomProductionQueue.TearDown;
begin
  FQueue.Free;
  FGame.Free;
  FRules.Free;
  FRuleset.Free;
end;

procedure TTestXcomProductionQueue.Build(const AFacility: string);
begin
  FBase.Facilities.Add(TXcomBaseFacility.Create(FRules.Facility(AFacility)));
end;

function TTestXcomProductionQueue.Order(const AName: string; AAmount: Integer): TXcomProductionOrder;
begin
  Result := TXcomProductionOrder.Create(FRuleset.Manufacture.Find(AName), AAmount);
  FBase.ProductionQueue.Add(Result);
end;

procedure TTestXcomProductionQueue.NonDovrebbeFareNullaSenzaOrdini;
begin
  Assert.IsNull(FQueue.StartNext(FBase, FGame));
  Assert.AreEqual(8, FBase.Engineers);
  Assert.AreEqual(Int64(10000), FGame.Funds);
  Assert.AreEqual(0, Integer(FBase.Productions.Count));
end;

procedure TTestXcomProductionQueue.DovrebbeAvviareIlPrimoOrdineConITecniciCheCiStanno;
var
  LProduction: TXcomProduction;
begin
  Order('STR_WIDGET', 4);
  LProduction := FQueue.StartNext(FBase, FGame);
  Assert.IsNotNull(LProduction);
  // ten places, three taken by the item
  Assert.AreEqual(7, LProduction.AssignedEngineers);
  Assert.AreEqual(1, FBase.Engineers);
  Assert.AreEqual(4, LProduction.AmountTotal);
  Assert.AreEqual(Int64(9900), FGame.Funds);
  Assert.AreEqual(0, Integer(FBase.ProductionQueue.Count));
  Assert.AreEqual(1, Integer(FBase.Productions.Count));
end;

procedure TTestXcomProductionQueue.DovrebbeAspettareSenzaTecnici;
begin
  FBase.Engineers := 0;
  Order('STR_WIDGET', 1);
  Assert.IsNull(FQueue.StartNext(FBase, FGame));
  Assert.AreEqual(1, Integer(FBase.ProductionQueue.Count));
end;

procedure TTestXcomProductionQueue.DovrebbeAspettareSenzaMaterialiSenzaSaltareLaFila;
begin
  Order('STR_HULL', 1);
  Order('STR_WIDGET', 1);
  Assert.IsNull(FQueue.StartNext(FBase, FGame));
  Assert.AreEqual(2, Integer(FBase.ProductionQueue.Count));
  Assert.AreEqual(Int64(10000), FGame.Funds);
  FBase.StorageItems.AddItem('STR_METAL', 2);
  Assert.IsNotNull(FQueue.StartNext(FBase, FGame));
  Assert.AreEqual(0, FBase.StorageItems.GetItem('STR_METAL'), 'i materiali lasciano il magazzino');
  Assert.AreEqual('STR_WIDGET', FBase.ProductionQueue[0].Rules.Name);
end;

procedure TTestXcomProductionQueue.DovrebbeAspettareSenzaFondi;
begin
  FGame.SetFunds(99);
  Order('STR_WIDGET', 1);
  Assert.IsNull(FQueue.StartNext(FBase, FGame));
  Assert.AreEqual(8, FBase.Engineers);
  Assert.AreEqual(1, Integer(FBase.ProductionQueue.Count));
end;

procedure TTestXcomProductionQueue.DovrebbeAspettareUnHangarPerUnVelivolo;
begin
  Order('STR_BOAT', 1);
  Assert.IsNull(FQueue.StartNext(FBase, FGame));
  Build('STR_HANGAR');
  Assert.IsNotNull(FQueue.StartNext(FBase, FGame));
  Order('STR_BOAT', 1);
  // free engineers again, so the hangar is the only reason to wait
  FBase.Engineers := 8;
  Assert.IsNull(FQueue.StartNext(FBase, FGame), 'l''hangar e'' del velivolo in produzione');
  Assert.AreEqual(8, FBase.Engineers);
end;

procedure TTestXcomProductionQueue.DovrebbePassareVenditaEQuantitaInfinita;
var
  LOrder: TXcomProductionOrder;
  LProduction: TXcomProduction;
begin
  LOrder := Order('STR_WIDGET', 2);
  LOrder.SellItems := True;
  LOrder.InfiniteAmount := True;
  LProduction := FQueue.StartNext(FBase, FGame);
  Assert.IsTrue(LProduction.SellItems);
  Assert.IsTrue(LProduction.InfiniteAmount);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomProductionQueue);

end.
