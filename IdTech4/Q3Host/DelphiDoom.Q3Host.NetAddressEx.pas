{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the network addresses with IPv6        }
{                                                                              }
{  The functions of net_chan.c (NET_CompareAdr, NET_CompareBaseAdr,            }
{  NET_AdrToString, NET_StringToAdr) for the IPv4 and IPv6 address of          }
{  ioquake3. Copyright (C) 1999-2005 Id Software, Inc. for the 1.32 parts, which }
{  keep their behaviour (UiNetAddress); the IPv6 parts are written from the    }
{  description of ioquake3: its source is not in the repository.               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.NetAddressEx;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Q3Host.UiNetAddress, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.AddressEx.Types;

type
  /// <summary>
  ///   NET_StringToAdr and its friends on <c>TQ3NetAddressEx</c>. Names are not resolved (as in
  ///   <c>TQ3NetAddresses</c>): "localhost", four decimal numbers with an optional ":port", and an IPv6 number
  ///   (bare, or "[address]" and "[address]:port", a numeric "%scope" allowed) make an address
  /// </summary>
  TQ3NetAddressesEx = class sealed
  public
    const
      PORT_SERVER = 27960;
    /// <summary>True for a text written as an IPv6 number: two or more ':' or a leading '['</summary>
    class function IsIpv6Text(const AText: AnsiString): Boolean; static;
    /// <summary>NET_StringToAdr: False (and NA_BAD) when the text is no address; default port PORT_SERVER</summary>
    class function TryParse(const AText: AnsiString; out AAddress: TQ3NetAddressEx): Boolean; static;
    /// <summary>
    ///   NET_AdrToString: "loopback", "bot", "a.b.c.d:port", "[ipv6]:port" ("[ipv6%scope]:port"); "broadcast" and
    ///   "bad" for the others
    /// </summary>
    class function ToText(const AAddress: TQ3NetAddressEx): AnsiString; static;
    /// <summary>NET_BaseAdrToString: the same without the port</summary>
    class function BaseToText(const AAddress: TQ3NetAddressEx): AnsiString; static;
    /// <summary>
    ///   NET_CompareAdr: the same type and the same address and port (the scope too for IPv6); loopback is always
    ///   equal; the other types (bad, bot, broadcast, multicast) never are
    /// </summary>
    class function Same(const AAddress, AOther: TQ3NetAddressEx): Boolean; static;
    /// <summary>NET_CompareBaseAdr: as <c>Same</c> without the port</summary>
    class function SameBase(const AAddress, AOther: TQ3NetAddressEx): Boolean; static;
    /// <summary>The address of 1.32 as an address with IPv6; False (and NA_BAD) for an IPX one</summary>
    class function FromLegacy(const ALegacy: TQ3NetAddress; out AAddress: TQ3NetAddressEx): Boolean; static;
    /// <summary>The address as one of 1.32; False (and NA_BAD) for IPv6, multicast and unspecified</summary>
    class function TryToLegacy(const AAddress: TQ3NetAddressEx; out ALegacy: TQ3NetAddress): Boolean; static;
    /// <summary>An address of the type, with every byte 0</summary>
    class function OfType(AType: TQ3NetAddressExType): TQ3NetAddressEx; static;
    /// <summary>The type of the address (naxBad for a value that is not one)</summary>
    class function TypeOf(const AAddress: TQ3NetAddressEx): TQ3NetAddressExType; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Ip6.Text;

class function TQ3NetAddressesEx.OfType(AType: TQ3NetAddressExType): TQ3NetAddressEx;
begin
  Result := Default(TQ3NetAddressEx);
  Result.AddressType := Ord(AType);
end;

class function TQ3NetAddressesEx.TypeOf(const AAddress: TQ3NetAddressEx): TQ3NetAddressExType;
begin
  if (AAddress.AddressType >= Ord(Low(TQ3NetAddressExType))) and
    (AAddress.AddressType <= Ord(High(TQ3NetAddressExType))) then
    Result := TQ3NetAddressExType(AAddress.AddressType)
  else
    Result := naxBad;
end;

class function TQ3NetAddressesEx.IsIpv6Text(const AText: AnsiString): Boolean;
var
  LColons, LIndex: Integer;
begin
  LColons := 0;
  for LIndex := 1 to Length(AText) do
    if AText[LIndex] = ':' then
      Inc(LColons);
  Result := (LColons >= 2) or ((AText <> '') and (AText[1] = '['));
end;

class function TQ3NetAddressesEx.TryParse(const AText: AnsiString; out AAddress: TQ3NetAddressEx): Boolean;
var
  LV6: TNetDatagramAddress6;
  LHasPort: Boolean;
  LLegacy: DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress;
begin
  AAddress := OfType(naxBad);
  if IsIpv6Text(AText) then
  begin
    Result := TNetIp6Text.TryParseEndpoint(string(AText), LV6, LHasPort);
    if not Result then
      Exit;
    AAddress.AddressType := Ord(naxIp6);
    Move(LV6.Ip[0], AAddress.Ip6[0], SizeOf(AAddress.Ip6));
    AAddress.ScopeId := LV6.ScopeId;
    if LHasPort then
      AAddress.Port := LV6.Port
    else
      AAddress.Port := PORT_SERVER;
    Exit;
  end;
  // the 1.32 parser keeps its behaviour for localhost and IPv4
  Result := TQ3NetAddresses.Parse(AText, LLegacy);
  if not Result then
    Exit;
  case LLegacy.AddressType of
    NaLoopback:
      AAddress.AddressType := Ord(naxLoopback);
    NaIp:
      begin
        AAddress.AddressType := Ord(naxIp);
        Move(LLegacy.Ip[0], AAddress.Ip[0], SizeOf(AAddress.Ip));
        AAddress.Port := LLegacy.Port;
      end;
  else
    Result := False;
  end;
end;

class function TQ3NetAddressesEx.BaseToText(const AAddress: TQ3NetAddressEx): AnsiString;
var
  LIp: TNetIp6Bytes;
begin
  case TypeOf(AAddress) of
    naxLoopback:
      Result := 'loopback';
    naxBot:
      Result := 'bot';
    naxBroadcast:
      Result := 'broadcast';
    naxIp:
      Result := AnsiString(Format('%d.%d.%d.%d', [AAddress.Ip[0], AAddress.Ip[1], AAddress.Ip[2], AAddress.Ip[3]]));
    naxIp6, naxMulticast6:
      begin
        Move(AAddress.Ip6[0], LIp[0], SizeOf(LIp));
        Result := AnsiString(TNetIp6Text.Format(LIp));
        if AAddress.ScopeId <> 0 then
          Result := Result + AnsiString('%' + UIntToStr(AAddress.ScopeId));
      end;
  else
    Result := 'bad';
  end;
end;

class function TQ3NetAddressesEx.ToText(const AAddress: TQ3NetAddressEx): AnsiString;
begin
  case TypeOf(AAddress) of
    naxIp:
      Result := BaseToText(AAddress) + AnsiString(Format(':%d', [AAddress.Port]));
    naxIp6, naxMulticast6:
      Result := '[' + BaseToText(AAddress) + AnsiString(Format(']:%d', [AAddress.Port]));
  else
    Result := BaseToText(AAddress);
  end;
end;

class function TQ3NetAddressesEx.SameBase(const AAddress, AOther: TQ3NetAddressEx): Boolean;
begin
  if AAddress.AddressType <> AOther.AddressType then
    Exit(False);
  case TypeOf(AAddress) of
    naxLoopback:
      Result := True;
    naxIp:
      Result := CompareMem(@AAddress.Ip[0], @AOther.Ip[0], SizeOf(AAddress.Ip));
    naxIp6:
      Result := CompareMem(@AAddress.Ip6[0], @AOther.Ip6[0], SizeOf(AAddress.Ip6)) and
        (AAddress.ScopeId = AOther.ScopeId);
  else
    Result := False;
  end;
end;

class function TQ3NetAddressesEx.Same(const AAddress, AOther: TQ3NetAddressEx): Boolean;
begin
  Result := SameBase(AAddress, AOther);
  if Result and (TypeOf(AAddress) in [naxIp, naxIp6]) then
    Result := AAddress.Port = AOther.Port;
end;

class function TQ3NetAddressesEx.FromLegacy(const ALegacy: TQ3NetAddress; out AAddress: TQ3NetAddressEx): Boolean;
begin
  AAddress := OfType(naxBad);
  Result := True;
  case ALegacy.AddressType of
    Ord(natBot):
      AAddress.AddressType := Ord(naxBot);
    Ord(natBad):
      ;
    Ord(natLoopback):
      AAddress.AddressType := Ord(naxLoopback);
    Ord(natBroadcast):
      AAddress.AddressType := Ord(naxBroadcast);
    Ord(natIp):
      AAddress.AddressType := Ord(naxIp);
  else
    Exit(False);
  end;
  Move(ALegacy.Ip[0], AAddress.Ip[0], SizeOf(AAddress.Ip));
  AAddress.Port := ALegacy.Port;
end;

class function TQ3NetAddressesEx.TryToLegacy(const AAddress: TQ3NetAddressEx; out ALegacy: TQ3NetAddress): Boolean;
begin
  ALegacy := Default(TQ3NetAddress);
  ALegacy.AddressType := Ord(natBad);
  Result := True;
  case TypeOf(AAddress) of
    naxBot:
      ALegacy.AddressType := Ord(natBot);
    naxBad:
      ;
    naxLoopback:
      ALegacy.AddressType := Ord(natLoopback);
    naxBroadcast:
      ALegacy.AddressType := Ord(natBroadcast);
    naxIp:
      ALegacy.AddressType := Ord(natIp);
  else
    Exit(False);
  end;
  Move(AAddress.Ip[0], ALegacy.Ip[0], SizeOf(ALegacy.Ip));
  ALegacy.Port := AAddress.Port;
end;

end.
