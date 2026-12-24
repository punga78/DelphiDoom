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

unit r_column;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  r_main;

//==============================================================================
//
// R_DrawColumnBase32
//
//==============================================================================

const
  MAXTEXTUREFACTORBITS = 3; // JVAL: Allow hi resolution textures x 8

type
  /// <summary>
  ///   The column drawers that read the registers dc_* (the old R_DrawColumnLowest, R_DrawColumnLow, R_DrawColumnMedium,
  ///   R_DrawColumnHi and R_DrawColumnUltra): static methods with the text of the old procedures. They stay in this unit
  ///   because a routine in another unit than the registers it reads is compiled worse (the compiler does not keep the
  ///   registers in its registers: Tools\Verifica\247)
  /// </summary>
  TRendererColumnDrawers = class sealed
  public
    class var
      // issue #277: first, where the unit variable was (same address)
      // JVAL for hi resolution
      dc_source32: PLongWordArray;
      //
      // R_DrawColumn
      // Source is the top of the column to scale.
      //
      dc_colormap: PByteArray;
      dc_colormap32: PLongWordArray;
      dc_lightlevel: fixed_t;
      dc_llindex: integer;
      dc_fog: boolean;  // JVAL: Mars fog sectors
      dc_fog2: boolean;  // JVAL: Mars fog sectors
      dc_iscale: fixed_t;
      dc_texturemid: fixed_t;
      dc_x: integer;
      dc_yl: integer;
      dc_yh: integer;
      dc_mod: integer; // JVAL for hi resolution
      dc_texturemod: integer; // JVAL for external textures
      dc_texturefactorbits: integer; // JVAL for hi resolution
      dc_palcolor: Cardinal;
      dc_alpha: fixed_t;
      // first pixel in a column (possibly virtual)
      dc_source: PByteArray;
  public
    /// <summary>
    ///   Software renderer column drawer for the lowest detail level: draws a wall or sprite column in 8 bit, three
    ///   rows per texture lookup and two pixels wide, and skips odd columns. Reads dc_x, dc_yl, dc_yh, dc_source,
    ///   dc_colormap, dc_iscale and dc_texturemid and writes the 8 bit screen buffer directly.
    /// </summary>
    class procedure DrawLowest; static;
    /// <summary>
    ///   Software renderer column drawer for low detail: 8 bit column of dc_x from dc_yl to dc_yh, sampling the
    ///   texture once for every three screen rows. Uses dc_source, dc_colormap, dc_iscale and dc_texturemid and
    ///   writes the 8 bit screen buffer.
    /// </summary>
    class procedure DrawLow; static;
    /// <summary>
    ///   Standard 8 bit column drawer, the classic Doom R_DrawColumn: for each row from dc_yl to dc_yh it looks up
    ///   the texel in dc_source (128 row mask), maps it through dc_colormap and writes it to the 8 bit screen buffer,
    ///   with the loop unrolled.
    /// </summary>
    class procedure DrawMedium; static;
    /// <summary>
    ///   True color column drawer for high detail: draws the column into the 32 bit screen buffer using the light
    ///   tables of the current light level, the fog flag and the texture factor bits for hi resolution textures, with
    ///   variants for large and small texture steps. Inverse colormaps are handled when the light level is negative.
    /// </summary>
    class procedure DrawHi; static;
    /// <summary>
    ///   True color column drawer for ultra detail: like DrawHi but it blends the neighbouring texels (linear
    ///   filtering) before applying the light tables, writing the 32 bit screen buffer. Uses dc_texturefactorbits for
    ///   hi resolution textures and handles inverse colormaps.
    /// </summary>
    class procedure DrawUltra; static;
  end;
implementation

uses
  doomdef,
  doomtype,
  r_precalc,
  r_draw;

//==============================================================================
// R_DrawColumnLowest
//
// A column is a vertical slice/span from a wall texture that,
//  given the DOOM style restrictions on the view orientation,
//  will always have constant z depth.
// Thus a special case loop for very fast rendering can
//  be used. It has also been used with Wolfenstein 3D.
//
//==============================================================================
class procedure TRendererColumnDrawers.DrawLowest;
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
  LBuf: twobytes_t;
begin
  if odd(dc_x) then
    exit;

  LCount := (dc_yh - dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[dc_yl]^)[TRendererDraw.columnofs[dc_x]]);

  LFrac := dc_texturemid + (dc_yl - TRendererMain.centery) * dc_iscale;
  LFracstep := 3 * dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBuf.byte1 := dc_colormap[dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LBuf.byte2 := LBuf.byte1;

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (dc_yh - dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LBuf.byte1 := dc_colormap[dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    LBuf.byte2 := LBuf.byte1;
    PWord(LDest)^ := Word(LBuf);
    inc(LDest, LSwidth);

    inc(LFrac, dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnLow
//
//==============================================================================
class procedure TRendererColumnDrawers.DrawLow;
var
  LCount: integer;
  LI: integer;
  LDest: PByte;
  LBdest: byte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LSwidth: integer;
begin
  LCount := (dc_yh - dc_yl) div 3;

  if LCount < 0 then
    exit;

  LDest := @((TRendererDraw.ylookup[dc_yl]^)[TRendererDraw.columnofs[dc_x]]);

  LFrac := dc_texturemid + (dc_yl - TRendererMain.centery) * dc_iscale;
  LFracstep := 3 * dc_iscale;
  LSwidth := TGameDefState.SCREENWIDTH;

  for LI := 0 to LCount - 1 do
  begin
    LBdest := dc_colormap[dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    LDest^ := LBdest;
    inc(LDest, LSwidth);

    inc(LFrac, LFracstep);
  end;

  LCount := (dc_yh - dc_yl) mod 3;
  for LI := 0 to LCount do
  begin
    LDest^ := dc_colormap[dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);

    inc(LFrac, dc_iscale);
  end;
end;

//==============================================================================
//
// R_DrawColumnMedium
//
//==============================================================================
class procedure TRendererColumnDrawers.DrawMedium;
var
  LCount: integer;
  LDest: PByte;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LFraclimit2: fixed_t;
  LSwidth: integer;
  LDcLocal: PByteArray;
begin
  LCount := dc_yh - dc_yl;

  // Zero length, column does not exceed a pixel.
  if LCount < 0 then
    exit;

  // Framebuffer destination address.
  // Use ylookup LUT to avoid multiply with ScreenWidth.
  // Use columnofs LUT for subwindows?
  LDest := @((TRendererDraw.ylookup[dc_yl]^)[TRendererDraw.columnofs[dc_x]]);

  // Determine scaling,
  //  which is the only mapping to be done.
  LFracstep := dc_iscale;
  LFrac := dc_texturemid + (dc_yl - TRendererMain.centery) * LFracstep;
  LFraclimit := LFrac + LCount * LFracstep;
  LFraclimit2 := LFrac + (LCount - 16) * LFracstep;
  LSwidth := TGameDefState.SCREENWIDTH;
  LDcLocal := dc_source;

  // Inner loop that does the actual texture mapping,
  //  e.g. a DDA-lile scaling.
  // This is as fast as it gets.
  while LFrac <= LFraclimit2 do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];
    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;

  while LFrac <= LFraclimit do
  begin
  // Re-map color indices from wall texture column
  //  using a lighting/special effects LUT.
    LDest^ := dc_colormap[LDcLocal[(Cardinal(LFrac) shr FRACBITS) and 127]];

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);
  end;
end;

//==============================================================================
//
// R_DrawColumnHi
//
//==============================================================================
class procedure TRendererColumnDrawers.DrawHi;
var
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
{$IF DEFINED(DOOM)}
  LFraclimit2: fixed_t;
{$ELSEIF DEFINED(STRIFE)}
  LFraclimit2: fixed_t;
  LDestlimit: integer;
{$ENDIF}
  LSpot: integer;
  LSwidth: integer;

  LR1, LG1, LB1: byte;
  LC: Cardinal;
  LFactor: integer;
  LLightSpot: integer;
  LLightDest: Cardinal;
  LAndMask: integer;
  LBfR: PIntegerArray;
  LBfG: PIntegerArray;
  LBfB: PIntegerArray;
begin
  LCount := dc_yh - dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[dc_yl]^)[TRendererDraw.columnofs[dc_x]]);

  LFracstep := dc_iscale;
  LFrac := dc_texturemid + (dc_yl - TRendererMain.centery) * LFracstep;

  if dc_texturefactorbits > 0 then
  begin
    LFracstep := LFracstep * (1 shl dc_texturefactorbits);
    LFrac := LFrac * (1 shl dc_texturefactorbits);
    LAndMask := 128 * (1 shl dc_texturefactorbits) - 1;
  end
  else
    LAndMask := 127;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := dc_lightlevel;
  if LFracstep > 2 * FRACUNIT div 5 then
  begin
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBfR, LBfG, LBfB, dc_fog);
      {$UNDEF INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
{$IFDEF HEXEN}
      {$UNDEF FOG}
{$ENDIF}
      {$UNDEF SMALLSTEPOPTIMIZER}
      {$I R_DrawColumnHi.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
{$IFDEF HEXEN}
      {$UNDEF FOG}
{$ENDIF}
      {$UNDEF SMALLSTEPOPTIMIZER}
      {$I R_DrawColumnHi.inc}
    end;
  end
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  else
{$ELSE}
  else if LFracstep > FRACUNIT div 6 then
{$ENDIF}
  begin
    LLightSpot := MININT;
    LLightDest := 0;
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBfR, LBfG, LBfB, dc_fog);
      {$UNDEF INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
{$IFDEF HEXEN}
      {$UNDEF FOG}
{$ENDIF}
      {$DEFINE SMALLSTEPOPTIMIZER}
      {$I R_DrawColumnHi.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
{$IFDEF HEXEN}
      {$UNDEF FOG}
{$ENDIF}
      {$DEFINE SMALLSTEPOPTIMIZER}
      {$I R_DrawColumnHi.inc}
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
    end;
  end
  else
  begin
    LLightSpot := MININT;
    LLightDest := 0;
    LFraclimit := LFrac + LCount * LFracstep;
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBfR, LBfG, LBfB, dc_fog);
      {$UNDEF INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE SMALLSTEPOPTIMIZER}
      while LFrac <= LFraclimit do
      begin
      {$I R_DrawColumnHi_SmallStepLoop.inc}
      end;
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE SMALLSTEPOPTIMIZER}
      while LFrac <= LFraclimit do
      begin
      {$I R_DrawColumnHi_SmallStepLoop.inc}
      end;
{$ENDIF}
    end;
  end;
end;

//==============================================================================
//
// R_DrawColumnUltra
//
//==============================================================================
class procedure TRendererColumnDrawers.DrawUltra;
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
  LAndMask: integer;
  LBfR: PIntegerArray;
  LBfG: PIntegerArray;
  LBfB: PIntegerArray;
begin

  LCount := dc_yh - dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[dc_yl]^)[TRendererDraw.columnofs[dc_x]]);

  LFracstep := dc_iscale;
  LFrac := dc_texturemid + (dc_yl - TRendererMain.centery) * LFracstep;

  if dc_texturefactorbits > 0 then
  begin
    LFracstep := LFracstep * (1 shl dc_texturefactorbits);
    LFrac := LFrac * (1 shl dc_texturefactorbits);
    LAndMask := 128 * (1 shl dc_texturefactorbits) - 1;
  end
  else
    LAndMask := 127;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := dc_lightlevel;
  if LFactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBfR, LBfG, LBfB, dc_fog);
    {$UNDEF INVERSECOLORMAPS}
    {$UNDEF MASKEDCOLUMN}
{$IFDEF HEXEN}
    {$UNDEF FOG}
    {$UNDEF SMALLSTEPOPTIMIZER}
{$ENDIF}
    {$I R_DrawColumnUltra.inc}
  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$UNDEF MASKEDCOLUMN}
{$IFDEF HEXEN}
    {$UNDEF FOG}
    {$UNDEF SMALLSTEPOPTIMIZER}
{$ENDIF}
    {$I R_DrawColumnUltra.inc}
  end;
end;

end.
