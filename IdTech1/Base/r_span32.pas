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

unit r_span32;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  r_span;

type
  /// <summary>
  ///   The source register of the 32 bit spans, read without the class name by the bodies shared with the threaded
  ///   drawers (issue #277: the former unit variable, same address). Not sealed: the classes of the 32 bit span
  ///   drawers derive from it
  /// </summary>
  TRendererSpan32Registers = class(TRendererSpanRegisters)
  public
    class var
      // start of a WxW tile image
      ds_source32: PLongWordArray;
  end;

//==============================================================================
//
// R_DrawSpanNormal
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  // stile-ok: S05 the register stays in this unit, at the address of the former variable, before its drawers
  TRendererSpan32Drawers = class sealed(TRendererSpan32Registers)
  public
    class var
      ds_lightlevel: fixed_t;
      ds_llzindex: fixed_t; // Lightlevel index for z axis
      ds_fog: boolean; // JVAL: Mars fog sectors
  public
    /// <summary>
    ///   Draws one horizontal flat span (ds_y from ds_x1 to ds_x2) of normal resolution into the 32 bit buffer,
    ///   stepping through the flat source ds_source32 with xfrac and yfrac. With ds_lightlevel not negative it uses
    ///   the light and fog precalculated tables for that level; otherwise the inverse colormap is used. The loop body
    ///   is the shared include R_DrawSpanNormal.inc.
    /// </summary>
    class procedure R_DrawSpanNormal; static;
  end;

implementation

uses
  r_precalc,
  r_flatinfo,
  r_draw;

//==============================================================================
// R_DrawSpanNormal
//
// Draws the actual span (Normal resolution).
//
//==============================================================================
class procedure TRendererSpan32Drawers.R_DrawSpanNormal;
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
begin
  LDestl := @((TRendererDraw.ylookupl[TRendererSpanDrawers.ds_y]^)[TRendererDraw.columnofs[TRendererSpanDrawers.ds_x1]]);

  LCount := TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1;
  if LCount < 0 then
    exit;

  LFactor := ds_lightlevel;

  if LFactor >= 0 then // Use hi detail lightlevel
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBf_r, LBf_g, LBf_b, ds_fog);  // JVAL: Mars fog sectors
    {$UNDEF RIPPLE}
    {$UNDEF INVERSECOLORMAPS}
    {$UNDEF TRANSPARENTFLAT}
    {$I R_DrawSpanNormal.inc}
  end
  else // Use inversecolormap
  begin
    {$UNDEF RIPPLE}
    {$DEFINE INVERSECOLORMAPS}
    {$UNDEF TRANSPARENTFLAT}
    {$I R_DrawSpanNormal.inc}
  end
end;

end.
