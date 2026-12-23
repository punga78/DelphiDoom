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

unit st_lib;

{$I Doom32.inc}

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
    class procedure STlib_initNum(AN: Pst_number_t; AX, AY: integer; APl: Ppatch_tPArray;
      ANum: PInteger; A_on: PBoolean; AWidth: integer); static;

    //==============================================================================
    //
    // STlib_updateNum
    //
    //==============================================================================
    /// <summary>Redraws a number widget when it is switched on (optionally with transparency).</summary>
    class procedure STlib_updateNum(AN: Pst_number_t; ATransparent: boolean); static;

    //==============================================================================
    // STlib_initPercent
    //
    // Percent widget routines
    //
    //==============================================================================
    /// <summary>Initialises a percent widget: a three digit number widget followed by the percent sign patch.</summary>
    class procedure STlib_initPercent(AP: Pst_percent_t; AX, AY: integer; APl: Ppatch_tPArray;
      ANum: PInteger; A_on: PBoolean; APercent: Ppatch_t); static;

    //==============================================================================
    //
    // STlib_updatePercent
    //
    //==============================================================================
    /// <summary>Redraws a percent widget: on refresh draws the percent sign, then updates the number.</summary>
    class procedure STlib_updatePercent(APer: Pst_percent_t; ARefresh: boolean; ATransparent: boolean); static;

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
    class procedure STlib_initMultIcon(AI: Pst_multicon_t; AX, AY: integer; AIl: Ppatch_tPArray;
      AInum: PInteger; A_on: PBoolean); static;

    //==============================================================================
    //
    // STlib_updateMultIcon
    //
    //==============================================================================
    /// <summary>
    ///   Redraws a multiple icon widget when its index changed or a refresh is requested: erases the old icon area from
    ///   the background and draws the new patch.
    /// </summary>
    class procedure STlib_updateMultIcon(AMi: Pst_multicon_t; ARefresh: boolean); static;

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
    class procedure STlib_initBinIcon(AB: Pst_binicon_t; AX, AY: integer; AI: Ppatch_t;
      AVal: PBoolean; A_on: PBoolean); static;

    //==============================================================================
    //
    // STlib_updateBinIcon
    //
    //==============================================================================
    /// <summary>
    ///   Redraws a binary icon widget when its value changed or a refresh is requested: erases the old area, then draws
    ///   the patch if the value is true.
    /// </summary>
    class procedure STlib_updateBinIcon(ABi: Pst_binicon_t; ARefresh: boolean); static;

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
    class procedure ST_DrawPatch(const AX, AY: Integer; const AP: Ppatch_t); overload; static;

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
    class procedure ST_DrawPatch(const AX, AY: Integer; const ALump: integer); overload; static;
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
    class procedure STlib_drawNum(AN: Pst_number_t; ATransparent: boolean); static;
  end;

//==============================================================================
//
// STlib_init
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_init;
var
  LLump: integer;
begin
  LLump := TWadRoutines.W_CheckNumForName('STTMINUS');
  if LLump = -1 then
    TGameDefState.oldversion := true;

  if TGameDefState.oldsharewareversion or TGameDefState.oldversion then
{$IFDEF RADIX}
    // the minus of the small font of Radix (FNTAnnn stands for STCFNnnn)
    TStatusLibData.sttminus := TWadRoutines.W_CacheLumpName('FNTA045', PU_STATIC)
{$ELSE}
    TStatusLibData.sttminus := TWadRoutines.W_CacheLumpName('STCFN046', PU_STATIC)
{$ENDIF}
  else
    TStatusLibData.sttminus := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
end;

//==============================================================================
// STlib_initNum
//
// ?
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_initNum(AN: Pst_number_t; AX, AY: integer; APl: Ppatch_tPArray;
  ANum: PInteger; A_on: PBoolean; AWidth: integer);
begin
  AN.x := AX;
  AN.y := AY;
  AN.oldnum := 0;
  AN.width := AWidth;
  AN.num := ANum;
  AN._on := A_on;
  AN.p := APl;
end;

//==============================================================================
// STlib_drawNum
//
// A fairly efficient way to draw a number
//  based on differences from the old number.
// Note: worth the trouble?
//
//==============================================================================
class procedure TStatusLibLocalRoutines.STlib_drawNum(AN: Pst_number_t; ATransparent: boolean);
var
  LNumdigits: integer;
  LNum: integer;
  LW: integer;
  LH: integer;
  LX: integer;
  LNeg: boolean;
begin
  LNumdigits := AN.width;
  LNum := AN.num^;

  LW := AN.p[0].width;
  LH := AN.p[0].height;

  AN.oldnum := LNum;

  LNeg := LNum < 0;

  if LNeg then
  begin
    if (LNumdigits = 2) and (LNum < -9) then
      LNum := -9
    else if (LNumdigits = 3) and (LNum < -99) then
      LNum := -99;

    LNum := -LNum;
  end;

  // clear the area
  LX := AN.x - LNumdigits * LW;

  if AN.y - ST_Y < 0 then
    I_Error('STlib_drawNum() : n.y - ST_Y < 0');

{  if transparent then
    V_CopyRectTransparent(x, n.y - ST_Y, SCN_ST, w * numdigits, h, x, n.y, SCN_FG, true)
  else
    V_CopyRect(x, n.y - ST_Y, SCN_ST, w * numdigits, h, x, n.y, SCN_FG, true);}

  // if non-number, do not draw it
  if LNum = TStatusLibRoutines.largeammo then
    exit;

  LX := AN.x;

  // in the special case of 0, you draw 0
  if LNum = 0 then
    TStatusLibRoutines.ST_DrawPatch(LX - LW, AN.y - ST_Y, AN.p[0]);

  // draw the new number
  while (LNum <> 0) and (LNumdigits <> 0) do
  begin
    LX := LX - LW;
    TStatusLibRoutines.ST_DrawPatch(LX, AN.y - ST_Y, AN.p[LNum mod 10]);
    LNum := LNum div 10;
    dec(LNumdigits);
  end;

  // draw a minus sign if necessary
  if LNeg then
    TStatusLibRoutines.ST_DrawPatch(LX - 8, AN.y - ST_Y, TStatusLibData.sttminus);
end;

//==============================================================================
// STlib_updateNum
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_updateNum(AN: Pst_number_t; ATransparent: boolean);
begin
  if AN._on^ then
    TStatusLibLocalRoutines.STlib_drawNum(AN, ATransparent);
end;

//==============================================================================
// STlib_initPercent
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_initPercent(AP: Pst_percent_t; AX, AY: integer; APl: Ppatch_tPArray;
  ANum: PInteger; A_on: PBoolean; APercent: Ppatch_t);
begin
  STlib_initNum(@AP.n, AX, AY, APl, ANum, A_on, 3);
  AP.p := APercent;
end;

//==============================================================================
//
// STlib_updatePercent
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_updatePercent(APer: Pst_percent_t; ARefresh: boolean;ATransparent: boolean);
begin
  if ARefresh and APer.n._on^ then
    ST_DrawPatch(APer.n.x, APer.n.y - ST_Y, APer.p);

  STlib_updateNum(@APer.n, ATransparent);
end;

//==============================================================================
//
// STlib_initMultIcon
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_initMultIcon(AI: Pst_multicon_t; AX, AY: integer; AIl: Ppatch_tPArray;
  AInum: PInteger; A_on: PBoolean);
begin
  AI.x := AX;
  AI.y := AY;
  AI.oldinum := -1;
  AI.inum := AInum;
  AI._on := A_on;
  AI.p := AIl;
end;

//==============================================================================
//
// STlib_updateMultIcon
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_updateMultIcon(AMi: Pst_multicon_t; ARefresh: boolean);
var
  LY: integer;
begin
  if AMi._on^ and ((AMi.oldinum <> AMi.inum^) or ARefresh) and (AMi.inum^ <> -1) then
  begin
    if AMi.oldinum <> -1 then
    begin
      LY := AMi.y - AMi.p[AMi.oldinum].topoffset;

      if LY - ST_Y < 0 then
        I_Error('STlib_updateMultIcon(): y - ST_Y < 0');

    end;
    ST_DrawPatch(AMi.x, AMi.y - ST_Y, AMi.p[AMi.inum^]);
    AMi.oldinum := AMi.inum^;
  end;
end;

//==============================================================================
//
// STlib_initBinIcon
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_initBinIcon(AB: Pst_binicon_t; AX, AY: integer; AI: Ppatch_t;
  AVal: PBoolean; A_on: PBoolean);
begin
  AB.x := AX;
  AB.y := AY;
  AB.oldval := false;
  AB.val := AVal;
  AB._on := A_on;
  AB.p := AI;
end;

//==============================================================================
//
// STlib_updateBinIcon
//
//==============================================================================
class procedure TStatusLibRoutines.STlib_updateBinIcon(ABi: Pst_binicon_t; ARefresh: boolean);
var
  LY: integer;
begin
  if ABi._on^ and ((ABi.oldval <> ABi.val^) or ARefresh) then
  begin
    LY := ABi.y - ABi.p.topoffset;

    if LY - ST_Y < 0 then
      I_Error('STlib_updateBinIcon(): y - ST_Y < 0');

    if ABi.val^ then
      ST_DrawPatch(ABi.x, ABi.y - ST_Y, ABi.p);

    ABi.oldval := ABi.val^;
  end;
end;

//==============================================================================
//
// ST_DrawPatch
//  Draws status bar patches, depending on 426x200 or 320x200 statusbar width
//
//==============================================================================
class procedure TStatusLibRoutines.ST_DrawPatch(const AX, AY: Integer; const AP: Ppatch_t);
var
  LX1: integer;
begin
  if TStatusLibRoutines.wide_stbar = 426 then
  begin
    if TStatusBarRoutines.st_drawoptions = stdo_small then
    begin
      if AX < 160 then
        LX1 := AX
      else
        LX1 := 426 - (320 - AX);

      TVideoRoutines.V_DrawPatch(LX1, AY, SCN_ST426, AP, false);
    end
    else
      TVideoRoutines.V_DrawPatch(AX + (426 - 320) div 2, AY, SCN_ST426, AP, false);
  end
  else
    TVideoRoutines.V_DrawPatch(AX, AY, SCN_ST, AP, false);
end;

//==============================================================================
//
// ST_DrawPatch
//  Draws status bar patches, depending on 426x200 or 320x200 statusbar width
//
//==============================================================================
class procedure TStatusLibRoutines.ST_DrawPatch(const AX, AY: Integer; const ALump: integer);
var
  LP: Ppatch_t;
begin
  LP := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);
  ST_DrawPatch(AX, AY, LP);
  TZoneRoutines.Z_ChangeTag(LP, PU_CACHE);
end;

end.

