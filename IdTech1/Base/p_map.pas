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
//  Movement, collision handling.
//  Shooting and aiming.
//
//  One copy for Doom, Heretic, Hexen and Strife (issue #185, step 2c-1): what
//  a game does differently is in TMapGameRules, in the unit
//  DelphiDoom.Engine.World.MapRules of the folder of the game (chosen by the
//  project: static calls, no virtual call and no interface in this path).
//  The routines only one game has are in that unit too; the lists of the
//  sectors a thing touches (Doom, Strife) are in p_secnodes.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_map;

{$I Doom32.inc}

interface

uses
  DelphiDoom.MathCore.Types,
  m_rnd,
  i_system,
  doomdef,
  p_local,
  p_mobj_h,
  s_sound,
  m_fixed,
  tables,
  d_player,
  r_defs,
// Data.
  sounddata;

type
  /// <summary>
  /// The state of the position check (P_CheckPosition, P_TryMove, ...): the former
  /// globals tmthing, tmbbox, tmx, tmy, tmfloorz, ... (issue #244). It is declared
  /// here, in the unit of the routines that run for every line and thing of every
  /// blockmap cell, and as class variables on purpose: a variable of another unit is
  /// reached with one more load (the address is read from a slot), a variable of the
  /// same unit has an absolute address (docs\PIANO_TUTTO_A_CLASSI.md, par. 11.16).
  /// Scratch space of one call: P_CheckPosition sets it every time, never saved.
  /// </summary>
  TMapCheck = class sealed
  public
    /// <summary>The thing that is being checked or moved.</summary>
    class var Thing: Pmobj_t;
    /// <summary>The flags of the thing being checked (the thing's own or the caller's).</summary>
    class var Flags: integer;
    /// <summary>The position being checked.</summary>
    class var X: fixed_t;
    class var Y: fixed_t;
    /// <summary>The bounding box of the thing at the position being checked.</summary>
    class var BBox: array[0..3] of fixed_t;
    /// <summary>Highest floor, lowest ceiling and lowest drop off found under the thing.</summary>
    class var FloorZ: fixed_t;
    class var CeilingZ: fixed_t;
    class var DropOffZ: fixed_t;
    /// <summary>The flat of the floor that gave FloorZ.</summary>
    class var FloorPic: integer;
    /// <summary>The line a bouncing thing has hit.</summary>
    class var BounceLine: Pline_t;
    /// <summary>The line that lowers the ceiling, so that missiles do not explode against sky hack walls.</summary>
    class var CeilingLine: Pline_t;
    /// <summary>The special lines crossed by the move (a dynamic array, grown by PIT_CheckLine).</summary>
    class var SpecHit: Pline_tPArray;
    class var NumSpecHit: integer;
    class var MaxSpecHit: integer;
    /// <summary>True if the move would be ok when within FloorZ and CeilingZ.</summary>
    class var FloatOk: boolean;
    /// <summary>The thing a thing has landed on (P_CheckOnmobj; used for landing on pods and players).</summary>
    class var OnMobj: Pmobj_t;
    /// <summary>P_ChangeSector: crush the things that do not fit, and true if one does not fit.</summary>
    class var CrushChange: boolean;
    class var NoFit: boolean;
  end;

  /// <summary>
  /// The state of P_UseLines and PTR_UseTraverse: the former global usething (issue #244).
  /// Declared here as a class variable for the same reason as TMapCheck.
  /// </summary>
  // stile-ok: S05 the classes of the scratch variables of the movement beside the class of the routines
  TMapUse = class sealed
  public
    /// <summary>The thing that uses the lines.</summary>
    class var Thing: Pmobj_t;
  end;

  /// <summary>
  /// The state of the radius attacks (P_RadiusAttack and its variants, PIT_RadiusAttack): the
  /// former globals bombsource, bombspot, bombdamage and bombradius (issue #244). Declared here
  /// as class variables for the same reason as TMapCheck. Scratch space of one call.
  /// </summary>
  TMapBlast = class sealed
  public
    /// <summary>The creature that caused the explosion.</summary>
    class var Source: Pmobj_t;
    /// <summary>The thing that explodes, the damage at its centre and the radius.</summary>
    class var Spot: Pmobj_t;
    class var Damage: integer;
    class var Radius: integer;
  end;

  /// <summary>
  /// The state of the shots and of the aim (P_AimLineAttack, P_LineAttack and their traverse
  /// functions): the former globals linetarget, attackrange, shootthing, shootz, la_damage,
  /// aimslope, topslope, bottomslope and aim_flags_mask2_ex (issue #244). Declared here as
  /// class variables for the same reason as TMapCheck. Scratch space of one call, except
  /// LineTarget, that the callers read after the call (who got hit, or nil). The topslope
  /// and bottomslope of p_sight are another thing, and stay there.
  /// </summary>
  TMapAim = class sealed
  public
    /// <summary>Who got hit (or nil).</summary>
    class var LineTarget: Pmobj_t;
    /// <summary>The range of the attack, and where it starts from.</summary>
    class var AttackRange: fixed_t;
    class var ShootThing: Pmobj_t;
    /// <summary>Height if not aiming up or down (???: use slope for monsters?).</summary>
    class var ShootZ: fixed_t;
    /// <summary>The damage of the shot of P_LineAttack.</summary>
    class var Damage: integer;
    /// <summary>The slope of the aim and the limits of the slopes (to the top and bottom of the target).</summary>
    class var AimSlope: fixed_t;
    class var TopSlope: fixed_t;
    class var BottomSlope: fixed_t;
    /// <summary>MBF21: the flags2_ex that friends do not aim at (killough 8/2/98).</summary>
    class var AimFlagsMask2Ex: integer;
  end;

  /// <summary>
  /// The state of P_SlideMove, P_HitSlideLine and PTR_SlideTraverse: the former globals
  /// bestslidefrac, bestslideline, slidemo, tmxmove and tmymove (issue #244). Declared here
  /// as class variables for the same reason as TMapCheck. Scratch space of one call.
  /// </summary>
  TMapSlide = class sealed
  public
    /// <summary>The nearest line the slide has hit, and how far along the move it is.</summary>
    class var BestFrac: fixed_t;
    class var BestLine: Pline_t;
    /// <summary>The thing that slides.</summary>
    class var Mobj: Pmobj_t;
    /// <summary>The move that is left after the slide line has been hit.</summary>
    class var XMove: fixed_t;
    class var YMove: fixed_t;
  end;

// (linetarget, attackrange, shootthing, shootz and la_damage are in TMapAim, and
// floatok, spechit and ceilingline in TMapCheck)
// If "TMapCheck.FloatOk" true, move would be ok
// if within "TMapCheck.FloorZ - TMapCheck.CeilingZ".

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TMapBaseRoutines = class sealed
  strict private
    /// <summary>Blockmap iterator: telefrag</summary>
    class function PIT_StompThing(AThing: Pmobj_t): boolean; static;
    /// <summary>Blockmap iterator: collision of the moving thing with a line</summary>
    class function PIT_CheckLine(ALd: Pline_t): boolean; static;
    /// <summary>As PIT_CheckLine for the teleport movement</summary>
    class function PIT_CheckLineTM(ALd: Pline_t): boolean; static;
    /// <summary>Vertical movement of a copy of a thing, for P_CheckOnmobj</summary>
    class procedure P_FakeZMovement(AMo: Pmobj_t); static;
    /// <summary>Blockmap iterator of P_CheckOnmobj</summary>
    class function PIT_CheckOnmobjZ(AThing: Pmobj_t): boolean; static;
    /// <summary>Turns the momentum of the sliding thing along the line</summary>
    class procedure P_HitSlideLine(ALd: Pline_t); static;
    /// <summary>Path traverser of P_SlideMove</summary>
    class function PTR_SlideTraverse(AIntr: Pintercept_t): boolean; static;
    /// <summary>Path traverser of P_AimLineAttack</summary>
    class function PTR_AimTraverse(AIntr: Pintercept_t): boolean; static;
    /// <summary>Path traverser of P_LineAttack</summary>
    class function PTR_ShootTraverse(AIntr: Pintercept_t): boolean; static;
    /// <summary>Path traverser of P_UseLines on the lines</summary>
    class function PTR_UseTraverse(AIntr: Pintercept_t): boolean; static;
    /// <summary>Path traverser of P_UseLines on the things</summary>
    class function PTR_UseThingTraverse(AIntr: Pintercept_t): boolean; static;
    /// <summary>Blockmap iterator of P_RadiusAttack</summary>
    class function PIT_RadiusAttack(AThing: Pmobj_t): boolean; static;
    /// <summary>Blockmap iterator of P_RadiusAttackPlayer</summary>
    class function PIT_RadiusAttackPlayer(AThing: Pmobj_t): boolean; static;
    /// <summary>Applies PIT_ChangeSector to the blocks of the sector</summary>
    class procedure P_DoChangeSector(ASector: Psector_t; ACrunch: boolean); static;
  public
    /// <summary>Moves a thing to the destination, telefragging what is there</summary>
    class function P_TeleportMove(AThing: Pmobj_t; AX, AY: fixed_t): boolean; static;
    /// <summary>Tests whether a thing fits at the position and fills the data of TMapCheck</summary>
    class function P_CheckPosition(AThing: Pmobj_t; AX, AY: fixed_t): boolean; static;
    /// <summary>Moves a thing to the position when nothing blocks it</summary>
    class function P_TryMove(AThing: Pmobj_t; AX, AY: fixed_t): boolean; static;
    /// <summary>Finds the slope toward the first target along the angle</summary>
    class function P_AimLineAttack(AT1: Pmobj_t; AAngle: angle_t; ADistance: fixed_t; AMask2_ex: integer = 0): fixed_t; static;
    /// <summary>Fires a hit scan attack along the angle</summary>
    class procedure P_LineAttack(AT1: Pmobj_t; AAngle: angle_t;
      ADistance: fixed_t; ASlope: fixed_t; ADamage: integer); static;
    /// <summary>Uses the special lines in front of the player</summary>
    class procedure P_UseLines(APlayer: Pplayer_t); static;
    /// <summary>Damages the things around a spot</summary>
    class procedure P_RadiusAttack(ASpot: Pmobj_t; ASource: Pmobj_t; const ADamage: integer;
      const ADistance: integer = 0; const ADmsource: boolean = true); static;
    /// <summary>As P_RadiusAttack with a distance different from the damage</summary>
    class procedure P_RadiusAttackEx(ASpot: Pmobj_t; ASource: Pmobj_t; const ADamage, ADistance: integer); static;
    /// <summary>Damages the players around a spot</summary>
    class procedure P_RadiusAttackPlayer(ASpot: Pmobj_t; ASource: Pmobj_t; const ADamage, ADistance: integer); static;
    /// <summary>Blockmap iterator: crushes or clips a thing after a sector moved</summary>
    class function PIT_ChangeSector(AThing: Pmobj_t): boolean; static;
    /// <summary>Applies the movement of a sector to its things; true when something does not fit</summary>
    class function P_ChangeSector(ASector: Psector_t; ACrunch: boolean): boolean; static;
    /// <summary>Slides a blocked thing along the walls</summary>
    class procedure P_SlideMove(AMo: Pmobj_t); static;
    /// <summary>The thing on which the thing stands, nil when there is none</summary>
    class function P_CheckOnmobj(AThing: Pmobj_t): Pmobj_t; static;
    /// <summary>True when the thing can stay where it is</summary>
    class function P_TestMobjLocation(AMobj: Pmobj_t): boolean; static;
    /// <summary>True when two things overlap in height</summary>
    class function P_ThingsInSameZ(const AA, AB: Pmobj_t): boolean; static;
    /// <summary>Keeps a thing between floor and ceiling after a sector moved</summary>
    class function P_ThingHeightClip(AThing: Pmobj_t): boolean; static;
    // The moving thing pushes a thing that can be pushed (the last part of
    // PIT_CheckThing, and the ripper missiles)
    /// <summary>Pushes a pushable thing touched by the thing that is moving</summary>
    class procedure P_PushByContact(AThing: Pmobj_t); static;
    // A special thing that is touched: picked up, or not; gives what
    // PIT_CheckThing gives (true when the thing does not block the move)
    /// <summary>Lets the thing that is moving pick up what it touches</summary>
    class function P_ContactPickup(AThing: Pmobj_t): boolean; static;
    /// <summary>Blockmap iterator: collision of the moving thing with another thing</summary>
    class function PIT_CheckThing(AThing: Pmobj_t): boolean; static;
    /// <summary>Height that the jump of a player needs above the sector</summary>
    class function P_SectorJumpOverhead(const ASector: Psector_t; const APlayer: Pplayer_t = nil): integer; static;
  end;

implementation

uses
  d_delphi,
  doomdata,
  g_game,
  info_h,
  info,
  info_common,
  info_rnd,
  p_common,
  p_gravity,
  p_setup,
  p_maputl,
  p_inter,
  p_mobj,
  p_spec_h,
  p_spec,
  p_sight,
  p_3dfloors, // JVAL: 3d Floors
  p_slopes, // JVAL: Slopes
  p_tick,
  p_sounds,
  ps_main,  // JVAL: Script Events
  r_main,
  r_sky,
  r_intrpl,
  r_translations,
  z_zone,
  DelphiDoom.Engine.World.MapRules;

//==============================================================================
//
// TELEPORT MOVE
//
// PIT_StompThing
//
//==============================================================================
class function TMapBaseRoutines.PIT_StompThing(AThing: Pmobj_t): boolean;
var
  LBlockdist: fixed_t;
begin
// Can't shoot it? Can't stomp it!
  if AThing.flags and MF_SHOOTABLE = 0 then
  begin
    result := true;
    exit;
  end;

  // JVAL: 20210209 - MF3_EX_THRUACTORS flag - does not colide with actors
  if (TMapCheck.Thing.flags3_ex and MF3_EX_THRUACTORS <> 0) or (AThing.flags3_ex and MF3_EX_THRUACTORS <> 0) then
  begin
    result := true;
    exit;
  end;

  // JVAL: 20211031 - MF4_EX_THRUMONSTERS flag - does not colide with monsters
  if (TMapCheck.Thing.flags4_ex and MF4_EX_THRUMONSTERS <> 0) and TInfoRandomRoutines.Info_IsMonster(AThing._type) then
  begin
    result := true;
    exit;
  end;

  // JVAL: 20211031 - MF4_EX_THRUMONSTERS flag - does not colide with monsters
  if (AThing.flags4_ex and MF4_EX_THRUMONSTERS <> 0) and TInfoRandomRoutines.Info_IsMonster(TMapCheck.Thing._type) then
  begin
    result := true;
    exit;
  end;

  // JVAL: 20210209 - MF3_EX_THRUSPECIES flag - does not colide with same species (also inheritance)
  if TMapCheck.Thing.flags3_ex and MF3_EX_THRUSPECIES <> 0 then
  begin
    if TMapCheck.Thing._type = AThing._type then
    begin
      result := true;
      exit;
    end;
    if TInfoCommonRoutines.Info_GetInheritance(TMapCheck.Thing.info) = TInfoCommonRoutines.Info_GetInheritance(AThing.info) then
    begin
      result := true;
      exit;
    end;
  end;

  LBlockdist := AThing.radius + TMapCheck.Thing.radius;

  if (abs(AThing.x - TMapCheck.X) >= LBlockdist) or (abs(AThing.y - TMapCheck.Y) >= LBlockdist) then
  begin
    // didn't hit it
    result := true;
    exit;
  end;

  // don't clip against self
  if AThing = TMapCheck.Thing then
  begin
    result := true;
    exit;
  end;

  if not TMapGameRules.CanStomp(AThing) then
  begin
    result := false;
    exit;
  end;

  TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing, 10000);

  result := true;
end;

//==============================================================================
//
// P_TeleportMove
//
//==============================================================================
class function TMapBaseRoutines.P_TeleportMove(AThing: Pmobj_t; AX, AY: fixed_t): boolean;
var
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;
  LBx: integer;
  LBy: integer;
  LNewsec: Psector_t;
  LR: fixed_t;
begin
  // kill anything occupying the position
  TMapCheck.Thing := AThing;
  TMapCheck.Flags := AThing.flags;

  TMapCheck.X := AX;
  TMapCheck.Y := AY;

  LR := TMapCheck.Thing.radius;
  TMapCheck.BBox[BOX_TOP] := AY + LR;
  TMapCheck.BBox[BOX_BOTTOM] := AY - LR;
  TMapCheck.BBox[BOX_RIGHT] := AX + LR;
  TMapCheck.BBox[BOX_LEFT] := AX - LR;

  LNewsec := TMapGameRules.PointInSector(AX, AY);
  TMapCheck.CeilingLine := nil;

  // The base floor/ceiling is from the subsector
  // that contains the point.
  // Any contacted lines the step closer together
  // will adjust them.
  //**TMapCheck.DropOffZ := newsubsec.sector.floorheight;
  TMapCheck.DropOffZ := TSlopeRoutines.P_FloorHeight(LNewsec, AX, AY); // JVAL: Slopes
  TMapCheck.FloorZ := TMapCheck.DropOffZ;

  //**TMapCheck.CeilingZ := newsubsec.sector.ceilingheight + P_SectorJumpOverhead(newsubsec.sector);
  TMapCheck.CeilingZ := TSlopeRoutines.P_CeilingHeight(LNewsec, AX, AY) + P_SectorJumpOverhead(LNewsec, AThing.player);  // JVAL: Slopes
  TMapCheck.FloorPic := LNewsec.floorpic;

  inc(TRendererMain.validcount);
  TMapCheck.NumSpecHit := 0;

  // stomp on any things contacted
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

  for LBx := LXl to LXh do
    for LBy := LYl to LYh do
      if not TMapUtilRoutines.P_BlockThingsIterator(LBx, LBy, TMapBaseRoutines.PIT_StompThing) then
      begin
        result := false;
        exit;
      end;

  // the move is ok,
  // so link the thing into its new position
  TMapUtilRoutines.P_UnsetThingPosition(AThing);

  AThing.floorz := TMapCheck.FloorZ;
  AThing.ceilingz := TMapCheck.CeilingZ;
  AThing.x := AX;
  AThing.y := AY;
  if TMapGameRules.TeleportSetsZ then
    AThing.z := TMapCheck.FloorZ;

  TMapUtilRoutines.P_SetThingPosition(AThing);

  if AThing.player = TRendererMain.viewplayer then
    TRendererInterpolation.R_SetInterpolateSkipTicks(1);

  TMapGameRules.MarkJustAppeared(AThing);
  AThing.intrplcnt := 0;

  result := true;
end;

//==============================================================================
//
// MOVEMENT ITERATOR FUNCTIONS
//
// PIT_CheckLine
// Adjusts TMapCheck.FloorZ and TMapCheck.CeilingZ as lines are contacted
//
//==============================================================================
class function TMapBaseRoutines.PIT_CheckLine(ALd: Pline_t): boolean;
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

  // A line has been hit

  // The moving thing's destination position will cross
  // the given line.
  // If this should not be allowed, return false.
  // If the line is special, keep track of it
  // to process later if the move is proven ok.
  // NOTE: specials are NOT sorted by order,
  // so two special lines that are only 8 pixels apart
  // could be crossed in either order.

  if not Assigned(ALd.backsector) then
  begin
    TMapGameRules.BlastedHitsWall(TMapCheck.Thing);
    TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
    result := false;  // one sided line
    TMapCheck.BounceLine := ALd;
    exit;
  end;

  if TMapCheck.Thing.flags and MF_MISSILE = 0 then
    if not TMapGameRules.CheckLineBlocking(ALd) then
    begin
      result := false;
      exit;
    end;

  // set openrange, opentop, openbottom
  TMapUtilRoutines.P_LineOpening(ALd, true);

  // adjust floor / ceiling heights
  if TMapUtilRoutines.opentop < TMapCheck.CeilingZ then
  begin
    TMapCheck.CeilingZ := TMapUtilRoutines.opentop;
    TMapCheck.CeilingLine := ALd;
  end;

  if TMapUtilRoutines.openbottom > TMapCheck.FloorZ then
    TMapCheck.FloorZ := TMapUtilRoutines.openbottom;

  if TMapUtilRoutines.lowfloor < TMapCheck.DropOffZ then
    TMapCheck.DropOffZ := TMapUtilRoutines.lowfloor;

  // if contacted a special line, add it to the list
  if (ALd.special <> 0) or (ALd.flags and ML_TRIGGERSCRIPTS <> 0) then
  begin
    if TMapCheck.MaxSpecHit = 0 then
    begin
      TMapCheck.MaxSpecHit := 64;
      TMapCheck.SpecHit := TZoneRoutines.Z_Malloc(64 * SizeOf(Pline_t), PU_STATIC, nil);
    end
    else if TMapCheck.NumSpecHit = TMapCheck.MaxSpecHit then
    begin
      TMapCheck.MaxSpecHit := TMapCheck.MaxSpecHit + 8;
      TMapCheck.SpecHit := TZoneRoutines.Z_Realloc(TMapCheck.SpecHit, TMapCheck.MaxSpecHit * SizeOf(Pline_t), PU_STATIC, nil)
    end;

    TMapCheck.SpecHit[TMapCheck.NumSpecHit] := ALd;
    inc(TMapCheck.NumSpecHit);

  end;

  result := true;
end;

//==============================================================================
// PIT_CheckLineTM
//
// JVAL: Slopes
//
//==============================================================================
class function TMapBaseRoutines.PIT_CheckLineTM(ALd: Pline_t): boolean;
begin
  if (TMapCheck.BBox[BOX_RIGHT] <= ALd.bbox[BOX_LEFT]) or
     (TMapCheck.BBox[BOX_LEFT] >= ALd.bbox[BOX_RIGHT]) or
     (TMapCheck.BBox[BOX_TOP] <= ALd.bbox[BOX_BOTTOM]) or
     (TMapCheck.BBox[BOX_BOTTOM] >= ALd.bbox[BOX_TOP]) then
  begin
    result := true;
    exit;
  end;

  // JVAL: VERSION 206
  if ALd.flags and ML_NOCLIP <> 0 then
  begin
    result := true;
    exit;
  end;

  if TMapUtilRoutines.P_BoxOnLineSide(@TMapCheck.BBox, ALd) <> -1 then
  begin
    result := true;
    exit;
  end;

  // A line has been hit

  // The moving thing's destination position will cross
  // the given line.
  // If this should not be allowed, return false.
  // If the line is special, keep track of it
  // to process later if the move is proven ok.
  // NOTE: specials are NOT sorted by order,
  // so two special lines that are only 8 pixels apart
  // could be crossed in either order.

  if not Assigned(ALd.backsector) then
  begin
    TMapGameRules.BlastedHitsWall(TMapCheck.Thing);
    TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
    result := false;  // one sided line
    TMapCheck.BounceLine := ALd;
    exit;
  end;

  if TMapCheck.Thing.flags and MF_MISSILE = 0 then
    if not TMapGameRules.CheckLineBlockingTM(ALd) then
    begin
      result := false;
      exit;
    end;

  // set openrange, opentop, openbottom
{  if G_PlayingEngineVersion >= VERSION205 then
    P_LineOpeningTM206(ld, true)
  else}
    TMapUtilRoutines.P_LineOpeningTM(ALd, true);

  // adjust floor / ceiling heights
  if TMapUtilRoutines.opentop < TMapCheck.CeilingZ then
  begin
    TMapCheck.CeilingZ := TMapUtilRoutines.opentop;
    TMapCheck.CeilingLine := ALd;
  end;

  if TMapUtilRoutines.openbottom > TMapCheck.FloorZ then
    TMapCheck.FloorZ := TMapUtilRoutines.openbottom;

  if TMapUtilRoutines.lowfloor < TMapCheck.DropOffZ then
    TMapCheck.DropOffZ := TMapUtilRoutines.lowfloor;

  // if contacted a special line, add it to the list
  if (ALd.special <> 0) or (ALd.flags and ML_TRIGGERSCRIPTS <> 0) then
  begin
    if TMapCheck.MaxSpecHit = 0 then
    begin
      TMapCheck.MaxSpecHit := 64;
      TMapCheck.SpecHit := TZoneRoutines.Z_Malloc(64 * SizeOf(Pline_t), PU_STATIC, nil);
    end
    else if TMapCheck.NumSpecHit = TMapCheck.MaxSpecHit then
    begin
      TMapCheck.MaxSpecHit := TMapCheck.MaxSpecHit + 8;
      TMapCheck.SpecHit := TZoneRoutines.Z_Realloc(TMapCheck.SpecHit, TMapCheck.MaxSpecHit * SizeOf(Pline_t), PU_STATIC, nil)
    end;

    TMapCheck.SpecHit[TMapCheck.NumSpecHit] := ALd;
    inc(TMapCheck.NumSpecHit);

  end;

  result := true;
end;

//==============================================================================
//
// P_ThingsInSameZ
//
//==============================================================================
class function TMapBaseRoutines.P_ThingsInSameZ(const AA, AB: Pmobj_t): boolean;
var
  LAz1, LAz2, LBz1, LBz2: fixed_t;

  function _getheightoffs(const AMo: Pmobj_t): fixed_t;
  begin
    if (TGameRoutines.G_PlayingEngineVersion < VERSION207) or TMapGameRules.KeepsOldSameZ(AA, AB) then
      result := AMo.height div 2
    else if AMo.flags and MF_SPAWNCEILING <> 0 then
      result := AMo.height
    else
      result := 0;
  end;

begin
  LAz1 := AA.z - _getheightoffs(AA);
  if LAz1 < AA.floorz then
    LAz1 := AA.floorz;
  LAz2 := LAz1 + AA.height;
  if LAz2 > AA.ceilingz then
  begin
    LAz2 := AA.ceilingz;
    LAz1 := LAz2 - AA.height;
    if LAz1 < AA.floorz then
      LAz1 := AA.floorz;
  end;

  LBz1 := AB.z - _getheightoffs(AB);
  if LBz1 < AB.floorz then
    LBz1 := AB.floorz;
  LBz2 := LBz1 + AB.height;
  if LBz2 > AB.ceilingz then
  begin
    LBz2 := AB.ceilingz;
    LBz1 := LBz2 - AB.height;
    if LBz1 < AB.floorz then
      LBz1 := AB.floorz;
  end;

  if (TGameRoutines.G_PlayingEngineVersion < VERSION207) or TMapGameRules.KeepsOldSameZ(AA, AB) then
    result :=
      TDelphiRoutines.IsIntegerInRange(LAz1, LBz1, LBz2) or
      TDelphiRoutines.IsIntegerInRange(LAz2, LBz1, LBz2) or
      TDelphiRoutines.IsIntegerInRange(LBz1, LAz1, LAz2) or
      TDelphiRoutines.IsIntegerInRange(LBz2, LAz1, LAz2)
  else
    result :=
      TDelphiRoutines.IsIntegerInRange(LAz1, LBz1 + 1, LBz2 - 1) or
      TDelphiRoutines.IsIntegerInRange(LAz2, LBz1 + 1, LBz2 - 1) or
      TDelphiRoutines.IsIntegerInRange(LBz1, LAz1 + 1, LAz2 - 1) or
      TDelphiRoutines.IsIntegerInRange(LBz2, LAz1 + 1, LAz2 - 1)
end;

//==============================================================================
//
// P_PushByContact
//
//==============================================================================
class procedure TMapBaseRoutines.P_PushByContact(AThing: Pmobj_t);
var
  LPushfactor: fixed_t;
begin
  if TMapGameRules.CanBePushed(AThing) then
  begin // Push thing
    LPushfactor := AThing.pushfactor;
    if LPushfactor <= 0 then
    begin
      AThing.momx := AThing.momx + TMapGameRules.QuarterMomentum(TMapCheck.Thing.momx);
      AThing.momy := AThing.momy + TMapGameRules.QuarterMomentum(TMapCheck.Thing.momy);
    end
    else
    begin
      AThing.momx := AThing.momx + TEngineFixedRoutines.FixedMul(TMapCheck.Thing.momx, LPushfactor);
      AThing.momy := AThing.momy + TEngineFixedRoutines.FixedMul(TMapCheck.Thing.momy, LPushfactor);
    end;
  end;
end;

//==============================================================================
//
// P_ContactPickup
//
//==============================================================================
class function TMapBaseRoutines.P_ContactPickup(AThing: Pmobj_t): boolean;
var
  LSolid: boolean;
begin
  // check for special pickup
  if AThing.flags and MF_SPECIAL <> 0 then
  begin
    LSolid := AThing.flags and MF_SOLID <> 0;
    if TMapGameRules.PicksUpOnContact then
    begin
      // can remove thing
      TInteractionRoutines.P_TouchSpecialThing(AThing, TMapCheck.Thing);
    end;
    result := not LSolid;
  end
  else
    result := AThing.flags and MF_SOLID = 0;
end;
//==============================================================================
//
// PIT_CheckThing
//
//==============================================================================
class function TMapBaseRoutines.PIT_CheckThing(AThing: Pmobj_t): boolean;
var
  LBlockdist: fixed_t;
begin
  if AThing.flags and (MF_SOLID or MF_SPECIAL or MF_SHOOTABLE) = 0 then
  begin
    result := true;
    exit;
  end;

  // don't clip against self
  if AThing = TMapCheck.Thing then
  begin
    result := true;
    exit;
  end;

  if TGameRoutines.G_PlayingEngineVersion >= VERSION205 then
    if (Assigned(AThing.player)) or (Assigned(TMapCheck.Thing.player)) then  // Only if a player is involved
      if not P_ThingsInSameZ(AThing, TMapCheck.Thing) then // JVAL: 20200413 -> Check z axis
      begin
        result := true;
        exit;
      end;

  // JVAL: 20200130 - MF2_EX_DONTBLOCKPLAYER flag - does not block players
  if (AThing.flags2_ex and MF2_EX_DONTBLOCKPLAYER <> 0) and (Assigned(TMapCheck.Thing.player)) then
  begin
    result := true;
    exit;
  end;

  if (TMapCheck.Thing.flags2_ex and MF2_EX_DONTBLOCKPLAYER <> 0) and (Assigned(AThing.player)) then
  begin
    result := true;
    exit;
  end;

  // JVAL: 20210209 - MF3_EX_THRUACTORS flag - does not colide with actors
  if (TMapCheck.Thing.flags3_ex and MF3_EX_THRUACTORS <> 0) or (AThing.flags3_ex and MF3_EX_THRUACTORS <> 0) then
  begin
    result := true;
    exit;
  end;

  // JVAL: 20211031 - MF4_EX_THRUMONSTERS flag - does not colide with monsters
  if (TMapCheck.Thing.flags4_ex and MF4_EX_THRUMONSTERS <> 0) and TInfoRandomRoutines.Info_IsMonster(AThing._type) then
  begin
    result := true;
    exit;
  end;

  // JVAL: 20211031 - MF4_EX_THRUMONSTERS flag - does not colide with monsters
  if (AThing.flags4_ex and MF4_EX_THRUMONSTERS <> 0) and TInfoRandomRoutines.Info_IsMonster(TMapCheck.Thing._type) then
  begin
    result := true;
    exit;
  end;

  // JVAL: 20210209 - MF3_EX_THRUSPECIES flag - does not colide with same species (also inheritance)
  if TMapCheck.Thing.flags3_ex and MF3_EX_THRUSPECIES <> 0 then
  begin
    if TMapCheck.Thing._type = AThing._type then
    begin
      result := true;
      exit;
    end;
    if TInfoCommonRoutines.Info_GetInheritance(TMapCheck.Thing.info) = TInfoCommonRoutines.Info_GetInheritance(AThing.info) then
    begin
      result := true;
      exit;
    end;
  end;

  LBlockdist := AThing.radius + TMapCheck.Thing.radius;

  if (abs(AThing.x - TMapCheck.X) >= LBlockdist) or (abs(AThing.y - TMapCheck.Y) >= LBlockdist) then
  begin
    // didn't hit it
    result := true;
    exit;
  end;

  // JVAL: 3d Floors
  if TGameRoutines.G_PlayingEngineVersion >= TMapGameRules.SlopesVersion then
  begin
    if (Assigned(TMapCheck.Thing.player)) or (Assigned(AThing.player)) then
      if TMapCheck.FloorZ <> AThing.floorz then
      begin
        if TMapCheck.Thing.z > AThing.z + AThing.height then
        begin
          result := true;
          exit;
        end;

        if TMapCheck.Thing.z + TMapCheck.Thing.height < AThing.z then
        begin // under thing
          result := true;
          exit;
        end;
      end;
  end;

  result := TMapGameRules.CheckThingContact(AThing);
end;

//
// MOVEMENT CLIPPING
//

//==============================================================================
//
// P_CheckPosition
// This is purely informative, nothing is modified
// (except things picked up).
//
// in:
//  a mobj_t (can be valid or invalid)
//  a position to be checked
//   (doesn't need to be related to the mobj_t->x,y)
//
// during:
//  special things are touched if MF_PICKUP
//  early out on solid lines?
//
// out:
//  newsubsec
//  floorz
//  ceilingz
//  TMapCheck.DropOffZ
//   the lowest point contacted
//   (monsters won't move to a dropoff)
//  speciallines[]
//  numspeciallines
//
//==============================================================================
class function TMapBaseRoutines.P_CheckPosition(AThing: Pmobj_t; AX, AY: fixed_t): boolean;
var
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;
  LBx: integer;
  LBy: integer;
  LNewsec: Psector_t;
  LMsec: Psector_t;
  LR: fixed_t;
begin
  TMapCheck.Thing := AThing;
  TMapCheck.Flags := AThing.flags;

  TMapCheck.X := AX;
  TMapCheck.Y := AY;

  LR := TMapCheck.Thing.radius;
  TMapCheck.BBox[BOX_TOP] := AY + LR;
  TMapCheck.BBox[BOX_BOTTOM] := AY - LR;
  TMapCheck.BBox[BOX_RIGHT] := AX + LR;
  TMapCheck.BBox[BOX_LEFT] := AX - LR;

  LNewsec := TMapGameRules.PointInSector(AX, AY);

  TMapGameRules.BeginCheckPosition;
  TMapCheck.CeilingLine := nil;

  // The base floor / ceiling is from the subsector
  // that contains the point.
  // Any contacted lines the step closer together
  // will adjust them.
  // JVAL 20191209 - Fix 3d floor problems with A_SpawnItem & A_SpawnItemEx
  TMapCheck.DropOffZ := T3dFloorRoutines.P_3dFloorHeight(LNewsec, AX, AY, AThing.z); // JVAL: Slopes
  TMapCheck.FloorZ := TMapCheck.DropOffZ;
  TMapCheck.CeilingZ := T3dFloorRoutines.P_3dCeilingHeight(LNewsec, AX, AY, AThing.z) + P_SectorJumpOverhead(LNewsec, AThing.player);

  TMapCheck.BounceLine := nil;

  if LNewsec.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[LNewsec.midsec];
    if AThing.z < LMsec.ceilingheight then
      TMapCheck.FloorPic := LNewsec.floorpic
    else
      TMapCheck.FloorPic := LMsec.ceilingpic
  end
  else
    TMapCheck.FloorPic := LNewsec.floorpic;

  inc(TRendererMain.validcount);
  TMapCheck.NumSpecHit := 0;

  if TMapGameRules.NoClipSkipsThings(TMapCheck.Flags) then
  begin
    result := true;
    exit;
  end;

  // Check things first, possibly picking things up.
  // The bounding box is extended by MAXRADIUS
  // because mobj_ts are grouped into mapblocks
  // based on their origin point, and can overlap
  // into adjacent blocks by up to MAXRADIUS units.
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

  TMapGameRules.ClearBlockingThing;
  for LBx := LXl to LXh do
    for LBy := LYl to LYh do
      if not TMapUtilRoutines.P_BlockThingsIterator(LBx, LBy, PIT_CheckThing) then
      begin
        result := false;
        exit;
      end;

  // check lines
  if TMapGameRules.NoClipSkipsLines(TMapCheck.Flags) then
  begin
    result := true;
    exit;
  end;

  TMapGameRules.ClearBlockingThing;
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

  // JVAL: Slopes
  if TGameRoutines.G_PlayingEngineVersion >= TMapGameRules.SlopesVersion then
  begin
    for LBx := LXl to LXh do
      for LBy := LYl to LYh do
        if not TMapUtilRoutines.P_BlockLinesIterator(LBx, LBy, TMapBaseRoutines.PIT_CheckLineTM) then // JVAL: Slopes
        begin
          result := false;
          exit;
        end;
  end
  else
  begin
    for LBx := LXl to LXh do
      for LBy := LYl to LYh do
        if not TMapUtilRoutines.P_BlockLinesIterator(LBx, LBy, TMapBaseRoutines.PIT_CheckLine) then
        begin
          result := false;
          exit;
        end;
  end;

  result := true;
end;

//==============================================================================
//
// P_FakeZMovement
//
//     Fake the zmovement so that we can check if a move is legal
//
//==============================================================================
class procedure TMapBaseRoutines.P_FakeZMovement(AMo: Pmobj_t);
var
  LDist: integer;
  LDelta: integer;
begin
//
// adjust height
//
  AMo.z := AMo.z + AMo.momz;
  if(AMo.flags and MF_FLOAT <> 0) and (Assigned(AMo.target)) then
  begin  // float down towards target if too close
    if not TMapGameRules.IsSkullFlying(AMo) and (AMo.flags and MF_INFLOAT = 0) then
    begin
      LDist := TMapUtilRoutines.P_AproxDistance(AMo.x - AMo.target.x, AMo.y - AMo.target.y);
      LDelta := AMo.target.z + (AMo.height div 2) - AMo.z;
      if (LDelta < 0) and (LDist < -LDelta * 3) then
        AMo.z := AMo.z - TCommonMovementActions.P_FloatSpeed(AMo)
      else if (LDelta > 0) and (LDist < LDelta * 3) then
        AMo.z := AMo.z + TCommonMovementActions.P_FloatSpeed(AMo);
    end;
  end;
  if TMapGameRules.FlightBobs(AMo) then
    if (Assigned(AMo.player)) and (AMo.z > AMo.floorz) and (TTickState.LevelTime and 2 <> 0) then
      AMo.z := AMo.z + TEngineTableRoutines.finesine[(FINEANGLES div 20 * TTickState.LevelTime div 4) and FINEMASK];

//
// clip movement
//
  if AMo.z <= AMo.floorz then
  begin // Hit the floor
    AMo.z := AMo.floorz;
    if AMo.momz < 0 then
      AMo.momz := 0;
    if TMapGameRules.IsSkullFlying(AMo) then // The skull slammed into something
      AMo.momz := -AMo.momz;
    if (AMo.info.crashstate <> 0) and (AMo.flags and MF_CORPSE <> 0) then
      exit;
  end
  else if TMapGameRules.HasLowGravity(AMo) then
  begin
    if AMo.momz = 0 then
      AMo.momz := -(TGravityRoutines.P_GetMobjGravity(AMo) div 8) * 2
    else
      AMo.momz := AMo.momz - TGravityRoutines.P_GetMobjGravity(AMo) div 8;
  end
  else if AMo.flags and MF_NOGRAVITY = 0 then
  begin
    if AMo.momz = 0 then
      AMo.momz := -TGravityRoutines.P_GetMobjGravity(AMo) * 2
    else
      AMo.momz := AMo.momz - TGravityRoutines.P_GetMobjGravity(AMo);
  end
  else if AMo.flags2_ex and MF2_EX_MEDIUMGRAVITY <> 0 then
  begin
    if AMo.momz = 0 then
      AMo.momz := -(TGravityRoutines.P_GetMobjGravity(AMo) div 8) * 4
    else
      AMo.momz := AMo.momz - TGravityRoutines.P_GetMobjGravity(AMo) div 4;
  end;

  if AMo.z + AMo.height > AMo.ceilingz then
  begin  // hit the ceiling
    if AMo.momz > 0 then
      AMo.momz := 0;
    AMo.z := AMo.ceilingz - AMo.height;
    if TMapGameRules.IsSkullFlying(AMo) then // the skull slammed into something
      AMo.momz := -AMo.momz;
  end;
end;

//==============================================================================
//
// PIT_CheckOnmobjZ
//
//==============================================================================
class function TMapBaseRoutines.PIT_CheckOnmobjZ(AThing: Pmobj_t): boolean;
var
  LBlockdist: fixed_t;
begin
  if AThing.flags and (MF_SOLID or MF_SPECIAL or MF_SHOOTABLE) = 0 then
  begin // Can't hit thing
    result := true;
    exit;
  end;

  LBlockdist := AThing.radius + TMapCheck.Thing.radius;
  if (abs(AThing.x - TMapCheck.X) >= LBlockdist) or (abs(AThing.y - TMapCheck.Y) >= LBlockdist) then
  begin // Didn't hit thing
    result := true;
    exit;
  end;

  if AThing = TMapCheck.Thing then
  begin // Don't clip against self
    result := true;
    exit;
  end;

  if TMapCheck.Thing.z > AThing.z + AThing.height then
  begin
    result := true;
    exit;
  end
  else if TMapCheck.Thing.z + TMapCheck.Thing.height < AThing.z then
  begin // under thing
    result := true;
    exit;
  end;

  result := AThing.flags and MF_SOLID = 0;
  if not result then
    TMapCheck.OnMobj := AThing;

end;

//==============================================================================
//
// P_CheckOnmobj(mobj_t *thing)
//
//     Checks if the new Z position is legal
//
//==============================================================================
class function TMapBaseRoutines.P_CheckOnmobj(AThing: Pmobj_t): Pmobj_t;
var
  LXl, LXh, LYl, LYh, LBx, LBy: integer;
  LNewsec: Psector_t;
  LX: fixed_t;
  LY: fixed_t;
  LOldmo: mobj_t;
  LR: fixed_t;
begin
  LX := AThing.x;
  LY := AThing.y;
  TMapCheck.Thing := AThing;
  TMapCheck.Flags := AThing.flags;
  LOldmo := AThing^; // save the old mobj before the fake zmovement
  TMapBaseRoutines.P_FakeZMovement(TMapCheck.Thing);

  TMapCheck.X := LX;
  TMapCheck.Y := LY;

  LR := TMapCheck.Thing.radius;
  TMapCheck.BBox[BOX_TOP] := LY + LR;
  TMapCheck.BBox[BOX_BOTTOM] := LY - LR;
  TMapCheck.BBox[BOX_RIGHT] := LX + LR;
  TMapCheck.BBox[BOX_LEFT] := LX - LR;

  LNewsec := TMapGameRules.PointInSector(LX, LY);
  TMapCheck.CeilingLine := nil;

//
// the base floor / ceiling is from the subsector that contains the
// point.  Any contacted lines the step closer together will adjust them
//
  TMapCheck.FloorZ := TSlopeRoutines.P_FloorHeight(LNewsec, LX, LY);  // JVAL: Slopes
  TMapCheck.DropOffZ := TMapCheck.FloorZ;
  TMapCheck.CeilingZ := TSlopeRoutines.P_CeilingHeight(LNewsec, LX, LY);  // JVAL: Slopes

  inc(TRendererMain.validcount);
  TMapCheck.NumSpecHit := 0;

  if TMapCheck.Flags and MF_NOCLIP <> 0 then
  begin
    result := nil;
    exit;
  end;

//
// check things first, possibly picking things up
// the bounding box is extended by MAXRADIUS because mobj_ts are grouped
// into mapblocks based on their origin point, and can overlap into adjacent
// blocks by up to MAXRADIUS units
//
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

  for LBx := LXl to LXh do
    for LBy := LYl to LYh do
      if not TMapUtilRoutines.P_BlockThingsIterator(LBx, LBy, TMapBaseRoutines.PIT_CheckOnmobjZ) then
      begin
        TMapCheck.Thing^ := LOldmo;
        result := TMapCheck.OnMobj;
        exit;
      end;

  TMapCheck.Thing^ := LOldmo;
  result := nil;
end;

//==============================================================================
//
// P_TryMove
// Attempt to move to a new position,
// crossing special lines unless MF_TELEPORT is set.
//
//==============================================================================
class function TMapBaseRoutines.P_TryMove(AThing: Pmobj_t; AX, AY: fixed_t): boolean;
var
  LOldx: fixed_t;
  LOldy: fixed_t;
  LSide: integer;
  LOldside: integer;
  LLd: Pline_t;
  LP: Pplayer_t;
  LOldfloorz: fixed_t; // JVAL: Slopes
  LOldonfloorz: boolean;
  LDropoffmargin: fixed_t;
  LJumpupmargin: fixed_t;

  procedure pushline;
  var
    LNumSpecHitTemp: integer;
  begin
    if AThing.flags and TMapGameRules.NoSpecHitFlags = 0 then
    begin
      TMapGameRules.BlastedHitsWall(TMapCheck.Thing);
      LNumSpecHitTemp := TMapCheck.NumSpecHit;
      while LNumSpecHitTemp > 0 do
      begin
        dec(LNumSpecHitTemp);
        // see if the line was crossed
        LLd := TMapCheck.SpecHit[LNumSpecHitTemp];
        LSide := TMapUtilRoutines.P_PointOnLineSide(AThing.x, AThing.y, LLd);
        TMapRoutines.P_CheckForPushSpecial(LLd, LSide, AThing);
      end;
    end;
  end;

begin
  TMapCheck.FloatOk := false;
  // a game with a movement of its own checks the way of a missile in steps (Radix): with the
  // constant false nothing of it is compiled
  if TMapGameRules.HasOwnMovement and TMapGameRules.MovesInSteps(AThing) then
  begin
    if not TMapGameRules.CheckPositionInSteps(AThing, AX, AY) then
    begin
      result := false;  // solid wall or thing
      exit;
    end;
  end
  else if not P_CheckPosition(AThing, AX, AY) then
    if not TMapGameRules.StepsOnBlockingThing(AThing) then
    begin
      if TMapGameRules.PushesLinesWhenBlocked then
        pushline;
      result := false;  // solid wall or thing
      exit;
    end;

  if (AThing.flags and MF_NOCLIP = 0) and
     not (TMapGameRules.HasOwnMovement and TMapGameRules.SkipsHeightChecks(AThing)) then
  begin
    if TMapCheck.CeilingZ - TMapCheck.FloorZ < AThing.height then
    begin
      pushline;
      result := false;  // doesn't fit
      exit;
    end;

    TMapCheck.FloatOk := true;

    if not TMapGameRules.IgnoresCeilingFit(AThing) and
       (TMapCheck.CeilingZ - AThing.z < AThing.height) then
    begin
      pushline;
      result := false;  // mobj must lower itself to fit
      exit;
    end;

    if TMapGameRules.FlightBlocked(AThing) then
    begin
      pushline;
      result := false;
      exit;
    end;

    if TMapGameRules.StepTooHighOnFoot(AThing) then
    begin
      result := false;
      exit;
    end;

    // JVAL: Do not step up in ladder movement
    LP := AThing.player;
    if Assigned(LP) then
      if LP.laddertics > 0 then
        if TMapCheck.FloorZ > AThing.z then
        begin
          result := false;
          exit;
        end;

    // JVAL: 20210210 - maxstepheight field
    if AThing.flags4_ex and MF4_EX_CANNOTSTEP <> 0 then
      LJumpupmargin := 0
    else
    begin
      if AThing.info.maxstepheight > 0 then
      begin
        LJumpupmargin := AThing.info.maxstepheight;
        if LJumpupmargin < 64 then
          LJumpupmargin := LJumpupmargin * FRACUNIT;
      end
      else
        LJumpupmargin := 24 * FRACUNIT;
    end;

    // JVAL: Version 205
    if TGameRoutines.G_PlayingEngineVersion >= VERSION205 then
      if (AThing.flags2_ex and MF2_EX_JUMPUP <> 0) and (TEngineRandomRoutines.N_Random > 20) then
        LJumpupmargin := LJumpupmargin + 32 * FRACUNIT;

    if not TMapGameRules.IgnoresStepHeight(AThing) and
       (TMapCheck.FloorZ - AThing.z > LJumpupmargin) then
    begin
      pushline;
      result := false;  // too big a step up
      exit;
    end;

    if TMapGameRules.MissileStepTooHigh(AThing) then
    begin
      result := false;
      exit;
    end;

    if AThing.flags4_ex and MF4_EX_CANNOTDROPOFF <> 0 then
      LDropoffmargin := 0
    else
    begin
      // JVAL: 20210210 - maxdropoffheight field
      if AThing.info.maxdropoffheight > 0 then
      begin
        LDropoffmargin := AThing.info.maxdropoffheight;
        if LDropoffmargin < 64 then
          LDropoffmargin := LDropoffmargin * FRACUNIT;
      end
      else
        LDropoffmargin := TMapGameRules.DropoffHeight;
    end;

    // JVAL: Version 204
    if TGameRoutines.G_PlayingEngineVersion >= VERSION204 then
      if (AThing.flags2_ex and MF2_EX_JUMPDOWN <> 0) and (TEngineRandomRoutines.N_Random > 20) then
        LDropoffmargin := LDropoffmargin + TMapGameRules.JumpDownMargin;

    if (AThing.flags and (MF_DROPOFF or MF_FLOAT) = 0) and
       (TMapCheck.FloorZ - TMapCheck.DropOffZ > LDropoffmargin) and
       not TMapGameRules.IgnoresDropoff(AThing) then
    begin
      result := false;  // don't stand over a dropoff
      exit;
    end;

    // JVAL: Version 204
    if TMapGameRules.CannotLeaveFloorPic(AThing) and
       ((TMapCheck.FloorPic <> Psubsector_t(AThing.subsector).sector.floorpic) or
         (TMapCheck.FloorZ - AThing.z <> 0)) then
    begin // must stay within a sector of a certain floor type
      result := false;
      exit;
    end;

  end;

  // the move is ok,
  // so link the thing into its new position
  LOldfloorz := TSlopeRoutines.P_FloorHeight(AThing.x, AThing.y); // JVAL: Slopes
  LOldonfloorz := LOldfloorz >= AThing.z; // JVAL: Slopes
  TMapUtilRoutines.P_UnsetThingPosition(AThing);

  LOldx := AThing.x;
  LOldy := AThing.y;

  AThing.floorz := TMapCheck.FloorZ;
  AThing.ceilingz := TMapCheck.CeilingZ;

  TMapGameRules.StoreFloorPic(AThing);
  AThing.x := AX;
  AThing.y := AY;

  TMapUtilRoutines.P_SetThingPosition(AThing);

  // JVAL: Slopes
  if Psubsector_t(AThing.subsector).sector.renderflags and SRF_SLOPED <> 0 then
  begin
    LP := AThing.player;
    if not Assigned(LP) then
    begin
      if AThing.z < TMapCheck.FloorZ then
        AThing.z := TMapCheck.FloorZ;
    end
    else
    begin
      LP.slopetics := SLOPECOUNTDOWN;
      if LOldonfloorz then
        if LOldfloorz > TMapCheck.FloorZ then
          AThing.momz := AThing.momz + (TMapCheck.FloorZ - LOldfloorz);
    end;

  end;

  // JVAL: Slopes - 3d Floors SOS -> Get right P_GetThingFloorType()
  TMapGameRules.UpdateFloorClip(AThing);

  // if any special lines were hit, do the effect
  if AThing.flags and TMapGameRules.NoSpecHitFlags = 0 then
  begin
    while TMapCheck.NumSpecHit > 0 do
    begin
      // see if the line was crossed
      dec(TMapCheck.NumSpecHit);
      LLd := TMapCheck.SpecHit[TMapCheck.NumSpecHit];
      LSide := TMapUtilRoutines.P_PointOnLineSide(AThing.x, AThing.y, LLd);
      LOldside := TMapUtilRoutines.P_PointOnLineSide(LOldx, LOldy, LLd);
      if LSide <> LOldside then
      begin
        // JVAL: Script Events
        if LLd.flags and ML_TRIGGERSCRIPTS <> 0 then
          if AThing.flags2_ex and MF2_EX_DONTRUNSCRIPTS = 0 then
            TScriptMainRoutines.PS_EventCrossLine(AThing, TDelphiRoutines.pDiff(LLd, TSetupBaseRoutines.lines, SizeOf(line_t)), LOldside);

        if LLd.special <> 0 then
          TMapGameRules.CrossSpecialLine(LLd, LOldside, AThing);
      end;
    end;
  end;

  result := true;
end;

//==============================================================================
//
// P_ThingHeightClip
// Takes a valid thing and adjusts the thing->floorz,
// thing->ceilingz, and possibly thing->z.
// This is called for all nearby monsters
// whenever a sector changes height.
// If the thing doesn't fit,
// the z will be set to the lowest value
// and false will be returned.
//
//==============================================================================
class function TMapBaseRoutines.P_ThingHeightClip(AThing: Pmobj_t): boolean;
var
  LOnfloor: boolean;
begin
  LOnfloor := AThing.z = AThing.floorz;

  P_CheckPosition(AThing, AThing.x, AThing.y);
  // what about stranding a monster partially off an edge?

  AThing.floorz := TMapCheck.FloorZ;
  AThing.ceilingz := TMapCheck.CeilingZ;
  TMapGameRules.StoreFloorPic(AThing);

  if LOnfloor then
  begin
    // walking monsters rise and fall with the floor
    if TMapGameRules.SnapsToFloor(AThing) then
      AThing.z := AThing.floorz;
  end
  else
  begin
    // don't adjust a floating monster unless forced to
    if AThing.z + AThing.height > AThing.ceilingz then
      AThing.z := AThing.ceilingz - AThing.height;
  end;

  result := AThing.ceilingz - AThing.floorz >= AThing.height;
end;

//
// SLIDE MOVE
// Allows the player to slide along any angled walls.
// (its state is in TMapSlide)
//

//==============================================================================
//
// P_HitSlideLine
// Adjusts the xmove / ymove
// so that the next move will slide along the wall.
//
//==============================================================================
class procedure TMapBaseRoutines.P_HitSlideLine(ALd: Pline_t);
var
  LSide: integer;
  LLineangle: angle_t;
  LMoveangle: angle_t;
  LDeltaangle: angle_t;
  LMovelen: fixed_t;
  LNewlen: fixed_t;
begin
  if ALd.slopetype = ST_HORIZONTAL then
  begin
    TMapSlide.YMove := 0;
    exit;
  end;

  if ALd.slopetype = ST_VERTICAL then
  begin
    TMapSlide.XMove := 0;
    exit;
  end;

  LSide := TMapUtilRoutines.P_PointOnLineSide(TMapSlide.Mobj.x, TMapSlide.Mobj.y, ALd);

  LLineangle := TRendererMain.R_PointToAngle2(0, 0, ALd.dx, ALd.dy);

  if LSide = 1 then
    LLineangle := LLineangle + ANG180;

  LMoveangle := TRendererMain.R_PointToAngle2(0, 0, TMapSlide.XMove, TMapSlide.YMove);
  LDeltaangle := LMoveangle - LLineangle;

  if LDeltaangle > ANG180 then
    LDeltaangle := LDeltaangle + ANG180;
    //  I_Error ("SlideLine: ang>ANG180");

{$IFDEF FPC}
  LLineangle := TDelphiRoutines._SHRW(LLineangle, ANGLETOFINESHIFT);
  LDeltaangle := TDelphiRoutines._SHRW(LDeltaangle, ANGLETOFINESHIFT);
{$ELSE}
  LLineangle := LLineangle shr ANGLETOFINESHIFT;
  LDeltaangle := LDeltaangle shr ANGLETOFINESHIFT;
{$ENDIF}

  LMovelen := TMapUtilRoutines.P_AproxDistance(TMapSlide.XMove, TMapSlide.YMove);
  LNewlen := TEngineFixedRoutines.FixedMul(LMovelen, TEngineTableRoutines.finecosine[LDeltaangle]);

  TMapSlide.XMove := TEngineFixedRoutines.FixedMul(LNewlen, TEngineTableRoutines.finecosine[LLineangle]);
  TMapSlide.YMove := TEngineFixedRoutines.FixedMul(LNewlen, TEngineTableRoutines.finesine[LLineangle]);
end;

//==============================================================================
//
// PTR_SlideTraverse
//
//==============================================================================
class function TMapBaseRoutines.PTR_SlideTraverse(AIntr: Pintercept_t): boolean;
var
  LLi: Pline_t;
  LMargin: integer;

  procedure isblocking;
  begin
    // the line does block movement,
    // see if it is closer than best so far
    if AIntr.frac < TMapSlide.BestFrac then
    begin
      TMapSlide.BestFrac := AIntr.frac;
      TMapSlide.BestLine := LLi;
    end;
  end;

begin
  if not AIntr.isaline then
    I_Error('PTR_SlideTraverse(): not a line?');

  LLi := AIntr.d.line;

  if LLi.flags and ML_TWOSIDED = 0 then
  begin
    if TMapUtilRoutines.P_PointOnLineSide(TMapSlide.Mobj.x, TMapSlide.Mobj.y, LLi) <> 0 then
    begin
      // don't hit the back side
      result := true;
      exit;
    end;
    isblocking;
    result := false; // stop
    exit;
  end;

  // set openrange, opentop, openbottom
  TMapUtilRoutines.P_LineOpening(LLi, true);

  if TMapUtilRoutines.openrange < TMapSlide.Mobj.height then
  begin
    isblocking; // doesn't fit
    result := false; // stop
    exit;
  end;

  if TMapUtilRoutines.opentop - TMapSlide.Mobj.z < TMapSlide.Mobj.height then
  begin
    isblocking; // mobj is too high
    result := false; // stop
    exit;
  end;

  if TMapSlide.Mobj.flags4_ex and MF4_EX_CANNOTSTEP <> 0 then
    LMargin := 0
  else
  begin
    LMargin := TMapGameRules.SlideStepMargin;
    if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
      if TMapSlide.Mobj.info.maxstepheight > 0 then
      begin
        LMargin := TMapSlide.Mobj.info.maxstepheight;
        if LMargin < 64 then
          LMargin := LMargin * FRACUNIT
      end;
  end;

  if TMapUtilRoutines.openbottom - TMapSlide.Mobj.z > LMargin then
  begin
    isblocking; // too big a step up
    result := false; // stop
    exit;
  end;

  // this line doesn't block movement
  result := true;
end;

//==============================================================================
//
// P_SlideMove
// The momx / momy move is bad, so try to slide
// along a wall.
// Find the first line hit, move flush to it,
// and slide along it
//
// This is a kludgy mess.
//
//==============================================================================
class procedure TMapBaseRoutines.P_SlideMove(AMo: Pmobj_t);
var
  LLeadx: fixed_t;
  LLeady: fixed_t;
  LTrailx: fixed_t;
  LTraily: fixed_t;
  LNewx: fixed_t;
  LNewy: fixed_t;
  LHitcount: integer;

  procedure stairstep;
  begin
    if not P_TryMove(AMo, AMo.x, AMo.y + AMo.momy) then
      P_TryMove(AMo, AMo.x + AMo.momx, AMo.y);
  end;

begin
  TMapSlide.Mobj := AMo;
  LHitcount := 0;

  repeat
    inc(LHitcount);

    if LHitcount = 3 then
    begin
      stairstep;
      exit;  // don't loop forever
    end;

    // trace along the three leading corners
    if AMo.momx > 0 then
    begin
      LLeadx := AMo.x + AMo.radius;
      LTrailx := AMo.x - AMo.radius;
    end
    else
    begin
      LLeadx := AMo.x - AMo.radius;
      LTrailx := AMo.x + AMo.radius;
    end;

    if AMo.momy > 0 then
    begin
      LLeady := AMo.y + AMo.radius;
      LTraily := AMo.y - AMo.radius;
    end
    else
    begin
      LLeady := AMo.y - AMo.radius;
      LTraily := AMo.y + AMo.radius;
    end;

    TMapSlide.BestFrac := FRACUNIT + 1;

    TMapUtilRoutines.P_PathTraverse(LLeadx, LLeady, LLeadx + AMo.momx, LLeady + AMo.momy,
      PT_ADDLINES, TMapBaseRoutines.PTR_SlideTraverse);
    TMapUtilRoutines.P_PathTraverse(LTrailx, LLeady, LTrailx + AMo.momx, LLeady + AMo.momy,
      PT_ADDLINES, TMapBaseRoutines.PTR_SlideTraverse);
    TMapUtilRoutines.P_PathTraverse(LLeadx, LTraily, LLeadx + AMo.momx, LTraily + AMo.momy,
      PT_ADDLINES, TMapBaseRoutines.PTR_SlideTraverse);

    // move up to the wall
    if TMapSlide.BestFrac = FRACUNIT + 1 then
    begin
      // the move most have hit the middle, so stairstep
      stairstep;
      exit;
    end;

    // fudge a bit to make sure it doesn't hit
    TMapSlide.BestFrac := TMapSlide.BestFrac - $800;
    if TMapSlide.BestFrac > 0 then
    begin
      LNewx := TEngineFixedRoutines.FixedMul(AMo.momx, TMapSlide.BestFrac);
      LNewy := TEngineFixedRoutines.FixedMul(AMo.momy, TMapSlide.BestFrac);

      if not P_TryMove(AMo, AMo.x + LNewx, AMo.y + LNewy) then
      begin
        stairstep;
        exit;
      end;
    end;

    // Now continue along the wall.
    // First calculate remainder.
    TMapSlide.BestFrac := FRACUNIT - (TMapSlide.BestFrac + $800);

    if TMapSlide.BestFrac > FRACUNIT then
      TMapSlide.BestFrac := FRACUNIT;

    if TMapSlide.BestFrac <= 0 then
      exit;

    TMapSlide.XMove := TEngineFixedRoutines.FixedMul(AMo.momx, TMapSlide.BestFrac);
    TMapSlide.YMove := TEngineFixedRoutines.FixedMul(AMo.momy, TMapSlide.BestFrac);

    TMapBaseRoutines.P_HitSlideLine(TMapSlide.BestLine);  // clip the moves

    AMo.momx := TMapSlide.XMove;
    AMo.momy := TMapSlide.YMove;

  until P_TryMove(AMo, AMo.x + TMapSlide.XMove, AMo.y + TMapSlide.YMove);

end;

//
// P_LineAttack
// (its state is in TMapAim)
//

// JVAL: 3d floors : Moved from P_Sight

//==============================================================================
//
// PTR_AimTraverse
// Sets linetaget and TMapAim.AimSlope when a target is aimed at.
//
//==============================================================================
class function TMapBaseRoutines.PTR_AimTraverse(AIntr: Pintercept_t): boolean;
var
  LLi: Pline_t;
  LTh: Pmobj_t;
  LSlope: fixed_t;
  LThingtopslope: fixed_t;
  LThingbottomslope: fixed_t;
  LDist: fixed_t;
begin
  if AIntr.isaline then
  begin
    LLi := AIntr.d.line;

    if LLi.flags and ML_TWOSIDED = 0 then
    begin
      result := false; // stop
      exit;
    end;

    if not Assigned(LLi.backsector) then
    begin
      result := false; // stop
      exit;
    end;

    // Crosses a two sided line.
    // A two sided line will restrict
    // the possible target ranges.
    TMapUtilRoutines.P_LineOpening(LLi, false); // JVAL: 3dFloors We do not aim at the side of the midsec

    if TMapUtilRoutines.openbottom >= TMapUtilRoutines.opentop then
    begin
      result := false; // stop
      exit;
    end;

    LDist := TEngineFixedRoutines.FixedMul(TMapAim.AttackRange, AIntr.frac);

    if LLi.frontsector.floorheight <> LLi.backsector.floorheight then
    begin
      LSlope := TEngineFixedRoutines.FixedDiv(TMapUtilRoutines.openbottom - TMapAim.ShootZ, LDist);
      if LSlope > TMapAim.BottomSlope then
        TMapAim.BottomSlope := LSlope;
    end;

    if LLi.frontsector.ceilingheight <> LLi.backsector.ceilingheight then
    begin
      LSlope := TEngineFixedRoutines.FixedDiv(TMapUtilRoutines.opentop - TMapAim.ShootZ, LDist);
      if LSlope < TMapAim.TopSlope then
        TMapAim.TopSlope := LSlope;
    end;

    if TMapAim.TopSlope <= TMapAim.BottomSlope then
    begin
      result := false; // stop
      exit;
    end;

    result := true;  // shot continues
    exit;
  end;

  // shoot a thing
  LTh := AIntr.d.thing;
  if LTh = TMapAim.ShootThing then
  begin
    result := true;  // can't shoot self
    exit;
  end;

  if LTh.flags and MF_SHOOTABLE = 0 then
  begin
    result := true; // corpse or something
    exit;
  end;

  // killough 7/19/98, 8/2/98:
  // friends don't aim at friends (except players), at least not first
  if (LTh.flags2_ex and TMapAim.ShootThing.flags2_ex and TMapAim.AimFlagsMask2Ex <> 0) and (not Assigned(LTh.player)) then
  begin
    result := true; // corpse or something
    exit;
  end;

  // JVAL: 20210210 - MF3_EX_NOTAUTOAIMED flag
  if LTh.flags3_ex and MF3_EX_NOTAUTOAIMED <> 0 then
  begin
    result := true; // Do not subject actor to autoaim
    exit;
  end;

  if TMapGameRules.SkipsAimAt(LTh) then
  begin
    result := true;
    exit;
  end;

  // check angles to see if the thing can be aimed at
  LDist := TEngineFixedRoutines.FixedMul(TMapAim.AttackRange, AIntr.frac);
  LThingtopslope := TEngineFixedRoutines.FixedDiv(LTh.z + LTh.height - TMapAim.ShootZ, LDist);

  if LThingtopslope < TMapAim.BottomSlope then
  begin
    result := true; // shot over the thing
    exit;
  end;

  LThingbottomslope := TEngineFixedRoutines.FixedDiv(LTh.z - TMapAim.ShootZ, LDist);

  if LThingbottomslope > TMapAim.TopSlope then
  begin
    result := true; // shot under the thing
    exit;
  end;

  // this thing can be hit!
  if LThingtopslope > TMapAim.TopSlope then
    LThingtopslope := TMapAim.TopSlope;

  if LThingbottomslope < TMapAim.BottomSlope then
    LThingbottomslope := TMapAim.BottomSlope;

  TMapAim.AimSlope := (LThingtopslope + LThingbottomslope) div 2;
  TMapAim.LineTarget := LTh;

  result := false; // don't go any farther
end;

//==============================================================================
//
// PTR_ShootTraverse
//
//==============================================================================
class function TMapBaseRoutines.PTR_ShootTraverse(AIntr: Pintercept_t): boolean;
var
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LFrac: fixed_t;
  LLi: Pline_t;
  LTh: Pmobj_t;
  LSlope: fixed_t;
  LDist: fixed_t;
  LThingtopslope: fixed_t;
  LThingbottomslope: fixed_t;
  LMid: Psector_t;  // JVAL: 3d Floors
  LMidn: integer;

  function hitline(const ACheck3dfloors: boolean): boolean;
  var
    LZoffs: fixed_t;
    LMidfront: Psector_t;
    LMidback: Psector_t;
    LOk: boolean;
  begin
    if ACheck3dfloors then
    begin
      // JVAL: 3d Floors
      if LLi.frontsector.midsec >= 0 then
        LMidfront := @TSetupBaseRoutines.sectors[LLi.frontsector.midsec]
      else
        LMidfront := nil;

      if LLi.backsector.midsec >= 0 then
        LMidback := @TSetupBaseRoutines.sectors[LLi.backsector.midsec]
      else
        LMidback := nil;

      if (Assigned(LMidfront)) or (Assigned(LMidback)) then
      begin
        if not Assigned(LMidfront) then
        begin
          LMidfront := LMidback;
          LMidback := nil;
        end;
        LOk := true;
        if (TEngineFixedRoutines.FixedDiv(LMidfront.ceilingheight - TMapAim.ShootZ, LDist) <= TMapAim.AimSlope) or
           (TEngineFixedRoutines.FixedDiv(LMidfront.floorheight - TMapAim.ShootZ, LDist) >= TMapAim.AimSlope) then
        else
          LOk := false;
        if Assigned(LMidback) then
        begin
          if (TEngineFixedRoutines.FixedDiv(LMidback.ceilingheight - TMapAim.ShootZ, LDist) <= TMapAim.AimSlope) or
             (TEngineFixedRoutines.FixedDiv(LMidback.floorheight - TMapAim.ShootZ, LDist) >= TMapAim.AimSlope) then
            LOk := true
          else
            LOk := false;
        end;
        if LOk then
        begin
          result := true;
          exit;
        end;
      end;
    end;

    // hit line
    // position a bit closer
    LFrac := AIntr.frac - TEngineFixedRoutines.FixedDiv(4 * FRACUNIT, TMapAim.AttackRange);
    LX := TMapUtilRoutines.trace.x + TEngineFixedRoutines.FixedMul(TMapUtilRoutines.trace.dx, LFrac);
    LY := TMapUtilRoutines.trace.y + TEngineFixedRoutines.FixedMul(TMapUtilRoutines.trace.dy, LFrac);
    LZ := TMapAim.ShootZ + TEngineFixedRoutines.FixedMul(TMapAim.AimSlope, TEngineFixedRoutines.FixedMul(LFrac, TMapAim.AttackRange));

    if LLi.frontsector.ceilingpic = TRendererSky.skyflatnum then
    begin
      // don't shoot the sky!
      if LZ > LLi.frontsector.ceilingheight then
      begin
        result := false;
        exit;
      end;

      // it's a sky hack wall
      if (Assigned(LLi.backsector)) and (LLi.backsector.ceilingpic = TRendererSky.skyflatnum) then
      begin
        if LLi.backsector.ceilingheight < LZ then
        begin
          result := false;
          exit;
        end;
      // JVAL: Spawn puff to lower textures.
        // Doom spawns the puff out of the compatibility mode and always stops the shot here;
        // the other games spawn it in the compatibility mode, and only then the shot stops here
        if TGameRoutines.G_NeedsCompatibilityMode = TMapGameRules.SkyHackPuffInCompatibility then
        begin
          TEngineRandomRoutines.P_SaveRandom;
          LZoffs := (LLi.backsector.ceilingheight - LZ) * TEngineRandomRoutines.P_Random div 256;
          if LZoffs > LDist div 2 then
            LZoffs := LDist div 2;
          TMobjBaseRoutines.P_SpawnPuff(LX, LY, LZ + LZoffs);
          TEngineRandomRoutines.P_RestoreRandom;
          result := false;
          exit;
        end;
        if not TMapGameRules.SkyHackPuffInCompatibility then
        begin
          result := false;
          exit;
        end;
      end;
    end;
    // Spawn bullet puffs.
    TMapGameRules.SpawnWallPuff(LX, LY, LZ);

    // don't go any farther
    result := false;
  end;

begin
  if AIntr.isaline then
  begin
    LLi := AIntr.d.line;

    if LLi.flags and ML_TRIGGERSCRIPTS <> 0 then
      if TMapAim.ShootThing.flags2_ex and MF2_EX_DONTRUNSCRIPTS = 0 then
        TScriptMainRoutines.PS_EventShootLine(TMapAim.ShootThing, TDelphiRoutines.pDiff(LLi, TSetupBaseRoutines.lines, SizeOf(line_t)), TMapUtilRoutines.P_PointOnLineSide(TMapAim.ShootThing.x, TMapAim.ShootThing.y, LLi));

    if LLi.special <> 0 then
      TMapGameRules.ShootSpecialLine(TMapAim.ShootThing, LLi);

    if LLi.flags and ML_TWOSIDED = 0 then
    begin
      result := hitline(false);
      exit;
    end;

    if not Assigned(LLi.backsector) then
    begin
      result := hitline(false);
      exit;
    end;

    // crosses a two sided line
    TMapUtilRoutines.P_LineOpening(LLi, false);

    LDist := TEngineFixedRoutines.FixedMul(TMapAim.AttackRange, AIntr.frac);

    if LLi.frontsector.floorheight <> LLi.backsector.floorheight then
    begin
      LSlope := TEngineFixedRoutines.FixedDiv(TMapUtilRoutines.openbottom - TMapAim.ShootZ, LDist);
      if LSlope > TMapAim.AimSlope then
      begin
        result := hitline(true);
        exit;
      end;
    end;

    if LLi.frontsector.ceilingheight <> LLi.backsector.ceilingheight then
    begin
      LSlope := TEngineFixedRoutines.FixedDiv(TMapUtilRoutines.opentop - TMapAim.ShootZ, LDist);
      if LSlope < TMapAim.AimSlope then
      begin
        result := hitline(true);
        exit;
      end;
    end;

    // shot continues
    result := true;
    exit;
  end;

  // shoot a thing
  LTh := AIntr.d.thing;
  if LTh = TMapAim.ShootThing then
  begin
    result := true; // can't shoot self
    exit;
  end;

  if LTh.flags and MF_SHOOTABLE = 0 then
  begin
    result := true; // corpse or something
    exit;
  end;

  if TMapGameRules.ShotPassesThrough(LTh) then
  begin
    result := true;
    exit;
  end;

  // check angles to see if the thing can be aimed at
  LDist := TEngineFixedRoutines.FixedMul(TMapAim.AttackRange, AIntr.frac);
  LThingtopslope := TEngineFixedRoutines.FixedDiv(LTh.z + LTh.height - TMapAim.ShootZ, LDist);

  if LThingtopslope < TMapAim.AimSlope then
  begin
    result := true; // shot over the thing
    exit;
  end;

  LThingbottomslope := TEngineFixedRoutines.FixedDiv(LTh.z - TMapAim.ShootZ, LDist);

  if LThingbottomslope > TMapAim.AimSlope then
  begin
    result := true; // shot under the thing
    exit;
  end;

  // JVAL: 3d Floors
  // Can not shoot if in same subsector but different floor
  if TMapAim.ShootThing.subsector = LTh.subsector then
  begin
    LMidn := Psubsector_t(TMapAim.ShootThing.subsector).sector.midsec;

    if LMidn > -1 then
    begin
      LMid := @TSetupBaseRoutines.sectors[LMidn];
      if ((TMapAim.ShootZ <= LMid.floorheight) and (LTh.z >= LMid.ceilingheight)) or
         ((LTh.z + LTh.height <= LMid.floorheight) and (TMapAim.ShootZ >= LMid.ceilingheight)) then
      begin
        result := false;
        exit;
      end;
    end;
  end;

  // hit thing
  // position a bit closer
  LFrac := AIntr.frac - TEngineFixedRoutines.FixedDiv(10 * FRACUNIT, TMapAim.AttackRange);

  LX := TMapUtilRoutines.trace.x + TEngineFixedRoutines.FixedMul(TMapUtilRoutines.trace.dx, LFrac);
  LY := TMapUtilRoutines.trace.y + TEngineFixedRoutines.FixedMul(TMapUtilRoutines.trace.dy, LFrac);
  LZ := TMapAim.ShootZ + TEngineFixedRoutines.FixedMul(TMapAim.AimSlope, TEngineFixedRoutines.FixedMul(LFrac, TMapAim.AttackRange));

  // Puff or blood, and the damage: never goes any farther
  result := TMapGameRules.ShotHitsThing(AIntr, LTh, LX, LY, LZ);
end;

//==============================================================================
//
// P_AimLineAttack
//
//==============================================================================
class function TMapBaseRoutines.P_AimLineAttack(AT1: Pmobj_t; AAngle: angle_t; ADistance: fixed_t; AMask2_ex: integer = 0): fixed_t;
var
  LX2: fixed_t;
  LY2: fixed_t;
begin
{$IFDEF FPC}
  AAngle := TDelphiRoutines._SHRW(AAngle, ANGLETOFINESHIFT);
{$ELSE}
  AAngle := AAngle shr ANGLETOFINESHIFT;
{$ENDIF}
  TMapAim.ShootThing := AT1;

  LX2 := AT1.x + TEngineFixedRoutines.FixedInt(ADistance) * TEngineTableRoutines.finecosine[AAngle];
  LY2 := AT1.y + TEngineFixedRoutines.FixedInt(ADistance) * TEngineTableRoutines.finesine[AAngle];
  TMapAim.ShootZ := TMapGameRules.AimOriginZ(AT1);

  // can't shoot outside view angles
  TMapAim.TopSlope := (100 * FRACUNIT) div 160;
  TMapAim.BottomSlope := -TMapAim.TopSlope; // JVAL

  TMapAim.AttackRange := ADistance;
  TMapAim.LineTarget := nil;

  // killough 8/2/98: prevent friends from aiming at friends
  TMapAim.AimFlagsMask2Ex := AMask2_ex;

  TMapUtilRoutines.P_PathTraverse(AT1.x, AT1.y, LX2, LY2, PT_ADDLINES or PT_ADDTHINGS, TMapBaseRoutines.PTR_AimTraverse);

  if Assigned(TMapAim.LineTarget) then
    result := TMapAim.AimSlope
  else
    result := TMapGameRules.NoTargetSlope(AT1);
end;

//==============================================================================
//
// P_LineAttack
// If damage == 0, it is just a test trace
// that will leave TMapAim.LineTarget set.
//
//==============================================================================
class procedure TMapBaseRoutines.P_LineAttack(AT1: Pmobj_t; AAngle: angle_t;
  ADistance: fixed_t; ASlope: fixed_t; ADamage: integer);
var
  LX2: fixed_t;
  LY2: fixed_t;
begin
{$IFDEF FPC}
  AAngle := TDelphiRoutines._SHRW(AAngle, ANGLETOFINESHIFT);
{$ELSE}
  AAngle := AAngle shr ANGLETOFINESHIFT;
{$ENDIF}
  TMapAim.ShootThing := AT1;
  TMapAim.Damage := ADamage;
  LX2 := AT1.x + TEngineFixedRoutines.FixedInt(ADistance) * TEngineTableRoutines.finecosine[AAngle];
  LY2 := AT1.y + TEngineFixedRoutines.FixedInt(ADistance) * TEngineTableRoutines.finesine[AAngle];
  TMapAim.ShootZ := TMapGameRules.AttackOriginZ(AT1);
  TMapAim.AttackRange := ADistance;
  TMapAim.AimSlope := ASlope;

  if TMapUtilRoutines.P_PathTraverse(AT1.x, AT1.y, LX2, LY2, TMapGameRules.LineAttackFlags(ADamage), TMapBaseRoutines.PTR_ShootTraverse) then
    TMapGameRules.LineAttackMissed(AT1, LX2, LY2, ASlope, ADistance);
end;

//
// USE LINES
//
//==============================================================================
//
// PTR_UseTraverse
//
//==============================================================================
class function TMapBaseRoutines.PTR_UseTraverse(AIntr: Pintercept_t): boolean;
var
  LSide: integer;
  LLi: Pline_t;
begin
  LSide := TMapUtilRoutines.P_PointOnLineSide(TMapUse.Thing.x, TMapUse.Thing.y, AIntr.d.line);
  LLi := AIntr.d.line;

  if LLi.flags and ML_TRIGGERSCRIPTS <> 0 then
    if TMapUse.Thing.flags2_ex and MF2_EX_DONTRUNSCRIPTS = 0 then
      TScriptMainRoutines.PS_EventUseLine(TMapUse.Thing, TDelphiRoutines.pDiff(LLi, TSetupBaseRoutines.lines, SizeOf(line_t)), LSide);

  if LLi.special = 0 then
  begin
    TMapUtilRoutines.P_LineOpening(LLi, true);
    if TMapUtilRoutines.openrange <= 0 then
    begin
      TMapGameRules.UseBlockedByWall(TMapUse.Thing);
      // can't use through a wall
      result := false;
      exit;
    end;
    TMapGameRules.UseNonSpecialLine(TMapUse.Thing);
    // not a special line, but keep checking
    result := true;
    exit;
  end;

  result := TMapGameRules.UseSpecialLine(TMapUse.Thing, LLi, LSide);
end;

//==============================================================================
// PTR_UseThingTraverse
//
// JVAL: mobjs interaction
//
//==============================================================================
class function TMapBaseRoutines.PTR_UseThingTraverse(AIntr: Pintercept_t): boolean;
var
  LMobj: Pmobj_t;
  LP: Pplayer_t;
begin
  if AIntr.isaline then
    if AIntr.d.line.flags and ML_TWOSIDED <> 0 then
    begin
      TMapUtilRoutines.P_LineOpening(AIntr.d.line, true);
      if TMapUtilRoutines.openrange <= 0 then
      begin
        // can't use through a wall
        result := false;
        Exit;
      end;
      // not a special line, but keep checking
      result := true;
      Exit;
    end
    else
    begin
      result := True;
      exit;
    end;

  LMobj := AIntr.d.thing;
  if LMobj.health <= 0 then
  begin
    result := true;
    exit;
  end;
  if LMobj.flags2_ex and MF2_EX_INTERACTIVE = 0 then
  begin
    result := true;
    exit;
  end;
  if LMobj.info.interactstate <= 0 then
  begin
    result := true;
    exit;
  end;
  // Height.
  if (TMapUse.Thing.z >= LMobj.z + LMobj.height) or
     (TMapUse.Thing.z + TMapUse.Thing.height <= LMobj.z) then
  begin
    result := true;
    exit;
  end;
  LMobj.target := TMapUse.Thing;
  TMobjBaseRoutines.P_SetMobjState(LMobj, statenum_t(LMobj.info.interactstate));
  LP := TMapUse.Thing.player;
  if Assigned(LP) then
    if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
      LP.nextfire := TTickState.LevelTime + TICRATE div 2;
  result := false;
end;

//==============================================================================
//
// P_UseLines
// Looks for special lines in front of the player to activate.
//
//==============================================================================
class procedure TMapBaseRoutines.P_UseLines(APlayer: Pplayer_t);
var
  LAngle: angle_t;
  LX1: fixed_t;
  LY1: fixed_t;
  LX2: fixed_t;
  LY2: fixed_t;
begin
  TMapUse.Thing := APlayer.mo;

{$IFDEF FPC}
  LAngle := TDelphiRoutines._SHRW(APlayer.mo.angle, ANGLETOFINESHIFT);
{$ELSE}
  LAngle := APlayer.mo.angle shr ANGLETOFINESHIFT;
{$ENDIF}

  LX1 := APlayer.mo.x;
  LY1 := APlayer.mo.y;

  // JVAL: mobjs interaction!
  LX2 := LX1 + USETHINGRANGEINT * TEngineTableRoutines.finecosine[LAngle];
  LY2 := LY1 + USETHINGRANGEINT * TEngineTableRoutines.finesine[LAngle];
  TMapUtilRoutines.P_PathTraverse(LX1, LY1, LX2, LY2, PT_ADDLINES or PT_ADDTHINGS, TMapBaseRoutines.PTR_UseThingTraverse);

  LX2 := LX1 + USERANGEINT * TEngineTableRoutines.finecosine[LAngle];
  LY2 := LY1 + USERANGEINT * TEngineTableRoutines.finesine[LAngle];

  TMapUtilRoutines.P_PathTraverse(LX1, LY1, LX2, LY2, PT_ADDLINES, TMapBaseRoutines.PTR_UseTraverse);
end;

//
// RADIUS ATTACK
//
//==============================================================================
//
// PIT_RadiusAttack
// "TMapBlast.Source" is the creature
// that caused the explosion at "TMapBlast.Spot".
//
//==============================================================================
class function TMapBaseRoutines.PIT_RadiusAttack(AThing: Pmobj_t): boolean;
var
  LDx: fixed_t;
  LDy: fixed_t;
  LDist: fixed_t;
begin
  if AThing.flags and MF_SHOOTABLE = 0 then
  begin
    result := true;
    exit;
  end;

  if TCommonFriendActions.P_SplashImmune(AThing, TMapBlast.Spot) then
  begin
    result := true;
    exit;
  end;

  // The bosses of the game take no damage from concussion.
  if TMapGameRules.IsConcussionProof(AThing) then
  begin
    result := true;
    exit;
  end;

  // Other bosses
  if AThing.flags_ex and MF_EX_BOSS <> 0 then
  begin
    result := true;
    exit;
  end;

  if AThing.flags_ex and MF_EX_NORADIUSDMG <> 0 then
  begin
    if Assigned(TMapBlast.Source) then
    begin
      if TMapBlast.Source.flags4_ex and MF4_EX_FORCERADIUSDMG = 0 then
      begin
        result := true;
        exit;
      end;
    end
    else
    begin
      result := true;
      exit;
    end;
  end;

  if TMapGameRules.OutOfBlast(AThing, TMapBlast.Spot, TMapBlast.Source) then
  begin
    result := true;
    exit;
  end;

  if Assigned(TMapBlast.Source) then
  begin
    if TMapBlast.Source.flags3_ex and MF3_EX_FREEZEDAMAGE <> 0 then
      if AThing.flags3_ex and MF3_EX_NOFREEZEDAMAGE <> 0 then
      begin
        result := true;
        exit;
      end;

    if TMapBlast.Source.flags3_ex and MF3_EX_FLAMEDAMAGE <> 0 then
      if AThing.flags3_ex and MF3_EX_NOFLAMEDAMAGE <> 0 then
      begin
        result := true;
        exit;
      end;

    if not Assigned(AThing.player) then
      if TMapBlast.Source.info.doomednum > 0 then
      begin
        if TMapBlast.Source.flags_ex and MF_EX_DONTHURTSPECIES <> 0 then
          if TInfoCommonRoutines.Info_GetInheritance(AThing.info) = TInfoCommonRoutines.Info_GetInheritance(TMapBlast.Source.info) then
          begin
            result := true;
            exit;
          end;
      end;
  end;

  LDx := abs(AThing.x - TMapBlast.Spot.x);
  LDy := abs(AThing.y - TMapBlast.Spot.y);

  if LDx > LDy then
    LDist := LDx
  else
    LDist := LDy;
  LDist := TEngineFixedRoutines.FixedInt(LDist - AThing.radius);

  if LDist < 0 then
    LDist := 0;

  if LDist >= TMapBlast.Damage then
  begin
    result := true; // out of range
    exit;
  end;

  if TSightRoutines.P_CheckSight(AThing, TMapBlast.Spot) then
  begin
    // must be in direct path
    TInteractionRoutines.P_DamageMobj(AThing, TMapBlast.Spot, TMapBlast.Source, TMapGameRules.BlastDamage(AThing, TMapBlast.Damage, LDist));
  end;

  result := true;
end;

//==============================================================================
//
// P_RadiusAttack
// Source is the creature that caused the explosion at spot.
//
//==============================================================================
class procedure TMapBaseRoutines.P_RadiusAttack(ASpot: Pmobj_t; ASource: Pmobj_t; const ADamage: integer;
  const ADistance: integer = 0; const ADmsource: boolean = true);
var
  LX: integer;
  LY: integer;
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;
  LDist: fixed_t;
begin
  LDist := (ADamage + MAXRADIUS) * FRACUNIT;
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(ASpot.y) + int64(LDist) - int64(TSetupBaseRoutines.bmaporgy));
    LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(ASpot.y) - int64(LDist) - int64(TSetupBaseRoutines.bmaporgy));
    LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(ASpot.x) + int64(LDist) - int64(TSetupBaseRoutines.bmaporgx));
    LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(ASpot.x) - int64(LDist) - int64(TSetupBaseRoutines.bmaporgx));
  end
  else
  begin
    LYh := TEngineMapBlockRoutines.MapBlockInt(ASpot.y + LDist - TSetupBaseRoutines.bmaporgy);
    LYl := TEngineMapBlockRoutines.MapBlockInt(ASpot.y - LDist - TSetupBaseRoutines.bmaporgy);
    LXh := TEngineMapBlockRoutines.MapBlockInt(ASpot.x + LDist - TSetupBaseRoutines.bmaporgx);
    LXl := TEngineMapBlockRoutines.MapBlockInt(ASpot.x - LDist - TSetupBaseRoutines.bmaporgx);
  end;

  TMapBlast.Spot := ASpot;
  TMapBlast.Source := ASource;
  TMapBlast.Damage := ADamage;
  TMapGameRules.SetBlastExtent(ADistance, ADmsource);

  for LY := LYl to LYh do
    for LX := LXl to LXh do
      TMapUtilRoutines.P_BlockThingsIterator(LX, LY, TMapBaseRoutines.PIT_RadiusAttack);

  TMapGameRules.AfterRadiusAttack(ASpot, LDist);
end;

//==============================================================================
// P_RadiusAttackEx
//
// P_RadiusAttack
// Source is the creature that caused the explosion at spot.
//
//==============================================================================
class procedure TMapBaseRoutines.P_RadiusAttackEx(ASpot: Pmobj_t; ASource: Pmobj_t; const ADamage, ADistance: integer);
var
  LX: integer;
  LY: integer;
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;
  LDist: fixed_t;
begin
  LDist := ADistance * FRACUNIT;
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(ASpot.y) + int64(LDist) - int64(TSetupBaseRoutines.bmaporgy));
    LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(ASpot.y) - int64(LDist) - int64(TSetupBaseRoutines.bmaporgy));
    LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(ASpot.x) + int64(LDist) - int64(TSetupBaseRoutines.bmaporgx));
    LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(ASpot.x) - int64(LDist) - int64(TSetupBaseRoutines.bmaporgx));
  end
  else
  begin
    LYh := TEngineMapBlockRoutines.MapBlockInt(ASpot.y + LDist - TSetupBaseRoutines.bmaporgy);
    LYl := TEngineMapBlockRoutines.MapBlockInt(ASpot.y - LDist - TSetupBaseRoutines.bmaporgy);
    LXh := TEngineMapBlockRoutines.MapBlockInt(ASpot.x + LDist - TSetupBaseRoutines.bmaporgx);
    LXl := TEngineMapBlockRoutines.MapBlockInt(ASpot.x - LDist - TSetupBaseRoutines.bmaporgx);
  end;

  TMapBlast.Spot := ASpot;
  TMapBlast.Source := ASource;
  TMapBlast.Damage := ADamage;

  for LY := LYl to LYh do
    for LX := LXl to LXh do
      TMapUtilRoutines.P_BlockThingsIterator(LX, LY, TMapBaseRoutines.PIT_RadiusAttack);

  TMapGameRules.AfterRadiusAttack(ASpot, LDist);
end;

//==============================================================================
//
// PIT_RadiusAttackPlayer
//
//==============================================================================
class function TMapBaseRoutines.PIT_RadiusAttackPlayer(AThing: Pmobj_t): boolean;
var
  LDx: fixed_t;
  LDy: fixed_t;
  LDist: fixed_t;
  LCl: fixed_t;
  LDamage: integer;
begin
  if not Assigned(AThing.player) then
  begin
    result := true;
    exit;
  end;

  if TCommonFriendActions.P_SplashImmune(AThing, TMapBlast.Spot) then
  begin
    result := true;
    exit;
  end;

  LDx := abs(AThing.x - TMapBlast.Spot.x);
  LDy := abs(AThing.y - TMapBlast.Spot.y);

  if LDx > LDy then
    LDist := LDx
  else
    LDist := LDy;
  LDist := TEngineFixedRoutines.FixedInt(LDist - AThing.radius);

  if LDist < 0 then
    LDist := 0;

  if LDist >= TMapBlast.Radius then
  begin
    result := true; // out of range
    exit;
  end;

  if AThing.flags_ex and MF_EX_NORADIUSDMG <> 0 then
  begin
    if Assigned(TMapBlast.Source) then
    begin
      if TMapBlast.Source.flags4_ex and MF4_EX_FORCERADIUSDMG = 0 then
      begin
        result := true;
        exit;
      end;
    end
    else
    begin
      result := true;
      exit;
    end;
  end;

  if TMapBlast.Source.flags3_ex and MF3_EX_FREEZEDAMAGE <> 0 then
    if AThing.flags3_ex and MF3_EX_NOFREEZEDAMAGE <> 0 then
    begin
      result := true;
      exit;
    end;

  if TMapBlast.Source.flags3_ex and MF3_EX_FLAMEDAMAGE <> 0 then
    if AThing.flags3_ex and MF3_EX_NOFLAMEDAMAGE <> 0 then
    begin
      result := true;
      exit;
    end;

  if TSightRoutines.P_CheckSight(AThing, TMapBlast.Spot) then
  begin
    // must be in direct path
    if TMapBlast.Radius = 0 then
      TInteractionRoutines.P_DamageMobj(AThing, TMapBlast.Spot, TMapBlast.Source, TMapBlast.Damage)
    else
    begin
      LCl := TEngineFixedRoutines.FixedDiv((TMapBlast.Radius - LDist) * FRACUNIT, TMapBlast.Radius * FRACUNIT);
      LDamage := TEngineFixedRoutines.FixedInt(TEngineFixedRoutines.FixedMul(TMapBlast.Damage * FRACUNIT, LCl));
      if LDamage < 1 then
        LDamage := 1;
      TInteractionRoutines.P_DamageMobj(AThing, TMapBlast.Spot, TMapBlast.Source, LDamage);
    end;
  end;

  result := true;
end;

//==============================================================================
//
// P_RadiusAttackPlayer
//
//==============================================================================
class procedure TMapBaseRoutines.P_RadiusAttackPlayer(ASpot: Pmobj_t; ASource: Pmobj_t; const ADamage, ADistance: integer);
var
  LX: integer;
  LY: integer;
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;
  LDist: fixed_t;
begin
  LDist := ADistance * FRACUNIT;
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(ASpot.y) + int64(LDist) - int64(TSetupBaseRoutines.bmaporgy));
    LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(ASpot.y) - int64(LDist) - int64(TSetupBaseRoutines.bmaporgy));
    LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(ASpot.x) + int64(LDist) - int64(TSetupBaseRoutines.bmaporgx));
    LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(ASpot.x) - int64(LDist) - int64(TSetupBaseRoutines.bmaporgx));
  end
  else
  begin
    LYh := TEngineMapBlockRoutines.MapBlockInt(ASpot.y + LDist - TSetupBaseRoutines.bmaporgy);
    LYl := TEngineMapBlockRoutines.MapBlockInt(ASpot.y - LDist - TSetupBaseRoutines.bmaporgy);
    LXh := TEngineMapBlockRoutines.MapBlockInt(ASpot.x + LDist - TSetupBaseRoutines.bmaporgx);
    LXl := TEngineMapBlockRoutines.MapBlockInt(ASpot.x - LDist - TSetupBaseRoutines.bmaporgx);
  end;

  TMapBlast.Spot := ASpot;
  TMapBlast.Source := ASource;
  TMapBlast.Damage := ADamage;
  TMapBlast.Radius := ADistance;

  for LY := LYl to LYh do
    for LX := LXl to LXh do
      TMapUtilRoutines.P_BlockThingsIterator(LX, LY, TMapBaseRoutines.PIT_RadiusAttackPlayer);
end;

//
// SECTOR HEIGHT CHANGING
// After modifying a sectors floor or ceiling height,
// call this routine to adjust the positions
// of all things that touch the sector.
//
// If anything doesn't fit anymore, true will be returned.
// If crunch is true, they will take damage
//  as they are being crushed.
// If Crunch is false, you should set the sector height back
//  the way it was and call P_ChangeSector again
//  to undo the changes.
//

//==============================================================================
//
// PIT_ChangeSector
//
//==============================================================================
class function TMapBaseRoutines.PIT_ChangeSector(AThing: Pmobj_t): boolean;
begin
  if P_ThingHeightClip(AThing) then
  begin
    // keep checking
    result := true;
    exit;
  end;

  // JVAL: 20200329 - New flag, can not be crushed by sector
  if AThing.flags3_ex and MF3_EX_NOCRUSH <> 0 then
  begin
    result := true;
    exit;
  end;

  // crunch bodies to giblets
  if TMapGameRules.IsCrushedBody(AThing) then
  begin
    result := TMapGameRules.CrunchBody(AThing);
    exit;
  end;

  // crunch dropped items
  if TMapGameRules.IsDroppedItem(AThing) then
  begin
    TMobjBaseRoutines.P_RemoveMobj(AThing);

    // keep checking
    result := true;
    exit;
  end;

  if AThing.flags and MF_SHOOTABLE = 0 then
  begin
    // assume it is bloody gibs or something
    result := true;
    exit;
  end;

  TMapCheck.NoFit := true;

  if TMapCheck.CrushChange and (TTickState.LevelTime and 3 = 0) then
  begin
    TInteractionRoutines.P_DamageMobj(AThing, nil, nil, TMapGameRules.CrushDamage);

    TMapGameRules.CrushBlood(AThing);
  end;

  // keep checking (crush other things)
  result := true;
end;
//==============================================================================
// P_DoChangeSector
//
// P_ChangeSector
//
//==============================================================================
class procedure TMapBaseRoutines.P_DoChangeSector(ASector: Psector_t; ACrunch: boolean);
var
  LX: integer;
  LY: integer;
  LPbox: PIntegerArray;
begin
  // The games with the lists of the things of a sector (Boom) walk those lists, out of the
  // compatibility mode; the others, and the compatibility mode, walk the blockmap
  if not TMapGameRules.ChangeSectorByThingList(ASector) then
  begin
    // re-check heights for all things near the moving sector
    LPbox := @ASector.blockbox;
    for LX := LPbox[BOX_LEFT] to LPbox[BOX_RIGHT] do
      for LY := LPbox[BOX_BOTTOM] to LPbox[BOX_TOP] do
        TMapUtilRoutines.P_BlockThingsIterator(LX, LY, TMapBaseRoutines.PIT_ChangeSector);
  end;
end;

//==============================================================================
//
// P_ChangeSector
//
//==============================================================================
class function TMapBaseRoutines.P_ChangeSector(ASector: Psector_t; ACrunch: boolean): boolean;
var
  LI: integer;
begin
  TMapCheck.NoFit := false;
  TMapCheck.CrushChange := ACrunch;

  if (TGameRoutines.G_PlayingEngineVersion >= TMapGameRules.SlopesVersion) and (ASector.num_saffectees > 0) then
  begin
    for LI := 0 to ASector.num_saffectees - 1 do
      TMapBaseRoutines.P_DoChangeSector(@TSetupBaseRoutines.sectors[ASector.saffectees[LI]], ACrunch);
  end
  else
    TMapBaseRoutines.P_DoChangeSector(ASector, ACrunch);

  result := TMapCheck.NoFit;
end;

//==============================================================================
// P_SectorJumpOverhead
//
// JVAL Allow jumps in sectors with sky ceiling.... (7/8/2007)
//
//==============================================================================
class function TMapBaseRoutines.P_SectorJumpOverhead(const ASector: Psector_t; const APlayer: Pplayer_t = nil): integer;
begin
  // JVAL: 3d floors
  if ASector.midsec >= 0 then
  begin
    result := 0;
    Exit;
  end;

  if ASector.ceilingpic = TRendererSky.skyflatnum then
  begin
    if Assigned(APlayer) then
      if TMapGameRules.HasFlightPower(APlayer) then
      begin
        result := 0;
        exit;
      end;
    if not TGameRoutines.G_NeedsCompatibilityMode then
    begin
      // JVAL: 20200107 - No just overhead for version > 205
      if TGameRoutines.G_PlayingEngineVersion <= VERSION204 then
        result := 128 * FRACUNIT
      else
        result := 0;
      exit;
    end;
  end;
  result := 0;
end;

//==============================================================================
//
// FUNC P_TestMobjLocation
//
// Returns true if the mobj is not blocked by anything at its current
// location, otherwise returns false.
//
//
//==============================================================================
class function TMapBaseRoutines.P_TestMobjLocation(AMobj: Pmobj_t): boolean;
var
  LFlags: integer;
begin
  LFlags := TMapGameRules.SuspendPickup(AMobj);
  if P_CheckPosition(AMobj, AMobj.x, AMobj.y) then
  begin // XY is ok, now check Z
    TMapGameRules.RestorePickup(AMobj, LFlags);
    if (AMobj.z < AMobj.floorz) or
       (AMobj.z + AMobj.height > AMobj.ceilingz) then
    begin // Bad Z
      result := false;
      exit;
    end;
    result := true;
    exit;
  end;
  TMapGameRules.RestorePickup(AMobj, LFlags);
  result := false;
end;

end.
