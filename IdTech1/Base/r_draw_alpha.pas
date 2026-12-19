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

unit r_draw_alpha;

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
  count: integer;
  i: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
  buf: twobytes_t;
begin
  if odd(TRendererColumnDrawers.dc_x) then
    exit;

  count := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH;

  for i := 0 to count - 1 do
  begin
    buf.byte1 := TRendererTrans8.curtrans8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    buf.byte2 := buf.byte1;

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) mod 3;
  for i := 0 to count do
  begin
    buf.byte1 := TRendererTrans8.curtrans8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    buf.byte2 := buf.byte1;
    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAlphaLow
//
//==============================================================================
class procedure TRendererAlphaDrawers.R_DrawColumnAlphaLow;
var
  count: integer;
  i: integer;
  dest: PByte;
  bdest: byte;
  frac: fixed_t;
  fracstep: fixed_t;
  swidth: integer;
begin
  count := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) div 3;

  if count < 0 then
    exit;

  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  fracstep := 3 * TRendererColumnDrawers.dc_iscale;
  swidth := TGameDefState.SCREENWIDTH;

  for i := 0 to count - 1 do
  begin
    bdest := TRendererTrans8.curtrans8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];

    dest^ := bdest;
    inc(dest, swidth);

    dest^ := bdest;
    inc(dest, swidth);

    dest^ := bdest;
    inc(dest, swidth);

    inc(frac, fracstep);
  end;

  count := (TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl) mod 3;
  for i := 0 to count do
  begin
    dest^ := TRendererTrans8.curtrans8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);

    inc(frac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAlphaMedium
//
//==============================================================================
class procedure TRendererAlphaDrawers.R_DrawColumnAlphaMedium;
var
  count: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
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
  swidth := TGameDefState.SCREENWIDTH;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := TRendererTrans8.curtrans8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];

    inc(dest, swidth);
    inc(frac, fracstep);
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
  count: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
begin
  if Odd(TRendererColumnDrawers.dc_yh) then
    inc(TRendererColumnDrawers.dc_yh);
  if Odd(TRendererColumnDrawers.dc_yl) then
    dec(TRendererColumnDrawers.dc_yl);

  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length, column does not exceed a pixel.
  if count <= 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  if Odd(TRendererColumnDrawers.dc_yl + TRendererColumnDrawers.dc_x) then
    inc(dest, TGameDefState.SCREENWIDTH);

  // Determine scaling,
  //  which is the only mapping to be done.
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  fraclimit := frac + count * TRendererColumnDrawers.dc_iscale;
  fracstep := 2 * TRendererColumnDrawers.dc_iscale;
  swidth := 2 * TGameDefState.SCREENWIDTH;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac < fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAlphaHi
//
//==============================================================================
class procedure TRendererAlphaDrawers.R_DrawColumnAlphaHi;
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
  c1, c2, r, g, b: Cardinal;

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
  swidth := TGameDefState.SCREENWIDTH32PITCH;
  cfrac2 := TRendererColumnDrawers.dc_alpha;
  factor1 := FRACUNIT - 1 - cfrac2;

  fraclimit := frac + fracstep * count;
  while frac < fraclimit do
  begin
    c1 := destl^;
    c2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

    // Color averaging
    r1 := c1;
    g1 := c1 shr 8;
    b1 := c1 shr 16;
    r2 := c2;
    g2 := c2 shr 8;
    b2 := c2 shr 16;

    r := ((r2 * cfrac2) + (r1 * factor1)) shr FRACBITS;
    g := ((g2 * cfrac2) + (g1 * factor1)) shr FRACBITS;
    b := ((b2 * cfrac2) + (b1 * factor1)) and $FF0000;

    destl^ := r + g shl 8 + b;

    destl := PLongWord(NativeInt(destl) + swidth);
    inc(frac, fracstep);
  end;
end;

end.

