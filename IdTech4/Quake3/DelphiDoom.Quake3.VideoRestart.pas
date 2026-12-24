{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - vid_restart and snd_restart                 }
{                                                                              }
{  CL_Vid_Restart_f and CL_Snd_Restart_f (cl_main.c) with                      }
{  FS_ConditionalRestart (files.c). Based on the Quake III Arena GPL Source    }
{  Code (id Software). Copyright (C) 1999-2005 Id Software, Inc. This unit is  }
{  derived from the Quake III Arena source code and is therefore available     }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.VideoRestart;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.Pak.Intf,
  DelphiDoom.Quake3.Sound.Intf, DelphiDoom.Quake3.Restart.Intf, DelphiDoom.Quake3.GameFolder.Intf;

type
  /// <summary>What vid_restart works with</summary>
  TQ3VideoRestartSettings = record
    /// <summary>The variables of the client, where ui writes fs_game</summary>
    CVars: IQ3CVarSystem;
    /// <summary>The game folder of the file system in use (fs_game of the start; empty is the base game)</summary>
    CurrentGame: string;
    /// <summary>The folder of the base game: fs_game empty and fs_game equal to it are the same game</summary>
    BaseGame: string;
    /// <summary>True while a game is on (the server of the process, a server elsewhere or a demo)</summary>
    InGame: TFunc<Boolean>;
    Print: IQ3HostConsole;
    /// <summary>Starts the program again with the game folder given (empty: the base game)</summary>
    Restart: TProc<string>;
    /// <summary>
    ///   The services that start again in place (ui, cgame, the sound, the renderer, the file system). nil: with the
    ///   same fs_game nothing starts again (a line says so)
    /// </summary>
    Registry: IQ3RestartRegistry;
    /// <summary>The client (cls.state, "vdr" and "cp"); nil: no pure checksums and cgame does not start again</summary>
    Client: IQ3RestartClient;
    /// <summary>FS_ConditionalRestart; nil: the file system never starts again here</summary>
    FileSystem: IQ3FileSystemRestarter;
    /// <summary>The references of the paks (FS_ClearPakReferences of ui and cgame); may be nil</summary>
    Paks: IQ3PakChecksums;
    /// <summary>S_StopAllSounds and S_BeginRegistration; may be nil</summary>
    Sound: IQ3ClientSound;
    /// <summary>
    ///   FS_Restart with a new fs_game, out of a game and with a registry: the file system moves to it in place and
    ///   ui starts again from it. nil (or a folder it may not write): the program starts again on the new fs_game
    /// </summary>
    GameFolder: IQ3GameFolderRestarter;
  end;

  /// <summary>
  ///   "vid_restart" and "snd_restart". With the same fs_game and a registry the command only takes note and Frame
  ///   does what CL_Vid_Restart_f does, on the same objects: the sounds stop, ui, cgame and the renderer stop, the
  ///   server is told the client is not pure ("vdr"), the references of ui and cgame are forgotten, the file system
  ///   starts again if the checksum feed of the gamestate changed, cl_paused goes to 0, then the renderer, ui and
  ///   (in a game) cgame start and "cp" goes to the server. The game is not left: the connection, the gamestate and
  ///   the snapshots stay with the client. "snd_restart" shuts down and starts the sound first. When fs_game of the
  ///   client is not the game folder in use, the same sequence moves the file system to it in place (GameFolder), or
  ///   else the program starts again on it (the window closes and opens again);
  ///   in a game fs_game waits (a line says so). Frame runs as a stage of the loop, out of any call of cgame or ui:
  ///   the command may come from their buffer while they run
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3VideoRestart = class
  strict private
    FSettings: TQ3VideoRestartSettings;
    FPending: Boolean;
    FSoundPending: Boolean;
    FGamePending: Boolean;
    FNewGame: string;
    function SameGame(const AFirst, ASecond: string): Boolean;
    procedure Say(const AText: string);
    procedure Request(ASound: Boolean);
    class function IsFolderName(const AGame: string): Boolean; static;
  public
    /// <summary>EArgumentNilException without the variables or the restart</summary>
    constructor Create(const ASettings: TQ3VideoRestartSettings);
    /// <summary>fs_game on the variables of the client, with the game in use (as the C has it from the start)</summary>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <summary>The command vid_restart</summary>
    procedure Execute;
    /// <summary>The command snd_restart</summary>
    procedure ExecuteSound;
    /// <summary>A restart is waiting for Frame</summary>
    function IsPending: Boolean;
    /// <summary>
    ///   CL_SystemInfoChanged and FS_ConditionalRestart of a gamestate of a server across the network: the file
    ///   system moves in place to AGame, the fs_game of its systeminfo (empty: the base game), with the renderer and
    ///   ui started again from it; cgame is started by the gamestate. True when it moved. Not of a command: the
    ///   caller is out of any module. Differences from the C: a name that is not a plain folder name is refused
    ///   (the C takes any), and nothing moves without a registry and a game folder restarter
    /// </summary>
    function FollowServerGame(const AGame: string): Boolean;
    /// <summary>The restart that waits, if any (a stage of the loop)</summary>
    procedure Frame;
    /// <summary>
    ///   Lets go of the services, the client, the paks and the sound (the program frees them in its own order); the
    ///   commands stay and do what they do without a registry
    /// </summary>
    procedure Detach;
  end;

implementation

resourcestring
  SSameGame = 'vid_restart: the renderer is not started again in this program; only a new fs_game restarts';
  SInGame = 'vid_restart: fs_game "%s" waits: leave the game first';
  SRestart = 'vid_restart: fs_game "%s", the program starts again';
  SRefusedGame = 'fs_game "%s" of the server is not a folder name: ignored';
  SCannotFollow = 'fs_game "%s" of the server: the client stays on "%s"';

const
  SGameVariable: AnsiString = 'fs_game';
  SPausedVariable: AnsiString = 'cl_paused';

constructor TQ3VideoRestart.Create(const ASettings: TQ3VideoRestartSettings);
begin
  inherited Create;
  if not Assigned(ASettings.CVars) then
    raise EArgumentNilException.Create('ASettings.CVars');
  if not Assigned(ASettings.Restart) then
    raise EArgumentNilException.Create('ASettings.Restart');
  FSettings := ASettings;
end;

procedure TQ3VideoRestart.Register(const ACommands: IQ3CommandRegistry);
begin
  FSettings.CVars.Get(SGameVariable, AnsiString(FSettings.CurrentGame), 0);
  ACommands.AddCommand('vid_restart', Execute);
  if Assigned(FSettings.Registry) then
    ACommands.AddCommand('snd_restart', ExecuteSound);
end;

function TQ3VideoRestart.SameGame(const AFirst, ASecond: string): Boolean;
var
  LFirst, LSecond: string;
begin
  LFirst := AFirst;
  if LFirst = '' then
    LFirst := FSettings.BaseGame;
  LSecond := ASecond;
  if LSecond = '' then
    LSecond := FSettings.BaseGame;
  Result := SameText(LFirst, LSecond);
end;

procedure TQ3VideoRestart.Say(const AText: string);
begin
  if Assigned(FSettings.Print) then
    FSettings.Print.Print(AnsiString(AText + #10));
end;

procedure TQ3VideoRestart.Request(ASound: Boolean);
var
  LGame: string;
begin
  LGame := string(FSettings.CVars.VariableString(SGameVariable));
  if SameGame(LGame, FSettings.CurrentGame) then
  begin
    if not Assigned(FSettings.Registry) then
    begin
      Say(SSameGame);
      Exit;
    end;
    FPending := True;
    FSoundPending := FSoundPending or ASound;
    Exit;
  end;
  if Assigned(FSettings.InGame) and FSettings.InGame() then
  begin
    Say(Format(SInGame, [LGame]));
    Exit;
  end;
  // FS_ConditionalRestart sees fs_game modified: the file system moves to it in place
  if Assigned(FSettings.GameFolder) and Assigned(FSettings.Registry) and FSettings.GameFolder.CanChange(LGame) then
  begin
    FPending := True;
    FSoundPending := FSoundPending or ASound;
    FGamePending := True;
    FNewGame := LGame;
    Exit;
  end;
  Say(Format(SRestart, [LGame]));
  FSettings.Restart(LGame);
end;

procedure TQ3VideoRestart.Execute;
begin
  Request(False);
end;

procedure TQ3VideoRestart.ExecuteSound;
begin
  Request(True);
end;

function TQ3VideoRestart.IsPending: Boolean;
begin
  Result := FPending;
end;

class function TQ3VideoRestart.IsFolderName(const AGame: string): Boolean;
begin
  Result := (Pos('..', AGame) = 0) and (Pos('/', AGame) = 0) and (Pos('\', AGame) = 0) and (Pos(':', AGame) = 0) and
    (AGame <> '.');
end;

function TQ3VideoRestart.FollowServerGame(const AGame: string): Boolean;
begin
  Result := False;
  if SameGame(AGame, FSettings.CurrentGame) then
    Exit;
  if not IsFolderName(AGame) then
  begin
    Say(Format(SRefusedGame, [AGame]));
    Exit;
  end;
  if not Assigned(FSettings.Registry) or not Assigned(FSettings.GameFolder) or
    not FSettings.GameFolder.CanChange(AGame) then
  begin
    Say(Format(SCannotFollow, [AGame, FSettings.CurrentGame]));
    Exit;
  end;
  if Assigned(FSettings.Sound) then
    FSettings.Sound.BeginLevel;
  FSettings.Registry.Shutdown([TQ3RestartStage.Ui, TQ3RestartStage.ClientGame, TQ3RestartStage.Renderer]);
  if Assigned(FSettings.Paks) then
    FSettings.Paks.ClearReferences(Q3_PAK_UI_REF or Q3_PAK_CGAME_REF);
  Result := FSettings.GameFolder.Change(AGame);
  FSettings.CurrentGame := FSettings.GameFolder.CurrentGame;
  FSettings.Registry.Startup([TQ3RestartStage.Renderer, TQ3RestartStage.Ui]);
end;

procedure TQ3VideoRestart.Frame;
var
  LSound, LInGame, LGame: Boolean;
begin
  if not FPending then
    Exit;
  FPending := False;
  LSound := FSoundPending;
  FSoundPending := False;
  LGame := FGamePending;
  FGamePending := False;
  // CL_Snd_Restart_f: S_Shutdown, S_Init
  if LSound then
  begin
    FSettings.Registry.Shutdown([TQ3RestartStage.Sound]);
    FSettings.Registry.Startup([TQ3RestartStage.Sound]);
  end;
  // S_StopAllSounds (and the S_BeginRegistration of CL_StartHunkUsers: nothing is registered between them)
  if Assigned(FSettings.Sound) then
    FSettings.Sound.BeginLevel;
  FSettings.Registry.Shutdown([TQ3RestartStage.Ui, TQ3RestartStage.ClientGame, TQ3RestartStage.Renderer]);
  LInGame := Assigned(FSettings.Client) and FSettings.Client.IsInGame;
  // CL_ResetPureClientAtServer
  if Assigned(FSettings.Client) then
    FSettings.Client.ResetPureAtServer;
  if Assigned(FSettings.Paks) then
    FSettings.Paks.ClearReferences(Q3_PAK_UI_REF or Q3_PAK_CGAME_REF);
  // FS_ConditionalRestart( clc.checksumFeed ): fs_game modified (only out of a game here), or in a game the feed;
  // out of a game the feed of the client is not a server's. "Invalid game folder" does not stop the rest: the C
  // drops to CL_FlushMemory, which starts the renderer and ui again as this does
  if LGame and Assigned(FSettings.GameFolder) then
  begin
    FSettings.GameFolder.Change(FNewGame);
    FSettings.CurrentGame := FSettings.GameFolder.CurrentGame;
  end
  else if LInGame and Assigned(FSettings.FileSystem) then
    FSettings.FileSystem.ConditionalRestart(FSettings.Client.ChecksumFeed);
  // so that cgame gets a snapshot and draws a frame
  FSettings.CVars.SetNumber(SPausedVariable, 0);
  FSettings.Registry.Startup([TQ3RestartStage.Renderer, TQ3RestartStage.Ui, TQ3RestartStage.ClientGame]);
  // CL_SendPureChecksums after CL_InitCGame
  if LInGame then
    FSettings.Client.SendPureChecksums;
end;

procedure TQ3VideoRestart.Detach;
begin
  FPending := False;
  FSoundPending := False;
  FGamePending := False;
  FSettings.GameFolder := nil;
  FSettings.Registry := nil;
  FSettings.Client := nil;
  FSettings.FileSystem := nil;
  FSettings.Paks := nil;
  FSettings.Sound := nil;
end;

end.
