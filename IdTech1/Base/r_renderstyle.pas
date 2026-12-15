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

unit r_renderstyle;

{$I Doom32.inc}

interface

type
  mobjrenderstyle_t = (
    mrs_normal, mrs_translucent, mrs_add, mrs_subtract, NUMMOBJRENDERSTYLES
  );

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererRenderStyles = class sealed
  public
    //==============================================================================
    //
    // R_GetRenderstyleForName
    //
    //==============================================================================
    /// <summary>Render style named AToken, normal when the name is unknown</summary>
    class function R_GetRenderstyleForName(const AToken: string): mobjrenderstyle_t; static;
  end;

implementation

uses
  d_delphi,
  deh_main;

//==============================================================================
//
// R_GetRenderstyleForName
//
//==============================================================================
class function TRendererRenderStyles.R_GetRenderstyleForName(const AToken: string): mobjrenderstyle_t;
var
  LCheck: string;
  LIdx: integer;
begin
  result := mrs_normal;

  LIdx := TDelphiRoutines.atoi(AToken, -1);
  if LIdx >= 0 then
    if LIdx < Ord(NUMMOBJRENDERSTYLES) then
    begin
      result := mobjrenderstyle_t(LIdx);
      exit;
    end;

  LCheck := TDelphiRoutines.strupper(AToken);
  if (LCheck = 'ADDITIVE') or (LCheck = 'ADD') then
  begin
    result := mrs_add;
    exit;
  end;

  if (LCheck = 'SUB') or (LCheck = 'SUBTRACT') or (LCheck = 'SUBTRACTIVE') then
  begin
    result := mrs_subtract;
    exit;
  end;

  LIdx := TDehMainRoutines.renderstyle_tokens.IndexOf(LCheck);
  if LIdx >= 0 then
  begin
    result := mobjrenderstyle_t(LIdx);
    exit;
  end;
end;

end.
