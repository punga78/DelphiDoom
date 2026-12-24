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

unit p_maputl;

{$I Doom32.inc}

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
    class function P_AproxDistance(ADx: fixed_t; ADy: fixed_t): fixed_t; static;
    //==============================================================================
    //
    // P_PointOnLineSide
    //
    //==============================================================================
    /// <summary>
    ///   Returns 0 when the point (x, y) is on the front side of line, 1 when on the back side. Handles vertical and
    ///   horizontal lines directly and uses a fixed point cross product otherwise.
    /// </summary>
    class function P_PointOnLineSide(AX: fixed_t; AY: fixed_t; ALine: Pline_t): integer; static;
    //==============================================================================
    //
    // P_BoxOnLineSide
    //
    //==============================================================================
    /// <summary>
    ///   Considers the line infinite and tests the box tmbox (BOX_TOP, BOTTOM, LEFT, RIGHT) against it. Returns side
    ///   0 or 1, or -1 when the box crosses the line. Stops the game on an unknown slope type.
    /// </summary>
    class function P_BoxOnLineSide(ATmbox: Pfixed_tArray; ALd: Pline_t): integer; static;
    //==============================================================================
    //
    // P_InterceptVector
    //
    //==============================================================================
    /// <summary>
    ///   Returns the fractional position along the divline v1 where it meets v2 (fixed point), or 0 when they are
    ///   parallel. Used by the traversers that add lines and things to the intercept list.
    /// </summary>
    class function P_InterceptVector(AV2: Pdivline_t; AV1: Pdivline_t): fixed_t; static;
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
    class procedure P_LineOpening(ALinedef: Pline_t; ACheck3dfloor: boolean); static;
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
    class procedure P_LineOpeningTM(ALinedef: Pline_t; ACheck3dfloor: boolean); static;
    //==============================================================================
    //
    // P_UnsetThingPosition
    //
    //==============================================================================
    /// <summary>
    ///   Unlinks thing from the sector thing list of its subsector and from the blockmap (and from the secnode lists
    ///   where the game uses them). Must be called before the position of the thing changes.
    /// </summary>
    class procedure P_UnsetThingPosition(AThing: Pmobj_t); static;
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
    class procedure P_SetThingPosition(AThing: Pmobj_t); static;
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
    class function P_BlockLinesIterator(AX, AY: integer; AFunc: ltraverser_t): boolean; static;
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
    class function P_BlockThingsIterator(AX, AY: integer; AFunc: ttraverser_t): boolean; static;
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
    class function P_PathTraverse(AX1, AY1, AX2, AY2: fixed_t; AFlags: integer;
      ATrav: traverser_t): boolean; static;
    //==============================================================================
    //
    // P_PointOnDivlineSide
    //
    //==============================================================================
    /// <summary>
    ///   Returns 0 for the front and 1 for the back side of the divline for the point (x, y). Uses 64 bit arithmetic
    ///   on large maps, 32 bit otherwise.
    /// </summary>
    class function P_PointOnDivlineSide(AX: fixed_t; AY: fixed_t; ALine: Pdivline_t): integer; static;
    //==============================================================================
    //
    // P_MakeDivline
    //
    //==============================================================================
    /// <summary>
    ///   Fills the divline dl from the linedef li: start point is v1 and the deltas are the dx and dy of the line.
    /// </summary>
    class procedure P_MakeDivline(ALi: Pline_t; ADl: Pdivline_t); static;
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
    class function P_RoughMonsterSearch(AMo: Pmobj_t; ADistance: integer): Pmobj_t; static;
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
    class procedure P_LineTrace(const AFromx, AFromy, AFromz: fixed_t; const ATox, AToy, AToz: fixed_t; out ANewx, ANewy, ANewz: fixed_t); static;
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
    class function P_AproxDistance32(ADx: fixed_t; ADy: fixed_t): fixed_t; static;
    class function P_AproxDistance64(ADx: fixed_t; ADy: fixed_t): fixed_t; static;
    class function P_PointOnDivlineSide32(AX: fixed_t; AY: fixed_t; ALine: Pdivline_t): integer; static;
    class function P_PointOnDivlineSide64(AX: fixed_t; AY: fixed_t; ALine: Pdivline_t): integer; static;
    class function PIT_AddLineIntercepts(ALd: Pline_t): boolean; static;
    class function PIT_AddThingIntercepts(AThing: Pmobj_t): boolean; static;
    class function P_TraverseIntercepts(AFunc: traverser_t; AMaxfrac: fixed_t): boolean; static;
    class function P_PathTraverse32(AX1, AY1, AX2, AY2: fixed_t; AFlags: integer;
      ATrav: traverser_t): boolean; static;
    class function P_PathTraverse64(AX1, AY1, AX2, AY2: fixed_t; AFlags: integer;
      ATrav: traverser_t): boolean; static;
    class function PIT_LineTrace(ALd: Pline_t): boolean; static;
{$IFDEF HEXEN}
    class function P_RoughBlockCheck(AMo: Pmobj_t; AIndex: integer): Pmobj_t; static;
{$ENDIF}
  end;

//==============================================================================
// P_AproxDistance32
//
// P_AproxDistance
// Gives an estimation of distance (not exact)
//
//==============================================================================
class function TMapUtilLocalRoutines.P_AproxDistance32(ADx: fixed_t; ADy: fixed_t): fixed_t;
begin
  ADx := abs(ADx);
  ADy := abs(ADy);
  if ADx < ADy then
    result := ADx + ADy - TDelphiRoutines._SHR1(ADx)
  else
    result := ADx + ADy - TDelphiRoutines._SHR1(ADy);
end;

//==============================================================================
//
// P_AproxDistance64
//
//==============================================================================
class function TMapUtilLocalRoutines.P_AproxDistance64(ADx: fixed_t; ADy: fixed_t): fixed_t;
var
  LDx64, LDy64: int64;
  LDist: int64;
begin
  LDx64 := abs(ADx);
  LDy64 := abs(ADy);
  if LDx64 < LDy64 then
    LDist := LDy64 + LDx64 div 2
  else
    LDist := LDx64 + LDy64 div 2;
  if LDist > MAXINT then
    result := MAXINT
  else
    result := LDist;
end;

//==============================================================================
//
// P_AproxDistance
//
//==============================================================================
class function TMapUtilRoutines.P_AproxDistance(ADx: fixed_t; ADy: fixed_t): fixed_t;
begin
  if TSetupBaseRoutines.largemap then
    result := TMapUtilLocalRoutines.P_AproxDistance64(ADx, ADy)
  else
    result := TMapUtilLocalRoutines.P_AproxDistance32(ADx, ADy);
end;

//==============================================================================
//
// P_PointOnLineSide
// Returns 0 or 1
//
//==============================================================================
class function TMapUtilRoutines.P_PointOnLineSide(AX: fixed_t; AY: fixed_t; ALine: Pline_t): integer;
var
  LDx: fixed_t;
  LDy: fixed_t;
  LLeft: fixed_t;
  LRight: fixed_t;
begin
  if ALine.dx = 0 then
  begin
    if AX <= ALine.v1.x then
      result := TDelphiRoutines.intval(ALine.dy > 0)
    else
      result := TDelphiRoutines.intval(ALine.dy < 0);
    exit;
  end;

  if ALine.dy = 0 then
  begin
    if AY <= ALine.v1.y then
      result := TDelphiRoutines.intval(ALine.dx < 0)
    else
      result := TDelphiRoutines.intval(ALine.dx > 0);
    exit;
  end;

  LDx := AX - ALine.v1.x;
  LDy := AY - ALine.v1.y;

  LLeft := TEngineFixedRoutines.IntFixedMul(ALine.dy, LDx);
  LRight := TEngineFixedRoutines.FixedIntMul(LDy, ALine.dx);

  if LRight < LLeft then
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
class function TMapUtilRoutines.P_BoxOnLineSide(ATmbox: Pfixed_tArray; ALd: Pline_t): integer;
var
  LP1: integer;
  LP2: integer;
begin
  case ALd.slopetype of
    ST_HORIZONTAL:
      begin
        LP1 := TDelphiRoutines.intval(ATmbox[BOX_TOP] > ALd.v1.y);
        LP2 := TDelphiRoutines.intval(ATmbox[BOX_BOTTOM] > ALd.v1.y);
        if ALd.dx < 0 then
        begin
          LP1 := LP1 xor 1;
          LP2 := LP2 xor 1;
        end;
      end;
    ST_VERTICAL:
      begin
        LP1 := TDelphiRoutines.intval(ATmbox[BOX_RIGHT] < ALd.v1.x);
        LP2 := TDelphiRoutines.intval(ATmbox[BOX_LEFT] < ALd.v1.x);
        if ALd.dy < 0 then
        begin
          LP1 := LP1 xor 1;
          LP2 := LP2 xor 1;
        end;
      end;
    ST_POSITIVE:
      begin
        LP1 := P_PointOnLineSide(ATmbox[BOX_LEFT], ATmbox[BOX_TOP], ALd);
        LP2 := P_PointOnLineSide(ATmbox[BOX_RIGHT], ATmbox[BOX_BOTTOM], ALd);
      end;
    ST_NEGATIVE:
      begin
        LP1 := P_PointOnLineSide(ATmbox[BOX_RIGHT], ATmbox[BOX_TOP], ALd);
        LP2 := P_PointOnLineSide(ATmbox[BOX_LEFT], ATmbox[BOX_BOTTOM], ALd);
      end;
  else
    begin
      LP1 := 0;
      LP2 := 0;
      I_Error('P_BoxOnLineSide(): wierd slopetype %d', [Ord(ALd.slopetype)]);
    end;
  end;
  if LP1 = LP2 then
    result := LP1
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
class function TMapUtilLocalRoutines.P_PointOnDivlineSide32(AX: fixed_t; AY: fixed_t; ALine: Pdivline_t): integer;
var
  LDx: fixed_t;
  LDy: fixed_t;
  LLeft: fixed_t;
  LRight: fixed_t;
begin
  if ALine.dx = 0 then
  begin
    if AX <= ALine.x then
    begin
      if ALine.dy > 0 then
        result := 1
      else
        result := 0;
    end
    else
    begin
      if ALine.dy < 0 then
        result := 1
      else
        result := 0;
    end;
    exit;
  end;

  if ALine.dy = 0 then
  begin
    if AY <= ALine.y then
    begin
      if ALine.dx < 0 then
        result := 1
      else
        result := 0;
    end
    else
    begin
      if ALine.dx > 0 then
        result := 1
      else
        result := 0;
    end;
    exit;
  end;

  LDx := AX - ALine.x;
  LDy := AY - ALine.y;

  // try to quickly decide by looking at sign bits
  if ((ALine.dy xor ALine.dx xor LDx xor LDy) and $80000000) <> 0 then
  begin                                                              //(left is negative)
    result := (ALine.dy xor LDx) and $80000000;
    if result <> 0 then
      result := 1;
    exit;
  end;

  LLeft := TEngineFixedRoutines.FixedMul88(ALine.dy, LDx);
  LRight := TEngineFixedRoutines.FixedMul88(LDy, ALine.dx);

  if LRight < LLeft then
    result := 0  // front side
  else
    result := 1; // back side
end;

//==============================================================================
//
// P_PointOnDivlineSide64
//
//==============================================================================
class function TMapUtilLocalRoutines.P_PointOnDivlineSide64(AX: fixed_t; AY: fixed_t; ALine: Pdivline_t): integer;
var
  LDx64: int64;
  LDy64: int64;
  LLeft64: int64;
  LRight64: int64;
begin
  if ALine.dx = 0 then
  begin
    if AX <= ALine.x then
    begin
      if ALine.dy > 0 then
        result := 1
      else
        result := 0;
    end
    else
    begin
      if ALine.dy < 0 then
        result := 1
      else
        result := 0;
    end;
    exit;
  end;

  if ALine.dy = 0 then
  begin
    if AY <= ALine.y then
    begin
      if ALine.dx < 0 then
        result := 1
      else
        result := 0;
    end
    else
    begin
      if ALine.dx > 0 then
        result := 1
      else
        result := 0;
    end;
    exit;
  end;

  LDx64 := int64(AX) - int64(ALine.x);
  LDy64 := int64(AY) - int64(ALine.y);

  LLeft64 := int64(ALine.dy) * (LDx64 div 256);
  LRight64 := (LDy64 div 256) * int64(ALine.dx);

  if LRight64 < LLeft64 then
    result := 0  // front side
  else
    result := 1; // back side
end;

//==============================================================================
//
// P_PointOnDivlineSide
//
//==============================================================================
class function TMapUtilRoutines.P_PointOnDivlineSide(AX: fixed_t; AY: fixed_t; ALine: Pdivline_t): integer;
begin
  if TSetupBaseRoutines.largemap then
    result := TMapUtilLocalRoutines.P_PointOnDivlineSide64(AX, AY, ALine)
  else
    result := TMapUtilLocalRoutines.P_PointOnDivlineSide32(AX, AY, ALine);
end;

//==============================================================================
//
// P_MakeDivline
//
//==============================================================================
class procedure TMapUtilRoutines.P_MakeDivline(ALi: Pline_t; ADl: Pdivline_t);
begin
  ADl.x := ALi.v1.x;
  ADl.y := ALi.v1.y;
  ADl.dx := ALi.dx;
  ADl.dy := ALi.dy;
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
class function TMapUtilRoutines.P_InterceptVector(AV2: Pdivline_t; AV1: Pdivline_t): fixed_t;
var
  LNum: fixed_t;
  LDen: fixed_t;
begin
  LDen := TEngineFixedRoutines.FixedMul8(AV1.dy, AV2.dx) -
         TEngineFixedRoutines.FixedMul8(AV1.dx, AV2.dy);

  if LDen = 0 then
    result := 0 // Parallel
  else
  begin
    LNum := TEngineFixedRoutines.FixedMul8(AV1.x - AV2.x, AV1.dy) +
           TEngineFixedRoutines.FixedMul8(AV2.y - AV1.y, AV1.dx);
    result := TEngineFixedRoutines.FixedDiv(LNum, LDen);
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
class procedure TMapUtilRoutines.P_LineOpening(ALinedef: Pline_t; ACheck3dfloor: boolean);
var
  LFront: Psector_t;
  LBack: Psector_t;
  LMid: Psector_t;
  LLowestceiling: fixed_t;
  LHighestfloor: fixed_t;
  LLowestfloor: fixed_t;
  LDelta1, LDelta2, LRr: fixed_t;
  LThingtop: fixed_t;
begin
  if ALinedef.sidenum[1] = -1 then
  begin
    // single sided line
    TMapUtilRoutines.openrange := 0;
    exit;
  end;

  LFront := ALinedef.frontsector;
  LBack := ALinedef.backsector;

  if LFront.ceilingheight < LBack.ceilingheight then
    TMapUtilRoutines.opentop := LFront.ceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(LFront)
  else
    TMapUtilRoutines.opentop := LBack.ceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(LBack);

  if LFront.floorheight > LBack.floorheight then
  begin
    TMapUtilRoutines.openbottom := LFront.floorheight;
    TMapUtilRoutines.lowfloor := LBack.floorheight;
    TMapCheck.FloorPic := LFront.floorpic;
  end
  else
  begin
    TMapUtilRoutines.openbottom := LBack.floorheight;
    TMapUtilRoutines.lowfloor := LFront.floorheight;
    TMapCheck.FloorPic := LBack.floorpic;
  end;

  // JVAL: 3d Floors
  if ACheck3dfloor then
  begin
    LLowestceiling := TMapUtilRoutines.opentop;
    LHighestfloor := TMapUtilRoutines.openbottom;
    LLowestfloor := TMapUtilRoutines.lowfloor;
    LThingtop := TMapCheck.Thing.z + TMapCheck.Thing.height;
    if LFront.midsec >= 0 then
    begin
      LMid := @TSetupBaseRoutines.sectors[LFront.midsec];
      LRr := (LMid.ceilingheight + LMid.floorheight) div 2;
      LDelta1 := abs(TMapCheck.Thing.z - LRr);
      LDelta2 := abs(LThingtop - LRr);
      if (LMid.floorheight < LLowestceiling) and (LDelta1 >= LDelta2) then
        LLowestceiling := LMid.floorheight;
      if (LMid.ceilingheight > LHighestfloor) and (LDelta1 < LDelta2) then
        LHighestfloor := LMid.ceilingheight
      else if (LMid.ceilingheight > LLowestfloor) and (LDelta1 < LDelta2) then
        LLowestfloor := LMid.ceilingheight;
    end;
    if LBack.midsec >= 0 then
    begin
      LMid := @TSetupBaseRoutines.sectors[LBack.midsec];
      LRr := (LMid.ceilingheight + LMid.floorheight) div 2;
      LDelta1 := abs(TMapCheck.Thing.z - LRr);
      LDelta2 := abs(LThingtop - LRr);
      if (LMid.floorheight < LLowestceiling) and (LDelta1 >= LDelta2) then
        LLowestceiling := LMid.floorheight;
      if (LMid.ceilingheight > LHighestfloor) and (LDelta1 < LDelta2) then
        LHighestfloor := LMid.ceilingheight
      else if (LMid.ceilingheight > LLowestfloor) and (LDelta1 < LDelta2) then
        LLowestfloor := LMid.ceilingheight;
    end;
    if LHighestfloor > TMapUtilRoutines.openbottom then
      TMapUtilRoutines.openbottom := LHighestfloor;
    if LLowestceiling < TMapUtilRoutines.opentop then
      TMapUtilRoutines.opentop := LLowestceiling;
    if LLowestfloor > TMapUtilRoutines.lowfloor then
      TMapUtilRoutines.lowfloor := LLowestfloor;
  end;

  TMapUtilRoutines.openrange := TMapUtilRoutines.opentop - TMapUtilRoutines.openbottom;
end;

//==============================================================================
// P_LineOpeningTM
//
// JVAL: Slopes
//
//==============================================================================
class procedure TMapUtilRoutines.P_LineOpeningTM(ALinedef: Pline_t; ACheck3dfloor: boolean);
var
  LFront: Psector_t;
  LBack: Psector_t;
  LMid: Psector_t;
  LLowestceiling: fixed_t;
  LHighestfloor: fixed_t;
  LLowestfloor: fixed_t;
  LDelta1, LDelta2, LRr: fixed_t;
  LThingtop: fixed_t;
  // JVAL: Slopes
  LFrontfloorheight: fixed_t;
  LFrontceilingheight: fixed_t;
  LBackfloorheight: fixed_t;
  LBackceilingheight: fixed_t;
  LX, LY: fixed_t;  // JVAL: Slopes
  LMoside: integer;
  LPicfloor3d: integer;
begin
  if ALinedef.sidenum[1] = -1 then
  begin
    // single sided line
    TMapUtilRoutines.openrange := 0;
    exit;
  end;

  LFront := ALinedef.frontsector;
  LBack := ALinedef.backsector;

  // JVAL: Slopes
  LMoside := P_PointOnLineSide(TMapCheck.Thing.x, TMapCheck.Thing.y, ALinedef);

  LX := TMapCheck.Thing.x;
  LY := TMapCheck.Thing.y;
  if LMoside = 0 then
  begin
    LFrontfloorheight := TSlopeRoutines.P_FloorHeight(LFront, LX, LY);
    LFrontceilingheight := TSlopeRoutines.P_CeilingHeight(LFront, LX, LY);
    LBackfloorheight := TSlopeRoutines.P_FloorHeight(LBack, TMapCheck.X, TMapCheck.Y);
    LBackceilingheight := TSlopeRoutines.P_CeilingHeight(LBack, TMapCheck.X, TMapCheck.Y);
  end
  else
  begin
    LFrontfloorheight := TSlopeRoutines.P_FloorHeight(LFront, TMapCheck.X, TMapCheck.Y);
    LFrontceilingheight := TSlopeRoutines.P_CeilingHeight(LFront, TMapCheck.X, TMapCheck.Y);
    LBackfloorheight := TSlopeRoutines.P_FloorHeight(LBack, LX, LY);
    LBackceilingheight := TSlopeRoutines.P_CeilingHeight(LBack, LX, LY);
  end;

  if LFrontceilingheight < LBackceilingheight then
    TMapUtilRoutines.opentop := LFrontceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(LFront)
  else
    TMapUtilRoutines.opentop := LBackceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(LBack);

  if LFrontfloorheight > LBackfloorheight then
  begin
    TMapUtilRoutines.openbottom := LFrontfloorheight;
    TMapUtilRoutines.lowfloor := LBackfloorheight;
    TMapCheck.FloorPic := LFront.floorpic;
  end
  else
  begin
    TMapUtilRoutines.openbottom := LBackfloorheight;
    TMapUtilRoutines.lowfloor := LFrontfloorheight;
    TMapCheck.FloorPic := LBack.floorpic;
  end;

  // JVAL: 3d Floors
  if ACheck3dfloor then
  begin
    LLowestceiling := TMapUtilRoutines.opentop;
    LHighestfloor := TMapUtilRoutines.openbottom;
    LLowestfloor := TMapUtilRoutines.lowfloor;
    LThingtop := TMapCheck.Thing.z + TMapCheck.Thing.height;
    LPicfloor3d := TMapCheck.FloorPic;
    if LFront.midsec >= 0 then
    begin
      LMid := @TSetupBaseRoutines.sectors[LFront.midsec];
      LRr := (LMid.ceilingheight + LMid.floorheight) div 2;
      LDelta1 := abs(TMapCheck.Thing.z - LRr);
      LDelta2 := abs(LThingtop - LRr);
      if (LMid.floorheight < LLowestceiling) and (LDelta1 >= LDelta2) then
        LLowestceiling := LMid.floorheight;
      if (LMid.ceilingheight > LHighestfloor) and (LDelta1 < LDelta2) then
      begin
        LHighestfloor := LMid.ceilingheight;
        LPicfloor3d := LMid.ceilingpic;
      end
      else if (LMid.ceilingheight > LLowestfloor) and (LDelta1 < LDelta2) then
        LLowestfloor := LMid.ceilingheight;
    end;
    if LBack.midsec >= 0 then
    begin
      LMid := @TSetupBaseRoutines.sectors[LBack.midsec];
      LRr := (LMid.ceilingheight + LMid.floorheight) div 2;
      LDelta1 := abs(TMapCheck.Thing.z - LRr);
      LDelta2 := abs(LThingtop - LRr);
      if (LMid.floorheight < LLowestceiling) and (LDelta1 >= LDelta2) then
        LLowestceiling := LMid.floorheight;
      if (LMid.ceilingheight > LHighestfloor) and (LDelta1 < LDelta2) then
      begin
        LHighestfloor := LMid.ceilingheight;
        LPicfloor3d := LMid.ceilingpic;
      end
      else if (LMid.ceilingheight > LLowestfloor) and (LDelta1 < LDelta2) then
        LLowestfloor := LMid.ceilingheight;
    end;
    if LHighestfloor > TMapUtilRoutines.openbottom then
    begin
      TMapUtilRoutines.openbottom := LHighestfloor;
      TMapCheck.FloorPic := LPicfloor3d;
    end;
    if LLowestceiling < TMapUtilRoutines.opentop then
      TMapUtilRoutines.opentop := LLowestceiling;
    if LLowestfloor > TMapUtilRoutines.lowfloor then
      TMapUtilRoutines.lowfloor := LLowestfloor;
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
class procedure TMapUtilRoutines.P_UnsetThingPosition(AThing: Pmobj_t);
var
  LLink: Pblocklinkitem_t;
{$IFDEF DOOM}
//  i: integer;
  LBlockx: integer;
  LBlocky: integer;
{$ENDIF}
begin
  if AThing.flags and MF_NOSECTOR = 0 then
  begin
    // inert things don't need to be in blockmap?
    // unlink from subsector
    if Assigned(AThing.snext) then
      AThing.snext.sprev := AThing.sprev;

    if Assigned(AThing.sprev) then
      AThing.sprev.snext := AThing.snext
    else
      Psubsector_t(AThing.subsector).sector.thinglist := AThing.snext;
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

    TSecnodeRoutines.sector_list := AThing.touching_sectorlist;
    AThing.touching_sectorlist := nil; //to be restored by P_SetThingPosition

{$ENDIF}
  end;

  if AThing.flags and MF_NOBLOCKMAP = 0 then
  begin
    // inert things don't need to be in blockmap
    // unlink from block map
{$IFDEF DOOM}
    if TGameRoutines.G_PlayingEngineVersion < VERSION110 then // JVAL: 20210130 - Vanilla demo compatibility
    begin
      if Assigned(AThing.bnext) then
        AThing.bnext.bprev := AThing.bprev;

      if Assigned(AThing.bprev) then
        AThing.bprev.bnext := AThing.bnext
      else
      begin
        if TSetupBaseRoutines.internalblockmapformat then
        begin
          LBlockx := TEngineMapBlockRoutines.MapBlockIntX(int64(AThing.x) - int64(TSetupBaseRoutines.bmaporgx));
          LBlocky := TEngineMapBlockRoutines.MapBlockIntY(int64(AThing.y) - int64(TSetupBaseRoutines.bmaporgy));
        end
        else
        begin
          LBlockx := TEngineMapBlockRoutines.MapBlockInt(AThing.x - TSetupBaseRoutines.bmaporgx);
          LBlocky := TEngineMapBlockRoutines.MapBlockInt(AThing.y - TSetupBaseRoutines.bmaporgy);
        end;

        if (LBlockx >= 0) and (LBlockx < TSetupBaseRoutines.bmapwidth) and (LBlocky >= 0) and
          (LBlocky < TSetupBaseRoutines.bmapheight) then
          TSetupBaseRoutines.vanillablocklinks[LBlocky * TSetupBaseRoutines.bmapwidth + LBlockx] := AThing.bnext;
      end;

    end;

{$ENDIF}
    if (AThing.bpos >= 0) and (AThing.bpos < TSetupBaseRoutines.bmapsize) then
    begin
      LLink := @TSetupBaseRoutines.blocklinks[AThing.bpos];
      dec(LLink.size);
      if LLink.size = 0 then
      begin
        TZoneRoutines.Z_Free(LLink.links);
        LLink.links := nil;
        LLink.realsize := 0;
      end
      else
      begin
        LLink.links[AThing.bidx] := LLink.links[LLink.size];
        LLink.links[AThing.bidx].bidx := AThing.bidx;
      end;
      AThing.bpos := -1;
      AThing.bidx := -1;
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
class procedure TMapUtilRoutines.P_SetThingPosition(AThing: Pmobj_t);
var
  LSs: Psubsector_t;
  LSec: Psector_t;
  LBlockx: integer;
  LBlocky: integer;
  LLink: Pblocklinkitem_t;
{$IFDEF DOOM}
  LMlink: ^Pmobj_t;
{$ENDIF}
begin
  // link into subsector
  LSs := TRendererMain.R_PointInSubsector(AThing.x, AThing.y);
  AThing.subsector := LSs;

  if AThing.flags and MF_NOSECTOR = 0 then
  begin
    // invisible things don't go into the sector links
    LSec := LSs.sector;

    AThing.sprev := nil;
    AThing.snext := LSec.thinglist;

    if Assigned(LSec.thinglist) then
      LSec.thinglist.sprev := AThing;

    LSec.thinglist := AThing;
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

    TSecnodeRoutines.P_CreateSecNodeList(AThing, AThing.x, AThing.y);
    AThing.touching_sectorlist := TSecnodeRoutines.sector_list; // Attach to Thing's mobj_t
    TSecnodeRoutines.sector_list := nil; // clear for next time

{$ENDIF}
  end;

  // link into blockmap
  if AThing.flags and MF_NOBLOCKMAP = 0 then
  begin
    // inert things don't need to be in blockmap
    if TSetupBaseRoutines.internalblockmapformat then
    begin
      LBlockx := TEngineMapBlockRoutines.MapBlockIntX(int64(AThing.x) - int64(TSetupBaseRoutines.bmaporgx));
      LBlocky := TEngineMapBlockRoutines.MapBlockIntY(int64(AThing.y) - int64(TSetupBaseRoutines.bmaporgy));
    end
    else
    begin
      LBlockx := TEngineMapBlockRoutines.MapBlockInt(AThing.x - TSetupBaseRoutines.bmaporgx);
      LBlocky := TEngineMapBlockRoutines.MapBlockInt(AThing.y - TSetupBaseRoutines.bmaporgy);
    end;
{$IFDEF DOOM}

    // inert things don't need to be in blockmap
    if TGameRoutines.G_PlayingEngineVersion < VERSION110 then // JVAL: 20210130 - Vanilla demo compatibility
    begin
      // inert things don't need to be in blockmap
      if (LBlockx >= 0) and (LBlockx < TSetupBaseRoutines.bmapwidth) and (LBlocky >= 0) and
        (LBlocky < TSetupBaseRoutines.bmapheight) then
      begin
        LMlink := @TSetupBaseRoutines.vanillablocklinks[LBlocky * TSetupBaseRoutines.bmapwidth + LBlockx];
        AThing.bprev := nil;
        AThing.bnext := LMlink^;
        if Assigned(LMlink^) then
          (LMlink^).bprev := AThing;

        LMlink^ := AThing;
      end
      else
      begin
        // thing is off the map
        AThing.bnext := nil;
        AThing.bprev := nil;
      end;
    end;

{$ENDIF}
    if (LBlockx >= 0) and (LBlockx < TSetupBaseRoutines.bmapwidth) and
       (LBlocky >= 0) and (LBlocky < TSetupBaseRoutines.bmapheight) then
    begin
      AThing.bpos := LBlocky * TSetupBaseRoutines.bmapwidth + LBlockx;
      LLink := @TSetupBaseRoutines.blocklinks[AThing.bpos];
      if LLink.size >= LLink.realsize then
      begin
        LLink.links := TZoneRoutines.Z_Realloc(LLink.links, SizeOf(Pmobj_t) * (LLink.size + 8), PU_LEVEL, nil);
        LLink.realsize := LLink.size + 8;
      end;
      LLink.links[LLink.size] := AThing;
      AThing.bidx := LLink.size;
      inc(LLink.size);
    end
    else
    begin
      AThing.bpos := -1;
      AThing.bidx := -1;
    end;
  end
  else
  begin
    AThing.bpos := -1;
    AThing.bidx := -1;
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
class function TMapUtilRoutines.P_BlockLinesIterator(AX, AY: integer; AFunc: ltraverser_t): boolean;
var
  LOffset: PInteger;
  LLd: Pline_t;
  LPolyLink: Ppolyblock_t;
  LTempSeg: PPseg_t;
  LI: integer;
begin
  if (AX < 0) or (AY < 0) or (AX >= TSetupBaseRoutines.bmapwidth) or (AY >= TSetupBaseRoutines.bmapheight) then
  begin
    result := true;
    exit;
  end;

  if Assigned(TPolyobjRoutines.PolyBlockMap) then
  begin
    LPolyLink := TPolyobjRoutines.PolyBlockMap[AY * TSetupBaseRoutines.bmapwidth + AX];
    while Assigned(LPolyLink) do
    begin
      if Assigned(LPolyLink.polyobj) then
      begin
        if LPolyLink.polyobj.validcount <> TRendererMain.validcount then
        begin
          LPolyLink.polyobj.validcount := TRendererMain.validcount;
          LTempSeg := LPolyLink.polyobj.segs;
          for LI := 0 to LPolyLink.polyobj.numsegs - 1 do
          begin
            if not LTempSeg^.miniseg then
            if LTempSeg^.linedef.validcount <> TRendererMain.validcount then
            begin
              LTempSeg^.linedef.validcount := TRendererMain.validcount;
              if not AFunc(LTempSeg^.linedef) then
              begin
                result := false;
                exit;
              end;
            end;
            inc(LTempSeg);
          end;
        end;
      end;
      LPolyLink := LPolyLink.next;
    end;
  end;

  LOffset := @TSetupBaseRoutines.blockmaplump[TSetupBaseRoutines.blockmap[AY * TSetupBaseRoutines.bmapwidth + AX]];

  while LOffset^ <> - 1 do
  begin
    LLd := @TSetupBaseRoutines.lines[LOffset^];
    inc(LOffset);
{$IFDEF STRIFE}

    // [STRIFE]: set blockingline (see P_XYMovement @ p_mobj.c)
    TMapRoutines.blockingline := LLd;

{$ENDIF}
    if LLd.validcount = TRendererMain.validcount then
      continue; // line has already been checked

    LLd.validcount := TRendererMain.validcount;

    if not AFunc(LLd) then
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
class function TMapUtilRoutines.P_BlockThingsIterator(AX, AY: integer; AFunc: ttraverser_t): boolean;
var
  LI: integer;
  LLink: Pblocklinkitem_t;
{$IFDEF DOOM}
  LMobj: Pmobj_t;
{$ENDIF}
begin
  if (AX < 0) or (AY < 0) or (AX >= TSetupBaseRoutines.bmapwidth) or (AY >= TSetupBaseRoutines.bmapheight) then
  begin
    result := true;
    exit;
  end;

{$IFDEF DOOM}
  if TGameRoutines.G_PlayingEngineVersion < VERSION110 then // JVAL: 20210130 - Vanilla demo compatibility
  begin
    LMobj := TSetupBaseRoutines.vanillablocklinks[AY * TSetupBaseRoutines.bmapwidth + AX];

    while Assigned(LMobj) do
{$ELSE}
  LLink := @TSetupBaseRoutines.blocklinks[AY * TSetupBaseRoutines.bmapwidth + AX];
  for LI := 0 to LLink.size - 1 do
    if not AFunc(LLink.links[LI]) then
{$ENDIF}
    begin
{$IFDEF DOOM}
      if not AFunc(LMobj) then
      begin
        Result := False;
        exit;
      end;
      LMobj := LMobj.bnext;
{$ELSE}
      result := false;
      exit;
{$ENDIF}
    end;
{$IFDEF DOOM}
  end
  else
  begin
    LLink := @TSetupBaseRoutines.blocklinks[AY * TSetupBaseRoutines.bmapwidth + AX];
    for LI := 0 to LLink.size - 1 do
      if not AFunc(LLink.links[LI]) then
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
class function TMapUtilLocalRoutines.PIT_AddLineIntercepts(ALd: Pline_t): boolean;
var
  LS1: integer;
  LS2: integer;
  LFrac: fixed_t;
  LDl: divline_t;
  LPinrc: Pintercept_t;
begin
  // avoid precision problems with two routines
  if (TMapUtilRoutines.trace.dx > FRACUNIT * 16) or (TMapUtilRoutines.trace.dy > FRACUNIT * 16) or
     (TMapUtilRoutines.trace.dx < -FRACUNIT * 16) or (TMapUtilRoutines.trace.dy < -FRACUNIT * 16) then
  begin
    LS1 := TMapUtilRoutines.P_PointOnDivlineSide(ALd.v1.x, ALd.v1.y, @TMapUtilRoutines.trace);
    LS2 := TMapUtilRoutines.P_PointOnDivlineSide(ALd.v2.x, ALd.v2.y, @TMapUtilRoutines.trace);
  end
  else
  begin
    LS1 := TMapUtilRoutines.P_PointOnLineSide(TMapUtilRoutines.trace.x, TMapUtilRoutines.trace.y, ALd);
    LS2 := TMapUtilRoutines.P_PointOnLineSide(TMapUtilRoutines.trace.x + TMapUtilRoutines.trace.dx, TMapUtilRoutines.trace.y + TMapUtilRoutines.trace.dy, ALd);
  end;

  if LS1 = LS2 then
  begin
    result := true; // line isn't crossed
    exit;
  end;

  // hit the line
  TMapUtilRoutines.P_MakeDivline(ALd, @LDl);
  LFrac := TMapUtilRoutines.P_InterceptVector(@TMapUtilRoutines.trace, @LDl);

  if LFrac < 0 then
  begin
    result := true; // behind source
    exit;
  end;

  // try to early out the check
  if TMapUtilLocalRoutines.earlyout and (LFrac < FRACUNIT) and (not Assigned(ALd.backsector)) then
  begin
    result := false; // stop checking
    exit;
  end;

  TMapUtilRoutines.P_GrowIntercepts;
  LPinrc := @TMapUtilRoutines.intercepts[TMapUtilRoutines.intercept_p];
  LPinrc.frac := LFrac;
  LPinrc.isaline := true;
  LPinrc.d.line := ALd;
  inc(TMapUtilRoutines.intercept_p);

  result := true; // continue
end;

//==============================================================================
//
// PIT_AddThingIntercepts
//
//==============================================================================
class function TMapUtilLocalRoutines.PIT_AddThingIntercepts(AThing: Pmobj_t): boolean;
var
  LX1: fixed_t;
  LY1: fixed_t;
  LX2: fixed_t;
  LY2: fixed_t;
  LS1: integer;
  LS2: integer;
  LTracepositive: boolean;
  LDl: divline_t;
  LFrac: fixed_t;
  LPinrc: Pintercept_t;
  LR: integer;
begin
  LTracepositive := (TMapUtilRoutines.trace.dx xor TMapUtilRoutines.trace.dy) > 0;

  // check a corner to corner crossection for hit
  LR := AThing.radius;
  if LTracepositive then
  begin
    LX1 := AThing.x - LR;
    LY1 := AThing.y + LR;
    LX2 := AThing.x + LR;
    LY2 := AThing.y - LR;
  end
  else
  begin
    LX1 := AThing.x - LR;
    LY1 := AThing.y - LR;
    LX2 := AThing.x + LR;
    LY2 := AThing.y + LR;
  end;

  LS1 := TMapUtilRoutines.P_PointOnDivlineSide(LX1, LY1, @TMapUtilRoutines.trace);
  LS2 := TMapUtilRoutines.P_PointOnDivlineSide(LX2, LY2, @TMapUtilRoutines.trace);

  if LS1 = LS2 then
  begin
    result := true; // line isn't crossed
    exit;
  end;

  LDl.x := LX1;
  LDl.y := LY1;
  LDl.dx := LX2 - LX1;
  LDl.dy := LY2 - LY1;

  LFrac := TMapUtilRoutines.P_InterceptVector(@TMapUtilRoutines.trace, @LDl);

  if LFrac < 0 then
  begin
    result := true; // behind source
    exit;
  end;

  TMapUtilRoutines.P_GrowIntercepts;
  LPinrc := @TMapUtilRoutines.intercepts[TMapUtilRoutines.intercept_p];
  LPinrc.frac := LFrac;
  LPinrc.isaline := false;
  LPinrc.d.thing := AThing;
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
class function TMapUtilLocalRoutines.P_TraverseIntercepts(AFunc: traverser_t; AMaxfrac: fixed_t): boolean;
var
  LI: integer;
  LDist: fixed_t;
  LScan: integer;
  L_in: Pintercept_t;
begin
  L_in := nil; // shut up compiler warning

  for LI := 0 to TMapUtilRoutines.intercept_p - 1 do
  begin
    LDist := MAXINT;

    for LScan := 0 to TMapUtilRoutines.intercept_p - 1 do
    begin
      if TMapUtilRoutines.intercepts[LScan].frac < LDist then
      begin
        LDist := TMapUtilRoutines.intercepts[LScan].frac;
        L_in := @TMapUtilRoutines.intercepts[LScan];
      end;
    end;

    if LDist > AMaxfrac then
    begin
      result := true; // checked everything in range
      exit;
    end;

    if not AFunc(L_in) then
    begin
      result := false; // don't bother going farther
      exit;
    end;
    L_in.frac := MAXINT;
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
class function TMapUtilLocalRoutines.P_PathTraverse32(AX1, AY1, AX2, AY2: fixed_t; AFlags: integer;
  ATrav: traverser_t): boolean;
var
  LXt1: fixed_t;
  LYt1: fixed_t;
  LXt2: fixed_t;
  LYt2: fixed_t;
  LXstep: fixed_t;
  LYstep: fixed_t;
  LPartial: fixed_t;
  LXintercept: fixed_t;
  LYintercept: fixed_t;
  LMapx: integer;
  LMapy: integer;
  LMapxstep: integer;
  LMapystep: integer;
  LCount: integer;
begin
  TMapUtilLocalRoutines.earlyout := AFlags and PT_EARLYOUT <> 0;

  inc(TRendererMain.validcount);
  TMapUtilRoutines.intercept_p := 0;

  if (AX1 - TSetupBaseRoutines.bmaporgx) and (MAPBLOCKSIZE - 1) = 0 then
    AX1 := AX1 + FRACUNIT; // don't side exactly on a line

  if (AY1 - TSetupBaseRoutines.bmaporgy) and (MAPBLOCKSIZE - 1) = 0 then
    AY1 := AY1 + FRACUNIT; // don't side exactly on a line

  TMapUtilRoutines.trace.x := AX1;
  TMapUtilRoutines.trace.y := AY1;
  TMapUtilRoutines.trace.dx := AX2 - AX1;
  TMapUtilRoutines.trace.dy := AY2 - AY1;

  AX1 := AX1 - TSetupBaseRoutines.bmaporgx;
  AY1 := AY1 - TSetupBaseRoutines.bmaporgy;
  LXt1 := TEngineMapBlockRoutines.MapBlockInt(AX1);
  LYt1 := TEngineMapBlockRoutines.MapBlockInt(AY1);

  AX2 := AX2 - TSetupBaseRoutines.bmaporgx;
  AY2 := AY2 - TSetupBaseRoutines.bmaporgy;
  LXt2 := TEngineMapBlockRoutines.MapBlockInt(AX2);
  LYt2 := TEngineMapBlockRoutines.MapBlockInt(AY2);

  if LXt2 > LXt1 then
  begin
    LMapxstep := 1;
    LPartial := FRACUNIT - (TEngineMapBlockRoutines.MapToFrac(AX1) and (FRACUNIT - 1));
    LYstep := TEngineFixedRoutines.FixedDiv(AY2 - AY1, abs(AX2 - AX1));
  end
  else if LXt2 < LXt1 then
  begin
    LMapxstep := -1;
    LPartial := TEngineMapBlockRoutines.MapToFrac(AX1) and (FRACUNIT - 1);
    LYstep := TEngineFixedRoutines.FixedDiv(AY2 - AY1, abs(AX2 - AX1));
  end
  else
  begin
    LMapxstep := 0;
    LPartial := FRACUNIT;
    LYstep := 256 * FRACUNIT;
  end;

  LYintercept := TEngineMapBlockRoutines.MapToFrac(AY1) + TEngineFixedRoutines.FixedMul(LPartial, LYstep);

  if LYt2 > LYt1 then
  begin
    LMapystep := 1;
    LPartial := FRACUNIT - (TEngineMapBlockRoutines.MapToFrac(AY1) and (FRACUNIT - 1));
    LXstep := TEngineFixedRoutines.FixedDiv(AX2 - AX1, abs(AY2 - AY1));
  end
  else if LYt2 < LYt1 then
  begin
    LMapystep := -1;
    LPartial := TEngineMapBlockRoutines.MapToFrac(AY1) and (FRACUNIT - 1);
    LXstep := TEngineFixedRoutines.FixedDiv(AX2 - AX1, abs(AY2 - AY1));
  end
  else
  begin
    LMapystep := 0;
    LPartial := FRACUNIT;
    LXstep := 256 * FRACUNIT;
  end;

  LXintercept := TEngineMapBlockRoutines.MapToFrac(AX1) + TEngineFixedRoutines.FixedMul(LPartial, LXstep);

  // Step through map blocks.
  // Count is present to prevent a round off error
  // from skipping the break.
  LMapx := LXt1;
  LMapy := LYt1;

  for LCount := 0 to 63 do
  begin
    if AFlags and PT_ADDLINES <> 0 then
    begin
      if not TMapUtilRoutines.P_BlockLinesIterator(LMapx, LMapy, PIT_AddLineIntercepts) then
      begin
        result := false; // early out
        exit;
      end;
    end;

    if AFlags and PT_ADDTHINGS <> 0 then
    begin
      if not TMapUtilRoutines.P_BlockThingsIterator(LMapx, LMapy, PIT_AddThingIntercepts) then
      begin
        result := false;// early out
        exit;
      end;
    end;

    if (LMapx = LXt2) and (LMapy = LYt2) then
      break;

    if TEngineFixedRoutines.FixedInt(LYintercept) = LMapy then
    begin
      LYintercept := LYintercept + LYstep;
      LMapx := LMapx + LMapxstep;
    end
    else if TEngineFixedRoutines.FixedInt(LXintercept) = LMapx then
    begin
      LXintercept := LXintercept + LXstep;
      LMapy := LMapy + LMapystep;
    end;
  end;

  // go through the sorted list
  result := P_TraverseIntercepts(ATrav, FRACUNIT);
end;

//==============================================================================
//
// P_PathTraverse64
//
//==============================================================================
class function TMapUtilLocalRoutines.P_PathTraverse64(AX1, AY1, AX2, AY2: fixed_t; AFlags: integer;
  ATrav: traverser_t): boolean;
var
  L_x1, L_x2, L_y1, L_y2: int64;
  LXt1: fixed_t;
  LYt1: fixed_t;
  LXt2: fixed_t;
  LYt2: fixed_t;
  LXstep: fixed_t;
  LYstep: fixed_t;
  LPartial: fixed_t;
  LXintercept: fixed_t;
  LYintercept: fixed_t;
  LMapx: integer;
  LMapx1: integer;
  LMapy: integer;
  LMapy1: integer;
  LMapxstep: integer;
  LMapystep: integer;
  LCount: integer;
begin
  TMapUtilLocalRoutines.earlyout := AFlags and PT_EARLYOUT <> 0;

  inc(TRendererMain.validcount);
  TMapUtilRoutines.intercept_p := 0;

  if (AX1 - TSetupBaseRoutines.bmaporgx) and (MAPBLOCKSIZE - 1) = 0 then
    AX1 := AX1 + FRACUNIT; // don't side exactly on a line

  if (AY1 - TSetupBaseRoutines.bmaporgy) and (MAPBLOCKSIZE - 1) = 0 then
    AY1 := AY1 + FRACUNIT; // don't side exactly on a line

  TMapUtilRoutines.trace.x := AX1;
  TMapUtilRoutines.trace.y := AY1;
  TMapUtilRoutines.trace.dx := AX2 - AX1;
  TMapUtilRoutines.trace.dy := AY2 - AY1;

  L_x1 := int64(AX1) - TSetupBaseRoutines.bmaporgx;
  L_y1 := int64(AY1) - TSetupBaseRoutines.bmaporgy;
  LXt1 := L_x1 shr MAPBLOCKSHIFT;
  LYt1 := L_y1 shr MAPBLOCKSHIFT;

  LMapx1 := L_x1 shr MAPBTOFRAC;
  LMapy1 := L_y1 shr MAPBTOFRAC;

  L_x2 := int64(AX2) - TSetupBaseRoutines.bmaporgx;
  L_y2 := int64(AY2) - TSetupBaseRoutines.bmaporgy;
  LXt2 := L_x2 shr MAPBLOCKSHIFT;
  LYt2 := L_y2 shr MAPBLOCKSHIFT;

  AX1 := AX1 - TSetupBaseRoutines.bmaporgx;
  AY1 := AY1 - TSetupBaseRoutines.bmaporgy;
  AX2 := AX2 - TSetupBaseRoutines.bmaporgx;
  AY2 := AY2 - TSetupBaseRoutines.bmaporgy;

  if LXt2 > LXt1 then
  begin
    LMapxstep := 1;
    LPartial := FRACUNIT - (LMapx1 and (FRACUNIT - 1));
    LYstep := TEngineFixedRoutines.FixedDiv(AY2 - AY1, abs(AX2 - AX1));
  end
  else if LXt2 < LXt1 then
  begin
    LMapxstep := -1;
    LPartial := LMapx1 and (FRACUNIT - 1);
    LYstep := TEngineFixedRoutines.FixedDiv(AY2 - AY1, abs(AX2 - AX1));
  end
  else
  begin
    LMapxstep := 0;
    LPartial := FRACUNIT;
    LYstep := 256 * FRACUNIT;
  end;

  LYintercept := TEngineMapBlockRoutines.MapToFrac(AY1) + TEngineFixedRoutines.FixedMul(LPartial, LYstep);

  if LYt2 > LYt1 then
  begin
    LMapystep := 1;
    LPartial := FRACUNIT - (LMapy1 and (FRACUNIT - 1));
    LXstep := TEngineFixedRoutines.FixedDiv(AX2 - AX1, abs(AY2 - AY1));
  end
  else if LYt2 < LYt1 then
  begin
    LMapystep := -1;
    LPartial := LMapy1 and (FRACUNIT - 1);
    LXstep := TEngineFixedRoutines.FixedDiv(AX2 - AX1, abs(AY2 - AY1));
  end
  else
  begin
    LMapystep := 0;
    LPartial := FRACUNIT;
    LXstep := 256 * FRACUNIT;
  end;

  LXintercept := TEngineMapBlockRoutines.MapToFrac(AX1) + TEngineFixedRoutines.FixedMul(LPartial, LXstep);

  // Step through map blocks.
  // Count is present to prevent a round off error
  // from skipping the break.
  LMapx := LXt1;
  LMapy := LYt1;

  for LCount := 0 to 63 do
  begin
    if AFlags and PT_ADDLINES <> 0 then
    begin
      if not TMapUtilRoutines.P_BlockLinesIterator(LMapx, LMapy, PIT_AddLineIntercepts) then
      begin
        result := false; // early out
        exit;
      end;
    end;

    if AFlags and PT_ADDTHINGS <> 0 then
    begin
      if not TMapUtilRoutines.P_BlockThingsIterator(LMapx, LMapy, PIT_AddThingIntercepts) then
      begin
        result := false;// early out
        exit;
      end;
    end;

    if (LMapx = LXt2) and (LMapy = LYt2) then
      break;

    if TEngineFixedRoutines.FixedInt(LYintercept) = LMapy then
    begin
      LYintercept := LYintercept + LYstep;
      LMapx := LMapx + LMapxstep;
    end
    else if TEngineFixedRoutines.FixedInt(LXintercept) = LMapx then
    begin
      LXintercept := LXintercept + LXstep;
      LMapy := LMapy + LMapystep;
    end;
  end;

  // go through the sorted list
  result := P_TraverseIntercepts(ATrav, FRACUNIT);
end;

//==============================================================================
//
// P_PathTraverse
//
//==============================================================================
class function TMapUtilRoutines.P_PathTraverse(AX1, AY1, AX2, AY2: fixed_t; AFlags: integer;
  ATrav: traverser_t): boolean;
begin
  if TSetupBaseRoutines.largemap or TSetupBaseRoutines.internalblockmapformat then
    result := TMapUtilLocalRoutines.P_PathTraverse64(AX1, AY1, AX2, AY2, AFlags, ATrav)
  else
    result := TMapUtilLocalRoutines.P_PathTraverse32(AX1, AY1, AX2, AY2, AFlags, ATrav)
end;

//==============================================================================
//
// PIT_LineTrace
//
//==============================================================================
class function TMapUtilLocalRoutines.PIT_LineTrace(ALd: Pline_t): boolean;
var
  LA1, LB1, LC1: int64;
  LA2, LB2, LC2: int64;
  LDet: int64;
  LX, LY: int64;
  LDist1, LDist2: int64;
begin
  if Assigned(ALd.backsector) then
  begin
    result := true;
    exit;
  end;

  if (TMapUtilLocalRoutines.LTbbox[BOX_RIGHT] <= ALd.bbox[BOX_LEFT]) or
     (TMapUtilLocalRoutines.LTbbox[BOX_LEFT] >= ALd.bbox[BOX_RIGHT]) or
     (TMapUtilLocalRoutines.LTbbox[BOX_TOP] <= ALd.bbox[BOX_BOTTOM]) or
     (TMapUtilLocalRoutines.LTbbox[BOX_BOTTOM] >= ALd.bbox[BOX_TOP]) then
  begin
    result := true;
    exit;
  end;

  if TMapUtilRoutines.P_BoxOnLineSide(@TMapUtilLocalRoutines.LTbbox, ALd) <> -1 then
  begin
    result := true;
    exit;
  end;

  LA1 := TMapUtilLocalRoutines.LTtoy - TMapUtilLocalRoutines.LTfromy;
  LB1 := TMapUtilLocalRoutines.LTfromx - TMapUtilLocalRoutines.LTtox;
  LC1 := (LA1 * TMapUtilLocalRoutines.LTfromx) div FRACUNIT + (LB1 * TMapUtilLocalRoutines.LTfromy) div FRACUNIT;

  LA2 := ALd.v2.y - ALd.v1.y;
  LB2 := ALd.v1.x - ALd.v2.x;
  LC2 := (LA2 * ALd.v1.x) div FRACUNIT + (LB2 * ALd.v1.y) div FRACUNIT;

  LDet := (LA1 * LB2) div FRACUNIT - (LA2 * LB1) div FRACUNIT;
  if LDet <> 0 then
  begin
    LX := (LB2 * LC1 - LB1 * LC2) div LDet;
    LY := (LA1 * LC2 - LA2 * LC1) div LDet;
    LDist1 := ((TMapUtilLocalRoutines.LTfromx - LX) div FRACUNIT) * (TMapUtilLocalRoutines.LTfromx - LX) + ((TMapUtilLocalRoutines.LTfromy - LY) div FRACUNIT) * (TMapUtilLocalRoutines.LTfromy - LY);
    LDist2 := ((TMapUtilLocalRoutines.LTfromx - TMapUtilLocalRoutines.LTtox) div FRACUNIT) * (TMapUtilLocalRoutines.LTfromx - TMapUtilLocalRoutines.LTtox) + ((TMapUtilLocalRoutines.LTfromy - TMapUtilLocalRoutines.LTtoy) div FRACUNIT) * (TMapUtilLocalRoutines.LTfromy - TMapUtilLocalRoutines.LTtoy);
    if LDist1 < LDist2 then
    begin
      TMapUtilLocalRoutines.LTtox := LX;
      TMapUtilLocalRoutines.LTtoy := LY;
      TMapUtilLocalRoutines.LTline := ALd;
    end;
  end;

  result := true;
end;

//==============================================================================
//
// P_LineTrace
//
//==============================================================================
class procedure TMapUtilRoutines.P_LineTrace(const AFromx, AFromy, AFromz: fixed_t; const ATox, AToy, AToz: fixed_t; out ANewx, ANewy, ANewz: fixed_t);
var
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;
  LBx: integer;
  LBy: integer;
  LFloor, LCeiling: fixed_t;
begin
  TMapUtilLocalRoutines.LTbbox[BOX_LEFT] := TDelphiRoutines.MinI(AFromx, ATox);
  TMapUtilLocalRoutines.LTbbox[BOX_RIGHT] := TDelphiRoutines.MaxI(AFromx, ATox);
  TMapUtilLocalRoutines.LTbbox[BOX_BOTTOM] := TDelphiRoutines.MinI(AFromy, AToy);
  TMapUtilLocalRoutines.LTbbox[BOX_TOP] := TDelphiRoutines.MaxI(AFromy, AToy);

  LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapUtilLocalRoutines.LTbbox[BOX_LEFT]) - int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS);
  LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapUtilLocalRoutines.LTbbox[BOX_RIGHT]) - int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS);
  LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapUtilLocalRoutines.LTbbox[BOX_BOTTOM]) - int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS);
  LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapUtilLocalRoutines.LTbbox[BOX_TOP]) - int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS);

  TMapUtilLocalRoutines.LTfromx := AFromx;
  TMapUtilLocalRoutines.LTfromy := AFromy;
  TMapUtilLocalRoutines.LTfromz := AFromz;

  TMapUtilLocalRoutines.LTtox := ATox;
  TMapUtilLocalRoutines.LTtoy := AToy;
  TMapUtilLocalRoutines.LTtoz := AToz;

  TMapUtilLocalRoutines.LTline := nil;
  for LBx := LXl to LXh do
    for LBy := LYl to LYh do
      P_BlockLinesIterator(LBx, LBy, TMapUtilLocalRoutines.PIT_LineTrace);

  ANewx := TMapUtilLocalRoutines.LTtox;
  ANewy := TMapUtilLocalRoutines.LTtoy;
  if not Assigned(TMapUtilLocalRoutines.LTline) then
  begin
    LFloor := T3dFloorRoutines.P_3dFloorHeight(ANewx, ANewy, TMapUtilLocalRoutines.LTfromz);
    LCeiling := T3dFloorRoutines.P_3dCeilingHeight(ANewx, ANewy, TMapUtilLocalRoutines.LTfromz);
    ANewz := TDelphiRoutines.GetIntegerInRange(TMapUtilLocalRoutines.LTtoz, LFloor, LCeiling);
  end
  else
  begin
    LFloor := T3dFloorRoutines.P_3dFloorHeight(TMapUtilLocalRoutines.LTline.frontsector, ANewx, ANewy, TMapUtilLocalRoutines.LTfromz);
    LCeiling := T3dFloorRoutines.P_3dCeilingHeight(TMapUtilLocalRoutines.LTline.frontsector, ANewx, ANewy, TMapUtilLocalRoutines.LTfromz);
    ANewz := TDelphiRoutines.GetIntegerInRange(TMapUtilLocalRoutines.LTtoz, LFloor, LCeiling);
  end;
end;

{$IFDEF HEXEN}
//==============================================================================
//
// P_RoughBlockCheck
//
//==============================================================================
class function TMapUtilLocalRoutines.P_RoughBlockCheck(AMo: Pmobj_t; AIndex: integer): Pmobj_t;
var
  LMobj: Pmobj_t;
  LMaster: Pmobj_t;
  LAngle: angle_t;
  LLink: Pblocklinkitem_t;
  LI: integer;
begin
  LLink := @TSetupBaseRoutines.blocklinks[AIndex];

  for LI := 0 to LLink.size - 1 do
  begin
    LMobj := LLink.links[LI];
    if Assigned(AMo.player) then  // Minotaur looking around player
    begin
      if (LMobj.flags and MF_COUNTKILL <> 0) or
         ((Assigned(LMobj.player)) and (LMobj <> AMo)) then
      begin
        if LMobj.flags and MF_SHOOTABLE = 0 then
        begin
          continue;
        end;

        if LMobj.flags2 and MF2_DORMANT <> 0 then
        begin
          continue;
        end;

        if (LMobj._type = Ord(MT_MINOTAUR)) and
           (Pmobj_t(LMobj.special1) = AMo) then
        begin
          continue;
        end;

        if TGameSession.NetGame and (TGameSession.DeathMatch = 0) and (Assigned(LMobj.player)) then
        begin
          continue;
        end;

        if TSightRoutines.P_CheckSight(AMo, LMobj) then
        begin
          result := LMobj;
          exit;
        end;

      end;
    end

    else if AMo._type = Ord(MT_MINOTAUR) then  // looking around minotaur
    begin
      LMaster := Pmobj_t(AMo.special1);
      if (LMobj.flags and MF_COUNTKILL <> 0) or
         ((Assigned(LMobj.player)) and (LMobj <> LMaster)) then
      begin
        if LMobj.flags and MF_SHOOTABLE = 0 then
        begin
          continue;
        end;

        if LMobj.flags2 and MF2_DORMANT <> 0 then
        begin
          continue;
        end;

        if (LMobj._type = Ord(MT_MINOTAUR)) and
           (LMobj.special1 = AMo.special1) then
        begin
          continue;
        end;

        if TGameSession.NetGame and (TGameSession.DeathMatch = 0) and (Assigned(LMobj.player)) then
        begin
          continue;
        end;

        if TSightRoutines.P_CheckSight(AMo, LMobj) then
        begin
          result := LMobj;
          exit;
        end;
      end;
    end

    else if AMo._type = Ord(MT_MSTAFF_FX2) then  // bloodscourge
    begin
      if (LMobj.flags and MF_COUNTKILL <> 0) or
         ((Assigned(LMobj.player)) and (LMobj <> AMo.target)) and
         (LMobj.flags2 and MF2_DORMANT = 0) then
      begin
        if LMobj.flags and MF_SHOOTABLE = 0 then
        begin
          continue;
        end;

        if TGameSession.NetGame and (TGameSession.DeathMatch = 0) and (Assigned(LMobj.player)) then
        begin
          continue;
        end;

        if TSightRoutines.P_CheckSight(AMo, LMobj) then
        begin
          LMaster := AMo.target;
          LAngle := TRendererMain.R_PointToAngle2(LMaster.x, LMaster.y, LMobj.x, LMobj.y) - LMaster.angle;
          LAngle := LAngle shr 24;
          if (LAngle > 226) or (LAngle < 30) then
          begin
            result := LMobj;
            exit;
          end;
        end;
      end;
    end

    else  // spirits
    begin
      if ((LMobj.flags and MF_COUNTKILL <> 0) or
          ((Assigned(LMobj.player)) and (LMobj <> AMo.target))) and
         (LMobj.flags2 and MF2_DORMANT = 0) then
      begin
        if LMobj.flags and MF_SHOOTABLE = 0 then
        begin
          continue;
        end;

        if TGameSession.NetGame and (TGameSession.DeathMatch = 0) and (not Assigned(LMobj.player)) then
        begin
          continue;
        end;

        if LMobj = AMo.target then
        begin
          continue;
        end;

        if TSightRoutines.P_CheckSight(AMo, LMobj) then
        begin
          result := LMobj;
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
class function TMapUtilRoutines.P_RoughMonsterSearch(AMo: Pmobj_t; ADistance: integer): Pmobj_t;
var
  LBlockX: integer;
  LBlockY: integer;
  LStartX, LStartY: integer;
  LBlockIndex: integer;
  LFirstStop: integer;
  LSecondStop: integer;
  LThirdStop: integer;
  LFinalStop: integer;
  LCount: integer;
begin
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LStartX := TEngineMapBlockRoutines.MapBlockIntX(int64(AMo.x) - int64(TSetupBaseRoutines.bmaporgx));
    LStartY := TEngineMapBlockRoutines.MapBlockIntY(int64(AMo.y) - int64(TSetupBaseRoutines.bmaporgy));
  end
  else
  begin
    LStartX := TEngineMapBlockRoutines.MapBlockInt(AMo.x - TSetupBaseRoutines.bmaporgx);
    LStartY := TEngineMapBlockRoutines.MapBlockInt(AMo.y - TSetupBaseRoutines.bmaporgy);
  end;

  if (LStartX >= 0) and (LStartX < TSetupBaseRoutines.bmapwidth) and (LStartY >= 0) and (LStartY < TSetupBaseRoutines.bmapheight) then
  begin
    result := TMapUtilLocalRoutines.P_RoughBlockCheck(AMo, LStartY * TSetupBaseRoutines.bmapwidth + LStartX);
    if Assigned(result) then
    begin // found a target right away
      exit;
    end;
  end;

  for LCount := 1 to ADistance do
  begin
    LBlockX := LStartX - LCount;
    LBlockY := LStartY - LCount;

    if LBlockY < 0 then
      LBlockY := 0
    else if LBlockY >= TSetupBaseRoutines.bmapheight then
      LBlockY := TSetupBaseRoutines.bmapheight - 1;

    if LBlockX < 0 then
      LBlockX := 0
    else if LBlockX >= TSetupBaseRoutines.bmapwidth then
      LBlockX := TSetupBaseRoutines.bmapwidth - 1;

    LBlockIndex := LBlockY * TSetupBaseRoutines.bmapwidth + LBlockX;
    LFirstStop := LStartX + LCount;
    if LFirstStop < 0 then
      continue;

    if LFirstStop >= TSetupBaseRoutines.bmapwidth then
      LFirstStop := TSetupBaseRoutines.bmapwidth - 1;

    LSecondStop := LStartY + LCount;
    if LSecondStop < 0 then
      continue;

    if LSecondStop >= TSetupBaseRoutines.bmapheight then
      LSecondStop := TSetupBaseRoutines.bmapheight - 1;

    LThirdStop := LSecondStop * TSetupBaseRoutines.bmapwidth + LBlockX;
    LSecondStop := LSecondStop * TSetupBaseRoutines.bmapwidth + LFirstStop;
    LFirstStop := LFirstStop + LBlockY * TSetupBaseRoutines.bmapwidth;
    LFinalStop := LBlockIndex;

    // Trace the first block section (along the top)
    while LBlockIndex <= LFirstStop do
    begin
      result := TMapUtilLocalRoutines.P_RoughBlockCheck(AMo, LBlockIndex);
      if Assigned(result) then
      begin
        exit;
      end;
      inc(LBlockIndex);
    end;

    // Trace the second block section (right edge)
    dec(LBlockIndex);
    while LBlockIndex <= LSecondStop do
    begin
      result := TMapUtilLocalRoutines.P_RoughBlockCheck(AMo, LBlockIndex);
      if Assigned(result) then
      begin
        exit;
      end;
      LBlockIndex := LBlockIndex + TSetupBaseRoutines.bmapwidth;
    end;

    // Trace the third block section (bottom edge)
    LBlockIndex := LBlockIndex - TSetupBaseRoutines.bmapwidth;
    while LBlockIndex >= LThirdStop do
    begin
      result := TMapUtilLocalRoutines.P_RoughBlockCheck(AMo, LBlockIndex);
      if Assigned(result) then
      begin
        exit;
      end;
      dec(LBlockIndex);
    end;

    // Trace the final block section (left edge)
    inc(LBlockIndex);
    while LBlockIndex > LFinalStop do
    begin
      result := TMapUtilLocalRoutines.P_RoughBlockCheck(AMo, LBlockIndex);
      if Assigned(result) then
      begin
        exit;
      end;
      LBlockIndex := LBlockIndex - TSetupBaseRoutines.bmapwidth;
    end;
  end;
  result := nil;
end;

{$ENDIF}
end.

