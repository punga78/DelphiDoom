{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - an IPv6 UDP network in memory                      }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.Udp6Fake;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf,
  DelphiDoom.Net.Datagram6.Multicast.Intf;

type
  TQ3FakeDatagram6 = record
    From: TNetDatagramAddress6;
    Data: TBytes;
  end;

  TQ3FakeUdp6Network = class;

  /// <summary>A socket of the IPv6 network in memory, bound to the address of its machine and a port</summary>
  // stile-ok: S05 i finti della rete in memoria stanno insieme
  TQ3FakeUdp6Socket = class(TInterfacedObject, INetDatagramSocket6, INetMulticast6)
  strict private
    FNetwork: TQ3FakeUdp6Network;
    FAddress: TNetDatagramAddress6;
    FInbox: TQueue<TQ3FakeDatagram6>;
    FGroups: TList<TNetIp6Bytes>;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create(const ANetwork: TQ3FakeUdp6Network; const AAddress: TNetDatagramAddress6);
    destructor Destroy; override;
    /// <summary>A datagram that arrives</summary>
    procedure Deliver(const ADatagram: TQ3FakeDatagram6);
    /// <inheritdoc/>
    procedure Send(const AAddress: TNetDatagramAddress6; const AData: TBytes);
    /// <inheritdoc/>
    function Receive(out AAddress: TNetDatagramAddress6; out AData: TBytes): Boolean;
    /// <inheritdoc/>
    function LocalPort: Word;
    /// <summary>The address (the machine's, with the port) the socket is bound to</summary>
    property Address: TNetDatagramAddress6 read FAddress;
    /// <summary>INetMulticast6: always done</summary>
    function SetMulticastInterface(AInterface: Cardinal; out AError: string): Boolean;
    /// <summary>INetMulticast6; fails when the network says so (FailJoin)</summary>
    function JoinGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal; out AError: string): Boolean;
    /// <summary>INetMulticast6</summary>
    procedure LeaveGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal);
    /// <summary>The socket gets what is sent to the group on its port</summary>
    function InGroup(const AGroup: TNetIp6Bytes): Boolean;
  end;

  /// <summary>
  ///   The wire between fake machines, each with an IPv6 address and a scope (::1, fe80::2%7): a datagram reaches the
  ///   socket bound to its address, scope and port. It must outlive the sockets
  /// </summary>
  TQ3FakeUdp6Network = class
  strict private
    FSockets: TList<TQ3FakeUdp6Socket>;
    FNames: TDictionary<string, TNetDatagramAddress6>;
    FNextPort: Word;
    FOpened: Integer;
    FFailOpen: Boolean;
    FFailJoin: Boolean;
  public
    /// <summary>An empty network</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The network as the machine with the address (its port is ignored) sees it</summary>
    function Machine(const AAddress: TNetDatagramAddress6): INetUdp6;
    /// <summary>A name that the machines resolve (the "DNS" of the network)</summary>
    procedure AddName(const AName: string; const AAddress: TNetDatagramAddress6);
    /// <summary>A socket bound to the address and port (port 0: one is chosen), for a test that plays a peer</summary>
    function Open(const AAddress: TNetDatagramAddress6): INetDatagramSocket6;
    /// <summary>Sends a datagram to the socket bound to the address</summary>
    procedure Send(const AFrom, ATo: TNetDatagramAddress6; const AData: TBytes);
    /// <summary>The address of a name or a number, the port 0</summary>
    function Resolve(const AHost: string; out AAddress: TNetDatagramAddress6): Boolean;
    /// <summary>A socket that goes away</summary>
    procedure Forget(const ASocket: TQ3FakeUdp6Socket);
    /// <summary>The sockets that were opened</summary>
    property Opened: Integer read FOpened;
    /// <summary>The machine has no IPv6: every Open raises ENetException</summary>
    property FailOpen: Boolean read FFailOpen write FFailOpen;
    /// <summary>No socket can join a multicast group</summary>
    property FailJoin: Boolean read FFailJoin write FFailJoin;
    /// <summary>How many sockets are in the group</summary>
    function GroupMembers(const AGroup: TNetIp6Bytes): Integer;
  end;

  TQ3FakeUdp6Machine = class(TInterfacedObject, INetUdp6)
  strict private
    FNetwork: TQ3FakeUdp6Network;
    FAddress: TNetDatagramAddress6;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create(const ANetwork: TQ3FakeUdp6Network; const AAddress: TNetDatagramAddress6);
    /// <inheritdoc/>
    function Open(const ALocal: TNetDatagramAddress6): INetDatagramSocket6;
    /// <inheritdoc/>
    function Resolve(const AHost: string; out AAddress: TNetDatagramAddress6): Boolean;
  end;

/// <summary>The address of the text "::1" or "fe80::2" with the scope and the port</summary>
function Ip6Address(const AText: string; AScopeId: Cardinal; APort: Word): TNetDatagramAddress6;

implementation

uses
  DelphiDoom.Net.Ip6.Text, DelphiDoom.Net.Transport.Types;

resourcestring
  SPortTaken = 'port %d is taken';
  SNoIpv6 = 'this machine has no IPv6';

function Ip6Address(const AText: string; AScopeId: Cardinal; APort: Word): TNetDatagramAddress6;
var
  LIp: TNetIp6Bytes;
begin
  Result := Default(TNetDatagramAddress6);
  if not TNetIp6Text.TryParse(AText, LIp) then
    raise EArgumentException.Create(AText);
  Result.Ip := LIp;
  Result.ScopeId := AScopeId;
  Result.Port := APort;
end;

{ TQ3FakeUdp6Socket }

constructor TQ3FakeUdp6Socket.Create(const ANetwork: TQ3FakeUdp6Network; const AAddress: TNetDatagramAddress6);
begin
  inherited Create;
  FNetwork := ANetwork;
  FAddress := AAddress;
  FInbox := TQueue<TQ3FakeDatagram6>.Create;
  FGroups := TList<TNetIp6Bytes>.Create;
end;

destructor TQ3FakeUdp6Socket.Destroy;
begin
  FNetwork.Forget(Self);
  FGroups.Free;
  FInbox.Free;
  inherited Destroy;
end;

function TQ3FakeUdp6Socket.SetMulticastInterface(AInterface: Cardinal; out AError: string): Boolean;
begin
  AError := '';
  Result := True;
end;

function TQ3FakeUdp6Socket.JoinGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal; out AError: string): Boolean;
begin
  Result := not FNetwork.FailJoin;
  if not Result then
  begin
    AError := 'join refused';
    Exit;
  end;
  AError := '';
  if not InGroup(AGroup) then
    FGroups.Add(AGroup);
end;

procedure TQ3FakeUdp6Socket.LeaveGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal);
var
  LIndex: Integer;
  LGroup: TNetIp6Bytes;
begin
  for LIndex := FGroups.Count - 1 downto 0 do
  begin
    LGroup := FGroups[LIndex];
    if CompareMem(@LGroup[0], @AGroup[0], SizeOf(AGroup)) then
      FGroups.Delete(LIndex);
  end;
end;

function TQ3FakeUdp6Socket.InGroup(const AGroup: TNetIp6Bytes): Boolean;
var
  LGroup: TNetIp6Bytes;
begin
  for LGroup in FGroups do
    if CompareMem(@LGroup[0], @AGroup[0], SizeOf(AGroup)) then
      Exit(True);
  Result := False;
end;

procedure TQ3FakeUdp6Socket.Deliver(const ADatagram: TQ3FakeDatagram6);
begin
  FInbox.Enqueue(ADatagram);
end;

procedure TQ3FakeUdp6Socket.Send(const AAddress: TNetDatagramAddress6; const AData: TBytes);
begin
  FNetwork.Send(FAddress, AAddress, AData);
end;

function TQ3FakeUdp6Socket.Receive(out AAddress: TNetDatagramAddress6; out AData: TBytes): Boolean;
var
  LDatagram: TQ3FakeDatagram6;
begin
  Result := FInbox.Count > 0;
  AAddress := Default(TNetDatagramAddress6);
  AData := nil;
  if not Result then
    Exit;
  LDatagram := FInbox.Dequeue;
  AAddress := LDatagram.From;
  AData := LDatagram.Data;
end;

function TQ3FakeUdp6Socket.LocalPort: Word;
begin
  Result := FAddress.Port;
end;

{ TQ3FakeUdp6Network }

constructor TQ3FakeUdp6Network.Create;
begin
  inherited Create;
  FSockets := TList<TQ3FakeUdp6Socket>.Create;
  FNames := TDictionary<string, TNetDatagramAddress6>.Create;
  FNextPort := 50000;
end;

destructor TQ3FakeUdp6Network.Destroy;
begin
  FNames.Free;
  FSockets.Free;
  inherited Destroy;
end;

function TQ3FakeUdp6Network.Machine(const AAddress: TNetDatagramAddress6): INetUdp6;
begin
  Result := TQ3FakeUdp6Machine.Create(Self, AAddress);
end;

procedure TQ3FakeUdp6Network.AddName(const AName: string; const AAddress: TNetDatagramAddress6);
begin
  FNames.AddOrSetValue(AName, AAddress);
end;

function TQ3FakeUdp6Network.Open(const AAddress: TNetDatagramAddress6): INetDatagramSocket6;
var
  LSocket: TQ3FakeUdp6Socket;
  LAddress: TNetDatagramAddress6;
begin
  if FFailOpen then
    raise ENetException.Create(SNoIpv6);
  LAddress := AAddress;
  if LAddress.Port = 0 then
  begin
    Inc(FNextPort);
    LAddress.Port := FNextPort;
  end;
  for LSocket in FSockets do
    if LSocket.Address.Same(LAddress) then
      raise ENetException.CreateFmt(SPortTaken, [LAddress.Port]);
  LSocket := TQ3FakeUdp6Socket.Create(Self, LAddress);
  FSockets.Add(LSocket);
  Inc(FOpened);
  Result := LSocket;
end;

procedure TQ3FakeUdp6Network.Send(const AFrom, ATo: TNetDatagramAddress6; const AData: TBytes);
var
  LSocket: TQ3FakeUdp6Socket;
  LDatagram: TQ3FakeDatagram6;
begin
  LDatagram.From := AFrom;
  LDatagram.Data := Copy(AData);
  // ff00::/8: every socket in the group on that port
  for LSocket in FSockets do
    if LSocket.Address.Same(ATo) or ((ATo.Ip[0] = $FF) and (LSocket.Address.Port = ATo.Port) and
      LSocket.InGroup(ATo.Ip)) then
      LSocket.Deliver(LDatagram);
end;

function TQ3FakeUdp6Network.GroupMembers(const AGroup: TNetIp6Bytes): Integer;
var
  LSocket: TQ3FakeUdp6Socket;
begin
  Result := 0;
  for LSocket in FSockets do
    if LSocket.InGroup(AGroup) then
      Inc(Result);
end;

function TQ3FakeUdp6Network.Resolve(const AHost: string; out AAddress: TNetDatagramAddress6): Boolean;
var
  LIp: TNetIp6Bytes;
begin
  AAddress := Default(TNetDatagramAddress6);
  if FNames.TryGetValue(AHost, AAddress) then
    Exit(True);
  Result := TNetIp6Text.TryParse(AHost, LIp);
  if Result then
    AAddress.Ip := LIp;
end;

procedure TQ3FakeUdp6Network.Forget(const ASocket: TQ3FakeUdp6Socket);
begin
  FSockets.Remove(ASocket);
end;

{ TQ3FakeUdp6Machine }

constructor TQ3FakeUdp6Machine.Create(const ANetwork: TQ3FakeUdp6Network; const AAddress: TNetDatagramAddress6);
begin
  inherited Create;
  FNetwork := ANetwork;
  FAddress := AAddress;
end;

// a socket of the machine: its address with the port that was asked for
function TQ3FakeUdp6Machine.Open(const ALocal: TNetDatagramAddress6): INetDatagramSocket6;
var
  LAddress: TNetDatagramAddress6;
begin
  LAddress := FAddress;
  LAddress.Port := ALocal.Port;
  Result := FNetwork.Open(LAddress);
end;

function TQ3FakeUdp6Machine.Resolve(const AHost: string; out AAddress: TNetDatagramAddress6): Boolean;
begin
  Result := FNetwork.Resolve(AHost, AAddress);
end;

end.
