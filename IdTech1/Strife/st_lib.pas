//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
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
//   The status bar widget code.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit st_lib;

interface

uses
  d_delphi,
// We are referring to patches.
  r_defs;

type
//
// Typedefs of widgets
//

// Number widget

  st_number_t = record
    // upper right-hand corner
    //  of the number (right-justified)
    x: integer;
    y: integer;

    // max # of digits in number
    width: integer;

    // last number value
    oldnum: integer;

    // pointer to current value
    num: PInteger;

    // list of patches for 0-9
    p: Ppatch_tPArray;

    // user data
    data: integer;

  end;
  Pst_number_t = ^st_number_t;

// Percent widget ("child" of number widget,
//  or, more precisely, contains a number widget.)
  st_percent_t = record
    // number information
    n: st_number_t;

    // percent sign graphic
    p: Ppatch_t;
  end;

// Multiple Icon widget
  st_multicon_t = record
    // center-justified location of icons
    x: integer;
    y: integer;

    // last icon number
    oldinum: integer;

    // pointer to current icon
    inum: PInteger;

    // list of icons
    p: Ppatch_tPArray;

    // user data
    data: integer;
  end;

// Binary Icon widget

  st_binicon_t = record
    // center-justified location of icon
    x: integer;
    y: integer;

    // last icon value
    oldval: boolean;

    // pointer to current icon status
    val: PBoolean;

    p: Ppatch_t;   // icon
    data: integer; // user data
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TStatusLibRoutines = class sealed
  public
{$WRITEABLECONST ON}
    const
      largeammo: integer = 1994; // means "n/a"
{$WRITEABLECONST OFF}
  public
    //==============================================================================
    // STlib_init
    //
    // Widget creation, access, and update routines
    //
    // Initializes widget library.
    // More precisely, initialize STMINUS,
    //  everything else is done somewhere else.
    //
    //==============================================================================
    /// <summary>Loads the minus sign patch (STCFN045) used by the number widgets of the status bar.</summary>
    class procedure STlib_init; static;

    //==============================================================================
    // STlib_initNum
    //
    // Number widget routines
    //
    //==============================================================================
    /// <summary>
    ///   Initializes a number widget with its position, width, digit patches and the pointer to the value it displays.
    /// </summary>
    class procedure STlib_initNum(n: Pst_number_t; x, y: integer; pl: Ppatch_tPArray;
      num: PInteger; width: integer); static;

    //==============================================================================
    //
    // STlib_drawNumPositive
    //
    //==============================================================================
    /// <summary>Draws a number widget, showing zero instead of a negative value.</summary>
    class procedure STlib_drawNumPositive(n: Pst_number_t; screen: integer; transparent: boolean); static;
  end;


implementation

uses
  z_zone,
  v_data,
  v_video,
  w_wad;

//
// Hack display negative frags.
//  Loads and store the stminus lump.
//
type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TStatusLibData = class sealed
  public
    class var
      sttminus: Ppatch_t;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TStatusLibLocalRoutines = class sealed
  public
    class procedure STlib_drawNum(n: Pst_number_t; screen: integer; transparent: boolean); static;
  end;

//==============================================================================
//
// STlib_init
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_init;
begin
  TStatusLibData.sttminus := TWadRoutines.W_CacheLumpName('STCFN045', PU_STATIC);
end;

//==============================================================================
// STlib_initNum
//
// ?
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_initNum(n: Pst_number_t; x, y: integer; pl: Ppatch_tPArray;
  num: PInteger; width: integer);
begin
  n.x := x;
  n.y := y;
  n.oldnum := 0;
  n.width := width;
  n.num := num;
  n.p := pl;
end;

//==============================================================================
// STlib_drawNum
//
// A fairly efficient way to draw a number
//  based on differences from the old number.
// Note: worth the trouble?
//
//==============================================================================
class procedure TStatusLibLocalRoutines.STlib_drawNum(n: Pst_number_t; screen: integer; transparent: boolean);
var
  numdigits: integer;
  num: integer;
  w: integer;
  x: integer;
  neg: boolean;
begin
  numdigits := n.width;
  num := n.num^;

  w := n.p[0].width;

  n.oldnum := num;

  neg := num < 0;

  if neg then
  begin
    if (numdigits = 2) and (num < -9) then
      num := -9
    else if (numdigits = 3) and (num < -99) then
      num := -99;

    num := -num;
  end;

  // if non-number, do not draw it
  if num = TStatusLibRoutines.largeammo then
    exit;

  x := n.x;

  // in the special case of 0, you draw 0
  if num = 0 then
    TVideoRoutines.V_DrawPatch(x - w, n.y, screen, n.p[0], screen = SCN_FG);

  // draw the new number
  while (num <> 0) and (numdigits <> 0) do
  begin
    x := x - w;
    TVideoRoutines.V_DrawPatch(x, n.y, screen, n.p[num mod 10], screen = SCN_FG);
    num := num div 10;
    dec(numdigits);
  end;

  // draw a minus sign if necessary
  if neg then
    TVideoRoutines.V_DrawPatch(x - 8, n.y, screen, TStatusLibData.sttminus, screen = SCN_FG);
end;

//==============================================================================
//
// STlib_drawNumPositive
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_drawNumPositive(n: Pst_number_t; screen: integer; transparent: boolean);
var
  zero: st_number_t;
  n1: integer;
begin
  if n.num^ >= 0 then
    TStatusLibLocalRoutines.STlib_drawNum(n, screen, transparent)
  else
  begin
    zero := n^;
    n1 := 0;
    zero.num := @n1;
    TStatusLibLocalRoutines.STlib_drawNum(@zero, screen, transparent);
  end;
end;

end.

