{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - an IPv6 datagram socket on Winsock      }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram6.WinsockSocket;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils, Winapi.Winsock2, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf,
  DelphiDoom.Net.Datagram6.WinsockTypes, DelphiDoom.Net.Datagram6.Multicast.Intf;

type
  /// <summary>
  ///   One non blocking UDP socket on IPv6, bound to the address it is given. A connection reset reported by
  ///   Windows and a datagram longer than the buffer are lost datagrams, not errors. Tested on the loopback ::1
  ///   only (Tests\Source\DelphiDoom.Tests.Net.Winsock6), never on a real network; the multicast groups
  ///   (INetMulticast6) were never joined on a real socket
  /// </summary>
  TWinsockDatagramSocket6 = class(TInterfacedObject, INetDatagramSocket6, INetMulticast6)
  strict private
    const
      MAX_DATAGRAM = 16384 + 64;
      // datagrams of the errors above that are skipped by one Receive
      MAX_SKIPPED = 32;
      // FIONBIO of Winapi.Winsock2 ($8004667E) overflows its own Longint and gives W1012: the same value, signed
      FIONBIO_VALUE = -2147195266;
      // ws2ipdef.h
      IPV6_MULTICAST_IF = 9;
      IPV6_JOIN_GROUP = 12;
      IPV6_LEAVE_GROUP = 13;
    type
      // struct ipv6_mreq: in6_addr and the interface (ULONG)
      TIpv6Request = packed record
        Group: TNetIp6Bytes;
        InterfaceIndex: Cardinal;
      end;
    var
      FSocket: TSocket;
      FStarted: Boolean;
    class function ToSocketAddress(const AAddress: TNetDatagramAddress6): TWinsockSockAddrIn6; static;
    function GroupOption(AOption: Integer; const AGroup: TNetIp6Bytes; AInterface: Cardinal;
      out AError: string): Boolean;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create(const ALocal: TNetDatagramAddress6);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure Send(const AAddress: TNetDatagramAddress6; const AData: TBytes);
    /// <inheritdoc/>
    function Receive(out AAddress: TNetDatagramAddress6; out AData: TBytes): Boolean;
    /// <inheritdoc/>
    function LocalPort: Word;
    /// <inheritdoc/>
    function SetMulticastInterface(AInterface: Cardinal; out AError: string): Boolean;
    /// <inheritdoc/>
    function JoinGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal; out AError: string): Boolean;
    /// <inheritdoc/>
    procedure LeaveGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal);
  end;

implementation

uses
  DelphiDoom.Net.Transport.Types, DelphiDoom.Net.Ip6.Text;

resourcestring
  SStartupFailed = 'Could not initialize Windows Sockets, WSAStartup result = %d';
  SSocketFailed = 'Can''t create an IPv6 UDP socket (error %d)';
  SBindFailed = 'Can''t bind the IPv6 UDP port %d (error %d)';
  SSendFailed = 'Can''t send to %s (error %d)';
  SReceiveFailed = 'Can''t receive from the IPv6 UDP port (error %d)';
  SOptionFailed = 'setsockopt failed (error %d)';

class function TWinsockDatagramSocket6.ToSocketAddress(const AAddress: TNetDatagramAddress6): TWinsockSockAddrIn6;
begin
  Result := Default(TWinsockSockAddrIn6);
  Result.Family := AF_INET6;
  Result.Address := AAddress.Ip;
  Result.ScopeId := AAddress.ScopeId;
  Result.Port := htons(AAddress.Port);
end;

constructor TWinsockDatagramSocket6.Create(const ALocal: TNetDatagramAddress6);
var
  LData: TWSAData;
  LError: Integer;
  LNonBlocking: u_long;
  LAddress: TWinsockSockAddrIn6;
begin
  inherited Create;
  // the destructor runs when the constructor raises
  FSocket := INVALID_SOCKET;
  LError := WSAStartup($0202, LData);
  if LError <> 0 then
    raise ENetException.CreateFmt(SStartupFailed, [LError]);
  FStarted := True;
  FSocket := socket(AF_INET6, SOCK_DGRAM, IPPROTO_UDP);
  if FSocket = INVALID_SOCKET then
    raise ENetException.CreateFmt(SSocketFailed, [WSAGetLastError]);
  LNonBlocking := 1;
  ioctlsocket(FSocket, FIONBIO_VALUE, LNonBlocking);
  LAddress := ToSocketAddress(ALocal);
  if bind(FSocket, PSockAddr(@LAddress)^, SizeOf(LAddress)) = SOCKET_ERROR then
    raise ENetException.CreateFmt(SBindFailed, [ALocal.Port, WSAGetLastError]);
end;

destructor TWinsockDatagramSocket6.Destroy;
begin
  if FSocket <> INVALID_SOCKET then
    closesocket(FSocket);
  if FStarted then
    WSACleanup;
  inherited Destroy;
end;

procedure TWinsockDatagramSocket6.Send(const AAddress: TNetDatagramAddress6; const AData: TBytes);
var
  LAddress: TWinsockSockAddrIn6;
  LError: Integer;
begin
  if Length(AData) = 0 then
    Exit;
  LAddress := ToSocketAddress(AAddress);
  if sendto(FSocket, AData[0], Length(AData), 0, PSockAddr(@LAddress), SizeOf(LAddress)) = SOCKET_ERROR then
  begin
    LError := WSAGetLastError;
    // a full buffer or a host that went away: the datagram is lost, as on the wire
    if (LError <> WSAEWOULDBLOCK) and (LError <> WSAECONNRESET) and (LError <> WSAENETUNREACH) and
      (LError <> WSAEHOSTUNREACH) then
      raise ENetException.CreateFmt(SSendFailed, [TNetIp6Text.FormatEndpoint(AAddress), LError]);
  end;
end;

function TWinsockDatagramSocket6.Receive(out AAddress: TNetDatagramAddress6; out AData: TBytes): Boolean;
var
  LBuffer: array[0..MAX_DATAGRAM - 1] of Byte;
  LFrom: TWinsockSockAddrIn6;
  LFromLength, LCount, LError, LSkipped: Integer;
begin
  Result := False;
  AAddress := Default(TNetDatagramAddress6);
  AData := nil;
  for LSkipped := 0 to MAX_SKIPPED do
  begin
    LFrom := Default(TWinsockSockAddrIn6);
    LFromLength := SizeOf(LFrom);
    LCount := recvfrom(FSocket, LBuffer[0], MAX_DATAGRAM, 0, PSockAddr(@LFrom)^, LFromLength);
    if LCount <> SOCKET_ERROR then
    begin
      AAddress.Ip := LFrom.Address;
      AAddress.ScopeId := LFrom.ScopeId;
      AAddress.Port := ntohs(LFrom.Port);
      SetLength(AData, LCount);
      if LCount > 0 then
        Move(LBuffer[0], AData[0], LCount);
      Exit(True);
    end;
    LError := WSAGetLastError;
    if (LError = WSAECONNRESET) or (LError = WSAEMSGSIZE) then
      Continue;
    if LError <> WSAEWOULDBLOCK then
      raise ENetException.CreateFmt(SReceiveFailed, [LError]);
    Exit;
  end;
end;

function TWinsockDatagramSocket6.LocalPort: Word;
var
  LAddress: TWinsockSockAddrIn6;
  LLength: Integer;
begin
  LAddress := Default(TWinsockSockAddrIn6);
  LLength := SizeOf(LAddress);
  if getsockname(FSocket, PSockAddr(@LAddress)^, LLength) = SOCKET_ERROR then
    Exit(0);
  Result := ntohs(LAddress.Port);
end;

function TWinsockDatagramSocket6.GroupOption(AOption: Integer; const AGroup: TNetIp6Bytes; AInterface: Cardinal;
  out AError: string): Boolean;
var
  LRequest: TIpv6Request;
begin
  LRequest.Group := AGroup;
  LRequest.InterfaceIndex := AInterface;
  Result := setsockopt(FSocket, IPPROTO_IPV6, AOption, PAnsiChar(@LRequest), SizeOf(LRequest)) <> SOCKET_ERROR;
  if Result then
    AError := ''
  else
    AError := Format(SOptionFailed, [WSAGetLastError]);
end;

function TWinsockDatagramSocket6.SetMulticastInterface(AInterface: Cardinal; out AError: string): Boolean;
var
  LInterface: Cardinal;
begin
  LInterface := AInterface;
  Result := setsockopt(FSocket, IPPROTO_IPV6, IPV6_MULTICAST_IF, PAnsiChar(@LInterface), SizeOf(LInterface)) <>
    SOCKET_ERROR;
  if Result then
    AError := ''
  else
    AError := Format(SOptionFailed, [WSAGetLastError]);
end;

function TWinsockDatagramSocket6.JoinGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal;
  out AError: string): Boolean;
begin
  Result := GroupOption(IPV6_JOIN_GROUP, AGroup, AInterface, AError);
end;

procedure TWinsockDatagramSocket6.LeaveGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal);
var
  LError: string;
begin
  // the answer is not read, as NET_LeaveMulticast6 of ioquake3 does not read it
  GroupOption(IPV6_LEAVE_GROUP, AGroup, AInterface, LError);
end;

end.
