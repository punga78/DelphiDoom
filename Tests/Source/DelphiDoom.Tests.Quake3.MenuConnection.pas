{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the connection ui is told      }
{  about (connstate_t of q_shared.h)                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.MenuConnection;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3MenuConnection = class
  public
    [Test]
    procedure LaFaseDovrebbeDareLoStatoDellaConnessione;
    [Test]
    procedure UnaMappaInCaricamentoDovrebbeDareChallenging;
  end;

implementation

uses
  DelphiDoom.Console.Q3.Factory, DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Q3Host.ClientState,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Quake3.Menu.Connection;

procedure TTestQ3MenuConnection.LaFaseDovrebbeDareLoStatoDellaConnessione;
var
  LConsole: TQ3Console;
  LState: TQ3ClientState;
  LStateKeeper: IQ3HostClientState;
  LConnection: IQ3HostUiConnection;
  LPhase: TQ3DummyClientPhase;
  LClient: TQ3HostUiClientState;
begin
  LConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  try
    LConsole.Init;
    LState := TQ3ClientState.Create(LConsole.Arguments);
    LStateKeeper := LState;
    LPhase := TQ3DummyClientPhase.Waiting;
    LConnection := TQ3MenuConnection.Create(LState,
      function: TQ3DummyClientPhase
      begin
        Result := LPhase;
      end);
    // CA_DISCONNECTED
    Assert.AreEqual<Integer>(1, LConnection.GetClientState.ConnectionState);
    LPhase := TQ3DummyClientPhase.Playing;
    LClient := LConnection.GetClientState;
    // CA_ACTIVE
    Assert.AreEqual<Integer>(8, LClient.ConnectionState);
    Assert.AreEqual('localhost', string(LClient.ServerName));
    LConnection := nil;
    LStateKeeper := nil;
  finally
    LConsole.Free;
  end;
end;

procedure TTestQ3MenuConnection.UnaMappaInCaricamentoDovrebbeDareChallenging;
var
  LConsole: TQ3Console;
  LState: TQ3ClientState;
  LStateKeeper: IQ3HostClientState;
  LConnection: IQ3HostUiConnection;
  LLoading: Boolean;
begin
  LConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  try
    LConsole.Init;
    LState := TQ3ClientState.Create(LConsole.Arguments);
    LStateKeeper := LState;
    LLoading := False;
    LConnection := TQ3MenuConnection.Create(LState,
      function: TQ3DummyClientPhase
      begin
        Result := TQ3DummyClientPhase.Waiting;
      end,
      function: Boolean
      begin
        Result := LLoading;
      end);
    Assert.AreEqual<Integer>(1, LConnection.GetClientState.ConnectionState);
    LLoading := True;
    // CA_CHALLENGING
    Assert.AreEqual<Integer>(4, LConnection.GetClientState.ConnectionState);
    LConnection := nil;
    LStateKeeper := nil;
  finally
    LConsole.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3MenuConnection);

end.
