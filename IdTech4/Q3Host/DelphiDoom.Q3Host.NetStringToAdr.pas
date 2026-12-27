{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - NET_StringToAdr of ioquake3            }
{                                                                              }
{  Port of NET_StringToAdr (code/qcommon/net_chan.c) of ioquake3: "localhost", }
{  the port after the name or after "[address]", the answer 0, 1 or 2. Based   }
{  on the ioquake3 source code (https://ioquake3.org), itself based on the     }
{  Quake III Arena GPL Source Code. Copyright (C) 1999-2005 Id Software, Inc.  }
{  and the ioquake3 contributors. This unit is derived from that source and    }
{  is therefore available under the GNU General Public License, version 2 or   }
{  (at your option) any later version.                                         }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Q3Host.NetStringToAdr;
{$I DelphiDoom.Q3Host.inc}

// Overflow and range checks are off: the port is atoi cast to a short, as the C does.

interface

uses
  DelphiDoom.Net.Q3.AddressEx.Types;

type
  /// <summary>
  ///   Sys_StringToAdr: the address of a host (the name without its port) in one family (naxIp, naxIp6 or naxUnspec,
  ///   which lets the resolver choose); False when it has none. The port of AAddress is not read
  /// </summary>
  TQ3SystemAddressResolve = reference to function(const AHost: AnsiString; AFamily: TQ3NetAddressExType;
    out AAddress: TQ3NetAddressEx): Boolean;

  /// <summary>NET_StringToAdr of ioquake3 on the resolver of the system that the caller gives</summary>
  TQ3NetStringToAdr = class sealed
  public
    const
      /// <summary>PORT_SERVER: the port of an address written without one</summary>
      PORT_SERVER = 27960;
      /// <summary>The address was not found (AAddress is NA_BAD)</summary>
      NOT_FOUND = 0;
      /// <summary>The address was found and the text had a port</summary>
      FOUND_WITH_PORT = 1;
      /// <summary>The address was found and the text had no port: the port is PORT_SERVER</summary>
      FOUND_WITHOUT_PORT = 2;
    /// <summary>
    ///   NET_StringToAdr( AText, AAddress, AFamily ): "localhost" is the loopback (1, as if a port was given); a text
    ///   that starts with '[' or has more than one ':' is IPv6 ("[address]:port", "[address]", bare); otherwise the
    ///   port follows the first ':'. The port is atoi cast to a short; AAddress.Port is in the order of the host
    /// </summary>
    class function Resolve(const AText: AnsiString; AFamily: TQ3NetAddressExType;
      const ASystem: TQ3SystemAddressResolve; out AAddress: TQ3NetAddressEx): Integer; static;
    /// <summary>atoi of the C: blanks, a sign and the digits at the start; 0 when there are none</summary>
    class function CAtoi(const AText: AnsiString): Integer; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Q3Host.NetAddressEx;

const
  // sizeof( base ) - 1: Q_strncpyz( base, s, MAX_STRING_CHARS )
  BASE_LENGTH = 1023;

// strchr: the first position of the byte, 0 when it is not there
function CharPos(AChar: AnsiChar; const AText: AnsiString): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 1 to Length(AText) do
    if AText[LIndex] = AChar then
      Exit(LIndex);
  Result := 0;
end;

class function TQ3NetStringToAdr.CAtoi(const AText: AnsiString): Integer;
var
  LIndex, LSign: Integer;
begin
  Result := 0;
  LIndex := 1;
  while (LIndex <= Length(AText)) and (AText[LIndex] in [' ', #9, #10, #11, #12, #13]) do
    Inc(LIndex);
  LSign := 1;
  if (LIndex <= Length(AText)) and (AText[LIndex] in ['-', '+']) then
  begin
    if AText[LIndex] = '-' then
      LSign := -1;
    Inc(LIndex);
  end;
  while (LIndex <= Length(AText)) and (AText[LIndex] in ['0'..'9']) do
  begin
    Result := Result * 10 + (Ord(AText[LIndex]) - Ord('0'));
    Inc(LIndex);
  end;
  Result := Result * LSign;
end;

class function TQ3NetStringToAdr.Resolve(const AText: AnsiString; AFamily: TQ3NetAddressExType;
  const ASystem: TQ3SystemAddressResolve; out AAddress: TQ3NetAddressEx): Integer;
var
  LBase, LHost, LPort: AnsiString;
  LHasPort: Boolean;
  LBracket, LColon, LColons, LIndex: Integer;
begin
  AAddress := TQ3NetAddressesEx.OfType(naxBad);
  if AText = 'localhost' then
  begin
    // as NA_LOOPBACK doesn't require ports report port was given
    AAddress := TQ3NetAddressesEx.OfType(naxLoopback);
    Exit(FOUND_WITH_PORT);
  end;
  // a NUL in the text ends the string of the C
  LIndex := CharPos(#0, AText);
  if LIndex > 0 then
    LBase := Copy(AText, 1, LIndex - 1)
  else
    LBase := AText;
  LBase := Copy(LBase, 1, BASE_LENGTH);
  LHasPort := False;
  LPort := '';
  LColons := 0;
  for LIndex := 1 to Length(LBase) do
    if LBase[LIndex] = ':' then
      Inc(LColons);
  if ((LBase <> '') and (LBase[1] = '[')) or (LColons > 1) then
  begin
    // This is an ipv6 address, handle it specially.
    LHost := LBase;
    LBracket := CharPos(']', LBase);
    if LBracket > 0 then
    begin
      LHost := Copy(LBase, 1, LBracket - 1);
      if (LBracket < Length(LBase)) and (LBase[LBracket + 1] = ':') then
      begin
        LHasPort := True;
        LPort := Copy(LBase, LBracket + 2, MaxInt);
      end;
    end;
    if (LHost <> '') and (LHost[1] = '[') then
      Delete(LHost, 1, 1);
  end
  else
  begin
    // look for a port number
    LHost := LBase;
    LColon := CharPos(':', LBase);
    if LColon > 0 then
    begin
      LHasPort := True;
      LPort := Copy(LBase, LColon + 1, MaxInt);
      LHost := Copy(LBase, 1, LColon - 1);
    end;
  end;
  if not ASystem(LHost, AFamily, AAddress) then
  begin
    AAddress := TQ3NetAddressesEx.OfType(naxBad);
    Exit(NOT_FOUND);
  end;
  if LHasPort then
  begin
    AAddress.Port := Word(SmallInt(CAtoi(LPort)));
    Result := FOUND_WITH_PORT;
  end
  else
  begin
    AAddress.Port := PORT_SERVER;
    Result := FOUND_WITHOUT_PORT;
  end;
end;

end.
