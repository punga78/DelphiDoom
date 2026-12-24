{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the "rcon" command of the client            }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_Rcon_f and   }
{  the "print" packets of CL_ConnectionlessPacket (cl_main.c). Copyright       }
{  (C) 1999-2005 Id Software, Inc. This unit is derived from the Quake III     }
{  Arena source code and is therefore available under the GNU General Public   }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.RconClient;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Console.Q3.Intf,
  DelphiDoom.Q3Host.Intf;

type
  /// <summary>What "rcon" works with; only SendToServer may be missing</summary>
  TQ3RconClientSettings = record
    Udp: INetUdp;
    /// <summary>The arguments of the console the command is registered on</summary>
    Arguments: IQ3CommandArguments;
    /// <summary>The console that holds "rconPassword" and "rconAddress"</summary>
    CVars: IQ3CVarSystem;
    Print: IQ3HostConsole;
    /// <summary>Sends a datagram to the server the client is connected to; False when there is none</summary>
    SendToServer: TFunc<TBytes, Boolean>;
  end;

  /// <summary>
  ///   "rcon command": the command goes to the server the client is on, or to "rconAddress", with "rconPassword".
  ///   The answer is printed. Difference from the C: a game of this program has no address, so it uses
  ///   "rconAddress"
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3RconClient = class
  strict private
    const
      // char message[1024]
      MAX_MESSAGE = 1024;
      PORT_SERVER = 27960;
    var
      FSettings: TQ3RconClientSettings;
      FSocket: INetDatagramSocket;
    function Message: TBytes;
    procedure SendToAddress(const AData: TBytes);
    procedure PrintAnswer(const AData: TBytes);
  public
    /// <summary>EArgumentNilException when something of the settings is missing</summary>
    constructor Create(const ASettings: TQ3RconClientSettings);
    /// <summary>Adds "rcon" and its variables</summary>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <summary>The command "rcon"</summary>
    procedure Rcon;
    /// <summary>A stage of the main loop: the answers of a server the client is not connected to</summary>
    procedure Frame;
  end;

implementation

uses
  DelphiDoom.Net.Transport.Types, DelphiDoom.Console.Q3.Types;

resourcestring
  SNoAddress = 'You must either be connected,'#10'or set the ''rconAddress'' cvar'#10'to issue rcon commands';
  SBadServerAddress = 'Bad server address';

const
  SPrintHeader: AnsiString = #255#255#255#255'print'#10;

constructor TQ3RconClient.Create(const ASettings: TQ3RconClientSettings);
begin
  inherited Create;
  if not Assigned(ASettings.Udp) or not Assigned(ASettings.Arguments) or not Assigned(ASettings.CVars) or
    not Assigned(ASettings.Print) then
    raise EArgumentNilException.Create('ASettings');
  FSettings := ASettings;
  FSettings.CVars.Get('rconPassword', '', Q3_CVAR_TEMP);
  FSettings.CVars.Get('rconAddress', '', 0);
end;

procedure TQ3RconClient.Register(const ACommands: IQ3CommandRegistry);
begin
  if not Assigned(ACommands) then
    raise EArgumentNilException.Create('ACommands');
  ACommands.AddCommand('rcon', Rcon);
end;

// "rcon <password> <the line after "rcon ">", with its end of string
function TQ3RconClient.Message: TBytes;
var
  LText: AnsiString;
begin
  // the command is cut at five characters as in the C, so that its quotes stay
  LText := 'rcon ' + FSettings.CVars.VariableString('rconPassword') + ' ' +
    Copy(FSettings.Arguments.Cmd, 6, MaxInt);
  LText := #255#255#255#255 + Copy(LText, 1, MAX_MESSAGE - 5);
  SetLength(Result, Length(LText) + 1);
  Move(LText[1], Result[0], Length(LText));
  Result[Length(LText)] := 0;
end;

procedure TQ3RconClient.Rcon;
var
  LData: TBytes;
begin
  LData := Message;
  if Assigned(FSettings.SendToServer) and FSettings.SendToServer(LData) then
    Exit;
  SendToAddress(LData);
end;

procedure TQ3RconClient.SendToAddress(const AData: TBytes);
var
  LHost: string;
  LColon, LPort: Integer;
  LAddress: TNetDatagramAddress;
begin
  LHost := string(FSettings.CVars.VariableString('rconAddress'));
  if LHost = '' then
  begin
    FSettings.Print.Print(AnsiString(SNoAddress + #10));
    Exit;
  end;
  LPort := PORT_SERVER;
  LColon := Pos(':', LHost);
  if LColon > 0 then
  begin
    LPort := StrToIntDef(Copy(LHost, LColon + 1, MaxInt), PORT_SERVER);
    LHost := Copy(LHost, 1, LColon - 1);
  end;
  if not FSettings.Udp.Resolve(LHost, LAddress) then
  begin
    FSettings.Print.Print(AnsiString(SBadServerAddress + #10));
    Exit;
  end;
  LAddress.Port := Word(LPort);
  try
    if not Assigned(FSocket) then
      FSocket := FSettings.Udp.Open(TNetDatagramAddress.AnyHost(0));
    FSocket.Send(LAddress, AData);
  except
    on E: ENetException do
      FSettings.Print.Print(AnsiString(E.Message + #10));
  end;
end;

// MSG_ReadString: up to the end of string; "%" and the characters over 127 become "."
procedure TQ3RconClient.PrintAnswer(const AData: TBytes);
var
  LText: AnsiString;
  LIndex: Integer;
begin
  if (Length(AData) < Length(SPrintHeader)) or
    not CompareMem(@AData[0], @SPrintHeader[1], Length(SPrintHeader)) then
    Exit;
  LText := '';
  for LIndex := Length(SPrintHeader) to High(AData) do
  begin
    if AData[LIndex] = 0 then
      Break;
    if (AData[LIndex] > 127) or (AData[LIndex] = Ord('%')) then
      LText := LText + '.'
    else
      LText := LText + AnsiChar(AData[LIndex]);
  end;
  FSettings.Print.Print(LText);
end;

procedure TQ3RconClient.Frame;
var
  LFrom: TNetDatagramAddress;
  LData: TBytes;
begin
  if not Assigned(FSocket) then
    Exit;
  try
    while FSocket.Receive(LFrom, LData) do
      PrintAnswer(LData);
  except
    on E: ENetException do
      FSettings.Print.Print(AnsiString(E.Message + #10));
  end;
end;

end.
