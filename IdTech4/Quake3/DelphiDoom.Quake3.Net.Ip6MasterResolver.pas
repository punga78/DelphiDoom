{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the IPv6 address of a master                }
{                                                                              }
{  NET_StringToAdr of ioquake3 for the name of a master, on the IPv6 network   }
{  of the program (written from its description: no source of ioquake3 in the  }
{  repository).                                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Net.Ip6MasterResolver;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram6.Intf, DelphiDoom.Q3Host.MasterAddress.Types;

type
  /// <summary>Makes the IPv6 resolver of masters that "globalservers" and the heartbeat ask for</summary>
  TQ3Ip6MasterResolver = class sealed
  public
    /// <summary>
    ///   A function that gives the IPv6 address of a name or of a number in the text form of IPv6 on AUdp6 (port 0),
    ///   and False for a name that has no IPv6 address: the master is then IPv4 and goes the way of 1.32. A port
    ///   written in the name ("name:27950", "[::1]:27950") is not asked to the resolver: the callers set their own
    /// </summary>
    class function Make(const AUdp6: INetUdp6): TQ3MasterAddressResolve; static;
  end;

implementation

uses
  DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Q3Host.NetAddressEx;

// the name without the port that the name of a master may carry
function HostOfName(const AName: AnsiString): string;
var
  LParsed: TQ3NetAddressEx;
  LColon: Integer;
begin
  Result := string(AName);
  if TQ3NetAddressesEx.IsIpv6Text(AName) then
  begin
    if TQ3NetAddressesEx.TryParse(AName, LParsed) then
      Result := string(TQ3NetAddressesEx.BaseToText(LParsed));
    Exit;
  end;
  LColon := Pos(':', Result);
  if LColon > 0 then
    Result := Copy(Result, 1, LColon - 1);
end;

class function TQ3Ip6MasterResolver.Make(const AUdp6: INetUdp6): TQ3MasterAddressResolve;
begin
  if not Assigned(AUdp6) then
    raise EArgumentNilException.Create('AUdp6');
  Result :=
    function(const AName: AnsiString; out AAddress: TQ3NetAddressEx): Boolean
    var
      LResolved: TNetDatagramAddress6;
    begin
      AAddress := TQ3NetAddressesEx.OfType(naxBad);
      Result := AUdp6.Resolve(HostOfName(AName), LResolved);
      if not Result then
        Exit;
      AAddress.AddressType := Ord(naxIp6);
      Move(LResolved.Ip[0], AAddress.Ip6[0], SizeOf(AAddress.Ip6));
      AAddress.ScopeId := LResolved.ScopeId;
      AAddress.Port := LResolved.Port;
    end;
end;

end.
