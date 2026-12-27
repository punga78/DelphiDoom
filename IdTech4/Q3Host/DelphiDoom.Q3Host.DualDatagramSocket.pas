{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - one socket for IPv4 and IPv6           }
{                                                                              }
{  The sockets of net_ip.c of ioquake3 (ip_socket, ip6_socket and              }
{  multicast6_socket) behind one pair of calls. Written from the description   }
{  of ioquake3; the multicast socket from net_ip.c of Reference\ioquake3.      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.DualDatagramSocket;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Intf, DelphiDoom.Net.Q3.AddressEx.Types;

type
  /// <summary>
  ///   An IPv4 socket and an IPv6 socket, both given by the caller (either may be missing, not both), seen as
  ///   one that sends to and receives from <c>TQ3NetAddressEx</c>. Receive looks at the two in turn, so a busy
  ///   one cannot starve the other. The sockets are shared with the caller, not owned
  /// </summary>
  TQ3DualDatagramSocket = class
  strict private
    var
      FIpv4: INetDatagramSocket;
      FIpv6: INetDatagramSocket6;
      FIpv6First: Boolean;
      FGroupSocket: TFunc<INetDatagramSocket6>;
    function ReceiveFrom6(const ASocket: INetDatagramSocket6; out AAddress: TQ3NetAddressEx;
      out AData: TBytes): Boolean;
    function ReceiveIpv4(out AAddress: TQ3NetAddressEx; out AData: TBytes): Boolean;
    function ReceiveIpv6(out AAddress: TQ3NetAddressEx; out AData: TBytes): Boolean;
  public
    /// <summary>EArgumentException when both sockets are nil</summary>
    constructor Create(const AIpv4: INetDatagramSocket; const AIpv6: INetDatagramSocket6);
    /// <summary>
    ///   Sends to the socket of the family of the address: IPv4 and broadcast to the IPv4 socket (broadcast
    ///   goes to 255.255.255.255), IPv6 and multicast to the IPv6 one. False when nothing was sent: no socket for
    ///   that family or an address that is not a place on the network (loopback, bot, bad)
    /// </summary>
    function Send(const AAddress: TQ3NetAddressEx; const AData: TBytes): Boolean;
    /// <summary>The next datagram of either socket and who sent it, if there is one</summary>
    function Receive(out AAddress: TQ3NetAddressEx; out AData: TBytes): Boolean;
    /// <summary>
    ///   multicast6_socket of ioquake3 when it is not the IPv6 socket (asked at every Receive, may give nil): what
    ///   arrives there is read as from the IPv6 socket; the answers leave from the IPv6 socket, as in the C
    /// </summary>
    property GroupSocket: TFunc<INetDatagramSocket6> read FGroupSocket write FGroupSocket;
  end;

implementation

uses
  DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram6.Types;

resourcestring
  SNoSocket = 'at least one socket is needed';

constructor TQ3DualDatagramSocket.Create(const AIpv4: INetDatagramSocket; const AIpv6: INetDatagramSocket6);
begin
  inherited Create;
  if not Assigned(AIpv4) and not Assigned(AIpv6) then
    raise EArgumentException.Create(SNoSocket);
  FIpv4 := AIpv4;
  FIpv6 := AIpv6;
end;

function TQ3DualDatagramSocket.Send(const AAddress: TQ3NetAddressEx; const AData: TBytes): Boolean;
var
  LV4: TNetDatagramAddress;
  LV6: TNetDatagramAddress6;
begin
  Result := False;
  case TQ3NetAddressExType(AAddress.AddressType) of
    naxIp:
      if Assigned(FIpv4) then
      begin
        LV4 := TNetDatagramAddress.Create(AAddress.Ip[0], AAddress.Ip[1], AAddress.Ip[2], AAddress.Ip[3],
          AAddress.Port);
        FIpv4.Send(LV4, AData);
        Result := True;
      end;
    naxBroadcast:
      if Assigned(FIpv4) then
      begin
        FIpv4.Send(TNetDatagramAddress.Broadcast(AAddress.Port), AData);
        Result := True;
      end;
    naxIp6, naxMulticast6:
      if Assigned(FIpv6) then
      begin
        LV6 := Default(TNetDatagramAddress6);
        Move(AAddress.Ip6[0], LV6.Ip[0], SizeOf(LV6.Ip));
        LV6.ScopeId := AAddress.ScopeId;
        LV6.Port := AAddress.Port;
        FIpv6.Send(LV6, AData);
        Result := True;
      end;
  end;
end;

function TQ3DualDatagramSocket.ReceiveIpv4(out AAddress: TQ3NetAddressEx; out AData: TBytes): Boolean;
var
  LFrom: TNetDatagramAddress;
begin
  Result := Assigned(FIpv4) and FIpv4.Receive(LFrom, AData);
  if not Result then
    Exit;
  AAddress := Default(TQ3NetAddressEx);
  AAddress.AddressType := Ord(naxIp);
  Move(LFrom.Ip[0], AAddress.Ip[0], SizeOf(AAddress.Ip));
  AAddress.Port := LFrom.Port;
end;

function TQ3DualDatagramSocket.ReceiveIpv6(out AAddress: TQ3NetAddressEx; out AData: TBytes): Boolean;
begin
  Result := ReceiveFrom6(FIpv6, AAddress, AData);
  if not Result and Assigned(FGroupSocket) then
    Result := ReceiveFrom6(FGroupSocket(), AAddress, AData);
end;

function TQ3DualDatagramSocket.ReceiveFrom6(const ASocket: INetDatagramSocket6; out AAddress: TQ3NetAddressEx;
  out AData: TBytes): Boolean;
var
  LFrom: TNetDatagramAddress6;
begin
  Result := Assigned(ASocket) and ASocket.Receive(LFrom, AData);
  if not Result then
    Exit;
  AAddress := Default(TQ3NetAddressEx);
  AAddress.AddressType := Ord(naxIp6);
  Move(LFrom.Ip[0], AAddress.Ip6[0], SizeOf(AAddress.Ip6));
  AAddress.ScopeId := LFrom.ScopeId;
  AAddress.Port := LFrom.Port;
end;

function TQ3DualDatagramSocket.Receive(out AAddress: TQ3NetAddressEx; out AData: TBytes): Boolean;
begin
  AAddress := Default(TQ3NetAddressEx);
  AAddress.AddressType := Ord(naxBad);
  AData := nil;
  FIpv6First := not FIpv6First;
  if FIpv6First then
    Result := ReceiveIpv6(AAddress, AData) or ReceiveIpv4(AAddress, AData)
  else
    Result := ReceiveIpv4(AAddress, AData) or ReceiveIpv6(AAddress, AData);
end;

end.
