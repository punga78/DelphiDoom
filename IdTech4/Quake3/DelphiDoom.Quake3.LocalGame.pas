{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the game of the process                     }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_MapLoading,  }
{  CL_Disconnect_f, CL_Frame (cl_main.c) and SV_Map_f (sv_ccmds.c). Copyright  }
{  (C) 1999-2005 Id Software, Inc. This unit is derived from the Quake III     }
{  Arena source code and is therefore available under the GNU General Public   }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.LocalGame;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.ClientUi.Intf,
  DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.LocalGame.Intf;

type
  /// <summary>
  ///   What the game of the process works with. The C has one console; here the client and the server have one each,
  ///   so what a menu says (the variables of the game, "map", "addbot") is carried from the one to the other
  /// </summary>
  TQ3LocalGameSettings = record
    /// <summary>The arguments of the console of the client, which runs the commands</summary>
    Arguments: IQ3CommandArguments;
    ClientCVars: IQ3CVarSystem;
    ServerCVars: IQ3CVarSystem;
    ServerBuffer: IQ3CommandBuffer;
    Print: IQ3HostConsole;
    /// <summary>The ui of the client, nil while there is none</summary>
    Ui: TFunc<IQ3ClientUi>;
    Phase: TFunc<TQ3DummyClientPhase>;
    ServerRunning: TFunc<Boolean>;
    /// <summary>True when the game files have the level (maps/name.bsp)</summary>
    LevelExists: TFunc<AnsiString, Boolean>;
    /// <summary>Draws the connection screen once</summary>
    ShowConnecting: TProc;
    /// <summary>Ends the game: cgame, the client and the server; a new server waits for the next "map"</summary>
    Shutdown: TProc;
    /// <summary>Ends the program</summary>
    Quit: TProc;
    /// <summary>The game files have the ui: without it there is no menu to go back to</summary>
    HasMainMenu: Boolean;
    /// <summary>May be nil: the variables of the server are then not copied to the client</summary>
    Mirror: IQ3ServerCvarMirror;
    /// <summary>May be nil: true while the game is on a server across the network</summary>
    RemoteActive: TFunc<Boolean>;
    /// <summary>Asks to leave the server across the network; given with RemoteActive</summary>
    LeaveRemote: TProc;
    /// <summary>May be nil: SCR_StopCinematic, the first thing CL_Disconnect_f does</summary>
    StopCinematic: TProc;
  end;

  /// <summary>IQ3LocalGame over the two consoles of the process</summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3LocalGame = class(TInterfacedObject, IQ3LocalGame)
  strict private
    FSettings: TQ3LocalGameSettings;
    FMapPending: Boolean;
    FDisconnectRequested: Boolean;
    procedure Map;
    procedure SinglePlayerMap;
    procedure AddBot;
    procedure MapRestart;
    procedure ClientKick;
    procedure SectorList;
    procedure KillServer;
    procedure ForwardToServer(const AName: AnsiString);
    procedure Disconnect;
    procedure StartMap(ASinglePlayer: Boolean);
    function IsRemote: Boolean;
    procedure CarryVariables;
    procedure SetServerVariable(const AName, AValue: AnsiString);
    class function Quote(const AWord: AnsiString): AnsiString; static;
  public
    /// <summary>EArgumentNilException when something of the settings is missing</summary>
    constructor Create(const ASettings: TQ3LocalGameSettings);
    /// <inheritdoc/>
    function Situation: TQ3Situation;
    /// <inheritdoc/>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <inheritdoc/>
    procedure Frame;
  end;

implementation

const
  // gametype_t: GT_FFA and GT_SINGLE_PLAYER
  GAMETYPE_FREE_FOR_ALL: AnsiString = '0';
  GAMETYPE_SINGLE_PLAYER = 2;
  // the variables of a game the menus of ui.qvm set before "map"
  CARRIED_VARIABLES: array[0..8] of AnsiString = ('g_gametype', 'sv_maxclients', 'timelimit', 'fraglimit',
    'capturelimit', 'g_friendlyfire', 'g_doWarmup', 'g_spSkill', 'sv_hostname');
  SMapUsage: AnsiString = 'map <mapname> : start a new map'#10;
  SNoServer: AnsiString = 'Server is not running.'#10;

{ TQ3LocalGame }

constructor TQ3LocalGame.Create(const ASettings: TQ3LocalGameSettings);
begin
  inherited Create;
  if not Assigned(ASettings.Arguments) or not Assigned(ASettings.ClientCVars) or
    not Assigned(ASettings.ServerCVars) or not Assigned(ASettings.ServerBuffer) or not Assigned(ASettings.Print) then
    raise EArgumentNilException.Create('ASettings');
  if not Assigned(ASettings.Ui) or not Assigned(ASettings.Phase) or not Assigned(ASettings.ServerRunning) or
    not Assigned(ASettings.ShowConnecting) or not Assigned(ASettings.Shutdown) or not Assigned(ASettings.Quit) or
    not Assigned(ASettings.LevelExists) then
    raise EArgumentNilException.Create('ASettings');
  FSettings := ASettings;
end;

class function TQ3LocalGame.Quote(const AWord: AnsiString): AnsiString;
begin
  Result := AWord;
  if (AWord = '') or (Pos(AnsiString(' '), AWord) > 0) or (Pos(AnsiString(';'), AWord) > 0) then
    Result := '"' + AWord + '"';
end;

procedure TQ3LocalGame.Register(const ACommands: IQ3CommandRegistry);
begin
  if not Assigned(ACommands) then
    raise EArgumentNilException.Create('ACommands');
  ACommands.AddCommand('map', Map);
  ACommands.AddCommand('spmap', SinglePlayerMap);
  ACommands.AddCommand('addbot', AddBot);
  ACommands.AddCommand('map_restart', MapRestart);
  ACommands.AddCommand('clientkick', ClientKick);
  ACommands.AddCommand('sectorlist', SectorList);
  ACommands.AddCommand('killserver', KillServer);
  ACommands.AddCommand('disconnect', Disconnect);
end;

function TQ3LocalGame.IsRemote: Boolean;
begin
  Result := Assigned(FSettings.RemoteActive) and FSettings.RemoteActive();
end;

function TQ3LocalGame.Situation: TQ3Situation;
var
  LRunning: Boolean;
begin
  // on a server across the network the client is in the game or on its way there
  if IsRemote then
  begin
    FMapPending := False;
    if FSettings.Phase() = TQ3DummyClientPhase.Playing then
      Exit(TQ3Situation.Session);
    Exit(TQ3Situation.Connecting);
  end;
  LRunning := FSettings.ServerRunning();
  // the line ran: the server is up, or the level was not there
  if FMapPending and (LRunning or (FSettings.ServerBuffer.Pending = '')) then
    FMapPending := False;
  if LRunning then
  begin
    if FSettings.Phase() = TQ3DummyClientPhase.Playing then
      Result := TQ3Situation.Session
    else
      Result := TQ3Situation.Connecting;
  end
  else if FMapPending then
    Result := TQ3Situation.Connecting
  else if FSettings.HasMainMenu then
    Result := TQ3Situation.Disconnected
  else
    Result := TQ3Situation.Session;
end;

// while the server does not run a latched variable takes its value at once
procedure TQ3LocalGame.SetServerVariable(const AName, AValue: AnsiString);
begin
  if FSettings.ServerRunning() then
    FSettings.ServerCVars.Set2(AName, AValue, False)
  else
    FSettings.ServerCVars.SetValueText(AName, AValue);
end;

procedure TQ3LocalGame.CarryVariables;
var
  LName: AnsiString;
begin
  for LName in CARRIED_VARIABLES do
    if Assigned(FSettings.ClientCVars.Find(LName)) then
      SetServerVariable(LName, FSettings.ClientCVars.VariableString(LName));
end;

procedure TQ3LocalGame.Map;
begin
  StartMap(False);
end;

procedure TQ3LocalGame.SinglePlayerMap;
begin
  StartMap(True);
end;

// CL_MapLoading, then SV_Map_f on the console of the server
procedure TQ3LocalGame.StartMap(ASinglePlayer: Boolean);
var
  LUi: IQ3ClientUi;
  LName: AnsiString;
begin
  if FSettings.Arguments.Count < 2 then
  begin
    FSettings.Print.Print(SMapUsage);
    Exit;
  end;
  // the arguments are read before ui runs, which tokenizes in them
  LName := FSettings.Arguments.Argv(1);
  // SV_Map_f: a typo does not end the game
  if not FSettings.LevelExists(LName) then
  begin
    FSettings.Print.Print('Can''t find map maps/' + LName + '.bsp'#10);
    Exit;
  end;
  // SV_Map_f of a client of another server: it leaves it (the server of the process is new before "map" runs)
  if IsRemote then
    FSettings.LeaveRemote();
  LUi := FSettings.Ui();
  // cls.keyCatchers = 0: the menu goes
  if Assigned(LUi) and LUi.IsRunning then
    LUi.OpenMenu(Q3_UIMENU_NONE);
  CarryVariables;
  if ASinglePlayer then
  begin
    SetServerVariable('g_gametype', AnsiString(IntToStr(GAMETYPE_SINGLE_PLAYER)));
    SetServerVariable('g_doWarmup', '0');
    SetServerVariable('sv_maxclients', '8');
  end
  else if FSettings.ServerCVars.VariableIntegerValue('g_gametype') = GAMETYPE_SINGLE_PLAYER then
    SetServerVariable('g_gametype', GAMETYPE_FREE_FOR_ALL);
  FSettings.ServerBuffer.AddText('map ' + Quote(LName) + #10);
  FMapPending := True;
  if FSettings.Phase() <> TQ3DummyClientPhase.Playing then
    FSettings.ShowConnecting();
end;

// the menu that starts a server adds its bots from the console of the client; they are commands of the game
procedure TQ3LocalGame.AddBot;
begin
  ForwardToServer('addbot');
end;

// "Restart arena" of the menu of the game
procedure TQ3LocalGame.MapRestart;
begin
  ForwardToServer('map_restart');
end;

// "Remove bots" of the menu of the game
procedure TQ3LocalGame.ClientKick;
begin
  ForwardToServer('clientkick');
end;

// the C has one console: these two of the server are typed in the window too
procedure TQ3LocalGame.SectorList;
begin
  ForwardToServer('sectorlist');
end;

procedure TQ3LocalGame.KillServer;
begin
  ForwardToServer('killserver');
end;

procedure TQ3LocalGame.ForwardToServer(const AName: AnsiString);
var
  LLine: AnsiString;
  LIndex: Integer;
begin
  if not FMapPending and not FSettings.ServerRunning() then
  begin
    FSettings.Print.Print(SNoServer);
    Exit;
  end;
  LLine := AName;
  for LIndex := 1 to FSettings.Arguments.Count - 1 do
    LLine := LLine + ' ' + Quote(FSettings.Arguments.Argv(LIndex));
  FSettings.ServerBuffer.AddText(LLine + #10);
end;

// "Leave arena": it may run while cgame draws, so only the request is noted here
procedure TQ3LocalGame.Disconnect;
begin
  if Assigned(FSettings.StopCinematic) then
    FSettings.StopCinematic();
  if IsRemote then
    FSettings.LeaveRemote()
  else if not FSettings.HasMainMenu then
    FSettings.Quit()
  else if FSettings.ServerRunning() then
    FDisconnectRequested := True;
end;

procedure TQ3LocalGame.Frame;
begin
  if FDisconnectRequested then
  begin
    FDisconnectRequested := False;
    FMapPending := False;
    FSettings.Shutdown();
  end;
  // after the disconnect: the menus see at once that the server does not run
  if Assigned(FSettings.Mirror) then
    FSettings.Mirror.Update;
end;

end.
