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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_scroll;

{$I Doom32.inc}

interface

uses
  d_think,
  m_fixed;

type
// killough 3/7/98: Add generalized scroll effects

  scrolltype_e = (
    sc_side,
    sc_floor,
    sc_ceiling,
    sc_carry,
    sc_carry_ceiling  // killough 4/11/98: carry objects hanging on ceilings
  );

  // stile-ok: S06 historic record name of the engine
  scroll_t = record
    thinker: thinker_t;   // Thinker structure for scrolling
    dx, dy: fixed_t;      // (dx,dy) scroll speeds
    affectee: integer;    // Number of affected sidedef, sector, tag, or whatever
    control: integer;     // Control sector (-1 if none) used to control scrolling
    last_height: fixed_t; // Last known height of control sector
    vdx, vdy: fixed_t;    // Accumulated velocity if accelerative
    accel: integer;       // Whether it's accelerative
    _type: scrolltype_e;  // Type of scroll effect
  end;
  Pscroll_t = ^scroll_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TScrollRoutines = class sealed
  public
    /// <summary>Spawns the scrollers of the special lines of the level</summary>
    class procedure P_SpawnScrollers; static;
    /// <summary>The tic of a scroller thinker</summary>
    class procedure T_Scroll(AScroller: Pscroll_t); static;
  end;

implementation

uses
  d_delphi,
  i_system,
  p_mobj_h,
  p_setup,
  DelphiDoom.Engine.World.SectorSearch,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_tick,
  r_defs,
  z_zone,
  DelphiDoom.Thinkers.Scroll.Step,
  DelphiDoom.Thinkers.Scroll.Spawner;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the names of the old free routines (issue #266): a
  ///   class of the implementation, so the uses of the interface and the order of initialization stay as they were
  /// </summary>
  TScrollRoutinesLocal = class sealed
  public
    /// <summary>Adds a scroller thinker</summary>
    class procedure P_AddScroller(A_type: scrolltype_e; ADx, ADy: fixed_t; AControl: integer;
      AAffectee: integer; AAccel: integer); static;
    /// <summary>Adds a scroller that moves a wall with the speed of a control line</summary>
    class procedure P_AddWallScroller(ADx, ADy: fixed_t; AL: Pline_t;
      AControl: integer; AAccel: integer); static;
  end;

//==============================================================================
// T_Scroll
//
// killough 2/28/98:
//
// This function, with the help of r_plane.c and r_bsp.c, supports generalized
// scrolling floors and walls, with optional mobj-carrying properties, e.g.
// conveyor belts, rivers, etc. A linedef with a special type affects all
// tagged sectors the same way, by creating scrolling and/or object-carrying
// properties. Multiple linedefs may be used on the same sector and are
// cumulative, although the special of scrolling a floor and carrying
// things on it, requires only one linedef. The linedef's direction determines
// the scrolling direction, and the linedef's length determines the scrolling
// speed. This was designed so that an edge around the sector could be used to
// control the direction of the sector's scrolling, which is usually what is
// desired.
//
// Process the active scrollers.
//
// This is the main scrolling code
// killough 3/7/98
//
//==============================================================================
class procedure TScrollRoutines.T_Scroll(AScroller: Pscroll_t);
var
  LDx, LDy: fixed_t;
  LHeight: fixed_t;
  LSide: Pside_t;
  LSec: Psector_t;
  LWaterheight: fixed_t;
  LThing: Pmobj_t;
  LNode: Pmsecnode_t;
begin
  LDx := AScroller.dx;
  LDy := AScroller.dy;

  // compute scroll amounts based on a sector's height changes
  if AScroller.control <> -1 then
    LHeight := TSetupBaseRoutines.sectors[AScroller.control].floorheight + TSetupBaseRoutines.sectors[AScroller.control].ceilingheight
  else
    LHeight := 0;

  // the amounts of this tic (control sector, killough 3/14/98: acceleration)
  // are TScrollStep (IdTech1\Thinkers); no-op if both (x,y) offsets
  if not TScrollStep.Advance(LDx, LDy, AScroller.control <> -1, LHeight, AScroller.last_height,
    AScroller.accel <> 0, AScroller.vdx, AScroller.vdy) then
    exit;

  case AScroller._type of
    sc_side:                   // killough 3/7/98: Scroll wall texture
      begin
        LSide := @TSetupBaseRoutines.sides[AScroller.affectee];
        LSide.textureoffset := LSide.textureoffset + LDx;
        LSide.rowoffset := LSide.rowoffset + LDy;
      end;

    sc_floor:                  // killough 3/7/98: Scroll floor texture
      begin
        LSec := @TSetupBaseRoutines.sectors[AScroller.affectee];
        LSec.floor_xoffs := LSec.floor_xoffs + LDx;
        LSec.floor_yoffs := LSec.floor_yoffs + LDy;
      end;

    sc_ceiling:               // killough 3/7/98: Scroll ceiling texture
      begin
        LSec := @TSetupBaseRoutines.sectors[AScroller.affectee];
        LSec.ceiling_xoffs := LSec.ceiling_xoffs + LDx;
        LSec.ceiling_yoffs := LSec.ceiling_yoffs + LDy;
      end;

    sc_carry:
      begin
        // killough 3/7/98: Carry things on floor
        // killough 3/20/98: use new sector list which reflects true members
        // killough 3/27/98: fix carrier bug
        // killough 4/4/98: Underwater, carry things even w/o gravity

        LSec := @TSetupBaseRoutines.sectors[AScroller.affectee];
        LHeight := LSec.floorheight;
        if LSec.heightsec > -1 then
          LWaterheight := TScrollStep.WaterHeight(true, TSetupBaseRoutines.sectors[LSec.heightsec].floorheight, LHeight)
        else
          LWaterheight := TScrollStep.WaterHeight(false, 0, LHeight);

        LNode := LSec.touching_thinglist;
        while Assigned(LNode) do
        begin
          LThing := LNode.m_thing;
          if TScrollStep.Carries(LThing.flags and MF_NOCLIP <> 0,
            LThing.flags and MF_NOGRAVITY <> 0, LThing.z, LHeight, LWaterheight) then
          begin
            // Move objects only if on floor or underwater,
            // non-floating, and clipped.
            LThing.momx := LThing.momx + LDx;
            LThing.momy := LThing.momy + LDy;
          end;
          LNode := LNode.m_snext;
        end;

      end;
  end;
end;

//==============================================================================
//
// P_AddScroller
//
// Add a generalized scroller to the thinker list.
//
// type: the enumerated type of scrolling: floor, ceiling, floor carrier,
//   wall, floor carrier & scroller
//
// (dx,dy): the direction and speed of the scrolling or its acceleration
//
// control: the sector whose heights control this scroller's effect
//   remotely, or -1 if no control sector
//
// affectee: the index of the affected object (sector or sidedef)
//
// accel: non-zero if this is an accelerative effect
//
//==============================================================================
class procedure TScrollRoutinesLocal.P_AddScroller(A_type: scrolltype_e; ADx, ADy: fixed_t; AControl: integer;
  AAffectee: integer; AAccel: integer);
var
  LS: Pscroll_t;
begin
  LS := TZoneRoutines.Z_Malloc(SizeOf(scroll_t), PU_LEVSPEC, nil);
  LS.thinker._function.acp1 := @TScrollRoutines.T_Scroll;
  LS._type := A_type;
  LS.dx := ADx;
  LS.dy := ADy;
  LS.accel := AAccel;
  LS.vdx := 0;
  LS.vdy := 0;
  LS.control := AControl;
  if AControl <> -1 then
    LS.last_height := TSetupBaseRoutines.sectors[AControl].floorheight + TSetupBaseRoutines.sectors[AControl].ceilingheight;
  LS.affectee := AAffectee;
  TTickRoutines.P_AddThinker(@LS.thinker);
end;

//==============================================================================
// P_AddWallScroller
//
// Adds wall scroller. Scroll amount is rotated with respect to wall's
// linedef first, so that scrolling towards the wall in a perpendicular
// direction is translated into vertical motion, while scrolling along
// the wall in a parallel direction is translated into horizontal motion.
//
// killough 5/25/98: cleaned up arithmetic to avoid drift due to roundoff
//
//==============================================================================
class procedure TScrollRoutinesLocal.P_AddWallScroller(ADx, ADy: fixed_t; AL: Pline_t;
  AControl: integer; AAccel: integer);
var
  LX, LY: fixed_t;
begin
  TScrollSpawner.WallVector(ADx, ADy, AL.dx, AL.dy, LX, LY);
  P_AddScroller(sc_side, LX, LY, AControl, AL.sidenum[0], AAccel);
end;

//==============================================================================
// P_SpawnScrollers
//
// Initialize the scrollers
//
//==============================================================================
class procedure TScrollRoutines.P_SpawnScrollers;
var
  LI: integer;
  LL: Pline_t;
  LDx, LDy: fixed_t;
  LControl: integer;
  LAccel: integer;
  LSpecial: integer;
  LS: integer;
  LKind: TScrollControl;
begin
  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    LL := @TSetupBaseRoutines.lines[LI];
    LDx := TScrollSpawner.LineSpeed(LL.dx);  // direction and speed of scrolling
    LDy := TScrollSpawner.LineSpeed(LL.dy);
    LSpecial := LL.special;

    // killough 3/7/98: Types 245-249 are same as 250-254 except that the
    // first side's sector's heights cause scrolling when they change, and
    // this linedef controls the direction and speed of the scrolling. The
    // most complicated linedef since donuts, but powerful :)
    //
    // killough 3/15/98: Add acceleration. Types 214-218 are the same but
    // are accelerative.

    LSpecial := TScrollSpawner.Decode(LSpecial, LKind);
    if LKind = TScrollControl.Accelerative then // accelerative scrollers
      LAccel := 1
    else
      LAccel := 0;     // no acceleration
    if LKind <> TScrollControl.None then // displacement scrollers
      LControl := TDelphiRoutines.pDiff(TSetupBaseRoutines.sides[LL.sidenum[0]].sector, TSetupBaseRoutines.sectors, SizeOf(sector_t))
    else
      LControl := -1;  // no control sector

    case LSpecial of

      250:   // scroll effect ceiling
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(LL, LS) >= 0 do
            TScrollRoutinesLocal.P_AddScroller(sc_ceiling, -LDx, LDy, LControl, LS, LAccel);
        end;

      251:   // scroll effect floor
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(LL, LS) >= 0 do
            TScrollRoutinesLocal.P_AddScroller(sc_floor, -LDx, LDy, LControl, LS, LAccel);
        end;

      252: // carry objects on floor
        begin
          LDx := TScrollSpawner.CarrySpeed(LDx);
          LDy := TScrollSpawner.CarrySpeed(LDy);
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(LL, LS) >= 0 do
            TScrollRoutinesLocal.P_AddScroller(sc_carry, LDx, LDy, LControl, LS, LAccel);
        end;

      253:   // scroll and carry objects on floor
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(LL, LS) >= 0 do
            TScrollRoutinesLocal.P_AddScroller(sc_floor, -LDx, LDy, LControl, LS, LAccel);
          LDx := TScrollSpawner.CarrySpeed(LDx);
          LDy := TScrollSpawner.CarrySpeed(LDy);
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(LL, LS) >= 0 do
            TScrollRoutinesLocal.P_AddScroller(sc_carry, LDx, LDy, LControl, LS, LAccel);
        end;

          // killough 3/1/98: scroll wall according to linedef
          // (same direction and speed as scrolling floors)
      254:
        begin
          LS := -1;
          while TSectorSearchRoutines.P_FindLineFromLineTag2(LL, LS) >= 0 do
            if LS <> LI then
              TScrollRoutinesLocal.P_AddWallScroller(LDx, LDy, @TSetupBaseRoutines.lines[LS], LControl, LAccel);
        end;

      255:    // killough 3/2/98: scroll according to sidedef offsets
        begin
          LS := TSetupBaseRoutines.lines[LI].sidenum[0];
          TScrollRoutinesLocal.P_AddScroller(sc_side, -TSetupBaseRoutines.sides[LS].textureoffset,
                        TSetupBaseRoutines.sides[LS].rowoffset, -1, LS, LAccel);
        end;

     1024, // special 255 with tag control
     1025,
     1026:
        begin
          if LL.tag = 0 then
            I_Warning('P_SpawnScrollers(): Line %d with special %d is missing a tag!'#13#10, [LI, LSpecial])
          else
          begin
            LS := TSetupBaseRoutines.lines[LI].sidenum[0];
            if LSpecial > 1024 then
              LControl := TSetupBaseRoutines.sides[LS].sector.iSectorID;

            if LSpecial = 1026 then
              LAccel := 1;

            LDx := -TSetupBaseRoutines.sides[LS].textureoffset div 8;
            LDy := TSetupBaseRoutines.sides[LS].rowoffset div 8;

            LS := -1;
            while TSectorSearchRoutines.P_FindLineFromLineTag2(LL, LS) >= 0 do
              if LS <> LI then
                TScrollRoutinesLocal.P_AddScroller(sc_side, LDx, LDy, LControl, TSetupBaseRoutines.lines[LS].sidenum[0], LAccel);
          end;
        end;
    end;

  end;

end;

end.
