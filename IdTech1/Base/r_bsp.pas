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
    class procedure R_RenderBSPNode(bspnum: integer); static;
{$ELSEIF DEFINED(HEXEN)}
    /// <summary>
    ///   Hexen version: same traversal as the other games (near child first, far child only if its bounding box
    ///   passes R_CheckBBox, leaves drawn by R_Subsector, root number -1 meaning subsector 0), written with both
    ///   children as explicit recursive calls and a constant argument.
    /// </summary>
    class procedure R_RenderBSPNode(const bspnum: integer); static;
{$ELSE}
    /// <summary>
    ///   Doom and Strife version: renders all subsectors under node bspnum in front to back order from the view
    ///   point; the side of the view point decides which child is drawn first and the far child is followed only if
    ///   its bounding box is visible. Call it with the BSP root number; leaves go to R_Subsector.
    /// </summary>
    class procedure R_RenderBSPNode(bspnum: integer); static;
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
    class function R_CheckClip(seg: Pseg_t): boolean; static;
{$ELSE}
    class function R_CheckClip(seg: Pseg_t; frontsector, backsector: Psector_t): boolean; static;
{$ENDIF}
{$ELSE}
    class function R_DoorClosed: boolean; static;
    class procedure R_RecalcLineIgnorePassFlag(const l: Pline_t; const bsec, fsec: Psector_t); static;
{$ENDIF}
    class procedure R_AddLine(line: Pseg_t); static;
    class function R_CheckBBox(bspcoordA: Pfixed_tArray; const side: integer): boolean; static;
{$IFDEF DOOM}
    class function R_SectorFloorFlat(const sec: Psector_t): integer; static;
    class function R_SectorCeilingFlat(const sec: Psector_t): integer; static;
{$ENDIF}
    class procedure R_Subsector(const num: integer); static;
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
class function TRendererBspLocal.R_CheckClip(seg: Pseg_t): boolean;
var
  frontsector, backsector: Psector_t;
{$ELSE}
class function TRendererBspLocal.R_CheckClip(seg: Pseg_t; frontsector, backsector: Psector_t): boolean;
{$ENDIF}
begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  backsector := seg.backsector;
  frontsector := seg.frontsector;
{$ELSE}
  backsector := TRendererBsp.R_FakeFlat(backsector, @tempsec_back, nil, nil, true);
  frontsector := TRendererBsp.R_FakeFlat(frontsector, @tempsec_front, nil, nil, false);
{$ENDIF}

  // check for closed sectors!
  if backsector.ceilingheight <= frontsector.floorheight then
  begin
    if seg.sidedef.toptexture = NO_TEXTURE then
      result := false
    else if (backsector.ceilingpic = TRendererSky.skyflatnum) and (frontsector.ceilingpic = TRendererSky.skyflatnum) then
      result := false
    else
      result := true;
    exit;
  end;

  if frontsector.ceilingheight <= backsector.floorheight then
  begin
    if seg.sidedef.bottomtexture = NO_TEXTURE then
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
      if seg.sidedef.toptexture = NO_TEXTURE then
      begin
        result := false;
        exit;
      end;
    end;
    if backsector.floorheight > frontsector.floorheight then
    begin
      if seg.sidedef.bottomtexture = NO_TEXTURE then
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
class procedure TRendererBspLocal.R_RecalcLineIgnorePassFlag(const l: Pline_t; const bsec, fsec: Psector_t);
begin
  l.rendervalidcount := TTickState.LevelTime;
  if (bsec.ceilingpic = fsec.ceilingpic) and
     (bsec.floorpic = fsec.floorpic) and
     (bsec.lightlevel = fsec.lightlevel) and
     (bsec.floorangle = fsec.floorangle) and
     (bsec.flooranglex = fsec.flooranglex) and
     (bsec.floorangley = fsec.floorangley) and
     (bsec.ceilingangle = fsec.ceilingangle) and
     (bsec.ceilinganglex = fsec.ceilinganglex) and
     (bsec.ceilingangley = fsec.ceilingangley) and
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
     // killough 3/7/98: Take flats offsets into account
     (bsec.floor_xoffs = fsec.floor_xoffs) and
     (bsec.floor_yoffs = fsec.floor_yoffs) and
     (bsec.ceiling_xoffs = fsec.ceiling_xoffs) and
     (bsec.ceiling_yoffs = fsec.ceiling_yoffs) and
      // killough 4/16/98: consider altered lighting
     (bsec.floorlightsec = fsec.floorlightsec) and
     (bsec.ceilinglightsec = fsec.ceilinglightsec) and
{$ENDIF}
     (bsec.midsec = fsec.midsec) then // JVAL: 3d Floors
  begin
    l.renderflags := l.renderflags or LRF_IGNOREPASS;
    exit;
  end;
  l.renderflags := l.renderflags and not LRF_IGNOREPASS;
end;
{$ENDIF}

//==============================================================================
//
// R_AddLine
// Clips the given segment
// and adds any visible pieces to the line list.
//
//==============================================================================
class procedure TRendererBspLocal.R_AddLine(line: Pseg_t);
var
{$IFNDEF OPENGL}
  x1: integer;
  x2: integer;
  tspan: angle_t;
  clipangle2: angle_t;
  sd: Pside_t;
  ln: Pline_t;
{$ENDIF}
  angle1: angle_t;
  angle2: angle_t;
  span: angle_t;
begin
  TRendererBsp.curline := line;

  // OPTIMIZE: quickly reject orthogonal back sides.
{$IFDEF OPENGL}
  angle1 := TRendererMain.R_PointToAngle(line.v1.x, line.v1.y);
  angle2 := TRendererMain.R_PointToAngle(line.v2.x, line.v2.y);
{$ELSE}
  angle1 := TRendererMain.R_PointToAngleEx(line.v1.x, line.v1.y);
  angle2 := TRendererMain.R_PointToAngleEx(line.v2.x, line.v2.y);
{$ENDIF}

  // Clip to view edges.
  // OPTIMIZE: make constant out of 2*clipangle (FIELDOFVIEW).
  span := angle1 - angle2;

  // Back side? I.e. backface culling?
  if span >= ANG180 then
    exit;

{$IFDEF OPENGL}
  if not TGlClipperRoutines.gld_clipper_SafeCheckRange(angle2, angle1) then
    exit;

  if not Assigned(line.backsector) then
    TGlClipperRoutines.gld_clipper_SafeAddClipRange(angle2, angle1)
  else
  begin
    if line.frontsector = line.backsector then
      if TRendererData.texturetranslation[line.sidedef.midtexture] = NO_TEXTURE then
        exit; //e6y: nothing to do here!
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    if R_CheckClip(line) then
{$ELSE}
    if R_CheckClip(line, line.frontsector, line.backsector) then
{$ENDIF}
      TGlClipperRoutines.gld_clipper_SafeAddClipRange(angle2, angle1);
  end;

{$IFDEF HEXEN}
  TGlRenderRoutines.gld_AddWall(line, false, nil); // JVAL OPENGL
{$ELSE}
  TGlRenderRoutines.gld_AddWall(line); // JVAL OPENGL
{$ENDIF}
{$ELSE}

  // Global angle needed by segcalc.
  TRendererSegs.rw_angle1 := angle1;
  angle1 := angle1 - TRendererMain.viewangle;
  angle2 := angle2 - TRendererMain.viewangle;

  tspan := angle1 + TRendererMain.clipangle;
  clipangle2 := 2 * TRendererMain.clipangle;
  if tspan > clipangle2 then
  begin
    tspan := tspan - clipangle2;

    // Totally off the left edge?
    if tspan >= span then
      exit;

    angle1 := TRendererMain.clipangle;
  end;

  tspan := TRendererMain.clipangle - angle2;
  if tspan > clipangle2 then
  begin
    tspan := tspan - clipangle2;

    // Totally off the left edge?
    if tspan >= span then
      exit;

    angle2 := -TRendererMain.clipangle;
  end;

  // The seg is in the view range,
  // but not necessarily visible.
{$IFDEF FPC}
  angle1 := TDelphiRoutines._SHRW(angle1 + ANG90, ANGLETOFINESHIFT);
  angle2 := TDelphiRoutines._SHRW(angle2 + ANG90, ANGLETOFINESHIFT);
{$ELSE}
  angle1 := (angle1 + ANG90) shr ANGLETOFINESHIFT;
  angle2 := (angle2 + ANG90) shr ANGLETOFINESHIFT;
{$ENDIF}
  x1 := TRendererMain.viewangletox[angle1];
  x2 := TRendererMain.viewangletox[angle2];

  // Does not cross a pixel?
  if x1 >= x2 then
    exit;

  sd := line.sidedef;
  line.specialoffsets :=
    (sd.toptextureoffset <> 0) or
    (sd.midtextureoffset <> 0) or
    (sd.bottomtextureoffset <> 0);

  TRendererBsp.backsector := line.backsector;

  // Single sided line?
  if not Assigned(TRendererBsp.backsector) then
  begin
    R_ClipSolidWallSegment(x1, x2 - 1);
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
    R_ClipPassWallSegment(x1, x2 - 1);
    exit;
  end;

  // Closed door.
  if (TRendererBsp.backsector.ceilingheight <= TRendererBsp.frontsector.floorheight) or
     (TRendererBsp.backsector.floorheight >= TRendererBsp.frontsector.ceilingheight) then
  begin
    R_ClipSolidWallSegment(x1, x2 - 1);
    exit;
  end;

  // This fixes the automap floor height bug -- killough 1/18/98:
  // killough 4/7/98: optimize: save result in doorclosed for use in r_segs.c
  TRendererBsp.doorclosed := R_DoorClosed;
  if TRendererBsp.doorclosed then
  begin
    R_ClipSolidWallSegment(x1, x2 - 1);
    exit;
  end;

  // Window.
  if (TRendererBsp.backsector.ceilingheight <> TRendererBsp.frontsector.ceilingheight) or
     (TRendererBsp.backsector.floorheight <> TRendererBsp.frontsector.floorheight) then
  begin
    R_ClipPassWallSegment(x1, x2 - 1);
    exit;
  end;

  // Reject empty lines used for triggers
  //  and special events.
  // Identical floor and ceiling on both sides,
  // identical light levels on both sides,
  // and no middle texture.
  if sd.midtexture = 0 then
  begin
    ln := line.linedef;
    if ln.rendervalidcount <> TTickState.LevelTime then
      R_RecalcLineIgnorePassFlag(ln, TRendererBsp.backsector, TRendererBsp.frontsector);
    if ln.renderflags and LRF_IGNOREPASS <> 0 then
      exit;
  end;

  R_ClipPassWallSegment(x1, x2 - 1);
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
class function TRendererBspLocal.R_CheckBBox(bspcoordA: Pfixed_tArray; const side: integer): boolean;
var
  bspcoord: Pfixed_tArray;
  boxx: integer;
  boxy: integer;
  boxpos: integer;
  x1: fixed_t;
  y1: fixed_t;
  x2: fixed_t;
  y2: fixed_t;
  angle1: angle_t;
  angle2: angle_t;
  pcoord: PIntegerArray;
{$IFNDEF OPENGL}
  span: angle_t;
  tspan: angle_t;
  clipangle2: angle_t;
  start: Pcliprange_t;
  sx1: integer;
  sx2: integer;
{$ENDIF}
begin
  if side = 0 then
    bspcoord := bspcoordA
  else
    bspcoord := @bspcoordA[4];

  // Find the corners of the box
  // that define the edges from current viewpoint.
  if TRendererMain.viewx <= bspcoord[BOX_LEFT] then
    boxx := 0
  else if TRendererMain.viewx < bspcoord[BOX_RIGHT] then
    boxx := 1
  else
    boxx := 2;

  if TRendererMain.viewy >= bspcoord[BOX_TOP] then
    boxy := 0
  else if TRendererMain.viewy > bspcoord[BOX_BOTTOM] then
    boxy := 1
  else
    boxy := 2;

  boxpos := boxy * 4 + boxx;
  if boxpos = 5 then
  begin
    result := true;
    exit;
  end;

  pcoord := @checkcoord[boxpos];
  x1 := bspcoord[pcoord[0]];
  y1 := bspcoord[pcoord[1]];
  x2 := bspcoord[pcoord[2]];
  y2 := bspcoord[pcoord[3]];

{$IFDEF OPENGL}
  angle1 := TRendererMain.R_PointToAngleEx(x1, y1);
  angle2 := TRendererMain.R_PointToAngleEx(x2, y2);
  result := TGlClipperRoutines.gld_clipper_SafeCheckRange(angle2, angle1);
  exit;
{$ELSE}
  // check clip list for an open space
  angle1 := TRendererMain.R_PointToAngleEx(x1, y1) - TRendererMain.viewangle;
  angle2 := TRendererMain.R_PointToAngleEx(x2, y2) - TRendererMain.viewangle;

  span := angle1 - angle2;

  // Sitting on a line?
  if span >= ANG180 then
  begin
    result := true;
    exit;
  end;

  tspan := angle1 + TRendererMain.clipangle;
  clipangle2 := 2 * TRendererMain.clipangle;
  if tspan > clipangle2 then
  begin
    tspan := tspan - clipangle2;

    // Totally off the left edge?
    if tspan >= span then
    begin
      result := false;
      exit;
    end;

    angle1 := TRendererMain.clipangle;
  end;

  tspan := TRendererMain.clipangle - angle2;
  if tspan > clipangle2 then
  begin
    tspan := tspan - clipangle2;

    // Totally off the left edge?
    if tspan >= span then
    begin
      result := false;
      exit;
    end;

    angle2 := -TRendererMain.clipangle;
  end;

  // Find the first clippost
  //  that touches the source post
  //  (adjacent pixels are touching).
{$IFDEF FPC}
  angle1 := TDelphiRoutines._SHRW(angle1 + ANG90, ANGLETOFINESHIFT);
  angle2 := TDelphiRoutines._SHRW(angle2 + ANG90, ANGLETOFINESHIFT);
{$ELSE}
  angle1 := (angle1 + ANG90) shr ANGLETOFINESHIFT;
  angle2 := (angle2 + ANG90) shr ANGLETOFINESHIFT;
{$ENDIF}

  sx1 := TRendererMain.viewangletox[angle1];
  sx2 := TRendererMain.viewangletox[angle2];

  // Does not cross a pixel.
  if sx1 = sx2 then
  begin
    result := false;
    exit;
  end;

  dec(sx2);

  start := @solidsegs[0];
  while start.last < sx2 do
    inc(start);

  if (sx1 >= start.first) and
     (sx2 <= start.last) then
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
class function TRendererBspLocal.R_SectorFloorFlat(const sec: Psector_t): integer;
begin
  result := sec.floorpic;
  if result = TRendererSky.skyflatnum then
    if sec.sky and PL_SKYFLAT <> 0 then
      result := sec.sky;
end;

//==============================================================================
//
// R_SectorCeilingFlat
//
//==============================================================================
class function TRendererBspLocal.R_SectorCeilingFlat(const sec: Psector_t): integer;
begin
  result := sec.ceilingpic;
  if result = TRendererSky.skyflatnum then
    if sec.sky and PL_SKYFLAT <> 0 then
      result := sec.sky;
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
class procedure TRendererBspLocal.R_Subsector(const num: integer);
var
  count: integer;
  line: Pseg_t;
  i_line: integer;
  sub: Psubsector_t;
  polyCount: integer;
  polySeg: PPseg_t;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  floorlightlevel: smallint;  // JVAL: 3d Floors
{$ELSE}
  floorlightlevel: smallint;     // killough 3/16/98: set floor lightlevel
  ceilinglightlevel: smallint;   // killough 4/11/98
{$ENDIF}
  floorrenderflags: Cardinal;
{$IFDEF OPENGL}
  i: integer;
  dummyfloorplane: visplane_t;
  dummyceilingplane: visplane_t;
  tmpline: Pline_t;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  tmpsec: Psector_t;
{$ENDIF}
{$ENDIF}
begin
  sub := @TSetupBaseRoutines.subsectors[num];

  TRendererBsp.frontsector := sub.sector;
  TRendererBsp.frontsector.rendervalidcount := TRendererMain.rendervalidcount;

  count := sub.numlines;
  i_line := sub.firstline;
  line := @TSetupBaseRoutines.segs[i_line];

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  floorlightlevel := TRendererBsp.frontsector.lightlevel;
{$ELSE}
  TRendererBsp.frontsector := TRendererBsp.R_FakeFlat(TRendererBsp.frontsector, @ftempsec,
    @floorlightlevel, @ceilinglightlevel, false);   // killough 4/11/98
{$ENDIF}
{$IFNDEF OPENGL}
  TRenderer3dFloors.R_3dVisplaneFromSubsector(sub, @floorlightlevel);
  TRendererSlopes.R_VisSlopesFromSubsector(sub);  // JVAL: Slopes
{$ENDIF}
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
{$IFDEF OPENGL}
  TRendererBsp.frontsector.floorlightlevel := floorlightlevel;
  TRendererBsp.frontsector.ceilinglightlevel := ceilinglightlevel;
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
      floorrenderflags := TRendererBsp.frontsector.renderflags and not SRF_FOG;
      if TSetupBaseRoutines.sectors[TRendererBsp.frontsector.midsec].renderflags and SRF_FOG <> 0 then
        floorrenderflags := floorrenderflags or SRF_FOG;
    end
    else
      floorrenderflags := TRendererBsp.frontsector.renderflags;

    if TRendererBsp.frontsector.renderflags and SRF_SLOPEFLOOR <> 0 then // JVAL: Slopes
      TRendererPlane.floorplane := TRendererPlane.R_FindPlane(TRendererBsp.frontsector.floorheight,
{$IF DEFINED(HERETIC)}
                                TRendererBsp.frontsector.floorpic,
                                floorlightlevel,  // JVAL: 3d Floors: Floor light level from mid sector
{$ELSEIF DEFINED(HEXEN)}
                                TRendererBsp.frontsector.floorpic,
                                floorlightlevel,  // JVAL: 3d Floors: Floor light level from mid sector
                                TRendererBsp.frontsector.special,
{$ELSEIF DEFINED(STRIFE)}
                                TRendererBsp.frontsector.floorpic,
                                floorlightlevel,
                                TRendererBsp.frontsector.floor_xoffs,
                                TRendererBsp.frontsector.floor_yoffs,
{$ELSE}
                                R_SectorFloorFlat(TRendererBsp.frontsector),
                                floorlightlevel,
                                TRendererBsp.frontsector.floor_xoffs,
                                TRendererBsp.frontsector.floor_yoffs,
{$ENDIF}
                                floorrenderflags and not (SRF_RIPPLE_CEILING or SRF_SLOPECEILING),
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
                                floorlightlevel,  // JVAL: 3d Floors: Floor light level from mid sector
{$ELSEIF DEFINED(HEXEN)}
                                TRendererBsp.frontsector.floorpic,
                                floorlightlevel,  // JVAL: 3d Floors: Floor light level from mid sector
                                TRendererBsp.frontsector.special,
{$ELSEIF DEFINED(STRIFE)}
                                TRendererBsp.frontsector.floorpic,
                                floorlightlevel,
                                TRendererBsp.frontsector.floor_xoffs,
                                TRendererBsp.frontsector.floor_yoffs,
{$ELSE}
                                R_SectorFloorFlat(TRendererBsp.frontsector),
                                floorlightlevel,
                                TRendererBsp.frontsector.floor_xoffs,
                                TRendererBsp.frontsector.floor_yoffs,
{$ENDIF}
                                floorrenderflags and not (SRF_RIPPLE_CEILING or SRF_SLOPECEILING),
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
                                  ceilinglightlevel,
                                  TRendererBsp.frontsector.ceiling_xoffs,
                                  TRendererBsp.frontsector.ceiling_yoffs,
{$ELSE}
                                  R_SectorCeilingFlat(TRendererBsp.frontsector),
                                  ceilinglightlevel,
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
                                  ceilinglightlevel,
                                  TRendererBsp.frontsector.ceiling_xoffs,
                                  TRendererBsp.frontsector.ceiling_yoffs,
{$ELSE}
                                  R_SectorCeilingFlat(TRendererBsp.frontsector),
                                  ceilinglightlevel,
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
  if (TRendererBsp.frontsector = sub.sector) and (TRendererBsp.frontsector.renderflags = 0) and
     (TRendererBsp.frontsector.floorangle = 0) and (TRendererBsp.frontsector.ceilingangle = 0) then
  begin
    dummyfloorplane.angle := 0;
    dummyfloorplane.anglex := 0;
    dummyfloorplane.angley := 0;
    // if the sector has bottomtextures, then the floorheight will be set to the
    // highest surounding floorheight
    if TRendererBsp.frontsector.no_bottomtextures or (not Assigned(TRendererPlane.floorplane)) then
    begin
      dummyfloorplane.picnum := TRendererBsp.frontsector.floorpic;

      i := TRendererBsp.frontsector.linecount;

{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
      //e6y: this gives a huge speedup on levels with sectors which have many lines
{$ENDIF}
      dummyfloorplane.renderflags := 0;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      dummyfloorplane.height := MININT;
      while i > 0 do
{$ELSE}
      if TRendererBsp.frontsector.floor_validcount = TRendererMain.validcount then
{$ENDIF}
      begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
        dec(i);
        tmpline := TRendererBsp.frontsector.lines[i];
        if Assigned(tmpline.backsector) then
          if tmpline.backsector <> TRendererBsp.frontsector then
            if tmpline.backsector.floorheight > dummyfloorplane.height then
            begin
              dummyfloorplane.height := tmpline.backsector.floorheight;
              dummyfloorplane.lightlevel := tmpline.backsector.lightlevel;
            end;
        if Assigned(tmpline.frontsector) then
          if tmpline.frontsector <> TRendererBsp.frontsector then
            if tmpline.frontsector.floorheight > dummyfloorplane.height then
            begin
              dummyfloorplane.height := tmpline.frontsector.floorheight;
              dummyfloorplane.lightlevel := tmpline.frontsector.lightlevel;
            end;
{$ELSE}
        dummyfloorplane.height := TRendererBsp.frontsector.highestfloor_height;
        dummyfloorplane.lightlevel := TRendererBsp.frontsector.highestfloor_lightlevel;
        dummyfloorplane.picnum := TRendererBsp.frontsector.highestfloor_picnum;
      end
      else
      begin
        TRendererBsp.frontsector.floor_validcount := TRendererMain.validcount;
        dummyfloorplane.height := MININT;
        while i > 0 do
        begin
          dec(i);
          tmpline := TRendererBsp.frontsector.lines[i];
          tmpsec := tmpline.backsector;
          if Assigned(tmpsec) then
            if tmpsec <> TRendererBsp.frontsector then
              if tmpsec.floorheight > dummyfloorplane.height then
              begin
                dummyfloorplane.height := tmpsec.floorheight;
                dummyfloorplane.lightlevel := tmpsec.lightlevel;
                dummyfloorplane.picnum := tmpsec.floorpic;
              end;
          tmpsec := tmpline.frontsector;
          if Assigned(tmpsec) then
            if tmpsec <> TRendererBsp.frontsector then
              if tmpsec.floorheight > dummyfloorplane.height then
              begin
                dummyfloorplane.height := tmpsec.floorheight;
                dummyfloorplane.lightlevel := tmpsec.lightlevel;
                dummyfloorplane.picnum := tmpsec.floorpic;
              end;
        end;
        //e6y
        TRendererBsp.frontsector.highestfloor_height := dummyfloorplane.height;
        TRendererBsp.frontsector.highestfloor_lightlevel := dummyfloorplane.lightlevel;
        TRendererBsp.frontsector.highestfloor_picnum := dummyfloorplane.picnum;
{$ENDIF}
      end;
      if dummyfloorplane.height <> MININT then
        TRendererPlane.floorplane := @dummyfloorplane;
    end;
    // the same for ceilings. they will be set to the lowest ceilingheight
    if TRendererBsp.frontsector.no_toptextures or (not Assigned(TRendererPlane.ceilingplane)) then
    begin
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
      dummyfloorplane.picnum := TRendererBsp.frontsector.ceilingpic;
{$ENDIF}
      i := TRendererBsp.frontsector.linecount;

      //e6y: this gives a huge speedup on levels with sectors which have many lines
      dummyceilingplane.angle := 0;
      dummyceilingplane.anglex := 0;
      dummyceilingplane.angley := 0;
      dummyceilingplane.renderflags := 0;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      dummyceilingplane.height := MAXINT;
      while i > 0 do
{$ELSE}
      if TRendererBsp.frontsector.ceil_validcount = TRendererMain.validcount then
{$ENDIF}
      begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
        dec(i);
        tmpline := TRendererBsp.frontsector.lines[i];
        if Assigned(tmpline.backsector) then
          if tmpline.backsector <> TRendererBsp.frontsector then
            if tmpline.backsector.ceilingheight < dummyceilingplane.height then
            begin
              dummyceilingplane.height := tmpline.backsector.ceilingheight;
              dummyceilingplane.lightlevel := tmpline.backsector.lightlevel;
            end;
        if Assigned(tmpline.frontsector) then
          if tmpline.frontsector <> TRendererBsp.frontsector then
            if tmpline.frontsector.ceilingheight < dummyceilingplane.height then
            begin
              dummyceilingplane.height := tmpline.frontsector.ceilingheight;
              dummyceilingplane.lightlevel := tmpline.frontsector.lightlevel;
            end;
{$ELSE}
        dummyceilingplane.height := TRendererBsp.frontsector.lowestceil_height;
        dummyceilingplane.lightlevel := TRendererBsp.frontsector.lowestceil_lightlevel;
        dummyceilingplane.picnum := TRendererBsp.frontsector.lowestceil_picnum;
      end
      else
      begin
        TRendererBsp.frontsector.ceil_validcount := TRendererMain.validcount;
        dummyceilingplane.height := MAXINT;
        while i > 0 do
        begin
          dec(i);
          tmpline := TRendererBsp.frontsector.lines[i];
          tmpsec := tmpline.backsector;
          if Assigned(tmpsec) then
            if tmpsec <> TRendererBsp.frontsector then
              if tmpsec.ceilingheight < dummyceilingplane.height then
              begin
                dummyceilingplane.height := tmpsec.ceilingheight;
                dummyceilingplane.lightlevel := tmpsec.lightlevel;
                dummyceilingplane.picnum := tmpsec.ceilingpic;
              end;
          tmpsec := tmpline.frontsector;
          if Assigned(tmpsec) then
            if tmpsec <> TRendererBsp.frontsector then
              if tmpsec.ceilingheight < dummyceilingplane.height then
              begin
                dummyceilingplane.height := tmpsec.ceilingheight;
                dummyceilingplane.lightlevel := tmpsec.lightlevel;
                dummyceilingplane.lightlevel := tmpsec.ceilingpic;
              end;
        end;
        //e6y
        TRendererBsp.frontsector.lowestceil_height := dummyceilingplane.height;
        TRendererBsp.frontsector.lowestceil_lightlevel := dummyceilingplane.lightlevel;
        TRendererBsp.frontsector.lowestceil_picnum := dummyceilingplane.picnum;
{$ENDIF}
      end;
      if dummyceilingplane.height <> MAXINT then
        TRendererPlane.ceilingplane := @dummyceilingplane;
    end;
  end;
{$ENDIF}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}

  TRendererThings.R_AddSprites(TRendererBsp.frontsector);

{$ELSE}
  TRendererThings.R_AddSprites(sub.sector); //jff 9/11/98 passing frontsector here was
                            //causing the underwater fireball medusa problem
                            //when R_FakeFlat substituted a fake sector
{$ENDIF}
  if Assigned(sub.poly) then
  begin // Render the polyobj in the subsector first
    polyCount := Ppolyobj_t(sub.poly).numsegs;
    polySeg := Ppolyobj_t(sub.poly).segs;
    while polyCount > 0 do
    begin
{$IFDEF OPENGL}
      if not polySeg^.miniseg then
        TGlRenderRoutines.gld_AddWall(polySeg^, true, TRendererBsp.frontsector);
{$ELSE}
      if not polySeg^.miniseg then
        R_AddLine(polySeg^);
{$ENDIF}
      inc(polySeg);
      dec(polyCount);
    end;
  end;

{$IFDEF OPENGL}
  if TGlDefsState.gl_add_all_lines then
  begin
    while count <> 0 do
    begin
      // JVAL 27/9/2009
      // If we have a one-sided linedef then we draw it regardless the clipping
      if not line.miniseg then
      begin
        if line.linedef.flags and ML_TWOSIDED = 0 then
{$IFDEF HEXEN}
          TGlRenderRoutines.gld_AddWall(line, false, nil)
{$ELSE}
          TGlRenderRoutines.gld_AddWall(line)
{$ENDIF}
        else
          R_AddLine(line);
      end;
      inc(line);
      dec(count);
    end;
  end
  else
  begin
    while count <> 0 do
    begin
      if not line.miniseg then
        R_AddLine(line);
      inc(line);
      dec(count);
    end;
  end;
{$IFDEF HEXEN}
  if Assigned(TRendererPlane.floorplane) then
    TRendererPlane.R_CalcPlaneOffsets(TRendererPlane.floorplane);
  if Assigned(TRendererPlane.ceilingplane) then
    TRendererPlane.R_CalcPlaneOffsets(TRendererPlane.ceilingplane);
{$ENDIF}
  TGlRenderRoutines.gld_AddPlane(num, TRendererPlane.floorplane, TRendererPlane.ceilingplane); // JVAL OPENGL
{$ELSE}
  while count <> 0 do
  begin
    if not line.miniseg then
      R_AddLine(line);
    inc(line);
    dec(count);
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
class procedure TRendererBsp.R_RenderBSPNode(const bspnum: integer);
{$ELSE}
class procedure TRendererBsp.R_RenderBSPNode(bspnum: integer);
{$ENDIF}
var
  bsp: Pnode_t;
{$IFNDEF HEXEN}
  side: integer;
{$ENDIF}
begin
{$IFDEF HEXEN}
  // Found a subsector?
  if bspnum and NF_SUBSECTOR_V5 <> 0 then
{$ELSE}
  while bspnum and NF_SUBSECTOR_V5 = 0 do  // Found a subsector?
{$ENDIF}
  begin
{$IFDEF HEXEN}
    if bspnum = -1 then
      TRendererBspLocal.R_Subsector(0)
    else
      TRendererBspLocal.R_Subsector(bspnum and not NF_SUBSECTOR_V5);
    exit;
  end;
{$ELSE}
    bsp := @TSetupBaseRoutines.nodes[bspnum];
{$ENDIF}

{$IFDEF HEXEN}
  bsp := @TSetupBaseRoutines.nodes[bspnum];

  // Decide which side the view point is on.

  if TRendererMain.R_PointOnSide(TRendererMain.viewx, TRendererMain.viewy, bsp) then
  begin
{$ELSE}
    // Decide which side the view point is on.
    if TRendererMain.R_PointOnSide(TRendererMain.viewx, TRendererMain.viewy, bsp) then
      side := 1
    else
      side := 0;
{$ENDIF}
    // Recursively divide front space.
{$IFDEF HEXEN}
    R_RenderBSPNode(bsp.children[1]);
{$ELSE}
    R_RenderBSPNode(bsp.children[side]);
{$ENDIF}

    // Possibly divide back space.
{$IFDEF HEXEN}
    if TRendererBspLocal.R_CheckBBox(Pfixed_tArray(@(bsp.bbox)), 0) then
      R_RenderBSPNode(bsp.children[0]);
  end
  else
  begin
    // Recursively divide front space.
    R_RenderBSPNode(bsp.children[0]);
{$ENDIF}

{$IFDEF HEXEN}
    // Possibly divide back space.
    if TRendererBspLocal.R_CheckBBox(Pfixed_tArray(@(bsp.bbox)), 1) then
      R_RenderBSPNode(bsp.children[1]);
  end
{$ELSE}
    side := side xor 1;
    if not TRendererBspLocal.R_CheckBBox(Pfixed_tArray(@bsp.bbox), side) then
      exit;

    bspnum := bsp.children[side];
  end;
  if bspnum = -1 then
    TRendererBspLocal.R_Subsector(0)
  else
    TRendererBspLocal.R_Subsector(bspnum and not NF_SUBSECTOR_V5);
{$ENDIF}
end;

end.
