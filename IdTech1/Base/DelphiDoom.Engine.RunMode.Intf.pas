{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - how the program runs: with or without a window         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.RunMode.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   How the program runs (issue #47): in a window, as always, or without one (-nowindow), to try a level
  ///   with nobody at the computer. Without a window nothing is shown (no start up console, no window of the
  ///   game, no message box), nothing reads the keyboard, the mouse or the joystick and no sound or music
  ///   device is opened; the game itself runs as it does in a window
  /// </summary>
  IEngineRunMode = interface
    ['{C7E40B2D-5A19-4F83-9D6E-1B82F3A0C459}']
    /// <summary>True when the program runs without a window (-nowindow)</summary>
    function IsWindowless: Boolean;
  end;

implementation

end.
