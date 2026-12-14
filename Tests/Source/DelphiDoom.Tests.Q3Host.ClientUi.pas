{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the ui of a client with a }
{  fake machine. The expected calls are those of CL_InitUI, CL_ShutdownUI and  }
{  UI_GameCommand (cl_ui.c) with the numbers of uiExport_t                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ClientUi;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes, DUnitX.TestFramework, DelphiDoom.Console.Q3.Factory, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Host.ClientUi.Intf;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3ClientUi = class
  strict private
    FConsole: TQ3Console;
    FCalls: TStringList;
    FKeys: IQ3HostKeys;
    FUi: IQ3ClientUi;
    // the answer of every call of the module, its version among them
    FReply: Integer;
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure StartDovrebbeChiedereLaVersioneEFareUiInit;
    [Test]
    procedure UnaVersioneSconosciutaDovrebbeSollevare;
    [Test]
    procedure SenzaStartNessunaChiamataDovrebbeArrivare;
    [Test]
    procedure GliEventiDovrebberoChiamareIlModulo;
    [Test]
    procedure RefreshDovrebbeChiamareSoloConUnMenu;
    [Test]
    procedure LaSchermataDiConnessioneDovrebbeChiamareIlModulo;
    [Test]
    procedure StopDovrebbeTogliereIlCatcherELaPausa;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Qvm.Intf, DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Q3Host.Types,
  DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.ClientKeys, DelphiDoom.Q3Host.ClientUi,
  DelphiDoom.Tests.Q3Host.Support, DelphiDoom.Tests.Q3Host.ClientGame;

procedure TTestQ3ClientUi.Setup;
var
  LSettings: TQ3ClientUiSettings;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FCalls := TStringList.Create;
  FKeys := TQ3ClientKeys.Create;
  // UI_API_VERSION
  FReply := 6;
  LSettings := Default(TQ3ClientUiSettings);
  LSettings.CVars := FConsole.CVars;
  LSettings.Keys := FKeys;
  LSettings.Time := TQ3FixedTime.Create(5000);
  LSettings.Loader :=
    function(const AHost: IQvmHost): IQvmMachine
    begin
      Result := TQ3FakeCgameMachine.Create(FCalls, FReply);
    end;
  FUi := TQ3ClientUi.Create(LSettings);
end;

procedure TTestQ3ClientUi.TearDown;
begin
  FUi := nil;
  FKeys := nil;
  FConsole.Free;
  FCalls.Free;
end;

function TTestQ3ClientUi.Calls: string;
begin
  Result := string.Join(',', FCalls.ToStringArray);
end;

procedure TTestQ3ClientUi.StartDovrebbeChiedereLaVersioneEFareUiInit;
begin
  FUi.Start(True);
  Assert.AreEqual('0,1 1', Calls);
  Assert.IsTrue(FUi.IsRunning);
end;

procedure TTestQ3ClientUi.UnaVersioneSconosciutaDovrebbeSollevare;
begin
  FReply := 5;
  Assert.WillRaise(
    procedure
    begin
      FUi.Start(False);
    end, EQ3ModuleErrorException);
  Assert.IsFalse(FUi.IsRunning);
end;

procedure TTestQ3ClientUi.SenzaStartNessunaChiamataDovrebbeArrivare;
begin
  FKeys.SetCatcher(Q3_KEYCATCH_UI);
  FUi.KeyEvent(27, True);
  FUi.MouseEvent(1, 1);
  FUi.OpenMenu(Q3_UIMENU_INGAME);
  FUi.Refresh;
  Assert.IsFalse(FUi.IsActive);
  Assert.IsFalse(FUi.IsFullscreen);
  Assert.IsFalse(FUi.ConsoleCommand);
  Assert.AreEqual('', Calls);
end;

procedure TTestQ3ClientUi.GliEventiDovrebberoChiamareIlModulo;
begin
  FUi.Start(False);
  FCalls.Clear;
  FUi.OpenMenu(Q3_UIMENU_INGAME);
  FUi.KeyEvent(27, True);
  FUi.MouseEvent(-2, 3);
  Assert.IsTrue(FUi.ConsoleCommand);
  Assert.AreEqual('7 2,3 27 1,4 -2 3,8 5000', Calls);
end;

procedure TTestQ3ClientUi.RefreshDovrebbeChiamareSoloConUnMenu;
begin
  FUi.Start(False);
  FCalls.Clear;
  FUi.Refresh;
  Assert.AreEqual('', Calls);
  FKeys.SetCatcher(Q3_KEYCATCH_UI);
  FUi.Refresh;
  Assert.AreEqual('5 5000', Calls);
end;

procedure TTestQ3ClientUi.LaSchermataDiConnessioneDovrebbeChiamareIlModulo;
begin
  FUi.DrawConnectScreen(False);
  Assert.AreEqual('', Calls);
  FUi.Start(False);
  FCalls.Clear;
  FUi.DrawConnectScreen(False);
  FUi.DrawConnectScreen(True);
  // UI_DRAW_CONNECT_SCREEN
  Assert.AreEqual('9 0,9 1', Calls);
end;

procedure TTestQ3ClientUi.StopDovrebbeTogliereIlCatcherELaPausa;
begin
  FUi.Start(False);
  FCalls.Clear;
  FKeys.SetCatcher(Q3_KEYCATCH_UI or Q3_KEYCATCH_MESSAGE);
  FConsole.CVars.Get('cl_paused', '1', 0);
  FUi.Stop;
  FUi.Stop;
  Assert.AreEqual('2', Calls);
  Assert.AreEqual<Integer>(Q3_KEYCATCH_MESSAGE, FKeys.GetCatcher);
  Assert.AreEqual<Integer>(0, FConsole.CVars.VariableIntegerValue('cl_paused'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ClientUi);

end.
