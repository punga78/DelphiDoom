{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of TNetDatagramPeerTransport on a socket in memory   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Net.DatagramPeerTransport;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.Net.Transport.Intf,
  DelphiDoom.Net.Transport.Types, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf,
  DelphiDoom.Net.Datagram.PeerTransport,
  DelphiDoom.Tests.Net.FakeDatagramSocket;

type
  [TestFixture]
  [Category('Net')]
  TTestNetDatagramPeerTransport = class
  strict private
    FSocket: TFakeDatagramSocket;
    FSocketRef: INetDatagramSocket;
    FServer: TNetDatagramAddress;
    FTransport: INetTransport;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareUnSocketNil;
    [Test]
    procedure DovrebbeAvereDueNodi;
    [Test]
    procedure DovrebbeSpedireAlServerIlNodoUno;
    [Test]
    [TestCase('se stesso', '0')]
    [TestCase('nodo inesistente', '2')]
    procedure DovrebbeSollevareEccezionePerUnAltroNodo(ANode: Integer);
    [Test]
    procedure DovrebbeRicevereDalServerComeNodoUno;
    [Test]
    procedure DovrebbeButtareCioCheArrivaDaAltri;
    [Test]
    procedure NonDovrebbeRicevereNullaSeLaCodaEVuota;
  end;

implementation

procedure TTestNetDatagramPeerTransport.Setup;
begin
  FServer := TNetDatagramAddress.Create(10, 0, 0, 1, 2342);
  FSocket := TFakeDatagramSocket.Create;
  FSocketRef := FSocket;
  FTransport := TNetDatagramPeerTransport.Create(FSocketRef, FServer);
end;

procedure TTestNetDatagramPeerTransport.TearDown;
begin
  FTransport := nil;
  FSocketRef := nil;
end;

procedure TTestNetDatagramPeerTransport.DovrebbeRifiutareUnSocketNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TNetDatagramPeerTransport.Create(nil, TNetDatagramAddress.AnyHost(1));
    end, EArgumentNilException);
end;

procedure TTestNetDatagramPeerTransport.DovrebbeAvereDueNodi;
begin
  Assert.AreEqual(2, FTransport.NodeCount);
end;

procedure TTestNetDatagramPeerTransport.DovrebbeSpedireAlServerIlNodoUno;
begin
  FTransport.Send(1, TBytes.Create(1, 2, 3));
  Assert.AreEqual(1, Integer(FSocket.Sent.Count));
  Assert.IsTrue(FSocket.Sent[0].Key.Same(FServer));
  Assert.AreEqual(3, Integer(Length(FSocket.Sent[0].Value)));
end;

procedure TTestNetDatagramPeerTransport.DovrebbeSollevareEccezionePerUnAltroNodo(ANode: Integer);
begin
  Assert.WillRaise(
    procedure
    begin
      FTransport.Send(ANode, nil);
    end, ENetException);
  Assert.AreEqual(0, Integer(FSocket.Sent.Count));
end;

procedure TTestNetDatagramPeerTransport.DovrebbeRicevereDalServerComeNodoUno;
var
  LNode: Integer;
  LData: TBytes;
begin
  FSocket.Arrive(FServer, TBytes.Create(7));
  Assert.IsTrue(FTransport.Receive(LNode, LData));
  Assert.AreEqual(1, LNode);
  Assert.AreEqual(7, Integer(LData[0]));
end;

procedure TTestNetDatagramPeerTransport.DovrebbeButtareCioCheArrivaDaAltri;
var
  LNode: Integer;
  LData: TBytes;
begin
  // stesso indirizzo con un'altra porta e altro indirizzo: nessuno dei due e' il server
  FSocket.Arrive(TNetDatagramAddress.Create(10, 0, 0, 2, 2342), TBytes.Create(1));
  FSocket.Arrive(TNetDatagramAddress.Create(10, 0, 0, 1, 2343), TBytes.Create(2));
  FSocket.Arrive(FServer, TBytes.Create(3));
  Assert.IsTrue(FTransport.Receive(LNode, LData));
  Assert.AreEqual(3, Integer(LData[0]));
  Assert.IsFalse(FTransport.Receive(LNode, LData));
end;

procedure TTestNetDatagramPeerTransport.NonDovrebbeRicevereNullaSeLaCodaEVuota;
var
  LNode: Integer;
  LData: TBytes;
begin
  Assert.IsFalse(FTransport.Receive(LNode, LData));
  Assert.AreEqual(0, LNode);
  Assert.AreEqual(0, Integer(Length(LData)));
end;

end.
