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

unit r_batchcolumn;

{$I Doom32.inc}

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
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LBdest: byte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LCnt: integer;
begin
  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  for LI := 0 to LCount - 1 do
  begin
    LBdest := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LBdest := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    inc(LFrac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnMedium_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnMedium_Batch;
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LFraclimit2: fixed_t;
  LSwidth: integer;
  LDc_local: PByteArray;
  LBdest: byte;
  LLdest: Cardinal;
  LRest_batch_columns: integer;
  LNum_iters: integer;
  LCnt: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LFraclimit2 := LFrac + (LCount - 16) * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;
  LDc_local := TRendererColumnDrawers.dc_source;

  if num_batch_columns >= 4 then
  begin
    LRest_batch_columns := num_batch_columns mod 4;
    LNum_iters := num_batch_columns div 4;

    if LRest_batch_columns = 0 then
    begin
      while LFrac <= LFraclimit2 do
      begin
      // Re-map color indices from wall texture column
      //  using a lighting/special effects LUT.
        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);

        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);
      end;

      while LFrac <= LFraclimit do
      begin
      // Re-map color indices from wall texture column
      //  using a lighting/special effects LUT.
        LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);
        inc(LFrac, LFracstep);
      end;
      exit;
    end;

    while LFrac <= LFraclimit2 do
    begin
    // Re-map color indices from wall texture column
    //  using a lighting/special effects LUT.
      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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

    while LFrac <= LFraclimit do
    begin
    // Re-map color indices from wall texture column
    //  using a lighting/special effects LUT.
      LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LLdest := TRendererPrecalc.precal8_tolong[LBdest];
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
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
  while LFrac <= LFraclimit2 do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;

  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LBdest := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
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
// R_DrawColumnHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnHi_Batch;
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

{$IFDEF DOOM_OR_STRIFE}
  if Assigned(TRendererColormapsState.customcolormap) then
    LPal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    LPal := @TVideoRoutines.curpal;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LPitch := num_batch_columns * SizeOf(Cardinal);
  LDeststop := PLongWord(NativeInt(LDestl) + LPitch);
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - LPitch;
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;
  LLfactor := TRendererColumnDrawers.dc_lightlevel;

  if num_batch_columns > 4 then
  begin
    LLastspot := 128;
    LLdest := 0; // JVAL: avoid compiler warning
    LDeststopX4 := PLongWord(NativeInt(LDeststop) - 4 * SizeOf(pointer));
    if LLfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
      while LCount >= 0 do
      begin
        LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
        if LLastspot <> LSpot then
        begin
          LC := LPal[TRendererColumnDrawers.dc_source[LSpot]];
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
          LC := LPal[TRendererColumnDrawers.dc_source[LSpot]];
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
      TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
      while LCount >= 0 do
      begin
        LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
        LC := LPal[TRendererColumnDrawers.dc_source[LSpot]];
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
        LC := LPal[TRendererColumnDrawers.dc_source[LSpot]];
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

{$IFNDEF STRIFE}

//==============================================================================
//
// R_DrawFuzzColumn_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn_Batch;
var
  LCount: integer;
  LI: integer;
  LDest: PByteArray;
  LCnt: integer;
  LSwidth: integer;
begin
  // Adjust borders. Low...
  if TRendererColumnDrawers.dc_yl = 0 then
    TRendererColumnDrawers.dc_yl := 1;

  // .. and high.
  if TRendererColumnDrawers.dc_yh = TRendererDraw.viewheight - 1 then
    TRendererColumnDrawers.dc_yh := TRendererDraw.viewheight - 2;

  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if LCount < 0 then
    exit;

  // Does not work with blocky mode.
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Looks like an attempt at dithering,
  //  using the colormap #6 (of 0-31, a bit
  //  brighter than average).
  for LI := 0 to LCount do
  begin
    // Lookup framebuffer, and retrieve
    //  a pixel that is either one column
    //  left or right of the current one.
    // Add index from colormap to index.
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest[0] := TRendererData.colormaps[6 * 256 + LDest[TRendererColFzDrawers.sfuzzoffset[TRendererColFzDrawers.fuzzpos]]];
      LDest := @LDest[1];
    // Clamp table lookup index.
      inc(TRendererColFzDrawers.fuzzpos);
      if TRendererColFzDrawers.fuzzpos = FUZZTABLE then
        TRendererColFzDrawers.fuzzpos := 0;
      dec(LCnt);
    end;
    LDest := @LDest[LSwidth];
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn32_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn32_Batch;
var
  LCount: integer;
  LI: integer;
  LDestl: PLongWordArray;
  LCnt: integer;
  LSwidth: integer;
begin
  // Adjust borders. Low...
  if TRendererColumnDrawers.dc_yl = 0 then
    TRendererColumnDrawers.dc_yl := 1;

  // .. and high.
  if TRendererColumnDrawers.dc_yh = TRendererDraw.viewheight - 1 then
    TRendererColumnDrawers.dc_yh := TRendererDraw.viewheight - 2;

  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if LCount < 0 then
    exit;

  // Does not work with blocky mode.
  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Looks like an attempt at dithering,
  //  using the colormap #6 (of 0-31, a bit
  //  brighter than average).
  for LI := 0 to LCount do
  begin
    // Lookup framebuffer, and retrieve
    //  a pixel that is either one column
    //  left or right of the current one.
    // Add index from colormap to index.
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDestl[0] := TRendererHires.R_ColorLight(LDestl[TRendererColFzDrawers.sfuzzoffset[TRendererColFzDrawers.fuzzpos]], $C000);
      LDestl := @LDestl[1];
    // Clamp table lookup index.
      inc(TRendererColFzDrawers.fuzzpos);
      if TRendererColFzDrawers.fuzzpos = FUZZTABLE then
        TRendererColFzDrawers.fuzzpos := 0;
      dec(LCnt);
    end;
    LDestl := @LDestl[LSwidth];
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumnHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumnHi_Batch;
var
  LCount: integer;
  LI: integer;
  LDestl: PLongWordArray;
  LSwidth: integer;
  LCnt: integer;

  LR1, LG1, LB1: byte;
  LC, LR, LG, LB: Cardinal;
begin
  // Adjust borders. Low...
  if TRendererColumnDrawers.dc_yl = 0 then
    TRendererColumnDrawers.dc_yl := 1;

  // .. and high.
  if TRendererColumnDrawers.dc_yh = TRendererDraw.viewheight - 1 then
    TRendererColumnDrawers.dc_yh := TRendererDraw.viewheight - 2;

  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;
  for LI := 0 to LCount do
  begin

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LC := LDestl[0];
      LR1 := LC;
      LG1 := LC shr 8;
      LB1 := LC shr 16;
      LR := LR1 shr 3 * 7;
      LG := LG1 shr 3 * 7;
      LB := LB1 shr 3 * 7;

      LDestl[0] := LR + LG shl 8 + LB shl 16;
      LDestl := @LDestl[1];
      dec(LCnt);
    end;

    LDestl := @LDestl[LSwidth];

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
  LCount: integer;
  LDest: PByte;
  LBdest: byte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LI: integer;
  LCnt: integer;
  LSwidth: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  // FIXME. As above.
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Looks familiar.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Here we do an additional index re-mapping.
  for LI := 0 to LCount do
  begin
    // Translation tables are used
    //  to map certain colorramps to other ones,
    //  used with PLAY sprites.
    // Thus the "green" ramp of the player 0 sprite
    //  is mapped to gray, red, black/indigo.
    LBdest := TRendererColumnDrawers.dc_colormap[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];

    LCnt := num_batch_columns;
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
// R_DrawTranslatedColumnHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawTranslatedColumnHi_Batch;
var
  LCount: integer;
  LDestl: PLongWord;
  LLdest: Cardinal;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LI: integer;
  LSwidth: integer;
  LCnt: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  // FIXME. As above.
  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Looks familiar.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);
  // Here we do an additional index re-mapping.
  for LI := 0 to LCount do
  begin
    // Translation tables are used
    //  to map certain colorramps to other ones,
    //  used with PLAY sprites.
    // Thus the "green" ramp of the player 0 sprite
    //  is mapped to gray, red, black/indigo.
    LLdest := TRendererColumnDrawers.dc_colormap32[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      inc(LDestl);
      dec(LCnt);
    end;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

    inc(LFrac, LFracstep);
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    LB := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LTbl := @TRendererTrans8.averagetrans8table[LB shl 8];
    LCnt := num_batch_columns;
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
// R_DrawColumnAverageHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnAverageHi_Batch;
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestb := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  while LCount >= 0 do
  begin
    LC3 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LR1 := LC3;
    LG1 := LC3 shr 8;
    LB1 := LC3 shr 16;
    LRr := @TRendererPrecalc.average_byte[LR1];
    LGg := @TRendererPrecalc.average_byte[LG1];
    LBb := @TRendererPrecalc.average_byte[LB1];

    LDeststop := LDestb;
    inc(LDeststop, 4 * num_batch_columns);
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
// R_DrawColumnAlphaMedium_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnAlphaMedium_Batch;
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    LB := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LTbl := @TRendererTrans8.curtrans8table[LB shl 8];
    LCnt := num_batch_columns;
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
// R_DrawColumnAlphaHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnAlphaHi_Batch;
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);
  LCfrac2 := TRendererColumnDrawers.dc_alpha;
  LFactor1 := FRACUNIT - 1 - LCfrac2;

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac <= LFraclimit do
  begin
    LC2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    LFr2 := LCfrac2 * LR2;
    LFg2 := LCfrac2 * LG2;
    LFb2 := LCfrac2 * LB2;

    LCnt := num_batch_columns;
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

{$IFDEF STRIFE}

//==============================================================================
//
// R_DrawFuzzColumn1_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn1_Batch;
var
  LCount: integer;
  LDest: PByte;
  LU: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LCnt: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    LU := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := TRendererDraw.xlatab[LDest^ * 256 + LU];
      inc(LDest);
      dec(LCnt);
    end;

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn2_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn2_Batch;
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    LB := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LU := LB shl 8;
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := TRendererDraw.xlatab[LDest^ + LU];
      inc(LDest);
      dec(LCnt);
    end;

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumnTL_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumnTL_Batch;
var
  LCount: integer;
  LDest: PByte;
  LU: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
  LCnt: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    LU := TRendererColumnDrawers.dc_colormap[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := TRendererDraw.xlatab[LDest^ * 256 + LU];
      inc(LDest);
      dec(LCnt);
    end;

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn1Hi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn1Hi_Batch;
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LFr2, LFg2, LFb2: integer;
  LC1, LC2, LR, LG, LB: Cardinal;

  LCnt: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac <= LFraclimit do
  begin
    LC2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    LFr2 := (FRACUNIT div 4 - 1) * LR2;
    LFg2 := (FRACUNIT div 4 - 1) * LG2;
    LFb2 := (FRACUNIT div 4 - 1) * LB2;

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
    // Color averaging
      LC1 := LDestl^;
      LR1 := LC1;
      LG1 := LC1 shr 8;
      LB1 := LC1 shr 16;

      LR := ((LFr2) + (LR1 * (3 * (FRACUNIT div 4)))) shr FRACBITS;
      LG := ((LFg2) + (LG1 * (3 * (FRACUNIT div 4)))) shr FRACBITS;
      LB := ((LFb2) + (LB1 * (3 * (FRACUNIT div 4)))) and $FF0000;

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
// R_DrawFuzzColumn2Hi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumn2Hi_Batch;
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LFr2, LFg2, LFb2: integer;
  LC1, LC2, LR, LG, LB: Cardinal;

  LCnt: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac <= LFraclimit do
  begin
    LC2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    LFr2 := (3 * (FRACUNIT div 4)) * LR2;
    LFg2 := (3 * (FRACUNIT div 4)) * LG2;
    LFb2 := (3 * (FRACUNIT div 4)) * LB2;

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
    // Color averaging
      LC1 := LDestl^;
      LR1 := LC1;
      LG1 := LC1 shr 8;
      LB1 := LC1 shr 16;

      LR := ((LFr2) + (LR1 * (FRACUNIT div 4 - 1))) shr FRACBITS;
      LG := ((LFg2) + (LG1 * (FRACUNIT div 4 - 1))) shr FRACBITS;
      LB := ((LFb2) + (LB1 * (FRACUNIT div 4 - 1))) and $FF0000;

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
// R_DrawFuzzColumnHiTL_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawFuzzColumnHiTL_Batch;
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LFr2, LFg2, LFb2: integer;
  LC1, LC2, LR, LG, LB: Cardinal;

  LCnt: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac <= LFraclimit do
  begin
    LC2 := TRendererColumnDrawers.dc_colormap32[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    LFr2 := (3 * (FRACUNIT div 4)) * LR2;
    LFg2 := (3 * (FRACUNIT div 4)) * LG2;
    LFb2 := (3 * (FRACUNIT div 4)) * LB2;

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
    // Color averaging
      LC1 := LDestl^;
      LR1 := LC1;
      LG1 := LC1 shr 8;
      LB1 := LC1 shr 16;

      LR := ((LFr2) + (LR1 * (FRACUNIT div 4 - 1))) shr FRACBITS;
      LG := ((LFg2) + (LG1 * (FRACUNIT div 4 - 1))) shr FRACBITS;
      LB := ((LFb2) + (LB1 * (FRACUNIT div 4 - 1))) and $FF0000;

      LDestl^ := LR + LG shl 8 + LB;
      inc(LDestl);
      dec(LCnt);
    end;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    LB := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LTbl := @TRendererTrans8.curadd8table[LB shl 8];
    LCnt := num_batch_columns;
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
// R_DrawColumnAddHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnAddHi_Batch;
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  LAddfactor := TRendererColumnDrawers.dc_alpha;

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac <= LFraclimit do
  begin
    LC2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    if LAddfactor < FRACUNIT then
    begin
      LR2 := (LR2 * LAddfactor) shr FRACBITS;
      LG2 := (LG2 * LAddfactor) shr FRACBITS;
      LB2 := (LB2 * LAddfactor) shr FRACBITS;
    end;

    LCnt := num_batch_columns;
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
// R_DrawColumnSubtractMedium_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnSubtractMedium_Batch;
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH - num_batch_columns;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.

    LB := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LTbl := @TRendererTrans8.cursubtract8table[LB shl 8];
    LCnt := num_batch_columns;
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
// R_DrawColumnSubtractHi_Batch
//
//==============================================================================
class procedure TRendererBatchColumnDrawers.R_DrawColumnSubtractHi_Batch;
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - num_batch_columns * SizeOf(Cardinal);

  LSubfactor := TRendererColumnDrawers.dc_alpha;

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac <= LFraclimit do
  begin
    LC2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LR2 := LC2;
    LG2 := LC2 shr 8;
    LB2 := LC2 shr 16;
    if LSubfactor < FRACUNIT then
    begin
      LR2 := (LR2 * LSubfactor) shr FRACBITS;
      LG2 := (LG2 * LSubfactor) shr FRACBITS;
      LB2 := (LB2 * LSubfactor) shr FRACBITS;
    end;

    LCnt := num_batch_columns;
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

end.
