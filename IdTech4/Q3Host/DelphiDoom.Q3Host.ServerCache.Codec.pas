{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the bytes of servercache.dat           }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  LAN_LoadCachedServers and LAN_SaveServersToCache of cl_ui.c, serverInfo_t   }
{  of client.h and netadr_t of qcommon.h. Copyright (C) 1999-2005 Id Software, }
{  Inc. This unit is derived from the Quake III Arena source code and is       }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ServerCache.Codec;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.UiLanServers.Types;

type
  /// <summary>
  ///   servercache.dat as 1.32 writes it on a 32 bit machine: the three counts, the size of the three arrays, then
  ///   globalServers, mplayerServers and favoriteServers as they are in memory (152 bytes a server, the port big
  ///   endian). Differences from the C: a file cut short is refused as a whole, and a count out of the list is
  ///   brought inside it (-1, "no answer of the master yet", stays). The records of 1.32 have no room for IPv6: the
  ///   IPv6 servers (not in 1.32) are left out of the file and of its counts
  /// </summary>
  TQ3ServerCacheCodec = class sealed
  strict private
    class procedure PutText(var AData: array of Byte; const AText: AnsiString); static;
    class function GetText(const AData: array of Byte): AnsiString; static;
    class procedure PutList(var AData: TBytes; var AOffset: Integer; const AList: TArray<TQ3LanServer>;
      ACapacity: Integer); static;
    class function GetList(const AData: TBytes; var AOffset: Integer; ACapacity: Integer): TArray<TQ3LanServer>; static;
    class function Bounded(ACount, ACapacity: Integer): Integer; static;
    class function WithoutIpv6(const AList: TArray<TQ3LanServer>; var ACount: Integer): TArray<TQ3LanServer>; static;
  public
    /// <summary>The bytes of the file; a list shorter than its capacity is filled with empty servers</summary>
    class function Encode(const AContent: TQ3ServerCacheContent): TBytes; static;
    /// <summary>False when the bytes are not a whole cache of these lists</summary>
    class function TryDecode(const AData: TBytes; out AContent: TQ3ServerCacheContent): Boolean; static;
  end;

implementation

uses
  DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.UiNetAddress;

type
  // serverInfo_t with its netadr_t, as the compiler of the C lays it out: no pointer, the same at 32 and 64 bit
  TQ3CachedServer = packed record
    AddressType: Integer;
    Ip: array[0..3] of Byte;
    Ipx: array[0..9] of Byte;
    Port: Word;
    HostName: array[0..31] of Byte;
    MapName: array[0..31] of Byte;
    Game: array[0..31] of Byte;
    NetType: Integer;
    GameType: Integer;
    Clients: Integer;
    MaxClients: Integer;
    MinPing: Integer;
    MaxPing: Integer;
    Ping: Integer;
    Visible: Integer;
    PunkBuster: Integer;
  end;

  TQ3CacheHeader = packed record
    GlobalCount: Integer;
    MPlayerCount: Integer;
    FavoriteCount: Integer;
    Size: Integer;
  end;

const
  LISTS_SIZE = (Q3_MAX_GLOBAL_SERVERS + 2 * Q3_MAX_OTHER_SERVERS) * SizeOf(TQ3CachedServer);

class procedure TQ3ServerCacheCodec.PutText(var AData: array of Byte; const AText: AnsiString);
var
  LLength: Integer;
begin
  // Q_strncpyz: at most 31 characters, the rest of the array is zero
  LLength := Length(AText);
  if LLength > High(AData) then
    LLength := High(AData);
  if LLength > 0 then
    Move(AText[1], AData[0], LLength);
end;

class function TQ3ServerCacheCodec.GetText(const AData: array of Byte): AnsiString;
var
  LLength: Integer;
begin
  LLength := 0;
  while (LLength < High(AData)) and (AData[LLength] <> 0) do
    Inc(LLength);
  SetString(Result, PAnsiChar(@AData[0]), LLength);
end;

class procedure TQ3ServerCacheCodec.PutList(var AData: TBytes; var AOffset: Integer;
  const AList: TArray<TQ3LanServer>; ACapacity: Integer);
var
  LIndex: Integer;
  LRecord: TQ3CachedServer;
  LServer: TQ3LanServer;
begin
  for LIndex := 0 to ACapacity - 1 do
  begin
    LRecord := Default(TQ3CachedServer);
    if LIndex < Length(AList) then
    begin
      LServer := AList[LIndex];
      LRecord.AddressType := Ord(LServer.Address.AddressType);
      Move(LServer.Address.Ip[0], LRecord.Ip[0], SizeOf(LRecord.Ip));
      Move(LServer.Address.Ipx[0], LRecord.Ipx[0], SizeOf(LRecord.Ipx));
      LRecord.Port := Swap(LServer.Address.Port);
      PutText(LRecord.HostName, LServer.HostName);
      PutText(LRecord.MapName, LServer.MapName);
      PutText(LRecord.Game, LServer.Game);
      LRecord.NetType := LServer.NetType;
      LRecord.GameType := LServer.GameType;
      LRecord.Clients := LServer.Clients;
      LRecord.MaxClients := LServer.MaxClients;
      LRecord.MinPing := LServer.MinPing;
      LRecord.MaxPing := LServer.MaxPing;
      LRecord.Ping := LServer.Ping;
      LRecord.Visible := Ord(LServer.Visible);
      LRecord.PunkBuster := LServer.PunkBuster;
    end;
    Move(LRecord, AData[AOffset], SizeOf(LRecord));
    Inc(AOffset, SizeOf(LRecord));
  end;
end;

class function TQ3ServerCacheCodec.GetList(const AData: TBytes; var AOffset: Integer;
  ACapacity: Integer): TArray<TQ3LanServer>;
var
  LIndex: Integer;
  LRecord: TQ3CachedServer;
begin
  SetLength(Result, ACapacity);
  for LIndex := 0 to ACapacity - 1 do
  begin
    Move(AData[AOffset], LRecord, SizeOf(LRecord));
    Inc(AOffset, SizeOf(LRecord));
    // NaIp6 and after are not types of the file: a record has no address for them
    if (LRecord.AddressType < Ord(Low(TQ3NetAddressType))) or (LRecord.AddressType >= Ord(NaIp6)) then
      Result[LIndex].Address.AddressType := NaBad
    else
      Result[LIndex].Address.AddressType := TQ3NetAddressType(LRecord.AddressType);
    Move(LRecord.Ip[0], Result[LIndex].Address.Ip[0], SizeOf(LRecord.Ip));
    Move(LRecord.Ipx[0], Result[LIndex].Address.Ipx[0], SizeOf(LRecord.Ipx));
    Result[LIndex].Address.Port := Swap(LRecord.Port);
    Result[LIndex].HostName := GetText(LRecord.HostName);
    Result[LIndex].MapName := GetText(LRecord.MapName);
    Result[LIndex].Game := GetText(LRecord.Game);
    Result[LIndex].NetType := LRecord.NetType;
    Result[LIndex].GameType := LRecord.GameType;
    Result[LIndex].Clients := LRecord.Clients;
    Result[LIndex].MaxClients := LRecord.MaxClients;
    Result[LIndex].MinPing := LRecord.MinPing;
    Result[LIndex].MaxPing := LRecord.MaxPing;
    Result[LIndex].Ping := LRecord.Ping;
    Result[LIndex].Visible := LRecord.Visible <> 0;
    Result[LIndex].PunkBuster := LRecord.PunkBuster;
  end;
end;

// the used servers that are IPv6 leave the list and the ones after them move up
class function TQ3ServerCacheCodec.WithoutIpv6(const AList: TArray<TQ3LanServer>;
  var ACount: Integer): TArray<TQ3LanServer>;
var
  LIndex, LKept, LDropped: Integer;
begin
  SetLength(Result, Length(AList));
  LKept := 0;
  LDropped := 0;
  for LIndex := 0 to High(AList) do
    if AList[LIndex].Address.AddressType <> NaIp6 then
    begin
      Result[LKept] := AList[LIndex];
      Inc(LKept);
    end
    else if LIndex < ACount then
      Inc(LDropped);
  Dec(ACount, LDropped);
end;

class function TQ3ServerCacheCodec.Bounded(ACount, ACapacity: Integer): Integer;
begin
  Result := ACount;
  if ACount > ACapacity then
    Result := ACapacity
  else if ACount < -1 then
    Result := 0;
end;

class function TQ3ServerCacheCodec.Encode(const AContent: TQ3ServerCacheContent): TBytes;
var
  LHeader: TQ3CacheHeader;
  LOffset: Integer;
  LGlobal, LMPlayer, LFavorites: TArray<TQ3LanServer>;
begin
  LHeader.GlobalCount := AContent.GlobalCount;
  LHeader.MPlayerCount := AContent.MPlayerCount;
  LHeader.FavoriteCount := AContent.FavoriteCount;
  LGlobal := WithoutIpv6(AContent.Global, LHeader.GlobalCount);
  LMPlayer := WithoutIpv6(AContent.MPlayer, LHeader.MPlayerCount);
  LFavorites := WithoutIpv6(AContent.Favorites, LHeader.FavoriteCount);
  LHeader.Size := LISTS_SIZE;
  SetLength(Result, SizeOf(LHeader) + LISTS_SIZE);
  Move(LHeader, Result[0], SizeOf(LHeader));
  LOffset := SizeOf(LHeader);
  PutList(Result, LOffset, LGlobal, Q3_MAX_GLOBAL_SERVERS);
  PutList(Result, LOffset, LMPlayer, Q3_MAX_OTHER_SERVERS);
  PutList(Result, LOffset, LFavorites, Q3_MAX_OTHER_SERVERS);
end;

class function TQ3ServerCacheCodec.TryDecode(const AData: TBytes; out AContent: TQ3ServerCacheContent): Boolean;
var
  LHeader: TQ3CacheHeader;
  LOffset: Integer;
begin
  AContent := Default(TQ3ServerCacheContent);
  if Length(AData) < SizeOf(LHeader) + LISTS_SIZE then
    Exit(False);
  Move(AData[0], LHeader, SizeOf(LHeader));
  if LHeader.Size <> LISTS_SIZE then
    Exit(False);
  AContent.GlobalCount := Bounded(LHeader.GlobalCount, Q3_MAX_GLOBAL_SERVERS);
  AContent.MPlayerCount := Bounded(LHeader.MPlayerCount, Q3_MAX_OTHER_SERVERS);
  AContent.FavoriteCount := Bounded(LHeader.FavoriteCount, Q3_MAX_OTHER_SERVERS);
  LOffset := SizeOf(LHeader);
  AContent.Global := GetList(AData, LOffset, Q3_MAX_GLOBAL_SERVERS);
  AContent.MPlayer := GetList(AData, LOffset, Q3_MAX_OTHER_SERVERS);
  AContent.Favorites := GetList(AData, LOffset, Q3_MAX_OTHER_SERVERS);
  Result := True;
end;

end.
