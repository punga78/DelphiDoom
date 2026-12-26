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
//  Gamma correction LUT.
//  Functions to draw patches (by post) directly to screen.
//  Functions to blit a block to the screen.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit v_video;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Video.PatchZoomer,
  doomdef,
  m_fixed,
// Needed because we are refering to patches.
  r_defs,
  v_data,
  mt_utils,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingFlatShrinker.Intf,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Engine.Texture.Intf,
  DelphiDoom.Engine.Renderer.Palette.Intf,
  DelphiDoom.Engine.Renderer.Surface.Intf,
{$IFDEF DOOM}
  DelphiDoom.Engine.Renderer.StatusBar.Intf,
{$ENDIF}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  DelphiDoom.Engine.Renderer.Pages.Intf,
{$ENDIF}
  DelphiDoom.Video.PageDrawer.Intf;

//==============================================================================
// V_DrawBlock
//
// Draw a linear block of pixels into the view buffer.
//
//==============================================================================

//==============================================================================
//
// V_DrawLongBlock
//
//==============================================================================

//==============================================================================
// V_GetBlock
//
// Reads a linear block of pixels into the view buffer.
//
//==============================================================================

const
  GAMMASIZE = 5;

var
  // stays a variable: absolute has no class form (issue #277)
  videopal: array[0..255] of Cardinal absolute DelphiDoom.Video.PatchZoomer.TVideoPatchZoomer.VideoZoomPalette[0];

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TVideoRoutines = class sealed
  public
    // issue #277: the former unit variables, writable typed constants ({$J+} of Doom32.inc)
    const
      intermissionstretch: boolean = true;
      statusbarstretch: boolean = true;
    class var
      // issue #277: the former unit variable first (same address).
      // Integer: m_defs reads and writes it through a PInteger (tInteger); as a byte the write ran over the
      // following variable (since #266 wave 11 the first bytes of TVideoRoutines.gammatable)
      usegamma: integer;
      // The gamma tables, one row of 256 bytes for each level: they come from
      // Framework\Formati\Palette (V_ConfigureGamma), given by the composition root
      gammatable: array[0..GAMMASIZE - 1, 0..255] of byte;
      curpal: array[0..255] of Cardinal;
      cvideopal: array[0..255] of Cardinal;
{$IFNDEF OPENGL}
{$IFDEF HEXEN}
      skvideopal: array[0..255] of Cardinal;
{$ENDIF}
{$ENDIF}
      v_translation: PByteArray;
      default_palette: PLongWordArray;
  strict private
    class procedure V_CopyCustomScreen8(
      AScrA: PByteArray;
      AWidth: integer;
      AHeight: integer;
      ADestscrn: integer); static;
    class procedure V_CopyCustomScreen32(
      AScrA: PByteArray;
      AWidth: integer;
      AHeight: integer); static;
    class procedure V_CopyRect8(
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestscrn: integer;
      APreserve: boolean); static;
    class procedure V_CopyRect8_MT(
      AIdx, ANumidxs: integer;
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestscrn: integer;
      APreserve: boolean); static;
    class procedure V_CopyRect32(
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      APreserve: boolean); static;
    class procedure V_CopyRect32_MT(
      AIdx, ANumidxs: integer;
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      APreserve: boolean); static;
    class function V_CopyRect8_thr(AP: iterator_p): integer; stdcall; static;
    class function V_CopyRect32_thr(AP: iterator_p): integer; stdcall; static;
    class procedure V_CopyRectTransparent8(
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestscrn: integer;
      APreserve: boolean); static;
    class procedure V_CopyRectTransparent8_MT(
      AIdx, ANumidxs: integer;
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestscrn: integer;
      APreserve: boolean); static;
    class procedure V_CopyRectTransparent32(
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      APreserve: boolean); static;
    class procedure V_CopyRectTransparent32_MT(
      AIdx, ANumidxs: integer;
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      APreserve: boolean); static;
    class function V_CopyRectTransparent8_thr(AIt: iterator_p): integer; stdcall; static;
    class function V_CopyRectTransparent32_thr(AIt: iterator_p): integer; stdcall; static;
    class procedure V_CopyRectTransparentEx8(
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestscrn: integer;
      ADestw: integer;
      ADesth: integer); static;
    class procedure V_CopyRectTransparentEx8_MT(
      AIdx, ANumidxs: integer;
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestscrn: integer;
      ADestw: integer;
      ADesth: integer); static;
    class procedure V_CopyRectTransparentEx32(
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestw: integer;
      ADesth: integer); static;
    class procedure V_CopyRectTransparentEx32_MT(
      AIdx, ANumidxs: integer;
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestw: integer;
      ADesth: integer); static;
    class function V_CopyRectTransparentEx8_thr(AIt: iterator_p): integer; stdcall; static;
    class function V_CopyRectTransparentEx32_thr(AIt: iterator_p): integer; stdcall; static;
    class procedure V_CopyScreenTransparent8(
      ASrcscrn: integer;
      ADestscrn: integer; ASrcoffs: integer = 0; ADestoffs: integer = 0; ASize: integer = -1); static;
    class procedure V_CopyScreenTransparent32(
      ASrcscrn: integer;
      ASrcoffs: integer = 0; ADestoffs: integer = 0; ASize: integer = -1); static;
    class procedure V_DrawPatch8(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean); static;
    class procedure V_DrawPatch32(AX, AY: integer; APatch: Ppatch_t; APreserve: boolean); static;
{$IFNDEF OPENGL}
    class procedure V_DrawPatchTransparent8_Index(AIdx, ANumidxs: integer;
      AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean); static;
    class procedure V_DrawPatchTransparent8(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean);
      static;
    class procedure V_DrawPatchTransparent8_MT(
      AIdx, ANumidxs: integer;
      AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean); static;
{$ENDIF}
    class procedure V_DrawPatchTransparent32_Index(AIdx, ANumidxs: integer; AX, AY: integer; APatch: Ppatch_t;
      APreserve: boolean); static;
    class procedure V_DrawPatchTransparent32(AX, AY: integer; APatch: Ppatch_t; APreserve: boolean); static;
{$IFNDEF OPENGL}
    class procedure V_DrawPatchTransparent32_MT(
      AIdx, ANumidxs: integer;
      AX, AY: integer; APatch: Ppatch_t; APreserve: boolean); static;
{$ENDIF}
{$IFNDEF OPENGL}
    class function V_DrawPatchTransparent8_thr(AP: iterator_p): integer; stdcall; static;
    class function V_DrawPatchTransparent32_thr(AP: iterator_p): integer; stdcall; static;
{$ENDIF}
    class procedure V_DrawPatchZoomed8(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean;
      AFraczoom: fixed_t); static;
    class procedure V_DrawPatchZoomed32(AX, AY: integer; APatch: Ppatch_t; APreserve: boolean; AFraczoom: fixed_t);
      static;
    class procedure V_InitDefaultPalette; static;
  public
    /// <summary>Width of a screen buffer</summary>
    class function V_GetScreenWidth(AScrn: integer): integer; static;
    /// <summary>Height of a screen buffer</summary>
    class function V_GetScreenHeight(AScrn: integer): integer; static;
    /// <summary>Converts the palette used to draw on the 32 bit frame</summary>
    class procedure V_SetPalette(const APalette: PByteArray); static;
{$IFNDEF OPENGL}
{$IFDEF DOOM_OR_STRIFE}
    /// <summary>Converts the palette through the custom colormap</summary>
    class procedure V_CalcColorMapPalette; static;
{$ENDIF}
{$ENDIF}
    /// <summary>Allocates the screen buffers</summary>
    class procedure V_Init; static;
    /// <summary>Recreates the screen buffers</summary>
    class procedure V_ReInit; static;
    /// <summary>Frees the screen buffers</summary>
    class procedure V_ShutDown; static;
    /// <summary>Size in bytes of one screen buffer, or of all of them</summary>
    class function V_ScreensSize(const AScrn: integer = -1): integer; static;
    /// <summary>Stretches a buffer of any size over a screen</summary>
    class procedure V_CopyCustomScreen(
      ASrc: PByteArray;
      AWidth: integer;
      AHeight: integer;
      ADestscrn: integer); static;
    /// <summary>Copies a rectangle between screens</summary>
    class procedure V_CopyRect(
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestscrn: integer;
      APreserve: boolean); static;
    /// <summary>Copies a rectangle blending it with the destination</summary>
    class procedure V_CopyAddRect(
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestscrn: integer;
      APreserve: boolean;
      AAddfactor: fixed_t); static;
    /// <summary>Copies a rectangle skipping the transparent pixels</summary>
    class procedure V_CopyRectTransparent(
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestscrn: integer;
      APreserve: boolean); static;
    /// <summary>Copies a rectangle to a destination of another size, skipping the transparent pixels</summary>
    class procedure V_CopyRectTransparentEx(
      ASrcx: integer;
      ASrcy: integer;
      ASrcscrn: integer;
      AWidth: integer;
      AHeight: integer;
      ADestx: integer;
      ADesty: integer;
      ADestscrn: integer;
      ADestw: integer;
      ADesth: integer); static;
    /// <summary>Copies a screen skipping the transparent pixels</summary>
    class procedure V_CopyScreenTransparent(
      ASrcscrn: integer;
      ADestscrn: integer; ASrcoffs: integer = 0; ADestoffs: integer = 0; ASize: integer = -1); static;
    /// <summary>Darkens the background (the 32 bit screen of OpenGL, issue #252: declared in the two programs)</summary>
    class procedure V_ShadeBackground(const AOfs: integer = 0;
      const ACount: integer = -1); static;
{$IFNDEF OPENGL}
    /// <summary>Darkens a screen</summary>
    class procedure V_ShadeScreen(const AScn: integer; const AOfs: integer = 0;
      const ACount: integer = -1); static;
{$ENDIF}
    /// <summary>Copies a 320x200 lump to a screen</summary>
    class procedure V_CopyRawDataToScreen(AScrn: integer; const ALumpname: string); static;
    /// <summary>Replaces the transparent index of a screen with the nearest black</summary>
    class procedure V_RemoveTransparency(const AScn: integer; const AOfs: integer;
      const ACount: integer = -1); static;
    /// <summary>Draws a patch on a screen</summary>
    class procedure V_DrawPatch(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean); overload;
      static;
    /// <summary>Draws a patch on a screen</summary>
    class procedure V_DrawPatch(AX, AY: integer; AScrn: integer; const APatchname: string; APreserve: boolean);
      overload; static;
    /// <summary>Draws a patch on a screen</summary>
    class procedure V_DrawPatch(AX, AY: integer; AScrn: integer; const ALump: integer; APreserve: boolean); overload;
      static;
    /// <summary>Draws a patch with transparency</summary>
    class procedure V_DrawPatchTransparent(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean);
      static;
{$IFNDEF OPENGL}
    /// <summary>Draws a patch with transparency using the worker threads</summary>
    class procedure V_DrawPatchTransparentMT(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean);
      static;
{$ENDIF}
    /// <summary>Draws a patch scaled by a factor</summary>
    class procedure V_DrawPatchZoomed(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean;
      AFraczoom: fixed_t); static;
    /// <summary>Draws a patch mirrored horizontally</summary>
    class procedure V_DrawPatchFlipped(AX, AY: integer; AScrn: integer; APatch: Ppatch_t); static;
    /// <summary>Draws a full screen patch on the 320x200 temporary screen</summary>
    class procedure V_DrawPatchFullScreenTMP320x200(AP: Ppatch_t); overload; static;
    /// <summary>Draws a full screen patch on the 320x200 temporary screen</summary>
    class procedure V_DrawPatchFullScreenTMP320x200(const APname: string); overload; static;
    /// <summary>Draws a full screen patch on the 320x200 temporary screen</summary>
    class procedure V_DrawPatchFullScreenTMP320x200(const ALump: integer); overload; static;
    /// <summary>Draws a full screen patch on the 426x200 temporary screen</summary>
    class procedure V_DrawPatchFullScreenTMP426x200(AP: Ppatch_t); overload; static;
    /// <summary>Draws a full screen patch on the 426x200 temporary screen</summary>
    class procedure V_DrawPatchFullScreenTMP426x200(const APname: string); overload; static;
    /// <summary>Draws a full screen patch on the 426x200 temporary screen</summary>
    class procedure V_DrawPatchFullScreenTMP426x200(const ALump: integer); overload; static;
    /// <summary>Draws a full screen page</summary>
    class procedure V_PageDrawer(const APagename: string); static;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    /// <summary>
    ///   V_PageDrawer of the software renderer: the raw 320x200 page on the foreground screen (issue #252: declared
    ///   in the two programs)
    /// </summary>
    class procedure V_PageDrawerSoftware(const APagename: string); static;
    /// <summary>
    ///   V_PageDrawer of the OpenGL renderer: the raw 320x200 page on the 32 bit surface (issue #252: declared in the
    ///   two programs)
    /// </summary>
    class procedure V_PageDrawerGl(const APagename: string); static;
    /// <summary>Receives the full screen pages of the renderer (issue #252, slice 4, Heretic and Hexen)</summary>
    class procedure V_ConfigureRendererPages(const ARendererPages: IEngineRendererPages); static;
{$ENDIF}
    /// <summary>Maps a 320x200 x coordinate to the screen</summary>
    class function V_PreserveX(const AX: integer): integer; overload; static;
    /// <summary>Maps a 320x200 x coordinate to the screen</summary>
    class function V_PreserveX(const ASCN: integer; const AX: integer): integer; overload; static;
    /// <summary>Maps a 320x200 y coordinate to the screen</summary>
    class function V_PreserveY(const AY: integer): integer; static;
    /// <summary>Maps a screen x coordinate to the OpenGL surface (issue #252: declared in the two programs)</summary>
    class function V_PreserveGLX(const AX: integer): integer; static;
    /// <summary>Maps a screen y coordinate to the OpenGL surface (issue #252: declared in the two programs)</summary>
    class function V_PreserveGLY(const AY: integer): integer; static;
    /// <summary>Maps a 320x200 width to the screen</summary>
    class function V_PreserveW(const AX: integer; const AW: integer): integer; overload; static;
    /// <summary>Maps a 320x200 width to the screen</summary>
    class function V_PreserveW(const ASCN: integer; const AX: integer; const AW: integer): integer; overload; static;
    /// <summary>Maps a 320x200 height to the screen</summary>
    class function V_PreserveH(const AY: integer; const AH: integer): integer; static;
    /// <summary>True when the two screens have different sizes</summary>
    class function V_NeedsPreserve(const ADestscrn, ASrcscrn: integer): boolean; overload; static;
    /// <summary>True when the two screens have different sizes</summary>
    class function V_NeedsPreserve(const ADestscrn, ASrcscrn: integer; APreserve: boolean): boolean; overload; static;
    /// <summary>Computes the tables that map 320x200 coordinates to a surface of AWidth x AHeight</summary>
    class procedure V_CalcPreserveTables(const AWidth, AHeight: integer); static;
    /// <summary>Fills a screen with a flat or a patch</summary>
    class function V_TileScreen8(const ALumpname: string; const ADstscn: integer): boolean; static;
    /// <summary>Fills gammatable from the given tables</summary>
    class procedure V_ConfigureGamma(const ATables: IGammaTables); static;
    /// <summary>Receives the flat shrinker from the composition root</summary>
    class procedure V_ConfigureFlatShrink(const AShrinker: IImagingFlatShrinker); static;
    /// <summary>Receives the external textures of the full screen pages</summary>
    class procedure V_ConfigureDrawTextures(const ADrawTextures: IEngineDrawTextures); static;
    /// <summary>Receives the page drawer and the screen filler</summary>
    class procedure V_ConfigurePages(const APageDrawer: IVideoPageDrawer; const ATileScreen: IVideoTileScreen); static;
    /// <summary>Receives the palette of the display of the renderer (issue #252, slice 4)</summary>
    class procedure V_ConfigureRendererPalette(const ARendererPalette: IEngineRendererPalette); static;
    /// <summary>Sets the palette of the display through the renderer (I_SetPalette); 768 bytes, R, G, B</summary>
    class procedure V_SetDisplayPalette(const APalette: PByteArray); static;
    /// <summary>Selects the palette AIndex of PLAYPAL in the renderer (R_SetPalette or gld_SetPalette)</summary>
    class procedure V_SelectRendererPalette(const AIndex: Integer); static;
    /// <summary>Receives the 2D drawing surface of the renderer (issue #252, slice 4)</summary>
    class procedure V_ConfigureRendererSurface(const ARendererSurface: IEngineRendererSurface); static;
    /// <summary>Builds the 64x64 flat of a flat lump of any size</summary>
    class function V_ShrinkFlatTo64x64(const AFin: Pointer; const ASz: Integer; const AFout: Pointer): Boolean; static;
    /// <summary>Replaces an 8 bit buffer with a scaled copy</summary>
    class procedure V_ScaleBuffer8(var AData: pointer; const ASourceWidth, ASourceHeight: integer;
      const AWidth, AHeight: integer); static;
    /// <summary>Initializes the external textures</summary>
    class procedure V_InitDrawTextures; static;
    /// <summary>Frees the external textures</summary>
    class procedure V_ShutDownDrawTextures; static;
    /// <summary>Index of the palette color nearest to a color</summary>
    class function V_FindAproxColorIndex(const APal: PLongWordArray; const AC: Cardinal;
      const AStart: integer = 0; const AFinish: integer = 255): integer; static;
    /// <summary>As V_FindAproxColorIndex, skipping one index</summary>
    class function V_FindAproxColorIndexExcluding(const APal: PLongWordArray; const AC: Cardinal;
      const AStart: integer = 0; const AFinish: integer = 255; const AExclude: integer = -1): integer; static;
    /// <summary>Stretches a 4:3 page over a wide screen, as the renderer does it (V_ConfigureRendererSurface)</summary>
    class procedure V_FullScreenStretch; static;
    /// <summary>
    ///   V_FullScreenStretch of the software renderer: the 8 or 32 bit screen of SCREENWIDTH x SCREENHEIGHT
    /// </summary>
    class procedure V_FullScreenStretchSoftware; static;
    /// <summary>V_FullScreenStretch of the OpenGL renderer: the 32 bit surface of the foreground screen</summary>
    class procedure V_FullScreenStretchGl; static;
{$IFDEF DOOM}
    /// <summary>Stretches the status bar over a wide screen, as the renderer does it (V_ConfigureRendererStatusBar)</summary>
    class procedure V_StatusBarStretch; static;
    /// <summary>
    ///   V_StatusBarStretch of the software renderer: the 8 or 32 bit screen of SCREENWIDTH x SCREENHEIGHT, with the
    ///   border of the status bar filled first (issue #252: declared in the two programs)
    /// </summary>
    class procedure V_StatusBarStretchSoftware; static;
    /// <summary>
    ///   V_StatusBarStretch of the OpenGL renderer: the 32 bit surface of the foreground screen (issue #252: declared
    ///   in the two programs)
    /// </summary>
    class procedure V_StatusBarStretchGl; static;
    /// <summary>
    ///   With the status bar off, ST_Drawer draws nothing in this renderer (V_ConfigureRendererStatusBar;
    ///   issue #252, slice 3)
    /// </summary>
    class function V_StatusBarSkipsHidden: Boolean; static;
    /// <summary>Receives the stretch of the status bar of the renderer (issue #252, slice 4, Doom)</summary>
    class procedure V_ConfigureRendererStatusBar(const ARendererStatusBar: IEngineRendererStatusBar); static;
{$ENDIF}
  end;

implementation

uses
  i_system,
  am_map,
  psi_overlay,
  DelphiDoom.ScriptHost.Overlay.Drawer,
  r_hires,
  r_precalc,
  r_data,
  r_draw,
  r_main,
{$IFNDEF OPENGL}
  r_mmx,
  r_trans8,
{$IFDEF DOOM_OR_STRIFE}
  r_colormaps,
{$ENDIF}
{$ENDIF}
{$IFDEF DOOM_OR_STRIFE}
  st_lib,
  st_stuff,
{$ENDIF}
  r_flatinfo,
  r_aspect,
  DelphiDoom.Texture.PatchInspector,
  DelphiDoom.Palette.NearestColor,
  DelphiDoom.Palette.ScreenPalette,
  DelphiDoom.Video.PreserveTables,
  DelphiDoom.Video.ScreenLayout,
  DelphiDoom.Video.TileGrid,
  DelphiDoom.Video.PageLayout,
  DelphiDoom.Video.Stretch,
  DelphiDoom.Video.ScreenOps,
  DelphiDoom.Video.PatchPainter,
  DelphiDoom.Video.PatchPainter32,
  DelphiDoom.Video.RectCopy,
  w_wad,
  z_zone;

type
  th_copyrect_t = record // stile-ok: S06 historic record name
    srcx: integer;
    srcy: integer;
    srcscrn: integer;
    width: integer;
    height: integer;
    destx: integer;
    desty: integer;
    destscrn: integer;
    preserve: boolean;
  end;
  th_copyrect_p = ^th_copyrect_t;


type
  th_copyrecttransparent8_t = record // stile-ok: S06 historic record name
    srcx: integer;
    srcy: integer;
    srcscrn: integer;
    width: integer;
    height: integer;
    destx: integer;
    desty: integer;
    destscrn: integer;
    preserve: boolean;
  end;
  th_copyrecttransparent8_p = ^th_copyrecttransparent8_t;

  th_copyrecttransparent32_t = record // stile-ok: S06 historic record name
    srcx: integer;
    srcy: integer;
    srcscrn: integer;
    width: integer;
    height: integer;
    destx: integer;
    desty: integer;
    preserve: boolean;
  end;
  th_copyrecttransparent32_p = ^th_copyrecttransparent32_t;


type
  th_copyrecttransparentex8_t = record // stile-ok: S06 historic record name
    srcx: integer;
    srcy: integer;
    srcscrn: integer;
    width: integer;
    height: integer;
    destx: integer;
    desty: integer;
    destscrn: integer;
    destw: integer;
    desth: integer;
  end;
  th_copyrecttransparentex8_p = ^th_copyrecttransparentex8_t;

  th_copyrecttransparentex32_t = record // stile-ok: S06 historic record name
    srcx: integer;
    srcy: integer;
    srcscrn: integer;
    width: integer;
    height: integer;
    destx: integer;
    desty: integer;
    destw: integer;
    desth: integer;
  end;
  th_copyrecttransparentex32_p = ^th_copyrecttransparentex32_t;

//==============================================================================
//
// V_ConfigureGamma
//
//==============================================================================
class procedure TVideoRoutines.V_ConfigureGamma(const ATables: IGammaTables);
var
  LLevel: integer;
  LRow: TArray<Byte>;
begin
  if ATables.LevelCount <> GAMMASIZE then
    I_Error('V_ConfigureGamma(): %d gamma levels instead of %d', [ATables.LevelCount, GAMMASIZE]);
  for LLevel := 0 to GAMMASIZE - 1 do
  begin
    LRow := ATables.Table(LLevel);
    TDelphiRoutines.memcpy(@TVideoRoutines.gammatable[LLevel, 0], @LRow[0], 256);
  end;
end;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TVideoData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      draw_textures: IEngineDrawTextures = nil;
      page_drawer: IVideoPageDrawer = nil;
      tile_screen: IVideoTileScreen = nil;
      // given by the composition root (V_ConfigureRendererPalette)
      renderer_palette: IEngineRendererPalette = nil;
      flat_shrinker: IImagingFlatShrinker = nil;
      // given by the composition root (V_ConfigureRendererSurface); last, so that the others keep their addresses
      renderer_surface: IEngineRendererSurface = nil;
{$IFDEF DOOM}
      // given by the composition root (V_ConfigureRendererStatusBar); last, so that the others keep their addresses
      renderer_status_bar: IEngineRendererStatusBar = nil;
{$ENDIF}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      // given by the composition root (V_ConfigureRendererPages); last, so that the others keep their addresses
      renderer_pages: IEngineRendererPages = nil;
{$ENDIF}
    class var
      preservetables: TVideoPreserveTables;
      widthintmultiplier: Integer;
      heightintmultiplier: Integer;
      vsize: integer;
  end;

//==============================================================================
//
// V_ConfigurePages
//
//==============================================================================
class procedure TVideoRoutines.V_ConfigurePages(const APageDrawer: IVideoPageDrawer; const ATileScreen: IVideoTileScreen);
begin
  TVideoData.page_drawer := APageDrawer;
  TVideoData.tile_screen := ATileScreen;
end;

//==============================================================================
//
// V_ConfigureDrawTextures
//
//==============================================================================
class procedure TVideoRoutines.V_ConfigureDrawTextures(const ADrawTextures: IEngineDrawTextures);
begin
  TVideoData.draw_textures := ADrawTextures;
end;

//==============================================================================
//
// V_ConfigureRendererPalette
//
//==============================================================================
class procedure TVideoRoutines.V_ConfigureRendererPalette(const ARendererPalette: IEngineRendererPalette);
begin
  TVideoData.renderer_palette := ARendererPalette;
end;

//==============================================================================
//
// V_SetDisplayPalette
//
//==============================================================================
class procedure TVideoRoutines.V_SetDisplayPalette(const APalette: PByteArray);
begin
  // the global is read here and not through a function that returns the interface: the callers
  // (weapon actions of Hexen, status bars) get no hidden managed temporary
  if not Assigned(TVideoData.renderer_palette) then
    I_Error('V_SetDisplayPalette(): the palette of the renderer is not configured (ComposeEngine was not called)');
  TVideoData.renderer_palette.SetPalette(APalette);
end;

//==============================================================================
//
// V_SelectRendererPalette
//
//==============================================================================
class procedure TVideoRoutines.V_SelectRendererPalette(const AIndex: Integer);
begin
  if not Assigned(TVideoData.renderer_palette) then
    I_Error('V_SelectRendererPalette(): the palette of the renderer is not configured (ComposeEngine was not called)');
  TVideoData.renderer_palette.SelectPalette(AIndex);
end;

//==============================================================================
//
// V_ConfigureRendererSurface
//
//==============================================================================
class procedure TVideoRoutines.V_ConfigureRendererSurface(const ARendererSurface: IEngineRendererSurface);
begin
  TVideoData.renderer_surface := ARendererSurface;
end;

{$IFDEF DOOM}

//==============================================================================
//
// V_ConfigureRendererStatusBar
//
//==============================================================================
class procedure TVideoRoutines.V_ConfigureRendererStatusBar(const ARendererStatusBar: IEngineRendererStatusBar);
begin
  TVideoData.renderer_status_bar := ARendererStatusBar;
end;
{$ENDIF}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}

//==============================================================================
//
// V_ConfigureRendererPages
//
//==============================================================================
class procedure TVideoRoutines.V_ConfigureRendererPages(const ARendererPages: IEngineRendererPages);
begin
  TVideoData.renderer_pages := ARendererPages;
end;
{$ENDIF}

//==============================================================================
//
// V_InitDrawTextures
//
//==============================================================================
class procedure TVideoRoutines.V_InitDrawTextures;
begin
  if not Assigned(TVideoData.draw_textures) then
    I_Error('V_InitDrawTextures(): the draw textures are not configured');
  TVideoData.draw_textures.Initialize;
end;

//==============================================================================
//
// V_ShutDownDrawTextures
//
//==============================================================================
class procedure TVideoRoutines.V_ShutDownDrawTextures;
begin
  if Assigned(TVideoData.draw_textures) then
    TVideoData.draw_textures.ShutDown;
end;

//==============================================================================
//
// V_ConfigureFlatShrink
//
//==============================================================================
class procedure TVideoRoutines.V_ConfigureFlatShrink(const AShrinker: IImagingFlatShrinker);
begin
  TVideoData.flat_shrinker := AShrinker;
end;

//==============================================================================
//
// V_ShrinkFlatTo64x64
// The 64x64 flat of a lump of any size of flat (it was R_ShrinkFlatTo64x64
// of r_flatinfo.pas)
//
//==============================================================================
class function TVideoRoutines.V_ShrinkFlatTo64x64(const AFin: Pointer; const ASz: Integer; const AFout: Pointer): Boolean;
var
  LFlat: TArray<Byte>;
  LShrunk: TArray<Byte>;
begin
  result := false;
  if not Assigned(TVideoData.flat_shrinker) then
    I_Error('V_ShrinkFlatTo64x64(): the images are not configured (ComposeEngine was not called)');

  if ASz <= 0 then
    exit;

  SetLength(LFlat, ASz);
  Move(AFin^, LFlat[0], ASz);
  if TVideoData.flat_shrinker.Shrink(LFlat, LShrunk) then
  begin
    Move(LShrunk[0], AFout^, Length(LShrunk));
    result := true;
  end;
end;

// x and y translation tables for stretcing
//==============================================================================
//
// V_NeedsPreserve
//
//==============================================================================
class function TVideoRoutines.V_NeedsPreserve(const ADestscrn, ASrcscrn: integer): boolean;
begin
  result := (V_GetScreenWidth(ASrcscrn) <> V_GetScreenWidth(ADestscrn)) or
            (V_GetScreenHeight(ASrcscrn) <> V_GetScreenHeight(ADestscrn));
end;

//==============================================================================
//
// V_NeedsPreserve
//
//==============================================================================
class function TVideoRoutines.V_NeedsPreserve(const ADestscrn, ASrcscrn: integer; APreserve: boolean): boolean;
begin
  result := APreserve and V_NeedsPreserve(ADestscrn, ASrcscrn);
end;

//==============================================================================
// V_PreserveX
//
// preserve x coordinates
//
//==============================================================================
class function TVideoRoutines.V_PreserveX(const AX: integer): integer;
begin
  result := TVideoData.preservetables.MapX(AX);
end;

//==============================================================================
// V_PreserveX
//
// preserve x coordinates
//
//==============================================================================
class function TVideoRoutines.V_PreserveX(const ASCN: integer; const AX: integer): integer;
begin
  result := TVideoData.preservetables.MapX(V_GetScreenWidth(ASCN), AX);
end;

//==============================================================================
// V_PreserveY
//
// preserve y coordinates
//
//==============================================================================
class function TVideoRoutines.V_PreserveY(const AY: integer): integer;
begin
  result := TVideoData.preservetables.MapY(AY);
end;

//==============================================================================
//
// V_PreserveGLX
//
//==============================================================================
class function TVideoRoutines.V_PreserveGLX(const AX: integer): integer;
begin
  result := Round(AX * TVideoDataRoutines.GLDRAWWIDTH / TGameDefState.SCREENWIDTH);
end;

//==============================================================================
//
// V_PreserveGLY
//
//==============================================================================
class function TVideoRoutines.V_PreserveGLY(const AY: integer): integer;
begin
  result := Round(AY * TVideoDataRoutines.GLDRAWHEIGHT / TGameDefState.SCREENHEIGHT);
end;

//==============================================================================
// V_PreserveW
//
// preserve width coordinates
//
//==============================================================================
class function TVideoRoutines.V_PreserveW(const AX: integer; const AW: integer): integer;
begin
  result := V_PreserveX(AX + AW) - V_PreserveX(AX);
end;

//==============================================================================
// V_PreserveW
//
// preserve width coordinates
//
//==============================================================================
class function TVideoRoutines.V_PreserveW(const ASCN: integer; const AX: integer; const AW: integer): integer;
begin
  result := V_PreserveX(ASCN, AX + AW) - V_PreserveX(ASCN, AX);
end;

//==============================================================================
// V_PreserveH
//
// preserve height coordinates
//
//==============================================================================
class function TVideoRoutines.V_PreserveH(const AY: integer; const AH: integer): integer;
begin
  result := V_PreserveY(AY + AH) - V_PreserveY(AY);
end;

//==============================================================================
//
// V_CopyCustomScreen8
//
//==============================================================================
class procedure TVideoRoutines.V_CopyCustomScreen8(
  AScrA: PByteArray;
  AWidth: integer;
  AHeight: integer;
  ADestscrn: integer);
var
  LSrc: PByteArray;
  LDest: PByte;
  LDestw: integer;
  LDesth: integer;
  LFracxstep: fixed_t;
  LFracystep: fixed_t;
  LFracx: fixed_t;
  LFracy: fixed_t;
  LCol: integer;
  LRow: integer;
begin
  LDestw := TVideoRoutines.V_GetScreenWidth(ADestscrn);
  LDesth := TVideoRoutines.V_GetScreenHeight(ADestscrn);

  LFracy := 0;
  LFracxstep := FRACUNIT * AWidth div LDestw;
  LFracystep := FRACUNIT * AHeight div LDesth;

  for LRow := 0 to LDesth - 1 do
  begin
    LFracx := 0;
    LDest := PByte(NativeInt(TVideoDataRoutines.screens[ADestscrn]) + LDestw * LRow);
    LSrc := @AScrA[(LFracy div FRACUNIT) * AWidth];
    for LCol := 0 to LDestw - 1 do
    begin
      LDest^ := LSrc[Cardinal(LFracx) shr FRACBITS];
      inc(LDest);
      LFracx := LFracx + LFracxstep;
    end;
    LFracy := LFracy + LFracystep;
  end
end;

//==============================================================================
//
// V_CopyCustomScreen32
//
//==============================================================================
class procedure TVideoRoutines.V_CopyCustomScreen32(
  AScrA: PByteArray;
  AWidth: integer;
  AHeight: integer);
var
  LSrc: PByteArray;
  LDest: PLongWord;
  LDestw: integer;
  LDesth: integer;
  LFracxstep: fixed_t;
  LFracystep: fixed_t;
  LFracx: fixed_t;
  LFracy: fixed_t;
  LCol: integer;
  LRow: integer;
begin
  LDestw := TVideoRoutines.V_GetScreenWidth(SCN_FG);
  LDesth := TVideoRoutines.V_GetScreenHeight(SCN_FG);

  LFracy := 0;
  LFracxstep := FRACUNIT * AWidth div LDestw;
  LFracystep := FRACUNIT * AHeight div LDesth;

  LDest := @TVideoDataRoutines.screen32[0];
  for LRow := 0 to LDesth - 1 do
  begin
    LFracx := 0;
    LSrc := @AScrA[(LFracy div FRACUNIT) * AWidth];
    for LCol := 0 to LDestw - 1 do
    begin
      LDest^ := videopal[LSrc[Cardinal(LFracx) shr FRACBITS]];
      inc(LDest);
      LFracx := LFracx + LFracxstep;
    end;
    LFracy := LFracy + LFracystep;
  end
end;

//==============================================================================
//
// V_CopyCustomScreen
//
//==============================================================================
class procedure TVideoRoutines.V_CopyCustomScreen(
  ASrc: PByteArray;
  AWidth: integer;
  AHeight: integer;
  ADestscrn: integer);
begin
  if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (ADestscrn = SCN_FG) then
    TVideoRoutines.V_CopyCustomScreen32(ASrc, AWidth, AHeight)
  else
    TVideoRoutines.V_CopyCustomScreen8(ASrc, AWidth, AHeight, ADestscrn)
end;

//==============================================================================
//
// V_CopyRect8
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRect8(
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestscrn: integer;
  APreserve: boolean);
var
  LSrc: PByteArray;
  LDestA: PByteArray;
  LDestw: integer;
  LDesth: integer;
  LSwidth: integer;
  LDwidth: integer;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(ADestscrn);
  if TVideoRoutines.V_NeedsPreserve(ADestscrn, ASrcscrn, APreserve) then
  begin
    LDestw := TVideoRoutines.V_PreserveW(ASrcscrn, ADestx, AWidth);

    LDesth := TVideoRoutines.V_PreserveH(ADesty, AHeight);

    if (LDestw <> 0) and (LDesth <> 0) then
    begin
      ADestx := TVideoRoutines.V_PreserveX(ASrcscrn, ADestx);

      ADesty := TVideoRoutines.V_PreserveY(ADesty);

      // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
      LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
      LParams.Destination := TVideoDataRoutines.screens[ADestscrn];
      LParams.SourcePitch := LSwidth;
      LParams.DestinationPitch := LDwidth;
      LParams.SourceX := ASrcx;
      LParams.DestinationX := ADestx;
      LParams.DestinationY := ADesty;
      LParams.DestinationWidth := LDestw;
      LParams.DestinationHeight := LDesth;
      LParams.FracY := ASrcy * FRACUNIT;
      LParams.FracYStep := FRACUNIT * AHeight div LDesth;
      LParams.Index := 0;
      LParams.IndexCount := 1;

      if LSwidth = 320 then
        if TVideoRectCopy.ExpandRows8(TVideoData.widthintmultiplier, LParams, @TRendererPrecalc.precal8_toword[0], @TRendererPrecalc.precal8_tolong[0]) then
          Exit;

      LParams.FracXStep := FRACUNIT * AWidth div LDestw;
      TVideoRectCopy.StretchRows8(LParams);
    end;
  end
  else
  begin

    LSrc := PByteArray(NativeInt(TVideoDataRoutines.screens[ASrcscrn]) + LSwidth * ASrcy + ASrcx);
    LDestA := PByteArray(NativeInt(TVideoDataRoutines.screens[ADestscrn]) + LDwidth * ADesty + ADestx);

    while AHeight > 0 do
    begin
      TDelphiRoutines.memcpy(LDestA, LSrc, AWidth);
      LSrc := PByteArray(NativeInt(LSrc) + LSwidth);
      LDestA := PByteArray(NativeInt(LDestA) + LDwidth);
      dec(AHeight);
    end;
  end;
end;

//==============================================================================
//
// V_CopyRect8_MT
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRect8_MT(
  AIdx, ANumidxs: integer;
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestscrn: integer;
  APreserve: boolean);
var
  LSrc: PByteArray;
  LDestA: PByteArray;
  LDestw: integer;
  LDesth: integer;
  LSwidth: integer;
  LDwidth: integer;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(ADestscrn);
  if TVideoRoutines.V_NeedsPreserve(ADestscrn, ASrcscrn, APreserve) then
  begin
    LDestw := TVideoRoutines.V_PreserveW(ASrcscrn, ADestx, AWidth);

    LDesth := TVideoRoutines.V_PreserveH(ADesty, AHeight);

    if (LDestw <> 0) and (LDesth <> 0) then
    begin
      ADestx := TVideoRoutines.V_PreserveX(ASrcscrn, ADestx);

      ADesty := TVideoRoutines.V_PreserveY(ADesty);

      // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
      LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
      LParams.Destination := TVideoDataRoutines.screens[ADestscrn];
      LParams.SourcePitch := LSwidth;
      LParams.DestinationPitch := LDwidth;
      LParams.SourceX := ASrcx;
      LParams.DestinationX := ADestx;
      LParams.DestinationY := ADesty;
      LParams.DestinationWidth := LDestw;
      LParams.DestinationHeight := LDesth;
      LParams.FracY := ASrcy * FRACUNIT;
      LParams.FracYStep := FRACUNIT * AHeight div LDesth;
      LParams.Index := AIdx;
      LParams.IndexCount := ANumidxs;

      if LSwidth = 320 then
        if TVideoRectCopy.ExpandRows8(TVideoData.widthintmultiplier, LParams, @TRendererPrecalc.precal8_toword[0], @TRendererPrecalc.precal8_tolong[0]) then
          Exit;

      LParams.FracXStep := FRACUNIT * AWidth div LDestw;
      TVideoRectCopy.StretchRows8(LParams);
    end;
  end
  else
  begin

    LSrc := PByteArray(NativeInt(TVideoDataRoutines.screens[ASrcscrn]) + LSwidth * ASrcy + ASrcx);
    LDestA := PByteArray(NativeInt(TVideoDataRoutines.screens[ADestscrn]) + LDwidth * ADesty + ADestx);

    while AHeight > 0 do
    begin
      if AHeight mod ANumidxs = AIdx then
        TDelphiRoutines.memcpy(LDestA, LSrc, AWidth);
      LSrc := PByteArray(NativeInt(LSrc) + LSwidth);
      LDestA := PByteArray(NativeInt(LDestA) + LDwidth);
      dec(AHeight);
    end;
  end;
end;

//==============================================================================
//
// V_CopyRect32
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRect32(
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  APreserve: boolean);
var
  LDestw: integer;
  LDesth: integer;
  LFracxstep: fixed_t;
  LFracystep: fixed_t;
  LSwidth: integer;
  LDwidth: integer;
  LPv: boolean;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(SCN_FG);

  LPv := TVideoRoutines.V_NeedsPreserve(SCN_FG, ASrcscrn, APreserve);
  if LPv then
  begin
    LDestw := TVideoRoutines.V_PreserveW(ASrcscrn, ADestx, AWidth);
    LDesth := TVideoRoutines.V_PreserveH(ADesty, AHeight);
  end
  else
  begin
    LDestw := AWidth;
    LDesth := AHeight;
  end;

  if (LDestw <> 0) and (LDesth <> 0) then
  begin
    if LPv then
    begin
      ADestx := TVideoRoutines.V_PreserveX(ASrcscrn, ADestx);
      ADesty := TVideoRoutines.V_PreserveY(ADesty);
      LFracxstep := FRACUNIT * AWidth div LDestw;
      LFracystep := FRACUNIT * AHeight div LDesth;
    end
    else
    begin
      LFracxstep := FRACUNIT;
      LFracystep := FRACUNIT;
    end;

    // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
    LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
    LParams.Destination := @TVideoDataRoutines.screen32[0];
    LParams.SourcePitch := LSwidth;
    LParams.DestinationPitch := LDwidth;
    LParams.SourceX := ASrcx;
    LParams.DestinationX := ADestx;
    LParams.DestinationY := ADesty;
    LParams.DestinationWidth := LDestw;
    LParams.DestinationHeight := LDesth;
    LParams.FracY := ASrcy * FRACUNIT;
    LParams.FracYStep := LFracystep;
    LParams.FracXStep := LFracxstep;
    LParams.Index := 0;
    LParams.IndexCount := 1;

    if LPv and (LSwidth = 320) then
      if TVideoRectCopy.ExpandRows32(TVideoData.widthintmultiplier, LParams, System.PCardinal(@videopal[0])) then
        Exit;

    TVideoRectCopy.StretchRows32(LParams, System.PCardinal(@videopal[0]));
  end;
end;

//==============================================================================
//
// V_CopyRect32_MT
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRect32_MT(
  AIdx, ANumidxs: integer;
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  APreserve: boolean);
var
  LDestw: integer;
  LDesth: integer;
  LFracxstep: fixed_t;
  LFracystep: fixed_t;
  LSwidth: integer;
  LDwidth: integer;
  LPv: boolean;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(SCN_FG);

  LPv := TVideoRoutines.V_NeedsPreserve(SCN_FG, ASrcscrn, APreserve);
  if LPv then
  begin
    LDestw := TVideoRoutines.V_PreserveW(ASrcscrn, ADestx, AWidth);
    LDesth := TVideoRoutines.V_PreserveH(ADesty, AHeight);
  end
  else
  begin
    LDestw := AWidth;
    LDesth := AHeight;
  end;

  if (LDestw <> 0) and (LDesth <> 0) then
  begin
    if LPv then
    begin
      ADestx := TVideoRoutines.V_PreserveX(ASrcscrn, ADestx);
      ADesty := TVideoRoutines.V_PreserveY(ADesty);
      LFracxstep := FRACUNIT * AWidth div LDestw;
      LFracystep := FRACUNIT * AHeight div LDesth;
    end
    else
    begin
      LFracxstep := FRACUNIT;
      LFracystep := FRACUNIT;
    end;

    // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
    LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
    LParams.Destination := @TVideoDataRoutines.screen32[0];
    LParams.SourcePitch := LSwidth;
    LParams.DestinationPitch := LDwidth;
    LParams.SourceX := ASrcx;
    LParams.DestinationX := ADestx;
    LParams.DestinationY := ADesty;
    LParams.DestinationWidth := LDestw;
    LParams.DestinationHeight := LDesth;
    LParams.FracY := ASrcy * FRACUNIT;
    LParams.FracYStep := LFracystep;
    LParams.FracXStep := LFracxstep;
    LParams.Index := AIdx;
    LParams.IndexCount := ANumidxs;

    if LPv and (LSwidth = 320) then
      if TVideoRectCopy.ExpandRows32(TVideoData.widthintmultiplier, LParams, System.PCardinal(@videopal[0])) then
        Exit;

    TVideoRectCopy.StretchRows32(LParams, System.PCardinal(@videopal[0]));
  end;
end;

//==============================================================================
//
// V_CopyRect8_thr
//
//==============================================================================
class function TVideoRoutines.V_CopyRect8_thr(AP: iterator_p): integer; stdcall;
var
  LCrp: th_copyrect_p;
begin
  LCrp := AP.data;
    V_CopyRect8_MT(
      AP.idx, AP.numidxs,
      LCrp.srcx,
      LCrp.srcy,
      LCrp.srcscrn,
      LCrp.width,
      LCrp.height,
      LCrp.destx,
      LCrp.desty,
      LCrp.destscrn,
      LCrp.preserve
    );
  result := 0;
end;

//==============================================================================
//
// V_CopyRect32_thr
//
//==============================================================================
class function TVideoRoutines.V_CopyRect32_thr(AP: iterator_p): integer; stdcall;
var
  LCrp: th_copyrect_p;
begin
  LCrp := AP.data;
    V_CopyRect32_MT(
      AP.idx, AP.numidxs,
      LCrp.srcx,
      LCrp.srcy,
      LCrp.srcscrn,
      LCrp.width,
      LCrp.height,
      LCrp.destx,
      LCrp.desty,
      LCrp.preserve
    );
  result := 0;
end;

//==============================================================================
//
// V_CopyRect
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRect(
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestscrn: integer;
  APreserve: boolean);
var
  LCr: th_copyrect_t;
begin
  if TSystemRoutines.usemultithread then
  begin
    LCr.srcx := ASrcx;
    LCr.srcy := ASrcy;
    LCr.srcscrn := ASrcscrn;
    LCr.width := AWidth;
    LCr.height := AHeight;
    LCr.destx := ADestx;
    LCr.desty := ADesty;
    LCr.destscrn := ADestscrn;
    LCr.preserve := APreserve;
    if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (ADestscrn = SCN_FG) then
      TWorkerRoutines.MT_Iterate(@TVideoRoutines.V_CopyRect32_thr, @LCr)
    else
      TWorkerRoutines.MT_Iterate(@TVideoRoutines.V_CopyRect8_thr, @LCr);
  end
  else
  begin
    if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (ADestscrn = SCN_FG) then
      TVideoRoutines.V_CopyRect32(
        ASrcx,
        ASrcy,
        ASrcscrn,
        AWidth,
        AHeight,
        ADestx,
        ADesty,
        APreserve)
    else
      TVideoRoutines.V_CopyRect8(
        ASrcx,
        ASrcy,
        ASrcscrn,
        AWidth,
        AHeight,
        ADestx,
        ADesty,
        ADestscrn,
        APreserve);
  end;
end;

//==============================================================================
//
// V_CopyAddRect
//
//==============================================================================
class procedure TVideoRoutines.V_CopyAddRect(
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestscrn: integer;
  APreserve: boolean;
  AAddfactor: fixed_t);
var
  LSrc: PByteArray;
  LDest: PLongWord;
  LDestw: integer;
  LDesth: integer;
  LFracxstep: fixed_t;
  LFracystep: fixed_t;
  LFracx: fixed_t;
  LFracy: fixed_t;
  LCol: integer;
  LRow: integer;
  LSwidth: integer;
  LDwidth: integer;
{$IFDEF OPENGL}
  LPb: PByte;
  LBfactor: byte;
{$ENDIF}
begin
  if AAddfactor <= 0 then
  begin
    V_CopyRect(ASrcx, ASrcy, ASrcscrn, AWidth, AHeight, ADestx, ADesty, ADestscrn, APreserve);
    exit;
  end;

  if AAddfactor > FRACUNIT then
    exit;

{$IFDEF OPENGL}
  LBfactor := 255 - (AAddfactor shr 16);
{$ENDIF}

  if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (ADestscrn = SCN_FG) then
  begin
    LSwidth := V_GetScreenWidth(ASrcscrn);
    LDwidth := V_GetScreenWidth(SCN_FG);

    if V_NeedsPreserve(SCN_FG, ASrcscrn, APreserve) then
    begin
      LDestw := V_PreserveW(ADestx, AWidth);
      LDesth := V_PreserveH(ADesty, AHeight);
    end
    else
    begin
      LDestw := AWidth;
      LDesth := AHeight;
    end;

    if (LDestw <> 0) and (LDesth <> 0) then
    begin
      if V_NeedsPreserve(SCN_FG, ASrcscrn, APreserve) then
      begin
        ADestx := V_PreserveX(ADestx);
        ADesty := V_PreserveY(ADesty);
        LFracxstep := FRACUNIT * AWidth div LDestw;
        LFracystep := FRACUNIT * AHeight div LDesth;
      end
      else
      begin
        LFracxstep := FRACUNIT;
        LFracystep := FRACUNIT;
      end;

      LFracy := ASrcy * FRACUNIT;

      for LRow := ADesty to ADesty + LDesth - 1 do
      begin
        LFracx := 0;
        LDest := @TVideoDataRoutines.screen32[LDwidth * LRow + ADestx];
        LSrc := PByteArray(NativeInt(TVideoDataRoutines.screens[ASrcscrn]) + LSwidth * (LFracy div FRACUNIT) + ASrcx);
        for LCol := 0 to LDestw - 1 do
        begin
          LDest^ := TRendererHires.R_ColorAverage(videopal[LSrc[Cardinal(LFracx) shr FRACBITS]], LDest^, AAddfactor);
{$IFDEF OPENGL}
          LPb := PByte(NativeInt(LDest) + 3);
          LPb^ := LBfactor;
{$ENDIF}
          inc(LDest);
          LFracx := LFracx + LFracxstep;
        end;
        LFracy := LFracy + LFracystep;
      end;
    end;
  end
  else
    TVideoRoutines.V_CopyRect8(ASrcx, ASrcy, ASrcscrn, AWidth, AHeight, ADestx, ADesty, ADestscrn, APreserve);
end;

//==============================================================================
//
// V_CopyRectTransparent
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRectTransparent8(
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestscrn: integer;
  APreserve: boolean);
var
  LDestw: integer;
  LDesth: integer;
  LSwidth: integer;
  LDwidth: integer;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(ADestscrn);
  if TVideoRoutines.V_NeedsPreserve(ADestscrn, ASrcscrn, APreserve) then
  begin
    LDestw := TVideoRoutines.V_PreserveW(ADestx, AWidth);

    LDesth := TVideoRoutines.V_PreserveH(ADesty, AHeight);

    if (LDestw <> 0) and (LDesth <> 0) then
    begin
      ADestx := TVideoRoutines.V_PreserveX(ADestx);

      ADesty := TVideoRoutines.V_PreserveY(ADesty);

      // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
      LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
      LParams.Destination := TVideoDataRoutines.screens[ADestscrn];
      LParams.SourcePitch := LSwidth;
      LParams.DestinationPitch := LDwidth;
      LParams.SourceX := ASrcx;
      LParams.DestinationX := ADestx;
      LParams.DestinationY := ADesty;
      LParams.DestinationWidth := LDestw;
      LParams.DestinationHeight := LDesth;
      LParams.FracY := ASrcy * FRACUNIT;
      LParams.FracYStep := FRACUNIT * AHeight div LDesth;
      LParams.FracXStep := FRACUNIT * AWidth div LDestw;
      LParams.Index := 0;
      LParams.IndexCount := 1;
      TVideoRectCopy.StretchRowsTransparent8(LParams);
    end;
  end
  else
    TVideoRectCopy.CopyRowsTransparent8(
      System.PByte(NativeInt(TVideoDataRoutines.screens[ASrcscrn]) + LSwidth * ASrcy + ASrcx),
      System.PByte(NativeInt(TVideoDataRoutines.screens[ADestscrn]) + LDwidth * ADesty + ADestx),
      LSwidth, LDwidth, AWidth, AHeight, 0, 1);
end;

//==============================================================================
//
// V_CopyRectTransparent8_MT
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRectTransparent8_MT(
  AIdx, ANumidxs: integer;
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestscrn: integer;
  APreserve: boolean);
var
  LDestw: integer;
  LDesth: integer;
  LSwidth: integer;
  LDwidth: integer;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(ADestscrn);
  if TVideoRoutines.V_NeedsPreserve(ADestscrn, ASrcscrn, APreserve) then
  begin
    LDestw := TVideoRoutines.V_PreserveW(ADestx, AWidth);

    LDesth := TVideoRoutines.V_PreserveH(ADesty, AHeight);

    if (LDestw <> 0) and (LDesth <> 0) then
    begin
      ADestx := TVideoRoutines.V_PreserveX(ADestx);

      ADesty := TVideoRoutines.V_PreserveY(ADesty);

      // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
      LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
      LParams.Destination := TVideoDataRoutines.screens[ADestscrn];
      LParams.SourcePitch := LSwidth;
      LParams.DestinationPitch := LDwidth;
      LParams.SourceX := ASrcx;
      LParams.DestinationX := ADestx;
      LParams.DestinationY := ADesty;
      LParams.DestinationWidth := LDestw;
      LParams.DestinationHeight := LDesth;
      LParams.FracY := ASrcy * FRACUNIT;
      LParams.FracYStep := FRACUNIT * AHeight div LDesth;
      LParams.FracXStep := FRACUNIT * AWidth div LDestw;
      LParams.Index := AIdx;
      LParams.IndexCount := ANumidxs;
      TVideoRectCopy.StretchRowsTransparent8(LParams);
    end;
  end
  else
    TVideoRectCopy.CopyRowsTransparent8(
      System.PByte(NativeInt(TVideoDataRoutines.screens[ASrcscrn]) + LSwidth * ASrcy + ASrcx),
      System.PByte(NativeInt(TVideoDataRoutines.screens[ADestscrn]) + LDwidth * ADesty + ADestx),
      LSwidth, LDwidth, AWidth, AHeight, AIdx, ANumidxs);
end;

//==============================================================================
//
// V_CopyRectTransparent32
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRectTransparent32(
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  APreserve: boolean);
var
  LDestw: integer;
  LDesth: integer;
  LFracxstep: fixed_t;
  LFracystep: fixed_t;
  LSwidth: integer;
  LDwidth: integer;
  LPv: boolean;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(SCN_FG);

  LPv := TVideoRoutines.V_NeedsPreserve(SCN_FG, ASrcscrn, APreserve);
  if LPv then
  begin
    LDestw := TVideoRoutines.V_PreserveW(ADestx, AWidth);
    LDesth := TVideoRoutines.V_PreserveH(ADesty, AHeight);
  end
  else
  begin
    LDestw := AWidth;
    LDesth := AHeight;
  end;

  if (LDestw <> 0) and (LDesth <> 0) then
  begin
    if LPv then
    begin
      ADestx := TVideoRoutines.V_PreserveX(ADestx);
      ADesty := TVideoRoutines.V_PreserveY(ADesty);
      LFracxstep := FRACUNIT * AWidth div LDestw;
      LFracystep := FRACUNIT * AHeight div LDesth;
    end
    else
    begin
      LFracxstep := FRACUNIT;
      LFracystep := FRACUNIT;
    end;

    // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
    LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
    LParams.Destination := @TVideoDataRoutines.screen32[0];
    LParams.SourcePitch := LSwidth;
    LParams.DestinationPitch := LDwidth;
    LParams.SourceX := ASrcx;
    LParams.DestinationX := ADestx;
    LParams.DestinationY := ADesty;
    LParams.DestinationWidth := LDestw;
    LParams.DestinationHeight := LDesth;
    LParams.FracY := ASrcy * FRACUNIT;
    LParams.FracYStep := LFracystep;
    LParams.FracXStep := LFracxstep;
    LParams.Index := 0;
    LParams.IndexCount := 1;
    TVideoRectCopy.StretchRowsTransparent32(LParams, System.PCardinal(@videopal[0]));
  end;
end;

//==============================================================================
//
// V_CopyRectTransparent32_MT
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRectTransparent32_MT(
  AIdx, ANumidxs: integer;
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  APreserve: boolean);
var
  LDestw: integer;
  LDesth: integer;
  LFracxstep: fixed_t;
  LFracystep: fixed_t;
  LSwidth: integer;
  LDwidth: integer;
  LPv: boolean;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(SCN_FG);

  LPv := TVideoRoutines.V_NeedsPreserve(SCN_FG, ASrcscrn, APreserve);
  if LPv then
  begin
    LDestw := TVideoRoutines.V_PreserveW(ADestx, AWidth);
    LDesth := TVideoRoutines.V_PreserveH(ADesty, AHeight);
  end
  else
  begin
    LDestw := AWidth;
    LDesth := AHeight;
  end;

  if (LDestw <> 0) and (LDesth <> 0) then
  begin
    if LPv then
    begin
      ADestx := TVideoRoutines.V_PreserveX(ADestx);
      ADesty := TVideoRoutines.V_PreserveY(ADesty);
      LFracxstep := FRACUNIT * AWidth div LDestw;
      LFracystep := FRACUNIT * AHeight div LDesth;
    end
    else
    begin
      LFracxstep := FRACUNIT;
      LFracystep := FRACUNIT;
    end;

    // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
    LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
    LParams.Destination := @TVideoDataRoutines.screen32[0];
    LParams.SourcePitch := LSwidth;
    LParams.DestinationPitch := LDwidth;
    LParams.SourceX := ASrcx;
    LParams.DestinationX := ADestx;
    LParams.DestinationY := ADesty;
    LParams.DestinationWidth := LDestw;
    LParams.DestinationHeight := LDesth;
    LParams.FracY := ASrcy * FRACUNIT;
    LParams.FracYStep := LFracystep;
    LParams.FracXStep := LFracxstep;
    LParams.Index := AIdx;
    LParams.IndexCount := ANumidxs;
    TVideoRectCopy.StretchRowsTransparent32(LParams, System.PCardinal(@videopal[0]));
  end;
end;

//==============================================================================
//
// V_CopyRectTransparent8_thr
//
//==============================================================================
class function TVideoRoutines.V_CopyRectTransparent8_thr(AIt: iterator_p): integer; stdcall;
var
  LP8: th_copyrecttransparent8_p;
begin
  LP8 := AIt.data;
  V_CopyRectTransparent8_MT(
    AIt.idx, AIt.numidxs,
    LP8.srcx, LP8.srcy, LP8.srcscrn, LP8.width, LP8.height, LP8.destx, LP8.desty, LP8.destscrn, LP8.preserve);
  result := 0;
end;

//==============================================================================
//
// V_CopyRectTransparent32_thr
//
//==============================================================================
class function TVideoRoutines.V_CopyRectTransparent32_thr(AIt: iterator_p): integer; stdcall;
var
  LP32: th_copyrecttransparent32_p;
begin
  LP32 := AIt.data;
  V_CopyRectTransparent32_MT(
    AIt.idx, AIt.numidxs,
    LP32.srcx, LP32.srcy, LP32.srcscrn, LP32.width, LP32.height, LP32.destx, LP32.desty, LP32.preserve);
  result := 0;
end;

//==============================================================================
//
// V_CopyRectTransparent
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRectTransparent(
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestscrn: integer;
  APreserve: boolean);
var
  LR8: th_copyrecttransparent8_t;
  LR32: th_copyrecttransparent32_t;
begin
  if TSystemRoutines.usemultithread then
  begin
    if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (ADestscrn = SCN_FG) then
    begin
      LR32.srcx := ASrcx;
      LR32.srcy := ASrcy;
      LR32.srcscrn := ASrcscrn;
      LR32.width := AWidth;
      LR32.height := AHeight;
      LR32.destx := ADestx;
      LR32.desty := ADesty;
      LR32.preserve := APreserve;
      TWorkerRoutines.MT_Iterate(@TVideoRoutines.V_CopyRectTransparent32_thr, @LR32);
    end
    else
    begin
      LR8.srcx := ASrcx;
      LR8.srcy := ASrcy;
      LR8.srcscrn := ASrcscrn;
      LR8.width := AWidth;
      LR8.height := AHeight;
      LR8.destx := ADestx;
      LR8.desty := ADesty;
      LR8.destscrn := ADestscrn;
      LR8.preserve := APreserve;
      TWorkerRoutines.MT_Iterate(@TVideoRoutines.V_CopyRectTransparent8_thr, @LR8);
    end;
  end
  else
  begin
    if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (ADestscrn = SCN_FG) then
      TVideoRoutines.V_CopyRectTransparent32(ASrcx, ASrcy, ASrcscrn, AWidth, AHeight, ADestx, ADesty, APreserve)
    else
      TVideoRoutines.V_CopyRectTransparent8(ASrcx, ASrcy, ASrcscrn, AWidth, AHeight, ADestx, ADesty, ADestscrn, APreserve);
  end;
end;

//==============================================================================
//
// V_CopyRectTransparentEx8
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRectTransparentEx8(
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestscrn: integer;
  ADestw: integer;
  ADesth: integer);
var
  LSwidth: integer;
  LDwidth: integer;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(ADestscrn);
  if (ADestw <> 0) and (ADesth <> 0) then
  begin
    // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
    LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
    LParams.Destination := TVideoDataRoutines.screens[ADestscrn];
    LParams.SourcePitch := LSwidth;
    LParams.DestinationPitch := LDwidth;
    LParams.SourceX := ASrcx;
    LParams.DestinationX := ADestx;
    LParams.DestinationY := ADesty;
    LParams.DestinationWidth := ADestw;
    LParams.DestinationHeight := ADesth;
    LParams.FracY := ASrcy * FRACUNIT;
    LParams.FracYStep := FRACUNIT * AHeight div ADesth;
    LParams.FracXStep := FRACUNIT * AWidth div ADestw;
    LParams.Index := 0;
    LParams.IndexCount := 1;
    TVideoRectCopy.StretchRowsTransparent8(LParams);
  end;
end;

//==============================================================================
//
// V_CopyRectTransparentEx8_MT
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRectTransparentEx8_MT(
  AIdx, ANumidxs: integer;
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestscrn: integer;
  ADestw: integer;
  ADesth: integer);
var
  LSwidth: integer;
  LDwidth: integer;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(ADestscrn);
  if (ADestw <> 0) and (ADesth <> 0) then
  begin
    // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
    LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
    LParams.Destination := TVideoDataRoutines.screens[ADestscrn];
    LParams.SourcePitch := LSwidth;
    LParams.DestinationPitch := LDwidth;
    LParams.SourceX := ASrcx;
    LParams.DestinationX := ADestx;
    LParams.DestinationY := ADesty;
    LParams.DestinationWidth := ADestw;
    LParams.DestinationHeight := ADesth;
    LParams.FracY := ASrcy * FRACUNIT;
    LParams.FracYStep := FRACUNIT * AHeight div ADesth;
    LParams.FracXStep := FRACUNIT * AWidth div ADestw;
    LParams.Index := AIdx;
    LParams.IndexCount := ANumidxs;
    TVideoRectCopy.StretchRowsTransparent8(LParams);
  end;
end;

//==============================================================================
//
// V_CopyRectTransparentEx32
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRectTransparentEx32(
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestw: integer;
  ADesth: integer);
var
  LSwidth: integer;
  LDwidth: integer;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(SCN_FG);
  if (ADestw <> 0) and (ADesth <> 0) then
  begin
    // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
    LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
    LParams.Destination := @TVideoDataRoutines.screen32[0];
    LParams.SourcePitch := LSwidth;
    LParams.DestinationPitch := LDwidth;
    LParams.SourceX := ASrcx;
    LParams.DestinationX := ADestx;
    LParams.DestinationY := ADesty;
    LParams.DestinationWidth := ADestw;
    LParams.DestinationHeight := ADesth;
    LParams.FracY := ASrcy * FRACUNIT;
    LParams.FracYStep := FRACUNIT * AHeight div ADesth;
    LParams.FracXStep := FRACUNIT * AWidth div ADestw;
    LParams.Index := 0;
    LParams.IndexCount := 1;
    TVideoRectCopy.StretchRowsTransparent32(LParams, System.PCardinal(@videopal[0]));
  end;
end;

//==============================================================================
//
// V_CopyRectTransparentEx32_MT
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRectTransparentEx32_MT(
  AIdx, ANumidxs: integer;
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestw: integer;
  ADesth: integer);
var
  LSwidth: integer;
  LDwidth: integer;
  LParams: TVideoRectCopyParams;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(ASrcscrn);
  LDwidth := TVideoRoutines.V_GetScreenWidth(SCN_FG);
  if (ADestw <> 0) and (ADesth <> 0) then
  begin
    // The loops over the rows are TVideoRectCopy (Framework\Sistema\Video)
    LParams.Source := System.PByte(TVideoDataRoutines.screens[ASrcscrn]);
    LParams.Destination := @TVideoDataRoutines.screen32[0];
    LParams.SourcePitch := LSwidth;
    LParams.DestinationPitch := LDwidth;
    LParams.SourceX := ASrcx;
    LParams.DestinationX := ADestx;
    LParams.DestinationY := ADesty;
    LParams.DestinationWidth := ADestw;
    LParams.DestinationHeight := ADesth;
    LParams.FracY := ASrcy * FRACUNIT;
    LParams.FracYStep := FRACUNIT * AHeight div ADesth;
    LParams.FracXStep := FRACUNIT * AWidth div ADestw;
    LParams.Index := AIdx;
    LParams.IndexCount := ANumidxs;
    TVideoRectCopy.StretchRowsTransparent32(LParams, System.PCardinal(@videopal[0]));
  end;
end;

//==============================================================================
//
// V_CopyRectTransparentEx8_thr
//
//==============================================================================
class function TVideoRoutines.V_CopyRectTransparentEx8_thr(AIt: iterator_p): integer; stdcall;
var
  LP8: th_copyrecttransparentex8_p;
begin
  LP8 := AIt.data;
  V_CopyRectTransparentEx8_MT(
    AIt.idx, AIt.numidxs,
    LP8.srcx, LP8.srcy, LP8.srcscrn, LP8.width, LP8.height, LP8.destx, LP8.desty, LP8.destscrn, LP8.destw, LP8.desth);
  result := 0;
end;

//==============================================================================
//
// V_CopyRectTransparentEx32_thr
//
//==============================================================================
class function TVideoRoutines.V_CopyRectTransparentEx32_thr(AIt: iterator_p): integer; stdcall;
var
  LP32: th_copyrecttransparentex32_p;
begin
  LP32 := AIt.data;
  V_CopyRectTransparentEx32_MT(
    AIt.idx, AIt.numidxs,
    LP32.srcx, LP32.srcy, LP32.srcscrn, LP32.width, LP32.height, LP32.destx, LP32.desty, LP32.destw, LP32.desth);
  result := 0;
end;

//==============================================================================
//
// V_CopyRectTransparentEx
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRectTransparentEx(
  ASrcx: integer;
  ASrcy: integer;
  ASrcscrn: integer;
  AWidth: integer;
  AHeight: integer;
  ADestx: integer;
  ADesty: integer;
  ADestscrn: integer;
  ADestw: integer;
  ADesth: integer);
var
  LR8: th_copyrecttransparentex8_t;
  LR32: th_copyrecttransparentex32_t;
begin
  if TSystemRoutines.usemultithread then
  begin
    if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (ADestscrn = SCN_FG) then
    begin
      LR32.srcx := ASrcx;
      LR32.srcy := ASrcy;
      LR32.srcscrn := ASrcscrn;
      LR32.width := AWidth;
      LR32.height := AHeight;
      LR32.destx := ADestx;
      LR32.desty := ADesty;
      LR32.destw := ADestw;
      LR32.desth := ADesth;
      TWorkerRoutines.MT_Iterate(@TVideoRoutines.V_CopyRectTransparentEx32_thr, @LR32);
    end
    else
    begin
      LR8.srcx := ASrcx;
      LR8.srcy := ASrcy;
      LR8.srcscrn := ASrcscrn;
      LR8.width := AWidth;
      LR8.height := AHeight;
      LR8.destx := ADestx;
      LR8.desty := ADesty;
      LR8.destscrn := ADestscrn;
      LR8.destw := ADestw;
      LR8.desth := ADesth;
      TWorkerRoutines.MT_Iterate(@TVideoRoutines.V_CopyRectTransparentEx8_thr, @LR8);
    end;
  end
  else
  begin
    if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (ADestscrn = SCN_FG) then
      TVideoRoutines.V_CopyRectTransparentEx32(ASrcx, ASrcy, ASrcscrn, AWidth, AHeight, ADestx, ADesty, ADestw, ADesth)
    else
      TVideoRoutines.V_CopyRectTransparentEx8(ASrcx, ASrcy, ASrcscrn, AWidth, AHeight, ADestx, ADesty, ADestscrn, ADestw, ADesth);
  end;
end;

//==============================================================================
//
// V_ShadeBackground
//
//==============================================================================
class procedure TVideoRoutines.V_ShadeBackground(const AOfs: integer = 0;
  const ACount: integer = -1);
var
  LSrc: PByte;
  LCnt: integer;
begin
  if ACount = -1 then
    LCnt := V_GetScreenWidth(SCN_FG) * V_GetScreenHeight(SCN_FG)
  else
    LCnt := ACount;
  LSrc := PByte(@TVideoDataRoutines.screen32[AOfs]);
  TVideoScreenOps.ShadeOpaque32(System.PByte(LSrc), LCnt);
end;

{$IFNDEF OPENGL}

//==============================================================================
//
// V_ShadeScreen
//
//==============================================================================
class procedure TVideoRoutines.V_ShadeScreen(const AScn: integer; const AOfs: integer = 0;
  const ACount: integer = -1);
var
  LSrc: PByte;
  LCnt: integer;
  LCmap: PByteArray;
begin
  if ACount = -1 then
    LCnt := V_GetScreenWidth(AScn) * V_GetScreenHeight(AScn)
  else
    LCnt := ACount;
  if (TRendererHires.videomode = vm32bit) and (AScn = SCN_FG) then
  begin
    LCnt := LCnt * 4;
    LSrc := PByte(@TVideoDataRoutines.screen32[0]);
    inc(LSrc, AOfs * 4);
  end
  else
  begin
    LSrc := PByte(TVideoDataRoutines.screens[AScn]);
    inc(LSrc, AOfs);
  end;

  if (TRendererHires.videomode = vm32bit) and (AScn = SCN_FG) then
  begin
    if TRendererMmx.R_BatchColorShade_AMD(LSrc, LCnt) then
      exit;

    TVideoScreenOps.Shade32(System.PByte(LSrc), LCnt);
  end
  else
  begin
    LCmap := @
{$IFDEF DOOM_OR_STRIFE}TRendererData.def_colormaps
{$ELSE}TRendererData.colormaps
{$ENDIF}[(NUMCOLORMAPS div 2) * 256];
    TVideoScreenOps.ShadeIndexed(System.PByte(LSrc), System.PByte(LCmap), LCnt);
  end;
end;
{$ENDIF}

//==============================================================================
//
// V_CopyScreenTransparent8
//
//==============================================================================
class procedure TVideoRoutines.V_CopyScreenTransparent8(
  ASrcscrn: integer;
  ADestscrn: integer; ASrcoffs: integer = 0; ADestoffs: integer = 0; ASize: integer = -1);
var
  LSrc: PByte;
  LDest: PByte;
  LCnt: integer;
begin
  LSrc := PByte(NativeInt(TVideoDataRoutines.screens[ASrcscrn]) +  ASrcoffs);
  LDest := PByte(NativeInt(TVideoDataRoutines.screens[ADestscrn]) + ADestoffs);

  if ASize = -1 then
    LCnt := TVideoRoutines.V_GetScreenWidth(ASrcscrn) * TVideoRoutines.V_GetScreenHeight(ASrcscrn)
  else
    LCnt := ASize;
  TVideoScreenOps.CopyTransparent8(System.PByte(LSrc), System.PByte(LDest), LCnt);
end;

//==============================================================================
//
// V_CopyScreenTransparent32
//
//==============================================================================
class procedure TVideoRoutines.V_CopyScreenTransparent32(
  ASrcscrn: integer;
  ASrcoffs: integer = 0; ADestoffs: integer = 0; ASize: integer = -1);
var
  LSrc: PByte;
  LDest: PLongWord;
  LCnt: integer;
begin
  LSrc := PByte(NativeInt(TVideoDataRoutines.screens[ASrcscrn]) +  ASrcoffs);
  LDest := @TVideoDataRoutines.screen32[ADestoffs];

  if ASize = -1 then
    LCnt := TVideoRoutines.V_GetScreenWidth(ASrcscrn) * TVideoRoutines.V_GetScreenHeight(ASrcscrn)
  else
    LCnt := ASize;
  TVideoScreenOps.CopyTransparent32(System.PByte(LSrc), System.PCardinal(LDest), System.PCardinal(@videopal[0]), LCnt);
end;

//==============================================================================
//
// V_CopyScreenTransparent
//
//==============================================================================
class procedure TVideoRoutines.V_CopyScreenTransparent(
  ASrcscrn: integer;
  ADestscrn: integer; ASrcoffs: integer = 0; ADestoffs: integer = 0; ASize: integer = -1);
begin
  if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (ADestscrn = SCN_FG) then
    TVideoRoutines.V_CopyScreenTransparent32(ASrcscrn, ASrcoffs, ADestoffs, ASize)
  else
    TVideoRoutines.V_CopyScreenTransparent8(ASrcscrn, ADestscrn, ASrcoffs, ADestoffs, ASize);
end;

//==============================================================================
//
// V_CopyRawDataToScreen
//
//==============================================================================
class procedure TVideoRoutines.V_CopyRawDataToScreen(AScrn: integer; const ALumpname: string);
var
  LLen: integer;
  LLump: integer;
  LLmpdata: PByteArray;
begin
  LLump := TWadRoutines.W_GetNumForName(ALumpname);
  LLen := TWadRoutines.W_LumpLength(LLump);
  if LLen <> 320 * 200 then
  begin
{$IFDEF HEXEN}
    I_DevError('V_CopyRawDataToScreen(): Lump "%s" has invalid size: %d (does not have 320x200 size).'#13#10, [ALumpname, LLen]);
{$ELSE}
    V_DrawPatchFullScreenTMP320x200(ALumpname);
    V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, AScrn, true);
    exit;
{$ENDIF}
  end;

  LLmpdata := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
  TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[AScrn][0], LLmpdata, LLen);
  TZoneRoutines.Z_ChangeTag(LLmpdata, PU_CACHE);

{$IFNDEF OPENGL}
  if (TRendererHires.videomode = vm32bit) and (AScrn = SCN_FG) then
    TVideoRoutines.V_CopyRect32(0, 0, SCN_FG, 320, 200, 0, 0, true);
{$ENDIF}
end;

//==============================================================================
//
// V_RemoveTransparency
//
//==============================================================================
class procedure TVideoRoutines.V_RemoveTransparency(const AScn: integer; const AOfs: integer;
  const ACount: integer = -1);
var
  LSrc: PByte;
  LCnt: integer;
  LApprox: byte;
begin
  LSrc := PByte(TVideoDataRoutines.screens[AScn]);
  inc(LSrc, AOfs);
  if ACount = -1 then
    LCnt := V_GetScreenWidth(AScn) * V_GetScreenHeight(AScn)
  else
    LCnt := ACount;

  LApprox := V_FindAproxColorIndex(@TVideoRoutines.curpal, $0, 1);
  TVideoScreenOps.RemoveTransparency(System.PByte(LSrc), LApprox, LCnt);
end;

//==============================================================================
//
// V_GetScreenWidth
//
//==============================================================================
class function TVideoRoutines.V_GetScreenWidth(AScrn: integer): integer;
begin
  result := TVideoDataRoutines.screendimentions[AScrn].width;
end;

//==============================================================================
//
// V_GetScreenHeight
//
//==============================================================================
class function TVideoRoutines.V_GetScreenHeight(AScrn: integer): integer;
begin
  result := TVideoDataRoutines.screendimentions[AScrn].height;
end;

//==============================================================================
//
// V_DrawPatch8
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatch8(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean);
var
  LDesttop: PByte;
  LPw: integer;
  LPh: integer;
  LSwidth: integer;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(AScrn);
  if not TVideoRoutines.V_NeedsPreserve(AScrn, SCN_320x200, APreserve) then
  begin
    AY := AY - APatch.topoffset;
    AX := AX - APatch.leftoffset;

    LDesttop := PByte(NativeInt(TVideoDataRoutines.screens[AScrn]) + AY * LSwidth + AX);

    // the walk of the posts is TVideoPatchPainter (Framework\Sistema\Video)
    TVideoPatchPainter.DrawColumns8(System.PByte(APatch), PVideoIntegerRow(@APatch.columnofs[0]), APatch.width,
      System.PByte(LDesttop), LSwidth, PVideoByteRow(TVideoRoutines.v_translation), false);

  end
////////////////////////////////////////////////////
// Streching Draw, preserving original dimentions
////////////////////////////////////////////////////
  else
  begin

    AY := AY - APatch.topoffset;
    AX := AX - APatch.leftoffset;

    LPw := TVideoRoutines.V_PreserveW(AX, APatch.width);
    LPh := TVideoRoutines.V_PreserveH(AY, APatch.height);

    if (LPw > 0) and (LPh > 0) then
    begin

      AX := TVideoRoutines.V_PreserveX(AX);
      AY := TVideoRoutines.V_PreserveY(AY);

      LDesttop := PByte(NativeInt(TVideoDataRoutines.screens[AScrn]) + AY * LSwidth + AX);

      TVideoPatchPainter.DrawColumnsStretched8(System.PByte(APatch), PVideoIntegerRow(@APatch.columnofs[0]), LPw,
        FRACUNIT * APatch.width div LPw, FRACUNIT * APatch.height div LPh, System.PByte(LDesttop), LSwidth,
        TVideoRoutines.V_GetScreenHeight(AScrn), PVideoByteRow(TVideoRoutines.v_translation));
    end;
  end;
end;

//==============================================================================
//
// V_DrawPatch32
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatch32(AX, AY: integer; APatch: Ppatch_t; APreserve: boolean);
var
  LPw: integer;
  LPh: integer;
  LSwidth: integer;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(SCN_FG);
  AX := AX - APatch.leftoffset;
  AY := AY - APatch.topoffset;

  if not TVideoRoutines.V_NeedsPreserve(SCN_FG, SCN_320x200, APreserve) then
  begin

    // the walk of the posts is TVideoPatchPainter32 (Framework\Sistema\Video)
    TVideoPatchPainter32.DrawColumns32(System.PByte(APatch), PVideoIntegerRow(@APatch.columnofs[0]), APatch.width,
      @TVideoDataRoutines.screen32[AY * LSwidth + AX], LSwidth, PVideoLongWordRow(@videopal[0]), PVideoByteRow(TVideoRoutines.v_translation));

  end
////////////////////////////////////////////////////
// Streching Draw, preserving original dimentions
////////////////////////////////////////////////////
  else
  begin

    LPw := TVideoRoutines.V_PreserveW(AX, APatch.width);
    LPh := TVideoRoutines.V_PreserveH(AY, APatch.height);

    if (LPw > 0) and (LPh > 0) then
    begin

      AX := TVideoRoutines.V_PreserveX(AX);
      AY := TVideoRoutines.V_PreserveY(AY);

      TVideoPatchPainter32.DrawColumnsStretched32(System.PByte(APatch), PVideoIntegerRow(@APatch.columnofs[0]), LPw,
        FRACUNIT * APatch.width div LPw, FRACUNIT * APatch.height div LPh, @TVideoDataRoutines.screen32[AY * LSwidth + AX], LSwidth,
{$IFDEF OPENGL}TVideoRoutines.V_GetScreenHeight(SCN_FG)
{$ELSE}TGameDefState.SCREENHEIGHT
{$ENDIF}, PVideoLongWordRow(@videopal[0]),
        PVideoByteRow(TVideoRoutines.v_translation));
    end;
  end;
end;

//==============================================================================
//
// V_DrawPatch
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatch(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean);
begin
  if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (AScrn = SCN_FG) then
    TVideoRoutines.V_DrawPatch32(AX, AY, APatch, APreserve)
  else
    TVideoRoutines.V_DrawPatch8(AX, AY, AScrn, APatch, APreserve);
end;

//==============================================================================
//
// V_DrawPatch
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatch(AX, AY: integer; AScrn: integer; const APatchname: string; APreserve: boolean);
var
  LPatch: Ppatch_t;
begin
  LPatch := TWadRoutines.W_CacheLumpName(APatchname, PU_STATIC);
  V_DrawPatch(AX, AY, AScrn, LPatch, APreserve);
  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
end;

//==============================================================================
//
// V_DrawPatch
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatch(AX, AY: integer; AScrn: integer; const ALump: integer; APreserve: boolean);
var
  LPatch: Ppatch_t;
begin
  LPatch := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);
  V_DrawPatch(AX, AY, AScrn, LPatch, APreserve);
  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
end;

//
// V_DrawPatchTransparent
//
{$IFNDEF OPENGL}

//==============================================================================
//
// V_DrawPatchTransparent8
//
//==============================================================================
// The drawing of V_DrawPatchTransparent8 and of the _MT one: idx of numidxs is the thread (numidxs 1 draws
// every column)
class procedure TVideoRoutines.V_DrawPatchTransparent8_Index(AIdx, ANumidxs: integer;
  AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean);
var
  LDesttop: PByte;
  LPw: integer;
  LPh: integer;
  LSwidth: integer;
  LTrans: Ptrans8table_t;
begin
  LTrans := TRendererTrans8.R_GetTransparency8table;
  LSwidth := TVideoRoutines.V_GetScreenWidth(AScrn);
  if not TVideoRoutines.V_NeedsPreserve(AScrn, SCN_320x200, APreserve) then
  begin
    AY := AY - APatch.topoffset;
    AX := AX - APatch.leftoffset;

    LDesttop := PByte(NativeInt(TVideoDataRoutines.screens[AScrn]) + AY * LSwidth + AX);

    // the walk of the posts is TVideoPatchPainter (Framework\Sistema\Video)
    TVideoPatchPainter.DrawColumnsTransparent8(System.PByte(APatch), PVideoIntegerRow(@APatch.columnofs[0]),
      APatch.width, System.PByte(LDesttop), LSwidth, PVideoByteRow(TVideoRoutines.v_translation), PVideoByteRow(LTrans),
      AIdx, ANumidxs);

  end
////////////////////////////////////////////////////
// Streching Draw, preserving original dimentions
////////////////////////////////////////////////////
  else
  begin

    AY := AY - APatch.topoffset;
    AX := AX - APatch.leftoffset;

    LPw := TVideoRoutines.V_PreserveW(AX, APatch.width);
    LPh := TVideoRoutines.V_PreserveH(AY, APatch.height);

    if (LPw > 0) and (LPh > 0) then
    begin

      AX := TVideoRoutines.V_PreserveX(AX);
      AY := TVideoRoutines.V_PreserveY(AY);

      LDesttop := PByte(NativeInt(TVideoDataRoutines.screens[AScrn]) + AY * LSwidth + AX);

      TVideoPatchPainter.DrawColumnsStretchedTransparent8(System.PByte(APatch),
        PVideoIntegerRow(@APatch.columnofs[0]), LPw, FRACUNIT * APatch.width div LPw,
        FRACUNIT * APatch.height div LPh, System.PByte(LDesttop), LSwidth, TVideoRoutines.V_GetScreenHeight(AScrn),
        PVideoByteRow(TVideoRoutines.v_translation), PVideoByteRow(LTrans), AIdx, ANumidxs);
    end;
  end;
end;

//==============================================================================
//
// V_DrawPatchTransparent8
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchTransparent8(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean);
begin
  V_DrawPatchTransparent8_Index(0, 1, AX, AY, AScrn, APatch, APreserve);
end;

//==============================================================================
//
// V_DrawPatchTransparent8_MT
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchTransparent8_MT(
  AIdx, ANumidxs: integer;
  AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean);
begin
  V_DrawPatchTransparent8_Index(AIdx, ANumidxs, AX, AY, AScrn, APatch, APreserve);
end;
{$ENDIF}

//==============================================================================
//
// V_DrawPatchTransparent32
//
//==============================================================================
// The drawing of V_DrawPatchTransparent32 and of the _MT one (software only)
class procedure TVideoRoutines.V_DrawPatchTransparent32_Index(AIdx, ANumidxs: integer; AX, AY: integer; APatch: Ppatch_t; APreserve: boolean);
var
  LPw: integer;
  LPh: integer;
  LSwidth: integer;
begin
  LSwidth := TVideoRoutines.V_GetScreenWidth(SCN_FG);
  AX := AX - APatch.leftoffset;
  AY := AY - APatch.topoffset;

  if not TVideoRoutines.V_NeedsPreserve(SCN_FG, SCN_320x200, APreserve) then
  begin

    // the walk of the posts is TVideoPatchPainter32 (Framework\Sistema\Video)
{$IFDEF OPENGL}
    TVideoPatchPainter32.DrawColumnsTransparentAlpha32(System.PByte(APatch), PVideoIntegerRow(@APatch.columnofs[0]),
      APatch.width, @TVideoDataRoutines.screen32[AY * LSwidth + AX], LSwidth, PVideoLongWordRow(@videopal[0]));
{$ELSE}
    TVideoPatchPainter32.DrawColumnsTransparent32(System.PByte(APatch), PVideoIntegerRow(@APatch.columnofs[0]),
      APatch.width, @TVideoDataRoutines.screen32[AY * LSwidth + AX], LSwidth, PVideoLongWordRow(@videopal[0]), AIdx, ANumidxs);
{$ENDIF}

  end
////////////////////////////////////////////////////
// Streching Draw, preserving original dimentions
////////////////////////////////////////////////////
  else
  begin

    LPw := TVideoRoutines.V_PreserveW(AX, APatch.width);
    LPh := TVideoRoutines.V_PreserveH(AY, APatch.height);

    if (LPw > 0) and (LPh > 0) then
    begin

      AX := TVideoRoutines.V_PreserveX(AX);
      AY := TVideoRoutines.V_PreserveY(AY);

{$IFDEF OPENGL}
      TVideoPatchPainter32.DrawColumnsStretchedTransparentAlpha32(System.PByte(APatch),
        PVideoIntegerRow(@APatch.columnofs[0]), LPw, FRACUNIT * APatch.width div LPw,
        FRACUNIT * APatch.height div LPh, @TVideoDataRoutines.screen32[AY * LSwidth + AX], LSwidth, TVideoRoutines.V_GetScreenHeight(SCN_FG),
        PVideoLongWordRow(@videopal[0]));
{$ELSE}
      TVideoPatchPainter32.DrawColumnsStretchedTransparent32(System.PByte(APatch),
        PVideoIntegerRow(@APatch.columnofs[0]), LPw, FRACUNIT * APatch.width div LPw,
        FRACUNIT * APatch.height div LPh, @TVideoDataRoutines.screen32[AY * LSwidth + AX], LSwidth, TGameDefState.SCREENHEIGHT,
        PVideoLongWordRow(@videopal[0]), AIdx, ANumidxs);
{$ENDIF}
    end;
  end;
end;

//==============================================================================
//
// V_DrawPatchTransparent32
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchTransparent32(AX, AY: integer; APatch: Ppatch_t; APreserve: boolean);
begin
  V_DrawPatchTransparent32_Index(0, 1, AX, AY, APatch, APreserve);
end;

{$IFNDEF OPENGL}
//==============================================================================
//
// V_DrawPatchTransparent32_MT
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchTransparent32_MT(
  AIdx, ANumidxs: integer;
  AX, AY: integer; APatch: Ppatch_t; APreserve: boolean);
begin
  V_DrawPatchTransparent32_Index(AIdx, ANumidxs, AX, AY, APatch, APreserve);
end;
{$ENDIF}

//==============================================================================
//
// V_DrawPatchTransparent
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchTransparent(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean);
begin
{$IFDEF OPENGL}
  if AScrn = SCN_FG then
    TVideoRoutines.V_DrawPatchTransparent32(AX, AY, APatch, APreserve)
  else // JVAL unsupported :(
    V_DrawPatch(AX, AY, AScrn, APatch, APreserve);
{$ELSE}
  if (TRendererHires.videomode = vm32bit) and (AScrn = SCN_FG) then
    TVideoRoutines.V_DrawPatchTransparent32(AX, AY, APatch, APreserve)
  else
    TVideoRoutines.V_DrawPatchTransparent8(AX, AY, AScrn, APatch, APreserve);
{$ENDIF}
end;

{$IFNDEF OPENGL}
type
  th_drawpathctransparent_t = record
    x, y: integer;
    scrn: integer;
    patch: Ppatch_t;
    preserve: boolean;
  end;
  th_drawpathctransparent_p = ^th_drawpathctransparent_t;

//==============================================================================
//
// V_DrawPatchTransparent8_thr
//
//==============================================================================
class function TVideoRoutines.V_DrawPatchTransparent8_thr(AP: iterator_p): integer; stdcall;
var
  LParam: th_drawpathctransparent_p;
begin
  LParam := AP.data;
  V_DrawPatchTransparent8_MT(
    AP.idx, AP.numidxs, LParam.x, LParam.y, LParam.scrn, LParam.patch, LParam.preserve);
  result := 0;
end;

//==============================================================================
//
// V_DrawPatchTransparent32_thr
//
//==============================================================================
class function TVideoRoutines.V_DrawPatchTransparent32_thr(AP: iterator_p): integer; stdcall;
var
  LParam: th_drawpathctransparent_p;
begin
  LParam := AP.data;
  V_DrawPatchTransparent32_MT(
    AP.idx, AP.numidxs, LParam.x, LParam.y, LParam.patch, LParam.preserve);
  result := 0;
end;

//==============================================================================
//
// V_DrawPatchTransparentMT
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchTransparentMT(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean);
var
  LParm: th_drawpathctransparent_t;
begin
  LParm.x := AX;
  LParm.y := AY;
  LParm.scrn := AScrn;
  LParm.patch := APatch;
  LParm.preserve := APreserve;

  if (TRendererHires.videomode = vm32bit) and (AScrn = SCN_FG) then
    TWorkerRoutines.MT_Iterate(
      @TVideoRoutines.V_DrawPatchTransparent32_thr, @LParm)
  else
    TWorkerRoutines.MT_Iterate(
      @TVideoRoutines.V_DrawPatchTransparent8_thr, @LParm)
end;
{$ENDIF}

//==============================================================================
// V_DrawPatchZoomed8
//
// V_DrawPatchZoomed
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchZoomed8(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean; AFraczoom: fixed_t);
var
  LDesttop: PByte;
  LPw: integer;
  LPh: integer;
  LSwidth: integer;
  LSheight: integer;
begin
  if AFraczoom = FRACUNIT then
  begin
    TVideoRoutines.V_DrawPatch(AX, AY, AScrn, APatch, APreserve);
    exit;
  end;

  AY := AY - APatch.topoffset;
  AX := AX - APatch.leftoffset;

  if TVideoRoutines.V_NeedsPreserve(AScrn, SCN_320x200, APreserve) then
  begin
    LPw := TVideoRoutines.V_PreserveW(AX, APatch.width) * AFraczoom div FRACUNIT;
    LPh := TVideoRoutines.V_PreserveH(AY, APatch.height) * AFraczoom div FRACUNIT;
    AX := TVideoRoutines.V_PreserveX(AX);
    AY := TVideoRoutines.V_PreserveY(AY);
  end
  else
  begin
    LPw := APatch.width * AFraczoom div FRACUNIT;
    LPh := APatch.height * AFraczoom div FRACUNIT;
  end;

  if (LPw > 0) and (LPh > 0) then
  begin

    LSwidth := TVideoRoutines.V_GetScreenWidth(AScrn);
    LSheight := TVideoRoutines.V_GetScreenHeight(AScrn);

    LDesttop := PByte(NativeInt(TVideoDataRoutines.screens[AScrn]) + AY * LSwidth + AX);

    // the walk of the posts is TVideoPatchZoomer (Framework\Sistema\Video)
    TVideoPatchZoomer.DrawColumns8(System.PByte(APatch), PVideoIntegerRow(@APatch.columnofs[0]), LPw,
      FRACUNIT * APatch.width div LPw, FRACUNIT * APatch.height div LPh, System.PByte(LDesttop), LSwidth, LSheight,
      AFraczoom, APreserve, PVideoByteRow(TVideoRoutines.v_translation));
  end;

end;

//==============================================================================
//
// V_DrawPatchZoomed32
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchZoomed32(AX, AY: integer; APatch: Ppatch_t; APreserve: boolean; AFraczoom: fixed_t);
var
  LDesttop: PLongWordArray;
  LPw: integer;
  LPh: integer;
  LSwidth: integer;
  LSheight: integer;
begin
  if AFraczoom = FRACUNIT then
  begin
    V_DrawPatch32(AX, AY, APatch, APreserve);
    exit;
  end;

  AY := AY - APatch.topoffset;
  AX := AX - APatch.leftoffset;

  if TVideoRoutines.V_NeedsPreserve(SCN_FG, SCN_320x200, APreserve) then
  begin
    LPw := TVideoRoutines.V_PreserveW(AX, APatch.width) * AFraczoom div FRACUNIT;
    LPh := TVideoRoutines.V_PreserveH(AY, APatch.height) * AFraczoom div FRACUNIT;
    AX := TVideoRoutines.V_PreserveX(AX);
    AY := TVideoRoutines.V_PreserveY(AY);
  end
  else
  begin
    LPw := APatch.width * AFraczoom div FRACUNIT;
    LPh := APatch.height * AFraczoom div FRACUNIT;
  end;

  if (LPw > 0) and (LPh > 0) then
  begin
    LSwidth := TVideoRoutines.V_GetScreenWidth(SCN_FG);
    LSheight := TVideoRoutines.V_GetScreenHeight(SCN_FG);

    LDesttop := @TVideoDataRoutines.screen32[AY * LSwidth + AX];

    // the walk of the posts is TVideoPatchZoomer (Framework\Sistema\Video); the palette is its VideoZoomPalette (videopal)
    TVideoPatchZoomer.DrawColumns32(System.PByte(APatch), PVideoIntegerRow(@APatch.columnofs[0]), LPw,
      FRACUNIT * APatch.width div LPw, FRACUNIT * APatch.height div LPh, System.PCardinal(LDesttop), LSwidth, LSheight,
      AFraczoom, APreserve);
  end;

end;

//==============================================================================
//
// V_DrawPatchZoomed
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchZoomed(AX, AY: integer; AScrn: integer; APatch: Ppatch_t; APreserve: boolean; AFraczoom: fixed_t);
begin
  if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} (AScrn = SCN_FG) then
    TVideoRoutines.V_DrawPatchZoomed32(AX, AY, APatch, APreserve, AFraczoom)
  else
    TVideoRoutines.V_DrawPatchZoomed8(AX, AY, AScrn, APatch, APreserve, AFraczoom);
end;

//==============================================================================
//
// V_DrawPatchFlipped
// Masks a column based masked pic to the screen.
// Flips horizontally, e.g. to mirror face.
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchFlipped(AX, AY: integer; AScrn: integer; APatch: Ppatch_t);
var
  LDesttop: PByte;
  LW: integer;
begin
  AY := AY - APatch.topoffset;
  AX := AX - APatch.leftoffset;

  LDesttop := PByte(NativeInt(TVideoDataRoutines.screens[AScrn]) + AY * 320 + AX);

  LW := APatch.width;

  TVideoPatchPainter.DrawColumns8(System.PByte(APatch), PVideoIntegerRow(@APatch.columnofs[0]), LW, System.PByte(LDesttop), 320,
    PVideoByteRow(TVideoRoutines.v_translation), true);
end;

//==============================================================================
//
// V_ScaleBuffer8
//
//==============================================================================
class procedure TVideoRoutines.V_ScaleBuffer8(var AData: pointer; const ASourceWidth, ASourceHeight: integer; const AWidth, AHeight: integer);
var
  LNewimage: pointer;
begin
  if (AWidth = ASourceWidth) and (AHeight = ASourceHeight) then
    exit;

  LNewimage := TDelphiRoutines.malloc(AWidth * AHeight);
  // The scaling loop is TVideoStretch (Framework\Sistema\Video)
  TVideoStretch.ScaleNearest8(PVideoByteRow(AData), PVideoByteRow(LNewimage), ASourceWidth, ASourceHeight, AWidth, AHeight);
  TDelphiRoutines.memfree(AData, ASourceWidth * ASourceHeight);
  AData := LNewimage;
end;

//==============================================================================
//
// V_DrawPatchFullScreenTMP320x200
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchFullScreenTMP320x200(AP: Ppatch_t);
var
  LOldscreen, LNewscreen: PByteArray;
begin
  if (AP.width = 320) and (AP.height = 200) then
  begin
    TVideoRoutines.V_DrawPatch8(0, 0, SCN_TMP, AP, false);
    exit;
  end;

  LOldscreen := TVideoDataRoutines.screens[SCN_TMP];
  TVideoDataRoutines.screendimentions[SCN_TMP].width := AP.width;
  TVideoDataRoutines.screendimentions[SCN_TMP].height := AP.height;

  LNewscreen := TDelphiRoutines.mallocz(AP.width * AP.height);
  TVideoDataRoutines.screens[SCN_TMP] := LNewscreen;

  V_DrawPatch(0, 0, SCN_TMP, AP, false);

  V_ScaleBuffer8(pointer(TVideoDataRoutines.screens[SCN_TMP]), AP.width, AP.height, 320, 200);
  TDelphiRoutines.memcpy(LOldscreen, TVideoDataRoutines.screens[SCN_TMP], 320 * 200);

  TDelphiRoutines.memfree(pointer(TVideoDataRoutines.screens[SCN_TMP]), AP.width * AP.height);
  TVideoDataRoutines.screens[SCN_TMP] := LOldscreen;
  TVideoDataRoutines.screendimentions[SCN_TMP].width := 320;
  TVideoDataRoutines.screendimentions[SCN_TMP].height := 200;
end;

//==============================================================================
//
// V_DrawPatchFullScreenTMP320x200
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchFullScreenTMP320x200(const APname: string);
var
  LP: Ppatch_t;
begin
  LP := TWadRoutines.W_CacheLumpName(APname, PU_STATIC);
  V_DrawPatchFullScreenTMP320x200(LP);
  TZoneRoutines.Z_ChangeTag(LP, PU_CACHE);
end;

//==============================================================================
//
// V_DrawPatchFullScreenTMP320x200
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchFullScreenTMP320x200(const ALump: integer);
var
  LP: Ppatch_t;
begin
  LP := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);
  V_DrawPatchFullScreenTMP320x200(LP);
  TZoneRoutines.Z_ChangeTag(LP, PU_CACHE);
end;

//==============================================================================
//
// V_DrawPatchFullScreenTMP426x200
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchFullScreenTMP426x200(AP: Ppatch_t);
var
  LOldscreen, LNewscreen: PByteArray;
begin
  if (AP.width = 426) and (AP.height = 200) then
  begin
    TVideoRoutines.V_DrawPatch8(0, 0, SCN_TMP426, AP, false);
    exit;
  end;

  LOldscreen := TVideoDataRoutines.screens[SCN_TMP426];
  TVideoDataRoutines.screendimentions[SCN_TMP426].width := AP.width;
  TVideoDataRoutines.screendimentions[SCN_TMP426].height := AP.height;

  LNewscreen := TDelphiRoutines.mallocz(AP.width * AP.height);
  TVideoDataRoutines.screens[SCN_TMP426] := LNewscreen;

  V_DrawPatch(0, 0, SCN_TMP426, AP, false);

  V_ScaleBuffer8(pointer(TVideoDataRoutines.screens[SCN_TMP426]), AP.width, AP.height, 426, 200);
  TDelphiRoutines.memcpy(LOldscreen, TVideoDataRoutines.screens[SCN_TMP426], 426 * 200);

  TDelphiRoutines.memfree(pointer(TVideoDataRoutines.screens[SCN_TMP426]), AP.width * AP.height);
  TVideoDataRoutines.screens[SCN_TMP426] := LOldscreen;
  TVideoDataRoutines.screendimentions[SCN_TMP426].width := 426;
  TVideoDataRoutines.screendimentions[SCN_TMP426].height := 200;
end;

//==============================================================================
//
// V_DrawPatchFullScreenTMP426x200
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchFullScreenTMP426x200(const APname: string);
var
  LP: Ppatch_t;
begin
  LP := TWadRoutines.W_CacheLumpName(APname, PU_STATIC);
  V_DrawPatchFullScreenTMP426x200(LP);
  TZoneRoutines.Z_ChangeTag(LP, PU_CACHE);
end;

//==============================================================================
//
// V_DrawPatchFullScreenTMP426x200
//
//==============================================================================
class procedure TVideoRoutines.V_DrawPatchFullScreenTMP426x200(const ALump: integer);
var
  LP: Ppatch_t;
begin
  LP := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);
  V_DrawPatchFullScreenTMP426x200(LP);
  TZoneRoutines.Z_ChangeTag(LP, PU_CACHE);
end;

{$IFDEF DOOM_OR_STRIFE}

//==============================================================================
//
// V_PageDrawer
//
//==============================================================================
class procedure TVideoRoutines.V_PageDrawer(const APagename: string);
begin
  if not Assigned(TVideoData.page_drawer) then
    I_Error('V_PageDrawer(): the pages are not configured (ComposeEngine was not called)');
  // Strife stretches every page, Doom skips the patches that are already 426x200
  TVideoData.page_drawer.Draw(APagename,
{$IFDEF DOOM}false
{$ELSE}true
{$ENDIF});
end;
{$ELSE}

//==============================================================================
//
// V_PageDrawer
//
//==============================================================================
class procedure TVideoRoutines.V_PageDrawer(const APagename: string);
begin
  if not Assigned(TVideoData.renderer_pages) then
    I_Error('V_PageDrawer(): the pages of the renderer are not configured (ComposeEngine was not called)');
  TVideoData.renderer_pages.DrawPage(APagename);
end;

//==============================================================================
//
// V_PageDrawerGl
//
//==============================================================================
class procedure TVideoRoutines.V_PageDrawerGl(const APagename: string);
var
  LLen: integer;
  LLump: integer;
  LLmpdata: pointer;
begin
  if TVideoData.draw_textures.Draw(APagename, TVideoDataRoutines.screen32) then
  begin
    V_FullScreenStretch;
    exit;
  end;
  LLump := TWadRoutines.W_GetNumForName(APagename);
  LLen := TWadRoutines.W_LumpLength(LLump);
  if LLen <> 320 * 200 then
    I_DevError('V_PageDrawer(): Lump "%s" has invalid size: %d (does not have 320x200 size).'#13#10, [APagename, LLen]);

  LLmpdata := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
  TDelphiRoutines.memcpy(TVideoDataRoutines.screens[SCN_TMP], LLmpdata, LLen);
  TZoneRoutines.Z_ChangeTag(LLmpdata, PU_CACHE);

  TVideoRoutines.V_CopyRect32(0, 0, SCN_TMP, 320, 200, 0, 0, true);

  V_FullScreenStretch;
end;

//==============================================================================
//
// V_PageDrawerSoftware
//
//==============================================================================
class procedure TVideoRoutines.V_PageDrawerSoftware(const APagename: string);
begin
  if (TRendererHires.videomode = vm32bit) and TRendererHires.useexternaltextures then
    if TVideoData.draw_textures.Draw(APagename, TVideoDataRoutines.screen32) then
    begin
      V_FullScreenStretch;
      exit;
    end;
  V_CopyRawDataToScreen(SCN_TMP, APagename);
  V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);
  V_FullScreenStretch;
end;
{$ENDIF}

//==============================================================================
//
// V_CalcPreserveTables
//
//==============================================================================
class procedure TVideoRoutines.V_CalcPreserveTables(const AWidth, AHeight: integer);
begin
  // The tables and the multipliers are TVideoPreserveTables (Framework\Sistema\Video)
  if not Assigned(TVideoData.preservetables) then
    TVideoData.preservetables := TVideoPreserveTables.Create;
  TVideoData.preservetables.Calculate(AWidth, AHeight);
  TVideoData.widthintmultiplier := TVideoData.preservetables.WidthMultiplier;
  TVideoData.heightintmultiplier := TVideoData.preservetables.HeightMultiplier;
end;

//==============================================================================
//
// V_Init
//
// V_SetPalette
//
//==============================================================================
class procedure TVideoRoutines.V_SetPalette(const APalette: PByteArray);
begin
  // The conversion of the 256 colors is TScreenPalette (Framework\Formati\Palette)
  TScreenPalette.Convert(System.PByte(APalette), System.PByte(@TVideoRoutines.gammatable[TVideoRoutines.usegamma]), PCardinal(@videopal[0]),
    SCREEN_PALETTE_OPAQUE);
{$IFNDEF OPENGL}
{$IFDEF HEXEN}
  TDelphiRoutines.memcpy(@TVideoRoutines.skvideopal[0], @videopal[0], SizeOf(TVideoRoutines.skvideopal));
  TVideoRoutines.skvideopal[0] := 0;
{$ENDIF}
{$ENDIF}
{$IFDEF DOOM_OR_STRIFE}
  videopal[0] := videopal[0] and $FFFFFF;
{$ENDIF}
  TRendererHires.recalctables32needed := true;
  TRendererDefsState.needsbackscreen := true; // force background redraw
{$IFNDEF OPENGL}
{$IFDEF DOOM_OR_STRIFE}
  V_CalcColorMapPalette;
{$ENDIF}
{$ENDIF}
end;

{$IFNDEF OPENGL}
{$IFDEF DOOM_OR_STRIFE}

//==============================================================================
//
// V_CalcColorMapPalette
//
//==============================================================================
class procedure TVideoRoutines.V_CalcColorMapPalette;
var
  LP: pointer;
  LPalette: PByteArray;
begin
  if not Assigned(TRendererColormapsState.customcolormap) then
  begin
    TDelphiRoutines.memmove(@TVideoRoutines.cvideopal, @TVideoRoutines.curpal, SizeOf(TVideoRoutines.cvideopal));
    exit;
  end;

  LP := TWadRoutines.W_CacheLumpNum(TStatusBarRoutines.lu_palette, PU_STATIC);
  LPalette := PByteArray(NativeInt(LP) + TStatusBarRoutines.st_palette * 768);

  TScreenPalette.ConvertThroughColormap(System.PByte(LPalette), System.PByte(TRendererColormapsState.customcolormap.colormap),
    System.PByte(@TVideoRoutines.gammatable[TVideoRoutines.usegamma]), PCardinal(@TVideoRoutines.cvideopal[0]), SCREEN_PALETTE_OPAQUE);

  TVideoRoutines.cvideopal[0] := TVideoRoutines.cvideopal[0] and $FFFFFF;
  TRendererHires.recalctables32needed := true;

  TZoneRoutines.Z_ChangeTag(LP, PU_CACHE);
end;
{$ENDIF}
{$ENDIF}

//==============================================================================
//
// V_InitDefaultPalette
//
//==============================================================================
class procedure TVideoRoutines.V_InitDefaultPalette;
var
  LPlaypal: PByteArray;
begin
  if Assigned(TVideoRoutines.default_palette) then
    exit;

  TVideoRoutines.default_palette := TZoneRoutines.Z_Malloc(256 * SizeOf(Cardinal), PU_STATIC, nil);

  LPlaypal := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
  TScreenPalette.Unpack(System.PByte(LPlaypal), PCardinal(TVideoRoutines.default_palette));
end;

//==============================================================================
//
// V_Init
//
//==============================================================================
class procedure TVideoRoutines.V_Init;
var
  LI: integer;
  LBase: PByteArray;
  LSt: integer;
  LPal: PByteArray;
  LSurfaceWidth: integer;
  LSurfaceHeight: integer;
begin
  if not Assigned(TVideoData.renderer_surface) then
    I_Error('V_Init(): the surface of the renderer is not configured (ComposeEngine was not called)');
  TGameDefState.SCREENWIDTH32PITCH := TGameDefState.SCREENWIDTH * SizeOf(Cardinal);
  LPal := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
  V_SetPalette(LPal);
  TZoneRoutines.Z_ChangeTag(LPal, PU_CACHE);
  TVideoRoutines.V_InitDefaultPalette;
  // the screen in software, the texture of the 2D drawing (GLDRAWWIDTH x GLDRAWHEIGHT) in OpenGL
  TVideoData.renderer_surface.PrepareSurface(TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT,
    LSurfaceWidth, LSurfaceHeight);
{$IFDEF DOOM_OR_STRIFE}
  for LI := SCN_FG to SCN_ST do
{$ELSE}
  for LI := SCN_FG to SCN_TMP do
{$ENDIF}
  begin
    TVideoDataRoutines.screendimentions[LI].width := TVideoScreenLayout.Resolve(FIXED_DIMENTIONS[LI].width,
      LSurfaceWidth);
    TVideoDataRoutines.screendimentions[LI].height := TVideoScreenLayout.Resolve(FIXED_DIMENTIONS[LI].height,
      LSurfaceHeight);
  end;
  // stick these in low dos memory on PCs
  TVideoData.vsize := V_ScreensSize;
  LBase := TDelphiRoutines.malloc(TVideoData.vsize);

  LSt := 0;
{$IFDEF DOOM_OR_STRIFE}
  for LI := SCN_FG to SCN_ST do
{$ELSE}
  for LI := SCN_FG to SCN_TMP do
{$ENDIF}
  begin
    TVideoDataRoutines.screens[LI] := @LBase[LSt];
    LSt := LSt + TVideoDataRoutines.screendimentions[LI].width * TVideoDataRoutines.screendimentions[LI].height;
  end;

  // OpenGL read V_GetScreenWidth(SCN_FG): the surface, as FIXED_DIMENTIONS[SCN_FG] is -1 in every game
  V_CalcPreserveTables(LSurfaceWidth, LSurfaceHeight);

end;

//==============================================================================
//
// V_ReInit
//
//==============================================================================
class procedure TVideoRoutines.V_ReInit;
begin
  V_ShutDown;
  V_Init;
end;

//==============================================================================
//
// V_ShutDown
//
//==============================================================================
class procedure TVideoRoutines.V_ShutDown;
var
  LBase: pointer;
begin
  LBase := TVideoDataRoutines.screens[SCN_FG];
  TDelphiRoutines.memfree(LBase, TVideoData.vsize);
end;

//==============================================================================
//
// V_ScreensSize
//
//==============================================================================
class function TVideoRoutines.V_ScreensSize(const AScrn: integer = -1): integer;
var
  LI: integer;
  LIl, LIh: integer;
begin
  if AScrn = -1 then
  begin
    LIl := SCN_FG;
    LIh :=
{$IFDEF DOOM_OR_STRIFE}SCN_ST
{$ELSE}SCN_TMP
{$ENDIF};
  end
  else
  begin
    LIl := AScrn;
    LIh := AScrn;
  end;

  result := 0;
  for LI := LIl to LIh do
  begin
    result := result + TVideoScreenLayout.ByteSize(FIXED_DIMENTIONS[LI].width, FIXED_DIMENTIONS[LI].height,
      FIXED_DIMENTIONS[LI].depth, TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);
  end;
end;

//==============================================================================
//
// V_TileScreen8
//  Global use screen filler with patch or flat
//
//==============================================================================
class function TVideoRoutines.V_TileScreen8(const ALumpname: string; const ADstscn: integer): boolean;
begin
  if not Assigned(TVideoData.tile_screen) then
    I_Error('V_TileScreen8(): the pages are not configured (ComposeEngine was not called)');
  result := TVideoData.tile_screen.Fill(ALumpname, ADstscn);
end;

//==============================================================================
//
// V_FindAproxColorIndex
//
// JVAL: Calculates the euclidian square distance of a given color from all
//       pal items and return the nearest
//
//==============================================================================
class function TVideoRoutines.V_FindAproxColorIndex(const APal: PLongWordArray; const AC: Cardinal;
  const AStart: integer = 0; const AFinish: integer = 255): integer;
begin
  result := TNearestColor.Find(PCardinal(APal), AC, AStart, AFinish);
end;

//==============================================================================
//
// V_FindAproxColorIndexExcluding
//
//==============================================================================
class function TVideoRoutines.V_FindAproxColorIndexExcluding(const APal: PLongWordArray; const AC: Cardinal;
  const AStart: integer = 0; const AFinish: integer = 255; const AExclude: integer = -1): integer;
begin
  result := TNearestColor.Find(PCardinal(APal), AC, AStart, AFinish, AExclude);
end;

//==============================================================================
//
// V_FullScreenStretch
//
//==============================================================================
class procedure TVideoRoutines.V_FullScreenStretch;
begin
  if not Assigned(TVideoData.renderer_surface) then
    I_Error('V_FullScreenStretch(): the surface of the renderer is not configured (ComposeEngine was not called)');
  TVideoData.renderer_surface.StretchFullScreen;
end;

//==============================================================================
//
// V_FullScreenStretchGl
//
//==============================================================================
class procedure TVideoRoutines.V_FullScreenStretchGl;
var
  LX, LY: integer;
  LBufl, LPl: PLongWordArray;
  LStart, LStop: integer;
  LPct: integer;
  LW, LH: integer;
begin
  if not TVideoRoutines.intermissionstretch then
    exit;

  LW := V_GetScreenWidth(SCN_FG);
  LH := V_GetScreenHeight(SCN_FG);

  LPct := TVideoStretch.WidePercentage(LW, LH);
  if (LPct <= 0) or (LPct >= 100) then
    exit;

  LStart := (LPct div 2) * LW div 100;
  LStop := LW - LStart;

  LBufl := TDelphiRoutines.malloc(LW * SizeOf(Cardinal));

  for LX := 0 to LH - 1 do
  begin
    LPl := @TVideoDataRoutines.screen32[LX * LW];
    for LY := 0 to LStart - 1 do
      LBufl[LY] := $FF000000;
    TVideoStretch.StretchRow32(PVideoLongWordRow(LPl), PVideoLongWordRow(LBufl), LW, LStart, LStop);
    for LY := LStop + 1 to LW - 1 do
      LBufl[LY] := $FF000000;
    TDelphiRoutines.memcpy(LPl, LBufl, LW * SizeOf(Cardinal));
  end;

  TDelphiRoutines.memfree(pointer(LBufl), LW * SizeOf(Cardinal));
end;

//==============================================================================
//
// V_FullScreenStretchSoftware
//
//==============================================================================
class procedure TVideoRoutines.V_FullScreenStretchSoftware;
var
  LX: integer;
  LBufb, LPb: PByteArray;
  LBufl, LPl: PLongWordArray;
  LStart, LStop: integer;
  LPct: integer;
begin
  if not TVideoRoutines.intermissionstretch then
    exit;

  LPct := TVideoStretch.WidePercentage(TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);
  if (LPct <= 0) or (LPct >= 100) then
    exit;

  LStart := (LPct div 2) * TGameDefState.SCREENWIDTH div 100;
  LStop := TGameDefState.SCREENWIDTH - LStart;

  if TRendererHires.videomode = vm32bit then
  begin
    LBufl := TDelphiRoutines.mallocz(TGameDefState.SCREENWIDTH * SizeOf(Cardinal));

    for LX := 0 to TGameDefState.SCREENHEIGHT - 1 do
    begin
      LPl := @TVideoDataRoutines.screen32[LX * TGameDefState.SCREENWIDTH];
      TVideoStretch.StretchRow32(PVideoLongWordRow(LPl), PVideoLongWordRow(LBufl), TGameDefState.SCREENWIDTH, LStart, LStop);
      TDelphiRoutines.memcpy(LPl, LBufl, TGameDefState.SCREENWIDTH * SizeOf(Cardinal));
    end;

    TDelphiRoutines.memfree(pointer(LBufl), TGameDefState.SCREENWIDTH * SizeOf(Cardinal));
  end
  else
  begin
    LBufb := TDelphiRoutines.malloc(TGameDefState.SCREENWIDTH * SizeOf(byte));

    for LX := 0 to LStart - 1 do
      LBufb[LX] := TRendererData.aprox_black;
    for LX := LStop + 1 to TGameDefState.SCREENWIDTH - 1 do
      LBufb[LX] := TRendererData.aprox_black;

    for LX := 0 to TGameDefState.SCREENHEIGHT - 1 do
    begin
      LPb := @TVideoDataRoutines.screens[SCN_FG][LX * TGameDefState.SCREENWIDTH];
      TVideoStretch.StretchRow8(PVideoByteRow(LPb), PVideoByteRow(LBufb), TGameDefState.SCREENWIDTH, LStart, LStop);
      TDelphiRoutines.memcpy(LPb, LBufb, TGameDefState.SCREENWIDTH * SizeOf(byte));
    end;

    TDelphiRoutines.memfree(pointer(LBufb), TGameDefState.SCREENWIDTH * SizeOf(byte));
  end;
end;


{$IFDEF DOOM}

//==============================================================================
//
// V_StatusBarStretch
//
//==============================================================================
class procedure TVideoRoutines.V_StatusBarStretch;
begin
  if not Assigned(TVideoData.renderer_status_bar) then
    I_Error('V_StatusBarStretch(): the status bar of the renderer is not configured (ComposeEngine was not called)');
  TVideoData.renderer_status_bar.StretchStatusBar;
end;

//==============================================================================
//
// V_StatusBarSkipsHidden
//
//==============================================================================
class function TVideoRoutines.V_StatusBarSkipsHidden: Boolean;
begin
  if not Assigned(TVideoData.renderer_status_bar) then
    I_Error('V_StatusBarSkipsHidden(): the status bar of the renderer is not configured (ComposeEngine was not called)');
  Result := TVideoData.renderer_status_bar.SkipsHiddenStatusBar;
end;

//==============================================================================
//
// V_StatusBarStretchGl
//
//==============================================================================
class procedure TVideoRoutines.V_StatusBarStretchGl;
var
  LX, LY: integer;
  LPct: integer;
  LBufl, LPl: PLongWordArray;
  LStart, LStop: integer;
  LL: integer;
  LW, LH: integer;
begin
  if not TVideoRoutines.statusbarstretch then
    exit;

  if TStatusLibRoutines.wide_stbar <> 320 then
    exit;

  LW := V_GetScreenWidth(SCN_FG);
  LH := V_GetScreenHeight(SCN_FG);

  LPct := TVideoStretch.WidePercentage(LW, LH);

  if (LPct <= 0) or (LPct >= 100) or (TRendererMain.screenblocks > 10) then
  //   if not (amstate = am_only) then
       exit;

  LL := ((LPct div 2) * 320) div 100;
  LStart := LL * LW div 320;
  LStop := LW - LStart;

  LBufl := TDelphiRoutines.mallocz(LW * SizeOf(Cardinal));

  for LX := V_PreserveY(ST_Y) to TGameDefState.SCREENHEIGHT - 1 do
  begin
    LPl := @TVideoDataRoutines.screen32[LX * LW];
    for LY := 0 to LStart - 1 do
      LBufl[LY] := $FF000000;
    TVideoStretch.StretchRow32Opaque(PVideoLongWordRow(LPl), PVideoLongWordRow(LBufl), LW, LStart, LStop);
    for LY := LStop + 1 to LW - 1 do
      LBufl[LY] := $FF000000;
    TDelphiRoutines.memcpy(LPl, LBufl, LW * SizeOf(Cardinal));
  end;

  TDelphiRoutines.memfree(Pointer(LBufl), LW * SizeOf(Cardinal));

  if TAutomapRoutines.amstate <> am_only then
  begin
    V_CopyRect(0, 0, SCN_ST2, LL, ST_HEIGHT, 0, ST_Y, SCN_FG, true);
    V_CopyRect(320 - LL, 0, SCN_ST2, LL, ST_HEIGHT, 320 - LL, ST_Y, SCN_FG, true);
  end;
end;

//==============================================================================
//
// V_StatusBarStretchSoftware
//
//==============================================================================
class procedure TVideoRoutines.V_StatusBarStretchSoftware;
var
  LX: integer;
  LPct: integer;
  LBufb, LPb: PByteArray;
  LBufl, LPl: PLongWordArray;
  LStart, LStop: integer;
  LL: integer;
begin
  if not TVideoRoutines.statusbarstretch then
    exit;

  if TStatusLibRoutines.wide_stbar <> 320 then
    exit;

  LPct := TVideoStretch.WidePercentage(TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);

  if (LPct <= 0) or (LPct >= 100) or (TRendererMain.screenblocks > 10) then
  //   if not (amstate = am_only) then
       exit;

  TRendererDraw.R_FillBackStatusbar;

  LL := ((LPct div 2) * 320) div 100;
  LStart := LL * TGameDefState.SCREENWIDTH div 320;
  LStop := TGameDefState.SCREENWIDTH - LStart;

  if TRendererHires.videomode = vm32bit then
  begin
    LBufl := TDelphiRoutines.mallocz(TGameDefState.SCREENWIDTH * SizeOf(Cardinal));

    for LX := V_PreserveY(ST_Y) to TGameDefState.SCREENHEIGHT - 1 do
    begin
      LPl := @TVideoDataRoutines.screen32[LX * TGameDefState.SCREENWIDTH];
      TVideoStretch.StretchRow32(PVideoLongWordRow(LPl), PVideoLongWordRow(LBufl), TGameDefState.SCREENWIDTH, LStart, LStop);
      TDelphiRoutines.memcpy(LPl, LBufl, TGameDefState.SCREENWIDTH * SizeOf(Cardinal));
    end;

    TDelphiRoutines.memfree(Pointer(LBufl), TGameDefState.SCREENWIDTH * SizeOf(Cardinal));
  end
  else
  begin
    LBufb := TDelphiRoutines.mallocz(TGameDefState.SCREENWIDTH * SizeOf(byte));

    for LX := 0 to LStart - 1 do
      LBufb[LX] := TRendererData.aprox_black;
    for LX := LStop + 1 to TGameDefState.SCREENWIDTH - 1 do
      LBufb[LX] := TRendererData.aprox_black;

    for LX := V_PreserveY(ST_Y) to TGameDefState.SCREENHEIGHT - 1 do
    begin
      LPb := @TVideoDataRoutines.screens[SCN_FG][LX * TGameDefState.SCREENWIDTH];
      TVideoStretch.StretchRow8(PVideoByteRow(LPb), PVideoByteRow(LBufb), TGameDefState.SCREENWIDTH, LStart, LStop);
      TDelphiRoutines.memcpy(LPb, LBufb, TGameDefState.SCREENWIDTH * SizeOf(byte));
    end;

    TDelphiRoutines.memfree(Pointer(LBufb), TGameDefState.SCREENWIDTH * SizeOf(byte));
  end;

  if TAutomapRoutines.amstate <> am_only then
  begin
    V_CopyRect(0, 0, SCN_ST2, LL, ST_HEIGHT, 0, ST_Y, SCN_FG, true);
    V_CopyRect(320 - LL, 0, SCN_ST2, LL, ST_HEIGHT, 320 - LL, ST_Y, SCN_FG, true);
  end;
end;
{$ENDIF}

end.

