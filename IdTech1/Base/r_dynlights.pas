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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//  DESCRIPTION:
//    Dynamic lights (OpenGL & software rendering)
//    LIGHTDEF/GLDEFS parsing, light animation and the records of every light are in
//    IdTech1\DynLights (IDynLightRenderCache, given by the composition root to r_main,
//    r_softlights and gl_render); this unit keeps the buffers that the renderers sort
//
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_dynlights;

interface

uses
  d_delphi,
{$IFNDEF OPENGL}
  r_vislight,
  p_mobj_h,
{$ENDIF}
  m_fixed,
  DelphiDoom.DynLights.Types;

type
  // The record of a light: IdTech1\DynLights fills it (r, g, b, radius, x, y, z, shadow)
  GLDRenderLight = TDynLightRender;
  PGLDRenderLight = PDynLightRender;

type
  dlsortitem_t = record
    l: PGLDRenderLight;
    squaredist: single;
    x, y, z:
{$IFDEF OPENGL}float
{$ELSE}fixed_t
{$ENDIF};
{$IFNDEF OPENGL}
    radius: fixed_t;
    vis: Pvislight_t;
    mo: Pmobj_t;
{$ENDIF}
  end;
  Pdlsortitem_t = ^dlsortitem_t;
  dlsortitem_tArray = array[0..$FFFF] of dlsortitem_t;
  Pdlsortitem_tArray = ^dlsortitem_tArray;

const
  DLIGHTSDRAWRANGE = 2048 * FRACUNIT;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererDynLights = class sealed
  public
    // issue #277: the former unit variable, a writable typed constant ({$J+} of Doom32.inc)
    const
      gldefs_as_lightdef: boolean = true;
    class var
      lightdeflumppresent: boolean;
      dlbuffer: Pdlsortitem_tArray;
      numdlitems: integer;
      realdlitems: integer;
  public
    //==============================================================================
    //
    // R_FreeDynamicLightItems
    //
    // Frees the buffer of the lights to sort (dlbuffer), at the end of the renderer
    //
    //==============================================================================
    /// <summary>
    ///   Frees the buffer of the dynamic lights to sort (dlbuffer) and resets the item counters; called when the
    ///   renderer shuts down.
    /// </summary>
    class procedure R_FreeDynamicLightItems; static;
  end;

implementation

//==============================================================================
//
// R_FreeDynamicLightItems
//
//==============================================================================
class procedure TRendererDynLights.R_FreeDynamicLightItems;
begin
  TDelphiRoutines.memfree(pointer(dlbuffer), realdlitems * SizeOf(dlsortitem_t));
  numdlitems := 0;
  realdlitems := 0;
end;

end.
