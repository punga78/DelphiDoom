{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - FS_Restart with a new fs_game               }
{                                                                              }
{  FS_Restart (files.c) as FS_ConditionalRestart calls it when fs_game         }
{  changed. Based on the Quake III Arena GPL Source Code (id Software).        }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.GameFolderRestart;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.Fs.GameFolder.Intf,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Quake3.Restart.Intf, DelphiDoom.Quake3.GameFolder.Intf;

type
  /// <summary>What the change of fs_game works with</summary>
  TQ3GameFolderRestartSettings = record
    /// <summary>The services that restart: the stage FileSystem is the one file system of the program</summary>
    Registry: IQ3RestartRegistry;
    /// <summary>The game folder of the file system (the object the stage FileSystem starts again)</summary>
    Selection: IGameFolderSelection;
    /// <summary>The file system as the program reads it (FS_ReadFile of default.cfg)</summary>
    Files: IGameFileSystem;
    /// <summary>The variables of the client: fs_game and com_errorMessage</summary>
    ClientCVars: IQ3CVarSystem;
    /// <summary>
    ///   The variables of the server of the process, which has a console of its own (the C has one): fs_game there
    ///   too, for the serverinfo and the systeminfo of the next map. May be nil
    /// </summary>
    ServerCVars: IQ3CVarSystem;
    /// <summary>The buffer of the console of the client, where "exec q3config.cfg" goes</summary>
    Buffer: IQ3CommandBuffer;
    /// <summary>"safe" on the command line (Com_SafeMode): q3config.cfg is not read</summary>
    Safe: Boolean;
    /// <summary>The folder of the base game, the one an empty fs_game stands for</summary>
    BaseGame: string;
    /// <summary>fs_game of the start (empty: the base game)</summary>
    StartGame: string;
    /// <summary>The game folders that may be written (nil: every one)</summary>
    MayWrite: TFunc<string, Boolean>;
    /// <summary>Where "Invalid game folder" is printed; may be nil</summary>
    Print: IQ3HostConsole;
  end;

  /// <summary>
  ///   FS_Restart after fs_game changed, on the one file system of the program: FS_Shutdown, the new game folder,
  ///   FS_ClearPakReferences(0) and FS_Startup (the stage FileSystem of the registry, so it is counted), then
  ///   default.cfg must be there or the file system goes back to the folder of before ("Invalid game folder", the
  ///   ERR_DROP of the C as com_errorMessage); "exec q3config.cfg" goes to the buffer when the folder is not the last
  ///   valid one, unless "safe". Differences from the C of 1.32, declared: the folder of before is put back in fs_game
  ///   (the C sets a cvar "fs_gamedirvar" by mistake, so the second FS_Restart fails again and ends in ERR_FATAL;
  ///   ioquake3 sets fs_game), and the file system that had no default.cfg at the start is not checked again
  /// </summary>
  /// <remarks>
  ///   After "Invalid game folder" ioquake3 empties lastValidGame, so its second FS_Restart adds "exec q3config.cfg"
  ///   of the folder of before (not for the base game); the ERR_DROP leaves it in the buffer for the next frame,
  ///   after Com_WriteConfiguration, so it reads again the file just written. Here nothing is added: the values
  ///   differ only for a variable never written since the start (a "set" of the command line, forgotten by
  ///   ForgetChanges), which ioquake3 puts back to the file. The caller runs the buffer right after Change
  ///   (vid_restart is a command of Cbuf_Execute in the C), so that q3config.cfg of the new folder is read before
  ///   it is written
  /// </remarks>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3GameFolderRestart = class(TInterfacedObject, IQ3GameFolderRestarter)
  strict private
    FSettings: TQ3GameFolderRestartSettings;
    FCurrent: string;
    FLastValid: string;
    function FolderOf(const AGame: string): string;
    procedure StartOn(const AGame: string);
    procedure SetGameVariable(const AGame: string);
  public
    /// <summary>EArgumentNilException without registry, selection, files, client variables or buffer</summary>
    constructor Create(const ASettings: TQ3GameFolderRestartSettings);
    /// <summary>IQ3GameFolderRestarter.CurrentGame</summary>
    function CurrentGame: string;
    /// <summary>IQ3GameFolderRestarter.CanChange</summary>
    function CanChange(const AGame: string): Boolean;
    /// <summary>IQ3GameFolderRestarter.Change</summary>
    function Change(const AGame: string): Boolean;
  end;

implementation

resourcestring
  SInvalidGameFolder = 'Invalid game folder';

const
  SGameVariable: AnsiString = 'fs_game';
  SErrorVariable: AnsiString = 'com_errorMessage';
  SDefaultConfig = 'default.cfg';
  SExecConfig: AnsiString = 'exec q3config.cfg'#10;

constructor TQ3GameFolderRestart.Create(const ASettings: TQ3GameFolderRestartSettings);
begin
  inherited Create;
  if not Assigned(ASettings.Registry) then
    raise EArgumentNilException.Create('ASettings.Registry');
  if not Assigned(ASettings.Selection) then
    raise EArgumentNilException.Create('ASettings.Selection');
  if not Assigned(ASettings.Files) then
    raise EArgumentNilException.Create('ASettings.Files');
  if not Assigned(ASettings.ClientCVars) then
    raise EArgumentNilException.Create('ASettings.ClientCVars');
  if not Assigned(ASettings.Buffer) then
    raise EArgumentNilException.Create('ASettings.Buffer');
  FSettings := ASettings;
  FCurrent := ASettings.StartGame;
  // FS_InitFilesystem: lastValidGame is fs_game of the start
  FLastValid := ASettings.StartGame;
end;

function TQ3GameFolderRestart.FolderOf(const AGame: string): string;
begin
  if AGame = '' then
    Result := FSettings.BaseGame
  else
    Result := AGame;
end;

function TQ3GameFolderRestart.CurrentGame: string;
begin
  Result := FCurrent;
end;

function TQ3GameFolderRestart.CanChange(const AGame: string): Boolean;
begin
  Result := not Assigned(FSettings.MayWrite) or FSettings.MayWrite(FolderOf(AGame));
end;

procedure TQ3GameFolderRestart.StartOn(const AGame: string);
begin
  // FS_Shutdown, then FS_ClearPakReferences(0) and FS_Startup on the new fs_game
  FSettings.Registry.Shutdown([TQ3RestartStage.FileSystem]);
  FSettings.Selection.SelectGame(FolderOf(AGame));
  FSettings.Registry.Startup([TQ3RestartStage.FileSystem]);
end;

procedure TQ3GameFolderRestart.SetGameVariable(const AGame: string);
begin
  FSettings.ClientCVars.SetValueText(SGameVariable, AnsiString(AGame));
  if Assigned(FSettings.ServerCVars) then
    FSettings.ServerCVars.SetValueText(SGameVariable, AnsiString(AGame));
end;

function TQ3GameFolderRestart.Change(const AGame: string): Boolean;
var
  LPrevious: string;
  LData: TBytes;
begin
  LPrevious := FCurrent;
  StartOn(AGame);
  // "if we can't find default.cfg, assume that the paths are busted"
  if not FSettings.Files.ReadFile(SDefaultConfig, LData) then
  begin
    StartOn(LPrevious);
    SetGameVariable(LPrevious);
    // Com_Error( ERR_DROP, "Invalid game folder\n" ): the main menu shows com_errorMessage
    FSettings.ClientCVars.SetValueText(SErrorVariable, AnsiString(SInvalidGameFolder + #10));
    if Assigned(FSettings.Print) then
      FSettings.Print.Print(AnsiString(SInvalidGameFolder + #10));
    Exit(False);
  end;
  // skip the q3config.cfg if "safe" is on the command line
  if not SameText(AGame, FLastValid) and not FSettings.Safe then
    FSettings.Buffer.AddText(SExecConfig);
  FLastValid := AGame;
  FCurrent := AGame;
  SetGameVariable(AGame);
  Result := True;
end;

end.
