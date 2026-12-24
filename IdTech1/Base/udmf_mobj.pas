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

unit udmf_mobj;

{$I Doom32.inc}

interface

uses
  p_mobj_h;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUdmfMobjRoutines = class sealed
  public
    //==============================================================================
    //
    // P_FindMobjFromTID
    //
    //==============================================================================
    /// <summary>
    ///   Continues the search for a map object with the tag tid, walking the thinker list from the node after
    ///   searchPosition and testing only thinkers that run P_MobjThinker. Returns the next match and stores it in
    ///   searchPosition, or returns nil and clears searchPosition when there is none. Start with searchPosition
    ///   pointing to the thinker cap.
    /// </summary>
    class function P_FindMobjFromTID(ATid: integer; var ASearchPosition: pointer): Pmobj_t; overload; static;

    //==============================================================================
    //
    // P_FindMobjFromTID
    //
    //==============================================================================
    /// <summary>
    ///   Same search as the first overload, and also stores the result in ret, which is nil when no more objects with
    ///   the tag tid exist.
    /// </summary>
    class function P_FindMobjFromTID(ATid: integer; var ASearchPosition: pointer; var ARet: Pmobj_t): Pmobj_t; overload; static;
  end;

implementation

uses
  d_think,
  p_tick,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules;

//==============================================================================
//
// P_FindMobjFromTID
//
//==============================================================================
class function TUdmfMobjRoutines.P_FindMobjFromTID(ATid: integer; var ASearchPosition: pointer): Pmobj_t;
var
  LTh: Pthinker_t;
  LMo: Pmobj_t;
begin
  LTh := ASearchPosition;
  LTh := LTh.next;
  while LTh <> @TTickState.ThinkerCap do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LTh);
      if LMo.tid = ATid then
      begin
        ASearchPosition := LMo;
        result := LMo;
        exit;
      end;
    end;
    LTh := LTh.next;
  end;
  ASearchPosition := nil;
  result := nil;
end;

//==============================================================================
//
// P_FindMobjFromTID
//
//==============================================================================
class function TUdmfMobjRoutines.P_FindMobjFromTID(ATid: integer; var ASearchPosition: pointer; var ARet: Pmobj_t): Pmobj_t;
begin
  result := P_FindMobjFromTID(ATid, ASearchPosition);
  ARet := result;
end;

end.
