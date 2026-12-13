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

// Facade (issue #185, slice 1b): the search is IdTech1\Info\DelphiDoom.Info.SpriteStates

unit info_fnd;

{$I Doom32.inc}

interface

uses
  d_delphi;

//==============================================================================
//
// Info_FindStatesFromSprite
//
//==============================================================================
function Info_FindStatesFromSprite(const ASpriteName: string): TDNumberList;

type
  /// <summary>
  ///   Search routines of the info tables, as static methods
  ///   (issue #266): same unit, no virtual call and no interface. The old names stay as one line delegates
  /// </summary>
  TInfoFindRoutines = class sealed
  public
    /// <summary>
    ///   The numbers of the states that use the sprite; the caller frees the list
    /// </summary>
    class function Info_FindStatesFromSprite(const ASpriteName: string): TDNumberList; static;
  end;

implementation

uses
  info_common;

function Info_FindStatesFromSprite(const ASpriteName: string): TDNumberList;
begin
  Result := TInfoFindRoutines.Info_FindStatesFromSprite(ASpriteName);
end;

//==============================================================================
//
// Info_FindStatesFromSprite
//
//==============================================================================
class function TInfoFindRoutines.Info_FindStatesFromSprite(const ASpriteName: string): TDNumberList;
var
  LFound: TArray<Integer>;
  LIndex: integer;
begin
  result := TDNumberList.Create;
  LFound := Info_States.StatesFromSprite(ASpriteName);
  for LIndex := 0 to Length(LFound) - 1 do
    result.Add(LFound[LIndex]);
end;

end.
