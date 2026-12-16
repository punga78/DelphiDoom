{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom strategy library - the stepper of the    }
{  productions on a ruleset made here (errors, crafts and materials)           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomStrategy.ProductionStepperUnits;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomSave.Base,
  DelphiDoom.XcomSave.SavedGame, DelphiDoom.XcomSave.Production, DelphiDoom.XcomStrategy.ProductionStepper;

type
  [TestFixture]
  [Category('xcom-strategy')]
  TTestXcomProductionStepperUnits = class(TObject)
  strict private
    FRuleset: TXcomRuleset;
    FGame: TXcomSavedGame;
    FBase: TXcomBase;
    FStepper: TXcomProductionStepper;
    function Production(const AName: string; AAmount: Integer): TXcomProduction;
  public
    /// <summary>A base with money and a stepper over a small ruleset</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game, the stepper and the ruleset</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A stepper needs the ruleset</summary>
    [Test]
    procedure DovrebbeSollevareEccezioneSeIlRulesetENil;
    /// <summary>The materials missing from the storage stop one more unit</summary>
    [Test]
    procedure DovrebbeDireCheMancanoIMaterialiDelMagazzino;
    /// <summary>The crafts that are required count as materials</summary>
    [Test]
    procedure DovrebbeContareIVelivoliRichiestiComeMateriali;
    /// <summary>Starting a unit that needs a craft dismantles the first one of that type</summary>
    [Test]
    procedure DovrebbeSmontareIlVelivoloRichiestoAllAvvio;
    /// <summary>A craft that the ruleset does not know is an error when it is delivered</summary>
    [Test]
    procedure DovrebbeSollevareEccezioneSeIlVelivoloProdottoESconosciuto;
    /// <summary>An item that the ruleset does not know is an error when it is delivered</summary>
    [Test]
    procedure DovrebbeSollevareEccezioneSeLOggettoProdottoESconosciuto;
    /// <summary>The amount reached completes the production and the item goes to the storage</summary>
    [Test]
    procedure DovrebbeCompletareLaProduzioneEConsegnareLOggetto;
    /// <summary>The amount produced can be sold, the money is the sell cost of the units</summary>
    [Test]
    procedure DovrebbeVendereLOggettoProdottoSeRichiesto;
    /// <summary>Without materials for the next unit the step says so</summary>
    [Test]
    procedure DovrebbeFermarsiSenzaMaterialiPerLaProssimaUnita;
    /// <summary>Without money for the next unit the step says so</summary>
    [Test]
    procedure DovrebbeFermarsiSenzaFondiPerLaProssimaUnita;
    /// <summary>Several units due in one step: the one that cannot start stops the loop for lack of materials</summary>
    [Test]
    procedure DovrebbeFermarsiASecondaUnitaSenzaMateriali;
    /// <summary>Several units due in one step: the one that cannot start stops the loop for lack of money</summary>
    [Test]
    procedure DovrebbeFermarsiASecondaUnitaSenzaFondi;
  end;

implementation

uses
  System.Types, DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.ModOffsets, DelphiDoom.XcomSave.Craft, DelphiDoom.XcomStrategy.Types;

type
  /// <summary>The sizes of the shared sets that a ruleset asks for (none of the rules of the test uses them)</summary>
  TStepperShared = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

const
  RULES =
    'items: [{type: STR_METAL, size: 0.1}, {type: STR_WIDGET, size: 0.1, costSell: 50}], ' +
    'crafts: [{type: STR_BOAT}], ' +
    'manufacture: [' +
    '{name: STR_HULL, space: 1, time: 10, cost: 100, requiredItems: {STR_METAL: 2}, producedItems: {STR_WIDGET: 1}}, ' +
    '{name: STR_FROM_BOAT, space: 1, time: 10, cost: 100, requiredItems: {STR_BOAT: 1}, producedItems: {STR_WIDGET: 1}}, ' +
    '{name: STR_NEW_BOAT, category: STR_CRAFT, space: 1, time: 10, cost: 100, producedItems: {STR_BOAT: 1}}, ' +
    '{name: STR_GHOST_BOAT, category: STR_CRAFT, space: 1, time: 10, cost: 100, producedItems: {STR_GHOST: 1}}, ' +
    '{name: STR_GHOST_ITEM, space: 1, time: 10, cost: 100, producedItems: {STR_GHOST: 1}}]';

{ TStepperShared }

function TStepperShared.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TStepperShared.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 100;
end;

{ TTestXcomProductionStepperUnits }

procedure TTestXcomProductionStepperUnits.Setup;
begin
  FRuleset := TXcomRuleset.Create(TStepperShared.Create);
  FRuleset.SetMods(TArray<TXcomModData>.Create(TXcomModData.Make('master', 0, 1000)), 0);
  FRuleset.LoadFile(TYamlFactory.CreateParser.Load(TEncoding.UTF8.GetBytes('{' + RULES + '}')));
  FGame := TXcomSavedGame.Create;
  FGame.SetFunds(10000);
  FBase := TXcomBase.Create;
  FGame.Bases.Add(FBase);
  FStepper := TXcomProductionStepper.Create(FRuleset);
end;

procedure TTestXcomProductionStepperUnits.TearDown;
begin
  FStepper.Free;
  FGame.Free;
  FRuleset.Free;
end;

function TTestXcomProductionStepperUnits.Production(const AName: string; AAmount: Integer): TXcomProduction;
begin
  Result := TXcomProduction.Create(FRuleset.Manufacture.Find(AName), AAmount);
  FBase.Productions.Add(Result);
end;

procedure TTestXcomProductionStepperUnits.DovrebbeSollevareEccezioneSeIlRulesetENil;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomProductionStepper.Create(nil);
    end, EArgumentNilException);
end;

procedure TTestXcomProductionStepperUnits.DovrebbeDireCheMancanoIMaterialiDelMagazzino;
var
  LProduction: TXcomProduction;
begin
  LProduction := Production('STR_HULL', 1);
  Assert.IsFalse(FStepper.HaveEnoughMaterialsForOneMoreUnit(LProduction, FBase));
  FBase.StorageItems.AddItem('STR_METAL', 2);
  Assert.IsTrue(FStepper.HaveEnoughMaterialsForOneMoreUnit(LProduction, FBase));
end;

procedure TTestXcomProductionStepperUnits.DovrebbeContareIVelivoliRichiestiComeMateriali;
var
  LProduction: TXcomProduction;
begin
  LProduction := Production('STR_FROM_BOAT', 1);
  Assert.IsFalse(FStepper.HaveEnoughMaterialsForOneMoreUnit(LProduction, FBase));
  FBase.Crafts.Add(TXcomCraft.Create(FRuleset.Crafts.Find('STR_BOAT'), FBase, 1));
  Assert.IsTrue(FStepper.HaveEnoughMaterialsForOneMoreUnit(LProduction, FBase));
end;

procedure TTestXcomProductionStepperUnits.DovrebbeSmontareIlVelivoloRichiestoAllAvvio;
var
  LProduction: TXcomProduction;
begin
  LProduction := Production('STR_FROM_BOAT', 1);
  FBase.Crafts.Add(TXcomCraft.Create(FRuleset.Crafts.Find('STR_BOAT'), FBase, 1));
  FStepper.StartItem(LProduction, FBase, FGame);
  Assert.AreEqual(0, Integer(FBase.Crafts.Count));
  Assert.AreEqual(Int64(9900), FGame.Funds);
end;

procedure TTestXcomProductionStepperUnits.DovrebbeSollevareEccezioneSeIlVelivoloProdottoESconosciuto;
var
  LProduction: TXcomProduction;
begin
  LProduction := Production('STR_GHOST_BOAT', 1);
  LProduction.AssignedEngineers := 10;
  Assert.WillRaise(
    procedure
    begin
      FStepper.Step(LProduction, FBase, FGame);
    end, EXcomStrategyException);
end;

procedure TTestXcomProductionStepperUnits.DovrebbeSollevareEccezioneSeLOggettoProdottoESconosciuto;
var
  LProduction: TXcomProduction;
begin
  LProduction := Production('STR_GHOST_ITEM', 1);
  LProduction.AssignedEngineers := 10;
  Assert.WillRaise(
    procedure
    begin
      FStepper.Step(LProduction, FBase, FGame);
    end, EXcomStrategyException);
end;

procedure TTestXcomProductionStepperUnits.DovrebbeCompletareLaProduzioneEConsegnareLOggetto;
var
  LProduction: TXcomProduction;
begin
  LProduction := Production('STR_HULL', 1);
  LProduction.AssignedEngineers := 10;
  Assert.AreEqual(Ord(ppComplete), Ord(FStepper.Step(LProduction, FBase, FGame)));
  Assert.AreEqual(1, FBase.StorageItems.GetItem('STR_WIDGET'));
end;

procedure TTestXcomProductionStepperUnits.DovrebbeVendereLOggettoProdottoSeRichiesto;
var
  LProduction: TXcomProduction;
begin
  LProduction := Production('STR_HULL', 1);
  LProduction.AssignedEngineers := 10;
  LProduction.SellItems := True;
  FStepper.Step(LProduction, FBase, FGame);
  Assert.AreEqual(0, FBase.StorageItems.GetItem('STR_WIDGET'));
  Assert.AreEqual(Int64(10050), FGame.Funds);
end;

procedure TTestXcomProductionStepperUnits.DovrebbeFermarsiSenzaMaterialiPerLaProssimaUnita;
var
  LProduction: TXcomProduction;
begin
  LProduction := Production('STR_HULL', 5);
  LProduction.AssignedEngineers := 10;
  Assert.AreEqual(Ord(ppNotEnoughMaterials), Ord(FStepper.Step(LProduction, FBase, FGame)));
end;

procedure TTestXcomProductionStepperUnits.DovrebbeFermarsiSenzaFondiPerLaProssimaUnita;
var
  LProduction: TXcomProduction;
begin
  LProduction := Production('STR_HULL', 5);
  LProduction.AssignedEngineers := 10;
  FGame.SetFunds(0);
  Assert.AreEqual(Ord(ppNotEnoughMoney), Ord(FStepper.Step(LProduction, FBase, FGame)));
end;

procedure TTestXcomProductionStepperUnits.DovrebbeFermarsiASecondaUnitaSenzaMateriali;
var
  LProduction: TXcomProduction;
begin
  LProduction := Production('STR_HULL', 5);
  LProduction.TimeSpent := 5;
  LProduction.AssignedEngineers := 25;
  Assert.AreEqual(Ord(ppNotEnoughMaterials), Ord(FStepper.Step(LProduction, FBase, FGame)));
  Assert.AreEqual(1, FBase.StorageItems.GetItem('STR_WIDGET'), 'the first unit was delivered');
end;

procedure TTestXcomProductionStepperUnits.DovrebbeFermarsiASecondaUnitaSenzaFondi;
var
  LProduction: TXcomProduction;
begin
  LProduction := Production('STR_HULL', 5);
  LProduction.TimeSpent := 5;
  LProduction.AssignedEngineers := 25;
  FBase.StorageItems.AddItem('STR_METAL', 20);
  FGame.SetFunds(0);
  Assert.AreEqual(Ord(ppNotEnoughMoney), Ord(FStepper.Step(LProduction, FBase, FGame)));
  Assert.AreEqual(1, FBase.StorageItems.GetItem('STR_WIDGET'), 'the first unit was delivered');
end;
initialization
  TDUnitX.RegisterTestFixture(TTestXcomProductionStepperUnits);

end.
