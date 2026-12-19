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

    // pointer to boolean stating
    //  whether to update number
    _on: PBoolean;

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
  Pst_percent_t = ^st_percent_t;

// Multiple Icon widget
  st_multicon_t = record
    // center-justified location of icons
    x: integer;
    y: integer;

    // last icon number
    oldinum: integer;

    // pointer to current icon
    inum: PInteger;

    // pointer to boolean stating
    //  whether to update icon
    _on: PBoolean;

    // list of icons
    p: Ppatch_tPArray;

    // user data
    data: integer;
  end;
  Pst_multicon_t = ^st_multicon_t;

// Binary Icon widget

  st_binicon_t = record
    // center-justified location of icon
    x: integer;
    y: integer;

    // last icon value
    oldval: boolean;

    // pointer to current icon status
    val: PBoolean;

    // pointer to boolean
    //  stating whether to update icon
    _on: PBoolean;

    p: Ppatch_t;   // icon
    data: integer; // user data
  end;
  Pst_binicon_t = ^st_binicon_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TStatusLibRoutines = class sealed
  public
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old
    // variables, with no code at the start
    const
      largeammo: integer = 1994; // means "n/a"
      wide_stbar: integer = 320;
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
    /// <summary>
    ///   Initialises the status bar widget library: loads the minus sign patch of the number font (marking the game as
    ///   old version when STTMINUS is missing).
    /// </summary>
    class procedure STlib_init; static;

    //==============================================================================
    // STlib_initNum
    //
    // Number widget routines
    //
    //==============================================================================
    /// <summary>
    ///   Initialises a number widget: position, digit patches, the watched value, the visibility flag and the maximum
    ///   digit width.
    /// </summary>
    class procedure STlib_initNum(n: Pst_number_t; x, y: integer; pl: Ppatch_tPArray;
      num: PInteger; _on: PBoolean; width: integer); static;

    //==============================================================================
    //
    // STlib_updateNum
    //
    //==============================================================================
    /// <summary>Redraws a number widget when it is switched on (optionally with transparency).</summary>
    class procedure STlib_updateNum(n: Pst_number_t; transparent: boolean); static;

    //==============================================================================
    // STlib_initPercent
    //
    // Percent widget routines
    //
    //==============================================================================
    /// <summary>Initialises a percent widget: a three digit number widget followed by the percent sign patch.</summary>
    class procedure STlib_initPercent(p: Pst_percent_t; x, y: integer; pl: Ppatch_tPArray;
      num: PInteger; _on: PBoolean; percent: Ppatch_t); static;

    //==============================================================================
    //
    // STlib_updatePercent
    //
    //==============================================================================
    /// <summary>Redraws a percent widget: on refresh draws the percent sign, then updates the number.</summary>
    class procedure STlib_updatePercent(per: Pst_percent_t; refresh: boolean; transparent: boolean); static;

    //==============================================================================
    // STlib_initMultIcon
    //
    // Multiple Icon widget routines
    //
    //==============================================================================
    /// <summary>
    ///   Initialises a multiple icon widget (a set of patches chosen by an index value, like the weapon owned keys)
    ///   with its position, patches, watched index and visibility flag.
    /// </summary>
    class procedure STlib_initMultIcon(i: Pst_multicon_t; x, y: integer; il: Ppatch_tPArray;
      inum: PInteger; _on: PBoolean); static;

    //==============================================================================
    //
    // STlib_updateMultIcon
    //
    //==============================================================================
    /// <summary>
    ///   Redraws a multiple icon widget when its index changed or a refresh is requested: erases the old icon area from
    ///   the background and draws the new patch.
    /// </summary>
    class procedure STlib_updateMultIcon(mi: Pst_multicon_t; refresh: boolean); static;

    //==============================================================================
    // STlib_initBinIcon
    //
    // Binary Icon widget routines
    //
    //==============================================================================
    /// <summary>
    ///   Initialises a binary icon widget (one patch shown or hidden by a boolean) with its position, patch, watched
    ///   value and visibility flag.
    /// </summary>
    class procedure STlib_initBinIcon(b: Pst_binicon_t; x, y: integer; i: Ppatch_t;
      val: PBoolean; _on: PBoolean); static;

    //==============================================================================
    //
    // STlib_updateBinIcon
    //
    //==============================================================================
    /// <summary>
    ///   Redraws a binary icon widget when its value changed or a refresh is requested: erases the old area, then draws
    ///   the patch if the value is true.
    /// </summary>
    class procedure STlib_updateBinIcon(bi: Pst_binicon_t; refresh: boolean); static;

    //==============================================================================
    //
    // ST_DrawPatch
    //  Draws status bar patches, depending on 426x200 or 320x200 statusbar width
    //
    //==============================================================================
    /// <summary>
    ///   Draws a patch in the status bar at the given position, shifting the coordinates for the wide status bar
    ///   layouts.
    /// </summary>
    class procedure ST_DrawPatch(const x, y: Integer; const p: Ppatch_t); overload; static;

    //==============================================================================
    //
    // ST_DrawPatch
    //  Draws status bar patches, depending on 426x200 or 320x200 statusbar width
    //
    //==============================================================================
    /// <summary>
    ///   Draws the patch given by lump number in the status bar at the given position, shifting the coordinates for the
    ///   wide status bar layouts.
    /// </summary>
    class procedure ST_DrawPatch(const x, y: Integer; const lump: integer); overload; static;
  end;


implementation

uses
  doomdef,
  z_zone,
  v_data,
  v_video,
  i_system,
  w_wad,
  st_stuff;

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
    class procedure STlib_drawNum(n: Pst_number_t; transparent: boolean); static;
  end;

//==============================================================================
//
// STlib_init
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_init;
var
  lump: integer;
begin
  lump := TWadRoutines.W_CheckNumForName('STTMINUS');
  if lump = -1 then
    TGameDefState.oldversion := true;

  if TGameDefState.oldsharewareversion or TGameDefState.oldversion then
{$IFDEF RADIX}
    // the minus of the small font of Radix (FNTAnnn stands for STCFNnnn)
    TStatusLibData.sttminus := TWadRoutines.W_CacheLumpName('FNTA045', PU_STATIC)
{$ELSE}
    TStatusLibData.sttminus := TWadRoutines.W_CacheLumpName('STCFN046', PU_STATIC)
{$ENDIF}
  else
    TStatusLibData.sttminus := TWadRoutines.W_CacheLumpNum(lump, PU_STATIC);
end;

//==============================================================================
// STlib_initNum
//
// ?
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_initNum(n: Pst_number_t; x, y: integer; pl: Ppatch_tPArray;
  num: PInteger; _on: PBoolean; width: integer);
begin
  n.x := x;
  n.y := y;
  n.oldnum := 0;
  n.width := width;
  n.num := num;
  n._on := _on;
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
class procedure TStatusLibLocalRoutines.STlib_drawNum(n: Pst_number_t; transparent: boolean);
var
  numdigits: integer;
  num: integer;
  w: integer;
  h: integer;
  x: integer;
  neg: boolean;
begin
  numdigits := n.width;
  num := n.num^;

  w := n.p[0].width;
  h := n.p[0].height;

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

  // clear the area
  x := n.x - numdigits * w;

  if n.y - ST_Y < 0 then
    I_Error('STlib_drawNum() : n.y - ST_Y < 0');

{  if transparent then
    V_CopyRectTransparent(x, n.y - ST_Y, SCN_ST, w * numdigits, h, x, n.y, SCN_FG, true)
  else
    V_CopyRect(x, n.y - ST_Y, SCN_ST, w * numdigits, h, x, n.y, SCN_FG, true);}

  // if non-number, do not draw it
  if num = TStatusLibRoutines.largeammo then
    exit;

  x := n.x;

  // in the special case of 0, you draw 0
  if num = 0 then
    TStatusLibRoutines.ST_DrawPatch(x - w, n.y - ST_Y, n.p[0]);

  // draw the new number
  while (num <> 0) and (numdigits <> 0) do
  begin
    x := x - w;
    TStatusLibRoutines.ST_DrawPatch(x, n.y - ST_Y, n.p[num mod 10]);
    num := num div 10;
    dec(numdigits);
  end;

  // draw a minus sign if necessary
  if neg then
    TStatusLibRoutines.ST_DrawPatch(x - 8, n.y - ST_Y, TStatusLibData.sttminus);
end;

//==============================================================================
// STlib_updateNum
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_updateNum(n: Pst_number_t; transparent: boolean);
begin
  if n._on^ then
    TStatusLibLocalRoutines.STlib_drawNum(n, transparent);
end;

//==============================================================================
// STlib_initPercent
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_initPercent(p: Pst_percent_t; x, y: integer; pl: Ppatch_tPArray;
  num: PInteger; _on: PBoolean; percent: Ppatch_t);
begin
  STlib_initNum(@p.n, x, y, pl, num, _on, 3);
  p.p := percent;
end;

//==============================================================================
//
// STlib_updatePercent
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_updatePercent(per: Pst_percent_t; refresh: boolean;transparent: boolean);
begin
  if refresh and per.n._on^ then
    ST_DrawPatch(per.n.x, per.n.y - ST_Y, per.p);

  STlib_updateNum(@per.n, transparent);
end;

//==============================================================================
//
// STlib_initMultIcon
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_initMultIcon(i: Pst_multicon_t; x, y: integer; il: Ppatch_tPArray;
  inum: PInteger; _on: PBoolean);
begin
  i.x := x;
  i.y := y;
  i.oldinum := -1;
  i.inum := inum;
  i._on := _on;
  i.p := il;
end;

//==============================================================================
//
// STlib_updateMultIcon
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_updateMultIcon(mi: Pst_multicon_t; refresh: boolean);
var
  y: integer;
begin
  if mi._on^ and ((mi.oldinum <> mi.inum^) or refresh) and (mi.inum^ <> -1) then
  begin
    if mi.oldinum <> -1 then
    begin
      y := mi.y - mi.p[mi.oldinum].topoffset;

      if y - ST_Y < 0 then
        I_Error('STlib_updateMultIcon(): y - ST_Y < 0');

    end;
    ST_DrawPatch(mi.x, mi.y - ST_Y, mi.p[mi.inum^]);
    mi.oldinum := mi.inum^;
  end;
end;

//==============================================================================
//
// STlib_initBinIcon
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_initBinIcon(b: Pst_binicon_t; x, y: integer; i: Ppatch_t;
  val: PBoolean; _on: PBoolean);
begin
  b.x := x;
  b.y := y;
  b.oldval := false;
  b.val := val;
  b._on := _on;
  b.p := i;
end;

//==============================================================================
//
// STlib_updateBinIcon
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_updateBinIcon(bi: Pst_binicon_t; refresh: boolean);
var
  y: integer;
begin
  if bi._on^ and ((bi.oldval <> bi.val^) or refresh) then
  begin
    y := bi.y - bi.p.topoffset;

    if y - ST_Y < 0 then
      I_Error('STlib_updateBinIcon(): y - ST_Y < 0');

    if bi.val^ then
      ST_DrawPatch(bi.x, bi.y - ST_Y, bi.p);

    bi.oldval := bi.val^;
  end;
end;

//==============================================================================
//
// ST_DrawPatch
//  Draws status bar patches, depending on 426x200 or 320x200 statusbar width
//
//==============================================================================
class procedure TStatusLibRoutines.ST_DrawPatch(const x, y: Integer; const p: Ppatch_t);
var
  x1: integer;
begin
  if TStatusLibRoutines.wide_stbar = 426 then
  begin
    if TStatusBarRoutines.st_drawoptions = stdo_small then
    begin
      if x < 160 then
        x1 := x
      else
        x1 := 426 - (320 - x);

      TVideoRoutines.V_DrawPatch(x1, y, SCN_ST426, p, false);
    end
    else
      TVideoRoutines.V_DrawPatch(x + (426 - 320) div 2, y, SCN_ST426, p, false);
  end
  else
    TVideoRoutines.V_DrawPatch(x, y, SCN_ST, p, false);
end;

//==============================================================================
//
// ST_DrawPatch
//  Draws status bar patches, depending on 426x200 or 320x200 statusbar width
//
//==============================================================================
class procedure TStatusLibRoutines.ST_DrawPatch(const x, y: Integer; const lump: integer);
var
  p: Ppatch_t;
begin
  p := TWadRoutines.W_CacheLumpNum(lump, PU_STATIC);
  ST_DrawPatch(x, y, p);
  TZoneRoutines.Z_ChangeTag(p, PU_CACHE);
end;

end.

