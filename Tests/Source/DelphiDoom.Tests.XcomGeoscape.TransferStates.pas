{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom geoscape library - the popups of the      }
{  transfers that arrived and of the new research topics (with the fake game    }
{  of the engine tests)                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomGeoscape.TransferStates;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.State, DelphiDoom.XcomEngine.Widget,
  DelphiDoom.XcomUi.TextButton, DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.SavedGame,
  DelphiDoom.XcomGeoscape.Control.Intf, DelphiDoom.Tests.XcomEngine.World, DelphiDoom.Tests.XcomGeoscape.Popups;

type
  [TestFixture]
  [Category('xcom-geoscape')]
  TTestXcomGeoscapeTransferStates = class(TObject)
  strict private
    FWorld: TTestWorld;
    FSave: TXcomSavedGame;
    FBase: TXcomBase;
    FControl: TFakeControl;
    FControlRef: IXcomGeoscapeControl;
    function FindButton(AState: TXcomState; AIndex: Integer): TXcomTextButton;
    procedure ClickButton(AButton: TXcomTextButton);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeElencareSoloITrasferimentiArrivati;
    [Test]
    procedure DovrebbeNominareSoldatiScienziatiIngegneriEOggetti;
    [Test]
    procedure DovrebbeChiudersiConOkSenzaAprireLaBase;
    [Test]
    procedure DovrebbeAprireLaBaseDiDestinazioneEAzzerareIlTempo;
    [Test]
    procedure DovrebbeElencareSoloLeRicercheNuoveSenzaRequisiti;
    [Test]
    procedure DovrebbeRicordareLeRicercheGiaMostrate;
    [Test]
    procedure DovrebbeAprireLaSchermataDelleRicercheDellaBase;
  end;

implementation

uses
  System.Generics.Collections, DelphiDoom.XcomSave.SavedGameHolder, DelphiDoom.XcomSave.Soldier,
  DelphiDoom.XcomSave.Transfer, DelphiDoom.XcomMod.RuleResearch, DelphiDoom.XcomGeoscape.ItemsArrivingState,
  DelphiDoom.XcomGeoscape.NewPossibleResearchState, DelphiDoom.XcomGeoscape.BaseNavigator.Intf;

type
  TTransferStateCracker = class(TXcomState);

procedure TTestXcomGeoscapeTransferStates.Setup;
begin
  FWorld := TTestWorld.Create;
  FSave := TXcomSavedGame.Create;
  FBase := TXcomBase.Create;
  FBase.Name := 'Atlantide';
  FSave.Bases.Add(FBase);
  FWorld.Game.SetSession(TXcomSavedGameHolder.Create(FSave, nil));
  FControl := TFakeControl.Create;
  FControlRef := FControl;
end;

procedure TTestXcomGeoscapeTransferStates.TearDown;
begin
  FWorld.Game.SetSession(nil);
  FControlRef := nil;
  FWorld.Free;
end;

function TTestXcomGeoscapeTransferStates.FindButton(AState: TXcomState; AIndex: Integer): TXcomTextButton;
var
  LWidget: TXcomWidget;
  LCount: Integer;
begin
  LCount := 0;
  for LWidget in TTransferStateCracker(AState).Surfaces do
    if LWidget is TXcomTextButton then
    begin
      if LCount = AIndex then
        Exit(TXcomTextButton(LWidget));
      Inc(LCount);
    end;
  Result := nil;
end;

procedure TTestXcomGeoscapeTransferStates.ClickButton(AButton: TXcomTextButton);
begin
  FWorld.Wait(400);
  // the display is 640 x 400: twice the size of the screen of the game
  FWorld.Click((AButton.X + AButton.Width div 2) * 2, (AButton.Y + AButton.Height div 2) * 2);
end;

procedure TTestXcomGeoscapeTransferStates.DovrebbeElencareSoloITrasferimentiArrivati;
var
  LTransfer: TXcomTransfer;
  LState: TXcomItemsArrivingState;
begin
  LTransfer := TXcomTransfer.Create(0);
  LTransfer.Scientists := 3;
  FBase.Transfers.Add(LTransfer);
  // still on the way
  LTransfer := TXcomTransfer.Create(12);
  LTransfer.Engineers := 5;
  FBase.Transfers.Add(LTransfer);
  LState := TXcomItemsArrivingState.Create(FWorld.Game, FControlRef);
  FWorld.Game.PushState(LState);
  Assert.AreEqual(1, LState.Transfers.GetRows);
end;

procedure TTestXcomGeoscapeTransferStates.DovrebbeNominareSoldatiScienziatiIngegneriEOggetti;
var
  LTransfer: TXcomTransfer;
  LState: TXcomItemsArrivingState;
begin
  LTransfer := TXcomTransfer.Create(0);
  LTransfer.Soldier := TXcomSoldier.Create(nil, nil, 0, nil);
  LTransfer.Soldier.Name := 'Ada';
  FBase.Transfers.Add(LTransfer);
  LTransfer := TXcomTransfer.Create(0);
  LTransfer.Scientists := 3;
  FBase.Transfers.Add(LTransfer);
  LTransfer := TXcomTransfer.Create(0);
  LTransfer.Engineers := 5;
  FBase.Transfers.Add(LTransfer);
  LTransfer := TXcomTransfer.Create(0);
  LTransfer.SetItems('STR_METAL', 40);
  FBase.Transfers.Add(LTransfer);
  LState := TXcomItemsArrivingState.Create(FWorld.Game, FControlRef);
  FWorld.Game.PushState(LState);
  Assert.AreEqual(4, LState.Transfers.GetRows);
  Assert.IsTrue(LState.Transfers.GetCellText(0, 0).StartsWith('Ada'), LState.Transfers.GetCellText(0, 0));
  Assert.AreEqual('1', LState.Transfers.GetCellText(0, 1));
  Assert.IsTrue(LState.Transfers.GetCellText(1, 0).StartsWith('STR_SCIENTISTS'));
  Assert.AreEqual('3', LState.Transfers.GetCellText(1, 1));
  Assert.IsTrue(LState.Transfers.GetCellText(2, 0).StartsWith('STR_ENGINEERS'));
  Assert.AreEqual('5', LState.Transfers.GetCellText(2, 1));
  Assert.IsTrue(LState.Transfers.GetCellText(3, 0).StartsWith('STR_METAL'));
  Assert.AreEqual('40', LState.Transfers.GetCellText(3, 1));
  Assert.IsTrue(LState.Transfers.GetCellText(3, 2).StartsWith('Atlantide'));
end;

procedure TTestXcomGeoscapeTransferStates.DovrebbeChiudersiConOkSenzaAprireLaBase;
var
  LTransfer: TXcomTransfer;
  LState: TXcomItemsArrivingState;
begin
  LTransfer := TXcomTransfer.Create(0);
  LTransfer.Scientists := 3;
  FBase.Transfers.Add(LTransfer);
  LState := TXcomItemsArrivingState.Create(FWorld.Game, FControlRef);
  FWorld.Game.PushState(LState);
  ClickButton(FindButton(LState, 0));
  Assert.IsFalse(FWorld.Game.IsState(LState));
  Assert.AreEqual(0, FControl.TimerResets);
  Assert.IsNull(FControl.OpenedBase);
end;

procedure TTestXcomGeoscapeTransferStates.DovrebbeAprireLaBaseDiDestinazioneEAzzerareIlTempo;
var
  LTransfer: TXcomTransfer;
  LState: TXcomItemsArrivingState;
begin
  LTransfer := TXcomTransfer.Create(0);
  LTransfer.Scientists := 3;
  FBase.Transfers.Add(LTransfer);
  LState := TXcomItemsArrivingState.Create(FWorld.Game, FControlRef);
  FWorld.Game.PushState(LState);
  ClickButton(FindButton(LState, 1));
  Assert.IsFalse(FWorld.Game.IsState(LState));
  Assert.AreEqual(1, FControl.TimerResets);
  Assert.AreSame(FBase, FControl.OpenedBase);
end;

procedure TTestXcomGeoscapeTransferStates.DovrebbeElencareSoloLeRicercheNuoveSenzaRequisiti;
var
  LTopics: TList<TXcomRuleResearch>;
  LState: TXcomNewPossibleResearchState;
begin
  LTopics := TList<TXcomRuleResearch>.Create;
  try
    LTopics.Add(TXcomRuleResearch.Create('STR_ALIEN_ALLOYS'));
    LTopics.Add(TXcomRuleResearch.Create('STR_ALIEN_ENTERTAINMENT'));
    try
      LState := TXcomNewPossibleResearchState.Create(FWorld.Game, FBase, LTopics, FControlRef);
      FWorld.Game.PushState(LState);
      Assert.AreEqual(2, LState.Possibilities.GetRows);
      Assert.IsTrue(LState.Possibilities.GetCellText(0, 0).StartsWith('STR_ALIEN_ALLOYS'));
      Assert.IsTrue(FSave.WasResearchPopped(LTopics[0]));
    finally
      LTopics[0].Free;
      LTopics[1].Free;
    end;
  finally
    LTopics.Free;
  end;
end;

procedure TTestXcomGeoscapeTransferStates.DovrebbeRicordareLeRicercheGiaMostrate;
var
  LTopics: TList<TXcomRuleResearch>;
  LFirst, LSecond: TXcomNewPossibleResearchState;
begin
  LTopics := TList<TXcomRuleResearch>.Create;
  try
    LTopics.Add(TXcomRuleResearch.Create('STR_ALIEN_ALLOYS'));
    try
      LFirst := TXcomNewPossibleResearchState.Create(FWorld.Game, FBase, LTopics, FControlRef);
      FWorld.Game.PushState(LFirst);
      Assert.AreEqual(1, LFirst.Possibilities.GetRows);
      // the same topic again: it popped before, so the list stays empty
      LSecond := TXcomNewPossibleResearchState.Create(FWorld.Game, FBase, LTopics, FControlRef);
      FWorld.Game.PushState(LSecond);
      Assert.AreEqual(0, LSecond.Possibilities.GetRows);
    finally
      LTopics[0].Free;
    end;
  finally
    LTopics.Free;
  end;
end;

procedure TTestXcomGeoscapeTransferStates.DovrebbeAprireLaSchermataDelleRicercheDellaBase;
var
  LTopics: TList<TXcomRuleResearch>;
  LState: TXcomNewPossibleResearchState;
begin
  LTopics := TList<TXcomRuleResearch>.Create;
  try
    LTopics.Add(TXcomRuleResearch.Create('STR_ALIEN_ALLOYS'));
    try
      LState := TXcomNewPossibleResearchState.Create(FWorld.Game, FBase, LTopics, FControlRef);
      FWorld.Game.PushState(LState);
      ClickButton(FindButton(LState, 1));
      Assert.IsFalse(FWorld.Game.IsState(LState));
      Assert.AreEqual(Ord(bsResearch), Ord(FControl.OpenedScreen));
      Assert.AreSame(FBase, FControl.OpenedBase);
    finally
      LTopics[0].Free;
    end;
  finally
    LTopics.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomGeoscapeTransferStates);

end.
