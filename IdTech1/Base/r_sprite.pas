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
//  Multithreading sprite rendering
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_sprite;

{$I Doom32.inc}

interface

uses
  d_delphi,
  r_trans8;

type
  Pspriterenderinfo_t = ^spriterenderinfo_t;

  spritefunc_t = procedure(parms: Pspriterenderinfo_t);

  spriterenderinfo_t = record
    dc_x: integer;
    dc_yh, dc_yl: integer;
//    dc_iscale: integer;
    dc_texturemid: integer;
    dc_source: PByteArray;
//    dc_alpha: integer;
//    dc_fog: boolean;  // JVAL: Mars fog sectors
    num_batch_columns: integer;
//    dc_colormap: PByteArray;
//    dc_colormap32: PLongWordArray;
    proc: spritefunc_t;
  end;
  spriterenderinfo_tArray = array[0..$FFF] of spriterenderinfo_t;
  Pspriterenderinfo_tArray = ^spriterenderinfo_tArray;

//==============================================================================
//
// R_DrawColumnLowestMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnLowMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnMediumMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddLowestMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddLowMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddMediumMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddHiMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddHi_SmallStepMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnSubtractLowestMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnSubtractLowMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnSubtractMediumMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnSubtractHiMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageLowestMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageLowMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageMediumMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageHiMT
//
//==============================================================================

//
// Normal functions
//

//==============================================================================
//
// R_DrawMaskedColumnNormalMT
//
//==============================================================================

//==============================================================================
// R_DrawColumnLow_BatchMT
//
////////////////////////////////////////////////////////////////////////////////
// Batch functions
// Low res
//
//==============================================================================

//==============================================================================
// R_DrawColumnMedium_BatchMT
//
// Medium res
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAlphaMedium_BatchMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddMedium_BatchMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnSubtractMedium_BatchMT
//
//==============================================================================

//==============================================================================
// R_DrawColumnHi_BatchMT
//
// Hi res
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageMedium_BatchMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageHi_BatchMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAlphaHi_BatchMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddHi_BatchMT
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnSubtractHi_BatchMT
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererSpriteDrawers = class sealed
  public
    /// <summary>
    ///   Multithreaded 8 bit sprite column drawer for the lowest detail: it only draws even columns, 2 pixels wide
    ///   and 3 rows per texel, mapping the texel through dc_colormap. Takes its column data from the job record P.
    /// </summary>
    class procedure R_DrawColumnLowestMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Multithreaded 8 bit sprite column drawer for low detail: draws each texel of the column over 3 rows of the 8
    ///   bit screen, using dc_colormap. The column data come from the job record P.
    /// </summary>
    class procedure R_DrawColumnLowMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Multithreaded 8 bit sprite column drawer for normal detail, one texel per row, mapped through dc_colormap
    ///   with an unrolled inner loop. The column position and texture data come from the job record P.
    /// </summary>
    class procedure R_DrawColumnMediumMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Lowest detail 8 bit sprite column drawn additively over the screen through the add translation table
    ///   (curadd8table); only even columns, 3 rows and 2 pixels per texel.
    /// </summary>
    class procedure R_DrawColumnAddLowestMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Low detail 8 bit sprite column drawn additively over the screen with the add translation table
    ///   (curadd8table).
    /// </summary>
    class procedure R_DrawColumnAddLowMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Normal detail 8 bit sprite column drawn additively over the screen with the add translation table
    ///   (curadd8table), for translucent sprites that add light.
    /// </summary>
    class procedure R_DrawColumnAddMediumMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit sprite column drawn additively over the screen: each texel color from the colormap is added to the
    ///   destination pixel scaled by the alpha factor dc_alpha, per color component, with clamping.
    /// </summary>
    class procedure R_DrawColumnAddHiMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Variant of the 32 bit additive sprite column for a small texture step (the column is magnified): the scaled
    ///   add colors of the 256 palette entries are precomputed in a buffer so each texel is not recomputed for every
    ///   row it covers.
    /// </summary>
    class procedure R_DrawColumnAddHi_SmallStepMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Lowest detail 8 bit sprite column drawn subtractively through the subtract translation table
    ///   (cursubtract8table); only even columns, 3 rows and 2 pixels per texel.
    /// </summary>
    class procedure R_DrawColumnSubtractLowestMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Low detail 8 bit sprite column drawn subtractively through the subtract translation table
    ///   (cursubtract8table).
    /// </summary>
    class procedure R_DrawColumnSubtractLowMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Normal detail 8 bit sprite column drawn subtractively through the subtract translation table
    ///   (cursubtract8table).
    /// </summary>
    class procedure R_DrawColumnSubtractMediumMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit sprite column drawn subtractively: the texel color from the colormap is subtracted from the
    ///   destination pixel, scaled by dc_alpha, per color component with a floor at 0.
    /// </summary>
    class procedure R_DrawColumnSubtractHiMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Lowest detail 8 bit sprite column drawn as a 50 percent blend with the screen through the average
    ///   translation table (averagetrans8table); only even columns, 3 rows and 2 pixels per texel.
    /// </summary>
    class procedure R_DrawColumnAverageLowestMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Low detail 8 bit sprite column drawn as a 50 percent blend with the screen through the average translation
    ///   table (averagetrans8table).
    /// </summary>
    class procedure R_DrawColumnAverageLowMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Normal detail 8 bit sprite column drawn as a 50 percent blend with the screen through the average
    ///   translation table (averagetrans8table).
    /// </summary>
    class procedure R_DrawColumnAverageMediumMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit sprite column drawn as a 50 percent blend: each color component of the texel (from dc_colormap32) is
    ///   averaged with the destination pixel using the average_byte table.
    /// </summary>
    class procedure R_DrawColumnAverageHiMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit multithreaded drawer for an opaque masked (sprite or middle texture) column with light: each texel is
    ///   lit by the hi detail light level tables, or by the inverse or custom colormap when the light level is
    ///   negative or a custom colormap is set.
    /// </summary>
    class procedure R_DrawMaskedColumnNormalMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Low detail 8 bit batch drawer: the same texel is written to num_batch_columns adjacent screen columns, with
    ///   each texel covering 3 rows, to draw several equal columns in one pass.
    /// </summary>
    class procedure R_DrawColumnLow_BatchMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Normal detail 8 bit batch drawer: every texel of the column is written to num_batch_columns adjacent screen
    ///   pixels on its row through dc_colormap.
    /// </summary>
    class procedure R_DrawColumnMedium_BatchMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   8 bit batch drawer with alpha: each texel is blended with the screen through the alpha translation table and
    ///   written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAlphaMedium_BatchMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   8 bit batch drawer with additive blending: each texel is added to the screen through the add translation
    ///   table and written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAddMedium_BatchMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   8 bit batch drawer with subtractive blending: each texel is subtracted from the screen through the subtract
    ///   translation table and written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnSubtractMedium_BatchMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit batch drawer for opaque columns: every texel is lit with the hi detail light tables (or the palette
    ///   for custom colormaps) and written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnHi_BatchMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   8 bit batch drawer that blends each texel 50 percent with the screen through the average table, written to
    ///   num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAverageMedium_BatchMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit batch drawer that blends each texel 50 percent with the screen, per color component, written to
    ///   num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAverageHi_BatchMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit batch drawer that blends each texel with the screen using the alpha factor dc_alpha (texel weight
    ///   alpha, screen weight the rest), written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAlphaHi_BatchMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit batch drawer that adds each texel, scaled by dc_alpha, to the screen pixels with clamping, written to
    ///   num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAddHi_BatchMT(AP: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit batch drawer that subtracts each texel, scaled by dc_alpha, from the screen pixels with a floor at 0,
    ///   written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnSubtractHi_BatchMT(AP: Pspriterenderinfo_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSprite = class sealed
  public
    //==============================================================================
    //
    // R_SpriteAddMTInfo
    //
    //==============================================================================
    /// <summary>
    ///   Reserves the next job record of the sprite jobs array (growing it in the zone when full) and returns it so
    ///   the caller can fill the column parameters and the drawing proc. Used while sprites are drawn, when the
    ///   multithreaded renderer delays the column drawing.
    /// </summary>
    class function R_SpriteAddMTInfo: Pspriterenderinfo_t; static;
    //==============================================================================
    //
    // R_SpriteRenderMT
    //
    //==============================================================================
    /// <summary>
    ///   Executes the queued sprite column jobs: splits them over up to MAXSPRITETHREADS (16) worker threads, limited
    ///   by the CPU count, each thread running the jobs whose index is its thread number modulo the thread count.
    ///   Does nothing when no jobs are queued.
    /// </summary>
    class procedure R_SpriteRenderMT; static;
  end;


implementation

uses
  doomdef,
  i_system,
  mt_utils,
  m_fixed,
  r_draw,
  r_main,
  r_precalc,
  r_column,
{$IFDEF DOOM_OR_STRIFE}
  r_colormaps,
{$ENDIF}
  v_video,
  z_zone;

const
  MAXSPRITETHREADS = 16;


type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSpriteLocal = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      SPRIDS: array[0..MAXSPRITETHREADS - 1] of integer = (
        0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
      );
    class var
      maxspritejobs: integer;
      numspritejobs: integer;
      spritejobs: Pspriterenderinfo_tArray;
      numspritethreads: integer;
  public
    class function _sprite_render_thr(AP: pointer): integer; stdcall; static;
  end;

//==============================================================================
//
// R_DrawColumnLowestMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnLowestMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LBuf: twobytes_t;
begin
  if odd(AP.dc_x) then
    exit;

  LCount := (AP.dc_yh - AP.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBuf.byte1 := {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LBuf.byte2 := LBuf.byte1;

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (AP.dc_yh - AP.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LBuf.byte1 := {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LBuf.byte2 := LBuf.byte1;
    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnLowMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnLowMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LBdest: byte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
begin
  LCount := (AP.dc_yh - AP.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBdest := {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (AP.dc_yh - AP.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);

    inc(LFrac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnMediumMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnMediumMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LFraclimit2: fixed_t;
  LSwidth: integer;
  LDc_local: PByteArray;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LFraclimit2 := LFrac + (LCount - 16) * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH;
  LDc_local := AP.dc_source;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit2 do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;

  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//
// RenderStyle Add
//

//==============================================================================
//
// R_DrawColumnAddLowestMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddLowestMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LBuf: twobytes_t;
begin
  if odd(AP.dc_x) then
    exit;

  LCount := (AP.dc_yh - AP.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBuf.byte1 := TRendererTrans8.curadd8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    LBuf.byte2 := LBuf.byte1;

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (AP.dc_yh - AP.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LBuf.byte1 := TRendererTrans8.curadd8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    LBuf.byte2 := LBuf.byte1;
    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddLowMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddLowMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LBdest: byte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
begin
  LCount := (AP.dc_yh - AP.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBdest := TRendererTrans8.curadd8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (AP.dc_yh - AP.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LDest^ := TRendererTrans8.curadd8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);

    inc(LFrac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddMediumMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddMediumMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac < LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererTrans8.curadd8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererTrans8.curadd8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererTrans8.curadd8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddHiMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddHiMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LAddfactor: fixed_t;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC1, LC2, LR, LG, LB: Cardinal;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH;

  LAddfactor := {p.}TRendererColumnDrawers.dc_alpha;

  LFraclimit := LFrac + LFracstep * LCount;

  while LFrac < LFraclimit do
  begin
    LC1 := LDestl^;
    LC2 := {p.}TRendererColumnDrawers.dc_colormap32[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    // Color averaging
    LR1 := LC1;
    LG1 := LC1 shr 8;
    LB1 := LC1 shr 16;
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    if LAddfactor < FRACUNIT then
    begin
      LR2 := (LR2 * LAddfactor) shr FRACBITS;
      LG2 := (LG2 * LAddfactor) shr FRACBITS;
      LB2 := (LB2 * LAddfactor) shr FRACBITS;
    end;

    LR := LR2 + LR1;
    if LR > 255 then
      LR := 255;
    LG := LG2 + LG1;
    if LG > 255 then
      LG := 255;
    LB := LB2 + LB1;
    if LB > 255 then
      LB := 255;

    LDestl^ := LR + LG shl 8 + LB shl 16;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddHi_SmallStepMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddHi_SmallStepMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LAddfactor: fixed_t;
// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC1, LC2, LR, LG, LB: Cardinal;
  LPb: PByte;
  LPl, LPl2: PLongWord;
  LAddbuf32: array[0..255] of Cardinal;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH;

  LAddfactor := {p.}TRendererColumnDrawers.dc_alpha;

  LFraclimit := LFrac + LFracstep * LCount;

  if (LFrac >= 0) and (LFraclimit < 256 * FRACUNIT) then
  begin
    LPl := @LAddbuf32[Cardinal(LFrac) shr FRACBITS];
    LPl2 := @LAddbuf32[Cardinal(LFraclimit) shr FRACBITS + 1];
    LPb := @AP.dc_source[Cardinal(LFrac) shr FRACBITS];
    if LAddfactor < FRACUNIT then
    begin
      while LPl <> LPl2 do
      begin
        LPl^ := {p.}TRendererColumnDrawers.dc_colormap32[LPb^];
        PByteArray(LPl)[0] := (PByteArray(LPl)[0] * LAddfactor) shr FRACBITS;
        PByteArray(LPl)[1] := (PByteArray(LPl)[1] * LAddfactor) shr FRACBITS;
        PByteArray(LPl)[2] := (PByteArray(LPl)[2] * LAddfactor) shr FRACBITS;
        Inc(LPl);
        Inc(LPb);
      end;
    end
    else
    begin
      while LPl <> LPl2 do
      begin
        LPl^ := {p.}TRendererColumnDrawers.dc_colormap32[LPb^];
        Inc(LPl);
        Inc(LPb);
      end;
    end;
    while LFrac < LFraclimit do
    begin
      LPl := @LAddbuf32[Cardinal(LFrac) shr FRACBITS];
      PByteArray(LDestl)[0] := TRendererPrecalc.add32_c[PByteArray(LPl)[0] + PByteArray(LDestl)[0]];
      PByteArray(LDestl)[1] := TRendererPrecalc.add32_c[PByteArray(LPl)[1] + PByteArray(LDestl)[1]];
      PByteArray(LDestl)[2] := TRendererPrecalc.add32_c[PByteArray(LPl)[2] + PByteArray(LDestl)[2]];

      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      inc(LFrac, LFracstep);
    end;
  end
  else while LFrac < LFraclimit do
  begin
    LC1 := LDestl^;
    LC2 := {p.}TRendererColumnDrawers.dc_colormap32[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    // Color averaging
    LR1 := LC1;
    LG1 := LC1 shr 8;
    LB1 := LC1 shr 16;
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    if LAddfactor < FRACUNIT then
    begin
      LR2 := (LR2 * LAddfactor) shr FRACBITS;
      LG2 := (LG2 * LAddfactor) shr FRACBITS;
      LB2 := (LB2 * LAddfactor) shr FRACBITS;
    end;

    LR := LR2 + LR1;
    if LR > 255 then
      LR := 255;
    LG := LG2 + LG1;
    if LG > 255 then
      LG := 255;
    LB := LB2 + LB1;
    if LB > 255 then
      LB := 255;

    LDestl^ := LR + LG shl 8 + LB shl 16;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//
// Renderstyle subtract
//

//==============================================================================
//
// R_DrawColumnSubtractLowestMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractLowestMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LBuf: twobytes_t;
begin
  if odd(AP.dc_x) then
    exit;

  LCount := (AP.dc_yh - AP.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBuf.byte1 := TRendererTrans8.cursubtract8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    LBuf.byte2 := LBuf.byte1;

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (AP.dc_yh - AP.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LBuf.byte1 := TRendererTrans8.cursubtract8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    LBuf.byte2 := LBuf.byte1;
    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractLowMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractLowMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LBdest: byte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
begin
  LCount := (AP.dc_yh - AP.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBdest := TRendererTrans8.cursubtract8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (AP.dc_yh - AP.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LDest^ := TRendererTrans8.cursubtract8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);

    inc(LFrac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractMediumMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractMediumMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac < LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererTrans8.cursubtract8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererTrans8.cursubtract8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererTrans8.cursubtract8table[LDest^ + ({p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractHiMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractHiMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LSubfactor: fixed_t;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC1, LC2, LR, LG, LB: Cardinal;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH;

  LSubfactor := {p.}TRendererColumnDrawers.dc_alpha;

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac < LFraclimit do
  begin
    LC1 := LDestl^;
    LC2 := {p.}TRendererColumnDrawers.dc_colormap32[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    // Color averaging
    LR1 := LC1;
    LG1 := LC1 shr 8;
    LB1 := LC1 shr 16;
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    if LSubfactor < FRACUNIT then
    begin
      LR2 := (LR2 * LSubfactor) shr FRACBITS;
      LG2 := (LG2 * LSubfactor) shr FRACBITS;
      LB2 := (LB2 * LSubfactor) shr FRACBITS;
    end;

    if LR2 > LR1 then
      LR := 0
    else
      LR := LR1 - LR2;
    if LG2 > LG1 then
      LG := 0
    else
      LG := LG1 - LG2;
    if LB2 > LB1 then
      LB := 0
    else
      LB := LB1 - LB2;

    LDestl^ := LR + LG shl 8 + LB shl 16;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//
// Average
//

//==============================================================================
//
// R_DrawColumnAverageLowestMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAverageLowestMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LBuf: twobytes_t;
begin
  if odd(AP.dc_x) then
    exit;

  LCount := (AP.dc_yh - AP.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBuf.byte1 := TRendererTrans8.averagetrans8table[(LDest^ shl 8) + {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];
    LBuf.byte2 := LBuf.byte1;

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (AP.dc_yh - AP.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LBuf.byte1 := TRendererTrans8.averagetrans8table[(LDest^ shl 8) + {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];
    LBuf.byte2 := LBuf.byte1;
    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageLowMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAverageLowMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LBdest: byte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
begin
  LCount := (AP.dc_yh - AP.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBdest := TRendererTrans8.averagetrans8table[(LDest^ shl 8) + {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (AP.dc_yh - AP.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LDest^ := TRendererTrans8.averagetrans8table[(LDest^ shl 8) + {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];
    inc(LDest, LSwidth);

    inc(LFrac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageMediumMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAverageMediumMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererTrans8.averagetrans8table[(LDest^ shl 8) + {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageHiMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAverageHiMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDestb: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LSrc: PByteArray;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  if LCount < 0 then
    exit;

  LDestb := @((TRendererDraw.ylookupl[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH;

  while LCount >= 0 do
  begin
    LSrc := @{p.}TRendererColumnDrawers.dc_colormap32[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    PByteArray(LDestb)[0] := TRendererPrecalc.average_byte[LSrc[0] + PByteArray(LDestb)[0]];
    PByteArray(LDestb)[1] := TRendererPrecalc.average_byte[LSrc[1] + PByteArray(LDestb)[1]];
    PByteArray(LDestb)[2] := TRendererPrecalc.average_byte[LSrc[2] + PByteArray(LDestb)[2]];

    LDestb := PByte(NativeInt(LDestb) + LSwidth);
    inc(LFrac, LFracstep);
    dec(LCount);
  end;
end;

//
// Normal functions
//

//==============================================================================
//
// R_DrawMaskedColumnNormalMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawMaskedColumnNormalMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDestl: PLongWord;
  LSpot: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LR1, LG1, LB1: byte;
  LC: Cardinal;
  LFactor: integer;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LDc_local: PByteArray;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;
  LDc_local := AP.dc_source;
{$IFDEF DOOM_OR_STRIFE}
  if not Assigned(TRendererColormapsState.customcolormap) then
  begin
{$ENDIF}
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBf_r, LBf_g, LBf_b, {p.}TRendererColumnDrawers.dc_fog);
      {$UNDEF INVERSECOLORMAPS}
      {$UNDEF CUSTOMCOLORMAP}
      {$I R_DrawMaskedColumnNormalMT.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$UNDEF CUSTOMCOLORMAP}
      {$I R_DrawMaskedColumnNormalMT.inc}
    end;
{$IFDEF DOOM_OR_STRIFE}
  end
  else
  begin
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBf_r, LBf_g, LBf_b, {p.}TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
      {$UNDEF INVERSECOLORMAPS}
      {$DEFINE CUSTOMCOLORMAP}
      {$I R_DrawMaskedColumnNormalMT.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$DEFINE CUSTOMCOLORMAP}
      {$I R_DrawMaskedColumnNormalMT.inc}
    end;
  end;
{$ENDIF}
end;

//==============================================================================
// R_DrawColumnLow_BatchMT
//
////////////////////////////////////////////////////////////////////////////////
// Batch functions
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnLow_BatchMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LBdest: byte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LCnt: integer;
begin
  LCount := (AP.dc_yh - AP.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH - AP.num_batch_columns;

  for LI := 0 to LCount - 1 do
  begin
    LBdest := {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (AP.dc_yh - AP.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LBdest := {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    inc(LFrac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnMedium_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnMedium_BatchMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
{$IFNDEF NO_INLINE_LOOPS}
  LFraclimit2: fixed_t;
{$ENDIF}
  LSwidth: integer;
  LDc_local: PByteArray;
  LBdest: byte;
  LLightDest: Cardinal;
  LRest_batch_columns: integer;
  LNum_iters: integer;
  LCnt: integer;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
{$IFNDEF NO_INLINE_LOOPS}
  LFraclimit2 := LFrac + (LCount - 16) * LFracstep;
{$ENDIF}  
  LSwidth := TGameDefState.SCREENWIDTH - AP.num_batch_columns;
  LDc_local := AP.dc_source;

  if AP.num_batch_columns >= 4 then
  begin
    LRest_batch_columns := AP.num_batch_columns mod 4;
    LNum_iters := AP.num_batch_columns div 4;

    if LRest_batch_columns = 0 then
    begin
{$IFNDEF NO_INLINE_LOOPS}
      while LFrac <= LFraclimit2 do
      begin
      // Re-map color indices from wall texture column
      //  using a lighting/special effects LUT.
        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);
      end;
{$ENDIF}
      while LFrac <= LFraclimit do
      begin
      // Re-map color indices from wall texture column
      //  using a lighting/special effects LUT.
        LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLightDest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);
      end;
      exit;
    end;

{$IFNDEF NO_INLINE_LOOPS}
    while LFrac <= LFraclimit2 do
    begin
    // Re-map color indices from wall texture column
    //  using a lighting/special effects LUT.
      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);

      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);
    end;
{$ENDIF}
    while LFrac <= LFraclimit do
    begin
    // Re-map color indices from wall texture column
    //  using a lighting/special effects LUT.
      LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLightDest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLightDest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      LCnt := LRest_batch_columns;
      while LCnt > 0 do
      begin
        LDest^ := LBdest;
        inc(LDest);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);
      inc(LFrac, LFracstep);
    end;
    exit;
  end;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
{$IFNDEF NO_INLINE_LOOPS}
  while LFrac <= LFraclimit2 do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
{$ENDIF}
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LBdest := {p.}TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAlphaMedium_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAlphaMedium_BatchMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDest: PByte;
  LB: byte;
  LU: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LCnt: integer;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - AP.num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    LB := {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LU := LB shl 8;
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := TRendererTrans8.curtrans8table[LDest^ + LU];
      inc(LDest);
      dec(LCnt);
    end;

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddMedium_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddMedium_BatchMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDest: PByte;
  LB: byte;
  LU: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LCnt: integer;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - AP.num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    LB := {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LU := LB shl 8;
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := TRendererTrans8.curadd8table[LDest^ + LU];
      inc(LDest);
      dec(LCnt);
    end;

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractMedium_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractMedium_BatchMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDest: PByte;
  LB: byte;
  LU: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LCnt: integer;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - AP.num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    LB := {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LU := LB shl 8;
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := TRendererTrans8.cursubtract8table[LDest^ + LU];
      inc(LDest);
      dec(LCnt);
    end;

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnHi_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnHi_BatchMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDestl: PLongWord;
  LDeststop: PLongWord;
  LDeststopX4: PLongWord;
  LLdest: Cardinal;
  LC: Cardinal;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSpot: integer;
  LLastspot: integer;
  LSwidth: integer;
  LLfactor: integer;
  LR1, LG1, LB1: byte;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LPal: PLongWordArray;
  LPitch: integer;
  LBuf: twolongwords_t;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  if LCount < 0 then
    exit;

{$IFDEF DOOM_OR_STRIFE}
  if Assigned(TRendererColormapsState.customcolormap) then
    LPal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    LPal := @TVideoRoutines.curpal;

  LDestl := @((TRendererDraw.ylookupl[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);
  LPitch := AP.num_batch_columns * SizeOf(Cardinal);
  LDeststop := PLongWord(NativeInt(LDestl) + LPitch);
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - LPitch;
  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;
  LLfactor := TRendererColumnDrawers.dc_lightlevel;

  if AP.num_batch_columns > 4 then
  begin
    LLastspot := 128;
    LLdest := 0; // JVAL: avoid compiler warning
    LDeststopX4 := PLongWord(NativeInt(LDeststop) - 4 * SizeOf(pointer));
    if LLfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, {p.}TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
      while LCount >= 0 do
      begin
        LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
        if LLastspot <> LSpot then
        begin
          LC := LPal[AP.dc_source[LSpot]];
          LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];
          LBuf.longword1 := LLdest;
          LBuf.longword2 := LLdest;
          LLastspot := LSpot;
        end;

        while NativeInt(LDestl) <= NativeInt(LDeststopX4) do
        begin
          PInt64(LDestl)^ := PInt64(@LBuf)^;
          inc(LDestl, 2);
          PInt64(LDestl)^ := PInt64(@LBuf)^;
          inc(LDestl, 2);
        end;

        while NativeInt(LDestl) < NativeInt(LDeststop) do
        begin
          LDestl^ := LLdest;
          inc(LDestl);
        end;

        LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
        LDeststop := PLongWord(NativeInt(LDestl) + LPitch);
        LDeststopX4 := PLongWord(NativeInt(LDeststop) - 4 * SizeOf(pointer));
        inc(LFrac, LFracstep);
        dec(LCount);
      end;
    end
    else
    begin
      while LCount >= 0 do
      begin
        LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
        if LLastspot <> LSpot then
        begin
          LC := LPal[AP.dc_source[LSpot]];
          LR1 := LC;
          LG1 := LC shr 8;
          LB1 := LC shr 16;
          LLdest := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];
          LBuf.longword1 := LLdest;
          LBuf.longword2 := LLdest;
          LLastspot := LSpot;
        end;

        while NativeInt(LDestl) < NativeInt(LDeststopX4) do
        begin
          PInt64(LDestl)^ := PInt64(@LBuf)^;
          inc(LDestl, 2);
          PInt64(LDestl)^ := PInt64(@LBuf)^;
          inc(LDestl, 2);
        end;

        while NativeInt(LDestl) < NativeInt(LDeststop) do
        begin
          LDestl^ := LLdest;
          inc(LDestl);
        end;

        LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
        LDeststop := PLongWord(NativeInt(LDestl) + LPitch);
        LDeststopX4 := PLongWord(NativeInt(LDeststop) - 4 * SizeOf(pointer));
        inc(LFrac, LFracstep);
        dec(LCount);
      end;
    end;
  end
  else
  begin
    if LLfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, {p.}TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
      while LCount >= 0 do
      begin
        LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
        LC := LPal[AP.dc_source[LSpot]];
        LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

        while NativeInt(LDestl) < NativeInt(LDeststop) do
        begin
          LDestl^ := LLdest;
          inc(LDestl);
        end;

        LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
        LDeststop := PLongWord(NativeInt(LDestl) + LPitch);
        inc(LFrac, LFracstep);
        dec(LCount);
      end;
    end
    else
    begin
      while LCount >= 0 do
      begin
        LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
        LC := LPal[AP.dc_source[LSpot]];
        LR1 := LC;
        LG1 := LC shr 8;
        LB1 := LC shr 16;
        LLdest := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];

        while NativeInt(LDestl) < NativeInt(LDeststop) do
        begin
          LDestl^ := LLdest;
          inc(LDestl);
        end;

        LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
        LDeststop := PLongWord(NativeInt(LDestl) + LPitch);
        inc(LFrac, LFracstep);
        dec(LCount);
      end;
    end;
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageMedium_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAverageMedium_BatchMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDest: PByte;
  LB: byte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LCnt: integer;
  LTbl: PByteArray;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - AP.num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    LB := {p.}TRendererColumnDrawers.dc_colormap[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LTbl := @TRendererTrans8.averagetrans8table[LB shl 8];
    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LTbl[LDest^];
      inc(LDest);
      dec(LCnt);
    end;

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageHi_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAverageHi_BatchMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDestb: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LDeststop: PByte;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LC3: Cardinal;
  LRr, LGg, LBb: PByteArray;

begin
  LCount := AP.dc_yh - AP.dc_yl;

  if LCount < 0 then
    exit;

  LDestb := @((TRendererDraw.ylookupl[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - AP.num_batch_columns * SizeOf(Cardinal);

  while LCount >= 0 do
  begin
    LC3 := {p.}TRendererColumnDrawers.dc_colormap32[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LR1 := LC3;
    LG1 := LC3 shr 8;
    LB1 := LC3 shr 16;
    LRr := @TRendererPrecalc.average_byte[LR1];
    LGg := @TRendererPrecalc.average_byte[LG1];
    LBb := @TRendererPrecalc.average_byte[LB1];

    LDeststop := LDestb;
    inc(LDeststop, 4 * AP.num_batch_columns);
    while LDestb <> LDeststop do
    begin
      PByteArray(LDestb)[0] := LRr[PByteArray(LDestb)[0]];
      PByteArray(LDestb)[1] := LGg[PByteArray(LDestb)[1]];
      PByteArray(LDestb)[2] := LBb[PByteArray(LDestb)[2]];
      Inc(LDestb, 4);
    end;

    LDestb := PByte(NativeInt(LDestb) + LSwidth);
    inc(LFrac, LFracstep);
    dec(LCount);
  end;
end;

//==============================================================================
//
// R_DrawColumnAlphaHi_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAlphaHi_BatchMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LCfrac2: fixed_t;
  LFactor1: fixed_t;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LFr2, LFg2, LFb2: integer;
  LC1, LC2, LR, LG, LB: Cardinal;

  LCnt: integer;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - AP.num_batch_columns * SizeOf(Cardinal);
  LCfrac2 := {p.}TRendererColumnDrawers.dc_alpha;
  LFactor1 := FRACUNIT - 1 - LCfrac2;

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac <= LFraclimit do
  begin
    LC2 := {p.}TRendererColumnDrawers.dc_colormap32[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    LFr2 := LCfrac2 * LR2;
    LFg2 := LCfrac2 * LG2;
    LFb2 := LCfrac2 * LB2;

    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
    // Color averaging
      LC1 := LDestl^;
      LR1 := LC1;
      LG1 := LC1 shr 8;
      LB1 := LC1 shr 16;

      LR := ((LFr2) + (LR1 * LFactor1)) shr FRACBITS;
      LG := ((LFg2) + (LG1 * LFactor1)) shr FRACBITS;
      LB := ((LFb2) + (LB1 * LFactor1)) and $FF0000;

      LDestl^ := LR + LG shl 8 + LB;
      inc(LDestl);
      dec(LCnt);
    end;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddHi_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddHi_BatchMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;

  LAddfactor: integer;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC1, LC2, LR, LG, LB: Cardinal;

  LCnt: integer;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - AP.num_batch_columns * SizeOf(Cardinal);

  LAddfactor := {p.}TRendererColumnDrawers.dc_alpha;

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac <= LFraclimit do
  begin
    LC2 := {p.}TRendererColumnDrawers.dc_colormap32[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    if LAddfactor < FRACUNIT then
    begin
      LR2 := (LR2 * LAddfactor) shr FRACBITS;
      LG2 := (LG2 * LAddfactor) shr FRACBITS;
      LB2 := (LB2 * LAddfactor) shr FRACBITS;
    end;

    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
    // Color averaging
      LC1 := LDestl^;
      LR1 := LC1;
      LG1 := LC1 shr 8;
      LB1 := LC1 shr 16;

      LR := LR2 + LR1;
      if LR > 255 then
        LR := 255;
      LG := LG2 + LG1;
      if LG > 255 then
        LG := 255;
      LB := LB2 + LB1;
      if LB > 255 then
        LB := 255;

      LDestl^ := LR + LG shl 8 + LB shl 16;
      inc(LDestl);
      dec(LCnt);
    end;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractHi_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractHi_BatchMT(AP: Pspriterenderinfo_t);
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;

  LSubfactor: integer;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC1, LC2, LR, LG, LB: Cardinal;

  LCnt: integer;
begin
  LCount := AP.dc_yh - AP.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[AP.dc_yl]^)[TRendererDraw.columnofs[AP.dc_x]]);

  LFracstep := {p.}TRendererColumnDrawers.dc_iscale;
  LFrac := AP.dc_texturemid + (AP.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - AP.num_batch_columns * SizeOf(Cardinal);

  LSubfactor := {p.}TRendererColumnDrawers.dc_alpha;

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac <= LFraclimit do
  begin
    LC2 := {p.}TRendererColumnDrawers.dc_colormap32[AP.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    if LSubfactor < FRACUNIT then
    begin
      LR2 := (LR2 * LSubfactor) shr FRACBITS;
      LG2 := (LG2 * LSubfactor) shr FRACBITS;
      LB2 := (LB2 * LSubfactor) shr FRACBITS;
    end;

    LCnt := AP.num_batch_columns;
    while LCnt > 0 do
    begin
    // Color averaging
      LC1 := LDestl^;
      LR1 := LC1;
      LG1 := LC1 shr 8;
      LB1 := LC1 shr 16;

      if LR2 > LR1 then
        LR := 0
      else
        LR := LR1 - LR2;
      if LG2 > LG1 then
        LG := 0
      else
        LG := LG1 - LG2;
      if LB2 > LB1 then
        LB := 0
      else
        LB := LB1 - LB2;

      LDestl^ := LR + LG shl 8 + LB shl 16;
      inc(LDestl);
      dec(LCnt);
    end;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_SpriteAddMTInfo
//
//==============================================================================
class function TRendererSprite.R_SpriteAddMTInfo: Pspriterenderinfo_t;
begin
  inc(TRendererSpriteLocal.numspritejobs);
  if TRendererSpriteLocal.numspritejobs >= TRendererSpriteLocal.maxspritejobs then
  begin
    TRendererSpriteLocal.spritejobs := TZoneRoutines.Z_Realloc(TRendererSpriteLocal.spritejobs, TRendererSpriteLocal.numspritejobs * SizeOf(spriterenderinfo_t), PU_STATIC, nil);
    TRendererSpriteLocal.maxspritejobs := TRendererSpriteLocal.numspritejobs;
  end;
  result := @TRendererSpriteLocal.spritejobs[TRendererSpriteLocal.numspritejobs - 1];
end;

//==============================================================================
//
// _sprite_render_thr
//
//==============================================================================
class function TRendererSpriteLocal._sprite_render_thr(AP: pointer): integer; stdcall;
var
  LI: integer;
begin
  LI := PInteger(AP)^;
  while LI < numspritejobs do
  begin
    spritejobs[LI].proc(@spritejobs[LI]);
    Inc(LI, numspritethreads);
  end;
  result := 0;
end;

//==============================================================================
//
// R_SpriteRenderMT
//
//==============================================================================
class procedure TRendererSprite.R_SpriteRenderMT;
var
  LNcpus: integer;
begin
  if TRendererSpriteLocal.numspritejobs = 0 then
    exit;

  TRendererSpriteLocal.numspritethreads := TRendererSpriteLocal.numspritejobs;
  LNcpus := TSystemRoutines.I_GetNumCPUs;
  if LNcpus > MAXSPRITETHREADS then
    LNcpus := MAXSPRITETHREADS;
  if TRendererSpriteLocal.numspritethreads > LNcpus then
    TRendererSpriteLocal.numspritethreads := LNcpus;

  case TRendererSpriteLocal.numspritethreads of
    1: TRendererSpriteLocal._sprite_render_thr(@TRendererSpriteLocal.SPRIDS[0]);
    2: TWorkerRoutines.MT_Execute(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1]
        );
    3: TWorkerRoutines.MT_Execute(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2]
        );
    4: TWorkerRoutines.MT_Execute4(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3]
        );
    5: TWorkerRoutines.MT_Execute(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4]
        );
    6: TWorkerRoutines.MT_Execute6(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[5]
        );
    7: TWorkerRoutines.MT_Execute(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[5],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[6]
        );
    8: TWorkerRoutines.MT_Execute8(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[5],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[6],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[7]
        );
    9: TWorkerRoutines.MT_Execute(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[5],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[6],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[7],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[8]
        );
   10: TWorkerRoutines.MT_Execute(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[5],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[6],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[7],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[8],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[9]
        );
   11: TWorkerRoutines.MT_Execute(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[5],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[6],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[7],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[8],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[9],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[10]
        );
   12: TWorkerRoutines.MT_Execute12(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[5],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[6],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[7],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[8],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[9],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[10],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[11]
        );
   13: TWorkerRoutines.MT_Execute(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[5],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[6],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[7],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[8],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[9],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[10],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[11],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[12]
        );
   14: TWorkerRoutines.MT_Execute(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[5],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[6],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[7],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[8],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[9],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[10],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[11],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[12],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[13]
        );
   15: TWorkerRoutines.MT_Execute(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[5],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[6],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[7],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[8],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[9],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[10],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[11],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[12],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[13],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[14]
        );
  else TWorkerRoutines.MT_Execute16(
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[0],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[1],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[2],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[3],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[4],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[5],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[6],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[7],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[8],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[9],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[10],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[11],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[12],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[13],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[14],
        @TRendererSpriteLocal._sprite_render_thr, @TRendererSpriteLocal.SPRIDS[15]
        );
  end;

  TRendererSpriteLocal.numspritejobs := 0;
end;

end.
