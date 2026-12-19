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
//  Floor animation: raising stairs. (UDMF & Hexen)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit udmf_floor;

interface

uses
  d_delphi,
  doomdef,
  z_zone,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  m_fixed,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUdmfFloorRoutines = class sealed
  public
    //==============================================================================
    // TH_MovePlane
    //
    // FLOORS
    //
    //==============================================================================
    /// <summary>
    ///   Moves the floor (floorOrCeiling 0) or ceiling (1) of the sector at speed toward dest in dir with the UDMF
    ///   plane rules, crushing things if crush is set. Returns RES_PASTDEST at the destination, RES_CRUSHED when
    ///   blocked and RES_OK otherwise.
    /// </summary>
    class function TH_MovePlane(sector: Psector_t; speed: fixed_t; dest: fixed_t;
      crush: boolean; floorOrCeiling: integer; dir: integer): result_e; static;

    //==============================================================================
    //
    // TH_MoveFloor
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of a UDMF floor mover: handles the reset and stair delay counters, moves the plane with
    ///   TH_MovePlane, and for build step floors starts the delay at each step height. At the destination it stops
    ///   the sound and, if no reset is pending, clears specialdata, undoes the texture change, notifies ACS and
    ///   removes the thinker.
    /// </summary>
    class procedure TH_MoveFloor(floor: Pfloormove_t); static;

    //==============================================================================
    //
    // EVH_DoFloor
    //
    //==============================================================================
    /// <summary>
    ///   Starts a floor thinker of type floortype in every sector with the tag args[0] (or tag1 if not negative) that
    ///   is not busy; speed from args[1] and destination, direction and texture changes depending on the type, with
    ///   the other args as values. Returns True if at least one floor was started.
    /// </summary>
    class function EVH_DoFloor(line: Pline_t; args: PByteArray; floortype: floor_e; const tag1: integer = -1): boolean; static;

    //==============================================================================
    //
    // EVH_BuildStairs
    //
    //==============================================================================
    /// <summary>
    ///   Builds stairs for every unmoving sector with the tag args[0]: dir gives the direction, args[1] speed,
    ///   args[2] step height, args[3] and args[4] the delays (for phased stairs the texture change). It queues the
    ///   sectors, then processes the queue to create one floor thinker per step. Always returns True.
    /// </summary>
    class function EVH_BuildStairs(line: Pline_t; args: PByteArray; dir: integer;
      stairsType: stairs_e): boolean; static;

    //==============================================================================
    //
    // EVH_BuildPillar
    //
    //==============================================================================
    /// <summary>
    ///   Closes the sectors with the tag args[0]: floor and ceiling move toward each other to the middle (or to
    ///   args[2] above the floor) with speeds chosen so they arrive together. Skips busy sectors and already closed
    ///   ones. Crush is applied only if crush and args[3] are set. Returns True if a pillar was started.
    /// </summary>
    class function EVH_BuildPillar(line: Pline_t; args: PByteArray; crush: boolean): boolean; static;

    //==============================================================================
    //
    // EVH_OpenPillar
    //
    //==============================================================================
    /// <summary>
    ///   Opens the closed pillars with tag args[0]: floor goes down (to the lowest neighbour floor or by args[2]) and
    ///   ceiling up (to the highest neighbour ceiling or by args[3]) with matched speeds from args[1]. Only sectors
    ///   with floor and ceiling at the same height and not busy are used. Returns True if any started.
    /// </summary>
    class function EVH_OpenPillar(line: Pline_t; args: PByteArray): boolean; static;

    //==============================================================================
    //
    // EVH_FloorCrushStop
    //
    //==============================================================================
    /// <summary>
    ///   Stops every active floor thinker of the crushing type FLEV_RAISEFLOORCRUSH: stops its sound, clears the
    ///   sector specialdata, notifies ACS and removes the thinker. Returns True if at least one was removed.
    /// </summary>
    class function EVH_FloorCrushStop(line: Pline_t; args: PByteArray): boolean; static;

    //==============================================================================
    //
    // EVH_DoFloorAndCeiling
    //
    //==============================================================================
    /// <summary>
    ///   Raises (doraise True) or lowers a sector floor and ceiling together by the value in args[2]: it starts the
    ///   floor mover, frees the sector specialdata so that the ceiling mover can use it, then starts the ceiling
    ///   mover. Returns True if either one started.
    /// </summary>
    class function EVH_DoFloorAndCeiling(line: Pline_t; args: PByteArray; doraise: boolean): boolean; static;

    //==============================================================================
    //
    // EVH_StartFloorWaggle
    //
    //==============================================================================
    /// <summary>
    ///   Starts a waggle (wave moving) thinker on the floor of every sector with the given tag that is not busy:
    ///   height is the amplitude, speed the wave speed, offset the starting phase and timer the duration in seconds
    ///   (0 means no end). Returns True if at least one started.
    /// </summary>
    class function EVH_StartFloorWaggle(tag: integer; height: integer; speed: integer;
      offset: integer; timer: integer): boolean; static;

    //==============================================================================
    //
    // TH_BuildPillar
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of a pillar: moves the floor in the pillar direction and the ceiling the opposite way each
    ///   tic. When both reach their destination it clears specialdata, stops the sound, notifies ACS and removes the
    ///   thinker.
    /// </summary>
    class procedure TH_BuildPillar(pillar: Ppillar_t); static;

    //==============================================================================
    //
    // TH_FloorWaggle
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of a floor waggle: advances the wave state with the plane waggle library on a copy of the
    ///   fields, which moves the floor up and down, and writes the changes back. When the library reports that it
    ///   finished it clears specialdata, notifies ACS and removes the thinker.
    /// </summary>
    class procedure TH_FloorWaggle(waggle: PfloorWaggle_t); static;
  end;

implementation

uses
  doomdata,
  d_think,
  i_system,
  p_map,
  p_tick,
  p_setup,
  p_slopes,
  udmf_ceilng,
{$IFDEF HEXEN}
  p_mobj_h,
  s_sndseq,
{$ELSE}
  s_sound,
  udmf_spec,
{$ENDIF}
  p_acs,
  p_common,
  r_data,
  r_main,
  DelphiDoom.Thinkers.Plane.Types,
  DelphiDoom.Thinkers.Plane.Rules,
  DelphiDoom.Thinkers.Plane.Waggle,
  DelphiDoom.Engine.Plane.Services;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUdmfFloorLocalRoutines = class sealed
  public
    class procedure QueueStairSector(sec: Psector_t; _type: integer; height: integer); static;
    class function DequeueStairSector(_type: PInteger; height: PInteger): Psector_t; static;
    class procedure ProcessStairSector(sec: Psector_t; _type: integer; height: integer;
      stairsType: stairs_e; delay: integer; resetDelay: integer); static;
  end;

//==============================================================================
// TH_MovePlane
//
// Move a plane (floor or ceiling) and check for crushing
//
//==============================================================================
class function TUdmfFloorRoutines.TH_MovePlane(sector: Psector_t; speed: fixed_t; dest: fixed_t;
  crush: boolean; floorOrCeiling: integer; dir: integer): result_e;
begin
  case PlaneMove(sector, speed, dest, crush, floorOrCeiling, dir, TPlaneRules.Udmf) of
    TPlaneMoveResult.Crushed:
      result := RES_CRUSHED;
    TPlaneMoveResult.PastDest:
      result := RES_PASTDEST;
  else
    result := RES_OK;
  end;
end;

//==============================================================================
// TH_MoveFloor
//
// MOVE A FLOOR TO IT'S DESTINATION (UP OR DOWN)
//
//==============================================================================
class procedure TUdmfFloorRoutines.TH_MoveFloor(floor: Pfloormove_t);
var
  res: result_e;
begin
  if floor.resetDelayCount <> 0 then
  begin
    dec(floor.resetDelayCount);
    if floor.resetDelayCount = 0 then
    begin
      floor.floordestheight := floor.resetHeight;
      floor.direction := -floor.direction;
      floor.resetDelay := 0;
      floor.delayCount := 0;
      floor.delayTotal := 0;
    end;
  end;

  if floor.delayCount <> 0 then
  begin
    dec(floor.delayCount);
    if (floor.delayCount = 0) and (floor.textureChange <> 0) then
      floor.sector.floorpic := floor.sector.floorpic + floor.textureChange;
    exit;
  end;

  res := TH_MovePlane(floor.sector, floor.speed, floor.floordestheight,
            floor.crush, 0, floor.direction);

  if floor._type = FLEV_RAISEBUILDSTEP then
  begin
    if ((floor.direction = 1) and (floor.sector.floorheight >= floor.stairsDelayHeight)) or
       ((floor.direction = -1) and (floor.sector.floorheight <= floor.stairsDelayHeight)) then
    begin
      floor.delayCount := floor.delayTotal;
      floor.stairsDelayHeight := floor.stairsDelayHeight + floor.stairsDelayHeightDelta;
    end;
  end;

  if res = RES_PASTDEST then
  begin
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@floor.sector.soundorg));
{$ELSE}
    TSoundRoutines.S_StopSound(@floor.sector.soundorg);
{$ENDIF}
    if floor.delayTotal <> 0 then
      floor.delayTotal := 0;
    if floor.resetDelay <> 0 then
      exit;
    floor.sector.specialdata := nil;
    if floor.textureChange <> 0 then
      floor.sector.floorpic := floor.sector.floorpic - floor.textureChange;
    TAcsScriptRoutines.P_TagFinished(floor.sector.tag);
    TTickRoutines.P_RemoveThinker(@floor.thinker);
  end;

end;

//==============================================================================
// EVH_DoFloor
//
//      HANDLE FLOOR TYPES
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_DoFloor(line: Pline_t; args: PByteArray; floortype: floor_e; const tag1: integer = -1): boolean;
var
  secnum: integer;
  sec: Psector_t;
  floor: Pfloormove_t;
  minsize: integer;
  side: Pside_t;
  i: integer;

  function _FindSectorFromTag: integer;
  begin
    if tag1 < 0 then
      secnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(args[0], secnum)
    else
      secnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(tag1, secnum);
    result := secnum;
  end;

begin
  floor := nil;

  secnum := -1;
  result := false;

  while _FindSectorFromTag >= 0 do
  begin
    sec := @TSetupBaseRoutines.sectors[secnum];

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if sec.specialdata <> nil then
      continue;

    // new floor thinker
    result := true;
    floor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
    TDelphiRoutines.memset(floor, 0, sizeof(floormove_t));
    TTickRoutines.P_AddThinker(@floor.thinker);
    sec.specialdata := floor;
    floor.thinker._function.acp1 := @TH_MoveFloor;
    floor._type := floortype;
    floor.crush := false;
    floor.speed := args[1] * (FRACUNIT div 8);
    if (floortype = FLEV_LOWERTIMES8INSTANT) or (floortype = FLEV_RAISETIMES8INSTANT) or
      (floortype = FLEV_FLOORTOCEILINGINSTANT) then
      floor.speed := 2000 shl FRACBITS;

    case floortype of
      FLEV_LOWERFLOOR:
        begin
          floor.direction := -1;
          floor.sector := sec;
          floor.floordestheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(sec);
        end;
      FLEV_LOWERFLOORTOLOWEST:
        begin
          floor.direction := -1;
          floor.sector := sec;
          floor.floordestheight := TSpecBaseRoutines.P_FindLowestFloorSurrounding(sec);
        end;
      FLEV_LOWERFLOORTOHIGHEST:
        begin
          floor.direction := -1;
          floor.sector := sec;
          floor.floordestheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(sec) + args[2] * FRACUNIT - 128 * FRACUNIT;
        end;
      FLEV_LOWERFLOORTOLOWESTCEILING:
        begin
          floor.direction := -1;
          floor.sector := sec;
          floor.floordestheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(sec);
        end;
      FLEV_LOWERFLOORBYVALUE:
        begin
          floor.direction := -1;
          floor.sector := sec;
          floor.floordestheight := floor.sector.floorheight - args[2] * FRACUNIT;
        end;
      FLEV_LOWERTIMES8INSTANT,
      FLEV_LOWERBYVALUETIMES8:
        begin
          floor.direction := -1;
          floor.sector := sec;
          floor.floordestheight := floor.sector.floorheight - args[2] * FRACUNIT * 8;
        end;
      FLEV_RAISEFLOORCRUSH:
        begin
          floor.crush := args[2] <> 0; // arg[2] := crushing value
          floor.direction := 1;
          floor.sector := sec;
          floor.floordestheight := sec.ceilingheight - 8 * FRACUNIT;
        end;
      FLEV_RAISEFLOORCRUSHDOOM:
        begin
          floor.crush := args[2] <> 0; // arg[2] := crushing value
          floor.direction := 1;
          floor.sector := sec;
          floor.floordestheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(sec);
          if floor.floordestheight > sec.ceilingheight then
            floor.floordestheight := sec.ceilingheight;
          floor.floordestheight := sec.ceilingheight - 8 * FRACUNIT;
        end;
      FLEV_RAISEFLOOR:
        begin
          floor.direction := 1;
          floor.sector := sec;
          floor.floordestheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(sec);
          if floor.floordestheight > sec.ceilingheight then
            floor.floordestheight := sec.ceilingheight;
        end;
      FLEV_RAISEFLOORTONEAREST:
        begin
          floor.direction := 1;
          floor.sector := sec;
          floor.floordestheight := TSpecBaseRoutines.P_FindNextHighestFloor(sec, sec.floorheight);
        end;
      FLEV_RAISEFLOORBYVALUE:
        begin
          floor.direction := 1;
          floor.sector := sec;
          floor.floordestheight := floor.sector.floorheight + args[2] * FRACUNIT;
        end;
      FLEV_RAISETOCEILING:
        begin
          floor.crush := args[2] <> 0; // arg[2] := crushing value
          floor.direction := 1;
          floor.sector := sec;
          floor.floordestheight := floor.sector.ceilingheight - args[3] * FRACUNIT;
        end;
      FLEV_RAISETOLOWESTCEILING:
        begin
          floor.crush := args[2] <> 0; // arg[2] := crushing value
          floor.direction := 1;
          floor.sector := sec;
          floor.floordestheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(sec);
          if floor.floordestheight > sec.ceilingheight then
            floor.floordestheight := sec.ceilingheight;
        end;
      FLEV_RAISETIMES8INSTANT,
      FLEV_RAISEBYVALUETIMES8:
        begin
          floor.direction := 1;
          floor.sector := sec;
          floor.floordestheight := floor.sector.floorheight + args[2] * FRACUNIT * 8;
        end;
      FLEV_FLOORTOCEILINGINSTANT:
        begin
          floor.crush := args[2] <> 0; // arg[2] := crushing value
          floor.direction := 1;
          floor.sector := sec;
          floor.floordestheight := sec.ceilingheight - args[3] * FRACUNIT * 8;
        end;
      FLEV_MOVETOVALUETIMES8:
        begin
          floor.sector := sec;
          floor.floordestheight := args[2] * FRACUNIT * 8;
          if args[3] <> 0 then
            floor.floordestheight := -floor.floordestheight;
          if floor.floordestheight > floor.sector.floorheight then
            floor.direction := 1
          else if floor.floordestheight < floor.sector.floorheight then
            floor.direction := -1
          else // already at lowest position
            result := false;
        end;
      FLEV_MOVETOVALUE:
        begin
          floor.sector := sec;
          floor.floordestheight := PSmallInt(@args[2])^ * FRACUNIT;
          if args[4] <> 0 then
            floor.floordestheight := -floor.floordestheight;
          if floor.floordestheight > floor.sector.floorheight then
            floor.direction := 1
          else if floor.floordestheight < floor.sector.floorheight then
            floor.direction := -1
          else // already at lowest position
            result := false;
        end;
      FLEV_RAISETOTEXTURE:
        begin
          floor.direction := 1;
          floor.sector := sec;
          minsize := 32000 * FRACUNIT; // Don't overflow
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
          floor.floordestheight := TEngineFixedRoutines.FixedInt(floor.sector.floorheight) + TEngineFixedRoutines.FixedInt(minsize);
          if floor.floordestheight > 32000 then
            floor.floordestheight := 32000 * FRACUNIT
          else
            floor.floordestheight := floor.floordestheight * FRACUNIT;
        end;
      else
        result := false;
    end;
    TSlopeRoutines.P_DynamicSlope(sec);  // JVAL: Slopes
  end;

  if result then
  begin
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@floor.sector.soundorg), Ord(SEQ_PLATFORM) + Ord(floor.sector.seqType));  // JVAL SOS
{$ELSE}
    TSoundRoutines.S_StartSound(@floor.sector.soundorg, floor.sector.seqType);
{$ENDIF}
  end;
end;

//==============================================================================
//
// EVH_DoFloorAndCeiling
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_DoFloorAndCeiling(line: Pline_t; args: PByteArray; doraise: boolean): boolean;
var
  floor, ceiling: boolean;
  secnum: integer;
  sec: Psector_t;

  function _FindSectorFromTag: integer;
  begin
    secnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(args[0], secnum);
    result := secnum;
  end;

begin
  if doraise then
  begin
    floor := EVH_DoFloor(line, args, FLEV_RAISEFLOORBYVALUE);
    secnum := -1;
    while _FindSectorFromTag >= 0 do
    begin
      sec := @TSetupBaseRoutines.sectors[secnum];
      sec.specialdata := nil;
    end;
    ceiling := TUdmfCeilingRoutines.EVH_DoCeiling(line, args, CLEV_RAISEBYVALUE);
  end
  else
  begin
    floor := EVH_DoFloor(line, args, FLEV_LOWERFLOORBYVALUE);
    secnum := -1;
    while _FindSectorFromTag >= 0 do
    begin
      sec := @TSetupBaseRoutines.sectors[secnum];
      sec.specialdata := nil;
    end;
    ceiling := TUdmfCeilingRoutines.EVH_DoCeiling(line, args, CLEV_LOWERBYVALUE);
  end;
  result := floor or ceiling;
end;

// ===== Build Stairs Private Data =====

const
{$IFDEF HERETIC}
  STAIR_SECTOR_TYPE = 57;
{$ELSE}
  STAIR_SECTOR_TYPE = 26;
{$ENDIF}
  STAIR_QUEUE_SIZE = 32;

type
  stairqueueitem_t = record
    sector: Psector_t;
    _type: integer;
    height: integer;
  end;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TUdmfFloorData = class sealed
  public
    class var
      StairQueue: array[0..STAIR_QUEUE_SIZE - 1] of stairqueueitem_t;
      QueueHead: integer;
      QueueTail: integer;
      StepDelta: integer;
      Direction: integer;
      Speed: integer;
      Texture: integer;
      StartDelay: integer;
      StartDelayDelta: integer;
      TextureChange: integer;
      StartHeight: integer;
  end;

//==============================================================================
//
// QueueStairSector
//
//==============================================================================
class procedure TUdmfFloorLocalRoutines.QueueStairSector(sec: Psector_t; _type: integer; height: integer);
begin
  if (TUdmfFloorData.QueueTail + 1) mod STAIR_QUEUE_SIZE = TUdmfFloorData.QueueHead then
    I_Error('BuildStairs(): Too many branches located.');

  TUdmfFloorData.StairQueue[TUdmfFloorData.QueueTail].sector := sec;
  TUdmfFloorData.StairQueue[TUdmfFloorData.QueueTail]._type := _type;
  TUdmfFloorData.StairQueue[TUdmfFloorData.QueueTail].height := height;

  TUdmfFloorData.QueueTail := (TUdmfFloorData.QueueTail + 1) mod STAIR_QUEUE_SIZE;
end;

//==============================================================================
//
// DequeueStairSector
//
//==============================================================================
class function TUdmfFloorLocalRoutines.DequeueStairSector(_type: PInteger; height: PInteger): Psector_t;
begin
  if TUdmfFloorData.QueueHead = TUdmfFloorData.QueueTail then
  begin // queue is empty
    result := nil;
    exit;
  end;

  _type^ := TUdmfFloorData.StairQueue[TUdmfFloorData.QueueHead]._type;
  height^ := TUdmfFloorData.StairQueue[TUdmfFloorData.QueueHead].height;
  result := TUdmfFloorData.StairQueue[TUdmfFloorData.QueueHead].sector;
  TUdmfFloorData.QueueHead := (TUdmfFloorData.QueueHead + 1) mod STAIR_QUEUE_SIZE;
end;

//==============================================================================
//
// ProcessStairSector
//
//==============================================================================
class procedure TUdmfFloorLocalRoutines.ProcessStairSector(sec: Psector_t; _type: integer; height: integer;
  stairsType: stairs_e; delay: integer; resetDelay: integer);
var
  i: integer;
  tsec: Psector_t;
  floor: Pfloormove_t;
begin
  //
  // new floor thinker
  //
  height := height + TUdmfFloorData.StepDelta;
  floor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
  TDelphiRoutines.memset(floor, 0, SizeOf(floormove_t));
  TTickRoutines.P_AddThinker(@floor.thinker);
  sec.specialdata := floor;
  floor.thinker._function.acp1 := @TUdmfFloorRoutines.TH_MoveFloor;
  floor._type := FLEV_RAISEBUILDSTEP;
  floor.direction := TUdmfFloorData.Direction;
  floor.sector := sec;
  floor.floordestheight := height;
  case stairsType of
    STAIRS_NORMAL:
      begin
        floor.speed := TUdmfFloorData.Speed;
        if delay <> 0 then
        begin
          floor.delayTotal := delay;
          floor.stairsDelayHeight := sec.floorheight+TUdmfFloorData.StepDelta;
          floor.stairsDelayHeightDelta := TUdmfFloorData.StepDelta;
        end;
        floor.resetDelay := resetDelay;
        floor.resetDelayCount := resetDelay;
        floor.resetHeight := sec.floorheight;
      end;
    STAIRS_SYNC:
      begin
        floor.speed := TEngineFixedRoutines.FixedMul(TUdmfFloorData.Speed, TEngineFixedRoutines.FixedDiv(height - TUdmfFloorData.StartHeight, TUdmfFloorData.StepDelta));
        floor.resetDelay := delay; //arg4
        floor.resetDelayCount := delay;
        floor.resetHeight := sec.floorheight;
      end;
  end;
{$IFDEF HEXEN}
  TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@sec.soundorg), Ord(SEQ_PLATFORM) + Ord(sec.seqType));
{$ELSE}
  TSoundRoutines.S_StartSound(@sec.soundorg, sec.seqType);
{$ENDIF}

  //
  // Find next sector to doraise
  // Find nearby sector with sector special equal to type
  //
  for i := 0 to sec.linecount - 1 do
  begin
    if sec.lines[i].flags and ML_TWOSIDED = 0 then
      continue;

    tsec := sec.lines[i].frontsector;
    if (tsec.special = _type + STAIR_SECTOR_TYPE) and (tsec.specialdata = nil) and
       (tsec.floorpic = TUdmfFloorData.Texture) and (tsec.validcount <> TRendererMain.validcount) then
    begin
      QueueStairSector(tsec, _type xor 1, height);
      tsec.validcount := TRendererMain.validcount;
    end;
    tsec := sec.lines[i].backsector;
    if (tsec.special = _type + STAIR_SECTOR_TYPE) and (tsec.specialdata = nil) and
       (tsec.floorpic = TUdmfFloorData.Texture) and (tsec.validcount <> TRendererMain.validcount) then
    begin
      QueueStairSector(tsec, _type xor 1, height);
      tsec.validcount := TRendererMain.validcount;
    end;
  end;
end;

//==============================================================================
// EVH_BuildStairs
//
//      BUILD A STAIRCASE!
//
// Direction is either positive or negative, denoting build stairs
//      up or down.
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_BuildStairs(line: Pline_t; args: PByteArray; dir: integer;
  stairsType: stairs_e): boolean;
var
  secnum: integer;
  height: integer;
  delay: integer;
  resetDelay: integer;
  sec: Psector_t;
  qSec: Psector_t;
  _type: integer;

  function _FindSectorFromTag: integer;
  begin
    secnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(args[0], secnum);
    result := secnum;
  end;

  function _DequeueStairSector: Psector_t;
  begin
    qSec := TUdmfFloorLocalRoutines.DequeueStairSector(@_type, @height);
    result := qSec;
  end;

begin
  // Set global stairs variables
  TUdmfFloorData.TextureChange := 0;
  TUdmfFloorData.Direction := dir;
  TUdmfFloorData.StepDelta := TUdmfFloorData.Direction * (args[2] * FRACUNIT);
  TUdmfFloorData.Speed := args[1] * (FRACUNIT div 8);
  resetDelay := args[4];
  delay := args[3];
  if stairsType = STAIRS_PHASED then
  begin
    TUdmfFloorData.StartDelayDelta := args[3];
    TUdmfFloorData.StartDelay := TUdmfFloorData.StartDelayDelta;
    resetDelay := TUdmfFloorData.StartDelayDelta;
    delay := 0;
    TUdmfFloorData.TextureChange := args[4];
  end;

  secnum := -1;

  inc(TRendererMain.validcount);
  while _FindSectorFromTag >= 0 do
  begin
    sec := @TSetupBaseRoutines.sectors[secnum];

    TUdmfFloorData.Texture := sec.floorpic;
    TUdmfFloorData.StartHeight := sec.floorheight;

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if sec.specialdata <> nil then
      continue;

    TUdmfFloorLocalRoutines.QueueStairSector(sec, 0, sec.floorheight);
    sec.special := 0;
  end;

  while _DequeueStairSector <> nil do
    TUdmfFloorLocalRoutines.ProcessStairSector(qSec, _type, height, stairsType, delay, resetDelay);

  result := true;
end;

//==============================================================================
//
// TH_BuildPillar
//
//==============================================================================
class procedure TUdmfFloorRoutines.TH_BuildPillar(pillar: Ppillar_t);
var
  res1, res2: result_e;
begin
  // First, doraise the floor
  res1 := TH_MovePlane(pillar.sector, pillar.floorSpeed, pillar.floordest,
    pillar.crush, 0, pillar.direction); // floorOrCeiling, direction
  // Then, lower the ceiling
  res2 := TH_MovePlane(pillar.sector, pillar.ceilingSpeed,
     pillar.ceilingdest, pillar.crush, 1, -pillar.direction);
  if (res1 = RES_PASTDEST) and (res2 = RES_PASTDEST) then
  begin
    pillar.sector.specialdata := nil;
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@pillar.sector.soundorg));
{$ELSE}
    TSoundRoutines.S_StopSound(@pillar.sector.soundorg);
{$ENDIF}
    TAcsScriptRoutines.P_TagFinished(pillar.sector.tag);
    TTickRoutines.P_RemoveThinker(@pillar.thinker);
  end;
end;

//==============================================================================
//
// EVH_BuildPillar
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_BuildPillar(line: Pline_t; args: PByteArray; crush: boolean): boolean;
var
  secnum: integer;
  sec: Psector_t;
  pillar: Ppillar_t;
  newHeight: integer;

  function _FindSectorFromTag: integer;
  begin
    secnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(args[0], secnum);
    result := secnum;
  end;

begin
  result := false;
  secnum := -1;
  while _FindSectorFromTag >= 0 do
  begin
    sec := @TSetupBaseRoutines.sectors[secnum];
    if sec.specialdata <> nil then
      continue; // already moving

    if sec.floorheight = sec.ceilingheight then
      continue; // pillar is already closed

    result := true;
    if args[2] = 0 then
      newHeight := sec.floorheight + ((sec.ceilingheight - sec.floorheight) div 2)
    else
      newHeight := sec.floorheight + (args[2] shl FRACBITS);

    pillar := TZoneRoutines.Z_Malloc(SizeOf(pillar_t), PU_LEVSPEC, nil);
    sec.specialdata := pillar;
    TTickRoutines.P_AddThinker(@pillar.thinker);
    pillar.thinker._function.acp1 := @TH_BuildPillar;
    pillar.sector := sec;
    if args[2] = 0 then
    begin
      pillar.ceilingSpeed := args[1] * (FRACUNIT div 8);
      pillar.floorSpeed := pillar.ceilingSpeed;
    end
    else if (newHeight - sec.floorheight) > (sec.ceilingheight - newHeight) then
    begin
      pillar.floorSpeed := args[1] * (FRACUNIT div 8);
      pillar.ceilingSpeed := TEngineFixedRoutines.FixedMul(sec.ceilingheight - newHeight,
        TEngineFixedRoutines.FixedDiv(pillar.floorSpeed, newHeight - sec.floorheight));
    end
    else
    begin
      pillar.ceilingSpeed := args[1] * (FRACUNIT div 8);
      pillar.floorSpeed := TEngineFixedRoutines.FixedMul(newHeight - sec.floorheight,
        TEngineFixedRoutines.FixedDiv(pillar.ceilingSpeed, sec.ceilingheight - newHeight));
    end;
    pillar.floordest := newHeight;
    pillar.ceilingdest := newHeight;
    pillar.direction := 1;
    pillar.crush := crush and (args[3] <> 0); // JVAL SOS
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@pillar.sector.soundorg), Ord(SEQ_PLATFORM) + Ord(pillar.sector.seqType));
{$ELSE}
    TSoundRoutines.S_StartSound(@pillar.sector.soundorg, pillar.sector.seqType);
{$ENDIF}
  end;
end;

//==============================================================================
//
// EVH_OpenPillar
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_OpenPillar(line: Pline_t; args: PByteArray): boolean;
var
  secnum: integer;
  sec: Psector_t;
  pillar: Ppillar_t;

  function _FindSectorFromTag: integer;
  begin
    secnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(args[0], secnum);
    result := secnum;
  end;

begin
  result := false;
  secnum := -1;
  while _FindSectorFromTag >= 0 do
  begin
    sec := @TSetupBaseRoutines.sectors[secnum];
    if sec.specialdata <> nil then
      continue; // already moving

    if sec.floorheight <> sec.ceilingheight then
      continue; // pillar isn't closed

    result := true;
    pillar := TZoneRoutines.Z_Malloc(SizeOf(pillar_t), PU_LEVSPEC, nil);
    sec.specialdata := pillar;
    TTickRoutines.P_AddThinker(@pillar.thinker);
    pillar.thinker._function.acp1 := @TH_BuildPillar;
    pillar.sector := sec;
    if args[2] = 0 then
      pillar.floordest := TSpecBaseRoutines.P_FindLowestFloorSurrounding(sec)
    else
      pillar.floordest := sec.floorheight - (args[2] shl FRACBITS);

    if args[3] = 0 then
      pillar.ceilingdest := TSpecBaseRoutines.P_FindHighestCeilingSurrounding(sec)
    else
      pillar.ceilingdest := sec.ceilingheight + (args[3] shl FRACBITS);

    if (sec.floorheight - pillar.floordest) >=
       (pillar.ceilingdest - sec.ceilingheight) then
    begin
      pillar.floorSpeed := args[1] * (FRACUNIT div 8);
      pillar.ceilingSpeed :=
        TEngineFixedRoutines.FixedMul(sec.ceilingheight - pillar.ceilingdest,
          TEngineFixedRoutines.FixedDiv(pillar.floorSpeed, pillar.floordest - sec.floorheight));
    end
    else
    begin
      pillar.ceilingSpeed := args[1] * (FRACUNIT div 8);
      pillar.floorSpeed :=
        TEngineFixedRoutines.FixedMul(pillar.floordest - sec.floorheight,
          TEngineFixedRoutines.FixedDiv(pillar.ceilingSpeed, sec.ceilingheight - pillar.ceilingdest));
    end;
    pillar.direction := -1; // open the pillar
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@pillar.sector.soundorg), Ord(SEQ_PLATFORM) + Ord(pillar.sector.seqType));
{$ELSE}
    TSoundRoutines.S_StartSound(@pillar.sector.soundorg, pillar.sector.seqType);
{$ENDIF}
  end;
end;

//==============================================================================
//
// EVH_FloorCrushStop
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_FloorCrushStop(line: Pline_t; args: PByteArray): boolean;
var
  think: Pthinker_t;
  floor: Pfloormove_t;
begin
  result := false;

  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 <> @TH_MoveFloor then
    begin
      think := think.next;
      continue;
    end;

    floor := Pfloormove_t(think);
    if floor._type <> FLEV_RAISEFLOORCRUSH then
    begin
      think := think.next;
      continue;
    end;

    // Completely remove the crushing floor
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@floor.sector.soundorg));
{$ELSE}
    TSoundRoutines.S_StopSound(@floor.sector.soundorg);
{$ENDIF}
    floor.sector.specialdata := nil;
    TAcsScriptRoutines.P_TagFinished(floor.sector.tag);
    TTickRoutines.P_RemoveThinker(@floor.thinker);
    think := think.next;
    result := true;
  end;
end;

//
// TH_FloorWaggle
//

const
  WGLSTATE_EXPAND = 1;
  WGLSTATE_STABLE = 2;
  WGLSTATE_REDUCE = 3;

//==============================================================================
//
// TH_FloorWaggle
//
//==============================================================================
class procedure TUdmfFloorRoutines.TH_FloorWaggle(waggle: PfloorWaggle_t);
var
  LState: TPlaneWaggleState;
  LFinished: boolean;
begin
  // the waggle keeps its record (it is saved as it is); the library works on a copy of the fields
  LState.OriginalHeight := waggle.originalHeight;
  LState.Accumulator := waggle.accumulator;
  LState.AccDelta := waggle.accDelta;
  LState.TargetScale := waggle.targetScale;
  LState.Scale := waggle.scale;
  LState.ScaleDelta := waggle.scaleDelta;
  LState.Ticker := waggle.ticker;
  LState.State := waggle.state;

  LFinished := TPlaneWaggle.Tick(LState, waggle.sector.floorheight, FloatBobOffsets,
    PlaneHost, waggle.sector);

  waggle.accumulator := LState.Accumulator;
  waggle.scale := LState.Scale;
  waggle.ticker := LState.Ticker;
  waggle.state := LState.State;

  if LFinished then
  begin // Remove
    waggle.sector.specialdata := nil;
    TAcsScriptRoutines.P_TagFinished(waggle.sector.tag);
    TTickRoutines.P_RemoveThinker(@waggle.thinker);
  end;
end;

//==============================================================================
//
// EVH_StartFloorWaggle
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_StartFloorWaggle(tag: integer; height: integer; speed: integer;
  offset: integer; timer: integer): boolean;
var
  sectorIndex: integer;
  sector: Psector_t;
  waggle: PfloorWaggle_t;

  function _FindSectorFromTag: integer;
  begin
    result :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(tag, sectorIndex);
    sectorIndex := result;
  end;

begin
  result := false;
  sectorIndex := -1;

  while _FindSectorFromTag >= 0 do
  begin
    sector := @TSetupBaseRoutines.sectors[sectorIndex];
    if sector.specialdata <> nil then
      continue; // Already busy with another thinker

    result := true;
    waggle := TZoneRoutines.Z_Malloc(SizeOf(floorWaggle_t), PU_LEVSPEC, nil);
    sector.specialdata := waggle;
    waggle.thinker._function.acp1 := @TH_FloorWaggle;
    waggle.sector := sector;
    waggle.originalHeight := sector.floorheight;
    waggle.accumulator := offset * FRACUNIT;
    waggle.accDelta := TDelphiRoutines._SHL(speed, 10);
    waggle.scale := 0;
    waggle.targetScale := TDelphiRoutines._SHL(height, 10);
    waggle.scaleDelta := waggle.targetScale div (35 + ((3 * 35) * height) div 255);
    if timer <> 0 then
      waggle.ticker := timer * TICRATE
    else
      waggle.ticker := -1;

    waggle.state := WGLSTATE_EXPAND;
    TTickRoutines.P_AddThinker(@waggle.thinker);
  end;
end;

end.

