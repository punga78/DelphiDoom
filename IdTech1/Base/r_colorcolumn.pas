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
//  Draw Color Func
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_colorcolumn;

interface

{$IFDEF DOOM}

//==============================================================================
//
// R_DrawColorColumnAverageMedium_Batch
//
//==============================================================================
{$ENDIF}

//==============================================================================
//
// R_DrawColorColumnAverageHi_Batch
//
//==============================================================================
{$IFDEF DOOM}

//==============================================================================
//
// R_DrawColorColumnAlphaMedium_Batch
//
//==============================================================================
{$ENDIF}

//==============================================================================
//
// R_DrawColorColumnAlphaHi_Batch
//
//==============================================================================

var
  dc_color: byte;
  dc_color32: LongWord;

type
  putpixelfunc_t = procedure(const x, y: integer);

var
  putpixelfunc: putpixelfunc_t;

type
  /// <summary>
  ///   The single colour columns of the voxel renderer as static methods (issue #266), batched ones included;
  ///   the 64 unrolled widths from 5 up are in R_DrawColorColumnHi_bc.inc
  /// </summary>
  TRendererColorColumns = class sealed
  strict private
    class procedure R_DrawColorColumnMedium_cnt0; static;
    class procedure R_DrawColorColumnMedium_cnt1; static;
    class procedure R_DrawColorColumnHi_cnt0; static;
    class procedure R_DrawColorColumnHi_cnt1; static;
{$IFNDEF OPTIMIZE_FOR_SIZE}
    class procedure R_DrawColorColumnHi_bc_len(const ACount: integer; const ALen: integer); static;
{$ENDIF}
  private
    class procedure R_DrawColorColumnHi_bc1(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc2(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc3(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc4(const ACount: integer); static;
{$IFNDEF OPTIMIZE_FOR_SIZE}
    class procedure R_DrawColorColumnHi_bc5(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc6(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc7(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc8(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc9(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc10(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc11(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc12(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc13(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc14(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc15(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc16(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc17(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc18(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc19(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc20(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc21(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc22(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc23(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc24(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc25(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc26(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc27(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc28(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc29(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc30(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc31(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc32(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc33(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc34(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc35(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc36(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc37(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc38(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc39(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc40(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc41(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc42(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc43(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc44(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc45(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc46(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc47(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc48(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc49(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc50(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc51(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc52(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc53(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc54(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc55(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc56(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc57(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc58(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc59(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc60(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc61(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc62(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc63(const ACount: integer); static;
    class procedure R_DrawColorColumnHi_bc64(const ACount: integer); static;
{$ENDIF}
  public
    //==============================================================================
    //
    // R_DrawColorColumnMedium
    //
    //==============================================================================
    /// <summary>Draws a single colour column, 8 bit.</summary>
    class procedure R_DrawColorColumnMedium; static;
    //==============================================================================
    //
    // R_DrawColorColumnHi
    //
    //==============================================================================
    /// <summary>Draws a single colour column, 32 bit.</summary>
    class procedure R_DrawColorColumnHi; static;
    //==============================================================================
    //
    // R_PutPixel8
    //
    //==============================================================================
    /// <summary>Writes one pixel of the current colour, 8 bit.</summary>
    class procedure R_PutPixel8(const AX, AY: integer); static;
    //==============================================================================
    //
    // R_PutPixel32
    //
    //==============================================================================
    /// <summary>Writes one pixel of the current colour, 32 bit.</summary>
    class procedure R_PutPixel32(const AX, AY: integer); static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  r_precalc,
  r_column,
  r_batchcolumn,
{$IFDEF DOOM_OR_STRIFE}
  r_colormaps,
{$ENDIF}
  v_video,
  r_draw;

//==============================================================================
//
// R_PutPixel8
//
//==============================================================================
class procedure TRendererColorColumns.R_PutPixel8(const AX, AY: integer);
begin
  PByte(@((ylookup[AY]^)[columnofs[AX]]))^ := dc_colormap[dc_color];
end;

//==============================================================================
//
// R_PutPixel32
//
//==============================================================================
class procedure TRendererColorColumns.R_PutPixel32(const AX, AY: integer);
var
  LC: LongWord;
  LR1, LG1, LB1: byte;
  LPal: PLongWordArray;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
begin
{$IFDEF DOOM_OR_STRIFE}
  if customcolormap <> nil then
    LPal := @cvideopal
  else
{$ENDIF}
    LPal := @curpal;

  if dc_lightlevel >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(dc_lightlevel, LBf_r, LBf_g, LBf_b, dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    PLongWord(@((ylookup[AY]^)[columnofs[AX]]))^ := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];
  end
  else
  begin
    LC := LPal[dc_color];
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    PLongWord(@((ylookup[AY]^)[columnofs[AX]]))^ := precal32_ic[LR1 + LG1 + LB1];
  end;
end;

//==============================================================================
//
// R_DrawColorColumnMedium_cnt0
//
//==============================================================================
class procedure TRendererColorColumns.R_DrawColorColumnMedium_cnt0;
var
  LDest: PByte;
  LBdest: byte;
  LLdest: LongWord;
  LRest_batch_columns: integer;
  LNum_iters: integer;
  LCnt: integer;
begin
  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((ylookup[dc_yl]^)[columnofs[dc_x]]);

  LBdest := dc_colormap[dc_color];

  case num_batch_columns of
    1:
      begin
        LDest^ := LBdest;
        exit;
      end;
    2:
      begin
        PWord(LDest)^ := precal8_toword[LBdest];
        exit;
      end;
    3:
      begin
        LDest^ := LBdest;
        inc(LDest);
        PWord(LDest)^ := precal8_toword[LBdest];
        exit;
      end;
    4:
      begin
        PLongWord(LDest)^ := precal8_tolong[LBdest];
        exit;
      end;
    5:
      begin
        LDest^ := LBdest;
        inc(LDest);
        PLongWord(LDest)^ := precal8_tolong[LBdest];
        exit;
      end;
    6:
      begin
        PWord(LDest)^ := precal8_toword[LBdest];
        inc(LDest, 2);
        PLongWord(LDest)^ := precal8_tolong[LBdest];
        exit;
      end;
    7:
      begin
        LDest^ := LBdest;
        inc(LDest);
        PWord(LDest)^ := precal8_toword[LBdest];
        inc(LDest, 2);
        PLongWord(LDest)^ := precal8_tolong[LBdest];
        exit;
      end;
    8:
      begin
        LLdest := precal8_tolong[LBdest];
        PLongWord(LDest)^ := LLdest;
        inc(LDest, 4);
        PLongWord(LDest)^ := LLdest;
        exit;
      end;
  end;

  LLdest := precal8_tolong[LBdest];

  if num_batch_columns > 4 then
  begin
    LRest_batch_columns := num_batch_columns mod 4;
    LNum_iters := num_batch_columns div 4;

    if LRest_batch_columns = 0 then
    begin
      // Re-map color indices from wall texture column
      //  using a lighting/special effects LUT.
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
        inc(LDest, 4);
        dec(LCnt);
      end;

      exit;
    end;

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

    exit;
  end;

  LCnt := num_batch_columns;
  while LCnt > 0 do
  begin
    LDest^ := LBdest;
    inc(LDest);
    dec(LCnt);
  end;
end;

//==============================================================================
//
// R_DrawColorColumnMedium_cnt1
//
//==============================================================================
class procedure TRendererColorColumns.R_DrawColorColumnMedium_cnt1;
var
  LDest: PByte;
  LSwidth: integer;
  LBdest: byte;
  LWdest: word;
  LLdest: LongWord;
  LRest_batch_columns: integer;
  LNum_iters: integer;
  LCnt: integer;
begin
  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((ylookup[dc_yl]^)[columnofs[dc_x]]);

  LBdest := dc_colormap[dc_color];

  case num_batch_columns of
    1:
      begin
        LDest^ := LBdest;
        inc(LDest, SCREENWIDTH);
        LDest^ := LBdest;
        exit;
      end;
    2:
      begin
        LWdest := precal8_toword[LBdest];
        PWord(LDest)^ := LWdest;
        inc(LDest, SCREENWIDTH);
        PWord(LDest)^ := LWdest;
        exit;
      end;
    3:
      begin
        LWdest := precal8_toword[LBdest];
        LDest^ := LBdest;
        inc(LDest);
        PWord(LDest)^ := LWdest;
        inc(LDest, SCREENWIDTH - 1);
        LDest^ := LBdest;
        inc(LDest);
        PWord(LDest)^ := LWdest;
        exit;
      end;
    4:
      begin
        LLdest := precal8_tolong[LBdest];
        PLongWord(LDest)^ := LLdest;
        inc(LDest, SCREENWIDTH);
        PLongWord(LDest)^ := LLdest;
        exit;
      end;
  end;

  LLdest := precal8_tolong[LBdest];

  LSwidth := SCREENWIDTH - num_batch_columns;

  if num_batch_columns > 4 then
  begin
    LRest_batch_columns := num_batch_columns mod 4;
    LNum_iters := num_batch_columns div 4;

    if LRest_batch_columns = 0 then
    begin
      // Re-map color indices from wall texture column
      //  using a lighting/special effects LUT.
      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
        inc(LDest, 4);
        dec(LCnt);
      end;
      inc(LDest, LSwidth);

      LCnt := LNum_iters;
      while LCnt > 0 do
      begin
        PLongWord(LDest)^ := LLdest;
        inc(LDest, 4);
        dec(LCnt);
      end;

      exit;
    end;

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

    exit;
  end;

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
end;

//==============================================================================
//
// R_DrawColorColumnMedium
//
//==============================================================================
class procedure TRendererColorColumns.R_DrawColorColumnMedium;
var
  LCount: integer;
  LDest: PByte;
  LSwidth: integer;
  LBdest: byte;
  LWdest: word;
  LLdest: LongWord;
  LRest_batch_columns: integer;
  LNum_iters: integer;
  LCnt: integer;
begin
  LCount := dc_yh - dc_yl;

  if LCount = 1 then
  begin
    R_DrawColorColumnMedium_cnt1;
    exit;
  end;

  if LCount = 0 then
  begin
    R_DrawColorColumnMedium_cnt0;
    exit;
  end;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((ylookup[dc_yl]^)[columnofs[dc_x]]);

  LBdest := dc_colormap[dc_color];

  case num_batch_columns of
    1:
      begin
        LSwidth := SCREENWIDTH;
        while LCount >= 4 do
        begin
          LDest^ := LBdest;
          inc(LDest, LSwidth);
          LDest^ := LBdest;
          inc(LDest, LSwidth);
          LDest^ := LBdest;
          inc(LDest, LSwidth);
          LDest^ := LBdest;
          inc(LDest, LSwidth);
          LCount := LCount - 4;
        end;
        while LCount >= 0 do
        begin
          LDest^ := LBdest;
          inc(LDest, LSwidth);
          dec(LCount);
        end;

        exit;
      end;
    2:
      begin
        LSwidth := SCREENWIDTH;
        LWdest := precal8_toword[LBdest];
        while LCount >= 4 do
        begin
          PWord(LDest)^ := LWdest;
          inc(LDest, LSwidth);
          PWord(LDest)^ := LWdest;
          inc(LDest, LSwidth);
          PWord(LDest)^ := LWdest;
          inc(LDest, LSwidth);
          PWord(LDest)^ := LWdest;
          inc(LDest, LSwidth);
          dec(LCount, 4);
        end;
        while LCount >= 0 do
        begin
          PWord(LDest)^ := LWdest;
          inc(LDest, LSwidth);
          dec(LCount);
        end;
        exit;
      end;
    3:
      begin
        LSwidth := SCREENWIDTH - 1;
        LWdest := precal8_toword[LBdest];
        while LCount >= 4 do
        begin
          LDest^ := LBdest;
          inc(LDest);
          PWord(LDest)^ := LWdest;
          inc(LDest, LSwidth);
          LDest^ := LBdest;
          inc(LDest);
          PWord(LDest)^ := LWdest;
          inc(LDest, LSwidth);
          LDest^ := LBdest;
          inc(LDest);
          PWord(LDest)^ := LWdest;
          inc(LDest, LSwidth);
          LDest^ := LBdest;
          inc(LDest);
          PWord(LDest)^ := LWdest;
          inc(LDest, LSwidth);
          dec(LCount, 4);
        end;
        while LCount >= 0 do
        begin
          LDest^ := LBdest;
          inc(LDest);
          PWord(LDest)^ := LWdest;
          inc(LDest, LSwidth);
          dec(LCount);
        end;
        exit;
      end;
    4:
      begin
        LLdest := precal8_tolong[LBdest];
        LSwidth := SCREENWIDTH;
        while LCount >= 4 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, LSwidth);
          PLongWord(LDest)^ := LLdest;
          inc(LDest, LSwidth);
          PLongWord(LDest)^ := LLdest;
          inc(LDest, LSwidth);
          PLongWord(LDest)^ := LLdest;
          inc(LDest, LSwidth);
          dec(LCount, 4);
        end;
        while LCount >= 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, LSwidth);
          dec(LCount);
        end;
        exit;
      end;
  end;

  LLdest := precal8_tolong[LBdest];
  LSwidth := SCREENWIDTH - num_batch_columns;

  if num_batch_columns > 4 then
  begin
    LRest_batch_columns := num_batch_columns mod 4;
    LNum_iters := num_batch_columns div 4;

    if LRest_batch_columns = 0 then
    begin
      while LCount >= 8 do
      begin
        // #1
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);

        // #2
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);

        // #3
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);

        // #4
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);

        // #5
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);

        // #6
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);

        // #7
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);

        // #8
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);

        LCount := LCount - 8;
      end;

      while LCount >= 0 do
      begin
      // Re-map color indices from wall texture column
      //  using a lighting/special effects LUT.
        LCnt := LNum_iters;
        while LCnt > 0 do
        begin
          PLongWord(LDest)^ := LLdest;
          inc(LDest, 4);
          dec(LCnt);
        end;
        inc(LDest, LSwidth);

        dec(LCount);
      end;
      exit;
    end;

    while LCount >= 8 do
    begin
      // #1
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

      // #2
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

      // #3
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

      // #4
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

      // #5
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

      // #6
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

      // #7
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

      // #8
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

      LCount := LCount - 8;
    end;

    while LCount >= 0 do
    begin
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

      dec(LCount);
    end;
    exit;
  end;

  while LCount >= 8 do
  begin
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

    LCount := LCount - 8;
  end;

  while LCount >= 0 do
  begin
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);
    dec(LCount);
  end;
end;

//==============================================================================
//
// R_DrawColorColumnHi_cnt0
//
//==============================================================================
class procedure TRendererColorColumns.R_DrawColorColumnHi_cnt0;
var
  LDestl: PLongWord;
  LLdest: LongWord;
  LC: LongWord;
  LCnt: integer;
  LLfactor: integer;
  LR1, LG1, LB1: byte;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LPal: PLongWordArray;
begin
{$IFDEF DOOM_OR_STRIFE}
  if customcolormap <> nil then
    LPal := @cvideopal
  else
{$ENDIF}
    LPal := @curpal;

  LDestl := @((ylookupl[dc_yl]^)[columnofs[dc_x]]);

  LLfactor := dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      inc(LDestl);
      dec(LCnt);
    end;
  end
  else
  begin
    LC := LPal[dc_color];
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    LLdest := precal32_ic[LR1 + LG1 + LB1];

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      inc(LDestl);
      dec(LCnt);
    end;
  end;
end;

//==============================================================================
//
// R_DrawColorColumnHi_cnt1
//
//==============================================================================
class procedure TRendererColorColumns.R_DrawColorColumnHi_cnt1;
var
  LDestl: PLongWord;
  LLdest: LongWord;
  LC: LongWord;
  LCnt: integer;
  LSwidth: integer;
  LLfactor: integer;
  LR1, LG1, LB1: byte;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LPal: PLongWordArray;
begin
{$IFDEF DOOM_OR_STRIFE}
  if customcolormap <> nil then
    LPal := @cvideopal
  else
{$ENDIF}
    LPal := @curpal;

  LDestl := @((ylookupl[dc_yl]^)[columnofs[dc_x]]);
  LSwidth := SCREENWIDTH32PITCH - num_batch_columns * SizeOf(LongWord);

  LLfactor := dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      inc(LDestl);
      dec(LCnt);
    end;
    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      inc(LDestl);
      dec(LCnt);
    end;
  end
  else
  begin
    LC := LPal[dc_color];
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    LLdest := precal32_ic[LR1 + LG1 + LB1];

    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      inc(LDestl);
      dec(LCnt);
    end;
    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    LCnt := num_batch_columns;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      inc(LDestl);
      dec(LCnt);
    end;
  end;
end;

//==============================================================================
//
// R_DrawColorColumnHi_bc1
//
//==============================================================================
class procedure TRendererColorColumns.R_DrawColorColumnHi_bc1(const ACount: integer);
var
  LDestl: PLongWord;
  LLdest: LongWord;
  LC: LongWord;
  LCnt: integer;
  LSwidth: integer;
  LLfactor: integer;
  LR1, LG1, LB1: byte;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LPal: PLongWordArray;
begin
{$IFDEF DOOM_OR_STRIFE}
  if customcolormap <> nil then
    LPal := @cvideopal
  else
{$ENDIF}
    LPal := @curpal;

  LDestl := @((ylookupl[dc_yl]^)[columnofs[dc_x]]);
  LSwidth := SCREENWIDTH32PITCH;

  LLfactor := dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

    LCnt := ACount;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      dec(LCnt);
    end;
  end
  else
  begin
    LC := LPal[dc_color];
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    LLdest := precal32_ic[LR1 + LG1 + LB1];

    LCnt := ACount;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      dec(LCnt);
    end;
  end;
end;

//==============================================================================
//
// R_DrawColorColumnHi_bc2
//
//==============================================================================
class procedure TRendererColorColumns.R_DrawColorColumnHi_bc2(const ACount: integer);
var
  LDestl: PLongWord;
  LLdest: LongWord;
  LC: LongWord;
  LCnt: integer;
  LSwidth: integer;
  LLfactor: integer;
  LR1, LG1, LB1: byte;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LPal: PLongWordArray;
begin
{$IFDEF DOOM_OR_STRIFE}
  if customcolormap <> nil then
    LPal := @cvideopal
  else
{$ENDIF}
    LPal := @curpal;

  LDestl := @((ylookupl[dc_yl]^)[columnofs[dc_x]]);
  LSwidth := SCREENWIDTH32PITCH - SizeOf(LongWord);

  LLfactor := dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

    LCnt := ACount;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      dec(LCnt);
    end;
  end
  else
  begin
    LC := LPal[dc_color];
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    LLdest := precal32_ic[LR1 + LG1 + LB1];

    LCnt := ACount;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      dec(LCnt);
    end;
  end;
end;

//==============================================================================
//
// R_DrawColorColumnHi_bc3
//
//==============================================================================
class procedure TRendererColorColumns.R_DrawColorColumnHi_bc3(const ACount: integer);
var
  LDestl: PLongWord;
  LLdest: LongWord;
  LC: LongWord;
  LCnt: integer;
  LSwidth: integer;
  LLfactor: integer;
  LR1, LG1, LB1: byte;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LPal: PLongWordArray;
begin
{$IFDEF DOOM_OR_STRIFE}
  if customcolormap <> nil then
    LPal := @cvideopal
  else
{$ENDIF}
    LPal := @curpal;

  LDestl := @((ylookupl[dc_yl]^)[columnofs[dc_x]]);
  LSwidth := SCREENWIDTH32PITCH - 2 * SizeOf(LongWord);

  LLfactor := dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

    LCnt := ACount;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      dec(LCnt);
    end;
  end
  else
  begin
    LC := LPal[dc_color];
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    LLdest := precal32_ic[LR1 + LG1 + LB1];

    LCnt := ACount;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      dec(LCnt);
    end;
  end;
end;

//==============================================================================
//
// R_DrawColorColumnHi_bc4
//
//==============================================================================
class procedure TRendererColorColumns.R_DrawColorColumnHi_bc4(const ACount: integer);
var
  LDestl: PLongWord;
  LLdest: LongWord;
  LC: LongWord;
  LCnt: integer;
  LSwidth: integer;
  LLfactor: integer;
  LR1, LG1, LB1: byte;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LPal: PLongWordArray;
begin
{$IFDEF DOOM_OR_STRIFE}
  if customcolormap <> nil then
    LPal := @cvideopal
  else
{$ENDIF}
    LPal := @curpal;

  LDestl := @((ylookupl[dc_yl]^)[columnofs[dc_x]]);
  LSwidth := SCREENWIDTH32PITCH - 3 * SizeOf(LongWord);

  LLfactor := dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

    LCnt := ACount;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      dec(LCnt);
    end;
  end
  else
  begin
    LC := LPal[dc_color];
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    LLdest := precal32_ic[LR1 + LG1 + LB1];

    LCnt := ACount;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      Inc(LDestl);
      LDestl^ := LLdest;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      dec(LCnt);
    end;
  end;
end;

{$IFNDEF OPTIMIZE_FOR_SIZE}

{$I R_DrawColorColumnHi_bc.inc}

type
  DrawColorColumnHi_bc_proc = procedure (const count: integer);

const
  R_DrawColorColumnHi_bc_cnt = 64;

var
  R_DrawColorColumnHi_bcTable: array[1..R_DrawColorColumnHi_bc_cnt] of DrawColorColumnHi_bc_proc;

class procedure TRendererColorColumns.R_DrawColorColumnHi_bc_len(const ACount: integer; const ALen: integer);
var
  LDestl: PLongWord;
  LLdest: LongWord;
  LC: LongWord;
  LCnt: integer;
  LSwidth: integer;
  LLfactor: integer;
  LR1, LG1, LB1: byte;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LPal: PLongWordArray;
begin
{$IFDEF DOOM_OR_STRIFE}
  if customcolormap <> nil then
    LPal := @cvideopal
  else
{$ENDIF}
    LPal := @curpal;

  LDestl := @((ylookupl[dc_yl]^)[columnofs[dc_x]]);
  LSwidth := SCREENWIDTH32PITCH;

  LLfactor := dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

    LCnt := ACount;
    while LCnt > 0 do
    begin
      TDelphiRoutines.FillDWord(LDestl, ALen, LLdest);
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      dec(LCnt);
    end;
  end
  else
  begin
    LC := LPal[dc_color];
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    LLdest := precal32_ic[LR1 + LG1 + LB1];

    LCnt := ACount;
    while LCnt > 0 do
    begin
      TDelphiRoutines.FillDWord(LDestl, ALen, LLdest);
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      dec(LCnt);
    end;
  end;
end;

{$ENDIF}

//==============================================================================
//
// R_DrawColorColumnHi
//
//==============================================================================
class procedure TRendererColorColumns.R_DrawColorColumnHi;
var
  LCount: integer;
  LDestl: PLongWord;
  LLdest: LongWord;
  LC: LongWord;
  LSwidth: integer;
  LLfactor: integer;
  LBatch_pitch: integer;
  LDeststop: PLongWord;
  LR1, LG1, LB1: byte;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LPal: PLongWordArray;
begin
  LCount := dc_yh - dc_yl;

  if LCount < 0 then
    exit;

{$IFNDEF OPTIMIZE_FOR_SIZE}
  if num_batch_columns > 0 then
  begin
    if num_batch_columns <= R_DrawColorColumnHi_bc_cnt then
      R_DrawColorColumnHi_bcTable[num_batch_columns](LCount + 1)
    else
      R_DrawColorColumnHi_bc_len(LCount + 1, num_batch_columns);
    exit;
  end;

  if LCount = 0 then
  begin
    R_DrawColorColumnHi_cnt0;
    exit;
  end
  else if LCount = 1 then
  begin
    R_DrawColorColumnHi_cnt1;
    exit;
  end;
{$ENDIF}

{$IFDEF DOOM_OR_STRIFE}
  if customcolormap <> nil then
    LPal := @cvideopal
  else
{$ENDIF}
    LPal := @curpal;

  LDestl := @((ylookupl[dc_yl]^)[columnofs[dc_x]]);

  LSwidth := SCREENWIDTH32PITCH - num_batch_columns * SizeOf(LongWord);
  LLfactor := dc_lightlevel;
  LBatch_pitch := (num_batch_columns - 1) * SizeOf(LongWord);
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

    while LCount >= 8 do
    begin
      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LCount := LCount - 8;
    end;

    while LCount >= 0 do
    begin
      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;

      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
      dec(LCount);
    end;
  end
  else
  begin
    LC := LPal[dc_color];
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    LLdest := precal32_ic[LR1 + LG1 + LB1];

    while LCount >= 8 do
    begin
      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      LCount := LCount - 8;
    end;

    while LCount >= 0 do
    begin
      LDeststop := PLongWord(NativeInt(LDestl) + LBatch_pitch);
      while NativeInt(LDestl) <= NativeInt(LDeststop) do
      begin
        LDestl^ := LLdest;
        inc(LDestl);
      end;
      LDestl := PLongWord(NativeInt(LDestl) + LSwidth);

      dec(LCount);
    end;
  end;
end;

{$IFDEF DOOM}

{$ENDIF}

{$IFDEF DOOM}

{$ENDIF}

{$IFNDEF OPTIMIZE_FOR_SIZE}
initialization
  R_DrawColorColumnHi_bcTable[1] := @TRendererColorColumns.R_DrawColorColumnHi_bc1;
  R_DrawColorColumnHi_bcTable[2] := @TRendererColorColumns.R_DrawColorColumnHi_bc2;
  R_DrawColorColumnHi_bcTable[3] := @TRendererColorColumns.R_DrawColorColumnHi_bc3;
  R_DrawColorColumnHi_bcTable[4] := @TRendererColorColumns.R_DrawColorColumnHi_bc4;
  R_DrawColorColumnHi_bcTable[5] := @TRendererColorColumns.R_DrawColorColumnHi_bc5;
  R_DrawColorColumnHi_bcTable[6] := @TRendererColorColumns.R_DrawColorColumnHi_bc6;
  R_DrawColorColumnHi_bcTable[7] := @TRendererColorColumns.R_DrawColorColumnHi_bc7;
  R_DrawColorColumnHi_bcTable[8] := @TRendererColorColumns.R_DrawColorColumnHi_bc8;
  R_DrawColorColumnHi_bcTable[9] := @TRendererColorColumns.R_DrawColorColumnHi_bc9;
  R_DrawColorColumnHi_bcTable[10] := @TRendererColorColumns.R_DrawColorColumnHi_bc10;
  R_DrawColorColumnHi_bcTable[11] := @TRendererColorColumns.R_DrawColorColumnHi_bc11;
  R_DrawColorColumnHi_bcTable[12] := @TRendererColorColumns.R_DrawColorColumnHi_bc12;
  R_DrawColorColumnHi_bcTable[13] := @TRendererColorColumns.R_DrawColorColumnHi_bc13;
  R_DrawColorColumnHi_bcTable[14] := @TRendererColorColumns.R_DrawColorColumnHi_bc14;
  R_DrawColorColumnHi_bcTable[15] := @TRendererColorColumns.R_DrawColorColumnHi_bc15;
  R_DrawColorColumnHi_bcTable[16] := @TRendererColorColumns.R_DrawColorColumnHi_bc16;
  R_DrawColorColumnHi_bcTable[17] := @TRendererColorColumns.R_DrawColorColumnHi_bc17;
  R_DrawColorColumnHi_bcTable[18] := @TRendererColorColumns.R_DrawColorColumnHi_bc18;
  R_DrawColorColumnHi_bcTable[19] := @TRendererColorColumns.R_DrawColorColumnHi_bc19;
  R_DrawColorColumnHi_bcTable[20] := @TRendererColorColumns.R_DrawColorColumnHi_bc20;
  R_DrawColorColumnHi_bcTable[21] := @TRendererColorColumns.R_DrawColorColumnHi_bc21;
  R_DrawColorColumnHi_bcTable[22] := @TRendererColorColumns.R_DrawColorColumnHi_bc22;
  R_DrawColorColumnHi_bcTable[23] := @TRendererColorColumns.R_DrawColorColumnHi_bc23;
  R_DrawColorColumnHi_bcTable[24] := @TRendererColorColumns.R_DrawColorColumnHi_bc24;
  R_DrawColorColumnHi_bcTable[25] := @TRendererColorColumns.R_DrawColorColumnHi_bc25;
  R_DrawColorColumnHi_bcTable[26] := @TRendererColorColumns.R_DrawColorColumnHi_bc26;
  R_DrawColorColumnHi_bcTable[27] := @TRendererColorColumns.R_DrawColorColumnHi_bc27;
  R_DrawColorColumnHi_bcTable[28] := @TRendererColorColumns.R_DrawColorColumnHi_bc28;
  R_DrawColorColumnHi_bcTable[29] := @TRendererColorColumns.R_DrawColorColumnHi_bc29;
  R_DrawColorColumnHi_bcTable[30] := @TRendererColorColumns.R_DrawColorColumnHi_bc30;
  R_DrawColorColumnHi_bcTable[31] := @TRendererColorColumns.R_DrawColorColumnHi_bc31;
  R_DrawColorColumnHi_bcTable[32] := @TRendererColorColumns.R_DrawColorColumnHi_bc32;
  R_DrawColorColumnHi_bcTable[33] := @TRendererColorColumns.R_DrawColorColumnHi_bc33;
  R_DrawColorColumnHi_bcTable[34] := @TRendererColorColumns.R_DrawColorColumnHi_bc34;
  R_DrawColorColumnHi_bcTable[35] := @TRendererColorColumns.R_DrawColorColumnHi_bc35;
  R_DrawColorColumnHi_bcTable[36] := @TRendererColorColumns.R_DrawColorColumnHi_bc36;
  R_DrawColorColumnHi_bcTable[37] := @TRendererColorColumns.R_DrawColorColumnHi_bc37;
  R_DrawColorColumnHi_bcTable[38] := @TRendererColorColumns.R_DrawColorColumnHi_bc38;
  R_DrawColorColumnHi_bcTable[39] := @TRendererColorColumns.R_DrawColorColumnHi_bc39;
  R_DrawColorColumnHi_bcTable[40] := @TRendererColorColumns.R_DrawColorColumnHi_bc40;
  R_DrawColorColumnHi_bcTable[41] := @TRendererColorColumns.R_DrawColorColumnHi_bc41;
  R_DrawColorColumnHi_bcTable[42] := @TRendererColorColumns.R_DrawColorColumnHi_bc42;
  R_DrawColorColumnHi_bcTable[43] := @TRendererColorColumns.R_DrawColorColumnHi_bc43;
  R_DrawColorColumnHi_bcTable[44] := @TRendererColorColumns.R_DrawColorColumnHi_bc44;
  R_DrawColorColumnHi_bcTable[45] := @TRendererColorColumns.R_DrawColorColumnHi_bc45;
  R_DrawColorColumnHi_bcTable[46] := @TRendererColorColumns.R_DrawColorColumnHi_bc46;
  R_DrawColorColumnHi_bcTable[47] := @TRendererColorColumns.R_DrawColorColumnHi_bc47;
  R_DrawColorColumnHi_bcTable[48] := @TRendererColorColumns.R_DrawColorColumnHi_bc48;
  R_DrawColorColumnHi_bcTable[49] := @TRendererColorColumns.R_DrawColorColumnHi_bc49;
  R_DrawColorColumnHi_bcTable[50] := @TRendererColorColumns.R_DrawColorColumnHi_bc50;
  R_DrawColorColumnHi_bcTable[51] := @TRendererColorColumns.R_DrawColorColumnHi_bc51;
  R_DrawColorColumnHi_bcTable[52] := @TRendererColorColumns.R_DrawColorColumnHi_bc52;
  R_DrawColorColumnHi_bcTable[53] := @TRendererColorColumns.R_DrawColorColumnHi_bc53;
  R_DrawColorColumnHi_bcTable[54] := @TRendererColorColumns.R_DrawColorColumnHi_bc54;
  R_DrawColorColumnHi_bcTable[55] := @TRendererColorColumns.R_DrawColorColumnHi_bc55;
  R_DrawColorColumnHi_bcTable[56] := @TRendererColorColumns.R_DrawColorColumnHi_bc56;
  R_DrawColorColumnHi_bcTable[57] := @TRendererColorColumns.R_DrawColorColumnHi_bc57;
  R_DrawColorColumnHi_bcTable[58] := @TRendererColorColumns.R_DrawColorColumnHi_bc58;
  R_DrawColorColumnHi_bcTable[59] := @TRendererColorColumns.R_DrawColorColumnHi_bc59;
  R_DrawColorColumnHi_bcTable[60] := @TRendererColorColumns.R_DrawColorColumnHi_bc60;
  R_DrawColorColumnHi_bcTable[61] := @TRendererColorColumns.R_DrawColorColumnHi_bc61;
  R_DrawColorColumnHi_bcTable[62] := @TRendererColorColumns.R_DrawColorColumnHi_bc62;
  R_DrawColorColumnHi_bcTable[63] := @TRendererColorColumns.R_DrawColorColumnHi_bc63;
  R_DrawColorColumnHi_bcTable[64] := @TRendererColorColumns.R_DrawColorColumnHi_bc64;
{$ENDIF}

end.

