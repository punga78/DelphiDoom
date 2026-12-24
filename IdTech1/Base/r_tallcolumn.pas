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

unit r_tallcolumn;

{$I Doom32.inc}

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
    LBuf.byte1 := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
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
    LBuf.byte1 := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    LBuf.byte2 := LBuf.byte1;
    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawTallColumnLow
//
//==============================================================================
class procedure TRendererTallColumnDrawers.R_DrawTallColumnLow;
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
    LBdest := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];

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
    LDest^ := TRendererColumnDrawers.dc_colormap[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);

    inc(LFrac, TRendererColumnDrawers.dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawTallColumnMedium
//
//==============================================================================
class procedure TRendererTallColumnDrawers.R_DrawTallColumnMedium;
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LFraclimit2: fixed_t;
  LSwidth: integer;
  LDc_local: PByteArray;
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
  LFraclimit2 := LFrac + (LCount - 16) * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH;
  LDc_local := TRendererColumnDrawers.dc_source;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit2 do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;

  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := TRendererColumnDrawers.dc_colormap[LDc_local[(Cardinal(LFrac) shr FRACBITS) mod dc_height]];

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawTallColumnHi
//
//==============================================================================
class procedure TRendererTallColumnDrawers.R_DrawTallColumnHi;
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LFraclimit2: fixed_t;
  LSpot: integer;
  LSwidth: integer;

  LR1, LG1, LB1: byte;
  LC: Cardinal;
  LFactor: integer;
  LLightSpot: integer;
  LLightDest: Cardinal;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LMod_height: Cardinal;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  if TRendererColumnDrawers.dc_texturefactorbits > 0 then
  begin
    LFracstep := LFracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LFrac := LFrac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LMod_height := dc_height * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  end
  else
    LMod_height := dc_height;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;
  if LFracstep > 2 * FRACUNIT div 5 then
  begin
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);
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
    LLightSpot := MININT;
    LLightDest := 0;
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);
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
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LCfrac2: fixed_t;
  LSpot: integer;
  LSwidth: integer;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC, LC1, LC2, LR, LG, LB: Cardinal;
  LFactor1: fixed_t;
  LFactor2: fixed_t;
  LFactor: integer;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LMod_height: Cardinal;
begin

  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  if TRendererColumnDrawers.dc_texturefactorbits > 0 then
  begin
    LFracstep := LFracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LFrac := LFrac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LMod_height := dc_height * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  end
  else
    LMod_height := dc_height;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;
  if LFactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBf_r, LBf_g, LBf_b, TRendererColumnDrawers.dc_fog);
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
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSpot: integer;
  LSwidth: integer;

  LR1, LG1, LB1: byte;
  LC, LC1, LR, LG, LB: Cardinal;
  LFactor: integer;
  LLightSpot: integer;
  LLightDest: Cardinal;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LMod_height: Cardinal;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  if TRendererColumnDrawers.dc_texturefactorbits > 0 then
  begin
    LFracstep := LFracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LFrac := LFrac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LMod_height := dc_height * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  end
  else
    LMod_height := dc_height;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;
  if LFracstep > 2 * FRACUNIT div 5 then
  begin
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetFogPrecalc32Tables(LFactor, LBf_r, LBf_g, LBf_b);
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
    LLightSpot := MININT;
    LLightDest := 0;
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetFogPrecalc32Tables(LFactor, LBf_r, LBf_g, LBf_b);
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
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LCfrac2: fixed_t;
  LSpot: integer;
  LSwidth: integer;

// For inline color averaging
  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC, LC1, LC2, LR, LG, LB: Cardinal;
  LFactor1: fixed_t;
  LFactor2: fixed_t;
  LFactor: integer;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LMod_height: Cardinal;
begin

  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  if TRendererColumnDrawers.dc_texturefactorbits > 0 then
  begin
    LFracstep := LFracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LFrac := LFrac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LMod_height := dc_height * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  end
  else
    LMod_height := dc_height;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;
  if LFactor >= 0 then
  begin
    TRendererPrecalc.R_GetFogPrecalc32Tables(LFactor, LBf_r, LBf_g, LBf_b);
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
