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

{$I Doom32.inc}

unit p_floor;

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
    class function T_MovePlane(sector: Psector_t; speed: fixed_t; dest: fixed_t;
      crush: boolean; floorOrCeiling: integer; direction: integer): result_e; static;

    //==============================================================================
    //
    // T_MoveFloor
    //
    //==============================================================================
    /// <summary>
    ///   Thinker of a moving floor: moves the plane, plays the movement sound every 8 tics and finishes it when the
    ///   destination is reached.
    /// </summary>
    class procedure T_MoveFloor(floor: Pfloormove_t); static;

    //==============================================================================
    //
    // EV_DoFloor
    //
    //==============================================================================
    /// <summary>
    ///   Starts a floor movement of the given type in every sector with the line tag; returns non-zero if any started.
    /// </summary>
    class function EV_DoFloor(line: Pline_t; floortype: floor_e): integer; static;

    //==============================================================================
    //
    // EV_BuildStairs
    //
    //==============================================================================
    /// <summary>
    ///   Builds stairs from the tagged sectors, raising adjacent sectors with the same floor texture step by step.
    /// </summary>
    class function EV_BuildStairs(line: Pline_t; step: fixed_t): integer; static;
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
class function TFloorRoutines.T_MovePlane(sector: Psector_t; speed: fixed_t; dest: fixed_t;
  crush: boolean; floorOrCeiling: integer; direction: integer): result_e;
begin
  case PlaneMove(sector, speed, dest, crush, floorOrCeiling, direction,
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
class procedure TFloorRoutines.T_MoveFloor(floor: Pfloormove_t);
var
  res: result_e;
begin
  res := T_MovePlane(floor.sector, floor.speed, floor.floordestheight,
            floor.crush, 0, floor.direction);

  if TTickState.LevelTime and 7 = 0 then
    TSoundRoutines.S_StartSound(@floor.sector.soundorg, Ord(sfx_stnmov));

  if res = pastdest then
  begin
    floor.sector.specialdata := nil;

    if floor._type = raiseBuildStep then
      TSoundRoutines.S_StartSound(@floor.sector.soundorg, Ord(sfx_pstop));

    if floor.direction = 1 then
    begin
      if floor._type = donutRaise then
      begin
        floor.sector.special := floor.newspecial;
        floor.sector.floorpic := floor.texture;
      end;
    end
    else if floor.direction = -1 then
    begin
      if floor._type = lowerAndChange then
      begin
        floor.sector.special := floor.newspecial;
        floor.sector.floorpic := floor.texture;
      end;
    end;

    TTickRoutines.P_RemoveThinker(@floor.thinker);
  end;
end;

//==============================================================================
// EV_DoFloor
//
// HANDLE FLOOR TYPES
//
//==============================================================================
class function TFloorRoutines.EV_DoFloor(line: Pline_t; floortype: floor_e): integer;
var
  secnum: integer;
  i: integer;
  sec: Psector_t;
  floor: Pfloormove_t;
  minsize: integer;
  side: Pside_t;
begin
  secnum := -1;
  result := 0;
  repeat
    secnum := TSpecBaseRoutines.P_FindSectorFromLineTag(line, secnum);
    if secnum < 0 then
      exit;

    sec := @TSetupBaseRoutines.sectors[secnum];

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if sec.specialdata <> nil then
      continue;

    // new floor thinker
    result := 1;
    floor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@floor.thinker);
    sec.specialdata := floor;
    floor.thinker._function.acp1 := @T_MoveFloor;
    floor._type := floortype;
    floor.crush := false;

    case floortype of
      lowerFloor:
        begin
          floor.direction := -1;
          floor.sector := sec;
          floor.speed := FLOORSPEED;
          floor.floordestheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(sec);
        end;
      lowerFloorToLowest:
        begin
          floor.direction := -1;
          floor.sector := sec;
          floor.speed := FLOORSPEED;
          floor.floordestheight := TSpecBaseRoutines.P_FindLowestFloorSurrounding(sec);
        end;
      turboLower:
        begin
          floor.direction := -1;
          floor.sector := sec;
          floor.speed := FLOORSPEED * 4;
          floor.floordestheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(sec);
          if floor.floordestheight <> sec.floorheight then
            floor.floordestheight := floor.floordestheight + 8 * FRACUNIT;
        end;
      raiseFloorCrush,
      raiseFloor:
        begin
          if floortype = raiseFloorCrush then
            floor.crush := true;
          floor.direction := 1;
          floor.sector := sec;
          floor.speed := FLOORSPEED;
          floor.floordestheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(sec);
          if floor.floordestheight > sec.ceilingheight then
            floor.floordestheight := sec.ceilingheight;
          if floortype = raiseFloorCrush then // if floor.crush then
            floor.floordestheight := floor.floordestheight - 8 * FRACUNIT;
        end;
      raiseFloorToNearest:
        begin
          floor.direction := 1;
          floor.sector := sec;
          floor.speed := FLOORSPEED;
          floor.floordestheight := TSpecBaseRoutines.P_FindNextHighestFloor(sec, sec.floorheight);
        end;
      raiseFloor24:
        begin
          floor.direction := 1;
          floor.sector := sec;
          floor.speed := FLOORSPEED;
          floor.floordestheight := floor.sector.floorheight + 24 * FRACUNIT;
        end;
      raiseFloor24AndChange:
        begin
          floor.direction := 1;
          floor.sector := sec;
          floor.speed := FLOORSPEED;
          floor.floordestheight := floor.sector.floorheight + 24 * FRACUNIT;
          sec.floorpic := line.frontsector.floorpic;
          sec.special := line.frontsector.special;
        end;
      raiseToTexture:
        begin
          minsize := MAXINT;
          floor.direction := 1;
          floor.sector := sec;
          floor.speed := FLOORSPEED;
          for i := 0 to sec.linecount - 1 do
          begin
            if TSpecBaseRoutines.twoSided(secnum, i) then
            begin
              side := TSpecBaseRoutines.getSide(secnum, i, 0);
              if side.bottomtexture >= 0 then
                if TRendererData.textureheight[side.bottomtexture] < minsize then
                  minsize := TRendererData.textureheight[side.bottomtexture];
              side := TSpecBaseRoutines.getSide(secnum, i, 1);
              if side.bottomtexture >= 0 then
                if TRendererData.textureheight[side.bottomtexture] < minsize then
                  minsize := TRendererData.textureheight[side.bottomtexture];
            end;
          end;
          floor.floordestheight := floor.sector.floorheight + minsize;
        end;
      lowerAndChange:
        begin
          floor.direction := -1;
          floor.sector := sec;
          floor.speed := FLOORSPEED;
          floor.floordestheight := TSpecBaseRoutines.P_FindLowestFloorSurrounding(sec);
          floor.texture := sec.floorpic;
          for i := 0 to sec.linecount - 1 do
          begin
            if TSpecBaseRoutines.twoSided(secnum, i) then
            begin
              side := TSpecBaseRoutines.getSide(secnum, i, 0);
              if TDelphiRoutines.pDiff(side.sector, @TSetupBaseRoutines.sectors[0], SizeOf(side.sector^)) = secnum then
              begin
                sec := TSpecRoutines.getSector(secnum, i, 1);
                if sec.floorheight = floor.floordestheight then
                begin
                  floor.texture := sec.floorpic;
                  floor.newspecial := sec.special;
                  break;
                end;
              end
              else
              begin
                sec := TSpecRoutines.getSector(secnum, i, 0);
                if sec.floorheight = floor.floordestheight then
                begin
                  floor.texture := sec.floorpic;
                  floor.newspecial := sec.special;
                  break;
                end;
              end;
            end;
          end;
        end;
    end;
    TSlopeRoutines.P_DynamicSlope(sec);  // JVAL: Slopes
  until secnum < 0;
end;

//==============================================================================
// EV_BuildStairs
//
// BUILD A STAIRCASE!
//
//==============================================================================
class function TFloorRoutines.EV_BuildStairs(line: Pline_t; step: fixed_t): integer;
var
  secnum: integer;
  height: integer;
  i: integer;
  newsecnum: integer;
  texture: integer;
  ok: boolean;
  sec: Psector_t;
  tsec: Psector_t;
  floor: Pfloormove_t;
begin
  secnum := -1;
  result := 0;

  repeat
    secnum := TSpecBaseRoutines.P_FindSectorFromLineTag(line, secnum);
    if secnum < 0 then
      exit;

    sec := @TSetupBaseRoutines.sectors[secnum];

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if sec.specialdata <> nil then
      continue;

    // new floor thinker
    result := 1;
    floor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
    TDelphiRoutines.ZeroMemory(floor, SizeOf(floormove_t));
    TTickRoutines.P_AddThinker(@floor.thinker);
    sec.specialdata := floor;
    height := sec.floorheight + step;
    floor.thinker._function.acp1 := @T_MoveFloor;
    floor._type := raiseBuildStep;
    floor.direction := 1;
    floor.sector := sec;
    floor.speed := FLOORSPEED;
    floor.floordestheight := sec.floorheight + step;

    texture := sec.floorpic;

    // Find next sector to raise
    // 1.  Find 2-sided line with same sector side[0]
    // 2.  Other side is the next sector to raise
    repeat
      ok := false;
      for i := 0 to sec.linecount - 1 do
      begin
        if sec.lines[i].flags and ML_TWOSIDED = 0 then
          continue;

        tsec := sec.lines[i].frontsector;
        newsecnum := TDelphiRoutines.pDiff(tsec, @TSetupBaseRoutines.sectors[0], SizeOf(sector_t));

        if secnum <> newsecnum then
          continue;

        tsec := sec.lines[i].backsector;
        if tsec = nil then
          continue;
        newsecnum := TDelphiRoutines.pDiff(tsec, @TSetupBaseRoutines.sectors[0], SizeOf(sector_t));

        if tsec.floorpic <> texture then
          continue;

        height := height + step;

        if tsec.specialdata <> nil then
          continue;

        sec := tsec;
        secnum := newsecnum;
        floor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
        TDelphiRoutines.ZeroMemory(floor, SizeOf(floormove_t));
        TTickRoutines.P_AddThinker(@floor.thinker);

        sec.specialdata := floor;
        floor.thinker._function.acp1 := @T_MoveFloor;
        floor._type := raiseBuildStep;
        floor.direction := 1;
        floor.sector := sec;
        floor.speed := FLOORSPEED;
        floor.floordestheight := height;
        ok := true;
        break;
      end;
    until not ok;
  until secnum < 0;
end;

end.

