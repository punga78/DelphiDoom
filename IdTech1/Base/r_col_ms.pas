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

unit r_col_ms;

interface

//==============================================================================
// R_DrawMaskedColumnNormal
//
// Masked column drawing functions
//
//==============================================================================

//==============================================================================
//
// R_DrawMaskedColumnHi
//
//==============================================================================

//==============================================================================
//
// R_DrawMaskedColumnHi32
//
//==============================================================================

//==============================================================================
//
// R_DrawMaskedColumnUltra32
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererColMsDrawers = class sealed
  public
    /// <summary>
    ///   Draws a masked (sprite or midtexture) column in the 32 bit screen from the 8 bit source column dc_source,
    ///   from dc_yl to dc_yh at dc_x, with no interpolation. Colors come from the current palette and are lit by the
    ///   light tables of dc_lightlevel, or by the inverse colormap when it is negative.
    /// </summary>
    class procedure R_DrawMaskedColumnNormal; static;
    /// <summary>
    ///   Draws a masked column in the 32 bit screen from the 8 bit source column dc_source, from dc_yl to dc_yh at
    ///   dc_x, blending each pixel with the next source texel through the hirestable for smoother scaling, then
    ///   applying the light tables of dc_lightlevel (inverse colormap when negative).
    /// </summary>
    class procedure R_DrawMaskedColumnHi; static;
    /// <summary>
    ///   Draws a masked column in the 32 bit screen from a hi-resolution source column, scaled by the texture factor
    ///   bits (dc_texturefactorbits), using the shared hi-res column loop with masking, lit by dc_lightlevel or the
    ///   inverse colormap.
    /// </summary>
    class procedure R_DrawMaskedColumnHi32; static;
    /// <summary>
    ///   Draws a masked column in the 32 bit screen from a hi-resolution source with the highest quality filtering
    ///   (half a texel shift and color averaging between texels), scaled by dc_texturefactorbits and lit by
    ///   dc_lightlevel or the inverse colormap.
    /// </summary>
    class procedure R_DrawMaskedColumnUltra32; static;
  end;

implementation
{$IFDEF HEXEN}
{$UNDEF FOG}
{$ENDIF}

uses
  d_delphi,
  doomdef,
  m_fixed,
  r_precalc,
  r_draw,
  r_main,
  r_column,
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  r_colormaps,
{$ENDIF}
  r_hires,
  v_video;

//==============================================================================
//
// R_DrawMaskedColumnNormal
//
//==============================================================================
class procedure TRendererColMsDrawers.R_DrawMaskedColumnNormal;
var
  count: integer;
  destl: PLongWord;
  spot: integer;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  r1, g1, b1: byte;
  c: Cardinal;
  lfactor: integer;
  bf_r: PIntegerArray;
  bf_g: PIntegerArray;
  bf_b: PIntegerArray;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  swidth := TGameDefState.SCREENWIDTH32PITCH;
  lfactor := TRendererColumnDrawers.dc_lightlevel;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  if lfactor >= 0 then
{$ELSE}
  if TRendererColormapsState.customcolormap = nil then
{$ENDIF}
  begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
    {$UNDEF INVERSECOLORMAPS}
    {$I R_DrawMaskedColumnNormal.inc}
{$ELSE}
    if lfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
      {$UNDEF INVERSECOLORMAPS}
      {$UNDEF CUSTOMCOLORMAP}
      {$I R_DrawMaskedColumnNormal.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$UNDEF CUSTOMCOLORMAP}
      {$I R_DrawMaskedColumnNormal.inc}
    end;
{$ENDIF}
  end
  else
  begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    {$DEFINE INVERSECOLORMAPS}
    {$I R_DrawMaskedColumnNormal.inc}
{$ELSE}
    if lfactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
      {$UNDEF INVERSECOLORMAPS}
      {$DEFINE CUSTOMCOLORMAP}
      {$I R_DrawMaskedColumnNormal.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$DEFINE CUSTOMCOLORMAP}
      {$I R_DrawMaskedColumnNormal.inc}
    end;
{$ENDIF}
  end;
end;

//==============================================================================
//
// R_DrawMaskedColumnHi
//
//==============================================================================
class procedure TRendererColMsDrawers.R_DrawMaskedColumnHi;
var
  count: integer;
  destl: PLongWord;
  spot: integer;
  spot2: integer;
  fmod: fixed_t;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  swidth: integer;
  r1, g1, b1: byte;
{$IFDEF DOOM}
  c: Cardinal;
{$ELSE}
  c, c1, r, g, b: Cardinal;
{$ENDIF}
  lfactor: integer;
  bf_r: PIntegerArray;
  bf_g: PIntegerArray;
  bf_b: PIntegerArray;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  swidth := TGameDefState.SCREENWIDTH32PITCH;
  lfactor := TRendererColumnDrawers.dc_lightlevel;
  if lfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
    {$UNDEF INVERSECOLORMAPS}
    {$I R_DrawMaskedColumnHi.inc}
  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$I R_DrawMaskedColumnHi.inc}
  end;
end;

//==============================================================================
//
// R_DrawMaskedColumnHi32
//
//==============================================================================
class procedure TRendererColMsDrawers.R_DrawMaskedColumnHi32;
var
  count: integer;
  destl: PLongWord;
  frac: fixed_t;
  fracstep: fixed_t;
  fraclimit: fixed_t;
  spot: integer;
  swidth: integer;
  r1, g1, b1: byte;
  c: Cardinal;
  lfactor: integer;
  and_mask: integer;
  bf_r: PIntegerArray;
  bf_g: PIntegerArray;
  bf_b: PIntegerArray;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  fracstep := fracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  frac := frac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  and_mask := 128 * (1 shl TRendererColumnDrawers.dc_texturefactorbits) - 1;

  swidth := TGameDefState.SCREENWIDTH32PITCH;
  lfactor := TRendererColumnDrawers.dc_lightlevel;
  if lfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
    {$UNDEF INVERSECOLORMAPS}
    {$DEFINE MASKEDCOLUMN}
    {$UNDEF SMALLSTEPOPTIMIZER}
    {$I R_DrawColumnHi.inc}
  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$DEFINE MASKEDCOLUMN}
    {$UNDEF SMALLSTEPOPTIMIZER}
    {$I R_DrawColumnHi.inc}
  end;
end;

//==============================================================================
//
// R_DrawMaskedColumnUltra32
//
//==============================================================================
class procedure TRendererColMsDrawers.R_DrawMaskedColumnUltra32;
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
  and_mask: integer;
  bf_r: PIntegerArray;
  bf_g: PIntegerArray;
  bf_b: PIntegerArray;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep - FRACUNIT div 2;

  fracstep := fracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  frac := frac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  and_mask := 128 * (1 shl TRendererColumnDrawers.dc_texturefactorbits) - 1;

  swidth := TGameDefState.SCREENWIDTH32PITCH;
  lfactor := TRendererColumnDrawers.dc_lightlevel;
  if lfactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
    {$UNDEF INVERSECOLORMAPS}
    {$DEFINE MASKEDCOLUMN}
    {$I R_DrawColumnUltra.inc}
  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$DEFINE MASKEDCOLUMN}
    {$I R_DrawColumnUltra.inc}
  end;
end;

end.

