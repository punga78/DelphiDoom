{******************************************************************************}
{                                                                              }
{  DelphiDoom: the comforts of the basescape that OpenXcom does not have       }
{  (issue 213: queue of productions, saved equipments, filter of the           }
{  transfers), on the game the program composes                                }
{                                                                              }
{  This program is free software; you can redistribute it and/or modify it     }
{  under the terms of the GNU General Public License, version 3 or later.      }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomTour.Comforts;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.Tests.XcomTour.World;

type
  /// <summary>The tests are ignored when the data of the game is not there</summary>
  [TestFixture]
  [Category('xcom-tour')]
  TTestXcomTourComforts = class(TObject)
  strict private
    FWorld: TXcomTourWorld;
    function NewGameWithResearch: Boolean;
    procedure OpenStartProduction(const AProduct: string);
  public
    /// <summary>A new world</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the world</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The queue key makes an order that pays nothing, and a right click takes it out</summary>
    [Test]
    procedure DovrebbeMettereInCodaUnaProduzioneETogliereLOrdine;
    /// <summary>The cancel key gives up the order</summary>
    [Test]
    procedure DovrebbeRinunciareAllOrdineConIlTastoDiAnnullamento;
    /// <summary>A digit puts in the craft the saved equipment</summary>
    [Test]
    procedure DovrebbeApplicareUnEquipaggiamentoSalvatoConUnaCifra;
    /// <summary>The filter key hides the rows that are not chosen</summary>
    [Test]
    procedure DovrebbeFiltrareITrasferimentiConIlTasto;
  end;

implementation

uses
  DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.ComfortOptions, DelphiDoom.XcomMod.Ruleset,
  DelphiDoom.XcomGeoscape.Strategy, DelphiDoom.XcomSave.Craft, DelphiDoom.XcomSave.ItemContainer;

const
  BASESCAPE = 'TXcomBasescapeState';

procedure TTestXcomTourComforts.Setup;
begin
  FWorld := TXcomTourWorld.Create;
end;

procedure TTestXcomTourComforts.TearDown;
begin
  FWorld.Free;
end;

function TTestXcomTourComforts.NewGameWithResearch: Boolean;
var
  LRuleset: TXcomRuleset;
  LIndex: Integer;
begin
  Result := FWorld.HasData;
  if not Result then
  begin
    TTestSkip.Ignore('i dati di TFTD non ci sono');
    Exit;
  end;
  FWorld.StartNewGame;
  LRuleset := TXcomStrategy.Ruleset(FWorld.Game);
  for LIndex := 0 to LRuleset.Research.Count - 1 do
    if not FWorld.Save.Discovered.Contains(LRuleset.Research.Rule(LIndex)) then
      FWorld.Save.Discovered.Add(LRuleset.Research.Rule(LIndex));
end;

procedure TTestXcomTourComforts.OpenStartProduction(const AProduct: string);
begin
  FWorld.Click(TOUR_GEO_BUTTON_X, TOUR_BASES_Y);
  Assert.AreEqual(BASESCAPE, FWorld.Top);
  FWorld.Click(TOUR_BASE_BUTTON_X, TOUR_MANUFACTURE_Y);
  FWorld.ClickButton('New Production');
  FWorld.ClickRow(AProduct, 100);
  Assert.AreEqual('TXcomManufactureStartState', FWorld.Top);
end;

procedure TTestXcomTourComforts.DovrebbeMettereInCodaUnaProduzioneETogliereLOrdine;
var
  LEngineers: Integer;
  LFunds: Int64;
begin
  if not NewGameWithResearch then
    Exit;
  LEngineers := FWorld.FirstBase.Engineers;
  LFunds := FWorld.Save.Funds;
  OpenStartProduction('Gauss Pistol');
  FWorld.Key(TXcomComfortOptions.DEFAULT_QUEUE_PRODUCTION_KEY);
  Assert.AreEqual('TXcomManufactureInfoState', FWorld.Top);
  FWorld.ClickButton('OK');
  Assert.AreEqual(1, Integer(FWorld.FirstBase.ProductionQueue.Count));
  Assert.AreEqual(0, Integer(FWorld.FirstBase.Productions.Count));
  Assert.AreEqual(LEngineers, FWorld.FirstBase.Engineers);
  Assert.AreEqual(LFunds, FWorld.Save.Funds, 'un ordine non si paga');
  FWorld.ClickButton('OK');
  Assert.AreEqual('TXcomManufactureState', FWorld.Top);
  Assert.AreEqual('QUEUED', FWorld.RowCell('Gauss Pistol', 4));
  FWorld.ClickRow('Gauss Pistol', 100, XCOM_BUTTON_RIGHT);
  Assert.AreEqual(0, Integer(FWorld.FirstBase.ProductionQueue.Count));
end;

procedure TTestXcomTourComforts.DovrebbeRinunciareAllOrdineConIlTastoDiAnnullamento;
begin
  if not NewGameWithResearch then
    Exit;
  OpenStartProduction('Gauss Pistol');
  FWorld.Key(TXcomComfortOptions.DEFAULT_QUEUE_PRODUCTION_KEY);
  FWorld.Key(XCOM_KEY_ESCAPE);
  Assert.AreEqual(0, Integer(FWorld.FirstBase.ProductionQueue.Count));
  Assert.AreEqual(0, Integer(FWorld.FirstBase.Productions.Count));
end;

procedure TTestXcomTourComforts.DovrebbeApplicareUnEquipaggiamentoSalvatoConUnaCifra;
var
  LItems: TXcomItemContainer;
  LCraft: TXcomCraft;
  LIndex, LTotal: Integer;
begin
  if not NewGameWithResearch then
    Exit;
  LCraft := nil;
  for LIndex := 0 to FWorld.FirstBase.Crafts.Count - 1 do
    if FWorld.FirstBase.Crafts[LIndex].Rules.CraftType = 'STR_TRITON' then
      LCraft := FWorld.FirstBase.Crafts[LIndex];
  Assert.IsNotNull(LCraft, 'il trasporto della base nuova');
  LTotal := FWorld.FirstBase.StorageItems.GetItem('STR_DART_PISTOL') + LCraft.Items.GetItem('STR_DART_PISTOL');
  LItems := TXcomItemContainer.Create;
  try
    LItems.AddItem('STR_DART_PISTOL', 3);
    FWorld.Save.CraftLoadouts.Store(2, LItems);
  finally
    LItems.Free;
  end;
  FWorld.Click(TOUR_GEO_BUTTON_X, TOUR_BASES_Y);
  FWorld.Click(TOUR_BASE_BUTTON_X, TOUR_CRAFTS_Y);
  FWorld.ClickRow('TRITON-1', 100);
  FWorld.ClickButton('EQUIPMENT');
  Assert.AreEqual('TXcomCraftEquipmentState', FWorld.Top);
  FWorld.Key(Ord('2'));
  Assert.AreEqual(3, LCraft.Items.GetItem('STR_DART_PISTOL'));
  Assert.AreEqual(3, LCraft.Items.TotalQuantity, 'il resto del carico torna in magazzino');
  Assert.AreEqual(LTotal - 3, FWorld.FirstBase.StorageItems.GetItem('STR_DART_PISTOL'));
  // an empty slot changes nothing
  FWorld.Key(Ord('3'));
  Assert.AreEqual(3, LCraft.Items.TotalQuantity);
end;

procedure TTestXcomTourComforts.DovrebbeFiltrareITrasferimentiConIlTasto;
var
  LY: Integer;
begin
  if not (FWorld.HasData and FWorld.LoadVariant('save02_twobases')) then
  begin
    TTestSkip.Ignore('i dati di TFTD o il salvataggio non ci sono');
    Exit;
  end;
  FWorld.Click(TOUR_GEO_BUTTON_X, TOUR_BASES_Y);
  FWorld.Click(TOUR_BASE_BUTTON_X, TOUR_TRANSFER_Y);
  FWorld.ClickRow(FWorld.Save.Bases[1].Name, 150);
  Assert.AreEqual('TXcomTransferItemsState', FWorld.Top);
  Assert.IsTrue(FWorld.FindRow('Dart Gun', LY) >= 0);
  FWorld.Key(TXcomComfortOptions.DEFAULT_TRANSFER_FILTER_KEY);
  FWorld.Key(TXcomComfortOptions.DEFAULT_TRANSFER_FILTER_KEY);
  Assert.AreEqual(-1, FWorld.FindRow('Dart Gun', LY), 'niente e'' stato scelto');
  FWorld.Key(TXcomComfortOptions.DEFAULT_TRANSFER_FILTER_KEY);
  Assert.IsTrue(FWorld.FindRow('Dart Gun', LY) >= 0, 'di nuovo tutte le righe');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomTourComforts);

end.
