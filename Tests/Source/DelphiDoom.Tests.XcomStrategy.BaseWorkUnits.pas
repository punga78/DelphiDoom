{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom strategy library - the hourly work of    }
{  the bases (transfers that arrive) on a ruleset made here                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomStrategy.BaseWorkUnits;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomMod.Random,
  DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.SavedGame, DelphiDoom.XcomStrategy.BaseWork;

type
  [TestFixture]
  [Category('xcom-strategy')]
  TTestXcomBaseWorkUnits = class(TObject)
  strict private
    FRuleset: TXcomRuleset;
    FGame: TXcomSavedGame;
    FBase: TXcomBase;
    FWork: TXcomBaseWork;
    procedure SendItems(const AType: string; AQuantity, AHours: Integer);
  public
    /// <summary>A game with one base and the work of the bases with null events</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the work, the game and the ruleset</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The items that arrive go to the storage and the transfer is closed</summary>
    [Test]
    procedure DovrebbeConsegnareGliOggettiInArrivo;
    /// <summary>The items that are still on the way stay in transit</summary>
    [Test]
    procedure DovrebbeLasciareInTransitoCiCheNonEArrivato;
    /// <summary>An item that arrives and the ruleset does not know is an error</summary>
    [Test]
    procedure DovrebbeSollevareEccezioneSeUnOggettoInArrivoNonEntraNelRuleset;
  end;

implementation

uses
  System.Types, DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.ModOffsets,
  DelphiDoom.XcomSave.Transfer, DelphiDoom.XcomStrategy.Types, DelphiDoom.XcomStrategy.NullEvents,
  DelphiDoom.XcomStrategy.DefaultSettings;

type
  /// <summary>The sizes of the shared sets that a ruleset asks for (none of the rules of the test uses them)</summary>
  TWorkShared = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

{ TWorkShared }

function TWorkShared.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TWorkShared.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 100;
end;

{ TTestXcomBaseWorkUnits }

procedure TTestXcomBaseWorkUnits.Setup;
begin
  FRuleset := TXcomRuleset.Create(TWorkShared.Create);
  FRuleset.SetMods(TArray<TXcomModData>.Create(TXcomModData.Make('master', 0, 1000)), 0);
  FRuleset.LoadFile(TYamlFactory.CreateParser.Load(TEncoding.UTF8.GetBytes('{items: [{type: STR_METAL, size: 0.1}]}')));
  FGame := TXcomSavedGame.Create;
  FBase := TXcomBase.Create;
  FGame.Bases.Add(FBase);
  FWork := TXcomBaseWork.Create(FGame, FRuleset, TXcomRandom.Create(1), TXcomNullGeoscapeEvents.Create,
    TXcomDefaultStrategySettings.Create, nil);
end;

procedure TTestXcomBaseWorkUnits.TearDown;
begin
  FWork.Free;
  FGame.Free;
  FRuleset.Free;
end;

procedure TTestXcomBaseWorkUnits.SendItems(const AType: string; AQuantity, AHours: Integer);
var
  LTransfer: TXcomTransfer;
begin
  LTransfer := TXcomTransfer.Create(AHours);
  LTransfer.SetItems(AType, AQuantity);
  FBase.Transfers.Add(LTransfer);
end;

procedure TTestXcomBaseWorkUnits.DovrebbeConsegnareGliOggettiInArrivo;
begin
  SendItems('STR_METAL', 5, 1);
  FWork.Hourly;
  Assert.AreEqual(5, FBase.StorageItems.GetItem('STR_METAL'));
  Assert.AreEqual(0, Integer(FBase.Transfers.Count));
end;

procedure TTestXcomBaseWorkUnits.DovrebbeLasciareInTransitoCiCheNonEArrivato;
begin
  SendItems('STR_METAL', 5, 3);
  FWork.Hourly;
  Assert.AreEqual(0, FBase.StorageItems.GetItem('STR_METAL'));
  Assert.AreEqual(1, Integer(FBase.Transfers.Count));
  Assert.AreEqual(2, FBase.Transfers[0].Hours);
end;

procedure TTestXcomBaseWorkUnits.DovrebbeSollevareEccezioneSeUnOggettoInArrivoNonEntraNelRuleset;
begin
  SendItems('STR_GHOST', 1, 1);
  Assert.WillRaise(
    procedure
    begin
      FWork.Hourly;
    end, EXcomStrategyException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomBaseWorkUnits);

end.