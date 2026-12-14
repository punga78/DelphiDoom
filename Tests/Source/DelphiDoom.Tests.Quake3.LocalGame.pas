{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - "map", "addbot" and           }
{  "disconnect" of the client, and where the client is, with two consoles and  }
{  a ui that records                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.LocalGame;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Q3Host.ClientUi.Intf, DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.LocalGame.Intf,
  DelphiDoom.Quake3.LocalGame, DelphiDoom.Tests.Quake3.ClientUiFake;

type
  /// <summary>Records that it was asked to copy the variables</summary>
  TQ3FakeCvarMirror = class(TInterfacedObject, IQ3ServerCvarMirror)
  strict private
    FCalls: TStrings;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ACalls: TStrings);
    /// <inheritdoc/>
    procedure Update;
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 il finto TQ3FakeCvarMirror serve solo a questa fixture
  TTestQ3LocalGame = class
  strict private
    FClient: TQ3Console;
    FServer: TQ3Console;
    FCalls: TStringList;
    FUi: TQ3FakeClientUi;
    FUiKeeper: IQ3ClientUi;
    FGame: IQ3LocalGame;
    FRunning: Boolean;
    FLevelExists: Boolean;
    FPhase: TQ3DummyClientPhase;
    FMirror: IQ3ServerCvarMirror;
    procedure CreateGame(AHasMainMenu: Boolean);
    function Calls: string;
    function ServerLines: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaServerIlClientDovrebbeEssereSconnesso;
    [Test]
    procedure SenzaMenuPrincipaleNonDovrebbeEssereSconnesso;
    [Test]
    procedure ColServerIlClientDovrebbeCollegarsiFinoAllaPartita;
    [Test]
    procedure MapDovrebbeChiudereIlMenuPassareLaRigaAlServerEMostrareLaConnessione;
    [Test]
    procedure UnaMappaCheNonParteDovrebbeRiportareAlMenu;
    [Test]
    procedure UnaMappaCheNonCeNonDovrebbeArrivareAlServer;
    [Test]
    procedure MapDovrebbePortareLeVariabiliDellaPartitaAlServer;
    [Test]
    procedure SpmapDovrebbeImpostareLaPartitaAUnGiocatore;
    [Test]
    procedure AddBotDovrebbePassareLaRigaAlServer;
    [Test]
    procedure DisconnectDovrebbeChiudereLaPartitaSoloAlloStadio;
    [Test]
    procedure SenzaMenuPrincipaleDisconnectDovrebbeUscire;
    [Test]
    procedure MapRestartEClientKickDovrebberoPassareAlServer;
    [Test]
    procedure SenzaServerMapRestartEClientKickDovrebberoDirlo;
    [Test]
    procedure IlFrameDovrebbeAggiornareLeVariabiliDopoLaDisconnessione;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Tests.Quake3.CommandForwarder;

{ TQ3FakeCvarMirror }

constructor TQ3FakeCvarMirror.Create(const ACalls: TStrings);
begin
  inherited Create;
  FCalls := ACalls;
end;

procedure TQ3FakeCvarMirror.Update;
begin
  FCalls.Add('mirror');
end;

{ TTestQ3LocalGame }

procedure TTestQ3LocalGame.Setup;
begin
  FClient := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FClient.Init;
  FServer := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FServer.Init;
  FCalls := TStringList.Create;
  FUi := TQ3FakeClientUi.Create(FCalls);
  FUiKeeper := FUi;
  FUi.Running := True;
  FRunning := False;
  FLevelExists := True;
  FPhase := TQ3DummyClientPhase.Waiting;
end;

procedure TTestQ3LocalGame.TearDown;
begin
  FGame := nil;
  FMirror := nil;
  FUiKeeper := nil;
  FServer.Free;
  FClient.Free;
  FCalls.Free;
end;

procedure TTestQ3LocalGame.CreateGame(AHasMainMenu: Boolean);
var
  LSettings: TQ3LocalGameSettings;
begin
  LSettings := Default(TQ3LocalGameSettings);
  LSettings.Arguments := FClient.Arguments;
  LSettings.ClientCVars := FClient.CVars;
  LSettings.ServerCVars := FServer.CVars;
  LSettings.ServerBuffer := FServer.Buffer;
  LSettings.Print := TQ3FakeForwardPrint.Create(FCalls);
  LSettings.Ui :=
    function: IQ3ClientUi
    begin
      Result := FUiKeeper;
    end;
  LSettings.Phase :=
    function: TQ3DummyClientPhase
    begin
      Result := FPhase;
    end;
  LSettings.ServerRunning :=
    function: Boolean
    begin
      Result := FRunning;
    end;
  LSettings.ShowConnecting :=
    procedure
    begin
      FCalls.Add('connecting');
    end;
  LSettings.Shutdown :=
    procedure
    begin
      FCalls.Add('shutdown');
    end;
  LSettings.LevelExists :=
    function(AName: AnsiString): Boolean
    begin
      Result := FLevelExists;
    end;
  LSettings.Quit :=
    procedure
    begin
      FCalls.Add('quit');
    end;
  LSettings.HasMainMenu := AHasMainMenu;
  LSettings.Mirror := FMirror;
  FGame := TQ3LocalGame.Create(LSettings);
  FGame.Register(FClient.Commands);
end;

function TTestQ3LocalGame.Calls: string;
begin
  Result := string.Join(',', FCalls.ToStringArray);
end;

function TTestQ3LocalGame.ServerLines: string;
begin
  Result := string(FServer.Buffer.Pending);
end;

procedure TTestQ3LocalGame.SenzaServerIlClientDovrebbeEssereSconnesso;
begin
  CreateGame(True);
  Assert.IsTrue(FGame.Situation = TQ3Situation.Disconnected);
end;

procedure TTestQ3LocalGame.SenzaMenuPrincipaleNonDovrebbeEssereSconnesso;
begin
  CreateGame(False);
  Assert.IsTrue(FGame.Situation = TQ3Situation.Session);
end;

procedure TTestQ3LocalGame.ColServerIlClientDovrebbeCollegarsiFinoAllaPartita;
begin
  CreateGame(True);
  FRunning := True;
  Assert.IsTrue(FGame.Situation = TQ3Situation.Connecting);
  FPhase := TQ3DummyClientPhase.Playing;
  Assert.IsTrue(FGame.Situation = TQ3Situation.Session);
end;

procedure TTestQ3LocalGame.MapDovrebbeChiudereIlMenuPassareLaRigaAlServerEMostrareLaConnessione;
begin
  CreateGame(True);
  FClient.Commands.ExecuteString('map oa_dm1');
  Assert.AreEqual('menu 0,connecting', Calls);
  Assert.AreEqual('map oa_dm1'#10, ServerLines);
  Assert.IsTrue(FGame.Situation = TQ3Situation.Connecting);
end;

procedure TTestQ3LocalGame.UnaMappaCheNonParteDovrebbeRiportareAlMenu;
begin
  CreateGame(True);
  FClient.Commands.ExecuteString('map niente');
  // the server ran the line and did not start
  FServer.Buffer.Execute;
  Assert.IsTrue(FGame.Situation = TQ3Situation.Disconnected);
end;

procedure TTestQ3LocalGame.UnaMappaCheNonCeNonDovrebbeArrivareAlServer;
begin
  CreateGame(True);
  FLevelExists := False;
  FClient.Commands.ExecuteString('map manca');
  // the fake print keeps the text without the line end
  Assert.AreEqual('Can''t find map maps/manca.bsp', Calls, 'il menu resta');
  Assert.AreEqual('', ServerLines);
  Assert.IsTrue(FGame.Situation = TQ3Situation.Disconnected);
end;

procedure TTestQ3LocalGame.MapDovrebbePortareLeVariabiliDellaPartitaAlServer;
begin
  CreateGame(True);
  FClient.CVars.SetValueText('g_gametype', '3');
  FClient.CVars.SetValueText('fraglimit', '25');
  FClient.Commands.ExecuteString('map oa_dm1');
  Assert.AreEqual('3', string(FServer.CVars.VariableString('g_gametype')));
  Assert.AreEqual('25', string(FServer.CVars.VariableString('fraglimit')));
end;

procedure TTestQ3LocalGame.SpmapDovrebbeImpostareLaPartitaAUnGiocatore;
begin
  CreateGame(True);
  FClient.Commands.ExecuteString('spmap oa_dm1');
  Assert.AreEqual('2', string(FServer.CVars.VariableString('g_gametype')));
  Assert.AreEqual('8', string(FServer.CVars.VariableString('sv_maxclients')));
  Assert.AreEqual('map oa_dm1'#10, ServerLines);
end;

procedure TTestQ3LocalGame.AddBotDovrebbePassareLaRigaAlServer;
begin
  CreateGame(True);
  FRunning := True;
  FClient.Commands.ExecuteString('addbot Sarge 3');
  Assert.AreEqual('addbot Sarge 3'#10, ServerLines);
end;

procedure TTestQ3LocalGame.DisconnectDovrebbeChiudereLaPartitaSoloAlloStadio;
begin
  CreateGame(True);
  FGame.Frame;
  FRunning := True;
  FClient.Commands.ExecuteString('disconnect');
  Assert.AreEqual('', Calls, 'il comando puo'' girare mentre cgame disegna');
  FGame.Frame;
  FGame.Frame;
  Assert.AreEqual('shutdown', Calls);
end;

procedure TTestQ3LocalGame.SenzaMenuPrincipaleDisconnectDovrebbeUscire;
begin
  CreateGame(False);
  FClient.Commands.ExecuteString('disconnect');
  Assert.AreEqual('quit', Calls);
end;

procedure TTestQ3LocalGame.MapRestartEClientKickDovrebberoPassareAlServer;
begin
  CreateGame(True);
  FRunning := True;
  FClient.Commands.ExecuteString('map_restart 0');
  FClient.Commands.ExecuteString('clientkick 2');
  Assert.AreEqual('map_restart 0'#10'clientkick 2'#10, ServerLines);
end;

procedure TTestQ3LocalGame.SenzaServerMapRestartEClientKickDovrebberoDirlo;
begin
  CreateGame(True);
  FClient.Commands.ExecuteString('map_restart 0');
  FClient.Commands.ExecuteString('clientkick 2');
  Assert.AreEqual('', ServerLines);
  Assert.IsTrue(Calls.Contains('Server is not running.'), Calls);
end;

procedure TTestQ3LocalGame.IlFrameDovrebbeAggiornareLeVariabiliDopoLaDisconnessione;
begin
  FMirror := TQ3FakeCvarMirror.Create(FCalls);
  CreateGame(True);
  FRunning := True;
  FClient.Commands.ExecuteString('disconnect');
  FGame.Frame;
  Assert.AreEqual('shutdown,mirror', Calls);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3LocalGame);

end.
