{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the names of the master servers             }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): NET_StringToAdr }
{  of net_chan.c. Copyright (C) 1999-2005 Id Software, Inc. This unit is       }
{  derived from the Quake III Arena source code and is therefore available     }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Net.MasterResolver;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.MasterHeartbeat.Intf;

type
  /// <summary>
  ///   NET_StringToAdr of the heartbeat over the network of the program (INetUdp.Resolve, IPv4 only): "localhost" is
  ///   the loopback address, "name:port" keeps its port (27960 when there is none) and an address that comes out as
  ///   255.255.255.255 is not an address. An IPv6 number is not asked at all (the IPv6 resolver reads it). The program
  ///   gives it to the server only when it listens on the network (-listen)
  /// </summary>
  TQ3UdpMasterResolver = class(TInterfacedObject, IQ3MasterResolver)
  strict private
    const
      PORT_SERVER = 27960;
    var
      FUdp: INetUdp;
  public
    /// <summary>EArgumentNilException when the network is missing</summary>
    constructor Create(const AUdp: INetUdp);
    /// <inheritdoc/>
    function Resolve(const AName: AnsiString; out AAddress: TQ3NetAddress): Boolean;
  end;

implementation

uses
  DelphiDoom.Net.Datagram.Types, DelphiDoom.Q3Host.NetAddressEx;

{ TQ3UdpMasterResolver }

constructor TQ3UdpMasterResolver.Create(const AUdp: INetUdp);
begin
  inherited Create;
  if not Assigned(AUdp) then
    raise EArgumentNilException.Create('AUdp');
  FUdp := AUdp;
end;

function TQ3UdpMasterResolver.Resolve(const AName: AnsiString; out AAddress: TQ3NetAddress): Boolean;
var
  LHost: string;
  LColon, LIndex, LPort: Integer;
  LResolved: TNetDatagramAddress;
begin
  AAddress := Default(TQ3NetAddress);
  if AName = 'localhost' then
  begin
    AAddress.AddressType := Ord(natLoopback);
    Exit(True);
  end;
  // an IPv6 number is not "name:port": asking the name server for its first group would be nonsense
  if TQ3NetAddressesEx.IsIpv6Text(AName) then
    Exit(False);
  // look for a port number
  LHost := string(AName);
  LPort := PORT_SERVER;
  LColon := Pos(':', LHost);
  if LColon > 0 then
  begin
    // atoi: the digits at the start, 0 when there are none; (short) cast of the C
    LPort := StrToIntDef(Copy(LHost, LColon + 1, MaxInt), 0);
    LHost := Copy(LHost, 1, LColon - 1);
  end;
  if not FUdp.Resolve(LHost, LResolved) then
    Exit(False);
  // inet_addr returns this if out of range
  if (LResolved.Ip[0] = 255) and (LResolved.Ip[1] = 255) and (LResolved.Ip[2] = 255) and (LResolved.Ip[3] = 255) then
    Exit(False);
  AAddress.AddressType := Ord(natIp);
  for LIndex := 0 to 3 do
    AAddress.Ip[LIndex] := LResolved.Ip[LIndex];
  AAddress.Port := Swap(Word(LPort and $FFFF));
  Result := True;
end;

end.
