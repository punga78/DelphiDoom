//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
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

unit r_col_fz;

interface

//==============================================================================
//
// R_DrawFuzzColumn1
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn2
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumnTL
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn1Hi
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn2Hi
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumnHiTL
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn1Hi32
//
//==============================================================================

//==============================================================================
//
// R_DrawFuzzColumn2Hi32
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererColFzDrawers = class sealed
  public
    /// <summary>
    ///   8-bit translucent column drawer: blends the lit textured pixel into the destination through the translucency
    ///   table, destination index in the high byte.
    /// </summary>
    class procedure R_DrawFuzzColumn1; static;
    /// <summary>
    ///   8-bit translucent column drawer: blends like the first variant but with the lit texel and destination indices
    ///   swapped in the translucency table.
    /// </summary>
    class procedure R_DrawFuzzColumn2; static;
    /// <summary>
    ///   8-bit translucent column drawer that also applies the sprite color translation table before blending.
    /// </summary>
    class procedure R_DrawFuzzColumnTL; static;
    /// <summary>
    ///   32-bit translucent column drawer blending the lit texel at a quarter weight over the destination.
    /// </summary>
    class procedure R_DrawFuzzColumn1Hi; static;
    /// <summary>
    ///   32-bit translucent column drawer blending the lit texel at a three-quarter weight over the destination.
    /// </summary>
    class procedure R_DrawFuzzColumn2Hi; static;
    /// <summary>
    ///   32-bit translucent column drawer that applies the color translation table and blends the texel at a
    ///   three-quarter weight.
    /// </summary>
    class procedure R_DrawFuzzColumnHiTL; static;
    /// <summary>
    ///   32-bit translucent column drawer with light level and texture factor support, texel at quarter weight (ONE
    ///   variant of the shared include).
    /// </summary>
    class procedure R_DrawFuzzColumn1Hi32; static;
    /// <summary>
    ///   32-bit translucent column drawer with light level and texture factor support, texel at three-quarter weight
    ///   (non-ONE variant of the shared include).
    /// </summary>
    class procedure R_DrawFuzzColumn2Hi32; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  r_draw,
  r_main,
  r_column,
  r_precalc;

//==============================================================================
// R_DrawFuzzColumn1
//
// Framebuffer postprocessing.
// Creates a fuzzy image by copying pixels
//  from adjacent ones to left and right.
// Used with an all black colormap, this
//  could create the SHADOW effect,
//  i.e. spectres and invisible players.
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn1; // DrawTLColumn
var
  count: integer;
  i: integer;
  dest: PByteArray;
  frac, fracstep: fixed_t;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if count < 0 then
    exit;

  // Does not work with blocky mode.
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  for i := 0 to count do
  begin
    dest[0] := TRendererDraw.xlatab[(dest[0] shl 8) +
      TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(frac shr FRACBITS) and 127]]];

    dest := @dest[TGameDefState.SCREENWIDTH];
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn2
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn2; // DrawMVisTLColumn
var
  count: integer;
  i: integer;
  dest: PByteArray;
  frac, fracstep: fixed_t;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if count < 0 then
    exit;

  // Does not work with blocky mode.
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  for i := 0 to count do
  begin
    dest[0] := TRendererDraw.xlatab[dest[0] +
      (TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(frac shr FRACBITS) and 127]] shl 8)];

    dest := @dest[TGameDefState.SCREENWIDTH];
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumnTL
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumnTL;
var
  count: integer;
  i: integer;
  dest: PByteArray;
  frac, fracstep: fixed_t;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  // Zero length.
  if count < 0 then
    exit;

  // Does not work with blocky mode.
  dest := @((TRendererDraw.ylookup[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);
  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  for i := 0 to count do
  begin
    dest[0] := TRendererDraw.xlatab[(dest[0] shl 8) +
      TRendererColumnDrawers.dc_colormap[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(frac shr FRACBITS) and 127]]]];

    dest := @dest[TGameDefState.SCREENWIDTH];
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawFuzzColumn1Hi
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn1Hi;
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
  cfrac2 := FRACUNIT div 4;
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

//==============================================================================
//
// R_DrawFuzzColumn2Hi
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn2Hi;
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
  cfrac2 := 3 * (FRACUNIT div 4);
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

//==============================================================================
//
// R_DrawFuzzColumnHiTL
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumnHiTL;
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
  cfrac2 := 3 * (FRACUNIT div 4);
  factor1 := FRACUNIT - 1 - cfrac2;

  fraclimit := frac + fracstep * count;
  while frac < fraclimit do
  begin
    c1 := destl^;
    c2 := TRendererColumnDrawers.dc_colormap32[TRendererDraw.dc_translation[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]]];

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

//==============================================================================
//
// R_DrawFuzzColumn1Hi32
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn1Hi32;
{$DEFINE ONE}
{$I R_DrawFuzzColumnHi32.inc}

//==============================================================================
//
// R_DrawFuzzColumn2Hi32
//
//==============================================================================
class procedure TRendererColFzDrawers.R_DrawFuzzColumn2Hi32;
{$UNDEF ONE}
{$I R_DrawFuzzColumnHi32.inc}

end.
