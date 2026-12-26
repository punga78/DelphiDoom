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

unit r_plane;

{$I Doom32.inc}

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
    class procedure R_MapPlane(const AY: integer; const AX1, AX2: integer); static;
    /// <summary>
    ///   Variant of R_MapPlane for planes with a texture angle (JVAL 20200221): the steps and start fractions are
    ///   computed with the rotated view sine and cosine of the plane, then lighting, the span drawer and the depth
    ///   and Z buffers are handled as in R_MapPlane.
    /// </summary>
    class procedure R_MapPlaneAngle(const AY: integer; const AX1, AX2: integer); static;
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
  TRendererPlane = class sealed // stile-ok: S05 the class of the routines beside the mappers, historic unit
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
    class procedure R_MakeSpans(AX, AT1, AB1, AT2, AB2: integer; const AFunc: mapplanefunc_t); static;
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
    class procedure R_DoDrawPlane(const APl: Pvisplane_t); static;
{$ENDIF}
{$IFDEF HEXEN}
    // R_CalcPlaneOffsets
    //
    //==============================================================================
    /// <summary>
    ///   Hexen only: sets ds_xoffset and ds_yoffset of the plane from its special number, scrolling the flat with the
    ///   level time for the Scroll_* specials (201 to 206 and the diagonal ones) when flat scrolling is enabled.
    /// </summary>
    class procedure R_CalcPlaneOffsets(const APl: Pvisplane_t); static;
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
    class function R_FindPlane(AHeight: fixed_t; APicnum: integer; ALightlevel: integer;
{$IF DEFINED(HERETIC)}
      AFlags: Cardinal; const AFloor_or_ceiling: boolean;
{$ELSEIF DEFINED(HEXEN)}
      ASpecial: integer; AFlags: Cardinal; const AFloor_or_ceiling: boolean;
{$ELSE}
      AXoffs, AYoffs: fixed_t; AFlags: Cardinal; const AFloor_or_ceiling: boolean;
{$ENDIF}
      AAngle: angle_t; AAnglex, AAngley: fixed_t;
{$IFNDEF OPENGL}ASlope: Pvisslope_t;
{$ENDIF} ASlopeSID: integer = -1): Pvisplane_t; static;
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
    class function R_DupPlane(APl: Pvisplane_t; AStart: integer; AStop: integer): Pvisplane_t; static;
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
    class function R_CheckPlane(APl: Pvisplane_t; AStart: integer; AStop: integer): Pvisplane_t; static;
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
    class function R_VisplaneHash(AHeight: fixed_t; APicnum: integer; ALightlevel: integer;
{$IF DEFINED(HERETIC)}
      AAngle: angle_t; AAnglex, AAngley: fixed_t;
{$ELSEIF DEFINED(HEXEN)}
      ASpecial: integer; AAngle: angle_t; AAnglex, AAngley: fixed_t;
{$ELSE}
      AXoffs, AYoffs: fixed_t; AAngle: angle_t; AAnglex, AAngley: fixed_t;
{$ENDIF}
      AFlags: Cardinal; ASlopeSID: integer): Cardinal; static;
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
class procedure TRendererPlaneMappers.R_MapPlane(const AY: integer; const AX1, AX2: integer);
var
  LDistance: fixed_t;
  LIndex: Cardinal;
  LNcolornum: integer;
  LSlope: double;
begin
  if AX2 - AX1 < 0 then
    exit;

  if AY >= TRendererDraw.viewheight then
    exit;

  if AY = TRendererMain.centery then
    exit;

  if TRendererPlane.checkfake3dspanpresent then
    if not TRendererFake3D.fake3dspanpresent[AY] then
      Exit;

  if TRendererPlane.planeheight <> TRendererPlaneLocal.cachedheight[AY] then
  begin
    TRendererPlaneLocal.cachedheight[AY] := TRendererPlane.planeheight;
    TRendererPlaneLocal.cacheddistance[AY] := TEngineFixedRoutines.FixedMul(TRendererPlane.planeheight, TRendererPlane.yslope[AY]);
    LDistance := TRendererPlaneLocal.cacheddistance[AY];
{$IFDEF CPUX86}
    LSlope := (TRendererPlane.planeheight / abs(TRendererMain.centery - AY)) * TRendererMain.planerelativeaspect;
    TRendererSpanRegisters.ds_xstep := round(TRendererMain.dviewsin * LSlope);
    TRendererSpanRegisters.ds_ystep := round(TRendererMain.dviewcos * LSlope);
{$ELSE}
    // the same numbers as the 32 bit FPU (issue #40)
    TRendererX87.PlaneSteps(TRendererPlane.planeheight, abs(TRendererMain.centery - AY), TRendererMain.planerelativeaspect, TRendererMain.dviewsin, TRendererMain.dviewcos,
      TRendererSpanRegisters.ds_xstep, TRendererSpanRegisters.ds_ystep);
{$ENDIF}

    TRendererPlaneLocal.cachedxstep[AY] := TRendererSpanRegisters.ds_xstep;
    TRendererPlaneLocal.cachedystep[AY] := TRendererSpanRegisters.ds_ystep;
  end
  else
  begin
    LDistance := TRendererPlaneLocal.cacheddistance[AY];
    TRendererSpanRegisters.ds_xstep := TRendererPlaneLocal.cachedxstep[AY];
    TRendererSpanRegisters.ds_ystep := TRendererPlaneLocal.cachedystep[AY];
  end;

{$IF DEFINED(HERETIC)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererMain.viewx + TEngineFixedRoutines.FixedMul(TRendererMain.viewcos, LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererMain.viewy - TEngineFixedRoutines.FixedMul(TRendererMain.viewsin, LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSEIF DEFINED(HEXEN)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererMain.viewx + TEngineFixedRoutines.FixedMul(TRendererMain.viewcos, LDistance) + TRendererPlane.ds_xoffset + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererMain.viewy - TEngineFixedRoutines.FixedMul(TRendererMain.viewsin, LDistance) + TRendererPlane.ds_yoffset + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSE}
  TRendererSpanRegisters.ds_xfrac :=  TRendererMain.viewx + TRendererPlane.xoffs + TEngineFixedRoutines.FixedMul(TRendererMain.viewcos, LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererMain.viewy + TRendererPlane.yoffs - TEngineFixedRoutines.FixedMul(TRendererMain.viewsin, LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ENDIF}

  if Assigned(TRendererMain.fixedcolormap) then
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
    LIndex := TDelphiRoutines._SHR(LDistance, LIGHTZSHIFT);

    if LIndex >= MAXLIGHTZ then
      LIndex := MAXLIGHTZ - 1;

    TRendererSpanDrawers.ds_colormap := TRendererPlane.planezlight[LIndex];
    if TRendererHires.videomode = vm32bit then
    begin
      if not TRendererMain.forcecolormaps then
      begin
         LNcolornum := TRendererLightIndex.Clamp(TDelphiRoutines._SHR(LDistance, HLL_ZDISTANCESHIFT), HLL_MAXLIGHTZ);
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.zlightlevels[TRendererSpan32Drawers.ds_llzindex, LNcolornum];
      end
      else
      begin
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
      end;
    end;
  end;

  TRendererSpanDrawers.ds_y := AY;
  TRendererSpanDrawers.ds_x1 := AX1;
  TRendererSpanDrawers.ds_x2 := AX2;

  // high or low detail
  TRendererMain.spanfunc();

  // JVAL: 3d Floors
  if TRendererDepthBuffer.depthbufferactive then
  begin
{$IFDEF CPUX86}
    TRendererDepthBuffer.db_distance := Round(FRACUNIT / (TRendererPlane.planeheight / abs(TRendererMain.centery - AY)) * FRACUNIT);
{$ELSE}
    TRendererDepthBuffer.db_distance := TX87Double.RoundScaledInverse(FRACUNIT, TRendererPlane.planeheight, abs(TRendererMain.centery - AY));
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
class procedure TRendererPlaneMappers.R_MapPlaneAngle(const AY: integer; const AX1, AX2: integer);
var
  LDistance: fixed_t;
  LIndex: Cardinal;
  LNcolornum: integer;
  LSlope: double;
  LDy: float; // JVAL: from E.E.
  LPviewsin, LPviewcos: float;
begin
  if AX2 - AX1 < 0 then
    exit;

  if AY >= TRendererDraw.viewheight then
    exit;

  if AY = TRendererMain.centery then
    exit;

  if TRendererPlane.checkfake3dspanpresent then
    if not TRendererFake3D.fake3dspanpresent[AY] then
      Exit;

  LDistance := TEngineFixedRoutines.FixedMul(TRendererPlane.planeheight, TRendererPlane.yslope[AY]);

  if AY < TRendererMain.centery then
    LDy := TRendererMain.centery - AY
  else
    LDy := AY - TRendererMain.centery;

{$IFDEF CPUX86}
  LSlope := (TRendererPlane.planeheight / LDy) * TRendererMain.planerelativeaspect;

  LPviewsin := TRendererSpanDrawers.ds_viewsine;
  LPviewcos := TRendererSpanDrawers.ds_viewcosine;

  TRendererSpanRegisters.ds_xstep := round(LPviewsin * LSlope);
  TRendererSpanRegisters.ds_ystep := round(LPviewcos * LSlope);

{$IF DEFINED(HERETIC)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + round(LPviewcos * LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy - round(LPviewsin * LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSEIF DEFINED(HEXEN)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + round(LPviewcos * LDistance) + TRendererPlane.ds_xoffset + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy - round(LPviewsin * LDistance) + TRendererPlane.ds_yoffset + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSE}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + TRendererPlane.xoffs + round(LPviewcos * LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy + TRendererPlane.yoffs - round(LPviewsin * LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ENDIF}
{$ELSE}
  // the same numbers as the 32 bit FPU (issue #40); dy is a whole number of rows
  LPviewsin := TRendererSpanDrawers.ds_viewsine;
  LPviewcos := TRendererSpanDrawers.ds_viewcosine;
  TRendererX87.PlaneSteps(TRendererPlane.planeheight, abs(TRendererMain.centery - AY), TRendererMain.planerelativeaspect, LPviewsin, LPviewcos,
    TRendererSpanRegisters.ds_xstep, TRendererSpanRegisters.ds_ystep);

{$IF DEFINED(HERETIC)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + TX87Double.RoundProduct(LPviewcos, LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy - TX87Double.RoundProduct(LPviewsin, LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSEIF DEFINED(HEXEN)}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + TX87Double.RoundProduct(LPviewcos, LDistance) + TRendererPlane.ds_xoffset + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy - TX87Double.RoundProduct(LPviewsin, LDistance) + TRendererPlane.ds_yoffset + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ELSE}
  TRendererSpanRegisters.ds_xfrac :=  TRendererSpanDrawers.ds_tviewx + TRendererPlane.xoffs + TX87Double.RoundProduct(LPviewcos, LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_xstep;
  TRendererSpanRegisters.ds_yfrac := -TRendererSpanDrawers.ds_tviewy + TRendererPlane.yoffs - TX87Double.RoundProduct(LPviewsin, LDistance) + (AX1 - TRendererMain.centerx) * TRendererSpanRegisters.ds_ystep;
{$ENDIF}
{$ENDIF}

  if Assigned(TRendererMain.fixedcolormap) then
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
    LIndex := TDelphiRoutines._SHR(LDistance, LIGHTZSHIFT);

    if LIndex >= MAXLIGHTZ then
      LIndex := MAXLIGHTZ - 1;

    TRendererSpanDrawers.ds_colormap := TRendererPlane.planezlight[LIndex];
    if TRendererHires.videomode = vm32bit then
    begin
      if not TRendererMain.forcecolormaps then
      begin
         LNcolornum := TRendererLightIndex.Clamp(TDelphiRoutines._SHR(LDistance, HLL_ZDISTANCESHIFT), HLL_MAXLIGHTZ);
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.zlightlevels[TRendererSpan32Drawers.ds_llzindex, LNcolornum];
      end
      else
      begin
        TRendererSpan32Drawers.ds_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererSpanDrawers.ds_colormap);
      end;
    end;
  end;

  TRendererSpanDrawers.ds_y := AY;
  TRendererSpanDrawers.ds_x1 := AX1;
  TRendererSpanDrawers.ds_x2 := AX2;

  // high or low detail
  TRendererMain.spanfunc();

  // JVAL: 3d Floors
  if TRendererDepthBuffer.depthbufferactive then
  begin
{$IFDEF CPUX86}
    TRendererDepthBuffer.db_distance := Round(FRACUNIT / (TRendererPlane.planeheight / abs(TRendererMain.centery - AY)) * FRACUNIT);
{$ELSE}
    TRendererDepthBuffer.db_distance := TX87Double.RoundScaledInverse(FRACUNIT, TRendererPlane.planeheight, abs(TRendererMain.centery - AY));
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
  two_smallints_t = packed record // stile-ok: S06 historical name, shared with the original project
    sm1, sm2: SmallInt;
  end;
var
  LVv: integer;
  LFf, LCc: two_smallints_t;
{$ENDIF}
begin
{$IFNDEF OPENGL}
  // opening / clipping determination
  LFf.sm1 := TRendererDraw.viewheight;
  LFf.sm2 := TRendererDraw.viewheight;
  LCc.sm1 := -1;
  LCc.sm2 := -1;
  LVv := PInteger(@LFf)^;
  TDelphiRoutines.FillDWord(@floorclip, TRendererDraw.viewwidth div 2, LVv);
  LVv := PInteger(@LCc)^;
  TDelphiRoutines.FillDWord(@ceilingclip, TRendererDraw.viewwidth div 2, LVv);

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
  LI: integer;
begin
  for LI := 0 to TRendererData.maxvisplane do
  begin
    TZoneRoutines.Z_Free(visplanes[LI].top);
    TZoneRoutines.Z_Free(visplanes[LI].bottom);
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
  TRendererDebug.R_DebugCheckVisPlane(result.top, result.bottom, result.minx, result.maxx);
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
class function TRendererPlaneLocal.R_VisplaneHash(AHeight: fixed_t; APicnum: integer; ALightlevel: integer;
{$IF DEFINED(HERETIC)}
  AAngle: angle_t; AAnglex, AAngley: fixed_t;
{$ELSEIF DEFINED(HEXEN)}
  ASpecial: integer; AAngle: angle_t; AAnglex, AAngley: fixed_t;
{$ELSE}
  AXoffs, AYoffs: fixed_t; AAngle: angle_t; AAnglex, AAngley: fixed_t;
{$ENDIF}
  AFlags: Cardinal; ASlopeSID: integer): Cardinal;
begin
{$IF DEFINED(HERETIC)}
  result := (((Cardinal(AFlags) * 3 +
               Cardinal(ALightlevel)) * 19 +
               Cardinal(AHeight)) * 233 +
               Cardinal(APicnum)) * 3 +
               Cardinal(AHeight div FRACUNIT) +
               Cardinal(AHeight and (FRACUNIT - 1));
{$ELSEIF DEFINED(HEXEN)}
  result := ((((Cardinal(AFlags) * 3 +
                Cardinal(ASpecial)) * 1296727 +
                Cardinal(ALightlevel)) * 1 +
                Cardinal(AHeight)) * 233 +
                Cardinal(APicnum)) * 3 +
                Cardinal(AHeight div FRACUNIT) +
                Cardinal(AHeight and (FRACUNIT - 1));
{$ELSE}
  result := (((((Cardinal(AFlags) * 3 +
                 Cardinal(AXoffs)) * 1296727 +
                 Cardinal(AYoffs)) * 1297139 +
                 Cardinal(ALightlevel)) * 1 +
                 Cardinal(AHeight)) * 233 +
                 Cardinal(APicnum)) * 3 +
                 Cardinal(AHeight div FRACUNIT) +
                 Cardinal(AHeight and (FRACUNIT - 1));
{$ENDIF}
  if ASlopeSID <> -1 then
    result := result + Cardinal(ASlopeSID + 1) * 7;  // JVAL: Slopes
  if AAngle <> 0 then
  begin
    result := result + AAngle; // JVAL: 20200221 - Texture angle
    result := result + Cardinal(AAnglex) shl 1 + Cardinal(AAngley) shl 2;
  end;
  result := result and (VISPLANEHASHSIZE - 1);
end;

//==============================================================================
//
// R_FindPlane
//
//==============================================================================
class function TRendererPlane.R_FindPlane(AHeight: fixed_t; APicnum: integer; ALightlevel: integer;
{$IF DEFINED(HERETIC)}
  AFlags: Cardinal; const AFloor_or_ceiling: boolean;
{$ELSEIF DEFINED(HEXEN)}
  ASpecial: integer; AFlags: Cardinal; const AFloor_or_ceiling: boolean;
{$ELSE}
  AXoffs, AYoffs: fixed_t; AFlags: Cardinal; const AFloor_or_ceiling: boolean;
{$ENDIF}
  AAngle: angle_t; AAnglex, AAngley: fixed_t;
{$IFNDEF OPENGL}ASlope: Pvisslope_t;
{$ENDIF} ASlopeSID: integer = -1): Pvisplane_t;
var
  LCheck: integer;
  LHash: Cardinal;
  LP: Cardinal;
begin
{$IF DEFINED(DOOM)}
  if (APicnum = TRendererSky.skyflatnum) or (APicnum and PL_SKYFLAT <> 0) then
{$ELSEIF DEFINED(HEXEN)}
  if ASpecial < 150 then
  begin // Don't let low specials affect search
    ASpecial := 0;
  end;

  if APicnum = TRendererSky.skyflatnum then
{$ELSE}
  if APicnum = TRendererSky.skyflatnum then
{$ENDIF}
  begin
    if AFloor_or_ceiling then
      AHeight := 1  // all skies map together
    else
      AHeight := 0; // all skies map together
    ALightlevel := 0;
{$IF DEFINED(DOOM)}
    AXoffs := 0;
    AYoffs := 0;
    AFlags := AFlags and not SRF_SLOPED; // JVAL: Sloped surface do not have sky
{$ELSEIF DEFINED(STRIFE)}
    AXoffs := 0;
    AYoffs := 0;
    AFlags := AFlags and not SRF_SLOPED; // JVAL: Sloped surface do not have sky (why not ?) -> Just copy the sky code to R_DoDrawSlope from R_DoDrawPlane
{$ELSE}
    AFlags := AFlags and not SRF_SLOPED; // JVAL: Sloped surface do not have sky (why not ?) -> Just copy the sky code to R_DoDrawSlope from R_DoDrawPlane
{$ENDIF}
    ASlopeSID := -1; // JVAL: Slopes
    AAngle := 0; // JVAL: 20200221 - Texture angle
    AAnglex := 0; // JVAL: 20201230 - Texture angle
    AAngley := 0; // JVAL: 20201230 - Texture angle
  end;

{$IF DEFINED(HERETIC)}
  LHash := TRendererPlaneLocal.R_VisplaneHash(AHeight, APicnum, ALightlevel, AAngle, AAnglex, AAngley, AFlags, ASlopeSID);
{$ELSEIF DEFINED(HEXEN)}
  LHash := TRendererPlaneLocal.R_VisplaneHash(AHeight, APicnum, ALightlevel, ASpecial, AAngle, AAnglex, AAngley, AFlags, ASlopeSID);
{$ELSE}
  LHash := TRendererPlaneLocal.R_VisplaneHash(AHeight, APicnum, ALightlevel, AXoffs, AYoffs, AAngle, AAnglex, AAngley, AFlags, ASlopeSID);
{$ENDIF}
  LCheck := LHash;
  while LCheck < LHash + VISPLANEHASHOVER do
  begin
    LP := TRendererPlaneLocal.visplanehash[LCheck];
    if LP = 0 then
    begin
      result := TRendererPlaneLocal.R_NewVisPlane;  // JVAL: 3d Floors

      result.height := AHeight;
      result.picnum := APicnum;
      result.lightlevel := ALightlevel;
{$IFNDEF OPENGL}
      result.minx := TRendererDraw.viewwidth;
      result.maxx := -1;
{$ENDIF}
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
      result.special := ASpecial;
{$ELSE}
      result.xoffs := AXoffs;
      result.yoffs := AYoffs;
{$ENDIF}
      result.renderflags := AFlags;
      result.slopeSID := ASlopeSID;  // JVAL: Slopes
      result.angle := AAngle;    // JVAL: 20200221 - Texture angle
      result.anglex := AAnglex;  // JVAL: 20201229 - Texture angle rover
      result.angley := AAngley;  // JVAL: 20201229 - Texture angle rover
{$IFNDEF OPENGL}
      result.slope := ASlope;  // JVAL: Slopes
{$ENDIF}

      TRendererPlaneLocal.visplanehash[LCheck] := lastvisplane;
      exit;
    end;
    Dec(LP);
    // JVAL: should not happen
    if LP >= lastvisplane then
      break;
    result := @visplanes[LP];
    if (AHeight = result.height) and
       (APicnum = result.picnum) and
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
       (ASpecial = result.special) and
{$ELSE}
       (AXoffs = result.xoffs) and
       (AYoffs = result.yoffs) and
{$ENDIF}
       (ALightlevel = result.lightlevel) and
       (ASlopeSID = result.slopeSID) and // JVAL: Slopes
       (AAngle = result.angle) and // JVAL: 20200225 - Texture angle
       (AAnglex = result.anglex) and // JVAL: 20201229 - Texture angle rover
       (AAngley = result.angley) and // JVAL: 20201229 - Texture angle rover
       (AFlags = result.renderflags) then
      exit;
    Inc(LCheck);
  end;

  LCheck := 0;
  result := @visplanes[0];
  while LCheck < lastvisplane do
  begin
    if (AHeight = result.height) and
       (APicnum = result.picnum) and
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
       (ASpecial = result.special) and
{$ELSE}
       (AXoffs = result.xoffs) and
       (AYoffs = result.yoffs) and
{$ENDIF}
       (ALightlevel = result.lightlevel) and
       (ASlopeSID = result.slopeSID) and // JVAL: Slopes
       (AAngle = result.angle) and // JVAL: 20200221 - Texture angle
       (AAnglex = result.anglex) and // JVAL: 20201229 - Texture angle rover
       (AAngley = result.angley) and // JVAL: 20201229 - Texture angle rover
       (AFlags = result.renderflags) then
      break;
    inc(LCheck);
    inc(result);
  end;

  if LCheck < lastvisplane then
  begin
    exit;
  end;

  if lastvisplane = MAXVISPLANES then
    I_Error('R_FindPlane(): no more visplanes');

  TRendererPlaneLocal.R_NewVisPlane;

  result.height := AHeight;
  result.picnum := APicnum;
  result.lightlevel := ALightlevel;
{$IFNDEF OPENGL}
  result.minx := TRendererDraw.viewwidth;
  result.maxx := -1;
{$ENDIF}
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
  result.special := ASpecial;
{$ELSE}
  result.xoffs := AXoffs;
  result.yoffs := AYoffs;
{$ENDIF}
  result.renderflags := AFlags;
  result.slopeSID := ASlopeSID;  // JVAL: Slopes
  result.angle := AAngle;  // JVAL: 20200221 - Texture angle
  result.anglex := AAnglex;  // JVAL: 20201229 - Texture angle rover
  result.angley := AAngley;  // JVAL: 20201229 - Texture angle rover
{$IFNDEF OPENGL}
  result.slope := ASlope;  // JVAL: Slopes
{$ENDIF}

  LCheck := LHash;
  while LCheck < LHash + VISPLANEHASHOVER do
  begin
    if TRendererPlaneLocal.visplanehash[LCheck] = 0 then
    begin
      TRendererPlaneLocal.visplanehash[LCheck] := lastvisplane;
      Break;
    end;
    Inc(LCheck);
  end;

end;

{$IFNDEF OPENGL}

//==============================================================================
//
// R_DupPlane
//
//==============================================================================
class function TRendererPlane.R_DupPlane(APl: Pvisplane_t; AStart: integer; AStop: integer): Pvisplane_t;
var
  LPll: Pvisplane_t;
begin
  // make a new visplane
  if lastvisplane = MAXVISPLANES then
    I_Error('R_CheckPlane(): no more visplanes');

  LPll := @visplanes[lastvisplane];
  LPll.height := APl.height;
  LPll.picnum := APl.picnum;
  LPll.lightlevel := APl.lightlevel;
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
  LPll.special := APl.special;
{$ELSE}
  LPll.xoffs := APl.xoffs;
  LPll.yoffs := APl.yoffs;
{$ENDIF}
  LPll.renderflags := APl.renderflags;
  LPll.slopeSID := APl.slopeSID;  // JVAL: Slopes
  LPll.angle := APl.angle; // JVAL: 20200221 - Texture angle
  LPll.anglex := APl.anglex; // JVAL: 20201229 - Texture angle rover
  LPll.angley := APl.angley; // JVAL: 20201229 - Texture angle rover
{$IFNDEF OPENGL}
  LPll.slope := APl.slope;        // JVAL: Slopes
{$ENDIF}

  APl := LPll;

  TRendererPlaneLocal.R_NewVisPlane;
  TRendererPlaneLocal.visplanehash[TRendererPlaneLocal.R_VisplaneHash(APl.height, APl.picnum, APl.lightlevel,
{$IF DEFINED(HERETIC)}
    APl.angle, APl.anglex, APl.angley, APl.renderflags, APl.slopeSID)] := lastvisplane;
{$ELSEIF DEFINED(HEXEN)}
    APl.special, APl.angle, APl.anglex, APl.angley, APl.renderflags, APl.slopeSID)] := lastvisplane;
{$ELSE}
    APl.xoffs, APl.yoffs, APl.angle, APl.anglex, APl.angley, APl.renderflags, APl.slopeSID)] := lastvisplane;
{$ENDIF}

  APl.minx := AStart;
  APl.maxx := AStop;

  result := APl;
end;

//==============================================================================
//
// R_CheckPlane
//
//==============================================================================
class function TRendererPlane.R_CheckPlane(APl: Pvisplane_t; AStart: integer; AStop: integer): Pvisplane_t;
var
  LIntrl: integer;
  LIntrh: integer;
  LUnionl: integer;
  LUnionh: integer;
  LX: integer;
  LPi: PInteger;
begin
  if AStart < APl.minx then
  begin
    LIntrl := APl.minx;
    LUnionl := AStart;
  end
  else
  begin
    LUnionl := APl.minx;
    LIntrl := AStart;
  end;

  if AStop > APl.maxx then
  begin
    LIntrh := APl.maxx;
    LUnionh := AStop;
  end
  else
  begin
    LUnionh := APl.maxx;
    LIntrh := AStop;
  end;

  LX := LIntrl;
  LPi := @APl.top[LX];
  while LX < LIntrh do
  begin
    if LPi^ = iVISEND then
      inc(LX, 2)
    else
      break;
    inc(LPi);
  end;

  while LX <= LIntrh do
  begin
    if APl.top[LX] <> VISEND then
      break
    else
      inc(LX);
  end;

  if LX > LIntrh then
  begin
    APl.minx := LUnionl;
    APl.maxx := LUnionh;

    // use the same one
    result := APl;
    exit;
  end;

  result := R_DupPlane(APl, AStart, AStop);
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
class procedure TRendererPlane.R_MakeSpans(AX, AT1, AB1, AT2, AB2: integer; const AFunc: mapplanefunc_t);
var
  LX1: integer;
begin
  LX1 := AX - 1;
  if AT1 < 0 then
    AT1 := 0;
  while (AT1 < AT2) and (AT1 <= AB1) do
  begin
  // JVAL 9/7/05
    if AT1 < TRendererDraw.viewheight then
      AFunc(AT1, TRendererPlaneLocal.spanstart[AT1], LX1)
    else
      Break;
    inc(AT1);
  end;
  while (AB1 > AB2) and (AB1 >= AT1) do
  begin
  // JVAL 9/7/05
    if Cardinal(AB1) < Cardinal(TRendererDraw.viewheight) then
      AFunc(AB1, TRendererPlaneLocal.spanstart[AB1], LX1)
    else
      Break;
    dec(AB1);
  end;

  if AT2 < 0 then
    AT2 := 0;
  while (AT2 < AT1) and (AT2 <= AB2) do
  begin
  // JVAL 9/7/05
    if AT2 < TRendererDraw.viewheight then
      TRendererPlaneLocal.spanstart[AT2] := AX
    else
      Break;
    inc(AT2);
  end;
  while (AB2 > AB1) and (AB2 >= AT2) do
  begin
  // JVAL 9/7/05
    if Cardinal(AB2) < Cardinal(TRendererDraw.viewheight) then
      TRendererPlaneLocal.spanstart[AB2] := AX
    else
      Break;
    dec(AB2);
  end;
end;
{$ENDIF}

{$IFDEF HEXEN}
//==============================================================================
//
// R_CalcPlaneOffsets
//
//==============================================================================
class procedure TRendererPlane.R_CalcPlaneOffsets(const APl: Pvisplane_t);
var
  LScrollOffset: integer;
begin
  if TRendererData.enableflatscrolling then
  begin
    // Handle scrolling flats
    case APl.special of
      201, 202, 203: // Scroll_North_xxx
        begin
          LScrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := 0;
          ds_yoffset := ((LScrollOffset * TDelphiRoutines._SHL(1, APl.special - 201)) and 63) * FRACUNIT;
        end;
      204, 205, 206: // Scroll_East_xxx
        begin
          LScrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := (((63 - LScrollOffset) * TDelphiRoutines._SHL(1, APl.special - 204)) and 63) * FRACUNIT;
          ds_yoffset := 0;
        end;
      207, 208, 209: // Scroll_South_xxx
        begin
          LScrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := 0;
          ds_yoffset := (((63 - LScrollOffset) * TDelphiRoutines._SHL(1, APl.special - 207)) and 63) * FRACUNIT;
        end;
      210, 211, 212: // Scroll_West_xxx
        begin
          LScrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := ((LScrollOffset * TDelphiRoutines._SHL(1, APl.special - 210)) and 63) * FRACUNIT;
          ds_yoffset := 0;
        end;
      213, 214, 215: // Scroll_NorthWest_xxx
        begin
          LScrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := ((LScrollOffset * TDelphiRoutines._SHL(1, APl.special - 213)) and 63) * FRACUNIT;
          ds_yoffset := ds_xoffset;
        end;
      216, 217, 218: // Scroll_NorthEast_xxx
        begin
          LScrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := (((63 - LScrollOffset) * TDelphiRoutines._SHL(1, APl.special - 216)) and 63) * FRACUNIT;
          ds_yoffset := ((LScrollOffset * TDelphiRoutines._SHL(1, APl.special - 216)) and 63) * FRACUNIT;
        end;
      219, 220, 221: // Scroll_SouthEast_xxx
        begin
          LScrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := (((63 - LScrollOffset) * TDelphiRoutines._SHL(1, APl.special - 219)) and 63) * FRACUNIT;
          ds_yoffset := ds_xoffset;
        end;
      222, 223, 224: // Scroll_SouthWest_xxx
        begin
          LScrollOffset := (TTickState.LevelTime div 2) and 63;
          ds_xoffset := ((LScrollOffset * TDelphiRoutines._SHL(1, APl.special - 222)) and 63) * FRACUNIT;
          ds_yoffset := (((63 - LScrollOffset) * TDelphiRoutines._SHL(1, APl.special - 222)) and 63) * FRACUNIT;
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
  APl.xoffs := ds_xoffset;
  APl.yoffs := ds_yoffset;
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
  LI: integer;
  LPl: Pvisplane_t;
begin
  checkfake3dspanpresent := TRendererFake3D.usefake3d and TGameDefState.zaxisshift and (Assigned(TRendererFake3D.fake3dspanpresent));
  for LI := 0 to lastvisplane - 1 do
  begin
    LPl := @visplanes[LI];
    if LPl.renderflags and SRF_SLOPED = 0 then
      R_DoDrawPlane(LPl)
    else
      TRendererSlopes.R_DoDrawSlope(LPl);  //JVAL: Slopes
  end;
end;

//==============================================================================
//
// R_DoDrawPlane
//
//==============================================================================
class procedure TRendererPlane.R_DoDrawPlane(const APl: Pvisplane_t); // JVAL: 3d Floors
var
{$IFDEF HEXEN}
  LK, LSksize: integer;
{$ENDIF}
  LLight: integer;
  LX: integer;
  LStop: integer;
  LAngle: integer;
{$IF DEFINED(DOOM)}
  LCustomskyflat: boolean;
  LSkytexture1: integer;
  LL: Pline_t;
  LS: Pside_t;
  LDeltaangle: angle_t;
  LFlip: boolean;
{$ELSEIF DEFINED(HEXEN)}
  LOffset, LOffset2: Cardinal;
  LSkytex: integer;
  LDestb: PByte;
  LDestl: PLongWord;
{$ENDIF}
begin
  if APl.minx > APl.maxx then
    exit; // JVAL: 3d Floors

  // sky flat
{$IFDEF DOOM}
  LCustomskyflat := APl.picnum and PL_SKYFLAT <> 0;
  if (APl.picnum = TRendererSky.skyflatnum) or LCustomskyflat then
{$ELSE}
  if APl.picnum = TRendererSky.skyflatnum then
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
        for LX := APl.minx to APl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := APl.top[LX];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := APl.bottom[LX];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              LAngle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) div ANGLETOSKYUNIT;
              if TRendererHires.detaillevel = DL_NORMAL then
              begin
                TRendererColumnDrawers.dc_texturemod := 0;
                TRendererColumnDrawers.dc_mod := 0;
              end
              else
              begin
                TRendererColumnDrawers.dc_texturemod := (((TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
                TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
              end;
              TRendererColumnDrawers.dc_x := LX;
              TRendererCacheWalls.R_ReadDC32Cache(TRendererSky.skytexture, LAngle);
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
        for LX := APl.minx to APl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := APl.top[LX];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := APl.bottom[LX];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              LAngle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) div ANGLETOSKYUNIT;
              TRendererColumnDrawers.dc_x := LX;
              TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(TRendererSky.skytexture, LAngle);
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
      LOffset := TRendererSky.Sky1ColumnOffset * 64;
      LOffset2 := TRendererSky.Sky2ColumnOffset * 64;
{$ELSEIF DEFINED(STRIFE)}
    TRendererColumnDrawers.dc_texturemid := TRendererSky.skytexturemid;
    if TRendererHires.optimizedcolumnrendering then
    begin
      if TRendererHires.videomode = vm32bit then
      begin
        for LX := APl.minx to APl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := APl.top[LX];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := APl.bottom[LX];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              LAngle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) div ANGLETOSKYUNIT;
              if TRendererHires.detaillevel = DL_NORMAL then
              begin
                TRendererColumnDrawers.dc_texturemod := 0;
                TRendererColumnDrawers.dc_mod := 0;
              end
              else
              begin
                TRendererColumnDrawers.dc_texturemod := (((TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
                TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
              end;
              TRendererColumnDrawers.dc_x := LX;
              TRendererCacheWalls.R_ReadDC32Cache(TRendererSky.skytexture, LAngle);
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
        for LX := APl.minx to APl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := APl.top[LX];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := APl.bottom[LX];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              LAngle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) div ANGLETOSKYUNIT;
              TRendererColumnDrawers.dc_x := LX;
              TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(TRendererSky.skytexture, LAngle);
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
    if LCustomskyflat then
    begin
      // Sky Linedef
      LL := @TSetupBaseRoutines.lines[APl.picnum and not PL_SKYFLAT];

      // Sky transferred from first sidedef
      LS := @TSetupBaseRoutines.sides[LL.sidenum[0]];

      // Texture comes from upper texture of reference sidedef
      LSkytexture1 := TRendererData.texturetranslation[LS.toptexture];

      // Horizontal offset is turned into an angle offset,
      // to allow sky rotation as well as careful positioning.
      // However, the offset is scaled very small, so that it
      // allows a long-period of sky rotation.
      LDeltaangle := LS.textureoffset;

      // Vertical offset allows careful sky positioning.
      TRendererColumnDrawers.dc_texturemid := TRendererSky.skytexturemid + LS.rowoffset;// - 28 * FRACUNIT;

      LFlip := LL.special = 271;
    end
    else
    begin
      LSkytexture1 := TRendererSky.skytexture;
      TRendererColumnDrawers.dc_texturemid := TRendererSky.skytexturemid;
      LDeltaangle := 0;
      LFlip := false;
    end;

    if TRendererHires.optimizedcolumnrendering then
    begin
      if TRendererHires.videomode = vm32bit then
      begin
        for LX := APl.minx to APl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := APl.top[LX];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := APl.bottom[LX];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              if LFlip then
                LAngle := (ANGLE_MAX - LDeltaangle - TRendererMain.viewangle - TRendererMain.xtoviewangle[LX]) div ANGLETOSKYUNIT
              else
                LAngle := (LDeltaangle + TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) div ANGLETOSKYUNIT;
              if TRendererHires.detaillevel = DL_NORMAL then
              begin
                TRendererColumnDrawers.dc_texturemod := 0;
                TRendererColumnDrawers.dc_mod := 0;
              end
              else
              begin
                if LFlip then
                  TRendererColumnDrawers.dc_texturemod := (((ANGLE_MAX - LDeltaangle - TRendererMain.viewangle - TRendererMain.xtoviewangle[LX]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT
                else
                  TRendererColumnDrawers.dc_texturemod := (((LDeltaangle + TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
                TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
              end;
              TRendererColumnDrawers.dc_x := LX;
              TRendererCacheWalls.R_ReadDC32Cache(LSkytexture1, LAngle);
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
        for LX := APl.minx to APl.maxx do
        begin
          TRendererColumnDrawers.dc_yl := APl.top[LX];
          if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
          begin
            TRendererColumnDrawers.dc_yh := APl.bottom[LX];

            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              if LFlip then
                LAngle := (ANGLE_MAX - LDeltaangle - TRendererMain.viewangle - TRendererMain.xtoviewangle[LX]) div ANGLETOSKYUNIT
              else
                LAngle := (LDeltaangle + TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) div ANGLETOSKYUNIT;
              TRendererColumnDrawers.dc_x := LX;
              TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(LSkytexture1, LAngle);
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
      for LX := APl.minx to APl.maxx do
      begin
        TRendererColumnDrawers.dc_yl := APl.top[LX];
        if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
        begin
          TRendererColumnDrawers.dc_yh := APl.bottom[LX];
          if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
          begin
{$IF DEFINED(DOOM)}
            if LFlip then
              LAngle := (ANGLE_MAX - LDeltaangle - TRendererMain.viewangle - TRendererMain.xtoviewangle[LX]) div ANGLETOSKYUNIT
            else
              LAngle := (LDeltaangle + TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) div ANGLETOSKYUNIT;
            if TRendererHires.detaillevel <= DL_NORMAL then
{$ELSEIF DEFINED(HEXEN)}
            LAngle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[LX] + LOffset) div ANGLETOSKYUNIT;
            TRendererColumnDrawers.dc_texturemod := 0;
            TRendererColumnDrawers.dc_mod := 0;
            TRendererColumnDrawers.dc_x := LX;
            TRendererData.R_GetDCs(TRendererSky.SkyTexture, LAngle);
            if TRendererHires.videomode = vm32bit then
{$ELSE}
            LAngle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) div ANGLETOSKYUNIT;
            if TRendererHires.detaillevel <= DL_NORMAL then
{$ENDIF}
            begin
{$IFDEF HEXEN}
              LSksize := TRendererCacheWalls.dc_columnsize;
              TDelphiRoutines.memcpy(@TRendererPlaneLocal.tempsource, TRendererColumnDrawers.dc_source32, (TRendererCacheWalls.dc_columnsize + 1) * 4)
{$ELSE}
              TRendererColumnDrawers.dc_texturemod := 0;
              TRendererColumnDrawers.dc_mod := 0;
{$ENDIF}
            end
            else
            begin
{$IF DEFINED(DOOM)}
              if LFlip then
                TRendererColumnDrawers.dc_texturemod := (((ANGLE_MAX - LDeltaangle - LDeltaangle - TRendererMain.viewangle - TRendererMain.xtoviewangle[LX]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT
              else
                TRendererColumnDrawers.dc_texturemod := (((LDeltaangle + LDeltaangle + TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
{$ELSEIF DEFINED(HEXEN)}
              LSksize := 200;
              TDelphiRoutines.memcpy(@TRendererPlaneLocal.tempsource, TRendererColumnDrawers.dc_source, 200);
            end;

            LAngle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[LX] + LOffset2) div ANGLETOSKYUNIT;
            if TRendererHires.detaillevel > DL_NORMAL then
            begin
              TRendererColumnDrawers.dc_texturemod := (((TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
{$ELSE}
              TRendererColumnDrawers.dc_texturemod := (((TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
{$ENDIF}
              TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
            end;
            TRendererColumnDrawers.dc_x := LX;
{$IF DEFINED(HERETIC)}
            TRendererData.R_GetDCs(TRendererSky.skytexture, LAngle);
            // Sky is allways drawn full bright,
            //  i.e. colormaps[0] is used.
            //  Because of this hack, sky is not affected
            //  by INVUL inverse mapping.
            // JVAL
            //  call skycolfunc(), not colfunc(), does not use colormaps!
{$ELSEIF DEFINED(HEXEN)}
            TRendererData.R_GetDCs(TRendererSky.Sky2Texture, LAngle);

            if TRendererHires.videomode = vm32bit then
            begin
              LDestl := @TRendererPlaneLocal.tempsource[0];
              for LK := 0 to LSksize do
              begin
                if LDestl^ = 0 then
                  LDestl^ := TRendererColumnDrawers.dc_source32[LK];
                inc(LDestl);
              end;
              TRendererColumnDrawers.dc_source32 := @TRendererPlaneLocal.tempsource;
            end
            else
              begin
              LDestb := @TRendererPlaneLocal.tempsource[0];
              for LK := 0 to 199 do
              begin
                if LDestb^ = 0 then
                  LDestb^ := TRendererColumnDrawers.dc_source[LK];
                inc(LDestb);
              end;
              TRendererColumnDrawers.dc_source := @TRendererPlaneLocal.tempsource;
            end;

{$ELSEIF DEFINED(STRIFE)}
            TRendererData.R_GetDCs(TRendererSky.skytexture, LAngle);
            // Sky is always drawn full bright,
            //  i.e. colormaps[0] is used.
            //  Because of this hack, sky is not affected
            //  by INVUL inverse mapping.
            // JVAL
            //  call skycolfunc(), not colfunc(), does not use colormaps!
{$ELSE}
            TRendererData.R_GetDCs(LSkytexture1, LAngle);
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

    if APl.special = 200 then
    begin
      LOffset := TRendererSky.Sky2ColumnOffset * 64;
      LSkytex := TRendererSky.Sky2Texture;
    end
    else
    begin
      LOffset := TRendererSky.Sky1ColumnOffset * 64;
      LSkytex := TRendererSky.SkyTexture;
    end;

    for LX := APl.minx to APl.maxx do
    begin
      TRendererColumnDrawers.dc_yl := APl.top[LX];
      if TRendererColumnDrawers.dc_yl < TRendererDraw.viewheight then
      begin
        TRendererColumnDrawers.dc_yh := APl.bottom[LX];

        if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
        begin
          LAngle := (TRendererMain.viewangle + TRendererMain.xtoviewangle[LX] + LOffset) div ANGLETOSKYUNIT;
          if TRendererHires.detaillevel <= DL_NORMAL then
          begin
            TRendererColumnDrawers.dc_texturemod := 0;
            TRendererColumnDrawers.dc_mod := 0;
          end
          else
          begin
            TRendererColumnDrawers.dc_texturemod := (((TRendererMain.viewangle + TRendererMain.xtoviewangle[LX]) mod ANGLETOSKYUNIT) * DC_HIRESFACTOR) div ANGLETOSKYUNIT;
            TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
          end;
          TRendererColumnDrawers.dc_x := LX;
          TRendererData.R_GetDCs(LSkytex, LAngle);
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
  TRendererData.R_GetDSs(APl.picnum);
{$IFDEF HEXEN}
  // JVAL SOS
  R_CalcPlaneOffsets(APl);
{$ENDIF}

  planeheightz := APl.height - TRendererMain.viewz;
  planeheight := abs(planeheightz);
  LLight := TDelphiRoutines._SHR(APl.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

  if LLight >= LIGHTLEVELS then
    LLight := LIGHTLEVELS - 1;

  if LLight < 0 then
    LLight := 0;

  if APl.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
  begin
    planezlight := @TRendererMain.fog_zlight[LLight];
    TRendererSpan32Drawers.ds_fog := true;
  end
  else
  begin
    planezlight := @TRendererMain.zlight[LLight];
    TRendererSpan32Drawers.ds_fog := false;
  end;
  TRendererSpan32Drawers.ds_llzindex := LLight;

  LStop := APl.maxx + 1;

  APl.top[LStop] := VISEND;
  APl.top[APl.minx - 1] := VISEND;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  xoffs := APl.xoffs;
  yoffs := APl.yoffs;
{$ENDIF}

  if APl.renderflags and SRF_RIPPLE <> 0 then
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

  TRendererSpanDrawers.ds_angle := APl.angle;
  if TRendererSpanDrawers.ds_angle <> 0 then
  begin
    TRendererSpanDrawers.ds_anglex := APl.anglex;
    TRendererSpanDrawers.ds_angley := APl.angley;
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
    for LX := APl.minx to LStop do
    begin
      R_MakeSpans(LX, APl.top[LX - 1], APl.bottom[LX - 1], APl.top[LX], APl.bottom[LX], @TRendererPlaneMappers.R_MapPlaneAngle);
    end;
  end
  else
  begin
    for LX := APl.minx to LStop do
    begin
      R_MakeSpans(LX, APl.top[LX - 1], APl.bottom[LX - 1], APl.top[LX], APl.bottom[LX], @TRendererPlaneMappers.R_MapPlane);
    end;
  end;

  if Assigned(TRendererSpanDrawers.ds_source) then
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
  LI: integer;
begin
  for LI := 0 to lastvisplane - 1 do
  begin
    TDelphiRoutines.memset(@visplanes[LI].top[-1], iVISEND, (2 + TGameDefState.SCREENWIDTH) * SizeOf(visindex_t));
    TDelphiRoutines.memset(@visplanes[LI].bottom[-1], 0, (2 + TGameDefState.SCREENWIDTH) * SizeOf(visindex_t));
{$IFDEF DOOM}
{$IFDEF DEBUG}
    TRendererDebug.R_DebugCheckVisPlane(visplanes[LI].top, visplanes[LI].bottom, visplanes[LI].minx,
      visplanes[LI].maxx);
{$ENDIF}
{$ENDIF}
  end;
end;
{$ENDIF}

end.
