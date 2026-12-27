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
//
// DESCRIPTION:
//   Main program, simply calls D_DoomMain high level loop.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit i_main;

{$I Doom32.inc}

{$WARN SYMBOL_DEPRECATED OFF}

interface

uses
  Windows,
  DelphiDoom.Engine.RunMode.Intf,
  DelphiDoom.Video.WindowMessages.Intf;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates. The window procedure, a callback of
  ///   Windows, stays a free routine
  /// </summary>
  TEntryPointRoutines = class sealed
  public
    class var
      NATIVEWIDTH: integer;
      NATIVEHEIGHT: integer;
    /// <summary>Gives what the window does with its messages (composition root)</summary>
    class procedure I_ConfigureWindowMessages(const AMessages: IVideoWindowMessages); static;
    /// <summary>
    ///   Gives the run mode (composition root): without a window (-nowindow) the window of the game is a
    ///   message-only window, that Windows never shows
    /// </summary>
    class procedure I_ConfigureRunMode(const ARunMode: IEngineRunMode); static;

    /// <summary>Creates the main window and runs the game</summary>
    class procedure DoomMain; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  g_game,
  i_system,
  i_mainwindow,
  m_argv,
  m_base,
  d_main,
  DelphiDoom.Video.Types;

const
  SMissingWindowMessages = 'I_ConfigureWindowMessages() was not called: the window messages are missing';
  SMissingRunMode = 'I_ConfigureRunMode() was not called: the run mode is missing';

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TEntryPointData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root (I_ConfigureWindowMessages)
      window_messages: IVideoWindowMessages = nil;
      // given by the composition root (I_ConfigureRunMode)
      run_mode: IEngineRunMode = nil;
  end;

//==============================================================================
//
// I_ConfigureWindowMessages
//
//==============================================================================
class procedure TEntryPointRoutines.I_ConfigureWindowMessages(const AMessages: IVideoWindowMessages);
begin
  TEntryPointData.window_messages := AMessages;
end;

//==============================================================================
//
// I_ConfigureRunMode
//
//==============================================================================
class procedure TEntryPointRoutines.I_ConfigureRunMode(const ARunMode: IEngineRunMode);
begin
  TEntryPointData.run_mode := ARunMode;
end;

//==============================================================================
//
// WindowProc
//
//==============================================================================
function WindowProc(AWindow: HWND; AMessage: UINT; AWParam: WPARAM;
  ALParam: LPARAM): LRESULT; stdcall; export;
begin
  // no handler only after the finalization of the units: the window behaves like any other
  if Assigned(TEntryPointData.window_messages) then
    if TEntryPointData.window_messages.Handle(AWindow, AMessage, AWParam, TGameDefState.soft_fullscreen = FULLSCREEN_EXCLUSIVE, Result) then
      Exit;

  Result := DefWindowProc(AWindow, AMessage, AWParam, ALParam);
end;

//==============================================================================
//
// DoomMain
//
//==============================================================================
class procedure TEntryPointRoutines.DoomMain;
var
  LWindowClass: TWndClass;
  LExStyle: integer;
  LCaption: string;
  LParent: HWND;
begin
  if not Assigned(TEntryPointData.window_messages) then
    I_Error(SMissingWindowMessages);
  if not Assigned(TEntryPointData.run_mode) then
    I_Error(SMissingRunMode);

  TSystemRoutines.I_SetDPIAwareness;

  NATIVEWIDTH := TSystemRoutines.I_ScreenWidth;
  NATIVEHEIGHT := TSystemRoutines.I_ScreenHeight;

  TDelphiRoutines.ZeroMemory(@LWindowClass, SizeOf(LWindowClass));
  LWindowClass.lpfnWndProc := @WindowProc;
  LWindowClass.hbrBackground := GetStockObject(DKGRAY_BRUSH);
  LWindowClass.lpszClassName := WINCLASSNAME;
  if HPrevInst = 0 then
  begin
    LWindowClass.hInstance := HInstance;
    LWindowClass.hIcon := LoadIcon(HInstance, 'MAINICON');
    LWindowClass.hCursor := 0;
    if RegisterClass(LWindowClass) = 0 then
      halt(1);
  end;

  if TGameDefState.soft_fullscreen = FULLSCREEN_EXCLUSIVE then
    LExStyle := WS_EX_TOPMOST
  else
    LExStyle := 0;

  LCaption := TMainRoutines.D_Version + ' - ' + TMainRoutines.D_VersionBuilt;

  // Without a window (-nowindow) the window of the game is message-only: it has a handle, it receives the
  // messages that the engine posts to itself (I_Quit is a WM_DESTROY) and the frame is converted as always
  // (I_BlitBuffer wants a handle), but ShowWindow and SetWindowPos never make it visible
  if TEntryPointData.run_mode.IsWindowless then
    LParent := HWND_MESSAGE
  else
    LParent := 0;

  TGameWindowRoutines.hMainWnd := CreateWindowEx(
    LExStyle,
    LWindowClass.lpszClassName,
    PChar(LCaption),
    WINDOW_STYLE_FS,
    TGameWindowRoutines.windowxpos, TGameWindowRoutines.windowypos, 0, 0,
    LParent,
    0,
    HInstance,
    nil);

  SetWindowLong(TGameWindowRoutines.hMainWnd, GWL_STYLE, 0);

  // the cursor of whoever uses the computer is not touched without a window
  if not TEntryPointData.run_mode.IsWindowless then
    SetCursor(0);
  TMainRoutines.D_DoomMain;
end;

end.

