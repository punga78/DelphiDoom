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

unit r_col_l;

interface

//==============================================================================
// R_DrawWhiteLightColumnHi
//
// Light column drawing functions
//
//==============================================================================

//==============================================================================
//
// R_DrawRedLightColumnHi
//
//==============================================================================

//==============================================================================
//
// R_DrawGreenLightColumnHi
//
//==============================================================================

//==============================================================================
//
// R_DrawBlueLightColumnHi
//
//==============================================================================

//==============================================================================
//
// R_DrawYellowLightColumnHi
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererColLDrawers = class sealed
  public
    /// <summary>
    ///   Draws a column of the dynamic light map in 32 bit color: for each pixel of the column it multiplies all
    ///   three color components of the frame buffer pixel by the light texture value (dc_source32, scaled by
    ///   FRACBITS) and clamps to 255, brightening the wall or sprite already drawn. Uses the dc_* column registers.
    /// </summary>
    class procedure R_DrawWhiteLightColumnHi; static;
    /// <summary>
    ///   Same as the white light column but only one color component, the red channel of the pixel, is brightened by
    ///   the light texture value; the others are left alone. Used for red lights.
    /// </summary>
    class procedure R_DrawRedLightColumnHi; static;
    /// <summary>
    ///   Same as the white light column but only the green channel of the 32 bit pixel is multiplied by the light
    ///   texture value and clamped. Used for green lights.
    /// </summary>
    class procedure R_DrawGreenLightColumnHi; static;
    /// <summary>
    ///   Same as the white light column but only the blue channel of the 32 bit pixel is multiplied by the light
    ///   texture value and clamped. Used for blue lights.
    /// </summary>
    class procedure R_DrawBlueLightColumnHi; static;
    /// <summary>
    ///   Same as the white light column but only the red and green channels (yellow) are multiplied by the light
    ///   texture value and clamped. Used for yellow lights.
    /// </summary>
    class procedure R_DrawYellowLightColumnHi; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  r_draw,
  r_main,
  r_column;

//==============================================================================
//
// R_DrawWhiteLightColumnHi
//
//==============================================================================
class procedure TRendererColLDrawers.R_DrawWhiteLightColumnHi;
{$DEFINE WHITE}
{$I R_DrawLightColumnHi.inc}
{$UNDEF WHITE}

//==============================================================================
//
// R_DrawRedLightColumnHi
//
//==============================================================================
class procedure TRendererColLDrawers.R_DrawRedLightColumnHi;
{$DEFINE RED}
{$I R_DrawLightColumnHi.inc}
{$UNDEF RED}

//==============================================================================
//
// R_DrawGreenLightColumnHi
//
//==============================================================================
class procedure TRendererColLDrawers.R_DrawGreenLightColumnHi;
{$DEFINE GREEN}
{$I R_DrawLightColumnHi.inc}
{$UNDEF GREEN}

//==============================================================================
//
// R_DrawBlueLightColumnHi
//
//==============================================================================
class procedure TRendererColLDrawers.R_DrawBlueLightColumnHi;
{$DEFINE BLUE}
{$I R_DrawLightColumnHi.inc}
{$UNDEF BLUE}

//==============================================================================
//
// R_DrawYellowLightColumnHi
//
//==============================================================================
class procedure TRendererColLDrawers.R_DrawYellowLightColumnHi;
{$DEFINE YELLOW}
{$I R_DrawLightColumnHi.inc}
{$UNDEF YELLOW}

end.
