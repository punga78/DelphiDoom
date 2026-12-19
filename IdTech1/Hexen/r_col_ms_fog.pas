//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_col_ms_fog;

interface

//==============================================================================
// R_DrawMaskedColumnNormal_Fog
//
// Masked column drawing functions
//
//==============================================================================

//==============================================================================
//
// R_DrawMaskedColumnHi_Fog
//
//==============================================================================

//==============================================================================
//
// R_DrawMaskedColumnHi32_Fog
//
//==============================================================================

//==============================================================================
//
// R_DrawMaskedColumnUltra32_Fog
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererColMsFogDrawers = class sealed
  public
    /// <summary>
    ///   Draws a masked column (sprite or see-through texture) in normal 32-bit mode with the light level applied as
    ///   fog
    /// </summary>
    class procedure R_DrawMaskedColumnNormal_Fog; static;
    /// <summary>Draws a masked column in 32-bit hi-color mode with the light level applied as fog</summary>
    class procedure R_DrawMaskedColumnHi_Fog; static;
    /// <summary>
    ///   Draws a masked column from a 32-bit source texture with texture factor bits, with the light level applied as
    ///   fog
    /// </summary>
    class procedure R_DrawMaskedColumnHi32_Fog; static;
    /// <summary>
    ///   Draws a masked column from a 32-bit source texture in ultra mode, with the light level applied as fog
    /// </summary>
    class procedure R_DrawMaskedColumnUltra32_Fog; static;
  end;

implementation
{$DEFINE FOG}

uses
  d_delphi,
  doomdef,
  m_fixed,
  r_precalc,
  r_draw,
  r_main,
  r_column,
  r_hires,
  v_video;

//==============================================================================
//
// R_DrawMaskedColumnNormal_Fog
//
//==============================================================================
class procedure TRendererColMsFogDrawers.R_DrawMaskedColumnNormal_Fog;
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
  if lfactor >= 0 then
  begin
    TRendererPrecalc.R_GetFogPrecalc32Tables(lfactor, bf_r, bf_g, bf_b);
    {$UNDEF INVERSECOLORMAPS}
    {$I ..\Base\R_DrawMaskedColumnNormal.inc}
  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$I ..\Base\R_DrawMaskedColumnNormal.inc}
  end;
end;

//==============================================================================
//
// R_DrawMaskedColumnHi_Fog
//
//==============================================================================
class procedure TRendererColMsFogDrawers.R_DrawMaskedColumnHi_Fog;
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
  c, r, g, b: Cardinal;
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
    TRendererPrecalc.R_GetFogPrecalc32Tables(lfactor, bf_r, bf_g, bf_b);
    {$UNDEF INVERSECOLORMAPS}
    {$I ..\Base\R_DrawMaskedColumnHi.inc}
  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$I ..\Base\R_DrawMaskedColumnHi.inc}
  end;
end;

//==============================================================================
//
// R_DrawMaskedColumnHi32_Fog
//
//==============================================================================
class procedure TRendererColMsFogDrawers.R_DrawMaskedColumnHi32_Fog;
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
    TRendererPrecalc.R_GetFogPrecalc32Tables(lfactor, bf_r, bf_g, bf_b);
    {$UNDEF INVERSECOLORMAPS}
    {$DEFINE MASKEDCOLUMN}
    {$UNDEF SMALLSTEPOPTIMIZER}
    {$I ..\Base\R_DrawColumnHi.inc}
  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$DEFINE MASKEDCOLUMN}
    {$UNDEF SMALLSTEPOPTIMIZER}
    {$I ..\Base\R_DrawColumnHi.inc}
  end;
end;

//==============================================================================
//
// R_DrawMaskedColumnUltra32_Fog
//
//==============================================================================
class procedure TRendererColMsFogDrawers.R_DrawMaskedColumnUltra32_Fog;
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
    TRendererPrecalc.R_GetFogPrecalc32Tables(lfactor, bf_r, bf_g, bf_b);
    {$UNDEF INVERSECOLORMAPS}
    {$DEFINE MASKEDCOLUMN}
    {$I ..\Base\R_DrawColumnUltra.inc}
  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$DEFINE MASKEDCOLUMN}
    {$I ..\Base\R_DrawColumnUltra.inc}
  end;
end;

end.

