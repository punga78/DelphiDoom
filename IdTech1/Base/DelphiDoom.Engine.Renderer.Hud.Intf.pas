{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the heads-up display asks of the renderer         }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Hud.Intf;

{$I Doom32.inc}

interface

uses
  m_fixed;

type
  /// <summary>
  ///   The part of the heads-up display (hu_stuff.pas and TEngineHudDrawer) that depends on the
  ///   renderer of the program (issue #252, slice 4): the software renderer draws the widgets in
  ///   the 320x200 coordinates and lets V_DrawPatch scale them, OpenGL draws them in the
  ///   coordinates of the screen. Tepid: once per widget or per frame, never per glyph or pixel
  /// </summary>
  IEngineRendererHud = interface
    ['{2F6A9C14-7E3B-4D58-A1C0-5B8E3D9F6A27}']
    /// <summary>The width of the screen the text lines wrap in: 320, or the width of the screen</summary>
    function LineWidth: Integer;
    /// <summary>
    ///   True if the glyphs of the text lines are in the 320x200 coordinates and V_DrawPatch
    ///   scales them (the preserve argument of V_DrawPatch)
    /// </summary>
    function ScalesGlyphs: Boolean;
    /// <summary>A row of the 200 rows of the screen in the coordinates of the widgets</summary>
    function ScaleY(const AY: Integer): Integer;
    /// <summary>
    ///   A column of the map title and of the time of the level of Heretic and Hexen in the
    ///   coordinates of the widgets (OpenGL divides by 200, not by 320, as it always did)
    /// </summary>
    function ScaleTitleX(const AX: Integer): Integer;
    /// <summary>
    ///   Draws the frames per second with the small font; gives the rows it takes in the height of
    ///   the heads-up display (HU_Height)
    /// </summary>
    function DrawFramesPerSecond(const AText: string): Integer;
    /// <summary>
    ///   Where the bar of the progress of the demo goes: AProgress is G_DemoProgress, AX and AY
    ///   the first patch, ALength the length of the bar; gives the transparent argument of
    ///   V_DrawPatchTransparent
    /// </summary>
    function PlaceDemoProgress(const AProgress: fixed_t; out AX, AY, ALength: Integer): Boolean;
  end;

implementation

end.
