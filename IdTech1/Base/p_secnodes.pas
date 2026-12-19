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
//  The lists of the sectors a thing touches (Boom), moved out of p_map:
//  only the games whose sectors have touching_thinglist (Doom, Strife) use it.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_secnodes;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TSecnodeRoutines = class sealed
  public
    class var
      sector_list: Pmsecnode_t;
  strict private
    /// <summary>Adds a sector node to the lists of a sector and of a thing</summary>
    class function P_AddSecnode(ASector: Psector_t; AThing: Pmobj_t; ANextnode: Pmsecnode_t): Pmsecnode_t; static;
    /// <summary>Blockmap iterator: adds the sectors of a line that the thing touches</summary>
    class function PIT_GetSectors(ALd: Pline_t): boolean; static;
  public
    // Boom compatibility
    /// <summary>Rebuilds the list of the sectors touched by a thing</summary>
    class procedure P_CreateSecNodeList(AThing: Pmobj_t; AX, AY: fixed_t); static;
    /// <summary>Removes a sector node and returns the next one of the thing</summary>
    class function P_DelSecnode(ANode: Pmsecnode_t): Pmsecnode_t; static;
    // The part of P_DoChangeSector that walks the things touching the sector
    /// <summary>Applies a sector movement to the things touching the sector</summary>
    class procedure P_ChangeSectorNodes(ASector: Psector_t); static;
  end;

implementation

// p_map and the rules of the game last: this code was part of p_map
uses
  d_delphi,
  DelphiDoom.MathCore.Types,
  doomdef,
  p_local,
  p_maputl,
  p_setup,
  r_main,
  z_zone,
  DelphiDoom.Engine.World.MapRules,
  p_map;

// phares 3/16/98
//
// P_AddSecnode() searches the current list to see if this sector is
// already there. If not, it adds a sector node at the head of the list of
// sectors this object appears in. This is called when creating a list of
// nodes that will get linked in later. Returns a pointer to the new node.
//
//==============================================================================
class function TSecnodeRoutines.P_AddSecnode(ASector: Psector_t; AThing: Pmobj_t; ANextnode: Pmsecnode_t): Pmsecnode_t;
var
  LNode: Pmsecnode_t;
begin
  LNode := ANextnode;
  while Assigned(LNode) do
  begin
    if LNode.m_sector = ASector then // Already have a node for this sector?
    begin
      LNode.m_thing := AThing; // Yes. Setting m_thing says 'keep it'.
      result := ANextnode;
      exit;
    end;
    // JVAL: 20200105 - Prevent infinite loop
    if LNode.m_tnext = ANextnode then
      LNode.m_tnext := nil;
    LNode := LNode.m_tnext;
  end;

  // Couldn't find an existing node for this sector. Add one at the head
  // of the list.

  LNode := TZoneRoutines.Z_Malloc(SizeOf(msecnode_t), PU_LEVEL, nil);

  // killough 4/4/98, 4/7/98: mark new nodes unvisited.
  LNode.visited := false;

  LNode.m_sector := ASector;       // sector
  LNode.m_thing := AThing;    // mobj
  LNode.m_tprev := nil;      // prev node on Thing thread
  LNode.m_tnext := ANextnode; // next node on Thing thread
  if Assigned(ANextnode) then
    ANextnode.m_tprev := LNode; // set back link on Thing

  // Add new node at head of sector thread starting at s.touching_thinglist

  LNode.m_sprev := nil;    // prev node on sector thread
  LNode.m_snext := ASector.touching_thinglist; // next node on sector thread
  if Assigned(ASector.touching_thinglist) then
    LNode.m_snext.m_sprev := LNode;
  ASector.touching_thinglist := LNode;
  result := LNode;
end;

// P_DelSecnode() deletes a sector node from the list of
// sectors this object appears in. Returns a pointer to the next node
// on the linked list, or nil.
//
//==============================================================================
class function TSecnodeRoutines.P_DelSecnode(ANode: Pmsecnode_t): Pmsecnode_t;
var
  LTp: Pmsecnode_t;  // prev node on thing thread
  LTn: Pmsecnode_t;  // next node on thing thread
  LSp: Pmsecnode_t;  // prev node on sector thread
  LSn: Pmsecnode_t;  // next node on sector thread
begin
  if Assigned(ANode) then
  begin

    // Unlink from the Thing thread. The Thing thread begins at
    // sector_list and not from mobj_t.touching_sectorlist.

    LTp := ANode.m_tprev;
    LTn := ANode.m_tnext;
    if Assigned(LTp) then
      LTp.m_tnext := LTn;
    if Assigned(LTn) then
      LTn.m_tprev := LTp;

    // Unlink from the sector thread. This thread begins at
    // sector_t.touching_thinglist.

    LSp := ANode.m_sprev;
    LSn := ANode.m_snext;
    if Assigned(LSp) then
      LSp.m_snext := LSn
    else
      ANode.m_sector.touching_thinglist := LSn;
    if Assigned(LSn) then
      LSn.m_sprev := LSp;

    TZoneRoutines.Z_Free(ANode);
    result := LTn;
  end
  else
    result := nil;
end;  // phares 3/13/98

// phares 3/14/98
//
// PIT_GetSectors
// Locates all the sectors the object is in by looking at the lines that
// cross through it. You have already decided that the object is allowed
// at this location, so don't bother with checking impassable or
// blocking lines.
//
//==============================================================================
class function TSecnodeRoutines.PIT_GetSectors(ALd: Pline_t): boolean;
begin
  if (TMapCheck.BBox[BOX_RIGHT] <= ALd.bbox[BOX_LEFT]) or
     (TMapCheck.BBox[BOX_LEFT] >= ALd.bbox[BOX_RIGHT]) or
     (TMapCheck.BBox[BOX_TOP] <= ALd.bbox[BOX_BOTTOM]) or
     (TMapCheck.BBox[BOX_BOTTOM] >= ALd.bbox[BOX_TOP]) then
  begin
    result := true;
    exit;
  end;

  if TMapUtilRoutines.P_BoxOnLineSide(@TMapCheck.BBox, ALd) <> -1 then
  begin
    result := true;
    exit;
  end;

  // This line crosses through the object.

  // Collect the sector(s) from the line and add to the
  // sector_list you're examining. If the Thing ends up being
  // allowed to move to this position, then the sector_list
  // will be attached to the Thing's mobj_t at touching_sectorlist.

  TSecnodeRoutines.sector_list := P_AddSecnode(ALd.frontsector, TMapCheck.Thing, TSecnodeRoutines.sector_list);

  // Don't assume all lines are 2-sided, since some Things
  // like MT_TFOG are allowed regardless of whether their radius takes
  // them beyond an impassable linedef.

  // killough 3/27/98, 4/4/98:
  // Use sidedefs instead of 2s flag to determine two-sidedness.

  if Assigned(ALd.backsector) then
    if ALd.backsector <> ALd.frontsector then
      TSecnodeRoutines.sector_list := P_AddSecnode(ALd.backsector, TMapCheck.Thing, TSecnodeRoutines.sector_list);

  result := true;
end;

// phares 3/14/98
//
// P_CreateSecNodeList alters/creates the sector_list that shows what sectors
// the object resides in.
//
//==============================================================================
class procedure TSecnodeRoutines.P_CreateSecNodeList(AThing: Pmobj_t; AX, AY: fixed_t);
var
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;
  LBx: integer;
  LBy: integer;
  LNode: Pmsecnode_t;
  LR: fixed_t;
begin
  // First, clear out the existing m_thing fields. As each node is
  // added or verified as needed, m_thing will be set properly. When
  // finished, delete all nodes where m_thing is still nil. These
  // represent the sectors the Thing has vacated.

  LNode := TSecnodeRoutines.sector_list;
  while Assigned(LNode) do
  begin
    LNode.m_thing := nil;
    LNode := LNode.m_tnext;
  end;

  TMapCheck.Thing := AThing;
  TMapCheck.Flags := AThing.flags;

  TMapCheck.X := AX;
  TMapCheck.Y := AY;

  LR := TMapCheck.Thing.radius;
  TMapCheck.BBox[BOX_TOP] := AY + LR;
  TMapCheck.BBox[BOX_BOTTOM] := AY - LR;
  TMapCheck.BBox[BOX_RIGHT] := AX + LR;
  TMapCheck.BBox[BOX_LEFT] := AX - LR;

  inc(TRendererMain.validcount); // used to make sure we only process a line once

  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapCheck.BBox[BOX_LEFT]) - int64(TSetupBaseRoutines.bmaporgx));
    LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapCheck.BBox[BOX_RIGHT]) - int64(TSetupBaseRoutines.bmaporgx));
    LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapCheck.BBox[BOX_BOTTOM]) - int64(TSetupBaseRoutines.bmaporgy));
    LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapCheck.BBox[BOX_TOP]) - int64(TSetupBaseRoutines.bmaporgy));
  end
  else
  begin
    LXl := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_LEFT] - TSetupBaseRoutines.bmaporgx);
    LXh := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_RIGHT] - TSetupBaseRoutines.bmaporgx);
    LYl := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_BOTTOM] - TSetupBaseRoutines.bmaporgy);
    LYh := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_TOP] - TSetupBaseRoutines.bmaporgy);
  end;

  for LBx := LXl to LXh do
    for LBy := LYl to LYh do
      TMapUtilRoutines.P_BlockLinesIterator(LBx, LBy, TSecnodeRoutines.PIT_GetSectors);

  // Add the sector of the (x,y) point to sector_list.

  TSecnodeRoutines.sector_list := TSecnodeRoutines.P_AddSecnode(Psubsector_t(AThing.subsector).sector, AThing, TSecnodeRoutines.sector_list);

  // Now delete any nodes that won't be used. These are the ones where
  // m_thing is still nil.

  LNode := TSecnodeRoutines.sector_list;
  while Assigned(LNode) do
  begin
    if not Assigned(LNode.m_thing) then
    begin
      if LNode = TSecnodeRoutines.sector_list then
        TSecnodeRoutines.sector_list := LNode.m_tnext;
      LNode := P_DelSecnode(LNode);
    end
    else
      LNode := LNode.m_tnext;
  end;

end;

//==============================================================================
//
// P_ChangeSectorNodes
//
//==============================================================================
class procedure TSecnodeRoutines.P_ChangeSectorNodes(ASector: Psector_t);
var
  LN: Pmsecnode_t;
begin
  // killough 4/4/98: scan list front-to-back until empty or exhausted,
  // restarting from beginning after each thing is processed. Avoids
  // crashes, and is sure to examine all things in the sector, and only
  // the things which are in the sector, until a steady-state is reached.
  // Things can arbitrarily be inserted and removed and it won't mess up.
  //
  // killough 4/7/98: simplified to avoid using complicated counter

  // Mark all things invalid

  LN := ASector.touching_thinglist;
  while Assigned(LN) do
  begin
    LN.visited := false;
    LN := LN.m_snext;
  end;

  repeat
    LN := ASector.touching_thinglist;
    while Assigned(LN) do
    begin
      if not LN.visited then
      begin
        LN.visited := true;  // mark thing as processed
        if LN.m_thing.flags and MF_NOBLOCKMAP = 0 then//jff 4/7/98 don't do these
          TMapBaseRoutines.PIT_ChangeSector(LN.m_thing);    // process it
        break;
      end;
      LN := LN.m_snext;
    end;
  until not Assigned(LN);
end;

end.
