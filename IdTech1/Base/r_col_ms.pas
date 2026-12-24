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

unit r_col_ms;

{$I Doom32.inc}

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
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  if LFactor >= 0 then
{$ELSE}
  if not Assigned(TRendererColormapsState.customcolormap) then
{$ENDIF}
  begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBfR, LBfG, LBfB, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
    {$UNDEF INVERSECOLORMAPS}
    {$I R_DrawMaskedColumnNormal.inc}
{$ELSE}
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBfR, LBfG, LBfB, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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
    if LFactor >= 0 then
    begin
      TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBfR, LBfG, LBfB, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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
{$IFDEF DOOM}
  LC: Cardinal;
{$ELSE}
  LC, LC1, LR, LG, LB: Cardinal;
{$ENDIF}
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
    TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBfR, LBfG, LBfB, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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
    TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBfR, LBfG, LBfB, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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
    TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBfR, LBfG, LBfB, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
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

