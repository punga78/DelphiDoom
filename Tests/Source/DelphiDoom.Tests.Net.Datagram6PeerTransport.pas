{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the net library - one peer of an IPv6 datagram socket  }
{  (a fake socket, no network)                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Net.Datagram6PeerTransport;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Generics.Collections, DelphiDoom.Net.Datagram6.Types,
  DelphiDoom.Net.Datagram6.Intf;

type
  [TestFixture]
  [Category('Net')]
  TTestNetDatagram6PeerTransport = class
  public
    [Test]
    procedure SenzaSocketDovrebbeDareEccezione;
    [Test]
    procedure IlNodo1DovrebbeEssereIlServer;
    [Test]
    procedure UnAltroNodoDovrebbeDareEccezione;
    [Test]
    procedure ChiNonEIlServerDovrebbeEssereScartato;
    [Test]
    procedure LoStessoIndirizzoConUnAltroScopeNonDovrebbeEssereIlServer;
  end;

implementation

uses
  DelphiDoom.Net.Transport.Intf, DelphiDoom.Net.Transport.Types, DelphiDoom.Net.Datagram6.PeerTransport;

type
  TFakePeerSocket = class(TInterfacedObject, INetDatagramSocket6)
  public
    Sent: TList<TNetDatagramAddress6>;
    Inbox: TQueue<TNetDatagramAddress6>;
    constructor Create;
    destructor Destroy; override;
    procedure Send(const AAddress: TNetDatagramAddress6; const AData: TBytes);
    function Receive(out AAddress: TNetDatagramAddress6; out AData: TBytes): Boolean;
    function LocalPort: Word;
  end;

constructor TFakePeerSocket.Create;
begin
  inherited Create;
  Sent := TList<TNetDatagramAddress6>.Create;
  Inbox := TQueue<TNetDatagramAddress6>.Create;
end;

destructor TFakePeerSocket.Destroy;
begin
  Inbox.Free;
  Sent.Free;
  inherited Destroy;
end;

procedure TFakePeerSocket.Send(const AAddress: TNetDatagramAddress6; const AData: TBytes);
begin
  Sent.Add(AAddress);
end;

function TFakePeerSocket.Receive(out AAddress: TNetDatagramAddress6; out AData: TBytes): Boolean;
begin
  AData := TBytes.Create(1);
  Result := Inbox.Count > 0;
  if Result then
    AAddress := Inbox.Dequeue;
end;

function TFakePeerSocket.LocalPort: Word;
begin
  Result := 0;
end;

function Server: TNetDatagramAddress6;
begin
  Result := TNetDatagramAddress6.Loopback(27960);
  Result.ScopeId := 3;
end;

procedure TTestNetDatagram6PeerTransport.SenzaSocketDovrebbeDareEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      TNetDatagramPeerTransport6.Create(nil, Server);
    end, EArgumentNilException);
end;

procedure TTestNetDatagram6PeerTransport.IlNodo1DovrebbeEssereIlServer;
var
  LSocket: TFakePeerSocket;
  LIntf: INetDatagramSocket6;
  LTransport: INetTransport;
begin
  LSocket := TFakePeerSocket.Create;
  LIntf := LSocket;
  LTransport := TNetDatagramPeerTransport6.Create(LIntf, Server);
  Assert.AreEqual(2, LTransport.NodeCount);
  LTransport.Send(1, TBytes.Create(1));
  Assert.AreEqual(1, LSocket.Sent.Count);
  Assert.IsTrue(LSocket.Sent[0].Same(Server));
end;

procedure TTestNetDatagram6PeerTransport.UnAltroNodoDovrebbeDareEccezione;
var
  LTransport: INetTransport;
begin
  LTransport := TNetDatagramPeerTransport6.Create(TFakePeerSocket.Create, Server);
  Assert.WillRaise(
    procedure
    begin
      LTransport.Send(2, TBytes.Create(1));
    end, ENetException);
end;

procedure TTestNetDatagram6PeerTransport.ChiNonEIlServerDovrebbeEssereScartato;
var
  LSocket: TFakePeerSocket;
  LIntf: INetDatagramSocket6;
  LTransport: INetTransport;
  LNode: Integer;
  LData: TBytes;
begin
  LSocket := TFakePeerSocket.Create;
  LIntf := LSocket;
  LTransport := TNetDatagramPeerTransport6.Create(LIntf, Server);
  LSocket.Inbox.Enqueue(TNetDatagramAddress6.Loopback(27961));
  LSocket.Inbox.Enqueue(Server);
  Assert.IsTrue(LTransport.Receive(LNode, LData));
  Assert.AreEqual(1, LNode);
  Assert.IsFalse(LTransport.Receive(LNode, LData));
end;

procedure TTestNetDatagram6PeerTransport.LoStessoIndirizzoConUnAltroScopeNonDovrebbeEssereIlServer;
var
  LSocket: TFakePeerSocket;
  LIntf: INetDatagramSocket6;
  LTransport: INetTransport;
  LOther: TNetDatagramAddress6;
  LNode: Integer;
  LData: TBytes;
begin
  LSocket := TFakePeerSocket.Create;
  LIntf := LSocket;
  LTransport := TNetDatagramPeerTransport6.Create(LIntf, Server);
  LOther := Server;
  LOther.ScopeId := 4;
  LSocket.Inbox.Enqueue(LOther);
  Assert.IsFalse(LTransport.Receive(LNode, LData));
end;

end.
