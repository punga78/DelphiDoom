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
//  Refresh module, drawing LineSegs from BSP.
//  All the clipping: columns, horizontal spans, sky columns.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_segs;

{$I Doom32.inc}

interface

uses
  d_delphi,
  doomdef,
  m_fixed,
  tables,
  r_defs;

//
// regular wall
//


type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSegs = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      HEIGHTBITS: integer = 12;
      HEIGHTUNIT: integer = 1 shl 12;
      WORLDBITS: integer = 4;
      WORLDUNIT: integer = 1 shl 4;
    class var
      // issue #277: first, where the unit variable was (same address)
      r_fakecontrast: boolean;
      solidcol: packed array[0..MAXWIDTH - 1] of Byte;
      // angle to line origin
      rw_angle1: angle_t;
      rw_normalangle: angle_t;
      //
      // Regular world public
      //
      rw_distance: fixed_t;
      walllights: PBytePArray;
      rw_x: integer;
      rw_stopx: integer;
      rw_centerangle: angle_t;
      rw_offset: fixed_t;
      rw_offset_mid: fixed_t;
      rw_offset_bot: fixed_t;
      rw_offset_top: fixed_t;
      rw_scale: fixed_t;
      rw_scalestep: fixed_t;
      rw_midtexturemid: fixed_t;
      rw_toptexturemid: fixed_t;
      rw_bottomtexturemid: fixed_t;
      worldtop: integer;
      worldbottom: integer;
      worldhigh: integer;
      worldlow: integer;
      pixhigh: int64; // R_WiggleFix
      pixlow: int64; // R_WiggleFix
      pixhighstep: fixed_t;
      pixlowstep: fixed_t;
      topfrac: int64; // R_WiggleFix
      topstep: fixed_t;
      bottomfrac: int64; // R_WiggleFix
      bottomstep: fixed_t;
      maskedtexturecol: PSmallIntArray; // JVAL: declared in r_defs
      // True if any of the segs textures might be visible.
      segtextured: boolean;
      // False if the back side is the same plane.
      markfloor: boolean;
      markceiling: boolean;
      maskedtexture: boolean;
      toptexture: integer;
      bottomtexture: integer;
      midtexture: integer;
      rw_toptextureheight: integer;
      rw_bottomtextureheight: integer;
      rw_midtextureheight: integer;
      topwallcolfunc: PProcedure;
      bottomwallcolfunc: PProcedure;
      midwallcolfunc: PProcedure;
  public
    //==============================================================================
    //
    // R_RenderMaskedSegRange
    //
    //==============================================================================
    /// <summary>
    ///   Draws the masked (transparent) middle texture of the two sided wall stored in drawseg ds, for columns x1 to
    ///   x2. Called from the sprite renderer (r_things) when sorting sprites and masked walls back to front; it
    ///   computes light, scale and texture column per x and draws with the masked column function.
    /// </summary>
    class procedure R_RenderMaskedSegRange(const ADs: Pdrawseg_t; const AX1, AX2: integer); static;
    //==============================================================================
    //
    // R_StoreWallRange
    //
    //==============================================================================
    /// <summary>
    ///   Called by the BSP traversal with the screen columns start to stop that a wall seg covers: it skips columns
    ///   already solid, hands sloped lines to the slope renderer, otherwise allocates a drawseg, computes the scale,
    ///   top and bottom edges and texture columns, draws or stores the visible upper, middle and lower parts and
    ///   records the clipping and masked data used later by sprites.
    /// </summary>
    class procedure R_StoreWallRange(AStart: integer; AStop: integer); static;
    //==============================================================================
    //
    // R_NewDrawSeg
    //
    //==============================================================================
    /// <summary>
    ///   Returns the next free drawseg from the dynamically allocated buffers (allocating a new block in level memory
    ///   when needed) and clears its use_double flag; returns nil, with a warning once per map, when MAXDRAWSEGS is
    ///   reached.
    /// </summary>
    class function R_NewDrawSeg: Pdrawseg_t; static;
    //==============================================================================
    //
    // R_WiggleFix
    //
    //==============================================================================
    /// <summary>
    ///   Wiggle fix for the sector sec: from its ceiling to floor height it chooses a scale index and sets the
    ///   renderer scale clamp (max_rwscale) and the HEIGHTBITS, HEIGHTUNIT, WORLDBITS and WORLDUNIT values used by
    ///   the wall renderer, caching the index in the sector so a sector is evaluated only when its height changes.
    /// </summary>
    class procedure R_WiggleFix(ASec: Psector_t); static;
  end;

implementation

uses
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.X87Double,
{$ENDIF}
  i_system,
  g_game,
  r_bsp,
  doomdata,
  doomtype,
  p_setup, // JVAL: 3d floors
  r_3dfloors, // JVAL: 3d floors
  r_slopes, // JVAL: Slopes
  r_column,
  r_data,
  r_hires,
  r_main,
  r_things,
  r_plane,
  r_sky,
  r_scale,
  r_segs2,
{$IFDEF STRIFE}
  r_col_fz,
{$ENDIF}
  r_patch,
{$IFDEF DEBUG}
  r_debug,
{$ENDIF}
  z_zone;

const
  NUMDRAWSEGBUFFERS = 16;
  DRAWSEGBUFFERSIZE = MAXDRAWSEGS div NUMDRAWSEGBUFFERS;

type
  drawsegbuffer_t = array[0..DRAWSEGBUFFERSIZE - 1] of drawseg_t;
  Pdrawsegbuffer_t = ^drawsegbuffer_t;

  // the limits of R_WiggleFix (moved here: scale_values of TRendererSegsLocal uses it)
  wiggle_t = record
    clamp: integer;
    heightbits: integer;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSegsLocal = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      scale_values: array[0..8] of wiggle_t = (
        (clamp: 2048 * FRACUNIT; heightbits: 12),
        (clamp: 1024 * FRACUNIT; heightbits: 12),
        (clamp: 1024 * FRACUNIT; heightbits: 11),
        (clamp:  512 * FRACUNIT; heightbits: 11),
        (clamp:  512 * FRACUNIT; heightbits: 10),
        (clamp:  256 * FRACUNIT; heightbits: 10),
        (clamp:  256 * FRACUNIT; heightbits:  9),
        (clamp:  128 * FRACUNIT; heightbits:  9),
        (clamp:   64 * FRACUNIT; heightbits:  9)
      );
      rndsmap: integer = -1;
{$IFNDEF STRIFE}
      rndsepi: integer = -1;
{$ENDIF}
    class var
      lastheight: integer;
      // JVAL: Drawseg buffers
      drawsegbuffers: array[0..NUMDRAWSEGBUFFERS - 1] of Pdrawsegbuffer_t;
  public
    class procedure R_StoreWallRange_DBL(const APds: Pdrawseg_t; const AStart: integer; const AStop: integer); static;
  end;


//
// R_FixWiggle()
// Dynamic wall/texture rescaler, AKA "WiggleHack II"
//  by Kurt "kb1" Baumgardner ("kb")
//
//  [kb] When the rendered view is positioned, such that the viewer is
//   looking almost parallel down a wall, the result of the scale
//   calculation in R_ScaleFromGlobalAngle becomes very large. And, the
//   taller the wall, the larger that value becomes. If these large
//   values were used as-is, subsequent calculations would overflow
//   and crash the program.
//
//  Therefore, vanilla Doom clamps this scale calculation, preventing it
//   from becoming larger than 0x400000 (64*FRACUNIT). This number was
//   chosen carefully, to allow reasonably-tight angles, with reasonably
//   tall sectors to be rendered, within the limits of the fixed-point
//   math system being used. When the scale gets clamped, Doom cannot
//   properly render the wall, causing an undesirable wall-bending
//   effect that I call "floor wiggle".
//
//  Modern source ports offer higher video resolutions, which worsens
//   the issue. And, Doom is simply not adjusted for the taller walls
//   found in many PWADs.
//
//  WiggleHack II attempts to correct these issues, by dynamically
//   adjusting the fixed-point math, and the maximum scale clamp,
//   on a wall-by-wall basis. This has 2 effects:
//
//  1. Floor wiggle is greatly reduced and/or eliminated.
//  2. Overflow is not longer possible, even in levels with maximum
//     height sectors.
//
//  It is not perfect across all situations. Some floor wiggle can be
//   seen, and some texture strips may be slight misaligned in extreme
//   cases. These effects cannot be corrected without increasing the
//   precision of various renderer variables, and, possibly, suffering
//   a performance penalty.
//

//==============================================================================
//
// R_WiggleFix
//
//==============================================================================
class procedure TRendererSegs.R_WiggleFix(ASec: Psector_t);
var
  LHeight: integer;
begin
  LHeight := (ASec.ceilingheight - ASec.floorheight) shr FRACBITS;

  // disallow negative heights, force cache initialization
  if LHeight < 1 then
    LHeight := 1;

  // early out?
  if LHeight <> TRendererSegsLocal.lastheight then
  begin
    TRendererSegsLocal.lastheight := LHeight;

    // initialize, or handle moving sector
    if LHeight <> ASec.cachedheight then
    begin
      TRendererBsp.frontsector.cachedheight := LHeight;
      TRendererBsp.frontsector.scaleindex := 0;
      LHeight := LHeight shr 7;
      // calculate adjustment
      while true do
      begin
        LHeight := LHeight shr 1;
        if LHeight <> 0 then
          inc(TRendererBsp.frontsector.scaleindex)
        else
          break;
      end;
    end;

    // fine-tune renderer for this wall
    TRendererScales.max_rwscale := TRendererSegsLocal.scale_values[TRendererBsp.frontsector.scaleindex].clamp;
    HEIGHTBITS := TRendererSegsLocal.scale_values[TRendererBsp.frontsector.scaleindex].heightbits;
    HEIGHTUNIT := 1 shl HEIGHTBITS;
    WORLDBITS := 16 - HEIGHTBITS;
    WORLDUNIT := 1 shl WORLDBITS;
  end;
end;

// OPTIMIZE: closed two sided lines as single sided
//
// R_RenderMaskedSegRange
//
//==============================================================================
class procedure TRendererSegs.R_RenderMaskedSegRange(const ADs: Pdrawseg_t; const AX1, AX2: integer);
var
  LIndex: integer;
  LCol: Pcolumn_t;
  LLightnum: integer;
  LTexnum: integer;
  LI: integer;
  LUse32bittexture: boolean;
  LMc2height: integer;
  LTexturecolumn: integer;
  LT: double;
  LTexturemid_dbl: double;
  LSpryscale_dbl: double;
{$IFDEF DOOM_OR_STRIFE}
  LTempsec: sector_t;
{$ENDIF}
begin
  TRendererFixedColumns.R_DisableFixedColumn;
  // Calculate light table.
  // Use different light tables
  //   for horizontal / vertical / diagonal. Diagonal?
  // OPTIMIZE: get rid of LIGHTSEGSHIFT globally
  TRendererBsp.curline := ADs.curline;
  TRendererBsp.frontsector := TRendererBsp.curline.frontsector;
  TRendererBsp.backsector := TRendererBsp.curline.backsector;
  LTexnum := TRendererData.texturetranslation[TRendererBsp.curline.sidedef.midtexture];

  TRendererData.R_GetDCs(LTexnum, 0); // JVAL Also precache external texture if not loaded
  LUse32bittexture := (TRendererHires.videomode = vm32bit) and (integer(TRendererData.textures[LTexnum].texture32) > $1);
  if LUse32bittexture then
  begin
    LMc2height := TRendererData.textures[LTexnum].height;
{$IFNDEF HEXEN}
    if TRendererBsp.curline.linedef.renderflags and LRF_TRANSPARENT <> 0 then
      TRendererMain.colfunc := TRendererMain.averagecolfunc
{$IFDEF STRIFE}
    // villsa [STRIFE] render as transparent (25% or 75%?)
    else if TRendererBsp.curline.linedef.flags and ML_TRANSPARENT2 <> 0 then
      TRendererMain.colfunc := @TRendererColFzDrawers.R_DrawFuzzColumn2Hi32
    else if TRendererBsp.curline.linedef.flags and ML_TRANSPARENT1 <> 0 then
      TRendererMain.colfunc := @TRendererColFzDrawers.R_DrawFuzzColumn1Hi32
{$ENDIF}
    else
{$ENDIF}
      TRendererMain.colfunc := TRendererMain.maskedcolfunc2;
  end
  else
  begin
    LMc2height := 0;
{$IFNDEF HEXEN}
    if TRendererBsp.curline.linedef.renderflags and LRF_TRANSPARENT <> 0 then
      TRendererMain.colfunc := TRendererMain.averagecolfunc
{$IFDEF STRIFE}
    else if TRendererBsp.curline.linedef.flags and ML_TRANSPARENT2 <> 0 then
      TRendererMain.colfunc := TRendererMain.fuzzcolfunc2
    else if TRendererBsp.curline.linedef.flags and ML_TRANSPARENT1 <> 0 then
      TRendererMain.colfunc := TRendererMain.fuzzcolfunc1
{$ENDIF}
    else
{$ENDIF}
      TRendererMain.colfunc := TRendererMain.maskedcolfunc;
  end;

  LLightnum := TDelphiRoutines._SHR(
{$IFDEF DOOM_OR_STRIFE}TRendererBsp.R_FakeFlat(TRendererBsp.frontsector, @LTempsec, nil, nil, False).lightlevel
{$ELSE}TRendererBsp.frontsector.lightlevel
{$ENDIF},
        LIGHTSEGSHIFT) + TRendererMain.extralight;

  if TRendererSegs.r_fakecontrast then
    inc(LLightnum, TRendererBsp.curline.fakecontrastlight);

  if LLightnum < 0 then
    LLightnum := 0
  else if LLightnum >= LIGHTLEVELS then
    LLightnum := LIGHTLEVELS - 1;

  if TRendererBsp.curline.sidedef.sector.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
  begin
    walllights := @TRendererMain.fog_scalelight[LLightnum];
    TRendererColumnDrawers.dc_fog := true;
  end
  else
  begin
    walllights := @TRendererMain.scalelight[LLightnum];
    TRendererColumnDrawers.dc_fog := false;
  end;

  TRendererColumnDrawers.dc_llindex := LLightnum;

  maskedtexturecol := ADs.maskedtexturecol;

  if ADs.use_double then
  begin
    TRendererSegs2.rw_scalestep_dbl := ADs.scalestep_dbl;
{$IFDEF CPUX86}
    TRendererThings.spryscale := trunc(ADs.scale_dbl + (AX1 - ADs.x1) * TRendererSegs2.rw_scalestep_dbl);
{$ELSE}
    TRendererThings.spryscale := TX87Double.TruncMulAdd(ADs.scale_dbl, AX1 - ADs.x1, TRendererSegs2.rw_scalestep_dbl);
{$ENDIF}
  end
  else
  begin
    rw_scalestep := ADs.scalestep;
    TRendererThings.spryscale := ADs.scale1 + (AX1 - ADs.x1) * rw_scalestep;
  end;
  TRendererThings.mfloorclip := ADs.sprbottomclip;
  TRendererThings.mceilingclip := ADs.sprtopclip;

  // find positioning
  if TRendererBsp.curline.linedef.flags and ML_DONTPEGBOTTOM <> 0 then
  begin
    if TRendererBsp.frontsector.floorheight > TRendererBsp.backsector.floorheight then
      TRendererColumnDrawers.dc_texturemid := TRendererBsp.frontsector.floorheight
    else
      TRendererColumnDrawers.dc_texturemid := TRendererBsp.backsector.floorheight;
    TRendererColumnDrawers.dc_texturemid := TRendererColumnDrawers.dc_texturemid + TRendererData.textureheight[LTexnum] - TRendererMain.viewz;
  end
  else
  begin
    if TRendererBsp.frontsector.ceilingheight < TRendererBsp.backsector.ceilingheight then
      TRendererColumnDrawers.dc_texturemid := TRendererBsp.frontsector.ceilingheight
    else
      TRendererColumnDrawers.dc_texturemid := TRendererBsp.backsector.ceilingheight;
    TRendererColumnDrawers.dc_texturemid := TRendererColumnDrawers.dc_texturemid - TRendererMain.viewz;
  end;
  TRendererColumnDrawers.dc_texturemid := TRendererColumnDrawers.dc_texturemid + TRendererBsp.curline.sidedef.rowoffset + TRendererBsp.curline.sidedef.midrowoffset;
  LTexturemid_dbl := TRendererColumnDrawers.dc_texturemid / FRACUNIT;

  if Assigned(TRendererMain.fixedcolormap) then
    TRendererColumnDrawers.dc_colormap := TRendererMain.fixedcolormap;

  if TRendererHires.videomode = vm32bit then
  begin
    TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
    if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
      TRendererColumnDrawers.dc_lightlevel := -1
    else
      TRendererColumnDrawers.dc_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererColumnDrawers.dc_colormap);
  end;

  // draw the columns
  for LI := AX1 to AX2 do
  begin
    TRendererColumnDrawers.dc_x := LI;
    // calculate lighting
    if maskedtexturecol[TRendererColumnDrawers.dc_x] <> MAXSHORT then
    begin
      if not Assigned(TRendererMain.fixedcolormap) then
      begin
{$IFDEF HEXEN}
        if TRendererHires.videomode = vm32bit then
        begin
          if not TRendererMain.forcecolormaps or TRendererData.LevelUseFog then
{$ELSE}
        if not TRendererMain.forcecolormaps then
{$ENDIF}
        begin
          if TRendererThings.spryscale > 256 * FRACUNIT then
            LIndex := (TDelphiRoutines._SHR(TRendererThings.spryscale, HLL_LIGHTSCALESHIFT + 2) div TGameDefState.SCREENWIDTH) * 320
          else
            LIndex := (TDelphiRoutines._SHR(TRendererThings.spryscale, HLL_LIGHTSCALESHIFT + 2) * 320) div TGameDefState.SCREENWIDTH;
          if LIndex >= HLL_MAXLIGHTSCALE then
            LIndex := HLL_MAXLIGHTSCALE - 1
          else if LIndex < 0 then
            LIndex := 0;
          TRendererColumnDrawers.dc_lightlevel := TRendererMain.scalelightlevels[TRendererColumnDrawers.dc_llindex, LIndex];
        end;
{$IFDEF HEXEN}
        end;
{$ENDIF}
        LIndex := TDelphiRoutines._SHR(TRendererThings.spryscale, LIGHTSCALESHIFT) * 320 div TGameDefState.SCREENWIDTH;

        if LIndex >=  MAXLIGHTSCALE then
          LIndex := MAXLIGHTSCALE - 1
        else if LIndex < 0 then
          LIndex := 0;

        TRendererColumnDrawers.dc_colormap := walllights[LIndex];
        if TRendererHires.videomode = vm32bit then
          TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
      end;

      // killough 3/2/98:
      //
      // This calculation used to overflow and cause crashes in Doom:
      //
      // sprtopscreen = centeryfrac - FixedMul(dcvars.texturemid, spryscale);
      //
      // This code fixes it, by using double-precision intermediate
      // arithmetic and by skipping the drawing of 2s normals whose
      // mapping to screen coordinates is totally out of range:
     //t -> int64 (boom)
 {     t := int64(centeryfrac) * FRACUNIT - int64(dc_texturemid) * int64(spryscale);
      if (t + int64(textureheight[texnum]) * int64(spryscale) < 0) or (t > int64(SCREENHEIGHT) * FRACUNIT * 2) then
        continue;
      sprtopscreen := FixedInt64(t); }

     //t -> double (delphidoom)
{$IFDEF CPUX86}
      LSpryscale_dbl := TRendererThings.spryscale / FRACUNIT;
      LT := TRendererMain.centery - LTexturemid_dbl * LSpryscale_dbl;
      if (LT + (TRendererData.textureheight[LTexnum] / FRACUNIT) * LSpryscale_dbl < 0) or (LT > TGameDefState.SCREENHEIGHT * 2) or (LT < -32000.0) then
{$ELSE}
      // issue #40: the same t as the 32 bit FPU, which holds the product of two 16.16 numbers and the
      // difference without rounding (64 bits of mantissa): here they are exact as integers of 64 bits
      LT := (Int64(TRendererMain.centery) * 4294967296 - Int64(TRendererColumnDrawers.dc_texturemid) * TRendererThings.spryscale) / 4294967296.0;
      if (Round(LT * 4294967296.0) + Int64(TRendererData.textureheight[LTexnum]) * TRendererThings.spryscale < 0) or (LT > TGameDefState.SCREENHEIGHT * 2) or (LT < -32000.0) then
{$ENDIF}
      begin
        if ADs.use_double then
{$IFDEF CPUX86}
          TRendererThings.spryscale := Trunc(ADs.scale_dbl + (TRendererColumnDrawers.dc_x - ADs.x1) * TRendererSegs2.rw_scalestep_dbl)
{$ELSE}
          TRendererThings.spryscale := TX87Double.TruncMulAdd(ADs.scale_dbl, TRendererColumnDrawers.dc_x - ADs.x1, TRendererSegs2.rw_scalestep_dbl)
{$ENDIF}
        else
          TRendererThings.spryscale := TRendererThings.spryscale + rw_scalestep;
        continue;
      end;
      TRendererThings.sprtopscreen := trunc(LT * FRACUNIT);

{     original Doom code
      sprtopscreen := centeryfrac - FixedMul(dc_texturemid, spryscale); }

      TRendererColumnDrawers.dc_iscale := Cardinal($ffffffff) div Cardinal(TRendererThings.spryscale);

      LTexturecolumn := maskedtexturecol[TRendererColumnDrawers.dc_x] shr DC_HIRESBITS;
      if LUse32bittexture then
      begin
        TRendererColumnDrawers.dc_mod := 0;
        TRendererColumnDrawers.dc_texturemod := maskedtexturecol[TRendererColumnDrawers.dc_x] and (DC_HIRESFACTOR - 1);
        TRendererData.R_GetDCs(LTexnum, LTexturecolumn);
        TRendererThings.R_DrawMaskedColumn2(LMc2height, TRendererThings.spryscale);
      end
      else
      begin
        // draw the texture
        LCol := Pcolumn_t(NativeInt(TRendererData.R_GetColumn(LTexnum, LTexturecolumn)) - 3);
        TRendererThings.R_DrawMaskedColumn(LCol, TRendererThings.spryscale);
      end;

      maskedtexturecol[TRendererColumnDrawers.dc_x] := MAXSHORT;
    end;
    if ADs.use_double then
{$IFDEF CPUX86}
      TRendererThings.spryscale := Trunc(ADs.scale_dbl + (TRendererColumnDrawers.dc_x - ADs.x1) * TRendererSegs2.rw_scalestep_dbl)
{$ELSE}
      TRendererThings.spryscale := TX87Double.TruncMulAdd(ADs.scale_dbl, TRendererColumnDrawers.dc_x - ADs.x1, TRendererSegs2.rw_scalestep_dbl)
{$ENDIF}
    else
      TRendererThings.spryscale := TRendererThings.spryscale + rw_scalestep;
  end;
  TRendererFixedColumns.R_EnableFixedColumn;
end;

//==============================================================================
//
// R_NewDrawSeg
//
//==============================================================================
class function TRendererSegs.R_NewDrawSeg: Pdrawseg_t;
var
  LI, LBufid: integer;
begin
  // don't overflow and crash
  if TRendererBsp.ds_p = MAXDRAWSEGS then
  begin
    if (TRendererSegsLocal.rndsmap <> TGameSession.GameMap)
{$IFNDEF STRIFE}or (TRendererSegsLocal.rndsepi <> TGameSession.GameEpisode)
{$ENDIF} then
      I_Warning('R_NewDrawSeg(): ds_p = MAXDRAWSEGS'#13#10);
    TRendererSegsLocal.rndsmap := TGameSession.GameMap;
{$IFNDEF STRIFE}
    TRendererSegsLocal.rndsepi := TGameSession.GameEpisode;
{$ENDIF}
    result := nil;
    exit;
  end;

  // JVAL
  // Now drawsegs is an array of pointer to drawseg_t
  // Dynamically allocation using zone
  if TRendererBsp.ds_p > TRendererBsp.max_ds_p then
  begin
    LBufid := TRendererBsp.ds_p div DRAWSEGBUFFERSIZE;
    TRendererSegsLocal.drawsegbuffers[LBufid] := TZoneRoutines.Z_Malloc(SizeOf(drawseg_t) * DRAWSEGBUFFERSIZE, PU_LEVEL, nil);
    for LI := 0 to DRAWSEGBUFFERSIZE - 1 do
      TRendererBsp.drawsegs[LBufid * DRAWSEGBUFFERSIZE + LI] := @TRendererSegsLocal.drawsegbuffers[LBufid][LI];
    TRendererBsp.max_ds_p := (LBufid + 1) * DRAWSEGBUFFERSIZE - 1;
  end;
  result := TRendererBsp.drawsegs[TRendererBsp.ds_p];
  result.use_double := false; // JVAL: 3d Floors
end;

//
// R_StoreWallRange
// A wall segment will be drawn
//  between start and stop pixels (inclusive).
//

//==============================================================================
//
// R_StoreWallRange_DBL
//
//==============================================================================
class procedure TRendererSegsLocal.R_StoreWallRange_DBL(const APds: Pdrawseg_t; const AStart: integer; const AStop: integer);
var
  LVtop: fixed_t;
  LLightnum: integer;
  LLightnum2: integer;
  LI: integer;
  LDidsolidcol: boolean;
  LRw_scale_dbl2: Double;
  LWorldtop_dbl: Double;
  LWorldbottom_dbl: Double;
  LSec2: Psector_t;
begin
  // calculate scale at both ends and step
  TRendererSegs2.rw_scale_dbl := TRendererScales.R_ScaleFromGlobalAngle_DBL(TRendererMain.viewangle + TRendererMain.xtoviewangle[AStart]);
  TRendererSegs.rw_scale := Round(TRendererSegs2.rw_scale_dbl);

  APds.use_double := true;
  APds.scale1 := TRendererSegs.rw_scale;
  APds.scale_dbl := TRendererSegs2.rw_scale_dbl;

  if AStop > AStart then
  begin
    LRw_scale_dbl2 := TRendererScales.R_ScaleFromGlobalAngle_DBL(TRendererMain.viewangle + TRendererMain.xtoviewangle[AStop]);
{$IFDEF CPUX86}
    TRendererSegs2.rw_scalestep_dbl := (LRw_scale_dbl2 - TRendererSegs2.rw_scale_dbl) / (AStop - AStart);
{$ELSE}
    TRendererSegs2.rw_scalestep_dbl := TX87Double.DifferenceQuotient(LRw_scale_dbl2, TRendererSegs2.rw_scale_dbl, AStop - AStart);
{$ENDIF}
    APds.scale2 := Round(LRw_scale_dbl2);
    TRendererSegs.rw_scalestep := Round(TRendererSegs2.rw_scalestep_dbl);
    APds.scalestep := TRendererSegs.rw_scalestep;
    APds.scalestep_dbl := TRendererSegs2.rw_scalestep_dbl;
  end
  else
  begin
    APds.scale2 := APds.scale1;
    APds.scalestep_dbl := 0.0;
  end;

  // calculate texture boundaries
  //  and decide if floor / ceiling marks are needed
  TRendererSegs.worldtop := TRendererBsp.frontsector.ceilingheight - TRendererMain.viewz;
  TRendererSegs.worldbottom := TRendererBsp.frontsector.floorheight - TRendererMain.viewz;

  TRendererSegs.R_WiggleFix(TRendererBsp.frontsector);

  TRendererSegs.midtexture := 0;
  TRendererSegs.toptexture := 0;
  TRendererSegs.bottomtexture := 0;
  TRendererSegs.maskedtexture := false;
  APds.maskedtexturecol := nil;
  APds.thicksidecol := nil;  // JVAL: 3d Floors
  APds.midsec := nil;        // JVAL: 3d Floors

  if not Assigned(TRendererBsp.backsector) then
  begin
    // single sided line
    TRendererSegs.midtexture := TRendererData.texturetranslation[TRendererBsp.sidedef.midtexture];
    TRendererSegs.rw_midtextureheight := TRendererData.texturecolumnheight[TRendererSegs.midtexture];
    if TRendererSegs.rw_midtextureheight = 128 then
      TRendererSegs.midwallcolfunc := TRendererMain.basewallcolfunc
    else
      TRendererSegs.midwallcolfunc := TRendererMain.tallwallcolfunc;
    // a single sided line is terminal, so it must mark ends
    TRendererSegs.markfloor := true;
    TRendererSegs.markceiling := true;
    if TRendererBsp.linedef.flags and ML_DONTPEGBOTTOM <> 0 then
    begin
      LVtop := TRendererBsp.frontsector.floorheight + TRendererData.textureheight[TRendererBsp.sidedef.midtexture];
      // bottom of texture at bottom
      TRendererSegs.rw_midtexturemid := LVtop - TRendererMain.viewz;
    end
    else
    begin
      // top of texture at top
      TRendererSegs.rw_midtexturemid := TRendererSegs.worldtop;
    end;
    TRendererSegs.rw_midtexturemid := TRendererSegs.rw_midtexturemid + TEngineFixedRoutines.FixedMod(TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.midrowoffset, TRendererData.textureheight[TRendererSegs.midtexture]);
    TRendererSegs.rw_midtexturemid := TEngineFixedRoutines.FixedMod(TRendererSegs.rw_midtexturemid, TRendererData.texturecolumnheightfrac[TRendererSegs.midtexture]);

    APds.silhouette := SIL_BOTH;
    APds.sprtopclip := @TRendererThings.screenheightarray;
    APds.sprbottomclip := @TRendererThings.negonearray;
    APds.bsilheight := MAXINT;
    APds.tsilheight := MININT;
  end
  else
  begin
    // two sided line
    APds.sprtopclip := nil;
    APds.sprbottomclip := nil;
    APds.silhouette := 0;

    if TRendererBsp.frontsector.floorheight > TRendererBsp.backsector.floorheight then
    begin
      APds.silhouette := SIL_BOTTOM;
      APds.bsilheight := TRendererBsp.frontsector.floorheight;
    end
    else if TRendererBsp.backsector.floorheight > TRendererMain.viewz then
    begin
      APds.silhouette := SIL_BOTTOM;
      APds.bsilheight := MAXINT;
    end;

    if TRendererBsp.frontsector.ceilingheight < TRendererBsp.backsector.ceilingheight then
    begin
      APds.silhouette := APds.silhouette or SIL_TOP;
      APds.tsilheight := TRendererBsp.frontsector.ceilingheight;
    end
    else if TRendererBsp.backsector.ceilingheight < TRendererMain.viewz then
    begin
      APds.silhouette := APds.silhouette or SIL_TOP;
      APds.tsilheight := MININT;
    end;

    // killough 1/17/98: this test is required if the fix
    // for the automap bug (r_bsp.c) is used, or else some
    // sprites will be displayed behind closed doors. That
    // fix prevents lines behind closed doors with dropoffs
    // from being displayed on the automap.
    //
    // killough 4/7/98: make doorclosed external variable

    if TRendererBsp.doorclosed or (TRendererBsp.backsector.ceilingheight <= TRendererBsp.frontsector.floorheight) then
    begin
      APds.sprbottomclip := @TRendererThings.negonearray;
      APds.bsilheight := MAXINT;
      APds.silhouette := APds.silhouette or SIL_BOTTOM;
    end;

    if TRendererBsp.doorclosed or (TRendererBsp.backsector.floorheight >= TRendererBsp.frontsector.ceilingheight) then
    begin                   // killough 1/17/98, 2/8/98
      APds.sprtopclip := @TRendererThings.screenheightarray;
      APds.tsilheight := MININT;
      APds.silhouette := APds.silhouette or SIL_TOP;
    end;

    TRendererSegs.worldhigh := TRendererBsp.backsector.ceilingheight - TRendererMain.viewz;
    TRendererSegs.worldlow := TRendererBsp.backsector.floorheight - TRendererMain.viewz;

    // hack to allow height changes in outdoor areas
    if (TRendererBsp.frontsector.ceilingpic = TRendererSky.skyflatnum) and
       (TRendererBsp.backsector.ceilingpic = TRendererSky.skyflatnum) then
    begin
      TRendererSegs.worldtop := TRendererSegs.worldhigh;
    end;

    // JVAL: 20200118
    if TRendererBsp.curline.frontsector = TRendererBsp.curline.backsector then
    begin
      TRendererSegs.markfloor := false;
      TRendererSegs.markceiling := false;
    end
    else if (TRendererBsp.backsector.ceilingheight <= TRendererBsp.frontsector.floorheight) or
       (TRendererBsp.backsector.floorheight >= TRendererBsp.frontsector.ceilingheight) then
    begin
      // closed door
      TRendererSegs.markceiling := true;
      TRendererSegs.markfloor := true;
    end
    else
    begin
      TRendererSegs.markfloor := (TRendererSegs.worldlow <> TRendererSegs.worldbottom) or
                   (TRendererBsp.backsector.floorpic <> TRendererBsp.frontsector.floorpic) or
                   (TRendererBsp.backsector.lightlevel <> TRendererBsp.frontsector.lightlevel) or
                   (TRendererBsp.backsector.floorangle <> TRendererBsp.frontsector.floorangle) or
                   (TRendererBsp.backsector.flooranglex <> TRendererBsp.frontsector.flooranglex) or
                   (TRendererBsp.backsector.floorangley <> TRendererBsp.frontsector.floorangley) or
{$IFDEF DOOM_OR_STRIFE}
                   // killough 3/7/98: Add checks for (x,y) offsets
                   (TRendererBsp.backsector.floor_xoffs <> TRendererBsp.frontsector.floor_xoffs) or
                   (TRendererBsp.backsector.floor_yoffs <> TRendererBsp.frontsector.floor_yoffs) or
                   // killough 4/15/98: prevent 2s normals
                   // from bleeding through deep water
                   (TRendererBsp.frontsector.heightsec <> -1) or
                   // killough 4/17/98: draw floors if different light levels
                   (TRendererBsp.backsector.floorlightsec <> TRendererBsp.frontsector.floorlightsec) or
{$ENDIF}
{$IFDEF HEXEN}
                   (TRendererBsp.backsector.special <> TRendererBsp.frontsector.special) or
{$ENDIF}
                   ((TRendererBsp.frontsector.midsec <> TRendererBsp.backsector.midsec) and (TRendererBsp.frontsector.tag <> TRendererBsp.backsector.tag)) or // JVAL: 3d floors
                   (TRendererBsp.backsector.renderflags <> TRendererBsp.frontsector.renderflags);

      TRendererSegs.markceiling := (TRendererSegs.worldhigh <> TRendererSegs.worldtop) or
                     (TRendererBsp.backsector.ceilingpic <> TRendererBsp.frontsector.ceilingpic) or
                     (TRendererBsp.backsector.lightlevel <> TRendererBsp.frontsector.lightlevel) or
                     (TRendererBsp.backsector.ceilingangle <> TRendererBsp.frontsector.ceilingangle) or
                     (TRendererBsp.backsector.ceilinganglex <> TRendererBsp.frontsector.ceilinganglex) or
                     (TRendererBsp.backsector.ceilingangley <> TRendererBsp.frontsector.ceilingangley) or
{$IFDEF DOOM_OR_STRIFE}
                     // killough 3/7/98: Add checks for (x,y) offsets
                     (TRendererBsp.backsector.ceiling_xoffs <> TRendererBsp.frontsector.ceiling_xoffs) or
                     (TRendererBsp.backsector.ceiling_yoffs <> TRendererBsp.frontsector.ceiling_yoffs) or
                     // killough 4/15/98: prevent 2s normals
                     // from bleeding through fake ceilings
                     ((TRendererBsp.frontsector.heightsec <> -1) and (TRendererBsp.frontsector.ceilingpic <> TRendererSky.skyflatnum)) or
                     // killough 4/17/98: draw ceilings if different light levels
                     (TRendererBsp.backsector.ceilinglightsec <> TRendererBsp.frontsector.ceilinglightsec) or
{$ENDIF}
                     ((TRendererBsp.frontsector.midsec <> TRendererBsp.backsector.midsec) and (TRendererBsp.frontsector.tag <> TRendererBsp.backsector.tag)) or // JVAL: 3d floors
                     (TRendererBsp.backsector.renderflags <> TRendererBsp.frontsector.renderflags);
    end;

    if TRendererSegs.worldhigh < TRendererSegs.worldtop then
    begin
      // top texture
      TRendererSegs.toptexture := TRendererData.texturetranslation[TRendererBsp.sidedef.toptexture];
      TRendererSegs.rw_toptextureheight := TRendererData.texturecolumnheight[TRendererSegs.toptexture];
      if TRendererSegs.rw_toptextureheight = 128 then
        TRendererSegs.topwallcolfunc := TRendererMain.basewallcolfunc
      else
        TRendererSegs.topwallcolfunc := TRendererMain.tallwallcolfunc;
      if TRendererBsp.linedef.flags and ML_DONTPEGTOP <> 0 then
      begin
        // top of texture at top
        TRendererSegs.rw_toptexturemid := TRendererSegs.worldtop;
      end
      else
      begin
        LVtop := TRendererBsp.backsector.ceilingheight + TRendererData.textureheight[TRendererBsp.sidedef.toptexture];

        // bottom of texture
        TRendererSegs.rw_toptexturemid := LVtop - TRendererMain.viewz;
      end
    end;

    if TRendererSegs.worldlow > TRendererSegs.worldbottom then
    begin
      // bottom texture
      TRendererSegs.bottomtexture := TRendererData.texturetranslation[TRendererBsp.sidedef.bottomtexture];
      TRendererSegs.rw_bottomtextureheight := TRendererData.texturecolumnheight[TRendererSegs.bottomtexture];
      if TRendererSegs.rw_bottomtextureheight = 128 then
        TRendererSegs.bottomwallcolfunc := TRendererMain.basewallcolfunc
      else
        TRendererSegs.bottomwallcolfunc := TRendererMain.tallwallcolfunc;
      if TRendererBsp.linedef.flags and ML_DONTPEGBOTTOM <> 0 then
      begin
        // bottom of texture at bottom
        // top of texture at top
        TRendererSegs.rw_bottomtexturemid := TRendererSegs.worldtop;
      end
      else // top of texture at top
        TRendererSegs.rw_bottomtexturemid := TRendererSegs.worldlow;
    end;
    TRendererSegs.rw_toptexturemid := TRendererSegs.rw_toptexturemid + TEngineFixedRoutines.FixedMod(TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.toprowoffset, TRendererData.textureheight[TRendererSegs.toptexture]);
    TRendererSegs.rw_toptexturemid := TEngineFixedRoutines.FixedMod(TRendererSegs.rw_toptexturemid, TRendererData.texturecolumnheightfrac[TRendererSegs.toptexture]);
    TRendererSegs.rw_bottomtexturemid := TRendererSegs.rw_bottomtexturemid + TEngineFixedRoutines.FixedMod(TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.bottomrowoffset, TRendererData.textureheight[TRendererSegs.bottomtexture]);
    TRendererSegs.rw_bottomtexturemid := TEngineFixedRoutines.FixedMod(TRendererSegs.rw_bottomtexturemid, TRendererData.texturecolumnheightfrac[TRendererSegs.bottomtexture]);

    // JVAL: 3d Floors
    TRenderer3dFloors.R_StoreThickSideRange(APds, TRendererBsp.frontsector, TRendererBsp.backsector);

    // allocate space for masked texture tables
    if TRendererBsp.sidedef.midtexture <> 0 then
    begin
      // masked midtexture
      TRendererSegs.maskedtexture := true;
      TRendererSegs.maskedtexturecol := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - TRendererSegs.rw_x]);
      APds.maskedtexturecol := TRendererSegs.maskedtexturecol;
      TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - TRendererSegs.rw_x;
    end;
  end;

  // calculate rw_offset (only needed for textured lines)
  TRendererSegs.segtextured := ((TRendererSegs.midtexture or TRendererSegs.toptexture or TRendererSegs.bottomtexture) <> 0) or TRendererSegs.maskedtexture;

  if TRendererSegs.segtextured then
  begin
    TRendererSegs.rw_offset := TRendererSegs2.R_CalcSegOffset(TRendererBsp.curline);

    if Cardinal(TRendererSegs.rw_normalangle - TRendererSegs.rw_angle1) < ANG180 then
      TRendererSegs.rw_offset := -TRendererSegs.rw_offset;

    TRendererSegs.rw_offset := TRendererSegs.rw_offset + TRendererBsp.sidedef.textureoffset + TRendererBsp.curline.offset;
    if TRendererBsp.curline.specialoffsets then
    begin
      TRendererSegs.rw_offset_mid := TRendererSegs.rw_offset + TRendererBsp.sidedef.midtextureoffset;
      TRendererSegs.rw_offset_bot := TRendererSegs.rw_offset + TRendererBsp.sidedef.bottomtextureoffset;
      TRendererSegs.rw_offset_top := TRendererSegs.rw_offset + TRendererBsp.sidedef.toptextureoffset;
    end;

    TRendererSegs.rw_centerangle := ANG90 + TRendererMain.viewangle - TRendererSegs.rw_normalangle;

    // calculate light table
    //  use different light tables
    //  for horizontal / vertical / diagonal
    // OPTIMIZE: get rid of LIGHTSEGSHIFT globally
    if not Assigned(TRendererMain.fixedcolormap) then
    begin
      LSec2 := TRendererBsp.frontsector;
      LLightnum := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

      if TRendererSegs.r_fakecontrast then
        inc(LLightnum, TRendererBsp.curline.fakecontrastlight);

      if LLightnum < 0 then
        LLightnum := 0
      else if LLightnum >= LIGHTLEVELS then
        LLightnum := LIGHTLEVELS - 1;

      if LSec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
      begin
        TRendererSegs.walllights := @TRendererMain.fog_scalelight[LLightnum];
        TRendererColumnDrawers.dc_fog := true;
      end
      else
      begin
        TRendererSegs.walllights := @TRendererMain.scalelight[LLightnum];
        TRendererColumnDrawers.dc_fog := false;
      end;

      TRendererColumnDrawers.dc_llindex := LLightnum;

      // JVAL: 3d Floors
      if TRendererBsp.frontsector.midsec >= 0 then
      begin
        LSec2 := @TSetupBaseRoutines.sectors[TRendererBsp.frontsector.midsec];
        LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
        if TRendererSegs.r_fakecontrast then
          inc(LLightnum2, TRendererBsp.curline.fakecontrastlight);

        if LLightnum2 < 0 then
          LLightnum2 := 0
        else if LLightnum2 >= LIGHTLEVELS then
          LLightnum2 := LIGHTLEVELS - 1;

        if LSec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := true;
        end
        else
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := false;
        end;

        TRenderer3dFloors.dc_llindex2 := LLightnum2;
      end
      else if Assigned(APds.midsec) then
      begin
        LSec2 := APds.midsec;
        LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
        if TRendererSegs.r_fakecontrast then
          inc(LLightnum2, TRendererBsp.curline.fakecontrastlight);

        if LLightnum2 < 0 then
          LLightnum2 := 0
        else if LLightnum2 >= LIGHTLEVELS then
          LLightnum2 := LIGHTLEVELS - 1;

        if LSec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := true;
        end
        else
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := false;
        end;

        TRenderer3dFloors.dc_llindex2 := LLightnum2;
      end
      else if Assigned(APds.midvis) then
      begin
        if Assigned(TRendererBsp.backsector) then
        begin
          if TRendererBsp.backsector.midsec >= 0 then
          begin
            LSec2 := @TSetupBaseRoutines.sectors[TRendererBsp.backsector.midsec];
            LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight
          end
          else
          begin
            LSec2 := TRendererBsp.backsector;
            LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
          end;
        end
        else
        begin
          LSec2 := PSubsector_t(APds.midvis.ssector).sector; // JVAL: 20211112 - Fix lightlevel
          LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
        end;
        if TRendererSegs.r_fakecontrast then
          inc(LLightnum2, TRendererBsp.curline.fakecontrastlight);

        if LLightnum2 < 0 then
          LLightnum2 := 0
        else if LLightnum2 >= LIGHTLEVELS then
          LLightnum2 := LIGHTLEVELS - 1;

        if LSec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := true;
        end
        else
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := false;
        end;

        TRenderer3dFloors.dc_llindex2 := LLightnum2;
      end;

    end;
  end;

  // if a floor / ceiling plane is on the wrong side
  //  of the view plane, it is definitely invisible
  //  and doesn't need to be marked.

{$IFDEF DOOM_OR_STRIFE}
  // killough 3/7/98: add deep water check
  if TRendererBsp.frontsector.heightsec = -1 then
{$ENDIF}
  begin
    if TRendererBsp.frontsector.floorheight >= TRendererMain.viewz then
    begin
      // above view plane
      TRendererSegs.markfloor := false;
    end;

    if (TRendererBsp.frontsector.ceilingheight <= TRendererMain.viewz) and
       (TRendererBsp.frontsector.ceilingpic <> TRendererSky.skyflatnum) then
    begin
      // below view plane
      TRendererSegs.markceiling := false;
    end;
  end;

  // calculate incremental stepping values for texture edges
  LWorldtop_dbl := TRendererSegs.worldtop / TRendererSegs.WORLDUNIT;
  LWorldbottom_dbl := TRendererSegs.worldbottom / TRendererSegs.WORLDUNIT;
  TRendererSegs.worldtop := TRendererSegs.worldtop div TRendererSegs.WORLDUNIT;
//  worldtop := worldtop shr WORLDBITS;
  TRendererSegs.worldbottom := TRendererSegs.worldbottom div TRendererSegs.WORLDUNIT;
//  worldbottom := worldbottom shr WORLDBITS;

{$IFDEF CPUX86}
  TRendererSegs2.topstep_dbl := - TRendererSegs2.rw_scalestep_dbl / FRACUNIT * LWorldtop_dbl;

  TRendererSegs2.topfrac_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - LWorldtop_dbl / FRACUNIT * TRendererSegs2.rw_scale_dbl;

  TRendererSegs2.bottomstep_dbl := - TRendererSegs2.rw_scalestep_dbl / FRACUNIT * LWorldbottom_dbl;

  TRendererSegs2.bottomfrac_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - LWorldbottom_dbl / FRACUNIT * TRendererSegs2.rw_scale_dbl;
{$ELSE}
  // issue #40: the same Doubles as the 32 bit FPU (the divisions by a power of two are exact)
  TRendererSegs2.topstep_dbl := TX87Double.Multiply(-TRendererSegs2.rw_scalestep_dbl / FRACUNIT, LWorldtop_dbl);

  TRendererSegs2.topfrac_dbl := TX87Double.SubtractProduct(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, LWorldtop_dbl / FRACUNIT, TRendererSegs2.rw_scale_dbl);

  TRendererSegs2.bottomstep_dbl := TX87Double.Multiply(-TRendererSegs2.rw_scalestep_dbl / FRACUNIT, LWorldbottom_dbl);

  TRendererSegs2.bottomfrac_dbl := TX87Double.SubtractProduct(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, LWorldbottom_dbl / FRACUNIT, TRendererSegs2.rw_scale_dbl);
{$ENDIF}

  TRendererSegs.topstep := round(TRendererSegs2.topstep_dbl);
  TRendererSegs.topfrac := round(TRendererSegs2.topfrac_dbl);
  TRendererSegs.bottomstep := round(TRendererSegs2.bottomstep_dbl);
  TRendererSegs.bottomfrac := round(TRendererSegs2.bottomfrac_dbl);

  if Assigned(TRendererBsp.backsector) then
  begin
    TRendererSegs2.worldhigh_dbl := TRendererSegs.worldhigh / TRendererSegs.WORLDUNIT;
    TRendererSegs2.worldlow_dbl := TRendererSegs.worldlow / TRendererSegs.WORLDUNIT;
    TRendererSegs.worldhigh := TRendererSegs.worldhigh div TRendererSegs.WORLDUNIT;
//    worldhigh := worldhigh shr WORLDBITS;
    TRendererSegs.worldlow := TRendererSegs.worldlow div TRendererSegs.WORLDUNIT;
//    worldlow := worldlow shr WORLDBITS;

    if TRendererSegs2.worldhigh_dbl < LWorldtop_dbl then
    begin
      TRendererSegs.pixhigh := (TRendererMain.centeryfrac div TRendererSegs.WORLDUNIT) - TEngineFixedRoutines.FixedMul(TRendererSegs.worldhigh, TRendererSegs.rw_scale);
//      pixhigh := (centeryfrac shr WORLDBITS) - FixedMul(worldhigh, rw_scale);
      TRendererSegs.pixhighstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, TRendererSegs.worldhigh);
{$IFDEF CPUX86}
      TRendererSegs2.pixhigh_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - TRendererSegs2.worldhigh_dbl / FRACUNIT * TRendererSegs2.rw_scale_dbl;
      TRendererSegs2.pixhighstep_dbl := -TRendererSegs2.rw_scalestep_dbl / FRACUNIT * TRendererSegs2.worldhigh_dbl;
{$ELSE}
      TRendererSegs2.pixhigh_dbl := TX87Double.SubtractProduct(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, TRendererSegs2.worldhigh_dbl / FRACUNIT, TRendererSegs2.rw_scale_dbl);
      TRendererSegs2.pixhighstep_dbl := TX87Double.Multiply(-TRendererSegs2.rw_scalestep_dbl / FRACUNIT, TRendererSegs2.worldhigh_dbl);
{$ENDIF}
    end;

    if TRendererSegs2.worldlow_dbl > LWorldbottom_dbl then
    begin
      TRendererSegs.pixlow := (TRendererMain.centeryfrac div TRendererSegs.WORLDUNIT) - TEngineFixedRoutines.FixedMul(TRendererSegs.worldlow, TRendererSegs.rw_scale);
//      pixlow := (centeryfrac shr WORLDBITS) - FixedMul(worldlow, rw_scale);
      TRendererSegs.pixlowstep := -TEngineFixedRoutines.FixedMul(TRendererSegs.rw_scalestep, TRendererSegs.worldlow);
{$IFDEF CPUX86}
      TRendererSegs2.pixlow_dbl := (TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT) - TRendererSegs2.worldlow_dbl / FRACUNIT * TRendererSegs2.rw_scale_dbl;
      TRendererSegs2.pixlowstep_dbl := -TRendererSegs2.rw_scalestep_dbl / FRACUNIT * TRendererSegs2.worldlow_dbl;
{$ELSE}
      TRendererSegs2.pixlow_dbl := TX87Double.SubtractProduct(TRendererMain.centeryfrac / TRendererSegs.WORLDUNIT, TRendererSegs2.worldlow_dbl / FRACUNIT, TRendererSegs2.rw_scale_dbl);
      TRendererSegs2.pixlowstep_dbl := TX87Double.Multiply(-TRendererSegs2.rw_scalestep_dbl / FRACUNIT, TRendererSegs2.worldlow_dbl);
{$ENDIF}
    end;
  end;

  // render it
  if TRendererSegs.markceiling then
  begin
    if Assigned(TRendererPlane.ceilingplane) then
      TRendererPlane.ceilingplane := TRendererPlane.R_CheckPlane(TRendererPlane.ceilingplane, TRendererSegs.rw_x, TRendererSegs.rw_stopx - 1)
    else
      TRendererSegs.markceiling := false;
  end;

  if TRendererSegs.markfloor then
  begin
    if Assigned(TRendererPlane.floorplane) then
    begin
      // cph 2003/04/18  - ceilingplane and floorplane might be the same
      // visplane (e.g. if both skies); R_CheckPlane doesn't know about
      // modifications to the plane that might happen in parallel with the check
      // being made, so we have to override it and split them anyway if that is
      // a possibility, otherwise the floor marking would overwrite the ceiling
      // marking, resulting in HOM.
      if TRendererSegs.markceiling and (TRendererPlane.ceilingplane = TRendererPlane.floorplane) then
        TRendererPlane.floorplane := TRendererPlane.R_DupPlane(TRendererPlane.floorplane, TRendererSegs.rw_x, TRendererSegs.rw_stopx - 1)
      else
        TRendererPlane.floorplane := TRendererPlane.R_CheckPlane(TRendererPlane.floorplane, TRendererSegs.rw_x, TRendererSegs.rw_stopx - 1);
    end
    else
      TRendererSegs.markfloor := false;
  end;

  if TRendererBsp.curline.specialoffsets then
  begin
    if Assigned(APds.midvis) then
    begin
      if Assigned(APds.midsec) then
      begin
        TRendererSegs2.f_RenderSegLoop_dbl_3dFloors_Vis_SO(APds);  // version 205
      end
      else
      begin
        TRendererSegs2.f_RenderSegLoop_dbl_Vis_SO(APds);  // version 205
      end;
    end
    else
    begin
      if Assigned(APds.midsec) then
      begin
        TRendererSegs2.f_RenderSegLoop_dbl_3dFloors_SO(APds);  // version 205
      end
      else
      begin
        TRendererSegs2.f_RenderSegLoop_dbl_SO();  // version 205
      end;
    end;
  end
  else
  begin
    if Assigned(APds.midvis) then
    begin
      if Assigned(APds.midsec) then
      begin
        TRendererSegs2.f_RenderSegLoop_dbl_3dFloors_Vis(APds);  // version 205
      end
      else
      begin
        TRendererSegs2.f_RenderSegLoop_dbl_Vis(APds);  // version 205
      end;
    end
    else
    begin
      if Assigned(APds.midsec) then
      begin
        TRendererSegs2.f_RenderSegLoop_dbl_3dFloors(APds);  // version 205
      end
      else
      begin
        TRendererSegs2.f_RenderSegLoop_dbl();  // version 205
      end;
    end;
  end;

  // JVAL: Changed to fix accuracy for masked textures
  // This fixes some glitches in 2s lines with midtexture (eg BOOMEDIT.WAD)
  if TRendererSegs.maskedtexture then
  begin
    TRendererSegs.rw_scale := TRendererScales.R_ScaleFromGlobalAngle_Fixed(TRendererMain.viewangle + TRendererMain.xtoviewangle[AStart]);
    APds.scale1 := TRendererSegs.rw_scale;

    if AStop > AStart then
    begin
      APds.scale2 := TRendererScales.R_ScaleFromGlobalAngle_Fixed(TRendererMain.viewangle + TRendererMain.xtoviewangle[AStop]);
      TRendererSegs.rw_scalestep := (APds.scale2 - TRendererSegs.rw_scale) div (AStop - AStart);
      APds.scalestep := TRendererSegs.rw_scalestep;
    end
    else
    begin
      APds.scale2 := APds.scale1;
      APds.scalestep_dbl := 0.0;
    end;
  end;

  LDidsolidcol := false;
  if TRendererSegs.midtexture = 0 then
    if TRendererSegs.markfloor or TRendererSegs.markceiling then
      for LI := AStart to AStop do
        if TRendererPlane.floorclip[LI] <= TRendererPlane.ceilingclip[LI] + 1 then
        begin
          TRendererSegs.solidcol[LI] := 1;
          LDidsolidcol := true;
        end;

  // cph - if a column was made solid by this wall, we _must_ save full clipping info
  if (Assigned(TRendererBsp.backsector)) and LDidsolidcol then
  begin
    if APds.silhouette and SIL_BOTTOM = 0 then
    begin
      APds.silhouette := APds.silhouette or SIL_BOTTOM;
      APds.bsilheight := TRendererBsp.backsector.floorheight;
    end;
    if APds.silhouette and SIL_TOP = 0 then
    begin
      APds.silhouette := APds.silhouette or SIL_TOP;
      APds.tsilheight := TRendererBsp.backsector.ceilingheight;
    end;
  end;

  // save sprite clipping info
  if ((APds.silhouette and SIL_TOP <> 0) or TRendererSegs.maskedtexture) and
     (not Assigned(APds.sprtopclip)) then
  begin
    TDelphiRoutines.memcpy(@TRendererPlane.openings[TRendererPlane.lastopening], @TRendererPlane.ceilingclip[AStart], SizeOf(TRendererPlane.ceilingclip[0]) * (TRendererSegs.rw_stopx - AStart));
{$IFDEF DEBUG}
    TRendererDebug.R_CheckClipTable(@TRendererPlane.ceilingclip, AStart, TRendererSegs.rw_stopx - 1);
{$ENDIF}
    APds.sprtopclip := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - AStart]);
    TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - AStart;
  end;

  if ((APds.silhouette and SIL_BOTTOM <> 0) or TRendererSegs.maskedtexture) and
     (not Assigned(APds.sprbottomclip)) then
  begin
    TDelphiRoutines.memcpy(@TRendererPlane.openings[TRendererPlane.lastopening], @TRendererPlane.floorclip[AStart], SizeOf(TRendererPlane.floorclip[0]) * (TRendererSegs.rw_stopx - AStart));
{$IFDEF DEBUG}
    TRendererDebug.R_CheckClipTable(@TRendererPlane.floorclip, AStart, TRendererSegs.rw_stopx - 1);
{$ENDIF}
    APds.sprbottomclip := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - AStart]);
    TRendererPlane.lastopening := TRendererPlane.lastopening + TRendererSegs.rw_stopx - AStart;
  end;

  if TRendererSegs.maskedtexture and (APds.silhouette and SIL_TOP = 0) then
  begin
    APds.silhouette := APds.silhouette or SIL_TOP;
    APds.tsilheight := MININT;
  end;
  if TRendererSegs.maskedtexture and (APds.silhouette and SIL_BOTTOM = 0) then
  begin
    APds.silhouette := APds.silhouette or SIL_BOTTOM;
    APds.bsilheight := MAXINT;
  end;
  inc(TRendererBsp.ds_p);
end;

//==============================================================================
//
// R_StoreWallRange
// A wall segment will be drawn
//  between start and stop pixels (inclusive).
//
//==============================================================================
class procedure TRendererSegs.R_StoreWallRange(AStart: integer; AStop: integer);
var
  LVtop: fixed_t;
  LLightnum: integer;
  LLightnum2: integer; // JVAL: 3d Floors
  LI: integer;
  LDidsolidcol: boolean;
  LPds: Pdrawseg_t;
  LOverflow: boolean;
  LSec2: Psector_t;
  LHigh_less_top: boolean;
  LLow_greater_bottom: boolean;
begin
  while AStart <= AStop do
  begin
    if solidcol[AStart] = 1 then
      inc(AStart)
    else
      break;
  end;

  while AStart <= AStop do
  begin
    if solidcol[AStop] = 1 then
      dec(AStop)
    else
      break;
  end;

  if AStart > AStop then
    Exit;

  if TRendererBsp.curline.linedef.renderflags and LRF_SLOPED <> 0 then
  begin
    TRendererSlopes.R_StoreSlopeRange(AStart, AStop); // JVAL: Slopes
    Exit;
  end;

  LPds := R_NewDrawSeg;
  if not Assigned(LPds) then
    exit;
  LPds.curline := TRendererBsp.curline;
  LPds.midvis := TRenderer3dFloors.curmidvis;  // JVAL: 3d Floors

  TRendererBsp.sidedef := TRendererBsp.curline.sidedef;
  TRendererBsp.linedef := TRendererBsp.curline.linedef;

  // mark the segment as visible for auto map
  TRendererBsp.linedef.flags := TRendererBsp.linedef.flags or ML_MAPPED;

  // calculate rw_distance for scale calculation
  rw_normalangle := TRendererBsp.curline.angle + ANG90;

  rw_distance := TRendererSegs2.R_DistToSeg(TRendererBsp.curline);

  rw_x := AStart;
  LPds.x1 := rw_x;
  LPds.x2 := AStop;
  rw_stopx := AStop + 1;

  // JVAL: 20200417 - Use double arithmetic for large segs
  if TRendererBsp.curline.map_length >= 1024 then
  begin
    TRendererSegsLocal.R_StoreWallRange_DBL(LPds, AStart, AStop);
    exit;
  end;

  // calculate scale at both ends and step
  rw_scale := TRendererScales.R_ScaleFromGlobalAngle(TRendererMain.viewangle + TRendererMain.xtoviewangle[AStart], LOverflow);
  if LOverflow or (TRendererScales.precisescalefromglobalangle and (Assigned(LPds.midsec)) and (rw_scale > 64 * FRACUNIT)) then
  begin
    TRendererSegsLocal.R_StoreWallRange_DBL(LPds, AStart, AStop);
    exit;
  end;

  LPds.scale1 := rw_scale;

  if AStop > AStart then
  begin
    LPds.scale2 := TRendererScales.R_ScaleFromGlobalAngle(TRendererMain.viewangle + TRendererMain.xtoviewangle[AStop], LOverflow);
    if LOverflow or (TRendererScales.precisescalefromglobalangle and (Assigned(LPds.midsec)) and (LPds.scale2 > 64 * FRACUNIT)) then
    begin
      TRendererSegsLocal.R_StoreWallRange_DBL(LPds, AStart, AStop);
      exit;
    end;
    rw_scalestep := (LPds.scale2 - rw_scale) div (AStop - AStart);
    LPds.scalestep := rw_scalestep
  end
  else
  begin
    LPds.scale2 := LPds.scale1;
  end;

  // calculate texture boundaries
  //  and decide if floor / ceiling marks are needed
  worldtop := TRendererBsp.frontsector.ceilingheight - TRendererMain.viewz;
  worldbottom := TRendererBsp.frontsector.floorheight - TRendererMain.viewz;

  R_WiggleFix(TRendererBsp.frontsector);

  midtexture := 0;
  toptexture := 0;
  bottomtexture := 0;
  maskedtexture := false;
  LPds.maskedtexturecol := nil;
  LPds.thicksidecol := nil;  // JVAL: 3d Floors
  LPds.midsec := nil;        // JVAL: 3d Floors

  if not Assigned(TRendererBsp.backsector) then
  begin
    // single sided line
    midtexture := TRendererData.texturetranslation[TRendererBsp.sidedef.midtexture];
    rw_midtextureheight := TRendererData.texturecolumnheight[midtexture];
    if rw_midtextureheight = 128 then
      midwallcolfunc := TRendererMain.basewallcolfunc
    else
      midwallcolfunc := TRendererMain.tallwallcolfunc;
    // a single sided line is terminal, so it must mark ends
    markfloor := true;
    markceiling := true;
    if TRendererBsp.linedef.flags and ML_DONTPEGBOTTOM <> 0 then
    begin
      LVtop := TRendererBsp.frontsector.floorheight + TRendererData.textureheight[TRendererBsp.sidedef.midtexture];
      // bottom of texture at bottom
      rw_midtexturemid := LVtop - TRendererMain.viewz;
    end
    else
    begin
      // top of texture at top
      rw_midtexturemid := worldtop;
    end;
    rw_midtexturemid := rw_midtexturemid + TEngineFixedRoutines.FixedMod(TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.midrowoffset, TRendererData.textureheight[midtexture]);
    rw_midtexturemid := TEngineFixedRoutines.FixedMod(rw_midtexturemid, TRendererData.texturecolumnheightfrac[midtexture]);

    LPds.silhouette := SIL_BOTH;
    LPds.sprtopclip := @TRendererThings.screenheightarray;
    LPds.sprbottomclip := @TRendererThings.negonearray;
    LPds.bsilheight := MAXINT;
    LPds.tsilheight := MININT;
  end
  else
  begin
    // two sided line
    LPds.sprtopclip := nil;
    LPds.sprbottomclip := nil;
    LPds.silhouette := 0;

    if TRendererBsp.frontsector.floorheight > TRendererBsp.backsector.floorheight then
    begin
      LPds.silhouette := SIL_BOTTOM;
      LPds.bsilheight := TRendererBsp.frontsector.floorheight;
    end
    else if TRendererBsp.backsector.floorheight > TRendererMain.viewz then
    begin
      LPds.silhouette := SIL_BOTTOM;
      LPds.bsilheight := MAXINT;
    end;

    if TRendererBsp.frontsector.ceilingheight < TRendererBsp.backsector.ceilingheight then
    begin
      LPds.silhouette := LPds.silhouette or SIL_TOP;
      LPds.tsilheight := TRendererBsp.frontsector.ceilingheight;
    end
    else if TRendererBsp.backsector.ceilingheight < TRendererMain.viewz then
    begin
      LPds.silhouette := LPds.silhouette or SIL_TOP;
      LPds.tsilheight := MININT;
    end;

    // killough 1/17/98: this test is required if the fix
    // for the automap bug (r_bsp.c) is used, or else some
    // sprites will be displayed behind closed doors. That
    // fix prevents lines behind closed doors with dropoffs
    // from being displayed on the automap.
    //
    // killough 4/7/98: make doorclosed external variable

    if TRendererBsp.doorclosed or (TRendererBsp.backsector.ceilingheight <= TRendererBsp.frontsector.floorheight) then
    begin
      LPds.sprbottomclip := @TRendererThings.negonearray;
      LPds.bsilheight := MAXINT;
      LPds.silhouette := LPds.silhouette or SIL_BOTTOM;
    end;

    if TRendererBsp.doorclosed or (TRendererBsp.backsector.floorheight >= TRendererBsp.frontsector.ceilingheight) then
    begin                   // killough 1/17/98, 2/8/98
      LPds.sprtopclip := @TRendererThings.screenheightarray;
      LPds.tsilheight := MININT;
      LPds.silhouette := LPds.silhouette or SIL_TOP;
    end;

    worldhigh := TRendererBsp.backsector.ceilingheight - TRendererMain.viewz;
    worldlow := TRendererBsp.backsector.floorheight - TRendererMain.viewz;

    // hack to allow height changes in outdoor areas
    if (TRendererBsp.frontsector.ceilingpic = TRendererSky.skyflatnum) and
       (TRendererBsp.backsector.ceilingpic = TRendererSky.skyflatnum) then
    begin
      worldtop := worldhigh;
    end;

    // JVAL: 20200118
    if TRendererBsp.curline.frontsector = TRendererBsp.curline.backsector then
    begin
      markfloor := false;
      markceiling := false;
    end
    else if (TRendererBsp.backsector.ceilingheight <= TRendererBsp.frontsector.floorheight) or
       (TRendererBsp.backsector.floorheight >= TRendererBsp.frontsector.ceilingheight) then
    begin
      // closed door
      markceiling := true;
      markfloor := true;
    end
    else
    begin
      markfloor := (worldlow <> worldbottom) or
                   (TRendererBsp.backsector.floorpic <> TRendererBsp.frontsector.floorpic) or
                   (TRendererBsp.backsector.lightlevel <> TRendererBsp.frontsector.lightlevel) or
                   (TRendererBsp.backsector.floorangle <> TRendererBsp.frontsector.floorangle) or
                   (TRendererBsp.backsector.flooranglex <> TRendererBsp.frontsector.flooranglex) or
                   (TRendererBsp.backsector.floorangley <> TRendererBsp.frontsector.floorangley) or
{$IFDEF DOOM_OR_STRIFE}
                   // killough 3/7/98: Add checks for (x,y) offsets
                   (TRendererBsp.backsector.floor_xoffs <> TRendererBsp.frontsector.floor_xoffs) or
                   (TRendererBsp.backsector.floor_yoffs <> TRendererBsp.frontsector.floor_yoffs) or
                   // killough 4/15/98: prevent 2s normals
                   // from bleeding through deep water
                   (TRendererBsp.frontsector.heightsec <> -1) or
                   // killough 4/17/98: draw floors if different light levels
                   (TRendererBsp.backsector.floorlightsec <> TRendererBsp.frontsector.floorlightsec) or
{$ENDIF}
{$IFDEF HEXEN}
                   (TRendererBsp.backsector.special <> TRendererBsp.frontsector.special) or
{$ENDIF}
                   ((TRendererBsp.frontsector.midsec <> TRendererBsp.backsector.midsec) and (TRendererBsp.frontsector.tag <> TRendererBsp.backsector.tag)) or // JVAL: 3d floors
                   (TRendererBsp.backsector.renderflags <> TRendererBsp.frontsector.renderflags);

      markceiling := (worldhigh <> worldtop) or
                     (TRendererBsp.backsector.ceilingpic <> TRendererBsp.frontsector.ceilingpic) or
                     (TRendererBsp.backsector.lightlevel <> TRendererBsp.frontsector.lightlevel) or
                     (TRendererBsp.backsector.ceilingangle <> TRendererBsp.frontsector.ceilingangle) or
                     (TRendererBsp.backsector.ceilinganglex <> TRendererBsp.frontsector.ceilinganglex) or
                     (TRendererBsp.backsector.ceilingangley <> TRendererBsp.frontsector.ceilingangley) or
{$IFDEF DOOM_OR_STRIFE}
                     // killough 3/7/98: Add checks for (x,y) offsets
                     (TRendererBsp.backsector.ceiling_xoffs <> TRendererBsp.frontsector.ceiling_xoffs) or
                     (TRendererBsp.backsector.ceiling_yoffs <> TRendererBsp.frontsector.ceiling_yoffs) or
                     // killough 4/15/98: prevent 2s normals
                     // from bleeding through fake ceilings
                     ((TRendererBsp.frontsector.heightsec <> -1) and (TRendererBsp.frontsector.ceilingpic <> TRendererSky.skyflatnum)) or
                     // killough 4/17/98: draw ceilings if different light levels
                     (TRendererBsp.backsector.ceilinglightsec <> TRendererBsp.frontsector.ceilinglightsec) or
{$ENDIF}
                     ((TRendererBsp.frontsector.midsec <> TRendererBsp.backsector.midsec) and (TRendererBsp.frontsector.tag <> TRendererBsp.backsector.tag)) or // JVAL: 3d floors
                     (TRendererBsp.backsector.renderflags <> TRendererBsp.frontsector.renderflags);
    end;

    if worldhigh < worldtop then
    begin
      // top texture
      toptexture := TRendererData.texturetranslation[TRendererBsp.sidedef.toptexture];
      rw_toptextureheight := TRendererData.texturecolumnheight[toptexture];
      if rw_toptextureheight = 128 then
        topwallcolfunc := TRendererMain.basewallcolfunc
      else
        topwallcolfunc := TRendererMain.tallwallcolfunc;
      if TRendererBsp.linedef.flags and ML_DONTPEGTOP <> 0 then
      begin
        // top of texture at top
        rw_toptexturemid := worldtop;
      end
      else
      begin
        LVtop := TRendererBsp.backsector.ceilingheight + TRendererData.textureheight[TRendererBsp.sidedef.toptexture];

        // bottom of texture
        rw_toptexturemid := LVtop - TRendererMain.viewz;
      end
    end;

    if worldlow > worldbottom then
    begin
      // bottom texture
      bottomtexture := TRendererData.texturetranslation[TRendererBsp.sidedef.bottomtexture];
      rw_bottomtextureheight := TRendererData.texturecolumnheight[bottomtexture];
      if rw_bottomtextureheight = 128 then
        bottomwallcolfunc := TRendererMain.basewallcolfunc
      else
        bottomwallcolfunc := TRendererMain.tallwallcolfunc;
      if TRendererBsp.linedef.flags and ML_DONTPEGBOTTOM <> 0 then
      begin
        // bottom of texture at bottom
        // top of texture at top
        rw_bottomtexturemid := worldtop;
      end
      else // top of texture at top
        rw_bottomtexturemid := worldlow;
    end;
    rw_toptexturemid := rw_toptexturemid + TEngineFixedRoutines.FixedMod(TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.toprowoffset, TRendererData.textureheight[toptexture]);
    rw_toptexturemid := TEngineFixedRoutines.FixedMod(rw_toptexturemid, TRendererData.texturecolumnheightfrac[toptexture]);
    rw_bottomtexturemid := rw_bottomtexturemid + TEngineFixedRoutines.FixedMod(TRendererBsp.sidedef.rowoffset + TRendererBsp.sidedef.bottomrowoffset, TRendererData.textureheight[bottomtexture]);
    rw_bottomtexturemid := TEngineFixedRoutines.FixedMod(rw_bottomtexturemid, TRendererData.texturecolumnheightfrac[bottomtexture]);

    // JVAL: 3d Floors
    TRenderer3dFloors.R_StoreThickSideRange(LPds, TRendererBsp.frontsector, TRendererBsp.backsector);

    // allocate space for masked texture tables
    if TRendererBsp.sidedef.midtexture <> 0 then
    begin
      // masked midtexture
      maskedtexture := true;
      maskedtexturecol := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - rw_x]);
      LPds.maskedtexturecol := maskedtexturecol;
      TRendererPlane.lastopening := TRendererPlane.lastopening + rw_stopx - rw_x;
    end;
  end;

  // calculate rw_offset (only needed for textured lines)
  segtextured := ((midtexture or toptexture or bottomtexture) <> 0) or maskedtexture;

  if segtextured then
  begin
    rw_offset := TRendererSegs2.R_CalcSegOffset(TRendererBsp.curline);

    if Cardinal(rw_normalangle - rw_angle1) < ANG180 then
      rw_offset := -rw_offset;

    rw_offset := rw_offset + TRendererBsp.sidedef.textureoffset + TRendererBsp.curline.offset;
    if TRendererBsp.curline.specialoffsets then
    begin
      rw_offset_mid := rw_offset + TRendererBsp.sidedef.midtextureoffset;
      rw_offset_bot := rw_offset + TRendererBsp.sidedef.bottomtextureoffset;
      rw_offset_top := rw_offset + TRendererBsp.sidedef.toptextureoffset;
    end;

    rw_centerangle := ANG90 + TRendererMain.viewangle - rw_normalangle;

    // calculate light table
    //  use different light tables
    //  for horizontal / vertical / diagonal
    // OPTIMIZE: get rid of LIGHTSEGSHIFT globally
    if not Assigned(TRendererMain.fixedcolormap) then
    begin
      LSec2 := TRendererBsp.frontsector;
      LLightnum := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

      if TRendererSegs.r_fakecontrast then
        inc(LLightnum, TRendererBsp.curline.fakecontrastlight);

      if LLightnum < 0 then
        LLightnum := 0
      else if LLightnum >= LIGHTLEVELS then
        LLightnum := LIGHTLEVELS - 1;

      if LSec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
      begin
        walllights := @TRendererMain.fog_scalelight[LLightnum];
        TRendererColumnDrawers.dc_fog := true;
      end
      else
      begin
        walllights := @TRendererMain.scalelight[LLightnum];
        TRendererColumnDrawers.dc_fog := false;
      end;

      TRendererColumnDrawers.dc_llindex := LLightnum;

      // JVAL: 3d Floors
      if TRendererBsp.frontsector.midsec >= 0 then
      begin
        LSec2 := @TSetupBaseRoutines.sectors[TRendererBsp.frontsector.midsec];
        LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
        if TRendererSegs.r_fakecontrast then
          inc(LLightnum2, TRendererBsp.curline.fakecontrastlight);

        if LLightnum2 < 0 then
          LLightnum2 := 0
        else if LLightnum2 >= LIGHTLEVELS then
          LLightnum2 := LIGHTLEVELS - 1;

        if LSec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := true;
        end
        else
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := false;
        end;

        TRenderer3dFloors.dc_llindex2 := LLightnum2;
      end
      else

      // JVAL: 3d Floors
      if Assigned(LPds.midsec) then
      begin
        LSec2 := LPds.midsec;
        LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
        if TRendererSegs.r_fakecontrast then
          inc(LLightnum2, TRendererBsp.curline.fakecontrastlight);

        if LLightnum2 < 0 then
          LLightnum2 := 0
        else if LLightnum2 >= LIGHTLEVELS then
          LLightnum2 := LIGHTLEVELS - 1;

        if LSec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := true;
        end
        else
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := false;
        end;

        TRenderer3dFloors.dc_llindex2 := LLightnum2;
      end
      else if Assigned(LPds.midvis) then // SOS DEBUG!
      begin
        if Assigned(TRendererBsp.backsector) then
        begin
          if TRendererBsp.backsector.midsec >= 0 then
          begin
            LSec2 := @TSetupBaseRoutines.sectors[TRendererBsp.backsector.midsec];
            LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight
          end
          else
          begin
            LSec2 := TRendererBsp.backsector;
            LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
          end;
        end
        else
        begin
          LSec2 := PSubsector_t(LPds.midvis.ssector).sector; // JVAL: 20211112 - Fix lightlevel
          LLightnum2 := TDelphiRoutines._SHR(LSec2.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
        end;
        if TRendererSegs.r_fakecontrast then
          inc(LLightnum2, TRendererBsp.curline.fakecontrastlight);

        if LLightnum2 < 0 then
          LLightnum2 := 0
        else if LLightnum2 >= LIGHTLEVELS then
          LLightnum2 := LIGHTLEVELS - 1;

        if LSec2.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.fog_scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := true;
        end
        else
        begin
          TRenderer3dFloors.walllights2 := @TRendererMain.scalelight[LLightnum2];
          TRendererColumnDrawers.dc_fog2 := false;
        end;

        TRenderer3dFloors.dc_llindex2 := LLightnum2;
      end;

    end;
  end;

  // if a floor / ceiling plane is on the wrong side
  //  of the view plane, it is definitely invisible
  //  and doesn't need to be marked.

{$IFDEF DOOM_OR_STRIFE}
  // killough 3/7/98: add deep water check
  if TRendererBsp.frontsector.heightsec = -1 then
{$ENDIF}
  begin
    if TRendererBsp.frontsector.floorheight >= TRendererMain.viewz then
    begin
      // above view plane
      markfloor := false;
    end;

    if (TRendererBsp.frontsector.ceilingheight <= TRendererMain.viewz) and
       (TRendererBsp.frontsector.ceilingpic <> TRendererSky.skyflatnum) then
    begin
      // below view plane
      markceiling := false;
    end;
  end;

  // Compare before shifting
  LHigh_less_top := worldhigh < worldtop;
  LLow_greater_bottom := worldlow > worldbottom;

  // calculate incremental stepping values for texture edges
  worldtop := worldtop div WORLDUNIT;
//  worldtop := worldtop shr WORLDBITS;
  worldbottom := worldbottom div WORLDUNIT;
//  worldbottom := worldbottom shr WORLDBITS;

  topstep := - TEngineFixedRoutines.FixedMul(rw_scalestep, worldtop);

  topfrac := (int64(TRendererMain.centeryfrac) div WORLDUNIT) - (int64(worldtop) * int64(rw_scale)) shr FRACBITS; // R_WiggleFix

  bottomstep := - TEngineFixedRoutines.FixedMul(rw_scalestep, worldbottom);

  bottomfrac := (int64(TRendererMain.centeryfrac) div WORLDUNIT) - int64(worldbottom) * int64(rw_scale) shr FRACBITS;

  if Assigned(TRendererBsp.backsector) then
  begin
    worldhigh := worldhigh div WORLDUNIT;
//    worldhigh := worldhigh shr WORLDBITS;
    worldlow := worldlow div WORLDUNIT;
//    worldlow := worldlow shr WORLDBITS;

    if LHigh_less_top then
    begin
      pixhigh := (int64(TRendererMain.centeryfrac) div WORLDUNIT) - int64(worldhigh) * int64(rw_scale) shr FRACBITS;  // R_WiggleFix
      pixhighstep := -TEngineFixedRoutines.FixedMul(rw_scalestep, worldhigh);
    end;

    if LLow_greater_bottom then
    begin
      pixlow := (int64(TRendererMain.centeryfrac) div WORLDUNIT) - int64(worldlow) * int64(rw_scale) shr FRACBITS;  // R_WiggleFix
      pixlowstep := -TEngineFixedRoutines.FixedMul(rw_scalestep, worldlow);
    end;
  end;

  // render it
  if markceiling then
  begin
    if Assigned(TRendererPlane.ceilingplane) then
      TRendererPlane.ceilingplane := TRendererPlane.R_CheckPlane(TRendererPlane.ceilingplane, rw_x, rw_stopx - 1)
    else
      markceiling := false;
  end;

  if markfloor then
  begin
    if Assigned(TRendererPlane.floorplane) then
    begin
      // cph 2003/04/18  - ceilingplane and floorplane might be the same
      // visplane (e.g. if both skies); R_CheckPlane doesn't know about
      // modifications to the plane that might happen in parallel with the check
      // being made, so we have to override it and split them anyway if that is
      // a possibility, otherwise the floor marking would overwrite the ceiling
      // marking, resulting in HOM.
      if markceiling and (TRendererPlane.ceilingplane = TRendererPlane.floorplane) then
        TRendererPlane.floorplane := TRendererPlane.R_DupPlane(TRendererPlane.floorplane, rw_x, rw_stopx - 1)
      else
        TRendererPlane.floorplane := TRendererPlane.R_CheckPlane(TRendererPlane.floorplane, rw_x, rw_stopx - 1);
    end
    else
      markfloor := false;
  end;

  if TRendererBsp.curline.specialoffsets then
  begin
    if Assigned(LPds.midvis) then
    begin
      if Assigned(LPds.midsec) then
      begin
        TRendererSegs2.f_RenderSegLoop_3dFloors_Vis_SO(LPds); // version 207
      end
      else
      begin
        TRendererSegs2.f_RenderSegLoop_Vis_SO(LPds); // version 207
      end;
    end
    else
    begin
      if Assigned(LPds.midsec) then
      begin
        TRendererSegs2.f_RenderSegLoop_3dFloors_SO(LPds); // version 207
      end
      else
      begin
        TRendererSegs2.f_RenderSegLoop_SO(); // version 207
      end;
    end;
  end
  else
  begin
    if Assigned(LPds.midvis) then
    begin
      if Assigned(LPds.midsec) then
      begin
        TRendererSegs2.f_RenderSegLoop_3dFloors_Vis(LPds); // version 205
      end
      else
      begin
        TRendererSegs2.f_RenderSegLoop_Vis(LPds); // version 205
      end;
    end
    else
    begin
      if Assigned(LPds.midsec) then
      begin
        TRendererSegs2.f_RenderSegLoop_3dFloors(LPds); // version 205
      end
      else
      begin
        TRendererSegs2.f_RenderSegLoop(); // version 205
      end;
    end;
  end;

  LDidsolidcol := false;
  if midtexture = 0 then
    if markfloor or markceiling then
      for LI := AStart to AStop do
        if TRendererPlane.floorclip[LI] <= TRendererPlane.ceilingclip[LI] + 1 then
        begin
          solidcol[LI] := 1;
          LDidsolidcol := true;
        end;

  // cph - if a column was made solid by this wall, we _must_ save full clipping info
  if (Assigned(TRendererBsp.backsector)) and LDidsolidcol then
  begin
    if LPds.silhouette and SIL_BOTTOM = 0 then
    begin
      LPds.silhouette := LPds.silhouette or SIL_BOTTOM;
      LPds.bsilheight := TRendererBsp.backsector.floorheight;
    end;
    if LPds.silhouette and SIL_TOP = 0 then
    begin
      LPds.silhouette := LPds.silhouette or SIL_TOP;
      LPds.tsilheight := TRendererBsp.backsector.ceilingheight;
    end;
  end;

  // save sprite clipping info
  if ((LPds.silhouette and SIL_TOP <> 0) or maskedtexture) and
     (not Assigned(LPds.sprtopclip)) then
  begin
    TDelphiRoutines.memcpy(@TRendererPlane.openings[TRendererPlane.lastopening], @TRendererPlane.ceilingclip[AStart], SizeOf(TRendererPlane.ceilingclip[0]) * (rw_stopx - AStart));
{$IFDEF DEBUG}
    TRendererDebug.R_CheckClipTable(@TRendererPlane.ceilingclip, AStart, rw_stopx - 1);
{$ENDIF}
    LPds.sprtopclip := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - AStart]);
    TRendererPlane.lastopening := TRendererPlane.lastopening + rw_stopx - AStart;
  end;

  if ((LPds.silhouette and SIL_BOTTOM <> 0) or maskedtexture) and
     (not Assigned(LPds.sprbottomclip)) then
  begin
    TDelphiRoutines.memcpy(@TRendererPlane.openings[TRendererPlane.lastopening], @TRendererPlane.floorclip[AStart], SizeOf(TRendererPlane.floorclip[0]) * (rw_stopx - AStart));
{$IFDEF DEBUG}
    TRendererDebug.R_CheckClipTable(@TRendererPlane.floorclip, AStart, rw_stopx - 1);
{$ENDIF}
    LPds.sprbottomclip := PSmallIntArray(@TRendererPlane.openings[TRendererPlane.lastopening - AStart]);
    TRendererPlane.lastopening := TRendererPlane.lastopening + rw_stopx - AStart;
  end;

  if maskedtexture and (LPds.silhouette and SIL_TOP = 0) then
  begin
    LPds.silhouette := LPds.silhouette or SIL_TOP;
    LPds.tsilheight := MININT;
  end;
  if maskedtexture and (LPds.silhouette and SIL_BOTTOM = 0) then
  begin
    LPds.silhouette := LPds.silhouette or SIL_BOTTOM;
    LPds.bsilheight := MAXINT;
  end;
  inc(TRendererBsp.ds_p);
end;

end.
