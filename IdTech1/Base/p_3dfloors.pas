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

unit p_3dfloors;

interface

uses
  d_delphi,
  doomdata,
  m_fixed,
  p_mobj_h,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  T3dFloorRoutines = class sealed
  public
    //==============================================================================
    //
    // P_3dFloorNumber
    //
    //==============================================================================
    /// <summary>
    ///   Tells which of the two levels of a 3D floor sector the mobj M is on: finds the subsector of its x and y and
    ///   returns 0 when the sector has no middle sector (midsec) or M.z is at or below the middle sector floor,
    ///   otherwise 1.
    /// </summary>
    class function P_3dFloorNumber(const m: Pmobj_t): integer; overload; static;
    //==============================================================================
    //
    // P_3dFloorNumber
    //
    //==============================================================================
    /// <summary>
    ///   Same as the mobj version but for sector S and height Z: returns 0 if S has no middle sector (midsec) or Z is
    ///   at or below the middle sector floorheight, else 1 (above the 3D floor).
    /// </summary>
    class function P_3dFloorNumber(const s: Psector_t; const z: fixed_t): integer; overload; static;
    //==============================================================================
    //
    // P_3dFloorFindMapthingFloorZ
    //
    //==============================================================================
    /// <summary>
    ///   Computes the floor height for a map thing at spawn time, in fixed point. A thing without MTF_ONMIDSECTOR
    ///   gets the (sloped) floor of its sector; with the flag it stands on the top of the 3D floor, the ceilingheight
    ///   of the middle sector, when one exists.
    /// </summary>
    class function P_3dFloorFindMapthingFloorZ(const m: Pmapthing_t): fixed_t; static;
    //==============================================================================
    //
    // P_3dFloorFindMapthingCeilingZ
    //
    //==============================================================================
    /// <summary>
    ///   Computes the ceiling height for a map thing at spawn time. A thing with MTF_ONMIDSECTOR gets the (sloped)
    ///   ceiling of its sector; otherwise the ceiling is the underside of the 3D floor (the floorheight of the middle
    ///   sector) when one exists.
    /// </summary>
    class function P_3dFloorFindMapthingCeilingZ(const m: Pmapthing_t): fixed_t; static;
    //==============================================================================
    //
    // P_3dFloorHeight
    //
    //==============================================================================
    /// <summary>
    ///   Returns the floor a point at height Z stands on at (X, Y): the sloped floor of the sector when Z is at or
    ///   below the middle sector floor or there is no 3D floor, otherwise the top of the middle sector (its
    ///   ceilingheight).
    /// </summary>
    class function P_3dFloorHeight(const x, y, z: fixed_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_3dCeilingHeight
    //
    //==============================================================================
    /// <summary>
    ///   Returns the ceiling above a point at height Z at (X, Y): the sloped ceiling of the sector when Z is above
    ///   the middle sector floor or there is no 3D floor, otherwise the underside of the middle sector (its
    ///   floorheight).
    /// </summary>
    class function P_3dCeilingHeight(const x, y, z: fixed_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_3dFloorHeight
    //
    //==============================================================================
    /// <summary>
    ///   Convenience version for a mobj: calls the x, y, z version with the position of M.
    /// </summary>
    class function P_3dFloorHeight(const m: Pmobj_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_3dCeilingHeight
    //
    //==============================================================================
    /// <summary>
    ///   Convenience version for a mobj: calls the x, y, z version with the position of M.
    /// </summary>
    class function P_3dCeilingHeight(const m: Pmobj_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_3dFloorHeight
    //
    //==============================================================================
    /// <summary>
    ///   Like the x, y, z version but for a known sector S, skipping the subsector search: returns the sloped floor
    ///   of S, or the top of its middle sector when Z is above the middle sector floor.
    /// </summary>
    class function P_3dFloorHeight(const s: Psector_t; const x, y, z: fixed_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_3dCeilingHeight
    //
    //==============================================================================
    /// <summary>
    ///   Like the x, y, z version but for a known sector S: returns the sloped ceiling of S, or the underside of its
    ///   middle sector when Z is at or below the middle sector floor.
    /// </summary>
    class function P_3dCeilingHeight(const s: Psector_t; const x, y, z: fixed_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_PtInSolidFloor2
    //
    //==============================================================================
    /// <summary>
    ///   Returns True when the point (X, Y, Z) is inside the solid slab of a 3D floor, that is between the floor and
    ///   ceiling heights of the middle sector of the sector at (X, Y), widened by Radious on both sides. False when
    ///   there is no middle sector.
    /// </summary>
    class function P_PtInSolidFloor2(const x, y, z: fixed_t; const radious: fixed_t): boolean; static;
    //==============================================================================
    //
    // P_3dFloorSetupSegs
    //
    //==============================================================================
    /// <summary>
    ///   Called at level setup: for each line with the 3D floor special (253 in Hexen, 281 elsewhere), takes the
    ///   front sector of the line as the 3D floor and stores it in midsec, and the line in midline, of every sector
    ///   that has the line tag.
    /// </summary>
    class procedure P_3dFloorSetupSegs; static;
  end;


implementation

uses
  doomdef,
  p_setup,
  p_slopes,
  p_spec,
  r_main;

//==============================================================================
// P_3dFloorNumber
//
// Which floor?
//
//==============================================================================
class function T3dFloorRoutines.P_3dFloorNumber(const m: Pmobj_t): integer;
var
  ss: Psubsector_t;
  msec: Psector_t;
begin
  ss := TRendererMain.R_PointInSubsector(m.x, m.y);
  if ss.sector.midsec >= 0 then
  begin
    msec := @TSetupBaseRoutines.sectors[ss.sector.midsec];
    if m.z <= msec.floorheight then
      result := 0
    else
      result := 1;
  end
  else
    result := 0;
end;

//==============================================================================
//
// P_3dFloorNumber
//
//==============================================================================
class function T3dFloorRoutines.P_3dFloorNumber(const s: Psector_t; const z: fixed_t): integer;
var
  msec: Psector_t;
begin
  if s.midsec >= 0 then
  begin
    msec := @TSetupBaseRoutines.sectors[s.midsec];
    if z <= msec.floorheight then
      result := 0
    else
      result := 1;
  end
  else
    result := 0;
end;

//==============================================================================
//
// P_3dFloorFindMapthingFloorZ
//
//==============================================================================
class function T3dFloorRoutines.P_3dFloorFindMapthingFloorZ(const m: Pmapthing_t): fixed_t;
var
  ss: Psubsector_t;
  msec: Psector_t;
  x, y: fixed_t;
begin
  x := m.x * FRACUNIT;
  y := m.y * FRACUNIT;
  ss := TRendererMain.R_PointInSubsector(x, y);
  if m.options and MTF_ONMIDSECTOR = 0 then
  begin
    result := TSlopeRoutines.P_FloorHeight(ss.sector, x, y);
    exit;
  end;

  if ss.sector.midsec >= 0 then
  begin
    msec := @TSetupBaseRoutines.sectors[ss.sector.midsec];
    result := msec.ceilingheight;
  end
  else
    result := TSlopeRoutines.P_FloorHeight(ss.sector, x, y);
end;

//==============================================================================
//
// P_3dFloorFindMapthingCeilingZ
//
//==============================================================================
class function T3dFloorRoutines.P_3dFloorFindMapthingCeilingZ(const m: Pmapthing_t): fixed_t;
var
  ss: Psubsector_t;
  msec: Psector_t;
  x, y: fixed_t;
begin
  x := m.x * FRACUNIT;
  y := m.y * FRACUNIT;
  ss := TRendererMain.R_PointInSubsector(x, y);
  if m.options and MTF_ONMIDSECTOR <> 0 then
  begin
    result := TSlopeRoutines.P_CeilingHeight(ss.sector, x, y);
    exit;
  end;

  if ss.sector.midsec >= 0 then
  begin
    msec := @TSetupBaseRoutines.sectors[ss.sector.midsec];
    result := msec.floorheight;
  end
  else
    result := TSlopeRoutines.P_CeilingHeight(ss.sector, x, y);
end;

//==============================================================================
//
// P_3dFloorHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dFloorHeight(const x, y, z: fixed_t): fixed_t;
var
  ss: Psubsector_t;
  msec: Psector_t;
begin
  ss := TRendererMain.R_PointInSubsector(x, y);
  if ss.sector.midsec >= 0 then
  begin
    msec := @TSetupBaseRoutines.sectors[ss.sector.midsec];
    if z <= msec.floorheight then
      result := TSlopeRoutines.P_FloorHeight(ss.sector, x, y)
    else
      result := msec.ceilingheight;
  end
  else
    result := TSlopeRoutines.P_FloorHeight(ss.sector, x, y);
end;

//==============================================================================
//
// P_3dCeilingHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dCeilingHeight(const x, y, z: fixed_t): fixed_t;
var
  ss: Psubsector_t;
  msec: Psector_t;
begin
  ss := TRendererMain.R_PointInSubsector(x, y);
  if ss.sector.midsec >= 0 then
  begin
    msec := @TSetupBaseRoutines.sectors[ss.sector.midsec];
    if z > msec.floorheight then
      result := TSlopeRoutines.P_CeilingHeight(ss.sector, x, y)
    else
      result := msec.floorheight;
  end
  else
    result := TSlopeRoutines.P_CeilingHeight(ss.sector, x, y);
end;

//==============================================================================
//
// P_3dFloorHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dFloorHeight(const m: Pmobj_t): fixed_t;
begin
  result := P_3dFloorHeight(m.x, m.y, m.z);
end;

//==============================================================================
//
// P_3dCeilingHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dCeilingHeight(const m: Pmobj_t): fixed_t;
begin
  result := P_3dCeilingHeight(m.x, m.y, m.z);
end;

//==============================================================================
//
// P_3dFloorHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dFloorHeight(const s: Psector_t; const x, y, z: fixed_t): fixed_t;
var
  msec: Psector_t;
begin
  if s.midsec >= 0 then
  begin
    msec := @TSetupBaseRoutines.sectors[s.midsec];
    if z <= msec.floorheight then
      result := TSlopeRoutines.P_FloorHeight(s, x, y)
    else
      result := msec.ceilingheight;
  end
  else
    result := TSlopeRoutines.P_FloorHeight(s, x, y);
end;

//==============================================================================
//
// P_3dCeilingHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dCeilingHeight(const s: Psector_t; const x, y, z: fixed_t): fixed_t;
var
  msec: Psector_t;
begin
  if s.midsec >= 0 then
  begin
    msec := @TSetupBaseRoutines.sectors[s.midsec];
    if z > msec.floorheight then
      result := TSlopeRoutines.P_CeilingHeight(s, x, y)
    else
      result := msec.floorheight;
  end
  else
    result := TSlopeRoutines.P_CeilingHeight(s, x, y);
end;

//==============================================================================
//
// P_PtInSolidFloor2
//
//==============================================================================
class function T3dFloorRoutines.P_PtInSolidFloor2(const x, y, z: fixed_t; const radious: fixed_t): boolean;
var
  s: Psubsector_t;
  sec: Psector_t;
begin
  s := TRendererMain.R_PointInSubsector(x, y);
  if s.sector.midsec >= 0 then
  begin
    sec := @TSetupBaseRoutines.sectors[s.sector.midsec];
    result := (z >= sec.floorheight - radious) and (z <= sec.ceilingheight + radious);
  end
  else
    result := false;
end;

//==============================================================================
//
// P_3dFloorSetupSegs
//
//==============================================================================
class procedure T3dFloorRoutines.P_3dFloorSetupSegs;
var
  i: integer;
  s, sec: integer;
begin
  for i := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    case TSetupBaseRoutines.lines[i].special of
      // JVAL: Middle sector (3d floor)
{$IFDEF HEXEN}
      253:
{$ELSE}
      281:
{$ENDIF}
        begin
          sec := TDelphiRoutines.pDiff(TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[i].sidenum[0]].sector, TSetupBaseRoutines.sectors, SizeOf(sector_t));
          s := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[i], s) >= 0 do
          begin
            TSetupBaseRoutines.sectors[s].midsec := sec;
            TSetupBaseRoutines.sectors[s].midline := i;
          end;
        end;
    end;
  end;

end;

end.

