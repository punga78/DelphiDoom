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
//  Easy sector wind
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_easywind;

{$I Doom32.inc}

interface

const
  MT_WIND_5 = 1160;
  MT_WIND_10 = 1161;
  MT_WIND_15 = 1162;
  MT_WIND_20 = 1163;
  MT_WIND_25 = 1164;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TEasyWindRoutines = class sealed
  public
    /// <summary>Sets the wind of the sectors from the easy wind things</summary>
    class procedure P_AdjustEasyWind; static;
  end;

implementation

uses
  d_delphi,
  d_think,
  p_mobj,
  p_mobj_h,
  p_tick,
  r_defs;

//==============================================================================
//
// P_AdjustEasyWind
//
//==============================================================================
class procedure TEasyWindRoutines.P_AdjustEasyWind;
const
  EASYWINDTAB: array[0..4] of integer = (2048 * 5, 2048 * 10, 2048 * 15, 2048 * 20, 2048 * 25);
var
  LTh: Pthinker_t;
  LMo: Pmobj_t;
begin
  LTh := TTickState.ThinkerCap.next;
  while LTh <> @TTickState.ThinkerCap do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LTh);
      if TDelphiRoutines.IsIntegerInRange(LMo.spawnpoint._type, MT_WIND_5, MT_WIND_25) then
      begin
        Psubsector_t(LMo.subsector).sector.windthrust := EASYWINDTAB[LMo.spawnpoint._type - MT_WIND_5];
        Psubsector_t(LMo.subsector).sector.windangle := LMo.angle;
      end;
    end;
    LTh := LTh.next;
  end;
end;

end.

