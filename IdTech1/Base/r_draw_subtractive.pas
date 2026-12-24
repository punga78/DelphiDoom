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

unit r_draw_subtractive;

{$I Doom32.inc}

interface

//==============================================================================
// R_DrawColumnSubtractLowest
//
// Alpha column drawers (transparency effects)
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnSubtractLow
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnSubtractMedium
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnSubtractHi
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererSubtractiveDrawers = class sealed
  public
    /// <summary>
    ///   Lowest detail 8 bit subtractive column drawer. Draws only even columns, 2 pixels wide and 3 rows per sample,
    ///   combining the texture with the screen through the current subtract8 table. Reads the dc_ registers.
    /// </summary>
    class procedure R_DrawColumnSubtractLowest; static;
    /// <summary>
    ///   Low detail 8 bit subtractive column drawer: each texture sample covers 3 rows, combined with the screen
    ///   through the current subtract8 table (cursubtract8table).
    /// </summary>
    class procedure R_DrawColumnSubtractLow; static;
    /// <summary>
    ///   Medium detail 8 bit subtractive column drawer: one row per sample, the screen pixel is looked up with the
    ///   texture color in cursubtract8table, which darkens the background. Reads the dc_ registers and writes the
    ///   foreground screen.
    /// </summary>
    class procedure R_DrawColumnSubtractMedium; static;
    /// <summary>
    ///   32 bit subtractive column drawer: subtracts, channel by channel and not below 0, the texture color (scaled
    ///   by dc_alpha when below FRACUNIT) from the pixel of the 32 bit screen.
    /// </summary>
    class procedure R_DrawColumnSubtractHi; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  r_column,
  r_draw,
  r_trans8,
  r_main;

//==============================================================================
//
// R_DrawColumnSubtractLowest
//
//==============================================================================
class procedure TRendererSubtractiveDrawers.R_DrawColumnSubtractLowest;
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
    LBuf.byte1 := TRendererTrans8.cursubtract8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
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
    LBuf.byte1 := TRendererTrans8.cursubtract8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    LBuf.byte2 := LBuf.byte1;
    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractLow
//
//==============================================================================
class procedure TRendererSubtractiveDrawers.R_DrawColumnSubtractLow;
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
    LBdest := TRendererTrans8.cursubtract8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];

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
    LDest^ := TRendererTrans8.cursubtract8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);

    inc(LFrac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractMedium
//
//==============================================================================
class procedure TRendererSubtractiveDrawers.R_DrawColumnSubtractMedium;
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
  while LFrac < LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererTrans8.cursubtract8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererTrans8.cursubtract8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererTrans8.cursubtract8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnSubtractHi
//
//==============================================================================
class procedure TRendererSubtractiveDrawers.R_DrawColumnSubtractHi;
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

  LSubfactor := TRendererColumnDrawers.dc_alpha;

  LFraclimit := LFrac + LFracstep * LCount;
  while LFrac < LFraclimit do
  begin
    LC1 := LDestl^;
    LC2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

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

end.

