{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the network library asks of the game              }
{  Copyright (C) 2004-2023 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Net.Services;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Clock.Intf,
  DelphiDoom.Net.Intf,
  DelphiDoom.Engine.Shutdown.Intf;

type
  /// <summary>
  ///   The questions of the network synchronization, answered by the game: the local input and the
  ///   commands of the console player, the players of the game, the trace of the network (the
  ///   debug file) and the check of the key ESC while the game waits for the other players.
  ///   One class for several small interfaces: each user of the library sees only its own
  /// </summary>
  TEngineNetServices = class(TInterfacedObject, INetLocalInput, INetPlayers, INetTrace, INetAbortCheck)
  strict private
    FClock: IClock;
    FShutdown: IEngineShutdown;
  public
    /// <summary>
    ///   AClock times the wait for the other players and AShutdown is used to stop the game when the player aborts
    ///   it. Both are kept; raises EArgumentNilException if either is nil.
    /// </summary>
    /// <param name="AClock">Times the wait for the other players</param>
    /// <param name="AShutdown">Stops the game when the player aborts the wait (I_Error)</param>
    /// <remarks>Raises EArgumentNilException if one of them is nil</remarks>
    constructor Create(const AClock: IClock; const AShutdown: IEngineShutdown);
    /// <summary>
    ///   Gathers the local input: calls I_StartTic to read keyboard, mouse and joystick events and then
    ///   D_ProcessEvents to dispatch the event queue.
    /// </summary>
    procedure PollInput;
    /// <summary>
    ///   Returns the I_GameFinished flag of the system unit, true when the game has been asked to quit.
    /// </summary>
    function IsGameFinished: Boolean;
    /// <summary>
    ///   Builds the ticcmd of the console player with G_BuildTiccmd from the current input (after the parity hook),
    ///   and returns its bytes. ATic is not used: the command always comes from the current input state.
    /// </summary>
    function BuildTicCmd(ATic: Integer): TBytes;
    /// <summary>
    ///   Returns the playeringame flag of player APlayer from the game session.
    /// </summary>
    function IsPlayerInGame(APlayer: Integer): Boolean;
    /// <summary>
    ///   Marks APlayer as not in game, sets the message of the console player to the text Player N left the game (N
    ///   from the number of APlayer) and, if a demo is being recorded, calls G_CheckDemoStatus.
    /// </summary>
    procedure PlayerLeft(APlayer: Integer);
    /// <summary>
    ///   Writes AText to the debug file, only when the game runs with devparm and the debug file is open; otherwise
    ///   it does nothing.
    /// </summary>
    procedure Trace(const AText: string);
    /// <summary>
    ///   Called while the game waits for the other players: it waits about two tics keeping the system events pumped,
    ///   then scans the event queue and stops the game with the error Network game synchronization aborted if a key
    ///   down of ESC is found. It consumes the whole pending queue.
    /// </summary>
    procedure Check;
  end;

implementation

uses
  DelphiDoom.Engine.Parity.Hooks,
  d_delphi,
  DelphiDoom.Text.FileWriter,
  d_event,
  d_main,
  d_player,
  d_ticcmd,
  doomdef,
{$IFDEF HEXEN}
  g_demo,
{$ENDIF}
  g_game,
  i_io,
  i_system;

{ TEngineNetServices }

constructor TEngineNetServices.Create(const AClock: IClock; const AShutdown: IEngineShutdown);
begin
  inherited Create;
  if not Assigned(AClock) then
    raise EArgumentNilException.Create('AClock');
  if not Assigned(AShutdown) then
    raise EArgumentNilException.Create('AShutdown');
  FClock := AClock;
  FShutdown := AShutdown;
end;

procedure TEngineNetServices.PollInput;
begin
  TSystemRoutines.I_StartTic;
  TMainRoutines.D_ProcessEvents;
end;

function TEngineNetServices.IsGameFinished: Boolean;
begin
  Result := TSystemRoutines.I_GameFinished;
end;

function TEngineNetServices.BuildTicCmd(ATic: Integer): TBytes;
var
  LCommand: ticcmd_t;
begin
  FillChar(LCommand, SizeOf(LCommand), 0);
  TGameRoutines.G_BuildTiccmd(@LCommand);
  TEngineParityCalls.Parity_BuildTicCmd(@LCommand);
  SetLength(Result, SizeOf(ticcmd_t));
  Move(LCommand, Result[0], SizeOf(ticcmd_t));
end;

function TEngineNetServices.IsPlayerInGame(APlayer: Integer): Boolean;
begin
  Result := TGameSession.PlayerInGame[APlayer];
end;

procedure TEngineNetServices.PlayerLeft(APlayer: Integer);
var
  LMessage: string;
begin
  TGameSession.PlayerInGame[APlayer] := False;
  LMessage := 'Player 1 left the game';
  LMessage[8] := Chr(Ord(LMessage[8]) + APlayer);
  TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(LMessage);
  if TGameSession.DemoRecording then
    G_CheckDemoStatus;
end;

procedure TEngineNetServices.Trace(const AText: string);
begin
  if TMainRoutines.devparm and (Assigned(TIoRoutines.debugfile)) then
    TTextFileWriter.Fprintf(TIoRoutines.debugfile, '%s', [AText]);
end;

// Called while the game waits for the other players: the key ESC aborts
procedure TEngineNetServices.Check;
var
  LEvent: Pevent_t;
  LStopTic: Integer;
begin
  LStopTic := FClock.Steps(TICRATE) + 2;
  while FClock.Steps(TICRATE) < LStopTic do
  begin
    FClock.Wait(1);
    TSystemRoutines.I_StartTic;
    TSystemRoutines.I_ProcessWindows;
  end;

  TSystemRoutines.I_StartTic;
  repeat
    LEvent := @TEventQueueState.events[TEventQueueState.eventtail];
    if (LEvent._type = ev_keydown) and (LEvent.data1 = KEY_ESCAPE) then
      FShutdown.Fail('D_CheckAbort(): Network game synchronization aborted.');

    TEventQueueState.eventtail := (TEventQueueState.eventtail + 1) and (MAXEVENTS - 1);
  until TEventQueueState.eventtail = TEventQueueState.eventhead;
end;

end.
