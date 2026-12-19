{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the answer of a master to              }
{  getserversExt                                                               }
{                                                                              }
{  Format of the dpmaster protocol and of ioquake3 (getserversExtResponse):    }
{  each record is '\' and 4 bytes of IPv4, or '/' and 16 bytes of IPv6, then   }
{  the port in two bytes, big endian; the list ends with "\EOT\0\0\0". There   }
{  is no source of ioquake3 in the repository: written from the documented     }
{  format and tested on bytes made by hand, with no answer of the C.           }
{  The structure of the loop is that of CL_ServersResponsePacket of Quake III  }
{  1.32 (Copyright (C) 1999-2005 Id Software, Inc.), GNU GPL version 2 or      }
{  later.                                                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.MasterExtResponse;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.MasterExt.Types;

type
  /// <summary>Reads a getserversExtResponse datagram</summary>
  TQ3MasterExtResponse = class sealed
  public
    const
      /// <summary>The most servers a datagram gives (MAX_SERVERSPERPACKET)</summary>
      MAX_SERVERS_PER_PACKET = 256;
      /// <summary>The word that starts the datagram, after the four 0xFF</summary>
      RESPONSE = 'getserversExtResponse';
    /// <summary>
    ///   True when the datagram (with its four 0xFF) starts with getserversExtResponse (a prefix, as the C compares
    ///   with Q_strncmp: the records follow the word)
    /// </summary>
    class function Matches(const AData: TBytes): Boolean; static;
    /// <summary>
    ///   The records, from the first '\' or '/' of the datagram: a record that is cut or not followed by a separator
    ///   ends the list and is not counted; so does "\EOT"
    /// </summary>
    class function Parse(const AData: TBytes): TArray<TQ3ExtServerAddress>; static;
  end;

implementation

class function TQ3MasterExtResponse.Matches(const AData: TBytes): Boolean;
var
  LIndex: Integer;
begin
  Result := Length(AData) >= 4 + Length(RESPONSE);
  if not Result then
    Exit;
  for LIndex := 0 to 3 do
    Result := Result and (AData[LIndex] = $FF);
  for LIndex := 1 to Length(RESPONSE) do
    Result := Result and (AData[3 + LIndex] = Ord(RESPONSE[LIndex]));
end;

class function TQ3MasterExtResponse.Parse(const AData: TBytes): TArray<TQ3ExtServerAddress>;
var
  LPointer, LEnd, LCount, LIndex, LSize: Integer;
  LAddress: TQ3ExtServerAddress;
begin
  SetLength(Result, MAX_SERVERS_PER_PACKET);
  LCount := 0;
  LEnd := Length(AData);
  LPointer := 0;
  // advance to initial token
  while (LPointer < LEnd) and (AData[LPointer] <> Ord('\')) and (AData[LPointer] <> Ord('/')) do
    Inc(LPointer);
  while LPointer + 1 < LEnd do
  begin
    LAddress := Default(TQ3ExtServerAddress);
    if AData[LPointer] = Ord('\') then
    begin
      LAddress.Family := sfIp;
      LSize := SizeOf(LAddress.Ip);
    end
    else if AData[LPointer] = Ord('/') then
    begin
      LAddress.Family := sfIp6;
      LSize := SizeOf(LAddress.Ip6);
    end
    else
      // syntax error
      Break;
    Inc(LPointer);
    // the address, the port and the separator that follows
    if LEnd - LPointer < LSize + 2 + 1 then
      Break;
    for LIndex := 0 to LSize - 1 do
      if LAddress.Family = sfIp then
        LAddress.Ip[LIndex] := AData[LPointer + LIndex]
      else
        LAddress.Ip6[LIndex] := AData[LPointer + LIndex];
    Inc(LPointer, LSize);
    LAddress.Port := (Word(AData[LPointer]) shl 8) or AData[LPointer + 1];
    Inc(LPointer, 2);
    // syntax check
    if (AData[LPointer] <> Ord('\')) and (AData[LPointer] <> Ord('/')) then
      Break;
    Result[LCount] := LAddress;
    Inc(LCount);
    if LCount >= MAX_SERVERS_PER_PACKET then
      Break;
  end;
  SetLength(Result, LCount);
end;

end.
