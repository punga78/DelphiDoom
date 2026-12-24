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

unit r_draw_average;

{$I Doom32.inc}

interface

//
// Average column drawers (transparency effects)
//

//==============================================================================
//
// R_DrawColumnAverageLowest
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageLow
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageMedium
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageHi
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAverageUltra
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererAverageDrawers = class sealed
  public
    /// <summary>
    ///   Draws a translucent column in the 8 bit screen at lowest detail, averaging the lit source color with the
    ///   screen through averagetrans8table: skips odd dc_x, steps three rows at a time and writes each result two
    ///   pixels wide and three rows high.
    /// </summary>
    class procedure R_DrawColumnAverageLowest; static;
    /// <summary>
    ///   Draws a translucent column in the 8 bit screen at low detail, averaging with averagetrans8table: steps the
    ///   texture three rows at a time and writes the result to three consecutive rows.
    /// </summary>
    class procedure R_DrawColumnAverageLow; static;
    /// <summary>
    ///   Draws a translucent column in the 8 bit screen at full vertical detail, from dc_yl to dc_yh at dc_x: each
    ///   screen pixel is the average, through averagetrans8table, of itself and the lit source color.
    /// </summary>
    class procedure R_DrawColumnAverageMedium; static;
    /// <summary>
    ///   Draws a translucent column in the 32 bit screen, averaging the source color with the screen pixel. When the
    ///   texture step is larger than three quarters of a texel it uses a plain loop, otherwise a loop that reuses the
    ///   previous color while the texel does not change.
    /// </summary>
    class procedure R_DrawColumnAverageHi; static;
    /// <summary>
    ///   Draws a translucent column in the 32 bit screen with the highest quality: interpolates between neighbouring
    ///   source texels and averages the result with the screen pixel.
    /// </summary>
    class procedure R_DrawColumnAverageUltra; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  r_draw,
  r_main,
  r_column,
  r_trans8;

//==============================================================================
//
// R_DrawColumnAverageLowest
//
//==============================================================================
class procedure TRendererAverageDrawers.R_DrawColumnAverageLowest;
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LBuf: twobytes_t;
begin
  if odd(TRendererColumnDrawers.dc_x) then
    exit;

  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBuf.byte1 := TRendererTrans8.averagetrans8table[(LDest^ shl 8) + TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];
    LBuf.byte2 := LBuf.byte1;

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LBuf.byte1 := TRendererTrans8.averagetrans8table[(LDest^ shl 8) + TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];
    LBuf.byte2 := LBuf.byte1;
    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageLow
//
//==============================================================================
class procedure TRendererAverageDrawers.R_DrawColumnAverageLow;
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LBdest: byte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
begin
  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  LFracstep := 3 * TRendererColumnDrawers.dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBdest := TRendererTrans8.averagetrans8table[(LDest^ shl 8) + TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LDest^ := TRendererTrans8.averagetrans8table[(LDest^ shl 8) + TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];
    inc(LDest, LSwidth);

    inc(LFrac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageMedium
//
//==============================================================================
class procedure TRendererAverageDrawers.R_DrawColumnAverageMedium;
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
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
  LSwidth := TGameDefState.SCREENWIDTH;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererTrans8.averagetrans8table[(LDest^ shl 8) + TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]]];

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageHi
//
//==============================================================================
class procedure TRendererAverageDrawers.R_DrawColumnAverageHi;
var
  LCount: integer;
  LI: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LLightSpot: integer;
  LSpot: integer;
  LSwidth: integer;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC3, LC4, LR, LG, LB: Cardinal;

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
  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  if LFracstep > FRACUNIT * 3 div 4 then
  begin
    {$I R_DrawColumnAverageHi1.inc}
  end
  else
  begin
    LLightSpot := MAXINT;
    LC3 := 0;
    {$I R_DrawColumnAverageHi2.inc}
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageUltra
//
//==============================================================================
class procedure TRendererAverageDrawers.R_DrawColumnAverageUltra;
var
  LCount: integer;
  LDestl: PLongWord;
  LC1: Cardinal;
  LC2: Cardinal;
  LC3: Cardinal;
  LC4: Cardinal;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LCfrac2: fixed_t;
  LSpot: integer;
  LSpot2: integer;
  LLightSpot: integer;
  LSwidth: integer;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LR, LG, LB: Cardinal;
  LFactor1: fixed_t;

begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  LLightSpot := MAXINT;
  LC1 := 0;
  LC2 := 0;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  {$I R_DrawColumnAverageUltra.inc}
end;

end.

