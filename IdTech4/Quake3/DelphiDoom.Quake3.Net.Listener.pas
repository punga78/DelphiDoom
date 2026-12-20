{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the port the server listens on              }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): NET_OpenIP of   }
{  win_net.c. Copyright (C) 1999-2005 Id Software, Inc. This unit is derived   }
{  from the Quake III Arena source code and is therefore available under the   }
{  GNU General Public License, version 2 or (at your option) any later         }
{  version.                                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Net.Listener;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Intf, DelphiDoom.Console.Q3.Intf,
  DelphiDoom.Q3Host.Intf;

type
  /// <summary>
  ///   Opens the socket of a listening server: the cvar net_ip is the address it is bound to ("localhost", the
  ///   default, or "": every address) and net_port the first port tried (27960); a port that is taken makes it
  ///   try the next ones, and net_port says the one found
  /// </summary>
  TQ3NetListener = class sealed
  public
    const
      PORT_SERVER = 27960;
      PORTS_TRIED = 10;
    /// <summary>EQ3ProgramException when net_ip is not an address or no port can be opened</summary>
    class function Open(const AUdp: INetUdp; const ACVars: IQ3CVarSystem;
      const APrint: IQ3HostConsole): INetDatagramSocket; static;
    /// <summary>
    ///   The IPv6 socket of the same server: every address of the machine ("::") on the port that IPv4 found
    ///   (net_port, which Open has set). Nil, with a line on the console, when the machine cannot open it: the
    ///   server goes on with IPv4 only. The variables net_ip6 and net_port6 of ioquake3 are not made (no source)
    /// </summary>
    class function Open6(const AUdp: INetUdp6; const ACVars: IQ3CVarSystem;
      const APrint: IQ3HostConsole): INetDatagramSocket6; static;
  end;

implementation

uses
  DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Transport.Types,
  DelphiDoom.Quake3.Types;

resourcestring
  SNoIpv6 = 'Quake3Server: no IPv6 socket on UDP port %d: %s';
  SListening6 = 'Quake3Server: listening on IPv6 UDP port %d';
  SBadAddress = 'net_ip "%s" is not an address';
  SNoPort = 'Couldn''t open a UDP port from %d: %s';
  SListening = 'Quake3Server: listening on UDP port %d';

class function TQ3NetListener.Open(const AUdp: INetUdp; const ACVars: IQ3CVarSystem;
  const APrint: IQ3HostConsole): INetDatagramSocket;
var
  LAddress: TNetDatagramAddress;
  LHost, LError: string;
  LPort, LIndex: Integer;
begin
  Result := nil;
  ACVars.Get('net_ip', 'localhost', 0);
  ACVars.Get('net_port', AnsiString(IntToStr(PORT_SERVER)), 0);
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
  LPort: Integer;
  LAddress: TNetDatagramAddress6;
begin
  Result := nil;
  LPort := ACVars.VariableIntegerValue('net_port');
  LAddress := TNetDatagramAddress6.AnyHost(Word(LPort));
  // a server kept on 127.x.x.x by net_ip is not opened to the network on IPv6 either (found with real sockets: the
  // IPv6 socket was on "::" while the IPv4 one was on the loopback only)
  if string(ACVars.VariableString('net_ip')).StartsWith('127.') then
    LAddress := TNetDatagramAddress6.Loopback(Word(LPort));
  try
    Result := AUdp.Open(LAddress);
    APrint.Print(AnsiString(Format(SListening6, [Result.LocalPort]) + #10));
  except
    on E: ENetException do
    begin
      Result := nil;
      APrint.Print(AnsiString(Format(SNoIpv6, [LPort, E.Message]) + #10));
    end;
  end;
end;

end.
