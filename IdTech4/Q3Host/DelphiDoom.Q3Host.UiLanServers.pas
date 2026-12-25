{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the server lists of the menus           }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cl_ui.c          }
{  (LAN_AddServer, LAN_RemoveServer, LAN_GetServerCount,                        }
{  LAN_GetServerAddressString, LAN_GetServerInfo, LAN_GetServerPing,            }
{  LAN_MarkServerVisible, LAN_ServerIsVisible, LAN_CompareServers,              }
{  LAN_ResetPings, LAN_LoadCachedServers) and cl_main.c (the empty ping         }
{  queue, CL_InitServerInfo, the lists of CL_ServersResponsePacket,            }
{  CL_UpdateVisiblePings_f). Copyright (C) 1999-2005 Id Software, Inc.        }
{  This unit is derived from the Quake III Arena source code and is therefore  }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Q3Host.UiLanServers;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.UiNetAddress,
  DelphiDoom.Q3Host.UiPingList, DelphiDoom.Q3Host.UiLanServers.Types, DelphiDoom.Q3Host.ServerCache.Intf;

type
  /// <summary>serverInfo_t of client.h</summary>
  TQ3LanServer = DelphiDoom.Q3Host.UiLanServers.Types.TQ3LanServer;

  /// <summary>
  ///   cls.localServers, mplayerServers, globalServers and favoriteServers with the LAN_* calls of the menus. The
  ///   servers are filled by the one that talks to the network (ClearLocalServers, AddLocalReply, StartPing,
  ///   PingAnswered) or by SetServer. Only UpdateVisiblePings sends, through the sender the network gives
  ///   (UseGetInfo); without a ping list the queue is always empty.
  ///   No server status ever arrives; the cache file servercache.dat is read and written through the store given to
  ///   the constructor (without one LoadCachedServers finds it absent: every count goes to 0)
  /// </summary>
  // stile-ok: S05 record di una riga delle liste, usato solo da questa classe
  TQ3LanServers = class(TInterfacedObject, IQ3HostLan)
  strict private
    FLists: array[Q3_AS_LOCAL..Q3_AS_FAVORITES] of TArray<TQ3LanServer>;
    FCounts: array[Q3_AS_LOCAL..Q3_AS_FAVORITES] of Integer;
    FPings: TQ3PingList;
    FSendGetInfo: TProc<TQ3NetAddress>;
    FGlobalAddresses: array[0..Q3_MAX_GLOBAL_SERVERS - 1] of TQ3ServerAddress;
    FGlobalAddressCount: Integer;
    FMasterNum: Integer;
    FPingUpdateSource: Integer;
    FStore: IQ3ServerCacheStore;
    procedure InitServerInfo(var AServer: TQ3LanServer; const AAddress: TQ3ServerAddress);
    procedure ResetServerInfo(var AServer: TQ3LanServer; const AAddress: TQ3NetAddress);
    function GetGlobalAddress(AIndex: Integer): TQ3ServerAddress;
    function Capacity(ASource: Integer): Integer;
    procedure SetInfoByAddress(const AAddress: TQ3NetAddress; const AInfo: AnsiString; APing: Integer);
    function Slot(ASource, AIndex: Integer): Integer;
  public
    /// <summary>
    ///   APings is the ping queue, which the list takes and frees (nil: no queue); AStore is the file of
    ///   LoadCachedServers and SaveCachedServers (nil: none)
    /// </summary>
    constructor Create(const APings: TQ3PingList = nil; const AStore: IQ3ServerCacheStore = nil);
    destructor Destroy; override;
    /// <summary>CL_LocalServers_f: the local list is emptied (the visibility of the slots stays)</summary>
    procedure ClearLocalServers;
    /// <summary>A server that answered the scan of the LAN; False when it is in the list or the list is full</summary>
    function AddLocalReply(const AAddress: TQ3NetAddress): Boolean;
    /// <summary>CL_Ping_f: a ping is going to the address; nothing without a queue</summary>
    procedure StartPing(const AAddress: TQ3NetAddress);
    /// <summary>
    ///   Who sends "getinfo" to a server for UpdateVisiblePings; nil (the default): nothing is sent
    /// </summary>
    procedure UseGetInfo(const ASender: TProc<TQ3NetAddress>);
    /// <summary>
    ///   CL_GlobalServers_f: master 1 empties the list of mplayer, any other the global list; the count becomes -1
    ///   ("no answer yet", which LAN_GetServerCount gives to the menus) until the master answers
    /// </summary>
    procedure BeginMasterRequest(AMasterNum: Integer);
    /// <summary>
    ///   The list part of CL_ServersResponsePacket: the servers of an answer of the master go to the list of the master
    ///   asked last, the ones the global list has no room for to the additional addresses. The result is the total the
    ///   C prints (with the additional addresses for the global list)
    /// </summary>
    function AddMasterServers(const AAddresses: TArray<TQ3ServerAddress>): Integer;
    /// <summary>
    ///   The IPv6 servers of an answer of the master (getserversExtResponse) go to the same list, as long as it has
    ///   room: the additional addresses hold IPv4 only. The result is how many entered
    /// </summary>
    function AddMasterIpv6Servers(const AAddresses: TArray<TQ3NetAddress>): Integer;
    /// <summary>cls.masterNum: the master asked last</summary>
    property MasterNum: Integer read FMasterNum;
    /// <summary>cls.pingUpdateSource</summary>
    property PingUpdateSource: Integer read FPingUpdateSource;
    /// <summary>cls.numGlobalServerAddresses: the servers of the master that did not fit in the global list</summary>
    property GlobalAddressCount: Integer read FGlobalAddressCount;
    /// <summary>cls.globalServerAddresses</summary>
    property GlobalAddresses[AIndex: Integer]: TQ3ServerAddress read GetGlobalAddress;
    /// <summary>CL_ServerInfoPacket: True when a ping was waiting for the answer</summary>
    function PingAnswered(const AFrom: TQ3NetAddress; const AInfo: AnsiString): Boolean;
    /// <summary>The slot of a list (the C keeps all of them, used or not); a source or index out of range raises</summary>
    procedure SetServer(ASource, AIndex: Integer; const AServer: TQ3LanServer);
    /// <inheritdoc/>
    function GetServer(ASource, AIndex: Integer): TQ3LanServer;
    /// <inheritdoc/>
    procedure SetServerCount(ASource, ACount: Integer);
    /// <inheritdoc/>
    procedure LoadCachedServers;
    /// <inheritdoc/>
    procedure SaveCachedServers;
    /// <inheritdoc/>
    function AddServer(ASource: Integer; const AName, AAddress: AnsiString): Integer;
    /// <inheritdoc/>
    procedure RemoveServer(ASource: Integer; const AAddress: AnsiString);
    /// <inheritdoc/>
    function GetServerCount(ASource: Integer): Integer;
    /// <inheritdoc/>
    function GetServerAddressString(ASource, AIndex: Integer): AnsiString;
    /// <inheritdoc/>
    function GetServerInfo(ASource, AIndex: Integer): AnsiString;
    /// <inheritdoc/>
    function GetServerPing(ASource, AIndex: Integer): Integer;
    /// <inheritdoc/>
    procedure MarkServerVisible(ASource, AIndex: Integer; AVisible: Boolean);
    /// <inheritdoc/>
    function ServerIsVisible(ASource, AIndex: Integer): Boolean;
    /// <inheritdoc/>
    function UpdateVisiblePings(ASource: Integer): Boolean;
    /// <inheritdoc/>
    procedure ResetPings(ASource: Integer);
    /// <inheritdoc/>
    function CompareServers(ASource, ASortKey, ASortDirection, AServer1, AServer2: Integer): Integer;
    /// <inheritdoc/>
    function GetPingQueueCount: Integer;
    /// <inheritdoc/>
    procedure ClearPing(AIndex: Integer);
    /// <inheritdoc/>
    procedure GetPing(AIndex: Integer; out AAddress: AnsiString; out APingTime: Integer);
    /// <inheritdoc/>
    function GetPingInfo(AIndex: Integer): AnsiString;
    /// <inheritdoc/>
    function ServerStatus(const AAddress: AnsiString; out AStatus: AnsiString): Integer;
  end;

implementation

uses
  DelphiDoom.Net.Q3.InfoString, DelphiDoom.Q3Host.Types, DelphiDoom.Q3Host.ServerCache.Codec;

resourcestring
  SBadServerSlot = 'The server slot %d of the list %d does not exist';

// Q_strncpyz into a char[32]
function Cut(const AText: AnsiString): AnsiString; inline;
begin
  Result := Copy(AText, 1, Q3_MAX_NAME_LENGTH - 1);
end;

// Q_stricmp: ASCII case folding, byte by byte; the sign of the first difference
function CompareNoCase(const AText, AOther: AnsiString): Integer;
var
  LIndex, LA, LB: Integer;
begin
  LIndex := 1;
  while True do
  begin
    if LIndex > Length(AText) then
      LA := 0
    else
      LA := Ord(AText[LIndex]);
    if LIndex > Length(AOther) then
      LB := 0
    else
      LB := Ord(AOther[LIndex]);
    if (LA >= Ord('A')) and (LA <= Ord('Z')) then
      Inc(LA, 32);
    if (LB >= Ord('A')) and (LB <= Ord('Z')) then
      Inc(LB, 32);
    if LA <> LB then
    begin
      if LA < LB then
        Exit(-1);
      Exit(1);
    end;
    if LA = 0 then
      Exit(0);
    Inc(LIndex);
  end;
end;

{ TQ3LanServers }

constructor TQ3LanServers.Create(const APings: TQ3PingList; const AStore: IQ3ServerCacheStore);
var
  LSource: Integer;
begin
  inherited Create;
  FPings := APings;
  FStore := AStore;
  for LSource := Q3_AS_LOCAL to Q3_AS_FAVORITES do
    SetLength(FLists[LSource], Capacity(LSource));
end;

function TQ3LanServers.Capacity(ASource: Integer): Integer;
begin
  if ASource = Q3_AS_GLOBAL then
    Result := Q3_MAX_GLOBAL_SERVERS
  else
    Result := Q3_MAX_OTHER_SERVERS;
end;

destructor TQ3LanServers.Destroy;
begin
  FPings.Free;
  inherited Destroy;
end;

// CL_SetServerInfoByAddress: the servers of every list with that address
procedure TQ3LanServers.SetInfoByAddress(const AAddress: TQ3NetAddress; const AInfo: AnsiString; APing: Integer);
var
  LSource, LIndex: Integer;

  function Number(const AKey: AnsiString): Integer;
  begin
    Result := StrToIntDef(string(TQ3InfoString.ValueForKey(AInfo, AKey)), 0);
  end;

begin
  for LSource := Q3_AS_LOCAL to Q3_AS_FAVORITES do
    for LIndex := 0 to FCounts[LSource] - 1 do
      if TQ3NetAddresses.Same(FLists[LSource][LIndex].Address, AAddress) then
      begin
        if AInfo <> '' then
        begin
          FLists[LSource][LIndex].Clients := Number('clients');
          FLists[LSource][LIndex].HostName := Cut(TQ3InfoString.ValueForKey(AInfo, 'hostname'));
          FLists[LSource][LIndex].MapName := Cut(TQ3InfoString.ValueForKey(AInfo, 'mapname'));
          FLists[LSource][LIndex].MaxClients := Number('sv_maxclients');
          FLists[LSource][LIndex].Game := Cut(TQ3InfoString.ValueForKey(AInfo, 'game'));
          FLists[LSource][LIndex].GameType := Number('gametype');
          FLists[LSource][LIndex].NetType := Number('nettype');
          FLists[LSource][LIndex].MinPing := Number('minping');
          FLists[LSource][LIndex].MaxPing := Number('maxping');
          FLists[LSource][LIndex].PunkBuster := Number('punkbuster');
        end;
        FLists[LSource][LIndex].Ping := APing;
      end;
end;

procedure TQ3LanServers.UseGetInfo(const ASender: TProc<TQ3NetAddress>);
begin
  FSendGetInfo := ASender;
end;

procedure TQ3LanServers.ClearLocalServers;
var
  LIndex: Integer;
  LVisible: Boolean;
begin
  FCounts[Q3_AS_LOCAL] := 0;
  for LIndex := 0 to Capacity(Q3_AS_LOCAL) - 1 do
  begin
    LVisible := FLists[Q3_AS_LOCAL][LIndex].Visible;
    FLists[Q3_AS_LOCAL][LIndex] := Default(TQ3LanServer);
    FLists[Q3_AS_LOCAL][LIndex].Visible := LVisible;
  end;
end;

function TQ3LanServers.AddLocalReply(const AAddress: TQ3NetAddress): Boolean;
var
  LIndex: Integer;
  LVisible: Boolean;
begin
  for LIndex := 0 to FCounts[Q3_AS_LOCAL] - 1 do
    if TQ3NetAddresses.Same(FLists[Q3_AS_LOCAL][LIndex].Address, AAddress) then
      Exit(False);
  if FCounts[Q3_AS_LOCAL] >= Capacity(Q3_AS_LOCAL) then
    Exit(False);
  LIndex := FCounts[Q3_AS_LOCAL];
  LVisible := FLists[Q3_AS_LOCAL][LIndex].Visible;
  FLists[Q3_AS_LOCAL][LIndex] := Default(TQ3LanServer);
  FLists[Q3_AS_LOCAL][LIndex].Visible := LVisible;
  FLists[Q3_AS_LOCAL][LIndex].Address := AAddress;
  FLists[Q3_AS_LOCAL][LIndex].NetType := Ord(AAddress.AddressType);
  FLists[Q3_AS_LOCAL][LIndex].Ping := -1;
  Inc(FCounts[Q3_AS_LOCAL]);
  Result := True;
end;

// CL_InitServerInfo: the visibility and punkbuster stay as they were
procedure TQ3LanServers.InitServerInfo(var AServer: TQ3LanServer; const AAddress: TQ3ServerAddress);
var
  LAddress: TQ3NetAddress;
begin
  LAddress := Default(TQ3NetAddress);
  LAddress.AddressType := NaIp;
  Move(AAddress.Ip[0], LAddress.Ip[0], SizeOf(AAddress.Ip));
  LAddress.Port := AAddress.Port;
  ResetServerInfo(AServer, LAddress);
end;

procedure TQ3LanServers.ResetServerInfo(var AServer: TQ3LanServer; const AAddress: TQ3NetAddress);
begin
  AServer.Address := AAddress;
  AServer.Clients := 0;
  AServer.HostName := '';
  AServer.MapName := '';
  AServer.MaxClients := 0;
  AServer.MaxPing := 0;
  AServer.MinPing := 0;
  AServer.Ping := -1;
  AServer.Game := '';
  AServer.GameType := 0;
  AServer.NetType := 0;
end;

function TQ3LanServers.GetGlobalAddress(AIndex: Integer): TQ3ServerAddress;
begin
  if (AIndex < 0) or (AIndex >= FGlobalAddressCount) then
    raise EQ3HostException.CreateFmt(SBadServerSlot, [AIndex, Q3_AS_GLOBAL]);
  Result := FGlobalAddresses[AIndex];
end;

procedure TQ3LanServers.BeginMasterRequest(AMasterNum: Integer);
begin
  FMasterNum := AMasterNum;
  // -1 is used to distinguish a "no response"
  if AMasterNum = 1 then
  begin
    FCounts[Q3_AS_MPLAYER] := -1;
    FPingUpdateSource := Q3_AS_MPLAYER;
  end
  else
  begin
    FCounts[Q3_AS_GLOBAL] := -1;
    FPingUpdateSource := Q3_AS_GLOBAL;
  end;
end;

function TQ3LanServers.AddMasterServers(const AAddresses: TArray<TQ3ServerAddress>): Integer;
var
  LSource, LCount, LIndex: Integer;
begin
  // state to detect lack of servers or lack of response
  if FCounts[Q3_AS_GLOBAL] = -1 then
  begin
    FCounts[Q3_AS_GLOBAL] := 0;
    FGlobalAddressCount := 0;
  end;
  if FCounts[Q3_AS_MPLAYER] = -1 then
    FCounts[Q3_AS_MPLAYER] := 0;
  if FMasterNum = 0 then
    LSource := Q3_AS_GLOBAL
  else
    LSource := Q3_AS_MPLAYER;
  LCount := FCounts[LSource];
  LIndex := 0;
  while (LIndex < Length(AAddresses)) and (LCount < Capacity(LSource)) do
  begin
    InitServerInfo(FLists[LSource][LCount], AAddresses[LIndex]);
    Inc(LCount);
    Inc(LIndex);
  end;
  // if getting the global list: the servers that do not fit go to an additional list
  if (FMasterNum = 0) and (FGlobalAddressCount < Q3_MAX_GLOBAL_SERVERS) then
    // the C checks the room only once, before the loop (it would write past the array): here every time
    while (LIndex < Length(AAddresses)) and (LCount >= Capacity(LSource)) and
      (FGlobalAddressCount < Q3_MAX_GLOBAL_SERVERS) do
    begin
      FGlobalAddresses[FGlobalAddressCount] := AAddresses[LIndex];
      Inc(FGlobalAddressCount);
      Inc(LIndex);
    end;
  FCounts[LSource] := LCount;
  Result := LCount;
  if FMasterNum = 0 then
    Inc(Result, FGlobalAddressCount);
end;

function TQ3LanServers.AddMasterIpv6Servers(const AAddresses: TArray<TQ3NetAddress>): Integer;
var
  LSource: Integer;
begin
  Result := 0;
  if Length(AAddresses) = 0 then
    Exit;
  if FMasterNum = 0 then
    LSource := Q3_AS_GLOBAL
  else
    LSource := Q3_AS_MPLAYER;
  // a list that still waits for its master (-1) starts empty, as with AddMasterServers
  if FCounts[LSource] < 0 then
    FCounts[LSource] := 0;
  while (Result < Length(AAddresses)) and (FCounts[LSource] < Capacity(LSource)) do
  begin
    ResetServerInfo(FLists[LSource][FCounts[LSource]], AAddresses[Result]);
    Inc(FCounts[LSource]);
    Inc(Result);
  end;
end;

procedure TQ3LanServers.StartPing(const AAddress: TQ3NetAddress);
begin
  if not Assigned(FPings) then
    Exit;
  FPings.Add(AAddress);
  SetInfoByAddress(AAddress, '', 0);
end;

function TQ3LanServers.PingAnswered(const AFrom: TQ3NetAddress; const AInfo: AnsiString): Boolean;
var
  LTime: Integer;
begin
  Result := Assigned(FPings) and FPings.Answer(AFrom, AInfo, LTime);
  if Result then
    SetInfoByAddress(AFrom, AInfo, LTime);
end;

// the index of the slot, or -1 when the source is unknown or the index is outside the whole list (the checks of
// LAN_GetServerPtr: the whole list, not the servers counted)
function TQ3LanServers.Slot(ASource, AIndex: Integer): Integer;
begin
  Result := -1;
  if (ASource < Q3_AS_LOCAL) or (ASource > Q3_AS_FAVORITES) then
    Exit;
  if (AIndex >= 0) and (AIndex < Capacity(ASource)) then
    Result := AIndex;
end;

procedure TQ3LanServers.SetServer(ASource, AIndex: Integer; const AServer: TQ3LanServer);
begin
  if Slot(ASource, AIndex) < 0 then
    raise EQ3HostException.CreateFmt(SBadServerSlot, [AIndex, ASource]);
  FLists[ASource][AIndex] := AServer;
end;

function TQ3LanServers.GetServer(ASource, AIndex: Integer): TQ3LanServer;
begin
  if Slot(ASource, AIndex) < 0 then
    raise EQ3HostException.CreateFmt(SBadServerSlot, [AIndex, ASource]);
  Result := FLists[ASource][AIndex];
end;

procedure TQ3LanServers.SetServerCount(ASource, ACount: Integer);
begin
  if (ASource < Q3_AS_LOCAL) or (ASource > Q3_AS_FAVORITES) or (ACount < 0) or (ACount > Capacity(ASource)) then
    raise EQ3HostException.CreateFmt(SBadServerSlot, [ACount, ASource]);
  FCounts[ASource] := ACount;
end;

// LAN_LoadCachedServers: the counts go to 0 first; the local list is not touched
procedure TQ3LanServers.LoadCachedServers;
var
  LData: TBytes;
  LContent: TQ3ServerCacheContent;
begin
  FCounts[Q3_AS_GLOBAL] := 0;
  FCounts[Q3_AS_MPLAYER] := 0;
  FCounts[Q3_AS_FAVORITES] := 0;
  FGlobalAddressCount := 0;
  if not Assigned(FStore) or not FStore.TryRead(LData) or not TQ3ServerCacheCodec.TryDecode(LData, LContent) then
    Exit;
  FLists[Q3_AS_GLOBAL] := LContent.Global;
  FLists[Q3_AS_MPLAYER] := LContent.MPlayer;
  FLists[Q3_AS_FAVORITES] := LContent.Favorites;
  FCounts[Q3_AS_GLOBAL] := LContent.GlobalCount;
  FCounts[Q3_AS_MPLAYER] := LContent.MPlayerCount;
  FCounts[Q3_AS_FAVORITES] := LContent.FavoriteCount;
end;

procedure TQ3LanServers.SaveCachedServers;
var
  LContent: TQ3ServerCacheContent;
begin
  if not Assigned(FStore) then
    Exit;
  LContent.GlobalCount := FCounts[Q3_AS_GLOBAL];
  LContent.MPlayerCount := FCounts[Q3_AS_MPLAYER];
  LContent.FavoriteCount := FCounts[Q3_AS_FAVORITES];
  LContent.Global := FLists[Q3_AS_GLOBAL];
  LContent.MPlayer := FLists[Q3_AS_MPLAYER];
  LContent.Favorites := FLists[Q3_AS_FAVORITES];
  FStore.Write(TQ3ServerCacheCodec.Encode(LContent));
end;

function TQ3LanServers.AddServer(ASource: Integer; const AName, AAddress: AnsiString): Integer;
var
  LAddress: TQ3NetAddress;
  LIndex: Integer;
begin
  if (ASource < Q3_AS_LOCAL) or (ASource > Q3_AS_FAVORITES) or (FCounts[ASource] >= Capacity(ASource)) then
    Exit(-1);
  // a list that waits for its master (-1): the C would write before the first slot, here it is an empty list
  if FCounts[ASource] < 0 then
    FCounts[ASource] := 0;
  // NET_StringToAdr: a bad address is still added (type NA_BAD, never equal to another one)
  TQ3NetAddresses.Parse(AAddress, LAddress);
  for LIndex := 0 to FCounts[ASource] - 1 do
    if TQ3NetAddresses.Same(FLists[ASource][LIndex].Address, LAddress) then
      Exit(0);
  LIndex := FCounts[ASource];
  FLists[ASource][LIndex].Address := LAddress;
  FLists[ASource][LIndex].HostName := Cut(AName);
  FLists[ASource][LIndex].Visible := True;
  Inc(FCounts[ASource]);
  Result := 1;
end;

procedure TQ3LanServers.RemoveServer(ASource: Integer; const AAddress: AnsiString);
var
  LAddress: TQ3NetAddress;
  LIndex, LMove: Integer;
begin
  if (ASource < Q3_AS_LOCAL) or (ASource > Q3_AS_FAVORITES) then
    Exit;
  TQ3NetAddresses.Parse(AAddress, LAddress);
  for LIndex := 0 to FCounts[ASource] - 1 do
    if TQ3NetAddresses.Same(LAddress, FLists[ASource][LIndex].Address) then
    begin
      for LMove := LIndex to FCounts[ASource] - 2 do
        FLists[ASource][LMove] := FLists[ASource][LMove + 1];
      Dec(FCounts[ASource]);
      Break;
    end;
end;

function TQ3LanServers.GetServerCount(ASource: Integer): Integer;
begin
  if (ASource < Q3_AS_LOCAL) or (ASource > Q3_AS_FAVORITES) then
    Exit(0);
  Result := FCounts[ASource];
end;

function TQ3LanServers.GetServerAddressString(ASource, AIndex: Integer): AnsiString;
begin
  if Slot(ASource, AIndex) < 0 then
    Exit('');
  Result := TQ3NetAddresses.ToText(FLists[ASource][AIndex].Address);
end;

function TQ3LanServers.GetServerInfo(ASource, AIndex: Integer): AnsiString;
var
  LServer: TQ3LanServer;
begin
  Result := '';
  if Slot(ASource, AIndex) < 0 then
    Exit;
  LServer := FLists[ASource][AIndex];
  // Info_SetValueForKey puts the new pair first and drops an empty value
  TQ3InfoString.SetValueForKey(Result, 'hostname', LServer.HostName);
  TQ3InfoString.SetValueForKey(Result, 'mapname', LServer.MapName);
  TQ3InfoString.SetValueForKey(Result, 'clients', AnsiString(IntToStr(LServer.Clients)));
  TQ3InfoString.SetValueForKey(Result, 'sv_maxclients', AnsiString(IntToStr(LServer.MaxClients)));
  TQ3InfoString.SetValueForKey(Result, 'ping', AnsiString(IntToStr(LServer.Ping)));
  TQ3InfoString.SetValueForKey(Result, 'minping', AnsiString(IntToStr(LServer.MinPing)));
  TQ3InfoString.SetValueForKey(Result, 'maxping', AnsiString(IntToStr(LServer.MaxPing)));
  TQ3InfoString.SetValueForKey(Result, 'game', LServer.Game);
  TQ3InfoString.SetValueForKey(Result, 'gametype', AnsiString(IntToStr(LServer.GameType)));
  TQ3InfoString.SetValueForKey(Result, 'nettype', AnsiString(IntToStr(LServer.NetType)));
  TQ3InfoString.SetValueForKey(Result, 'addr', TQ3NetAddresses.ToText(LServer.Address));
  TQ3InfoString.SetValueForKey(Result, 'punkbuster', AnsiString(IntToStr(LServer.PunkBuster)));
end;

function TQ3LanServers.GetServerPing(ASource, AIndex: Integer): Integer;
begin
  if Slot(ASource, AIndex) < 0 then
    Exit(-1);
  Result := FLists[ASource][AIndex].Ping;
end;

procedure TQ3LanServers.MarkServerVisible(ASource, AIndex: Integer; AVisible: Boolean);
var
  LIndex: Integer;
begin
  if (ASource < Q3_AS_LOCAL) or (ASource > Q3_AS_FAVORITES) then
    Exit;
  if AIndex = -1 then
  begin
    // the whole list, used or not
    for LIndex := 0 to Capacity(ASource) - 1 do
      FLists[ASource][LIndex].Visible := AVisible;
  end
  else if Slot(ASource, AIndex) >= 0 then
    FLists[ASource][AIndex].Visible := AVisible;
end;

function TQ3LanServers.ServerIsVisible(ASource, AIndex: Integer): Boolean;
begin
  Result := (Slot(ASource, AIndex) >= 0) and FLists[ASource][AIndex].Visible;
end;

// CL_UpdateVisiblePings_f
function TQ3LanServers.UpdateVisiblePings(ASource: Integer): Boolean;
var
  LIndex, LPingTime: Integer;
  LAddress: AnsiString;
  LServer: TQ3NetAddress;
begin
  Result := False;
  if not Assigned(FSendGetInfo) or not Assigned(FPings) or (ASource < Q3_AS_LOCAL) or
    (ASource > Q3_AS_FAVORITES) then
    Exit;
  FPingUpdateSource := ASource;
  for LIndex := 0 to FCounts[ASource] - 1 do
  begin
    if not FLists[ASource][LIndex].Visible then
      Continue;
    // a global server with a ping higher than cl_maxPing, or whose ping packet got lost: overwrite it with one from
    // the additional global servers (the visible flag stays untouched)
    if (FLists[ASource][LIndex].Ping = 0) and (ASource = Q3_AS_GLOBAL) and (FGlobalAddressCount > 0) then
    begin
      Dec(FGlobalAddressCount);
      InitServerInfo(FLists[ASource][LIndex], FGlobalAddresses[FGlobalAddressCount]);
      Continue;
    end;
    if FLists[ASource][LIndex].Ping <> -1 then
      Continue;
    LServer := FLists[ASource][LIndex].Address;
    // only an IP address can be asked (an IPv6 one when the sender has its socket)
    if not (LServer.AddressType in [NaIp, NaIp6]) or FPings.Contains(LServer) then
      Continue;
    if not FPings.AddIfFree(LServer) then
      Break;
    FSendGetInfo(LServer);
  end;
  Result := FPings.Count > 0;
  // the pings that are over (answered or too old) leave their time in the lists and free the slot
  for LIndex := 0 to TQ3PingList.MAX_PINGREQUESTS - 1 do
  begin
    GetPing(LIndex, LAddress, LPingTime);
    if LPingTime <> 0 then
    begin
      FPings.Clear(LIndex);
      Result := True;
    end;
  end;
end;

procedure TQ3LanServers.ResetPings(ASource: Integer);
var
  LIndex: Integer;
begin
  if (ASource < Q3_AS_LOCAL) or (ASource > Q3_AS_FAVORITES) then
    Exit;
  for LIndex := 0 to Capacity(ASource) - 1 do
    FLists[ASource][LIndex].Ping := -1;
end;

function TQ3LanServers.CompareServers(ASource, ASortKey, ASortDirection, AServer1, AServer2: Integer): Integer;
var
  LFirst, LSecond: Integer;
  LServer1, LServer2: TQ3LanServer;

  function Order(AValue, AOther: Integer): Integer;
  begin
    if AValue < AOther then
      Result := -1
    else if AValue > AOther then
      Result := 1
    else
      Result := 0;
  end;

begin
  LFirst := Slot(ASource, AServer1);
  LSecond := Slot(ASource, AServer2);
  if (LFirst < 0) or (LSecond < 0) then
    Exit(0);
  LServer1 := FLists[ASource][LFirst];
  LServer2 := FLists[ASource][LSecond];
  Result := 0;
  case ASortKey of
    Q3_SORT_HOST:
      Result := CompareNoCase(LServer1.HostName, LServer2.HostName);
    Q3_SORT_MAP:
      Result := CompareNoCase(LServer1.MapName, LServer2.MapName);
    Q3_SORT_CLIENTS:
      Result := Order(LServer1.Clients, LServer2.Clients);
    Q3_SORT_GAME:
      Result := Order(LServer1.GameType, LServer2.GameType);
    Q3_SORT_PING:
      Result := Order(LServer1.Ping, LServer2.Ping);
  end;
  if ASortDirection <> 0 then
  begin
    if Result < 0 then
      Exit(1);
    if Result > 0 then
      Exit(-1);
    Exit(0);
  end;
end;

function TQ3LanServers.GetPingQueueCount: Integer;
begin
  Result := 0;
  if Assigned(FPings) then
    Result := FPings.Count;
end;

procedure TQ3LanServers.ClearPing(AIndex: Integer);
begin
  if Assigned(FPings) then
    FPings.Clear(AIndex);
end;

procedure TQ3LanServers.GetPing(AIndex: Integer; out AAddress: AnsiString; out APingTime: Integer);
var
  LPing: TQ3Ping;
begin
  // an empty slot
  AAddress := '';
  APingTime := 0;
  if not Assigned(FPings) or not FPings.TryGet(AIndex, LPing, APingTime) then
    Exit;
  AAddress := TQ3NetAddresses.ToText(LPing.Address);
  SetInfoByAddress(LPing.Address, LPing.Info, LPing.Time);
end;

function TQ3LanServers.GetPingInfo(AIndex: Integer): AnsiString;
begin
  Result := '';
  if Assigned(FPings) then
    Result := FPings.Info(AIndex);
end;

function TQ3LanServers.ServerStatus(const AAddress: AnsiString; out AStatus: AnsiString): Integer;
begin
  // the request would go out and the answer come later: nothing comes
  AStatus := '';
  Result := 0;
end;

end.
