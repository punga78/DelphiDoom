{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - vid_restart for a change of fs_game         }
{                                                                              }
{  The part of CL_Vid_Restart_f (cl_main.c) and FS_ConditionalRestart          }
{  (files.c) that the menu Mods needs. Based on the Quake III Arena GPL Source }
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
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf;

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
  end;

  /// <summary>
  ///   "vid_restart" (CL_Vid_Restart_f with FS_ConditionalRestart): when fs_game of the client is not the game folder
  ///   in use, the file system has to start again on the new folder, and with it everything that read from it (ui,
  ///   cgame, the renderer, the sound, q3config.cfg of the folder). Here that is a new start of the program with the
  ///   "set" lines of the command line and the new fs_game: the window closes and opens again. Differences from the
  ///   C: in a game fs_game does not change (a line says so; the C restarts the file system under the game); with the
  ///   same fs_game nothing is restarted (a line says so: the renderer, the sound and the menus of the C start again)
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3VideoRestart = class
  strict private
    FSettings: TQ3VideoRestartSettings;
    function SameGame(const AFirst, ASecond: string): Boolean;
    procedure Say(const AText: string);
  public
    /// <summary>EArgumentNilException without the variables or the restart</summary>
    constructor Create(const ASettings: TQ3VideoRestartSettings);
    /// <summary>fs_game on the variables of the client, with the game in use (as the C has it from the start)</summary>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <summary>The command</summary>
    procedure Execute;
  end;

implementation

resourcestring
  SSameGame = 'vid_restart: the renderer is not started again in this program; only a new fs_game restarts';
  SInGame = 'vid_restart: fs_game "%s" waits: leave the game first';
  SRestart = 'vid_restart: fs_game "%s", the program starts again';

const
  SGameVariable: AnsiString = 'fs_game';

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

procedure TQ3VideoRestart.Execute;
var
  LGame: string;
begin
  LGame := string(FSettings.CVars.VariableString(SGameVariable));
  if SameGame(LGame, FSettings.CurrentGame) then
  begin
    Say(SSameGame);
    Exit;
  end;
  if Assigned(FSettings.InGame) and FSettings.InGame() then
  begin
    Say(Format(SInGame, [LGame]));
    Exit;
  end;
  Say(Format(SRestart, [LGame]));
  FSettings.Restart(LGame);
end;

end.
