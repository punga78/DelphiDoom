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

unit r_draw_alpha;

{$I Doom32.inc}

interface

//
// Alpha column drawers (transparency effects)
//

//==============================================================================
//
// R_DrawColumnAlphaLowest
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAlphaLow
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAlphaMedium
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAlphaMediumDiher
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAlphaHi
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererAlphaDrawers = class sealed
  public
    /// <summary>
    ///   Lowest detail 8 bit translucent column drawer. Draws only even columns, 2 pixels wide and 3 rows per texture
    ///   sample, blending each pixel with the screen through the current trans8 table. Reads the dc_ registers of the
    ///   column drawer.
    /// </summary>
    class procedure R_DrawColumnAlphaLowest; static;
    /// <summary>
    ///   Low detail 8 bit translucent column drawer: each texture sample covers 3 rows, blended with the screen
    ///   through the current trans8 table (curtrans8table). Reads the dc_ registers (dc_x, dc_yl, dc_yh, dc_iscale,
    ///   dc_texturemid, dc_source, dc_colormap).
    /// </summary>
    class procedure R_DrawColumnAlphaLow; static;
    /// <summary>
    ///   Medium detail 8 bit translucent column drawer: one screen row per sample, each pixel blended with the
    ///   existing screen pixel through the current trans8 table. Reads the dc_ registers of the column drawer and
    ///   writes the foreground screen.
    /// </summary>
    class procedure R_DrawColumnAlphaMedium; static;
    /// <summary>
    ///   8 bit translucency done by dithering regardless of dc_alpha: draws only every other pixel (a checkerboard
    ///   from the parity of dc_x and dc_yl) without blending. The dc_yl and dc_yh values are made even first, which
    ///   modifies them.
    /// </summary>
    class procedure R_DrawColumnAlphaMediumDiher; static;
    /// <summary>
    ///   32 bit translucent column drawer: blends each texture color of dc_colormap32 with the destination pixel of
    ///   the 32 bit screen by the factor dc_alpha, channel by channel, writing every row of the column.
    /// </summary>
    class procedure R_DrawColumnAlphaHi; static;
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
// R_DrawColumnAlphaLowest
//
//==============================================================================
class procedure TRendererAlphaDrawers.R_DrawColumnAlphaLowest;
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
    LBuf.byte1 := TRendererTrans8.curtrans8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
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
    LBuf.byte1 := TRendererTrans8.curtrans8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    LBuf.byte2 := LBuf.byte1;
    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAlphaLow
//
//==============================================================================
class procedure TRendererAlphaDrawers.R_DrawColumnAlphaLow;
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
    LBdest := TRendererTrans8.curtrans8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];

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
    LDest^ := TRendererTrans8.curtrans8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];
    inc(LDest, LSwidth);

    inc(LFrac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAlphaMedium
//
//==============================================================================
class procedure TRendererAlphaDrawers.R_DrawColumnAlphaMedium;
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
    LDest^ := TRendererTrans8.curtrans8table[LDest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]] shl 8)];

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
// R_DrawColumnAlphaMediumDiher
//
// 8 bit mode diher drawing, regardless of dc_alpha value
//
//==============================================================================
class procedure TRendererAlphaDrawers.R_DrawColumnAlphaMediumDiher;
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;
begin
  if Odd(TRendererColumnDrawers.dc_yh) then
    inc(TRendererColumnDrawers.dc_yh);
  if Odd(TRendererColumnDrawers.dc_yl) then
    dec(TRendererColumnDrawers.dc_yl);

  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount <= 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  if Odd(TRendererColumnDrawers.dc_yl + TRendererColumnDrawers.dc_x) then
    inc(LDest, TGameDefState.SCREENWIDTH);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  LFraclimit := LFrac + LCount * TRendererColumnDrawers.dc_iscale;
  LFracstep := 2 * TRendererColumnDrawers.dc_iscale;
  LSwidth := 2 * TGameDefState.SCREENWIDTH;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac < LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAlphaHi
//
//==============================================================================
class procedure TRendererAlphaDrawers.R_DrawColumnAlphaHi;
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
  LCfrac2 := TRendererColumnDrawers.dc_alpha;
  LFactor1 := FRACUNIT - 1 - LCfrac2;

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

    LR := ((LR2 * LCfrac2) + (LR1 * LFactor1)) shr FRACBITS;
    LG := ((LG2 * LCfrac2) + (LG1 * LFactor1)) shr FRACBITS;
    LB := ((LB2 * LCfrac2) + (LB1 * LFactor1)) and $FF0000;

    LDestl^ := LR + LG shl 8 + LB;

    LDestl := PLongWord(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

end.

