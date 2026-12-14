{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom saved game library - the data of the     }
{  comforts that OpenXcom does not have: the queue of productions of a base    }
{  and the saved equipments of the crafts (issue 213), on a ruleset made here  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSave.Comforts;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Yaml.Types, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.Ruleset,
  DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.SavedGame, DelphiDoom.XcomSave.RulesetRules,
  DelphiDoom.XcomSave.ItemContainer, DelphiDoom.XcomSave.CraftLoadouts, DelphiDoom.XcomSave.Settings.Intf;

type
  [TestFixture]
  [Category('xcom-save')]
  TTestXcomSaveComforts = class(TObject)
  strict private
    FRuleset: TXcomRuleset;
    FRules: TXcomRulesetRules;
    FSettings: IXcomSaveSettings;
    function SaveText(const AGame: TXcomSavedGame): TYamlText;
    function LoadGame(const AText: TYamlText): TXcomSavedGame;
  public
    /// <summary>A ruleset with two manufacture projects and no data of the game</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the ruleset</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>Without orders the node of the base is the one of OpenXcom</summary>
    [Test]
    procedure NonDovrebbeScrivereLaCodaSeEVuota;
    /// <summary>The orders survive a save and a load, in their order</summary>
    [Test]
    procedure DovrebbeSalvareERicaricareLaCoda;
    /// <summary>An order of something unknown is dropped</summary>
    [Test]
    procedure DovrebbeScartareUnOrdineSconosciuto;
    /// <summary>A slot keeps a copy of the items</summary>
    [Test]
    procedure DovrebbeTenereUnaCopiaDegliOggettiDiUnoSlot;
    /// <summary>A slot that is stored empty is empty</summary>
    [Test]
    procedure DovrebbeSvuotareUnoSlotSalvandoNessunOggetto;
    /// <summary>The slots are from 1 to 9</summary>
    [Test]
    procedure DovrebbeRifiutareUnoSlotFuoriIntervallo;
    /// <summary>Without loadouts the file of the saved game has no key of ours</summary>
    [Test]
    procedure NonDovrebbeScrivereGliEquipaggiamentiSeNonCeNeSono;
    /// <summary>The loadouts survive a save and a load of the whole game</summary>
    [Test]
    procedure DovrebbeSalvareERicaricareGliEquipaggiamentiConLaPartita;
  end;

implementation

uses
  DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.ModOffsets, DelphiDoom.XcomMod.Random,
  DelphiDoom.XcomSave.DefaultSettings, DelphiDoom.XcomSave.ProductionOrder;

type
  /// <summary>The sizes of the shared sets that a ruleset asks for (none of the rules of the test uses them)</summary>
  TComfortShared = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

const
  RULES =
    'manufacture: [{name: STR_WIDGET, space: 1, time: 10, cost: 100}, {name: STR_GADGET, space: 2, time: 5, cost: 7}]';

{ TComfortShared }

function TComfortShared.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TComfortShared.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 100;
end;

{ TTestXcomSaveComforts }

procedure TTestXcomSaveComforts.Setup;
begin
  FRuleset := TXcomRuleset.Create(TComfortShared.Create);
  FRuleset.SetMods(TArray<TXcomModData>.Create(TXcomModData.Make('master', 0, 1000)), 0);
  FRuleset.LoadFile(TYamlFactory.CreateParser.Load(TEncoding.UTF8.GetBytes('{' + RULES + '}')));
  FRules := TXcomRulesetRules.Create(FRuleset);
  FSettings := TXcomDefaultSaveSettings.Create;
end;

procedure TTestXcomSaveComforts.TearDown;
begin
  FRules.Free;
  FRuleset.Free;
end;

function TTestXcomSaveComforts.SaveText(const AGame: TXcomSavedGame): TYamlText;
var
  LInfo: TXcomSaveBriefInfo;
begin
  LInfo := Default(TXcomSaveBriefInfo);
  Result := AGame.Save(LInfo, FSettings, TXcomRandom.Create(1761));
end;

function TTestXcomSaveComforts.LoadGame(const AText: TYamlText): TXcomSavedGame;
begin
  Result := TXcomSavedGame.Create;
  try
    Result.Load(TYamlFactory.CreateParser.LoadAll(AText), FRuleset, FRules, FSettings, False,
      TXcomRandom.Create(1761));
  except
    Result.Free;
    raise;
  end;
end;

procedure TTestXcomSaveComforts.NonDovrebbeScrivereLaCodaSeEVuota;
var
  LBase: TXcomBase;
  LNode: IYamlNode;
begin
  LBase := TXcomBase.Create;
  try
    LNode := LBase.Save(FSettings);
    Assert.IsFalse(LNode.Child(YamlStringToText(TXcomBase.PRODUCTION_QUEUE_NAME)).IsDefined);
  finally
    LBase.Free;
  end;
end;

procedure TTestXcomSaveComforts.DovrebbeSalvareERicaricareLaCoda;
var
  LBase, LLoaded: TXcomBase;
  LOrder: TXcomProductionOrder;
  LNode: IYamlNode;
begin
  LLoaded := nil;
  LBase := TXcomBase.Create;
  try
    LOrder := TXcomProductionOrder.Create(FRuleset.Manufacture.Find('STR_GADGET'), 3);
    LOrder.SellItems := True;
    LBase.ProductionQueue.Add(LOrder);
    LOrder := TXcomProductionOrder.Create(FRuleset.Manufacture.Find('STR_WIDGET'), 1);
    LOrder.InfiniteAmount := True;
    LBase.ProductionQueue.Add(LOrder);
    LNode := LBase.Save(FSettings);
    LLoaded := TXcomBase.Create;
    LLoaded.Load(LNode, FRuleset, FRules, nil, FSettings, False, False, False);
    Assert.AreEqual(2, Integer(LLoaded.ProductionQueue.Count));
    Assert.AreEqual('STR_GADGET', LLoaded.ProductionQueue[0].Rules.Name);
    Assert.AreEqual(3, LLoaded.ProductionQueue[0].Amount);
    Assert.IsTrue(LLoaded.ProductionQueue[0].SellItems);
    Assert.IsFalse(LLoaded.ProductionQueue[0].InfiniteAmount);
    Assert.AreEqual('STR_WIDGET', LLoaded.ProductionQueue[1].Rules.Name);
    Assert.IsTrue(LLoaded.ProductionQueue[1].InfiniteAmount);
    Assert.IsFalse(LLoaded.ProductionQueue[1].SellItems);
  finally
    LLoaded.Free;
    LBase.Free;
  end;
end;

procedure TTestXcomSaveComforts.DovrebbeScartareUnOrdineSconosciuto;
var
  LBase: TXcomBase;
begin
  LBase := TXcomBase.Create;
  try
    LBase.Load(TYamlFactory.CreateParser.Load(TEncoding.UTF8.GetBytes(
      '{delphiDoomProductionQueue: [{item: STR_NOTHING, amount: 2}, {item: STR_WIDGET, amount: 4}]}')), FRuleset,
      FRules, nil, FSettings, False, False, False);
    Assert.AreEqual(1, Integer(LBase.ProductionQueue.Count));
    Assert.AreEqual(4, LBase.ProductionQueue[0].Amount);
  finally
    LBase.Free;
  end;
end;

procedure TTestXcomSaveComforts.DovrebbeTenereUnaCopiaDegliOggettiDiUnoSlot;
var
  LLoadouts: TXcomCraftLoadouts;
  LItems: TXcomItemContainer;
begin
  LItems := nil;
  LLoadouts := TXcomCraftLoadouts.Create;
  try
    LItems := TXcomItemContainer.Create;
    LItems.AddItem('STR_GUN', 2);
    Assert.IsNull(LLoadouts.Items(3));
    LLoadouts.Store(3, LItems);
    LItems.AddItem('STR_GUN', 5);
    Assert.AreEqual(2, LLoadouts.Items(3).GetItem('STR_GUN'));
    Assert.IsNull(LLoadouts.Items(2));
  finally
    LItems.Free;
    LLoadouts.Free;
  end;
end;

procedure TTestXcomSaveComforts.DovrebbeSvuotareUnoSlotSalvandoNessunOggetto;
var
  LLoadouts: TXcomCraftLoadouts;
  LItems: TXcomItemContainer;
begin
  LItems := nil;
  LLoadouts := TXcomCraftLoadouts.Create;
  try
    LItems := TXcomItemContainer.Create;
    LItems.AddItem('STR_GUN', 2);
    LLoadouts.Store(1, LItems);
    LItems.RemoveItem('STR_GUN', 2);
    LLoadouts.Store(1, LItems);
    Assert.IsNull(LLoadouts.Items(1));
  finally
    LItems.Free;
    LLoadouts.Free;
  end;
end;

procedure TTestXcomSaveComforts.DovrebbeRifiutareUnoSlotFuoriIntervallo;
var
  LLoadouts: TXcomCraftLoadouts;
begin
  LLoadouts := TXcomCraftLoadouts.Create;
  try
    Assert.WillRaise(
      procedure
      begin
        LLoadouts.Items(0);
      end, EArgumentOutOfRangeException);
    Assert.WillRaise(
      procedure
      begin
        LLoadouts.Items(TXcomCraftLoadouts.SLOT_COUNT + 1);
      end, EArgumentOutOfRangeException);
  finally
    LLoadouts.Free;
  end;
end;

procedure TTestXcomSaveComforts.NonDovrebbeScrivereGliEquipaggiamentiSeNonCeNeSono;
var
  LGame: TXcomSavedGame;
begin
  LGame := TXcomSavedGame.Create;
  try
    Assert.IsFalse(string(SaveText(LGame)).Contains(TXcomCraftLoadouts.NODE_NAME));
  finally
    LGame.Free;
  end;
end;

procedure TTestXcomSaveComforts.DovrebbeSalvareERicaricareGliEquipaggiamentiConLaPartita;
var
  LGame, LLoaded: TXcomSavedGame;
  LItems: TXcomItemContainer;
begin
  LItems := nil;
  LLoaded := nil;
  LGame := TXcomSavedGame.Create;
  try
    LItems := TXcomItemContainer.Create;
    LItems.AddItem('STR_GUN', 2);
    LItems.AddItem('STR_CLIP', 6);
    LGame.CraftLoadouts.Store(9, LItems);
    LLoaded := LoadGame(SaveText(LGame));
    Assert.AreEqual(2, LLoaded.CraftLoadouts.Items(9).GetItem('STR_GUN'));
    Assert.AreEqual(6, LLoaded.CraftLoadouts.Items(9).GetItem('STR_CLIP'));
    Assert.IsNull(LLoaded.CraftLoadouts.Items(1));
  finally
    LLoaded.Free;
    LItems.Free;
    LGame.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomSaveComforts);

end.
