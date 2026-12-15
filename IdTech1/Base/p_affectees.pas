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

unit p_affectees;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TAffecteeRoutines = class sealed
  public
    /// <summary>Builds for every sector the list of the sectors that a change of its planes affects</summary>
    class procedure P_SetupSectorAffectees; static;
  end;

implementation

uses
  d_delphi,
  p_setup,
  r_defs,
  z_zone;

//==============================================================================
//
// P_SetupSectorAffectees
//
//==============================================================================
class procedure TAffecteeRoutines.P_SetupSectorAffectees;
var
  LL: TDStringList;
  LN: TDNumberList;
  LI, LJ: integer;
  LSec: Psector_t;
begin
  LL := TDStringList.Create;
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    LN := TDNumberList.Create;
    LN.Add(LI);
    LL.AddObject('', LN);
  end;

  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LI];
    if LSec.midsec >= 0 then
    begin
      LN := LL.Objects[LSec.midsec] as TDNumberList;
      if LN.IndexOf(LI) < 0 then
        LN.Add(LI);
    end;
    if Assigned(LSec.slopesec) then
    begin
      LN := LL.Objects[LSec.slopesec.iSectorID] as TDNumberList;
      if LN.IndexOf(LI) < 0 then
        LN.Add(LI);
    end;
  end;

  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LI];
    LN := LL.Objects[LI] as TDNumberList;
    LSec.num_saffectees := LN.Count;
    LSec.saffectees := TZoneRoutines.Z_Realloc(LSec.saffectees, LN.Count * SizeOf(Integer), PU_LEVEL, nil);
    for LJ := 0 to LN.Count - 1 do
      LSec.saffectees[LJ] := LN.Numbers[LJ];
  end;

  for LI := 0 to LL.Count - 1 do
    LL.Objects[LI].Free;
  LL.Free;
end;

end.
