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
//  Ripple effects for flats
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_ripple;

{$I Doom32.inc}

interface

uses
  d_delphi;

type
  ripple_t = array[0..31, 0..127] of integer;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererRipple = class sealed
  public
    class var
      r_defripple: ripple_t;
      ds_ripple: PIntegerArray;
      curripple: PIntegerArray;
  public
    //==============================================================================
    //
    // R_InitRippleEffects
    //
    //==============================================================================
    /// <summary>
    ///   Fills the default ripple table r_defripple (32 frames of 128 values) with a sine wave of amplitude 4 map
    ///   units in fixed point, used to distort flats on water sectors. Called once from the renderer initialization
    ///   in r_main.
    /// </summary>
    class procedure R_InitRippleEffects; static;
  end;

implementation

uses
  m_fixed;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererRippleLocal = class sealed
  public
    class procedure R_InitDefaultRipple; static;
  end;

//==============================================================================
//
// R_InitDefaultRipple
//
//==============================================================================
class procedure TRendererRippleLocal.R_InitDefaultRipple;
var
  LI: integer;
  LTic: integer;
  LFactor: Double;
begin
  LFactor := 4.0 * FRACUNIT;
  for LI := 0 to 127 do
    for LTic := 0 to 31 do
    begin
      TRendererRipple.r_defripple[LTic, LI] := Cardinal(round(LFactor * sin(2 * pi * (LI / 128 + LTic / 32))));
    end;
end;

//==============================================================================
//
// R_InitRippleEffects
//
//==============================================================================
class procedure TRendererRipple.R_InitRippleEffects;
begin
  TRendererRippleLocal.R_InitDefaultRipple;
end;

end.
