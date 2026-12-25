{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the renderer rules of the games ask the renderer  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.RuleSteps.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The part of the renderer rules of the games (DelphiDoom.Engine.Renderer.*Rules) that depends on
  ///   the renderer of the program (issue #252, slice 5): the height of the view above the status bar and
  ///   the blank view behind the chase camera. Cold: when the size of the view changes
  ///   (R_ExecuteSetViewSize) and in the frames where the chase camera is pulled in
  /// </summary>
  IEngineRendererRuleSteps = interface
    ['{3B7C9E41-5A2D-4F86-B1E3-7D0C4A9F2E58}']
    /// <summary>
    ///   The height of the view above a status bar whose top is the row AStatusBarY of the 320x200
    ///   screen, as the numbers of TRendererViewTables
    /// </summary>
    procedure ViewHeights(const AStatusBarY: Integer; out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
    /// <summary>
    ///   As ViewHeights, with the full height measured from the bottom of the screen: the status bar is
    ///   AStatusBarHeight rows of the 320x200 screen (Strife)
    /// </summary>
    procedure ViewHeightsAboveStatusBar(const AStatusBarY, AStatusBarHeight: Integer;
      out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
    /// <summary>
    ///   The chase camera had to come nearer the player to see him (R_AdjustChaseCamera of r_camera): the
    ///   software blanks the view with the colour nearest to black, so that what the view does not cover is
    ///   not left from the frame before; nothing in OpenGL. Only in the frames where the camera is pulled
    ///   in, never per column or per pixel
    /// </summary>
    procedure BlankBehindChaseCamera;
  end;

implementation

end.
