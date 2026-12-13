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
//
// DESCRIPTION:
//  Simple basic typedefs, isolated here to make it easier
//   separating modules.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit doomtype;

{$I Doom32.inc}

interface

const
  MAXINT = $7fffffff;
  MININT = integer($80000000);
  MAXSHORT = $7fff;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TEngineSmallIntRoutines = class sealed
  public
    /// <summary>
    ///   A 16 bit index of the WAD read as unsigned, keeping -1
    /// </summary>
    class function smallintwarp1(var AValue: Smallint): integer; static;
    /// <summary>
    ///   A 16 bit index of the WAD read as unsigned
    /// </summary>
    class function smallintwarp2(var AValue: Smallint): integer; static;
  end;


implementation

//==============================================================================
//
// smallintwarp1
//
//==============================================================================
class function TEngineSmallIntRoutines.smallintwarp1(var AValue: Smallint): integer;
begin
  if AValue = -1 then
    result := -1
  else
    Result := PWord(@AValue)^;
end;

//==============================================================================
//
// smallintwarp2
//
//==============================================================================
class function TEngineSmallIntRoutines.smallintwarp2(var AValue: Smallint): integer;
begin
  Result := PWord(@AValue)^;
end;

end.

