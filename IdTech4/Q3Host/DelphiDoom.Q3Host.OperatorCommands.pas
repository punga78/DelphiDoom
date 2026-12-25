{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the operator commands of the server    }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): SV_Status_f,    }
{  SV_Kick_f, SV_KickNum_f, SV_ConSay_f, SV_Serverinfo_f, SV_Systeminfo_f,    }
{  SV_DumpUser_f, SV_Ban_f, SV_BanNum_f with SV_GetPlayerByName/Num,          }
{  Info_Print (common.c). Copyright (C) 1999-2005 Id Software, Inc. This unit  }
{  is derived from the Quake III Arena source code and is therefore available  }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.OperatorCommands;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.ServerAdmin.Intf,
  DelphiDoom.Q3Host.BanAuthority.Intf;

type
  /// <summary>
  ///   What the operator of a server types, on its console or by "rcon": who is in, who has to go, a message to
  ///   everybody, the info strings. The name of each command is Argv(0); the methods are registered by the program.
  ///   The texts are printed in the same pieces as the C, which matters for the datagrams of "rcon"
  /// </summary>
  TQ3OperatorCommands = class
  strict private
    const
      MAX_NAME_COLUMN = 16;
      ADDRESS_COLUMN = 22;
      KEY_COLUMN = 20;
    var
      FServer: IQ3ServerAdmin;
      FArguments: IQ3CommandArguments;
      FPrint: IQ3HostConsole;
      FBans: IQ3BanAuthority;
    procedure BanPlayer(ASlot: Integer);
    class function CleanName(const AName: AnsiString): AnsiString; static;
    class function Number(AValue, AWidth: Integer): AnsiString; static;
    procedure Text(const AText: AnsiString);
    procedure Spaces(ACount: Integer);
    procedure PrintInfo(const AInfo: AnsiString);
    procedure PrintStatusLine(ASlot: Integer; const AClient: TQ3AdminClient);
    procedure KickAll(ABotsOnly: Boolean);
    function CheckRunning: Boolean;
    function PlayerByName(out ASlot: Integer): Boolean;
    function PlayerByNumber(out ASlot: Integer): Boolean;
    function KickOne(ASlot: Integer): Boolean;
  public
    /// <summary>
    ///   EArgumentNilException when a dependency is missing; without ABans "banUser" and "banClient" do nothing
    /// </summary>
    constructor Create(const AServer: IQ3ServerAdmin; const AArguments: IQ3CommandArguments;
      const APrint: IQ3HostConsole; const ABans: IQ3BanAuthority = nil);
    /// <summary>"banUser name"</summary>
    procedure BanUser;
    /// <summary>"banClient number"</summary>
    procedure BanClient;
    /// <summary>"status": the table of the players</summary>
    procedure Status;
    /// <summary>"kick name", "kick all", "kick allbots"</summary>
    procedure Kick;
    /// <summary>"clientkick number"</summary>
    procedure ClientKick;
    /// <summary>"say text": a chat line of the console to everybody</summary>
    procedure Say;
    /// <summary>"sectorlist": how many entities each sector of the world tree holds</summary>
    procedure SectorList;
    /// <summary>"serverinfo"</summary>
    procedure ServerInfo;
    /// <summary>"systeminfo"</summary>
    procedure SystemInfo;
    /// <summary>"dumpuser name": the userinfo of a player</summary>
    procedure DumpUser;
  end;

implementation

uses
  DelphiDoom.Console.Q3.Types, DelphiDoom.Q3Host.ServerSnapshots;

const
  SNotRunning: AnsiString = 'Server is not running.'#10;
  SNoPlayer: AnsiString = 'No player specified.'#10;
  SNotOnServer: AnsiString = 'Player %s is not on the server'#10;
  SBadSlotNumber: AnsiString = 'Bad slot number: %s'#10;
  SBadClientSlot: AnsiString = 'Bad client slot: %d'#10;
  SNotActive: AnsiString = 'Client %d is not active'#10;
  SKickUsage: AnsiString = 'Usage: kick <player name>'#10'kick all = kick everyone'#10'kick allbots = kick all bots'#10;
  SKickNumberUsage: AnsiString = 'Usage: kicknum <client number>'#10;
  SDumpUsage: AnsiString = 'Usage: info <userid>'#10;
  SCannotKickHost: AnsiString = 'print "Cannot kick host player'#10'"';
  SBanUsage: AnsiString = 'Usage: banUser <player name>'#10;
  SBanNumberUsage: AnsiString = 'Usage: banClient <client number>'#10;

constructor TQ3OperatorCommands.Create(const AServer: IQ3ServerAdmin; const AArguments: IQ3CommandArguments;
  const APrint: IQ3HostConsole; const ABans: IQ3BanAuthority);
begin
  inherited Create;
  FBans := ABans;
  if not Assigned(AServer) then
    raise EArgumentNilException.Create('AServer');
  if not Assigned(AArguments) then
    raise EArgumentNilException.Create('AArguments');

  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  FServer := AServer;
  FArguments := AArguments;
  FPrint := APrint;
end;

// Q_CleanStr: no color codes and only printable characters
class function TQ3OperatorCommands.CleanName(const AName: AnsiString): AnsiString;
var
  LIndex: Integer;
begin
  Result := '';
  LIndex := 1;
  while LIndex <= Length(AName) do
  begin
    if (AName[LIndex] = '^') and (LIndex < Length(AName)) and (AName[LIndex + 1] <> '^') then
      Inc(LIndex)
    else if AName[LIndex] in [' '..'~'] then
      Result := Result + AName[LIndex];
    Inc(LIndex);
  end;
end;

// "%Ni"
class function TQ3OperatorCommands.Number(AValue, AWidth: Integer): AnsiString;
begin
  Result := AnsiString(Format('%*d', [AWidth, AValue]));
end;

procedure TQ3OperatorCommands.Text(const AText: AnsiString);
begin
  FPrint.Print(AText);
end;

procedure TQ3OperatorCommands.Spaces(ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    Text(' ');
end;

function TQ3OperatorCommands.CheckRunning: Boolean;
begin
  Result := FServer.IsRunning;
  if not Result then
    Text(SNotRunning);
end;

// SV_GetPlayerByName; a message when nobody has the name
function TQ3OperatorCommands.PlayerByName(out ASlot: Integer): Boolean;
var
  LIndex: Integer;
  LName: AnsiString;
  LClient: TQ3AdminClient;
begin
  ASlot := -1;
  if FArguments.Count < 2 then
  begin
    Text(SNoPlayer);
    Exit(False);
  end;
  LName := FArguments.Argv(1);
  for LIndex := 0 to FServer.MaxClients - 1 do
  begin
    LClient := FServer.Client(LIndex);
    if (LClient.Phase <> TQ3ServerClientPhase.Free) and
      (SameText(string(LClient.Name), string(LName)) or SameText(string(CleanName(LClient.Name)), string(LName))) then
    begin
      ASlot := LIndex;
      Exit(True);
    end;
  end;
  Text(AnsiString(Format(string(SNotOnServer), [string(LName)])));
  Result := False;
end;

// SV_GetPlayerByNum
function TQ3OperatorCommands.PlayerByNumber(out ASlot: Integer): Boolean;
var
  LText: AnsiString;
  LIndex: Integer;
begin
  ASlot := -1;
  if FArguments.Count < 2 then
  begin
    Text(SNoPlayer);
    Exit(False);
  end;
  LText := FArguments.Argv(1);
  for LIndex := 1 to Length(LText) do
    if not (LText[LIndex] in ['0'..'9']) then
    begin
      Text(AnsiString(Format(string(SBadSlotNumber), [string(LText)])));
      Exit(False);
    end;
  // an empty argument is 0 as atoi; a number that does not fit an integer is no slot
  ASlot := 0;
  if LText <> '' then
    ASlot := StrToIntDef(string(LText), -1);
  if (ASlot < 0) or (ASlot >= FServer.MaxClients) then
  begin
    Text(AnsiString(Format(string(SBadClientSlot), [ASlot])));
    Exit(False);
  end;
  Result := FServer.Client(ASlot).Phase <> TQ3ServerClientPhase.Free;
  if not Result then
    Text(AnsiString(Format(string(SNotActive), [ASlot])));
end;

// False for the player of the process, who is told to everybody that he stays
function TQ3OperatorCommands.KickOne(ASlot: Integer): Boolean;
begin
  Result := not FServer.Client(ASlot).IsHost;
  if Result then
    FServer.Kick(ASlot)
  else
    FServer.Broadcast(SCannotKickHost);
end;

procedure TQ3OperatorCommands.KickAll(ABotsOnly: Boolean);
var
  LIndex: Integer;
  LClient: TQ3AdminClient;
begin
  for LIndex := 0 to FServer.MaxClients - 1 do
  begin
    LClient := FServer.Client(LIndex);
    if (LClient.Phase = TQ3ServerClientPhase.Free) or LClient.IsHost or (ABotsOnly and not LClient.IsBot) then
      Continue;
    FServer.Kick(LIndex);
  end;
end;

procedure TQ3OperatorCommands.Kick;
var
  LSlot: Integer;
begin
  if not CheckRunning then
    Exit;
  if FArguments.Count <> 2 then
  begin
    Text(SKickUsage);
    Exit;
  end;
  if PlayerByName(LSlot) then
    KickOne(LSlot)
  else if SameText(string(FArguments.Argv(1)), 'all') then
    KickAll(False)
  else if SameText(string(FArguments.Argv(1)), 'allbots') then
    KickAll(True);
end;

procedure TQ3OperatorCommands.ClientKick;
var
  LSlot: Integer;
begin
  if not CheckRunning then
    Exit;
  if FArguments.Count <> 2 then
    Text(SKickNumberUsage)
  else if PlayerByNumber(LSlot) then
    KickOne(LSlot);
end;

// SV_Ban_f and SV_BanNum_f after the player is found
procedure TQ3OperatorCommands.BanPlayer(ASlot: Integer);
var
  LClient: TQ3AdminClient;
begin
  LClient := FServer.Client(ASlot);
  if LClient.IsHost then
    FServer.Broadcast(SCannotKickHost)
  else if Assigned(FBans) then
    FBans.Ban(LClient.Address, LClient.Name);
end;

procedure TQ3OperatorCommands.BanUser;
var
  LSlot: Integer;
begin
  if not CheckRunning then
    Exit;
  if FArguments.Count <> 2 then
    Text(SBanUsage)
  else if PlayerByName(LSlot) then
    BanPlayer(LSlot);
end;

procedure TQ3OperatorCommands.BanClient;
var
  LSlot: Integer;
begin
  if not CheckRunning then
    Exit;
  if FArguments.Count <> 2 then
    Text(SBanNumberUsage)
  else if PlayerByNumber(LSlot) then
    BanPlayer(LSlot);
end;

procedure TQ3OperatorCommands.PrintStatusLine(ASlot: Integer; const AClient: TQ3AdminClient);
begin
  Text(Number(ASlot, 3) + ' ');
  Text(Number(AClient.Score, 5) + ' ');
  case AClient.Phase of
    TQ3ServerClientPhase.Connected:
      Text('CNCT ');
    TQ3ServerClientPhase.Zombie:
      Text('ZMBI ');
  else
    if AClient.Ping < 9999 then
      Text(Number(AClient.Ping, 4) + ' ')
    else
      Text('9999 ');
  end;
  Text(AClient.Name);
  Text('^7');
  Spaces(MAX_NAME_COLUMN - Length(AClient.Name));
  Text(Number(FServer.Time - AClient.LastPacketTime, 7) + ' ');
  Text(AClient.AddressText);
  Spaces(ADDRESS_COLUMN - Length(AClient.AddressText));
  Text(Number(AClient.QPort, 5));
  Text(' ' + Number(AClient.Rate, 5));
  Text(#10);
end;

procedure TQ3OperatorCommands.Status;
var
  LIndex: Integer;
  LClient: TQ3AdminClient;
begin
  if not CheckRunning then
    Exit;
  Text('map: ' + FServer.MapName + #10);
  Text('num score ping name            lastmsg address               qport rate'#10);
  Text('--- ----- ---- --------------- ------- --------------------- ----- -----'#10);
  for LIndex := 0 to FServer.MaxClients - 1 do
  begin
    LClient := FServer.Client(LIndex);
    if LClient.Phase <> TQ3ServerClientPhase.Free then
      PrintStatusLine(LIndex, LClient);
  end;
  Text(#10);
end;

// SV_SectorList_f (sv_world.c): all the nodes, also the ones the tree of the level does not use
procedure TQ3OperatorCommands.SectorList;
var
  LCounts: TArray<Integer>;
  LSector: Integer;
begin
  LCounts := FServer.SectorEntityCounts;
  for LSector := 0 to High(LCounts) do
    Text(AnsiString(Format('sector %d: %d entities'#10, [LSector, LCounts[LSector]])));
end;

procedure TQ3OperatorCommands.Say;
var
  LText: AnsiString;
begin
  if not CheckRunning or (FArguments.Count < 2) then
    Exit;
  LText := FArguments.Args;
  if (LText <> '') and (LText[1] = '"') then
    LText := Copy(LText, 2, Length(LText) - 2);
  // text[1024]
  FServer.Broadcast('chat "' + Copy('console: ' + LText, 1, 1023) + #10'"');
end;

// Info_Print: a key in a column of 20 characters, then the value
procedure TQ3OperatorCommands.PrintInfo(const AInfo: AnsiString);
var
  LIndex, LStart: Integer;
  LKey: AnsiString;

  function Token: AnsiString;
  begin
    LStart := LIndex;
    while (LIndex <= Length(AInfo)) and (AInfo[LIndex] <> '\') do
      Inc(LIndex);
    Result := Copy(AInfo, LStart, LIndex - LStart);
  end;

begin
  LIndex := 1;
  if (AInfo <> '') and (AInfo[1] = '\') then
    LIndex := 2;
  while LIndex <= Length(AInfo) do
  begin
    LKey := Token;
    while Length(LKey) < KEY_COLUMN do
      LKey := LKey + ' ';
    Text(LKey);
    if LIndex > Length(AInfo) then
    begin
      Text('MISSING VALUE'#10);
      Exit;
    end;
    Inc(LIndex);
    LKey := Token;
    if LIndex <= Length(AInfo) then
      Inc(LIndex);
    Text(LKey + #10);
  end;
end;

procedure TQ3OperatorCommands.ServerInfo;
begin
  Text('Server info settings:'#10);
  PrintInfo(FServer.InfoString(Q3_CVAR_SERVERINFO));
end;

procedure TQ3OperatorCommands.SystemInfo;
begin
  Text('System info settings:'#10);
  PrintInfo(FServer.InfoString(Q3_CVAR_SYSTEMINFO));
end;

procedure TQ3OperatorCommands.DumpUser;
var
  LSlot: Integer;
begin
  if not CheckRunning then
    Exit;
  if FArguments.Count <> 2 then
  begin
    Text(SDumpUsage);
    Exit;
  end;
  if not PlayerByName(LSlot) then
    Exit;
  Text('userinfo'#10);
  Text('--------'#10);
  PrintInfo(FServer.Client(LSlot).Userinfo);
end;

end.
