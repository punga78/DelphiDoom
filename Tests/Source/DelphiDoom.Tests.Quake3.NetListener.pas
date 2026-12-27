{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - the sockets a listening Quake III server opens:    }
{  net_enabled, net_ip6 and net_port6 of ioquake3 (NET_GetCvars, NET_OpenIP),  }
{  on the IPv6 network in memory (no socket)                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NetListener;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Net.Datagram6.Intf, DelphiDoom.Tests.Q3Host.Support, DelphiDoom.Tests.Quake3.Udp6Fake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3NetListener = class
  strict private
    FConsole: TQ3Console;
    FPrint: TQ3RecordingConsole;
    FPrintIntf: IInterface;
    FNetwork: TQ3FakeUdp6Network;
    FUdp6: INetUdp6;
    function Open6: INetDatagramSocket6;
    procedure SetVariable(const AName, AValue: AnsiString);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LeVariabiliDovrebberoAvereIDefaultDiIoquake3;
    [Test]
    procedure IlSocketIpv6DovrebbeUsareNetPort6ENonLaPortaIpv4;
    [Test]
    procedure UnaPortaIpv6OccupataDovrebbeFarProvareLaSuccessiva;
    [Test]
    procedure SenzaIlBitIpv6DiNetEnabledNonDovrebbeAprireIpv6;
    [Test]
    procedure NetIp6DovrebbeEssereLIndirizzoDelSocket;
    [Test]
    procedure UnNetIp6NonValidoDovrebbeLasciareIlServerSuIpv4;
  end;

implementation

uses
  DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Tests.Quake3.Udp6Recording,
  DelphiDoom.Quake3.Net.Listener;

procedure TTestQ3NetListener.Setup;
begin
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FPrint := TQ3RecordingConsole.Create(nil);
  FPrintIntf := FPrint;
  FNetwork := TQ3FakeUdp6Network.Create;
  FUdp6 := FNetwork.Machine(Ip6Address('fd00::1', 0, 0));
end;

procedure TTestQ3NetListener.TearDown;
begin
  FUdp6 := nil;
  FreeAndNil(FNetwork);
  FPrintIntf := nil;
  FreeAndNil(FConsole);
end;

procedure TTestQ3NetListener.SetVariable(const AName, AValue: AnsiString);
begin
  // as a "+set" of the command line, before the server registers the variable
  FConsole.CVars.Get(AName, AValue, 0);
  FConsole.CVars.Set2(AName, AValue, True);
end;

function TTestQ3NetListener.Open6: INetDatagramSocket6;
begin
  Result := TQ3NetListener.Open6(FUdp6, FConsole.CVars, FPrint);
end;

procedure TTestQ3NetListener.LeVariabiliDovrebberoAvereIDefaultDiIoquake3;
begin
  TQ3NetListener.RegisterCVars(FConsole.CVars);
  Assert.AreEqual(3, FConsole.CVars.VariableIntegerValue('net_enabled'));
  Assert.AreEqual('::', string(FConsole.CVars.VariableString('net_ip6')));
  Assert.AreEqual(27960, FConsole.CVars.VariableIntegerValue('net_port6'));
  Assert.AreEqual('ff04::696f:7175:616b:6533', string(FConsole.CVars.VariableString('net_mcast6addr')));
  Assert.AreEqual('0', string(FConsole.CVars.VariableString('net_mcast6iface')));
end;

procedure TTestQ3NetListener.IlSocketIpv6DovrebbeUsareNetPort6ENonLaPortaIpv4;
var
  LSocket: INetDatagramSocket6;
begin
  SetVariable('net_port', '27961');
  SetVariable('net_port6', '27970');
  LSocket := Open6;
  Assert.IsNotNull(LSocket);
  Assert.AreEqual(27970, Integer(LSocket.LocalPort));
  Assert.Contains(FPrint.Texts.Text, 'listening on IPv6 UDP port 27970');
end;

procedure TTestQ3NetListener.UnaPortaIpv6OccupataDovrebbeFarProvareLaSuccessiva;
var
  LBlocker, LSocket: INetDatagramSocket6;
begin
  LBlocker := FUdp6.Open(TNetDatagramAddress6.AnyHost(27960));
  LSocket := Open6;
  Assert.AreEqual(27961, Integer(LSocket.LocalPort));
  Assert.AreEqual(27961, FConsole.CVars.VariableIntegerValue('net_port6'), 'net_port6 dice la porta trovata');
end;

procedure TTestQ3NetListener.SenzaIlBitIpv6DiNetEnabledNonDovrebbeAprireIpv6;
begin
  SetVariable('net_enabled', '1');
  Assert.IsNull(Open6);
  Assert.AreEqual(0, FNetwork.Opened, 'nessun socket');
  Assert.AreEqual('', FPrint.Texts.Text);
end;

procedure TTestQ3NetListener.NetIp6DovrebbeEssereLIndirizzoDelSocket;
var
  LRecording: IRecordingUdp6;
begin
  LRecording := TRecordingUdp6.Create(FUdp6);
  FUdp6 := LRecording;
  SetVariable('net_ip6', 'fd00::1');
  SetVariable('net_ip', '127.0.0.1');
  Assert.IsNotNull(Open6);
  Assert.IsTrue(LRecording.Opened.Same(Ip6Address('fd00::1', 0, 27960)), 'net_ip6 vince su net_ip 127.x');
end;

procedure TTestQ3NetListener.UnNetIp6NonValidoDovrebbeLasciareIlServerSuIpv4;
begin
  SetVariable('net_ip6', 'not-an-address');
  Assert.IsNull(Open6);
  Assert.Contains(FPrint.Texts.Text, 'net_ip6 "not-an-address" is not an address');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3NetListener);

end.
