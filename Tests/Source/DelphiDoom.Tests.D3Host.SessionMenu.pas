{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the menus of the Doom 3 session                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Host.SessionMenu;

{$I DelphiDoom.D3Host.inc}

interface

uses
  System.Classes, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.IdLib.Text.CmdArgs,
  DelphiDoom.Console.CmdSystem.Types, DelphiDoom.Console.CmdSystem.Intf, DelphiDoom.D3Host.Types,
  DelphiDoom.D3Host.Input.Intf, DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Host.SessionMenu.Intf,
  DelphiDoom.D3Host.SessionMenu.Types, DelphiDoom.D3Host.SessionMenu, DelphiDoom.D3Host.Session, DelphiDoom.Tests.D3Host.SessionGuiFake,
  DelphiDoom.Tests.D3Host.SessionWorld;

type
  /// <summary>
  ///   TD3SessionMenu on fakes (StartMenu, SetGUI, the commands of the main menu and of the intro, ProcessEvent,
  ///   GuiFrameEvents, the loading gui) and with TD3Session (no game frames while a gui is up, the map change)
  /// </summary>
  [TestFixture]
  [Category('D3Host')]
  TTestD3HostSessionMenu = class
  strict private
    FState: TD3CommonState;
    FWorld: TFakeSessionWorld;
    FWorldRef: IInterface;
    FMainMenu: TFakeSessionGui;
    FIntro: TFakeSessionGui;
    FMenu: TD3SessionMenu;
    FMenuRef: ID3SessionMenu;
    FSession: TD3Session;
    FSessionRef: IInterface;
    procedure Escape;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAttivareIlMenuPrincipaleConLeSueVariabili;
    [Test]
    procedure DovrebbeIgnorareUnSecondoStartMenu;
    [Test]
    procedure DovrebbeIniziareLaPartitaConLaDifficoltaDellaGui;
    [Test]
    procedure DovrebbeIniziareLaMappaDelComando;
    [Test]
    procedure LIntroDovrebbeChiudersiConStartGame;
    [Test]
    procedure QuitDovrebbeUscireDalMenu;
    [Test]
    procedure CloseNonDovrebbeChiudereIlMenuSenzaPartita;
    [Test]
    procedure PlayDovrebbePrendereIlCanaleDiUnaCifra;
    [Test]
    procedure ExecDovrebbeEseguireSubitoIlComando;
    [Test]
    procedure LANConnectDovrebbeFermareIComandiSeguenti;
    [Test]
    procedure EscSenzaGuiDovrebbeAprireIlMenu;
    [Test]
    procedure EscDovrebbeLasciareIlGiocoSeLoChiede;
    [Test]
    procedure SenzaGuiNonDovrebbePrendereGliEventi;
    [Test]
    procedure DovrebbeDisegnareLaGuiAttivaOIlGioco;
    [Test]
    procedure IlCaricamentoDovrebbeDisegnareLaGuiDellaMappaVentiVolte;
    [Test]
    procedure LaSessioneNonDovrebbeFarGirareIlGiocoConUnaGui;
    [Test]
    procedure DisconnectDovrebbeTornareAlMenu;
    /// <summary>
    ///   The commands of the restart menu: play on the game sound world, restart to the host, exec appended, the
    ///   commands of the saves taken
    /// </summary>
    [Test]
    procedure IlMenuDiRiavvioDovrebbeRiavviareSuonareEdEseguire;
    /// <summary>quit of the restart menu: nothing runs after it</summary>
    [Test]
    procedure QuitDelMenuDiRiavvioDovrebbeUscire;
    /// <summary>Without guis/restart.gui no gui comes up</summary>
    [Test]
    procedure SenzaLaGuiDiRiavvioNonDovrebbeAprireNulla;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.Input.Types;

{ TTestD3HostSessionMenu }

procedure TTestD3HostSessionMenu.Setup;
var
  LServices: TD3SessionMenuServices;
begin
  FState := TD3CommonState.Create;
  FState.FrameTime := 160;
  FWorld := TFakeSessionWorld.Create;
  FWorldRef := FWorld as IInterface;
  FMainMenu := FWorld.AddGui('guis/mainmenu.gui');
  FIntro := FWorld.AddGui('guis/intro.gui');
  LServices := Default(TD3SessionMenuServices);
  LServices.Guis := FWorld;
  LServices.Screen := FWorld;
  LServices.Host := FWorld;
  LServices.Sounds := FWorld;
  LServices.CVars := FWorld;
  LServices.Values := FWorld;
  LServices.Buffer := FWorld;
  FMenu := TD3SessionMenu.Create(FState, LServices);
  FMenuRef := FMenu;
  FSession := TD3Session.Create(FState, FWorld, FWorld);
  FSessionRef := FSession as IInterface;
  FSession.AttachMenu(FMenuRef);
end;

procedure TTestD3HostSessionMenu.TearDown;
begin
  FSessionRef := nil;
  FMenuRef := nil;
  FWorldRef := nil;
  FreeAndNil(FState);
end;

procedure TTestD3HostSessionMenu.Escape;
begin
  FMenu.ProcessEvent(TD3SysEvent.Make(SE_KEY, K_ESCAPE, 1));
end;

procedure TTestD3HostSessionMenu.DovrebbeAttivareIlMenuPrincipaleConLeSueVariabili;
begin
  FMenu.StartMenu(True);
  Assert.AreEqual('guis/mainmenu.gui', string(FMenu.ActiveGuiName));
  Assert.AreEqual('0', string(FMainMenu.GetStateString('inGame')));
  Assert.AreEqual('-1', string(FMainMenu.GetStateString('loadgame_sel_0')));
  Assert.AreEqual('lang #str_07212', string(FMainMenu.GetStateString('game_list')));
  Assert.AreEqual('1', string(FMainMenu.GetStateString('skin1')), 'without valid skins the first is chosen');
  // SetGUI: an empty event and Activate, then the named event of StartMenu
  Assert.AreEqual('bindings', FMainMenu.Calls[0]);
  Assert.AreEqual('event 0 0 0 at 160', FMainMenu.Calls[1]);
  Assert.AreEqual('activate True', FMainMenu.Calls[2]);
  Assert.AreEqual('named playIntro', FMainMenu.Calls[3]);
  Assert.AreEqual('menu world', FWorld.Log[0]);
end;

procedure TTestD3HostSessionMenu.DovrebbeIgnorareUnSecondoStartMenu;
var
  LCalls: Integer;
begin
  FMenu.StartMenu(False);
  LCalls := FMainMenu.Calls.Count;
  FMenu.StartMenu(False);
  Assert.AreEqual(LCalls, FMainMenu.Calls.Count);
end;

procedure TTestD3HostSessionMenu.DovrebbeIniziareLaPartitaConLaDifficoltaDellaGui;
begin
  FMenu.StartMenu(False);
  FMainMenu.SetStateInt('skill', 2);
  FMainMenu.QueueCommand('play guisounds_click ; startgame');
  FMenu.GuiFrameEvents;
  Assert.AreEqual(2, FWorld.GetInteger('g_skill'));
  Assert.AreEqual('new game game/mars_city1', FWorld.Log[2], 'without a map the one of the full game');
  Assert.AreEqual('guis/intro.gui', string(FMenu.ActiveGuiName));
  Assert.AreEqual('statechanged', FIntro.Calls[FIntro.Calls.Count - 1]);
  Assert.AreEqual(1, Integer(Length(FMenu.Commands)));
end;

procedure TTestD3HostSessionMenu.DovrebbeIniziareLaMappaDelComando;
begin
  FMenu.StartMenu(False);
  FMainMenu.QueueCommand('startGame game/alphalabs1 ; play xx ; play y');
  FMenu.GuiFrameEvents;
  Assert.AreEqual('new game game/alphalabs1', FWorld.Log[1]);
  Assert.AreEqual('play xx 1', FWorld.Log[FWorld.Log.Count - 2], 'the commands after startGame still run');
  // as the original: a name of one character is the channel, and the sound is the next argument (none here)
  Assert.AreEqual('play  0', FWorld.Log[FWorld.Log.Count - 1]);
end;

procedure TTestD3HostSessionMenu.LIntroDovrebbeChiudersiConStartGame;
begin
  FMenu.StartMenu(False);
  FMainMenu.QueueCommand('startgame');
  FMenu.GuiFrameEvents;
  FIntro.QueueCommand('play guisounds_IntroSound');
  FMenu.GuiFrameEvents;
  Assert.IsTrue(FMenu.IsActive);
  FIntro.QueueCommand('startgame');
  FMenu.GuiFrameEvents;
  Assert.IsFalse(FMenu.IsActive);
  Assert.AreEqual('game world', FWorld.Log[FWorld.Log.Count - 1]);
  Assert.AreEqual('clear menu emitters', FWorld.Log[FWorld.Log.Count - 2]);
  Assert.AreEqual('play guisounds_IntroSound -1', FWorld.Log[FWorld.Log.Count - 3]);
end;

procedure TTestD3HostSessionMenu.QuitDovrebbeUscireDalMenu;
begin
  FMenu.StartMenu(False);
  FMainMenu.QueueCommand('quit ; play never');
  FMenu.GuiFrameEvents;
  Assert.IsFalse(FMenu.IsActive);
  Assert.AreEqual('quit', FWorld.Log[FWorld.Log.Count - 1], 'nothing runs after quit');
end;

procedure TTestD3HostSessionMenu.CloseNonDovrebbeChiudereIlMenuSenzaPartita;
begin
  FMenu.StartMenu(False);
  FMainMenu.QueueCommand('close');
  FMenu.GuiFrameEvents;
  Assert.IsTrue(FMenu.IsActive);
  FWorld.MapSpawned := True;
  FMainMenu.QueueCommand('close');
  FMenu.GuiFrameEvents;
  Assert.IsFalse(FMenu.IsActive);
end;

procedure TTestD3HostSessionMenu.PlayDovrebbePrendereIlCanaleDiUnaCifra;
begin
  FMenu.StartMenu(False);
  FMainMenu.QueueCommand('play 3 guisounds_a ; play guisounds_b ; music guisounds_c');
  FMenu.GuiFrameEvents;
  Assert.AreEqual('play guisounds_a 3', FWorld.Log[1]);
  Assert.AreEqual('play guisounds_b 1', FWorld.Log[2]);
  Assert.AreEqual('play guisounds_c 2', FWorld.Log[3]);
end;

procedure TTestD3HostSessionMenu.ExecDovrebbeEseguireSubitoIlComando;
begin
  FMenu.StartMenu(False);
  FMainMenu.QueueCommand('exec disconnect');
  FMenu.GuiFrameEvents;
  Assert.AreEqual(Format('buffer %d disconnect', [Ord(ceNow)]), FWorld.Log[1]);
end;

procedure TTestD3HostSessionMenu.LANConnectDovrebbeFermareIComandiSeguenti;
begin
  FMenu.StartMenu(False);
  FMainMenu.QueueCommand('inetConnect ; play aa ; LANConnect ; play bb');
  FMenu.GuiFrameEvents;
  // inetConnect without an address goes on, LANConnect returns as in the original
  Assert.AreEqual('play aa 1', FWorld.Log[FWorld.Log.Count - 1]);
  FMainMenu.SetStateString('inetGame', '10.0.0.1');
  FMainMenu.QueueCommand('inetConnect ; play cc');
  FMenu.GuiFrameEvents;
  Assert.AreEqual('play aa 1', FWorld.Log[FWorld.Log.Count - 1], 'with an address inetConnect returns');
end;

procedure TTestD3HostSessionMenu.EscSenzaGuiDovrebbeAprireIlMenu;
begin
  FWorld.MapSpawned := True;
  Escape;
  Assert.AreEqual('guis/mainmenu.gui', string(FMenu.ActiveGuiName));
  Assert.AreEqual('1', string(FMainMenu.GetStateString('inGame')));
  Assert.AreEqual('named noIntro', FMainMenu.Calls[FMainMenu.Calls.Count - 1]);
end;

procedure TTestD3HostSessionMenu.EscDovrebbeLasciareIlGiocoSeLoChiede;
begin
  FWorld.Escape := erIgnore;
  Escape;
  Assert.IsFalse(FMenu.IsActive, 'the game skipped its cinematic');
end;

procedure TTestD3HostSessionMenu.SenzaGuiNonDovrebbePrendereGliEventi;
begin
  Assert.IsFalse(FMenu.ProcessEvent(TD3SysEvent.Make(SE_KEY, K_SPACE, 1)));
  FMenu.StartMenu(False);
  Assert.IsTrue(FMenu.ProcessEvent(TD3SysEvent.Make(SE_MOUSE, 3, 4)));
  Assert.AreEqual('event 3 3 4 at 160', FMainMenu.Calls[FMainMenu.Calls.Count - 1]);
end;

procedure TTestD3HostSessionMenu.DovrebbeDisegnareLaGuiAttivaOIlGioco;
begin
  FMenu.UpdateScreen;
  FMenu.StartMenu(False);
  FMenu.UpdateScreen;
  FMainMenu.SetStateString('gameDraw', '1');
  FWorld.MapSpawned := True;
  FMenu.UpdateScreen;
  Assert.AreEqual('console', FWorld.Screens[0]);
  Assert.AreEqual('gui guis/mainmenu.gui', FWorld.Screens[1]);
  Assert.AreEqual('game', FWorld.Screens[2], 'a gui drawn by the game is not drawn by the session');
  Assert.AreEqual('redraw at 160', FMainMenu.Calls[FMainMenu.Calls.Count - 1]);
end;

procedure TTestD3HostSessionMenu.IlCaricamentoDovrebbeDisegnareLaGuiDellaMappaVentiVolte;
var
  LLoading: TFakeSessionGui;
  LIndex: Integer;
begin
  LLoading := FWorld.AddGui('guis/map/test1.gui');
  FSession.Map('maps/game/test1');
  Assert.AreEqual(20, FWorld.Screens.Count, 'from 0 to 1 by 0.05 (as a float the twentieth step reaches 1)');
  for LIndex := 0 to FWorld.Screens.Count - 1 do
    Assert.AreEqual('loading guis/map/test1.gui', FWorld.Screens[LIndex]);
  Assert.AreEqual(Double(0.95), Double(LLoading.GetStateFloat('map_loading')), 0.0001);
  FSession.Map('maps/game/other');
  Assert.AreEqual(20, FWorld.Screens.Count, 'no gui of the map and no loading.gui: nothing to draw');
  FWorld.MapSpawned := True;
  FSession.UpdateScreen(False);
  Assert.AreEqual('game', FWorld.Screens[FWorld.Screens.Count - 1]);
end;

procedure TTestD3HostSessionMenu.LaSessioneNonDovrebbeFarGirareIlGiocoConUnaGui;
begin
  FSession.Map('maps/game/test1');
  FWorld.MapSpawned := True;
  FSession.Frame;
  Assert.AreEqual(1, FSession.GameFrames);
  FSession.StartMenu(False);
  FSession.Frame;
  Assert.AreEqual(1, FSession.GameFrames, 'the menu is up');
  Assert.AreEqual(TD3SessionState.ssInGame, FSession.Status, 'the menu does not stop the map');
  FMainMenu.QueueCommand('close');
  FSession.Frame;
  Assert.AreEqual(2, FSession.GameFrames, 'close gave the game back in the frame of the command');
end;

procedure TTestD3HostSessionMenu.DisconnectDovrebbeTornareAlMenu;
begin
  FSession.Map('maps/game/test1');
  FSession.Disconnect;
  Assert.AreEqual(TD3SessionState.ssIdle, FSession.Status);
  Assert.AreEqual('guis/mainmenu.gui', string(FMenu.ActiveGuiName));
  Assert.AreEqual('unload', FWorld.Log[FWorld.Log.Count - 2]);
end;

procedure TTestD3HostSessionMenu.IlMenuDiRiavvioDovrebbeRiavviareSuonareEdEseguire;
var
  LRestart: TFakeSessionGui;
begin
  LRestart := FWorld.AddGui('guis/restart.gui');
  FMenu.ShowRestartMenu;
  Assert.AreEqual('guis/restart.gui', string(FMenu.ActiveGuiName));
  Assert.AreEqual('-1', string(LRestart.GetStateString('loadgame_sel_0')), 'SetSaveGameGuiVars');
  FWorld.Log.Clear;
  LRestart.QueueCommand('play guisounds_ping2 ; restart ; loadGame ; exec disconnect');
  FMenu.GuiFrameEvents;
  Assert.AreEqual('game play guisounds_ping2'#13#10'restart'#13#10 + Format('buffer %d disconnect', [Ord(ceAppend)]) +
    #13#10, FWorld.Log.Text);
end;

procedure TTestD3HostSessionMenu.QuitDelMenuDiRiavvioDovrebbeUscire;
var
  LRestart: TFakeSessionGui;
begin
  LRestart := FWorld.AddGui('guis/restart.gui');
  FMenu.ShowRestartMenu;
  LRestart.QueueCommand('quit ; restart');
  FMenu.GuiFrameEvents;
  Assert.IsFalse(FMenu.IsActive);
  Assert.AreEqual('quit', FWorld.Log[FWorld.Log.Count - 1], 'nothing runs after quit');
end;

procedure TTestD3HostSessionMenu.SenzaLaGuiDiRiavvioNonDovrebbeAprireNulla;
begin
  FMenu.ShowRestartMenu;
  Assert.IsFalse(FMenu.IsActive);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3HostSessionMenu);

end.
