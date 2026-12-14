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

unit acs;
{$I Doom32.inc}

interface

//==============================================================================
//
// acc_isscriptlump
// True if the lump is the text of an ACS script (SCRIPT or SCRIPTS)
//
//==============================================================================
function acc_isscriptlump(const ALump: integer): boolean;

type
  /// <summary>
  ///   The routines of the unit acs as static methods with the names of the old free routines (issue #266): no virtual call
  ///   and no interface. The old names stay in the interface as delegates
  /// </summary>
  TAcsLumpRoutines = class sealed
  public
    /// <summary>True when the lump is the text of an ACS script (SCRIPT or SCRIPTS)</summary>
    class function acc_isscriptlump(const ALump: integer): boolean; static;
  end;

implementation

uses
  d_delphi,
  w_wad;

//==============================================================================
//
// acc_isscriptlump
//
//==============================================================================
class function TAcsLumpRoutines.acc_isscriptlump(const ALump: integer): boolean;
begin
  if TDelphiRoutines.IsIntegerInRange(ALump, 0, TWadRoutines.W_NumLumps - 1) then
    if (TWadRoutines.W_GetNameForNum(ALump) = 'SCRIPT') or (TWadRoutines.W_GetNameForNum(ALump) = 'SCRIPTS') then
    begin
      Result := TWadRoutines.W_LumpLength(ALump) > 8;
      Exit;
    end;
  Result := False;
end;

function acc_isscriptlump(const ALump: integer): boolean;
begin
  Result := TAcsLumpRoutines.acc_isscriptlump(ALump);
end;

end.