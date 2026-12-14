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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  OpenGL Slopes
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_slopes;

{$I Doom32.inc}

interface

uses
  d_delphi,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlSlopeRoutines = class sealed
  strict private
    class function gld_ZatPointFloor(const AString: Psector_t; const AX, AY: float): float; static;
    class function gld_ZatPointCeiling(const AString: Psector_t; const AX, AY: float): float; static;
  public
    /// <summary>Height of the floor of a sector at a point, slopes included</summary>
    class function gld_FloorHeight(const ASec: Psector_t; const AX, AY: float): float; static;
    /// <summary>Height of the ceiling of a sector at a point, slopes included</summary>
    class function gld_CeilingHeight(const ASec: Psector_t; const AX, AY: float): float; static;
  end;


implementation

uses
  gl_defs;

//==============================================================================
//
// gld_ZatPointFloor
//
//==============================================================================
class function TGlSlopeRoutines.gld_ZatPointFloor(const AString: Psector_t; const AX, AY: float): float;
begin
  result := -(AString.fa * (-AX) + AString.fb * (AY) + AString.fd / MAP_COEFF) * AString.fic;
end;

//==============================================================================
//
// gld_ZatPointCeiling
//
//==============================================================================
class function TGlSlopeRoutines.gld_ZatPointCeiling(const AString: Psector_t; const AX, AY: float): float;
begin
  result := -(AString.ca * (-AX) + AString.cb * (AY) + AString.cd / MAP_COEFF) * AString.cic;
end;

//==============================================================================
//
// gld_FloorHeight
//
//==============================================================================
class function TGlSlopeRoutines.gld_FloorHeight(const ASec: Psector_t; const AX, AY: float): float;
begin
  if ASec.renderflags and SRF_SLOPEFLOOR <> 0 then
    result := TGlSlopeRoutines.gld_ZatPointFloor(ASec, AX, AY)
  else
    result := ASec.floorheight / MAP_SCALE;
end;

//==============================================================================
//
// gld_CeilingHeight
//
//==============================================================================
class function TGlSlopeRoutines.gld_CeilingHeight(const ASec: Psector_t; const AX, AY: float): float;
begin
  if ASec.renderflags and SRF_SLOPECEILING <> 0 then
    result := TGlSlopeRoutines.gld_ZatPointCeiling(ASec, AX, AY)
  else
    result := ASec.ceilingheight / MAP_SCALE;
end;

end.
