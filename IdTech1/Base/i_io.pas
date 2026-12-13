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
  DelphiDoom.EngineSystem.StdoutBuffer;

var
  debugfile: TFile;
  stderr: TFile;
  stdout: TFile;
  // what the engine printed, as lines (TStdoutBuffer of IdTech1\EngineSystem)
  stdoutbuffer: TStdoutBuffer;

//==============================================================================
//
// I_InitializeIO
//
//==============================================================================
procedure I_InitializeIO;

//==============================================================================
//
// I_ShutDownIO
//
//==============================================================================
procedure I_ShutDownIO;

//==============================================================================
//
// I_IOMessageBox
//
//==============================================================================
procedure I_IOMessageBox(const AText: string);

//==============================================================================
//
// I_IOErrorMessageBox
//
//==============================================================================
procedure I_IOErrorMessageBox(const AText: string);

//==============================================================================
//
// I_IOprintf
//
//==============================================================================
procedure I_IOprintf(const AText: string);

//==============================================================================
//
// I_IOSetWindowHandle
//
//==============================================================================
procedure I_IOSetWindowHandle(const AHandle: NativeUInt);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TIoRoutines = class sealed
  public
    /// <summary>Creates the log files of the run</summary>
    class procedure I_InitializeIO; static;

    /// <summary>Closes the log files and the start up console</summary>
    class procedure I_ShutDownIO; static;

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

var
  msghandle: NativeUInt = 0; // an HWND: pointer sized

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

procedure I_InitializeIO;
begin
  TIoRoutines.I_InitializeIO;
end;

procedure I_ShutDownIO;
begin
  TIoRoutines.I_ShutDownIO;
end;

procedure I_IOMessageBox(const AText: string);
begin
  TIoRoutines.I_IOMessageBox(AText);
end;

procedure I_IOErrorMessageBox(const AText: string);
begin
  TIoRoutines.I_IOErrorMessageBox(AText);
end;

procedure I_IOprintf(const AText: string);
begin
  TIoRoutines.I_IOprintf(AText);
end;

procedure I_IOSetWindowHandle(const AHandle: NativeUInt);
begin
  TIoRoutines.I_IOSetWindowHandle(AHandle);
end;

//==============================================================================
//
// I_IOMessageBox
//
//==============================================================================
class procedure TIoRoutines.I_IOMessageBox(const AText: string);
begin
  MessageBox(msghandle, PChar(AText), AppTitle, MB_OK);
end;

//==============================================================================
//
// I_IOErrorMessageBox
//
//==============================================================================
class procedure TIoRoutines.I_IOErrorMessageBox(const AText: string);
begin
  MessageBox(msghandle, PChar(AText), AppTitle, MB_OK or MB_ICONERROR or MB_APPLMODAL);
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

  stdoutbuffer.Append(AText);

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
  if M_CheckParmCDROM then
    LCdFolder := CD_WORKDIR;
  LNames := TLogFileNames.Build(basename,
{$IFDEF OPENGL}
    true,
{$ELSE}
    false,
{$ENDIF}
    M_CheckParm('-debugfile') <> 0, TGameSession.ConsolePlayer, LCdFolder);

  MkDir(M_SaveFileName('DATA'));
  MkDir(M_SaveFileName('DATA\LOGS'));

  printf(' error output to: %s'#13#10, [LNames.ErrorFile]);
  stderr := TFile.Create(LNames.ErrorFile, fCreate);
  printf(' debug output to: %s'#13#10, [LNames.DebugFile]);
  debugfile := TFile.Create(LNames.DebugFile, fCreate);
  printf(' standard output to: %s'#13#10, [LNames.StdoutFile]);
  stdout := TFile.Create(LNames.StdoutFile, fCreate);
end;

//==============================================================================
//
// I_ShutDownIO
//
//==============================================================================
class procedure TIoRoutines.I_ShutDownIO;
begin
  stderr.Free;
  debugfile.Free;
  stdout.Free;
{$IFNDEF FPC}
  SUC_Close;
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
    msghandle := AHandle
  else
    msghandle := hMainWnd;
end;

initialization

  stdoutbuffer := TStdoutBuffer.Create;

finalization

  stdoutbuffer.Free;

end.
