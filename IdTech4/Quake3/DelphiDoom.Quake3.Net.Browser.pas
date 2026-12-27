{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the search of the servers (LAN, master)    }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_LocalServers }
{  _f, CL_Ping_f, CL_ServerInfoPacket, CL_GlobalServers_f of cl_main.c, and   }
{  the multicast of CL_LocalServers_f of ioquake3. Copyright (C) 1999-2005     }
{  Id Software, Inc. This unit is derived from the Quake III Arena source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 2 or (at your option) any later version.                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Net.Browser;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Types,
  DelphiDoom.Net.Datagram6.Intf, DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Console.Q3.Intf,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.UiLanServers, DelphiDoom.Q3Host.UiNetAddress,
  DelphiDoom.Q3Host.MasterServers, DelphiDoom.Q3Host.MasterExt.Types, DelphiDoom.Q3Host.MasterExtServers,
  DelphiDoom.Q3Host.MasterDualServers, DelphiDoom.Q3Host.MasterAddress.Types;

type
  /// <summary>
  ///   "localservers" broadcasts "getinfo" on the ports of the servers and "ping" asks one of them; the answers
  ///   fill the local list and the ping queue the menus read. It also asks the servers the menus want a ping of
  ///   (TQ3LanServers.UpdateVisiblePings). Only the servers of this protocol are listed. The socket is opened by
  ///   the first thing that is sent
  /// </summary>
  TQ3ServerBrowser = class
  strict private
    const
      PORT_SERVER = 27960;
      NUM_SERVER_PORTS = 4;
    var
      FUdp: INetUdp;
      FSocket: INetDatagramSocket;
      FArguments: IQ3CommandArguments;
      FPrint: IQ3HostConsole;
      // not owned: its owner keeps it alive through IQ3HostLan
      FLan: TQ3LanServers;
      FScanning: Boolean;
      FProtocol: Integer;
      FMaster: TQ3MasterServers;
      FMasterName: TFunc<string>;
      FUdp6: INetUdp6;
      FSocket6: INetDatagramSocket6;
      FExt: TQ3MasterExtServers;
      FDual: TQ3MasterDualServers;
      FGroup: TNetIp6Bytes;
      FHasGroup: Boolean;
      FMulticastEnabled: TFunc<Boolean>;
    function GroupAddress(APort: Integer): TNetDatagramAddress6;
    function OpenSocket: Boolean;
    function OpenSocket6: Boolean;
    function SendToMaster6(const AAddress: TQ3NetAddressEx; const AText: AnsiString): Boolean;
    procedure Frame6;
    function SendOn6(const ATo: TNetDatagramAddress6; const AText: AnsiString): Boolean;
    function OpenSocketFor(const AAddress: TQ3NetAddress): Boolean;
    procedure ReceiveInfo(const AAddress: TQ3NetAddress; const AFrom: string; const AData: TBytes);
    procedure Send(const AAddress: TNetDatagramAddress; const AText: AnsiString);
    procedure SendGetInfo(AAddress: TQ3NetAddress);
    procedure Receive(const AFrom: TNetDatagramAddress; const AData: TBytes);
    procedure SendToMaster(const AMasterName: string; APort: Word; const AText: AnsiString);
    // stile-ok: S10 la firma di TProc<AnsiString>, a cui il metodo e' assegnato
    procedure PrintText(AText: AnsiString);
  public
    /// <summary>
    ///   EArgumentNilException when something is missing; only the servers of AProtocol (com_protocol) are listed
    /// </summary>
    constructor Create(const AUdp: INetUdp; const AArguments: IQ3CommandArguments; const APrint: IQ3HostConsole;
      const ALan: TQ3LanServers; AProtocol: Integer);
    destructor Destroy; override;
    /// <summary>
    ///   An IPv6 network for "globalservers": a master that AResolve says is IPv6 gets "getserversExt" on a socket
    ///   of AUdp6 (opened by the first request) and its answers are read by <c>TQ3MasterDualServers</c>; any other
    ///   master the way of 1.32. The IPv6 servers of the lists and of "ping" are asked on the same socket.
    ///   EArgumentNilException when something is missing. "localservers" is IPv4 unless UseMulticast
    /// </summary>
    procedure UseIpv6(const AUdp6: INetUdp6; const AResolve: TQ3MasterAddressResolve);
    /// <summary>
    ///   CL_LocalServers_f of ioquake3: "getinfo" goes also to the IPv6 multicast group AGroup (net_mcast6addr) on
    ///   the same ports, on the IPv6 socket (UseIpv6), while AEnabled says so (no NET_DISABLEMCAST in net_enabled).
    ///   EArgumentNilException without AEnabled
    /// </summary>
    procedure UseMulticast(const AGroup: TNetIp6Bytes; const AEnabled: TFunc<Boolean>);
    /// <summary>The IPv6 servers a master listed (getserversExtResponse); empty without UseIpv6</summary>
    function Ipv6Servers: TArray<TQ3ExtServerAddress>;
    /// <summary>Adds "localservers", "ping" and "globalservers"</summary>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <summary>CL_LocalServers_f</summary>
    procedure LocalServers;
    /// <summary>The command "ping server[:port]"</summary>
    procedure Ping;
    /// <summary>
    ///   CL_GlobalServers_f: "getservers" to the master (MasterName, port 27950), whose answers fill the list of the
    ///   menus (TQ3MasterServers)
    /// </summary>
    procedure GlobalServers;
    /// <summary>The name of the master to ask (sv_master1); nil: master.quake3arena.com, as Quake III 1.32</summary>
    property MasterName: TFunc<string> read FMasterName write FMasterName;
    /// <summary>A stage of the main loop: the answers that arrived</summary>
    procedure Frame;
  end;

implementation

uses
  DelphiDoom.Net.Transport.Types, DelphiDoom.Net.Q3.InfoString;

resourcestring
  SScanning = 'Scanning for servers on the local network...';
  SPingUsage = 'usage: ping [server]';
  // the text of ioquake3 (openarena.exe): 1.32 does not check the answer of NET_StringToAdr
  SNoMaster = 'CL_GlobalServers_f: Error: could not resolve address of master %s';
  SFound = 'Server %s: %s, map %s, %s/%s players';

constructor TQ3ServerBrowser.Create(const AUdp: INetUdp; const AArguments: IQ3CommandArguments;
  const APrint: IQ3HostConsole; const ALan: TQ3LanServers; AProtocol: Integer);
begin
  inherited Create;
  if not Assigned(AUdp) then
    raise EArgumentNilException.Create('AUdp');
  if not Assigned(AArguments) then
    raise EArgumentNilException.Create('AArguments');
  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  if not Assigned(ALan) then
    raise EArgumentNilException.Create('ALan');
  FUdp := AUdp;
  FArguments := AArguments;
  FPrint := APrint;
  FLan := ALan;
  FProtocol := AProtocol;
  FLan.UseGetInfo(SendGetInfo);
  FMaster := TQ3MasterServers.Create(FLan, PrintText, SendToMaster);
end;

destructor TQ3ServerBrowser.Destroy;
begin
  FDual.Free;
  FExt.Free;
  FMaster.Free;
  if Assigned(FLan) then
    FLan.UseGetInfo(nil);
  inherited Destroy;
end;

// stile-ok: S10 la firma di TProc<AnsiString>
procedure TQ3ServerBrowser.PrintText(AText: AnsiString);
begin
  FPrint.Print(AText);
end;

// NET_StringToAdr of the master and NET_OutOfBandPrint
procedure TQ3ServerBrowser.SendToMaster(const AMasterName: string; APort: Word; const AText: AnsiString);
var
  LAddress: TNetDatagramAddress;
begin
  if not FUdp.Resolve(AMasterName, LAddress) then
  begin
    FPrint.Print(AnsiString(Format(SNoMaster, [AMasterName]) + #10));
    Exit;
  end;
  if OpenSocket then
    Send(TNetDatagramAddress.Create(LAddress.Ip[0], LAddress.Ip[1], LAddress.Ip[2], LAddress.Ip[3], APort), AText);
end;

function TQ3ServerBrowser.OpenSocketFor(const AAddress: TQ3NetAddress): Boolean;
begin
  if AAddress.AddressType = NaIp6 then
    Result := OpenSocket6
  else
    Result := OpenSocket;
end;

procedure TQ3ServerBrowser.SendGetInfo(AAddress: TQ3NetAddress);
var
  LTo: TNetDatagramAddress6;
begin
  if not OpenSocketFor(AAddress) then
    Exit;
  if AAddress.AddressType = NaIp6 then
  begin
    LTo := Default(TNetDatagramAddress6);
    Move(AAddress.Ip6[0], LTo.Ip[0], SizeOf(LTo.Ip));
    LTo.ScopeId := AAddress.ScopeId;
    LTo.Port := AAddress.Port;
    SendOn6(LTo, 'getinfo xxx');
  end
  else
    Send(TNetDatagramAddress.Create(AAddress.Ip[0], AAddress.Ip[1], AAddress.Ip[2], AAddress.Ip[3], AAddress.Port),
      'getinfo xxx');
end;

procedure TQ3ServerBrowser.Register(const ACommands: IQ3CommandRegistry);
begin
  if not Assigned(ACommands) then
    raise EArgumentNilException.Create('ACommands');
  ACommands.AddCommand('localservers', LocalServers);
  ACommands.AddCommand('ping', Ping);
  ACommands.AddCommand('globalservers', GlobalServers);
end;

function TQ3ServerBrowser.OpenSocket: Boolean;
begin
  if not Assigned(FSocket) then
    try
      FSocket := FUdp.Open(TNetDatagramAddress.AnyHost(0));
    except
      on E: ENetException do
        FPrint.Print(AnsiString(E.Message + #10));
    end;
  Result := Assigned(FSocket);
end;

// NET_OutOfBandPrint
procedure TQ3ServerBrowser.Send(const AAddress: TNetDatagramAddress; const AText: AnsiString);
var
  LData: TBytes;
begin
  SetLength(LData, 4 + Length(AText));
  FillChar(LData[0], 4, $FF);
  Move(AText[1], LData[4], Length(AText));
  try
    FSocket.Send(AAddress, LData);
  except
    // a machine with no network must not stop the game
    on E: ENetException do
      FPrint.Print(AnsiString(E.Message + #10));
  end;
end;

procedure TQ3ServerBrowser.LocalServers;
var
  LTime, LPort: Integer;
begin
  FPrint.Print(AnsiString(SScanning + #10));
  FLan.ClearLocalServers;
  FScanning := True;
  if not OpenSocket then
    Exit;
  // each message twice in case one is dropped, on every port a server may have taken; ioquake3 sends it to the IPv6
  // multicast group too (NA_MULTICAST6), unless net_enabled has NET_DISABLEMCAST
  for LTime := 1 to 2 do
    for LPort := 0 to NUM_SERVER_PORTS - 1 do
    begin
      Send(TNetDatagramAddress.Broadcast(PORT_SERVER + LPort), 'getinfo xxx');
      if FHasGroup and Assigned(FMulticastEnabled) and FMulticastEnabled() and OpenSocket6 then
        SendOn6(GroupAddress(PORT_SERVER + LPort), 'getinfo xxx');
    end;
end;

function TQ3ServerBrowser.GroupAddress(APort: Integer): TNetDatagramAddress6;
begin
  Result := Default(TNetDatagramAddress6);
  Result.Ip := FGroup;
  Result.Port := Word(APort);
end;

procedure TQ3ServerBrowser.UseMulticast(const AGroup: TNetIp6Bytes; const AEnabled: TFunc<Boolean>);
begin
  if not Assigned(AEnabled) then
    raise EArgumentNilException.Create('AEnabled');
  FGroup := AGroup;
  FHasGroup := True;
  FMulticastEnabled := AEnabled;
end;

procedure TQ3ServerBrowser.GlobalServers;
var
  LArguments: TArray<AnsiString>;
  LIndex: Integer;
begin
  SetLength(LArguments, FArguments.Count);
  for LIndex := 0 to FArguments.Count - 1 do
    LArguments[LIndex] := FArguments.Argv(LIndex);
  if Assigned(FMasterName) then
    FMaster.MasterName := FMasterName();
  // fs_restrict (a demo version) does not exist here: no "demo" keyword
  if Assigned(FDual) then
    FDual.GlobalServers(LArguments, False)
  else
    FMaster.GlobalServers(LArguments, False);
end;

procedure TQ3ServerBrowser.UseIpv6(const AUdp6: INetUdp6; const AResolve: TQ3MasterAddressResolve);
begin
  if not Assigned(AUdp6) then
    raise EArgumentNilException.Create('AUdp6');
  if not Assigned(AResolve) then
    raise EArgumentNilException.Create('AResolve');
  FreeAndNil(FDual);
  FreeAndNil(FExt);
  FUdp6 := AUdp6;
  FSocket6 := nil;
  FExt := TQ3MasterExtServers.Create(FLan, PrintText);
  FDual := TQ3MasterDualServers.Create(FLan, PrintText, FMaster, FExt, AResolve, SendToMaster6, '');
end;

function TQ3ServerBrowser.Ipv6Servers: TArray<TQ3ExtServerAddress>;
begin
  if Assigned(FExt) then
    Result := FExt.Ipv6Servers
  else
    Result := nil;
end;

function TQ3ServerBrowser.OpenSocket6: Boolean;
begin
  if not Assigned(FSocket6) and Assigned(FUdp6) then
    try
      FSocket6 := FUdp6.Open(TNetDatagramAddress6.AnyHost(0));
    except
      on E: ENetException do
        FPrint.Print(AnsiString(E.Message + #10));
    end;
  Result := Assigned(FSocket6);
end;

// NET_OutOfBandPrint to a master on IPv6
function TQ3ServerBrowser.SendToMaster6(const AAddress: TQ3NetAddressEx; const AText: AnsiString): Boolean;
var
  LTo: TNetDatagramAddress6;
begin
  Result := False;
  if not OpenSocket6 then
    Exit;
  LTo := Default(TNetDatagramAddress6);
  Move(AAddress.Ip6[0], LTo.Ip[0], SizeOf(LTo.Ip));
  LTo.ScopeId := AAddress.ScopeId;
  LTo.Port := AAddress.Port;
  Result := SendOn6(LTo, AText);
end;

function TQ3ServerBrowser.SendOn6(const ATo: TNetDatagramAddress6; const AText: AnsiString): Boolean;
var
  LData: TBytes;
begin
  Result := False;
  SetLength(LData, 4 + Length(AText));
  FillChar(LData[0], 4, $FF);
  if Length(AText) > 0 then
    Move(AText[1], LData[4], Length(AText));
  try
    FSocket6.Send(ATo, LData);
    Result := True;
  except
    on E: ENetException do
      FPrint.Print(AnsiString(E.Message + #10));
  end;
end;

procedure TQ3ServerBrowser.Frame6;
var
  LFrom: TNetDatagramAddress6;
  LData: TBytes;
  LAddress: TQ3NetAddress;
begin
  if not Assigned(FSocket6) then
    Exit;
  try
    while FSocket6.Receive(LFrom, LData) do
    begin
      if FDual.TryResponse(LData) then
        Continue;
      LAddress := Default(TQ3NetAddress);
      LAddress.AddressType := NaIp6;
      Move(LFrom.Ip[0], LAddress.Ip6[0], SizeOf(LAddress.Ip6));
      LAddress.ScopeId := LFrom.ScopeId;
      LAddress.Port := LFrom.Port;
      ReceiveInfo(LAddress, string(TQ3NetAddresses.ToText(LAddress)), LData);
    end;
  except
    on E: ENetException do
      FPrint.Print(AnsiString(E.Message + #10));
  end;
end;

procedure TQ3ServerBrowser.Ping;
var
  LAddress: TQ3NetAddress;
begin
  if FArguments.Count <> 2 then
  begin
    FPrint.Print(AnsiString(SPingUsage + #10));
    Exit;
  end;
  // NET_StringToAdr without names
  if not TQ3NetAddresses.Parse(FArguments.Argv(1), LAddress) or not (LAddress.AddressType in [NaIp, NaIp6]) or
    not OpenSocketFor(LAddress) then
    Exit;
  FLan.StartPing(LAddress);
  SendGetInfo(LAddress);
end;

procedure TQ3ServerBrowser.Receive(const AFrom: TNetDatagramAddress; const AData: TBytes);
var
  LAddress: TQ3NetAddress;
begin
  // CL_ServersResponsePacket
  if Assigned(FDual) then
  begin
    if FDual.TryResponse(AData) then
      Exit;
  end
  else if FMaster.TryResponse(AData) then
    Exit;
  LAddress := Default(TQ3NetAddress);
  LAddress.AddressType := NaIp;
  Move(AFrom.Ip[0], LAddress.Ip[0], SizeOf(AFrom.Ip));
  LAddress.Port := AFrom.Port;
  ReceiveInfo(LAddress, AFrom.ToText, AData);
end;

// CL_ServerInfoPacket
procedure TQ3ServerBrowser.ReceiveInfo(const AAddress: TQ3NetAddress; const AFrom: string; const AData: TBytes);
const
  HEADER = #$FF#$FF#$FF#$FF'infoResponse'#10;
var
  LText, LInfo: AnsiString;
begin
  SetString(LText, PAnsiChar(AData), Length(AData));
  if Copy(LText, 1, Length(HEADER)) <> AnsiString(HEADER) then
    Exit;
  LInfo := Copy(LText, Length(HEADER) + 1, MaxInt);
  // if this isn't the correct protocol version, ignore it
  if TQ3InfoString.ValueForKey(LInfo, 'protocol') <> AnsiString(IntToStr(FProtocol)) then
    Exit;
  if FLan.PingAnswered(AAddress, LInfo) then
    Exit;
  if FScanning and FLan.AddLocalReply(AAddress) then
    FPrint.Print(AnsiString(Format(SFound, [AFrom, string(TQ3InfoString.ValueForKey(LInfo, 'hostname')),
      string(TQ3InfoString.ValueForKey(LInfo, 'mapname')), string(TQ3InfoString.ValueForKey(LInfo, 'clients')),
      string(TQ3InfoString.ValueForKey(LInfo, 'sv_maxclients'))]) + #10));
end;

procedure TQ3ServerBrowser.Frame;
var
  LFrom: TNetDatagramAddress;
  LData: TBytes;
begin
  Frame6;
  if not Assigned(FSocket) then
    Exit;
  try
    while FSocket.Receive(LFrom, LData) do
      Receive(LFrom, LData);
  except
    on E: ENetException do
      FPrint.Print(AnsiString(E.Message + #10));
  end;
end;

end.
