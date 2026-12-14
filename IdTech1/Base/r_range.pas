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
//  Range struct definition and funcs.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_range;

{$I Doom32.inc}

interface

type
//
// midsiderange_t // JVAL 3d Floors
//
  midsiderange_t = record // stile-ok: S06 nome storico
    count: integer;
    floorheight: array[0..1] of integer;
    ceilingheight: array[0..1] of integer;
    lightlevel: array[0..1] of NativeInt; // in the 8 bit seg loop it carries a colormap pointer (#40)
    fog: array[0..1] of boolean;  // JVAL: Mars fog sectors
  end;
  Pmidsiderange_t = ^midsiderange_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererRanges = class sealed // stile-ok: S05 record storici della unit
  public
    //==============================================================================
    //
    // R_SubtractRange
    //
    //==============================================================================
    /// <summary>Subtracts the second floor and ceiling range from the first, leaving up to two ranges</summary>
    class procedure R_SubtractRange(const AFloorheight1, ACeilingheight1: integer; const ALightlevel1: NativeInt;
                              const AFloorheight2, ACeilingheight2: integer; const ALightlevel2: NativeInt;
                              const AR: Pmidsiderange_t; var ATotalclip: boolean); static;
  end;

implementation

uses
  d_delphi,
  r_column; // JVAL: Mars fog sectors

//==============================================================================
// R_SubtractRange
//
// Subtract range ceil2 - floor2 from range ceil1 - floor1
// Note floor is greater from ceiling :)
//
//==============================================================================
class procedure TRendererRanges.R_SubtractRange(const AFloorheight1, ACeilingheight1: integer; const ALightlevel1: NativeInt;
                          const AFloorheight2, ACeilingheight2: integer; const ALightlevel2: NativeInt;
                          const AR: Pmidsiderange_t; var ATotalclip: boolean);
begin
  AR.floorheight[0] := TDelphiRoutines.MinI(ACeilingheight2, AFloorheight1);
  AR.ceilingheight[0] := ACeilingheight1;
  AR.lightlevel[0] := ALightlevel1;
  AR.fog[0] := TRendererColumnDrawers.dc_fog; // JVAL: Mars fog sectors
  if ACeilingheight2 > AFloorheight2 then
  begin
    AR.floorheight[1] := 0;
    AR.ceilingheight[1] := 1;
    AR.lightlevel[1] := ALightlevel1;
    AR.fog[1] := TRendererColumnDrawers.dc_fog; // JVAL: Mars fog sectors
    ATotalclip := true;
  end
  else
  begin
    AR.floorheight[1] := AFloorheight1;
    AR.ceilingheight[1] := TDelphiRoutines.MaxI(ACeilingheight1, AFloorheight2);
    AR.lightlevel[1] := ALightlevel2;
    AR.fog[1] := TRendererColumnDrawers.dc_fog2;  // JVAL: Mars fog sectors
    ATotalclip := AR.ceilingheight[1] > AR.floorheight[1];
  end;
  AR.count := 2;
end;

end.
