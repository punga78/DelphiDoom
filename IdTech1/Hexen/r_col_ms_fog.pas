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

unit r_col_ms_fog;

{$I Doom32.inc}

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
  LCount: integer;
  LDestl: PLongWord;
  LSpot: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;

  LR1, LG1, LB1: byte;
  LC: Cardinal;
  LFactor: integer;
  LBfR: PIntegerArray;
  LBfG: PIntegerArray;
  LBfB: PIntegerArray;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;
  if LFactor >= 0 then
  begin
    TRendererPrecalc.R_GetFogPrecalc32Tables(LFactor, LBfR, LBfG, LBfB);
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
  LCount: integer;
  LDestl: PLongWord;
  LSpot: integer;
  LSpot2: integer;
  LFmod: fixed_t;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSwidth: integer;

  LR1, LG1, LB1: byte;
  LC, LR, LG, LB: Cardinal;
  LFactor: integer;
  LBfR: PIntegerArray;
  LBfG: PIntegerArray;
  LBfB: PIntegerArray;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;
  if LFactor >= 0 then
  begin
    TRendererPrecalc.R_GetFogPrecalc32Tables(LFactor, LBfR, LBfG, LBfB);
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
  LCount: integer;
  LDestl: PLongWord;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSpot: integer;
  LSwidth: integer;

  LR1, LG1, LB1: byte;
  LC: Cardinal;
  LFactor: integer;
  LAndMask: integer;
  LBfR: PIntegerArray;
  LBfG: PIntegerArray;
  LBfB: PIntegerArray;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  LFracstep := LFracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  LFrac := LFrac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  LAndMask := 128 * (1 shl TRendererColumnDrawers.dc_texturefactorbits) - 1;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;
  if LFactor >= 0 then
  begin
    TRendererPrecalc.R_GetFogPrecalc32Tables(LFactor, LBfR, LBfG, LBfB);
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
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep - FRACUNIT div 2;

  LFracstep := LFracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  LFrac := LFrac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
  LAndMask := 128 * (1 shl TRendererColumnDrawers.dc_texturefactorbits) - 1;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;
  if LFactor >= 0 then
  begin
    TRendererPrecalc.R_GetFogPrecalc32Tables(LFactor, LBfR, LBfG, LBfB);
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

