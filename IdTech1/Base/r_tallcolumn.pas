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

unit r_tallcolumn;

interface

uses
  d_delphi,
  m_fixed,
  r_main;

//==============================================================================
// R_DrawTallColumnLowest
//
// Column drawers
//
//==============================================================================

//==============================================================================
//
// R_DrawTallColumnLow
//
//==============================================================================

//==============================================================================
//
// R_DrawTallColumnMedium
//
//==============================================================================

//==============================================================================
//
// R_DrawTallColumnHi
//
//==============================================================================

//==============================================================================
//
// R_DrawTallColumnUltra
//
//==============================================================================
{$IFDEF HEXEN}

//==============================================================================
//
// R_DrawTallColumnHi_Fog
//
//==============================================================================

//==============================================================================
//
// R_DrawTallColumnUltra_Fog
//
//==============================================================================
{$ENDIF}

//==============================================================================
//
// R_DrawTallColumnBase32
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererTallColumnDrawers = class sealed
  public
    class var
      //
      // R_DrawTallColumn
      // Source is the top of the column to scale.
      //
      dc_height: Cardinal;
  public
    /// <summary>
    ///   Column drawer for lowest detail for textures taller than 128 pixels: like the standard one but the texture
    ///   row is taken modulo dc_height instead of a 7 bit mask. Draws the 8 bit buffer, two pixels wide, three rows
    ///   per lookup.
    /// </summary>
    class procedure R_DrawTallColumnLowest; static;
    /// <summary>
    ///   Low detail 8 bit column drawer for tall textures: the texel row wraps with dc_height, one lookup for three
    ///   screen rows.
    /// </summary>
    class procedure R_DrawTallColumnLow; static;
    /// <summary>
    ///   Standard 8 bit column drawer for tall textures: maps each row through dc_colormap with the row of dc_source
    ///   taken modulo dc_height, writing the 8 bit screen buffer.
    /// </summary>
    class procedure R_DrawTallColumnMedium; static;
    /// <summary>
    ///   True color (32 bit) column drawer for textures taller than 128 pixels at high detail; the texture row wraps
    ///   with dc_height and the pixel is lit with the 32 bit light tables.
    /// </summary>
    class procedure R_DrawTallColumnHi; static;
    /// <summary>
    ///   True color column drawer for tall textures at ultra detail, with linear filtering between texels; the row
    ///   wraps with dc_height.
    /// </summary>
    class procedure R_DrawTallColumnUltra; static;
{$IFDEF HEXEN}
    /// <summary>
    ///   Hexen only: the high detail true color tall column drawer that also applies the fog of fog sectors (dc_fog)
    ///   when blending the lit pixel.
    /// </summary>
    class procedure R_DrawTallColumnHi_Fog; static;
    /// <summary>
    ///   Hexen only: the ultra detail tall column drawer with linear filtering that also applies the fog of fog
    ///   sectors.
    /// </summary>
    class procedure R_DrawTallColumnUltra_Fog; static;
{$ENDIF}
  end;

implementation

uses
  doomdef,
  doomtype,
  r_precalc,
  r_column,
  r_draw;

//==============================================================================
//
// R_DrawTallColumnLowest
//
//==============================================================================
class procedure TRendererTallColumnDrawers.R_DrawTallColumnLowest;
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
    buf.byte1 := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) mod dc_height]];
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
    buf.byte1 := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    buf.byte2 := buf.byte1;
    PWord(dest)^ := Word(buf);
    inc(dest, swidth);

    inc(frac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawTallColumnLow
//
//==============================================================================
class procedure TRendererTallColumnDrawers.R_DrawTallColumnLow;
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
    bdest := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) mod dc_height]];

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
    dest^ := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);

    inc(frac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawTallColumnMedium
//
//==============================================================================
class procedure TRendererTallColumnDrawers.R_DrawTallColumnMedium;
var
  count: integer;
  dest: PByte;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  fraclimit2: fixed_t;
  swidth: integer;
  dc_local: PByteArray;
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
  fraclimit2 := frac + (count - 16) * fracstep;
  swidth := TGameDefState.SCREENWIDTH;
  dc_local := TRendererColumnDrawers.dc_source;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while frac <= fraclimit2 do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);

    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];
    inc(dest, swidth);
    inc(frac, fracstep);
  end;

  while frac <= fraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    dest^ := TRendererColumnDrawers.dc_colormap[dc_local[(Cardinal(frac) shr FRACBITS) mod dc_height]];

    inc(dest, swidth);
    inc(frac, fracstep);
  end;
end;

//==============================================================================
//
// R_DrawTallColumnHi
//
//==============================================================================
class procedure TRendererTallColumnDrawers.R_DrawTallColumnHi;
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  fraclimit2: fixed_t;
  spot: integer;
  swidth: integer;

  r1, g1, b1: byte;
  c: Cardinal;
  lfactor: integer;
  lspot: integer;
  ldest: Cardinal;
  bf_r: PIntegerArray;
  bf_g: PIntegerArray;
  bf_b: PIntegerArray;
  mod_height: Cardinal;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  if TRendererColumnDrawers.dc_texturefactorbits > 0 then
  begin
    fracstep := fracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    frac := frac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    mod_height := dc_height * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  end
  else
    mod_height := dc_height;

  swidth := TGameDefState.SCREENWIDTH32PITCH;
  lfactor := TRendererColumnDrawers.dc_lightlevel;
  if fracstep > 2 * FRACUNIT div 5 then
  begin
    if lfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, TRendererColumnDrawers.dc_fog);
      {$UNDEF INVERSECOLORMAPS}
      {$UNDEF FOG}
      {$UNDEF MASKEDCOLUMN}
      {$UNDEF SMALLSTEPOPTIMIZER}
      {$I R_DrawTallColumnHi.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$UNDEF FOG}
      {$UNDEF MASKEDCOLUMN}
      {$UNDEF SMALLSTEPOPTIMIZER}
      {$I R_DrawTallColumnHi.inc}
    end;
  end
  else
  begin
    lspot := MININT;
    ldest := 0;
    if lfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, TRendererColumnDrawers.dc_fog);
      {$UNDEF INVERSECOLORMAPS}
      {$UNDEF FOG}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE SMALLSTEPOPTIMIZER}
      {$I R_DrawTallColumnHi.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$UNDEF FOG}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE SMALLSTEPOPTIMIZER}
      {$I R_DrawTallColumnHi.inc}
    end;
  end;
end;

//==============================================================================
//
// R_DrawTallColumnUltra
//
//==============================================================================
class procedure TRendererTallColumnDrawers.R_DrawTallColumnUltra;
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  cfrac2: fixed_t;
  spot: integer;
  swidth: integer;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  c, c1, c2, r, g, b: Cardinal;
  factor1: fixed_t;
  factor2: fixed_t;
  lfactor: integer;
  bf_r: PIntegerArray;
  bf_g: PIntegerArray;
  bf_b: PIntegerArray;
  mod_height: Cardinal;
begin

  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  if TRendererColumnDrawers.dc_texturefactorbits > 0 then
  begin
    fracstep := fracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    frac := frac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    mod_height := dc_height * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  end
  else
    mod_height := dc_height;

  swidth := TGameDefState.SCREENWIDTH32PITCH;
  lfactor := TRendererColumnDrawers.dc_lightlevel;
  if lfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, TRendererColumnDrawers.dc_fog);
    {$UNDEF INVERSECOLORMAPS}
    {$UNDEF FOG}
    {$UNDEF MASKEDCOLUMN}
    {$I R_DrawTallColumnUltra.inc}
  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$UNDEF FOG}
    {$UNDEF MASKEDCOLUMN}
    {$I R_DrawTallColumnUltra.inc}
  end;
end;

{$IFDEF HEXEN}

//==============================================================================
//
// R_DrawTallColumnHi_Fog
//
//==============================================================================
class procedure TRendererTallColumnDrawers.R_DrawTallColumnHi_Fog;
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  spot: integer;
  swidth: integer;

  r1, g1, b1: byte;
  c, c1, r, g, b: Cardinal;
  lfactor: integer;
  lspot: integer;
  ldest: Cardinal;
  bf_r: PIntegerArray;
  bf_g: PIntegerArray;
  bf_b: PIntegerArray;
  mod_height: Cardinal;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  if TRendererColumnDrawers.dc_texturefactorbits > 0 then
  begin
    fracstep := fracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    frac := frac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    mod_height := dc_height * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  end
  else
    mod_height := dc_height;

  swidth := TGameDefState.SCREENWIDTH32PITCH;
  lfactor := TRendererColumnDrawers.dc_lightlevel;
  if fracstep > 2 * FRACUNIT div 5 then
  begin
    if lfactor >= 0 then
    begin
      TRendererPrecalc.R_GetFogPrecalc32Tables(lfactor, bf_r, bf_g, bf_b);
      {$UNDEF INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE FOG}
      {$UNDEF SMALLSTEPOPTIMIZER}
      {$I R_DrawTallColumnHi.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE FOG}
      {$UNDEF SMALLSTEPOPTIMIZER}
      {$I R_DrawTallColumnHi.inc}
    end;
  end
  else
  begin
    lspot := MININT;
    ldest := 0;
    if lfactor >= 0 then
    begin
      TRendererPrecalc.R_GetFogPrecalc32Tables(lfactor, bf_r, bf_g, bf_b);
      {$UNDEF INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE FOG}
      {$DEFINE SMALLSTEPOPTIMIZER}
      {$I R_DrawTallColumnHi.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE FOG}
      {$DEFINE SMALLSTEPOPTIMIZER}
      {$I R_DrawTallColumnHi.inc}
    end;
  end;
end;

//==============================================================================
//
// R_DrawTallColumnUltra_Fog
//
//==============================================================================
class procedure TRendererTallColumnDrawers.R_DrawTallColumnUltra_Fog;
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  cfrac2: fixed_t;
  spot: integer;
  swidth: integer;

// For inline color averaging
  r1, g1, b1: byte;
  r2, g2, b2: byte;
  c, c1, c2, r, g, b: Cardinal;
  factor1: fixed_t;
  factor2: fixed_t;
  lfactor: integer;
  bf_r: PIntegerArray;
  bf_g: PIntegerArray;
  bf_b: PIntegerArray;
  mod_height: Cardinal;
begin

  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  if TRendererColumnDrawers.dc_texturefactorbits > 0 then
  begin
    fracstep := fracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    frac := frac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    mod_height := dc_height * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  end
  else
    mod_height := dc_height;

  swidth := TGameDefState.SCREENWIDTH32PITCH;
  lfactor := TRendererColumnDrawers.dc_lightlevel;
  if lfactor >= 0 then
  begin
    TRendererPrecalc.R_GetFogPrecalc32Tables(lfactor, bf_r, bf_g, bf_b);
    {$UNDEF INVERSECOLORMAPS}
    {$UNDEF MASKEDCOLUMN}
    {$DEFINE FOG}
    {$I R_DrawTallColumnUltra.inc}
  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$UNDEF MASKEDCOLUMN}
    {$DEFINE FOG}
    {$I R_DrawTallColumnUltra.inc}
  end;
end;
{$ENDIF}

end.
