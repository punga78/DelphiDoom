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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_batchcolumn;

// JVAL
// Batch column drawing for sprites

interface

uses
  d_delphi,
  m_fixed,
  r_main;

//==============================================================================
// R_DrawColumnLow_Batch
//
// Batch column drawers
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnMedium_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnHi_Batch
//
//==============================================================================
{$IFNDEF STRIFE}

//==============================================================================
//
// R_DrawFuzzColumn_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn32_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumnHi_Batch
//
//==============================================================================
{$ENDIF}

//==============================================================================
//
// R_DrawTranslatedColumn_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawTranslatedColumnHi_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageMedium_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageHi_Batch
//
//==============================================================================
{$IFDEF STRIFE}

//==============================================================================
//
// R_DrawFuzzColumn1_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn2_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumnTL_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn1Hi_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn2Hi_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumnHiTL_Batch
//
//==============================================================================
{$ENDIF}

//==============================================================================
//
// R_DrawColumnAlphaMedium_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAlphaHi_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawWhiteLightColumnHi_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawRedLightColumnHi_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawGreenLightColumnHi_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawBlueLightColumnHi_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawYellowLightColumnHi_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddMedium_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddHi_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnSubtractMedium_Batch
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnSubtractHi_Batch
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererBatchColumnDrawers = class sealed
  public
    // issue #277: the former unit variable, a writable typed constant ({$J+} of Doom32.inc)
    const
      optimizedthingsrendering: Boolean = true;
    class var
      // JVAL: batch column drawing
      num_batch_columns: integer;
  public
    /// <summary>
    ///   Low detail 8 bit batch column drawer: reads dc_x, dc_yl, dc_yh, dc_source, dc_colormap and dc_iscale,
    ///   samples the source every third row and repeats each colormapped pixel on three rows of the 8 bit screen
    ///   buffer, copying it across num_batch_columns adjacent columns.
    /// </summary>
    class procedure R_DrawColumnLow_Batch; static;
    /// <summary>
    ///   8 bit batch column drawer for sprites: maps the column of dc_source through dc_colormap into the 8 bit
    ///   screen buffer from dc_yl to dc_yh, writing each pixel into num_batch_columns adjacent columns (with 32 bit
    ///   stores when the batch width allows it), so one call draws a wide strip of the sprite.
    /// </summary>
    class procedure R_DrawColumnMedium_Batch; static;
    /// <summary>
    ///   32 bit (truecolor) batch column drawer: shades the source pixels with the light tables for the current light
    ///   factor and writes them from dc_yl to dc_yh into the 32 bit buffer, repeating each pixel across
    ///   num_batch_columns adjacent columns.
    /// </summary>
    class procedure R_DrawColumnHi_Batch; static;
{$IFNDEF STRIFE}
    /// <summary>
    ///   Batch version of the 8 bit spectre (partial invisibility) column: clamps dc_yl and dc_yh away from the view
    ///   borders and replaces each pixel by colormap 6 applied to a neighbouring pixel chosen with the fuzz offset
    ///   table, advancing fuzzpos for every pixel written, across num_batch_columns columns. Not built in Strife.
    /// </summary>
    class procedure R_DrawFuzzColumn_Batch; static;
    /// <summary>
    ///   Batch spectre column for the 32 bit buffer in the 8 bit palette mode: like R_DrawFuzzColumn_Batch but each
    ///   pixel is the neighbour fetched with the fuzz offset darkened by R_ColorLight with factor C000 in the hires
    ///   module. Not built in Strife.
    /// </summary>
    class procedure R_DrawFuzzColumn32_Batch; static;
    /// <summary>
    ///   Batch spectre column for truecolor: darkens each destination pixel already on screen by scaling its three
    ///   channels to 7/8, from dc_yl to dc_yh across num_batch_columns columns; the source data is not read. Not
    ///   built in Strife.
    /// </summary>
    class procedure R_DrawFuzzColumnHi_Batch; static;
{$ENDIF}
    /// <summary>
    ///   Batch version of the 8 bit translated column (player colors): each source pixel goes through dc_translation
    ///   and then dc_colormap before being written into num_batch_columns adjacent columns from dc_yl to dc_yh.
    /// </summary>
    class procedure R_DrawTranslatedColumn_Batch; static;
    /// <summary>
    ///   Batch translated column for the 32 bit buffer: source pixel goes through dc_translation and dc_colormap32
    ///   and is stored in num_batch_columns adjacent 32 bit pixels per row.
    /// </summary>
    class procedure R_DrawTranslatedColumnHi_Batch; static;
    /// <summary>
    ///   8 bit batch column with 50 percent translucency: the colormapped source color selects a row of
    ///   averagetrans8table and each destination pixel is replaced by the table value, blending it with what was
    ///   already drawn, across num_batch_columns columns.
    /// </summary>
    class procedure R_DrawColumnAverageMedium_Batch; static;
    /// <summary>
    ///   32 bit batch column that averages the colormapped source color with the pixel already on screen (per
    ///   channel, with the average_byte table) and writes the result across num_batch_columns columns.
    /// </summary>
    class procedure R_DrawColumnAverageHi_Batch; static;
{$IFDEF STRIFE}
    /// <summary>
    ///   Strife 8 bit translucent batch column, first kind: for each pixel the colormapped source color u blends with
    ///   the screen through xlatab indexed by destination times 256 plus u, across num_batch_columns columns.
    /// </summary>
    class procedure R_DrawFuzzColumn1_Batch; static;
    /// <summary>
    ///   Strife 8 bit translucent batch column, second kind: as R_DrawFuzzColumn1_Batch but xlatab is indexed by
    ///   destination plus u (the other translucency table), across num_batch_columns columns.
    /// </summary>
    class procedure R_DrawFuzzColumn2_Batch; static;
    /// <summary>
    ///   Strife 8 bit translucent batch column for translated sprites: the source pixel goes through dc_translation
    ///   and dc_colormap, then blends with the screen via xlatab indexed by destination times 256 plus the color,
    ///   across num_batch_columns columns.
    /// </summary>
    class procedure R_DrawFuzzColumnTL_Batch; static;
    /// <summary>
    ///   Strife truecolor translucent batch column, first kind: mixes the colormapped source color at about 25
    ///   percent with 75 percent of the pixel already on screen, per channel, across num_batch_columns columns.
    /// </summary>
    class procedure R_DrawFuzzColumn1Hi_Batch; static;
    /// <summary>
    ///   Strife truecolor translucent batch column, second kind: mixes the colormapped source color at about 75
    ///   percent with 25 percent of the pixel already on screen, per channel, across num_batch_columns columns.
    /// </summary>
    class procedure R_DrawFuzzColumn2Hi_Batch; static;
    /// <summary>
    ///   Strife truecolor translucent batch column for translated sprites: the source goes through dc_translation and
    ///   dc_colormap32 and is mixed at about 25 percent with 75 percent of the screen pixel, across num_batch_columns
    ///   columns.
    /// </summary>
    class procedure R_DrawFuzzColumnHiTL_Batch; static;
{$ENDIF}
    /// <summary>
    ///   8 bit batch column with the current translucency: the colormapped source color selects a row of
    ///   curtrans8table and the destination pixel is replaced by the blended value, across num_batch_columns columns.
    /// </summary>
    class procedure R_DrawColumnAlphaMedium_Batch; static;
    /// <summary>
    ///   Truecolor batch column with variable alpha: blends the colormapped source color with the screen pixel using
    ///   dc_alpha as the weight of the source (and its complement for the destination), per channel, across
    ///   num_batch_columns columns.
    /// </summary>
    class procedure R_DrawColumnAlphaHi_Batch; static;
    /// <summary>
    ///   Truecolor batch column for dynamic light sprites (white): reads the light factor from dc_source32 and
    ///   brightens all three channels of the pixel already on screen by it, clamping at 255, across num_batch_columns
    ///   columns. Body shared in R_DrawLightColumnHi_Batch.inc.
    /// </summary>
    class procedure R_DrawWhiteLightColumnHi_Batch; static;
    /// <summary>
    ///   Same light column as the white one but only the red channel of the screen pixel is brightened by the factor
    ///   read from dc_source32; the others stay as they are. Body shared in R_DrawLightColumnHi_Batch.inc.
    /// </summary>
    class procedure R_DrawRedLightColumnHi_Batch; static;
    /// <summary>
    ///   Same light column as the white one but only the green channel of the screen pixel is brightened by the
    ///   factor read from dc_source32. Body shared in R_DrawLightColumnHi_Batch.inc.
    /// </summary>
    class procedure R_DrawGreenLightColumnHi_Batch; static;
    /// <summary>
    ///   Same light column as the white one but only the blue channel of the screen pixel is brightened by the factor
    ///   read from dc_source32. Body shared in R_DrawLightColumnHi_Batch.inc.
    /// </summary>
    class procedure R_DrawBlueLightColumnHi_Batch; static;
    /// <summary>
    ///   Same light column as the white one but the red and green channels are brightened by the factor read from
    ///   dc_source32, giving a yellow light. Body shared in R_DrawLightColumnHi_Batch.inc.
    /// </summary>
    class procedure R_DrawYellowLightColumnHi_Batch; static;
    /// <summary>
    ///   8 bit batch column with additive blending: the colormapped source color selects a row of curadd8table and
    ///   the destination pixel is replaced by the table result, across num_batch_columns columns.
    /// </summary>
    class procedure R_DrawColumnAddMedium_Batch; static;
    /// <summary>
    ///   Truecolor batch column with additive blending: the colormapped source channels, scaled by dc_alpha when it
    ///   is below FRACUNIT, are added to the screen pixel and clamped at 255, across num_batch_columns columns.
    /// </summary>
    class procedure R_DrawColumnAddHi_Batch; static;
    /// <summary>
    ///   8 bit batch column with subtractive blending: the colormapped source color selects a row of
    ///   cursubtract8table and the destination pixel is replaced by the table result, across num_batch_columns
    ///   columns.
    /// </summary>
    class procedure R_DrawColumnSubtractMedium_Batch; static;
    /// <summary>
    ///   Truecolor batch column with subtractive blending: the colormapped source channels, scaled by dc_alpha when
    ///   it is below FRACUNIT, are subtracted from the screen pixel (not below zero), across num_batch_columns
    ///   columns.
    /// </summary>
    class procedure R_DrawColumnSubtractHi_Batch; static;
  end;

implementation

uses
  doomdef,
  r_column,
  r_col_fz,
  r_precalc,
  r_trans8,
{$IFDEF DOOM_OR_STRIFE}
  r_colormaps,
{$ENDIF}
  r_data,
  r_draw,
  r_hires,
  v_video;

//==============================================================================
//
// R_DrawColumnLow_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnLow_Batch;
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
  count := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  for i := 0 to count - 1 do
  begin
    bdest := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);

    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);

    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) mod 3;
  for i := 0 to count do
  begin
    bdest := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);

    inc(frac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnMedium_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnMedium_Batch;
var
  count: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  fraclimit2: fixed_t;
  swidth: integer;
  dc_local: PByteArray;
  bdest: byte;
  ldest: Cardinal;
  rest_batch_columns: integer;
  num_iters: integer;
  cnt: integer;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  fraclimit2 := frac + (count - 16) * fracstep;
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;
  dc_local := TRendererColumnDrawers.dc_source;

  if num_batch_columns >= 4 then
  begin
    rest_batch_columns := num_batch_columns mod 4;
    num_iters := num_batch_columns div 4;

    if rest_batch_columns = 0 then
    begin
      while frac <= fraclimit2 do
      begin
      // Re-map color indices from wall texture column
      //  using a lighting/special effects LUT.
        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      while frac <= fraclimit do
      begin
      // Re-map color indices from wall texture column
      //  using a lighting/special effects LUT.
        bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

    while frac <= fraclimit2 do
    begin
    // Re-map color indices from wall texture column
    //  using a lighting/special effects LUT.
      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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

    while frac <= fraclimit do
    begin
    // Re-map color indices from wall texture column
    //  using a lighting/special effects LUT.
      bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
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
  while frac <= fraclimit2 do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);

    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := bdest;
      inc(dest);
      dec(cnt);
    end;
    inc(dest, swidth);
    inc(frac, fracstep);
  end;

  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    bdest := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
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
// R_DrawColumnHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnHi_Batch;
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
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

{$IFDEF DOOM_OR_STRIFE}
  if TRendererColormapsState.customcolormap <> nil then
    pal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    pal := @TVideoRoutines.curpal;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  pitch := num_batch_columns * SizeOf(Cardinal);
  deststop := PLongWord(NativeInt(destl) + pitch);
  swidth := TGameDefState.SCREENWIDTH32PITCH - pitch;
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;
  lfactor := TRendererColumnDrawers.dc_lightlevel;

  if num_batch_columns > 4 then
  begin
    lastspot := 128;
    ldest := 0; // JVAL: avoid compiler warning
    deststopX4 := PLongWord(NativeInt(deststop) - 4 * SizeOf(pointer));
    if lfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
      while count >= 0 do
      begin
        spot := (Cardinal(frac) shr FRACBITS) and 127;
        if lastspot <> spot then
        begin
          c := pal[TRendererColumnDrawers.dc_source[spot]];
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
          c := pal[TRendererColumnDrawers.dc_source[spot]];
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
      TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
      while count >= 0 do
      begin
        spot := (Cardinal(frac) shr FRACBITS) and 127;
        c := pal[TRendererColumnDrawers.dc_source[spot]];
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
        c := pal[TRendererColumnDrawers.dc_source[spot]];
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

{$IFNDEF STRIFE}

//==============================================================================
//
// R_DrawFuzzColumn_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn_Batch;
var
  count: integer;
  i: integer;
  dest: PByteArray;
  cnt: integer;
  swidth: integer;
begin
  // Adjust borders. Low...
  if TRendererColumnDrawers.dc_yl = 0 then
    TRendererColumnDrawers.dc_yl := 1;

  // .. and high.
  if TRendererColumnDrawers.dc_yh = TRendererDraw.viewheight - 1 then
    TRendererColumnDrawers.dc_yh := TRendererDraw.viewheight - 2;

  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if count < 0 then
    exit;

  // Does not work with blocky mode.
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Looks like an attempt at dithering,
  //  using the colormap #6 (of 0-31, a bit
  //  brighter than average).
  for i := 0 to count do
  begin
    // Lookup framebuffer, and retrieve
    //  a pixel that is either one column
    //  left or right of the current one.
    // Add index from colormap to index.
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest[0] := TRendererData.colormaps[6 * 256 + dest[TRendererColFzDrawers.sfuzzoffset[TRendererColFzDrawers.fuzzpos]]];
      dest := @dest[1];
    // Clamp table lookup index.
      inc(TRendererColFzDrawers.fuzzpos);
      if TRendererColFzDrawers.fuzzpos = FUZZTABLE then
        TRendererColFzDrawers.fuzzpos := 0;
      dec(cnt);
    end;
    dest := @dest[swidth];
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn32_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn32_Batch;
var
  count: integer;
  i: integer;
  destl: PLongWordArray;
  cnt: integer;
  swidth: integer;
begin
  // Adjust borders. Low...
  if TRendererColumnDrawers.dc_yl = 0 then
    TRendererColumnDrawers.dc_yl := 1;

  // .. and high.
  if TRendererColumnDrawers.dc_yh = TRendererDraw.viewheight - 1 then
    TRendererColumnDrawers.dc_yh := TRendererDraw.viewheight - 2;

  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if count < 0 then
    exit;

  // Does not work with blocky mode.
  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Looks like an attempt at dithering,
  //  using the colormap #6 (of 0-31, a bit
  //  brighter than average).
  for i := 0 to count do
  begin
    // Lookup framebuffer, and retrieve
    //  a pixel that is either one column
    //  left or right of the current one.
    // Add index from colormap to index.
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      destl[0] := TRendererHires.R_ColorLight(destl[TRendererColFzDrawers.sfuzzoffset[TRendererColFzDrawers.fuzzpos]], $C000);
      destl := @destl[1];
    // Clamp table lookup index.
      inc(TRendererColFzDrawers.fuzzpos);
      if TRendererColFzDrawers.fuzzpos = FUZZTABLE then
        TRendererColFzDrawers.fuzzpos := 0;
      dec(cnt);
    end;
    destl := @destl[swidth];
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumnHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumnHi_Batch;
var
  count: integer;
  i: integer;
  destl: PLongWordArray;
  swidth: integer;
  cnt: integer;

  r1, g1, b1: byte;
  c, r, g, b: Cardinal;
begin
  // Adjust borders. Low...
  if TRendererColumnDrawers.dc_yl = 0 then
    TRendererColumnDrawers.dc_yl := 1;

  // .. and high.
  if TRendererColumnDrawers.dc_yh = TRendererDraw.viewheight - 1 then
    TRendererColumnDrawers.dc_yh := TRendererDraw.viewheight - 2;

  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;
  for i := 0 to count do
  begin

    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      c := destl[0];
      r1 := c;
      g1 := c shr 8;
      b1 := c shr 16;
      r := r1 shr 3 * 7;
      g := g1 shr 3 * 7;
      b := b1 shr 3 * 7;

      destl[0] := r + g shl 8 + b shl 16;
      destl := @destl[1];
      dec(cnt);
    end;

    destl := @destl[swidth];

  end;
end;
{$ENDIF}

//==============================================================================
//
// R_DrawTranslatedColumn_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawTranslatedColumn_Batch;
var
  count: integer;
  dest: PByte;
  bdest: byte;
  frac: fixed_t;
  fracstep: fixed_t;
  i: integer;
  cnt: integer;
  swidth: integer;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  // FIXME. As above.
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Looks familiar.
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  // Here we do an additional index re-mapping.
  for i := 0 to count do
  begin
    // Translation tables are used
    //  to map certain colorramps to other ones,
    //  used with PLAY sprites.
    // Thus the "green" ramp of the player 0 sprite
    //  is mapped to gray, red, black/indigo.
    bdest := TRendererColumnDrawers.dc_colormap[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];

    cnt := num_batch_columns;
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
// R_DrawTranslatedColumnHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawTranslatedColumnHi_Batch;
var
  count: integer;
  destl: PLongWord;
  ldest: Cardinal;
  frac: fixed_t;
  fracstep: fixed_t;
  i: integer;
  swidth: integer;
  cnt: integer;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  // FIXME. As above.
  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Looks familiar.
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  swidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);
  // Here we do an additional index re-mapping.
  for i := 0 to count do
  begin
    // Translation tables are used
    //  to map certain colorramps to other ones,
    //  used with PLAY sprites.
    // Thus the "green" ramp of the player 0 sprite
    //  is mapped to gray, red, black/indigo.
    ldest := TRendererColumnDrawers.dc_colormap32[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      destl^ := ldest;
      inc(destl);
      dec(cnt);
    end;

    destl := PLongWord(NativeInt(destl) + swidth);

    inc(frac, fracstep);
  end;
end;

////////////////////////////////////////////////////////////////////////////////

//==============================================================================
//
// R_DrawColumnAverageMedium_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnAverageMedium_Batch;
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
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    b := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    tbl := @TRendererTrans8.averagetrans8table[b shl 8];
    cnt := num_batch_columns;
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
// R_DrawColumnAverageHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnAverageHi_Batch;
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
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destb := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  while count >= 0 do
  begin
    c3 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    r1 := c3;
    g1 := c3 shr 8;
    b1 := c3 shr 16;
    rr := @TRendererPrecalc.average_byte[r1];
    gg := @TRendererPrecalc.average_byte[g1];
    bb := @TRendererPrecalc.average_byte[b1];

    deststop := destb;
    inc(deststop, 4 * num_batch_columns);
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
// R_DrawColumnAlphaMedium_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnAlphaMedium_Batch;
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
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    b := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    tbl := @TRendererTrans8.curtrans8table[b shl 8];
    cnt := num_batch_columns;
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
// R_DrawColumnAlphaHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnAlphaHi_Batch;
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
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);
  cfrac2 := TRendererColumnDrawers.dc_alpha;
  factor1 := FRACUNIT - 1 - cfrac2;

  fraclimit := frac + fracstep * count;
  while frac <= fraclimit do
  begin
    c2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    fr2 := cfrac2 * r2;
    fg2 := cfrac2 * g2;
    fb2 := cfrac2 * b2;

    cnt := num_batch_columns;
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

{$IFDEF STRIFE}

//==============================================================================
//
// R_DrawFuzzColumn1_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn1_Batch;
var
  count: integer;
  dest: PByte;
  u: integer;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  cnt: integer;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    u := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := TRendererDraw.xlatab[dest^ * 256 + u];
      inc(dest);
      dec(cnt);
    end;

    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn2_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn2_Batch;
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
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    b := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    u := b shl 8;
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := TRendererDraw.xlatab[dest^ + u];
      inc(dest);
      dec(cnt);
    end;

    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumnTL_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumnTL_Batch;
var
  count: integer;
  dest: PByte;
  u: integer;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  cnt: integer;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    u := TRendererColumnDrawers.dc_colormap[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];
    cnt := num_batch_columns;
    while cnt > 0 do
    begin
      dest^ := TRendererDraw.xlatab[dest^ * 256 + u];
      inc(dest);
      dec(cnt);
    end;

    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn1Hi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn1Hi_Batch;
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  fr2, fg2, fb2: integer;
  c1, c2, r, g, b: Cardinal;

  cnt: integer;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  fraclimit := frac + fracstep * count;
  while frac <= fraclimit do
  begin
    c2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    fr2 := (FRACUNIT div 4 - 1) * r2;
    fg2 := (FRACUNIT div 4 - 1) * g2;
    fb2 := (FRACUNIT div 4 - 1) * b2;

    cnt := num_batch_columns;
    while cnt > 0 do
    begin
    // Color averaging
      c1 := destl^;
      r1 := c1;
      g1 := c1 shr 8;
      b1 := c1 shr 16;

      r := ((fr2) + (r1 * (3 * (FRACUNIT div 4)))) shr FRACBITS;
      g := ((fg2) + (g1 * (3 * (FRACUNIT div 4)))) shr FRACBITS;
      b := ((fb2) + (b1 * (3 * (FRACUNIT div 4)))) and $FF0000;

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
// R_DrawFuzzColumn2Hi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn2Hi_Batch;
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  fr2, fg2, fb2: integer;
  c1, c2, r, g, b: Cardinal;

  cnt: integer;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  fraclimit := frac + fracstep * count;
  while frac <= fraclimit do
  begin
    c2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    fr2 := (3 * (FRACUNIT div 4)) * r2;
    fg2 := (3 * (FRACUNIT div 4)) * g2;
    fb2 := (3 * (FRACUNIT div 4)) * b2;

    cnt := num_batch_columns;
    while cnt > 0 do
    begin
    // Color averaging
      c1 := destl^;
      r1 := c1;
      g1 := c1 shr 8;
      b1 := c1 shr 16;

      r := ((fr2) + (r1 * (FRACUNIT div 4 - 1))) shr FRACBITS;
      g := ((fg2) + (g1 * (FRACUNIT div 4 - 1))) shr FRACBITS;
      b := ((fb2) + (b1 * (FRACUNIT div 4 - 1))) and $FF0000;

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
// R_DrawFuzzColumnHiTL_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumnHiTL_Batch;
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  fr2, fg2, fb2: integer;
  c1, c2, r, g, b: Cardinal;

  cnt: integer;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  fraclimit := frac + fracstep * count;
  while frac <= fraclimit do
  begin
    c2 := TRendererColumnDrawers.dc_colormap32[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    fr2 := (3 * (FRACUNIT div 4)) * r2;
    fg2 := (3 * (FRACUNIT div 4)) * g2;
    fb2 := (3 * (FRACUNIT div 4)) * b2;

    cnt := num_batch_columns;
    while cnt > 0 do
    begin
    // Color averaging
      c1 := destl^;
      r1 := c1;
      g1 := c1 shr 8;
      b1 := c1 shr 16;

      r := ((fr2) + (r1 * (FRACUNIT div 4 - 1))) shr FRACBITS;
      g := ((fg2) + (g1 * (FRACUNIT div 4 - 1))) shr FRACBITS;
      b := ((fb2) + (b1 * (FRACUNIT div 4 - 1))) and $FF0000;

      destl^ := r + g shl 8 + b;
      inc(destl);
      dec(cnt);
    end;

    destl := PLongWord(NativeInt(destl) + swidth);
    inc(frac, fracstep);
  end;
end;
{$ENDIF}

//==============================================================================
//
// R_DrawWhiteLightColumnHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawWhiteLightColumnHi_Batch;
{$DEFINE WHITE}
{$I R_DrawLightColumnHi_Batch.inc}
{$UNDEF WHITE}

//==============================================================================
//
// R_DrawRedLightColumnHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawRedLightColumnHi_Batch;
{$DEFINE RED}
{$I R_DrawLightColumnHi_Batch.inc}
{$UNDEF RED}

//==============================================================================
//
// R_DrawGreenLightColumnHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawGreenLightColumnHi_Batch;
{$DEFINE GREEN}
{$I R_DrawLightColumnHi_Batch.inc}
{$UNDEF GREEN}

//==============================================================================
//
// R_DrawBlueLightColumnHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawBlueLightColumnHi_Batch;
{$DEFINE BLUE}
{$I R_DrawLightColumnHi_Batch.inc}
{$UNDEF BLUE}

//==============================================================================
//
// R_DrawYellowLightColumnHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawYellowLightColumnHi_Batch;
{$DEFINE YELLOW}
{$I R_DrawLightColumnHi_Batch.inc}
{$UNDEF YELLOW}

//==============================================================================
//
// R_DrawColumnAddMedium_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnAddMedium_Batch;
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
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    b := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    tbl := @TRendererTrans8.curadd8table[b shl 8];
    cnt := num_batch_columns;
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
// R_DrawColumnAddHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnAddHi_Batch;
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
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  addfactor := TRendererColumnDrawers.dc_alpha;

  fraclimit := frac + fracstep * count;
  while frac <= fraclimit do
  begin
    c2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    if addfactor < FRACUNIT then
    begin
      r2 := (r2 * addfactor) shr FRACBITS;
      g2 := (g2 * addfactor) shr FRACBITS;
      b2 := (b2 * addfactor) shr FRACBITS;
    end;

    cnt := num_batch_columns;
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
// R_DrawColumnSubtractMedium_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnSubtractMedium_Batch;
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
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;
  fraclimit := frac + count * fracstep;
  swidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    b := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    tbl := @TRendererTrans8.cursubtract8table[b shl 8];
    cnt := num_batch_columns;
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
// R_DrawColumnSubtractHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnSubtractHi_Batch;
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
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  swidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  subfactor := TRendererColumnDrawers.dc_alpha;

  fraclimit := frac + fracstep * count;
  while frac <= fraclimit do
  begin
    c2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;
    if subfactor < FRACUNIT then
    begin
      r2 := (r2 * subfactor) shr FRACBITS;
      g2 := (g2 * subfactor) shr FRACBITS;
      b2 := (b2 * subfactor) shr FRACBITS;
    end;

    cnt := num_batch_columns;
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

end.
