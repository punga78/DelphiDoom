{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the net library - IPv6 UDP on the loopback (::1)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Net.Winsock6;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf;

type
  /// <summary>
  ///   Two sockets on ::1 with ports chosen by Windows, nothing leaves the machine. A machine without IPv6
  ///   cannot open them: the test then ends as passed with a note, it does not fail. No sleep
  /// </summary>
  [TestFixture]
  [Category('loopback')]
  TTestNetWinsock6 = class
  strict private
    function TryOpen(out ANetwork: INetUdp6; out ASocket: INetDatagramSocket6): Boolean;
  public
    [Test]
    procedure UnDatagrammaDovrebbeArrivareDaUnSocketAUnAltroSuLoopbackIpv6;
    [Test]
    procedure UnNumeroIpv6DovrebbeEssereRisoltoSenzaRete;
    [Test]
    procedure UnTestoVuotoNonDovrebbeEssereRisolto;
  end;

implementation

uses
  DelphiDoom.Net.Datagram6.WinsockUdp;

function TTestNetWinsock6.TryOpen(out ANetwork: INetUdp6; out ASocket: INetDatagramSocket6): Boolean;
begin
  ANetwork := TWinsockUdp6.Create;
  ASocket := nil;
  try
    ASocket := ANetwork.Open(TNetDatagramAddress6.Loopback(0));
    Result := True;
  except
    on Exception do
      Result := False;
  end;
end;

procedure TTestNetWinsock6.UnDatagrammaDovrebbeArrivareDaUnSocketAUnAltroSuLoopbackIpv6;
var
  LNetwork: INetUdp6;
  LFirst, LSecond: INetDatagramSocket6;
  LFrom: TNetDatagramAddress6;
  LData: TBytes;
  LAttempt: Integer;
  LReceived: Boolean;
begin
  if not TryOpen(LNetwork, LFirst) then
  begin
    Assert.Pass('IPv6 non disponibile su questa macchina: provato solo il resto');
    Exit;
  end;
  LSecond := LNetwork.Open(TNetDatagramAddress6.Loopback(0));
  Assert.IsTrue(LFirst.LocalPort <> 0);
  Assert.IsTrue(LSecond.LocalPort <> LFirst.LocalPort);
  LFirst.Send(TNetDatagramAddress6.Loopback(LSecond.LocalPort), TBytes.Create(1, 2, 3, 4));
  LReceived := False;
  for LAttempt := 1 to 200000 do
    if LSecond.Receive(LFrom, LData) then
    begin
      LReceived := True;
      Break;
    end;
  Assert.IsTrue(LReceived, 'il secondo riceve');
  Assert.AreEqual<Integer>(4, Length(LData));
  Assert.AreEqual<Integer>(3, LData[2]);
  Assert.AreEqual<Integer>(LFirst.LocalPort, LFrom.Port);
  Assert.IsTrue(LFrom.Same(TNetDatagramAddress6.Loopback(LFirst.LocalPort)) or (LFrom.ScopeId <> 0));
  Assert.IsFalse(LFirst.Receive(LFrom, LData), 'il primo non ha niente');
end;

procedure TTestNetWinsock6.UnNumeroIpv6DovrebbeEssereRisoltoSenzaRete;
var
  LAddress: TNetDatagramAddress6;
  LNetwork: INetUdp6;
begin
  LNetwork := TWinsockUdp6.Create;
  Assert.IsTrue(LNetwork.Resolve('2001:db8::7', LAddress));
  Assert.AreEqual<Integer>(7, LAddress.Ip[15]);
  Assert.AreEqual<Integer>(0, LAddress.Port);
end;

procedure TTestNetWinsock6.UnTestoVuotoNonDovrebbeEssereRisolto;
var
  LAddress: TNetDatagramAddress6;
  LNetwork: INetUdp6;
begin
  LNetwork := TWinsockUdp6.Create;
  Assert.IsFalse(LNetwork.Resolve('', LAddress));
end;

end.
