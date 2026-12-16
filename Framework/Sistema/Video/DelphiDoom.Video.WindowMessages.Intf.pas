{******************************************************************************}
{                                                                              }
{  DelphiDoom: video library - the contract of the window messages             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Video.WindowMessages.Intf;

{$I DelphiDoom.Video.inc}

interface

uses
  Winapi.Windows;

type
  /// <summary>The messages of the game window, the part that the window procedure does not leave to Windows</summary>
  IVideoWindowMessages = interface
    ['{B1D7F360-2A9E-4C54-8E07-6F3B95C1D248}']
    /// <summary>
    ///   Reacts to a message of the game window. True when the message is answered with AResult; False when
    ///   the window procedure has to pass it to DefWindowProc (also after a reaction, as for the activation)
    /// </summary>
    /// <remarks>ABlockTaskList is True in the full screen modes that do not let the task list open</remarks>
    function Handle(const AWindow: HWND; const AMessage: UINT; const AWParam: WPARAM;
      const ABlockTaskList: Boolean; out AResult: LRESULT): Boolean;
  end;

implementation

end.
