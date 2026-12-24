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

unit r_col_fog;

{$I Doom32.inc}

interface

//==============================================================================
//
// R_DrawColumnHi_Fog
//
//==============================================================================

//==============================================================================
//
// R_DrawColumnUltra_Fog
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererColFogDrawers = class sealed
  public
    /// <summary>
    ///   Draws a wall column in 32-bit hi-color mode with the light level applied as fog from the precalculated fog
    ///   tables
    /// </summary>
    class procedure R_DrawColumnHi_Fog; static;
    /// <summary>
    ///   Draws a wall column in ultra mode (texture factor bits, filtered lookup) with the light level applied as fog
    /// </summary>
    class procedure R_DrawColumnUltra_Fog; static;
  end;

implementation

uses
  d_delphi,
  m_fixed,
  doomdef,
  doomtype,
  r_draw,
  r_main,
  r_column,
  r_precalc;

//==============================================================================
//
// R_DrawColumnHi_Fog
//
//==============================================================================
class procedure TRendererColFogDrawers.R_DrawColumnHi_Fog;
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

  if TRendererColumnDrawers.dc_texturefactorbits > 0 then
  begin
    LFracstep := LFracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LFrac := LFrac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LAndMask := 128 * (1 shl TRendererColumnDrawers.dc_texturefactorbits) - 1;
  end
  else
    LAndMask := 127;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;
  if LFracstep > 2 * FRACUNIT div 5 then
  begin
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetFogPrecalc32Tables(LFactor, LBfR, LBfG, LBfB);
      {$UNDEF INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE FOG}
      {$UNDEF SMALLSTEPOPTIMIZER}
      {$I ..\Base\R_DrawColumnHi.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE FOG}
      {$UNDEF SMALLSTEPOPTIMIZER}
      {$I ..\Base\R_DrawColumnHi.inc}
    end;
  end
  else
  begin
    LLightSpot := MININT;
    LLightDest := 0;
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetFogPrecalc32Tables(LFactor, LBfR, LBfG, LBfB);
      {$UNDEF INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE FOG}
      {$DEFINE SMALLSTEPOPTIMIZER}
      {$I ..\Base\R_DrawColumnHi.inc}
    end
    else
    begin
      {$DEFINE INVERSECOLORMAPS}
      {$UNDEF MASKEDCOLUMN}
      {$DEFINE FOG}
      {$DEFINE SMALLSTEPOPTIMIZER}
      {$I ..\Base\R_DrawColumnHi.inc}
    end;
  end;
end;

//==============================================================================
//
// R_DrawColumnUltra_Fog
//
//==============================================================================
class procedure TRendererColFogDrawers.R_DrawColumnUltra_Fog;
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
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  if TRendererColumnDrawers.dc_texturefactorbits > 0 then
  begin
    LFracstep := LFracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LFrac := LFrac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LAndMask := 128 * (1 shl TRendererColumnDrawers.dc_texturefactorbits) - 1;
  end
  else
    LAndMask := 127;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;
  if LFactor >= 0 then
  begin
    TRendererPrecalc.R_GetFogPrecalc32Tables(LFactor, LBfR, LBfG, LBfB);
    {$UNDEF INVERSECOLORMAPS}
    {$UNDEF MASKEDCOLUMN}
    {$DEFINE FOG}
    {$I ..\Base\R_DrawColumnUltra.inc}
  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$UNDEF MASKEDCOLUMN}
    {$DEFINE FOG}
    {$I ..\Base\R_DrawColumnUltra.inc}
  end;
end;

end.

