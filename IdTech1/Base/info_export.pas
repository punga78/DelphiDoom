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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit info_export;

{$I Doom32.inc}

interface

uses
  DelphiDoom.TableExport.Intf,
  DelphiDoom.TableExport.Saver.Intf,
  DelphiDoom.Engine.TableExport.DataOptions.Intf;

type
  /// <summary>
  ///   The export of the info tables as Pascal source, as static methods
  ///   (issue #266): same unit, no virtual call and no interface. The old names stay as one line delegates
  /// </summary>
  TInfoExportRoutines = class sealed
  strict private
    /// <summary>
    ///   The configured writer; I_Error without configuration
    /// </summary>
    class function Info_PascalWriter: IExportPascalWriter; static;
    /// <summary>
    ///   Saves the text to a .txt file
    /// </summary>
    class procedure Info_SavePascal(const AFileName: string; const AContent: string); static;
    /// <summary>
    ///   Console command: all the things and states
    /// </summary>
    class procedure CmdExportInfoPascal(const AFileName: string); static;
    /// <summary>
    ///   Console command: the built in things and states
    /// </summary>
    class procedure CmdExportInfoPascalBI(const AFileName: string); static;
    /// <summary>
    ///   Console command: the constants of all the things
    /// </summary>
    class procedure CmdExportInfoPascalConst(const AFileName: string); static;
    /// <summary>
    ///   Console command: the constants of the built in things
    /// </summary>
    class procedure CmdExportInfoPascalConstBI(const AFileName: string); static;
  public
    /// <summary>
    ///   Gives the writer of the Pascal tables and what saves it (ComposeEngine)
    /// </summary>
    class procedure Info_ConfigureExport(const AWriter: IExportPascalWriter; const ASaver: ITableExportSaver); static;
    /// <summary>
    ///   Gives the options -exporttables and -checktables (ComposeEngine); Info_RunDataOptions runs them
    /// </summary>
    class procedure Info_ConfigureDataOptions(const AOptions: IEngineTableDataOptions); static;
    /// <summary>
    ///   Runs the options -exporttables and -checktables, once: right after the actions are registered
    ///   (DEH_Init) and before any patch, so the tables are the built in ones with their action names
    /// </summary>
    class procedure Info_RunDataOptions; static;
    /// <summary>
    ///   The Pascal source of the things in the range
    /// </summary>
    class function Info_GetMobjinfoPascal(const AStart: integer = 0; const AFinish: integer = -1): string; static;
    /// <summary>
    ///   The Pascal source of the thing constants in the range
    /// </summary>
    class function Info_GetMobjinfoPascalConst(const AStart: integer = 0; const AFinish: integer = -1): string; static;
    /// <summary>
    ///   The Pascal source of the states in the range
    /// </summary>
    class function Info_GetStatesPascal(const AStart: integer = 0; const AFinish: integer = -1): string; static;
    /// <summary>
    ///   Registers the console commands of the export, once
    /// </summary>
    class procedure Info_InitExportCommands; static;
  end;

implementation

uses
  d_delphi,
  c_cmds,
  i_system,
  info_h,
  m_argv;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TInfoExportData = class sealed
  public
    class var
      pascal_writer: IExportPascalWriter;
      pascal_saver: ITableExportSaver;
      data_options: IEngineTableDataOptions;
    class var
      export_commands_registered: boolean;
      data_options_done: boolean;
  end;

//==============================================================================
//
// Info_ConfigureDataOptions
//
//==============================================================================
class procedure TInfoExportRoutines.Info_ConfigureDataOptions(const AOptions: IEngineTableDataOptions);
begin
  TInfoExportData.data_options := AOptions;
end;

//==============================================================================
//
// Info_ConfigureExport
//
//==============================================================================
class procedure TInfoExportRoutines.Info_ConfigureExport(const AWriter: IExportPascalWriter; const ASaver: ITableExportSaver);
begin
  TInfoExportData.pascal_writer := AWriter;
  TInfoExportData.pascal_saver := ASaver;
end;

//==============================================================================
//
// Info_PascalWriter
//
//==============================================================================
class function TInfoExportRoutines.Info_PascalWriter: IExportPascalWriter;
begin
  if not Assigned(TInfoExportData.pascal_writer) then
    I_Error('Info_PascalWriter(): the export is not configured (ComposeEngine was not called)');
  result := TInfoExportData.pascal_writer;
end;

//==============================================================================
//
// Info_GetMobjinfoPascal
//
//==============================================================================
class function TInfoExportRoutines.Info_GetMobjinfoPascal(const AStart: integer = 0; const AFinish: integer = -1): string;
begin
  result := Info_PascalWriter.Things(AStart, AFinish);
end;

//==============================================================================
//
// Info_GetMobjinfoPascalConst
//
//==============================================================================
class function TInfoExportRoutines.Info_GetMobjinfoPascalConst(const AStart: integer = 0; const AFinish: integer = -1): string;
begin
  result := Info_PascalWriter.ThingConstants(AStart, AFinish);
end;

//==============================================================================
//
// Info_GetStatesPascal
//
//==============================================================================
class function TInfoExportRoutines.Info_GetStatesPascal(const AStart: integer = 0; const AFinish: integer = -1): string;
begin
  result := Info_PascalWriter.States(AStart, AFinish);
end;

//==============================================================================
//
// Info_SavePascal
//
//==============================================================================
class procedure TInfoExportRoutines.Info_SavePascal(const AFileName: string; const AContent: string);
begin
  if not Assigned(TInfoExportData.pascal_saver) then
    I_Error('Info_SavePascal(): the export is not configured (ComposeEngine was not called)');
  TInfoExportData.pascal_saver.SaveText(AFileName, '.txt', 'Please specify the filename to save info export'#13#10,
    'Info settings saved to %s'#13#10,
    function: string
    begin
      Result := AContent;
    end);
end;

//==============================================================================
//
// CmdExportInfoPascal
//
//==============================================================================
class procedure TInfoExportRoutines.CmdExportInfoPascal(const AFileName: string);
begin
  Info_SavePascal(AFileName, TInfoExportRoutines.Info_GetMobjinfoPascal + TInfoExportRoutines.Info_GetStatesPascal);
end;

//==============================================================================
//
// CmdExportInfoPascalBI
//
//==============================================================================
class procedure TInfoExportRoutines.CmdExportInfoPascalBI(const AFileName: string);
begin
  Info_SavePascal(AFileName,
    TInfoExportRoutines.Info_GetMobjinfoPascal(0, Ord(DO_NUMMOBJTYPES) - 1) + TInfoExportRoutines.Info_GetStatesPascal(0, Ord(DO_NUMSTATES) - 1));
end;

//==============================================================================
//
// CmdExportInfoPascalConst
//
//==============================================================================
class procedure TInfoExportRoutines.CmdExportInfoPascalConst(const AFileName: string);
begin
  Info_SavePascal(AFileName, TInfoExportRoutines.Info_GetMobjinfoPascalConst);
end;

//==============================================================================
//
// CmdExportInfoPascalConstBI
//
//==============================================================================
class procedure TInfoExportRoutines.CmdExportInfoPascalConstBI(const AFileName: string);
begin
  Info_SavePascal(AFileName, TInfoExportRoutines.Info_GetMobjinfoPascalConst(0, Ord(DO_NUMMOBJTYPES) - 1));
end;

//==============================================================================
//
// Info_InitExportCommands
//
//==============================================================================
class procedure TInfoExportRoutines.Info_InitExportCommands;
begin
  if TInfoExportData.export_commands_registered then
    exit;
  TConsoleCommandRoutines.C_AddCmd('ExportInfoPascal, InfoExportPascal', @CmdExportInfoPascal);
  TConsoleCommandRoutines.C_AddCmd('SaveInfoPascal, InfoSavePascal', @CmdExportInfoPascal);
  TConsoleCommandRoutines.C_AddCmd('ExportInfoPascalBI, InfoExportPascalBI, ExportInfoPascalBuiltIn, InfoExportPascalBuiltIn', @CmdExportInfoPascalBI);
  TConsoleCommandRoutines.C_AddCmd('SaveInfoPascalBI, InfoSavePascalBI, SaveInfoPascalBuiltIn, InfoSavePascalBuiltIn', @CmdExportInfoPascalBI);
  TConsoleCommandRoutines.C_AddCmd('ExportInfoPascalConst, InfoExportPascalConst, SaveInfoPascalConst, InfoSavePascalConst', @CmdExportInfoPascalConst);
  TConsoleCommandRoutines.C_AddCmd('ExportInfoPascalConstBI, InfoExportPascalConstBI, SaveInfoPascalConstBI, InfoSavePascalConstBI', @CmdExportInfoPascalConstBI);

  TInfoExportData.export_commands_registered := true;
end;

//==============================================================================
//
// Info_RunDataOptions
//
//==============================================================================
class procedure TInfoExportRoutines.Info_RunDataOptions;
begin
  if TInfoExportData.data_options_done then
    exit;
  TInfoExportData.data_options_done := true;
  if Assigned(TInfoExportData.data_options) then
    TInfoExportData.data_options.Run;
end;

end.
