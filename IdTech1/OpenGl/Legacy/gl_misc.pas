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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_misc;

{$I Doom32.inc}

interface

//==============================================================================
//
// gl_f_max
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlMathRoutines = class sealed
  public
    /// <summary>Smaller of two integers</summary>
    class function gl_i_min(const AA, AB: integer): integer; static;
    /// <summary>Larger of two integers</summary>
    class function gl_i_max(const AA, AB: integer): integer; static;
  end;


implementation

//==============================================================================
//
// gl_i_min
//
//==============================================================================
class function TGlMathRoutines.gl_i_min(const AA, AB: integer): integer;
begin
  if AA > AB then
    result := AB
  else
    result := AA;
end;

//==============================================================================
//
// gl_i_max
//
//==============================================================================
class function TGlMathRoutines.gl_i_max(const AA, AB: integer): integer;
begin
  if AA > AB then
    result := AA
  else
    result := AB;
end;

end.

