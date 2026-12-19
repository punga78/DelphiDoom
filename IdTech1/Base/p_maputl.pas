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
//  Movement/collision utility functions,
//  as used by function in p_map.c.
//  BLOCKMAP Iterator functions,
//  and some PIT_* functions to use for iteration.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit p_maputl;

interface

uses
  DelphiDoom.MathCore.Types,
  p_local,
  p_mobj_h,
  m_fixed,
  r_defs;

//==============================================================================
//
{$IFDEF HEXEN}

//==============================================================================
//
{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMapUtilRoutines = class sealed
  public
    class var
      opentop: fixed_t;
      openbottom: fixed_t;
      openrange: fixed_t;
      lowfloor: fixed_t;
      trace: divline_t;
{$IFDEF HEXEN}
      intercepts: Pintercept_tArray;
      intercept_p: integer;
{$ENDIF}
{$IFNDEF HEXEN}
      intercepts: Pintercept_tArray;
      intercept_p: integer;
{$ENDIF}
  public
    //==============================================================================
    //
    // P_AproxDistance
    //
    //==============================================================================
    /// <summary>
    ///   Approximate distance between the origin and (dx, dy) in fixed point, the usual Doom estimate from the larger
    ///   and smaller offsets. Uses 64 bit arithmetic on large maps (largemap) and 32 bit otherwise.
    /// </summary>
    class function P_AproxDistance(dx: fixed_t; dy: fixed_t): fixed_t; static;
    //==============================================================================
    //
    // P_PointOnLineSide
    //
    //==============================================================================
    /// <summary>
    ///   Returns 0 when the point (x, y) is on the front side of line, 1 when on the back side. Handles vertical and
    ///   horizontal lines directly and uses a fixed point cross product otherwise.
    /// </summary>
    class function P_PointOnLineSide(x: fixed_t; y: fixed_t; line: Pline_t): integer; static;
    //==============================================================================
    //
    // P_BoxOnLineSide
    //
    //==============================================================================
    /// <summary>
    ///   Considers the line infinite and tests the box tmbox (BOX_TOP, BOTTOM, LEFT, RIGHT) against it. Returns side
    ///   0 or 1, or -1 when the box crosses the line. Stops the game on an unknown slope type.
    /// </summary>
    class function P_BoxOnLineSide(tmbox: Pfixed_tArray; ld: Pline_t): integer; static;
    //==============================================================================
    //
    // P_InterceptVector
    //
    //==============================================================================
    /// <summary>
    ///   Returns the fractional position along the divline v1 where it meets v2 (fixed point), or 0 when they are
    ///   parallel. Used by the traversers that add lines and things to the intercept list.
    /// </summary>
    class function P_InterceptVector(v2: Pdivline_t; v1: Pdivline_t): fixed_t; static;
    //==============================================================================
    //
    // P_LineOpening
    //
    //==============================================================================
    /// <summary>
    ///   Computes the opening through a two sided linedef: sets opentop, openbottom, openrange and lowfloor, plus the
    ///   floor picture of the check. A one sided line gives openrange 0. When check3dfloor is True the 3D floor
    ///   control sectors of both sides are taken into account using the thing in the move check.
    /// </summary>
    class procedure P_LineOpening(linedef: Pline_t; check3dfloor: boolean); static;
    //==============================================================================
    //
    // P_LineOpeningTM
    //
    //==============================================================================
    /// <summary>
    ///   Slope aware version of P_LineOpening used while a thing moves: floor and ceiling heights are taken at the
    ///   thing position, on the side it is on. Sets opentop, openbottom, openrange, lowfloor and the floor picture,
    ///   optionally with 3D floors.
    /// </summary>
    class procedure P_LineOpeningTM(linedef: Pline_t; check3dfloor: boolean); static;
    //==============================================================================
    //
    // P_UnsetThingPosition
    //
    //==============================================================================
    /// <summary>
    ///   Unlinks thing from the sector thing list of its subsector and from the blockmap (and from the secnode lists
    ///   where the game uses them). Must be called before the position of the thing changes.
    /// </summary>
    class procedure P_UnsetThingPosition(thing: Pmobj_t); static;
    //==============================================================================
    //
    // P_SetThingPosition
    //
    //==============================================================================
    /// <summary>
    ///   Links thing into the subsector and sector found at its x, y, then into the blockmap block (unless flagged
    ///   MF_NOSECTOR or MF_NOBLOCKMAP). A thing off the map is left unlinked from the blockmap. Doom also keeps the
    ///   vanilla block links for old demos.
    /// </summary>
    class procedure P_SetThingPosition(thing: Pmobj_t); static;
    //==============================================================================
    //
    // P_BlockLinesIterator
    //
    //==============================================================================
    /// <summary>
    ///   Calls func for every line of block (x, y), plus polyobject lines, skipping lines already checked in this
    ///   validcount pass. Returns False as soon as func returns False, True when all were checked or the block is
    ///   outside the map.
    /// </summary>
    class function P_BlockLinesIterator(x, y: integer; func: ltraverser_t): boolean; static;
    //==============================================================================
    //
    // P_BlockThingsIterator
    //
    //==============================================================================
    /// <summary>
    ///   Calls func for every thing linked in blockmap block (x, y). Returns False as soon as func returns False,
    ///   True otherwise or when the block is outside the map. Doom uses the old linked list for demos recorded before
    ///   1.10.
    /// </summary>
    class function P_BlockThingsIterator(x, y: integer; func: ttraverser_t): boolean; static;
    //==============================================================================
    //
    // P_PathTraverse
    //
    //==============================================================================
    /// <summary>
    ///   Traces the line from (x1, y1) to (x2, y2) through the blockmap, collecting the lines and things crossed
    ///   (according to flags such as PT_ADDLINES, PT_ADDTHINGS, PT_EARLYOUT) and calls trav on them in order of
    ///   distance. Returns False if trav stopped it.
    /// </summary>
    class function P_PathTraverse(x1, y1, x2, y2: fixed_t; flags: integer;
      trav: traverser_t): boolean; static;
    //==============================================================================
    //
    // P_PointOnDivlineSide
    //
    //==============================================================================
    /// <summary>
    ///   Returns 0 for the front and 1 for the back side of the divline for the point (x, y). Uses 64 bit arithmetic
    ///   on large maps, 32 bit otherwise.
    /// </summary>
    class function P_PointOnDivlineSide(x: fixed_t; y: fixed_t; line: Pdivline_t): integer; static;
    //==============================================================================
    //
    // P_MakeDivline
    //
    //==============================================================================
    /// <summary>
    ///   Fills the divline dl from the linedef li: start point is v1 and the deltas are the dx and dy of the line.
    /// </summary>
    class procedure P_MakeDivline(li: Pline_t; dl: Pdivline_t); static;
{$IFDEF HEXEN}
    //==============================================================================
    //
    // P_RoughMonsterSearch
    //
    //==============================================================================
    /// <summary>
    ///   Hexen only. Searches the blockmap blocks around mo, in rings up to distance blocks, for a monster or player
    ///   it can target, and returns the first found or nil.
    /// </summary>
    class function P_RoughMonsterSearch(mo: Pmobj_t; distance: integer): Pmobj_t; static;
{$ENDIF}
    //==============================================================================
    //
    // P_InitIntercepts
    //
    //==============================================================================
    /// <summary>
    ///   Allocates the intercepts array with room for MAXINTERCEPTS entries in the zone with the PU_LEVEL tag; called
    ///   when a level is set up.
    /// </summary>
    class procedure P_InitIntercepts; static;
    //==============================================================================
    //
    // P_GrowIntercepts
    //
    //==============================================================================
    /// <summary>
    ///   Enlarges the intercepts array by 64 entries (reallocated in the zone with PU_LEVEL) when intercept_p has
    ///   reached its capacity, avoiding the vanilla overflow.
    /// </summary>
    class procedure P_GrowIntercepts; static;
    //==============================================================================
    //
    // P_LineTrace
    //
    //==============================================================================
    /// <summary>
    ///   Traces from (fromx, fromy, fromz) toward (tox, toy, toz) over the blockmap and returns in newx, newy, newz
    ///   the point where the path is stopped by the nearest one sided line, or the end point if none; newz is limited
    ///   to the 3D floor and ceiling height there.
    /// </summary>
    class procedure P_LineTrace(const fromx, fromy, fromz: fixed_t; const tox, toy, toz: fixed_t; out newx, newy, newz: fixed_t); static;
  end;


implementation

uses
  d_delphi,
{$IF DEFINED(DOOM)}
  doomdef,
  g_game,
{$ELSEIF DEFINED(HEXEN)}
  g_game,
{$ENDIF}
  i_system,
{$IFDEF HEXEN}
  info_h,
{$ENDIF}
  p_setup,
  p_3dfloors,
  p_slopes,
  p_map,
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  p_secnodes,
{$ENDIF}
{$IFDEF STRIFE}
  DelphiDoom.Engine.World.MapRules,
{$ENDIF}
{$IFDEF HEXEN}
  p_sight,
{$ENDIF}
  po_man,
  r_main,
{$IFDEF HEXEN}
  tables,
{$ENDIF}
  z_zone;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMapUtilLocalRoutines = class sealed
  public
    class var
      numintercepts: integer;
      earlyout: boolean;
      LTfromx, LTfromy, LTfromz: fixed_t;
      LTtox, LTtoy, LTtoz: fixed_t;
      LTbbox: array[0..3] of fixed_t;
      LTline: Pline_t;
  public
    class function P_AproxDistance32(dx: fixed_t; dy: fixed_t): fixed_t; static;
    class function P_AproxDistance64(dx: fixed_t; dy: fixed_t): fixed_t; static;
    class function P_PointOnDivlineSide32(x: fixed_t; y: fixed_t; line: Pdivline_t): integer; static;
    class function P_PointOnDivlineSide64(x: fixed_t; y: fixed_t; line: Pdivline_t): integer; static;
    class function PIT_AddLineIntercepts(ld: Pline_t): boolean; static;
    class function PIT_AddThingIntercepts(thing: Pmobj_t): boolean; static;
    class function P_TraverseIntercepts(func: traverser_t; maxfrac: fixed_t): boolean; static;
    class function P_PathTraverse32(x1, y1, x2, y2: fixed_t; flags: integer;
      trav: traverser_t): boolean; static;
    class function P_PathTraverse64(x1, y1, x2, y2: fixed_t; flags: integer;
      trav: traverser_t): boolean; static;
    class function PIT_LineTrace(ld: Pline_t): boolean; static;
{$IFDEF HEXEN}
    class function P_RoughBlockCheck(mo: Pmobj_t; index: integer): Pmobj_t; static;
{$ENDIF}
  end;

//==============================================================================
// P_AproxDistance32
//
// P_AproxDistance
// Gives an estimation of distance (not exact)
//
//==============================================================================
class function TMapUtilLocalRoutines.P_AproxDistance32(dx: fixed_t; dy: fixed_t): fixed_t;
begin
  dx := abs(dx);
  dy := abs(dy);
  if dx < dy then
    result := dx + dy - TDelphiRoutines._SHR1(dx)
  else
    result := dx + dy - TDelphiRoutines._SHR1(dy);
end;

//==============================================================================
//
// P_AproxDistance64
//
//==============================================================================
class function TMapUtilLocalRoutines.P_AproxDistance64(dx: fixed_t; dy: fixed_t): fixed_t;
var
  dx64, dy64: int64;
  dist: int64;
begin
  dx64 := abs(dx);
  dy64 := abs(dy);
  if dx64 < dy64 then
    dist := dy64 + dx64 div 2
  else
    dist := dx64 + dy64 div 2;
  if dist > MAXINT then
    result := MAXINT
  else
    result := dist;
end;

//==============================================================================
//
// P_AproxDistance
//
//==============================================================================
class function TMapUtilRoutines.P_AproxDistance(dx: fixed_t; dy: fixed_t): fixed_t;
begin
  if TSetupBaseRoutines.largemap then
    result := TMapUtilLocalRoutines.P_AproxDistance64(dx, dy)
  else
    result := TMapUtilLocalRoutines.P_AproxDistance32(dx, dy);
end;

//==============================================================================
//
// P_PointOnLineSide
// Returns 0 or 1
//
//==============================================================================
class function TMapUtilRoutines.P_PointOnLineSide(x: fixed_t; y: fixed_t; line: Pline_t): integer;
var
  dx: fixed_t;
  dy: fixed_t;
  left: fixed_t;
  right: fixed_t;
begin
  if line.dx = 0 then
  begin
    if x <= line.v1.x then
      result := TDelphiRoutines.intval(line.dy > 0)
    else
      result := TDelphiRoutines.intval(line.dy < 0);
    exit;
  end;

  if line.dy = 0 then
  begin
    if y <= line.v1.y then
      result := TDelphiRoutines.intval(line.dx < 0)
    else
      result := TDelphiRoutines.intval(line.dx > 0);
    exit;
  end;

  dx := x - line.v1.x;
  dy := y - line.v1.y;

  left := TEngineFixedRoutines.IntFixedMul(line.dy, dx);
  right := TEngineFixedRoutines.FixedIntMul(dy, line.dx);

  if right < left then
    result := 0  // front side
  else
    result := 1; // back side
end;

//==============================================================================
//
// P_BoxOnLineSide
// Considers the line to be infinite
// Returns side 0 or 1, -1 if box crosses the line.
//
//==============================================================================
class function TMapUtilRoutines.P_BoxOnLineSide(tmbox: Pfixed_tArray; ld: Pline_t): integer;
var
  p1: integer;
  p2: integer;
begin
  case ld.slopetype of
    ST_HORIZONTAL:
      begin
        p1 := TDelphiRoutines.intval(tmbox[BOX_TOP] > ld.v1.y);
        p2 := TDelphiRoutines.intval(tmbox[BOX_BOTTOM] > ld.v1.y);
        if ld.dx < 0 then
        begin
          p1 := p1 xor 1;
          p2 := p2 xor 1;
        end;
      end;
    ST_VERTICAL:
      begin
        p1 := TDelphiRoutines.intval(tmbox[BOX_RIGHT] < ld.v1.x);
        p2 := TDelphiRoutines.intval(tmbox[BOX_LEFT] < ld.v1.x);
        if ld.dy < 0 then
        begin
          p1 := p1 xor 1;
          p2 := p2 xor 1;
        end;
      end;
    ST_POSITIVE:
      begin
        p1 := P_PointOnLineSide(tmbox[BOX_LEFT], tmbox[BOX_TOP], ld);
        p2 := P_PointOnLineSide(tmbox[BOX_RIGHT], tmbox[BOX_BOTTOM], ld);
      end;
    ST_NEGATIVE:
      begin
        p1 := P_PointOnLineSide(tmbox[BOX_RIGHT], tmbox[BOX_TOP], ld);
        p2 := P_PointOnLineSide(tmbox[BOX_LEFT], tmbox[BOX_BOTTOM], ld);
      end;
  else
    begin
      p1 := 0;
      p2 := 0;
      I_Error('P_BoxOnLineSide(): wierd slopetype %d', [Ord(ld.slopetype)]);
    end;
  end;
  if p1 = p2 then
    result := p1
  else
    result := -1;
end;

//==============================================================================
// P_PointOnDivlineSide32
//
// P_PointOnDivlineSide
// Returns 0 or 1.
//
//==============================================================================
class function TMapUtilLocalRoutines.P_PointOnDivlineSide32(x: fixed_t; y: fixed_t; line: Pdivline_t): integer;
var
  dx: fixed_t;
  dy: fixed_t;
  left: fixed_t;
  right: fixed_t;
begin
  if line.dx = 0 then
  begin
    if x <= line.x then
    begin
      if line.dy > 0 then
        result := 1
      else
        result := 0;
    end
    else
    begin
      if line.dy < 0 then
        result := 1
      else
        result := 0;
    end;
    exit;
  end;

  if line.dy = 0 then
  begin
    if y <= line.y then
    begin
      if line.dx < 0 then
        result := 1
      else
        result := 0;
    end
    else
    begin
      if line.dx > 0 then
        result := 1
      else
        result := 0;
    end;
    exit;
  end;

  dx := x - line.x;
  dy := y - line.y;

  // try to quickly decide by looking at sign bits
  if ((line.dy xor line.dx xor dx xor dy) and $80000000) <> 0 then
  begin                                                              //(left is negative)
    result := (line.dy xor dx) and $80000000;
    if result <> 0 then
      result := 1;
    exit;
  end;

  left := TEngineFixedRoutines.FixedMul88(line.dy, dx);
  right := TEngineFixedRoutines.FixedMul88(dy, line.dx);

  if right < left then
    result := 0  // front side
  else
    result := 1; // back side
end;

//==============================================================================
//
// P_PointOnDivlineSide64
//
//==============================================================================
class function TMapUtilLocalRoutines.P_PointOnDivlineSide64(x: fixed_t; y: fixed_t; line: Pdivline_t): integer;
var
  dx64: int64;
  dy64: int64;
  left64: int64;
  right64: int64;
begin
  if line.dx = 0 then
  begin
    if x <= line.x then
    begin
      if line.dy > 0 then
        result := 1
      else
        result := 0;
    end
    else
    begin
      if line.dy < 0 then
        result := 1
      else
        result := 0;
    end;
    exit;
  end;

  if line.dy = 0 then
  begin
    if y <= line.y then
    begin
      if line.dx < 0 then
        result := 1
      else
        result := 0;
    end
    else
    begin
      if line.dx > 0 then
        result := 1
      else
        result := 0;
    end;
    exit;
  end;

  dx64 := int64(x) - int64(line.x);
  dy64 := int64(y) - int64(line.y);

  left64 := int64(line.dy) * (dx64 div 256);
  right64 := (dy64 div 256) * int64(line.dx);

  if right64 < left64 then
    result := 0  // front side
  else
    result := 1; // back side
end;

//==============================================================================
//
// P_PointOnDivlineSide
//
//==============================================================================
class function TMapUtilRoutines.P_PointOnDivlineSide(x: fixed_t; y: fixed_t; line: Pdivline_t): integer;
begin
  if TSetupBaseRoutines.largemap then
    result := TMapUtilLocalRoutines.P_PointOnDivlineSide64(x, y, line)
  else
    result := TMapUtilLocalRoutines.P_PointOnDivlineSide32(x, y, line);
end;

//==============================================================================
//
// P_MakeDivline
//
//==============================================================================
class procedure TMapUtilRoutines.P_MakeDivline(li: Pline_t; dl: Pdivline_t);
begin
  dl.x := li.v1.x;
  dl.y := li.v1.y;
  dl.dx := li.dx;
  dl.dy := li.dy;
end;

//==============================================================================
//
// P_InterceptVector
// Returns the fractional intercept point
// along the first divline.
// This is only called by the addthings
// and addlines traversers.
//
//==============================================================================
class function TMapUtilRoutines.P_InterceptVector(v2: Pdivline_t; v1: Pdivline_t): fixed_t;
var
  num: fixed_t;
  den: fixed_t;
begin
  den := TEngineFixedRoutines.FixedMul8(v1.dy, v2.dx) -
         TEngineFixedRoutines.FixedMul8(v1.dx, v2.dy);

  if den = 0 then
    result := 0 // Parallel
  else
  begin
    num := TEngineFixedRoutines.FixedMul8(v1.x - v2.x, v1.dy) +
           TEngineFixedRoutines.FixedMul8(v2.y - v1.y, v1.dx);
    result := TEngineFixedRoutines.FixedDiv(num, den);
  end;
end;

//==============================================================================
//
// P_LineOpening
// Sets opentop and openbottom to the window
// through a two sided line.
// OPTIMIZE: keep this precalculated
//
//==============================================================================
class procedure TMapUtilRoutines.P_LineOpening(linedef: Pline_t; check3dfloor: boolean);
var
  front: Psector_t;
  back: Psector_t;
  mid: Psector_t;
  lowestceiling: fixed_t;
  highestfloor: fixed_t;
  lowestfloor: fixed_t;
  delta1, delta2, rr: fixed_t;
  thingtop: fixed_t;
begin
  if linedef.sidenum[1] = -1 then
  begin
    // single sided line
    TMapUtilRoutines.openrange := 0;
    exit;
  end;

  front := linedef.frontsector;
  back := linedef.backsector;

  if front.ceilingheight < back.ceilingheight then
    TMapUtilRoutines.opentop := front.ceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(front)
  else
    TMapUtilRoutines.opentop := back.ceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(back);

  if front.floorheight > back.floorheight then
  begin
    TMapUtilRoutines.openbottom := front.floorheight;
    TMapUtilRoutines.lowfloor := back.floorheight;
    TMapCheck.FloorPic := front.floorpic;
  end
  else
  begin
    TMapUtilRoutines.openbottom := back.floorheight;
    TMapUtilRoutines.lowfloor := front.floorheight;
    TMapCheck.FloorPic := back.floorpic;
  end;

  // JVAL: 3d Floors
  if check3dfloor then
  begin
    lowestceiling := TMapUtilRoutines.opentop;
    highestfloor := TMapUtilRoutines.openbottom;
    lowestfloor := TMapUtilRoutines.lowfloor;
    thingtop := TMapCheck.Thing.z + TMapCheck.Thing.height;
    if front.midsec >= 0 then
    begin
      mid := @TSetupBaseRoutines.sectors[front.midsec];
      rr := (mid.ceilingheight + mid.floorheight) div 2;
      delta1 := abs(TMapCheck.Thing.z - rr);
      delta2 := abs(thingtop - rr);
      if (mid.floorheight < lowestceiling) and (delta1 >= delta2) then
        lowestceiling := mid.floorheight;
      if (mid.ceilingheight > highestfloor) and (delta1 < delta2) then
        highestfloor := mid.ceilingheight
      else if (mid.ceilingheight > lowestfloor) and (delta1 < delta2) then
        lowestfloor := mid.ceilingheight;
    end;
    if back.midsec >= 0 then
    begin
      mid := @TSetupBaseRoutines.sectors[back.midsec];
      rr := (mid.ceilingheight + mid.floorheight) div 2;
      delta1 := abs(TMapCheck.Thing.z - rr);
      delta2 := abs(thingtop - rr);
      if (mid.floorheight < lowestceiling) and (delta1 >= delta2) then
        lowestceiling := mid.floorheight;
      if (mid.ceilingheight > highestfloor) and (delta1 < delta2) then
        highestfloor := mid.ceilingheight
      else if (mid.ceilingheight > lowestfloor) and (delta1 < delta2) then
        lowestfloor := mid.ceilingheight;
    end;
    if highestfloor > TMapUtilRoutines.openbottom then
      TMapUtilRoutines.openbottom := highestfloor;
    if lowestceiling < TMapUtilRoutines.opentop then
      TMapUtilRoutines.opentop := lowestceiling;
    if lowestfloor > TMapUtilRoutines.lowfloor then
      TMapUtilRoutines.lowfloor := lowestfloor;
  end;

  TMapUtilRoutines.openrange := TMapUtilRoutines.opentop - TMapUtilRoutines.openbottom;
end;

//==============================================================================
// P_LineOpeningTM
//
// JVAL: Slopes
//
//==============================================================================
class procedure TMapUtilRoutines.P_LineOpeningTM(linedef: Pline_t; check3dfloor: boolean);
var
  front: Psector_t;
  back: Psector_t;
  mid: Psector_t;
  lowestceiling: fixed_t;
  highestfloor: fixed_t;
  lowestfloor: fixed_t;
  delta1, delta2, rr: fixed_t;
  thingtop: fixed_t;
  // JVAL: Slopes
  frontfloorheight: fixed_t;
  frontceilingheight: fixed_t;
  backfloorheight: fixed_t;
  backceilingheight: fixed_t;
  x, y: fixed_t;  // JVAL: Slopes
  moside: integer;
  picfloor3d: integer;
begin
  if linedef.sidenum[1] = -1 then
  begin
    // single sided line
    TMapUtilRoutines.openrange := 0;
    exit;
  end;

  front := linedef.frontsector;
  back := linedef.backsector;

  // JVAL: Slopes
  moside := P_PointOnLineSide(TMapCheck.Thing.x, TMapCheck.Thing.y, linedef);

  x := TMapCheck.Thing.x;
  y := TMapCheck.Thing.y;
  if moside = 0 then
  begin
    frontfloorheight := TSlopeRoutines.P_FloorHeight(front, x, y);
    frontceilingheight := TSlopeRoutines.P_CeilingHeight(front, x, y);
    backfloorheight := TSlopeRoutines.P_FloorHeight(back, TMapCheck.X, TMapCheck.Y);
    backceilingheight := TSlopeRoutines.P_CeilingHeight(back, TMapCheck.X, TMapCheck.Y);
  end
  else
  begin
    frontfloorheight := TSlopeRoutines.P_FloorHeight(front, TMapCheck.X, TMapCheck.Y);
    frontceilingheight := TSlopeRoutines.P_CeilingHeight(front, TMapCheck.X, TMapCheck.Y);
    backfloorheight := TSlopeRoutines.P_FloorHeight(back, x, y);
    backceilingheight := TSlopeRoutines.P_CeilingHeight(back, x, y);
  end;

  if frontceilingheight < backceilingheight then
    TMapUtilRoutines.opentop := frontceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(front)
  else
    TMapUtilRoutines.opentop := backceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(back);

  if frontfloorheight > backfloorheight then
  begin
    TMapUtilRoutines.openbottom := frontfloorheight;
    TMapUtilRoutines.lowfloor := backfloorheight;
    TMapCheck.FloorPic := front.floorpic;
  end
  else
  begin
    TMapUtilRoutines.openbottom := backfloorheight;
    TMapUtilRoutines.lowfloor := frontfloorheight;
    TMapCheck.FloorPic := back.floorpic;
  end;

  // JVAL: 3d Floors
  if check3dfloor then
  begin
    lowestceiling := TMapUtilRoutines.opentop;
    highestfloor := TMapUtilRoutines.openbottom;
    lowestfloor := TMapUtilRoutines.lowfloor;
    thingtop := TMapCheck.Thing.z + TMapCheck.Thing.height;
    picfloor3d := TMapCheck.FloorPic;
    if front.midsec >= 0 then
    begin
      mid := @TSetupBaseRoutines.sectors[front.midsec];
      rr := (mid.ceilingheight + mid.floorheight) div 2;
      delta1 := abs(TMapCheck.Thing.z - rr);
      delta2 := abs(thingtop - rr);
      if (mid.floorheight < lowestceiling) and (delta1 >= delta2) then
        lowestceiling := mid.floorheight;
      if (mid.ceilingheight > highestfloor) and (delta1 < delta2) then
      begin
        highestfloor := mid.ceilingheight;
        picfloor3d := mid.ceilingpic;
      end
      else if (mid.ceilingheight > lowestfloor) and (delta1 < delta2) then
        lowestfloor := mid.ceilingheight;
    end;
    if back.midsec >= 0 then
    begin
      mid := @TSetupBaseRoutines.sectors[back.midsec];
      rr := (mid.ceilingheight + mid.floorheight) div 2;
      delta1 := abs(TMapCheck.Thing.z - rr);
      delta2 := abs(thingtop - rr);
      if (mid.floorheight < lowestceiling) and (delta1 >= delta2) then
        lowestceiling := mid.floorheight;
      if (mid.ceilingheight > highestfloor) and (delta1 < delta2) then
      begin
        highestfloor := mid.ceilingheight;
        picfloor3d := mid.ceilingpic;
      end
      else if (mid.ceilingheight > lowestfloor) and (delta1 < delta2) then
        lowestfloor := mid.ceilingheight;
    end;
    if highestfloor > TMapUtilRoutines.openbottom then
    begin
      TMapUtilRoutines.openbottom := highestfloor;
      TMapCheck.FloorPic := picfloor3d;
    end;
    if lowestceiling < TMapUtilRoutines.opentop then
      TMapUtilRoutines.opentop := lowestceiling;
    if lowestfloor > TMapUtilRoutines.lowfloor then
      TMapUtilRoutines.lowfloor := lowestfloor;
  end;

  TMapUtilRoutines.openrange := TMapUtilRoutines.opentop - TMapUtilRoutines.openbottom;
end;

//==============================================================================
//
// THING POSITION SETTING
//
// P_UnsetThingPosition
// Unlinks a thing from block map and sectors.
// On each position change, BLOCKMAP and other
// lookups maintaining lists ot things inside
// these structures need to be updated.
//
//==============================================================================
class procedure TMapUtilRoutines.P_UnsetThingPosition(thing: Pmobj_t);
var
  link: Pblocklinkitem_t;
{$IFDEF DOOM}
//  i: integer;
  blockx: integer;
  blocky: integer;
{$ENDIF}
begin
  if thing.flags and MF_NOSECTOR = 0 then
  begin
    // inert things don't need to be in blockmap?
    // unlink from subsector
    if thing.snext <> nil then
      thing.snext.sprev := thing.sprev;

    if thing.sprev <> nil then
      thing.sprev.snext := thing.snext
    else
      Psubsector_t(thing.subsector).sector.thinglist := thing.snext;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}

    // phares 3/14/98
    //
    // Save the sector list pointed to by touching_sectorlist.
    // In P_SetThingPosition, we'll keep any nodes that represent
    // sectors the Thing still touches. We'll add new ones then, and
    // delete any nodes for sectors the Thing has vacated. Then we'll
    // put it back into touching_sectorlist. It's done this way to
    // avoid a lot of deleting/creating for nodes, when most of the
    // time you just get back what you deleted anyway.
    //
    // If this Thing is being removed entirely, then the calling
    // routine will clear out the nodes in sector_list.

    TSecnodeRoutines.sector_list := thing.touching_sectorlist;
    thing.touching_sectorlist := nil; //to be restored by P_SetThingPosition

{$ENDIF}
  end;

  if thing.flags and MF_NOBLOCKMAP = 0 then
  begin
    // inert things don't need to be in blockmap
    // unlink from block map
{$IFDEF DOOM}
    if TGameRoutines.G_PlayingEngineVersion < VERSION110 then // JVAL: 20210130 - Vanilla demo compatibility
    begin
      if thing.bnext <> nil then
        thing.bnext.bprev := thing.bprev;

      if thing.bprev <> nil then
        thing.bprev.bnext := thing.bnext
      else
      begin
        if TSetupBaseRoutines.internalblockmapformat then
        begin
          blockx := TEngineMapBlockRoutines.MapBlockIntX(int64(thing.x) - int64(TSetupBaseRoutines.bmaporgx));
          blocky := TEngineMapBlockRoutines.MapBlockIntY(int64(thing.y) - int64(TSetupBaseRoutines.bmaporgy));
        end
        else
        begin
          blockx := TEngineMapBlockRoutines.MapBlockInt(thing.x - TSetupBaseRoutines.bmaporgx);
          blocky := TEngineMapBlockRoutines.MapBlockInt(thing.y - TSetupBaseRoutines.bmaporgy);
        end;

        if (blockx >= 0) and (blockx < TSetupBaseRoutines.bmapwidth) and (blocky >= 0) and
          (blocky < TSetupBaseRoutines.bmapheight) then
          TSetupBaseRoutines.vanillablocklinks[blocky * TSetupBaseRoutines.bmapwidth + blockx] := thing.bnext;
      end;

    end;

{$ENDIF}
    if (thing.bpos >= 0) and (thing.bpos < TSetupBaseRoutines.bmapsize) then
    begin
      link := @TSetupBaseRoutines.blocklinks[thing.bpos];
      dec(link.size);
      if link.size = 0 then
      begin
        TZoneRoutines.Z_Free(link.links);
        link.links := nil;
        link.realsize := 0;
      end
      else
      begin
        link.links[thing.bidx] := link.links[link.size];
        link.links[thing.bidx].bidx := thing.bidx;
      end;
      thing.bpos := -1;
      thing.bidx := -1;
    end;
  end;
end;

//==============================================================================
//
// P_SetThingPosition
// Links a thing into both a block and a subsector
// based on it's x y.
// Sets thing->subsector properly
//
//==============================================================================
class procedure TMapUtilRoutines.P_SetThingPosition(thing: Pmobj_t);
var
  ss: Psubsector_t;
  sec: Psector_t;
  blockx: integer;
  blocky: integer;
  link: Pblocklinkitem_t;
{$IFDEF DOOM}
  mlink: ^Pmobj_t;
{$ENDIF}
begin
  // link into subsector
  ss := TRendererMain.R_PointInSubsector(thing.x, thing.y);
  thing.subsector := ss;

  if thing.flags and MF_NOSECTOR = 0 then
  begin
    // invisible things don't go into the sector links
    sec := ss.sector;

    thing.sprev := nil;
    thing.snext := sec.thinglist;

    if sec.thinglist <> nil then
      sec.thinglist.sprev := thing;

    sec.thinglist := thing;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}

    // phares 3/16/98
    //
    // If sector_list isn't NULL, it has a collection of sector
    // nodes that were just removed from this Thing.

    // Collect the sectors the object will live in by looking at
    // the existing sector_list and adding new nodes and deleting
    // obsolete ones.

    // When a node is deleted, its sector links (the links starting
    // at sector_t->touching_thinglist) are broken. When a node is
    // added, new sector links are created.

    TSecnodeRoutines.P_CreateSecNodeList(thing, thing.x, thing.y);
    thing.touching_sectorlist := TSecnodeRoutines.sector_list; // Attach to Thing's mobj_t
    TSecnodeRoutines.sector_list := nil; // clear for next time

{$ENDIF}
  end;

  // link into blockmap
  if thing.flags and MF_NOBLOCKMAP = 0 then
  begin
    // inert things don't need to be in blockmap
    if TSetupBaseRoutines.internalblockmapformat then
    begin
      blockx := TEngineMapBlockRoutines.MapBlockIntX(int64(thing.x) - int64(TSetupBaseRoutines.bmaporgx));
      blocky := TEngineMapBlockRoutines.MapBlockIntY(int64(thing.y) - int64(TSetupBaseRoutines.bmaporgy));
    end
    else
    begin
      blockx := TEngineMapBlockRoutines.MapBlockInt(thing.x - TSetupBaseRoutines.bmaporgx);
      blocky := TEngineMapBlockRoutines.MapBlockInt(thing.y - TSetupBaseRoutines.bmaporgy);
    end;
{$IFDEF DOOM}

    // inert things don't need to be in blockmap
    if TGameRoutines.G_PlayingEngineVersion < VERSION110 then // JVAL: 20210130 - Vanilla demo compatibility
    begin
      // inert things don't need to be in blockmap
      if (blockx >= 0) and (blockx < TSetupBaseRoutines.bmapwidth) and (blocky >= 0) and
        (blocky < TSetupBaseRoutines.bmapheight) then
      begin
        mlink := @TSetupBaseRoutines.vanillablocklinks[blocky * TSetupBaseRoutines.bmapwidth + blockx];
        thing.bprev := nil;
        thing.bnext := mlink^;
        if mlink^ <> nil then
          (mlink^).bprev := thing;

        mlink^ := thing;
      end
      else
      begin
        // thing is off the map
        thing.bnext := nil;
        thing.bprev := nil;
      end;
    end;

{$ENDIF}
    if (blockx >= 0) and (blockx < TSetupBaseRoutines.bmapwidth) and
       (blocky >= 0) and (blocky < TSetupBaseRoutines.bmapheight) then
    begin
      thing.bpos := blocky * TSetupBaseRoutines.bmapwidth + blockx;
      link := @TSetupBaseRoutines.blocklinks[thing.bpos];
      if link.size >= link.realsize then
      begin
        link.links := TZoneRoutines.Z_Realloc(link.links, SizeOf(Pmobj_t) * (link.size + 8), PU_LEVEL, nil);
        link.realsize := link.size + 8;
      end;
      link.links[link.size] := thing;
      thing.bidx := link.size;
      inc(link.size);
    end
    else
    begin
      thing.bpos := -1;
      thing.bidx := -1;
    end;
  end
  else
  begin
    thing.bpos := -1;
    thing.bidx := -1;
  end;
end;

//==============================================================================
//
// BLOCK MAP ITERATORS
// For each line/thing in the given mapblock,
// call the passed PIT_* function.
// If the function returns false,
// exit with false without checking anything else.
//
// P_BlockLinesIterator
// The validcount flags are used to avoid checking lines
// that are marked in multiple mapblocks,
// so increment validcount before the first call
// to P_BlockLinesIterator, then make one or more calls
// to it.
{$IFDEF STRIFE}
//
// haleyjd 20110203:
// [STRIFE] Modified to track blockingline
{$ENDIF}
//
//==============================================================================
class function TMapUtilRoutines.P_BlockLinesIterator(x, y: integer; func: ltraverser_t): boolean;
var
  offset: PInteger;
  ld: Pline_t;
  polyLink: Ppolyblock_t;
  tempSeg: PPseg_t;
  i: integer;
begin
  if (x < 0) or (y < 0) or (x >= TSetupBaseRoutines.bmapwidth) or (y >= TSetupBaseRoutines.bmapheight) then
  begin
    result := true;
    exit;
  end;

  if TPolyobjRoutines.PolyBlockMap <> nil then
  begin
    polyLink := TPolyobjRoutines.PolyBlockMap[y * TSetupBaseRoutines.bmapwidth + x];
    while polyLink <> nil do
    begin
      if polyLink.polyobj <> nil then
      begin
        if polyLink.polyobj.validcount <> TRendererMain.validcount then
        begin
          polyLink.polyobj.validcount := TRendererMain.validcount;
          tempSeg := polyLink.polyobj.segs;
          for i := 0 to polyLink.polyobj.numsegs - 1 do
          begin
            if not tempSeg^.miniseg then
            if tempSeg^.linedef.validcount <> TRendererMain.validcount then
            begin
              tempSeg^.linedef.validcount := TRendererMain.validcount;
              if not func(tempSeg^.linedef) then
              begin
                result := false;
                exit;
              end;
            end;
            inc(tempSeg);
          end;
        end;
      end;
      polyLink := polyLink.next;
    end;
  end;

  offset := @TSetupBaseRoutines.blockmaplump[TSetupBaseRoutines.blockmap[y * TSetupBaseRoutines.bmapwidth + x]];

  while offset^ <> - 1 do
  begin
    ld := @TSetupBaseRoutines.lines[offset^];
    inc(offset);
{$IFDEF STRIFE}

    // [STRIFE]: set blockingline (see P_XYMovement @ p_mobj.c)
    TMapRoutines.blockingline := ld;

{$ENDIF}
    if ld.validcount = TRendererMain.validcount then
      continue; // line has already been checked

    ld.validcount := TRendererMain.validcount;

    if not func(ld) then
    begin
      result := false;
      exit;
    end;
  end;

  result := true; // everything was checked
end;

//==============================================================================
//
// P_BlockThingsIterator
//
//==============================================================================
class function TMapUtilRoutines.P_BlockThingsIterator(x, y: integer; func: ttraverser_t): boolean;
var
  i: integer;
  link: Pblocklinkitem_t;
{$IFDEF DOOM}
  mobj: Pmobj_t;
{$ENDIF}
begin
  if (x < 0) or (y < 0) or (x >= TSetupBaseRoutines.bmapwidth) or (y >= TSetupBaseRoutines.bmapheight) then
  begin
    result := true;
    exit;
  end;

{$IFDEF DOOM}
  if TGameRoutines.G_PlayingEngineVersion < VERSION110 then // JVAL: 20210130 - Vanilla demo compatibility
  begin
    mobj := TSetupBaseRoutines.vanillablocklinks[y * TSetupBaseRoutines.bmapwidth + x];

    while mobj <> nil do
{$ELSE}
  link := @TSetupBaseRoutines.blocklinks[y * TSetupBaseRoutines.bmapwidth + x];
  for i := 0 to link.size - 1 do
    if not func(link.links[i]) then
{$ENDIF}
    begin
{$IFDEF DOOM}
      if not func(mobj) then
      begin
        Result := False;
        exit;
      end;
      mobj := mobj.bnext;
{$ELSE}
      result := false;
      exit;
{$ENDIF}
    end;
{$IFDEF DOOM}
  end
  else
  begin
    link := @TSetupBaseRoutines.blocklinks[y * TSetupBaseRoutines.bmapwidth + x];
    for i := 0 to link.size - 1 do
      if not func(link.links[i]) then
      begin
        result := false;
        exit;
      end;
  end;
{$ENDIF}

  result := true;
end;

//
// INTERCEPT ROUTINES
//

//==============================================================================
//
// P_InitIntercepts
//
//==============================================================================
class procedure TMapUtilRoutines.P_InitIntercepts;
begin
  TMapUtilRoutines.intercepts := TZoneRoutines.Z_Malloc(MAXINTERCEPTS * SizeOf(intercept_t), PU_LEVEL, nil);
  TMapUtilLocalRoutines.numintercepts := MAXINTERCEPTS;
end;

//==============================================================================
//
// P_GrowIntercepts
//
//==============================================================================
class procedure TMapUtilRoutines.P_GrowIntercepts;
begin
  if TMapUtilRoutines.intercept_p >= TMapUtilLocalRoutines.numintercepts then
  begin
    TMapUtilLocalRoutines.numintercepts := TMapUtilLocalRoutines.numintercepts + 64;
    TMapUtilRoutines.intercepts := TZoneRoutines.Z_Realloc(TMapUtilRoutines.intercepts, TMapUtilLocalRoutines.numintercepts * SizeOf(intercept_t), PU_LEVEL, nil);
  end;
end;

//==============================================================================
//
// PIT_AddLineIntercepts.
// Looks for lines in the given block
// that intercept the given trace
// to add to the intercepts list.
//
// A line is crossed if its endpoints
// are on opposite sides of the trace.
// Returns true if earlyout and a solid line hit.
//
//==============================================================================
class function TMapUtilLocalRoutines.PIT_AddLineIntercepts(ld: Pline_t): boolean;
var
  s1: integer;
  s2: integer;
  frac: fixed_t;
  dl: divline_t;
  pinrc: Pintercept_t;
begin
  // avoid precision problems with two routines
  if (TMapUtilRoutines.trace.dx > FRACUNIT * 16) or (TMapUtilRoutines.trace.dy > FRACUNIT * 16) or
     (TMapUtilRoutines.trace.dx < -FRACUNIT * 16) or (TMapUtilRoutines.trace.dy < -FRACUNIT * 16) then
  begin
    s1 := TMapUtilRoutines.P_PointOnDivlineSide(ld.v1.x, ld.v1.y, @TMapUtilRoutines.trace);
    s2 := TMapUtilRoutines.P_PointOnDivlineSide(ld.v2.x, ld.v2.y, @TMapUtilRoutines.trace);
  end
  else
  begin
    s1 := TMapUtilRoutines.P_PointOnLineSide(TMapUtilRoutines.trace.x, TMapUtilRoutines.trace.y, ld);
    s2 := TMapUtilRoutines.P_PointOnLineSide(TMapUtilRoutines.trace.x + TMapUtilRoutines.trace.dx, TMapUtilRoutines.trace.y + TMapUtilRoutines.trace.dy, ld);
  end;

  if s1 = s2 then
  begin
    result := true; // line isn't crossed
    exit;
  end;

  // hit the line
  TMapUtilRoutines.P_MakeDivline(ld, @dl);
  frac := TMapUtilRoutines.P_InterceptVector(@TMapUtilRoutines.trace, @dl);

  if frac < 0 then
  begin
    result := true; // behind source
    exit;
  end;

  // try to early out the check
  if TMapUtilLocalRoutines.earlyout and (frac < FRACUNIT) and (ld.backsector = nil) then
  begin
    result := false; // stop checking
    exit;
  end;

  TMapUtilRoutines.P_GrowIntercepts;
  pinrc := @TMapUtilRoutines.intercepts[TMapUtilRoutines.intercept_p];
  pinrc.frac := frac;
  pinrc.isaline := true;
  pinrc.d.line := ld;
  inc(TMapUtilRoutines.intercept_p);

  result := true; // continue
end;

//==============================================================================
//
// PIT_AddThingIntercepts
//
//==============================================================================
class function TMapUtilLocalRoutines.PIT_AddThingIntercepts(thing: Pmobj_t): boolean;
var
  x1: fixed_t;
  y1: fixed_t;
  x2: fixed_t;
  y2: fixed_t;
  s1: integer;
  s2: integer;
  tracepositive: boolean;
  dl: divline_t;
  frac: fixed_t;
  pinrc: Pintercept_t;
  r: integer;
begin
  tracepositive := (TMapUtilRoutines.trace.dx xor TMapUtilRoutines.trace.dy) > 0;

  // check a corner to corner crossection for hit
  r := thing.radius;
  if tracepositive then
  begin
    x1 := thing.x - r;
    y1 := thing.y + r;
    x2 := thing.x + r;
    y2 := thing.y - r;
  end
  else
  begin
    x1 := thing.x - r;
    y1 := thing.y - r;
    x2 := thing.x + r;
    y2 := thing.y + r;
  end;

  s1 := TMapUtilRoutines.P_PointOnDivlineSide(x1, y1, @TMapUtilRoutines.trace);
  s2 := TMapUtilRoutines.P_PointOnDivlineSide(x2, y2, @TMapUtilRoutines.trace);

  if s1 = s2 then
  begin
    result := true; // line isn't crossed
    exit;
  end;

  dl.x := x1;
  dl.y := y1;
  dl.dx := x2 - x1;
  dl.dy := y2 - y1;

  frac := TMapUtilRoutines.P_InterceptVector(@TMapUtilRoutines.trace, @dl);

  if frac < 0 then
  begin
    result := true; // behind source
    exit;
  end;

  TMapUtilRoutines.P_GrowIntercepts;
  pinrc := @TMapUtilRoutines.intercepts[TMapUtilRoutines.intercept_p];
  pinrc.frac := frac;
  pinrc.isaline := false;
  pinrc.d.thing := thing;
  inc(TMapUtilRoutines.intercept_p);

  result := true; // keep going
end;

//==============================================================================
//
// P_TraverseIntercepts
// Returns true if the traverser function returns true
// for all lines.
//
//==============================================================================
class function TMapUtilLocalRoutines.P_TraverseIntercepts(func: traverser_t; maxfrac: fixed_t): boolean;
var
  i: integer;
  dist: fixed_t;
  scan: integer;
  _in: Pintercept_t;
begin
  _in := nil; // shut up compiler warning

  for i := 0 to TMapUtilRoutines.intercept_p - 1 do
  begin
    dist := MAXINT;

    for scan := 0 to TMapUtilRoutines.intercept_p - 1 do
    begin
      if TMapUtilRoutines.intercepts[scan].frac < dist then
      begin
        dist := TMapUtilRoutines.intercepts[scan].frac;
        _in := @TMapUtilRoutines.intercepts[scan];
      end;
    end;

    if dist > maxfrac then
    begin
      result := true; // checked everything in range
      exit;
    end;

    if not func(_in) then
    begin
      result := false; // don't bother going farther
      exit;
    end;
    _in.frac := MAXINT;
  end;

  result := true; // everything was traversed
end;

//==============================================================================
// P_PathTraverse32
//
// P_PathTraverse
// Traces a line from x1,y1 to x2,y2,
// calling the traverser function for each.
// Returns true if the traverser function returns true
// for all lines.
//
//==============================================================================
class function TMapUtilLocalRoutines.P_PathTraverse32(x1, y1, x2, y2: fixed_t; flags: integer;
  trav: traverser_t): boolean;
var
  xt1: fixed_t;
  yt1: fixed_t;
  xt2: fixed_t;
  yt2: fixed_t;
  xstep: fixed_t;
  ystep: fixed_t;
  partial: fixed_t;
  xintercept: fixed_t;
  yintercept: fixed_t;
  mapx: integer;
  mapy: integer;
  mapxstep: integer;
  mapystep: integer;
  count: integer;
begin
  TMapUtilLocalRoutines.earlyout := flags and PT_EARLYOUT <> 0;

  inc(TRendererMain.validcount);
  TMapUtilRoutines.intercept_p := 0;

  if (x1 - TSetupBaseRoutines.bmaporgx) and (MAPBLOCKSIZE - 1) = 0 then
    x1 := x1 + FRACUNIT; // don't side exactly on a line

  if (y1 - TSetupBaseRoutines.bmaporgy) and (MAPBLOCKSIZE - 1) = 0 then
    y1 := y1 + FRACUNIT; // don't side exactly on a line

  TMapUtilRoutines.trace.x := x1;
  TMapUtilRoutines.trace.y := y1;
  TMapUtilRoutines.trace.dx := x2 - x1;
  TMapUtilRoutines.trace.dy := y2 - y1;

  x1 := x1 - TSetupBaseRoutines.bmaporgx;
  y1 := y1 - TSetupBaseRoutines.bmaporgy;
  xt1 := TEngineMapBlockRoutines.MapBlockInt(x1);
  yt1 := TEngineMapBlockRoutines.MapBlockInt(y1);

  x2 := x2 - TSetupBaseRoutines.bmaporgx;
  y2 := y2 - TSetupBaseRoutines.bmaporgy;
  xt2 := TEngineMapBlockRoutines.MapBlockInt(x2);
  yt2 := TEngineMapBlockRoutines.MapBlockInt(y2);

  if xt2 > xt1 then
  begin
    mapxstep := 1;
    partial := FRACUNIT - (TEngineMapBlockRoutines.MapToFrac(x1) and (FRACUNIT - 1));
    ystep := TEngineFixedRoutines.FixedDiv(y2 - y1, abs(x2 - x1));
  end
  else if xt2 < xt1 then
  begin
    mapxstep := -1;
    partial := TEngineMapBlockRoutines.MapToFrac(x1) and (FRACUNIT - 1);
    ystep := TEngineFixedRoutines.FixedDiv(y2 - y1, abs(x2 - x1));
  end
  else
  begin
    mapxstep := 0;
    partial := FRACUNIT;
    ystep := 256 * FRACUNIT;
  end;

  yintercept := TEngineMapBlockRoutines.MapToFrac(y1) + TEngineFixedRoutines.FixedMul(partial, ystep);

  if yt2 > yt1 then
  begin
    mapystep := 1;
    partial := FRACUNIT - (TEngineMapBlockRoutines.MapToFrac(y1) and (FRACUNIT - 1));
    xstep := TEngineFixedRoutines.FixedDiv(x2 - x1, abs(y2 - y1));
  end
  else if yt2 < yt1 then
  begin
    mapystep := -1;
    partial := TEngineMapBlockRoutines.MapToFrac(y1) and (FRACUNIT - 1);
    xstep := TEngineFixedRoutines.FixedDiv(x2 - x1, abs(y2 - y1));
  end
  else
  begin
    mapystep := 0;
    partial := FRACUNIT;
    xstep := 256 * FRACUNIT;
  end;

  xintercept := TEngineMapBlockRoutines.MapToFrac(x1) + TEngineFixedRoutines.FixedMul(partial, xstep);

  // Step through map blocks.
  // Count is present to prevent a round off error
  // from skipping the break.
  mapx := xt1;
  mapy := yt1;

  for count := 0 to 63 do
  begin
    if flags and PT_ADDLINES <> 0 then
    begin
      if not TMapUtilRoutines.P_BlockLinesIterator(mapx, mapy, PIT_AddLineIntercepts) then
      begin
        result := false; // early out
        exit;
      end;
    end;

    if flags and PT_ADDTHINGS <> 0 then
    begin
      if not TMapUtilRoutines.P_BlockThingsIterator(mapx, mapy, PIT_AddThingIntercepts) then
      begin
        result := false;// early out
        exit;
      end;
    end;

    if (mapx = xt2) and (mapy = yt2) then
      break;

    if TEngineFixedRoutines.FixedInt(yintercept) = mapy then
    begin
      yintercept := yintercept + ystep;
      mapx := mapx + mapxstep;
    end
    else if TEngineFixedRoutines.FixedInt(xintercept) = mapx then
    begin
      xintercept := xintercept + xstep;
      mapy := mapy + mapystep;
    end;
  end;

  // go through the sorted list
  result := P_TraverseIntercepts(trav, FRACUNIT);
end;

//==============================================================================
//
// P_PathTraverse64
//
//==============================================================================
class function TMapUtilLocalRoutines.P_PathTraverse64(x1, y1, x2, y2: fixed_t; flags: integer;
  trav: traverser_t): boolean;
var
  _x1, _x2, _y1, _y2: int64;
  xt1: fixed_t;
  yt1: fixed_t;
  xt2: fixed_t;
  yt2: fixed_t;
  xstep: fixed_t;
  ystep: fixed_t;
  partial: fixed_t;
  xintercept: fixed_t;
  yintercept: fixed_t;
  mapx: integer;
  mapx1: integer;
  mapy: integer;
  mapy1: integer;
  mapxstep: integer;
  mapystep: integer;
  count: integer;
begin
  TMapUtilLocalRoutines.earlyout := flags and PT_EARLYOUT <> 0;

  inc(TRendererMain.validcount);
  TMapUtilRoutines.intercept_p := 0;

  if (x1 - TSetupBaseRoutines.bmaporgx) and (MAPBLOCKSIZE - 1) = 0 then
    x1 := x1 + FRACUNIT; // don't side exactly on a line

  if (y1 - TSetupBaseRoutines.bmaporgy) and (MAPBLOCKSIZE - 1) = 0 then
    y1 := y1 + FRACUNIT; // don't side exactly on a line

  TMapUtilRoutines.trace.x := x1;
  TMapUtilRoutines.trace.y := y1;
  TMapUtilRoutines.trace.dx := x2 - x1;
  TMapUtilRoutines.trace.dy := y2 - y1;

  _x1 := int64(x1) - TSetupBaseRoutines.bmaporgx;
  _y1 := int64(y1) - TSetupBaseRoutines.bmaporgy;
  xt1 := _x1 shr MAPBLOCKSHIFT;
  yt1 := _y1 shr MAPBLOCKSHIFT;

  mapx1 := _x1 shr MAPBTOFRAC;
  mapy1 := _y1 shr MAPBTOFRAC;

  _x2 := int64(x2) - TSetupBaseRoutines.bmaporgx;
  _y2 := int64(y2) - TSetupBaseRoutines.bmaporgy;
  xt2 := _x2 shr MAPBLOCKSHIFT;
  yt2 := _y2 shr MAPBLOCKSHIFT;

  x1 := x1 - TSetupBaseRoutines.bmaporgx;
  y1 := y1 - TSetupBaseRoutines.bmaporgy;
  x2 := x2 - TSetupBaseRoutines.bmaporgx;
  y2 := y2 - TSetupBaseRoutines.bmaporgy;

  if xt2 > xt1 then
  begin
    mapxstep := 1;
    partial := FRACUNIT - (mapx1 and (FRACUNIT - 1));
    ystep := TEngineFixedRoutines.FixedDiv(y2 - y1, abs(x2 - x1));
  end
  else if xt2 < xt1 then
  begin
    mapxstep := -1;
    partial := mapx1 and (FRACUNIT - 1);
    ystep := TEngineFixedRoutines.FixedDiv(y2 - y1, abs(x2 - x1));
  end
  else
  begin
    mapxstep := 0;
    partial := FRACUNIT;
    ystep := 256 * FRACUNIT;
  end;

  yintercept := TEngineMapBlockRoutines.MapToFrac(y1) + TEngineFixedRoutines.FixedMul(partial, ystep);

  if yt2 > yt1 then
  begin
    mapystep := 1;
    partial := FRACUNIT - (mapy1 and (FRACUNIT - 1));
    xstep := TEngineFixedRoutines.FixedDiv(x2 - x1, abs(y2 - y1));
  end
  else if yt2 < yt1 then
  begin
    mapystep := -1;
    partial := mapy1 and (FRACUNIT - 1);
    xstep := TEngineFixedRoutines.FixedDiv(x2 - x1, abs(y2 - y1));
  end
  else
  begin
    mapystep := 0;
    partial := FRACUNIT;
    xstep := 256 * FRACUNIT;
  end;

  xintercept := TEngineMapBlockRoutines.MapToFrac(x1) + TEngineFixedRoutines.FixedMul(partial, xstep);

  // Step through map blocks.
  // Count is present to prevent a round off error
  // from skipping the break.
  mapx := xt1;
  mapy := yt1;

  for count := 0 to 63 do
  begin
    if flags and PT_ADDLINES <> 0 then
    begin
      if not TMapUtilRoutines.P_BlockLinesIterator(mapx, mapy, PIT_AddLineIntercepts) then
      begin
        result := false; // early out
        exit;
      end;
    end;

    if flags and PT_ADDTHINGS <> 0 then
    begin
      if not TMapUtilRoutines.P_BlockThingsIterator(mapx, mapy, PIT_AddThingIntercepts) then
      begin
        result := false;// early out
        exit;
      end;
    end;

    if (mapx = xt2) and (mapy = yt2) then
      break;

    if TEngineFixedRoutines.FixedInt(yintercept) = mapy then
    begin
      yintercept := yintercept + ystep;
      mapx := mapx + mapxstep;
    end
    else if TEngineFixedRoutines.FixedInt(xintercept) = mapx then
    begin
      xintercept := xintercept + xstep;
      mapy := mapy + mapystep;
    end;
  end;

  // go through the sorted list
  result := P_TraverseIntercepts(trav, FRACUNIT);
end;

//==============================================================================
//
// P_PathTraverse
//
//==============================================================================
class function TMapUtilRoutines.P_PathTraverse(x1, y1, x2, y2: fixed_t; flags: integer;
  trav: traverser_t): boolean;
begin
  if TSetupBaseRoutines.largemap or TSetupBaseRoutines.internalblockmapformat then
    result := TMapUtilLocalRoutines.P_PathTraverse64(x1, y1, x2, y2, flags, trav)
  else
    result := TMapUtilLocalRoutines.P_PathTraverse32(x1, y1, x2, y2, flags, trav)
end;

//==============================================================================
//
// PIT_LineTrace
//
//==============================================================================
class function TMapUtilLocalRoutines.PIT_LineTrace(ld: Pline_t): boolean;
var
  A1, B1, C1: int64;
  A2, B2, C2: int64;
  det: int64;
  x, y: int64;
  dist1, dist2: int64;
begin
  if ld.backsector <> nil then
  begin
    result := true;
    exit;
  end;

  if (TMapUtilLocalRoutines.LTbbox[BOX_RIGHT] <= ld.bbox[BOX_LEFT]) or
     (TMapUtilLocalRoutines.LTbbox[BOX_LEFT] >= ld.bbox[BOX_RIGHT]) or
     (TMapUtilLocalRoutines.LTbbox[BOX_TOP] <= ld.bbox[BOX_BOTTOM]) or
     (TMapUtilLocalRoutines.LTbbox[BOX_BOTTOM] >= ld.bbox[BOX_TOP]) then
  begin
    result := true;
    exit;
  end;

  if TMapUtilRoutines.P_BoxOnLineSide(@TMapUtilLocalRoutines.LTbbox, ld) <> -1 then
  begin
    result := true;
    exit;
  end;

  A1 := TMapUtilLocalRoutines.LTtoy - TMapUtilLocalRoutines.LTfromy;
  B1 := TMapUtilLocalRoutines.LTfromx - TMapUtilLocalRoutines.LTtox;
  C1 := (A1 * TMapUtilLocalRoutines.LTfromx) div FRACUNIT + (B1 * TMapUtilLocalRoutines.LTfromy) div FRACUNIT;

  A2 := ld.v2.y - ld.v1.y;
  B2 := ld.v1.x - ld.v2.x;
  C2 := (A2 * ld.v1.x) div FRACUNIT + (B2 * ld.v1.y) div FRACUNIT;

  det := (A1 * B2) div FRACUNIT - (A2 * B1) div FRACUNIT;
  if det <> 0 then
  begin
    x := (B2 * C1 - B1 * C2) div det;
    y := (A1 * C2 - A2 * C1) div det;
    dist1 := ((TMapUtilLocalRoutines.LTfromx - x) div FRACUNIT) * (TMapUtilLocalRoutines.LTfromx - x) + ((TMapUtilLocalRoutines.LTfromy - y) div FRACUNIT) * (TMapUtilLocalRoutines.LTfromy - y);
    dist2 := ((TMapUtilLocalRoutines.LTfromx - TMapUtilLocalRoutines.LTtox) div FRACUNIT) * (TMapUtilLocalRoutines.LTfromx - TMapUtilLocalRoutines.LTtox) + ((TMapUtilLocalRoutines.LTfromy - TMapUtilLocalRoutines.LTtoy) div FRACUNIT) * (TMapUtilLocalRoutines.LTfromy - TMapUtilLocalRoutines.LTtoy);
    if dist1 < dist2 then
    begin
      TMapUtilLocalRoutines.LTtox := x;
      TMapUtilLocalRoutines.LTtoy := y;
      TMapUtilLocalRoutines.LTline := ld;
    end;
  end;

  result := true;
end;

//==============================================================================
//
// P_LineTrace
//
//==============================================================================
class procedure TMapUtilRoutines.P_LineTrace(const fromx, fromy, fromz: fixed_t; const tox, toy, toz: fixed_t; out newx, newy, newz: fixed_t);
var
  xl: integer;
  xh: integer;
  yl: integer;
  yh: integer;
  bx: integer;
  by: integer;
  floor, ceiling: fixed_t;
begin
  TMapUtilLocalRoutines.LTbbox[BOX_LEFT] := TDelphiRoutines.MinI(fromx, tox);
  TMapUtilLocalRoutines.LTbbox[BOX_RIGHT] := TDelphiRoutines.MaxI(fromx, tox);
  TMapUtilLocalRoutines.LTbbox[BOX_BOTTOM] := TDelphiRoutines.MinI(fromy, toy);
  TMapUtilLocalRoutines.LTbbox[BOX_TOP] := TDelphiRoutines.MaxI(fromy, toy);

  xl := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapUtilLocalRoutines.LTbbox[BOX_LEFT]) - int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS);
  xh := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapUtilLocalRoutines.LTbbox[BOX_RIGHT]) - int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS);
  yl := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapUtilLocalRoutines.LTbbox[BOX_BOTTOM]) - int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS);
  yh := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapUtilLocalRoutines.LTbbox[BOX_TOP]) - int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS);

  TMapUtilLocalRoutines.LTfromx := fromx;
  TMapUtilLocalRoutines.LTfromy := fromy;
  TMapUtilLocalRoutines.LTfromz := fromz;

  TMapUtilLocalRoutines.LTtox := tox;
  TMapUtilLocalRoutines.LTtoy := toy;
  TMapUtilLocalRoutines.LTtoz := toz;

  TMapUtilLocalRoutines.LTline := nil;
  for bx := xl to xh do
    for by := yl to yh do
      P_BlockLinesIterator(bx, by, TMapUtilLocalRoutines.PIT_LineTrace);

  newx := TMapUtilLocalRoutines.LTtox;
  newy := TMapUtilLocalRoutines.LTtoy;
  if TMapUtilLocalRoutines.LTline = nil then
  begin
    floor := T3dFloorRoutines.P_3dFloorHeight(newx, newy, TMapUtilLocalRoutines.LTfromz);
    ceiling := T3dFloorRoutines.P_3dCeilingHeight(newx, newy, TMapUtilLocalRoutines.LTfromz);
    newz := TDelphiRoutines.GetIntegerInRange(TMapUtilLocalRoutines.LTtoz, floor, ceiling);
  end
  else
  begin
    floor := T3dFloorRoutines.P_3dFloorHeight(TMapUtilLocalRoutines.LTline.frontsector, newx, newy, TMapUtilLocalRoutines.LTfromz);
    ceiling := T3dFloorRoutines.P_3dCeilingHeight(TMapUtilLocalRoutines.LTline.frontsector, newx, newy, TMapUtilLocalRoutines.LTfromz);
    newz := TDelphiRoutines.GetIntegerInRange(TMapUtilLocalRoutines.LTtoz, floor, ceiling);
  end;
end;

{$IFDEF HEXEN}
//==============================================================================
//
// P_RoughBlockCheck
//
//==============================================================================
class function TMapUtilLocalRoutines.P_RoughBlockCheck(mo: Pmobj_t; index: integer): Pmobj_t;
var
  mobj: Pmobj_t;
  master: Pmobj_t;
  angle: angle_t;
  link: Pblocklinkitem_t;
  i: integer;
begin
  link := @TSetupBaseRoutines.blocklinks[index];

  for i := 0 to link.size - 1 do
  begin
    mobj := link.links[i];
    if mo.player <> nil then  // Minotaur looking around player
    begin
      if (mobj.flags and MF_COUNTKILL <> 0) or
         ((mobj.player <> nil) and (mobj <> mo)) then
      begin
        if mobj.flags and MF_SHOOTABLE = 0 then
        begin
          continue;
        end;

        if mobj.flags2 and MF2_DORMANT <> 0 then
        begin
          continue;
        end;

        if (mobj._type = Ord(MT_MINOTAUR)) and
           (Pmobj_t(mobj.special1) = mo) then
        begin
          continue;
        end;

        if TGameSession.NetGame and (TGameSession.DeathMatch = 0) and (mobj.player <> nil) then
        begin
          continue;
        end;

        if TSightRoutines.P_CheckSight(mo, mobj) then
        begin
          result := mobj;
          exit;
        end;

      end;
    end

    else if mo._type = Ord(MT_MINOTAUR) then  // looking around minotaur
    begin
      master := Pmobj_t(mo.special1);
      if (mobj.flags and MF_COUNTKILL <> 0) or
         ((mobj.player <> nil) and (mobj <> master)) then
      begin
        if mobj.flags and MF_SHOOTABLE = 0 then
        begin
          continue;
        end;

        if mobj.flags2 and MF2_DORMANT <> 0 then
        begin
          continue;
        end;

        if (mobj._type = Ord(MT_MINOTAUR)) and
           (mobj.special1 = mo.special1) then
        begin
          continue;
        end;

        if TGameSession.NetGame and (TGameSession.DeathMatch = 0) and (mobj.player <> nil) then
        begin
          continue;
        end;

        if TSightRoutines.P_CheckSight(mo, mobj) then
        begin
          result := mobj;
          exit;
        end;
      end;
    end

    else if mo._type = Ord(MT_MSTAFF_FX2) then  // bloodscourge
    begin
      if (mobj.flags and MF_COUNTKILL <> 0) or
         ((mobj.player <> nil) and (mobj <> mo.target)) and
         (mobj.flags2 and MF2_DORMANT = 0) then
      begin
        if mobj.flags and MF_SHOOTABLE = 0 then
        begin
          continue;
        end;

        if TGameSession.NetGame and (TGameSession.DeathMatch = 0) and (mobj.player <> nil) then
        begin
          continue;
        end;

        if TSightRoutines.P_CheckSight(mo, mobj) then
        begin
          master := mo.target;
          angle := TRendererMain.R_PointToAngle2(master.x, master.y, mobj.x, mobj.y) - master.angle;
          angle := angle shr 24;
          if (angle > 226) or (angle < 30) then
          begin
            result := mobj;
            exit;
          end;
        end;
      end;
    end

    else  // spirits
    begin
      if ((mobj.flags and MF_COUNTKILL <> 0) or
          ((mobj.player <> nil) and (mobj <> mo.target))) and
         (mobj.flags2 and MF2_DORMANT = 0) then
      begin
        if mobj.flags and MF_SHOOTABLE = 0 then
        begin
          continue;
        end;

        if TGameSession.NetGame and (TGameSession.DeathMatch = 0) and (mobj.player = nil) then
        begin
          continue;
        end;

        if mobj = mo.target then
        begin
          continue;
        end;

        if TSightRoutines.P_CheckSight(mo, mobj) then
        begin
          result := mobj;
          exit;
        end;
      end;
    end;
  end;

  result := nil;
end;

//==============================================================================
//
// P_RoughMonsterSearch
//
// Searches though the surrounding mapblocks for monsters/players
//    distance is in MAPBLOCKUNITS
//
//==============================================================================
class function TMapUtilRoutines.P_RoughMonsterSearch(mo: Pmobj_t; distance: integer): Pmobj_t;
var
  blockX: integer;
  blockY: integer;
  startX, startY: integer;
  blockIndex: integer;
  firstStop: integer;
  secondStop: integer;
  thirdStop: integer;
  finalStop: integer;
  count: integer;
begin
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    startX := TEngineMapBlockRoutines.MapBlockIntX(int64(mo.x) - int64(TSetupBaseRoutines.bmaporgx));
    startY := TEngineMapBlockRoutines.MapBlockIntY(int64(mo.y) - int64(TSetupBaseRoutines.bmaporgy));
  end
  else
  begin
    startX := TEngineMapBlockRoutines.MapBlockInt(mo.x - TSetupBaseRoutines.bmaporgx);
    startY := TEngineMapBlockRoutines.MapBlockInt(mo.y - TSetupBaseRoutines.bmaporgy);
  end;

  if (startX >= 0) and (startX < TSetupBaseRoutines.bmapwidth) and (startY >= 0) and (startY < TSetupBaseRoutines.bmapheight) then
  begin
    result := TMapUtilLocalRoutines.P_RoughBlockCheck(mo, startY * TSetupBaseRoutines.bmapwidth + startX);
    if result <> nil then
    begin // found a target right away
      exit;
    end;
  end;

  for count := 1 to distance do
  begin
    blockX := startX - count;
    blockY := startY - count;

    if blockY < 0 then
      blockY := 0
    else if blockY >= TSetupBaseRoutines.bmapheight then
      blockY := TSetupBaseRoutines.bmapheight - 1;

    if blockX < 0 then
      blockX := 0
    else if blockX >= TSetupBaseRoutines.bmapwidth then
      blockX := TSetupBaseRoutines.bmapwidth - 1;

    blockIndex := blockY * TSetupBaseRoutines.bmapwidth + blockX;
    firstStop := startX + count;
    if firstStop < 0 then
      continue;

    if firstStop >= TSetupBaseRoutines.bmapwidth then
      firstStop := TSetupBaseRoutines.bmapwidth - 1;

    secondStop := startY + count;
    if secondStop < 0 then
      continue;

    if secondStop >= TSetupBaseRoutines.bmapheight then
      secondStop := TSetupBaseRoutines.bmapheight - 1;

    thirdStop := secondStop * TSetupBaseRoutines.bmapwidth + blockX;
    secondStop := secondStop * TSetupBaseRoutines.bmapwidth + firstStop;
    firstStop := firstStop + blockY * TSetupBaseRoutines.bmapwidth;
    finalStop := blockIndex;

    // Trace the first block section (along the top)
    while blockIndex <= firstStop do
    begin
      result := TMapUtilLocalRoutines.P_RoughBlockCheck(mo, blockIndex);
      if result <> nil then
      begin
        exit;
      end;
      inc(blockIndex);
    end;

    // Trace the second block section (right edge)
    dec(blockIndex);
    while blockIndex <= secondStop do
    begin
      result := TMapUtilLocalRoutines.P_RoughBlockCheck(mo, blockIndex);
      if result <> nil then
      begin
        exit;
      end;
      blockIndex := blockIndex + TSetupBaseRoutines.bmapwidth;
    end;

    // Trace the third block section (bottom edge)
    blockIndex := blockIndex - TSetupBaseRoutines.bmapwidth;
    while blockIndex >= thirdStop do
    begin
      result := TMapUtilLocalRoutines.P_RoughBlockCheck(mo, blockIndex);
      if result <> nil then
      begin
        exit;
      end;
      dec(blockIndex);
    end;

    // Trace the final block section (left edge)
    inc(blockindex);
    while blockIndex > finalStop do
    begin
      result := TMapUtilLocalRoutines.P_RoughBlockCheck(mo, blockIndex);
      if result <> nil then
      begin
        exit;
      end;
      blockIndex := blockIndex - TSetupBaseRoutines.bmapwidth;
    end;
  end;
  result := nil;
end;

{$ENDIF}
end.

