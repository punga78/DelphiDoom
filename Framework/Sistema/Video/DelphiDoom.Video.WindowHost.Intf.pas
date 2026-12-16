{******************************************************************************}
{                                                                              }
{  DelphiDoom: video library - what the window messages need from the program  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Video.WindowHost.Intf;

{$I DelphiDoom.Video.inc}

interface

uses
  Winapi.Windows;

type
  /// <summary>
  ///   What the handling of the messages of the game window does to the program. The engine gives it (the
  ///   globals of i_system and the input poller); a fake gives it in the tests
  /// </summary>
  IVideoWindowHost = interface
    ['{5E2C9A41-7B36-4D8F-9C15-0A84E6F2B7D9}']
    /// <summary>True when the game is shutting down: the window then behaves like any other</summary>
    function IsGameFinished: Boolean;
    /// <summary>Removes the mouse cursor</summary>
    procedure HideCursor;
    /// <summary>The window has lost (True) or got back (False) the focus</summary>
    procedure SetInBackground(const AInBackground: Boolean);
    /// <summary>Takes the window off the screen</summary>
    procedure HideWindow(const AWindow: HWND);
    /// <summary>Ends the program</summary>
    procedure Quit;
  end;

implementation

end.
