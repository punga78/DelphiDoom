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
//  Main Window declaration
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit i_mainwindow;

{$I Doom32.inc}

interface

uses
  Windows;

const
  WINDOW_STYLE_FS = (WS_OVERLAPPED);
  WINDOW_STYLE_W = (WS_POPUPWINDOW or WS_TABSTOP or WS_VISIBLE or WS_SYSMENU or WS_CAPTION);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TGameWindowRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      windowxpos: integer = 0;
      windowypos: integer = 0;
    class var
      hMainWnd: HWND;
  public
    /// <summary>Width and height of the frame of the main window around its client area</summary>
    class procedure I_GetWindowClientOffset(var ADw, ADh: integer); static;

    /// <summary>Position of the main window on the screen</summary>
    class procedure I_GetWindowPosition(var ADw, ADh: integer); static;
  end;

implementation

//==============================================================================
//
// I_GetWindowClientOffset
//
//==============================================================================
class procedure TGameWindowRoutines.I_GetWindowClientOffset(var ADw, ADh: integer);
var
  LWindow, LClient: TRect;
begin
  GetClientRect(TGameWindowRoutines.hMainWnd, LClient);
  GetWindowRect(TGameWindowRoutines.hMainWnd, LWindow);
  ADw := (LWindow.Right - LWindow.Left) - (LClient.Right - LClient.Left);
  ADh := (LWindow.Bottom - LWindow.Top) - (LClient.Bottom - LClient.Top);
end;

//==============================================================================
//
// I_GetWindowPosition
//
//==============================================================================
class procedure TGameWindowRoutines.I_GetWindowPosition(var ADw, ADh: integer);
var
  LWindow: TRect;
begin
  GetWindowRect(TGameWindowRoutines.hMainWnd, LWindow);
  ADw := LWindow.Left;
  ADh := LWindow.Top;
end;

end.
