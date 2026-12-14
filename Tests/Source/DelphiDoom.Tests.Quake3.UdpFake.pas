{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - a UDP network in memory                            }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.UdpFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf;

type
  TQ3FakeDatagram = record
    From: TNetDatagramAddress;
    Data: TBytes;
  end;

  TQ3FakeUdpNetwork = class;

  /// <summary>A socket of the network in memory</summary>
  // stile-ok: S05 i finti della rete in memoria stanno insieme
  TQ3FakeUdpSocket = class(TInterfacedObject, INetDatagramSocket)
  strict private
    FNetwork: TQ3FakeUdpNetwork;
    FAddress: TNetDatagramAddress;
    FInbox: TQueue<TQ3FakeDatagram>;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create(const ANetwork: TQ3FakeUdpNetwork; const AAddress: TNetDatagramAddress);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure Deliver(const ADatagram: TQ3FakeDatagram);
    /// <inheritdoc/>
    procedure Send(const AAddress: TNetDatagramAddress; const AData: TBytes);
    /// <inheritdoc/>
    function Receive(out AAddress: TNetDatagramAddress; out AData: TBytes): Boolean;
    /// <inheritdoc/>
    function LocalPort: Word;
    /// <inheritdoc/>
    property Address: TNetDatagramAddress read FAddress;
  end;

  /// <summary>
  ///   The wire between the fake machines: a datagram reaches the socket bound to its address and port (all the
  ///   sockets of the port for a broadcast). It must outlive the sockets
  /// </summary>
  TQ3FakeUdpNetwork = class
  strict private
    FSockets: TList<TQ3FakeUdpSocket>;
    FNextPort: Word;
    FDropNext: Integer;
    FOpened: Integer;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The network as the computer 10.0.0.AHost sees it</summary>
    function Machine(AHost: Byte): INetUdp;
    /// <inheritdoc/>
    function Open(AHost: Byte; APort: Word): INetDatagramSocket;
    /// <inheritdoc/>
    procedure Send(const AFrom, ATo: TNetDatagramAddress; const AData: TBytes);
    /// <inheritdoc/>
    procedure Forget(const ASocket: TQ3FakeUdpSocket);
    /// <summary>The next datagrams that are sent are lost</summary>
    property DropNext: Integer read FDropNext write FDropNext;
    /// <summary>The sockets that were opened</summary>
    property Opened: Integer read FOpened;
  end;

  TQ3FakeUdpMachine = class(TInterfacedObject, INetUdp)
  strict private
    FNetwork: TQ3FakeUdpNetwork;
    FHost: Byte;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create(const ANetwork: TQ3FakeUdpNetwork; AHost: Byte);
    /// <inheritdoc/>
    function Open(const ALocal: TNetDatagramAddress): INetDatagramSocket;
    /// <inheritdoc/>
    function Resolve(const AHost: string; out AAddress: TNetDatagramAddress): Boolean;
  end;

implementation

uses
  DelphiDoom.Net.Transport.Types;

resourcestring
  SPortTaken = 'port %d is taken';

{ TQ3FakeUdpSocket }

constructor TQ3FakeUdpSocket.Create(const ANetwork: TQ3FakeUdpNetwork; const AAddress: TNetDatagramAddress);
begin
  inherited Create;
  FNetwork := ANetwork;
  FAddress := AAddress;
  FInbox := TQueue<TQ3FakeDatagram>.Create;
end;

destructor TQ3FakeUdpSocket.Destroy;
begin
  if Assigned(FNetwork) then
    FNetwork.Forget(Self);
  FInbox.Free;
  inherited Destroy;
end;

procedure TQ3FakeUdpSocket.Deliver(const ADatagram: TQ3FakeDatagram);
begin
  FInbox.Enqueue(ADatagram);
end;

procedure TQ3FakeUdpSocket.Send(const AAddress: TNetDatagramAddress; const AData: TBytes);
begin
  FNetwork.Send(FAddress, AAddress, AData);
end;

function TQ3FakeUdpSocket.Receive(out AAddress: TNetDatagramAddress; out AData: TBytes): Boolean;
var
  LDatagram: TQ3FakeDatagram;
begin
  Result := FInbox.Count > 0;
  AAddress := Default(TNetDatagramAddress);
  AData := nil;
  if not Result then
    Exit;
  LDatagram := FInbox.Dequeue;
  AAddress := LDatagram.From;
  AData := LDatagram.Data;
end;

function TQ3FakeUdpSocket.LocalPort: Word;
begin
  Result := FAddress.Port;
end;

{ TQ3FakeUdpNetwork }

constructor TQ3FakeUdpNetwork.Create;
begin
  inherited Create;
  FSockets := TList<TQ3FakeUdpSocket>.Create;
  FNextPort := 50000;
end;

destructor TQ3FakeUdpNetwork.Destroy;
begin
  FSockets.Free;
  inherited Destroy;
end;

function TQ3FakeUdpNetwork.Machine(AHost: Byte): INetUdp;
begin
  Result := TQ3FakeUdpMachine.Create(Self, AHost);
end;

function TQ3FakeUdpNetwork.Open(AHost: Byte; APort: Word): INetDatagramSocket;
var
  LSocket: TQ3FakeUdpSocket;
  LAddress: TNetDatagramAddress;
begin
  if APort = 0 then
  begin
    Inc(FNextPort);
    APort := FNextPort;
  end;
  LAddress := TNetDatagramAddress.Create(10, 0, 0, AHost, APort);
  for LSocket in FSockets do
    if LSocket.Address.Same(LAddress) then
      raise ENetException.CreateFmt(SPortTaken, [APort]);
  LSocket := TQ3FakeUdpSocket.Create(Self, LAddress);
  FSockets.Add(LSocket);
  Inc(FOpened);
  Result := LSocket;
end;

procedure TQ3FakeUdpNetwork.Send(const AFrom, ATo: TNetDatagramAddress; const AData: TBytes);
var
  LSocket: TQ3FakeUdpSocket;
  LDatagram: TQ3FakeDatagram;
begin
  if FDropNext > 0 then
  begin
    Dec(FDropNext);
    Exit;
  end;
  LDatagram.From := AFrom;
  LDatagram.Data := Copy(AData);
  for LSocket in FSockets do
    if LSocket.Address.Same(ATo) or (ATo.Same(TNetDatagramAddress.Broadcast(ATo.Port)) and
      (LSocket.Address.Port = ATo.Port)) then
      LSocket.Deliver(LDatagram);
end;

procedure TQ3FakeUdpNetwork.Forget(const ASocket: TQ3FakeUdpSocket);
begin
  FSockets.Remove(ASocket);
end;

{ TQ3FakeUdpMachine }

constructor TQ3FakeUdpMachine.Create(const ANetwork: TQ3FakeUdpNetwork; AHost: Byte);
begin
  inherited Create;
  FNetwork := ANetwork;
  FHost := AHost;
end;

function TQ3FakeUdpMachine.Open(const ALocal: TNetDatagramAddress): INetDatagramSocket;
begin
  Result := FNetwork.Open(FHost, ALocal.Port);
end;

// only "10.0.0.n"
function TQ3FakeUdpMachine.Resolve(const AHost: string; out AAddress: TNetDatagramAddress): Boolean;
var
  LParts: TArray<string>;
  LLast: Integer;
begin
  AAddress := Default(TNetDatagramAddress);
  LParts := AHost.Split(['.']);
  Result := (Length(LParts) = 4) and TryStrToInt(LParts[3], LLast) and (LLast > 0) and (LLast < 255);
  if Result then
    AAddress := TNetDatagramAddress.Create(10, 0, 0, LLast, 0);
end;

end.
