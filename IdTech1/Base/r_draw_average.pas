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

unit r_draw_average;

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
    buf.byte1 := TRendererTrans8.averagetrans8table[(dest^ shl 8) + TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];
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
    buf.byte1 := TRendererTrans8.averagetrans8table[(dest^ shl 8) + TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];
    buf.byte2 := buf.byte1;
    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageLow
//
//==============================================================================
class procedure TRendererAverageDrawers.R_DrawColumnAverageLow;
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
    bdest := TRendererTrans8.averagetrans8table[(dest^ shl 8) + TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];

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
    dest^ := TRendererTrans8.averagetrans8table[(dest^ shl 8) + TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];
    inc(dest, swidth);

    inc(frac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageMedium
//
//==============================================================================
class procedure TRendererAverageDrawers.R_DrawColumnAverageMedium;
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
    dest^ := TRendererTrans8.averagetrans8table[(dest^ shl 8) + TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];

    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnAverageHi
//
//==============================================================================
class procedure TRendererAverageDrawers.R_DrawColumnAverageHi;
var
  count: integer;
  i: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  lspot: integer;
  spot: integer;
  swidth: integer;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  c3, c4, r, g, b: Cardinal;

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
  if fracstep > FRACUNIT * 3 div 4 then
  begin
    {$I R_DrawColumnAverageHi1.inc}
  end
  else
  begin
    lspot := MAXINT;
    c3 := 0;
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
  count: integer;
  destl: PLongWord;
  c1: Cardinal;
  c2: Cardinal;
  c3: Cardinal;
  c4: Cardinal;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  cfrac2: fixed_t;
  spot: integer;
  spot2: integer;
  lspot: integer;
  swidth: integer;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  r, g, b: Cardinal;
  factor1: fixed_t;

begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  lspot := MAXINT;
  c1 := 0;
  c2 := 0;

  swidth := TGameDefState.SCREENWIDTH32PITCH;
  {$I R_DrawColumnAverageUltra.inc}
end;

end.

