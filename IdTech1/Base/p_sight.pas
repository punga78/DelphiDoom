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
//  LineOfSight/Visibility checks, uses REJECT Lookup Table.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_sight;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h;

//==============================================================================
//
{$IFDEF HEXEN}

//==============================================================================
//
{$ENDIF}
// P_CheckCameraSight
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSightRoutines = class sealed
  public
    class var
{$IFDEF HEXEN}
      bottomslope: fixed_t; // slopes to top and bottom of target
      topslope: fixed_t;
      sightzstart: fixed_t; // eye z of looker
{$ENDIF}
  public
    //==============================================================================
    //
    // P_CheckSight
    //
    //==============================================================================
    /// <summary>
    ///   Returns True when t2 can be seen from the eyes of t1. First rejects through the REJECT table and the heights
    ///   of the 3D floor and height sectors, then walks the BSP (or the blockmap in Hexen and for old demos) testing
    ///   the lines on the way.
    /// </summary>
    class function P_CheckSight(AT1: Pmobj_t; AT2: Pmobj_t): boolean; static;
    //==============================================================================
    //
    // P_CheckSightXYZ
    //
    //==============================================================================
    /// <summary>
    ///   Same line of sight test as P_CheckSight, but from the point (x, y, z) instead of a thing: used by the player
    ///   trace code. Fully implemented only in Doom; in the other games it calls P_CheckCameraSight with the same
    ///   arguments.
    /// </summary>
    class function P_CheckSightXYZ(const AX, AY, AZ: fixed_t; AT2: Pmobj_t): boolean; static;
{$IFDEF HEXEN}
    // P_SightPathTraverse
    //
    //==============================================================================
    /// <summary>
    ///   Hexen only. Traverses the blockmap from (x1, y1) to (x2, y2) using the sight slopes and returns False when a
    ///   line blocks the view. Chooses the 64 bit version on large maps or with the internal blockmap format.
    /// </summary>
    class function P_SightPathTraverse(AX1, AY1, AX2, AY2: fixed_t): boolean; static;
{$ENDIF}
{$IFDEF HEXEN}
    /// <summary>
    ///   Hexen version: tells whether the chase camera at (camx, camy, camz) can see mo. Sets the sight slopes from
    ///   the height of mo and then traverses the path to its position; False when mo is nil.
    /// </summary>
    class function P_CheckCameraSight(ACamx, ACamy, ACamz: fixed_t; AMo: Pmobj_t): boolean; static;
{$ELSE}
    /// <summary>
    ///   Used by the chase camera view: tells whether the camera at (camx, camy, camz) can see mo (normally the
    ///   player). Builds the line of sight from the camera to the target and walks the BSP; False when mo is nil.
    /// </summary>
    class function P_CheckCameraSight(const ACamx, ACamy, ACamz: fixed_t; const AMo: Pmobj_t): boolean; static;
{$ENDIF}
  end;


implementation

uses
  d_delphi,
  doomdef,
{$IFDEF HEXEN}
  doomtype,
{$ELSE}
  doomdata,
{$ENDIF}
  g_game,
{$IFDEF HEXEN}
  g_demo,
{$ELSE}
  DelphiDoom.MathCore.Types,
{$ENDIF}
  p_local,
{$IFDEF HEXEN}
  p_maputl,
{$ELSE}
  p_map,
{$ENDIF}
  p_setup,
{$IFDEF HEXEN}
  po_man,
{$ELSE}
  p_slopes,
{$ENDIF}
  r_defs,
  r_main;
type
  los_t = record
    sightzstart: fixed_t;
    t2x: fixed_t;
    t2y: fixed_t;
    strace: divline_t;
    topslope: fixed_t;
    bottomslope: fixed_t;
    bbox: array[0..3] of fixed_t;
  end;
  Plos_t = ^los_t;


type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSightLocalRoutines = class sealed
  public
{$IFNDEF HEXEN}
    class function P_DivlineSide(const AX, AY: fixed_t; const ANode: Pdivline_t): integer; static;
    class function P_InterceptVector2(AV2, AV1: Pdivline_t): fixed_t; static;
{$ENDIF}
{$IFDEF HEXEN}
    class function PTR_SightTraverse(A_in: Pintercept_t): boolean; static;
{$ELSE}
    class function P_CrossSubsecPolyObj(const APo: Ppolyobj_t; const ALos: Plos_t): boolean; static;
{$ENDIF}
{$IFDEF HEXEN}
    class function P_SightBlockLinesIterator(AX, AY: integer): boolean; static;
{$ELSE}
    class function P_CrossSubsector(const ANum: integer; const ALos: Plos_t): boolean; static;
{$ENDIF}
{$IFDEF HEXEN}
    class function P_SightTraverseIntercepts: boolean; static;
{$ELSE}
    class function P_CrossBSPNode(ABspnum: integer; const ALos: Plos_t): boolean; static;
{$ENDIF}
{$IFDEF HEXEN}
    class function P_SightPathTraverse32(AX1, AY1, AX2, AY2: fixed_t): boolean; static;
{$ELSE}
{$ENDIF}
{$IF DEFINED(DOOM)}
    class function P_CrossVanillaSubsector(ANum: integer; const ALos: Plos_t): boolean; static;
    class function P_CrossVanillaBSPNode(ABspnum: integer; const ALos: Plos_t): boolean; static;
{$ELSEIF DEFINED(HEXEN)}
    class function P_SightPathTraverse64(AX1, AY1, AX2, AY2: fixed_t): boolean; static;
{$ENDIF}
  end;

{$IFNDEF HEXEN}

//==============================================================================
//
// P_CheckSight
//
// P_DivlineSide
// Returns side 0 (front), 1 (back), or 2 (on).
//
//==============================================================================
class function TSightLocalRoutines.P_DivlineSide(const AX, AY: fixed_t; const ANode: Pdivline_t): integer;
var
  LDx: fixed_t;
  LDy: fixed_t;
  LLeft: fixed_t;
  LRight: fixed_t;
begin
  if ANode.dx = 0 then
  begin
    if AX = ANode.x then
    begin
      result := 2;
      exit;
    end;
    if AX <= ANode.x then
    begin
      if ANode.dy > 0 then
        result := 1
      else
        result := 0;
      exit;
    end;
    if ANode.dy < 0 then
      result := 1
    else
      result := 0;
    exit;
  end;

  if ANode.dy = 0 then
  begin
    // JVAL: 20220219 - Fix wrong coordinates check
    // From EE:
    // haleyjd 11/11/02: applied cph's bug fix:
    // !node->dy ? x == node->y ? 2 ...
    //             ^          ^
    // This bug compared the wrong coordinates to each other,
    // and caused line-of-sight miscalculations. Turns out the
    // P_CrossSubsector optimization demo sync problem was caused by
    // masking this bug.
    if TDelphiRoutines.decide(TGameRoutines.G_PlayingEngineVersion < VERSION207, AX, AY) = ANode.y then
    begin
      result := 2;
      exit;
    end;
    if AY <= ANode.y then
    begin
      if ANode.dx < 0 then
        result := 1
      else
        result := 0;
      exit;
    end;
    if ANode.dx > 0 then
      result := 1
    else
      result := 0;
    exit;
  end;

  LDx := AX - ANode.x;
  LDy := AY - ANode.y;

  LLeft := TEngineFixedRoutines.FixedInt(ANode.dy) * TEngineFixedRoutines.FixedInt(LDx);
  LRight := TEngineFixedRoutines.FixedInt(LDy) * TEngineFixedRoutines.FixedInt(ANode.dx);

  if LRight < LLeft then
  begin
    result := 0; // front side
    exit;
  end;

  if LLeft = LRight then
    result := 2
  else
    result := 1; // back side
end;

//==============================================================================
//
// P_InterceptVector2
// Returns the fractional intercept point
// along the first divline.
// This is only called by the addthings and addlines traversers.
//
//==============================================================================
class function TSightLocalRoutines.P_InterceptVector2(AV2, AV1: Pdivline_t): fixed_t;
var
  LNum: fixed_t;
  LDen: fixed_t;
begin
  LDen := TEngineFixedRoutines.FixedMul8(AV1.dy, AV2.dx) - TEngineFixedRoutines.FixedMul8(AV1.dx, AV2.dy);

  if LDen = 0 then
  begin
    result := 0;
    exit;
    //  I_Error ("P_InterceptVector: parallel");
  end;

  LNum := TEngineFixedRoutines.FixedMul8(AV1.x - AV2.x, AV1.dy) +
         TEngineFixedRoutines.FixedMul8(AV2.y - AV1.y, AV1.dx);

  result := TEngineFixedRoutines.FixedDiv(LNum , LDen);
end;
{$ENDIF}

// JVAL: 3d Floors
//==============================================================================
//
{$IFDEF HEXEN}
//==============
{$ELSE}
// P_CrossSubsecPolyObj
{$ENDIF}
//
{$IFDEF HEXEN}
// PTR_SightTraverse
//
//==============
{$ELSE}
// haleyjd:
// Checks a line of sight against lines belonging to the given polyobject.
{$ENDIF}
//
//==============================================================================
{$IFDEF HEXEN}
class function TSightLocalRoutines.PTR_SightTraverse(A_in: Pintercept_t): boolean;
{$ELSE}
class function TSightLocalRoutines.P_CrossSubsecPolyObj(const APo: Ppolyobj_t; const ALos: Plos_t): boolean;
{$ENDIF}
var
{$IFDEF HEXEN}
  LLi: Pline_t;
  LSlope: fixed_t;
{$ELSE}
  LI: integer;
  LPolySeg: PPseg_t;
  LLine: Pline_t;
  LDivl: divline_t;
  LV1, LV2: Pvertex_t;
{$ENDIF}
begin
{$IFDEF HEXEN}
  LLi := A_in.d.line;

//
// crosses a two sided line
//
  TMapUtilRoutines.P_LineOpening(LLi, false);

  if TMapUtilRoutines.openbottom >= TMapUtilRoutines.opentop then // quick test for totally closed doors
{$ELSE}
  LPolySeg := APo.segs;
  for LI := 0 to APo.numsegs - 1 do
{$ENDIF}
  begin
{$IFDEF HEXEN}
    result := false;   // stop
{$ELSE}
    if LPolySeg^.miniseg then // JVAL: skip minisegs
    begin
      inc(LPolySeg);
      continue;
    end;

    LLine := LPolySeg^.linedef;
    // already checked other side?
    if LLine.validcount = TRendererMain.validcount then
    begin
      inc(LPolySeg);
      continue;
    end;

    LLine.validcount := TRendererMain.validcount;

    // OPTIMIZE: killough 4/20/98: Added quick bounding-box rejection test
    if (LLine.bbox[BOX_LEFT] > ALos.bbox[BOX_RIGHT]) or
       (LLine.bbox[BOX_RIGHT] < ALos.bbox[BOX_LEFT]) or
       (LLine.bbox[BOX_BOTTOM] > ALos.bbox[BOX_TOP]) or
       (LLine.bbox[BOX_TOP] < ALos.bbox[BOX_BOTTOM]) then
    begin
      inc(LPolySeg);
      continue;
    end;

    LV1 := LLine.v1;
    LV2 := LLine.v2;

    // line isn't crossed?
    if P_DivlineSide(LV1.x, LV1.y, @ALos.strace) = P_DivlineSide(LV2.x, LV2.y, @ALos.strace) then
    begin
      inc(LPolySeg);
      continue;
    end;

    LDivl.x := LV1.x;
    LDivl.y := LV1.y;
    LDivl.dx := LV2.x - LV1.x;
    LDivl.dy := LV2.y - LV1.y;

    // line isn't crossed?
    if P_DivlineSide(ALos.strace.x, ALos.strace.y, @LDivl) = P_DivlineSide(ALos.t2x, ALos.t2y, @LDivl) then
    begin
      inc(LPolySeg);
      continue;
    end;

    // stop because it is not two sided
    result := false;
{$ENDIF}
    exit;
  end;

{$IFDEF HEXEN}
  if LLi.frontsector.floorheight <> LLi.backsector.floorheight then
  begin
    LSlope := TEngineFixedRoutines.FixedDiv(TMapUtilRoutines.openbottom - TSightRoutines.sightzstart, A_in.frac);
    if LSlope > TSightRoutines.bottomslope then
      TSightRoutines.bottomslope := LSlope;
  end;

  if LLi.frontsector.ceilingheight <> LLi.backsector.ceilingheight then
  begin
    LSlope := TEngineFixedRoutines.FixedDiv(TMapUtilRoutines.opentop - TSightRoutines.sightzstart, A_in.frac);
    if LSlope < TSightRoutines.topslope then
      TSightRoutines.topslope := LSlope;
  end;

  result := TSightRoutines.topslope > TSightRoutines.bottomslope;
{$ELSE}
  result := true;
{$ENDIF}
end;

//==============================================================================
//
{$IFDEF HEXEN}
//==================
//
// P_SightBlockLinesIterator
//
//===================
{$ELSE}
// P_CrossSubsector
// Returns true
//  if strace crosses the given subsector successfully.
{$ENDIF}
//
//==============================================================================
{$IFDEF HEXEN}
class function TSightLocalRoutines.P_SightBlockLinesIterator(AX, AY: integer): boolean;
{$ELSE}
class function TSightLocalRoutines.P_CrossSubsector(const ANum: integer; const ALos: Plos_t): boolean;
{$ENDIF}
var
{$IFDEF HEXEN}
  LOffset: integer;
  LList: PSmallInt;
  LLd: Pline_t;
  LS1, LS2: integer;
  LDl: divline_t;
  LPolyLink: Ppolyblock_t;
  LSegList: PPseg_t;
{$ELSE}
  LSeg: Pseg_t;
  LLine: Pline_t;
  LS1: integer;
  LS2: integer;
{$ENDIF}
  LI: integer;
{$IFNDEF HEXEN}
  LSub: Psubsector_t;
  LFront: Psector_t;
  LBack: Psector_t;
  LMid: Psector_t;
  LOpentop: fixed_t;
  LOpenbottom: fixed_t;
  LDivl: divline_t;
  LV1: Pvertex_t;
  LV2: Pvertex_t;
  LFrac: fixed_t;
  LSlope: fixed_t;
  LFront_floorheight: fixed_t;
  LBack_floorheight: fixed_t;
  LFront_ceilingheight: fixed_t;
  LBack_ceilingheight: fixed_t;
  LVmidx: fixed_t;
  LVmidy: fixed_t;
{$ENDIF}
begin
{$IFDEF HEXEN}
  LOffset := AY * TSetupBaseRoutines.bmapwidth + AX;
{$ELSE}
  LSub := @TSetupBaseRoutines.subsectors[ANum];
{$ENDIF}

{$IFDEF HEXEN}
  LPolyLink := TPolyobjRoutines.PolyBlockMap[LOffset];
  while Assigned(LPolyLink) do
{$ELSE}
  if Assigned(LSub.poly) then
{$ENDIF}
  begin
{$IFDEF HEXEN}
    if Assigned(LPolyLink.polyobj) then
    begin // only check non-empty links
      if LPolyLink.polyobj.validcount <> TRendererMain.validcount then
      begin
        LSegList := LPolyLink.polyobj.segs;
        for LI := 0 to LPolyLink.polyobj.numsegs - 1 do
        begin
          if LSegList^.miniseg then
          begin
            inc(LSegList);
            continue; // line isn't crossed
          end;
          LLd := LSegList^.linedef;
          if LLd.validcount = TRendererMain.validcount then
          begin
            inc(LSegList);
            continue;
          end;

          LLd.validcount := TRendererMain.validcount;
          LS1 := TMapUtilRoutines.P_PointOnDivlineSide(LLd.v1.x, LLd.v1.y, @TMapUtilRoutines.trace);
          LS2 := TMapUtilRoutines.P_PointOnDivlineSide(LLd.v2.x, LLd.v2.y, @TMapUtilRoutines.trace);
          if LS1 = LS2 then
          begin
            inc(LSegList);
            continue; // line isn't crossed
          end;

          TMapUtilRoutines.P_MakeDivline(LLd, @LDl);
          LS1 := TMapUtilRoutines.P_PointOnDivlineSide(TMapUtilRoutines.trace.x, TMapUtilRoutines.trace.y, @LDl);
          LS2 := TMapUtilRoutines.P_PointOnDivlineSide(TMapUtilRoutines.trace.x + TMapUtilRoutines.trace.dx, TMapUtilRoutines.trace.y + TMapUtilRoutines.trace.dy, @LDl);
          if LS1 = LS2 then
          begin
            inc(LSegList);
            continue; // line isn't crossed
          end;

        // try to early out the check
          if not Assigned(LLd.backsector) then
          begin
            result := false;  // stop checking
            exit;
          end;

        // store the line for later intersection testing
          TMapUtilRoutines.P_GrowIntercepts;
          TMapUtilRoutines.intercepts[TMapUtilRoutines.intercept_p].d.line := LLd;
          inc(TMapUtilRoutines.intercept_p);
          inc(LSegList);
        end;
        LPolyLink.polyobj.validcount := TRendererMain.validcount;
      end;
    end;
    LPolyLink := LPolyLink.next;
{$ELSE}
    result := P_CrossSubsecPolyObj(LSub.poly, ALos);
    if not result then
      exit;
{$ENDIF}
  end;

{$IFDEF HEXEN}
  LOffset := TSetupBaseRoutines.blockmap[LOffset];

  LList := @TSetupBaseRoutines.blockmaplump[LOffset];
  while LList^ <> -1 do
{$ELSE}
  // check lines
  LSeg := @TSetupBaseRoutines.segs[LSub.firstline];
  dec(LSeg); // firstline is unsigned: firstline - 1 would not wrap to -1 as a 64 bit index
  for LI := 0 to LSub.numlines - 1 do
{$ENDIF}
  begin
{$IFDEF HEXEN}
    LLd := @TSetupBaseRoutines.lines[LList^];
    if LLd.validcount = TRendererMain.validcount then
    begin
      inc(LList);
      continue; // line has already been checked
    end;
    LLd.validcount := TRendererMain.validcount;
{$ELSE}
    inc(LSeg);
    if LSeg.miniseg then // JVAL: skip minisegs
      continue;
{$ENDIF}

{$IFDEF HEXEN}
    LS1 := TMapUtilRoutines.P_PointOnDivlineSide (LLd.v1.x, LLd.v1.y, @TMapUtilRoutines.trace);
    LS2 := TMapUtilRoutines.P_PointOnDivlineSide (LLd.v2.x, LLd.v2.y, @TMapUtilRoutines.trace);
    if LS1 = LS2 then
    begin
      inc(LList);
      continue; // line isn't crossed
    end;
    TMapUtilRoutines.P_MakeDivline(LLd, @LDl);
    LS1 := TMapUtilRoutines.P_PointOnDivlineSide (TMapUtilRoutines.trace.x, TMapUtilRoutines.trace.y, @LDl);
    LS2 := TMapUtilRoutines.P_PointOnDivlineSide (TMapUtilRoutines.trace.x + TMapUtilRoutines.trace.dx, TMapUtilRoutines.trace.y + TMapUtilRoutines.trace.dy, @LDl);
    if LS1 = LS2 then
    begin
      inc(LList);
      continue; // line isn't crossed
    end;
{$ELSE}
    LLine := LSeg.linedef;
{$ENDIF}

{$IF DEFINED(HERETIC)}
    // allready checked other side?
    if LLine.validcount = TRendererMain.validcount then
      continue;

    LLine.validcount := TRendererMain.validcount;

    // JVAL: 3d Floors
    if TGameRoutines.G_PlayingEngineVersion >= VERSION115 then
      if (LLine.bbox[BOX_LEFT] > ALos.bbox[BOX_RIGHT]) or
         (LLine.bbox[BOX_RIGHT] < ALos.bbox[BOX_LEFT]) or
         (LLine.bbox[BOX_BOTTOM] > ALos.bbox[BOX_TOP]) or
         (LLine.bbox[BOX_TOP] < ALos.bbox[BOX_BOTTOM]) then
        continue;

    LV1 := LLine.v1;
    LV2 := LLine.v2;
    LS1 := P_DivlineSide(LV1.x, LV1.y, @ALos.strace);
    LS2 := P_DivlineSide(LV2.x, LV2.y, @ALos.strace);

    // line isn't crossed?
    if LS1 = LS2 then
      continue;

    LDivl.x := LV1.x;
    LDivl.y := LV1.y;
    LDivl.dx := LV2.x - LV1.x;
    LDivl.dy := LV2.y - LV1.y;
    LS1 := P_DivlineSide(ALos.strace.x, ALos.strace.y, @LDivl);
    LS2 := P_DivlineSide(ALos.t2x, ALos.t2y, @LDivl);

    // line isn't crossed?
    if LS1 = LS2 then
      continue;

    // stop because it is not two sided anyway
    // might do this after updating validcount?
    if LLine.flags and ML_TWOSIDED = 0 then
{$ELSEIF DEFINED(HEXEN)}
  // try to early out the check
    if not Assigned(LLd.backsector) then
{$ELSE}
    // allready checked other side?
    if LLine.validcount = TRendererMain.validcount then
      continue;

    LLine.validcount := TRendererMain.validcount;

    // JVAL: 3d Floors
    if TGameRoutines.G_PlayingEngineVersion >= VERSION122 then
      if (LLine.bbox[BOX_LEFT] > ALos.bbox[BOX_RIGHT]) or
         (LLine.bbox[BOX_RIGHT] < ALos.bbox[BOX_LEFT]) or
         (LLine.bbox[BOX_BOTTOM] > ALos.bbox[BOX_TOP]) or
         (LLine.bbox[BOX_TOP] < ALos.bbox[BOX_BOTTOM]) then
        continue;

    LV1 := LLine.v1;
    LV2 := LLine.v2;
    LS1 := P_DivlineSide(LV1.x, LV1.y, @ALos.strace);
    LS2 := P_DivlineSide(LV2.x, LV2.y, @ALos.strace);

    // line isn't crossed?
    if LS1 = LS2 then
      continue;

    LDivl.x := LV1.x;
    LDivl.y := LV1.y;
    LDivl.dx := LV2.x - LV1.x;
    LDivl.dy := LV2.y - LV1.y;
    LS1 := P_DivlineSide(ALos.strace.x, ALos.strace.y, @LDivl);
    LS2 := P_DivlineSide(ALos.t2x, ALos.t2y, @LDivl);

    // line isn't crossed?
    if LS1 = LS2 then
      continue;

    // stop because it is not two sided anyway
    // might do this after updating validcount?
    if LLine.flags and ML_TWOSIDED = 0 then
{$ENDIF}
    begin
{$IFDEF HEXEN}
      result := false;  // stop checking
{$ELSE}
      result := false;
{$ENDIF}
      exit;
    end;

{$IF DEFINED(HERETIC)}
    // crosses a two sided line
    LBack := LSeg.backsector;
    if not Assigned(LBack) then
    begin
      result := false;
      exit;
    end;

    // JVAL: 3d Floors
    if LBack.midsec >= 0 then
    begin
      LMid := @TSetupBaseRoutines.sectors[LBack.midsec];
      if ALos.sightzstart <= LMid.ceilingheight then
        if ALos.sightzstart >= LMid.floorheight then
        begin
          result := false;
          exit;
        end;
    end;

    LFront := LSeg.frontsector;

    if TGameRoutines.G_PlayingEngineVersion >= VERSION115 then
    begin
      LVmidx := (LV1.x + LV2.x) div 2;
      LVmidy := (LV1.y + LV2.y) div 2;
      LFront_floorheight := TSlopeRoutines.P_FloorHeight(LFront, LVmidx, LVmidy);
      LBack_floorheight := TSlopeRoutines.P_FloorHeight(LBack, LVmidx, LVmidy);
      LFront_ceilingheight := TSlopeRoutines.P_CeilingHeight(LFront, LVmidx, LVmidy);
      LBack_ceilingheight := TSlopeRoutines.P_CeilingHeight(LBack, LVmidx, LVmidy);
    end
    else
    begin
      LFront_floorheight := LFront.floorheight;
      LBack_floorheight := LBack.floorheight;
      LFront_ceilingheight := LFront.ceilingheight;
      LBack_ceilingheight := LBack.ceilingheight;
    end;

    // no wall to block sight with?
    if (LFront_floorheight = LBack_floorheight) and
       (LFront_ceilingheight = LBack_ceilingheight) then
      continue;

    // possible occluder
    // because of ceiling height differences
    if LFront_ceilingheight < LBack_ceilingheight then
      LOpentop := LFront_ceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(LFront)
    else
      LOpentop := LBack_ceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(LBack);

    // because of ceiling height differences
    if LFront_floorheight > LBack_floorheight then
      LOpenbottom := LFront_floorheight
    else
      LOpenbottom := LBack_floorheight;

    // quick test for totally closed doors
    if LOpenbottom >= LOpentop then
    begin
      result := false; // stop
      exit;
    end;

    LFrac := P_InterceptVector2(@ALos.strace, @LDivl);

    if LFront_floorheight <> LBack_floorheight then
    begin
      LSlope := TEngineFixedRoutines.FixedDiv(LOpenbottom - ALos.sightzstart, LFrac);
      if LSlope > ALos.bottomslope then
        ALos.bottomslope := LSlope;
    end;

    if LFront_ceilingheight <> LBack_ceilingheight then
    begin
      LSlope := TEngineFixedRoutines.FixedDiv(LOpentop - ALos.sightzstart, LFrac);
      if LSlope < ALos.topslope then
        ALos.topslope := LSlope;
    end;

    if ALos.topslope <= ALos.bottomslope then
    begin
      result := false; // stop
      exit;
    end;
{$ELSEIF DEFINED(HEXEN)}
    TMapUtilRoutines.P_GrowIntercepts;
    // store the line for later intersection testing
    TMapUtilRoutines.intercepts[TMapUtilRoutines.intercept_p].d.line := LLd;
    inc(TMapUtilRoutines.intercept_p);
    inc(LList);
{$ELSE}
    // crosses a two sided line
    LBack := LSeg.backsector;
    if not Assigned(LBack) then
    begin
      result := false;
      exit;
    end;

    // JVAL: 3d Floors
    if LBack.midsec >= 0 then
    begin
      LMid := @TSetupBaseRoutines.sectors[LBack.midsec];
      if ALos.sightzstart <= LMid.ceilingheight then
        if ALos.sightzstart >= LMid.floorheight then
        begin
          result := false;
          exit;
        end;
    end;

    LFront := LSeg.frontsector;

    if TGameRoutines.G_PlayingEngineVersion >= VERSION122 then
    begin
      LVmidx := (LV1.x + LV2.x) div 2;
      LVmidy := (LV1.y + LV2.y) div 2;
      LFront_floorheight := TSlopeRoutines.P_FloorHeight(LFront, LVmidx, LVmidy);
      LBack_floorheight := TSlopeRoutines.P_FloorHeight(LBack, LVmidx, LVmidy);
      LFront_ceilingheight := TSlopeRoutines.P_CeilingHeight(LFront, LVmidx, LVmidy);
      LBack_ceilingheight := TSlopeRoutines.P_CeilingHeight(LBack, LVmidx, LVmidy);
    end
    else
    begin
      LFront_floorheight := LFront.floorheight;
      LBack_floorheight := LBack.floorheight;
      LFront_ceilingheight := LFront.ceilingheight;
      LBack_ceilingheight := LBack.ceilingheight;
    end;

    // no wall to block sight with?
    if (LFront_floorheight = LBack_floorheight) and
       (LFront_ceilingheight = LBack_ceilingheight) then
      continue;

    // possible occluder
    // because of ceiling height differences
    if LFront_ceilingheight < LBack_ceilingheight then
      LOpentop := LFront_ceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(LFront)
    else
      LOpentop := LBack_ceilingheight + TMapBaseRoutines.P_SectorJumpOverhead(LBack);

    // because of ceiling height differences
    if LFront_floorheight > LBack_floorheight then
      LOpenbottom := LFront_floorheight
    else
      LOpenbottom := LBack_floorheight;

    // quick test for totally closed doors
    if LOpenbottom >= LOpentop then
    begin
      result := false; // stop
      exit;
    end;

    LFrac := P_InterceptVector2(@ALos.strace, @LDivl);

    if LFront_floorheight <> LBack_floorheight then
    begin
      LSlope := TEngineFixedRoutines.FixedDiv(LOpenbottom - ALos.sightzstart, LFrac);
      if LSlope > ALos.bottomslope then
        ALos.bottomslope := LSlope;
    end;

    if LFront_ceilingheight <> LBack_ceilingheight then
    begin
      LSlope := TEngineFixedRoutines.FixedDiv(LOpentop - ALos.sightzstart, LFrac);
      if LSlope < ALos.topslope then
        ALos.topslope := LSlope;
    end;

    if ALos.topslope <= ALos.bottomslope then
    begin
      result := false; // stop
      exit;
    end;
{$ENDIF}
  end;

{$IFDEF HEXEN}
  result := true; // everything was checked
{$ELSE}
  // passed the subsector ok
  result := true;
{$ENDIF}
end;

//==============================================================================
//
{$IFDEF HEXEN}
//====================
//
// P_SightTraverseIntercepts
//
// Returns true if the traverser function returns true for all lines
//====================
{$ELSE}
// P_CrossBSPNode
// Returns true
//  if strace crosses the given node successfully.
{$ENDIF}
//
//==============================================================================
{$IFDEF HEXEN}
class function TSightLocalRoutines.P_SightTraverseIntercepts: boolean;
{$ELSE}
class function TSightLocalRoutines.P_CrossBSPNode(ABspnum: integer; const ALos: Plos_t): boolean;
{$ENDIF}
var
{$IFDEF HEXEN}
  LI: integer;
  LCount: integer;
  LDist: fixed_t;
  LScan, L_in: Pintercept_t;
  LDl: divline_t;
{$ELSE}
  LBsp: Pnode_t;
  LSide: integer;
{$ENDIF}
begin
{$IFDEF HEXEN}
  LCount := TMapUtilRoutines.intercept_p;
//
// calculate intercept distance
//
  for LI := 0 to LCount - 1 do
{$ELSE}
  if ABspnum and NF_SUBSECTOR_V5 <> 0 then
{$ENDIF}
  begin
{$IFDEF HEXEN}
    LScan := @TMapUtilRoutines.intercepts[LI];
    TMapUtilRoutines.P_MakeDivline(LScan.d.line, @LDl);
    LScan.frac := TMapUtilRoutines.P_InterceptVector (@TMapUtilRoutines.trace, @LDl);
{$ELSE}
    if ABspnum = -1 then
      result := P_CrossSubsector(0, ALos)
    else
      result := P_CrossSubsector(ABspnum and not NF_SUBSECTOR_V5, ALos);
    exit;
{$ENDIF}
  end;

{$IFDEF HEXEN}
//
// go through in order
//
  L_in := nil; // shut up compiler warning
{$ELSE}
  LBsp := @TSetupBaseRoutines.nodes[ABspnum];
{$ENDIF}

{$IFDEF HEXEN}
  while LCount > 0 do
  begin
    LDist := MAXINT;
    for LI := 0 to TMapUtilRoutines.intercept_p - 1 do
    begin
      LScan := @TMapUtilRoutines.intercepts[LI];
      if LScan.frac < LDist then
      begin
        LDist := LScan.frac;
        L_in := LScan;
      end;
    end;
{$ELSE}
  // decide which side the start point is on
  LSide := P_DivlineSide(ALos.strace.x, ALos.strace.y, Pdivline_t(LBsp));
  if LSide = 2 then
    LSide := 0; // an "on" should cross both sides
{$ENDIF}

{$IFDEF HEXEN}
    if not PTR_SightTraverse(L_in) then
    begin
      result := false;  // don't bother going farther
      exit;
    end;
    L_in.frac := MAXINT;
    dec(LCount);
  end;

  result := true; // everything was traversed
end;

//==============================================================================
// P_SightPathTraverse32
//
//==================
//
// P_SightPathTraverse
//
// Traces a line from x1,y1 to x2,y2, calling the traverser function for each
// Returns true if the traverser function returns true for all lines
//==================
//
//==============================================================================
class function TSightLocalRoutines.P_SightPathTraverse32(AX1, AY1, AX2, AY2: fixed_t): boolean;
var
  LXt1, LYt1, LXt2, LYt2: fixed_t;
  LXstep, LYstep: fixed_t;
  LPartial: fixed_t;
  LXintercept, LYintercept: fixed_t;
  LMapx, LMapy, LMapxstep, LMapystep: integer;
  LCount: integer;
begin
  inc(TRendererMain.validcount);
  TMapUtilRoutines.intercept_p := 0;

  if (AX1 - TSetupBaseRoutines.bmaporgx) and (MAPBLOCKSIZE - 1) = 0 then
    AX1 := AX1 + FRACUNIT;  // don't side exactly on a line
  if (AY1 - TSetupBaseRoutines.bmaporgy) and (MAPBLOCKSIZE - 1) = 0 then
    AY1 := AY1 + FRACUNIT;  // don't side exactly on a line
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

// points should never be out of bounds, but check once instead of
// each block
  if (LXt1 < 0) or (LYt1 < 0) or (LXt1 >= TSetupBaseRoutines.bmapwidth) or (LYt1 >= TSetupBaseRoutines.bmapheight) or
     (LXt2 < 0) or (LYt2 < 0) or (LXt2 >= TSetupBaseRoutines.bmapwidth) or (LYt2 >= TSetupBaseRoutines.bmapheight) then
{$ELSE}
  // cross the starting side
  if not P_CrossBSPNode(LBsp.children[LSide], ALos) then
{$ENDIF}
  begin
    result := false;
    exit;
  end;

{$IFDEF HEXEN}
  if LXt2 > LXt1 then
{$ELSE}
  // the partition plane is crossed here
  if LSide = P_DivlineSide(ALos.t2x, ALos.t2y, Pdivline_t(LBsp)) then
{$ENDIF}
  begin
{$IFDEF HEXEN}
    LMapxstep := 1;
    LPartial := FRACUNIT - TEngineMapBlockRoutines.MapToFrac(AX1) and (FRACUNIT - 1);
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
    LPartial := FRACUNIT - TEngineMapBlockRoutines.MapToFrac(AY1) and (FRACUNIT - 1);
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

//
// step through map blocks
// Count is present to prevent a round off error from skipping the break
  LMapx := LXt1;
  LMapy := LYt1;

  for LCount := 0 to 63 do
  begin
    if not P_SightBlockLinesIterator(LMapx, LMapy) then
    begin
      result := false;   // early out
      exit;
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

{$ELSE}
    // the line doesn't touch the other side
    result := true;
    exit;
{$ENDIF}
  end;

{$IFDEF HEXEN}
//
// couldn't early out, so go through the sorted list
//
  result := P_SightTraverseIntercepts;
{$ELSE}
  // cross the ending side
  result := P_CrossBSPNode(LBsp.children[LSide xor 1], ALos);
{$ENDIF}
end;

//==============================================================================
//
{$IF DEFINED(DOOM)}
// P_CrossVanillaSubsector
// Returns true
//  if strace crosses the given subsector successfully.
//
//==============================================================================
class function TSightLocalRoutines.P_CrossVanillaSubsector(ANum: integer; const ALos: Plos_t): boolean;
var
  LSeg: Pvanillaseg_t;
  LLine: Pline_t;
  LS1: integer;
  LS2: integer;
  LI: integer;
  LSub: Pvanillasubsector_t;
  LFront: Psector_t;
  LBack: Psector_t;
  LOpentop: fixed_t;
  LOpenbottom: fixed_t;
  LDivl: divline_t;
  LV1: Pvertex_t;
  LV2: Pvertex_t;
  LFrac: fixed_t;
  LSlope: fixed_t;
begin
  LSub := @TSetupBaseRoutines.vanillasubsectors[ANum];

  // check lines
  for LI := LSub.firstline to LSub.firstline + LSub.numlines - 1 do
  begin
    LSeg := @TSetupBaseRoutines.vanillasegs[LI];
    LLine := LSeg.linedef;

    // allready checked other side?
    if LLine.validcount = TRendererMain.validcount then
      continue;

    LLine.validcount := TRendererMain.validcount;

    LV1 := LLine.v1;
    LV2 := LLine.v2;
    LS1 := P_DivlineSide(LV1.x, LV1.y, @ALos.strace);
    LS2 := P_DivlineSide(LV2.x, LV2.y, @ALos.strace);

    // line isn't crossed?
    if LS1 = LS2 then
      continue;

    LDivl.x := LV1.x;
    LDivl.y := LV1.y;
    LDivl.dx := LV2.x - LV1.x;
    LDivl.dy := LV2.y - LV1.y;
    LS1 := P_DivlineSide(ALos.strace.x, ALos.strace.y, @LDivl);
    LS2 := P_DivlineSide(ALos.t2x, ALos.t2y, @LDivl);

    // line isn't crossed?
    if LS1 = LS2 then
      continue;

    // stop because it is not two sided anyway
    // might do this after updating validcount?
    if LLine.flags and ML_TWOSIDED = 0 then
    begin
      Result := False;
      exit;
    end;

    // crosses a two sided line
    LFront := LSeg.frontsector;
    LBack := LSeg.backsector;

    // no wall to block sight with?
    if (LFront.floorheight = LBack.floorheight) and
      (LFront.ceilingheight = LBack.ceilingheight) then
      continue;

    // possible occluder
    // because of ceiling height differences
    if LFront.ceilingheight < LBack.ceilingheight then
      LOpentop := LFront.ceilingheight
    else
      LOpentop := LBack.ceilingheight;

    // because of ceiling height differences
    if LFront.floorheight > LBack.floorheight then
      LOpenbottom := LFront.floorheight
    else
      LOpenbottom := LBack.floorheight;

    // quick test for totally closed doors
    if LOpenbottom >= LOpentop then
    begin
      Result := False; // stop
      exit;
    end;

    LFrac := P_InterceptVector2(@ALos.strace, @LDivl);

    if LFront.floorheight <> LBack.floorheight then
    begin
      LSlope := TEngineFixedRoutines.FixedDiv(LOpenbottom - ALos.sightzstart, LFrac);
      if LSlope > ALos.bottomslope then
        ALos.bottomslope := LSlope;
    end;

    if LFront.ceilingheight <> LBack.ceilingheight then
    begin
      LSlope := TEngineFixedRoutines.FixedDiv(LOpentop - ALos.sightzstart, LFrac);
      if LSlope < ALos.topslope then
        ALos.topslope := LSlope;
    end;

    if ALos.topslope <= ALos.bottomslope then
    begin
      Result := False; // stop
      exit;
    end;
  end;

  // passed the subsector ok
  Result := True;
end;

//==============================================================================
//
// P_CrossVanillaBSPNode
// Returns true
//  if strace crosses the given node successfully.
//
//==============================================================================
class function TSightLocalRoutines.P_CrossVanillaBSPNode(ABspnum: integer; const ALos: Plos_t): boolean;
var
  LBsp: Pvanillanode_t;
  LSide: integer;
begin
  if ABspnum and NF_SUBSECTOR <> 0 then
  begin
    if ABspnum = -1 then
      Result := P_CrossVanillaSubsector(0, ALos)
    else
      Result := P_CrossVanillaSubsector(ABspnum and not NF_SUBSECTOR, ALos);
    exit;
  end;

  LBsp := @TSetupBaseRoutines.vanillanodes[ABspnum];

  // decide which side the start point is on
  LSide := P_DivlineSide(ALos.strace.x, ALos.strace.y, Pdivline_t(LBsp));
  if LSide = 2 then
    LSide := 0; // an "on" should cross both sides

  // cross the starting side
  if not P_CrossVanillaBSPNode(LBsp.children[LSide], ALos) then
  begin
    Result := False;
    exit;
  end;

  // the partition plane is crossed here
  if LSide = P_DivlineSide(ALos.t2x, ALos.t2y, Pdivline_t(LBsp)) then
  begin
    // the line doesn't touch the other side
    Result := True;
    exit;
  end;

  // cross the ending side
  Result := P_CrossVanillaBSPNode(LBsp.children[LSide xor 1], ALos);
end;

//==============================================================================
//
{$ELSEIF DEFINED(HEXEN)}
// P_SightPathTraverse64
//
//==============================================================================
class function TSightLocalRoutines.P_SightPathTraverse64(AX1, AY1, AX2, AY2: fixed_t): boolean;
var
  L_x1, L_x2, L_y1, L_y2: int64;
  LXt1, LYt1, LXt2, LYt2: fixed_t;
  LXstep, LYstep: fixed_t;
  LPartial: fixed_t;
  LXintercept, LYintercept: fixed_t;
  LMapx, LMapy, LMapxstep, LMapystep: integer;
  LCount: integer;
begin
  inc(TRendererMain.validcount);
  TMapUtilRoutines.intercept_p := 0;

  if (AX1 - TSetupBaseRoutines.bmaporgx) and (MAPBLOCKSIZE - 1) = 0 then
    AX1 := AX1 + FRACUNIT;  // don't side exactly on a line
  if (AY1 - TSetupBaseRoutines.bmaporgy) and (MAPBLOCKSIZE - 1) = 0 then
    AY1 := AY1 + FRACUNIT;  // don't side exactly on a line
  TMapUtilRoutines.trace.x := AX1;
  TMapUtilRoutines.trace.y := AY1;
  TMapUtilRoutines.trace.dx := AX2 - AX1;
  TMapUtilRoutines.trace.dy := AY2 - AY1;

  L_x1 := AX1 - TSetupBaseRoutines.bmaporgx;
  L_y1 := AY1 - TSetupBaseRoutines.bmaporgy;
  if (L_x1 < MININT) or (L_x1 > MAXINT) or (L_y1 < MININT) or (L_y1 > MAXINT) then
  begin
    result := false;
    exit;
  end;

  AX1 := L_x1;
  AY1 := L_y1;
  LXt1 := TEngineMapBlockRoutines.MapBlockIntX(AX1);
  LYt1 := TEngineMapBlockRoutines.MapBlockIntY(AY1);

  L_x2 := AX2 - TSetupBaseRoutines.bmaporgx;
  L_y2 := AY2 - TSetupBaseRoutines.bmaporgy;
  if (L_x2 < MININT) or (L_x2 > MAXINT) or (L_y2 < MININT) or (L_y2 > MAXINT) then
  begin
    result := false;
    exit;
  end;

  AX1 := L_x1;
  AX2 := L_x2;
  LXt2 := TEngineMapBlockRoutines.MapBlockIntX(AX2);
  LYt2 := TEngineMapBlockRoutines.MapBlockIntY(AY2);

// points should never be out of bounds, but check once instead of
// each block
  if (LXt1 < 0) or (LYt1 < 0) or (LXt1 >= TSetupBaseRoutines.bmapwidth) or (LYt1 >= TSetupBaseRoutines.bmapheight) or
     (LXt2 < 0) or (LYt2 < 0) or (LXt2 >= TSetupBaseRoutines.bmapwidth) or (LYt2 >= TSetupBaseRoutines.bmapheight) then
  begin
    result := false;
    exit;
  end;

  if LXt2 > LXt1 then
  begin
    LMapxstep := 1;
    LPartial := FRACUNIT - TEngineMapBlockRoutines.MapToFrac(AX1) and (FRACUNIT - 1);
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
    LPartial := FRACUNIT - TEngineMapBlockRoutines.MapToFrac(AY1) and (FRACUNIT - 1);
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

//
// step through map blocks
// Count is present to prevent a round off error from skipping the break
  LMapx := LXt1;
  LMapy := LYt1;

  for LCount := 0 to 63 do
  begin
    if not P_SightBlockLinesIterator(LMapx, LMapy) then
    begin
      result := false;   // early out
      exit;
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

//
// couldn't early out, so go through the sorted list
//
  result := P_SightTraverseIntercepts;
end;

//==============================================================================
//
// P_SightPathTraverse
//
//==============================================================================
class function TSightRoutines.P_SightPathTraverse(AX1, AY1, AX2, AY2: fixed_t): boolean;
begin
  if TSetupBaseRoutines.largemap or TSetupBaseRoutines.internalblockmapformat then
    result := TSightLocalRoutines.P_SightPathTraverse64(AX1, AY1, AX2, AY2)
  else
    result := TSightLocalRoutines.P_SightPathTraverse32(AX1, AY1, AX2, AY2);
end;

//==============================================================================
//
//=====================
//
{$ENDIF}
// P_CheckSight
{$IFDEF HEXEN}
//
// Returns true if a straight line between t1 and t2 is unobstructed
// look from eyes of t1 to any part of t2
//
//=====================
{$ELSE}
// Returns true
//  if a straight line between t1 and t2 is unobstructed.
// Uses REJECT.
{$ENDIF}
//
//==============================================================================
class function TSightRoutines.P_CheckSight(AT1: Pmobj_t; AT2: Pmobj_t): boolean;
var
  LS1: integer;
  LS2: integer;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  LHsec1: integer;
  LHsec2: integer;
{$ENDIF}
  LPnum: integer;
  LBytenum: integer;
  LBitnum: integer;
{$IFNDEF HEXEN}
  LLos: los_t;
{$ENDIF}
  LMid: Psector_t; // JVAL: 3d Floors
  LMidn: integer;
begin
  // First check for trivial rejection.

  // Determine subsector entries in REJECT table.
{$IF DEFINED(HERETIC)}
  LS1 := TDelphiRoutines.pDiff(Psubsector_t(AT1.subsector).sector, @TSetupBaseRoutines.sectors[0], SizeOf(TSetupBaseRoutines.sectors[0]));
  LS2 := TDelphiRoutines.pDiff(Psubsector_t(AT2.subsector).sector, @TSetupBaseRoutines.sectors[0], SizeOf(TSetupBaseRoutines.sectors[0]));
{$ELSEIF DEFINED(HEXEN)}
  LS1 := (NativeInt(Psubsector_t(AT1.subsector).sector) - NativeInt(TSetupBaseRoutines.sectors)) div SizeOf(sector_t);
  LS2 := (NativeInt(Psubsector_t(AT2.subsector).sector) - NativeInt(TSetupBaseRoutines.sectors)) div SizeOf(sector_t);
{$ELSE}
  LS1 := TDelphiRoutines.pDiff(Psubsector_t(AT1.subsector).sector, TSetupBaseRoutines.sectors, SizeOf(sector_t));
  LS2 := TDelphiRoutines.pDiff(Psubsector_t(AT2.subsector).sector, TSetupBaseRoutines.sectors, SizeOf(sector_t));
{$ENDIF}

  if TSetupBaseRoutines.numsectors > 1 then
  begin
    LPnum := LS1 * TSetupBaseRoutines.numsectors + LS2;
    LBytenum := LPnum div 8;
    LBitnum := 1 shl (LPnum and 7);

    // Check in REJECT table.
    if LBytenum >= 0 then
      if LBytenum < TSetupBaseRoutines.rejectmatrixsize then
        if TSetupBaseRoutines.rejectmatrix[LBytenum] and LBitnum <> 0 then
        begin
          // can't possibly be connected
          result := false;
          exit;
        end;

  end;

  // JVAL: 3D floors
  LMidn := TSetupBaseRoutines.sectors[LS2].midsec;
  if LMidn > -1 then
  begin
    LMid := @TSetupBaseRoutines.sectors[LMidn];
    if ((AT1.z + AT1.height <= LMid.floorheight) and (AT2.z >= LMid.floorheight)) or
       ((AT1.z >= LMid.ceilingheight) and (AT2.z + AT1.height <= LMid.ceilingheight)) then
    begin
      result := false;
      exit;
    end;
  end;

{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  LHsec1 := TSetupBaseRoutines.sectors[LS1].heightsec;
  if (LHsec1 <> -1) and
       (((AT1.z + AT1.height <= TSetupBaseRoutines.sectors[LHsec1].floorheight) and
         (AT2.z >= TSetupBaseRoutines.sectors[LHsec1].floorheight)) or
        ((AT1.z >= TSetupBaseRoutines.sectors[LHsec1].ceilingheight) and
         (AT2.z + AT1.height <= TSetupBaseRoutines.sectors[LHsec1].ceilingheight))) then
  begin
    result := false;
    exit;
  end;

  LHsec2 := TSetupBaseRoutines.sectors[LS2].heightsec;
  if (LHsec2 <> -1) and
       (((AT2.z + AT2.height <= TSetupBaseRoutines.sectors[LHsec2].floorheight) and
         (AT1.z >= TSetupBaseRoutines.sectors[LHsec2].floorheight)) or
        ((AT2.z >= TSetupBaseRoutines.sectors[LHsec2].ceilingheight) and
         (AT1.z + AT2.height <= TSetupBaseRoutines.sectors[LHsec2].ceilingheight))) then
  begin
    result := false;
    exit;
  end;

{$ENDIF}
  // JVAL: 3D floors
{$IF DEFINED(HERETIC)}
  if TGameRoutines.G_PlayingEngineVersion >= VERSION115 then
{$ELSEIF DEFINED(HEXEN)}
  if TGameRoutines.G_PlayingEngineVersion >= VERSION142 then
{$ELSE}
  if TGameRoutines.G_PlayingEngineVersion >= VERSION122 then
{$ENDIF}
  begin
    if (TGameRoutines.G_PlayingEngineVersion < VERSION204) or ((TGameRoutines.G_PlayingEngineVersion = VERSION204) and (TGameSession.DemoPlayback or TGameSession.DemoRecording)) then
    begin
      if Psubsector_t(AT1.subsector).sector = Psubsector_t(AT2.subsector).sector then
      begin
        result := AT1.floorz = AT2.floorz;
        exit;
      end;
    end
    // JVAL 20191206 - Fix problem reported by slayermbm
    // https://www.doomworld.com/forum/topic/92113-delphidoom-204720-updated-oct-12-2019/?do=findComment&comment=2051252
    else
    begin
      if LMidn > -1 then
        if Psubsector_t(AT1.subsector).sector = Psubsector_t(AT2.subsector).sector then
        begin
          result := AT1.floorz = AT2.floorz;
          exit;
        end;
    end;
  end;

{$IFDEF HEXEN}
//
// check precisely
//
  TSightRoutines.sightzstart := AT1.z + AT1.height - TDelphiRoutines._SHR2(AT1.height);
  TSightRoutines.topslope := (AT2.z + AT2.height) - TSightRoutines.sightzstart;
  TSightRoutines.bottomslope := AT2.z - TSightRoutines.sightzstart;
{$ELSE}
  // An unobstructed LOS is possible.
  // Now look from eyes of t1 to any part of t2.
  inc(TRendererMain.validcount);
{$ENDIF}

{$IF DEFINED(DOOM)}
  LLos.sightzstart := AT1.z + AT1.height - (AT1.height div 4);
  LLos.topslope := (AT2.z + AT2.height) - LLos.sightzstart;
  LLos.bottomslope := AT2.z - LLos.sightzstart;

  LLos.strace.x := AT1.x;
  LLos.strace.y := AT1.y;
  LLos.t2x := AT2.x;
  LLos.t2y := AT2.y;
  LLos.strace.dx := AT2.x - AT1.x;
  LLos.strace.dy := AT2.y - AT1.y;

  if AT1.x > AT2.x then
  begin
    LLos.bbox[BOX_RIGHT] := AT1.x;
    LLos.bbox[BOX_LEFT] := AT2.x;
  end
  else
  begin
    LLos.bbox[BOX_RIGHT] := AT2.x;
    LLos.bbox[BOX_LEFT] := AT1.x;
  end;

  if AT1.y > AT2.y then
  begin
    LLos.bbox[BOX_TOP] := AT1.y;
    LLos.bbox[BOX_BOTTOM] := AT2.y;
  end
  else
  begin
    LLos.bbox[BOX_TOP] := AT2.y;
    LLos.bbox[BOX_BOTTOM] := AT1.y;
  end;

  // the head node is the last node output
  if TGameRoutines.G_IsOldDemoPlaying and TSetupBaseRoutines.hasvanillanodes then
    result := TSightLocalRoutines.P_CrossVanillaBSPNode(TSetupBaseRoutines.numvanillanodes - 1, @LLos)
  else
    result := TSightLocalRoutines.P_CrossBSPNode(TSetupBaseRoutines.numnodes - 1, @LLos);
end;

//==============================================================================
//
// P_CheckCameraSight
//
// JVAL: To determine if camera chase view can see the player
//
//==============================================================================
class function TSightRoutines.P_CheckCameraSight(const ACamx, ACamy, ACamz: fixed_t; const AMo: Pmobj_t): boolean;
var
  LLos: los_t;
begin
  if not Assigned(AMo) then
  begin
    result := false;
    exit;
  end;

  // An unobstructed LOS is possible.
  // Now look from eyes of t1 to any part of t2.
  inc(TRendererMain.validcount);

  LLos.sightzstart := ACamz + AMo.height - (AMo.height div 4);
  LLos.topslope := (AMo.z + AMo.height) - LLos.sightzstart;
  LLos.bottomslope := AMo.z - LLos.sightzstart;

  LLos.strace.x := ACamx;
  LLos.strace.y := ACamy;
  LLos.t2x := AMo.x;
  LLos.t2y := AMo.y;
  LLos.strace.dx := AMo.x - ACamx;
  LLos.strace.dy := AMo.y - ACamy;

  if ACamx > AMo.x then
  begin
    LLos.bbox[BOX_RIGHT] := ACamx;
    LLos.bbox[BOX_LEFT] := AMo.x;
  end
  else
  begin
    LLos.bbox[BOX_RIGHT] := AMo.x;
    LLos.bbox[BOX_LEFT] := ACamx;
  end;

  if ACamy > AMo.y then
  begin
    LLos.bbox[BOX_TOP] := ACamy;
    LLos.bbox[BOX_BOTTOM] := AMo.y;
  end
  else
  begin
    LLos.bbox[BOX_TOP] := AMo.y;
    LLos.bbox[BOX_BOTTOM] := ACamy;
  end;

  // the head node is the last node output
  result := TSightLocalRoutines.P_CrossBSPNode(TSetupBaseRoutines.numnodes - 1, @LLos);
{$ELSEIF DEFINED(HEXEN)}
  result := P_SightPathTraverse(AT1.x, AT1.y, AT2.x, AT2.y);
{$ELSE}
  LLos.sightzstart := AT1.z + AT1.height - (AT1.height div 4);
  LLos.topslope := (AT2.z + AT2.height) - LLos.sightzstart;
  LLos.bottomslope := AT2.z - LLos.sightzstart;

  LLos.strace.x := AT1.x;
  LLos.strace.y := AT1.y;
  LLos.t2x := AT2.x;
  LLos.t2y := AT2.y;
  LLos.strace.dx := AT2.x - AT1.x;
  LLos.strace.dy := AT2.y - AT1.y;

  if AT1.x > AT2.x then
  begin
    LLos.bbox[BOX_RIGHT] := AT1.x;
    LLos.bbox[BOX_LEFT] := AT2.x;
  end
  else
  begin
    LLos.bbox[BOX_RIGHT] := AT2.x;
    LLos.bbox[BOX_LEFT] := AT1.x;
  end;

  if AT1.y > AT2.y then
  begin
    LLos.bbox[BOX_TOP] := AT1.y;
    LLos.bbox[BOX_BOTTOM] := AT2.y;
  end
  else
  begin
    LLos.bbox[BOX_TOP] := AT2.y;
    LLos.bbox[BOX_BOTTOM] := AT1.y;
  end;

  // the head node is the last node output
  result := TSightLocalRoutines.P_CrossBSPNode(TSetupBaseRoutines.numnodes - 1, @LLos);
end;

//==============================================================================
//
// P_CheckCameraSight
//
// JVAL: To determine if camera chase view can see the player
//
//==============================================================================
class function TSightRoutines.P_CheckCameraSight(const ACamx, ACamy, ACamz: fixed_t; const AMo: Pmobj_t): boolean;
var
  LLos: los_t;
begin
  if not Assigned(AMo) then
  begin
    result := false;
    exit;
  end;

  // An unobstructed LOS is possible.
  // Now look from eyes of t1 to any part of t2.
  inc(TRendererMain.validcount);

  LLos.sightzstart := ACamz + AMo.height - (AMo.height div 4);
  LLos.topslope := (AMo.z + AMo.height) - LLos.sightzstart;
  LLos.bottomslope := AMo.z - LLos.sightzstart;

  LLos.strace.x := ACamx;
  LLos.strace.y := ACamy;
  LLos.t2x := AMo.x;
  LLos.t2y := AMo.y;
  LLos.strace.dx := AMo.x - ACamx;
  LLos.strace.dy := AMo.y - ACamy;

  if ACamx > AMo.x then
  begin
    LLos.bbox[BOX_RIGHT] := ACamx;
    LLos.bbox[BOX_LEFT] := AMo.x;
  end
  else
  begin
    LLos.bbox[BOX_RIGHT] := AMo.x;
    LLos.bbox[BOX_LEFT] := ACamx;
  end;

  if ACamy > AMo.y then
  begin
    LLos.bbox[BOX_TOP] := ACamy;
    LLos.bbox[BOX_BOTTOM] := AMo.y;
  end
  else
  begin
    LLos.bbox[BOX_TOP] := AMo.y;
    LLos.bbox[BOX_BOTTOM] := ACamy;
  end;

  // the head node is the last node output
  result := TSightLocalRoutines.P_CrossBSPNode(TSetupBaseRoutines.numnodes - 1, @LLos);
{$ENDIF}
end;

//==============================================================================
//
// P_CheckSightXYZ
//
//==============================================================================
class function TSightRoutines.P_CheckSightXYZ(const AX, AY, AZ: fixed_t; AT2: Pmobj_t): boolean;
{$IFDEF DOOM}
var
  LS1: integer;
  LS2: integer;
  LHsec1: integer;
  LHsec2: integer;
  LPnum: integer;
  LBytenum: integer;
  LBitnum: integer;
  LLos: los_t;
  LMid: Psector_t; // JVAL: 3d Floors
  LMidn: integer;
{$ENDIF}
begin
{$IF DEFINED(DOOM)}
  if not Assigned(AT2) then
  begin
    result := false;
    exit;
  end;

  // First check for trivial rejection.

  // Determine subsector entries in REJECT table.
  LS1 := TRendererMain.R_PointInSubsector(AX, AY).sector.iSectorID;
  LS2 := Psubsector_t(AT2.subsector).sector.iSectorID;

  if TSetupBaseRoutines.numsectors > 1 then
  begin
    LPnum := LS1 * TSetupBaseRoutines.numsectors + LS2;
    LBytenum := LPnum div 8;
    LBitnum := 1 shl (LPnum and 7);

    // Check in REJECT table.
    if LBytenum >= 0 then
      if LBytenum < TSetupBaseRoutines.rejectmatrixsize then
        if TSetupBaseRoutines.rejectmatrix[LBytenum] and LBitnum <> 0 then
        begin
          // can't possibly be connected
          result := false;
          exit;
        end;

  end;

  // JVAL: 3D floors
  LMidn := TSetupBaseRoutines.sectors[LS2].midsec;
  if LMidn > -1 then
  begin
    LMid := @TSetupBaseRoutines.sectors[LMidn];
    if ((AZ <= LMid.floorheight) and (AT2.z >= LMid.floorheight)) or
       ((AZ >= LMid.ceilingheight) and (AT2.z <= LMid.ceilingheight)) then
    begin
      result := false;
      exit;
    end;
  end;

  LHsec1 := TSetupBaseRoutines.sectors[LS1].heightsec;
  if (LHsec1 <> -1) and
       (((AZ <= TSetupBaseRoutines.sectors[LHsec1].floorheight) and
         (AT2.z >= TSetupBaseRoutines.sectors[LHsec1].floorheight)) or
        ((AZ >= TSetupBaseRoutines.sectors[LHsec1].ceilingheight) and
         (AT2.z <= TSetupBaseRoutines.sectors[LHsec1].ceilingheight))) then
  begin
    result := false;
    exit;
  end;

  LHsec2 := TSetupBaseRoutines.sectors[LS2].heightsec;
  if (LHsec2 <> -1) and
       (((AT2.z + AT2.height <= TSetupBaseRoutines.sectors[LHsec2].floorheight) and
         (AZ >= TSetupBaseRoutines.sectors[LHsec2].floorheight)) or
        ((AT2.z >= TSetupBaseRoutines.sectors[LHsec2].ceilingheight) and
         (AZ + AT2.height <= TSetupBaseRoutines.sectors[LHsec2].ceilingheight))) then
  begin
    result := false;
    exit;
  end;

  // An unobstructed LOS is possible.
  // Now look from eyes of t1 to any part of t2.
  inc(TRendererMain.validcount);

  LLos.sightzstart := AZ;
  LLos.topslope := (AT2.z + AT2.height) - LLos.sightzstart;
  LLos.bottomslope := AT2.z - LLos.sightzstart;

  LLos.strace.x := AX;
  LLos.strace.y := AY;
  LLos.t2x := AT2.x;
  LLos.t2y := AT2.y;
  LLos.strace.dx := AT2.x - AX;
  LLos.strace.dy := AT2.y - AY;

  if AX > AT2.x then
  begin
    LLos.bbox[BOX_RIGHT] := AX;
    LLos.bbox[BOX_LEFT] := AT2.x;
  end
  else
  begin
    LLos.bbox[BOX_RIGHT] := AT2.x;
    LLos.bbox[BOX_LEFT] := AX;
  end;

  if AY > AT2.y then
  begin
    LLos.bbox[BOX_TOP] := AY;
    LLos.bbox[BOX_BOTTOM] := AT2.y;
  end
  else
  begin
    LLos.bbox[BOX_TOP] := AT2.y;
    LLos.bbox[BOX_BOTTOM] := AY;
  end;

  // the head node is the last node output
  result := TSightLocalRoutines.P_CrossBSPNode(TSetupBaseRoutines.numnodes - 1, @LLos);
{$ELSEIF DEFINED(HEXEN)}
  Result := P_CheckCameraSight(AX, AY, AZ, AT2);
end;

//==============================================================================
//
// P_CheckCameraSight
//
// JVAL: Check if the camera can see mo (=player.mo)
//
//==============================================================================
class function TSightRoutines.P_CheckCameraSight(ACamx, ACamy, ACamz: fixed_t; AMo: Pmobj_t): boolean;
begin
  if not Assigned(AMo) then
  begin
    result := false;
    exit;
  end;

  inc(TRendererMain.validcount);

  TSightRoutines.sightzstart := ACamz + AMo.height - TDelphiRoutines._SHR2(AMo.height);
  TSightRoutines.topslope := (AMo.z + AMo.height) - TSightRoutines.sightzstart;
  TSightRoutines.bottomslope := AMo.z - TSightRoutines.sightzstart;

  result := P_SightPathTraverse(ACamx, ACamy, AMo.x, AMo.y);
{$ELSE}
  Result := P_CheckCameraSight(AX, AY, AZ, AT2);
{$ENDIF}
end;

end.

