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
  ///   The part of V_StatusBarStretch (v_video, Doom only) that depends on the renderer of the program (issue #252,
  ///   slice 4). Once per frame with the status bar redrawn; an interface of its own and not a method of
  ///   IEngineRendererSurface because the two bodies exist only in Doom
  /// </summary>
  IEngineRendererStatusBar = interface
    ['{8E4C2A71-3B9D-4F06-A5E8-1D7B6C0F9E24}']
    /// <summary>
    ///   Stretches the status bar of 320 pixels over a wide screen: on the 8 or 32 bit screen in software, after the
    ///   border under the bar is filled; on the 32 bit surface in OpenGL
    /// </summary>
    procedure StretchStatusBar;
  end;

implementation

end.
