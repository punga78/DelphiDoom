{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Save Game list (naming a slot, renaming it)   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomEngine.ListSave;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Session.Intf,
  DelphiDoom.XcomEngine.SaveCatalog.Intf, DelphiDoom.XcomEngine.SaveInfo, DelphiDoom.XcomMenu.ListSaveState,
  DelphiDoom.Tests.XcomEngine.World, DelphiDoom.Tests.XcomEngine.SaveScreens,
  DelphiDoom.Tests.XcomEngine.PauseSave;

type
  [TestFixture]
  [Category('XcomSaves')]
  TTestXcomListSaveState = class
  strict private
    FWorld: TTestWorld;
    FCatalog: TFakeCatalog;
    FCatalogRef: IXcomSaveCatalog;
    FSaver: TFakeSaver;
    FSaverRef: IXcomSavedGameSaver;
    FState: TXcomListSaveState;
    /// <summary>Opens the screen with a saved game called "a"</summary>
    procedure OpenWithOneSave;
    /// <summary>Clicks the row (0 is the new slot) with the left button</summary>
    procedure ClickRow(ARow: Integer);
    procedure ClickRowWithRightButton(ARow: Integer);
    procedure PressReturn;
    procedure ClickSave;
    /// <summary>Lets the save screen finish and gives the one file that the saver wrote</summary>
    function SavedName: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlClicSulNuovoSlotApreLEditVuoto;
    [Test]
    procedure IlClicSuUnaRigaApreLEditConIlNomeEVuotaLaCella;
    [Test]
    procedure IlClicSuUnaAltraRigaRimetteIlNomeDellaPrecedente;
    [Test]
    procedure IlClicSulNuovoSlotDopoUnaRigaRimetteIlNomeDellaRiga;
    [Test]
    procedure IlClicSuUnaRigaDopoIlNuovoSlotRimetteIlTestoDelNuovoSlot;
    [Test]
    procedure IlClicDestroAnnullaLaModificaDelNome;
    [Test]
    procedure InvioNelloEditSalvaConIlNomeScritto;
    [Test]
    procedure IlPulsanteSalvaScriveIlFileDellaRigaScelta;
    [Test]
    procedure UnNomeDiversoRinominaIlFileDellaRiga;
    [Test]
    procedure UnNomeUgualeNonRinominaIlFile;
    [Test]
    procedure UnNomeGiaPresenteRicevePiuTrattiBassi;
    [Test]
    procedure UnNuovoSlotConNomeGiaPresenteRicevePiuTrattiBassi;
    [Test]
    procedure SenzaSalvatoreIlSalvataggioMostraLErrore;
  end;

implementation

uses
  DelphiDoom.XcomMenu.OptionsTypes, DelphiDoom.XcomMenu.PauseState, DelphiDoom.XcomMenu.ErrorMessageState;

{ TTestXcomListSaveState }

procedure TTestXcomListSaveState.Setup;
begin
  FWorld := TTestWorld.Create;
  FCatalog := TFakeCatalog.Create;
  FCatalogRef := FCatalog;
  FWorld.Game.SetSaveCatalog(FCatalogRef);
  FSaver := TFakeSaver.Create;
  FSaverRef := FSaver;
  FWorld.Game.SetSavedGameSaver(FSaverRef);
end;

procedure TTestXcomListSaveState.TearDown;
begin
  FSaverRef := nil;
  FCatalogRef := nil;
  FWorld.Free;
end;

procedure TTestXcomListSaveState.OpenWithOneSave;
var
  LInfo: TXcomSaveInfo;
begin
  LInfo := Default(TXcomSaveInfo);
  LInfo.FileName := 'a.sav';
  LInfo.DisplayName := 'a';
  LInfo.Timestamp := 40000;
  LInfo.IsoDate := '2009-07-06';
  LInfo.IsoTime := '10:00';
  FCatalog.Saves := [LInfo];
  // the pause window stays under the list: a manual save closes both
  FWorld.Game.PushState(TXcomPauseState.Create(FWorld.Game, ooGeoscape, nil));
  FState := TXcomListSaveState.Create(FWorld.Game, ooGeoscape);
  FWorld.Game.PushState(FState);
  FWorld.Wait(400);
end;

procedure TTestXcomListSaveState.ClickRow(ARow: Integer);
begin
  FWorld.Click(Round((FState.List.X + 20) * FWorld.Game.Screen.XScale),
    Round((FState.List.GetRowY(ARow) + 3) * FWorld.Game.Screen.YScale));
end;

procedure TTestXcomListSaveState.ClickRowWithRightButton(ARow: Integer);
var
  LEvent: TXcomInputEvent;
begin
  LEvent := TXcomInputEvent.Make(ekMouseMotion);
  LEvent.X := Round((FState.List.X + 20) * FWorld.Game.Screen.XScale);
  LEvent.Y := Round((FState.List.GetRowY(ARow) + 3) * FWorld.Game.Screen.YScale);
  FWorld.Events.Enqueue(LEvent);
  FWorld.Wait(20);
  LEvent.Kind := ekMouseDown;
  LEvent.Button := XCOM_BUTTON_RIGHT;
  FWorld.Events.Enqueue(LEvent);
  FWorld.Wait(20);
  LEvent.Kind := ekMouseUp;
  FWorld.Events.Enqueue(LEvent);
  FWorld.Wait(20);
end;

procedure TTestXcomListSaveState.PressReturn;
var
  LEvent: TXcomInputEvent;
begin
  LEvent := TXcomInputEvent.Make(ekKeyDown);
  LEvent.Key := XCOM_KEY_RETURN;
  FWorld.Events.Enqueue(LEvent);
  FWorld.Wait(20);
  LEvent.Kind := ekKeyUp;
  FWorld.Events.Enqueue(LEvent);
  FWorld.Wait(20);
end;

procedure TTestXcomListSaveState.ClickSave;
begin
  FWorld.Click(Round((FState.SaveButton.X + 5) * FWorld.Game.Screen.XScale),
    Round((FState.SaveButton.Y + 5) * FWorld.Game.Screen.YScale));
end;

function TTestXcomListSaveState.SavedName: string;
begin
  FWorld.Wait(100);
  Assert.AreEqual(1, FSaver.Saved.Count);
  Result := FSaver.Saved[0];
end;

procedure TTestXcomListSaveState.IlClicSulNuovoSlotApreLEditVuoto;
begin
  OpenWithOneSave;
  ClickRow(0);
  Assert.IsTrue(FState.Edit.Visible);
  Assert.AreEqual('', FState.Edit.GetText);
end;

procedure TTestXcomListSaveState.IlClicSuUnaRigaApreLEditConIlNomeEVuotaLaCella;
begin
  OpenWithOneSave;
  ClickRow(1);
  Assert.IsTrue(FState.Edit.Visible);
  Assert.AreEqual('a', FState.Edit.GetText);
  Assert.AreEqual('', FState.List.GetCellText(1, 0));
end;

procedure TTestXcomListSaveState.IlClicSuUnaAltraRigaRimetteIlNomeDellaPrecedente;
begin
  OpenWithOneSave;
  ClickRow(1);
  ClickRow(0);
  Assert.AreEqual('a', FState.List.GetCellText(1, 0));
end;

procedure TTestXcomListSaveState.IlClicSulNuovoSlotDopoUnaRigaRimetteIlNomeDellaRiga;
begin
  OpenWithOneSave;
  ClickRow(1);
  ClickRow(0);
  Assert.AreEqual('', FState.Edit.GetText);
  Assert.AreEqual('', FState.List.GetCellText(0, 0));
end;

procedure TTestXcomListSaveState.IlClicSuUnaRigaDopoIlNuovoSlotRimetteIlTestoDelNuovoSlot;
begin
  OpenWithOneSave;
  ClickRow(0);
  ClickRow(1);
  Assert.AreNotEqual('', FState.List.GetCellText(0, 0));
  Assert.AreEqual('a', FState.Edit.GetText);
end;

procedure TTestXcomListSaveState.IlClicDestroAnnullaLaModificaDelNome;
begin
  OpenWithOneSave;
  ClickRow(1);
  Assert.IsTrue(FState.Edit.Visible);
  ClickRowWithRightButton(1);
  Assert.IsFalse(FState.Edit.Visible);
  Assert.AreEqual('', FState.Edit.GetText);
end;

procedure TTestXcomListSaveState.InvioNelloEditSalvaConIlNomeScritto;
begin
  OpenWithOneSave;
  ClickRow(0);
  FState.Edit.SetText('Prova');
  PressReturn;
  Assert.AreEqual('Prova.sav', SavedName);
  Assert.AreEqual('Prova', FSaver.Name);
end;

procedure TTestXcomListSaveState.IlPulsanteSalvaScriveIlFileDellaRigaScelta;
begin
  OpenWithOneSave;
  ClickRow(1);
  ClickSave;
  Assert.AreEqual('a.sav', SavedName);
end;

procedure TTestXcomListSaveState.UnNomeDiversoRinominaIlFileDellaRiga;
begin
  OpenWithOneSave;
  ClickRow(1);
  FState.Edit.SetText('b');
  ClickSave;
  Assert.AreEqual(1, FCatalog.Renamed.Count);
  Assert.AreEqual('a.sav>b.sav', FCatalog.Renamed[0]);
  Assert.AreEqual('b.sav', SavedName);
end;

procedure TTestXcomListSaveState.UnNomeUgualeNonRinominaIlFile;
begin
  OpenWithOneSave;
  ClickRow(1);
  ClickSave;
  Assert.AreEqual('a.sav', SavedName);
  Assert.AreEqual(0, FCatalog.Renamed.Count);
end;

procedure TTestXcomListSaveState.UnNomeGiaPresenteRicevePiuTrattiBassi;
begin
  OpenWithOneSave;
  FCatalog.Existing.Add('b.sav');
  FCatalog.Existing.Add('b_.sav');
  ClickRow(1);
  FState.Edit.SetText('b');
  ClickSave;
  Assert.AreEqual('b__.sav', SavedName);
  Assert.AreEqual('a.sav>b__.sav', FCatalog.Renamed[0]);
end;

procedure TTestXcomListSaveState.UnNuovoSlotConNomeGiaPresenteRicevePiuTrattiBassi;
begin
  OpenWithOneSave;
  FCatalog.Existing.Add('Prova.sav');
  ClickRow(0);
  FState.Edit.SetText('Prova');
  ClickSave;
  Assert.AreEqual('Prova_.sav', SavedName);
  Assert.AreEqual(0, FCatalog.Renamed.Count);
end;

procedure TTestXcomListSaveState.SenzaSalvatoreIlSalvataggioMostraLErrore;
begin
  OpenWithOneSave;
  ClickRow(0);
  FState.Edit.SetText('Nuovo');
  FWorld.Game.SetSaveCatalog(nil);
  FWorld.Game.SetSavedGameSaver(nil);
  PressReturn;
  // with no saver the save screen closes and shows the error window
  FWorld.Wait(100);
  Assert.IsTrue(FWorld.Game.TopState is TXcomErrorMessageState);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomListSaveState);

end.
