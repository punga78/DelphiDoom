{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the stretch of the status bar as v_video asks it       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.StatusBar.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The part of V_StatusBarStretch (v_video, Doom only) and of ST_Drawer (st_stuff of Doom) that depends on the
  ///   renderer of the program (issue #252, slices 3 and 4). Once per frame with the status bar redrawn or off;
  ///   an interface of its own and not a method of
  ///   IEngineRendererSurface because the two bodies exist only in Doom
  /// </summary>
  IEngineRendererStatusBar = interface
    ['{8E4C2A71-3B9D-4F06-A5E8-1D7B6C0F9E24}']
    /// <summary>
    ///   Stretches the status bar of 320 pixels over a wide screen: on the 8 or 32 bit screen in software, after the
    ///   border under the bar is filled; on the 32 bit surface in OpenGL
    /// </summary>
    procedure StretchStatusBar;
    /// <summary>
    ///   With the status bar off, ST_Drawer only does the palette and draws nothing (OpenGL, True); the software
    ///   goes on and refreshes the widgets (False). Asked once per frame, only when the bar is off
    /// </summary>
    function SkipsHiddenStatusBar: Boolean;
  end;

implementation

end.
