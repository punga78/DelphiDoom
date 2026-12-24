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

unit r_span32_fog;

{$I Doom32.inc}

interface

//==============================================================================
//
// R_DrawSpanNormal_Fog
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererSpan32FogDrawers = class sealed
  public
    /// <summary>
    ///   Draws a floor or ceiling span in normal 32-bit mode with the light level applied as fog, with no ripple effect
    /// </summary>
    class procedure R_DrawSpanNormal_Fog; static;
  end;

implementation
{$DEFINE FOG}

uses
  d_delphi,
  m_fixed,
  r_precalc,
  r_flatinfo,
  r_span,
  r_span32,
  r_draw;

//==============================================================================
// R_DrawSpanNormal_Fog
//
// Draws the actual span (Normal resolution).
//
//==============================================================================
class procedure TRendererSpan32FogDrawers.R_DrawSpanNormal_Fog;
var
  LXfrac: fixed_t;
  LYfrac: fixed_t;
  LXstep: fixed_t;
  LYstep: fixed_t;
  LDestl: PLongWord;
  LCount: integer;
  LI: integer;
  LSpot: integer;

  LC: Cardinal;
  LLfactor: integer;
  LBf_r: PIntegerArray;
  LBf_g: PIntegerArray;
  LBf_b: PIntegerArray;
begin
  LDestl := @((TRendererDraw.ylookupl[TRendererSpanDrawers.ds_y]^)[TRendererDraw.columnofs[TRendererSpanDrawers.ds_x1]]);

  // We do not check for zero spans here?
  LCount := TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1;
  if LCount < 0 then
    exit;

  LLfactor := TRendererSpan32Drawers.ds_lightlevel;
  if LLfactor >= 0 then // Use hi detail lightlevel
  begin
    TRendererPrecalc.R_GetFogPrecalc32Tables(LLfactor, LBf_r, LBf_g, LBf_b);
    {$UNDEF RIPPLE}
    {$I R_DrawSpanNormalFog.inc}
  end
  else // Use inversecolormap
  begin
    {$UNDEF RIPPLE}
    {$I R_DrawSpanNormalFog.inc}
  end;
end;

end.

