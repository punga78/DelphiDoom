{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the address of the server of "connect"      }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): NET_StringToAdr }
{  of net_chan.c. Copyright (C) 1999-2005 Id Software, Inc. This unit is       }
{  derived from the Quake III Arena source code and is therefore available     }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Net.ServerNameResolver;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Intf, DelphiDoom.Net.Q3.AddressEx.Types;

type
  /// <summary>
  ///   "address[:port]" of "connect" on the networks given to it. An IPv6 number ("::1", "[fe80::2%7]:27960") is
  ///   read here and needs the IPv6 network. A name is asked to the IPv4 network first and to the IPv6 one only when
  ///   IPv4 has no address for it: 1.32 has no IPv6 and keeps its behaviour. ioquake3 chooses with net_enabled; its
  ///   source is not in the repository, so this preference is a choice of this port
  /// </summary>
  TQ3ServerNameResolver = class
  strict private
    const
      PORT_SERVER = 27960;
    var
      FUdp: INetUdp;
      FUdp6: INetUdp6;
    function TryIp6Name(const AHost: string; APort: Word; var AAddress: TQ3NetAddressEx): Boolean;
  public
    /// <summary>AUdp6 may be nil (no IPv6); EArgumentNilException without AUdp</summary>
    constructor Create(const AUdp: INetUdp; const AUdp6: INetUdp6);
    /// <summary>False (and NA_BAD) when there is no address that this program can reach; default port 27960</summary>
    function TryResolve(const AServerName: string; out AAddress: TQ3NetAddressEx): Boolean;
  end;

implementation

uses
  DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Q3Host.NetAddressEx;

constructor TQ3ServerNameResolver.Create(const AUdp: INetUdp; const AUdp6: INetUdp6);
begin
  inherited Create;
  if not Assigned(AUdp) then
    raise EArgumentNilException.Create('AUdp');
  FUdp := AUdp;
  FUdp6 := AUdp6;
end;

function TQ3ServerNameResolver.TryResolve(const AServerName: string; out AAddress: TQ3NetAddressEx): Boolean;
var
  LHost: string;
  LColon, LPort: Integer;
  LAddress: TNetDatagramAddress;
begin
  AAddress := TQ3NetAddressesEx.OfType(naxBad);
  // an IPv6 number is never a name to ask about
  if TQ3NetAddressesEx.IsIpv6Text(AnsiString(AServerName)) then
  begin
    Result := Assigned(FUdp6) and TQ3NetAddressesEx.TryParse(AnsiString(AServerName), AAddress);
    Exit;
  end;
  LHost := AServerName;
  LPort := PORT_SERVER;
  LColon := Pos(':', AServerName);
  if LColon > 0 then
  begin
    LHost := Copy(AServerName, 1, LColon - 1);
    LPort := StrToIntDef(Copy(AServerName, LColon + 1, MaxInt), PORT_SERVER);
  end;
  // the C cuts the number to 16 bits and reaches another port: here it is no address
  if (LPort < 0) or (LPort > High(Word)) then
    Exit(False);
  if not FUdp.Resolve(LHost, LAddress) then
    Exit(TryIp6Name(LHost, Word(LPort), AAddress));
  AAddress.AddressType := Ord(naxIp);
  Move(LAddress.Ip[0], AAddress.Ip[0], SizeOf(AAddress.Ip));
  AAddress.Port := Word(LPort);
  Result := True;
end;

function TQ3ServerNameResolver.TryIp6Name(const AHost: string; APort: Word; var AAddress: TQ3NetAddressEx): Boolean;
var
  LAddress: TNetDatagramAddress6;
begin
  Result := Assigned(FUdp6) and FUdp6.Resolve(AHost, LAddress);
  if not Result then
    Exit;
  AAddress.AddressType := Ord(naxIp6);
  Move(LAddress.Ip[0], AAddress.Ip6[0], SizeOf(AAddress.Ip6));
  AAddress.ScopeId := LAddress.ScopeId;
  AAddress.Port := APort;
end;

end.
