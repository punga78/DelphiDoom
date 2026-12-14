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
//  Implements special effects:
//  Texture animation, height or lighting changes
//   according to adjacent sectors, respective
//   utility functions, etc.
//  Line Tag handling. Line and Sector triggers.
//
//  One copy for the four games (issue #185, step 2g). The types of the
//  specials (the thinker records, the enumerations) are in the unit p_spec_h
//  of the folder of the game; what a game does differently is in
//  TSpecGameRules, the class of the unit DelphiDoom.Engine.World.SpecRules of
//  the folder of the game (chosen by the project: static calls, no virtual
//  call and no interface), together with the routines that only that game has.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_spec;

{$I Doom32.inc}

interface

uses
  m_fixed,
  r_defs;

//
// P_FindNextHighestFloor
// FIND NEXT HIGHEST FLOOR IN SURROUNDING SECTORS
// Note: this should be doable w/o a fixed array.

// 20 adjoining sectors max!  // JVAL changed to 64
const
  MAX_ADJOINING_SECTORS = 64; // JVAL was = 20

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TSpecBaseRoutines = class sealed
  public
    // getSide()
    // Will return a side_t*
    // given the number of the current sector,
    // the line number, and the side (0/1) that you want.
    /// <summary>The side of a line of a sector</summary>
    class function getSide(ACurrentSector: integer; ALine: integer; ASide: integer): Pside_t; static;
    // twoSided()
    // Given the sector number and the line number,
    // it will tell you whether the line is two-sided or not.
    /// <summary>True when the line of the sector has two sides</summary>
    class function twoSided(ASector: integer; ALine: integer): boolean; static;
    /// <summary>True when the line has two sides</summary>
    class function twoSidedS(ASector: Psector_t; ALine: integer): boolean; static;
    // getNextSector()
    // Return sector_t * of sector next to current.
    // NULL if not two-sided line
    /// <summary>The sector on the other side of a line, nil when there is none</summary>
    class function getNextSector(ALine: Pline_t; ASec: Psector_t): Psector_t; static;
    // P_FindLowestFloorSurrounding()
    // FIND LOWEST FLOOR HEIGHT IN SURROUNDING SECTORS
    /// <summary>Lowest floor height of the sector and its neighbours</summary>
    class function P_FindLowestFloorSurrounding(ASec: Psector_t): fixed_t; static;
    // P_FindHighestFloorSurrounding()
    // FIND HIGHEST FLOOR HEIGHT IN SURROUNDING SECTORS
    /// <summary>Highest floor height of the neighbours of the sector</summary>
    class function P_FindHighestFloorSurrounding(ASec: Psector_t): fixed_t; static;
    // FIND NEXT HIGHEST FLOOR IN SURROUNDING SECTORS
    /// <summary>The next floor height of the neighbours above the given one</summary>
    class function P_FindNextHighestFloor(ASec: Psector_t; ACurrentheight: integer): fixed_t; static;
    // P_FindLowestCeilingSurrounding()
    // FIND LOWEST CEILING IN THE SURROUNDING SECTORS
    /// <summary>Lowest ceiling height of the neighbours of the sector</summary>
    class function P_FindLowestCeilingSurrounding(ASec: Psector_t): fixed_t; static;
    // P_FindHighestCeilingSurrounding()
    // FIND HIGHEST CEILING IN THE SURROUNDING SECTORS
    /// <summary>Highest ceiling height of the neighbours of the sector</summary>
    class function P_FindHighestCeilingSurrounding(ASec: Psector_t): fixed_t; static;
    // RETURN NEXT SECTOR # THAT LINE TAG REFERS TO
    /// <summary>The next sector with the tag of the line, -1 when there are no more</summary>
    class function P_FindSectorFromLineTag(ALine: Pline_t; AStart: integer): integer; static;
    /// <summary>As P_FindSectorFromLineTag, keyed by the second tag of the games</summary>
    class function P_FindSectorFromLineTag2(ALine: Pline_t; var AStart: integer): integer; static;
  end;

implementation

uses
  d_delphi,
  doomdata,
  i_system,
  p_setup,
  DelphiDoom.Engine.World.SpecRules;

//==============================================================================
//
// getSide
//
//==============================================================================
class function TSpecBaseRoutines.getSide(ACurrentSector: integer; ALine: integer; ASide: integer): Pside_t;
begin
  result := @TSetupBaseRoutines.sides[(TSetupBaseRoutines.sectors[ACurrentSector].lines[ALine]).sidenum[ASide]];
end;

//==============================================================================
//
// twoSided
//
//==============================================================================
class function TSpecBaseRoutines.twoSided(ASector: integer; ALine: integer): boolean;
begin
  if TSpecGameRules.TwoSidedByFlag then
    result := TSetupBaseRoutines.sectors[ASector].lines[ALine].flags and ML_TWOSIDED <> 0
  else
    result := TSetupBaseRoutines.sectors[ASector].lines[ALine].sidenum[1] <> -1;
end;

//==============================================================================
//
// twoSidedS
//
//==============================================================================
class function TSpecBaseRoutines.twoSidedS(ASector: Psector_t; ALine: integer): boolean;
begin
  result := ASector.lines[ALine].sidenum[1] <> -1;
end;

//==============================================================================
//
// getNextSector
//
//==============================================================================
class function TSpecBaseRoutines.getNextSector(ALine: Pline_t; ASec: Psector_t): Psector_t;
var
  LOldcompatibility: boolean;
begin
  LOldcompatibility := TSpecGameRules.NextSectorCompatible;
  if LOldcompatibility then
  begin
    if ALine.flags and ML_TWOSIDED = 0 then
    begin
      result := nil;
      exit;
    end;
  end;

  if ALine.frontsector = ASec then
  begin
    if LOldcompatibility or (ALine.backsector <> ASec) then
      result := ALine.backsector
    else
      result := nil;
    exit;
  end;

  result := ALine.frontsector;
end;

//==============================================================================
//
// P_FindLowestFloorSurrounding
//
//==============================================================================
class function TSpecBaseRoutines.P_FindLowestFloorSurrounding(ASec: Psector_t): fixed_t;
var
  LI: integer;
  LCheck: Pline_t;
  LOther: Psector_t;
begin
  result := ASec.floorheight;

  for LI := 0 to ASec.linecount - 1 do
  begin
    LCheck := ASec.lines[LI];
    LOther := getNextSector(LCheck, ASec);

    if Assigned(LOther) then
      if LOther.floorheight < result then
        result := LOther.floorheight;
  end;
end;

//==============================================================================
//
// P_FindHighestFloorSurrounding
//
//==============================================================================
class function TSpecBaseRoutines.P_FindHighestFloorSurrounding(ASec: Psector_t): fixed_t;
var
  LI: integer;
  LCheck: Pline_t;
  LOther: Psector_t;
begin
  result := TSpecGameRules.HighestFloorStart;

  for LI := 0 to ASec.linecount - 1 do
  begin
    LCheck := ASec.lines[LI];
    LOther := getNextSector(LCheck, ASec);

    if Assigned(LOther) then
      if LOther.floorheight > result then
        result := LOther.floorheight;
  end;
end;

//==============================================================================
//
// P_FindNextHighestFloor
//
//==============================================================================
class function TSpecBaseRoutines.P_FindNextHighestFloor(ASec: Psector_t; ACurrentheight: integer): fixed_t;
var
  LI: integer;
  LH: integer;
  LCheck: Pline_t;
  LOther: Psector_t;
  LHeight: fixed_t;
  LHeightlist: array[0..MAX_ADJOINING_SECTORS] of fixed_t;
  LMaxsecs: integer;
begin
  LMaxsecs := TSpecGameRules.AdjoiningSectorsLimit;
  LHeight := ACurrentheight;

  LH := 0;
  for LI := 0 to ASec.linecount - 1 do
  begin
    LCheck := ASec.lines[LI];
    LOther := getNextSector(LCheck, ASec);

    if Assigned(LOther) then
    begin
      if LOther.floorheight > LHeight then
      begin
        LHeightlist[LH] := LOther.floorheight;
        inc(LH);
      end;

      // Check for overflow. Exit.
      if LH >= LMaxsecs then
      begin
        I_Warning('P_FindNextHighestFloor(): Sector with more than %d adjoining sectors.'#13#10, [LMaxsecs]);
        break;
      end;
    end;
  end;

  // Find lowest height in list
  if LH = 0 then
  begin
    result := ACurrentheight;
    exit;
  end;

  result := LHeightlist[0];

  // Range checking?
  for LI := 1 to LH - 1 do
    if LHeightlist[LI] < result then
      result := LHeightlist[LI];
end;

//==============================================================================
//
// P_FindLowestCeilingSurrounding
//
//==============================================================================
class function TSpecBaseRoutines.P_FindLowestCeilingSurrounding(ASec: Psector_t): fixed_t;
var
  LI: integer;
  LCheck: Pline_t;
  LOther: Psector_t;
begin
  result := TSpecGameRules.LowestCeilingStart;

  for LI := 0 to ASec.linecount - 1 do
  begin
    LCheck := ASec.lines[LI];
    LOther := getNextSector(LCheck, ASec);

    if Assigned(LOther) then
      if LOther.ceilingheight < result then
        result := LOther.ceilingheight;
  end;
end;

//==============================================================================
//
// P_FindHighestCeilingSurrounding
//
//==============================================================================
class function TSpecBaseRoutines.P_FindHighestCeilingSurrounding(ASec: Psector_t): fixed_t;
var
  LI: integer;
  LCheck: Pline_t;
  LOther: Psector_t;
begin
  result := TSpecGameRules.HighestCeilingStart;

  for LI := 0 to ASec.linecount - 1 do
  begin
    LCheck := ASec.lines[LI];
    LOther := getNextSector(LCheck, ASec);

    if Assigned(LOther) then
      if LOther.ceilingheight > result then
        result := LOther.ceilingheight;
  end;
end;

//==============================================================================
//
// P_FindSectorFromLineTag
//
//==============================================================================
class function TSpecBaseRoutines.P_FindSectorFromLineTag(ALine: Pline_t; AStart: integer): integer;
var
  LI: integer;
  LTag: integer;
begin
  LTag := TSpecGameRules.LineSectorTag(ALine);
  for LI := AStart + 1 to TSetupBaseRoutines.numsectors - 1 do
    if TSetupBaseRoutines.sectors[LI].tag = LTag then
    begin
      result := LI;
      exit;
    end;

  result := -1;
end;

//==============================================================================
//
// P_FindSectorFromLineTag2
//
//==============================================================================
class function TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine: Pline_t; var AStart: integer): integer;
var
  LI: integer;
  LTag: integer;
begin
  LTag := TSpecGameRules.LineSectorTag(ALine);
  for LI := AStart + 1 to TSetupBaseRoutines.numsectors - 1 do
    if TSetupBaseRoutines.sectors[LI].tag = LTag then
    begin
      result := LI;
      AStart := result;
      exit;
    end;

  result := -1;
  AStart := -1;
end;

end.
