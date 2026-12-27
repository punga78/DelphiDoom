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

unit i_io;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Engine.RunMode.Intf,
  DelphiDoom.EngineSystem.StdoutBuffer;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TIoRoutines = class sealed
  public
    class var
      debugfile: TFile;
      stderr: TFile;
      stdout: TFile;
      // what the engine printed, as lines (TStdoutBuffer of IdTech1\EngineSystem)
      stdoutbuffer: TStdoutBuffer;
  public
    /// <summary>Creates the log files of the run</summary>
    class procedure I_InitializeIO; static;

    /// <summary>Closes the log files and the start up console</summary>
    class procedure I_ShutDownIO; static;

    /// <summary>
    ///   Gives the run mode (composition root): without a window (-nowindow) no message box is shown (their
    ///   text is already in the log files). Until it is given the message boxes are shown, as always
    /// </summary>
    class procedure I_IOConfigureRunMode(const ARunMode: IEngineRunMode); static;

    /// <summary>Message box over the window of the game</summary>
    class procedure I_IOMessageBox(const AText: string); static;

    /// <summary>Error message box over the window of the game</summary>
    class procedure I_IOErrorMessageBox(const AText: string); static;

    /// <summary>Appends the text to the buffer of the standard output</summary>
    class procedure I_IOprintf(const AText: string); static;

    /// <summary>Window that owns the message boxes; 0 means the main window</summary>
    class procedure I_IOSetWindowHandle(const AHandle: NativeUInt); static;
  end;

implementation

uses
  Windows,
  d_main,
  g_game,
  i_mainwindow,
{$IFNDEF FPC}
  i_startup,
{$ENDIF}
  m_argv,
  DelphiDoom.EngineSystem.Types,
  DelphiDoom.EngineSystem.LogFileNames;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TIoData = class sealed
  public
    class var
      msghandle: NativeUInt; // an HWND: pointer sized
      // given by the composition root (I_IOConfigureRunMode); nil before it, when an error of the composition
      // itself still shows its message box
      runmode: IEngineRunMode;
  end;

const
{$IFDEF DOOM}
  basename = 'Doom';
{$ENDIF}
{$IFDEF HERETIC}
  basename = 'Heretic';
{$ENDIF}
{$IFDEF HEXEN}
  basename = 'Hexen';
{$ENDIF}
{$IFDEF STRIFE}
  basename = 'Strife';
{$ENDIF}

//==============================================================================
//
// I_IOConfigureRunMode
//
//==============================================================================
class procedure TIoRoutines.I_IOConfigureRunMode(const ARunMode: IEngineRunMode);
begin
  TIoData.runmode := ARunMode;
end;

//==============================================================================
//
// I_IOMessageBox
//
//==============================================================================
class procedure TIoRoutines.I_IOMessageBox(const AText: string);
begin
  // without a window nobody is there to click: the text was already printed (the standard output file)
  if not (Assigned(TIoData.runmode) and TIoData.runmode.IsWindowless) then
    MessageBox(TIoData.msghandle, PChar(AText), AppTitle, MB_OK);
end;

//==============================================================================
//
// I_IOErrorMessageBox
//
//==============================================================================
class procedure TIoRoutines.I_IOErrorMessageBox(const AText: string);
begin
  // without a window the error (a broken map, a missing lump) is read next to the exit code: the log sends the
  // same text to the file of the errors and to the standard error of the process
  if not (Assigned(TIoData.runmode) and TIoData.runmode.IsWindowless) then
    MessageBox(TIoData.msghandle, PChar(AText), AppTitle, MB_OK or MB_ICONERROR or MB_APPLMODAL);
end;

//==============================================================================
//
// I_IOprintf
//
//==============================================================================
class procedure TIoRoutines.I_IOprintf(const AText: string);
begin
  if Length(AText) = 0 then
    Exit;

  TIoRoutines.stdoutbuffer.Append(AText);

  if IsConsole then
    write(AText);
end;

//==============================================================================
//
// I_InitializeIO
//
//==============================================================================
class procedure TIoRoutines.I_InitializeIO;
var
  LNames: TLogFileSet;
  LCdFolder: string;
begin
  LCdFolder := '';
  if TArgvRoutines.M_CheckParmCDROM then
    LCdFolder := CD_WORKDIR;
  LNames := TLogFileNames.Build(basename,
{$IFDEF OPENGL}
    true,
{$ELSE}
    false,
{$ENDIF}
    TArgvRoutines.M_CheckParm('-debugfile') <> 0, TGameSession.ConsolePlayer, LCdFolder);

  TDelphiRoutines.MkDir(TArgvRoutines.M_SaveFileName('DATA'));
  TDelphiRoutines.MkDir(TArgvRoutines.M_SaveFileName('DATA\LOGS'));

  TConsolePrinter.Printf(' error output to: %s'#13#10, [LNames.ErrorFile]);
  TIoRoutines.stderr := TFile.Create(LNames.ErrorFile, fCreate);
  TConsolePrinter.Printf(' debug output to: %s'#13#10, [LNames.DebugFile]);
  TIoRoutines.debugfile := TFile.Create(LNames.DebugFile, fCreate);
  TConsolePrinter.Printf(' standard output to: %s'#13#10, [LNames.StdoutFile]);
  TIoRoutines.stdout := TFile.Create(LNames.StdoutFile, fCreate);
end;

//==============================================================================
//
// I_ShutDownIO
//
//==============================================================================
class procedure TIoRoutines.I_ShutDownIO;
begin
  TIoRoutines.stderr.Free;
  TIoRoutines.debugfile.Free;
  TIoRoutines.stdout.Free;
{$IFNDEF FPC}
  TStartupConsoleRoutines.SUC_Close;
{$ENDIF}
end;

//==============================================================================
//
// I_IOSetWindowHandle
//
//==============================================================================
class procedure TIoRoutines.I_IOSetWindowHandle(const AHandle: NativeUInt);
begin
  if AHandle <> 0 then
    TIoData.msghandle := AHandle
  else
    TIoData.msghandle := TGameWindowRoutines.hMainWnd;
end;

initialization

  TIoRoutines.stdoutbuffer := TStdoutBuffer.Create;

finalization

  TIoRoutines.stdoutbuffer.Free;

end.
