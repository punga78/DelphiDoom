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
//  Friction and push/pull effects of the sector specials (BOOM, phares 3/12/98).
//
//  Same code in Doom and Strife (issue #185, step 2g): one copy in Base, compiled
//  by the projects of those two games only. The records friction_t and pusher_t are
//  in the unit p_spec_h of the folder of the game.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit DelphiDoom.Engine.World.FrictionPushers;

{$I Doom32.inc}

interface

uses
  p_mobj_h,
  p_spec_h;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TFrictionPusherRoutines = class sealed
  strict private
    /// <summary>Adds a friction thinker</summary>
    class procedure Add_Friction(AFriction: integer; AMovefactor: integer; AAffectee: integer); static;
    /// <summary>Blockmap iterator of the point pushers</summary>
    class function PIT_PushThing(AThing: Pmobj_t): boolean; static;
    /// <summary>Adds a pusher thinker</summary>
    class procedure Add_Pusher(A_type: pushertype_e; AX_mag, AY_mag: integer; ASource: Pmobj_t; AAffectee: integer); static;
  public
    /// <summary>The tic of a friction thinker</summary>
    class procedure T_Friction(AF: Pfriction_t); static;
    /// <summary>The tic of a wind, current or point push thinker</summary>
    class procedure T_Pusher(AP: Ppusher_t); static;
    /// <summary>Spawns the friction of the special lines of the level</summary>
    class procedure P_SpawnFriction; static;
    /// <summary>Spawns the pushers of the special lines of the level</summary>
    class procedure P_SpawnPushers; static;
    /// <summary>The push or pull thing of a sector</summary>
    class function P_GetPushThing(const ASnum: integer): Pmobj_t; static;
  end;

implementation

uses
  d_delphi,
  d_player,
  m_fixed,
  info_h,
  DelphiDoom.MathCore.Types,
  p_genlin,
  p_local,
  r_defs,
  r_main,
  p_setup,
  p_maputl,
  p_map,
  p_sight,
  p_tick,
  p_spec,
  tables,
  z_zone;

////////////////////////////////////////////////////////////////////////////
//
// FRICTION EFFECTS
//
// phares 3/12/98: Start of friction effects

// As the player moves, friction is applied by decreasing the x and y
// momentum values on each tic. By varying the percentage of decrease,
// we can simulate muddy or icy conditions. In mud, the player slows
// down faster. In ice, the player slows down more slowly.
//
// The amount of friction change is controlled by the length of a linedef
// with type 223. A length < 100 gives you mud. A length > 100 gives you ice.
//
// Also, each sector where these effects are to take place is given a
// new special type _______. Changing the type value at runtime allows
// these effects to be turned on or off.
//
// Sector boundaries present problems. The player should experience these
// friction changes only when his feet are touching the sector floor. At
// sector boundaries where floor height changes, the player can find
// himself still 'in' one sector, but with his feet at the floor level
// of the next sector (steps up or down). To handle this, Thinkers are used
// in icy/muddy sectors. These thinkers examine each object that is touching
// their sectors, looking for players whose feet are at the same level as
// their floors. Players satisfying this condition are given new friction
// values that are applied by the player movement code later.

const
  PUSH_FACTOR = 7;


//==============================================================================
//
// T_Friction
//
// This is where abnormal friction is applied to objects in the sectors.
// A friction thinker has been spawned for each sector where less or
// more friction should be applied. The amount applied is proportional to
// the length of the controlling linedef.
//
//==============================================================================
class procedure TFrictionPusherRoutines.T_Friction(AF: Pfriction_t);
var
  LSec: Psector_t;
  LThing: Pmobj_t;
  LNode: Pmsecnode_t;
begin
  LSec := @TSetupBaseRoutines.sectors[AF.affectee];

  // Be sure the special sector type is still turned on. If so, proceed.
  // Else, bail out; the sector type has been changed on us.

  if LSec.special and FRICTION_MASK = 0 then
    exit;

  // Assign the friction value to players on the floor, non-floating,
  // and clipped. Normally the object's friction value is kept at
  // ORIG_FRICTION and this thinker changes it for icy or muddy floors.

  // In Phase II, you can apply friction to Things other than players.

  // When the object is straddling sectors with the same
  // floorheight that have different frictions, use the lowest
  // friction value (muddy has precedence over icy).

  LNode := LSec.touching_thinglist;
  while Assigned(LNode) do
  begin
    LThing := LNode.m_thing;
    if (Assigned(LThing.player)) and
       (LThing.flags and (MF_NOGRAVITY or MF_NOCLIP) = 0) and
       (LThing.z <= LSec.floorheight) then
    begin
      if (LThing.friction = ORIG_FRICTION) or     // normal friction?
         (AF.friction < LThing.friction) then
      begin
        LThing.friction := AF.friction;
        LThing.movefactor := AF.movefactor;
      end;
    end;
    LNode := LNode.m_snext;
  end;
end;

//==============================================================================
//
// Add a friction thinker to the thinker list
//
// Add_Friction adds a new friction thinker to the list of active thinkers.
//
//==============================================================================
class procedure TFrictionPusherRoutines.Add_Friction(AFriction: integer; AMovefactor: integer; AAffectee: integer);
var
  LF: Pfriction_t;
begin
  LF := TZoneRoutines.Z_Malloc(SizeOf(friction_t), PU_LEVSPEC, nil);

  LF.thinker._function.acp1 := @TFrictionPusherRoutines.T_Friction;
  LF.friction := AFriction;
  LF.movefactor := AMovefactor;
  LF.affectee := AAffectee;
  TTickRoutines.P_AddThinker(@LF.thinker);
end;

//==============================================================================
//
// P_SpawnFriction
//
// Initialize the sectors where friction is increased or decreased
//
//==============================================================================
class procedure TFrictionPusherRoutines.P_SpawnFriction;
var
  LL, LLe: Pline_t;
  LS: integer;
  LLen: integer;        // line length controls magnitude
  LFriction: integer;   // friction value to be applied during movement
  LMovefactor: integer; // applied to each player move to simulate inertia
begin
  LL := @TSetupBaseRoutines.lines[0];
  LLe := @TSetupBaseRoutines.lines[TSetupBaseRoutines.numlines];

  while LL <> LLe do
  begin
    if LL.special = 223 then
    begin
      LLen := TMapUtilRoutines.P_AproxDistance(LL.dx, LL.dy) div FRACUNIT;
      LFriction := ($1EB8 * LLen) div $80 + $D000;

      // The following check might seem odd. At the time of movement,
      // the move distance is multiplied by 'friction/0x10000', so a
      // higher friction value actually means 'less friction'.

      if LFriction > ORIG_FRICTION then       // ice
        LMovefactor := (($10092 - LFriction) * $70) div $158
      else
        LMovefactor := ((LFriction - $DB34) * $A) div $80;
      LS := -1;
      while TSpecBaseRoutines.P_FindSectorFromLineTag2(LL, LS) >= 0 do
        TFrictionPusherRoutines.Add_Friction(LFriction, LMovefactor, LS);
    end;
    inc(LL);
  end;
end;

//
// phares 3/12/98: End of friction effects
//
////////////////////////////////////////////////////////////////////////////

////////////////////////////////////////////////////////////////////////////
//
// PUSH/PULL EFFECT
//
// phares 3/20/98: Start of push/pull effects
//
// This is where push/pull effects are applied to objects in the sectors.
//
// There are four kinds of push effects
//
// 1) Pushing Away
//
//    Pushes you away from a point source defined by the location of an
//    MT_PUSH Thing. The force decreases linearly with distance from the
//    source. This force crosses sector boundaries and is felt w/in a circle
//    whose center is at the MT_PUSH. The force is felt only if the point
//    MT_PUSH can see the target object.
//
// 2) Pulling toward
//
//    Same as Pushing Away except you're pulled toward an MT_PULL point
//    source. This force crosses sector boundaries and is felt w/in a circle
//    whose center is at the MT_PULL. The force is felt only if the point
//    MT_PULL can see the target object.
//
// 3) Wind
//
//    Pushes you in a constant direction. Full force above ground, half
//    force on the ground, nothing if you're below it (water).
//
// 4) Current
//
//    Pushes you in a constant direction. No force above ground, full
//    force if on the ground or below it (water).
//
// The magnitude of the force is controlled by the length of a controlling
// linedef. The force vector for types 3 & 4 is determined by the angle
// of the linedef, and is constant.
//
// For each sector where these effects occur, the sector special type has
// to have the PUSH_MASK bit set. If this bit is turned off by a switch
// at run-time, the effect will not occur. The controlling sector for
// types 1 & 2 is the sector containing the MT_PUSH/MT_PULL Thing.

// tmpusher belongs to the point source (MT_PUSH/MT_PULL).
//
type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TFrictionPushersData = class sealed
  public
    class var
      tmpusher: Ppusher_t; // pusher structure for blockmap searches
  end;

//==============================================================================
//
// PIT_PushThing determines the angle and magnitude of the effect.
// The object's x and y momentum values are changed.
//
//==============================================================================
class function TFrictionPusherRoutines.PIT_PushThing(AThing: Pmobj_t): boolean;
var
  LPushangle: angle_t;
  LDist: integer;
  LSpeed: integer;
  LSx, LSy: integer;
begin
  if not Assigned(AThing.player) then
  begin
    result := false;
    exit;
  end;

  if (AThing.flags and (MF_NOGRAVITY or MF_NOCLIP)) <> 0 then
  begin
    result := false;
    exit;
  end;

  LSx := TFrictionPushersData.tmpusher.x;
  LSy := TFrictionPushersData.tmpusher.y;
  LDist := TMapUtilRoutines.P_AproxDistance(AThing.x - LSx,AThing.y - LSy);
  LSpeed := (TFrictionPushersData.tmpusher.magnitude - (LDist div (2 * FRACUNIT))) * (1 shl (FRACBITS - PUSH_FACTOR - 1));

  // If speed <= 0, you're outside the effective radius. You also have
  // to be able to see the push/pull source point.

  if (LSpeed > 0) and TSightRoutines.P_CheckSight(AThing, TFrictionPushersData.tmpusher.source) then
  begin
    LPushangle := TRendererMain.R_PointToAngle2(AThing.x, AThing.y, LSx, LSy);
    if TFrictionPushersData.tmpusher.source._type = Ord(MT_PUSH) then
      LPushangle := LPushangle + ANG180;    // away
    LPushangle := LPushangle shr ANGLETOFINESHIFT;
    AThing.momx := AThing.momx + TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finecosine[LPushangle]);
    AThing.momy := AThing.momy + TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finesine[LPushangle]);
  end;

  result := true;
end;

//==============================================================================
//
// T_Pusher looks for all objects that are inside the radius of
// the effect.
//
//==============================================================================
class procedure TFrictionPusherRoutines.T_Pusher(AP: Ppusher_t);
var
  LSec: Psector_t;
  LThing: Pmobj_t;
  LNode: Pmsecnode_t;
  LXspeed, LYspeed: integer;
  LXl, LXh, LYl, LYh, LBx, LBy: integer;
  LRadius: integer;
  LHt: integer;
begin
  LSec := @TSetupBaseRoutines.sectors[AP.affectee];

  // Be sure the special sector type is still turned on. If so, proceed.
  // Else, bail out; the sector type has been changed on us.
  if LSec.special and PUSH_MASK = 0 then
    exit;

  // For constant pushers (wind/current) there are 3 situations:
  //
  // 1) Affected Thing is above the floor.
  //
  //    Apply the full force if wind, no force if current.
  //
  // 2) Affected Thing is on the ground.
  //
  //    Apply half force if wind, full force if current.
  //
  // 3) Affected Thing is below the ground (underwater effect).
  //
  //    Apply no force if wind, full force if current.
  //
  // Apply the effect to clipped players only for now.
  //
  // In Phase II, you can apply these effects to Things other than players.

  if AP._type = p_push then
  begin

    // Seek out all pushable things within the force radius of this
    // point pusher. Crosses sectors, so use blockmap.

    TFrictionPushersData.tmpusher := AP; // MT_PUSH/MT_PULL point source
    LRadius := AP.radius; // where force goes to zero
    TMapCheck.BBox[BOX_TOP] := AP.y + LRadius;
    TMapCheck.BBox[BOX_BOTTOM] := AP.y - LRadius;
    TMapCheck.BBox[BOX_RIGHT] := AP.x + LRadius;
    TMapCheck.BBox[BOX_LEFT] := AP.x - LRadius;

    if TSetupBaseRoutines.internalblockmapformat then
    begin
      LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapCheck.BBox[BOX_LEFT]) - int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS);
      LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapCheck.BBox[BOX_RIGHT]) - int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS);
      LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapCheck.BBox[BOX_BOTTOM]) - int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS);
      LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapCheck.BBox[BOX_TOP]) - int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS);
    end
    else
    begin
      LXl := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_LEFT] - TSetupBaseRoutines.bmaporgx - MAXRADIUS);
      LXh := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_RIGHT] - TSetupBaseRoutines.bmaporgx + MAXRADIUS);
      LYl := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_BOTTOM] - TSetupBaseRoutines.bmaporgy - MAXRADIUS);
      LYh := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_TOP] - TSetupBaseRoutines.bmaporgy + MAXRADIUS);
    end;

    LBx := LXl;
    while LBx <= LXh do
    begin
      LBy := LYl;
      while LBy <= LYh do
      begin
        TMapUtilRoutines.P_BlockThingsIterator(LBx, LBy, TFrictionPusherRoutines.PIT_PushThing);
        inc(LBy);
      end;
      inc(LBx);
    end;

    exit;
  end;

  // constant pushers p_wind and p_current

  if LSec.heightsec <> -1 then // special water sector?
    LHt := TSetupBaseRoutines.sectors[LSec.heightsec].floorheight
  else
    LHt := 0;
  LNode := LSec.touching_thinglist; // things touching this sector
  while Assigned(LNode) do
  begin
    LThing := LNode.m_thing;
    if (not Assigned(LThing.player)) or (LThing.flags and (MF_NOGRAVITY or MF_NOCLIP) <> 0) then
    begin
      LNode := LNode.m_snext;
      continue;
    end;

    if AP._type = p_wind then
    begin
      if LSec.heightsec = -1 then // NOT special water sector
      begin
        if LThing.z > LThing.floorz then // above ground
        begin
          LXspeed := AP.x_mag; // full force
          LYspeed := AP.y_mag;
        end
        else // on ground
        begin
          LXspeed := AP.x_mag div 2; // half force
          LYspeed := AP.y_mag div 2;
        end;
      end
      else // special water sector
      begin
        if LThing.z > LHt then // above ground
        begin
          LXspeed := AP.x_mag; // full force
          LYspeed := AP.y_mag;
        end
        else if Pplayer_t(LThing.player).viewz < LHt then  // underwater
        begin
          LXspeed := 0;
          LYspeed := 0 // no force
        end
        else // wading in water
        begin
          LXspeed := AP.x_mag div 2; // half force
          LYspeed := AP.y_mag div 2;
        end;
      end;
    end
    else // p_current
    begin
      if LSec.heightsec = -1 then // NOT special water sector
      begin
        if LThing.z > LSec.floorheight then // above ground
        begin
          LXspeed := 0;
          LYspeed := 0; // no force
        end
        else // on ground
        begin
          LXspeed := AP.x_mag; // full force
          LYspeed := AP.y_mag;
        end
      end
      else // special water sector
      begin
        if LThing.z > LHt then // above ground
        begin
          LXspeed := 0;
          LYspeed := 0; // no force
        end
        else // underwater
        begin
          LXspeed := AP.x_mag; // full force
          LYspeed := AP.y_mag;
        end;
      end;
    end;

    LThing.momx := LThing.momx + (LXspeed * (1 shl (FRACBITS - PUSH_FACTOR)));
    LThing.momy := LThing.momy + (LYspeed * (1 shl (FRACBITS - PUSH_FACTOR)));
    LNode := LNode.m_snext
  end;
end;

//==============================================================================
//
// Add_Pusher
//
// Add a push thinker to the thinker list
//
//==============================================================================
class procedure TFrictionPusherRoutines.Add_Pusher(A_type: pushertype_e; AX_mag, AY_mag: integer; ASource: Pmobj_t; AAffectee: integer);
var
  LP: Ppusher_t;
begin
  LP := TZoneRoutines.Z_Malloc(SizeOf(pusher_t), PU_LEVSPEC, nil);

  LP.thinker._function.acp1 := @TFrictionPusherRoutines.T_Pusher;
  LP.source := ASource;
  LP._type := A_type;
  LP.x_mag := AX_mag div FRACUNIT;
  LP.y_mag := AY_mag div FRACUNIT;
  LP.magnitude := TMapUtilRoutines.P_AproxDistance(LP.x_mag, LP.y_mag);
  if Assigned(ASource) then // point source exist?
  begin
    LP.radius := LP.magnitude * (FRACUNIT * 2); // where force goes to zero
    LP.x := LP.source.x;
    LP.y := LP.source.y;
  end;
  LP.affectee := AAffectee;
  TTickRoutines.P_AddThinker(@LP.thinker);
end;

//==============================================================================
//
// P_GetPushThing returns a pointer to an MT_PUSH or MT_PULL thing,
// nil otherwise.
//
//==============================================================================
class function TFrictionPusherRoutines.P_GetPushThing(const ASnum: integer): Pmobj_t;
var
  LThing: Pmobj_t;
  LSec: Psector_t;
begin
  LSec := @TSetupBaseRoutines.sectors[ASnum];
  LThing := LSec.thinglist;
  while Assigned(LThing) do
  begin
    case LThing._type of
      Ord(MT_PUSH), Ord(MT_PULL):
        begin
          result := LThing;
          exit;
        end;
    else
      LThing := LThing.snext;
    end;
  end;

  result := nil;
end;

//==============================================================================
//
// P_SpawnPushers
//
// Initialize the sectors where pushers are present
//
//==============================================================================
class procedure TFrictionPusherRoutines.P_SpawnPushers;
var
  LL, LLe: Pline_t;
  LS: integer;
  LThing: Pmobj_t;
begin
  LL := @TSetupBaseRoutines.lines[0];
  LLe := @TSetupBaseRoutines.lines[TSetupBaseRoutines.numlines];
  while LL <> LLe do
  begin
    case LL.special of
      224: // wind
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(LL, LS) >= 0 do
            TFrictionPusherRoutines.Add_Pusher(p_wind, LL.dx, LL.dy, nil, LS);
        end;
      225: // current
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(LL, LS) >= 0 do
            TFrictionPusherRoutines.Add_Pusher(p_current, LL.dx, LL.dy, nil, LS);
        end;
      226: // push/pull
        begin
          LS := -1;
          while TSpecBaseRoutines.P_FindSectorFromLineTag2(LL, LS) >= 0 do
          begin
            LThing := P_GetPushThing(LS);
            if Assigned(LThing) then // No MT_P* means no effect
              TFrictionPusherRoutines.Add_Pusher(p_push, LL.dx, LL.dy, LThing, LS);
          end;
        end;
    end;
    inc(LL);
  end;
end;

end.
