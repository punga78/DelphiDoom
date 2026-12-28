{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the renderer draws over the pages of the demos    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.PageLogo.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   What one renderer only draws over a page of the demo sequence (issue #252, slice 3): the
  ///   FULLHD logo of D_PageDrawer of the four d_main.pas. Once per frame of a page, never per
  ///   column or pixel
  /// </summary>
  IEngineRendererPageLogo = interface
    ['{B2E7C4A1-3D58-4F96-8A0B-6C1E9D47F2A5}']
    /// <summary>After V_PageDrawer; ADemoSequence is the page of the demo sequence on screen</summary>
    procedure DrawOverPage(const ADemoSequence: Integer);
  end;

implementation

end.
