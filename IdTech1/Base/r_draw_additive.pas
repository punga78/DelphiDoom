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

unit r_draw_additive;

interface

//==============================================================================
// R_DrawColumnAddLowest
//
// Alpha column drawers (transparency effects)
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddLow
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddMedium
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddHi
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnAddHi_SmallStep
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererAdditiveDrawers = class sealed
  public
    /// <summary>
    ///   Draws an additive (translucent glow) column in the 8 bit screen at lowest detail: skips odd dc_x, steps the
    ///   texture three rows at a time, adds the colormapped source to the screen with curadd8table and writes each
    ///   result as two pixels wide and three rows high.
    /// </summary>
    class procedure R_DrawColumnAddLowest; static;
    /// <summary>
    ///   Draws an additive column in the 8 bit screen at low detail: steps the texture three rows at a time, adds the
    ///   lit source color to the screen pixel with curadd8table and writes the result to three consecutive rows.
    /// </summary>
    class procedure R_DrawColumnAddLow; static;
    /// <summary>
    ///   Draws an additive column in the 8 bit screen at full vertical detail, from dc_yl to dc_yh at dc_x: each
    ///   screen pixel becomes curadd8table of itself and the lit source color (dc_colormap, dc_source).
    /// </summary>
    class procedure R_DrawColumnAddMedium; static;
    /// <summary>
    ///   Draws an additive column in the 32 bit screen, from dc_yl to dc_yh at dc_x: the source color lit by
    ///   dc_colormap32 is added to the screen pixel, with the strength given by dc_alpha, clamping each channel.
    /// </summary>
    class procedure R_DrawColumnAddHi; static;
    /// <summary>
    ///   Variant of R_DrawColumnAddHi for columns whose texture step is small, where one source texel covers several
    ///   screen rows: it reads the source texels in sequence and lights each one once, then adds it to the 32 bit
    ///   screen with dc_alpha.
    /// </summary>
    class procedure R_DrawColumnAddHi_SmallStep; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  r_column,
  r_draw,
  r_precalc,
  r_trans8,
  r_main;

//==============================================================================
//
// R_DrawColumnAddLowest
//
//==============================================================================
class procedure TRendererAdditiveDrawers.R_DrawColumnAddLowest;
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
    buf.byte1 := TRendererTrans8.curadd8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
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
    buf.byte1 := TRendererTrans8.curadd8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    buf.byte2 := buf.byte1;
    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddLow
//
//==============================================================================
class procedure TRendererAdditiveDrawers.R_DrawColumnAddLow;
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
    bdest := TRendererTrans8.curadd8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];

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
    dest^ := TRendererTrans8.curadd8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);

    inc(frac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddMedium
//
//==============================================================================
class procedure TRendererAdditiveDrawers.R_DrawColumnAddMedium;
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
  while frac < fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := TRendererTrans8.curadd8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererTrans8.curadd8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);
    inc(frac, fracstep);
  end;
  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := TRendererTrans8.curadd8table[dest^ + (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]] shl 8)];
    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAddHi
//
//==============================================================================
class procedure TRendererAdditiveDrawers.R_DrawColumnAddHi;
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

  addfactor := TRendererColumnDrawers.dc_alpha;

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

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererAdditiveDrawersData = class sealed
  public
    class var
      addbuf32: array[0..255] of Cardinal;
  end;

//==============================================================================
//
// R_DrawColumnAddHi_SmallStep
//
//==============================================================================
class procedure TRendererAdditiveDrawers.R_DrawColumnAddHi_SmallStep;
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

  addfactor := TRendererColumnDrawers.dc_alpha;

  fraclimit := frac + fracstep * count;

  if (frac >= 0) and (fraclimit < 256 * FRACUNIT) then
  begin
    pl := @TRendererAdditiveDrawersData.addbuf32[Cardinal(frac) shr FRACBITS];
    pl2 := @TRendererAdditiveDrawersData.addbuf32[Cardinal(fraclimit) shr FRACBITS + 1];
    pb := @TRendererColumnDrawers.dc_source[Cardinal(frac) shr FRACBITS];
    if addfactor < FRACUNIT then
    begin
      while pl <> pl2 do
      begin
        pl^ := TRendererColumnDrawers.dc_colormap32[pb^];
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
        pl^ := TRendererColumnDrawers.dc_colormap32[pb^];
        Inc(pl);
        Inc(pb);
      end;
    end;
    while frac < fraclimit do
    begin
      pl := @TRendererAdditiveDrawersData.addbuf32[Cardinal(frac) shr FRACBITS];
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
    c2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];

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

end.
