{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - one socket for IPv4 and   }
{  IPv6, on two fake sockets (no network)                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.DualDatagramSocket;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Generics.Collections, DelphiDoom.Net.Datagram.Types,
  DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf,
  DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Q3Host.DualDatagramSocket,
  DelphiDoom.Tests.Q3Host.DualSocketFakes;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3DualDatagramSocket = class
  strict private
    FSocket4: TFakeSocket4;
    FSocket6: TFakeSocket6;
    FIntf4: INetDatagramSocket;
    FIntf6: INetDatagramSocket6;
    FDual: TQ3DualDatagramSocket;
    function Ip4(AHost: Byte; APort: Word): TQ3NetAddressEx;
    function Ip6(ALast: Byte; APort: Word; AScope: Cardinal): TQ3NetAddressEx;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaNessunSocketDovrebbeDareEccezione;
    [Test]
    procedure UnIndirizzoIpv4DovrebbeUsareIlSocketIpv4;
    [Test]
    procedure UnIndirizzoIpv6DovrebbeUsareIlSocketIpv6ConScopeEPorta;
    [Test]
    procedure IlBroadcastDovrebbeUsareIlSocketIpv4;
    [Test]
    procedure LoopbackEBotNonDovrebberoUscireDallaMacchina;
    [Test]
    procedure SenzaIlSocketDellaFamigliaNonDovrebbeInviareNulla;
    [Test]
    procedure LaRicezioneDovrebbeDareFamigliaIndirizzoEPorta;
    [Test]
    procedure UnaFamigliaOccupataNonDovrebbeAffamareLAltra;
    [Test]
    procedure SenzaDatagrammiDovrebbeDareFalso;
  end;

implementation

procedure TTestQ3DualDatagramSocket.Setup;
begin
  FSocket4 := TFakeSocket4.Create;
  FIntf4 := FSocket4;
  FSocket6 := TFakeSocket6.Create;
  FIntf6 := FSocket6;
  FDual := TQ3DualDatagramSocket.Create(FIntf4, FIntf6);
end;

procedure TTestQ3DualDatagramSocket.TearDown;
begin
  FreeAndNil(FDual);
  FIntf6 := nil;
  FIntf4 := nil;
end;

function TTestQ3DualDatagramSocket.Ip4(AHost: Byte; APort: Word): TQ3NetAddressEx;
begin
  Result := Default(TQ3NetAddressEx);
  Result.AddressType := Ord(naxIp);
  Result.Ip[0] := 10;
  Result.Ip[3] := AHost;
  Result.Port := APort;
end;

function TTestQ3DualDatagramSocket.Ip6(ALast: Byte; APort: Word; AScope: Cardinal): TQ3NetAddressEx;
begin
  Result := Default(TQ3NetAddressEx);
  Result.AddressType := Ord(naxIp6);
  Result.Ip6[0] := $20;
  Result.Ip6[15] := ALast;
  Result.Port := APort;
  Result.ScopeId := AScope;
end;

procedure TTestQ3DualDatagramSocket.SenzaNessunSocketDovrebbeDareEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3DualDatagramSocket.Create(nil, nil).Free;
    end, EArgumentException);
end;

procedure TTestQ3DualDatagramSocket.UnIndirizzoIpv4DovrebbeUsareIlSocketIpv4;
begin
  Assert.IsTrue(FDual.Send(Ip4(7, 27960), TBytes.Create(1)));
  Assert.AreEqual<Integer>(1, FSocket4.Sent.Count);
  Assert.AreEqual<Integer>(0, FSocket6.Sent.Count);
  Assert.AreEqual<Integer>(7, FSocket4.Sent[0].Ip[3]);
  Assert.AreEqual<Integer>(27960, FSocket4.Sent[0].Port);
end;

procedure TTestQ3DualDatagramSocket.UnIndirizzoIpv6DovrebbeUsareIlSocketIpv6ConScopeEPorta;
begin
  Assert.IsTrue(FDual.Send(Ip6(9, 4000, 5), TBytes.Create(1)));
  Assert.AreEqual<Integer>(0, FSocket4.Sent.Count);
  Assert.AreEqual<Integer>(1, FSocket6.Sent.Count);
  Assert.AreEqual<Integer>(9, FSocket6.Sent[0].Ip[15]);
  Assert.AreEqual<Integer>($20, FSocket6.Sent[0].Ip[0]);
  Assert.AreEqual<Integer>(4000, FSocket6.Sent[0].Port);
  Assert.AreEqual<Cardinal>(5, FSocket6.Sent[0].ScopeId);
end;

procedure TTestQ3DualDatagramSocket.IlBroadcastDovrebbeUsareIlSocketIpv4;
var
  LAddress: TQ3NetAddressEx;
begin
  LAddress := Default(TQ3NetAddressEx);
  LAddress.AddressType := Ord(naxBroadcast);
  LAddress.Port := 27960;
  Assert.IsTrue(FDual.Send(LAddress, TBytes.Create(1)));
  Assert.AreEqual<Integer>(1, FSocket4.Sent.Count);
  Assert.IsTrue(FSocket4.Sent[0].Same(TNetDatagramAddress.Broadcast(27960)));
end;

procedure TTestQ3DualDatagramSocket.LoopbackEBotNonDovrebberoUscireDallaMacchina;
var
  LType: TQ3NetAddressExType;
  LAddress: TQ3NetAddressEx;
begin
  for LType in [naxLoopback, naxBot, naxBad, naxUnspec] do
  begin
    LAddress := Default(TQ3NetAddressEx);
    LAddress.AddressType := Ord(LType);
    Assert.IsFalse(FDual.Send(LAddress, TBytes.Create(1)), IntToStr(Ord(LType)));
  end;
  Assert.AreEqual<Integer>(0, FSocket4.Sent.Count + FSocket6.Sent.Count);
end;

procedure TTestQ3DualDatagramSocket.SenzaIlSocketDellaFamigliaNonDovrebbeInviareNulla;
var
  LOnlyIpv4: TQ3DualDatagramSocket;
begin
  LOnlyIpv4 := TQ3DualDatagramSocket.Create(FIntf4, nil);
  try
    Assert.IsFalse(LOnlyIpv4.Send(Ip6(1, 1, 0), TBytes.Create(1)));
    Assert.IsTrue(LOnlyIpv4.Send(Ip4(1, 1), TBytes.Create(1)));
  finally
    LOnlyIpv4.Free;
  end;
  Assert.AreEqual<Integer>(0, FSocket6.Sent.Count);
  Assert.AreEqual<Integer>(1, FSocket4.Sent.Count);
end;

procedure TTestQ3DualDatagramSocket.LaRicezioneDovrebbeDareFamigliaIndirizzoEPorta;
var
  LFrom4: TNetDatagramAddress;
  LFrom6: TNetDatagramAddress6;
  LAddress: TQ3NetAddressEx;
  LData: TBytes;
begin
  LFrom4 := TNetDatagramAddress.Create(10, 0, 0, 3, 555);
  FSocket4.Inbox.Enqueue(LFrom4);
  LFrom6 := TNetDatagramAddress6.AllNodes(2, 666);
  FSocket6.Inbox.Enqueue(LFrom6);
  Assert.IsTrue(FDual.Receive(LAddress, LData));
  Assert.IsTrue(FDual.Receive(LAddress, LData));
  // the second call took the other family: both were read, in some order
  FSocket4.Inbox.Enqueue(LFrom4);
  Assert.IsTrue(FDual.Receive(LAddress, LData));
  Assert.AreEqual<Integer>(Ord(naxIp), LAddress.AddressType);
  Assert.AreEqual<Integer>(3, LAddress.Ip[3]);
  Assert.AreEqual<Integer>(555, LAddress.Port);
  Assert.AreEqual<Integer>(4, LData[0]);
  FSocket6.Inbox.Enqueue(LFrom6);
  Assert.IsTrue(FDual.Receive(LAddress, LData));
  Assert.AreEqual<Integer>(Ord(naxIp6), LAddress.AddressType);
  Assert.AreEqual<Integer>($FF, LAddress.Ip6[0]);
  Assert.AreEqual<Cardinal>(2, LAddress.ScopeId);
  Assert.AreEqual<Integer>(666, LAddress.Port);
  Assert.AreEqual<Integer>(6, LData[0]);
end;

procedure TTestQ3DualDatagramSocket.UnaFamigliaOccupataNonDovrebbeAffamareLAltra;
var
  LIndex: Integer;
  LAddress: TQ3NetAddressEx;
  LData: TBytes;
  LSeen6: Boolean;
begin
  for LIndex := 1 to 10 do
    FSocket4.Inbox.Enqueue(TNetDatagramAddress.Create(10, 0, 0, 1, 1));
  FSocket6.Inbox.Enqueue(TNetDatagramAddress6.Loopback(2));
  LSeen6 := False;
  for LIndex := 1 to 3 do
    if FDual.Receive(LAddress, LData) and (LAddress.AddressType = Ord(naxIp6)) then
      LSeen6 := True;
  Assert.IsTrue(LSeen6, 'l''IPv6 e'' letto entro tre chiamate');
end;

procedure TTestQ3DualDatagramSocket.SenzaDatagrammiDovrebbeDareFalso;
var
  LAddress: TQ3NetAddressEx;
  LData: TBytes;
begin
  Assert.IsFalse(FDual.Receive(LAddress, LData));
  Assert.AreEqual<Integer>(Ord(naxBad), LAddress.AddressType);
end;

end.
