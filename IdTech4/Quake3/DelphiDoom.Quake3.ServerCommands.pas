{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the console commands of the server          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): SV_Map_f,       }
{  SV_MapRestart_f, SV_Heartbeat_f (sv_ccmds.c) and Com_Quit_f (common.c).    }
{  "status", "kick", "say" and the info commands are TQ3OperatorCommands.      }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.ServerCommands;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.Server,
  DelphiDoom.Q3Host.OperatorCommands, DelphiDoom.Q3Host.BanAuthority.Intf;

type
  /// <summary>
  ///   The commands a server needs: map, devmap, spmap, spdevmap, map_restart, kick, banUser, banClient,
  ///   clientkick, status, serverinfo,
  ///   systeminfo, dumpuser, sectorlist, killserver, heartbeat, quit and, on a dedicated server, say. "addbot" and the other commands of the
  ///   game are not here: they reach qagame as GAME_CONSOLE_COMMAND when nobody else takes the line.
  ///   The commands are methods because the registry takes a procedure of object
  /// </summary>
  TQ3ServerCommands = class
  strict private
    FRegistry: IQ3CommandRegistry;
    FArguments: IQ3CommandArguments;
    FCVars: IQ3CVarSystem;
    FServer: TQ3Server;
    FPrint: IQ3HostConsole;
    FQuitRequested: Boolean;
    FMapFailed: Boolean;
    FOnQuit: TProc;
    FOperator: TQ3OperatorCommands;
    FDedicated: Boolean;
    FKillRequested: Boolean;
  public
    /// <summary>
    ///   The commands are registered at once; AOnQuit is called by "quit" (it may be nil). ADedicated registers "say"
    ///   (com_dedicated). ABans is the authorize server of "banUser"; without it the name never resolves
    /// </summary>
    constructor Create(const ARegistry: IQ3CommandRegistry; const AArguments: IQ3CommandArguments;
      const ACVars: IQ3CVarSystem; const AServer: TQ3Server; const APrint: IQ3HostConsole; const AOnQuit: TProc;
      ADedicated: Boolean; const ABans: IQ3BanAuthority = nil);
    destructor Destroy; override;
    /// <summary>
    ///   SV_Map_f for "map", "devmap", "spmap" and "spdevmap": a level that is not there is a failure of the program
    ///   when no game runs
    /// </summary>
    procedure Map;
    /// <summary>SV_MapRestart_f: with the delay in seconds that is the first argument (default 5)</summary>
    procedure MapRestart;

    /// <summary>How many players and how many bots are connected (zombies and free slots are not counted)</summary>
    procedure CountClients(out APlayers, ABots: Integer);
    /// <summary>Com_Quit_f</summary>
    procedure Quit;
    /// <summary>SV_Heartbeat_f: the next frame sends a heartbeat to the masters (nothing without a resolver)</summary>
    procedure Heartbeat;
    /// <summary>
    ///   SV_KillServer_f: the game is shut down by the program out of this command (it may be the command of a
    ///   datagram of "rcon", or a command of the server that goes away with it); nothing when no game runs
    /// </summary>
    procedure KillServer;
    /// <summary>True, once, after a "killserver"</summary>
    function TakeKillRequest: Boolean;
    /// <summary>True once "quit" has run</summary>
    property QuitRequested: Boolean read FQuitRequested;
    /// <summary>True when a "map" command without a running game named a level that is not in the game files</summary>
    property MapFailed: Boolean read FMapFailed;
  end;

implementation

uses
  System.Math, DelphiDoom.Console.Q3.Types, DelphiDoom.Q3Host.ServerSnapshots, DelphiDoom.Q3Host.ServerAdmin,
  DelphiDoom.Q3Host.AuthorizeBan;

const
  // MAX_CLIENTS of the server
  MAX_CLIENTS = 64;
  // gametype_t
  GAMETYPE_FREE_FOR_ALL = 0;
  GAMETYPE_SINGLE_PLAYER = 2;

{ TQ3ServerCommands }

constructor TQ3ServerCommands.Create(const ARegistry: IQ3CommandRegistry; const AArguments: IQ3CommandArguments;
  const ACVars: IQ3CVarSystem; const AServer: TQ3Server; const APrint: IQ3HostConsole; const AOnQuit: TProc;
  ADedicated: Boolean; const ABans: IQ3BanAuthority);
var
  LBans: IQ3BanAuthority;
begin
  inherited Create;
  LBans := ABans;
  if not Assigned(LBans) then
    LBans := TQ3AuthorizeBan.Create(nil, nil, APrint);
  FOperator := TQ3OperatorCommands.Create(TQ3ServerAdmin.Create(AServer, ACVars), AArguments, APrint, LBans);
  FDedicated := ADedicated;
  FRegistry := ARegistry;
  FArguments := AArguments;
  FCVars := ACVars;
  FServer := AServer;
  FPrint := APrint;
  FOnQuit := AOnQuit;
  FRegistry.AddCommand('map', Map);
  FRegistry.AddCommand('devmap', Map);
  FRegistry.AddCommand('spmap', Map);
  FRegistry.AddCommand('spdevmap', Map);
  FRegistry.AddCommand('map_restart', MapRestart);
  FRegistry.AddCommand('kick', FOperator.Kick);
  FRegistry.AddCommand('clientkick', FOperator.ClientKick);
  FRegistry.AddCommand('banUser', FOperator.BanUser);
  FRegistry.AddCommand('banClient', FOperator.BanClient);
  FRegistry.AddCommand('status', FOperator.Status);
  FRegistry.AddCommand('serverinfo', FOperator.ServerInfo);
  FRegistry.AddCommand('systeminfo', FOperator.SystemInfo);
  FRegistry.AddCommand('dumpuser', FOperator.DumpUser);
  if FDedicated then
    FRegistry.AddCommand('say', FOperator.Say);
  FRegistry.AddCommand('quit', Quit);
  FRegistry.AddCommand('heartbeat', Heartbeat);
  FRegistry.AddCommand('sectorlist', FOperator.SectorList);
  FRegistry.AddCommand('killserver', KillServer);
end;

destructor TQ3ServerCommands.Destroy;
begin
  FRegistry.RemoveCommand('map');
  FRegistry.RemoveCommand('devmap');
  FRegistry.RemoveCommand('spmap');
  FRegistry.RemoveCommand('spdevmap');
  FRegistry.RemoveCommand('map_restart');
  FRegistry.RemoveCommand('kick');
  FRegistry.RemoveCommand('clientkick');
  FRegistry.RemoveCommand('banUser');
  FRegistry.RemoveCommand('banClient');
  FRegistry.RemoveCommand('status');
  FRegistry.RemoveCommand('serverinfo');
  FRegistry.RemoveCommand('systeminfo');
  FRegistry.RemoveCommand('dumpuser');
  if FDedicated then
    FRegistry.RemoveCommand('say');
  FRegistry.RemoveCommand('quit');
  FRegistry.RemoveCommand('heartbeat');
  FRegistry.RemoveCommand('sectorlist');
  FRegistry.RemoveCommand('killserver');
  FOperator.Free;
  inherited Destroy;
end;

procedure TQ3ServerCommands.Map;
var
  LCommand, LName: AnsiString;
  LSinglePlayer, LCheats: Boolean;
begin
  if FArguments.Count < 2 then
  begin
    FPrint.Print('map <mapname> : start a new map'#10);
    Exit;
  end;
  LCommand := AnsiString(LowerCase(string(FArguments.Argv(0))));
  LName := FArguments.Argv(1);
  // SV_Map_f: the level must exist before any variable changes
  if not FServer.CheckMap(LName) then
  begin
    FMapFailed := FMapFailed or not FServer.IsRunning;
    Exit;
  end;
  // force latched values to get set
  FCVars.Get('g_gametype', '0', Q3_CVAR_SERVERINFO or Q3_CVAR_USERINFO or Q3_CVAR_LATCH);
  LSinglePlayer := Copy(LCommand, 1, 2) = 'sp';
  // as in the C "spdevmap" takes the single player branch and has no cheats
  LCheats := LCommand = 'devmap';
  if LSinglePlayer then
  begin
    FCVars.SetNumber('g_gametype', GAMETYPE_SINGLE_PLAYER);
    FCVars.SetNumber('g_doWarmup', 0);
    FCVars.SetLatched('sv_maxclients', '8');
  end
  else if FCVars.VariableIntegerValue('g_gametype') = GAMETYPE_SINGLE_PLAYER then
    FCVars.SetNumber('g_gametype', GAMETYPE_FREE_FOR_ALL);
  if not FServer.Map(LName, LSinglePlayer or LCheats, LCheats) and not FServer.IsRunning then
    FMapFailed := True;
end;

procedure TQ3ServerCommands.MapRestart;
var
  LDelay: Integer;
begin
  LDelay := 5;
  if FArguments.Count > 1 then
    LDelay := StrToIntDef(string(FArguments.Argv(1)), 0);
  FServer.MapRestart(LDelay);
end;



procedure TQ3ServerCommands.CountClients(out APlayers, ABots: Integer);
var
  LSlot: Integer;
begin
  APlayers := 0;
  ABots := 0;
  if not FServer.IsRunning then
    Exit;
  for LSlot := 0 to Min(MAX_CLIENTS, FCVars.VariableIntegerValue('sv_maxclients')) - 1 do
    if FServer.ClientPhase[LSlot] >= TQ3ServerClientPhase.Connected then
      if FServer.ClientIsBot[LSlot] then
        Inc(ABots)
      else
        Inc(APlayers);
end;



procedure TQ3ServerCommands.Heartbeat;
begin
  FServer.RequestHeartbeat;
end;

procedure TQ3ServerCommands.KillServer;
begin
  if FServer.IsRunning then
    FKillRequested := True;
end;

function TQ3ServerCommands.TakeKillRequest: Boolean;
begin
  Result := FKillRequested;
  FKillRequested := False;
end;

procedure TQ3ServerCommands.Quit;
begin
  FQuitRequested := True;
  if Assigned(FOnQuit) then
    FOnQuit();
end;

end.
