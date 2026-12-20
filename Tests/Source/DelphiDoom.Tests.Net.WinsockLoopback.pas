{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the net library - the sockets and the resolvers of     }
{  Windows on the loopback (127.0.0.1 and ::1)                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Net.WinsockLoopback;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf,
  DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf;

type
  /// <summary>
  ///   Real Winsock sockets, only on 127.0.0.1 and ::1, ports chosen by Windows, closed in the TearDown. Nothing
  ///   leaves the machine and no name server is asked (only "localhost"). A datagram is looked for in a spin of at
  ///   most two seconds, never a sleep. The IPv6 tests are ignored (not passed) when the machine cannot open a
  ///   socket on ::1
  /// </summary>
  [TestFixture]
  [Category('loopback')]
  TTestNetWinsockLoopback = class
  strict private
    FUdp: INetUdp;
    FUdp6: INetUdp6;
    FSockets: TArray<INetDatagramSocket>;
    FSockets6: TArray<INetDatagramSocket6>;
    function Open4: INetDatagramSocket;
    function Open6: INetDatagramSocket6;
    function To4(const ASocket: INetDatagramSocket): TNetDatagramAddress;
    function To6(const ASocket: INetDatagramSocket6): TNetDatagramAddress6;
    function Poll4(const ASocket: INetDatagramSocket; out AFrom: TNetDatagramAddress; out AData: TBytes): Boolean;
    function Poll6(const ASocket: INetDatagramSocket6; out AFrom: TNetDatagramAddress6; out AData: TBytes): Boolean;
    procedure RequireIpv6;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IDatagrammiIpv4DovrebberoArrivareTuttiEInOrdine;
    [Test]
    procedure UnDatagrammaIpv4DaOltre8000ByteDovrebbeArrivareIntero;
    [Test]
    procedure UnDatagrammaIpv4PiuGrandeDelBufferDovrebbeEssereScartatoSenzaFermareIlSocket;
    [Test]
    procedure UnaPortaIpv4OccupataDovrebbeDareUnErroreDiRete;
    [Test]
    procedure UnaPortaIpv4DovrebbeEssereLiberaDopoLaChiusura;
    [Test]
    procedure UnInvioAUnaPortaIpv4ChiusaNonDovrebbeRovinareLaRicezioneSeguente;
    [Test]
    procedure IlMittenteIpv4DovrebbeEssereLIndirizzoDelSocket;
    [Test]
    procedure LocalhostDovrebbeEssereRisoltoSuIpv4;
    [Test]
    procedure UnNumeroIpv4DovrebbeEssereRisoltoSenzaChiedereANessuno;
    [Test]
    procedure IDatagrammiIpv6DovrebberoArrivareTuttiEInOrdine;
    [Test]
    procedure UnDatagrammaIpv6DaOltre8000ByteDovrebbeArrivareIntero;
    [Test]
    procedure UnaPortaIpv6OccupataDovrebbeDareUnErroreDiRete;
    [Test]
    procedure UnInvioAUnaPortaIpv6ChiusaNonDovrebbeRovinareLaRicezioneSeguente;
    [Test]
    procedure IDueSocketIpv4EIpv6DovrebberoStareSulloStessoNumeroDiPorta;
    [Test]
    procedure LocalhostDovrebbeEssereRisoltoSuIpv6ConGetaddrinfo;
    [Test]
    procedure UnNumeroIpv6DovrebbeEssereRisoltoSenzaChiedereANessuno;
  end;

implementation

uses
  System.Diagnostics, System.Classes, DelphiDoom.Net.Transport.Types, DelphiDoom.Net.Datagram.WinsockUdp,
  DelphiDoom.Net.Datagram6.WinsockUdp, DelphiDoom.Tests.Shared.Skip;

const
  // a lost datagram on the loopback is a defect, but the test must end
  POLL_MILLISECONDS = 2000;

procedure TTestNetWinsockLoopback.Setup;
begin
  FUdp := TWinsockUdp.Create;
  FUdp6 := TWinsockUdp6.Create;
  FSockets := nil;
  FSockets6 := nil;
end;

procedure TTestNetWinsockLoopback.TearDown;
begin
  // the sockets close here, whatever a test did
  FSockets := nil;
  FSockets6 := nil;
  FUdp := nil;
  FUdp6 := nil;
end;

function TTestNetWinsockLoopback.Open4: INetDatagramSocket;
begin
  Result := FUdp.Open(TNetDatagramAddress.Create(127, 0, 0, 1, 0));
  FSockets := FSockets + [Result];
end;

function TTestNetWinsockLoopback.Open6: INetDatagramSocket6;
begin
  Result := FUdp6.Open(TNetDatagramAddress6.Loopback(0));
  FSockets6 := FSockets6 + [Result];
end;

function TTestNetWinsockLoopback.To4(const ASocket: INetDatagramSocket): TNetDatagramAddress;
begin
  Result := TNetDatagramAddress.Create(127, 0, 0, 1, ASocket.LocalPort);
end;

function TTestNetWinsockLoopback.To6(const ASocket: INetDatagramSocket6): TNetDatagramAddress6;
begin
  Result := TNetDatagramAddress6.Loopback(ASocket.LocalPort);
end;

function TTestNetWinsockLoopback.Poll4(const ASocket: INetDatagramSocket; out AFrom: TNetDatagramAddress;
  out AData: TBytes): Boolean;
var
  LWatch: TStopwatch;
begin
  LWatch := TStopwatch.StartNew;
  repeat
    Result := ASocket.Receive(AFrom, AData);
    if not Result then
      TThread.Yield;
  until Result or (LWatch.ElapsedMilliseconds > POLL_MILLISECONDS);
end;

function TTestNetWinsockLoopback.Poll6(const ASocket: INetDatagramSocket6; out AFrom: TNetDatagramAddress6;
  out AData: TBytes): Boolean;
var
  LWatch: TStopwatch;
begin
  LWatch := TStopwatch.StartNew;
  repeat
    Result := ASocket.Receive(AFrom, AData);
    if not Result then
      TThread.Yield;
  until Result or (LWatch.ElapsedMilliseconds > POLL_MILLISECONDS);
end;

procedure TTestNetWinsockLoopback.RequireIpv6;
begin
  try
    Open6;
  except
    on E: ENetException do
      TTestSkip.Ignore('IPv6 non disponibile su ::1 su questa macchina: ' + E.Message);
  end;
  FSockets6 := nil;
end;

procedure TTestNetWinsockLoopback.IDatagrammiIpv4DovrebberoArrivareTuttiEInOrdine;
var
  LSender, LReceiver: INetDatagramSocket;
  LFrom: TNetDatagramAddress;
  LData: TBytes;
  LIndex: Integer;
begin
  LSender := Open4;
  LReceiver := Open4;
  // 200 small datagrams fit the receive buffer of Windows: none may be lost or swapped
  for LIndex := 0 to 199 do
    LSender.Send(To4(LReceiver), TBytes.Create(Byte(LIndex), Byte(LIndex xor $FF)));
  for LIndex := 0 to 199 do
  begin
    Assert.IsTrue(Poll4(LReceiver, LFrom, LData), 'datagramma ' + IntToStr(LIndex));
    Assert.AreEqual<Integer>(2, Length(LData));
    Assert.AreEqual<Integer>(Byte(LIndex), LData[0], 'in ordine');
    Assert.AreEqual<Integer>(Byte(LIndex xor $FF), LData[1]);
  end;
  Assert.IsFalse(LReceiver.Receive(LFrom, LData), 'nessun datagramma di troppo');
end;

procedure TTestNetWinsockLoopback.UnDatagrammaIpv4DaOltre8000ByteDovrebbeArrivareIntero;
var
  LSender, LReceiver: INetDatagramSocket;
  LFrom: TNetDatagramAddress;
  LData, LSent: TBytes;
  LIndex: Integer;
begin
  LSender := Open4;
  LReceiver := Open4;
  // the length of a big snapshot message on the loopback (the MTU of the loopback is 64 KB)
  SetLength(LSent, 16000);
  for LIndex := 0 to High(LSent) do
    LSent[LIndex] := Byte(LIndex * 7);
  LSender.Send(To4(LReceiver), LSent);
  Assert.IsTrue(Poll4(LReceiver, LFrom, LData));
  Assert.AreEqual<Integer>(Length(LSent), Length(LData));
  Assert.IsTrue(CompareMem(@LSent[0], @LData[0], Length(LSent)), 'stessi byte');
end;

procedure TTestNetWinsockLoopback.UnDatagrammaIpv4PiuGrandeDelBufferDovrebbeEssereScartatoSenzaFermareIlSocket;
var
  LSender, LReceiver: INetDatagramSocket;
  LFrom: TNetDatagramAddress;
  LData: TBytes;
begin
  LSender := Open4;
  LReceiver := Open4;
  // WSAEMSGSIZE: the datagram is lost, the one after it is read
  SetLength(LData, 20000);
  LSender.Send(To4(LReceiver), LData);
  LSender.Send(To4(LReceiver), TBytes.Create(9, 8, 7));
  Assert.IsTrue(Poll4(LReceiver, LFrom, LData));
  Assert.AreEqual<Integer>(3, Length(LData), 'solo il piccolo arriva');
  Assert.AreEqual<Integer>(9, LData[0]);
end;

procedure TTestNetWinsockLoopback.UnaPortaIpv4OccupataDovrebbeDareUnErroreDiRete;
var
  LFirst: INetDatagramSocket;
begin
  LFirst := Open4;
  Assert.WillRaise(
    procedure
    begin
      FUdp.Open(TNetDatagramAddress.Create(127, 0, 0, 1, LFirst.LocalPort));
    end, ENetException);
end;

procedure TTestNetWinsockLoopback.UnaPortaIpv4DovrebbeEssereLiberaDopoLaChiusura;
var
  LSocket: INetDatagramSocket;
  LPort: Word;
begin
  LSocket := FUdp.Open(TNetDatagramAddress.Create(127, 0, 0, 1, 0));
  LPort := LSocket.LocalPort;
  Assert.IsTrue(LPort <> 0, 'porta scelta da Windows');
  LSocket := nil;
  LSocket := FUdp.Open(TNetDatagramAddress.Create(127, 0, 0, 1, LPort));
  Assert.AreEqual<Integer>(LPort, LSocket.LocalPort);
end;

procedure TTestNetWinsockLoopback.UnInvioAUnaPortaIpv4ChiusaNonDovrebbeRovinareLaRicezioneSeguente;
var
  LSender, LReceiver, LClosed: INetDatagramSocket;
  LClosedAddress, LFrom: TNetDatagramAddress;
  LData: TBytes;
  LAttempt: Integer;
begin
  LSender := Open4;
  LReceiver := Open4;
  LClosed := FUdp.Open(TNetDatagramAddress.Create(127, 0, 0, 1, 0));
  LClosedAddress := To4(LClosed);
  LClosed := nil;
  // the ICMP "port unreachable" comes back as WSAECONNRESET on the next call of the sender
  LSender.Send(LClosedAddress, TBytes.Create(1));
  LSender.Send(LClosedAddress, TBytes.Create(2));
  for LAttempt := 1 to 50 do
    Assert.IsFalse(LSender.Receive(LFrom, LData), 'nessun datagramma, nessuna eccezione');
  LReceiver.Send(To4(LSender), TBytes.Create(5, 6));
  Assert.IsTrue(Poll4(LSender, LFrom, LData), 'dopo il reset il mittente riceve ancora');
  Assert.AreEqual<Integer>(5, LData[0]);
end;

procedure TTestNetWinsockLoopback.IlMittenteIpv4DovrebbeEssereLIndirizzoDelSocket;
var
  LSender, LReceiver: INetDatagramSocket;
  LFrom: TNetDatagramAddress;
  LData: TBytes;
begin
  LSender := Open4;
  LReceiver := Open4;
  LSender.Send(To4(LReceiver), TBytes.Create(1));
  Assert.IsTrue(Poll4(LReceiver, LFrom, LData));
  Assert.IsTrue(LFrom.Same(To4(LSender)), 'viene da ' + LFrom.ToText);
end;

procedure TTestNetWinsockLoopback.LocalhostDovrebbeEssereRisoltoSuIpv4;
var
  LAddress: TNetDatagramAddress;
begin
  Assert.IsTrue(FUdp.Resolve('localhost', LAddress));
  Assert.IsTrue(LAddress.Same(TNetDatagramAddress.Create(127, 0, 0, 1, 0)), LAddress.ToText);
end;

procedure TTestNetWinsockLoopback.UnNumeroIpv4DovrebbeEssereRisoltoSenzaChiedereANessuno;
var
  LAddress: TNetDatagramAddress;
begin
  Assert.IsTrue(FUdp.Resolve('127.0.0.1', LAddress));
  Assert.IsTrue(LAddress.Same(TNetDatagramAddress.Create(127, 0, 0, 1, 0)));
  Assert.IsFalse(FUdp.Resolve('', LAddress), 'un testo vuoto non e'' un indirizzo');
end;

procedure TTestNetWinsockLoopback.IDatagrammiIpv6DovrebberoArrivareTuttiEInOrdine;
var
  LSender, LReceiver: INetDatagramSocket6;
  LFrom: TNetDatagramAddress6;
  LData: TBytes;
  LIndex: Integer;
begin
  RequireIpv6;
  LSender := Open6;
  LReceiver := Open6;
  for LIndex := 0 to 199 do
    LSender.Send(To6(LReceiver), TBytes.Create(Byte(LIndex), Byte(LIndex xor $FF)));
  for LIndex := 0 to 199 do
  begin
    Assert.IsTrue(Poll6(LReceiver, LFrom, LData), 'datagramma ' + IntToStr(LIndex));
    Assert.AreEqual<Integer>(Byte(LIndex), LData[0], 'in ordine');
  end;
  Assert.IsTrue(LFrom.Same(To6(LSender)) or (LFrom.Port = LSender.LocalPort), 'il mittente');
end;

procedure TTestNetWinsockLoopback.UnDatagrammaIpv6DaOltre8000ByteDovrebbeArrivareIntero;
var
  LSender, LReceiver: INetDatagramSocket6;
  LFrom: TNetDatagramAddress6;
  LData, LSent: TBytes;
  LIndex: Integer;
begin
  RequireIpv6;
  LSender := Open6;
  LReceiver := Open6;
  SetLength(LSent, 16000);
  for LIndex := 0 to High(LSent) do
    LSent[LIndex] := Byte(LIndex * 7);
  LSender.Send(To6(LReceiver), LSent);
  Assert.IsTrue(Poll6(LReceiver, LFrom, LData));
  Assert.AreEqual<Integer>(Length(LSent), Length(LData));
  Assert.IsTrue(CompareMem(@LSent[0], @LData[0], Length(LSent)), 'stessi byte');
end;

procedure TTestNetWinsockLoopback.UnaPortaIpv6OccupataDovrebbeDareUnErroreDiRete;
var
  LFirst: INetDatagramSocket6;
begin
  RequireIpv6;
  LFirst := Open6;
  Assert.WillRaise(
    procedure
    begin
      FUdp6.Open(TNetDatagramAddress6.Loopback(LFirst.LocalPort));
    end, ENetException);
end;

procedure TTestNetWinsockLoopback.UnInvioAUnaPortaIpv6ChiusaNonDovrebbeRovinareLaRicezioneSeguente;
var
  LSender, LReceiver, LClosed: INetDatagramSocket6;
  LClosedAddress, LFrom: TNetDatagramAddress6;
  LData: TBytes;
  LAttempt: Integer;
begin
  RequireIpv6;
  LSender := Open6;
  LReceiver := Open6;
  LClosed := Open6;
  LClosedAddress := To6(LClosed);
  FSockets6 := nil;
  LClosed := nil;
  LSender.Send(LClosedAddress, TBytes.Create(1));
  LSender.Send(LClosedAddress, TBytes.Create(2));
  for LAttempt := 1 to 50 do
    Assert.IsFalse(LSender.Receive(LFrom, LData), 'nessun datagramma, nessuna eccezione');
  LReceiver.Send(To6(LSender), TBytes.Create(5, 6));
  Assert.IsTrue(Poll6(LSender, LFrom, LData), 'dopo il reset il mittente riceve ancora');
  Assert.AreEqual<Integer>(5, LData[0]);
end;

procedure TTestNetWinsockLoopback.IDueSocketIpv4EIpv6DovrebberoStareSulloStessoNumeroDiPorta;
var
  LFour: INetDatagramSocket;
  LSix: INetDatagramSocket6;
begin
  RequireIpv6;
  // as the listening server does: the IPv4 one finds the port, the IPv6 one takes the same number
  LFour := Open4;
  try
    LSix := FUdp6.Open(TNetDatagramAddress6.Loopback(LFour.LocalPort));
  except
    on E: ENetException do
      TTestSkip.Ignore('la porta ' + IntToStr(LFour.LocalPort) + ' e'' occupata su IPv6 da un altro programma: ' +
        E.Message);
  end;
  Assert.AreEqual<Integer>(LFour.LocalPort, LSix.LocalPort);
end;

procedure TTestNetWinsockLoopback.LocalhostDovrebbeEssereRisoltoSuIpv6ConGetaddrinfo;
var
  LAddress: TNetDatagramAddress6;
begin
  RequireIpv6;
  // "localhost" is not a number: it goes to getaddrinfo
  Assert.IsTrue(FUdp6.Resolve('localhost', LAddress), 'getaddrinfo AF_INET6 di localhost');
  Assert.IsTrue(LAddress.Same(TNetDatagramAddress6.Loopback(0)), 'e'' ::1');
end;

procedure TTestNetWinsockLoopback.UnNumeroIpv6DovrebbeEssereRisoltoSenzaChiedereANessuno;
var
  LAddress: TNetDatagramAddress6;
begin
  Assert.IsTrue(FUdp6.Resolve('::1', LAddress));
  Assert.IsTrue(LAddress.Same(TNetDatagramAddress6.Loopback(0)));
end;

end.
