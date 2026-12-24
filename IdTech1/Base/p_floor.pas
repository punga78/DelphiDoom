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
//  Floor animation: raising stairs.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_floor;

{$I Doom32.inc}

interface

uses
  z_zone,
  DelphiDoom.Engine.World.SectorSearch,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  m_fixed,
  r_defs,
  s_sound,
  sounddata;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TFloorRoutines = class sealed
  public
    //==============================================================================
    // T_MovePlane
    //
    // FLOORS
    //
    //==============================================================================
    /// <summary>
    ///   Moves the floor (floorOrCeiling 0) or ceiling (1) of a sector by speed toward dest in the given direction,
    ///   using the floor plane rules, and crushes things when crush is set. Returns ok while moving, pastdest when
    ///   the destination was reached and crushed when a thing blocks the plane.
    /// </summary>
    class function T_MovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
      ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e; static;

    //==============================================================================
    //
    // T_MoveFloor
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of a floor mover: moves the sector floor with T_MovePlane and plays sfx_stnmov every eighth
    ///   tic. On arrival it clears floordata, applies the special and texture transfers of the floor kind, removes
    ///   the thinker, releases the stair lock chain of generalized stairs and plays sfx_pstop.
    /// </summary>
    class procedure T_MoveFloor(AFloor: Pfloormove_t); static;

    //==============================================================================
    //
    // T_MoveElevator
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of an elevator: moves floor and ceiling of the sector together toward their destinations
    ///   (the order depends on the direction, and the second plane moves only if the first was not blocked). Plays
    ///   sfx_stnmov every eighth tic; when the destination is reached it clears floordata and ceilingdata, removes
    ///   the thinker and plays sfx_pstop.
    /// </summary>
    class procedure T_MoveElevator(AElevator: Pelevator_t); static;

    //==============================================================================
    //
    // EV_DoFloor
    //
    //==============================================================================
    /// <summary>
    ///   Starts a floor thinker (T_MoveFloor) of kind floortype in every sector with the tag of the line that is not
    ///   already moving. Direction, speed, destination height and the texture and special to copy come from the floor
    ///   plan of the kind and from neighbouring sectors. Returns 1 if at least one sector was started, otherwise 0.
    /// </summary>
    class function EV_DoFloor(ALine: Pline_t; AFloortype: floor_e): integer; static;

    //==============================================================================
    //
    // EV_BuildStairs
    //
    //==============================================================================
    /// <summary>
    ///   Starts a staircase from every sector tagged like the line that is not moving: raises the first sector, then
    ///   follows the two sided lines to the neighbour sectors with the same floor texture and gives each one a floor
    ///   thinker with a destination one step higher. Speed, step size and crushing depend on the stair kind and on
    ///   the game. Returns 1 if a sector was started.
    /// </summary>
    class function EV_BuildStairs(ALine: Pline_t; AType: stair_e): integer; static;

    //==============================================================================
    //
    // EV_DoDonut
    //
    //==============================================================================
    /// <summary>
    ///   Donut special: for every tagged pillar sector it raises the surrounding pool sector to the floor height and
    ///   texture of the next sector outside the pool while lowering the pillar to the same height, using two floor
    ///   thinkers at half the normal floor speed. With the modern engine option it uses the corrected version that
    ///   checks that the pool and the pillar are not already moving. Returns 1 if a donut was started.
    /// </summary>
    class function EV_DoDonut(ALine: Pline_t): integer; static;

    //==============================================================================
    //
    // EV_DoChange
    //
    //==============================================================================
    /// <summary>
    ///   Changes the floor texture and special of every sector with the tag of the line without moving it:
    ///   trigChangeOnly copies them from the front sector of the line, numChangeOnly from the model sector found for
    ///   the current floor height (nothing changes if there is none). Returns 1 if any sector was found.
    /// </summary>
    class function EV_DoChange(ALine: Pline_t; AChangetype: change_e): integer; static;

    //==============================================================================
    //
    // EV_DoElevator
    //
    //==============================================================================
    /// <summary>
    ///   Starts an elevator thinker (T_MoveElevator) in every tagged sector whose floor and ceiling are both idle.
    ///   The kind sets the direction and the destination: next lower floor, next higher floor, or the floor height of
    ///   the front sector of the line; the ceiling keeps its distance from the floor. Returns 1 if any elevator was
    ///   created.
    /// </summary>
    class function EV_DoElevator(ALine: Pline_t; AElevtype: elevator_e): integer; static;
  end;

implementation

uses
  d_delphi,
  doomdata,
  p_map,
  p_tick,
  p_setup,
  p_slopes,
  r_data,
  DelphiDoom.Thinkers.Plane.Types,
  DelphiDoom.Thinkers.Floor.Types,
  DelphiDoom.Thinkers.Floor.Machine,
  DelphiDoom.Engine.Plane.Services,
  DelphiDoom.Engine.Floor.Thinker;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TFloorLocalRoutines = class sealed
  public
    class function EV_DoDonut2(ALine: Pline_t): integer; static;
  end;

//==============================================================================
// T_MovePlane
//
// Move a plane (floor or ceiling) and check for crushing
//
//==============================================================================
class function TFloorRoutines.T_MovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e;
begin
  case PlaneMove(ASector, ASpeed, ADest, ACrush, AFloorOrCeiling, ADirection,
    TFloorThinkerRoutines.FloorPlaneRules) of
    TPlaneMoveResult.Crushed:
      result := crushed;
    TPlaneMoveResult.PastDest:
      result := pastdest;
  else
    result := ok;
  end;
end;

//==============================================================================
// T_MoveFloor
//
// MOVE A FLOOR TO IT'S DESTINATION (UP OR DOWN)
//
//==============================================================================
class procedure TFloorRoutines.T_MoveFloor(AFloor: Pfloormove_t);
var
  LRes: result_e;
  LSec: Psector_t;
  LActions: TFloorActions;
begin
  LRes := T_MovePlane(AFloor.sector, AFloor.speed, AFloor.floordestheight,
            AFloor.crush, 0, AFloor.direction);

  if TTickState.LevelTime and 7 = 0 then
    TSoundRoutines.S_StartSound(@AFloor.sector.soundorg, Ord(sfx_stnmov));

  if LRes = pastdest then
  begin
    AFloor.sector.floordata := nil;

    // what the kind of the floor changes in its sector (TFloorMachine, IdTech1\Thinkers)
    LActions := TFloorMachine.Arrival(TFloorThinkerRoutines.FloorKindOf(AFloor._type), AFloor.direction);
    if LActions <> [] then
    begin
      if TFloorAction.TransferSpecial in LActions then
        AFloor.sector.special := AFloor.newspecial;
      //jff add to fix bug in special transfers from changes
      if TFloorAction.TransferOldSpecial in LActions then
        AFloor.sector.oldspecial := AFloor.oldspecial;
      if TFloorAction.ChangeTexture in LActions then
        AFloor.sector.floorpic := AFloor.texture;
    end;

    AFloor.sector.floordata := nil;
    TTickRoutines.P_RemoveThinker(@AFloor.thinker);

    //jff 2/26/98 implement stair retrigger lockout while still building
    // note this only applies to the retriggerable generalized stairs

    if AFloor.sector.stairlock = -2 then // if this sector is stairlocked
    begin
       LSec := AFloor.sector;
        LSec.stairlock := -1;              // thinker done, promote lock to -1

      while (LSec.prevsec <> -1) and (TSetupBaseRoutines.sectors[LSec.prevsec].stairlock <> -2) do
        LSec := @TSetupBaseRoutines.sectors[LSec.prevsec]; // search for a non-done thinker
      if LSec.prevsec = -1 then           // if all thinkers previous are done
      begin
        LSec := AFloor.sector;          // search forward
        while (LSec.nextsec <> -1) and (TSetupBaseRoutines.sectors[LSec.nextsec].stairlock <> -2) do
          LSec := @TSetupBaseRoutines.sectors[LSec.nextsec];
        if LSec.nextsec = -1 then         // if all thinkers ahead are done too
        begin
          while LSec.prevsec <> -1 do    // clear all locks
          begin
            LSec.stairlock := 0;
            LSec := @TSetupBaseRoutines.sectors[LSec.prevsec];
          end;
          LSec.stairlock := 0;
        end;
      end;
    end;

    TSoundRoutines.S_StartSound(@AFloor.sector.soundorg, Ord(sfx_pstop));
  end;
end;

//==============================================================================
//
// T_MoveElevator
//
// Move an elevator to it's destination (up or down)
// Called once per tick for each moving floor.
//
// Passed an elevator_t structure that contains all pertinent info about the
// move. See P_SPEC.H for fields.
// No return.
//
// jff 02/22/98 added to support parallel floor/ceiling motion
//
//==============================================================================
class procedure TFloorRoutines.T_MoveElevator(AElevator: Pelevator_t);
var
  LRes: result_e;
begin
  if AElevator.direction < 0 then      // moving down
  begin
    LRes := T_MovePlane             //jff 4/7/98 reverse order of ceiling/floor
    (
      AElevator.sector,
      AElevator.speed,
      AElevator.ceilingdestheight,
      false,
      1,                          // move floor
      AElevator.direction
    );
    if (LRes = ok) or (LRes = pastdest) then// jff 4/7/98 don't move ceil if blocked
      T_MovePlane
      (
        AElevator.sector,
        AElevator.speed,
        AElevator.floordestheight,
        false,
        0,                        // move ceiling
        AElevator.direction
      );
  end
  else // up
  begin
    LRes := T_MovePlane             //jff 4/7/98 reverse order of ceiling/floor
    (
      AElevator.sector,
      AElevator.speed,
      AElevator.floordestheight,
      false,
      0,                          // move ceiling
      AElevator.direction
    );
    if (LRes = ok) or (LRes = pastdest) then // jff 4/7/98 don't move floor if blocked
      T_MovePlane
      (
        AElevator.sector,
        AElevator.speed,
        AElevator.ceilingdestheight,
        false,
        1,                        // move floor
        AElevator.direction
      );
  end;

  // make floor move sound
  if TTickState.LevelTime and 7 = 0 then
    TSoundRoutines.S_StartSound(@AElevator.sector.soundorg, Ord(sfx_stnmov));

  if LRes = pastdest then            // if destination height acheived
  begin
    AElevator.sector.floordata := nil;     //jff 2/22/98
    AElevator.sector.ceilingdata := nil;   //jff 2/22/98
    TTickRoutines.P_RemoveThinker(@AElevator.thinker);    // remove elevator from actives

    // make floor stop sound
    TSoundRoutines.S_StartSound(@AElevator.sector.soundorg, Ord(sfx_pstop));
  end;
end;

//==============================================================================
// EV_DoFloor
//
// HANDLE FLOOR TYPES
//
//==============================================================================
class function TFloorRoutines.EV_DoFloor(ALine: Pline_t; AFloortype: floor_e): integer;
var
  LSecnum: integer;
  LI: integer;
  LSec: Psector_t;
  LFloor: Pfloormove_t;
  LMinsize: integer;
  LSide: Pside_t;
  LKind: TFloorKind;
  LProfile: TFloorProfile;
  LPlan: TFloorPlan;
  LModern: boolean;
  LNeighbor: fixed_t;
begin
  LSecnum := -1;
  result := 0;
  LKind := TFloorThinkerRoutines.FloorKindOf(AFloortype);
  LProfile := FloorProfile;
  repeat
    LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, LSecnum);
    if LSecnum < 0 then
      exit;

    LSec := @TSetupBaseRoutines.sectors[LSecnum];

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if TSectorSearchRoutines.P_SectorActive(floor_special, LSec) then
      continue;

    // new floor thinker
    result := 1;
    LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LFloor.thinker);
    LSec.floordata := LFloor;
    LFloor.thinker._function.acp1 := @T_MoveFloor;
    LFloor._type := AFloortype;
    LFloor.crush := false;

    // the values of the kind with the rules of the game (TFloorMachine,
    // IdTech1\Thinkers); a kind that is not made here leaves the thinker as it is
    if TFloorMachine.Plan(LKind, LPlan) then
    begin
      if LPlan.Crush then
        LFloor.crush := true;
      LFloor.direction := LPlan.Direction;
      LFloor.sector := LSec;
      LFloor.speed := LPlan.Speed;

      if LPlan.Target = TFloorTarget.ShortestTexture then
      begin
        LModern := TFloorThinkerRoutines.FloorModernEngine;
        LMinsize := TFloorMachine.TextureStartSize(LModern);
        for LI := 0 to LSec.linecount - 1 do
        begin
          if TSpecBaseRoutines.twoSided(LSecnum, LI) then
          begin
            LSide := TSpecBaseRoutines.getSide(LSecnum, LI, 0);
            if LSide.bottomtexture >= 0 then
              if TRendererData.textureheight[LSide.bottomtexture] < LMinsize then
                LMinsize := TRendererData.textureheight[LSide.bottomtexture];
            LSide := TSpecBaseRoutines.getSide(LSecnum, LI, 1);
            if LSide.bottomtexture >= 0 then
              if TRendererData.textureheight[LSide.bottomtexture] < LMinsize then
                LMinsize := TRendererData.textureheight[LSide.bottomtexture];
          end;
        end;
        LFloor.floordestheight := TFloorMachine.TextureDestination(LSec.floorheight,
          LMinsize, LModern);
      end
      else
      begin
        case LPlan.Target of
          TFloorTarget.HighestFloor:
            LNeighbor := TSpecBaseRoutines.P_FindHighestFloorSurrounding(LSec);
          TFloorTarget.LowestFloor:
            LNeighbor := TSpecBaseRoutines.P_FindLowestFloorSurrounding(LSec);
          TFloorTarget.NextLowestFloor:
            LNeighbor := TSectorSearchRoutines.P_FindNextLowestFloor(LSec, LSec.floorheight);
          TFloorTarget.NextHighestFloor:
            LNeighbor := TSpecBaseRoutines.P_FindNextHighestFloor(LSec, LSec.floorheight);
          TFloorTarget.LowestCeiling:
            LNeighbor := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec);
        else
          LNeighbor := 0;
        end;
        LFloor.floordestheight := TFloorMachine.Destination(LKind, LPlan, LSec.floorheight,
          LSec.ceilingheight, LNeighbor, LProfile);
      end;

      if LPlan.ChangeFromLine then
      begin
        LSec.floorpic := ALine.frontsector.floorpic;
        LSec.special := ALine.frontsector.special;
        //jff 3/14/98 transfer both old and new special
        if LPlan.ChangeOldSpecialToo then
          LSec.oldspecial := ALine.frontsector.oldspecial;
      end;

      if LPlan.CarriesModel then
      begin
        LFloor.texture := LSec.floorpic;

        // jff 1/24/98 make sure floor.newspecial gets initialized
        // in no surrounding sector is at floordestheight
        // -. should not affect compatibility <--
        LFloor.newspecial := LSec.special;
        //jff 3/14/98 transfer both old and new special
        LFloor.oldspecial := LSec.oldspecial;

        //jff 5/23/98 use model subroutine to unify fixes and handling
        LSec := TSectorSearchRoutines.P_FindModelFloorSector(LFloor.floordestheight, TDelphiRoutines.pDiff(LSec, TSetupBaseRoutines.sectors, SizeOf(sector_t)));
        if Assigned(LSec) then
        begin
          LFloor.texture := LSec.floorpic;
          LFloor.newspecial := LSec.special;
          //jff 3/14/98 transfer both old and new special
          LFloor.oldspecial := LSec.oldspecial;
        end;
      end;
    end;
    TSlopeRoutines.P_DynamicSlope(LSec);  // JVAL: Slopes
  until LSecnum < 0;
end;

//==============================================================================
//
// EV_DoChange
//
// Handle pure change types. These change floor texture and sector type
// by trigger or numeric model without moving the floor.
//
// The linedef causing the change and the type of change is passed
// Returns true if any sector changes
//
// jff 3/15/98 added to better support generalized sector types
//
//==============================================================================
class function TFloorRoutines.EV_DoChange(ALine: Pline_t; AChangetype: change_e): integer;
var
  LSecnum: integer;
  LSec: Psector_t;
  LSecm: Psector_t;
begin
  result := 0;
  LSecnum := -1;
  // change all sectors with the same tag as the linedef
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LSecnum) >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

    result := 1;

    // handle trigger or numeric change type
    case AChangetype of
      trigChangeOnly:
        begin
          LSec.floorpic := ALine.frontsector.floorpic;
          LSec.special := ALine.frontsector.special;
          LSec.oldspecial := ALine.frontsector.oldspecial;
        end;
      numChangeOnly:
        begin
          LSecm := TSectorSearchRoutines.P_FindModelFloorSector(LSec.floorheight,LSecnum);
          if Assigned(LSecm) then // if no model, no change
          begin
            LSec.floorpic := LSecm.floorpic;
            LSec.special := LSecm.special;
            LSec.oldspecial := LSecm.oldspecial;
          end;
        end;
    end;
  end;
end;

//==============================================================================
// EV_BuildStairs
//
// BUILD A STAIRCASE!
//
//==============================================================================
class function TFloorRoutines.EV_BuildStairs(ALine: Pline_t; AType: stair_e): integer;
var
  LSecnum: integer;
  LHeight: integer;
  LI: integer;
  LNewsecnum: integer;
  LTexture: integer;
  LOk: boolean;
  LSec: Psector_t;
  LTsec: Psector_t;
  LFloor: Pfloormove_t;
  LStairsize: fixed_t;
  LSpeed: fixed_t;
  LPlan: TStairPlan;
begin
  LSecnum := -1;
  result := 0;

  repeat
    LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, LSecnum);
    if LSecnum < 0 then
      exit;

    LSec := @TSetupBaseRoutines.sectors[LSecnum];

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if TSectorSearchRoutines.P_SectorActive(floor_special, LSec) then
      continue;

    // new floor thinker
    result := 1;
    LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
    TDelphiRoutines.ZeroMemory(LFloor, SizeOf(floormove_t));
    TTickRoutines.P_AddThinker(@LFloor.thinker);
    LSec.floordata := LFloor;
    LFloor.thinker._function.acp1 := @T_MoveFloor;
    // speed, step, direction and crushing of the kind with the rules of the
    // game and of the version of the engine (TFloorMachine, IdTech1\Thinkers)
    LPlan := TFloorMachine.StairPlan(TFloorThinkerRoutines.StairKindOf(AType), TFloorThinkerRoutines.FloorModernEngine, FloorProfile);
    LSpeed := LPlan.Speed;
    LStairsize := LPlan.StepSize;
    if LPlan.ClearFirstTag then
      LSec.tag := 0; // haleyjd 20140919: [STRIFE] clears tag of first stair sector
    LFloor.direction := LPlan.Direction;
    LFloor.sector := LSec;
    if LPlan.FirstIsStair then
      LFloor._type := buildStair;
    LFloor.crush := LPlan.FirstCrush;
    LFloor.speed := LSpeed;

    LHeight := LSec.floorheight + LStairsize;
    LFloor.floordestheight := LHeight;

    LTexture := LSec.floorpic;

    // Find next sector to raise
    // 1.  Find 2-sided line with same sector side[0]
    // 2.  Other side is the next sector to raise
    repeat
      LOk := false;
      for LI := 0 to LSec.linecount - 1 do
      begin
        if LSec.lines[LI].flags and ML_TWOSIDED = 0 then
          continue;

        LTsec := LSec.lines[LI].frontsector;
        LNewsecnum := TDelphiRoutines.pDiff(LTsec, @TSetupBaseRoutines.sectors[0], SizeOf(sector_t));

        if LSecnum <> LNewsecnum then
          continue;

        LTsec := LSec.lines[LI].backsector;
        if not Assigned(LTsec) then
          continue;
        LNewsecnum := TDelphiRoutines.pDiff(LTsec, @TSetupBaseRoutines.sectors[0], SizeOf(sector_t));

        if LTsec.floorpic <> LTexture then
          continue;

        LHeight := LHeight + LStairsize;

        if TSectorSearchRoutines.P_SectorActive(floor_special, LTsec) then
          continue;

        LSec := LTsec;
        LSecnum := LNewsecnum;
        LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
        TDelphiRoutines.ZeroMemory(LFloor, SizeOf(floormove_t));
        TTickRoutines.P_AddThinker(@LFloor.thinker);

        LSec.floordata := LFloor;
        LFloor.thinker._function.acp1 := @T_MoveFloor;
        LFloor.direction := LPlan.Direction;
        LFloor.sector := LSec;
        LFloor.speed := LSpeed;
        LFloor.floordestheight := LHeight;
        LFloor._type := buildStair;
        LFloor.crush := LPlan.NextCrush;
        LOk := true;
        break;
      end;
    until not LOk;
  until LSecnum < 0;
end;

//==============================================================================
//
// EV_DoDonut2
//
// Handle donut function: lower pillar, raise surrounding pool, both to height,
// texture and type of the sector surrounding the pool.
//
// Passed the linedef that triggered the donut
// Returns whether a thinker was created
//
//==============================================================================
class function TFloorLocalRoutines.EV_DoDonut2(ALine: Pline_t): integer;
var
  LS1: Psector_t;
  LS2: Psector_t;
  LS3: Psector_t;
  LSecnum: integer;
  LI: integer;
  LFloor: Pfloormove_t;
begin
  LSecnum := -1;
  result := 0;
  // do function on all sectors with same tag as linedef
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LSecnum) >= 0 do
  begin
    LS1 := @TSetupBaseRoutines.sectors[LSecnum];                // s1 is pillar's sector

    // do not start the donut if the pillar is already moving
    if TSectorSearchRoutines.P_SectorActive(floor_special, LS1) then //jff 2/22/98
      continue;

    LS2 := TSpecBaseRoutines.getNextSector(LS1.lines[0], LS1); // s2 is pool's sector
    if not Assigned(LS2) then                      // note lowest numbered line around
      continue;                           // pillar must be two-sided

    // do not start the donut if the pool is already moving
    if TSectorSearchRoutines.P_SectorActive(floor_special, LS2) then
      continue;

    // find a two sided line around the pool whose other side isn't the pillar
    for LI := 0 to LS2.linecount - 1 do
    begin
      //jff 3/29/98 use true two-sidedness, not the flag
      if (not Assigned(LS2.lines[LI].backsector)) or (LS2.lines[LI].backsector = LS1) then
        continue;

      result := 1; //jff 1/26/98 no donut action - no switch change on return

      LS3 := LS2.lines[LI].backsector;      // s3 is model sector for changes

      //  Spawn rising slime
      LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
      TTickRoutines.P_AddThinker(@LFloor.thinker);
      LS2.floordata := LFloor; //jff 2/22/98
      LFloor.thinker._function.acp1 := @TFloorRoutines.T_MoveFloor;
      LFloor._type := donutRaise;
      LFloor.crush := false;
      LFloor.direction := 1;
      LFloor.sector := LS2;
      LFloor.speed := FLOORSPEED div 2;
      LFloor.texture := LS3.floorpic;
      LFloor.newspecial := 0;
      LFloor.floordestheight := LS3.floorheight;

      //  Spawn lowering donut-hole pillar
      LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
      TTickRoutines.P_AddThinker (@LFloor.thinker);
      LS1.floordata := LFloor; //jff 2/22/98
      LFloor.thinker._function.acp1 := @TFloorRoutines.T_MoveFloor;
      LFloor._type := lowerFloor;
      LFloor.crush := false;
      LFloor.direction := -1;
      LFloor.sector := LS1;
      LFloor.speed := FLOORSPEED div 2;
      LFloor.floordestheight := LS3.floorheight;
      break;
    end;
  end;
end;

//==============================================================================
//
// EV_DoDonut
//
//==============================================================================
class function TFloorRoutines.EV_DoDonut(ALine: Pline_t): integer;
var
  LS1: Psector_t;
  LS2: Psector_t;
  LS3: Psector_t;
  LSecnum: integer;
  LI: integer;
  LFloor: Pfloormove_t;
begin
  if TFloorThinkerRoutines.FloorModernEngine then
  begin
    result := TFloorLocalRoutines.EV_DoDonut2(ALine);
    exit;
  end;

  result := 0;
  LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, -1);
  while LSecnum >= 0 do
  begin
    LS1 := @TSetupBaseRoutines.sectors[LSecnum];
    LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, LSecnum);

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if TSectorSearchRoutines.P_SectorActive(floor_special, LS1) then
      continue;

    LS2 := TSpecBaseRoutines.getNextSector(LS1.lines[0], LS1); // s2 is pool's sector
    if not Assigned(LS2) then
     continue;

    result := 1;
    for LI := 0 to LS2.linecount - 1 do
    begin
      if (LS2.lines[LI].flags and ML_TWOSIDED = 0) or
         (LS2.lines[LI].backsector = LS1) then
        continue;
      LS3 := LS2.lines[LI].backsector;

      //  Spawn rising slime
      LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
      TTickRoutines.P_AddThinker(@LFloor.thinker);
      LS2.floordata := LFloor;
      LFloor.thinker._function.acp1 := @T_MoveFloor;
      LFloor._type := donutRaise;
      LFloor.crush := false;
      LFloor.direction := 1;
      LFloor.sector := LS2;
      LFloor.speed := FLOORSPEED div 2;
      LFloor.texture := LS3.floorpic;
      LFloor.newspecial := 0;
      LFloor.floordestheight := LS3.floorheight;

      //  Spawn lowering donut-hole
      LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
      TTickRoutines.P_AddThinker(@LFloor.thinker);
      LS1.floordata := LFloor;
      LFloor.thinker._function.acp1 := @T_MoveFloor;
      LFloor._type := lowerFloor;
      LFloor.crush := false;
      LFloor.direction := -1;
      LFloor.sector := LS1;
      LFloor.speed := FLOORSPEED div 2;
      LFloor.floordestheight := LS3.floorheight;
      break;
    end;
  end;
end;

//==============================================================================
//
// EV_DoElevator
//
// Handle elevator linedef types
//
// Passed the linedef that triggered the elevator and the elevator action
//
// jff 2/22/98 new type to move floor and ceiling in parallel
//
//==============================================================================
class function TFloorRoutines.EV_DoElevator(ALine: Pline_t; AElevtype: elevator_e): integer;
var
  LSecnum: integer;
  LSec: Psector_t;
  LElevator: Pelevator_t;
begin
  result := 0;
  LSecnum := -1;
  // act on all sectors with the same tag as the triggering linedef
  while TSpecBaseRoutines.P_FindSectorFromLineTag2(ALine, LSecnum) >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

    // If either floor or ceiling is already activated, skip it
    if (Assigned(LSec.floordata)) or (Assigned(LSec.ceilingdata)) then //jff 2/22/98
      continue;

    // create and initialize new elevator thinker
    result := 1;
    LElevator := TZoneRoutines.Z_Malloc(SizeOf(elevator_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LElevator.thinker);
    LSec.floordata := LElevator; //jff 2/22/98
    LSec.ceilingdata := LElevator; //jff 2/22/98
    LElevator.thinker._function.acp1 := @T_MoveElevator;
    LElevator._type := AElevtype;

    // set up the fields according to the type of elevator action
    case AElevtype of
        // elevator down to next floor
      elevateDown:
        begin
          LElevator.direction := -1;
          LElevator.sector := LSec;
          LElevator.speed := ELEVATORSPEED;
          LElevator.floordestheight := TSectorSearchRoutines.P_FindNextLowestFloor(LSec,LSec.floorheight);
          LElevator.ceilingdestheight := LElevator.floordestheight + LSec.ceilingheight - LSec.floorheight;
        end;

        // elevator up to next floor
      elevateUp:
        begin
          LElevator.direction := 1;
          LElevator.sector := LSec;
          LElevator.speed := ELEVATORSPEED;
          LElevator.floordestheight := TSpecBaseRoutines.P_FindNextHighestFloor(LSec,LSec.floorheight);
          LElevator.ceilingdestheight := LElevator.floordestheight + LSec.ceilingheight - LSec.floorheight;
        end;

        // elevator to floor height of activating switch's front sector
      elevateCurrent:
        begin
          LElevator.sector := LSec;
          LElevator.speed := ELEVATORSPEED;
          LElevator.floordestheight := ALine.frontsector.floorheight;
          LElevator.ceilingdestheight := LElevator.floordestheight + LSec.ceilingheight - LSec.floorheight;
          if LElevator.floordestheight > LSec.floorheight then
            LElevator.direction := 1
          else
            LElevator.direction := -1;
        end;
    end;
  end;
end;

end.

