{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the change of mod on the program            }
{                                                                              }
{  The steps of Com_GameRestart (code/qcommon/common.c) of ioquake3 as this    }
{  program does them: it starts again on the new fs_game. Based on the         }
{  ioquake3 source code (https://ioquake3.org). Copyright (C) 1999-2005 Id     }
{  Software, Inc. and the ioquake3 contributors. Licensed under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.GameRestart.Steps;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Quake3.GameRestart.Intf;

type
  /// <summary>What the steps of the program read and call</summary>
  TQ3ProgramGameRestartSettings = record
    /// <summary>com_sv_running</summary>
    ServerRunning: TFunc<Boolean>;
    /// <summary>com_cl_running: the program has a client</summary>
    ClientRunning: TFunc<Boolean>;
    /// <summary>The variables where fs_game is written (those of the client, or of the server without one)</summary>
    CVars: IQ3CVarSystem;
    /// <summary>Starts the program again on the game folder (empty: the base game), as vid_restart does</summary>
    Restart: TProc<string>;
  end;

  /// <summary>
  ///   The steps of Com_GameRestart on this program, which never builds a piece again in place: the composition
  ///   root cannot replace the file system that renderer, sound, writer and sources hold. RestartFileSystem asks
  ///   TQ3Application.Run to start the program again on fs_game; the steps of the C around it (SV_Shutdown,
  ///   CL_Disconnect, CL_Shutdown before it; Cvar_Restart, Com_ExecuteCfg, NET_Restart_f and CL_Init after it) are
  ///   what the end of the program and the new start do, in that order: the server and the client go, a new console
  ///   (no variable of the user or of the modules), default.cfg, q3config.cfg and autoexec.cfg, new sockets, a new
  ///   client. Difference, declared: the "set" lines of the command line are applied again (Cvar_Restart forgets
  ///   them), and the network always starts again (the C keeps it when the change comes from a connect)
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3ProgramGameRestartSteps = class(TInterfacedObject, IQ3GameRestartSteps)
  strict private
    FSettings: TQ3ProgramGameRestartSettings;
  public
    /// <summary>EArgumentNilException when something is missing</summary>
    constructor Create(const ASettings: TQ3ProgramGameRestartSettings);
    /// <inheritdoc/>
    function ServerRunning: Boolean;
    /// <summary>The end of the program shuts the server down</summary>
    procedure ShutdownServer(const AReason: AnsiString);
    /// <inheritdoc/>
    function ClientRunning: Boolean;
    /// <summary>The end of the program disconnects the client</summary>
    procedure DisconnectClient;
    /// <summary>The end of the program shuts the client down</summary>
    procedure ShutdownClient(const AReason: AnsiString; ADisconnect: Boolean);
    /// <summary>The program starts again on fs_game (the checksum feed is the one of the new start, 0)</summary>
    procedure RestartFileSystem(AChecksumFeed: Integer);
    /// <summary>A new console at the new start</summary>
    procedure RestartVariables;
    /// <summary>The configuration files of the new start</summary>
    procedure ExecuteConfig;
    /// <summary>The sockets of the new start</summary>
    procedure RestartNetwork;
    /// <summary>The client of the new start</summary>
    procedure InitClient;
    /// <summary>Cvar_Set( "fs_game", AGame )</summary>
    procedure SetGame(const AGame: AnsiString);
  end;

implementation

const
  SGameVariable: AnsiString = 'fs_game';

constructor TQ3ProgramGameRestartSteps.Create(const ASettings: TQ3ProgramGameRestartSettings);
begin
  inherited Create;
  if not Assigned(ASettings.ServerRunning) then
    raise EArgumentNilException.Create('ASettings.ServerRunning');
  if not Assigned(ASettings.ClientRunning) then
    raise EArgumentNilException.Create('ASettings.ClientRunning');
  if not Assigned(ASettings.CVars) then
    raise EArgumentNilException.Create('ASettings.CVars');
  if not Assigned(ASettings.Restart) then
    raise EArgumentNilException.Create('ASettings.Restart');
  FSettings := ASettings;
end;

function TQ3ProgramGameRestartSteps.ServerRunning: Boolean;
begin
  Result := FSettings.ServerRunning();
end;

procedure TQ3ProgramGameRestartSteps.ShutdownServer(const AReason: AnsiString);
begin
  // done by the end of the program (TQ3DedicatedServer.Run and its destructor)
end;

function TQ3ProgramGameRestartSteps.ClientRunning: Boolean;
begin
  Result := FSettings.ClientRunning();
end;

procedure TQ3ProgramGameRestartSteps.DisconnectClient;
begin
  // done by the end of the program
end;

procedure TQ3ProgramGameRestartSteps.ShutdownClient(const AReason: AnsiString; ADisconnect: Boolean);
begin
  // done by the end of the program
end;

// FS_Restart reads fs_game
procedure TQ3ProgramGameRestartSteps.RestartFileSystem(AChecksumFeed: Integer);
begin
  FSettings.Restart(string(FSettings.CVars.VariableString(SGameVariable)));
end;

procedure TQ3ProgramGameRestartSteps.RestartVariables;
begin
  // a new console at the new start
end;

procedure TQ3ProgramGameRestartSteps.ExecuteConfig;
begin
  // TQ3StartupConfig at the new start
end;

procedure TQ3ProgramGameRestartSteps.RestartNetwork;
begin
  // new sockets at the new start
end;

procedure TQ3ProgramGameRestartSteps.InitClient;
begin
  // a new client at the new start
end;

procedure TQ3ProgramGameRestartSteps.SetGame(const AGame: AnsiString);
begin
  FSettings.CVars.Set2(SGameVariable, AGame, True);
end;

end.
