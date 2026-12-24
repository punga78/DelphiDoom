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

unit p_3dfloors;

{$I Doom32.inc}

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
    class function P_3dFloorNumber(const AM: Pmobj_t): integer; overload; static;
    //==============================================================================
    //
    // P_3dFloorNumber
    //
    //==============================================================================
    /// <summary>
    ///   Same as the mobj version but for sector S and height Z: returns 0 if S has no middle sector (midsec) or Z is
    ///   at or below the middle sector floorheight, else 1 (above the 3D floor).
    /// </summary>
    class function P_3dFloorNumber(const ASector: Psector_t; const AZ: fixed_t): integer; overload; static;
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
    class function P_3dFloorFindMapthingFloorZ(const AM: Pmapthing_t): fixed_t; static;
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
    class function P_3dFloorFindMapthingCeilingZ(const AM: Pmapthing_t): fixed_t; static;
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
    class function P_3dFloorHeight(const AX, AY, AZ: fixed_t): fixed_t; overload; static;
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
    class function P_3dCeilingHeight(const AX, AY, AZ: fixed_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_3dFloorHeight
    //
    //==============================================================================
    /// <summary>
    ///   Convenience version for a mobj: calls the x, y, z version with the position of M.
    /// </summary>
    class function P_3dFloorHeight(const AM: Pmobj_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_3dCeilingHeight
    //
    //==============================================================================
    /// <summary>
    ///   Convenience version for a mobj: calls the x, y, z version with the position of M.
    /// </summary>
    class function P_3dCeilingHeight(const AM: Pmobj_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_3dFloorHeight
    //
    //==============================================================================
    /// <summary>
    ///   Like the x, y, z version but for a known sector S, skipping the subsector search: returns the sloped floor
    ///   of S, or the top of its middle sector when Z is above the middle sector floor.
    /// </summary>
    class function P_3dFloorHeight(const ASector: Psector_t; const AX, AY, AZ: fixed_t): fixed_t; overload; static;
    //==============================================================================
    //
    // P_3dCeilingHeight
    //
    //==============================================================================
    /// <summary>
    ///   Like the x, y, z version but for a known sector S: returns the sloped ceiling of S, or the underside of its
    ///   middle sector when Z is at or below the middle sector floor.
    /// </summary>
    class function P_3dCeilingHeight(const ASector: Psector_t; const AX, AY, AZ: fixed_t): fixed_t; overload; static;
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
    class function P_PtInSolidFloor2(const AX, AY, AZ: fixed_t; const ARadious: fixed_t): boolean; static;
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
class function T3dFloorRoutines.P_3dFloorNumber(const AM: Pmobj_t): integer;
var
  LSs: Psubsector_t;
  LMsec: Psector_t;
begin
  LSs := TRendererMain.R_PointInSubsector(AM.x, AM.y);
  if LSs.sector.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[LSs.sector.midsec];
    if AM.z <= LMsec.floorheight then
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
class function T3dFloorRoutines.P_3dFloorNumber(const ASector: Psector_t; const AZ: fixed_t): integer;
var
  LMsec: Psector_t;
begin
  if ASector.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[ASector.midsec];
    if AZ <= LMsec.floorheight then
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
class function T3dFloorRoutines.P_3dFloorFindMapthingFloorZ(const AM: Pmapthing_t): fixed_t;
var
  LSs: Psubsector_t;
  LMsec: Psector_t;
  LX, LY: fixed_t;
begin
  LX := AM.x * FRACUNIT;
  LY := AM.y * FRACUNIT;
  LSs := TRendererMain.R_PointInSubsector(LX, LY);
  if AM.options and MTF_ONMIDSECTOR = 0 then
  begin
    result := TSlopeRoutines.P_FloorHeight(LSs.sector, LX, LY);
    exit;
  end;

  if LSs.sector.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[LSs.sector.midsec];
    result := LMsec.ceilingheight;
  end
  else
    result := TSlopeRoutines.P_FloorHeight(LSs.sector, LX, LY);
end;

//==============================================================================
//
// P_3dFloorFindMapthingCeilingZ
//
//==============================================================================
class function T3dFloorRoutines.P_3dFloorFindMapthingCeilingZ(const AM: Pmapthing_t): fixed_t;
var
  LSs: Psubsector_t;
  LMsec: Psector_t;
  LX, LY: fixed_t;
begin
  LX := AM.x * FRACUNIT;
  LY := AM.y * FRACUNIT;
  LSs := TRendererMain.R_PointInSubsector(LX, LY);
  if AM.options and MTF_ONMIDSECTOR <> 0 then
  begin
    result := TSlopeRoutines.P_CeilingHeight(LSs.sector, LX, LY);
    exit;
  end;

  if LSs.sector.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[LSs.sector.midsec];
    result := LMsec.floorheight;
  end
  else
    result := TSlopeRoutines.P_CeilingHeight(LSs.sector, LX, LY);
end;

//==============================================================================
//
// P_3dFloorHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dFloorHeight(const AX, AY, AZ: fixed_t): fixed_t;
var
  LSs: Psubsector_t;
  LMsec: Psector_t;
begin
  LSs := TRendererMain.R_PointInSubsector(AX, AY);
  if LSs.sector.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[LSs.sector.midsec];
    if AZ <= LMsec.floorheight then
      result := TSlopeRoutines.P_FloorHeight(LSs.sector, AX, AY)
    else
      result := LMsec.ceilingheight;
  end
  else
    result := TSlopeRoutines.P_FloorHeight(LSs.sector, AX, AY);
end;

//==============================================================================
//
// P_3dCeilingHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dCeilingHeight(const AX, AY, AZ: fixed_t): fixed_t;
var
  LSs: Psubsector_t;
  LMsec: Psector_t;
begin
  LSs := TRendererMain.R_PointInSubsector(AX, AY);
  if LSs.sector.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[LSs.sector.midsec];
    if AZ > LMsec.floorheight then
      result := TSlopeRoutines.P_CeilingHeight(LSs.sector, AX, AY)
    else
      result := LMsec.floorheight;
  end
  else
    result := TSlopeRoutines.P_CeilingHeight(LSs.sector, AX, AY);
end;

//==============================================================================
//
// P_3dFloorHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dFloorHeight(const AM: Pmobj_t): fixed_t;
begin
  result := P_3dFloorHeight(AM.x, AM.y, AM.z);
end;

//==============================================================================
//
// P_3dCeilingHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dCeilingHeight(const AM: Pmobj_t): fixed_t;
begin
  result := P_3dCeilingHeight(AM.x, AM.y, AM.z);
end;

//==============================================================================
//
// P_3dFloorHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dFloorHeight(const ASector: Psector_t; const AX, AY, AZ: fixed_t): fixed_t;
var
  LMsec: Psector_t;
begin
  if ASector.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[ASector.midsec];
    if AZ <= LMsec.floorheight then
      result := TSlopeRoutines.P_FloorHeight(ASector, AX, AY)
    else
      result := LMsec.ceilingheight;
  end
  else
    result := TSlopeRoutines.P_FloorHeight(ASector, AX, AY);
end;

//==============================================================================
//
// P_3dCeilingHeight
//
//==============================================================================
class function T3dFloorRoutines.P_3dCeilingHeight(const ASector: Psector_t; const AX, AY, AZ: fixed_t): fixed_t;
var
  LMsec: Psector_t;
begin
  if ASector.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[ASector.midsec];
    if AZ > LMsec.floorheight then
      result := TSlopeRoutines.P_CeilingHeight(ASector, AX, AY)
    else
      result := LMsec.floorheight;
  end
  else
    result := TSlopeRoutines.P_CeilingHeight(ASector, AX, AY);
end;

//==============================================================================
//
// P_PtInSolidFloor2
//
//==============================================================================
class function T3dFloorRoutines.P_PtInSolidFloor2(const AX, AY, AZ: fixed_t; const ARadious: fixed_t): boolean;
var
  LS: Psubsector_t;
  LSec: Psector_t;
begin
  LS := TRendererMain.R_PointInSubsector(AX, AY);
  if LS.sector.midsec >= 0 then
  begin
    LSec := @TSetupBaseRoutines.sectors[LS.sector.midsec];
    result := (AZ >= LSec.floorheight - ARadious) and (AZ <= LSec.ceilingheight + ARadious);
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
  LI: integer;
  LS, LSec: integer;
begin
  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    case TSetupBaseRoutines.lines[LI].special of
      // JVAL: Middle sector (3d floor)
{$IFDEF HEXEN}
      253:
{$ELSE}
      281:
{$ENDIF}
        begin
          LSec := TDelphiRoutines.pDiff(TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[LI].sidenum[0]].sector, TSetupBaseRoutines.sectors, SizeOf(sector_t));
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(@TSetupBaseRoutines.lines[LI], LS) >= 0 do
          begin
            TSetupBaseRoutines.sectors[LS].midsec := LSec;
            TSetupBaseRoutines.sectors[LS].midline := LI;
          end;
        end;
    end;
  end;

end;

end.

