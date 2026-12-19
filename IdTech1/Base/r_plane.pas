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
//  Refresh, visplane stuff (floor, ceilings).
//  Here is a core component: drawing the floors and ceilings,
//   while maintaining a per column clipping list only.
//  Moreover, the sky areas have to be determined.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_plane;

interface

uses
  d_delphi,
  doomdef,
  m_fixed,
  tables,
  r_data,
  r_defs,
  r_visplanes;  // JVAL: 3d Floors

{$IFNDEF OPENGL}
type
  mapplanefunc_t = procedure(const y: integer; const x1, x2: integer);

  /// <summary>
  ///   R_MapPlane and R_MapPlaneAngle (JVAL: 20200221 - Texture angle) as static methods with the text and the names of
  ///   the old procedures. They stay in this unit: in another one the registers they read are compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererPlaneMappers = class sealed
  public
    /// <summary>
    ///   Maps one horizontal span of a flat (row Y, columns X1 to X2) in the software renderer: computes steps and
    ///   start fractions from the view (cached per row), picks the colormap or 32 bit light level from the distance,
    ///   sets the ds_* registers and calls the span drawer, then writes the depth and Z buffers when active.
    /// </summary>
    class procedure R_MapPlane(const y: integer; const x1, x2: integer); static;
    /// <summary>
    ///   Variant of R_MapPlane for planes with a texture angle (JVAL 20200221): the steps and start fractions are
    ///   computed with the rotated view sine and cosine of the plane, then lighting, the span drawer and the depth
    ///   and Z buffers are handled as in R_MapPlane.
    /// </summary>
    class procedure R_MapPlaneAngle(const y: integer; const x1, x2: integer); static;
  end;

{$ENDIF}

//==============================================================================
//
{$IFDEF HEXEN}

//==============================================================================
//
{$ENDIF}

//
// opening
//

// JVAL: 3d Floors -> moved to interface
// Here comes the obnoxious "visplane".
const
// JVAL - Note about visplanes:
//   Top and Bottom arrays (of visplane_t struct) are now
//   allocated dynamically (using zone memory)
//   Use -zone cmdline param to specify more zone memory allocation
//   if out of memory.
//   See also R_NewVisPlane()
// Now maximum visplanes are 64K (originally 128)
  MAXVISPLANES = $10000;

{$IF DEFINED(HERETIC)}
{$IFNDEF OPENGL}
// JVAL: Slopes - Move to interface

{$ENDIF}
{$ELSEIF DEFINED(HEXEN)}
// JVAL: Slopes - Move to interface

{$ELSE}
{$IFNDEF OPENGL}
// JVAL: Slopes - Move to interface

{$ENDIF}
{$ENDIF}

{$IFDEF DOOM}
const
  PL_SKYFLAT = $80000000;

{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererPlane = class sealed
  public
    class var
{$IFNDEF OPENGL}
      //
      // Clip values are the solid pixel bounding the range.
      //  floorclip starts out SCREENHEIGHT
      //  ceilingclip starts out -1
      //
      floorclip: packed array[0..MAXWIDTH - 1] of smallint;
      ceilingclip: packed array[0..MAXWIDTH - 1] of smallint;
{$ENDIF}
      floorplane: Pvisplane_t;
      ceilingplane: Pvisplane_t;
{$IFNDEF OPENGL}
      openings: PSmallIntArray;
      lastopening: integer;
      yslope: array[0..MAXHEIGHT - 1] of fixed_t;
      slyslope: array[0..MAXHEIGHT - 1] of fixed_t; // JVAL: 20200430 - For slope lightmap
      distscale: array[0..MAXWIDTH - 1] of fixed_t;
{$ENDIF}
      visplanes: array[0..MAXVISPLANES - 1] of visplane_t;
      lastvisplane: integer;
{$IF DEFINED(HERETIC)}
{$IFNDEF OPENGL}
      //
      // texture mapping
      //
      planezlight: PBytePArray;
      planeheight: fixed_t;
      planeheightz: fixed_t;
      // Speed up check
      checkfake3dspanpresent: Boolean;
{$ENDIF}
{$ENDIF}
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
      // JVAL: for scrolling textures
      ds_xoffset: fixed_t;    // JVAL SOS
      ds_yoffset: fixed_t;
{$ENDIF}
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
{$IFNDEF OPENGL}
      //
      // texture mapping
      //
      planezlight: PBytePArray;
      planeheight: fixed_t;
      planeheightz: fixed_t;
      // Speed up check
      checkfake3dspanpresent: Boolean;
{$ENDIF}
{$ENDIF}
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
{$ELSE}
{$IFNDEF OPENGL}
      xoffs, yoffs: fixed_t;
      //
      // texture mapping
      //
      planezlight: PBytePArray;
      planeheight: fixed_t;
      planeheightz: fixed_t;
      // Speed up check
      checkfake3dspanpresent: Boolean;
{$ENDIF}
{$ENDIF}
  public
    //==============================================================================
    //
    // R_InitPlanes
    //
    //==============================================================================
    /// <summary>
    ///   Called once at renderer startup; intentionally empty.
    /// </summary>
    class procedure R_InitPlanes; static;
    //==============================================================================
    //
    // R_ClearPlanes
    //
    //==============================================================================
    /// <summary>
    ///   Called at the start of each frame: resets the floor and ceiling clip arrays to the view bounds, empties the
    ///   visplane hash and counters (including 3D floor and slope visplanes), reallocates the openings buffer for the
    ///   screen size and clears the cached plane heights. OpenGL builds only reset the visplane hash and count.
    /// </summary>
    class procedure R_ClearPlanes; static;
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_MakeSpans
    //
    //==============================================================================
    /// <summary>
    ///   Called for each screen column X while a visplane is drawn, with the top and bottom rows of the previous
    ///   column (T1, B1) and of this one (T2, B2). Spans that ended are drawn by calling FUNC(row, start, x - 1) and
    ///   rows that begin a new span record their start column.
    /// </summary>
    class procedure R_MakeSpans(x, t1, b1, t2, b2: integer; const func: mapplanefunc_t); static;
    //==============================================================================
    //
    // R_DrawPlanes
    //
    //==============================================================================
    /// <summary>
    ///   Draws all the visplanes of the frame after the walls, in the software renderer. Sloped planes go to
    ///   R_DoDrawSlope and the others to R_DoDrawPlane; first it decides whether the fake 3D span check applies (z
    ///   axis shift).
    /// </summary>
    class procedure R_DrawPlanes; static;
    //==============================================================================
    //
    // R_DoDrawPlane
    //
    //==============================================================================
    /// <summary>
    ///   Draws one visplane PL. Sky planes are drawn column by column with the sky column function (the sky texture
    ///   chosen per game and per sector), other planes set up the plane height, light table and flat source (with
    ///   scrolling and ripple variants) and then walk the columns, calling R_MakeSpans with R_MapPlane or
    ///   R_MapPlaneAngle.
    /// </summary>
    class procedure R_DoDrawPlane(const pl: Pvisplane_t); static;
{$ENDIF}
{$IFDEF HEXEN}
    // R_CalcPlaneOffsets
    //
    //==============================================================================
    /// <summary>
    ///   Hexen only: sets ds_xoffset and ds_yoffset of the plane from its special number, scrolling the flat with the
    ///   level time for the Scroll_* specials (201 to 206 and the diagonal ones) when flat scrolling is enabled.
    /// </summary>
    class procedure R_CalcPlaneOffsets(const pl: Pvisplane_t); static;
{$ENDIF}
    // R_FindPlane
    //
    //==============================================================================
    /// <summary>
    ///   Returns the visplane that matches the given height, picture, light, offsets or special, flags, texture angle
    ///   and slope id, searching the hash first and then all planes; if none matches a new visplane is created and
    ///   filled with these values. All sky planes are merged by normalizing their parameters; stops with an I_Error
    ///   when MAXVISPLANES is reached.
    /// </summary>
    class function R_FindPlane(height: fixed_t; picnum: integer; lightlevel: integer;
{$IF DEFINED(HERETIC)}
      flags: Cardinal; const floor_or_ceiling: boolean;
{$ELSEIF DEFINED(HEXEN)}
      special: integer; flags: Cardinal; const floor_or_ceiling: boolean;
{$ELSE}
      xoffs, yoffs: fixed_t; flags: Cardinal; const floor_or_ceiling: boolean;
{$ENDIF}
      angle: angle_t; anglex, angley: fixed_t;
{$IFNDEF OPENGL}slope: Pvisslope_t;
{$ENDIF} slopeSID: integer = -1): Pvisplane_t; static;
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_DupPlane
    //
    //==============================================================================
    /// <summary>
    ///   Creates a new visplane that copies all the attributes of PL (height, picture, light, offsets, flags, slope,
    ///   angle) and covers columns START to STOP, registering it in the hash; used when a plane must be split because
    ///   its columns overlap.
    /// </summary>
    class function R_DupPlane(pl: Pvisplane_t; start: integer; stop: integer): Pvisplane_t; static;
    //==============================================================================
    //
    // R_CheckPlane
    //
    //==============================================================================
    /// <summary>
    ///   Checks whether visplane PL can be extended to columns START to STOP: if the columns already used in the
    ///   overlap are free (iVISEND) the plane limits are widened and PL is returned, otherwise a duplicate for the
    ///   new range is made with R_DupPlane.
    /// </summary>
    class function R_CheckPlane(pl: Pvisplane_t; start: integer; stop: integer): Pvisplane_t; static;
{$ENDIF}
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_InitializeVisplanes
    //
    //==============================================================================
    /// <summary>
    ///   Resets the top (to iVISEND) and bottom (to 0) column arrays of every visplane used in the frame; software
    ///   renderer only.
    /// </summary>
    class procedure R_InitializeVisplanes; static;
    //==============================================================================
    //
    // R_ClearVisPlanes
    //
    //==============================================================================
    /// <summary>
    ///   Frees from the zone the top and bottom arrays of all the visplanes allocated so far and sets maxvisplane to
    ///   -1; software renderer only.
    /// </summary>
    class procedure R_ClearVisPlanes; static;
{$ENDIF}
  end;

implementation

uses
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.X87Double,
  DelphiDoom.Renderer.X87,
{$ENDIF}
  DelphiDoom.Renderer.LightIndex,
{$IFDEF HEXEN}
  doomstat,
  d_player,
{$ENDIF}
  i_system,
{$IFDEF HEXEN}
  p_tick,
{$ENDIF}
  r_sky,
  r_main,
{$IFDEF HEXEN}
  r_things,
{$ENDIF}
  r_draw,
{$IFDEF DOOM}
{$IFDEF DEBUG}
  r_debug,
{$ENDIF}
{$ENDIF}
{$IFNDEF OPENGL}
{$IF DEFINED(DOOM)}
  p_setup,
  r_batchsky,
{$ELSEIF DEFINED(HEXEN)}
{$ELSE}
  r_batchsky,
{$ENDIF}
  r_ripple,
  r_span,
  r_span32,
  r_column,
  r_hires,
  r_cache_walls,
  r_fake3d,
  r_depthbuffer,
  r_3dfloors, // JVAL: 3d Floors
  r_slopes, // JVAL: Slopes
  r_patch,
  r_zbuffer,
{$ENDIF}
{$IFDEF HEXEN}
  z_zone,
  w_wad;
{$ELSE}
  z_zone;
{$ENDIF}

//
// spanstart holds the start of a plane span
// initialized to 0 at start
//

const
  VISPLANEHASHSIZE = MAXVISPLANES;
  VISPLANEHASHOVER = 16;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererPlaneLocal = class sealed
  public
    class var
{$IFNDEF OPENGL}
      spanstart: array[0..MAXHEIGHT - 1] of integer;
      cachedheight: array[0..MAXHEIGHT - 1] of fixed_t;
      cacheddistance: array[0..MAXHEIGHT -1] of fixed_t;
      cachedxstep: array[0..MAXHEIGHT - 1] of fixed_t;
      cachedystep: array[0..MAXHEIGHT - 1] of fixed_t;
{$IFDEF HEXEN}
      // Static buffer for double sky
      tempsource: array[0..MAXTEXTUREHEIGHT] of Cardinal;
{$ENDIF}
{$ENDIF}
      // JVAL: Visplane hash
      visplanehash: array[0..VISPLANEHASHSIZE + VISPLANEHASHOVER - 1] of Cardinal;
  public
    class function R_NewVisPlane: Pvisplane_t; static;
    class function R_VisplaneHash(height: fixed_t; picnum: integer; lightlevel: integer;
{$IF DEFINED(HERETIC)}
      angle: angle_t; anglex, angley: fixed_t;
{$ELSEIF DEFINED(HEXEN)}
      special: integer; angle: angle_t; anglex, angley: fixed_t;
{$ELSE}
      xoffs, yoffs: fixed_t; angle: angle_t; anglex, angley: fixed_t;
{$ENDIF}
      flags: Cardinal; slopeSID: integer): Cardinal; static;
  end;

//==============================================================================
//
// R_InitPlanes
// Only at game startup.
//
//==============================================================================
class procedure TRendererPlane.R_InitPlanes;
begin
  // Doh!
end;

//
// R_MapPlane
//
// Uses global vars:
//  planeheight
//  ds_source
{$IFDEF STRIFE}
//  basexscale
//  baseyscale
{$ENDIF}
//  viewx
//  viewy
//
// BASIC PRIMITIVE
//
{$IFNDEF OPENGL}

//==============================================================================
//
// R_MapPlane
//
//==============================================================================
class procedure TRendererPlaneMappers.R_MapPlane(const y: integer; const x1, x2: integer);
var
  distance: fixed_t;
  index: Cardinal;
  ncolornum: integer;
  slope: double;
begin
  if x2 - x1 < 0 then
    exit;

  if y >= TRendererDraw.viewheight then
    exit;

  if y = TRendererMain.centery then
    exit;

  if TRendererPlane.checkfake3dspanpresent then
    if not TRendererFake3D.fake3dspanpresent[y] then
      Exit;

  if TRendererPlane.planeheight <> TRendererPlaneLocal.cachedheight[y] then
  begin
    TRendererPlaneLocal.cachedheight[y] := TRendererPlane.planeheight;
    TRendererPlaneLocal.cacheddistance[y] := TEngineFixedRoutines.FixedMul(TRendererPlane.planeheight, TRendererPlane.yslope[y]);
    distance := TRendererPlaneLocal.cacheddistance[y];
{$IFDEF CPUX86}
    slope := (TRendererPlane.planeheight / abs(TRendererMain.centery - y)) * TRendererMain.planerelativeaspect;
    TRendererSpanRegisters.ds_xstep := round(TRendererMain.dviewsin * slope);
    TRendererSpanRegisters.ds_ystep := round(TRendererMain.dviewcos * slope);
{$ELSE}
    // the same numbers as the 32 bit FPU (issue #40)
    TRendererX87.PlaneSteps(TRendererPlane.planeheight, abs(TRendererMain.centery - y), TRendererMain.planerelativeaspect, TRendererMain.dviewsin, TRendererMain.dviewcos,
      TRendererSpanRegisters.ds_xstep, TRendererSpanRegisters.ds_ystep);
{$ENDIF}

    TRendererPlaneLocal.cachedxstep[y] := TRendererSpanRegisters.ds_xstep;
    TRendererPlaneLocal.cachedystep[y] := TRendererSpanRegisters.ds_ystep;
  end
  else
  begin
    distance := TRendererPlaneLocal.cacheddistance[y];
    TRendererSpanRegisters.ds_xstep := TRendererPlaneLocal.cachedxstep[y];
    TRendererSpanRegisters.ds_ystep := TRendererPlaneLocal.cachedystep[y];
  end;

{$IF DEFINED(HERETIC)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererMain.viewx + TEngineFixedRoutines.FixedMul(TRendererMain.viewcos, distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererMain.viewy - TEngineFixedRoutines.FixedMul(TRendererMain.viewsin, distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSEIF DEFINED(HEXEN)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererMain.viewx + TEngineFixedRoutines.FixedMul(TRendererMain.viewcos, distance) + TRendererPlane.ds_xoffset + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererMain.viewy - TEngineFixedRoutines.FixedMul(TRendererMain.viewsin, distance) + TRendererPlane.ds_yoffset + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSE}
  TRendererSpanRegisters.ds_xfrac :=  TRendererMain.viewx + TRendererPlane.xoffs + TEngineFixedRoutines.FixedMul(TRendererMain.viewcos, distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererMain.viewy + TRendererPlane.yoffs - TEngineFixedRoutines.FixedMul(TRendererMain.viewsin, distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ENDIF}

  if TRendererMain.fixedcolormap <> nil then
  begin
    TRendererSpanDrawers.ds_colormap := TRendererMain.fixedcolormap;
    if TRendererHires.videomode = vm32bit then
    begin
      if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
        TRendererSpan32Drawers.ds_lightlevel := -1  // Negative value -> Use colormaps
      else
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
    end;
  end
  else
  begin
    index := TDelphiRoutines._SHR(distance, LIGHTZSHIFT);

    if index >= MAXLIGHTZ then
      index := MAXLIGHTZ - 1;

    TRendererSpanDrawers.ds_colormap := TRendererPlane.planezlight[index];
    if TRendererHires.videomode = vm32bit then
    begin
      if not TRendererMain.forcecolormaps then
      begin
         ncolornum := TRendererLightIndex.Clamp(TDelphiRoutines._SHR(distance, HLL_ZDISTANCESHIFT), HLL_MAXLIGHTZ);
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.zlightlevels[TRendererSpan32Drawers.ds_llzindex, ncolornum];
      end
      else
      begin
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
      end;
    end;
  end;

  TRendererSpanDrawers.ds_y := y;
  TRendererSpanDrawers.ds_x1 := x1;
  TRendererSpanDrawers.ds_x2 := x2;

  // high or low detail
  TRendererMain.spanfunc();

  // JVAL: 3d Floors
  if TRendererDepthBuffer.depthbufferactive then
  begin
{$IFDEF CPUX86}
    TRendererDepthBuffer.db_distance := Round(FRACUNIT / (TRendererPlane.planeheight / abs(TRendererMain.centery - y)) * FRACUNIT);
{$ELSE}
    TRendererDepthBuffer.db_distance := TX87Double.RoundScaledInverse(FRACUNIT, TRendererPlane.planeheight, abs(TRendererMain.centery - y));
{$ENDIF}
    TRendererDepthBuffer.spandepthbufferproc();
  end;

  // JVAL: version 205
  if TRendererZBuffer.zbufferactive then
    TRendererZBuffer.R_DrawSpanToZBuffer;
end;

//==============================================================================
// R_MapPlaneAngle
//
// JVAL: 20200221 - Texture angle
//
//==============================================================================
class procedure TRendererPlaneMappers.R_MapPlaneAngle(const y: integer; const x1, x2: integer);
var
  distance: fixed_t;
  index: Cardinal;
  ncolornum: integer;
  slope: double;
  dy: float; // JVAL: from E.E.
  pviewsin, pviewcos: float;
begin
  if x2 - x1 < 0 then
    exit;

  if y >= TRendererDraw.viewheight then
    exit;

  if y = TRendererMain.centery then
    exit;

  if TRendererPlane.checkfake3dspanpresent then
    if not TRendererFake3D.fake3dspanpresent[y] then
      Exit;

  distance := TEngineFixedRoutines.FixedMul(TRendererPlane.planeheight, TRendererPlane.yslope[y]);

  if y < TRendererMain.centery then
    dy := TRendererMain.centery - y
  else
    dy := y - TRendererMain.centery;

{$IFDEF CPUX86}
  slope := (TRendererPlane.planeheight / dy) * TRendererMain.planerelativeaspect;

  pviewsin := TRendererSpanDrawers.ds_viewsine;
  pviewcos := TRendererSpanDrawers.ds_viewcosine;

  TRendererSpanRegisters.ds_xstep := round(pviewsin * slope);
  TRendererSpanRegisters.ds_ystep := round(pviewcos * slope);

{$IF DEFINED(HERETIC)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + round(pviewcos * distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy - round(pviewsin * distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSEIF DEFINED(HEXEN)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + round(pviewcos * distance) + TRendererPlane.ds_xoffset + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy - round(pviewsin * distance) + TRendererPlane.ds_yoffset + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSE}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + TRendererPlane.xoffs + round(pviewcos * distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy + TRendererPlane.yoffs - round(pviewsin * distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ENDIF}
{$ELSE}
  // the same numbers as the 32 bit FPU (issue #40); dy is a whole number of rows
  pviewsin := TRendererSpanDrawers.ds_viewsine;
  pviewcos := TRendererSpanDrawers.ds_viewcosine;
  TRendererX87.PlaneSteps(TRendererPlane.planeheight, abs(TRendererMain.centery - y), TRendererMain.planerelativeaspect, pviewsin, pviewcos,
    TRendererSpanRegisters.ds_xstep, TRendererSpanRegisters.ds_ystep);

{$IF DEFINED(HERETIC)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + TX87Double.RoundProduct(pviewcos, distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy - TX87Double.RoundProduct(pviewsin, distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSEIF DEFINED(HEXEN)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + TX87Double.RoundProduct(pviewcos, distance) + TRendererPlane.ds_xoffset + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy - TX87Double.RoundProduct(pviewsin, distance) + TRendererPlane.ds_yoffset + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSE}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + TRendererPlane.xoffs + TX87Double.RoundProduct(pviewcos, distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy + TRendererPlane.yoffs - TX87Double.RoundProduct(pviewsin, distance) + (x1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ENDIF}
{$ENDIF}

  if TRendererMain.fixedcolormap <> nil then
  begin
    TRendererSpanDrawers.ds_colormap := TRendererMain.fixedcolormap;
    if TRendererHires.videomode = vm32bit then
    begin
      if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
        TRendererSpan32Drawers.ds_lightlevel := -1  // Negative value -> Use colormaps
      else
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
    end;
  end
  else
  begin
    index := TDelphiRoutines._SHR(distance, LIGHTZSHIFT);

    if index >= MAXLIGHTZ then
      index := MAXLIGHTZ - 1;

    TRendererSpanDrawers.ds_colormap := TRendererPlane.planezlight[index];
    if TRendererHires.videomode = vm32bit then
    begin
      if not TRendererMain.forcecolormaps then
      begin
         ncolornum := TRendererLightIndex.Clamp(TDelphiRoutines._SHR(distance, HLL_ZDISTANCESHIFT), HLL_MAXLIGHTZ);
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.zlightlevels[TRendererSpan32Drawers.ds_llzindex, ncolornum];
      end
      else
      begin
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
      end;
    end;
  end;

  TRendererSpanDrawers.ds_y := y;
  TRendererSpanDrawers.ds_x1 := x1;
  TRendererSpanDrawers.ds_x2 := x2;

  // high or low detail
  TRendererMain.spanfunc();

  // JVAL: 3d Floors
  if TRendererDepthBuffer.depthbufferactive then
  begin
{$IFDEF CPUX86}
    TRendererDepthBuffer.db_distance := Round(FRACUNIT / (TRendererPlane.planeheight / abs(TRendererMain.centery - y)) * FRACUNIT);
{$ELSE}
    TRendererDepthBuffer.db_distance := TX87Double.RoundScaledInverse(FRACUNIT, TRendererPlane.planeheight, abs(TRendererMain.centery - y));
{$ENDIF}
    TRendererDepthBuffer.spandepthbufferproc();
  end;

  // JVAL: version 205
  if TRendererZBuffer.zbufferactive then
    TRendererZBuffer.R_DrawSpanToZBuffer;
end;
{$ENDIF}

//==============================================================================
//
// R_ClearPlanes
// At begining of frame.
//
//==============================================================================
class procedure TRendererPlane.R_ClearPlanes;
{$IFNDEF OPENGL}
type
  two_smallints_t = packed record
    sm1, sm2: SmallInt;
  end;
var
  vv: integer;
  ff, cc: two_smallints_t;
{$ENDIF}
begin
{$IFNDEF OPENGL}
  // opening / clipping determination
  ff.sm1 := TRendererDraw.viewheight;
  ff.sm2 := TRendererDraw.viewheight;
  cc.sm1 := -1;
  cc.sm2 := -1;
  vv := PInteger(@ff)^;
  TDelphiRoutines.FillDWord(@floorclip, TRendererDraw.viewwidth div 2, vv);
  vv := PInteger(@cc)^;
  TDelphiRoutines.FillDWord(@ceilingclip, TRendererDraw.viewwidth div 2, vv);

  if Odd(TRendererDraw.viewwidth) then // JVAL: This shouldn't happen
  begin
    floorclip[TRendererDraw.viewwidth - 1] := TRendererDraw.viewheight;
    ceilingclip[TRendererDraw.viewwidth - 1] := -1;
  end;

{$ENDIF}
  TDelphiRoutines.ZeroMemory(@TRendererPlaneLocal.visplanehash, SizeOf(TRendererPlaneLocal.visplanehash));

  lastvisplane := 0;
{$IFNDEF OPENGL}
  TRenderer3dFloors.lastvisplane3d := 0;  // JVAL: 3d Floors
  TRendererSlopes.lastvisslope := 0;    // JVAL: Slopes
  lastopening := 0;

  //https://www.doomworld.com/vb/source-ports/85967-reasonable-static-limit-for-maxopenings/
  openings := TZoneRoutines.Z_Realloc(openings, TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(smallint), PU_STATIC, nil);

  // texture calculation
  TDelphiRoutines.ZeroMemory(@TRendererPlaneLocal.cachedheight, SizeOf(TRendererPlaneLocal.cachedheight));
{$ENDIF}  // JVAL: 3d Floors
end;

//
// R_ClearVisPlanes
//
// JVAL
//   Free zone memory of visplanes
{$IFNDEF OPENGL}

//==============================================================================
//
// R_ClearVisPlanes
//
//==============================================================================
class procedure TRendererPlane.R_ClearVisPlanes;
var
  i: integer;
begin
  for i := 0 to TRendererData.maxvisplane do
  begin
    TZoneRoutines.Z_Free(visplanes[i].top);
    TZoneRoutines.Z_Free(visplanes[i].bottom);
  end;
  TRendererData.maxvisplane := -1;
end;
{$ENDIF}

//==============================================================================
//
// R_NewVisPlane
//
// JVAL
//   Create a new visplane
//   Uses zone memory to allocate top and bottom arrays
//
//==============================================================================
class function TRendererPlaneLocal.R_NewVisPlane: Pvisplane_t;
begin
  if TRendererPlane.lastvisplane > TRendererData.maxvisplane then
  begin
{$IFNDEF OPENGL}
    TRendererPlane.visplanes[TRendererPlane.lastvisplane].top := Pvisindex_tArray(
      TZoneRoutines.Z_Malloc((TGameDefState.SCREENWIDTH + 2) * SizeOf(visindex_t), PU_LEVEL, nil));
    TRendererPlane.visplanes[TRendererPlane.lastvisplane].bottom := Pvisindex_tArray(
      TZoneRoutines.Z_Malloc((TGameDefState.SCREENWIDTH + 2) * SizeOf(visindex_t), PU_LEVEL, nil));
    // Clear visplane
    TDelphiRoutines.memset(@TRendererPlane.visplanes[TRendererPlane.lastvisplane].top[-1], iVISEND, (2 + TGameDefState.SCREENWIDTH) * SizeOf(visindex_t));
    TDelphiRoutines.memset(@TRendererPlane.visplanes[TRendererPlane.lastvisplane].bottom[-1], 0, (2 + TGameDefState.SCREENWIDTH) * SizeOf(visindex_t));
{$ENDIF}
    TRendererData.maxvisplane := TRendererPlane.lastvisplane;
  end;

  result := @TRendererPlane.visplanes[TRendererPlane.lastvisplane];
{$IFDEF DOOM}
{$IFDEF DEBUG}
{$IFNDEF OPENGL}
  result.minx := 0;
  result.maxx := TRendererDraw.viewwidth - 1;
  TRendererDebug.R_DebugCheckVisPlane(result);
{$ENDIF}
{$ENDIF}

{$ENDIF}
  inc(TRendererPlane.lastvisplane);
end;

//==============================================================================
//
// R_VisplaneHash
//
//==============================================================================
class function TRendererPlaneLocal.R_VisplaneHash(height: fixed_t; picnum: integer; lightlevel: integer;
{$IF DEFINED(HERETIC)}
  angle: angle_t; anglex, angley: fixed_t;
{$ELSEIF DEFINED(HEXEN)}
  special: integer; angle: angle_t; anglex, angley: fixed_t;
{$ELSE}
  xoffs, yoffs: fixed_t; angle: angle_t; anglex, angley: fixed_t;
{$ENDIF}
  flags: Cardinal; slopeSID: integer): Cardinal;
begin
{$IF DEFINED(HERETIC)}
  result := (((Cardinal(flags) * 3 +
               Cardinal(lightlevel)) * 19 +
               Cardinal(height)) * 233 +
               Cardinal(picnum)) * 3 +
               Cardinal(height div FRACUNIT) +
               Cardinal(height and (FRACUNIT - 1));
{$ELSEIF DEFINED(HEXEN)}
  result := ((((Cardinal(flags) * 3 +
                Cardinal(special)) * 1296727 +
                Cardinal(lightlevel)) * 1 +
                Cardinal(height)) * 233 +
                Cardinal(picnum)) * 3 +
                Cardinal(height div FRACUNIT) +
                Cardinal(height and (FRACUNIT - 1));
{$ELSE}
  result := (((((Cardinal(flags) * 3 +
                 Cardinal(xoffs)) * 1296727 +
                 Cardinal(yoffs)) * 1297139 +
                 Cardinal(lightlevel)) * 1 +
                 Cardinal(height)) * 233 +
                 Cardinal(picnum)) * 3 +
                 Cardinal(height div FRACUNIT) +
                 Cardinal(height and (FRACUNIT - 1));
{$ENDIF}
  if slopeSID <> -1 then
    result := result + Cardinal(slopeSID + 1) * 7;  // JVAL: Slopes
  if angle <> 0 then
  begin
    result := result + angle; // JVAL: 20200221 - Texture angle
    result := result + Cardinal(anglex) shl 1 + Cardinal(angley) shl 2;
  end;
  result := result and (VISPLANEHASHSIZE - 1);
end;

//==============================================================================
//
// R_FindPlane
//
//==============================================================================
class function TRendererPlane.R_FindPlane(height: fixed_t; picnum: integer; lightlevel: integer;
{$IF DEFINED(HERETIC)}
  flags: Cardinal; const floor_or_ceiling: boolean;
{$ELSEIF DEFINED(HEXEN)}
  special: integer; flags: Cardinal; const floor_or_ceiling: boolean;
{$ELSE}
  xoffs, yoffs: fixed_t; flags: Cardinal; const floor_or_ceiling: boolean;
{$ENDIF}
  angle: angle_t; anglex, angley: fixed_t;
{$IFNDEF OPENGL}slope: Pvisslope_t;
{$ENDIF} slopeSID: integer = -1): Pvisplane_t;
var
  check: integer;
  hash: Cardinal;
  p: Cardinal;
begin
{$IF DEFINED(DOOM)}
  if (picnum = TRendererSky.skyflatnum) or (picnum and PL_SKYFLAT <> 0) then
{$ELSEIF DEFINED(HEXEN)}
  if special < 150 then
  begin // Don't let low specials affect search
    special := 0;
  end;

  if picnum = TRendererSky.skyflatnum then
{$ELSE}
  if picnum = TRendererSky.skyflatnum then
{$ENDIF}
  begin
    if floor_or_ceiling then
      height := 1  // all skies map together
    else
      height := 0; // all skies map together
    lightlevel := 0;
{$IF DEFINED(DOOM)}
    xoffs := 0;
    yoffs := 0;
    flags := flags and not SRF_SLOPED; // JVAL: Sloped surface do not have sky
{$ELSEIF DEFINED(STRIFE)}
    xoffs := 0;
    yoffs := 0;
    flags := flags and not SRF_SLOPED; // JVAL: Sloped surface do not have sky (why not ?) -> Just copy the sky code to R_DoDrawSlope from R_DoDrawPlane
{$ELSE}
    flags := flags and not SRF_SLOPED; // JVAL: Sloped surface do not have sky (why not ?) -> Just copy the sky code to R_DoDrawSlope from R_DoDrawPlane
{$ENDIF}
    slopeSID := -1; // JVAL: Slopes
    angle := 0; // JVAL: 20200221 - Texture angle
    anglex := 0; // JVAL: 20201230 - Texture angle
    angley := 0; // JVAL: 20201230 - Texture angle
  end;

{$IF DEFINED(HERETIC)}
  hash := TRendererPlaneLocal.R_VisplaneHash(height, picnum, lightlevel, angle, anglex, angley, flags, slopeSID);
{$ELSEIF DEFINED(HEXEN)}
  hash := TRendererPlaneLocal.R_VisplaneHash(height, picnum, lightlevel, special, angle, anglex, angley, flags, slopeSID);
{$ELSE}
  hash := TRendererPlaneLocal.R_VisplaneHash(height, picnum, lightlevel, xoffs, yoffs, angle, anglex, angley, flags, slopeSID);
{$ENDIF}
  check := hash;
  while check < hash + VISPLANEHASHOVER do
  begin
    p := TRendererPlaneLocal.visplanehash[check];
    if p = 0 then
    begin
      result := TRendererPlaneLocal.R_NewVisPlane;  // JVAL: 3d Floors

      result.height := height;
      result.picnum := picnum;
      result.lightlevel := lightlevel;
{$IFNDEF OPENGL}
      result.minx := TRendererDraw.viewwidth;
      result.maxx := -1;
{$ENDIF}
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
      result.special := special;
{$ELSE}
      result.xoffs := xoffs;
      result.yoffs := yoffs;
{$ENDIF}
      result.renderflags := flags;
      result.slopeSID := slopeSID;  // JVAL: Slopes
      result.angle := angle;    // JVAL: 20200221 - Texture angle
      result.anglex := anglex;  // JVAL: 20201229 - Texture angle rover
      result.angley := angley;  // JVAL: 20201229 - Texture angle rover
{$IFNDEF OPENGL}
      result.slope := slope;  // JVAL: Slopes
{$ENDIF}

      TRendererPlaneLocal.visplanehash[check] := lastvisplane;
      exit;
    end;
    Dec(p);
    // JVAL: should not happen
    if p >= lastvisplane then
      break;
    result := @visplanes[p];
    if (height = result.height) and
       (picnum = result.picnum) and
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
       (special = result.special) and
{$ELSE}
       (xoffs = result.xoffs) and
       (yoffs = result.yoffs) and
{$ENDIF}
       (lightlevel = result.lightlevel) and
       (slopeSID = result.slopeSID) and // JVAL: Slopes
       (angle = result.angle) and // JVAL: 20200225 - Texture angle
       (anglex = result.anglex) and // JVAL: 20201229 - Texture angle rover
       (angley = result.angley) and // JVAL: 20201229 - Texture angle rover
       (flags = result.renderflags) then
      exit;
    Inc(check);
  end;

  check := 0;
  result := @visplanes[0];
  while check < lastvisplane do
  begin
    if (height = result.height) and
       (picnum = result.picnum) and
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
       (special = result.special) and
{$ELSE}
       (xoffs = result.xoffs) and
       (yoffs = result.yoffs) and
{$ENDIF}
       (lightlevel = result.lightlevel) and
       (slopeSID = result.slopeSID) and // JVAL: Slopes
       (angle = result.angle) and // JVAL: 20200221 - Texture angle
       (anglex = result.anglex) and // JVAL: 20201229 - Texture angle rover
       (angley = result.angley) and // JVAL: 20201229 - Texture angle rover
       (flags = result.renderflags) then
      break;
    inc(check);
    inc(result);
  end;

  if check < lastvisplane then
  begin
    exit;
  end;

  if lastvisplane = MAXVISPLANES then
    I_Error('R_FindPlane(): no more visplanes');

  TRendererPlaneLocal.R_NewVisPlane;

  result.height := height;
  result.picnum := picnum;
  result.lightlevel := lightlevel;
{$IFNDEF OPENGL}
  result.minx := TRendererDraw.viewwidth;
  result.maxx := -1;
{$ENDIF}
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
  result.special := special;
{$ELSE}
  result.xoffs := xoffs;
  result.yoffs := yoffs;
{$ENDIF}
  result.renderflags := flags;
  result.slopeSID := slopeSID;  // JVAL: Slopes
  result.angle := angle;  // JVAL: 20200221 - Texture angle
  result.anglex := anglex;  // JVAL: 20201229 - Texture angle rover
  result.angley := angley;  // JVAL: 20201229 - Texture angle rover
{$IFNDEF OPENGL}
  result.slope := slope;  // JVAL: Slopes
{$ENDIF}

  check := hash;
  while check < hash + VISPLANEHASHOVER do
  begin
    if TRendererPlaneLocal.visplanehash[check] = 0 then
    begin
      TRendererPlaneLocal.visplanehash[check] := lastvisplane;
      Break;
    end;
    Inc(check);
  end;

end;

{$IFNDEF OPENGL}

//==============================================================================
//
// R_DupPlane
//
//==============================================================================
class function TRendererPlane.R_DupPlane(pl: Pvisplane_t; start: integer; stop: integer): Pvisplane_t;
var
  pll: Pvisplane_t;
begin
  // make a new visplane
  if lastvisplane = MAXVISPLANES then
    I_Error('R_CheckPlane(): no more visplanes');

  pll := @visplanes[lastvisplane];
  pll.height := pl.height;
  pll.picnum := pl.picnum;
  pll.lightlevel := pl.lightlevel;
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
  pll.special := pl.special;
{$ELSE}
  pll.xoffs := pl.xoffs;
  pll.yoffs := pl.yoffs;
{$ENDIF}
  pll.renderflags := pl.renderflags;
  pll.slopeSID := pl.slopeSID;  // JVAL: Slopes
  pll.angle := pl.angle; // JVAL: 20200221 - Texture angle
  pll.anglex := pl.anglex; // JVAL: 20201229 - Texture angle rover
  pll.angley := pl.angley; // JVAL: 20201229 - Texture angle rover
{$IFNDEF OPENGL}
  pll.slope := pl.slope;        // JVAL: Slopes
{$ENDIF}

  pl := pll;

  TRendererPlaneLocal.R_NewVisPlane;
  TRendererPlaneLocal.visplanehash[TRendererPlaneLocal.R_VisplaneHash(pl.height, pl.picnum, pl.lightlevel,
{$IF DEFINED(HERETIC)}
    pl.angle, pl.anglex, pl.angley, pl.renderflags, pl.slopeSID)] := lastvisplane;
{$ELSEIF DEFINED(HEXEN)}
    pl.special, pl.angle, pl.anglex, pl.angley, pl.renderflags, pl.slopeSID)] := lastvisplane;
{$ELSE}
    pl.xoffs, pl.yoffs, pl.angle, pl.anglex, pl.angley, pl.renderflags, pl.slopeSID)] := lastvisplane;
{$ENDIF}

  pl.minx := start;
  pl.maxx := stop;

  result := pl;
end;

//==============================================================================
//
// R_CheckPlane
//
//==============================================================================
class function TRendererPlane.R_CheckPlane(pl: Pvisplane_t; start: integer; stop: integer): Pvisplane_t;
var
  intrl: integer;
  intrh: integer;
  unionl: integer;
  unionh: integer;
  x: integer;
  pi: PInteger;
begin
  if start < pl.minx then
  begin
    intrl := pl.minx;
    unionl := start;
  end
  else
  begin
    unionl := pl.minx;
    intrl := start;
  end;

  if stop > pl.maxx then
  begin
    intrh := pl.maxx;
    unionh := stop;
  end
  else
  begin
    unionh := pl.maxx;
    intrh := stop;
  end;

  x := intrl;
  pi := @pl.top[x];
  while x < intrh do
  begin
    if pi^ = iVISEND then
      inc(x, 2)
    else
      break;
    inc(pi);
  end;

  while x <= intrh do
  begin
    if pl.top[x] <> VISEND then
      break
    else
      inc(x);
  end;

  if x > intrh then
  begin
    pl.minx := unionl;
    pl.maxx := unionh;

    // use the same one
    result := pl;
    exit;
  end;

  result := R_DupPlane(pl, start, stop);
end;
{$ENDIF}

//
// R_MakeSpans
//
{$IFNDEF OPENGL}

//==============================================================================
//
// R_MakeSpans
//
//==============================================================================
class procedure TRendererPlane.R_MakeSpans(x, t1, b1, t2, b2: integer; const func: mapplanefunc_t);
var
  x1: integer;
begin
  x1 := x - 1;
  if t1 < 0 then
    t1 := 0;
  while (t1 < t2) and (t1 <= b1) do
  begin
  // JVAL 9/7/05
    if t1 < TRendererDraw.viewheight then
      func(t1, TRendererPlaneLocal.spanstart[t1], x1)
    else
      Break;
    inc(t1);
  end;
  while (b1 > b2) and (b1 >= t1) do
  begin
  // JVAL 9/7/05
    if Cardinal(b1) < Cardinal(TRendererDraw.viewheight) then
      func(b1, TRendererPlaneLocal.spanstart[b1], x1)
    else
      Break;
    dec(b1);
  end;

  if t2 < 0 then
    t2 := 0;
  while (t2 < t1) and (t2 <= b2) do
  begin
  // JVAL 9/7/05
    if t2 < TRendererDraw.viewheight then
      TRendererPlaneLocal.spanstart[t2] := x
    else
      Break;
    inc(t2);
  end;
  while (b2 > b1) and (b2 >= t2) do
  begin
  // JVAL 9/7/05
    if Cardinal(b2) < Cardinal(TRendererDraw.viewheight) then
      TRendererPlaneLocal.spanstart[b2] := x
    else
      Break;
    dec(b2);
  end;
end;
{$ENDIF}

{$IFDEF HEXEN}
//==============================================================================
//
// R_CalcPlaneOffsets
//
//==============================================================================
class procedure TRendererPlane.R_CalcPlaneOffsets(const pl: Pvisplane_t);
var
  scrollOffset: integer;
begin
  if TRendererData.enableflatscrolling then
  begin
    // Handle scrolling flats
    case pl.special of
      201, 202, 203: // Scroll_North_xxx
        begin
          scrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := 0;
          ds_yoffset := ((scrollOffset * TDelphiRoutines._SHL(1, pl.special - 201)) and 63) * FRACUNIT;
        end;
      204, 205, 206: // Scroll_East_xxx
        begin
          scrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := (((63 - scrollOffset) * TDelphiRoutines._SHL(1, pl.special - 204)) and 63) * FRACUNIT;
          ds_yoffset := 0;
        end;
      207, 208, 209: // Scroll_South_xxx
        begin
          scrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := 0;
          ds_yoffset := (((63 - scrollOffset) * TDelphiRoutines._SHL(1, pl.special - 207)) and 63) * FRACUNIT;
        end;
      210, 211, 212: // Scroll_West_xxx
        begin
          scrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := ((scrollOffset * TDelphiRoutines._SHL(1, pl.special - 210)) and 63) * FRACUNIT;
          ds_yoffset := 0;
        end;
      213, 214, 215: // Scroll_NorthWest_xxx
        begin
          scrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := ((scrollOffset * TDelphiRoutines._SHL(1, pl.special - 213)) and 63) * FRACUNIT;
          ds_yoffset := ds_xoffset;
        end;
      216, 217, 218: // Scroll_NorthEast_xxx
        begin
          scrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := (((63 - scrollOffset) * TDelphiRoutines._SHL(1, pl.special - 216)) and 63) * FRACUNIT;
          ds_yoffset := ((scrollOffset * TDelphiRoutines._SHL(1, pl.special - 216)) and 63) * FRACUNIT;
        end;
      219, 220, 221: // Scroll_SouthEast_xxx
        begin
          scrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := (((63 - scrollOffset) * TDelphiRoutines._SHL(1, pl.special - 219)) and 63) * FRACUNIT;
          ds_yoffset := ds_xoffset;
        end;
      222, 223, 224: // Scroll_SouthWest_xxx
        begin
          scrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := ((scrollOffset * TDelphiRoutines._SHL(1, pl.special - 222)) and 63) * FRACUNIT;
          ds_yoffset := (((63 - scrollOffset) * TDelphiRoutines._SHL(1, pl.special - 222)) and 63) * FRACUNIT;
        end;
      else
        begin
          ds_xoffset := 0;
          ds_yoffset := 0;
        end;
    end;
  end
  else
  begin
    ds_xoffset := 0;
    ds_yoffset := 0;
  end;
{$IFDEF OPENGL}
  pl.xoffs := ds_xoffset;
  pl.yoffs := ds_yoffset;
{$ENDIF}
end;

{$ENDIF}
//
// R_DrawPlanes
// At the end of each frame.
//
{$IFNDEF OPENGL}

//==============================================================================
//
// R_DrawPlanes
//
//==============================================================================
class procedure TRendererPlane.R_DrawPlanes; // JVAL: 3d Floors
var
  i: integer;
  pl: Pvisplane_t;
begin
  checkfake3dspanpresent := TRendererFake3D.usefake3d and TGameDefState.zaxisshift and (TRendererFake3D.fake3dspanpresent <> nil);
  for i := 0 to lastvisplane - 1 do
  begin
    pl := @visplanes[i];
    if pl.renderflags and SRF_SLOPED = 0 then
      R_DoDrawPlane(pl)
    else
      TRendererSlopes.R_DoDrawSlope(pl);  //JVAL: Slopes
  end;
end;

//==============================================================================
//
// R_DoDrawPlane
//
//==============================================================================
class procedure TRendererPlane.R_DoDrawPlane(const pl: Pvisplane_t); // JVAL: 3d Floors
var
{$IFDEF HEXEN}
  k, sksize: integer;
{$ENDIF}
  light: integer;
  x: integer;
  stop: integer;
  angle: integer;
{$IF DEFINED(DOOM)}
  customskyflat: boolean;
  skytexture1: integer;
  l: Pline_t;
  s: Pside_t;
  deltaangle: angle_t;
  flip: boolean;
{$ELSEIF DEFINED(HEXEN)}
  offset, offset2: Cardinal;
  skytex: integer;
  destb: PByte;
  destl: PLongWord;
{$ENDIF}
begin
  if pl.minx > pl.maxx then
    exit; // JVAL: 3d Floors

  // sky flat
{$IFDEF DOOM}
  customskyflat := pl.picnum and PL_SKYFLAT <> 0;
  if (pl.picnum = TRendererSky.skyflatnum) or customskyflat then
{$ELSE}
  if pl.picnum = TRendererSky.skyflatnum then
{$ENDIF}
  begin
{$IFDEF HEXEN}
    if TRendererHires.videomode = vm8bit then
      TRendererColumnDrawers.dc_iscale := (FRACUNIT * 200 * 61 div 50) div TRendererDraw.viewheight
    else
      TRendererColumnDrawers.dc_iscale := (FRACUNIT * 256 * 61 div 50) div TRendererDraw.viewheight;
{$ELSE}
    TRendererFixedColumns.R_DisableFixedColumn;
{$ENDIF}

{$IFDEF HEXEN}
    TRendererColumnDrawers.dc_texturemid := TRendererSky.skytexturemid;
{$ELSE}
    if TGameDefState.zaxisshift and (TRendererMain.viewangleoffset = 0) then
      TRendererColumnDrawers.dc_iscale := FRACUNIT * 93 div TRendererDraw.viewheight // JVAL adjust z axis shift also
    else
      TRendererColumnDrawers.dc_iscale := FRACUNIT * 200 div TRendererDraw.viewheight;
{$ENDIF}

{$IF DEFINED(HERETIC)}
    TRendererColumnDrawers.dc_texturemid := TRendererSky.skytexturemid;
    if TRendererHires.optimizedcolumnrendering then
    begin
      if TRendererHires.videomode = vm32bit then
      begin
        for x := pl.minx to pl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := pl.top[x];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := pl.bottom[x];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              angle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) div ANGLETOSKYUNIT;
              if TRendererHires.detaillevel = DL_NORMAL then
              begin
                TRendererColumnDrawers.dc_texturemod := 0;
                TRendererColumnDrawers.dc_mod := 0;
              end
              else
              begin
                TRendererColumnDrawers.dc_texturemod := (((TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
                TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
              end;
              TRendererColumnDrawers.dc_x := x;
              TRendererCacheWalls.R_ReadDC32Cache(TRendererSky.skytexture, angle);
            // JVAL
            //  Store columns to buffer
              TRendererBatchSky.R_StoreSkyColumn32;
            end;
          end;
        end;
        TRendererBatchSky.R_FlashSkyColumns32;
      end
      else
      begin
        for x := pl.minx to pl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := pl.top[x];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := pl.bottom[x];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              angle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) div ANGLETOSKYUNIT;
              TRendererColumnDrawers.dc_x := x;
              TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(TRendererSky.skytexture, angle);
              // JVAL
              //  Store columns to buffer
              TRendererBatchSky.R_StoreSkyColumn8;
            end;
          end;
        end;
        TRendererBatchSky.R_FlashSkyColumns8;
      end;
    end
    else
    begin
{$ELSEIF DEFINED(HEXEN)}
    if TRendererSky.DoubleSky then
    begin // Render 2 layers, sky 1 in front
      TRendererFixedColumns.R_DisableFixedColumn;
      offset := TRendererSky.Sky1ColumnOffset * 64;
      offset2 := TRendererSky.Sky2ColumnOffset * 64;
{$ELSEIF DEFINED(STRIFE)}
    TRendererColumnDrawers.dc_texturemid := TRendererSky.skytexturemid;
    if TRendererHires.optimizedcolumnrendering then
    begin
      if TRendererHires.videomode = vm32bit then
      begin
        for x := pl.minx to pl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := pl.top[x];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := pl.bottom[x];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              angle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) div ANGLETOSKYUNIT;
              if TRendererHires.detaillevel = DL_NORMAL then
              begin
                TRendererColumnDrawers.dc_texturemod := 0;
                TRendererColumnDrawers.dc_mod := 0;
              end
              else
              begin
                TRendererColumnDrawers.dc_texturemod := (((TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
                TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
              end;
              TRendererColumnDrawers.dc_x := x;
              TRendererCacheWalls.R_ReadDC32Cache(TRendererSky.skytexture, angle);
              // JVAL
              //  Store columns to buffer
              TRendererBatchSky.R_StoreSkyColumn32;
            end;
          end;
        end;
        TRendererBatchSky.R_FlashSkyColumns32;
      end
      else
      begin
        for x := pl.minx to pl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := pl.top[x];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := pl.bottom[x];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              angle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) div ANGLETOSKYUNIT;
              TRendererColumnDrawers.dc_x := x;
              TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(TRendererSky.skytexture, angle);
              // JVAL
              //  Store columns to buffer
              TRendererBatchSky.R_StoreSkyColumn8;
            end;
          end;
        end;
        TRendererBatchSky.R_FlashSkyColumns8;
      end;
    end
    else
    begin
{$ELSE}
    if customskyflat then
    begin
      // Sky Linedef
      l := @TSetupBaseRoutines.lines[pl.picnum and not PL_SKYFLAT];

      // Sky transferred from first sidedef
      s := @TSetupBaseRoutines.sides[l.sidenum[0]];

      // Texture comes from upper texture of reference sidedef
      skytexture1 := TRendererData.texturetranslation[s.toptexture];

      // Horizontal offset is turned into an angle offset,
      // to allow sky rotation as well as careful positioning.
      // However, the offset is scaled very small, so that it
      // allows a long-period of sky rotation.
      deltaangle := s.textureoffset;

      // Vertical offset allows careful sky positioning.
      TRendererColumnDrawers.dc_texturemid := TRendererSky.skytexturemid + s.rowoffset;// - 28 * FRACUNIT;

      flip := l.special = 271;
    end
    else
    begin
      skytexture1 := TRendererSky.skytexture;
      TRendererColumnDrawers.dc_texturemid := TRendererSky.skytexturemid;
      deltaangle := 0;
      flip := false;
    end;

    if TRendererHires.optimizedcolumnrendering then
    begin
      if TRendererHires.videomode = vm32bit then
      begin
        for x := pl.minx to pl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := pl.top[x];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := pl.bottom[x];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              if flip then
                angle := (ANGLE_MAX - deltaangle - TRendererMain.viewangle - TRendererMain.xtoviewangle[x]) div ANGLETOSKYUNIT
              else
                angle := (deltaangle + TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) div ANGLETOSKYUNIT;
              if TRendererHires.detaillevel = DL_NORMAL then
              begin
                TRendererColumnDrawers.dc_texturemod := 0;
                TRendererColumnDrawers.dc_mod := 0;
              end
              else
              begin
                if flip then
                  TRendererColumnDrawers.dc_texturemod := (((ANGLE_MAX - deltaangle - TRendererMain.viewangle - TRendererMain.xtoviewangle[x]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT
                else
                  TRendererColumnDrawers.dc_texturemod := (((deltaangle + TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
                TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
              end;
              TRendererColumnDrawers.dc_x := x;
              TRendererCacheWalls.R_ReadDC32Cache(skytexture1, angle);
              // JVAL
              //  Store columns to buffer
              TRendererBatchSky.R_StoreSkyColumn32;
            end;
          end;
        end;
        TRendererBatchSky.R_FlashSkyColumns32;
      end
      else
      begin
        for x := pl.minx to pl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := pl.top[x];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := pl.bottom[x];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              if flip then
                angle := (ANGLE_MAX - deltaangle - TRendererMain.viewangle - TRendererMain.xtoviewangle[x]) div ANGLETOSKYUNIT
              else
                angle := (deltaangle + TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) div ANGLETOSKYUNIT;
              TRendererColumnDrawers.dc_x := x;
              TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(skytexture1, angle);
              // JVAL
              //  Store columns to buffer
              TRendererBatchSky.R_StoreSkyColumn8;
            end;
          end;
        end;
        TRendererBatchSky.R_FlashSkyColumns8;
      end;
    end
    else
    begin
{$ENDIF}
      for x := pl.minx to pl.maxx do
      begin
        TRendererColumnDrawers.dc_yl := pl.top[x];
        if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
        begin
          TRendererColumnDrawers.dc_yh := pl.bottom[x];
          if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
          begin
{$IF DEFINED(DOOM)}
            if flip then
              angle := (ANGLE_MAX - deltaangle - TRendererMain.viewangle - TRendererMain.xtoviewangle[x]) div ANGLETOSKYUNIT
            else
              angle := (deltaangle + TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) div ANGLETOSKYUNIT;
            if TRendererHires.detaillevel <= DL_NORMAL then
{$ELSEIF DEFINED(HEXEN)}
            angle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[x] + offset) div ANGLETOSKYUNIT;
            TRendererColumnDrawers.dc_texturemod := 0;
            TRendererColumnDrawers.dc_mod := 0;
            TRendererColumnDrawers.dc_x := x;
            TRendererData.R_GetDCs(TRendererSky.SkyTexture, angle);
            if TRendererHires.videomode = vm32bit then
{$ELSE}
            angle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) div ANGLETOSKYUNIT;
            if TRendererHires.detaillevel <= DL_NORMAL then
{$ENDIF}
            begin
{$IFDEF HEXEN}
              sksize := TRendererCacheWalls.dc_columnsize;
              TDelphiRoutines.memcpy(@TRendererPlaneLocal.tempsource, TRendererColumnDrawers.dc_source32, (TRendererCacheWalls.dc_columnsize + 1) * 4)
{$ELSE}
              TRendererColumnDrawers.dc_texturemod := 0;
              TRendererColumnDrawers.dc_mod := 0;
{$ENDIF}
            end
            else
            begin
{$IF DEFINED(DOOM)}
              if flip then
                TRendererColumnDrawers.dc_texturemod := (((ANGLE_MAX - deltaangle - deltaangle - TRendererMain.viewangle - TRendererMain.xtoviewangle[x]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT
              else
                TRendererColumnDrawers.dc_texturemod := (((deltaangle + deltaangle + TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
{$ELSEIF DEFINED(HEXEN)}
              sksize := 200;
              TDelphiRoutines.memcpy(@TRendererPlaneLocal.tempsource, TRendererColumnDrawers.dc_source, 200);
            end;

            angle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[x] + offset2) div ANGLETOSKYUNIT;
            if TRendererHires.detaillevel > DL_NORMAL then
            begin
              TRendererColumnDrawers.dc_texturemod := (((TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
{$ELSE}
              TRendererColumnDrawers.dc_texturemod := (((TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
{$ENDIF}
              TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
            end;
            TRendererColumnDrawers.dc_x := x;
{$IF DEFINED(HERETIC)}
            TRendererData.R_GetDCs(TRendererSky.skytexture, angle);
            // Sky is allways drawn full bright,
            //  i.e. colormaps[0] is used.
            //  Because of this hack, sky is not affected
            //  by INVUL inverse mapping.
            // JVAL
            //  call skycolfunc(), not colfunc(), does not use colormaps!
{$ELSEIF DEFINED(HEXEN)}
            TRendererData.R_GetDCs(TRendererSky.Sky2Texture, angle);

            if TRendererHires.videomode = vm32bit then
            begin
              destl := @TRendererPlaneLocal.tempsource[0];
              for k := 0 to sksize do
              begin
                if destl^ = 0 then
                  destl^ := TRendererColumnDrawers.dc_source32[k];
                inc(destl);
              end;
              TRendererColumnDrawers.dc_source32 := @TRendererPlaneLocal.tempsource;
            end
            else
              begin
              destb := @TRendererPlaneLocal.tempsource[0];
              for k := 0 to 199 do
              begin
                if destb^ = 0 then
                  destb^ := TRendererColumnDrawers.dc_source[k];
                inc(destb);
              end;
              TRendererColumnDrawers.dc_source := @TRendererPlaneLocal.tempsource;
            end;

{$ELSEIF DEFINED(STRIFE)}
            TRendererData.R_GetDCs(TRendererSky.skytexture, angle);
            // Sky is always drawn full bright,
            //  i.e. colormaps[0] is used.
            //  Because of this hack, sky is not affected
            //  by INVUL inverse mapping.
            // JVAL
            //  call skycolfunc(), not colfunc(), does not use colormaps!
{$ELSE}
            TRendererData.R_GetDCs(skytexture1, angle);
            // Sky is always drawn full bright,
            //  i.e. colormaps[0] is used.
            //  Because of this hack, sky is not affected
            //  by INVUL inverse mapping.
            // JVAL
            //  call skycolfunc(), not colfunc(), does not use colormaps!
{$ENDIF}
            TRendererMain.skycolfunc();
          end;
{$IFDEF HEXEN}
        end;
      end;
      TRendererFixedColumns.R_EnableFixedColumn;
      exit; // Next visplane
    end;

    TRendererFixedColumns.R_DisableFixedColumn;

    if pl.special = 200 then
    begin
      offset := TRendererSky.Sky2ColumnOffset * 64;
      skytex := TRendererSky.Sky2Texture;
    end
    else
    begin
      offset := TRendererSky.Sky1ColumnOffset * 64;
      skytex := TRendererSky.SkyTexture;
    end;

    for x := pl.minx to pl.maxx do
    begin
      TRendererColumnDrawers.dc_yl := pl.top[x];
      if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
      begin
        TRendererColumnDrawers.dc_yh := pl.bottom[x];

        if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
        begin
          angle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[x] + offset) div ANGLETOSKYUNIT;
          if TRendererHires.detaillevel <= DL_NORMAL then
          begin
            TRendererColumnDrawers.dc_texturemod := 0;
            TRendererColumnDrawers.dc_mod := 0;
          end
          else
          begin
            TRendererColumnDrawers.dc_texturemod := (((TRendererMain.viewangle + TRendererMain.xtoviewangle[x]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
            TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
          end;
          TRendererColumnDrawers.dc_x := x;
          TRendererData.R_GetDCs(skytex, angle);
          // Sky is always drawn full bright,
          //  i.e. colormaps[0] is used.
          //  Because of this hack, sky is not affected
          //  by INVUL inverse mapping.
          // JVAL
          //  call skycolfunc(), not colfunc(), does not use colormaps!
          TRendererMain.skycolfunc();
{$ENDIF}
        end;
      end;
    end;
    TRendererFixedColumns.R_EnableFixedColumn;
    exit;
  end;

  // regular flat
  TRendererData.R_GetDSs(pl.picnum);
{$IFDEF HEXEN}
  // JVAL SOS
  R_CalcPlaneOffsets(pl);
{$ENDIF}

  planeheightz := pl.height - TRendererMain.viewz;
  planeheight := abs(planeheightz);
  light := TDelphiRoutines._SHR(pl.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

  if light >= LIGHTLEVELS then
    light := LIGHTLEVELS - 1;

  if light < 0 then
    light := 0;

  if pl.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
  begin
    planezlight := @TRendererMain.fog_zlight[light];
    TRendererSpan32Drawers.ds_fog := true;
  end
  else
  begin
    planezlight := @TRendererMain.zlight[light];
    TRendererSpan32Drawers.ds_fog := false;
  end;
  TRendererSpan32Drawers.ds_llzindex := light;

  stop := pl.maxx + 1;

  pl.top[stop] := VISEND;
  pl.top[pl.minx - 1] := VISEND;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  xoffs := pl.xoffs;
  yoffs := pl.yoffs;
{$ENDIF}

  if pl.renderflags and SRF_RIPPLE <> 0 then
  begin
    TRendererMain.spanfunc := TRendererMain.ripplespanfunc;
    TRendererRipple.ds_ripple := TRendererRipple.curripple;
    TRendererMain.spanfuncMT := TRendererMain.ripplespanfuncMT;
  end
  else
  begin
    TRendererMain.spanfunc := TRendererMain.basespanfunc;
    TRendererRipple.ds_ripple := nil;
    TRendererMain.spanfuncMT := TRendererMain.basespanfuncMT;
  end;

  TRendererSpanDrawers.ds_angle := pl.angle;
  if TRendererSpanDrawers.ds_angle <> 0 then
  begin
    TRendererSpanDrawers.ds_anglex := pl.anglex;
    TRendererSpanDrawers.ds_angley := pl.angley;
{$IFDEF CPUX86}
    TRendererSpanDrawers.ds_sine := sin(-TRendererSpanDrawers.ds_angle * ANGLE_T_TO_RAD);   // JVAL: 20200225 - Texture angle
    TRendererSpanDrawers.ds_cosine := cos(TRendererSpanDrawers.ds_angle * ANGLE_T_TO_RAD);  // JVAL: 20200225 - Texture angle
    TRendererSpanDrawers.ds_viewsine := sin((TRendererMain.viewangle - TRendererSpanDrawers.ds_angle) * ANGLE_T_TO_RAD);    // JVAL: 20200225 - Texture angle
    TRendererSpanDrawers.ds_viewcosine := cos((TRendererMain.viewangle - TRendererSpanDrawers.ds_angle) * ANGLE_T_TO_RAD);  // JVAL: 20200225 - Texture angle
    TRendererSpanDrawers.ds_tviewx := Round((TRendererMain.viewx - TRendererSpanDrawers.ds_anglex) * TRendererSpanDrawers.ds_cosine - (TRendererMain.viewy - TRendererSpanDrawers.ds_angley) * TRendererSpanDrawers.ds_sine) + TRendererSpanDrawers.ds_anglex;
    TRendererSpanDrawers.ds_tviewy := Round((TRendererMain.viewx - TRendererSpanDrawers.ds_anglex) * TRendererSpanDrawers.ds_sine + (TRendererMain.viewy - TRendererSpanDrawers.ds_angley) * TRendererSpanDrawers.ds_cosine) + TRendererSpanDrawers.ds_angley;
{$ELSE}
    // the same numbers as the 32 bit FPU (issue #40)
    TRendererSpanDrawers.ds_sine := TRendererX87.AngleSineSingle(-Int64(TRendererSpanDrawers.ds_angle));
    TRendererSpanDrawers.ds_cosine := TRendererX87.AngleCosineSingle(TRendererSpanDrawers.ds_angle);
    TRendererSpanDrawers.ds_viewsine := TRendererX87.AngleSineSingle(angle_t(TRendererMain.viewangle - TRendererSpanDrawers.ds_angle));
    TRendererSpanDrawers.ds_viewcosine := TRendererX87.AngleCosineSingle(angle_t(TRendererMain.viewangle - TRendererSpanDrawers.ds_angle));
    TRendererSpanDrawers.ds_tviewx := TX87Double.RoundCrossProducts(TRendererMain.viewx - TRendererSpanDrawers.ds_anglex, TRendererSpanDrawers.ds_cosine, TRendererMain.viewy - TRendererSpanDrawers.ds_angley, -TRendererSpanDrawers.ds_sine) + TRendererSpanDrawers.ds_anglex;
    TRendererSpanDrawers.ds_tviewy := TX87Double.RoundCrossProducts(TRendererMain.viewx - TRendererSpanDrawers.ds_anglex, TRendererSpanDrawers.ds_sine, TRendererMain.viewy - TRendererSpanDrawers.ds_angley, TRendererSpanDrawers.ds_cosine) + TRendererSpanDrawers.ds_angley;
{$ENDIF}
    for x := pl.minx to stop do
    begin
      R_MakeSpans(x, pl.top[x - 1], pl.bottom[x - 1], pl.top[x], pl.bottom[x], @TRendererPlaneMappers.R_MapPlaneAngle);
    end;
  end
  else
  begin
    for x := pl.minx to stop do
    begin
      R_MakeSpans(x, pl.top[x - 1], pl.bottom[x - 1], pl.top[x], pl.bottom[x], @TRendererPlaneMappers.R_MapPlane);
    end;
  end;

  if TRendererSpanDrawers.ds_source <> nil then
    TZoneRoutines.Z_ChangeTag(TRendererSpanDrawers.ds_source, PU_CACHE);
end;
{$ENDIF}

{$IFNDEF OPENGL}

//==============================================================================
//
// R_InitializeVisplanes
//
//==============================================================================
class procedure TRendererPlane.R_InitializeVisplanes;
var
  i: integer;
begin
  for i := 0 to lastvisplane - 1 do
  begin
    TDelphiRoutines.memset(@visplanes[i].top[-1], iVISEND, (2 + TGameDefState.SCREENWIDTH) * SizeOf(visindex_t));
    TDelphiRoutines.memset(@visplanes[i].bottom[-1], 0, (2 + TGameDefState.SCREENWIDTH) * SizeOf(visindex_t));
{$IFDEF DOOM}
{$IFDEF DEBUG}
    TRendererDebug.R_DebugCheckVisPlane(@visplanes[i]);
{$ENDIF}
{$ENDIF}
  end;
end;
{$ENDIF}

end.
