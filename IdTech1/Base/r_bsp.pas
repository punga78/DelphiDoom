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
//  Refresh module, BSP traversal and handling.
//  BSP traversal, handling of LineSegs for rendering.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_bsp;

{$I Doom32.inc}

interface

uses
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  d_delphi,
{$ENDIF}
  r_defs;

//==============================================================================
//
// R_RenderBSPNode
//
//==============================================================================
{$IF DEFINED(HERETIC)}

{$ELSEIF DEFINED(HEXEN)}

{$ELSE}

{$ENDIF}

{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
//==============================================================================
//
// R_UnderWater
//
//==============================================================================

{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererBsp = class sealed
  public
    class var
      ds_p: integer; // JVAL was: Pdrawseg_t
      max_ds_p: integer;
      curline: Pseg_t;
      frontsector: Psector_t;
      backsector: Psector_t;
      sidedef: Pside_t;
      linedef: Pline_t;
      drawsegs: array[0..MAXDRAWSEGS - 1] of Pdrawseg_t;
      doorclosed: boolean;
  public
{$IFNDEF OPENGL}
    //==============================================================================
    // R_ClearClipSegs
    //
    // BSP?
    //
    //==============================================================================
    /// <summary>
    ///   Resets the list of solid wall clip ranges at the start of a frame: leaves only the two sentinels (everything
    ///   left of column 0 and everything right of viewwidth) in solidsegs, points newend after them and clears the
    ///   solidcol flags of r_segs for the whole screen width. Software renderer only.
    /// </summary>
    class procedure R_ClearClipSegs; static;
{$ENDIF}
    //==============================================================================
    //
    // R_ClearDrawSegs
    //
    //==============================================================================
    /// <summary>
    ///   Starts a new frame of wall segments by setting the drawseg counter ds_p to 0, so the drawsegs array is
    ///   reused from the beginning.
    /// </summary>
    class procedure R_ClearDrawSegs; static;
{$IF DEFINED(HERETIC)}
    /// <summary>
    ///   Heretic version: walks the BSP tree from node bspnum front to back for the current view point
    ///   (R_PointOnSide), descending the near child and, for the far child, only if R_CheckBBox says its bounding box
    ///   is visible; a leaf (subsector flag) is drawn with R_Subsector. Iterative on the last child, recursive on the
    ///   first.
    /// </summary>
    class procedure R_RenderBSPNode(ABspnum: integer); static;
{$ELSEIF DEFINED(HEXEN)}
    /// <summary>
    ///   Hexen version: same traversal as the other games (near child first, far child only if its bounding box
    ///   passes R_CheckBBox, leaves drawn by R_Subsector, root number -1 meaning subsector 0), written with both
    ///   children as explicit recursive calls and a constant argument.
    /// </summary>
    class procedure R_RenderBSPNode(const ABspnum: integer); static;
{$ELSE}
    /// <summary>
    ///   Doom and Strife version: renders all subsectors under node bspnum in front to back order from the view
    ///   point; the side of the view point decides which child is drawn first and the far child is followed only if
    ///   its bounding box is visible. Call it with the BSP root number; leaves go to R_Subsector.
    /// </summary>
    class procedure R_RenderBSPNode(ABspnum: integer); static;
    //==============================================================================
    //
    // R_FakeFlat
    //
    //==============================================================================
    /// <summary>
    ///   Killough's fake floor and ceiling hack for deep water and similar effects (Doom and Strife only): fills the
    ///   light levels in floorlightlevel and ceilinglightlevel (either may be nil) and, when sec has a control sector
    ///   and the view is below its fake floor or above its fake ceiling, builds the heights, flats and light of what
    ///   is shown in tempsec and returns it, otherwise returns sec unchanged. back says the sector is the back side
    ///   of a line.
    /// </summary>
    class function R_FakeFlat(ASec: Psector_t; ATempsec: Psector_t;
      AFloorlightlevel, ACeilinglightlevel: PSmallInt; ABack: boolean): Psector_t; static;
{$ENDIF}
  end;

implementation

uses
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  d_delphi,
{$ENDIF}
  doomdata,
  m_fixed,
  tables,
  doomdef,
  DelphiDoom.MathCore.Types,
  p_setup,
  p_slopes, // JVAL: Slopes
{$IFDEF OPENGL}
  doomtype,
  r_data,
  r_visplanes,
  gl_render, // JVAL OPENGL
  gl_clipper, // JVAL OPENGL
  gl_defs, // JVAL OPENGL
{$ELSE}
  p_tick,
  r_segs,
  r_3dfloors, // JVAL: 3d Floors
  r_slopes,   // JVAL: Slopes
  r_draw,
{$ENDIF}
  r_main,
  r_plane,
  r_things,
  r_sky;
type
  cliprange_t = record
    first: integer;
    last: integer;
  end;
  Pcliprange_t = ^cliprange_t;

const
  MAXSEGS = MAXWIDTH div 2 + 1;

const
  checkcoord: array[0..11, 0..3] of integer = (
    (3, 0, 2, 1),
    (3, 0, 2, 0),
    (3, 1, 2, 0),
    (0, 0, 0, 0),
    (2, 0, 2, 1),
    (0, 0, 0, 0),
    (3, 1, 3, 0),
    (0, 0, 0, 0),
    (2, 0, 3, 1),
    (2, 1, 3, 1),
    (2, 1, 3, 0),
    (0, 0, 0, 0)
  );

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererBspLocal = class sealed
  public
{$IFNDEF OPENGL}
    class var
      // newend is one past the last valid seg
      newend: Pcliprange_t;
      solidsegs: array[0..MAXSEGS - 1] of cliprange_t;
{$ENDIF}
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
    class var
      ftempsec: sector_t;     // killough 3/8/98: ceiling/water hack
{$IFNDEF OPENGL}
      btempsec: sector_t;     // killough 3/8/98: ceiling/water hack
{$ELSE}
      tempsec_back, tempsec_front: sector_t;
{$ENDIF}
{$ENDIF}
  public
{$IFNDEF OPENGL}
    class procedure R_ClipSolidWallSegment(AFirst, ALast: integer); static;
    class procedure R_ClipPassWallSegment(AFirst, ALast: integer); static;
{$ENDIF}
{$IFDEF OPENGL}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    class function R_CheckClip(ASeg: Pseg_t): boolean; static;
{$ELSE}
    // stile-ok: S08 see the implementation of R_CheckClip
    class function R_CheckClip(ASeg: Pseg_t; frontsector, backsector: Psector_t): boolean; static;
{$ENDIF}
{$ELSE}
    class function R_DoorClosed: boolean; static;
    class procedure R_RecalcLineIgnorePassFlag(const AL: Pline_t; const ABsec, AFsec: Psector_t); static;
{$ENDIF}
    class procedure R_AddLine(ALine: Pseg_t); static;
    class function R_CheckBBox(ABspcoordA: Pfixed_tArray; const ASide: integer): boolean; static;
{$IFDEF DOOM}
    class function R_SectorFloorFlat(const ASec: Psector_t): integer; static;
    class function R_SectorCeilingFlat(const ASec: Psector_t): integer; static;
{$ENDIF}
    class procedure R_Subsector(const ANum: integer); static;
  end;

{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}

//==============================================================================
// R_FakeFlat
//
// killough 3/7/98: Hack floor/ceiling heights for deep water etc.
//
// If player's view height is underneath fake floor, lower the
// drawn ceiling to be just under the floor height, and replace
// the drawn floor and ceiling textures, and light level, with
// the control sector's.
//
// Similar for ceiling, only reflected.
//
// killough 4/11/98, 4/13/98: fix bugs, add 'back' parameter
//
//==============================================================================
class function TRendererBsp.R_FakeFlat(ASec: Psector_t; ATempsec: Psector_t;
  AFloorlightlevel, ACeilinglightlevel: PSmallInt; ABack: boolean): Psector_t;
var
  LSs: Psector_t;
  LHeightsec: integer;
  LUnderwater: boolean;

  function notback1: boolean;
  begin
    ATempsec.floorheight := ASec.floorheight;
    ATempsec.ceilingheight := LSs.floorheight - 1;
    result := not ABack;
  end;

begin
  if Assigned(AFloorlightlevel) then
  begin
    if ASec.floorlightsec = -1 then
      AFloorlightlevel^ := ASec.lightlevel
    else
      AFloorlightlevel^ := TSetupBaseRoutines.sectors[ASec.floorlightsec].lightlevel;
  end;

  if Assigned(ACeilinglightlevel) then
  begin
    if ASec.ceilinglightsec = -1 then
      ACeilinglightlevel^ := ASec.lightlevel
    else
      ACeilinglightlevel^ := TSetupBaseRoutines.sectors[ASec.ceilinglightsec].lightlevel;
  end;

  if ASec.heightsec <> -1 then
  begin
    LSs := @TSetupBaseRoutines.sectors[ASec.heightsec];
    LHeightsec := Psubsector_t(TRendererMain.viewplayer.mo.subsector).sector.heightsec;
    LUnderwater := (LHeightsec <> -1) and (TRendererMain.viewz <= TSetupBaseRoutines.sectors[LHeightsec].floorheight);

    // Replace sector being drawn, with a copy to be hacked
    ATempsec^ := ASec^;

    ATempsec.floorheight := LSs.floorheight;
    ATempsec.ceilingheight := LSs.ceilingheight;

    // Replace floor and ceiling height with other sector's heights.
    if (LUnderwater and notback1) or (TRendererMain.viewz <= LSs.floorheight) then
    begin                   // head-below-floor hack
      ATempsec.floorpic := LSs.floorpic;
      ATempsec.floor_xoffs := LSs.floor_xoffs;
      ATempsec.floor_yoffs := LSs.floor_yoffs;
      ATempsec.floorangle := LSs.floorangle; // JVAL: 20201229 - Texture angle
      ATempsec.flooranglex := LSs.flooranglex; // JVAL: 20201229 - Texture angle rover
      ATempsec.floorangley := LSs.floorangley; // JVAL: 20201229 - Texture angle rover

      if LUnderwater then
      begin
        if LSs.ceilingpic = TRendererSky.skyflatnum then
        begin
          ATempsec.floorheight := ATempsec.ceilingheight + 1;
          ATempsec.ceilingpic := ATempsec.floorpic;
          ATempsec.ceiling_xoffs := ATempsec.floor_xoffs;
          ATempsec.ceiling_yoffs := ATempsec.floor_yoffs;
          ATempsec.ceilingangle := LSs.floorangle; // JVAL: 20201229 - Texture angle
          ATempsec.ceilinganglex := LSs.flooranglex; // JVAL: 20201229 - Texture angle rover
          ATempsec.ceilingangley := LSs.floorangley; // JVAL: 20201229 - Texture angle rover
        end
        else
        begin
          ATempsec.ceilingpic := LSs.ceilingpic;
          ATempsec.ceiling_xoffs := LSs.ceiling_xoffs;
          ATempsec.ceiling_yoffs := LSs.ceiling_yoffs;
          ATempsec.ceilingangle := LSs.ceilingangle; // JVAL: 20201229 - Texture angle
          ATempsec.ceilinganglex := LSs.flooranglex; // JVAL: 20201229 - Texture angle rover
          ATempsec.ceilingangley := LSs.floorangley; // JVAL: 20201229 - Texture angle rover
        end;
      end;

      ATempsec.lightlevel := LSs.lightlevel;

      if Assigned(AFloorlightlevel) then
      begin
        if LSs.floorlightsec = -1 then
          AFloorlightlevel^ := LSs.lightlevel
        else
          AFloorlightlevel^ := TSetupBaseRoutines.sectors[LSs.floorlightsec].lightlevel; // killough 3/16/98
      end;

      if Assigned(ACeilinglightlevel) then
      begin
        if LSs.ceilinglightsec = -1 then
          ACeilinglightlevel^ := LSs.lightlevel
        else
          ACeilinglightlevel^ := TSetupBaseRoutines.sectors[LSs.ceilinglightsec].lightlevel; // killough 4/11/98
      end;

    end
    else
    begin
      if (LHeightsec <> -1) and (TRendererMain.viewz >= TSetupBaseRoutines.sectors[LHeightsec].ceilingheight) and
         (ASec.ceilingheight > LSs.ceilingheight) then
      begin   // Above-ceiling hack
        ATempsec.ceilingheight := LSs.ceilingheight;
        ATempsec.floorheight := LSs.ceilingheight + 1;

        ATempsec.ceilingpic := LSs.ceilingpic;
        ATempsec.ceiling_xoffs := LSs.ceiling_xoffs;
        ATempsec.ceiling_yoffs := LSs.ceiling_yoffs;
        ATempsec.ceilingangle := LSs.ceilingangle; // JVAL: 20201229 - Texture angle
        ATempsec.ceilinganglex := LSs.ceilinganglex; // JVAL: 20201229 - Texture angle rover
        ATempsec.ceilingangley := LSs.ceilingangley; // JVAL: 20201229 - Texture angle rover

        if LSs.floorpic <> TRendererSky.skyflatnum then
        begin
          ATempsec.ceilingheight := ASec.ceilingheight;
          ATempsec.floorpic := LSs.floorpic;
          ATempsec.floor_xoffs := LSs.floor_xoffs;
          ATempsec.floor_yoffs := LSs.floor_yoffs;
          ATempsec.floorangle := LSs.floorangle; // JVAL: 20201229 - Texture angle
          ATempsec.flooranglex := LSs.flooranglex; // JVAL: 20201229 - Texture angle rover
          ATempsec.floorangley := LSs.floorangley; // JVAL: 20201229 - Texture angle rover
        end
        else
        begin
          ATempsec.floorpic := LSs.ceilingpic;
          ATempsec.floor_xoffs := LSs.ceiling_xoffs;
          ATempsec.floor_yoffs := LSs.ceiling_yoffs;
          ATempsec.floorangle := LSs.ceilingangle; // JVAL: 20201229 - Texture angle
          ATempsec.flooranglex := LSs.ceilinganglex; // JVAL: 20201229 - Texture angle rover
          ATempsec.floorangley := LSs.ceilingangley; // JVAL: 20201229 - Texture angle rover
        end;

        ATempsec.lightlevel := LSs.lightlevel;

        if Assigned(AFloorlightlevel) then
        begin
          if LSs.floorlightsec = -1 then
            AFloorlightlevel^ := LSs.lightlevel
          else
            AFloorlightlevel^ := TSetupBaseRoutines.sectors[LSs.floorlightsec].lightlevel; // killough 3/16/98
        end;

        if Assigned(ACeilinglightlevel) then
        begin
          if LSs.ceilinglightsec = -1 then
            ACeilinglightlevel^ := LSs.lightlevel
          else
            ACeilinglightlevel^ := TSetupBaseRoutines.sectors[LSs.ceilinglightsec].lightlevel; // killough 4/11/98
        end;

      end;
    end;
    ASec := ATempsec;               // Use other sector
  end;
  result := ASec;
end;

{$ENDIF}

//==============================================================================
//
// R_ClearDrawSegs
//
//==============================================================================
class procedure TRendererBsp.R_ClearDrawSegs;
begin
  ds_p := 0;
end;

//
// ClipWallSegment
// Clips the given range of columns
// and includes it in the new clip list.
//
// 1/11/98: Lee Killough
//
// This fixes many strange venetian blinds crashes, which occurred when a scan
// line had too many "posts" of alternating non-transparent and transparent
// regions. Using a doubly-linked list to represent the posts is one way to
// do it, but it has increased overhead and poor spatial locality, which hurts
// cache performance on modern machines. Since the maximum number of posts
// theoretically possible is a function of screen width, a static limit is
// okay in this case. It used to be 32, which was way too small.
//
// This limit was frequently mistaken for the visplane limit in some Doom
// editing FAQs, where visplanes were said to "double" if a pillar or other
// object split the view's space into two pieces horizontally. That did not
// have anything to do with visplanes, but it had everything to do with these
// clip posts.

{$IFNDEF OPENGL}
//==============================================================================
//
// R_ClipSolidWallSegment
//
// Does handle solid walls,
//  e.g. single sided LineDefs (middle texture)
//  that entirely block the view.
//
//==============================================================================
class procedure TRendererBspLocal.R_ClipSolidWallSegment(AFirst, ALast: integer);
var
  LNext: Pcliprange_t;
  LStart: Pcliprange_t;
  LTmp: Pcliprange_t;

  procedure crunch;
  begin
    if LNext = LStart then
    // Post just extended past the bottom of one post.
      exit;
    while LNext <> newend do
    begin
      // Remove a post.
      inc(LStart);
      inc(LNext);
      LStart^ := LNext^;
    end;
    newend := LStart;
    inc(newend);
  end;

begin
  // Find the first range that touches the range
  //  (adjacent pixels are touching).
  LStart := @solidsegs[0];
  while LStart.last < AFirst - 1 do
    inc(LStart);

  if AFirst < LStart.first then
  begin
    if ALast < LStart.first - 1 then
    begin
      // Post is entirely visible (above start),
      //  so insert a new clippost.
      TRendererSegs.R_StoreWallRange(AFirst, ALast);
      LNext := newend;
      inc(newend);

      while LNext <> LStart do
      begin
        LTmp := LNext;
        dec(LTmp);
        LNext^ := LTmp^;
        dec(LNext);
      end;
      LNext.first := AFirst;
      LNext.last := ALast;
      exit;
    end;

    // There is a fragment above *start.
    TRendererSegs.R_StoreWallRange(AFirst, LStart.first - 1);
    // Now adjust the clip size.
    LStart.first := AFirst;
  end;

  // Bottom contained in start?
  if ALast <= LStart.last then
    exit;

  LNext := LStart;
  LTmp := LNext;
  inc(LTmp);
  while ALast >= LTmp.first - 1 do
  begin
    // There is a fragment between two posts.
    TRendererSegs.R_StoreWallRange(LNext.last + 1, LTmp.first - 1);
    inc(LNext);
    inc(LTmp);

    if ALast <= LNext.last then
    begin
      // Bottom is contained in next.
      // Adjust the clip size.
      LStart.last := LNext.last;
      crunch;
      exit;
    end;
  end;

  // There is a fragment after *next.
  TRendererSegs.R_StoreWallRange(LNext.last + 1, ALast);
  // Adjust the clip size.
  LStart.last := ALast;

  // Remove start+1 to next from the clip list,
  // because start now covers their area.
  crunch;
end;

//==============================================================================
//
// R_ClipPassWallSegment
//
// Clips the given range of columns,
//  but does not includes it in the clip list.
// Does handle windows,
//  e.g. LineDefs with upper and lower texture.
//
//==============================================================================
class procedure TRendererBspLocal.R_ClipPassWallSegment(AFirst, ALast: integer);
var
  LStart: Pcliprange_t;
  LTmp: Pcliprange_t;
begin
  // Find the first range that touches the range
  //  (adjacent pixels are touching).
  LStart := @solidsegs[0];
  while LStart.last < AFirst - 1 do
    inc(LStart);

  if AFirst < LStart.first then
  begin
    if ALast < LStart.first - 1 then
    begin
      // Post is entirely visible (above start).
      TRendererSegs.R_StoreWallRange(AFirst, ALast);
      exit;
    end;
    // There is a fragment above *start.
    TRendererSegs.R_StoreWallRange(AFirst, LStart.first - 1);
  end;

  // Bottom contained in start?
  if ALast <= LStart.last then
    exit;

  LTmp := LStart;
  inc(LTmp);
  while ALast >= LTmp.first - 1 do
  begin
    // There is a fragment between two posts.
    TRendererSegs.R_StoreWallRange(LStart.last + 1, LTmp.first - 1);
    inc(LStart);
    inc(LTmp);

    if ALast <= LStart.last then
      exit;
  end;

  // There is a fragment after *next.
  TRendererSegs.R_StoreWallRange(LStart.last + 1, ALast);
end;

//==============================================================================
//
// R_ClearClipSegs
//
//==============================================================================
class procedure TRendererBsp.R_ClearClipSegs;
begin
  TRendererBspLocal.newend := @TRendererBspLocal.solidsegs[0];
  TRendererBspLocal.newend.first := -$7fffffff;
  TRendererBspLocal.newend.last := -1;
  inc(TRendererBspLocal.newend);
  TRendererBspLocal.newend.first := TRendererDraw.viewwidth;
  TRendererBspLocal.newend.last := $7fffffff;
  inc(TRendererBspLocal.newend);
  TDelphiRoutines.ZeroMemory(@TRendererSegs.solidcol, TGameDefState.SCREENWIDTH);
end;
{$ENDIF}

{$IFDEF OPENGL}
//==============================================================================
//
// R_CheckClip
//
//==============================================================================
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
class function TRendererBspLocal.R_CheckClip(ASeg: Pseg_t): boolean;
var
  // stile-ok: S09 frontsector and backsector are locals here and parameters in Doom and Strife: the shared body names them once
  frontsector, backsector: Psector_t;
{$ELSE}
// stile-ok: S08 frontsector and backsector are parameters here and locals in Heretic and Hexen: the shared body names them once
class function TRendererBspLocal.R_CheckClip(ASeg: Pseg_t; frontsector, backsector: Psector_t): boolean;
{$ENDIF}
begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  backsector := ASeg.backsector;
  frontsector := ASeg.frontsector;
{$ELSE}
  backsector := TRendererBsp.R_FakeFlat(backsector, @tempsec_back, nil, nil, true);
  frontsector := TRendererBsp.R_FakeFlat(frontsector, @tempsec_front, nil, nil, false);
{$ENDIF}

  // check for closed sectors!
  if backsector.ceilingheight <= frontsector.floorheight then
  begin
    if ASeg.sidedef.toptexture = NO_TEXTURE then
      result := false
    else if (backsector.ceilingpic = TRendererSky.skyflatnum) and (frontsector.ceilingpic = TRendererSky.skyflatnum) then
      result := false
    else
      result := true;
    exit;
  end;

  if frontsector.ceilingheight <= backsector.floorheight then
  begin
    if ASeg.sidedef.bottomtexture = NO_TEXTURE then
      result := false
    // properly render skies (consider door "open" if both floors are sky):
    else if (backsector.ceilingpic = TRendererSky.skyflatnum) and (frontsector.ceilingpic = TRendererSky.skyflatnum) then
      result := false
    else
      result := true;
    exit;
  end;

  if backsector.ceilingheight <= backsector.floorheight then
  begin
    // preserve a kind of transparent door/lift special effect:
    if backsector.ceilingheight < frontsector.ceilingheight then
    begin
      if ASeg.sidedef.toptexture = NO_TEXTURE then
      begin
        result := false;
        exit;
      end;
    end;
    if backsector.floorheight > frontsector.floorheight then
    begin
      if ASeg.sidedef.bottomtexture = NO_TEXTURE then
      begin
        result := false;
        exit;
      end;
    end;
    if (backsector.ceilingpic = TRendererSky.skyflatnum) and (frontsector.ceilingpic = TRendererSky.skyflatnum) then
    begin
      result := false;
      exit;
    end;

    if (backsector.floorpic = TRendererSky.skyflatnum) and (frontsector.floorpic = TRendererSky.skyflatnum) then
    begin
      result := false;
      exit;
    end;

    result := true;
    exit;
  end;
  result := false;
end;
{$ELSE}

//==============================================================================
// R_DoorClosed
//
// killough 1/18/98 -- This function is used to fix the automap bug which
// showed lines behind closed doors simply because the door had a dropoff.
//
// It assumes that Doom has already ruled out a door being closed because
// of front-back closure (e.g. front floor is taller than back ceiling).
//
//==============================================================================
class function TRendererBspLocal.R_DoorClosed: boolean;
begin
  result :=

    // if door is closed because back is shut:
    (TRendererBsp.backsector.ceilingheight <= TRendererBsp.backsector.floorheight) and

    // preserve a kind of transparent door/lift special effect:
    ((TRendererBsp.backsector.ceilingheight >= TRendererBsp.frontsector.ceilingheight) or
     (TRendererBsp.curline.sidedef.toptexture <> 0)) and

    ((TRendererBsp.backsector.floorheight <= TRendererBsp.frontsector.floorheight) or
     (TRendererBsp.curline.sidedef.bottomtexture <> 0)) and

    // properly render skies (consider door "open" if both ceilings are sky):
    ((TRendererBsp.backsector.ceilingpic <> TRendererSky.skyflatnum) or
     (TRendererBsp.frontsector.ceilingpic <> TRendererSky.skyflatnum));
end;

//==============================================================================
//
// R_RecalcLineIgnorePassFlag
//
//==============================================================================
class procedure TRendererBspLocal.R_RecalcLineIgnorePassFlag(const AL: Pline_t; const ABsec, AFsec: Psector_t);
begin
  AL.rendervalidcount := TTickState.LevelTime;
  if (ABsec.ceilingpic = AFsec.ceilingpic) and
     (ABsec.floorpic = AFsec.floorpic) and
     (ABsec.lightlevel = AFsec.lightlevel) and
     (ABsec.floorangle = AFsec.floorangle) and
     (ABsec.flooranglex = AFsec.flooranglex) and
     (ABsec.floorangley = AFsec.floorangley) and
     (ABsec.ceilingangle = AFsec.ceilingangle) and
     (ABsec.ceilinganglex = AFsec.ceilinganglex) and
     (ABsec.ceilingangley = AFsec.ceilingangley) and
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
     // killough 3/7/98: Take flats offsets into account
     (ABsec.floor_xoffs = AFsec.floor_xoffs) and
     (ABsec.floor_yoffs = AFsec.floor_yoffs) and
     (ABsec.ceiling_xoffs = AFsec.ceiling_xoffs) and
     (ABsec.ceiling_yoffs = AFsec.ceiling_yoffs) and
      // killough 4/16/98: consider altered lighting
     (ABsec.floorlightsec = AFsec.floorlightsec) and
     (ABsec.ceilinglightsec = AFsec.ceilinglightsec) and
{$ENDIF}
     (ABsec.midsec = AFsec.midsec) then // JVAL: 3d Floors
  begin
    AL.renderflags := AL.renderflags or LRF_IGNOREPASS;
    exit;
  end;
  AL.renderflags := AL.renderflags and not LRF_IGNOREPASS;
end;
{$ENDIF}

//==============================================================================
//
// R_AddLine
// Clips the given segment
// and adds any visible pieces to the line list.
//
//==============================================================================
class procedure TRendererBspLocal.R_AddLine(ALine: Pseg_t);
var
{$IFNDEF OPENGL}
  LX1: integer;
  LX2: integer;
  LTspan: angle_t;
  LClipangle2: angle_t;
  LSd: Pside_t;
  LLn: Pline_t;
{$ENDIF}
  LAngle1: angle_t;
  LAngle2: angle_t;
  LSpan: angle_t;
begin
  TRendererBsp.curline := ALine;

  // OPTIMIZE: quickly reject orthogonal back sides.
{$IFDEF OPENGL}
  LAngle1 := TRendererMain.R_PointToAngle(ALine.v1.x, ALine.v1.y);
  LAngle2 := TRendererMain.R_PointToAngle(ALine.v2.x, ALine.v2.y);
{$ELSE}
  LAngle1 := TRendererMain.R_PointToAngleEx(ALine.v1.x, ALine.v1.y);
  LAngle2 := TRendererMain.R_PointToAngleEx(ALine.v2.x, ALine.v2.y);
{$ENDIF}

  // Clip to view edges.
  // OPTIMIZE: make constant out of 2*clipangle (FIELDOFVIEW).
  LSpan := LAngle1 - LAngle2;

  // Back side? I.e. backface culling?
  if LSpan >= ANG180 then
    exit;

{$IFDEF OPENGL}
  if not TGlClipperRoutines.gld_clipper_SafeCheckRange(LAngle2, LAngle1) then
    exit;

  if not Assigned(ALine.backsector) then
    TGlClipperRoutines.gld_clipper_SafeAddClipRange(LAngle2, LAngle1)
  else
  begin
    if ALine.frontsector = ALine.backsector then
      if TRendererData.texturetranslation[ALine.sidedef.midtexture] = NO_TEXTURE then
        exit; //e6y: nothing to do here!
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    if R_CheckClip(ALine) then
{$ELSE}
    if R_CheckClip(ALine, ALine.frontsector, ALine.backsector) then
{$ENDIF}
      TGlClipperRoutines.gld_clipper_SafeAddClipRange(LAngle2, LAngle1);
  end;

{$IFDEF HEXEN}
  TGlRenderRoutines.gld_AddWall(ALine, false, nil); // JVAL OPENGL
{$ELSE}
  TGlRenderRoutines.gld_AddWall(ALine); // JVAL OPENGL
{$ENDIF}
{$ELSE}

  // Global angle needed by segcalc.
  TRendererSegs.rw_angle1 := LAngle1;
  LAngle1 := LAngle1 - TRendererMain.viewangle;
  LAngle2 := LAngle2 - TRendererMain.viewangle;

  LTspan := LAngle1 + TRendererMain.clipangle;
  LClipangle2 := 2 * TRendererMain.clipangle;
  if LTspan > LClipangle2 then
  begin
    LTspan := LTspan - LClipangle2;

    // Totally off the left edge?
    if LTspan >= LSpan then
      exit;

    LAngle1 := TRendererMain.clipangle;
  end;

  LTspan := TRendererMain.clipangle - LAngle2;
  if LTspan > LClipangle2 then
  begin
    LTspan := LTspan - LClipangle2;

    // Totally off the left edge?
    if LTspan >= LSpan then
      exit;

    LAngle2 := -TRendererMain.clipangle;
  end;

  // The seg is in the view range,
  // but not necessarily visible.
{$IFDEF FPC}
  angle1 := TDelphiRoutines._SHRW(angle1 + ANG90, ANGLETOFINESHIFT);
  angle2 := TDelphiRoutines._SHRW(angle2 + ANG90, ANGLETOFINESHIFT);
{$ELSE}
  LAngle1 := (LAngle1 + ANG90) shr ANGLETOFINESHIFT;
  LAngle2 := (LAngle2 + ANG90) shr ANGLETOFINESHIFT;
{$ENDIF}
  LX1 := TRendererMain.viewangletox[LAngle1];
  LX2 := TRendererMain.viewangletox[LAngle2];

  // Does not cross a pixel?
  if LX1 >= LX2 then
    exit;

  LSd := ALine.sidedef;
  ALine.specialoffsets :=
    (LSd.toptextureoffset <> 0) or
    (LSd.midtextureoffset <> 0) or
    (LSd.bottomtextureoffset <> 0);

  TRendererBsp.backsector := ALine.backsector;

  // Single sided line?
  if not Assigned(TRendererBsp.backsector) then
  begin
    R_ClipSolidWallSegment(LX1, LX2 - 1);
    exit;
  end;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}

  TRendererBsp.backsector := TRendererBsp.R_FakeFlat(TRendererBsp.backsector, @btempsec, nil, nil, true);
{$ENDIF}

  TRendererBsp.doorclosed := false;       // killough 4/16/98

  // JVAL: Slopes
  if (TRendererBsp.backsector.renderflags and SRF_SLOPED <> 0) or
     (TRendererBsp.frontsector.renderflags and SRF_SLOPED <> 0) then
  begin
    R_ClipPassWallSegment(LX1, LX2 - 1);
    exit;
  end;

  // Closed door.
  if (TRendererBsp.backsector.ceilingheight <= TRendererBsp.frontsector.floorheight) or
     (TRendererBsp.backsector.floorheight >= TRendererBsp.frontsector.ceilingheight) then
  begin
    R_ClipSolidWallSegment(LX1, LX2 - 1);
    exit;
  end;

  // This fixes the automap floor height bug -- killough 1/18/98:
  // killough 4/7/98: optimize: save result in doorclosed for use in r_segs.c
  TRendererBsp.doorclosed := R_DoorClosed;
  if TRendererBsp.doorclosed then
  begin
    R_ClipSolidWallSegment(LX1, LX2 - 1);
    exit;
  end;

  // Window.
  if (TRendererBsp.backsector.ceilingheight <> TRendererBsp.frontsector.ceilingheight) or
     (TRendererBsp.backsector.floorheight <> TRendererBsp.frontsector.floorheight) then
  begin
    R_ClipPassWallSegment(LX1, LX2 - 1);
    exit;
  end;

  // Reject empty lines used for triggers
  //  and special events.
  // Identical floor and ceiling on both sides,
  // identical light levels on both sides,
  // and no middle texture.
  if LSd.midtexture = 0 then
  begin
    LLn := ALine.linedef;
    if LLn.rendervalidcount <> TTickState.LevelTime then
      R_RecalcLineIgnorePassFlag(LLn, TRendererBsp.backsector, TRendererBsp.frontsector);
    if LLn.renderflags and LRF_IGNOREPASS <> 0 then
      exit;
  end;

  R_ClipPassWallSegment(LX1, LX2 - 1);
{$ENDIF}
end;

//
// R_CheckBBox
// Checks BSP node/subtree bounding box.
// Returns true
//  if some part of the bbox might be visible.
//
//==============================================================================
//
// R_CheckBBox
//
//==============================================================================
class function TRendererBspLocal.R_CheckBBox(ABspcoordA: Pfixed_tArray; const ASide: integer): boolean;
var
  LBspcoord: Pfixed_tArray;
  LBoxx: integer;
  LBoxy: integer;
  LBoxpos: integer;
  LX1: fixed_t;
  LY1: fixed_t;
  LX2: fixed_t;
  LY2: fixed_t;
  LAngle1: angle_t;
  LAngle2: angle_t;
  LPcoord: PIntegerArray;
{$IFNDEF OPENGL}
  LSpan: angle_t;
  LTspan: angle_t;
  LClipangle2: angle_t;
  LStart: Pcliprange_t;
  LSx1: integer;
  LSx2: integer;
{$ENDIF}
begin
  if ASide = 0 then
    LBspcoord := ABspcoordA
  else
    LBspcoord := @ABspcoordA[4];

  // Find the corners of the box
  // that define the edges from current viewpoint.
  if TRendererMain.viewx <= LBspcoord[BOX_LEFT] then
    LBoxx := 0
  else if TRendererMain.viewx < LBspcoord[BOX_RIGHT] then
    LBoxx := 1
  else
    LBoxx := 2;

  if TRendererMain.viewy >= LBspcoord[BOX_TOP] then
    LBoxy := 0
  else if TRendererMain.viewy > LBspcoord[BOX_BOTTOM] then
    LBoxy := 1
  else
    LBoxy := 2;

  LBoxpos := LBoxy * 4 + LBoxx;
  if LBoxpos = 5 then
  begin
    result := true;
    exit;
  end;

  LPcoord := @checkcoord[LBoxpos];
  LX1 := LBspcoord[LPcoord[0]];
  LY1 := LBspcoord[LPcoord[1]];
  LX2 := LBspcoord[LPcoord[2]];
  LY2 := LBspcoord[LPcoord[3]];

{$IFDEF OPENGL}
  LAngle1 := TRendererMain.R_PointToAngleEx(LX1, LY1);
  LAngle2 := TRendererMain.R_PointToAngleEx(LX2, LY2);
  result := TGlClipperRoutines.gld_clipper_SafeCheckRange(LAngle2, LAngle1);
  exit;
{$ELSE}
  // check clip list for an open space
  LAngle1 := TRendererMain.R_PointToAngleEx(LX1, LY1) - TRendererMain.viewangle;
  LAngle2 := TRendererMain.R_PointToAngleEx(LX2, LY2) - TRendererMain.viewangle;

  LSpan := LAngle1 - LAngle2;

  // Sitting on a line?
  if LSpan >= ANG180 then
  begin
    result := true;
    exit;
  end;

  LTspan := LAngle1 + TRendererMain.clipangle;
  LClipangle2 := 2 * TRendererMain.clipangle;
  if LTspan > LClipangle2 then
  begin
    LTspan := LTspan - LClipangle2;

    // Totally off the left edge?
    if LTspan >= LSpan then
    begin
      result := false;
      exit;
    end;

    LAngle1 := TRendererMain.clipangle;
  end;

  LTspan := TRendererMain.clipangle - LAngle2;
  if LTspan > LClipangle2 then
  begin
    LTspan := LTspan - LClipangle2;

    // Totally off the left edge?
    if LTspan >= LSpan then
    begin
      result := false;
      exit;
    end;

    LAngle2 := -TRendererMain.clipangle;
  end;

  // Find the first clippost
  //  that touches the source post
  //  (adjacent pixels are touching).
{$IFDEF FPC}
  angle1 := TDelphiRoutines._SHRW(angle1 + ANG90, ANGLETOFINESHIFT);
  angle2 := TDelphiRoutines._SHRW(angle2 + ANG90, ANGLETOFINESHIFT);
{$ELSE}
  LAngle1 := (LAngle1 + ANG90) shr ANGLETOFINESHIFT;
  LAngle2 := (LAngle2 + ANG90) shr ANGLETOFINESHIFT;
{$ENDIF}

  LSx1 := TRendererMain.viewangletox[LAngle1];
  LSx2 := TRendererMain.viewangletox[LAngle2];

  // Does not cross a pixel.
  if LSx1 = LSx2 then
  begin
    result := false;
    exit;
  end;

  dec(LSx2);

  LStart := @solidsegs[0];
  while LStart.last < LSx2 do
    inc(LStart);

  if (LSx1 >= LStart.first) and
     (LSx2 <= LStart.last) then
    // The clippost contains the new span.
    result := false
  else
    result := true;
{$ENDIF}
end;

//==============================================================================
//
{$IFDEF DOOM}
// R_SectorFloorFlat
//
//==============================================================================
class function TRendererBspLocal.R_SectorFloorFlat(const ASec: Psector_t): integer;
begin
  result := ASec.floorpic;
  if result = TRendererSky.skyflatnum then
    if ASec.sky and PL_SKYFLAT <> 0 then
      result := ASec.sky;
end;

//==============================================================================
//
// R_SectorCeilingFlat
//
//==============================================================================
class function TRendererBspLocal.R_SectorCeilingFlat(const ASec: Psector_t): integer;
begin
  result := ASec.ceilingpic;
  if result = TRendererSky.skyflatnum then
    if ASec.sky and PL_SKYFLAT <> 0 then
      result := ASec.sky;
end;

//==============================================================================
//
{$ENDIF}
// R_Subsector
// Determine floor/ceiling planes.
// Add sprites of things in sector.
// Draw one or more line segments.
//
//==============================================================================
class procedure TRendererBspLocal.R_Subsector(const ANum: integer);
var
  LCount: integer;
  LLine: Pseg_t;
  LI_line: integer;
  LSub: Psubsector_t;
  LPolyCount: integer;
  LPolySeg: PPseg_t;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LFloorlightlevel: smallint;  // JVAL: 3d Floors
{$ELSE}
  LFloorlightlevel: smallint;     // killough 3/16/98: set floor lightlevel
  LCeilinglightlevel: smallint;   // killough 4/11/98
{$ENDIF}
  LFloorrenderflags: Cardinal;
{$IFDEF OPENGL}
  LI: integer;
  LDummyfloorplane: visplane_t;
  LDummyceilingplane: visplane_t;
  LTmpline: Pline_t;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  LTmpsec: Psector_t;
{$ENDIF}
{$ENDIF}
begin
  LSub := @TSetupBaseRoutines.subsectors[ANum];

  TRendererBsp.frontsector := LSub.sector;
  TRendererBsp.frontsector.rendervalidcount := TRendererMain.rendervalidcount;

  LCount := LSub.numlines;
  LI_line := LSub.firstline;
  LLine := @TSetupBaseRoutines.segs[LI_line];

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LFloorlightlevel := TRendererBsp.frontsector.lightlevel;
{$ELSE}
  TRendererBsp.frontsector := TRendererBsp.R_FakeFlat(TRendererBsp.frontsector, @ftempsec,
    @LFloorlightlevel, @LCeilinglightlevel, false);   // killough 4/11/98
{$ENDIF}
{$IFNDEF OPENGL}
  TRenderer3dFloors.R_3dVisplaneFromSubsector(LSub, @LFloorlightlevel);
  TRendererSlopes.R_VisSlopesFromSubsector(LSub);  // JVAL: Slopes
{$ENDIF}
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
{$IFDEF OPENGL}
  TRendererBsp.frontsector.floorlightlevel := LFloorlightlevel;
  TRendererBsp.frontsector.ceilinglightlevel := LCeilinglightlevel;
{$ENDIF}
{$ENDIF}

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  if (TSlopeRoutines.P_FloorHeight(TRendererBsp.frontsector, TRendererMain.viewx, TRendererMain.viewy) < TRendererMain.viewz) then  // JVAL: Slopes
{$ELSE}
  if (TSlopeRoutines.P_FloorHeight(TRendererBsp.frontsector, TRendererMain.viewx, TRendererMain.viewy) < TRendererMain.viewz) or  // JVAL: Slopes
     ((TRendererBsp.frontsector.heightsec <> -1) and
     (TSetupBaseRoutines.sectors[TRendererBsp.frontsector.heightsec].ceilingpic = TRendererSky.skyflatnum)) then
{$ENDIF}
  begin
    if TRendererBsp.frontsector.midsec >= 0 then // JVAL: Mars fog sectors
    begin
      // Transfer fog in lower floor from control sector (midsec).
      LFloorrenderflags := TRendererBsp.frontsector.renderflags and not SRF_FOG;
      if TSetupBaseRoutines.sectors[TRendererBsp.frontsector.midsec].renderflags and SRF_FOG <> 0 then
        LFloorrenderflags := LFloorrenderflags or SRF_FOG;
    end
    else
      LFloorrenderflags := TRendererBsp.frontsector.renderflags;

    if TRendererBsp.frontsector.renderflags and SRF_SLOPEFLOOR <> 0 then // JVAL: Slopes
      TRendererPlane.floorplane := TRendererPlane.R_FindPlane(TRendererBsp.frontsector.floorheight,
{$IF DEFINED(HERETIC)}
                                TRendererBsp.frontsector.floorpic,
                                LFloorlightlevel,  // JVAL: 3d Floors: Floor light level from mid sector
{$ELSEIF DEFINED(HEXEN)}
                                TRendererBsp.frontsector.floorpic,
                                LFloorlightlevel,  // JVAL: 3d Floors: Floor light level from mid sector
                                TRendererBsp.frontsector.special,
{$ELSEIF DEFINED(STRIFE)}
                                TRendererBsp.frontsector.floorpic,
                                LFloorlightlevel,
                                TRendererBsp.frontsector.floor_xoffs,
                                TRendererBsp.frontsector.floor_yoffs,
{$ELSE}
                                R_SectorFloorFlat(TRendererBsp.frontsector),
                                LFloorlightlevel,
                                TRendererBsp.frontsector.floor_xoffs,
                                TRendererBsp.frontsector.floor_yoffs,
{$ENDIF}
                                LFloorrenderflags and not (SRF_RIPPLE_CEILING or SRF_SLOPECEILING),
                                true,
                                TRendererBsp.frontsector.floorangle, // JVAL: 20200221 - Texture angle
                                TRendererBsp.frontsector.flooranglex,// JVAL: 20201229 - Texture angle rover
                                TRendererBsp.frontsector.floorangley,// JVAL: 20201229 - Texture angle rover
{$IFNDEF OPENGL}
                                TRendererSlopes.floorslope,
{$ENDIF}
                                TRendererBsp.frontsector.iSectorID)  // JVAL: Slopes
    else
      TRendererPlane.floorplane := TRendererPlane.R_FindPlane(TRendererBsp.frontsector.floorheight,
{$IF DEFINED(HERETIC)}
                                TRendererBsp.frontsector.floorpic,
                                LFloorlightlevel,  // JVAL: 3d Floors: Floor light level from mid sector
{$ELSEIF DEFINED(HEXEN)}
                                TRendererBsp.frontsector.floorpic,
                                LFloorlightlevel,  // JVAL: 3d Floors: Floor light level from mid sector
                                TRendererBsp.frontsector.special,
{$ELSEIF DEFINED(STRIFE)}
                                TRendererBsp.frontsector.floorpic,
                                LFloorlightlevel,
                                TRendererBsp.frontsector.floor_xoffs,
                                TRendererBsp.frontsector.floor_yoffs,
{$ELSE}
                                R_SectorFloorFlat(TRendererBsp.frontsector),
                                LFloorlightlevel,
                                TRendererBsp.frontsector.floor_xoffs,
                                TRendererBsp.frontsector.floor_yoffs,
{$ENDIF}
                                LFloorrenderflags and not (SRF_RIPPLE_CEILING or SRF_SLOPECEILING),
                                true,
                                TRendererBsp.frontsector.floorangle, // JVAL: 20200221 - Texture angle
                                TRendererBsp.frontsector.flooranglex,// JVAL: 20201229 - Texture angle rover
                                TRendererBsp.frontsector.floorangley,// JVAL: 20201229 - Texture angle rover
{$IFNDEF OPENGL}
                                nil,
{$ENDIF}
                                -1)  // JVAL: Slopes
  end
  else
    TRendererPlane.floorplane := nil;

  if (TSlopeRoutines.P_CeilingHeight(TRendererBsp.frontsector, TRendererMain.viewx, TRendererMain.viewy) > TRendererMain.viewz) or  // JVAL: Slopes
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
     (TRendererBsp.frontsector.ceilingpic = TRendererSky.skyflatnum) then
{$ELSE}
     (TRendererBsp.frontsector.ceilingpic = TRendererSky.skyflatnum) or
     ((TRendererBsp.frontsector.heightsec <> -1) and (TSetupBaseRoutines.sectors[TRendererBsp.frontsector.heightsec].floorpic = TRendererSky.skyflatnum)) then
{$ENDIF}
  begin
    if TRendererBsp.frontsector.renderflags and SRF_SLOPECEILING <> 0 then // JVAL: Slopes
      TRendererPlane.ceilingplane := TRendererPlane.R_FindPlane(TRendererBsp.frontsector.ceilingheight,
{$IF DEFINED(HERETIC)}
                                  TRendererBsp.frontsector.ceilingpic,
                                  TRendererBsp.frontsector.lightlevel,
{$ELSEIF DEFINED(HEXEN)}
                                  TRendererBsp.frontsector.ceilingpic,
                                  TRendererBsp.frontsector.lightlevel,
                                  0,
{$ELSEIF DEFINED(STRIFE)}
                                  TRendererBsp.frontsector.ceilingpic,
                                  LCeilinglightlevel,
                                  TRendererBsp.frontsector.ceiling_xoffs,
                                  TRendererBsp.frontsector.ceiling_yoffs,
{$ELSE}
                                  R_SectorCeilingFlat(TRendererBsp.frontsector),
                                  LCeilinglightlevel,
                                  TRendererBsp.frontsector.ceiling_xoffs,
                                  TRendererBsp.frontsector.ceiling_yoffs,
{$ENDIF}
                                  TRendererBsp.frontsector.renderflags and not (SRF_RIPPLE_FLOOR or SRF_SLOPEFLOOR),
                                  false,
                                  TRendererBsp.frontsector.ceilingangle, // JVAL: 20200221 - Texture angle
                                  TRendererBsp.frontsector.ceilinganglex,// JVAL: 20201229 - Texture angle rover
                                  TRendererBsp.frontsector.ceilingangley,// JVAL: 20201229 - Texture angle rover
{$IFNDEF OPENGL}
                                  TRendererSlopes.ceilingslope,
{$ENDIF}
                                  TRendererBsp.frontsector.iSectorID)  // JVAL: Slopes
    else
      TRendererPlane.ceilingplane := TRendererPlane.R_FindPlane(TRendererBsp.frontsector.ceilingheight,
{$IF DEFINED(HERETIC)}
                                  TRendererBsp.frontsector.ceilingpic,
                                  TRendererBsp.frontsector.lightlevel,
{$ELSEIF DEFINED(HEXEN)}
                                  TRendererBsp.frontsector.ceilingpic,
                                  TRendererBsp.frontsector.lightlevel,
                                  0,
{$ELSEIF DEFINED(STRIFE)}
                                  TRendererBsp.frontsector.ceilingpic,
                                  LCeilinglightlevel,
                                  TRendererBsp.frontsector.ceiling_xoffs,
                                  TRendererBsp.frontsector.ceiling_yoffs,
{$ELSE}
                                  R_SectorCeilingFlat(TRendererBsp.frontsector),
                                  LCeilinglightlevel,
                                  TRendererBsp.frontsector.ceiling_xoffs,
                                  TRendererBsp.frontsector.ceiling_yoffs,
{$ENDIF}
                                  TRendererBsp.frontsector.renderflags and not (SRF_RIPPLE_FLOOR or SRF_SLOPEFLOOR),
                                  false,
                                  TRendererBsp.frontsector.ceilingangle, // JVAL: 20200221 - Texture angle
                                  TRendererBsp.frontsector.ceilinganglex,// JVAL: 20201229 - Texture angle rover
                                  TRendererBsp.frontsector.ceilingangley,// JVAL: 20201229 - Texture angle rover
{$IFNDEF OPENGL}
                                  nil,
{$ENDIF}
                                  -1);
  end
  else
    TRendererPlane.ceilingplane := nil;

{$IFDEF OPENGL}
  if (TRendererBsp.frontsector = LSub.sector) and (TRendererBsp.frontsector.renderflags = 0) and
     (TRendererBsp.frontsector.floorangle = 0) and (TRendererBsp.frontsector.ceilingangle = 0) then
  begin
    LDummyfloorplane.angle := 0;
    LDummyfloorplane.anglex := 0;
    LDummyfloorplane.angley := 0;
    // if the sector has bottomtextures, then the floorheight will be set to the
    // highest surounding floorheight
    if TRendererBsp.frontsector.no_bottomtextures or (not Assigned(TRendererPlane.floorplane)) then
    begin
      LDummyfloorplane.picnum := TRendererBsp.frontsector.floorpic;

      LI := TRendererBsp.frontsector.linecount;

{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
      //e6y: this gives a huge speedup on levels with sectors which have many lines
{$ENDIF}
      LDummyfloorplane.renderflags := 0;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      LDummyfloorplane.height := MININT;
      while LI > 0 do
{$ELSE}
      if TRendererBsp.frontsector.floor_validcount = TRendererMain.validcount then
{$ENDIF}
      begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
        dec(LI);
        LTmpline := TRendererBsp.frontsector.lines[LI];
        if Assigned(LTmpline.backsector) then
          if LTmpline.backsector <> TRendererBsp.frontsector then
            if LTmpline.backsector.floorheight > LDummyfloorplane.height then
            begin
              LDummyfloorplane.height := LTmpline.backsector.floorheight;
              LDummyfloorplane.lightlevel := LTmpline.backsector.lightlevel;
            end;
        if Assigned(LTmpline.frontsector) then
          if LTmpline.frontsector <> TRendererBsp.frontsector then
            if LTmpline.frontsector.floorheight > LDummyfloorplane.height then
            begin
              LDummyfloorplane.height := LTmpline.frontsector.floorheight;
              LDummyfloorplane.lightlevel := LTmpline.frontsector.lightlevel;
            end;
{$ELSE}
        LDummyfloorplane.height := TRendererBsp.frontsector.highestfloor_height;
        LDummyfloorplane.lightlevel := TRendererBsp.frontsector.highestfloor_lightlevel;
        LDummyfloorplane.picnum := TRendererBsp.frontsector.highestfloor_picnum;
      end
      else
      begin
        TRendererBsp.frontsector.floor_validcount := TRendererMain.validcount;
        LDummyfloorplane.height := MININT;
        while LI > 0 do
        begin
          dec(LI);
          LTmpline := TRendererBsp.frontsector.lines[LI];
          LTmpsec := LTmpline.backsector;
          if Assigned(LTmpsec) then
            if LTmpsec <> TRendererBsp.frontsector then
              if LTmpsec.floorheight > LDummyfloorplane.height then
              begin
                LDummyfloorplane.height := LTmpsec.floorheight;
                LDummyfloorplane.lightlevel := LTmpsec.lightlevel;
                LDummyfloorplane.picnum := LTmpsec.floorpic;
              end;
          LTmpsec := LTmpline.frontsector;
          if Assigned(LTmpsec) then
            if LTmpsec <> TRendererBsp.frontsector then
              if LTmpsec.floorheight > LDummyfloorplane.height then
              begin
                LDummyfloorplane.height := LTmpsec.floorheight;
                LDummyfloorplane.lightlevel := LTmpsec.lightlevel;
                LDummyfloorplane.picnum := LTmpsec.floorpic;
              end;
        end;
        //e6y
        TRendererBsp.frontsector.highestfloor_height := LDummyfloorplane.height;
        TRendererBsp.frontsector.highestfloor_lightlevel := LDummyfloorplane.lightlevel;
        TRendererBsp.frontsector.highestfloor_picnum := LDummyfloorplane.picnum;
{$ENDIF}
      end;
      if LDummyfloorplane.height <> MININT then
        TRendererPlane.floorplane := @LDummyfloorplane;
    end;
    // the same for ceilings. they will be set to the lowest ceilingheight
    if TRendererBsp.frontsector.no_toptextures or (not Assigned(TRendererPlane.ceilingplane)) then
    begin
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
      LDummyfloorplane.picnum := TRendererBsp.frontsector.ceilingpic;
{$ENDIF}
      LI := TRendererBsp.frontsector.linecount;

      //e6y: this gives a huge speedup on levels with sectors which have many lines
      LDummyceilingplane.angle := 0;
      LDummyceilingplane.anglex := 0;
      LDummyceilingplane.angley := 0;
      LDummyceilingplane.renderflags := 0;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      LDummyceilingplane.height := MAXINT;
      while LI > 0 do
{$ELSE}
      if TRendererBsp.frontsector.ceil_validcount = TRendererMain.validcount then
{$ENDIF}
      begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
        dec(LI);
        LTmpline := TRendererBsp.frontsector.lines[LI];
        if Assigned(LTmpline.backsector) then
          if LTmpline.backsector <> TRendererBsp.frontsector then
            if LTmpline.backsector.ceilingheight < LDummyceilingplane.height then
            begin
              LDummyceilingplane.height := LTmpline.backsector.ceilingheight;
              LDummyceilingplane.lightlevel := LTmpline.backsector.lightlevel;
            end;
        if Assigned(LTmpline.frontsector) then
          if LTmpline.frontsector <> TRendererBsp.frontsector then
            if LTmpline.frontsector.ceilingheight < LDummyceilingplane.height then
            begin
              LDummyceilingplane.height := LTmpline.frontsector.ceilingheight;
              LDummyceilingplane.lightlevel := LTmpline.frontsector.lightlevel;
            end;
{$ELSE}
        LDummyceilingplane.height := TRendererBsp.frontsector.lowestceil_height;
        LDummyceilingplane.lightlevel := TRendererBsp.frontsector.lowestceil_lightlevel;
        LDummyceilingplane.picnum := TRendererBsp.frontsector.lowestceil_picnum;
      end
      else
      begin
        TRendererBsp.frontsector.ceil_validcount := TRendererMain.validcount;
        LDummyceilingplane.height := MAXINT;
        while LI > 0 do
        begin
          dec(LI);
          LTmpline := TRendererBsp.frontsector.lines[LI];
          LTmpsec := LTmpline.backsector;
          if Assigned(LTmpsec) then
            if LTmpsec <> TRendererBsp.frontsector then
              if LTmpsec.ceilingheight < LDummyceilingplane.height then
              begin
                LDummyceilingplane.height := LTmpsec.ceilingheight;
                LDummyceilingplane.lightlevel := LTmpsec.lightlevel;
                LDummyceilingplane.picnum := LTmpsec.ceilingpic;
              end;
          LTmpsec := LTmpline.frontsector;
          if Assigned(LTmpsec) then
            if LTmpsec <> TRendererBsp.frontsector then
              if LTmpsec.ceilingheight < LDummyceilingplane.height then
              begin
                LDummyceilingplane.height := LTmpsec.ceilingheight;
                LDummyceilingplane.lightlevel := LTmpsec.lightlevel;
                LDummyceilingplane.lightlevel := LTmpsec.ceilingpic;
              end;
        end;
        //e6y
        TRendererBsp.frontsector.lowestceil_height := LDummyceilingplane.height;
        TRendererBsp.frontsector.lowestceil_lightlevel := LDummyceilingplane.lightlevel;
        TRendererBsp.frontsector.lowestceil_picnum := LDummyceilingplane.picnum;
{$ENDIF}
      end;
      if LDummyceilingplane.height <> MAXINT then
        TRendererPlane.ceilingplane := @LDummyceilingplane;
    end;
  end;
{$ENDIF}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}

  TRendererThings.R_AddSprites(TRendererBsp.frontsector);

{$ELSE}
  TRendererThings.R_AddSprites(LSub.sector); //jff 9/11/98 passing frontsector here was
                            //causing the underwater fireball medusa problem
                            //when R_FakeFlat substituted a fake sector
{$ENDIF}
  if Assigned(LSub.poly) then
  begin // Render the polyobj in the subsector first
    LPolyCount := Ppolyobj_t(LSub.poly).numsegs;
    LPolySeg := Ppolyobj_t(LSub.poly).segs;
    while LPolyCount > 0 do
    begin
{$IFDEF OPENGL}
      if not LPolySeg^.miniseg then
        TGlRenderRoutines.gld_AddWall(LPolySeg^, true, TRendererBsp.frontsector);
{$ELSE}
      if not LPolySeg^.miniseg then
        R_AddLine(LPolySeg^);
{$ENDIF}
      inc(LPolySeg);
      dec(LPolyCount);
    end;
  end;

{$IFDEF OPENGL}
  if TGlDefsState.gl_add_all_lines then
  begin
    while LCount <> 0 do
    begin
      // JVAL 27/9/2009
      // If we have a one-sided linedef then we draw it regardless the clipping
      if not LLine.miniseg then
      begin
        if LLine.linedef.flags and ML_TWOSIDED = 0 then
{$IFDEF HEXEN}
          TGlRenderRoutines.gld_AddWall(LLine, false, nil)
{$ELSE}
          TGlRenderRoutines.gld_AddWall(LLine)
{$ENDIF}
        else
          R_AddLine(LLine);
      end;
      inc(LLine);
      dec(LCount);
    end;
  end
  else
  begin
    while LCount <> 0 do
    begin
      if not LLine.miniseg then
        R_AddLine(LLine);
      inc(LLine);
      dec(LCount);
    end;
  end;
{$IFDEF HEXEN}
  if Assigned(TRendererPlane.floorplane) then
    TRendererPlane.R_CalcPlaneOffsets(TRendererPlane.floorplane);
  if Assigned(TRendererPlane.ceilingplane) then
    TRendererPlane.R_CalcPlaneOffsets(TRendererPlane.ceilingplane);
{$ENDIF}
  TGlRenderRoutines.gld_AddPlane(ANum, TRendererPlane.floorplane, TRendererPlane.ceilingplane); // JVAL OPENGL
{$ELSE}
  while LCount <> 0 do
  begin
    if not LLine.miniseg then
      R_AddLine(LLine);
    inc(LLine);
    dec(LCount);
  end;
{$ENDIF}
end;

//==============================================================================
// R_RenderBSPNode
//
// RenderBSPNode
// Renders all subsectors below a given node,
//  traversing subtree recursively.
// Just call with BSP root.
//
//==============================================================================
{$IFDEF HEXEN}
class procedure TRendererBsp.R_RenderBSPNode(const ABspnum: integer);
{$ELSE}
class procedure TRendererBsp.R_RenderBSPNode(ABspnum: integer);
{$ENDIF}
var
  LBsp: Pnode_t;
{$IFNDEF HEXEN}
  LSide: integer;
{$ENDIF}
begin
{$IFDEF HEXEN}
  // Found a subsector?
  if ABspnum and NF_SUBSECTOR_V5 <> 0 then
{$ELSE}
  while ABspnum and NF_SUBSECTOR_V5 = 0 do  // Found a subsector?
{$ENDIF}
  begin
{$IFDEF HEXEN}
    if ABspnum = -1 then
      TRendererBspLocal.R_Subsector(0)
    else
      TRendererBspLocal.R_Subsector(ABspnum and not NF_SUBSECTOR_V5);
    exit;
  end;
{$ELSE}
    LBsp := @TSetupBaseRoutines.nodes[ABspnum];
{$ENDIF}

{$IFDEF HEXEN}
  LBsp := @TSetupBaseRoutines.nodes[ABspnum];

  // Decide which side the view point is on.

  if TRendererMain.R_PointOnSide(TRendererMain.viewx, TRendererMain.viewy, LBsp) then
  begin
{$ELSE}
    // Decide which side the view point is on.
    if TRendererMain.R_PointOnSide(TRendererMain.viewx, TRendererMain.viewy, LBsp) then
      LSide := 1
    else
      LSide := 0;
{$ENDIF}
    // Recursively divide front space.
{$IFDEF HEXEN}
    R_RenderBSPNode(LBsp.children[1]);
{$ELSE}
    R_RenderBSPNode(LBsp.children[LSide]);
{$ENDIF}

    // Possibly divide back space.
{$IFDEF HEXEN}
    if TRendererBspLocal.R_CheckBBox(Pfixed_tArray(@(LBsp.bbox)), 0) then
      R_RenderBSPNode(LBsp.children[0]);
  end
  else
  begin
    // Recursively divide front space.
    R_RenderBSPNode(LBsp.children[0]);
{$ENDIF}

{$IFDEF HEXEN}
    // Possibly divide back space.
    if TRendererBspLocal.R_CheckBBox(Pfixed_tArray(@(LBsp.bbox)), 1) then
      R_RenderBSPNode(LBsp.children[1]);
  end
{$ELSE}
    LSide := LSide xor 1;
    if not TRendererBspLocal.R_CheckBBox(Pfixed_tArray(@LBsp.bbox), LSide) then
      exit;

    ABspnum := LBsp.children[LSide];
  end;
  if ABspnum = -1 then
    TRendererBspLocal.R_Subsector(0)
  else
    TRendererBspLocal.R_Subsector(ABspnum and not NF_SUBSECTOR_V5);
{$ENDIF}
end;

end.
