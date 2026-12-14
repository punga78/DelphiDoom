{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - a datagram socket on Winsock            }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram.WinsockSocket;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils, Winapi.Winsock, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf;

type
  /// <summary>
  ///   One non blocking UDP socket, bound to the address it is given and able to broadcast. A connection reset
  ///   reported by Windows and a datagram longer than the buffer are lost datagrams, not errors
  /// </summary>
  TWinsockDatagramSocket = class(TInterfacedObject, INetDatagramSocket)
  strict private
    const
      MAX_DATAGRAM = 16384 + 64;
      // datagrams of the errors above that are skipped by one Receive
      MAX_SKIPPED = 32;
    var
      FSocket: TSocket;
      FStarted: Boolean;
    class function ToSocketAddress(const AAddress: TNetDatagramAddress): TSockAddrIn; static;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create(const ALocal: TNetDatagramAddress);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure Send(const AAddress: TNetDatagramAddress; const AData: TBytes);
    /// <inheritdoc/>
    function Receive(out AAddress: TNetDatagramAddress; out AData: TBytes): Boolean;
    /// <inheritdoc/>
    function LocalPort: Word;
  end;

implementation

uses
  DelphiDoom.Net.Transport.Types;

resourcestring
  SStartupFailed = 'Could not initialize Windows Sockets, WSAStartup result = %d';
  SSocketFailed = 'Can''t create a UDP socket (error %d)';
  SBindFailed = 'Can''t bind the UDP port %d (error %d)';
  SSendFailed = 'Can''t send to %s (error %d)';
  SReceiveFailed = 'Can''t receive from the UDP port (error %d)';

class function TWinsockDatagramSocket.ToSocketAddress(const AAddress: TNetDatagramAddress): TSockAddrIn;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.sin_family := AF_INET;
  // the four bytes are in the order of the network already
  Move(AAddress.Ip[0], Result.sin_addr, SizeOf(AAddress.Ip));
  Result.sin_port := htons(AAddress.Port);
end;

constructor TWinsockDatagramSocket.Create(const ALocal: TNetDatagramAddress);
var
  LData: TWSAData;
  LError, LOption, LNonBlocking: Integer;
  LAddress: TSockAddrIn;
begin
  inherited Create;
  // the destructor runs when the constructor raises
  FSocket := INVALID_SOCKET;
  LError := WSAStartup($0101, LData);
  if LError <> 0 then
    raise ENetException.CreateFmt(SStartupFailed, [LError]);
  FStarted := True;
  FSocket := socket(PF_INET, SOCK_DGRAM, IPPROTO_UDP);
  if FSocket = INVALID_SOCKET then
    raise ENetException.CreateFmt(SSocketFailed, [WSAGetLastError]);
  LNonBlocking := 1;
  ioctlsocket(FSocket, FIONBIO, LNonBlocking);
  LOption := 1;
  setsockopt(FSocket, SOL_SOCKET, SO_BROADCAST, PAnsiChar(@LOption), SizeOf(LOption));
  LAddress := ToSocketAddress(ALocal);
  if bind(FSocket, LAddress, SizeOf(LAddress)) = SOCKET_ERROR then
    raise ENetException.CreateFmt(SBindFailed, [ALocal.Port, WSAGetLastError]);
end;

destructor TWinsockDatagramSocket.Destroy;
begin
  if FSocket <> INVALID_SOCKET then
    closesocket(FSocket);
  if FStarted then
    WSACleanup;
  inherited Destroy;
end;

procedure TWinsockDatagramSocket.Send(const AAddress: TNetDatagramAddress; const AData: TBytes);
var
  LAddress: TSockAddrIn;
  LError: Integer;
begin
  if Length(AData) = 0 then
    Exit;
  LAddress := ToSocketAddress(AAddress);
  if sendto(FSocket, AData[0], Length(AData), 0, LAddress, SizeOf(LAddress)) = SOCKET_ERROR then
  begin
    LError := WSAGetLastError;
    // a full buffer or a host that went away: the datagram is lost, as on the wire
    if (LError <> WSAEWOULDBLOCK) and (LError <> WSAECONNRESET) and (LError <> WSAENETUNREACH) and
      (LError <> WSAEHOSTUNREACH) then
      raise ENetException.CreateFmt(SSendFailed, [AAddress.ToText, LError]);
  end;
end;

function TWinsockDatagramSocket.Receive(out AAddress: TNetDatagramAddress; out AData: TBytes): Boolean;
var
  LBuffer: array[0..MAX_DATAGRAM - 1] of Byte;
  LFrom: TSockAddrIn;
  LFromLength, LCount, LError, LSkipped: Integer;
begin
  Result := False;
  AAddress := Default(TNetDatagramAddress);
  AData := nil;
  for LSkipped := 0 to MAX_SKIPPED do
  begin
    FillChar(LFrom, SizeOf(LFrom), 0);
    LFromLength := SizeOf(LFrom);
    LCount := recvfrom(FSocket, LBuffer[0], MAX_DATAGRAM, 0, LFrom, LFromLength);
    if LCount <> SOCKET_ERROR then
    begin
      Move(LFrom.sin_addr, AAddress.Ip[0], SizeOf(AAddress.Ip));
      AAddress.Port := ntohs(LFrom.sin_port);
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

function TWinsockDatagramSocket.LocalPort: Word;
var
  LAddress: TSockAddrIn;
  LLength: Integer;
begin
  LLength := SizeOf(LAddress);
  FillChar(LAddress, SizeOf(LAddress), 0);
  if getsockname(FSocket, LAddress, LLength) = SOCKET_ERROR then
    Exit(0);
  Result := ntohs(LAddress.sin_port);
end;

end.
