{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the change of mod of ioquake3              }
{                                                                              }
{  Port of Com_GameRestart and Com_GameRestart_f (code/qcommon/common.c) of    }
{  ioquake3. Based on the ioquake3 source code (https://ioquake3.org), itself  }
{  based on the Quake III Arena GPL Source Code. Copyright (C) 1999-2005 Id    }
{  Software, Inc. and the ioquake3 contributors. This unit is derived from     }
{  that source and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.GameRestart;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Quake3.GameRestart.Intf;

type
  /// <summary>
  ///   Com_GameRestart of ioquake3: "change to a new mod properly with cleaning up cvars before switching". Once the
  ///   program is fully initialized and when no change is already running: the server goes ("Game directory
  ///   changed"), the client too (disconnected first when ADisconnect), the file system starts again on fs_game, the
  ///   variables are reset, default.cfg, q3config.cfg and autoexec.cfg run, the network starts again (only with
  ///   ADisconnect: a change asked by a connect to a server keeps the network that reached it) and the client starts
  ///   again if it was running. "game_restart mod" is Cvar_Set( "fs_game", mod ) and Com_GameRestart( 0, qtrue ).
  ///   The steps are the program's (IQ3GameRestartSteps); a step that starts another Restart (an "exec" that runs
  ///   game_restart) is ignored, as the guard of the C does
  /// </summary>
  TQ3GameRestart = class
  strict private
    FSteps: IQ3GameRestartSteps;
    FArguments: IQ3CommandArguments;
    FFullyInitialized: Boolean;
    FRestarting: Boolean;
    FClientRestarting: Boolean;
    procedure RunSteps(AChecksumFeed: Integer; ADisconnect: Boolean);
  public
    const
      /// <summary>The reason of SV_Shutdown and CL_Shutdown</summary>
      REASON: AnsiString = 'Game directory changed';
    /// <summary>EArgumentNilException without the steps or the arguments (of game_restart)</summary>
    constructor Create(const ASteps: IQ3GameRestartSteps; const AArguments: IQ3CommandArguments);
    /// <summary>Com_GameRestart( AChecksumFeed, ADisconnect )</summary>
    procedure Restart(AChecksumFeed: Integer; ADisconnect: Boolean);
    /// <summary>Com_GameRestart_f: "game_restart [mod]" (no argument: the base game)</summary>
    procedure GameRestartCommand;
    /// <summary>Adds "game_restart"</summary>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <summary>com_fullyInitialized: the end of Com_Init; before it Restart does nothing</summary>
    property FullyInitialized: Boolean read FFullyInitialized write FFullyInitialized;
    /// <summary>com_gameRestarting</summary>
    property Restarting: Boolean read FRestarting;
    /// <summary>com_gameClientRestarting</summary>
    property ClientRestarting: Boolean read FClientRestarting;
  end;

implementation

constructor TQ3GameRestart.Create(const ASteps: IQ3GameRestartSteps; const AArguments: IQ3CommandArguments);
begin
  inherited Create;
  if not Assigned(ASteps) then
    raise EArgumentNilException.Create('ASteps');
  if not Assigned(AArguments) then
    raise EArgumentNilException.Create('AArguments');
  FSteps := ASteps;
  FArguments := AArguments;
end;

procedure TQ3GameRestart.Register(const ACommands: IQ3CommandRegistry);
begin
  ACommands.AddCommand('game_restart', GameRestartCommand);
end;

procedure TQ3GameRestart.GameRestartCommand;
begin
  FSteps.SetGame(FArguments.Argv(1));
  Restart(0, True);
end;

procedure TQ3GameRestart.Restart(AChecksumFeed: Integer; ADisconnect: Boolean);
var
  LRestartClient: Boolean;
begin
  // make sure no recursion can be triggered
  if FRestarting or not FFullyInitialized then
    Exit;
  FRestarting := True;
  try
    FClientRestarting := FSteps.ClientRunning;
    try
      RunSteps(AChecksumFeed, ADisconnect);
    except
      // Com_Error (an "Invalid game folder" of FS_Restart): the client that was stopped starts again, then the
      // error goes on
      LRestartClient := FClientRestarting and not FSteps.ClientRunning;
      FRestarting := False;
      FClientRestarting := False;
      if LRestartClient then
        FSteps.InitClient;
      raise;
    end;
  finally
    FRestarting := False;
    FClientRestarting := False;
  end;
end;

procedure TQ3GameRestart.RunSteps(AChecksumFeed: Integer; ADisconnect: Boolean);
begin
  // Kill server if we have one
  if FSteps.ServerRunning then
    FSteps.ShutdownServer(REASON);
  if FClientRestarting then
  begin
    if ADisconnect then
      FSteps.DisconnectClient;
    FSteps.ShutdownClient(REASON, ADisconnect);
  end;
  FSteps.RestartFileSystem(AChecksumFeed);
  // Clean out any user and VM created cvars
  FSteps.RestartVariables;
  FSteps.ExecuteConfig;
  // We don't want to change any network settings if gamedir change was triggered by a connect to server because
  // the new network settings might make the connection fail.
  if ADisconnect then
    FSteps.RestartNetwork;
  if FClientRestarting then
    FSteps.InitClient;
end;

end.
