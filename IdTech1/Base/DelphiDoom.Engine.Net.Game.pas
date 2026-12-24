{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the loop of the game around IdTech1\Net                }
{  Copyright (C) 2004-2023 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Net.Game;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  d_ticcmd,
  DelphiDoom.Clock.Intf,
  DelphiDoom.Logging.Intf,
  DelphiDoom.GameState.Intf,
  DelphiDoom.Net.Transport.Intf,
  DelphiDoom.Net.Intf,
  DelphiDoom.Engine.Console.Intf,
  DelphiDoom.Engine.Net.Intf,
  DelphiDoom.Engine.Shutdown.Intf,
  DelphiDoom.Engine.Net.Services;

type
  /// <summary>
  ///   NetUpdate, D_CheckNetGame, D_RunMultipleTicks, D_RunSingleTick, D_QuitNetGame and the
  ///   consistency of the old d_net.pas: the packets, the nodes, the buffers of the commands and
  ///   the decisions of how many tics to run belong to IdTech1\Net; this class gives the game its own
  ///   loop around them (the tickers of the menu, the console and the game, the display, the
  ///   interpolation)
  /// </summary>
  TEngineNetGame = class(TInterfacedObject, IEngineNetGame)
  strict private
    FClock: IClock;
    FLog: ILog;
    FGame: IGameContext;
    FConsole: IEngineConsole;
    FEndScreenTick: TProc;
    FShutdown: IEngineShutdown;
    FServices: TEngineNetServices;
    FServicesReference: IInterface;
    FSync: INetTicSync;
    FPlanner: INetTicPlanner;
    FConsistency: INetConsistency;
    procedure CheckStarted;
    procedure ClearDuplicatedCommand(const APlayer, ABuffer: Integer);
    procedure ArbitrateStart;
    procedure Fail(const AException: Exception);
  public
    /// <summary>
    ///   Receives the clock, the log, the game context, the console, the end screen tic and the shutdown service, all
    ///   required: raises EArgumentNilException when any is nil. AEndScreenTick is run with the menu and console
    ///   tickers; in Hexen it is an empty procedure.
    /// </summary>
    /// <param name="AEndScreenTick">
    ///   The tic of the end screen (ENDOOM), run with the tickers of the menu and the console;
    ///   an empty procedure in Hexen, that has no end screen
    /// </param>
    /// <param name="AShutdown">Stops the game on a network error (I_Error)</param>
    /// <remarks>Raises EArgumentNilException if one of them is nil</remarks>
    constructor Create(const AClock: IClock; const ALog: ILog; const AGame: IGameContext;
      const AConsole: IEngineConsole; const AEndScreenTick: TProc;
      const AShutdown: IEngineShutdown);
    /// <summary>
    ///   Replaces D_CheckNetGame: initializes the network options, copies the console player and ticdup into the game
    ///   session, creates the network services, the winsock transport (only in a net game), the tic synchronizer, the
    ///   planner and the consistency tracker. In a net game it sets autostart and arbitrates the start settings; then
    ///   marks the nodes as players in game. Library errors stop the game.
    /// </summary>
    procedure Start;
    /// <summary>
    ///   Drops the references to the synchronizer, the planner, the consistency tracker and the services so the
    ///   network objects are freed; the net game must be started again before use.
    /// </summary>
    procedure Shutdown;
    /// <summary>
    ///   Replaces NetUpdate: passes the singletics flag of d_main to the synchronizer and lets it exchange packets
    ///   and build the local command. Stops the game if the network was not started or a network exception is raised.
    /// </summary>
    procedure Update;
    /// <summary>
    ///   Replaces D_QuitNetGame: tells the other nodes that this one leaves, but only in a net game with a user game,
    ///   a valid console player and no demo playback; otherwise it does nothing.
    /// </summary>
    procedure Quit;
    /// <summary>
    ///   Replaces D_RunMultipleTicks: asks the planner how many tics to run, waits for them while giving the menu a
    ///   chance and drawing interpolated frames, then runs each tic ticdup times (R_Ticker, end screen, menu,
    ///   console, G_Ticker, increment of gametic) clearing one-shot command fields on duplicated tics, and finally
    ///   redraws. Library errors stop the game.
    /// </summary>
    procedure RunMultipleTics;
    /// <summary>
    ///   Replaces D_RunSingleTick for the single player loop: builds one tic, advances the demo if requested, runs
    ///   R_Ticker, the end screen, menu and console tickers and G_Ticker, increments gametic, ends the tic and draws
    ///   a frame with D_Display.
    /// </summary>
    procedure RunSingleTic;
    /// <summary>
    ///   Returns the consistency value the console player must send for the tic being made, computed by the tracker
    ///   from the console player and the current MakeTic of the synchronizer.
    /// </summary>
    function ExpectedConsistency: SmallInt;
    /// <summary>
    ///   Compares AReceived, the consistency value sent by APlayer, with ALocalValue for the current gametic through
    ///   the tracker; a mismatch raises a network exception that stops the game.
    /// </summary>
    procedure VerifyConsistency(const APlayer: Integer; const AReceived: SmallInt;
      const ALocalValue: Integer);
    /// <summary>
    ///   Copies the ticcmd of APlayer stored in the synchronizer buffer ABuffer into the record ACommand points to.
    ///   Stops the game if the network was not started.
    /// </summary>
    procedure GetCommand(const APlayer, ABuffer: Integer; const ACommand: Pticcmd_t);
  end;

implementation

uses
  d_delphi,
  doomdef,
  d_player,
  d_net,
  d_net_h,
  m_menu,
  i_startup,
  i_system,
  i_net,
  d_main,
  d_event,
  r_intrpl,
  r_main,
  p_mobj_h,
{$IFDEF DOOM_OR_STRIFE}
  p_local,
{$ENDIF}
{$IFDEF HEXEN}
  g_demo,
{$ENDIF}
  g_game,
  DelphiDoom.Net.Transport.Types,
  DelphiDoom.Net.Types,
  DelphiDoom.Net.Factory;

const
  SClockIsNil = 'TEngineNetGame: the clock is nil';
  SLogIsNil = 'TEngineNetGame: the log is nil';
  SGameIsNil = 'TEngineNetGame: the context of the game is nil';
  SConsoleIsNil = 'TEngineNetGame: the console is nil';
  SEndScreenTickIsNil = 'TEngineNetGame: the tic of the end screen is nil';
  SNotStarted = 'The network is not started (D_CheckNetGame was not called)';
  SArbitrateFailed = 'D_ArbitrateNetStart(): ';

{ TEngineNetGame }

constructor TEngineNetGame.Create(const AClock: IClock; const ALog: ILog;
  const AGame: IGameContext; const AConsole: IEngineConsole; const AEndScreenTick: TProc;
  const AShutdown: IEngineShutdown);
begin
  inherited Create;
  if not Assigned(AShutdown) then
    raise EArgumentNilException.Create('AShutdown');
  FShutdown := AShutdown;
  if not Assigned(AClock) then
    raise EArgumentNilException.Create(SClockIsNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SLogIsNil);
  if not Assigned(AGame) then
    raise EArgumentNilException.Create(SGameIsNil);
  if not Assigned(AConsole) then
    raise EArgumentNilException.Create(SConsoleIsNil);
  if not Assigned(AEndScreenTick) then
    raise EArgumentNilException.Create(SEndScreenTickIsNil);
  FClock := AClock;
  FLog := ALog;
  FGame := AGame;
  FConsole := AConsole;
  FEndScreenTick := AEndScreenTick;
end;

// The library does not stop the program: its errors end here
procedure TEngineNetGame.Fail(const AException: Exception);
begin
  if AException is ENetVersionMismatchException then
    FShutdown.Fail(TNetLoopState.S_ERR_DIF_NET)
  else
    FShutdown.Fail(AException.Message);
end;

procedure TEngineNetGame.CheckStarted;
begin
  if not Assigned(FSync) then
    FShutdown.Fail(SNotStarted);
end;

procedure TEngineNetGame.Update;
begin
  CheckStarted;
  try
    FSync.SingleTics := TMainRoutines.singletics;
    FSync.NetUpdate;
  except
    on E: ENetException do
      Fail(E);
  end;
end;

function TEngineNetGame.ExpectedConsistency: SmallInt;
begin
  CheckStarted;
  Result := FConsistency.Expected(TGameSession.ConsolePlayer, FSync.MakeTic);
end;

procedure TEngineNetGame.VerifyConsistency(const APlayer: Integer; const AReceived: SmallInt;
  const ALocalValue: Integer);
begin
  CheckStarted;
  try
    // g_game.gametic: a method of the class could hide the global of the same name
    FConsistency.Verify(APlayer, TGameSession.GameTic, AReceived, ALocalValue);
  except
    on E: ENetException do
      Fail(E);
  end;
end;

procedure TEngineNetGame.GetCommand(const APlayer, ABuffer: Integer; const ACommand: Pticcmd_t);
var
  LBytes: TBytes;
begin
  CheckStarted;
  try
    LBytes := FSync.NetCommand(APlayer, ABuffer);
  except
    on E: ENetException do
      Fail(E);
  end;
  Move(LBytes[0], ACommand^, SizeOf(ticcmd_t));
end;

// A command that is run again for a duplicated tic does not repeat what must happen only once
procedure TEngineNetGame.ClearDuplicatedCommand(const APlayer, ABuffer: Integer);
var
  LCommand: ticcmd_t;
  LBytes: TBytes;
begin
  GetCommand(APlayer, ABuffer, @LCommand);
  LCommand.chatchar := 0;
  LCommand.commands := 0;
  if LCommand.buttons and BT_SPECIAL <> 0 then
    LCommand.buttons := 0;
  SetLength(LBytes, SizeOf(ticcmd_t));
  Move(LCommand, LBytes[0], SizeOf(ticcmd_t));
  try
    FSync.SetNetCommand(APlayer, ABuffer, LBytes);
  except
    on E: ENetException do
      Fail(E);
  end;
end;

// The key player sends what it has, the others take it
procedure TEngineNetGame.ArbitrateStart;
var
  LInfo: TNetSetupInfo;
begin
  if TGameSession.ConsolePlayer <> 0 then
    TStartupConsoleRoutines.SUC_StartingNetwork('listening for network start info...')
  else
    TStartupConsoleRoutines.SUC_StartingNetwork('sending network start info...');

  LInfo := Default(TNetSetupInfo);
  LInfo.EngineVersion := TMainRoutines.D_EngineVersion;
  LInfo.Skill := Ord(TMainRoutines.startskill);
  LInfo.Deathmatch := TGameSession.DeathMatch;
  LInfo.NoMonsters := TGameSession.NoMonsters;
  LInfo.Respawn := TGameSession.RespawnParm;
{$IFDEF STRIFE}
  LInfo.MapByte := TMainRoutines.startmap;
{$ELSE}
  LInfo.MapByte := TNetSetupInfo.PackMap(TMainRoutines.startepisode, TMainRoutines.startmap);
{$ENDIF}
  LInfo.Flags := 0;
  if TGameSession.allowplayerjumps then
    LInfo.Flags := LInfo.Flags or 1;
  if TMobjOptionsData.spawnrandommonsters then
    LInfo.Flags := LInfo.Flags or 2;
{$IFDEF DOOM_OR_STRIFE}
  if TEngineMapBlockRoutines.allowterrainsplashes then
    LInfo.Flags := LInfo.Flags or 4;
{$ENDIF}
{$IFDEF DOOM}
  if TGameSession.majorbossdeathendsdoom1level then
    LInfo.Flags := LInfo.Flags or 8;
{$ENDIF}

  LInfo := TNetFactory.CreateStartArbiter(FSync as INetPacketPort, FServices,
    TNetOptionRoutines.net_numnodes, TGameSession.ConsolePlayer).Arbitrate(LInfo);

  if TGameSession.ConsolePlayer <> 0 then
  begin
    TMainRoutines.startskill := skill_t(LInfo.Skill);
    TGameSession.DeathMatch := LInfo.Deathmatch;
    TGameSession.NoMonsters := LInfo.NoMonsters;
    TGameSession.RespawnParm := LInfo.Respawn;
{$IFDEF STRIFE}
    TMainRoutines.startmap := LInfo.MapByte;
{$ELSE}
    TMainRoutines.startmap := TNetSetupInfo.UnpackMap(LInfo.MapByte);
    TMainRoutines.startepisode := TNetSetupInfo.UnpackEpisode(LInfo.MapByte);
{$ENDIF}
    TGameSession.allowplayerjumps := LInfo.Flags and 1 <> 0;
    TMobjOptionsData.spawnrandommonsters := LInfo.Flags and 2 <> 0;
{$IFDEF DOOM_OR_STRIFE}
    TEngineMapBlockRoutines.allowterrainsplashes := LInfo.Flags and 4 <> 0;
{$ENDIF}
{$IFDEF DOOM}
    TGameSession.majorbossdeathendsdoom1level := LInfo.Flags and 8 <> 0;
{$ENDIF}
  end;

  TStartupConsoleRoutines.SUC_FinishedNetwork;
end;

procedure TEngineNetGame.Start;
var
  LIndex: Integer;
  LTransport: INetTransport;
  LSettings: TNetSyncSettings;
begin
  // I_InitNetwork sets netgame and what the command line says
  TNetOptionRoutines.I_InitNetwork;

  TGameSession.ConsolePlayer := TNetOptionRoutines.net_consoleplayer;
  TGameSession.displayplayer := TNetOptionRoutines.net_consoleplayer;
  TNetLoopState.ticdup := TNetOptionRoutines.net_ticdup;

  FServices := TEngineNetServices.Create(FClock, FShutdown);
  FServicesReference := FServices;

  try
    LTransport := nil;
    if TGameSession.NetGame then
      LTransport := TNetFactory.CreateWinsockTransport(TNetOptionRoutines.net_port, TNetOptionRoutines.net_peers);

    LSettings := TNetSyncSettings.Make(TNetOptionRoutines.net_numnodes, MAXPLAYERS, TGameSession.ConsolePlayer);
    LSettings.TicDup := TNetLoopState.ticdup;
    LSettings.ExtraTics := TNetOptionRoutines.net_extratics;
    LSettings.TicRate := TICRATE;
    FSync := TNetFactory.CreateTicSync(LSettings, LTransport, TNetFactory.CreateCodec(SizeOf(ticcmd_t)),
      FClock, FLog, FGame, FServices, FServices, FServices);
    FPlanner := FSync as INetTicPlanner;
    FConsistency := TNetFactory.CreateConsistencyTracker(MAXPLAYERS, TNetLoopState.ticdup);

    if TGameSession.NetGame then
    begin
      TMainRoutines.autostart := true;
      ArbitrateStart;
    end;
  except
    on E: ENetVersionMismatchException do
      FShutdown.Fail(SArbitrateFailed + TNetLoopState.S_ERR_DIF_NET);
    on E: ENetException do
      Fail(E);
  end;

  TConsolePrinter.Printf(' startskill %d  deathmatch: %d  startmap: %d'
{$IFNDEF STRIFE} + '  startepisode: %d'
{$ENDIF} +#13#10,
    [Ord(TMainRoutines.startskill), TGameSession.DeathMatch, TMainRoutines.startmap
{$IFNDEF STRIFE}, TMainRoutines.startepisode
{$ENDIF}]);

  for LIndex := 0 to TNetOptionRoutines.net_numnodes - 1 do
    TGameSession.PlayerInGame[LIndex] := true;

  TConsolePrinter.Printf(' player %d of %d (%d nodes)'#13#10,
    [TGameSession.ConsolePlayer + 1, TNetOptionRoutines.net_numnodes, TNetOptionRoutines.net_numnodes]);
end;

procedure TEngineNetGame.Shutdown;
begin
  FPlanner := nil;
  FConsistency := nil;
  FSync := nil;
  FServicesReference := nil;
  FServices := nil;
end;

// Called before quitting to leave a net game without hanging the other players
procedure TEngineNetGame.Quit;
begin
  if not TGameSession.NetGame or not TGameSession.UserGame or (TGameSession.ConsolePlayer = -1) or TGameSession.DemoPlayback then
    Exit;

  CheckStarted;
  try
    FSync.QuitNetGame;
  except
    on E: ENetException do
      Fail(E);
  end;
end;

procedure TEngineNetGame.RunMultipleTics;
var
  LDuplicate, LPlayer: Integer;
  LRealTics: Integer;
  LCounts: Integer;
  LBuffer: Integer;
  LEnterTime: Integer;
  LReady: Boolean;
begin
  CheckStarted;
  try
    // get real tics
    LRealTics := FPlanner.BeginRun;
    LEnterTime := FPlanner.EnterTime;

    // get available tics
    Update;

    if TSystemRoutines.I_GameFinished then
      Exit;

    // decide how many tics to run
    LCounts := FPlanner.PlanTics(LRealTics);

    TRendererInterpolation.didinterpolations := false;
    TRendererInterpolation.storedpolyinterpolations := false;
    TNetLoopState.firstinterpolation := true;

    // wait for new tics if needed
    repeat
      Update;
      LReady := FPlanner.TicsReady(LCounts);

      // don't stay in here forever -- give the menu a chance to work
      // JVAL 16/2/2011 - We insist while demo playback or recording!
      if FPlanner.MustYield then
      begin
        FEndScreenTick;
        TMenuRoutines.M_Ticker;
        Exit;
      end;

      if (TGameSession.GameState = GS_LEVEL) and (TGameSession.OldGameState = Ord(GS_LEVEL)) then
      begin
        if TRendererInterpolation.interpolate then
        begin
          if not TRendererInterpolation.didinterpolations then
            TRendererInterpolation.R_StoreInterpolationData(LEnterTime, LCounts * TNetLoopState.ticdup);
          if TRendererInterpolation.R_Interpolate then
          begin
            TRendererInterpolation.didinterpolations := true;
            TMainRoutines.D_Display;
            TNetLoopState.firstinterpolation := false;
          end;
        end
        else if TRendererInterpolation.interpolateoncapped and TNetLoopState.firstinterpolation then
        begin
          TRendererInterpolation.R_StoreInterpolationData(LEnterTime, LCounts * TNetLoopState.ticdup);
          if TRendererInterpolation.R_Interpolate then
          begin
            TRendererInterpolation.didinterpolations := true;
            TMainRoutines.D_Display;
            TNetLoopState.firstinterpolation := false;
          end;
        end;
      end;
    until LReady;

    if TRendererInterpolation.didinterpolations then
      TRendererInterpolation.R_RestoreInterpolationData
    else if TRendererInterpolation.storedpolyinterpolations then
      TRendererInterpolation.R_RestoreInterpolationPolys;

    TRendererInterpolation.ticfrac := 0;

    // run the count * ticdup dics
    while LCounts <> 0 do
    begin
      Dec(LCounts);

      for LDuplicate := 0 to TNetLoopState.ticdup - 1 do
      begin
        FPlanner.VerifyCanRunTic;
        if TMainRoutines.advancedemo then
          TMainRoutines.D_DoAdvanceDemo;
        TRendererMain.R_Ticker;
        FEndScreenTick;
        TMenuRoutines.M_Ticker;
        FConsole.Tick;
        TRendererInterpolation.interpolationstarttime := FClock.Steps(TICRATE) * $10000; // I_GetFracTime;
        TGameRoutines.G_Ticker;
        Inc(TGameSession.GameTic);

        // modify command for duplicated tics
        if LDuplicate <> TNetLoopState.ticdup - 1 then
        begin
          LBuffer := (TGameSession.GameTic div TNetLoopState.ticdup) mod BACKUPTICS;
          for LPlayer := 0 to MAXPLAYERS - 1 do
            ClearDuplicatedCommand(LPlayer, LBuffer);
        end;
      end;
      Update;  // check for new console commands
    end;

    // Update display, next frame, with current state.
    if not TRendererInterpolation.didinterpolations or (Ord(TGameSession.GameState) <> TMainRoutines.wipegamestate) then
    begin
      TNetLoopState.firstinterpolation := true;
      TMainRoutines.D_Display;
    end;
  except
    on E: ENetException do
      Fail(E);
  end;
end;

procedure TEngineNetGame.RunSingleTic;
begin
  CheckStarted;
  try
    FSync.BuildSingleTic;
    if TMainRoutines.advancedemo then
      TMainRoutines.D_DoAdvanceDemo;
    TRendererMain.R_Ticker;
    FEndScreenTick;
    TMenuRoutines.M_Ticker;
    FConsole.Tick;
    TGameRoutines.G_Ticker;
    Inc(TGameSession.GameTic);
    FSync.EndSingleTic;
    TNetLoopState.firstinterpolation := true;
    TMainRoutines.D_Display;
  except
    on E: ENetException do
      Fail(E);
  end;
end;

end.
