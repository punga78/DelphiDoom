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
//  Global earthquake effect
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_earthquake;

{$I Doom32.inc}

interface

uses
  d_player;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererEarthquake = class sealed
  public
    //==============================================================================
    //
    // R_AdjustGlobalEarthQuake
    //
    //==============================================================================
    /// <summary>
    ///   Shakes the view for an earthquake: does nothing but zero quakeintensity when the player has no quaketics
    ///   left; otherwise it computes two jittered positions from random values seeded by the integer part of
    ///   quaketics and the next one, and sets TRendererMain.viewx and viewy to their interpolation by the fractional
    ///   part, with offsets scaled by quakeintensity. Called from R_SetupFrame of r_main.
    /// </summary>
    class procedure R_AdjustGlobalEarthQuake(const APlayer: Pplayer_t); static;
  end;


implementation

uses
  m_fixed,
  m_rnd,
  r_main;

//==============================================================================
//
// R_AdjustGlobalEarthQuake
//
//==============================================================================
class procedure TRendererEarthquake.R_AdjustGlobalEarthQuake(const APlayer: Pplayer_t);
var
  LSeed1, LSeed2: integer;
  LRnd1a, LRnd1b, LRnd2a, LRnd2b: integer;
  LVx1, LVx2: integer;
  LVy1, LVy2: integer;
  LFrac1, LFrac2: integer;
begin
  if APlayer.quaketics = 0 then
  begin
    APlayer.quakeintensity := 0;
    exit;
  end;
  LSeed1 := APlayer.quaketics div FRACUNIT;
  LSeed2 := LSeed1 + 1;
  LFrac1 := APlayer.quaketics mod FRACUNIT;
  LFrac2 := FRACUNIT - LFrac1;
  LRnd1a := TEngineRandomRoutines.C_Random(LSeed1);
  LRnd1b := TEngineRandomRoutines.C_Random(LSeed1);
  LRnd2a := TEngineRandomRoutines.C_Random(LSeed2);
  LRnd2b := TEngineRandomRoutines.C_Random(LSeed2);
  LVx1 := TRendererMain.viewx + (4 - (LRnd1a mod 8)) * APlayer.quakeintensity;
  LVy1 := TRendererMain.viewy + (4 - (LRnd1b mod 8)) * APlayer.quakeintensity;
  LVx2 := TRendererMain.viewx + (4 - (LRnd2a mod 8)) * APlayer.quakeintensity;
  LVy2 := TRendererMain.viewy + (4 - (LRnd2b mod 8)) * APlayer.quakeintensity;
  TRendererMain.viewx := Round(LVx1 / FRACUNIT * LFrac1 + LVx2 / FRACUNIT * LFrac2);
  TRendererMain.viewy := Round(LVy1 / FRACUNIT * LFrac1 + LVy2 / FRACUNIT * LFrac2);
end;

end.
