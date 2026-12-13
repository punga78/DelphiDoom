//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Command line parameters/ CD-ROM check
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit m_argv;

{$I Doom32.inc}

interface

uses
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.Platform.DataFolder.Intf;

//
// MISC
//

const
  MAXARGS = 1024;

var
  myargc: integer;
  myargv: array[0..MAXARGS] of string;

{ Returns the position of the given parameter }
{ in the arg list (0 if not found). }

//==============================================================================
//
// M_CheckParm
//
//==============================================================================
function M_CheckParm(const ACheck: string): integer;

//==============================================================================
//
// M_CheckParmCDROM
//
//==============================================================================
function M_CheckParmCDROM: boolean;

//==============================================================================
//
// M_InitArgv
//
//==============================================================================
procedure M_InitArgv;

//==============================================================================
//
// M_ConfigureArgv
// Gives the unit what builds the command line (the process and the default file), the command line that answers
// (and remembers) the questions and the names of the saved files. The composition root
// calls it before M_InitArgv; M_InitArgv attaches to ACommandLine what it builds
//
//==============================================================================
procedure M_ConfigureArgv(const AStartup: ICommandLineStartup;
  const ACommandLine: IQueriedCommandLine; const ASaveFileNames: ISaveFileNames);

//==============================================================================
//
// M_ConfigureDataFolder
// Gives the unit what finds the folder of the data of the game (WAD, ini, DATA, logs): the folder the program works
// in. The executables are built in bin\Platform\Configuration\Game, the data stay in bin\Game; -data <folder> asks
// for another one. Without it the program works in the folder of its executable, as it always did
//
//==============================================================================
procedure M_ConfigureDataFolder(const ALocator: IDataFolderLocator);

//==============================================================================
//
// M_SaveFileName
//
//==============================================================================
function M_SaveFileName(const AFileName: string): string;

const
{$IFDEF DOOM}
  CD_WORKDIR = 'c:\doomdata\';
{$ENDIF}
{$IFDEF HERETIC}
  CD_WORKDIR = 'c:\heretic.cd\';
{$ENDIF}
{$IFDEF HEXEN}
  CD_WORKDIR = 'c:\hexen.cd\';
{$ENDIF}
{$IFDEF STRIFE}
  CD_WORKDIR = 'c:\strife.cd\';
{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TArgvRoutines = class sealed
  private
{$IFDEF DEBUG}
    class procedure SaveQueriedParameters; static;
{$ENDIF}
    class procedure M_EnterDataFolder; static;

  public
    /// <summary>Position of the parameter in the command line, 0 when it is missing</summary>
    class function M_CheckParm(const ACheck: string): integer; static;

    /// <summary>True in CD-ROM mode</summary>
    class function M_CheckParmCDROM: boolean; static;

    /// <summary>Enters the folder of the data and builds the command line</summary>
    class procedure M_InitArgv; static;

    /// <summary>Gives the builder of the command line and the names of the saved files (composition root)</summary>
    class procedure M_ConfigureArgv(const AStartup: ICommandLineStartup;
      const ACommandLine: IQueriedCommandLine; const ASaveFileNames: ISaveFileNames); static;

    /// <summary>Gives what finds the folder of the data (composition root)</summary>
    class procedure M_ConfigureDataFolder(const ALocator: IDataFolderLocator); static;

    /// <summary>Name of a saved file</summary>
    class function M_SaveFileName(const AFileName: string): string; static;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  i_system;

var
  // given by the composition root (M_ConfigureArgv)
  argv_startup: ICommandLineStartup = nil;
  // answers the questions and remembers what was asked; M_InitArgv attaches the command line to it
  argv_queried: IQueriedCommandLine = nil;
  argv_savenames: ISaveFileNames = nil;
  // finds the folder of the data (M_ConfigureDataFolder); nil: the folder of the executable
  argv_datafolder: IDataFolderLocator = nil;
  // what M_InitArgv built: myargv/myargc are a copy of it for the code that reads them
  commandline: ICommandLine = nil;

function M_CheckParm(const ACheck: string): integer;
begin
  Result := TArgvRoutines.M_CheckParm(ACheck);
end;

function M_CheckParmCDROM: boolean;
begin
  Result := TArgvRoutines.M_CheckParmCDROM;
end;

procedure M_InitArgv;
begin
  TArgvRoutines.M_InitArgv;
end;

procedure M_ConfigureArgv(const AStartup: ICommandLineStartup;
  const ACommandLine: IQueriedCommandLine; const ASaveFileNames: ISaveFileNames);
begin
  TArgvRoutines.M_ConfigureArgv(AStartup, ACommandLine, ASaveFileNames);
end;

procedure M_ConfigureDataFolder(const ALocator: IDataFolderLocator);
begin
  TArgvRoutines.M_ConfigureDataFolder(ALocator);
end;

function M_SaveFileName(const AFileName: string): string;
begin
  Result := TArgvRoutines.M_SaveFileName(AFileName);
end;

//==============================================================================
//
// M_CheckParm
//
//==============================================================================
class function TArgvRoutines.M_CheckParm(const ACheck: string): integer;
begin
  if Assigned(argv_queried) then
    Result := argv_queried.IndexOf(ACheck)
  else
    Result := 0;
end;

//==============================================================================
//
// M_CheckParmCDROM
//
//==============================================================================
class function TArgvRoutines.M_CheckParmCDROM: boolean;
begin
  if not Assigned(argv_savenames) then
    I_Error('M_CheckParmCDROM(): the command line was not configured (M_ConfigureArgv)');
  Result := argv_savenames.IsCdRomMode;
end;

//==============================================================================
//
// M_ConfigureArgv
//
//==============================================================================
class procedure TArgvRoutines.M_ConfigureArgv(const AStartup: ICommandLineStartup;
  const ACommandLine: IQueriedCommandLine; const ASaveFileNames: ISaveFileNames);
begin
  argv_startup := AStartup;
  argv_queried := ACommandLine;
  argv_savenames := ASaveFileNames;
end;

//==============================================================================
//
// M_ConfigureDataFolder
//
//==============================================================================
class procedure TArgvRoutines.M_ConfigureDataFolder(const ALocator: IDataFolderLocator);
begin
  argv_datafolder := ALocator;
end;

//==============================================================================
//
// M_EnterDataFolder
// Changes the current folder to the one of the data. It happens before the default file of the arguments is read:
// that file, the ini file, DATA and the WADs are all looked for in the current folder
//
//==============================================================================
class procedure TArgvRoutines.M_EnterDataFolder;
var
  LIndex: integer;
  LRequested: string;
begin
  if not Assigned(argv_datafolder) then
  begin
    ChDir(fpath(ParamStr(0)));
    Exit;
  end;

  // the option is read from the process: the arguments are not built yet (the default file comes after the folder)
  LRequested := '';
  for LIndex := 1 to ParamCount - 1 do
    if SameText(ParamStr(LIndex), '-data') then
    begin
      LRequested := ParamStr(LIndex + 1);
      Break;
    end;

  try
    ChDir(argv_datafolder.Locate(fpath(ParamStr(0)), LRequested));
  except
    on E: Exception do
      I_Error('M_InitArgv(): %s', [E.Message]);
  end;
end;

//==============================================================================
//
// M_InitArgv
//
//==============================================================================
class procedure TArgvRoutines.M_InitArgv;
var
  LIndex: integer;
  LCommandText: string;
begin
  if (not Assigned(argv_startup)) or (not Assigned(argv_queried)) then
    I_Error('M_InitArgv(): the command line was not configured (M_ConfigureArgv)');

  M_EnterDataFolder;

  // the process, then the default file of the program (TCommandLineStartup)
  commandline := argv_startup.Collect;
  argv_queried.Attach(commandline);

  // myargv/myargc: the copy that the older code reads
  myargc := commandline.Count;
  for LIndex := 0 to myargc - 1 do
    myargv[LIndex] := commandline[LIndex];
  for LIndex := myargc to MAXARGS do
    myargv[LIndex] := '';

  LCommandText := fname(myargv[0]);
  for LIndex := 1 to myargc - 1 do
    LCommandText := LCommandText + ' ' + myargv[LIndex];
  printf('%s'#13#10, [LCommandText]);
end;

//==============================================================================
//
// M_SaveFileName
//
//==============================================================================
class function TArgvRoutines.M_SaveFileName(const AFileName: string): string;
begin
  if not Assigned(argv_savenames) then
    I_Error('M_SaveFileName(): the command line was not configured (M_ConfigureArgv)');
  Result := argv_savenames.ResolveName(AFileName);
end;

{$IFDEF DEBUG}
// the parameters that the program asked for
class procedure TArgvRoutines.SaveQueriedParameters;
var
  LNames: TArray<string>;
  LList: TDStringList;
  LIndex: integer;
begin
  if not Assigned(argv_queried) then
    Exit;
  LNames := argv_queried.QueriedNames;
  LList := TDStringList.Create;
  try
    for LIndex := 0 to High(LNames) do
      LList.Add(LNames[LIndex]);
    LList.SaveToFile('cmdparams.txt');
  finally
    LList.Free;
  end;
end;

initialization

finalization
  TArgvRoutines.SaveQueriedParameters;
{$ENDIF}

end.
