{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the full screen pages of Heretic and Hexen as v_video  }
{  asks the renderer                                                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Pages.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The part of V_PageDrawer of Heretic and Hexen (v_video) that depends on the renderer of the program
  ///   (issue #252, slice 4): their pages are raw 320x200 lumps. Once per frame of a page (title, help, finale);
  ///   an interface of its own because Doom and Strife draw the pages with IVideoPageDrawer
  /// </summary>
  IEngineRendererPages = interface
    ['{5B2E9D47-1C8A-4F63-9E05-A7D3B6F28C14}']
    /// <summary>
    ///   Draws the page APageName (an external texture, or the raw lump) and stretches it over a wide screen: on the
    ///   8 or 32 bit foreground screen in software, on the 32 bit surface in OpenGL
    /// </summary>
    procedure DrawPage(const APageName: string);
  end;

implementation

end.
