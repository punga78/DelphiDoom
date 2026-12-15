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
//  Searches in the sectors and the lines around a sector (BOOM, jff 2/3/98):
//  next lowest and highest floor and ceiling, shortest texture, model sector.
//
//  Same code in Doom and Strife (issue #185, step 2g): one copy in Base, compiled
//  by the projects of those two games only.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit DelphiDoom.Engine.World.SectorSearch;

{$I Doom32.inc}

interface

uses
  m_fixed,
  r_defs,
  p_spec_h;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TSectorSearchRoutines = class sealed
  strict private
    /// <summary>The sector on a side of a line of a sector</summary>
    class function getSector(ACurrentSector: integer; ALine: integer; ASide: integer): Psector_t; static;
  public
    // JVAL: BOOM compatibility
    /// <summary>True when a movement of the given special is active on the sector</summary>
    class function P_SectorActive(const ASpecial: special_e; const ASec: Psector_t): boolean; static;
    /// <summary>The next floor height of the neighbours below the given one</summary>
    class function P_FindNextLowestFloor(ASec: Psector_t; ACurrentheight: fixed_t): fixed_t; static;
    /// <summary>The next ceiling height of the neighbours below the given one</summary>
    class function P_FindNextLowestCeiling(ASec: Psector_t; ACurrentheight: fixed_t): fixed_t; static;
    /// <summary>The next ceiling height of the neighbours above the given one</summary>
    class function P_FindNextHighestCeiling(ASec: Psector_t; ACurrentheight: fixed_t): fixed_t; static;
    /// <summary>Height of the shortest lower texture around the sector</summary>
    class function P_FindShortestTextureAround(ASecnum: integer): fixed_t; static;
    /// <summary>Height of the shortest upper texture around the sector</summary>
    class function P_FindShortestUpperAround(ASecnum: integer): fixed_t; static;
    /// <summary>The neighbour sector with the given floor height</summary>
    class function P_FindModelFloorSector(AFloordestheight: fixed_t; ASecnum: integer): Psector_t; static;
    /// <summary>The neighbour sector with the given ceiling height</summary>
    class function P_FindModelCeilingSector(ACeildestheight: fixed_t; ASecnum: integer): Psector_t; static;
    /// <summary>The next line with the tag of the line, -1 when there are no more</summary>
    class function P_FindLineFromLineTag2(ALine: Pline_t; var AStart: integer): integer; static;
  end;

implementation

uses
  d_delphi,
  g_game,
  r_data,
  p_setup,
  p_spec;

//==============================================================================
//
// getSector()
// Will return a sector_t*
//  given the number of the current sector,
//  the line number and the side (0/1) that you want.
//
//==============================================================================
class function TSectorSearchRoutines.getSector(ACurrentSector: integer; ALine: integer; ASide: integer): Psector_t;
var
  LSidenum: integer;
begin
  LSidenum := (TSetupBaseRoutines.sectors[ACurrentSector].lines[ALine]).sidenum[ASide];
  if LSidenum >= 0 then
    result := TSetupBaseRoutines.sides[LSidenum].sector
  else
    result := nil;
end;

//==============================================================================
// P_SectorActive
//
// JVAL: BOOM compatibility
//
//==============================================================================
class function TSectorSearchRoutines.P_SectorActive(const ASpecial: special_e; const ASec: Psector_t): boolean;
begin
  case ASpecial of
    floor_special: result := Assigned(ASec.floordata);
    ceiling_special: result := Assigned(ASec.ceilingdata);
    lighting_special:  result := Assigned(ASec.lightingdata);
  else
    result := false;
  end;
end;

//==============================================================================
//
// P_FindNextLowestFloor()
//
// Passed a sector and a floor height, returns the fixed point value
// of the largest floor height in a surrounding sector smaller than
// the floor height passed. If no such height exists the floorheight
// passed is returned.
//
// jff 02/03/98 Twiddled Lee's P_FindNextHighestFloor to make this
//
// JVAL BOOM compatibility
//
//==============================================================================
class function TSectorSearchRoutines.P_FindNextLowestFloor(ASec: Psector_t; ACurrentheight: fixed_t): fixed_t;
var
  LOther: Psector_t;
  LI: integer;
begin
  LI := 0;
  while LI < ASec.linecount - 1 do
  begin
    LOther := TSpecBaseRoutines.getNextSector(ASec.lines[LI], ASec);
    if (Assigned(LOther)) and (LOther.floorheight < ACurrentheight) then
    begin
      result := LOther.floorheight;
      inc(LI);
      while LI < ASec.linecount do
      begin
        LOther := TSpecBaseRoutines.getNextSector(ASec.lines[LI], ASec);
        if Assigned(LOther) then
          if (LOther.floorheight > result) and (LOther.floorheight < ACurrentheight) then
            result := LOther.floorheight;
        inc(LI);
      end;
      exit;
    end;
    inc(LI);
  end;
  result := ACurrentheight;
end;

//==============================================================================
//
// P_FindNextLowestCeiling()
//
// Passed a sector and a ceiling height, returns the fixed point value
// of the largest ceiling height in a surrounding sector smaller than
// the ceiling height passed. If no such height exists the ceiling height
// passed is returned.
//
// jff 02/03/98 Twiddled Lee's P_FindNextHighestFloor to make this
//
// JVAL BOOM compatibility
//
//==============================================================================
class function TSectorSearchRoutines.P_FindNextLowestCeiling(ASec: Psector_t; ACurrentheight: fixed_t): fixed_t;
var
  LOther: Psector_t;
  LI: integer;
begin
  LI := 0;
  while LI < ASec.linecount - 1 do
  begin
    LOther := TSpecBaseRoutines.getNextSector(ASec.lines[LI], ASec);
    if (Assigned(LOther)) and (LOther.ceilingheight < ACurrentheight) then
    begin
      result := LOther.ceilingheight;
      inc(LI);
      while LI < ASec.linecount do
      begin
        LOther := TSpecBaseRoutines.getNextSector(ASec.lines[LI], ASec);
        if Assigned(LOther) then
          if (LOther.ceilingheight > result) and (LOther.ceilingheight < ACurrentheight) then
            result := LOther.ceilingheight;
        inc(LI);
      end;
      exit;
    end;
    inc(LI);
  end;
  result := ACurrentheight;
end;

//==============================================================================
//
// P_FindNextHighestCeiling()
//
// Passed a sector and a ceiling height, returns the fixed point value
// of the smallest ceiling height in a surrounding sector larger than
// the ceiling height passed. If no such height exists the ceiling height
// passed is returned.
//
// jff 02/03/98 Twiddled Lee's P_FindNextHighestFloor to make this
//
// JVAL BOOM compatibility
//
//==============================================================================
class function TSectorSearchRoutines.P_FindNextHighestCeiling(ASec: Psector_t; ACurrentheight: fixed_t): fixed_t;
var
  LOther: Psector_t;
  LI: integer;
begin
  LI := 0;
  while LI < ASec.linecount - 1 do
  begin
    LOther := TSpecBaseRoutines.getNextSector(ASec.lines[LI], ASec);
    if (Assigned(LOther)) and (LOther.ceilingheight > ACurrentheight) then
    begin
      result := LOther.ceilingheight;
      inc(LI);
      while LI < ASec.linecount do
      begin
        LOther := TSpecBaseRoutines.getNextSector(ASec.lines[LI], ASec);
        if Assigned(LOther) then
          if (LOther.ceilingheight < result) and (LOther.ceilingheight > ACurrentheight) then
            result := LOther.ceilingheight;
        inc(LI);
      end;
      exit;
    end;
    inc(LI);
  end;
  result := ACurrentheight;
end;

//==============================================================================
//
// P_FindShortestTextureAround()
//
// Passed a sector number, returns the shortest lower texture on a
// linedef bounding the sector.
//
// Note: If no lower texture exists 32000*FRACUNIT is returned.
//       but if compatibility then MAXINT is returned
//
// jff 02/03/98 Add routine to find shortest lower texture
//
// JVAL BOOM compatibility
//
//==============================================================================
class function TSectorSearchRoutines.P_FindShortestTextureAround(ASecnum: integer): fixed_t;
var
  LSide: Pside_t;
  LI: integer;
  LSec: Psector_t;
begin
  LSec := @TSetupBaseRoutines.sectors[ASecnum];

  result := 32000 * FRACUNIT; //jff 3/13/98 prevent overflow in height calcs

  for LI := 0 to LSec.linecount - 1 do
    if TSpecBaseRoutines.twoSidedS(LSec, LI) then
    begin
      LSide := TSpecBaseRoutines.getSide(ASecnum, LI, 0);
      if LSide.bottomtexture > 0 then  //jff 8/14/98 texture 0 is a placeholder
        if TRendererData.textureheight[LSide.bottomtexture] < result then
          result := TRendererData.textureheight[LSide.bottomtexture];
      LSide := TSpecBaseRoutines.getSide(ASecnum, LI, 1);
      if LSide.bottomtexture > 0 then  //jff 8/14/98 texture 0 is a placeholder
        if TRendererData.textureheight[LSide.bottomtexture] < result then
          result := TRendererData.textureheight[LSide.bottomtexture];
    end;

end;

//==============================================================================
//
// P_FindShortestUpperAround()
//
// Passed a sector number, returns the shortest upper texture on a
// linedef bounding the sector.
//
// Note: If no upper texture exists 32000*FRACUNIT is returned.
//       but if compatibility then MAXINT is returned
//
// jff 03/20/98 Add routine to find shortest upper texture
//
// JVAL BOOM compatibility
//
//==============================================================================
class function TSectorSearchRoutines.P_FindShortestUpperAround(ASecnum: integer): fixed_t;
var
  LSide: Pside_t;
  LI: integer;
  LSec: Psector_t;
begin
  LSec := @TSetupBaseRoutines.sectors[ASecnum];

  result := 32000 * FRACUNIT; //jff 3/13/98 prevent overflow in height calcs

  for LI := 0 to LSec.linecount - 1 do
    if TSpecBaseRoutines.twoSidedS(LSec, LI) then
    begin
      LSide := TSpecBaseRoutines.getSide(ASecnum, LI, 0);
      if LSide.toptexture > 0 then  //jff 8/14/98 texture 0 is a placeholder
        if TRendererData.textureheight[LSide.toptexture] < result then
          result := TRendererData.textureheight[LSide.toptexture];
      LSide := TSpecBaseRoutines.getSide(ASecnum, LI, 1);
      if LSide.toptexture > 0 then  //jff 8/14/98 texture 0 is a placeholder
        if TRendererData.textureheight[LSide.toptexture] < result then
          result := TRendererData.textureheight[LSide.toptexture];
    end;

end;

//==============================================================================
//
// P_FindModelFloorSector()
//
// Passed a floor height and a sector number, return a pointer to a
// a sector with that floor height across the lowest numbered two sided
// line surrounding the sector.
//
// Note: If no sector at that height bounds the sector passed, return NULL
//
// jff 02/03/98 Add routine to find numeric model floor
//  around a sector specified by sector number
// jff 3/14/98 change first parameter to plain height to allow call
//  from routine not using floormove_t
//
// JVAL BOOM compatibility
//
//==============================================================================
class function TSectorSearchRoutines.P_FindModelFloorSector(AFloordestheight: fixed_t; ASecnum: integer): Psector_t;
var
  LI: integer;
  LLinecount: integer;

  function _getLcount(const ASec: Psector_t): integer;
  begin
    if TGameRoutines.G_NeedsCompatibilityMode and (ASec.linecount < LLinecount) then
      result := ASec.linecount
    else
      result := LLinecount;
  end;

begin
  result := @TSetupBaseRoutines.sectors[ASecnum]; //jff 3/2/98 woops! better do this
  //jff 5/23/98 don't disturb sec->linecount while searching
  // but allow early exit in old demos
  LLinecount := result.linecount;
  LI := 0;
  while LI < _getLcount(result) do
  begin
    if TSpecBaseRoutines.twoSided(ASecnum, LI) then
    begin
      if TDelphiRoutines.pDiff(TSpecBaseRoutines.getSide(ASecnum, LI, 0).sector, TSetupBaseRoutines.sectors, SizeOf(sector_t)) = ASecnum then
        result := TSectorSearchRoutines.getSector(ASecnum, LI, 1)
      else
        result := TSectorSearchRoutines.getSector(ASecnum, LI, 0);

      if Assigned(result) then
        if result.floorheight = AFloordestheight then
          exit;
    end;
    inc(LI);
  end;
  result := nil;
end;

//==============================================================================
//
// P_FindModelCeilingSector()
//
// Passed a ceiling height and a sector number, return a pointer to a
// a sector with that ceiling height across the lowest numbered two sided
// line surrounding the sector.
//
// Note: If no sector at that height bounds the sector passed, return NULL
//
// jff 02/03/98 Add routine to find numeric model ceiling
//  around a sector specified by sector number
//  used only from generalized ceiling types
// jff 3/14/98 change first parameter to plain height to allow call
//  from routine not using ceiling_t
//
// JVAL BOOM compatibility
//
//==============================================================================
class function TSectorSearchRoutines.P_FindModelCeilingSector(ACeildestheight: fixed_t; ASecnum: integer): Psector_t;
var
  LI: integer;
  LLinecount: integer;

  function _getLcount(const ASec: Psector_t): integer;
  begin
    if TGameRoutines.G_NeedsCompatibilityMode and (ASec.linecount < LLinecount) then
      result := ASec.linecount
    else
      result := LLinecount;
  end;

begin
  result := @TSetupBaseRoutines.sectors[ASecnum]; //jff 3/2/98 woops! better do this
  //jff 5/23/98 don't disturb sec->linecount while searching
  // but allow early exit in old demos
  LLinecount := result.linecount;
  LI := 0;
  while LI < _getLcount(result) do
  begin
    if TSpecBaseRoutines.twoSided(ASecnum, LI) then
    begin
      if TDelphiRoutines.pDiff(TSpecBaseRoutines.getSide(ASecnum, LI, 0).sector, TSetupBaseRoutines.sectors, SizeOf(sector_t)) = ASecnum then
        result := TSectorSearchRoutines.getSector(ASecnum, LI, 1)
      else
        result := TSectorSearchRoutines.getSector(ASecnum, LI, 0);

      if Assigned(result) then
        if result.ceilingheight = ACeildestheight then
          exit;
    end;
    inc(LI);
  end;
  result := nil;
end;

//==============================================================================
//
// P_FindLineFromLineTag2
//
//==============================================================================
class function TSectorSearchRoutines.P_FindLineFromLineTag2(ALine: Pline_t; var AStart: integer): integer;
var
  LI: integer;
begin
  for LI := AStart + 1 to TSetupBaseRoutines.numlines - 1 do
    if TSetupBaseRoutines.lines[LI].tag = ALine.tag then
    begin
      result := LI;
      AStart := result;
      exit;
    end;

  result := -1;
  AStart := -1;
end;

end.
