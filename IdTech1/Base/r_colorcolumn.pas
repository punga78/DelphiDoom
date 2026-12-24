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

unit r_colorcolumn;

{$I Doom32.inc}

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

type
  putpixelfunc_t = procedure(const x, y: integer);

type
  /// <summary>
  ///   The single colour columns of the voxel renderer as static methods (issue #266), batched ones included;
  ///   the 64 unrolled widths from 5 up are in R_DrawColorColumnHi_bc.inc
  /// </summary>
  TRendererColorColumns = class sealed
  public
    class var
      dc_color: byte;
      dc_color32: Cardinal;
      putpixelfunc: putpixelfunc_t;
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
  PByte(@((TRendererDraw.ylookup[AY]^)[TRendererDraw.columnofs[AX]]))^ := TRendererColumnDrawers.dc_colormap[dc_color];
end;

//==============================================================================
//
// R_PutPixel32
//
//==============================================================================
class procedure TRendererColorColumns.R_PutPixel32(const AX, AY: integer);
var
  LC: Cardinal;
  LR1, LG1, LB1: byte;
  LPal: PLongWordArray;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
begin
{$IFDEF DOOM_OR_STRIFE}
  if Assigned(TRendererColormapsState.customcolormap) then
    LPal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    LPal := @TVideoRoutines.curpal;

  if TRendererColumnDrawers.dc_lightlevel >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(TRendererColumnDrawers.dc_lightlevel, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    PLongWord(@((TRendererDraw.ylookup[AY]^)[TRendererDraw.columnofs[AX]]))^ := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];
  end
  else
  begin
    LC := LPal[dc_color];
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    PLongWord(@((TRendererDraw.ylookup[AY]^)[TRendererDraw.columnofs[AX]]))^ := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];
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
  LLdest: Cardinal;
  LRest_batch_columns: integer;
  LNum_iters: integer;
  LCnt: integer;
begin
  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LBdest := TRendererColumnDrawers.dc_colormap[dc_color];

  case TRendererBatchColumnDrawers.num_batch_columns of
    1:
      begin
        LDest^ := LBdest;
        exit;
      end;
    2:
      begin
        PWord(LDest)^ := TRendererPrecalc.precal8_toword[LBdest];
        exit;
      end;
    3:
      begin
        LDest^ := LBdest;
        inc(LDest);
        PWord(LDest)^ := TRendererPrecalc.precal8_toword[LBdest];
        exit;
      end;
    4:
      begin
        PLongWord(LDest)^ := TRendererPrecalc.precal8_tolong[LBdest];
        exit;
      end;
    5:
      begin
        LDest^ := LBdest;
        inc(LDest);
        PLongWord(LDest)^ := TRendererPrecalc.precal8_tolong[LBdest];
        exit;
      end;
    6:
      begin
        PWord(LDest)^ := TRendererPrecalc.precal8_toword[LBdest];
        inc(LDest, 2);
        PLongWord(LDest)^ := TRendererPrecalc.precal8_tolong[LBdest];
        exit;
      end;
    7:
      begin
        LDest^ := LBdest;
        inc(LDest);
        PWord(LDest)^ := TRendererPrecalc.precal8_toword[LBdest];
        inc(LDest, 2);
        PLongWord(LDest)^ := TRendererPrecalc.precal8_tolong[LBdest];
        exit;
      end;
    8:
      begin
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        PLongWord(LDest)^ := LLdest;
        inc(LDest, 4);
        PLongWord(LDest)^ := LLdest;
        exit;
      end;
  end;

  LLdest := TRendererPrecalc.precal8_tolong[LBdest];

  if TRendererBatchColumnDrawers.num_batch_columns > 4 then
  begin
    LRest_batch_columns := TRendererBatchColumnDrawers.num_batch_columns mod 4;
    LNum_iters := TRendererBatchColumnDrawers.num_batch_columns div 4;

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

  LCnt := TRendererBatchColumnDrawers.num_batch_columns;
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
  LLdest: Cardinal;
  LRest_batch_columns: integer;
  LNum_iters: integer;
  LCnt: integer;
begin
  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LBdest := TRendererColumnDrawers.dc_colormap[dc_color];

  case TRendererBatchColumnDrawers.num_batch_columns of
    1:
      begin
        LDest^ := LBdest;
        inc(LDest, TGameDefState.SCREENWIDTH);
        LDest^ := LBdest;
        exit;
      end;
    2:
      begin
        LWdest := TRendererPrecalc.precal8_toword[LBdest];
        PWord(LDest)^ := LWdest;
        inc(LDest, TGameDefState.SCREENWIDTH);
        PWord(LDest)^ := LWdest;
        exit;
      end;
    3:
      begin
        LWdest := TRendererPrecalc.precal8_toword[LBdest];
        LDest^ := LBdest;
        inc(LDest);
        PWord(LDest)^ := LWdest;
        inc(LDest, TGameDefState.SCREENWIDTH - 1);
        LDest^ := LBdest;
        inc(LDest);
        PWord(LDest)^ := LWdest;
        exit;
      end;
    4:
      begin
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        PLongWord(LDest)^ := LLdest;
        inc(LDest, TGameDefState.SCREENWIDTH);
        PLongWord(LDest)^ := LLdest;
        exit;
      end;
  end;

  LLdest := TRendererPrecalc.precal8_tolong[LBdest];

  LSwidth := TGameDefState.SCREENWIDTH - TRendererBatchColumnDrawers.num_batch_columns;

  if TRendererBatchColumnDrawers.num_batch_columns > 4 then
  begin
    LRest_batch_columns := TRendererBatchColumnDrawers.num_batch_columns mod 4;
    LNum_iters := TRendererBatchColumnDrawers.num_batch_columns div 4;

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

  LCnt := TRendererBatchColumnDrawers.num_batch_columns;
  while LCnt > 0 do
  begin
    LDest^ := LBdest;
    inc(LDest);
    dec(LCnt);
  end;
  inc(LDest, LSwidth);

  LCnt := TRendererBatchColumnDrawers.num_batch_columns;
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
  LLdest: Cardinal;
  LRest_batch_columns: integer;
  LNum_iters: integer;
  LCnt: integer;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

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
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LBdest := TRendererColumnDrawers.dc_colormap[dc_color];

  case TRendererBatchColumnDrawers.num_batch_columns of
    1:
      begin
        LSwidth := TGameDefState.SCREENWIDTH;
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
        LSwidth := TGameDefState.SCREENWIDTH;
        LWdest := TRendererPrecalc.precal8_toword[LBdest];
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
        LSwidth := TGameDefState.SCREENWIDTH - 1;
        LWdest := TRendererPrecalc.precal8_toword[LBdest];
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
        LLdest := TRendererPrecalc.precal8_tolong[LBdest];
        LSwidth := TGameDefState.SCREENWIDTH;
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

  LLdest := TRendererPrecalc.precal8_tolong[LBdest];
  LSwidth := TGameDefState.SCREENWIDTH - TRendererBatchColumnDrawers.num_batch_columns;

  if TRendererBatchColumnDrawers.num_batch_columns > 4 then
  begin
    LRest_batch_columns := TRendererBatchColumnDrawers.num_batch_columns mod 4;
    LNum_iters := TRendererBatchColumnDrawers.num_batch_columns div 4;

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
    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
    while LCnt > 0 do
    begin
      LDest^ := LBdest;
      inc(LDest);
      dec(LCnt);
    end;
    inc(LDest, LSwidth);

    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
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
    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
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
  LLdest: Cardinal;
  LC: Cardinal;
  LCnt: integer;
  LLfactor: integer;
  LR1, LG1, LB1: byte;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LPal: PLongWordArray;
begin
{$IFDEF DOOM_OR_STRIFE}
  if Assigned(TRendererColormapsState.customcolormap) then
    LPal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    LPal := @TVideoRoutines.curpal;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LLfactor := TRendererColumnDrawers.dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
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
    LLdest := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];

    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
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
  LLdest: Cardinal;
  LC: Cardinal;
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
  if Assigned(TRendererColormapsState.customcolormap) then
    LPal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    LPal := @TVideoRoutines.curpal;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - TRendererBatchColumnDrawers.num_batch_columns * SizeOf(Cardinal);

  LLfactor := TRendererColumnDrawers.dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
    LC := LPal[dc_color];
    LLdest := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];

    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      inc(LDestl);
      dec(LCnt);
    end;
    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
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
    LLdest := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];

    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
    while LCnt > 0 do
    begin
      LDestl^ := LLdest;
      inc(LDestl);
      dec(LCnt);
    end;
    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    LCnt := TRendererBatchColumnDrawers.num_batch_columns;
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
  LLdest: Cardinal;
  LC: Cardinal;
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
  if Assigned(TRendererColormapsState.customcolormap) then
    LPal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    LPal := @TVideoRoutines.curpal;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LSwidth := TGameDefState.SCREENWIDTH32PITCH;

  LLfactor := TRendererColumnDrawers.dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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
    LLdest := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];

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
  LLdest: Cardinal;
  LC: Cardinal;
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
  if Assigned(TRendererColormapsState.customcolormap) then
    LPal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    LPal := @TVideoRoutines.curpal;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - SizeOf(Cardinal);

  LLfactor := TRendererColumnDrawers.dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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
    LLdest := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];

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
  LLdest: Cardinal;
  LC: Cardinal;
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
  if Assigned(TRendererColormapsState.customcolormap) then
    LPal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    LPal := @TVideoRoutines.curpal;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - 2 * SizeOf(Cardinal);

  LLfactor := TRendererColumnDrawers.dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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
    LLdest := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];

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
  LLdest: Cardinal;
  LC: Cardinal;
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
  if Assigned(TRendererColormapsState.customcolormap) then
    LPal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    LPal := @TVideoRoutines.curpal;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LSwidth := TGameDefState.SCREENWIDTH32PITCH - 3 * SizeOf(Cardinal);

  LLfactor := TRendererColumnDrawers.dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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
    LLdest := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];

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

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererColorColumnsData = class sealed
  public
    class var
{$IFNDEF OPTIMIZE_FOR_SIZE}
      R_DrawColorColumnHi_bcTable: array[1..R_DrawColorColumnHi_bc_cnt] of DrawColorColumnHi_bc_proc;
{$ENDIF}
  end;

class procedure TRendererColorColumns.R_DrawColorColumnHi_bc_len(const ACount: integer; const ALen: integer);
var
  LDestl: PLongWord;
  LLdest: Cardinal;
  LC: Cardinal;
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
  if Assigned(TRendererColormapsState.customcolormap) then
    LPal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    LPal := @TVideoRoutines.curpal;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  LSwidth := TGameDefState.SCREENWIDTH32PITCH;

  LLfactor := TRendererColumnDrawers.dc_lightlevel;
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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
    LLdest := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];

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
  LLdest: Cardinal;
  LC: Cardinal;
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

{$IFNDEF OPTIMIZE_FOR_SIZE}
  if TRendererBatchColumnDrawers.num_batch_columns > 0 then
  begin
    if TRendererBatchColumnDrawers.num_batch_columns <= R_DrawColorColumnHi_bc_cnt then
      TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[TRendererBatchColumnDrawers.num_batch_columns](LCount + 1)
    else
      R_DrawColorColumnHi_bc_len(LCount + 1, TRendererBatchColumnDrawers.num_batch_columns);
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
  if Assigned(TRendererColormapsState.customcolormap) then
    LPal := @TVideoRoutines.cvideopal
  else
{$ENDIF}
    LPal := @TVideoRoutines.curpal;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LSwidth := TGameDefState.SCREENWIDTH32PITCH - TRendererBatchColumnDrawers.num_batch_columns * SizeOf(Cardinal);
  LLfactor := TRendererColumnDrawers.dc_lightlevel;
  LBatch_pitch := (TRendererBatchColumnDrawers.num_batch_columns - 1) * SizeOf(Cardinal);
  if LLfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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
    LLdest := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];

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

{$IFNDEF OPTIMIZE_FOR_SIZE}
initialization
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[1] := @TRendererColorColumns.R_DrawColorColumnHi_bc1;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[2] := @TRendererColorColumns.R_DrawColorColumnHi_bc2;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[3] := @TRendererColorColumns.R_DrawColorColumnHi_bc3;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[4] := @TRendererColorColumns.R_DrawColorColumnHi_bc4;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[5] := @TRendererColorColumns.R_DrawColorColumnHi_bc5;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[6] := @TRendererColorColumns.R_DrawColorColumnHi_bc6;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[7] := @TRendererColorColumns.R_DrawColorColumnHi_bc7;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[8] := @TRendererColorColumns.R_DrawColorColumnHi_bc8;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[9] := @TRendererColorColumns.R_DrawColorColumnHi_bc9;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[10] := @TRendererColorColumns.R_DrawColorColumnHi_bc10;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[11] := @TRendererColorColumns.R_DrawColorColumnHi_bc11;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[12] := @TRendererColorColumns.R_DrawColorColumnHi_bc12;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[13] := @TRendererColorColumns.R_DrawColorColumnHi_bc13;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[14] := @TRendererColorColumns.R_DrawColorColumnHi_bc14;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[15] := @TRendererColorColumns.R_DrawColorColumnHi_bc15;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[16] := @TRendererColorColumns.R_DrawColorColumnHi_bc16;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[17] := @TRendererColorColumns.R_DrawColorColumnHi_bc17;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[18] := @TRendererColorColumns.R_DrawColorColumnHi_bc18;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[19] := @TRendererColorColumns.R_DrawColorColumnHi_bc19;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[20] := @TRendererColorColumns.R_DrawColorColumnHi_bc20;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[21] := @TRendererColorColumns.R_DrawColorColumnHi_bc21;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[22] := @TRendererColorColumns.R_DrawColorColumnHi_bc22;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[23] := @TRendererColorColumns.R_DrawColorColumnHi_bc23;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[24] := @TRendererColorColumns.R_DrawColorColumnHi_bc24;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[25] := @TRendererColorColumns.R_DrawColorColumnHi_bc25;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[26] := @TRendererColorColumns.R_DrawColorColumnHi_bc26;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[27] := @TRendererColorColumns.R_DrawColorColumnHi_bc27;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[28] := @TRendererColorColumns.R_DrawColorColumnHi_bc28;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[29] := @TRendererColorColumns.R_DrawColorColumnHi_bc29;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[30] := @TRendererColorColumns.R_DrawColorColumnHi_bc30;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[31] := @TRendererColorColumns.R_DrawColorColumnHi_bc31;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[32] := @TRendererColorColumns.R_DrawColorColumnHi_bc32;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[33] := @TRendererColorColumns.R_DrawColorColumnHi_bc33;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[34] := @TRendererColorColumns.R_DrawColorColumnHi_bc34;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[35] := @TRendererColorColumns.R_DrawColorColumnHi_bc35;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[36] := @TRendererColorColumns.R_DrawColorColumnHi_bc36;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[37] := @TRendererColorColumns.R_DrawColorColumnHi_bc37;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[38] := @TRendererColorColumns.R_DrawColorColumnHi_bc38;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[39] := @TRendererColorColumns.R_DrawColorColumnHi_bc39;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[40] := @TRendererColorColumns.R_DrawColorColumnHi_bc40;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[41] := @TRendererColorColumns.R_DrawColorColumnHi_bc41;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[42] := @TRendererColorColumns.R_DrawColorColumnHi_bc42;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[43] := @TRendererColorColumns.R_DrawColorColumnHi_bc43;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[44] := @TRendererColorColumns.R_DrawColorColumnHi_bc44;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[45] := @TRendererColorColumns.R_DrawColorColumnHi_bc45;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[46] := @TRendererColorColumns.R_DrawColorColumnHi_bc46;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[47] := @TRendererColorColumns.R_DrawColorColumnHi_bc47;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[48] := @TRendererColorColumns.R_DrawColorColumnHi_bc48;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[49] := @TRendererColorColumns.R_DrawColorColumnHi_bc49;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[50] := @TRendererColorColumns.R_DrawColorColumnHi_bc50;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[51] := @TRendererColorColumns.R_DrawColorColumnHi_bc51;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[52] := @TRendererColorColumns.R_DrawColorColumnHi_bc52;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[53] := @TRendererColorColumns.R_DrawColorColumnHi_bc53;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[54] := @TRendererColorColumns.R_DrawColorColumnHi_bc54;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[55] := @TRendererColorColumns.R_DrawColorColumnHi_bc55;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[56] := @TRendererColorColumns.R_DrawColorColumnHi_bc56;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[57] := @TRendererColorColumns.R_DrawColorColumnHi_bc57;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[58] := @TRendererColorColumns.R_DrawColorColumnHi_bc58;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[59] := @TRendererColorColumns.R_DrawColorColumnHi_bc59;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[60] := @TRendererColorColumns.R_DrawColorColumnHi_bc60;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[61] := @TRendererColorColumns.R_DrawColorColumnHi_bc61;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[62] := @TRendererColorColumns.R_DrawColorColumnHi_bc62;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[63] := @TRendererColorColumns.R_DrawColorColumnHi_bc63;
  TRendererColorColumnsData.R_DrawColorColumnHi_bcTable[64] := @TRendererColorColumns.R_DrawColorColumnHi_bc64;
{$ENDIF}

end.
