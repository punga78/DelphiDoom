{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the game on a server across the network     }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_Connect_f,   }
{  CL_Reconnect_f, CL_Disconnect, CL_CheckTimeout of cl_main.c. Copyright      }
{  (C) 1999-2005 Id Software, Inc. This unit is derived from the Quake III     }
{  Arena source code and is therefore available under the GNU General Public   }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Remote.Session;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Types,
  DelphiDoom.Net.Datagram6.Intf, DelphiDoom.Net.Transport.Intf, DelphiDoom.Console.Q3.Intf,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Quake3.DummyClient;

type
  /// <summary>What the remote session works with</summary>
  TQ3RemoteSessionSettings = record
    Udp: INetUdp;
    /// <summary>The IPv6 network; nil: "connect [address]:port" to an IPv6 server is not understood</summary>
    Udp6: INetUdp6;
    /// <summary>The arguments of the console the commands are registered on</summary>
    Arguments: IQ3CommandArguments;
    /// <summary>The console whose "name" and "model" go to the server</summary>
    CVars: IQ3CVarSystem;
    Print: IQ3HostConsole;
    /// <summary>The client of the process (not owned)</summary>
    Client: TQ3DummyClient;
    /// <summary>The time of the machine, for the qport</summary>
    Milliseconds: TFunc<Integer>;
    /// <summary>
    ///   Ends the game in progress, local or remote: cgame stops, the server of the process is shut down and the
    ///   client goes back to the wire of the process
    /// </summary>
    Leave: TProc;
  end;

  /// <summary>
  ///   "connect", "reconnect" and "disconnect": the client of the process leaves its own server and joins one
  ///   across the network. The commands only note what is asked; Frame does it, outside any module. Differences
  ///   from the C: the time out is counted in the frames of the program, no download, no pure server, no
  ///   authorization
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3RemoteSession = class
  strict private
    const
      // cl_timeout
      TIMEOUT_MILLISECONDS = 200000;
    var
      FSettings: TQ3RemoteSessionSettings;
      FSocket: INetDatagramSocket;
      FSocket6: INetDatagramSocket6;
      FServerName: string;
      FRequest: string;
      FJoined: Boolean;
      FLeaveRequested: Boolean;
      FPrinted: Integer;
      FTransport: INetTransport;
    procedure Print(const AText: string);
    procedure Join(const AServerName: string);
    procedure Enter(const AServerName, AResolved: string; const ATransport: INetTransport);
    function JoinIpv6(const AServerName: string): Boolean;
    procedure LeaveNow;
    procedure PrintServerTexts;
    function Userinfo: AnsiString;
    class function TimeNudgeOf(const ACVars: IQ3CVarSystem): TFunc<Integer>; static;
    function ParseAddress(const AServerName: string; out AAddress: TNetDatagramAddress): Boolean;
  public
    const
      PORT_SERVER = 27960;
    /// <summary>EArgumentNilException when something of the settings is missing</summary>
    constructor Create(const ASettings: TQ3RemoteSessionSettings);
    /// <summary>
    ///   Adds "connect" and "reconnect", and "disconnect" too when nobody else has it (AWithDisconnect)
    /// </summary>
    procedure Register(const ACommands: IQ3CommandRegistry; AWithDisconnect: Boolean);
    /// <summary>The command "connect server[:port]"</summary>
    procedure Connect;
    /// <summary>The command "reconnect": the last server again</summary>
    procedure Reconnect;
    /// <summary>The command "disconnect"</summary>
    procedure Disconnect;
    /// <summary>The server is joined at the next Frame</summary>
    procedure Request(const AServerName: string);
    /// <summary>The server is left at the next Frame</summary>
    procedure RequestLeave;
    /// <summary>The server is left now ("demo"): only from a stage of the loop</summary>
    procedure LeaveImmediately;
    /// <summary>ERR_DROP: the reason is printed and the server is left at the next Frame</summary>
    procedure Drop(const AReason: string);
    /// <summary>A stage of the main loop: what was asked, the texts of the server, its silence</summary>
    procedure Frame;
    /// <summary>The program ends: the server is told</summary>
    procedure Quit;
    /// <summary>True from the request of a server until it is left</summary>
    function IsActive: Boolean;
    /// <summary>A datagram as it is to the server that was joined ("rcon"); False when there is none</summary>
    function SendToServer(const AData: TBytes): Boolean;
    /// <summary>The server as it was asked for, "" when none was</summary>
    property ServerName: string read FServerName;
  end;

implementation

uses
  DelphiDoom.Net.Transport.Types, DelphiDoom.Net.Datagram.PeerTransport, DelphiDoom.Net.Datagram6.PeerTransport,
  DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Q3Host.NetAddressEx,
  DelphiDoom.Net.Q3.InfoString, DelphiDoom.Console.Q3.Types, DelphiDoom.Quake3.ServerLink.Intf,
  DelphiDoom.Quake3.ServerLink.Local, DelphiDoom.Quake3.ServerLink.Remote;

resourcestring
  SConnectUsage = 'usage: connect [server]';
  SLocalHost = 'localhost is the game of this program: use the menu or "map"';
  SNoReconnect = 'Can''t reconnect to localhost.';
  SBadServerAddress = 'Bad server address';
  SResolved = '%s resolved to %s';
  SServerDisconnected = 'Server disconnected';
  SServerTimedOut = 'Server connection timed out';
  STimeWentBack = 'cl.snap.serverTime < cl.oldFrameServerTime';

constructor TQ3RemoteSession.Create(const ASettings: TQ3RemoteSessionSettings);
begin
  inherited Create;
  if not Assigned(ASettings.Udp) or not Assigned(ASettings.Arguments) or not Assigned(ASettings.CVars) or
    not Assigned(ASettings.Print) or not Assigned(ASettings.Client) or not Assigned(ASettings.Milliseconds) or
    not Assigned(ASettings.Leave) then
    raise EArgumentNilException.Create('ASettings');
  FSettings := ASettings;
  // CL_Init
  FSettings.CVars.Get('cl_timeNudge', '0', Q3_CVAR_TEMP);
end;

procedure TQ3RemoteSession.Print(const AText: string);
begin
  FSettings.Print.Print(AnsiString(AText + #10));
end;

procedure TQ3RemoteSession.Register(const ACommands: IQ3CommandRegistry; AWithDisconnect: Boolean);
begin
  if not Assigned(ACommands) then
    raise EArgumentNilException.Create('ACommands');
  ACommands.AddCommand('connect', Connect);
  ACommands.AddCommand('reconnect', Reconnect);
  if AWithDisconnect then
    ACommands.AddCommand('disconnect', Disconnect);
end;

procedure TQ3RemoteSession.Connect;
begin
  if FSettings.Arguments.Count <> 2 then
    Print(SConnectUsage)
  else
    Request(string(FSettings.Arguments.Argv(1)));
end;

procedure TQ3RemoteSession.Reconnect;
begin
  if FServerName = '' then
    Print(SNoReconnect)
  else
    Request(FServerName);
end;

procedure TQ3RemoteSession.Disconnect;
begin
  RequestLeave;
end;

procedure TQ3RemoteSession.Request(const AServerName: string);
begin
  if SameText(AServerName, 'localhost') then
    Print(SLocalHost)
  else
    FRequest := AServerName;
end;

procedure TQ3RemoteSession.RequestLeave;
begin
  FRequest := '';
  if FJoined then
    FLeaveRequested := True;
end;

procedure TQ3RemoteSession.LeaveImmediately;
begin
  FRequest := '';
  LeaveNow;
end;

procedure TQ3RemoteSession.Drop(const AReason: string);
begin
  Print(AReason);
  RequestLeave;
end;

function TQ3RemoteSession.IsActive: Boolean;
begin
  Result := FJoined or (FRequest <> '');
end;

function TQ3RemoteSession.SendToServer(const AData: TBytes): Boolean;
begin
  Result := FJoined;
  // node 1 of the peer transport is the server
  if Result then
    FTransport.Send(1, AData);
end;

// NET_StringToAdr with the default port
function TQ3RemoteSession.ParseAddress(const AServerName: string; out AAddress: TNetDatagramAddress): Boolean;
var
  LHost: string;
  LColon, LPort: Integer;
begin
  LHost := AServerName;
  LPort := PORT_SERVER;
  LColon := Pos(':', AServerName);
  if LColon > 0 then
  begin
    LHost := Copy(AServerName, 1, LColon - 1);
    LPort := StrToIntDef(Copy(AServerName, LColon + 1, MaxInt), PORT_SERVER);
  end;
  Result := FSettings.Udp.Resolve(LHost, AAddress);
  AAddress.Port := Word(LPort);
end;

// CVAR_USERINFO of the client
function TQ3RemoteSession.Userinfo: AnsiString;
var
  LName: AnsiString;
begin
  Result := AnsiString(TQ3LocalServerLink.USERINFO_TEXT);
  LName := FSettings.CVars.VariableString('name');
  if LName = '' then
    LName := 'UnnamedPlayer';
  TQ3InfoString.SetValueForKey(Result, 'name', LName);
  // a game that refuses two players with the same guid (OpenArena's) needs a client that has its own: "+set cl_guid"
  if FSettings.CVars.VariableString('cl_guid') <> '' then
    TQ3InfoString.SetValueForKey(Result, 'cl_guid', FSettings.CVars.VariableString('cl_guid'));
  if FSettings.CVars.VariableString('model') <> '' then
    TQ3InfoString.SetValueForKey(Result, 'model', FSettings.CVars.VariableString('model'));
end;

// a function of its own: the closure keeps only the variables
class function TQ3RemoteSession.TimeNudgeOf(const ACVars: IQ3CVarSystem): TFunc<Integer>;
begin
  Result :=
    function: Integer
    begin
      Result := ACVars.VariableIntegerValue('cl_timeNudge');
    end;
end;

procedure TQ3RemoteSession.Join(const AServerName: string);
var
  LAddress: TNetDatagramAddress;
  LSocket: INetDatagramSocket;
  LTransport: INetTransport;
begin
  if JoinIpv6(AServerName) then
    Exit;
  if not ParseAddress(AServerName, LAddress) then
  begin
    Print(SBadServerAddress);
    Exit;
  end;
  try
    LSocket := FSettings.Udp.Open(TNetDatagramAddress.AnyHost(0));
  except
    on E: ENetException do
    begin
      Print(E.Message);
      Exit;
    end;
  end;
  // a local game or another server: it goes first
  LeaveNow;
  FSocket := LSocket;
  LTransport := TNetDatagramPeerTransport.Create(LSocket, LAddress);
  Enter(AServerName, LAddress.ToText, LTransport);
end;

// the link and the transport of a server that was resolved, on whichever socket
procedure TQ3RemoteSession.Enter(const AServerName, AResolved: string; const ATransport: INetTransport);
var
  LLink: IQ3ServerLink;
begin
  FServerName := AServerName;
  Print(Format(SResolved, [AServerName, AResolved]));
  LLink := TQ3RemoteServerLink.Create(FSettings.Client.State, Userinfo, FSettings.Milliseconds() and $FFFF,
    TimeNudgeOf(FSettings.CVars));
  FSettings.Client.ConnectLink(LLink, ATransport, False);
  FTransport := ATransport;
  FJoined := True;
  FPrinted := 0;
end;

// NET_StringToAdr of ioquake3 for "[address]:port": the IPv6 server is reached on the IPv6 socket. True when the text
// is an IPv6 address (and the network has IPv6), done or failed
function TQ3RemoteSession.JoinIpv6(const AServerName: string): Boolean;
var
  LParsed: TQ3NetAddressEx;
  LPeer: TNetDatagramAddress6;
  LSocket: INetDatagramSocket6;
begin
  Result := Assigned(FSettings.Udp6) and TQ3NetAddressesEx.TryParse(AnsiString(AServerName), LParsed) and
    (TQ3NetAddressesEx.TypeOf(LParsed) = naxIp6);
  if not Result then
    Exit;
  LPeer := Default(TNetDatagramAddress6);
  Move(LParsed.Ip6[0], LPeer.Ip[0], SizeOf(LPeer.Ip));
  LPeer.ScopeId := LParsed.ScopeId;
  LPeer.Port := LParsed.Port;
  try
    LSocket := FSettings.Udp6.Open(TNetDatagramAddress6.AnyHost(0));
  except
    on E: ENetException do
    begin
      Print(E.Message);
      Exit;
    end;
  end;
  LeaveNow;
  FSocket6 := LSocket;
  Enter(AServerName, string(TQ3NetAddressesEx.ToText(LParsed)), TNetDatagramPeerTransport6.Create(LSocket, LPeer));
end;

procedure TQ3RemoteSession.LeaveNow;
begin
  FLeaveRequested := False;
  if FJoined then
    FSettings.Client.LeaveServer;
  FJoined := False;
  FSettings.Leave();
  FTransport := nil;
  FSocket := nil;
  FSocket6 := nil;
end;

// the "print" packets: why the server refuses, for instance
procedure TQ3RemoteSession.PrintServerTexts;
var
  LTexts: TArray<AnsiString>;
begin
  LTexts := FSettings.Client.Prints;
  while FPrinted < Length(LTexts) do
  begin
    FSettings.Print.Print(LTexts[FPrinted]);
    Inc(FPrinted);
  end;
end;

procedure TQ3RemoteSession.Frame;
var
  LRequest: string;
begin
  if FLeaveRequested then
    LeaveNow;
  if FRequest <> '' then
  begin
    LRequest := FRequest;
    FRequest := '';
    Join(LRequest);
  end;
  if not FJoined then
    Exit;
  PrintServerTexts;
  if FSettings.Client.IsDropped then
  begin
    Print(SServerDisconnected);
    LeaveNow;
  end
  else if FSettings.Client.TimeWentBack then
  begin
    Print(STimeWentBack);
    LeaveNow;
  end
  else if FSettings.Client.SilentMilliseconds > TIMEOUT_MILLISECONDS then
  begin
    Print(SServerTimedOut);
    LeaveNow;
  end;
end;

procedure TQ3RemoteSession.Quit;
begin
  if FJoined then
    FSettings.Client.LeaveServer;
end;

end.
