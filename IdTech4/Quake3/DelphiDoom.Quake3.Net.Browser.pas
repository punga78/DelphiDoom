{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the search of the servers of the LAN        }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_LocalServers }
{  _f, CL_Ping_f, CL_ServerInfoPacket, CL_GlobalServers_f of cl_main.c.        }
{  Copyright (C) 1999-2005                                                     }
{  Id Software, Inc. This unit is derived from the Quake III Arena source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 2 or (at your option) any later version.                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Net.Browser;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Console.Q3.Intf,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.UiLanServers, DelphiDoom.Q3Host.UiNetAddress;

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
    function OpenSocket: Boolean;
    procedure Send(const AAddress: TNetDatagramAddress; const AText: AnsiString);
    procedure SendGetInfo(AAddress: TQ3NetAddress);
    procedure Receive(const AFrom: TNetDatagramAddress; const AData: TBytes);
  public
    /// <summary>
    ///   EArgumentNilException when something is missing; only the servers of AProtocol (com_protocol) are listed
    /// </summary>
    constructor Create(const AUdp: INetUdp; const AArguments: IQ3CommandArguments; const APrint: IQ3HostConsole;
      const ALan: TQ3LanServers; AProtocol: Integer);
    destructor Destroy; override;
    /// <summary>Adds "localservers", "ping" and "globalservers"</summary>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <summary>CL_LocalServers_f</summary>
    procedure LocalServers;
    /// <summary>The command "ping server[:port]"</summary>
    procedure Ping;
    /// <summary>
    ///   CL_GlobalServers_f without the master servers: the usage of the C, otherwise a notice; nothing is sent
    /// </summary>
    procedure GlobalServers;
    /// <summary>A stage of the main loop: the answers that arrived</summary>
    procedure Frame;
  end;

implementation

uses
  DelphiDoom.Net.Transport.Types, DelphiDoom.Net.Q3.InfoString;

resourcestring
  SScanning = 'Scanning for servers on the local network...';
  SPingUsage = 'usage: ping [server]';
  SGlobalServersUsage = 'usage: globalservers <master# 0-1> <protocol> [keywords]';
  SNoMasterServers = 'globalservers: no master server is asked (not supported): localservers lists the servers of ' +
    'the local network, connect <address> joins any server';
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
end;

destructor TQ3ServerBrowser.Destroy;
begin
  if Assigned(FLan) then
    FLan.UseGetInfo(nil);
  inherited Destroy;
end;

procedure TQ3ServerBrowser.SendGetInfo(AAddress: TQ3NetAddress);
begin
  if OpenSocket then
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
  // each message twice in case one is dropped, on every port a server may have taken
  for LTime := 1 to 2 do
    for LPort := 0 to NUM_SERVER_PORTS - 1 do
      Send(TNetDatagramAddress.Broadcast(PORT_SERVER + LPort), 'getinfo xxx');
end;

procedure TQ3ServerBrowser.GlobalServers;
begin
  if FArguments.Count < 3 then
    FPrint.Print(AnsiString(SGlobalServersUsage + #10))
  else
    FPrint.Print(AnsiString(SNoMasterServers + #10));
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
  if not TQ3NetAddresses.Parse(FArguments.Argv(1), LAddress) or (LAddress.AddressType <> NaIp) or
    not OpenSocket then
    Exit;
  FLan.StartPing(LAddress);
  Send(TNetDatagramAddress.Create(LAddress.Ip[0], LAddress.Ip[1], LAddress.Ip[2], LAddress.Ip[3], LAddress.Port),
    'getinfo xxx');
end;

// CL_ServerInfoPacket
procedure TQ3ServerBrowser.Receive(const AFrom: TNetDatagramAddress; const AData: TBytes);
const
  HEADER = #$FF#$FF#$FF#$FF'infoResponse'#10;
var
  LText, LInfo: AnsiString;
  LAddress: TQ3NetAddress;
begin
  SetString(LText, PAnsiChar(AData), Length(AData));
  if Copy(LText, 1, Length(HEADER)) <> AnsiString(HEADER) then
    Exit;
  LInfo := Copy(LText, Length(HEADER) + 1, MaxInt);
  // if this isn't the correct protocol version, ignore it
  if TQ3InfoString.ValueForKey(LInfo, 'protocol') <> AnsiString(IntToStr(FProtocol)) then
    Exit;
  LAddress := Default(TQ3NetAddress);
  LAddress.AddressType := NaIp;
  Move(AFrom.Ip[0], LAddress.Ip[0], SizeOf(AFrom.Ip));
  LAddress.Port := AFrom.Port;
  if FLan.PingAnswered(LAddress, LInfo) then
    Exit;
  if FScanning and FLan.AddLocalReply(LAddress) then
    FPrint.Print(AnsiString(Format(SFound, [AFrom.ToText, string(TQ3InfoString.ValueForKey(LInfo, 'hostname')),
      string(TQ3InfoString.ValueForKey(LInfo, 'mapname')), string(TQ3InfoString.ValueForKey(LInfo, 'clients')),
      string(TQ3InfoString.ValueForKey(LInfo, 'sv_maxclients'))]) + #10));
end;

procedure TQ3ServerBrowser.Frame;
var
  LFrom: TNetDatagramAddress;
  LData: TBytes;
begin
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
