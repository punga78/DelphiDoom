{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the saves of the menus of the Doom 3 session           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Host.SessionMenuSaves;

{$I DelphiDoom.D3Host.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.SessionMenu.Intf, DelphiDoom.D3Host.SessionMenu,
  DelphiDoom.Tests.D3Host.SessionGuiFake, DelphiDoom.Tests.D3Host.SessionWorld,
  DelphiDoom.Tests.D3Host.SessionSaveFilesFake;

type
  /// <summary>
  ///   The saves of TD3SessionMenu on fakes (GetSaveGameList, SetSaveGameGuiVars, HandleSaveGameMenuCommand):
  ///   the list of the gui, the save with its overwrite checks, the load, the delete and the information of the
  ///   selected save
  /// </summary>
  [TestFixture]
  [Category('D3Host')]
  TTestD3HostSessionMenuSaves = class
  strict private
    FState: TD3CommonState;
    FWorld: TFakeSessionWorld;
    FWorldRef: IInterface;
    FFiles: TFakeSessionSaveFiles;
    FFilesRef: IInterface;
    FMainMenu: TFakeSessionGui;
    FMenu: TD3SessionMenu;
    FMenuRef: ID3SessionMenu;
    procedure AddSave(const AName, ADescription: AnsiString; const ATimeStamp: Int64);
    procedure Command(const ACommand: AnsiString);
    function Item(const AIndex: Integer): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The items of the list: the newest first, the first line of the description or the name, the date</summary>
    [Test]
    procedure DovrebbeElencareISalvataggiDalPiuRecente;
    /// <summary>Two saves of the same second keep the order of the file system (qsort leaves it undefined)</summary>
    [Test]
    procedure ASecondiUgualiDovrebbeTenereLOrdineDelFileSystem;
    /// <summary>A new name is saved and the list is refreshed</summary>
    [Test]
    procedure DovrebbeSalvareUnNomeNuovoEAggiornareLElenco;
    /// <summary>A name that is there asks to overwrite; with 1 it is saved without asking</summary>
    [Test]
    procedure UnNomeCheCeDovrebbeChiedereDiSovrascrivere;
    /// <summary>An autosave (a screenshot on the third line) is not overwritten</summary>
    [Test]
    procedure UnAutosaveNonDovrebbeEssereSovrascritto;
    /// <summary>A description of two lines: the token of the map stays, as the token of the original</summary>
    [Test]
    procedure UnaDescrizioneDiDueRigheDovrebbeContareComeAutosave;
    /// <summary>Without a name nothing is saved and the argument of saveGame is not taken</summary>
    [Test]
    procedure SenzaNomeNonDovrebbeSalvareNePrendereLArgomento;
    /// <summary>loadGame loads the selected save, nothing without a selection</summary>
    [Test]
    procedure DovrebbeCaricareIlSalvataggioScelto;
    /// <summary>deleteGame removes the save, its screenshot and its description, and refreshes the list</summary>
    [Test]
    procedure DovrebbeCancellareIlSalvataggioScelto;
    /// <summary>updateSaveGameInfo: name without colours, description, screenshot, date and time</summary>
    [Test]
    procedure DovrebbeMostrareLeInformazioniDelSalvataggioScelto;
    /// <summary>Without a description the information is the name and the screenshot of the save</summary>
    [Test]
    procedure SenzaDescrizioneDovrebbeUsareIlNome;
    /// <summary>The restart menu has the list too</summary>
    [Test]
    procedure IlMenuDiRiavvioDovrebbeAvereLElenco;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.SessionMenu.Types;

{ TTestD3HostSessionMenuSaves }

procedure TTestD3HostSessionMenuSaves.Setup;
var
  LServices: TD3SessionMenuServices;
begin
  FState := TD3CommonState.Create;
  FState.FrameTime := 160;
  FWorld := TFakeSessionWorld.Create;
  FWorldRef := FWorld as IInterface;
  FFiles := TFakeSessionSaveFiles.Create;
  FFilesRef := FFiles as IInterface;
  FMainMenu := FWorld.AddGui('guis/mainmenu.gui');
  FWorld.AddGui('guis/intro.gui');
  LServices := Default(TD3SessionMenuServices);
  LServices.Guis := FWorld;
  LServices.Screen := FWorld;
  LServices.Host := FWorld;
  LServices.Sounds := FWorld;
  LServices.CVars := FWorld;
  LServices.Values := FWorld;
  LServices.Buffer := FWorld;
  LServices.SaveFiles := FFiles;
  FMenu := TD3SessionMenu.Create(FState, LServices);
  FMenuRef := FMenu;
end;

procedure TTestD3HostSessionMenuSaves.TearDown;
begin
  FMenuRef := nil;
  FFilesRef := nil;
  FWorldRef := nil;
  FreeAndNil(FState);
end;

procedure TTestD3HostSessionMenuSaves.AddSave(const AName, ADescription: AnsiString; const ATimeStamp: Int64);
begin
  FFiles.AddFile('savegames/' + AName + '.save', 'game', ATimeStamp);
  if ADescription <> '' then
    FFiles.AddFile('savegames/' + AName + '.txt', ADescription, ATimeStamp);
end;

procedure TTestD3HostSessionMenuSaves.Command(const ACommand: AnsiString);
begin
  FMainMenu.QueueCommand(ACommand);
  FMenu.GuiFrameEvents;
end;

function TTestD3HostSessionMenuSaves.Item(const AIndex: Integer): string;
begin
  Result := string(FMainMenu.GetStateString(AnsiString(Format('loadgame_item_%d', [AIndex]))));
end;

procedure TTestD3HostSessionMenuSaves.DovrebbeElencareISalvataggiDalPiuRecente;
begin
  AddSave('old', '', 10);
  AddSave('new', '"New ^2one"'#10'"Mars City"'#10'""'#10, 30);
  AddSave('mid', '', 20);
  FMainMenu.SetStateString('loadgame_item_3', 'left from before');
  FMenu.StartMenu(False);
  Assert.AreEqual('New ^2one'#9'date 30'#9'time 30', Item(0), 'the first line of the description');
  Assert.AreEqual('mid'#9'date 20'#9'time 20', Item(1), 'no description: the name');
  Assert.AreEqual('old'#9'date 10'#9'time 10', Item(2));
  Assert.AreEqual('', Item(3), 'the item after the last one is deleted');
  Assert.AreEqual(3, Integer(Length(FMenu.LoadGameList)));
  Assert.AreEqual('new', string(FMenu.LoadGameList[0]));
  Assert.AreEqual('-1', string(FMainMenu.GetStateString('loadgame_sel_0')));
  Assert.AreEqual('guis/assets/blankLevelShot', string(FMainMenu.GetStateString('loadgame_shot')));
end;

procedure TTestD3HostSessionMenuSaves.ASecondiUgualiDovrebbeTenereLOrdineDelFileSystem;
begin
  AddSave('b', '', 5);
  AddSave('a', '', 5);
  AddSave('c', '', 7);
  FMenu.StartMenu(False);
  Assert.AreEqual('c', string(FMenu.LoadGameList[0]));
  Assert.AreEqual('b', string(FMenu.LoadGameList[1]));
  Assert.AreEqual('a', string(FMenu.LoadGameList[2]));
end;

procedure TTestD3HostSessionMenuSaves.DovrebbeSalvareUnNomeNuovoEAggiornareLElenco;
begin
  FMenu.StartMenu(False);
  FMainMenu.SetStateString('saveGameName', 'slot one');
  AddSave('other', '', 3);
  FMainMenu.Calls.Clear;
  Command('play guisounds_menuclickup; saveGame');
  Assert.AreEqual('save game slot one', FWorld.Log[FWorld.Log.Count - 1]);
  Assert.AreEqual('other'#9'date 3'#9'time 3', Item(0), 'the list is read again after the save');
  Assert.AreEqual('statechanged', FMainMenu.Calls[FMainMenu.Calls.Count - 1]);
end;

procedure TTestD3HostSessionMenuSaves.UnNomeCheCeDovrebbeChiedereDiSovrascrivere;
begin
  AddSave('slot_one', '"slot one"'#10'"Mars City"'#10'""'#10, 3);
  FMenu.StartMenu(False);
  FMainMenu.SetStateString('saveGameName', 'slot one');
  Command('saveGame');
  Assert.AreEqual('named saveGameOverwrite', FMainMenu.Calls[FMainMenu.Calls.Count - 1]);
  Assert.AreEqual(-1, FWorld.Log.IndexOf('save game slot one'), 'nothing is saved before the answer');
  Command('saveGame 0');
  Assert.AreEqual('named saveGameOverwrite', FMainMenu.Calls[FMainMenu.Calls.Count - 1], '0 asks again');
  Command('saveGame 1 ; play after');
  Assert.AreEqual('save game slot one', FWorld.Log[FWorld.Log.Count - 2], '1 authorizes the overwrite');
  Assert.AreEqual('play after 1', FWorld.Log[FWorld.Log.Count - 1], 'the 1 is taken');
end;

procedure TTestD3HostSessionMenuSaves.UnAutosaveNonDovrebbeEssereSovrascritto;
begin
  AddSave('AutoSave__Mars_City', '"^3AutoSave:^0 Mars City"'#10'"Mars City"'#10 +
    '"guis/assets/autosave/mars_city1"'#10, 3);
  FMenu.StartMenu(False);
  FMainMenu.SetStateString('saveGameName', '^3AutoSave:^0 Mars City');
  Command('saveGame');
  Assert.AreEqual('named autosaveOverwriteError', FMainMenu.Calls[FMainMenu.Calls.Count - 1]);
  Assert.AreEqual(-1, FWorld.Log.IndexOf('save game ^3AutoSave:^0 Mars City'));
end;

procedure TTestD3HostSessionMenuSaves.UnaDescrizioneDiDueRigheDovrebbeContareComeAutosave;
begin
  AddSave('slot', '"slot"'#10'"Mars City"'#10, 3);
  FMenu.StartMenu(False);
  FMainMenu.SetStateString('saveGameName', 'slot');
  Command('saveGame');
  Assert.AreEqual('named autosaveOverwriteError', FMainMenu.Calls[FMainMenu.Calls.Count - 1]);
end;

procedure TTestD3HostSessionMenuSaves.SenzaNomeNonDovrebbeSalvareNePrendereLArgomento;
begin
  FMenu.StartMenu(False);
  FWorld.Log.Clear;
  Command('saveGame play guisounds_after');
  Assert.AreEqual('play guisounds_after 1', FWorld.Log[FWorld.Log.Count - 1], 'the next word is the next command');
  Assert.AreEqual(-1, FWorld.Log.IndexOf('save game '));
end;

procedure TTestD3HostSessionMenuSaves.DovrebbeCaricareIlSalvataggioScelto;
begin
  AddSave('first', '', 1);
  AddSave('second', '', 2);
  FMenu.StartMenu(False);
  Command('loadGame');
  Assert.AreEqual(-1, FWorld.Log.IndexOf('load game first'), 'no selection');
  FMainMenu.SetStateInt('loadgame_sel_0', 1);
  Command('loadGame');
  Assert.AreEqual('load game first', FWorld.Log[FWorld.Log.Count - 1], 'the second of the list, the oldest');
  FMainMenu.SetStateInt('loadgame_sel_0', 2);
  FWorld.Log.Clear;
  Command('loadGame');
  Assert.AreEqual(0, FWorld.Log.Count, 'a selection out of the list');
end;

procedure TTestD3HostSessionMenuSaves.DovrebbeCancellareIlSalvataggioScelto;
begin
  AddSave('first', '"first"'#10, 1);
  AddSave('second', '', 2);
  FMenu.StartMenu(False);
  FMainMenu.SetStateInt('loadgame_sel_0', 1);
  FMainMenu.Calls.Clear;
  Command('deleteGame ; play guisounds_chirpconnect');
  Assert.AreEqual('savegames/first.save'#13#10'savegames/first.tga'#13#10'savegames/first.txt'#13#10,
    FFiles.Removed.Text);
  Assert.AreEqual(1, Integer(Length(FMenu.LoadGameList)));
  Assert.AreEqual('second'#9'date 2'#9'time 2', Item(0));
  Assert.AreEqual('', Item(1));
  Assert.AreEqual('-1', string(FMainMenu.GetStateString('loadgame_sel_0')), 'the selection goes');
  Assert.AreEqual('statechanged', FMainMenu.Calls[FMainMenu.Calls.Count - 1]);
end;

procedure TTestD3HostSessionMenuSaves.DovrebbeMostrareLeInformazioniDelSalvataggioScelto;
begin
  AddSave('slot', '"^1Slot ^7one"'#10'"Mars City"'#10'""'#10, 42);
  FMenu.StartMenu(False);
  FMainMenu.SetStateInt('loadgame_sel_0', 0);
  Command('play guisounds_click3 ; updateSaveGameInfo');
  Assert.AreEqual('Slot one', string(FMainMenu.GetStateString('saveGameName')), 'without the colours');
  Assert.AreEqual('Mars City', string(FMainMenu.GetStateString('saveGameDescription')));
  Assert.AreEqual('savegames/slot.tga', string(FMainMenu.GetStateString('loadgame_shot')), 'no screenshot given');
  Assert.AreEqual('date 42', string(FMainMenu.GetStateString('saveGameDate')));
  Assert.AreEqual('time 42', string(FMainMenu.GetStateString('saveGameTime')));
end;

procedure TTestD3HostSessionMenuSaves.SenzaDescrizioneDovrebbeUsareIlNome;
begin
  AddSave('AutoSave__Mars', '"a"'#10'"b"'#10'"guis/assets/autosave/mars_city1"'#10, 1);
  AddSave('bare', '', 2);
  FMenu.StartMenu(False);
  FMainMenu.SetStateInt('loadgame_sel_0', 0);
  Command('updateSaveGameInfo');
  Assert.AreEqual('bare', string(FMainMenu.GetStateString('saveGameName')));
  Assert.AreEqual('bare', string(FMainMenu.GetStateString('saveGameDescription')));
  Assert.AreEqual('savegames/bare.tga', string(FMainMenu.GetStateString('loadgame_shot')));
  FMainMenu.SetStateInt('loadgame_sel_0', 1);
  Command('updateSaveGameInfo');
  Assert.AreEqual('guis/assets/autosave/mars_city1', string(FMainMenu.GetStateString('loadgame_shot')),
    'the screenshot of an autosave');
end;

procedure TTestD3HostSessionMenuSaves.IlMenuDiRiavvioDovrebbeAvereLElenco;
var
  LRestart: TFakeSessionGui;
begin
  LRestart := FWorld.AddGui('guis/restart.gui');
  AddSave('AutoSave__Mars', '', 1);
  FMenu.ShowRestartMenu;
  Assert.AreEqual('AutoSave__Mars'#9'date 1'#9'time 1',
    string(LRestart.GetStateString('loadgame_item_0')));
  LRestart.SetStateInt('loadgame_sel_0', 0);
  LRestart.QueueCommand('loadGame');
  FMenu.GuiFrameEvents;
  Assert.AreEqual('load game AutoSave__Mars', FWorld.Log[FWorld.Log.Count - 1]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3HostSessionMenuSaves);

end.
