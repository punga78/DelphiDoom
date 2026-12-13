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
//  Easy floor and ceiling texture rotation
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_easyangle;

{$I Doom32.inc}

interface

const
  MT_FLOORTOANGLE = 1158;
  MT_CEILINGTOANGLE = 1159;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TEasyAngleRoutines = class sealed
  public
    /// <summary>Sets the angle of floors and ceilings from the easy angle things</summary>
    class procedure P_AdjustEasyAngle; static;
  end;

implementation

uses
  d_think,
  p_mobj,
  p_mobj_h,
  p_tick,
  r_defs;

//==============================================================================
//
// P_AdjustEasyAngle
//
//==============================================================================
class procedure TEasyAngleRoutines.P_AdjustEasyAngle;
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
      if LMo.spawnpoint._type = MT_FLOORTOANGLE then
      begin
        Psubsector_t(LMo.subsector).sector.floorangle := LMo.angle;
        Psubsector_t(LMo.subsector).sector.flooranglex := LMo.x;
        Psubsector_t(LMo.subsector).sector.floorangley := LMo.y;
      end
      else if LMo.spawnpoint._type = MT_CEILINGTOANGLE then
      begin
        Psubsector_t(LMo.subsector).sector.ceilingangle := LMo.angle;
        Psubsector_t(LMo.subsector).sector.ceilinganglex := LMo.x;
        Psubsector_t(LMo.subsector).sector.ceilingangley := LMo.y;
      end;
    end;
    LTh := LTh.next;
  end;
end;

end.
