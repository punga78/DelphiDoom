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
// DESCRIPTION:
//  Multithreading flat rendering - 32 bit color (ripple)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_flat32_ripple;

{$I Doom32.inc}

interface

//==============================================================================
//
// R_DrawSpanNormal_RippleMT
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererFlat32RippleDrawers = class sealed
  public
    /// <summary>
    ///   Multithreaded 32 bit floor and ceiling span drawer with the underwater ripple effect. It reads everything
    ///   from the flat render info record FI (source, y, x1, x2, fractions, steps, ripple table, light level), and
    ///   uses the hi detail light tables or the inverse colormap when the light level is negative.
    /// </summary>
    class procedure R_DrawSpanNormal_RippleMT(const AFi: pointer); static;
  end;

implementation

uses
  d_delphi,
  m_fixed,
  r_draw,
  r_precalc,
  r_flatinfo,
  r_flat32;

//==============================================================================
//
// R_DrawSpanNormal_RippleMT
//
//==============================================================================
class procedure TRendererFlat32RippleDrawers.R_DrawSpanNormal_RippleMT(const AFi: pointer);
var
  ds_source32: PLongWordArray; // stile-ok: S09 the name of the span register: the .inc shared with the single-thread drawer reads it
  ds_y, ds_x1, ds_x2: integer; // stile-ok: S09 the name of the span register: the .inc shared with the single-thread drawer reads it
  ds_xfrac: fixed_t; // stile-ok: S09 the name of the span register: the .inc shared with the single-thread drawer reads it
  ds_yfrac: fixed_t; // stile-ok: S09 the name of the span register: the .inc shared with the single-thread drawer reads it
  ds_xstep: fixed_t; // stile-ok: S09 the name of the span register: the .inc shared with the single-thread drawer reads it
  ds_ystep: fixed_t; // stile-ok: S09 the name of the span register: the .inc shared with the single-thread drawer reads it
  ds_scale: dsscale_t; // stile-ok: S09 the name of the span register: the .inc shared with the single-thread drawer reads it
  // stile-ok: S09 the name of the span register: the .inc shared with the single-thread drawer reads it
  ds_size: integer; // JVAL: 20211112 - Fix size bug
  ds_fog: boolean; // stile-ok: S09 the name of the span register: the .inc shared with the single-thread drawer reads it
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
  ds_source32 := Pflatrenderinfo32_t(AFi).ds_source32;
  ds_y := Pflatrenderinfo32_t(AFi).ds_y;
  ds_x1 := Pflatrenderinfo32_t(AFi).ds_x1;
  ds_x2 := Pflatrenderinfo32_t(AFi).ds_x2;
  ds_xfrac := Pflatrenderinfo32_t(AFi).ds_xfrac;
  ds_yfrac := Pflatrenderinfo32_t(AFi).ds_yfrac;
  ds_xstep := Pflatrenderinfo32_t(AFi).ds_xstep;
  ds_ystep := Pflatrenderinfo32_t(AFi).ds_ystep;
  ds_scale := Pflatrenderinfo32_t(AFi).ds_scale;
  ds_size := Pflatrenderinfo32_t(AFi).ds_size;
  ds_fog := Pflatrenderinfo32_t(AFi).ds_fog;

  LDestl := @((TRendererDraw.ylookupl[ds_y]^)[TRendererDraw.columnofs[ds_x1]]);

  // We do not check for zero spans here?
  LCount := ds_x2 - ds_x1;

  LRpl := Pflatrenderinfo32_t(AFi).ds_ripple;
  LFactor := Pflatrenderinfo32_t(AFi).ds_lightlevel;
  if LFactor >= 0 then // Use hi detail lightlevel
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBf_r, LBf_g, LBf_b, ds_fog);  // JVAL: Mars fog sectors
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

