{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - Com_GameRestart and Com_GameRestart_f of ioquake3  }
{  on steps that write down the calls; the order is read from common.c of      }
{  Reference\ioquake3 (the C needs the whole engine: no C is run)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.GameRestart;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Quake3.GameRestart.Intf, DelphiDoom.Quake3.GameRestart;

type
  /// <summary>The steps of the change of mod as lines</summary>
  TQ3FakeGameRestartSteps = class(TInterfacedObject, IQ3GameRestartSteps)
  strict private
    FLog: TStrings;
  public
    Server: Boolean;
    Client: Boolean;
    // the step that raises, as a Com_Error would
    FailOn: string;
    // a step that asks for another change (an "exec" with game_restart)
    Again: TProc;
    /// <summary>The lines go to ALog</summary>
    constructor Create(const ALog: TStrings);
    procedure Step(const AText: string);
    function ServerRunning: Boolean;
    procedure ShutdownServer(const AReason: AnsiString);
    function ClientRunning: Boolean;
    procedure DisconnectClient;
    procedure ShutdownClient(const AReason: AnsiString; ADisconnect: Boolean);
    procedure RestartFileSystem(AChecksumFeed: Integer);
    procedure RestartVariables;
    procedure ExecuteConfig;
    procedure RestartNetwork;
    procedure InitClient;
    procedure SetGame(const AGame: AnsiString);
  end;

  [TestFixture]
  [Category('Quake3')]
  TTestQ3GameRestart = class // stile-ok: S05 il finto dei passi serve solo a questa fixture
  strict private
    FLog: TStringList;
    FSteps: TQ3FakeGameRestartSteps;
    FStepsIntf: IQ3GameRestartSteps;
    FConsole: TQ3Console;
    FRestart: TQ3GameRestart;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure PrimaDellaFineDiComInitNonDovrebbeFareNulla;
    [Test]
    procedure GameRestartDovrebbeFermareTuttoERipartireComeIlC;
    [Test]
    procedure UnCambioDaConnectNonDovrebbeRiavviareLaRete;
    [Test]
    procedure SenzaServerNeClientDovrebbeRiavviareSoloFileEVariabili;
    [Test]
    procedure UnCambioDentroUnCambioDovrebbeEssereIgnorato;
    [Test]
    procedure UnErroreDovrebbeFarRipartireIlClientEPassareOltre;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter;

resourcestring
  SInvalidGameFolder = 'Invalid game folder';

{ TQ3FakeGameRestartSteps }

constructor TQ3FakeGameRestartSteps.Create(const ALog: TStrings);
begin
  inherited Create;
  FLog := ALog;
end;

procedure TQ3FakeGameRestartSteps.Step(const AText: string);
begin
  FLog.Add(AText);
  if AText = FailOn then
    raise Exception.Create(SInvalidGameFolder);
end;

function TQ3FakeGameRestartSteps.ServerRunning: Boolean;
begin
  Result := Server;
end;

procedure TQ3FakeGameRestartSteps.ShutdownServer(const AReason: AnsiString);
begin
  Server := False;
  Step('SV_Shutdown ' + string(AReason));
end;

function TQ3FakeGameRestartSteps.ClientRunning: Boolean;
begin
  Result := Client;
end;

procedure TQ3FakeGameRestartSteps.DisconnectClient;
begin
  Step('CL_Disconnect');
end;

procedure TQ3FakeGameRestartSteps.ShutdownClient(const AReason: AnsiString; ADisconnect: Boolean);
begin
  Client := False;
  Step(Format('CL_Shutdown %s %d', [string(AReason), Ord(ADisconnect)]));
end;

procedure TQ3FakeGameRestartSteps.RestartFileSystem(AChecksumFeed: Integer);
begin
  Step(Format('FS_Restart %d', [AChecksumFeed]));
  if Assigned(Again) then
    Again();
end;

procedure TQ3FakeGameRestartSteps.RestartVariables;
begin
  Step('Cvar_Restart');
end;

procedure TQ3FakeGameRestartSteps.ExecuteConfig;
begin
  Step('Com_ExecuteCfg');
end;

procedure TQ3FakeGameRestartSteps.RestartNetwork;
begin
  Step('NET_Restart_f');
end;

procedure TQ3FakeGameRestartSteps.InitClient;
begin
  Client := True;
  Step('CL_Init');
end;

procedure TQ3FakeGameRestartSteps.SetGame(const AGame: AnsiString);
begin
  Step('fs_game ' + string(AGame));
end;

{ TTestQ3GameRestart }

procedure TTestQ3GameRestart.Setup;
begin
  FLog := TStringList.Create;
  FSteps := TQ3FakeGameRestartSteps.Create(FLog);
  FStepsIntf := FSteps;
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FRestart := TQ3GameRestart.Create(FStepsIntf, FConsole.Arguments);
  FRestart.Register(FConsole.Commands);
end;

procedure TTestQ3GameRestart.TearDown;
begin
  FreeAndNil(FRestart);
  FreeAndNil(FConsole);
  FStepsIntf := nil;
  FreeAndNil(FLog);
end;

procedure TTestQ3GameRestart.PrimaDellaFineDiComInitNonDovrebbeFareNulla;
begin
  FSteps.Server := True;
  FRestart.Restart(0, True);
  Assert.AreEqual(0, FLog.Count);
end;

procedure TTestQ3GameRestart.GameRestartDovrebbeFermareTuttoERipartireComeIlC;
begin
  FSteps.Server := True;
  FSteps.Client := True;
  FRestart.FullyInitialized := True;
  FConsole.Commands.ExecuteString('game_restart mymod');
  Assert.AreEqual('fs_game mymod|SV_Shutdown Game directory changed|CL_Disconnect|' +
    'CL_Shutdown Game directory changed 1|FS_Restart 0|Cvar_Restart|Com_ExecuteCfg|NET_Restart_f|CL_Init|',
    FLog.Text.Replace(sLineBreak, '|'));
  Assert.IsFalse(FRestart.Restarting);
end;

procedure TTestQ3GameRestart.UnCambioDaConnectNonDovrebbeRiavviareLaRete;
begin
  FSteps.Client := True;
  FRestart.FullyInitialized := True;
  // FS_ConditionalRestart after the gamestate of a connect: Com_GameRestart( checksumFeed, qfalse )
  FRestart.Restart(1234, False);
  Assert.AreEqual('CL_Shutdown Game directory changed 0|FS_Restart 1234|Cvar_Restart|Com_ExecuteCfg|CL_Init|',
    FLog.Text.Replace(sLineBreak, '|'));
end;

procedure TTestQ3GameRestart.SenzaServerNeClientDovrebbeRiavviareSoloFileEVariabili;
begin
  FRestart.FullyInitialized := True;
  FConsole.Commands.ExecuteString('game_restart');
  Assert.AreEqual('fs_game |FS_Restart 0|Cvar_Restart|Com_ExecuteCfg|NET_Restart_f|',
    FLog.Text.Replace(sLineBreak, '|'));
end;

procedure TTestQ3GameRestart.UnCambioDentroUnCambioDovrebbeEssereIgnorato;
begin
  FRestart.FullyInitialized := True;
  FSteps.Again :=
    procedure
    begin
      Assert.IsTrue(FRestart.Restarting);
      FRestart.Restart(0, True);
    end;
  FRestart.Restart(0, True);
  Assert.AreEqual('FS_Restart 0|Cvar_Restart|Com_ExecuteCfg|NET_Restart_f|', FLog.Text.Replace(sLineBreak, '|'));
end;

procedure TTestQ3GameRestart.UnErroreDovrebbeFarRipartireIlClientEPassareOltre;
begin
  FSteps.Client := True;
  FSteps.FailOn := 'FS_Restart 0';
  FRestart.FullyInitialized := True;
  Assert.WillRaiseAny(
    procedure
    begin
      FRestart.Restart(0, True);
    end);
  // Com_Error: com_gameClientRestarting and the client not running, so CL_Init
  Assert.AreEqual('CL_Disconnect|CL_Shutdown Game directory changed 1|FS_Restart 0|CL_Init|',
    FLog.Text.Replace(sLineBreak, '|'));
  Assert.IsFalse(FRestart.Restarting);
  Assert.IsFalse(FRestart.ClientRestarting);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3GameRestart);

end.
