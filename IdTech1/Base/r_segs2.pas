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
//  DESCRIPTION:
//   Seg rendering loops, fixed point & double precision
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_segs2;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  r_defs,
  DelphiDoom.Renderer.Intf,
  DelphiDoom.Renderer.Types;

type
  drawsegfunc_t = procedure(const pds: Pdrawseg_t);

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSegs2 = class sealed
  public
    class var
      rw_scale_dbl: double;
      rw_scalestep_dbl: double;
      worldhigh_dbl: double;
      worldlow_dbl: double;
      pixhigh_dbl: double;
      pixlow_dbl: double;
      pixhighstep_dbl: double;
      pixlowstep_dbl: double;
      topfrac_dbl: double;
      topstep_dbl: double;
      bottomfrac_dbl: double;
      bottomstep_dbl: double;
      f_RenderSegLoop_dbl_3dFloors_Vis: drawsegfunc_t;
      f_RenderSegLoop_dbl_Vis: drawsegfunc_t;
      f_RenderSegLoop_dbl_3dFloors: drawsegfunc_t;
      f_RenderSegLoop_dbl: PProcedure;
      f_RenderSegLoop_3dFloors_Vis: drawsegfunc_t;
      f_RenderSegLoop_Vis: drawsegfunc_t;
      f_RenderSegLoop_3dFloors: drawsegfunc_t;
      f_RenderSegLoop: PProcedure;
      f_RenderSegLoop_dbl_3dFloors_Vis_SO: drawsegfunc_t;
      f_RenderSegLoop_dbl_Vis_SO: drawsegfunc_t;
      f_RenderSegLoop_dbl_3dFloors_SO: drawsegfunc_t;
      f_RenderSegLoop_dbl_SO: PProcedure;
      f_RenderSegLoop_3dFloors_Vis_SO: drawsegfunc_t;
      f_RenderSegLoop_Vis_SO: drawsegfunc_t;
      f_RenderSegLoop_3dFloors_SO: drawsegfunc_t;
      f_RenderSegLoop_SO: PProcedure;
  public
    //==============================================================================
    //
    // R_CalcSectors
    //
    //==============================================================================
    /// <summary>
    ///   Measures the sector heights of the level: gathers all floor and ceiling heights and asks the level precalc
    ///   service for the lowest floor, the highest ceiling and whether the level needs tall walls; stores them in
    ///   lowestfloor, highestceiling and level_needs_tall_walls, which R_SetDrawSegFunctions uses.
    /// </summary>
    class procedure R_CalcSectors; static;
    //==============================================================================
    //
    // R_PrecalcSegs
    //
    //==============================================================================
    /// <summary>
    ///   Computes for every seg of the level its length in map units and its inverse by passing the vertex
    ///   coordinates to the level precalc service, and stores them in the map_length and inv_length fields used later
    ///   by R_DistToSeg and R_CalcSegOffset.
    /// </summary>
    class procedure R_PrecalcSegs; static;
    //==============================================================================
    //
    // R_ConfigureLevelPrecalc
    //
    //==============================================================================
    /// <summary>
    ///   Receives from the composition root the level precalc service (IRendererLevelPrecalc) used by R_CalcSectors
    ///   and R_PrecalcSegs; calling them before it is configured stops the game with I_Error.
    /// </summary>
    class procedure R_ConfigureLevelPrecalc(const APrecalc: IRendererLevelPrecalc); static;
    //==============================================================================
    //
    // R_DistToSeg
    //
    //==============================================================================
    /// <summary>
    ///   Returns the absolute distance in fixed units from the view point to the line of seg (the fix of entryway for
    ///   wiggling tall sectors): the plain difference for horizontal and vertical segs, otherwise the cross product
    ///   scaled by inv_length (the same result as the 32 bit FPU on 64 bit builds).
    /// </summary>
    class function R_DistToSeg(const seg: Pseg_t): fixed_t; static;
    //==============================================================================
    //
    // R_CalcSegOffset
    //
    //==============================================================================
    /// <summary>
    ///   Returns the absolute distance of the view point projection along seg from its first vertex, using the dot
    ///   product scaled by inv_length; used to compute the horizontal texture offset of a wall in the double
    ///   precision wall renderer.
    /// </summary>
    class function R_CalcSegOffset(const seg: Pseg_t): fixed_t; static;
    //==============================================================================
    // R_SetUpDrawSegLists
    //
    // JVAL 20180110
    // Screen orientation for drawsegs and vissprites
    //
    //==============================================================================
    /// <summary>
    ///   Builds the lookup lists of drawsegs for the frame, after the BSP walk: splits the view width in slices (and
    ///   in finer overlapping slices when there are more than MANY_DRAWSEGS drawsegs) and puts each drawseg that has
    ///   a silhouette, masked or thick texture column in the left, right and slice lists it overlaps. Sprites then
    ///   fetch only nearby segs with R_GetDrawsegsForRange.
    /// </summary>
    class procedure R_SetUpDrawSegLists; static;
    //==============================================================================
    //
    // R_GetDrawsegsForVissprite
    //
    //==============================================================================
    /// <summary>
    ///   Returns in fdrawsegs and fcnt the list of drawsegs that can cover the columns of the vissprite fvis, by
    ///   calling R_GetDrawsegsForRange with its x1 and x2.
    /// </summary>
    class procedure R_GetDrawsegsForVissprite(const fvis: Pvissprite_t; var fdrawsegs: Pdrawsegsbuffer_t; var fcnt: integer); static;
    //==============================================================================
    //
    // R_GetDrawsegsForRange
    //
    //==============================================================================
    /// <summary>
    ///   Picks the smallest prepared list of drawsegs that contains the screen columns x1 to x2 (swapped if
    ///   reversed): one of the fine slices if the range fits, then the other slice sets, then the left or right half
    ///   list, and sets fdrawsegs and fcnt to it.
    /// </summary>
    class procedure R_GetDrawsegsForRange(x1, x2: integer; var fdrawsegs: Pdrawsegsbuffer_t; var fcnt: integer); static;
    //==============================================================================
    //
    // R_SetDrawSegFunctions
    //
    //==============================================================================
    /// <summary>
    ///   Chooses, for the current frame, which of the sixteen wall rendering loops (f_RenderSegLoop and its dbl,
    ///   3dFloors, Vis and SO variants) to call, by testing whether the level needs tall walls, the video mode (32
    ///   bit or 8 bit), the optimized column rendering option and whether the z buffer is active.
    /// </summary>
    class procedure R_SetDrawSegFunctions; static;
  end;

implementation

uses
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.X87Double,
{$ENDIF}
  doomtype,
  doomdef,
  i_system,
  p_setup,
  r_bsp,
  r_column,
  r_tallcolumn,
  r_data,
  r_draw,
  r_segs,
  r_plane,
  r_main,
  r_hires,
  r_cache_walls,
  r_wall8,
  r_wall32,
  r_3dfloors,
  r_range,
  r_zbuffer,
{$IFDEF DEBUG}
  r_debug,
{$ENDIF}
  tables;

//==============================================================================
//
// R_RenderSegLoop
// Draws zero, one, or two textures (and possibly a masked texture) for walls.
// Can draw or mark the starting pixel of floor and ceiling textures.
//
// CALLED: CORE LOOPING ROUTINE.
//
//==============================================================================

const
  NUM_DRAWSEGS_SLICES = 4;
  NUM_DRAWSEGS_SLICES2 = 8;
  NUM_DRAWSEGS_SLICES3 = 32;
  MANY_DRAWSEGS = 2048;

type
  ds_slice_t = record
    start, finish: integer;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSegs2Local = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      level_precalc: IRendererLevelPrecalc = nil;
    class var
      // Split drawseg list to speed up vissprite drawing
      // Left screen drawsegs
      ldrawsegs: array[0..MAXDRAWSEGS - 1] of Pdrawseg_t;
      lds_p: integer;
      // Right screen drawsegs
      rdrawsegs: array[0..MAXDRAWSEGS - 1] of Pdrawseg_t;
      rds_p: integer;
      // Further slices
      sdrawsegs: array[0..NUM_DRAWSEGS_SLICES - 1] of array[0..MAXDRAWSEGS - 1] of Pdrawseg_t;
      sds_p: array [0..NUM_DRAWSEGS_SLICES - 1] of integer;
      ds_slices: array[0..NUM_DRAWSEGS_SLICES - 1] of ds_slice_t;
      ds_range: integer;
      s2drawsegs: array[0..NUM_DRAWSEGS_SLICES2 - 1] of array[0..MAXDRAWSEGS - 1] of Pdrawseg_t;
      s2ds_p: array [0..NUM_DRAWSEGS_SLICES2 - 1] of integer;
      ds2_slices: array[0..NUM_DRAWSEGS_SLICES2 - 1] of ds_slice_t;
      ds2_range: integer;
      s3drawsegs: array[0..NUM_DRAWSEGS_SLICES3 - 1] of array[0..MAXDRAWSEGS - 1] of Pdrawseg_t;
      s3ds_p: array [0..NUM_DRAWSEGS_SLICES3 - 1] of integer;
      ds3_slices: array[0..NUM_DRAWSEGS_SLICES3 - 1] of ds_slice_t;
      ds3_range: integer;
  public
    class procedure R_RenderSegLoop8; static;
    class procedure R_RenderSegLoop8Optimized; static;
    class procedure R_RenderSegLoop32; static;
    class procedure R_RenderSegLoop32Optimized; static;
    class procedure R_RenderSegLoop8_dbl; static;
    class procedure R_RenderSegLoop8Optimized_dbl; static;
    class procedure R_RenderSegLoop32_dbl; static;
    class procedure R_RenderSegLoop32Optimized_dbl; static;
    class procedure R_RenderSegLoop8_3dFloors(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_3dFloors_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Vis(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Z; static;
    class procedure R_RenderSegLoop8Optimized_Z; static;
    class procedure R_RenderSegLoop32_Z; static;
    class procedure R_RenderSegLoop32Optimized_Z; static;
    class procedure R_RenderSegLoop8_dbl_Z; static;
    class procedure R_RenderSegLoop8Optimized_dbl_Z; static;
    class procedure R_RenderSegLoop32_dbl_Z; static;
    class procedure R_RenderSegLoop32Optimized_dbl_Z; static;
    class procedure R_RenderSegLoop8_3dFloors_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_3dFloors_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_TW; static;
    class procedure R_RenderSegLoop8Optimized_TW; static;
    class procedure R_RenderSegLoop32_TW; static;
    class procedure R_RenderSegLoop32Optimized_TW; static;
    class procedure R_RenderSegLoop8_dbl_TW; static;
    class procedure R_RenderSegLoop8Optimized_dbl_TW; static;
    class procedure R_RenderSegLoop32_dbl_TW; static;
    class procedure R_RenderSegLoop32Optimized_dbl_TW; static;
    class procedure R_RenderSegLoop8_3dFloors_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_3dFloors_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Z_TW; static;
    class procedure R_RenderSegLoop8Optimized_Z_TW; static;
    class procedure R_RenderSegLoop32_Z_TW; static;
    class procedure R_RenderSegLoop32Optimized_Z_TW; static;
    class procedure R_RenderSegLoop8_dbl_Z_TW; static;
    class procedure R_RenderSegLoop8Optimized_dbl_Z_TW; static;
    class procedure R_RenderSegLoop32_dbl_Z_TW; static;
    class procedure R_RenderSegLoop32Optimized_dbl_Z_TW; static;
    class procedure R_RenderSegLoop8_3dFloors_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_SO; static;
    class procedure R_RenderSegLoop8Optimized_SO; static;
    class procedure R_RenderSegLoop32_SO; static;
    class procedure R_RenderSegLoop32Optimized_SO; static;
    class procedure R_RenderSegLoop8_dbl_SO; static;
    class procedure R_RenderSegLoop8Optimized_dbl_SO; static;
    class procedure R_RenderSegLoop32_dbl_SO; static;
    class procedure R_RenderSegLoop32Optimized_dbl_SO; static;
    class procedure R_RenderSegLoop8_3dFloors_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_3dFloors_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Z_SO; static;
    class procedure R_RenderSegLoop8Optimized_Z_SO; static;
    class procedure R_RenderSegLoop32_Z_SO; static;
    class procedure R_RenderSegLoop32Optimized_Z_SO; static;
    class procedure R_RenderSegLoop8_dbl_Z_SO; static;
    class procedure R_RenderSegLoop8Optimized_dbl_Z_SO; static;
    class procedure R_RenderSegLoop32_dbl_Z_SO; static;
    class procedure R_RenderSegLoop32Optimized_dbl_Z_SO; static;
    class procedure R_RenderSegLoop8_3dFloors_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_TW_SO; static;
    class procedure R_RenderSegLoop8Optimized_TW_SO; static;
    class procedure R_RenderSegLoop32_TW_SO; static;
    class procedure R_RenderSegLoop32Optimized_TW_SO; static;
    class procedure R_RenderSegLoop8_dbl_TW_SO; static;
    class procedure R_RenderSegLoop8Optimized_dbl_TW_SO; static;
    class procedure R_RenderSegLoop32_dbl_TW_SO; static;
    class procedure R_RenderSegLoop32Optimized_dbl_TW_SO; static;
    class procedure R_RenderSegLoop8_3dFloors_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Z_TW_SO; static;
    class procedure R_RenderSegLoop8Optimized_Z_TW_SO; static;
    class procedure R_RenderSegLoop32_Z_TW_SO; static;
    class procedure R_RenderSegLoop32Optimized_Z_TW_SO; static;
    class procedure R_RenderSegLoop8_dbl_Z_TW_SO; static;
    class procedure R_RenderSegLoop8Optimized_dbl_Z_TW_SO; static;
    class procedure R_RenderSegLoop32_dbl_Z_TW_SO; static;
    class procedure R_RenderSegLoop32Optimized_dbl_Z_TW_SO; static;
    class procedure R_RenderSegLoop8_3dFloors_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8_dbl_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32_dbl_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class procedure R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t); static;
    class function R_LevelPrecalc: IRendererLevelPrecalc; static;
    class procedure R_SetDrawSegToLists(const pds: Pdrawseg_t); static;
  end;

//==============================================================================
//
// R_RenderSegLoop8
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Vis(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Vis(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Vis
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Z;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Z;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Z;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Z;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Z;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Z;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Z;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Z;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Vis_Z(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_Z(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Vis_Z(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_Z(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_Z(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_Z(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_Z(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_Z(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
// R_RenderSegLoop8_TW
//
////////////////////////////////////////////////////////////////////////////////
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Vis_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Vis_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Z_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Z_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Z_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Z_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Z_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Z_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Z_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Z_TW;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Vis_Z_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_Z_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Vis_Z_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_Z_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_Z_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_Z_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_Z_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_Z_TW(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_TW
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_TW(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$UNDEF SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Vis_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Vis_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Z_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Z_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Z_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Z_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Z_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Z_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Z_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Z_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Vis_Z_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_Z_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Vis_Z_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_Z_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_Z_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_Z_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_Z_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_Z_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$UNDEF TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
// R_RenderSegLoop8_TW_SO
//
////////////////////////////////////////////////////////////////////////////////
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Vis_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Vis_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$UNDEF USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Z_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Z_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Z_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Z_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Z_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Z_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Z_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Z_TW_SO;
{$UNDEF FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$UNDEF FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
// R_RenderSegLoop8_Vis_Z_TW_SO
//
////////////////////////////////////////////////////////////////////////////////
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$UNDEF FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_3dFloors_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_3dFloors_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_3dFloors_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_3dFloors_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$UNDEF USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop8_dbl_3dFloors_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop8.inc}

//==============================================================================
//
// R_RenderSegLoop32_dbl_3dFloors_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$UNDEF RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

//==============================================================================
//
// R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_TW_SO
//
//==============================================================================
class procedure TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_TW_SO(const pds: Pdrawseg_t);
{$DEFINE FLOORS3D}
{$DEFINE FLOORS3DVIS}
{$DEFINE RENDERSEGOPTIMIZED}
{$DEFINE USEDOUBLE}
{$DEFINE USEZBUFFER}
{$DEFINE TALL_WALL}
{$DEFINE SPECIALOFFSETS}
{$I R_RenderSegLoop32.inc}

var
  lowestfloor: fixed_t;
  highestceiling: fixed_t;
  level_needs_tall_walls: boolean;

//==============================================================================
//
// R_SetDrawSegFunctions
//
//==============================================================================
class procedure TRendererSegs2.R_SetDrawSegFunctions;
begin
  if level_needs_tall_walls then
  begin
    if TRendererHires.videomode = vm32bit then
    begin
      if TRendererHires.optimizedcolumnrendering then
      begin
        if TRendererZBuffer.zbufferactive then
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_TW;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_Z_TW;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Z_TW;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Z_TW;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_Z_TW;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_Z_TW;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Z_TW;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop32Optimized_Z_TW;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_TW_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_Z_TW_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Z_TW_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Z_TW_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_Z_TW_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_Z_TW_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Z_TW_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_Z_TW_SO;
        end
        else
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_TW;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_TW;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_TW;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_TW;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_TW;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_TW;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_TW;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop32Optimized_TW;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_TW_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_TW_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_TW_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_TW_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_TW_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_TW_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_TW_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_TW_SO;
        end;
      end
      else
      begin
        if TRendererZBuffer.zbufferactive then
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_Z_TW;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_Z_TW;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Z_TW;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop32_dbl_Z_TW;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_Z_TW;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop32_Vis_Z_TW;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Z_TW;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop32_Z_TW;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_Z_TW_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_Z_TW_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Z_TW_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_Z_TW_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_Z_TW_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_Vis_Z_TW_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Z_TW_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop32_Z_TW_SO;
        end
        else
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_TW;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_TW;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_TW;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop32_dbl_TW;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_TW;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop32_Vis_TW;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_TW;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop32_TW;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_TW_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_TW_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_TW_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_TW_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_TW_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_Vis_TW_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_TW_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop32_TW_SO;
        end;
      end;
    end
    else
    begin
      if TRendererHires.optimizedcolumnrendering then
      begin
        if TRendererZBuffer.zbufferactive then
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_TW;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_Z_TW;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Z_TW;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Z_TW;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_Z_TW;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_Z_TW;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Z_TW;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop8Optimized_Z_TW;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_TW_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_Z_TW_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Z_TW_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Z_TW_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_Z_TW_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_Z_TW_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Z_TW_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_Z_TW_SO;
        end
        else
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_TW;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_TW;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_TW;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_TW;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_TW;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_TW;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_TW;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop8Optimized_TW;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_TW_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_TW_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_TW_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_TW_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_TW_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_TW_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_TW_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_TW_SO;
        end
      end
      else
      begin
        if TRendererZBuffer.zbufferactive then
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_Z_TW;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_Z_TW;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Z_TW;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop8_dbl_Z_TW;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_Z_TW;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop8_Vis_Z_TW;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Z_TW;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop8_Z_TW;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_Z_TW_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_Z_TW_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Z_TW_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_Z_TW_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_Z_TW_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_Vis_Z_TW_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Z_TW_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop8_Z_TW_SO;
        end
        else
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_TW;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_TW;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_TW;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop8_dbl_TW;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_TW;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop8_Vis_TW;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_TW;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop8_TW;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_TW_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_TW_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_TW_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_TW_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_TW_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_Vis_TW_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_TW_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop8_TW_SO;
        end;
      end;
    end;
    end
    else
    begin
    if TRendererHires.videomode = vm32bit then
    begin
      if TRendererHires.optimizedcolumnrendering then
      begin
        if TRendererZBuffer.zbufferactive then
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_Z;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Z;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Z;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_Z;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_Z;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Z;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop32Optimized_Z;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_Z_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_Z_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Z_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Z_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_Z_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_Z_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Z_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_Z_SO;
        end
        else
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop32Optimized;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_Vis_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_Vis_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_3dFloors_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_dbl_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_Vis_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_Vis_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_3dFloors_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop32Optimized_SO;
        end;
      end
      else
      begin
        if TRendererZBuffer.zbufferactive then
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_Z;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_Z;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Z;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop32_dbl_Z;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_Z;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop32_Vis_Z;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Z;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop32_Z;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_Z_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_Z_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Z_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_Z_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_Z_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_Vis_Z_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Z_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop32_Z_SO;
        end
        else
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop32_dbl;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop32_Vis;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop32_3dFloors;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop32;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_Vis_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_Vis_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_3dFloors_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop32_dbl_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_Vis_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop32_Vis_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop32_3dFloors_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop32_SO;
        end;
      end;
    end
    else
    begin
      if TRendererHires.optimizedcolumnrendering then
      begin
        if TRendererZBuffer.zbufferactive then
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_Z;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Z;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Z;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_Z;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_Z;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Z;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop8Optimized_Z;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_Z_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_Z_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Z_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Z_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_Z_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_Z_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Z_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_Z_SO;
        end
        else
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop8Optimized;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_Vis_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_Vis_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_3dFloors_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_dbl_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_Vis_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_Vis_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_3dFloors_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop8Optimized_SO;
        end
      end
      else
      begin
        if TRendererZBuffer.zbufferactive then
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_Z;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_Z;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Z;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop8_dbl_Z;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_Z;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop8_Vis_Z;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Z;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop8_Z;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_Z_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_Z_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Z_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_Z_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_Z_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_Vis_Z_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Z_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop8_Z_SO;
        end
        else
        begin
          f_RenderSegLoop_dbl_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis;
          f_RenderSegLoop_dbl_Vis := TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis;
          f_RenderSegLoop_dbl_3dFloors := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors;
          f_RenderSegLoop_dbl := TRendererSegs2Local.R_RenderSegLoop8_dbl;
          f_RenderSegLoop_3dFloors_Vis := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis;
          f_RenderSegLoop_Vis := TRendererSegs2Local.R_RenderSegLoop8_Vis;
          f_RenderSegLoop_3dFloors := TRendererSegs2Local.R_RenderSegLoop8_3dFloors;
          f_RenderSegLoop := TRendererSegs2Local.R_RenderSegLoop8;
          f_RenderSegLoop_dbl_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_Vis_SO;
          f_RenderSegLoop_dbl_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_Vis_SO;
          f_RenderSegLoop_dbl_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_3dFloors_SO;
          f_RenderSegLoop_dbl_SO := TRendererSegs2Local.R_RenderSegLoop8_dbl_SO;
          f_RenderSegLoop_3dFloors_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_Vis_SO;
          f_RenderSegLoop_Vis_SO := TRendererSegs2Local.R_RenderSegLoop8_Vis_SO;
          f_RenderSegLoop_3dFloors_SO := TRendererSegs2Local.R_RenderSegLoop8_3dFloors_SO;
          f_RenderSegLoop_SO := TRendererSegs2Local.R_RenderSegLoop8_SO;
        end;
      end;
    end;
  end;
end;

//==============================================================================
//
// R_ConfigureLevelPrecalc
// The measures of the level of IdTech1\Renderer, given by the composition root
//
//==============================================================================
class procedure TRendererSegs2.R_ConfigureLevelPrecalc(const APrecalc: IRendererLevelPrecalc);
begin
  TRendererSegs2Local.level_precalc := APrecalc;
end;

//==============================================================================
//
// R_LevelPrecalc
//
//==============================================================================
class function TRendererSegs2Local.R_LevelPrecalc: IRendererLevelPrecalc;
begin
  if not Assigned(level_precalc) then
    I_Error('R_LevelPrecalc(): R_ConfigureLevelPrecalc() was not called');
  result := level_precalc;
end;

//==============================================================================
//
// R_CalcSectors
//
//==============================================================================
class procedure TRendererSegs2.R_CalcSectors;
var
  i: integer;
  floorheights: TArray<Integer>;
  ceilingheights: TArray<Integer>;
  heights: TRendererHeightRange;
begin
  SetLength(floorheights, TSetupBaseRoutines.numsectors);
  SetLength(ceilingheights, TSetupBaseRoutines.numsectors);
  for i := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    floorheights[i] := TSetupBaseRoutines.sectors[i].floorheight;
    ceilingheights[i] := TSetupBaseRoutines.sectors[i].ceilingheight;
  end;

  heights := TRendererSegs2Local.R_LevelPrecalc.MeasureHeights(floorheights, ceilingheights);
  lowestfloor := heights.LowestFloor;
  highestceiling := heights.HighestCeiling;
  level_needs_tall_walls := heights.NeedsTallWalls;
end;

//==============================================================================
//
// R_PrecalcSegs
//
//==============================================================================
class procedure TRendererSegs2.R_PrecalcSegs;
var
  i: integer;
  startx: TArray<Integer>;
  starty: TArray<Integer>;
  endx: TArray<Integer>;
  endy: TArray<Integer>;
  maplength: TArray<Integer>;
  invlength: TArray<Double>;
  li: Pseg_t;
begin
  SetLength(startx, TSetupBaseRoutines.numsegs);
  SetLength(starty, TSetupBaseRoutines.numsegs);
  SetLength(endx, TSetupBaseRoutines.numsegs);
  SetLength(endy, TSetupBaseRoutines.numsegs);
  SetLength(maplength, TSetupBaseRoutines.numsegs);
  SetLength(invlength, TSetupBaseRoutines.numsegs);
  for i := 0 to TSetupBaseRoutines.numsegs - 1 do
  begin
    li := @TSetupBaseRoutines.segs[i];
    startx[i] := li.v1.x;
    starty[i] := li.v1.y;
    endx[i] := li.v2.x;
    endy[i] := li.v2.y;
  end;

  TRendererSegs2Local.R_LevelPrecalc.MeasureSegments(startx, starty, endx, endy, maplength, invlength);

  for i := 0 to TSetupBaseRoutines.numsegs - 1 do
  begin
    li := @TSetupBaseRoutines.segs[i];
    li.map_length := maplength[i];
    li.inv_length := invlength[i];
  end;
end;

//==============================================================================
//
// R_DistToSeg by entryway
//
// https://www.doomworld.com/forum/topic/70288-dynamic-wiggletall-sector-fix-for-fixed-point-software-renderer/?do=findComment&comment=1340433
//
//==============================================================================
class function TRendererSegs2.R_DistToSeg(const seg: Pseg_t): fixed_t;
var
  dx, dy, dx1, dy1: double;
begin
  if seg.v1.y = seg.v2.y then
  begin
    result := TRendererMain.viewy - seg.v1.y;
    if result < 0 then
      result := -result;
    exit;
  end;

  if seg.v1.x = seg.v2.x then
  begin
    result := TRendererMain.viewx - seg.v1.x;
    if result < 0 then
      result := -result;
    exit;
  end;

  dx := seg.v2.x - seg.v1.x;
  dy := seg.v2.y - seg.v1.y;
  dx1 := TRendererMain.viewx - seg.v1.x;
  dy1 := TRendererMain.viewy - seg.v1.y;
{$IFDEF CPUX86}
  result := round((dy * dx1 - dx * dy1) * seg.inv_length);
{$ELSE}
  // the same number as the 32 bit FPU (issue #40)
  result := TX87Double.RoundScaledCross(dy, dx1, -dx, dy1, seg.inv_length);
{$ENDIF}
  if result < 0 then
    result := -result;
end;

//==============================================================================
//
// R_CalcSegOffset
//
//==============================================================================
class function TRendererSegs2.R_CalcSegOffset(const seg: Pseg_t): fixed_t;
var
  dx, dy, dx1, dy1: double;
begin
  dx := seg.v2.x - seg.v1.x;
  dy := seg.v2.y - seg.v1.y;
  dx1 := TRendererMain.viewx - seg.v1.x;
  dy1 := TRendererMain.viewy - seg.v1.y;
{$IFDEF CPUX86}
  result := round((dx * dx1 + dy * dy1) * seg.inv_length);
{$ELSE}
  result := TX87Double.RoundScaledCross(dx, dx1, dy, dy1, seg.inv_length);
{$ENDIF}
  if result < 0 then
    result := -result;
end;

// JVAL 20180110
//==============================================================================
//
// R_SetDrawSegToLists
//
//==============================================================================
class procedure TRendererSegs2Local.R_SetDrawSegToLists(const pds: Pdrawseg_t);
var
  i: integer;
begin
  // JVAL: 20220306 - New field, precalculates (::silhouette = 0) and (::maskedtexturecol = nil) and (::thicksidecol = nil)
  pds.maskedquery := (pds.silhouette = 0) and (pds.maskedtexturecol = nil) and (not Assigned(pds.thicksidecol)); // stile-ok: S14 with Assigned() the compiler emits more code
  if pds.maskedquery then
    exit; // JVAL: nothing to do

// Right screen list
  if pds.x2 >= TRendererMain.centerx then
  begin
    rdrawsegs[rds_p] := pds;
    inc(rds_p);
  end;

// Left screen list
  if pds.x1 <= TRendererMain.centerx then
  begin
    ldrawsegs[lds_p] := pds;
    inc(lds_p);
  end;

// Small lists
  for i := 0 to NUM_DRAWSEGS_SLICES - 1 do
  begin
    if pds.x1 <= ds_slices[i].finish then
      if pds.x2 >= ds_slices[i].start then
      begin
      // Found a small list
      // The pds drawseg is a part of small list
        sdrawsegs[i][sds_p[i]] := pds;
        inc(sds_p[i]);
      end;
  end;

  if ds2_range > 0 then
    for i := 0 to NUM_DRAWSEGS_SLICES2 - 1 do
    begin
      if pds.x1 <= ds2_slices[i].finish then
        if pds.x2 >= ds2_slices[i].start then
        begin
        // Found a small list
        // The pds drawseg is a part of small list
          s2drawsegs[i][s2ds_p[i]] := pds;
          inc(s2ds_p[i]);
        end;
    end;

  if ds3_range > 0 then
    for i := 0 to NUM_DRAWSEGS_SLICES3 - 1 do
    begin
      if pds.x1 <= ds3_slices[i].finish then
        if pds.x2 >= ds3_slices[i].start then
        begin
        // Found a small list
        // The pds drawseg is a part of small list
          s3drawsegs[i][s3ds_p[i]] := pds;
          inc(s3ds_p[i]);
        end;
    end;
end;

//==============================================================================
//
// R_SetUpDrawSegLists
//
//==============================================================================
class procedure TRendererSegs2.R_SetUpDrawSegLists;
var
  i: integer;
begin
// Initialize the size of each drawseg list
  TRendererSegs2Local.lds_p := 0;
  TRendererSegs2Local.rds_p := 0;

// Create the ds_slices ranges
  for i := 0 to NUM_DRAWSEGS_SLICES - 1 do
    TRendererSegs2Local.sds_p[i] := 0;
  TRendererSegs2Local.ds_range := TRendererDraw.viewwidth div NUM_DRAWSEGS_SLICES;
  TRendererSegs2Local.ds_slices[0].start := 0;
  for i := 1 to NUM_DRAWSEGS_SLICES - 1 do
    TRendererSegs2Local.ds_slices[i].start := TRendererSegs2Local.ds_range * i;
  for i := 0 to NUM_DRAWSEGS_SLICES - 2 do
    TRendererSegs2Local.ds_slices[i].finish := TRendererSegs2Local.ds_slices[i + 1].start - 1;
  TRendererSegs2Local.ds_slices[NUM_DRAWSEGS_SLICES - 1].finish := TRendererDraw.viewwidth;

// Create the ds2_slices & ds3_slices ranges
  if TRendererBsp.ds_p > MANY_DRAWSEGS then
  begin
    //ds2_slices
    for i := 0 to NUM_DRAWSEGS_SLICES2 - 1 do
      TRendererSegs2Local.s2ds_p[i] := 0;
    TRendererSegs2Local.ds2_range := TRendererDraw.viewwidth div NUM_DRAWSEGS_SLICES2;
    TRendererSegs2Local.ds2_slices[0].start := 0;
    for i := 1 to NUM_DRAWSEGS_SLICES2 - 1 do
      TRendererSegs2Local.ds2_slices[i].start := TRendererSegs2Local.ds2_range * i;
    for i := 0 to NUM_DRAWSEGS_SLICES2 - 2 do
      TRendererSegs2Local.ds2_slices[i].finish := TRendererSegs2Local.ds2_slices[i + 1].start - 1;
    TRendererSegs2Local.ds2_slices[NUM_DRAWSEGS_SLICES2 - 1].finish := TRendererDraw.viewwidth;
    //ds3_slices
    for i := 0 to NUM_DRAWSEGS_SLICES3 - 1 do
      TRendererSegs2Local.s3ds_p[i] := 0;
    TRendererSegs2Local.ds3_range := TRendererDraw.viewwidth div (NUM_DRAWSEGS_SLICES3 div 2);
    TRendererSegs2Local.ds3_slices[0].start := 0;
    for i := 1 to NUM_DRAWSEGS_SLICES3 - 1 do
      TRendererSegs2Local.ds3_slices[i].start := (TRendererSegs2Local.ds3_range div 2) * i;
    for i := 0 to NUM_DRAWSEGS_SLICES3 - 2 do
      TRendererSegs2Local.ds3_slices[i].finish := TRendererSegs2Local.ds3_slices[i].start + TRendererSegs2Local.ds3_range;
    TRendererSegs2Local.ds3_slices[NUM_DRAWSEGS_SLICES3 - 1].finish := TRendererDraw.viewwidth;
  end
  else
  begin
    TRendererSegs2Local.ds2_range := -1;
    TRendererSegs2Local.ds3_range := -1;
  end;

// Generate the drawseg lists
  for i := 0 to TRendererBsp.ds_p - 1 do
    TRendererSegs2Local.R_SetDrawSegToLists(TRendererBsp.drawsegs[i]);
end;

//==============================================================================
//
// R_GetDrawsegsForVissprite
//
//==============================================================================
class procedure TRendererSegs2.R_GetDrawsegsForVissprite(const fvis: Pvissprite_t; var fdrawsegs: Pdrawsegsbuffer_t; var fcnt: integer);
begin
  R_GetDrawsegsForRange(fvis.x1, fvis.x2, fdrawsegs, fcnt);
end;

//==============================================================================
//
// R_GetDrawsegsForRange
//
//==============================================================================
class procedure TRendererSegs2.R_GetDrawsegsForRange(x1, x2: integer; var fdrawsegs: Pdrawsegsbuffer_t; var fcnt: integer);
var
  i: integer;
  tmp: integer;
  dx: integer;
begin
  if x2 < x1 then
  begin
    tmp := x2;
    x2 := x1;
    x1 := tmp;
  end;

  dx := x2 - x1;

  if dx <= TRendererSegs2Local.ds3_range then // Quickly decide the posibility of fiting in a small list
  begin
    for i := 0 to NUM_DRAWSEGS_SLICES3 - 1 do
    begin
      // Check if we have a hit in a small list
      if x1 >= TRendererSegs2Local.ds3_slices[i].start then
        if x2 <= TRendererSegs2Local.ds3_slices[i].finish then
        begin // Found a small list
          fdrawsegs := @TRendererSegs2Local.s3drawsegs[i];
          fcnt := TRendererSegs2Local.s3ds_p[i];
          exit;
        end;
    end;
  end;

  if dx <= TRendererSegs2Local.ds2_range then // Quickly decide the posibility of fiting in a small list
  begin
    for i := 0 to NUM_DRAWSEGS_SLICES2 - 1 do
    begin
      // Check if we have a hit in a small list
      if x1 >= TRendererSegs2Local.ds2_slices[i].start then
        if x2 <= TRendererSegs2Local.ds2_slices[i].finish then
        begin // Found a small list
          fdrawsegs := @TRendererSegs2Local.s2drawsegs[i];
          fcnt := TRendererSegs2Local.s2ds_p[i];
          exit;
        end;
    end;
  end;

  if dx <= TRendererSegs2Local.ds_range then // Quickly decide the posibility of fiting in a small list
  begin
    for i := 0 to NUM_DRAWSEGS_SLICES - 1 do
    begin
      // Check if we have a hit in a small list
      if x1 >= TRendererSegs2Local.ds_slices[i].start then
        if x2 <= TRendererSegs2Local.ds_slices[i].finish then
        begin // Found a small list
          fdrawsegs := @TRendererSegs2Local.sdrawsegs[i];
          fcnt := TRendererSegs2Local.sds_p[i];
          exit;
        end;
    end;
  end;

// Check if we can fit to the left of right list
  if x2 < TRendererMain.centerx then
  begin
    fdrawsegs := @TRendererSegs2Local.ldrawsegs;
    fcnt := TRendererSegs2Local.lds_p;
    exit;
  end;
  if x1 > TRendererMain.centerx then
  begin
    fdrawsegs := @TRendererSegs2Local.rdrawsegs;
    fcnt := TRendererSegs2Local.rds_p;
    exit;
  end;

// No fit, use the entire drawseg list :)
  fdrawsegs := @TRendererBsp.drawsegs;
  fcnt := TRendererBsp.ds_p;
end;

end.
