{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the channel of the server }
{  on an IPv4 and an IPv6 socket (two fake sockets, no network)                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.PacketChannelDual;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Intf,
  DelphiDoom.Q3Host.DualDatagramSocket, DelphiDoom.Q3Host.PeerAddressTable, DelphiDoom.Q3Host.PacketChannel.Dual,
  DelphiDoom.Tests.Q3Host.DualSocketFakes;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3PacketChannelDual = class
  strict private
    FSocket4: TFakeSocket4;
    FSocket6: TFakeSocket6;
    FIntf4: INetDatagramSocket;
    FIntf6: INetDatagramSocket6;
    FDual: TQ3DualDatagramSocket;
    FPeers: TQ3PeerAddressTable;
    FChannel: TQ3DualPacketChannel;
    FChannelIntf: IInterface;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaIParametriDovrebbeDareEccezione;
    [Test]
    procedure UnDatagrammaIpv4DovrebbeAvereUnIndirizzoNaIpConLaPortaInOrdineDiRete;
    [Test]
    procedure UnDatagrammaIpv6DovrebbeAvereUnIndirizzoDelPeerChePuoTornareIndietro;
    [Test]
    procedure LaRispostaDovrebbeTornareSullaFamigliaDiChiHaScritto;
    [Test]
    procedure UnIndirizzoIpv4DovrebbeUscireSulSocketIpv4ConLaPortaInOrdineDelloHost;
    [Test]
    procedure BotLoopbackEIndirizziNonValidiNonDovrebberoUscire;
    [Test]
    procedure UnPeerDimenticatoNonDovrebbeRicevereNulla;
    [Test]
    procedure SenzaDatagrammiDovrebbeDareFalso;
    [Test]
    procedure UnClientFissatoDovrebbeRestareDopoUnDiluvioDiMittentiFalsi;
  end;

implementation

uses
  DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Q3.Types,
  DelphiDoom.Q3Host.PacketChannel.Intf, DelphiDoom.Q3Host.NetAddressEx, DelphiDoom.Net.Q3.AddressEx.Types;

procedure TTestQ3PacketChannelDual.Setup;
begin
  FSocket4 := TFakeSocket4.Create;
  FIntf4 := FSocket4;
  FSocket6 := TFakeSocket6.Create;
  FIntf6 := FSocket6;
  FDual := TQ3DualDatagramSocket.Create(FIntf4, FIntf6);
  FPeers := TQ3PeerAddressTable.Create;
  FChannel := TQ3DualPacketChannel.Create(FDual, FPeers);
  FChannelIntf := FChannel;
end;

procedure TTestQ3PacketChannelDual.TearDown;
begin
  FChannel := nil;
  FChannelIntf := nil;
  FPeers.Free;
  FDual.Free;
  FIntf6 := nil;
  FIntf4 := nil;
end;

procedure TTestQ3PacketChannelDual.SenzaIParametriDovrebbeDareEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3DualPacketChannel.Create(nil, FPeers).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TQ3DualPacketChannel.Create(FDual, nil).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3PacketChannelDual.UnDatagrammaIpv4DovrebbeAvereUnIndirizzoNaIpConLaPortaInOrdineDiRete;
var
  LAddress: TQ3NetAddress;
  LData: TBytes;
begin
  FSocket4.Inbox.Enqueue(TNetDatagramAddress.Create(10, 0, 0, 2, $6D38));
  Assert.IsTrue(FChannel.Receive(LAddress, LData));
  Assert.AreEqual<Integer>(Ord(natIp), LAddress.AddressType);
  Assert.AreEqual<Integer>(2, LAddress.Ip[3]);
  // 27960 as netadr_t keeps it: network order
  Assert.AreEqual<Integer>($386D, LAddress.Port);
end;

procedure TTestQ3PacketChannelDual.UnDatagrammaIpv6DovrebbeAvereUnIndirizzoDelPeerChePuoTornareIndietro;
var
  LAddress: TQ3NetAddress;
  LData: TBytes;
  LFrom: TNetDatagramAddress6;
begin
  LFrom := TNetDatagramAddress6.Loopback(27960);
  LFrom.Ip[0] := $FE;
  LFrom.Ip[1] := $80;
  LFrom.ScopeId := 7;
  FSocket6.Inbox.Enqueue(LFrom);
  Assert.IsTrue(FChannel.Receive(LAddress, LData));
  Assert.AreEqual<Integer>(Ord(natIp6Peer), LAddress.AddressType);
  Assert.AreEqual('[fe80::1%7]:27960', string(FPeers.Text(LAddress)));
end;

procedure TTestQ3PacketChannelDual.LaRispostaDovrebbeTornareSullaFamigliaDiChiHaScritto;
var
  LAddress: TQ3NetAddress;
  LData: TBytes;
  LFrom: TNetDatagramAddress6;
begin
  LFrom := TNetDatagramAddress6.Loopback(4000);
  FSocket6.Inbox.Enqueue(LFrom);
  FSocket4.Inbox.Enqueue(TNetDatagramAddress.Create(10, 0, 0, 2, 5000));
  // the two are received in turn
  Assert.IsTrue(FChannel.Receive(LAddress, LData));
  FChannel.Send(LAddress, TBytes.Create(1));
  Assert.IsTrue(FChannel.Receive(LAddress, LData));
  FChannel.Send(LAddress, TBytes.Create(1));
  Assert.AreEqual(1, FSocket6.Sent.Count);
  Assert.AreEqual(1, FSocket4.Sent.Count);
  Assert.AreEqual<Integer>(4000, FSocket6.Sent[0].Port);
  Assert.AreEqual<Integer>(1, FSocket6.Sent[0].Ip[15]);
  Assert.AreEqual<Integer>(5000, FSocket4.Sent[0].Port);
end;

procedure TTestQ3PacketChannelDual.UnIndirizzoIpv4DovrebbeUscireSulSocketIpv4ConLaPortaInOrdineDelloHost;
var
  LAddress: TQ3NetAddress;
begin
  LAddress := Default(TQ3NetAddress);
  LAddress.AddressType := Ord(natIp);
  LAddress.Ip[0] := 10;
  LAddress.Ip[3] := 7;
  LAddress.Port := $386D;
  FChannel.Send(LAddress, TBytes.Create(1));
  Assert.AreEqual(1, FSocket4.Sent.Count);
  Assert.AreEqual(0, FSocket6.Sent.Count);
  Assert.AreEqual<Integer>(27960, FSocket4.Sent[0].Port);
  Assert.AreEqual<Integer>(7, FSocket4.Sent[0].Ip[3]);
end;

procedure TTestQ3PacketChannelDual.BotLoopbackEIndirizziNonValidiNonDovrebberoUscire;
var
  LAddress: TQ3NetAddress;
  LType: TQ3NetAddressType;
begin
  for LType in [natBot, natBad, natLoopback, natBroadcast, natIpx] do
  begin
    LAddress := Default(TQ3NetAddress);
    LAddress.AddressType := Ord(LType);
    FChannel.Send(LAddress, TBytes.Create(1));
  end;
  Assert.AreEqual(0, FSocket4.Sent.Count);
  Assert.AreEqual(0, FSocket6.Sent.Count);
end;

procedure TTestQ3PacketChannelDual.UnPeerDimenticatoNonDovrebbeRicevereNulla;
var
  LAddress: TQ3NetAddress;
begin
  LAddress := Default(TQ3NetAddress);
  LAddress.AddressType := Ord(natIp6Peer);
  LAddress.Ip[0] := 42;
  FChannel.Send(LAddress, TBytes.Create(1));
  Assert.AreEqual(0, FSocket6.Sent.Count);
end;

procedure TTestQ3PacketChannelDual.SenzaDatagrammiDovrebbeDareFalso;
var
  LAddress: TQ3NetAddress;
  LData: TBytes;
begin
  Assert.IsFalse(FChannel.Receive(LAddress, LData));
end;

procedure TTestQ3PacketChannelDual.UnClientFissatoDovrebbeRestareDopoUnDiluvioDiMittentiFalsi;
const
  // more than the 4096 peers of the table, between two packets of the client
  FLOOD_COUNT = 5000;
var
  LClient, LFake: TNetDatagramAddress6;
  LFirst, LAddress, LAgain: TQ3NetAddress;
  LData: TBytes;
  LIndex: Integer;
begin
  LClient := TNetDatagramAddress6.Loopback(50001);
  LClient.Ip[0] := $FE;
  LClient.Ip[1] := $80;
  LClient.Ip[15] := 2;
  LClient.ScopeId := 7;
  FSocket6.Inbox.Enqueue(LClient);
  Assert.IsTrue(FChannel.Receive(LFirst, LData));
  // the server pins the peer of a client that connected
  FPeers.Pin(LFirst);
  for LIndex := 1 to FLOOD_COUNT do
  begin
    LFake := TNetDatagramAddress6.Loopback(40000);
    LFake.Ip[0] := $FD;
    LFake.Ip[13] := Byte(LIndex shr 16);
    LFake.Ip[14] := Byte(LIndex shr 8);
    LFake.Ip[15] := Byte(LIndex);
    FSocket6.Inbox.Enqueue(LFake);
  end;
  while FChannel.Receive(LAddress, LData) do
    ;
  Assert.IsTrue(FPeers.Count <= TQ3PeerAddressTable.DEFAULT_CAPACITY);
  FSocket6.Inbox.Enqueue(LClient);
  Assert.IsTrue(FChannel.Receive(LAgain, LData));
  Assert.IsTrue(CompareMem(@LFirst.Ip[0], @LAgain.Ip[0], SizeOf(LFirst.Ip)), 'stesso numero del peer di prima');
  // what the server sends to the address it has still reaches the client
  FChannel.Send(LFirst, TBytes.Create(1));
  Assert.AreEqual(1, FSocket6.Sent.Count);
  Assert.AreEqual<Integer>(2, FSocket6.Sent[0].Ip[15]);
  Assert.AreEqual<Cardinal>(7, FSocket6.Sent[0].ScopeId);
  Assert.AreEqual<Integer>(50001, FSocket6.Sent[0].Port);
end;

end.
