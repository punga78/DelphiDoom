//------------------------------------------------------------------------------
//
//  DelphiHeretic is a source port of the game Heretic and it is
//  based on original Linux Doom as published by "id Software", on
//  Heretic source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
    ///   Moves a floor or ceiling toward a destination at a speed with Heretic's crush rules; returns ok, crushed or
    ///   pastdest.
    /// </summary>
    class function T_MovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
      ACrush: boolean; AFloorOrCeiling: integer; ADirection: integer): result_e; static;

    //==============================================================================
    //
    // T_MoveFloor
    //
    //==============================================================================
    /// <summary>
    ///   Thinker of a moving floor: moves the plane, plays the movement sound every 8 tics and finishes it when the
    ///   destination is reached.
    /// </summary>
    class procedure T_MoveFloor(AFloor: Pfloormove_t); static;

    //==============================================================================
    //
    // EV_DoFloor
    //
    //==============================================================================
    /// <summary>
    ///   Starts a floor movement of the given type in every sector with the line tag; returns non-zero if any started.
    /// </summary>
    class function EV_DoFloor(ALine: Pline_t; AFloortype: floor_e): integer; static;

    //==============================================================================
    //
    // EV_BuildStairs
    //
    //==============================================================================
    /// <summary>
    ///   Builds stairs from the tagged sectors, raising adjacent sectors with the same floor texture step by step.
    /// </summary>
    class function EV_BuildStairs(ALine: Pline_t; AStep: fixed_t): integer; static;
  end;

implementation

uses
  d_delphi,
  doomdata,
  p_tick,
  p_setup,
  p_slopes,
  r_data,
  DelphiDoom.Thinkers.Plane.Types,
  DelphiDoom.Thinkers.Plane.Rules,
  DelphiDoom.Engine.Plane.Services;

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
    TPlaneRules.Heretic) of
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
begin
  LRes := T_MovePlane(AFloor.sector, AFloor.speed, AFloor.floordestheight,
            AFloor.crush, 0, AFloor.direction);

  if TTickState.LevelTime and 7 = 0 then
    TSoundRoutines.S_StartSound(@AFloor.sector.soundorg, Ord(sfx_stnmov));

  if LRes = pastdest then
  begin
    AFloor.sector.specialdata := nil;

    if AFloor._type = raiseBuildStep then
      TSoundRoutines.S_StartSound(@AFloor.sector.soundorg, Ord(sfx_pstop));

    if AFloor.direction = 1 then
    begin
      if AFloor._type = donutRaise then
      begin
        AFloor.sector.special := AFloor.newspecial;
        AFloor.sector.floorpic := AFloor.texture;
      end;
    end
    else if AFloor.direction = -1 then
    begin
      if AFloor._type = lowerAndChange then
      begin
        AFloor.sector.special := AFloor.newspecial;
        AFloor.sector.floorpic := AFloor.texture;
      end;
    end;

    TTickRoutines.P_RemoveThinker(@AFloor.thinker);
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
begin
  LSecnum := -1;
  result := 0;
  repeat
    LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, LSecnum);
    if LSecnum < 0 then
      exit;

    LSec := @TSetupBaseRoutines.sectors[LSecnum];

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if Assigned(LSec.specialdata) then
      continue;

    // new floor thinker
    result := 1;
    LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LFloor.thinker);
    LSec.specialdata := LFloor;
    LFloor.thinker._function.acp1 := @T_MoveFloor;
    LFloor._type := AFloortype;
    LFloor.crush := false;

    case AFloortype of
      lowerFloor:
        begin
          LFloor.direction := -1;
          LFloor.sector := LSec;
          LFloor.speed := FLOORSPEED;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(LSec);
        end;
      lowerFloorToLowest:
        begin
          LFloor.direction := -1;
          LFloor.sector := LSec;
          LFloor.speed := FLOORSPEED;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindLowestFloorSurrounding(LSec);
        end;
      turboLower:
        begin
          LFloor.direction := -1;
          LFloor.sector := LSec;
          LFloor.speed := FLOORSPEED * 4;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(LSec);
          if LFloor.floordestheight <> LSec.floorheight then
            LFloor.floordestheight := LFloor.floordestheight + 8 * FRACUNIT;
        end;
      raiseFloorCrush,
      raiseFloor:
        begin
          if AFloortype = raiseFloorCrush then
            LFloor.crush := true;
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.speed := FLOORSPEED;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec);
          if LFloor.floordestheight > LSec.ceilingheight then
            LFloor.floordestheight := LSec.ceilingheight;
          if AFloortype = raiseFloorCrush then // if floor.crush then
            LFloor.floordestheight := LFloor.floordestheight - 8 * FRACUNIT;
        end;
      raiseFloorToNearest:
        begin
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.speed := FLOORSPEED;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindNextHighestFloor(LSec, LSec.floorheight);
        end;
      raiseFloor24:
        begin
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.speed := FLOORSPEED;
          LFloor.floordestheight := LFloor.sector.floorheight + 24 * FRACUNIT;
        end;
      raiseFloor24AndChange:
        begin
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.speed := FLOORSPEED;
          LFloor.floordestheight := LFloor.sector.floorheight + 24 * FRACUNIT;
          LSec.floorpic := ALine.frontsector.floorpic;
          LSec.special := ALine.frontsector.special;
        end;
      raiseToTexture:
        begin
          LMinsize := MAXINT;
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.speed := FLOORSPEED;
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
          LFloor.floordestheight := LFloor.sector.floorheight + LMinsize;
        end;
      lowerAndChange:
        begin
          LFloor.direction := -1;
          LFloor.sector := LSec;
          LFloor.speed := FLOORSPEED;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindLowestFloorSurrounding(LSec);
          LFloor.texture := LSec.floorpic;
          for LI := 0 to LSec.linecount - 1 do
          begin
            if TSpecBaseRoutines.twoSided(LSecnum, LI) then
            begin
              LSide := TSpecBaseRoutines.getSide(LSecnum, LI, 0);
              if TDelphiRoutines.pDiff(LSide.sector, @TSetupBaseRoutines.sectors[0], SizeOf(LSide.sector^)) = LSecnum then
              begin
                LSec := TSpecRoutines.getSector(LSecnum, LI, 1);
                if LSec.floorheight = LFloor.floordestheight then
                begin
                  LFloor.texture := LSec.floorpic;
                  LFloor.newspecial := LSec.special;
                  break;
                end;
              end
              else
              begin
                LSec := TSpecRoutines.getSector(LSecnum, LI, 0);
                if LSec.floorheight = LFloor.floordestheight then
                begin
                  LFloor.texture := LSec.floorpic;
                  LFloor.newspecial := LSec.special;
                  break;
                end;
              end;
            end;
          end;
        end;
    end;
    TSlopeRoutines.P_DynamicSlope(LSec);  // JVAL: Slopes
  until LSecnum < 0;
end;

//==============================================================================
// EV_BuildStairs
//
// BUILD A STAIRCASE!
//
//==============================================================================
class function TFloorRoutines.EV_BuildStairs(ALine: Pline_t; AStep: fixed_t): integer;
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
begin
  LSecnum := -1;
  result := 0;

  repeat
    LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, LSecnum);
    if LSecnum < 0 then
      exit;

    LSec := @TSetupBaseRoutines.sectors[LSecnum];

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if Assigned(LSec.specialdata) then
      continue;

    // new floor thinker
    result := 1;
    LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
    TDelphiRoutines.ZeroMemory(LFloor, SizeOf(floormove_t));
    TTickRoutines.P_AddThinker(@LFloor.thinker);
    LSec.specialdata := LFloor;
    LHeight := LSec.floorheight + AStep;
    LFloor.thinker._function.acp1 := @T_MoveFloor;
    LFloor._type := raiseBuildStep;
    LFloor.direction := 1;
    LFloor.sector := LSec;
    LFloor.speed := FLOORSPEED;
    LFloor.floordestheight := LSec.floorheight + AStep;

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

        LHeight := LHeight + AStep;

        if Assigned(LTsec.specialdata) then
          continue;

        LSec := LTsec;
        LSecnum := LNewsecnum;
        LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
        TDelphiRoutines.ZeroMemory(LFloor, SizeOf(floormove_t));
        TTickRoutines.P_AddThinker(@LFloor.thinker);

        LSec.specialdata := LFloor;
        LFloor.thinker._function.acp1 := @T_MoveFloor;
        LFloor._type := raiseBuildStep;
        LFloor.direction := 1;
        LFloor.sector := LSec;
        LFloor.speed := FLOORSPEED;
        LFloor.floordestheight := LHeight;
        LOk := true;
        break;
      end;
    until not LOk;
  until LSecnum < 0;
end;

end.

