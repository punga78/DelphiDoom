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

{$I Doom32.inc}

unit r_sprite;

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
    class procedure R_DrawColumnLowestMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Multithreaded 8 bit sprite column drawer for low detail: draws each texel of the column over 3 rows of the 8
    ///   bit screen, using dc_colormap. The column data come from the job record P.
    /// </summary>
    class procedure R_DrawColumnLowMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Multithreaded 8 bit sprite column drawer for normal detail, one texel per row, mapped through dc_colormap
    ///   with an unrolled inner loop. The column position and texture data come from the job record P.
    /// </summary>
    class procedure R_DrawColumnMediumMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Lowest detail 8 bit sprite column drawn additively over the screen through the add translation table
    ///   (curadd8table); only even columns, 3 rows and 2 pixels per texel.
    /// </summary>
    class procedure R_DrawColumnAddLowestMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Low detail 8 bit sprite column drawn additively over the screen with the add translation table
    ///   (curadd8table).
    /// </summary>
    class procedure R_DrawColumnAddLowMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Normal detail 8 bit sprite column drawn additively over the screen with the add translation table
    ///   (curadd8table), for translucent sprites that add light.
    /// </summary>
    class procedure R_DrawColumnAddMediumMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit sprite column drawn additively over the screen: each texel color from the colormap is added to the
    ///   destination pixel scaled by the alpha factor dc_alpha, per color component, with clamping.
    /// </summary>
    class procedure R_DrawColumnAddHiMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Variant of the 32 bit additive sprite column for a small texture step (the column is magnified): the scaled
    ///   add colors of the 256 palette entries are precomputed in a buffer so each texel is not recomputed for every
    ///   row it covers.
    /// </summary>
    class procedure R_DrawColumnAddHi_SmallStepMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Lowest detail 8 bit sprite column drawn subtractively through the subtract translation table
    ///   (cursubtract8table); only even columns, 3 rows and 2 pixels per texel.
    /// </summary>
    class procedure R_DrawColumnSubtractLowestMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Low detail 8 bit sprite column drawn subtractively through the subtract translation table
    ///   (cursubtract8table).
    /// </summary>
    class procedure R_DrawColumnSubtractLowMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Normal detail 8 bit sprite column drawn subtractively through the subtract translation table
    ///   (cursubtract8table).
    /// </summary>
    class procedure R_DrawColumnSubtractMediumMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit sprite column drawn subtractively: the texel color from the colormap is subtracted from the
    ///   destination pixel, scaled by dc_alpha, per color component with a floor at 0.
    /// </summary>
    class procedure R_DrawColumnSubtractHiMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Lowest detail 8 bit sprite column drawn as a 50 percent blend with the screen through the average
    ///   translation table (averagetrans8table); only even columns, 3 rows and 2 pixels per texel.
    /// </summary>
    class procedure R_DrawColumnAverageLowestMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Low detail 8 bit sprite column drawn as a 50 percent blend with the screen through the average translation
    ///   table (averagetrans8table).
    /// </summary>
    class procedure R_DrawColumnAverageLowMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Normal detail 8 bit sprite column drawn as a 50 percent blend with the screen through the average
    ///   translation table (averagetrans8table).
    /// </summary>
    class procedure R_DrawColumnAverageMediumMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit sprite column drawn as a 50 percent blend: each color component of the texel (from dc_colormap32) is
    ///   averaged with the destination pixel using the average_byte table.
    /// </summary>
    class procedure R_DrawColumnAverageHiMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit multithreaded drawer for an opaque masked (sprite or middle texture) column with light: each texel is
    ///   lit by the hi detail light level tables, or by the inverse or custom colormap when the light level is
    ///   negative or a custom colormap is set.
    /// </summary>
    class procedure R_DrawMaskedColumnNormalMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Low detail 8 bit batch drawer: the same texel is written to num_batch_columns adjacent screen columns, with
    ///   each texel covering 3 rows, to draw several equal columns in one pass.
    /// </summary>
    class procedure R_DrawColumnLow_BatchMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   Normal detail 8 bit batch drawer: every texel of the column is written to num_batch_columns adjacent screen
    ///   pixels on its row through dc_colormap.
    /// </summary>
    class procedure R_DrawColumnMedium_BatchMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   8 bit batch drawer with alpha: each texel is blended with the screen through the alpha translation table and
    ///   written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAlphaMedium_BatchMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   8 bit batch drawer with additive blending: each texel is added to the screen through the add translation
    ///   table and written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAddMedium_BatchMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   8 bit batch drawer with subtractive blending: each texel is subtracted from the screen through the subtract
    ///   translation table and written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnSubtractMedium_BatchMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit batch drawer for opaque columns: every texel is lit with the hi detail light tables (or the palette
    ///   for custom colormaps) and written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnHi_BatchMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   8 bit batch drawer that blends each texel 50 percent with the screen through the average table, written to
    ///   num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAverageMedium_BatchMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit batch drawer that blends each texel 50 percent with the screen, per color component, written to
    ///   num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAverageHi_BatchMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit batch drawer that blends each texel with the screen using the alpha factor dc_alpha (texel weight
    ///   alpha, screen weight the rest), written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAlphaHi_BatchMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit batch drawer that adds each texel, scaled by dc_alpha, to the screen pixels with clamping, written to
    ///   num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnAddHi_BatchMT(p: Pspriterenderinfo_t); static;
    /// <summary>
    ///   32 bit batch drawer that subtracts each texel, scaled by dc_alpha, from the screen pixels with a floor at 0,
    ///   written to num_batch_columns adjacent pixels per row.
    /// </summary>
    class procedure R_DrawColumnSubtractHi_BatchMT(p: Pspriterenderinfo_t); static;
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
    class function _sprite_render_thr(p: pointer): integer; stdcall; static;
  end;

//==============================================================================
//
// R_DrawColumnLowestMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnLowestMT(p: Pspriterenderinfo_t);
var
  count: integer;
  i: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
  buf: twobytes_t;
begin
  if odd(p.dc_x) then
    exit;

  count := (p.dc_yh - p.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH;

  for i := 0 to count - 1 do
  begin
    buf.byte1 := {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    buf.byte2 := buf.byte1;

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (p.dc_yh - p.dc_yl) mod 3;
  for i := 0 to count do
  begin
    buf.byte1 := {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    buf.byte2 := buf.byte1;
    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnLowMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnLowMT(p: Pspriterenderinfo_t);
var
  count: integer;
  i: integer;
  dest: PByte;
  bdest: byte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
begin
  count := (p.dc_yh - p.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH;

  for i := 0 to count - 1 do
  begin
    bdest := {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

    dest^ := bdest;
    inc(dest, swidth);

    dest^ := bdest;
    inc(dest, swidth);

    dest^ := bdest;
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (p.dc_yh - p.dc_yl) mod 3;
  for i := 0 to count do
  begin
    dest^ := {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);

    inc(frac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnMediumMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnMediumMT(p: Pspriterenderinfo_t);
var
  count: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  fraclimit2: fixed_t;
  swidth: integer;
  dc_local: PByteArray;
begin
  count := p.dc_yh - p.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  fraclimit2 := frac + (count - 16) * fracstep;
  swidth := TGameDefState.SCREENWIDTH;
  dc_local := p.dc_source;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit2 do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    inc(dest, swidth);
    inc(frac, fracstep);
  end;

  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];

    inc(dest, swidth);
    inc(frac, fracstep);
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
class procedure TRendererSpriteDrawers.R_DrawColumnAddLowestMT(p: Pspriterenderinfo_t);
var
  count: integer;
  i: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
  buf: twobytes_t;
begin
  if odd(p.dc_x) then
    exit;

  count := (p.dc_yh - p.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH;

  for i := 0 to count - 1 do
  begin
    buf.byte1 := TRendererTrans8.curadd8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    buf.byte2 := buf.byte1;

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (p.dc_yh - p.dc_yl) mod 3;
  for i := 0 to count do
  begin
    buf.byte1 := TRendererTrans8.curadd8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    buf.byte2 := buf.byte1;
    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddLowMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddLowMT(p: Pspriterenderinfo_t);
var
  count: integer;
  i: integer;
  dest: PByte;
  bdest: byte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
begin
  count := (p.dc_yh - p.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH;

  for i := 0 to count - 1 do
  begin
    bdest := TRendererTrans8.curadd8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];

    dest^ := bdest;
    inc(dest, swidth);

    dest^ := bdest;
    inc(dest, swidth);

    dest^ := bdest;
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (p.dc_yh - p.dc_yl) mod 3;
  for i := 0 to count do
  begin
    dest^ := TRendererTrans8.curadd8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);

    inc(frac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddMediumMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddMediumMT(p: Pspriterenderinfo_t);
var
  count: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
begin
  count := p.dc_yh - p.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac < fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := TRendererTrans8.curadd8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererTrans8.curadd8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);
    inc(frac, fracstep);
  end;
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := TRendererTrans8.curadd8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddHiMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddHiMT(p: Pspriterenderinfo_t);
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  addfactor: fixed_t;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  c1, c2, r, g, b: Cardinal;
begin
  count := p.dc_yh - p.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH;

  addfactor := {p.}TRendererColumnDrawers.dc_alpha;

  fraclimit := frac + fracstep * count;

  while frac < fraclimit do
  begin
    c1 := destl^;
    c2 := {p.}TRendererColumnDrawers.dc_colormap32[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

    // Color averaging
    r1 := c1;
    g1 := c1 shr 8;
    b1 := c1 shr 16;
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    if addfactor < FRACUNIT then
    begin
      r2 := (r2 * addfactor) shr FRACBITS;
      g2 := (g2 * addfactor) shr FRACBITS;
      b2 := (b2 * addfactor) shr FRACBITS;
    end;

    r := r2 + r1;
    if r > 255 then
      r := 255;
    g := g2 + g1;
    if g > 255 then
      g := 255;
    b := b2 + b1;
    if b > 255 then
      b := 255;

    destl^ := r + g shl 8 + b shl 16;

    destl := PLongWord(NativeInt(destl) + swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddHi_SmallStepMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddHi_SmallStepMT(p: Pspriterenderinfo_t);
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  addfactor: fixed_t;
// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  c1, c2, r, g, b: Cardinal;
  pb: PByte;
  pl, pl2: PLongWord;
  addbuf32: array[0..255] of Cardinal;
begin
  count := p.dc_yh - p.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH;

  addfactor := {p.}TRendererColumnDrawers.dc_alpha;

  fraclimit := frac + fracstep * count;

  if (frac >= 0) and (fraclimit < 256 * FRACUNIT) then
  begin
    pl := @addbuf32[Cardinal(frac) shr FRACBITS];
    pl2 := @addbuf32[Cardinal(fraclimit) shr FRACBITS + 1];
    pb := @p.dc_source[Cardinal(frac) shr FRACBITS];
    if addfactor < FRACUNIT then
    begin
      while pl <> pl2 do
      begin
        pl^ := {p.}TRendererColumnDrawers.dc_colormap32[pb^];
        PByteArray(pl)[0] := (PByteArray(pl)[0] * addfactor) shr FRACBITS;
        PByteArray(pl)[1] := (PByteArray(pl)[1] * addfactor) shr FRACBITS;
        PByteArray(pl)[2] := (PByteArray(pl)[2] * addfactor) shr FRACBITS;
        Inc(pl);
        Inc(pb);
      end;
    end
    else
    begin
      while pl <> pl2 do
      begin
        pl^ := {p.}TRendererColumnDrawers.dc_colormap32[pb^];
        Inc(pl);
        Inc(pb);
      end;
    end;
    while frac < fraclimit do
    begin
      pl := @addbuf32[Cardinal(frac) shr FRACBITS];
      PByteArray(destl)[0] := TRendererPrecalc.add32_c[PByteArray(pl)[0] + PByteArray(destl)[0]];
      PByteArray(destl)[1] := TRendererPrecalc.add32_c[PByteArray(pl)[1] + PByteArray(destl)[1]];
      PByteArray(destl)[2] := TRendererPrecalc.add32_c[PByteArray(pl)[2] + PByteArray(destl)[2]];

      destl := PLongWord(NativeInt(destl) + swidth);
      inc(frac, fracstep);
    end;
  end
  else while frac < fraclimit do
  begin
    c1 := destl^;
    c2 := {p.}TRendererColumnDrawers.dc_colormap32[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

    // Color averaging
    r1 := c1;
    g1 := c1 shr 8;
    b1 := c1 shr 16;
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    if addfactor < FRACUNIT then
    begin
      r2 := (r2 * addfactor) shr FRACBITS;
      g2 := (g2 * addfactor) shr FRACBITS;
      b2 := (b2 * addfactor) shr FRACBITS;
    end;

    r := r2 + r1;
    if r > 255 then
      r := 255;
    g := g2 + g1;
    if g > 255 then
      g := 255;
    b := b2 + b1;
    if b > 255 then
      b := 255;

    destl^ := r + g shl 8 + b shl 16;

    destl := PLongWord(NativeInt(destl) + swidth);
    inc(frac, fracstep);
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
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractLowestMT(p: Pspriterenderinfo_t);
var
  count: integer;
  i: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
  buf: twobytes_t;
begin
  if odd(p.dc_x) then
    exit;

  count := (p.dc_yh - p.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH;

  for i := 0 to count - 1 do
  begin
    buf.byte1 := TRendererTrans8.cursubtract8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    buf.byte2 := buf.byte1;

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (p.dc_yh - p.dc_yl) mod 3;
  for i := 0 to count do
  begin
    buf.byte1 := TRendererTrans8.cursubtract8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    buf.byte2 := buf.byte1;
    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractLowMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractLowMT(p: Pspriterenderinfo_t);
var
  count: integer;
  i: integer;
  dest: PByte;
  bdest: byte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
begin
  count := (p.dc_yh - p.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH;

  for i := 0 to count - 1 do
  begin
    bdest := TRendererTrans8.cursubtract8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];

    dest^ := bdest;
    inc(dest, swidth);

    dest^ := bdest;
    inc(dest, swidth);

    dest^ := bdest;
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (p.dc_yh - p.dc_yl) mod 3;
  for i := 0 to count do
  begin
    dest^ := TRendererTrans8.cursubtract8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);

    inc(frac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractMediumMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractMediumMT(p: Pspriterenderinfo_t);
var
  count: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
begin
  count := p.dc_yh - p.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac < fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := TRendererTrans8.cursubtract8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererTrans8.cursubtract8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);
    inc(frac, fracstep);
  end;
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := TRendererTrans8.cursubtract8table[dest^ + ({p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractHiMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractHiMT(p: Pspriterenderinfo_t);
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  subfactor: fixed_t;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  c1, c2, r, g, b: Cardinal;
begin
  count := p.dc_yh - p.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH;

  subfactor := {p.}TRendererColumnDrawers.dc_alpha;

  fraclimit := frac + fracstep * count;
  while frac < fraclimit do
  begin
    c1 := destl^;
    c2 := {p.}TRendererColumnDrawers.dc_colormap32[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

    // Color averaging
    r1 := c1;
    g1 := c1 shr 8;
    b1 := c1 shr 16;
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    if subfactor < FRACUNIT then
    begin
      r2 := (r2 * subfactor) shr FRACBITS;
      g2 := (g2 * subfactor) shr FRACBITS;
      b2 := (b2 * subfactor) shr FRACBITS;
    end;

    if r2 > r1 then
      r := 0
    else
      r := r1 - r2;
    if g2 > g1 then
      g := 0
    else
      g := g1 - g2;
    if b2 > b1 then
      b := 0
    else
      b := b1 - b2;

    destl^ := r + g shl 8 + b shl 16;

    destl := PLongWord(NativeInt(destl) + swidth);
    inc(frac, fracstep);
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
class procedure TRendererSpriteDrawers.R_DrawColumnAverageLowestMT(p: Pspriterenderinfo_t);
var
  count: integer;
  i: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
  buf: twobytes_t;
begin
  if odd(p.dc_x) then
    exit;

  count := (p.dc_yh - p.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH;

  for i := 0 to count - 1 do
  begin
    buf.byte1 := TRendererTrans8.averagetrans8table[(dest^ shl 8) + {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];
    buf.byte2 := buf.byte1;

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (p.dc_yh - p.dc_yl) mod 3;
  for i := 0 to count do
  begin
    buf.byte1 := TRendererTrans8.averagetrans8table[(dest^ shl 8) + {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];
    buf.byte2 := buf.byte1;
    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageLowMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAverageLowMT(p: Pspriterenderinfo_t);
var
  count: integer;
  i: integer;
  dest: PByte;
  bdest: byte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
begin
  count := (p.dc_yh - p.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH;

  for i := 0 to count - 1 do
  begin
    bdest := TRendererTrans8.averagetrans8table[(dest^ shl 8) + {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];

    dest^ := bdest;
    inc(dest, swidth);

    dest^ := bdest;
    inc(dest, swidth);

    dest^ := bdest;
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (p.dc_yh - p.dc_yl) mod 3;
  for i := 0 to count do
  begin
    dest^ := TRendererTrans8.averagetrans8table[(dest^ shl 8) + {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];
    inc(dest, swidth);

    inc(frac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageMediumMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAverageMediumMT(p: Pspriterenderinfo_t);
var
  count: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
begin
  count := p.dc_yh - p.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := TRendererTrans8.averagetrans8table[(dest^ shl 8) + {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];

    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageHiMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAverageHiMT(p: Pspriterenderinfo_t);
var
  count: integer;
  destb: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
  src: PByteArray;
begin
  count := p.dc_yh - p.dc_yl;

  if count < 0 then
    exit;

  destb := @((TRendererDraw.ylookupl[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH;

  while count >= 0 do
  begin
    src := @{p.}TRendererColumnDrawers.dc_colormap32[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

    PByteArray(destb)[0] := TRendererPrecalc.average_byte[src[0] + PByteArray(destb)[0]];
    PByteArray(destb)[1] := TRendererPrecalc.average_byte[src[1] + PByteArray(destb)[1]];
    PByteArray(destb)[2] := TRendererPrecalc.average_byte[src[2] + PByteArray(destb)[2]];

    destb := PByte(NativeInt(destb) + swidth);
    inc(frac, fracstep);
    dec(count);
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
class procedure TRendererSpriteDrawers.R_DrawMaskedColumnNormalMT(p: Pspriterenderinfo_t);
var
  count: integer;
  destl: PLongWord;
  spot: integer;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  r1, g1, b1: byte;
  c: Cardinal;
  lfactor: integer;
  bf_r: PIntegerArray;
  bf_g: PIntegerArray;
  bf_b: PIntegerArray;
  dc_local: PByteArray;
begin
  count := p.dc_yh - p.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;

  swidth := TGameDefState.SCREENWIDTH32PITCH;
  lfactor := TRendererColumnDrawers.dc_lightlevel;
  dc_local := p.dc_source;
{$IFDEF DOOM_OR_STRIFE}
  if TRendererColormapsState.customcolormap = nil then
  begin
{$ENDIF}
    if lfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, {p.}TRendererColumnDrawers.dc_fog);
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
    if lfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, {p.}TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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
class procedure TRendererSpriteDrawers.R_DrawColumnLow_BatchMT(p: Pspriterenderinfo_t);
var
  count: integer;
  i: integer;
  dest: PByte;
  bdest: byte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
  cnt: integer;
begin
  count := (p.dc_yh - p.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * {p.}TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * {p.}TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH - p.num_batch_columns;

  for i := 0 to count - 1 do
  begin
    bdest := {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);

    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);

    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (p.dc_yh - p.dc_yl) mod 3;
  for i := 0 to count do
  begin
    bdest := {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);

    inc(frac, {p.}TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnMedium_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnMedium_BatchMT(p: Pspriterenderinfo_t);
var
  count: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
{$IFNDEF NO_INLINE_LOOPS}
  fraclimit2: fixed_t;
{$ENDIF}
  swidth: integer;
  dc_local: PByteArray;
  bdest: byte;
  ldest: Cardinal;
  rest_batch_columns: integer;
  num_iters: integer;
  cnt: integer;
begin
  count := p.dc_yh - p.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
{$IFNDEF NO_INLINE_LOOPS}
  fraclimit2 := frac + (count - 16) * fracstep;
{$ENDIF}  
  swidth := TGameDefState.SCREENWIDTH - p.num_batch_columns;
  dc_local := p.dc_source;

  if p.num_batch_columns >= 4 then
  begin
    rest_batch_columns := p.num_batch_columns mod 4;
    num_iters := p.num_batch_columns div 4;

    if rest_batch_columns = 0 then
    begin
{$IFNDEF NO_INLINE_LOOPS}
      while frac <= fraclimit2 do
      begin
      // Re-map color indices from wall texture column
      //  using a lighting/special effects LUT.
        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);

        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);
      end;
{$ENDIF}
      while frac <= fraclimit do
      begin
      // Re-map color indices from wall texture column
      //  using a lighting/special effects LUT.
        bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
        ldest := TRendererPrecalc.precal8_tolong[bdest];
        cnt := num_iters;
        while cnt > 0 do
        begin
          PLongWord(dest)^ := ldest;
          inc(dest, 4);
          dec(cnt);
        end;
        inc(dest, swidth);
        inc(frac, fracstep);
      end;
      exit;
    end;

{$IFNDEF NO_INLINE_LOOPS}
    while frac <= fraclimit2 do
    begin
    // Re-map color indices from wall texture column
    //  using a lighting/special effects LUT.
      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);

      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);
    end;
{$ENDIF}
    while frac <= fraclimit do
    begin
    // Re-map color indices from wall texture column
    //  using a lighting/special effects LUT.
      bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
      ldest := TRendererPrecalc.precal8_tolong[bdest];
      cnt := num_iters;
      while cnt > 0 do
      begin
        PLongWord(dest)^ := ldest;
        inc(dest, 4);
        dec(cnt);
      end;
      cnt := rest_batch_columns;
      while cnt > 0 do
      begin
        dest^ := bdest;
        inc(dest);
        dec(cnt);
      end;
      inc(dest, swidth);
      inc(frac, fracstep);
    end;
    exit;
  end;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
{$IFNDEF NO_INLINE_LOOPS}
  while frac <= fraclimit2 do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);
  end;
{$ENDIF}
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    bdest := {p.}TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAlphaMedium_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAlphaMedium_BatchMT(p: Pspriterenderinfo_t);
var
  count: integer;
  dest: PByte;
  b: byte;
  u: integer;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  cnt: integer;
begin
  count := p.dc_yh - p.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH - p.num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    b := {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    u := b shl 8;
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := TRendererTrans8.curtrans8table[dest^ + u];
      inc(dest);
      dec(cnt);
    end;

    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddMedium_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddMedium_BatchMT(p: Pspriterenderinfo_t);
var
  count: integer;
  dest: PByte;
  b: byte;
  u: integer;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  cnt: integer;
begin
  count := p.dc_yh - p.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH - p.num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    b := {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    u := b shl 8;
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := TRendererTrans8.curadd8table[dest^ + u];
      inc(dest);
      dec(cnt);
    end;

    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractMedium_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractMedium_BatchMT(p: Pspriterenderinfo_t);
var
  count: integer;
  dest: PByte;
  b: byte;
  u: integer;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  cnt: integer;
begin
  count := p.dc_yh - p.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH - p.num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    b := {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    u := b shl 8;
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := TRendererTrans8.cursubtract8table[dest^ + u];
      inc(dest);
      dec(cnt);
    end;

    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnHi_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnHi_BatchMT(p: Pspriterenderinfo_t);
var
  count: integer;
  destl: PLongWord;
  deststop: PLongWord;
  deststopX4: PLongWord;
  ldest: Cardinal;
  c: Cardinal;
  frac: fixed_t;
  fracstep: fixed_t;
  spot: integer;
  lastspot: integer;
  swidth: integer;
  lfactor: integer;
  r1, g1, b1: byte;
  bf_r: PIntegerArray;
  bf_g: PIntegerArray;
  bf_b: PIntegerArray;
  pal: PLongWordArray;
  pitch: integer;
  buf: twolongwords_t;
begin
  count := p.dc_yh - p.dc_yl;

  if count < 0 then
    exit;

{$IFDEF DOOM_OR_STRIFE}
  if TRendererColormapsState.customcolormap <> nil then
    pal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    pal := @TVideoRoutines.curpal;

  destl := @((TRendererDraw.ylookupl[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);
  pitch := p.num_batch_columns * SizeOf(Cardinal);
  deststop := PLongWord(NativeInt(destl) + pitch);
  swidth := TGameDefState.SCREENWIDTH32PITCH - pitch;
  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;
  lfactor := TRendererColumnDrawers.dc_lightlevel;

  if p.num_batch_columns > 4 then
  begin
    lastspot := 128;
    ldest := 0; // JVAL: avoid compiler warning
    deststopX4 := PLongWord(NativeInt(deststop) - 4 * SizeOf(pointer));
    if lfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, {p.}TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
      while count >= 0 do
      begin
        spot := (Cardinal(frac) shr FRACBITS) and 127;
        if lastspot <> spot then
        begin
          c := pal[p.dc_source[spot]];
          ldest := bf_r[c and $FF] + bf_g[(c shr 8) and $FF] + bf_b[(c shr 16) and $FF];
          buf.longword1 := ldest;
          buf.longword2 := ldest;
          lastspot := spot;
        end;

        while NativeInt(destl) <= NativeInt(deststopX4) do
        begin
          PInt64(destl)^ := PInt64(@buf)^;
          inc(destl, 2);
          PInt64(destl)^ := PInt64(@buf)^;
          inc(destl, 2);
        end;

        while NativeInt(destl) < NativeInt(deststop) do
        begin
          destl^ := ldest;
          inc(destl);
        end;

        destl := PLongWord(NativeInt(destl) + swidth);
        deststop := PLongWord(NativeInt(destl) + pitch);
        deststopX4 := PLongWord(NativeInt(deststop) - 4 * SizeOf(pointer));
        inc(frac, fracstep);
        dec(count);
      end;
    end
    else
    begin
      while count >= 0 do
      begin
        spot := (Cardinal(frac) shr FRACBITS) and 127;
        if lastspot <> spot then
        begin
          c := pal[p.dc_source[spot]];
          r1 := c;
          g1 := c shr 8;
          b1 := c shr 16;
          ldest := TRendererPrecalc.precal32_ic[r1 + g1 + b1];
          buf.longword1 := ldest;
          buf.longword2 := ldest;
          lastspot := spot;
        end;

        while NativeInt(destl) < NativeInt(deststopX4) do
        begin
          PInt64(destl)^ := PInt64(@buf)^;
          inc(destl, 2);
          PInt64(destl)^ := PInt64(@buf)^;
          inc(destl, 2);
        end;

        while NativeInt(destl) < NativeInt(deststop) do
        begin
          destl^ := ldest;
          inc(destl);
        end;

        destl := PLongWord(NativeInt(destl) + swidth);
        deststop := PLongWord(NativeInt(destl) + pitch);
        deststopX4 := PLongWord(NativeInt(deststop) - 4 * SizeOf(pointer));
        inc(frac, fracstep);
        dec(count);
      end;
    end;
  end
  else
  begin
    if lfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, {p.}TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
      while count >= 0 do
      begin
        spot := (Cardinal(frac) shr FRACBITS) and 127;
        c := pal[p.dc_source[spot]];
        ldest := bf_r[c and $FF] + bf_g[(c shr 8) and $FF] + bf_b[(c shr 16) and $FF];

        while NativeInt(destl) < NativeInt(deststop) do
        begin
          destl^ := ldest;
          inc(destl);
        end;

        destl := PLongWord(NativeInt(destl) + swidth);
        deststop := PLongWord(NativeInt(destl) + pitch);
        inc(frac, fracstep);
        dec(count);
      end;
    end
    else
    begin
      while count >= 0 do
      begin
        spot := (Cardinal(frac) shr FRACBITS) and 127;
        c := pal[p.dc_source[spot]];
        r1 := c;
        g1 := c shr 8;
        b1 := c shr 16;
        ldest := TRendererPrecalc.precal32_ic[r1 + g1 + b1];

        while NativeInt(destl) < NativeInt(deststop) do
        begin
          destl^ := ldest;
          inc(destl);
        end;

        destl := PLongWord(NativeInt(destl) + swidth);
        deststop := PLongWord(NativeInt(destl) + pitch);
        inc(frac, fracstep);
        dec(count);
      end;
    end;
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageMedium_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAverageMedium_BatchMT(p: Pspriterenderinfo_t);
var
  count: integer;
  dest: PByte;
  b: byte;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  cnt: integer;
  tbl: PByteArray;
begin
  count := p.dc_yh - p.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH - p.num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    b := {p.}TRendererColumnDrawers.dc_colormap[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    tbl := @TRendererTrans8.averagetrans8table[b shl 8];
    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := tbl[dest^];
      inc(dest);
      dec(cnt);
    end;

    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageHi_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAverageHi_BatchMT(p: Pspriterenderinfo_t);
var
  count: integer;
  destb: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
  deststop: PByte;

// For inline color averaging
  r1, g1, b1: byte;
  c3: Cardinal;
  rr, gg, bb: PByteArray;

begin
  count := p.dc_yh - p.dc_yl;

  if count < 0 then
    exit;

  destb := @((TRendererDraw.ylookupl[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH - p.num_batch_columns * SizeOf(Cardinal);

  while count >= 0 do
  begin
    c3 := {p.}TRendererColumnDrawers.dc_colormap32[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    r1 := c3;
    g1 := c3 shr 8;
    b1 := c3 shr 16;
    rr := @TRendererPrecalc.average_byte[r1];
    gg := @TRendererPrecalc.average_byte[g1];
    bb := @TRendererPrecalc.average_byte[b1];

    deststop := destb;
    inc(deststop, 4 * p.num_batch_columns);
    while destb <> deststop do
    begin
      PByteArray(destb)[0] := rr[PByteArray(destb)[0]];
      PByteArray(destb)[1] := gg[PByteArray(destb)[1]];
      PByteArray(destb)[2] := bb[PByteArray(destb)[2]];
      Inc(destb, 4);
    end;

    destb := PByte(NativeInt(destb) + swidth);
    inc(frac, fracstep);
    dec(count);
  end;
end;

//==============================================================================
//
// R_DrawColumnAlphaHi_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAlphaHi_BatchMT(p: Pspriterenderinfo_t);
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  cfrac2: fixed_t;
  factor1: fixed_t;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  fr2, fg2, fb2: integer;
  c1, c2, r, g, b: Cardinal;

  cnt: integer;
begin
  count := p.dc_yh - p.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH - p.num_batch_columns * SizeOf(Cardinal);
  cfrac2 := {p.}TRendererColumnDrawers.dc_alpha;
  factor1 := FRACUNIT - 1 - cfrac2;

  fraclimit := frac + fracstep * count;
  while frac <= fraclimit do
  begin
    c2 := {p.}TRendererColumnDrawers.dc_colormap32[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    fr2 := cfrac2 * r2;
    fg2 := cfrac2 * g2;
    fb2 := cfrac2 * b2;

    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
    // Color averaging
      c1 := destl^;
      r1 := c1;
      g1 := c1 shr 8;
      b1 := c1 shr 16;

      r := ((fr2) + (r1 * factor1)) shr FRACBITS;
      g := ((fg2) + (g1 * factor1)) shr FRACBITS;
      b := ((fb2) + (b1 * factor1)) and $FF0000;

      destl^ := r + g shl 8 + b;
      inc(destl);
      dec(cnt);
    end;

    destl := PLongWord(NativeInt(destl) + swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddHi_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnAddHi_BatchMT(p: Pspriterenderinfo_t);
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;

  addfactor: integer;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  c1, c2, r, g, b: Cardinal;

  cnt: integer;
begin
  count := p.dc_yh - p.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH - p.num_batch_columns * SizeOf(Cardinal);

  addfactor := {p.}TRendererColumnDrawers.dc_alpha;

  fraclimit := frac + fracstep * count;
  while frac <= fraclimit do
  begin
    c2 := {p.}TRendererColumnDrawers.dc_colormap32[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    if addfactor < FRACUNIT then
    begin
      r2 := (r2 * addfactor) shr FRACBITS;
      g2 := (g2 * addfactor) shr FRACBITS;
      b2 := (b2 * addfactor) shr FRACBITS;
    end;

    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
    // Color averaging
      c1 := destl^;
      r1 := c1;
      g1 := c1 shr 8;
      b1 := c1 shr 16;

      r := r2 + r1;
      if r > 255 then
        r := 255;
      g := g2 + g1;
      if g > 255 then
        g := 255;
      b := b2 + b1;
      if b > 255 then
        b := 255;

      destl^ := r + g shl 8 + b shl 16;
      inc(destl);
      dec(cnt);
    end;

    destl := PLongWord(NativeInt(destl) + swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractHi_BatchMT
//
//==============================================================================
class procedure TRendererSpriteDrawers.R_DrawColumnSubtractHi_BatchMT(p: Pspriterenderinfo_t);
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;

  subfactor: integer;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  c1, c2, r, g, b: Cardinal;

  cnt: integer;
begin
  count := p.dc_yh - p.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[p.dc_yl]^)[TRendererDraw.columnofs[p.dc_x]]);

  fracstep := {p.}TRendererColumnDrawers.dc_iscale;
  frac := p.dc_texturemid + (p.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH - p.num_batch_columns * SizeOf(Cardinal);

  subfactor := {p.}TRendererColumnDrawers.dc_alpha;

  fraclimit := frac + fracstep * count;
  while frac <= fraclimit do
  begin
    c2 := {p.}TRendererColumnDrawers.dc_colormap32[p.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    if subfactor < FRACUNIT then
    begin
      r2 := (r2 * subfactor) shr FRACBITS;
      g2 := (g2 * subfactor) shr FRACBITS;
      b2 := (b2 * subfactor) shr FRACBITS;
    end;

    cnt := p.num_batch_columns;
    while cnt > 0 do
    begin
    // Color averaging
      c1 := destl^;
      r1 := c1;
      g1 := c1 shr 8;
      b1 := c1 shr 16;

      if r2 > r1 then
        r := 0
      else
        r := r1 - r2;
      if g2 > g1 then
        g := 0
      else
        g := g1 - g2;
      if b2 > b1 then
        b := 0
      else
        b := b1 - b2;

      destl^ := r + g shl 8 + b shl 16;
      inc(destl);
      dec(cnt);
    end;

    destl := PLongWord(NativeInt(destl) + swidth);
    inc(frac, fracstep);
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
class function TRendererSpriteLocal._sprite_render_thr(p: pointer): integer; stdcall;
var
  i: integer;
begin
  i := PInteger(p)^;
  while i < numspritejobs do
  begin
    spritejobs[i].proc(@spritejobs[i]);
    Inc(i, numspritethreads);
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
  ncpus: integer;
begin
  if TRendererSpriteLocal.numspritejobs = 0 then
    exit;

  TRendererSpriteLocal.numspritethreads := TRendererSpriteLocal.numspritejobs;
  ncpus := TSystemRoutines.I_GetNumCPUs;
  if ncpus > MAXSPRITETHREADS then
    ncpus := MAXSPRITETHREADS;
  if TRendererSpriteLocal.numspritethreads > ncpus then
    TRendererSpriteLocal.numspritethreads := ncpus;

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
