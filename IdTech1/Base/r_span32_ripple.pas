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

unit r_span32_ripple;

{$I Doom32.inc}

interface

uses
  r_span32;

//==============================================================================
//
// R_DrawSpanNormal_Ripple
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererSpan32RippleDrawers = class sealed(TRendererSpan32Registers)
  public
    /// <summary>
    ///   Draws a flat span (ds_y, from ds_x1 to ds_x2) in the 32 bit screen with the ripple (water) effect: uses the
    ///   ds_ripple table to shift the texture lookup, then lights with the tables of ds_lightlevel or the inverse
    ///   colormap.
    /// </summary>
    class procedure R_DrawSpanNormal_Ripple; static;
  end;

implementation

uses
  d_delphi,
  m_fixed,
  r_precalc,
  r_ripple,
  r_flatinfo,
  r_span,
  r_draw;

//==============================================================================
//
// R_DrawSpanNormal_Ripple
//
//==============================================================================
class procedure TRendererSpan32RippleDrawers.R_DrawSpanNormal_Ripple;
var
  LXfrac: fixed_t;
  LYfrac: fixed_t;
  LXstep: fixed_t;
  LYstep: fixed_t;
  LDestl: PLongWord;
  LCount: integer;
  LI: integer;
  LSpot: integer;

  LR1, LG1, LB1: byte;
  LC: Cardinal;
  LFactor: integer;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
  LRpl: PIntegerArray;
begin
  LDestl := @((TRendererDraw.ylookupl[TRendererSpanDrawers.ds_y]^)[TRendererDraw.columnofs[TRendererSpanDrawers.ds_x1]]);

  // We do not check for zero spans here?
  LCount := TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1;
  if LCount < 0 then
    exit;

  LRpl := TRendererRipple.ds_ripple;
  LFactor := TRendererSpan32Drawers.ds_lightlevel;
  if LFactor >= 0 then // Use hi detail lightlevel
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBf_r, LBf_g, LBf_b, TRendererSpan32Drawers.ds_fog);  // JVAL: Mars fog sectors
    {$DEFINE RIPPLE}
    {$UNDEF INVERSECOLORMAPS}
    {$UNDEF TRANSPARENTFLAT}
    {$I R_DrawSpanNormal.inc}
  end
  else // Use inversecolormap
  begin
    {$DEFINE RIPPLE}
    {$DEFINE INVERSECOLORMAPS}
    {$UNDEF TRANSPARENTFLAT}
    {$I R_DrawSpanNormal.inc}
  end;
end;

end.

