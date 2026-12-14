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
//  Bridge stuff
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_bridge;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TBridgeRoutines = class sealed
  public
    /// <summary>Marks the bridge subsectors of the level</summary>
    class procedure P_CalcSubSectorsBridge; static;
  end;

implementation

uses
  r_defs,
  p_setup;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the names of the old free routines (issue #266): a
  ///   class of the implementation, so the uses of the interface and the order of initialization stay as they were
  /// </summary>
  TBridgeRoutinesLocal = class sealed
  public
    /// <summary>Marks the subsector as a bridge when its two sided lines ask for it</summary>
    class procedure P_CalcSubSectorBridge(const ASs: Psubsector_t); static;
  end;

//==============================================================================
//
// P_CalcSubSectorBridge
//
//==============================================================================
class procedure TBridgeRoutinesLocal.P_CalcSubSectorBridge(const ASs: Psubsector_t);
var
  LI: integer;
  LNumsr: integer; // Number of lines that have both sides at the same sector
  LSeg: Pseg_t;
begin
  LNumsr := 0;
  for LI := ASs.firstline to ASs.firstline + ASs.numlines - 1 do
  begin
    LSeg := @TSetupBaseRoutines.segs[LI];
    if LSeg.miniseg then
      Continue;
    if LSeg.linedef.frontsector = LSeg.linedef.backsector then
      inc(LNumsr)
    else if (Assigned(LSeg.linedef.frontsector)) and (Assigned(LSeg.linedef.backsector)) then
      exit; // 2s line encountered
  end;
  if LNumsr > 0 then
    ASs.flags := ASs.flags or SSF_BRIDGE;
end;

//==============================================================================
//
// P_CalcSubSectorsBridge
//
//==============================================================================
class procedure TBridgeRoutines.P_CalcSubSectorsBridge;
var
  LI: integer;
begin
  for LI := 0 to TSetupBaseRoutines.numsubsectors - 1 do
    TBridgeRoutinesLocal.P_CalcSubSectorBridge(@TSetupBaseRoutines.subsectors[LI]);
end;

end.
