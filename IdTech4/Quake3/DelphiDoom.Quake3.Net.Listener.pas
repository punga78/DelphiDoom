{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the port the server listens on              }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): NET_OpenIP of   }
{  win_net.c of 1.32, and NET_GetCvars and NET_OpenIP of net_ip.c of          }
{  ioquake3 (net_enabled, net_ip6, net_port6, net_mcast6addr,                  }
{  net_mcast6iface). Copyright (C) 1999-2005 Id Software, Inc. and the         }
{  ioquake3 contributors. This unit is derived from that source code and is    }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Net.Listener;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf,
  DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf;

type
  /// <summary>
  ///   Opens the sockets of a listening server: the cvar net_ip is the address of IPv4 ("localhost", the default, or
  ///   "": every address) and net_port the first port tried (27960); net_ip6 ("::") and net_port6 (27960) are those
  ///   of IPv6, as in ioquake3. A port that is taken makes it try the next ones, and the variable says the one found
  /// </summary>
  TQ3NetListener = class sealed
  public
    const
      PORT_SERVER = 27960;
      PORTS_TRIED = 10;
      /// <summary>NET_ENABLEV4, NET_ENABLEV6, NET_PRIOV6, NET_DISABLEMCAST of qcommon.h of ioquake3</summary>
      NET_ENABLEV4 = $01;
      NET_ENABLEV6 = $02;
      NET_PRIOV6 = $04;
      NET_DISABLEMCAST = $08;
      /// <summary>NET_MULTICAST_IP6, the default of net_mcast6addr</summary>
      NET_MULTICAST_IP6 = 'ff04::696f:7175:616b:6533';
    /// <summary>
    ///   NET_GetCvars of ioquake3: net_enabled ("3", as the program with a client; the dedicated build of ioquake3
    ///   has "1"), net_ip, net_ip6, net_port, net_port6, net_mcast6addr and net_mcast6iface ("0", as on Windows)
    /// </summary>
    class procedure RegisterCVars(const ACVars: IQ3CVarSystem); static;
    /// <summary>EQ3ProgramException when net_ip is not an address or no port can be opened</summary>
    class function Open(const AUdp: INetUdp; const ACVars: IQ3CVarSystem;
      const APrint: IQ3HostConsole): INetDatagramSocket; static;
    /// <summary>
    ///   The IPv6 socket of the same server (NET_OpenIP of ioquake3): the address net_ip6, the ports from net_port6
    ///   (net_port6 says the one found). Nil without the bit NET_ENABLEV6 of net_enabled, and, with a line on the
    ///   console, when the machine cannot open it: the server goes on with IPv4 only. Difference, declared: with
    ///   net_ip6 left at "::" and a net_ip on 127.x.x.x the address is "::1" (the server stays on the loopback)
    /// </summary>
    class function Open6(const AUdp: INetUdp6; const ACVars: IQ3CVarSystem;
      const APrint: IQ3HostConsole): INetDatagramSocket6; overload; static;
    /// <summary>Open6, with the address the socket is bound to (boundto of net_ip.c, the port that was found)</summary>
    class function Open6(const AUdp: INetUdp6; const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole;
      out ABound: TNetDatagramAddress6): INetDatagramSocket6; overload; static;
  end;

implementation

uses
  DelphiDoom.Console.Q3.Types, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Transport.Types, DelphiDoom.Quake3.Types;

resourcestring
  SNoIpv6 = 'Quake3Server: no IPv6 socket on UDP port %d: %s';
  SBadAddress6 = 'net_ip6 "%s" is not an address';
  SListening6 = 'Quake3Server: listening on IPv6 UDP port %d';
  SBadAddress = 'net_ip "%s" is not an address';
  SNoPort = 'Couldn''t open a UDP port from %d: %s';
  SListening = 'Quake3Server: listening on UDP port %d';

const
  SAnyHost6 = '::';

class procedure TQ3NetListener.RegisterCVars(const ACVars: IQ3CVarSystem);
begin
  ACVars.Get('net_enabled', '3', Q3_CVAR_LATCH or Q3_CVAR_ARCHIVE);
  ACVars.Get('net_ip', 'localhost', 0);
  ACVars.Get('net_ip6', SAnyHost6, Q3_CVAR_LATCH);
  ACVars.Get('net_port', AnsiString(IntToStr(PORT_SERVER)), 0);
  ACVars.Get('net_port6', AnsiString(IntToStr(PORT_SERVER)), Q3_CVAR_LATCH);
  ACVars.Get('net_mcast6addr', NET_MULTICAST_IP6, Q3_CVAR_LATCH or Q3_CVAR_ARCHIVE);
  ACVars.Get('net_mcast6iface', '0', Q3_CVAR_LATCH or Q3_CVAR_ARCHIVE);
end;

class function TQ3NetListener.Open(const AUdp: INetUdp; const ACVars: IQ3CVarSystem;
  const APrint: IQ3HostConsole): INetDatagramSocket;
var
  LAddress: TNetDatagramAddress;
  LHost, LError: string;
  LPort, LIndex: Integer;
begin
  Result := nil;
  RegisterCVars(ACVars);
  LHost := string(ACVars.VariableString('net_ip'));
  LAddress := TNetDatagramAddress.AnyHost(0);
  if (LHost <> '') and not SameText(LHost, 'localhost') and not AUdp.Resolve(LHost, LAddress) then
    raise EQ3ProgramException.CreateFmt(SBadAddress, [LHost]);
  LPort := ACVars.VariableIntegerValue('net_port');
  LError := '';
  for LIndex := 0 to PORTS_TRIED - 1 do
  begin
    LAddress.Port := Word(LPort + LIndex);
    try
      Result := AUdp.Open(LAddress);
    except
      on E: ENetException do
        LError := E.Message;
    end;
    if Assigned(Result) then
    begin
      ACVars.Set2('net_port', AnsiString(IntToStr(Result.LocalPort)), True);
      APrint.Print(AnsiString(Format(SListening, [Result.LocalPort]) + #10));
      Exit;
    end;
  end;
  raise EQ3ProgramException.CreateFmt(SNoPort, [LPort, LError]);
end;

class function TQ3NetListener.Open6(const AUdp: INetUdp6; const ACVars: IQ3CVarSystem;
  const APrint: IQ3HostConsole): INetDatagramSocket6;
var
  LBound: TNetDatagramAddress6;
begin
  Result := Open6(AUdp, ACVars, APrint, LBound);
end;

class function TQ3NetListener.Open6(const AUdp: INetUdp6; const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole;
  out ABound: TNetDatagramAddress6): INetDatagramSocket6;
var
  LPort, LIndex: Integer;
  LHost, LError: string;
  LAddress: TNetDatagramAddress6;
begin
  Result := nil;
  ABound := Default(TNetDatagramAddress6);
  RegisterCVars(ACVars);
  if ACVars.VariableIntegerValue('net_enabled') and NET_ENABLEV6 = 0 then
    Exit;
  LPort := ACVars.VariableIntegerValue('net_port6');
  LHost := string(ACVars.VariableString('net_ip6'));
  LAddress := TNetDatagramAddress6.AnyHost(0);
  // a server kept on 127.x.x.x by net_ip is not opened to the network on IPv6 either (found with real sockets: the
  // IPv6 socket was on "::" while the IPv4 one was on the loopback only)
  if (LHost = SAnyHost6) and string(ACVars.VariableString('net_ip')).StartsWith('127.') then
    LAddress := TNetDatagramAddress6.Loopback(0)
  else if (LHost <> '') and (LHost <> SAnyHost6) and not AUdp.Resolve(LHost, LAddress) then
  begin
    APrint.Print(AnsiString(Format(SBadAddress6, [LHost]) + #10));
    Exit;
  end;
  LError := '';
  for LIndex := 0 to PORTS_TRIED - 1 do
  begin
    LAddress.Port := Word(LPort + LIndex);
    try
      Result := AUdp.Open(LAddress);
    except
      on E: ENetException do
        LError := E.Message;
    end;
    if Assigned(Result) then
    begin
      ABound := LAddress;
      ABound.Port := Result.LocalPort;
      ACVars.Set2('net_port6', AnsiString(IntToStr(Result.LocalPort)), True);
      APrint.Print(AnsiString(Format(SListening6, [Result.LocalPort]) + #10));
      Exit;
    end;
  end;
  APrint.Print(AnsiString(Format(SNoIpv6, [LPort, LError]) + #10));
end;

end.
