{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the IPv6 multicast group of ioquake3   }
{                                                                              }
{  Port of NET_SetMulticast6, NET_JoinMulticast6 and NET_LeaveMulticast6       }
{  (code/qcommon/net_ip.c) of ioquake3. Based on the ioquake3 source code      }
{  (https://ioquake3.org), itself based on the Quake III Arena GPL Source      }
{  Code. Copyright (C) 1999-2005 Id Software, Inc. and the ioquake3            }
{  contributors. This unit is derived from that source and is therefore        }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.Multicast6;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.Multicast6.Intf;

type
  /// <summary>What the multicast group of a server works with</summary>
  TQ3Multicast6Settings = record
    /// <summary>net_mcast6addr, net_mcast6iface and net_enabled (NET_DISABLEMCAST is written there)</summary>
    CVars: IQ3CVarSystem;
    /// <summary>ip6_socket, the IPv6 socket of the server; nil: no group</summary>
    Socket: INetDatagramSocket6;
    /// <summary>boundto: the address ip6_socket is bound to (its port is the port of the group)</summary>
    Bound: TNetDatagramAddress6;
    /// <summary>NET_IP6Socket on the address of the group, when ip6_socket is bound to one address; may be nil</summary>
    Udp6: INetUdp6;
    /// <summary>Com_Printf</summary>
    Print: IQ3HostConsole;
  end;

  /// <summary>
  ///   The multicast group of ioquake3 (net_mcast6addr, by default ff04::696f:7175:616b:6533): the server joins it
  ///   when it starts to run, so "localservers" of a client finds it on IPv6, and leaves it at the shutdown. A
  ///   socket bound to every address ("::") or to a multicast address joins with itself; one bound to an address
  ///   opens a socket on the group (Socket6 of this object, read by the server as a second IPv6 socket) and uses
  ///   ip6_socket if it cannot. As the C, a group that ip6_socket could not join is still "joined" (a second Join
  ///   does nothing). Written from the C of Reference\ioquake3; a real group was never joined (the tests use a socket
  ///   in memory): the names of net_mcast6addr are not resolved, only numbers
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3Multicast6 = class(TInterfacedObject, IQ3ServerMulticast)
  public
    const
      /// <summary>NET_DISABLEMCAST of net_enabled</summary>
      NET_DISABLEMCAST = $08;
  strict private
    FSettings: TQ3Multicast6Settings;
    FGroup: TNetIp6Bytes;
    FInterface: Cardinal;
    FHasGroup: Boolean;
    FJoined: Boolean;
    FGroupSocket: INetDatagramSocket6;
    FSeparate: Boolean;
    procedure Print(const AText: AnsiString);
    procedure DropSeparate;
  public
    /// <summary>
    ///   NET_SetMulticast6 of NET_Config: the group and the interface from the variables (ReadGroup).
    ///   EArgumentNilException without variables or print
    /// </summary>
    constructor Create(const ASettings: TQ3Multicast6Settings);
    /// <summary>
    ///   NET_SetMulticast6: the group of net_mcast6addr and the interface of net_mcast6iface (a number, as on
    ///   Windows). A text that is no IPv6 number prints the warning of the C and sets NET_DISABLEMCAST in
    ///   net_enabled; the answer is then False
    /// </summary>
    class function ReadGroup(const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole; out AGroup: TNetIp6Bytes;
      out AInterface: Cardinal): Boolean; static;
    /// <summary>NET_JoinMulticast6</summary>
    procedure Join;
    /// <summary>NET_LeaveMulticast6</summary>
    procedure Leave;
    /// <summary>multicast6_socket != INVALID_SOCKET</summary>
    function Joined: Boolean;
    /// <summary>The socket opened on the group when it is not ip6_socket; nil otherwise</summary>
    function Socket6: INetDatagramSocket6;
    /// <summary>curgroup.ipv6mr_multiaddr</summary>
    function Group: TNetIp6Bytes;
    /// <summary>net_mcast6addr was an IPv6 number when the object was made (ReadGroup)</summary>
    function HasGroup: Boolean;
  end;

implementation

uses
  DelphiDoom.Net.Transport.Types, DelphiDoom.Net.Ip6.Text, DelphiDoom.Net.Datagram6.Multicast.Intf;

const
  SBadGroup = 'WARNING: NET_JoinMulticast6: Incorrect multicast address given, please set cvar %s to a sane value.'#10;
  SNoScope = 'NET_JoinMulticast6: Couldn''t set scope on multicast socket: %s'#10;
  SNoJoin = 'NET_JoinMulticast6: Couldn''t join multicast group: %s'#10;
  SNoMulticast = 'the socket has no multicast';
  SGroupName: AnsiString = 'net_mcast6addr';
  SInterfaceName: AnsiString = 'net_mcast6iface';
  SEnabledName: AnsiString = 'net_enabled';

constructor TQ3Multicast6.Create(const ASettings: TQ3Multicast6Settings);
begin
  inherited Create;
  if not Assigned(ASettings.CVars) then
    raise EArgumentNilException.Create('ASettings.CVars');
  if not Assigned(ASettings.Print) then
    raise EArgumentNilException.Create('ASettings.Print');
  FSettings := ASettings;
  FHasGroup := ReadGroup(FSettings.CVars, FSettings.Print, FGroup, FInterface);
end;

class function TQ3Multicast6.ReadGroup(const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole;
  out AGroup: TNetIp6Bytes; out AInterface: Cardinal): Boolean;
var
  LText: string;
begin
  FillChar(AGroup, SizeOf(AGroup), 0);
  AInterface := 0;
  LText := string(ACVars.VariableString(SGroupName));
  Result := (LText <> '') and TNetIp6Text.TryParse(LText, AGroup);
  if not Result then
  begin
    APrint.Print(AnsiString(Format(SBadGroup, [string(SGroupName)])));
    ACVars.Set2(SEnabledName, AnsiString(IntToStr(ACVars.VariableIntegerValue(SEnabledName) or NET_DISABLEMCAST)),
      True);
    Exit;
  end;
  // _WIN32: curgroup.ipv6mr_interface = net_mcast6iface->integer
  if ACVars.VariableString(SInterfaceName) <> '' then
    AInterface := Cardinal(ACVars.VariableIntegerValue(SInterfaceName));
end;

procedure TQ3Multicast6.Print(const AText: AnsiString);
begin
  FSettings.Print.Print(AText);
end;

function TQ3Multicast6.Joined: Boolean;
begin
  Result := FJoined;
end;

function TQ3Multicast6.Socket6: INetDatagramSocket6;
begin
  if FJoined and FSeparate then
    Result := FGroupSocket
  else
    Result := nil;
end;

function TQ3Multicast6.Group: TNetIp6Bytes;
begin
  Result := FGroup;
end;

function TQ3Multicast6.HasGroup: Boolean;
begin
  Result := FHasGroup;
end;

procedure TQ3Multicast6.DropSeparate;
begin
  FGroupSocket := nil;
  FSeparate := False;
  FJoined := False;
end;

procedure TQ3Multicast6.Join;
var
  LBound: TNetDatagramAddress6;
  LGroupAddress: TNetDatagramAddress6;
  LMulticast: INetMulticast6;
  LError: string;
  LIndex: Integer;
  LUnspecified: Boolean;
begin
  if not Assigned(FSettings.Socket) or FJoined or
    (FSettings.CVars.VariableIntegerValue(SEnabledName) and NET_DISABLEMCAST <> 0) then
    Exit;
  LBound := FSettings.Bound;
  LUnspecified := True;
  for LIndex := 0 to High(LBound.Ip) do
    if LBound.Ip[LIndex] <> 0 then
      LUnspecified := False;
  FSeparate := False;
  FGroupSocket := FSettings.Socket;
  // The way the socket was bound does not prohibit receiving multi-cast packets. So we don't need to open a new one.
  if (LBound.Ip[0] <> $FF) and not LUnspecified and Assigned(FSettings.Udp6) then
  begin
    LGroupAddress := Default(TNetDatagramAddress6);
    LGroupAddress.Ip := FGroup;
    LGroupAddress.Port := FSettings.Socket.LocalPort;
    try
      FGroupSocket := FSettings.Udp6.Open(LGroupAddress);
      FSeparate := True;
    except
      // If the OS does not support binding to multicast addresses, like WinXP, at least try with the normal file
      // descriptor.
      on ENetException do
        FGroupSocket := FSettings.Socket;
    end;
  end;
  FJoined := True;
  if not Supports(FGroupSocket, INetMulticast6, LMulticast) then
    LMulticast := nil;
  if FInterface <> 0 then
  begin
    LError := SNoMulticast;
    if not Assigned(LMulticast) or not LMulticast.SetMulticastInterface(FInterface, LError) then
    begin
      Print(AnsiString(Format(SNoScope, [LError])));
      if FSeparate then
      begin
        DropSeparate;
        Exit;
      end;
    end;
  end;
  LError := SNoMulticast;
  if not Assigned(LMulticast) or not LMulticast.JoinGroup(FGroup, FInterface, LError) then
  begin
    Print(AnsiString(Format(SNoJoin, [LError])));
    if FSeparate then
      DropSeparate;
  end;
end;

procedure TQ3Multicast6.Leave;
var
  LMulticast: INetMulticast6;
begin
  if not FJoined then
    Exit;
  if not FSeparate and Supports(FGroupSocket, INetMulticast6, LMulticast) then
    LMulticast.LeaveGroup(FGroup, FInterface);
  FGroupSocket := nil;
  FSeparate := False;
  FJoined := False;
end;

end.
