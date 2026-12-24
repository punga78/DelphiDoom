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

unit udmf_floor;

{$I Doom32.inc}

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
    class function TH_MovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
      ACrush: boolean; AFloorOrCeiling: integer; ADir: integer): result_e; static;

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
    class procedure TH_MoveFloor(AFloor: Pfloormove_t); static;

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
    class function EVH_DoFloor(ALine: Pline_t; AArgs: PByteArray; AFloortype: floor_e; const ATag1: integer = -1): boolean; static;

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
    class function EVH_BuildStairs(ALine: Pline_t; AArgs: PByteArray; ADir: integer;
      AStairsType: stairs_e): boolean; static;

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
    class function EVH_BuildPillar(ALine: Pline_t; AArgs: PByteArray; ACrush: boolean): boolean; static;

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
    class function EVH_OpenPillar(ALine: Pline_t; AArgs: PByteArray): boolean; static;

    //==============================================================================
    //
    // EVH_FloorCrushStop
    //
    //==============================================================================
    /// <summary>
    ///   Stops every active floor thinker of the crushing type FLEV_RAISEFLOORCRUSH: stops its sound, clears the
    ///   sector specialdata, notifies ACS and removes the thinker. Returns True if at least one was removed.
    /// </summary>
    class function EVH_FloorCrushStop(ALine: Pline_t; AArgs: PByteArray): boolean; static;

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
    class function EVH_DoFloorAndCeiling(ALine: Pline_t; AArgs: PByteArray; ADoraise: boolean): boolean; static;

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
    class function EVH_StartFloorWaggle(ATag: integer; AHeight: integer; ASpeed: integer;
      AOffset: integer; ATimer: integer): boolean; static;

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
    class procedure TH_BuildPillar(APillar: Ppillar_t); static;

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
    class procedure TH_FloorWaggle(AWaggle: PfloorWaggle_t); static;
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
    class procedure QueueStairSector(ASec: Psector_t; AType: integer; AHeight: integer); static;
    class function DequeueStairSector(AType: PInteger; AHeight: PInteger): Psector_t; static;
    class procedure ProcessStairSector(ASec: Psector_t; AType: integer; AHeight: integer;
      AStairsType: stairs_e; ADelay: integer; AResetDelay: integer); static;
  end;

//==============================================================================
// TH_MovePlane
//
// Move a plane (floor or ceiling) and check for crushing
//
//==============================================================================
class function TUdmfFloorRoutines.TH_MovePlane(ASector: Psector_t; ASpeed: fixed_t; ADest: fixed_t;
  ACrush: boolean; AFloorOrCeiling: integer; ADir: integer): result_e;
begin
  case PlaneMove(ASector, ASpeed, ADest, ACrush, AFloorOrCeiling, ADir, TPlaneRules.Udmf) of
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
class procedure TUdmfFloorRoutines.TH_MoveFloor(AFloor: Pfloormove_t);
var
  LRes: result_e;
begin
  if AFloor.resetDelayCount <> 0 then
  begin
    dec(AFloor.resetDelayCount);
    if AFloor.resetDelayCount = 0 then
    begin
      AFloor.floordestheight := AFloor.resetHeight;
      AFloor.direction := -AFloor.direction;
      AFloor.resetDelay := 0;
      AFloor.delayCount := 0;
      AFloor.delayTotal := 0;
    end;
  end;

  if AFloor.delayCount <> 0 then
  begin
    dec(AFloor.delayCount);
    if (AFloor.delayCount = 0) and (AFloor.textureChange <> 0) then
      AFloor.sector.floorpic := AFloor.sector.floorpic + AFloor.textureChange;
    exit;
  end;

  LRes := TH_MovePlane(AFloor.sector, AFloor.speed, AFloor.floordestheight,
            AFloor.crush, 0, AFloor.direction);

  if AFloor._type = FLEV_RAISEBUILDSTEP then
  begin
    if ((AFloor.direction = 1) and (AFloor.sector.floorheight >= AFloor.stairsDelayHeight)) or
       ((AFloor.direction = -1) and (AFloor.sector.floorheight <= AFloor.stairsDelayHeight)) then
    begin
      AFloor.delayCount := AFloor.delayTotal;
      AFloor.stairsDelayHeight := AFloor.stairsDelayHeight + AFloor.stairsDelayHeightDelta;
    end;
  end;

  if LRes = RES_PASTDEST then
  begin
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@AFloor.sector.soundorg));
{$ELSE}
    TSoundRoutines.S_StopSound(@AFloor.sector.soundorg);
{$ENDIF}
    if AFloor.delayTotal <> 0 then
      AFloor.delayTotal := 0;
    if AFloor.resetDelay <> 0 then
      exit;
    AFloor.sector.specialdata := nil;
    if AFloor.textureChange <> 0 then
      AFloor.sector.floorpic := AFloor.sector.floorpic - AFloor.textureChange;
    TAcsScriptRoutines.P_TagFinished(AFloor.sector.tag);
    TTickRoutines.P_RemoveThinker(@AFloor.thinker);
  end;

end;

//==============================================================================
// EVH_DoFloor
//
//      HANDLE FLOOR TYPES
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_DoFloor(ALine: Pline_t; AArgs: PByteArray; AFloortype: floor_e; const ATag1: integer = -1): boolean;
var
  LSecnum: integer;
  LSec: Psector_t;
  LFloor: Pfloormove_t;
  LMinsize: integer;
  LSide: Pside_t;
  LI: integer;

  function _FindSectorFromTag: integer;
  begin
    if ATag1 < 0 then
      LSecnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(AArgs[0], LSecnum)
    else
      LSecnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(ATag1, LSecnum);
    result := LSecnum;
  end;

begin
  LFloor := nil;

  LSecnum := -1;
  result := false;

  while _FindSectorFromTag >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if Assigned(LSec.specialdata) then
      continue;

    // new floor thinker
    result := true;
    LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
    TDelphiRoutines.memset(LFloor, 0, sizeof(floormove_t));
    TTickRoutines.P_AddThinker(@LFloor.thinker);
    LSec.specialdata := LFloor;
    LFloor.thinker._function.acp1 := @TH_MoveFloor;
    LFloor._type := AFloortype;
    LFloor.crush := false;
    LFloor.speed := AArgs[1] * (FRACUNIT div 8);
    if (AFloortype = FLEV_LOWERTIMES8INSTANT) or (AFloortype = FLEV_RAISETIMES8INSTANT) or
      (AFloortype = FLEV_FLOORTOCEILINGINSTANT) then
      LFloor.speed := 2000 shl FRACBITS;

    case AFloortype of
      FLEV_LOWERFLOOR:
        begin
          LFloor.direction := -1;
          LFloor.sector := LSec;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(LSec);
        end;
      FLEV_LOWERFLOORTOLOWEST:
        begin
          LFloor.direction := -1;
          LFloor.sector := LSec;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindLowestFloorSurrounding(LSec);
        end;
      FLEV_LOWERFLOORTOHIGHEST:
        begin
          LFloor.direction := -1;
          LFloor.sector := LSec;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(LSec) + AArgs[2] * FRACUNIT - 128 * FRACUNIT;
        end;
      FLEV_LOWERFLOORTOLOWESTCEILING:
        begin
          LFloor.direction := -1;
          LFloor.sector := LSec;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec);
        end;
      FLEV_LOWERFLOORBYVALUE:
        begin
          LFloor.direction := -1;
          LFloor.sector := LSec;
          LFloor.floordestheight := LFloor.sector.floorheight - AArgs[2] * FRACUNIT;
        end;
      FLEV_LOWERTIMES8INSTANT,
      FLEV_LOWERBYVALUETIMES8:
        begin
          LFloor.direction := -1;
          LFloor.sector := LSec;
          LFloor.floordestheight := LFloor.sector.floorheight - AArgs[2] * FRACUNIT * 8;
        end;
      FLEV_RAISEFLOORCRUSH:
        begin
          LFloor.crush := AArgs[2] <> 0; // arg[2] := crushing value
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.floordestheight := LSec.ceilingheight - 8 * FRACUNIT;
        end;
      FLEV_RAISEFLOORCRUSHDOOM:
        begin
          LFloor.crush := AArgs[2] <> 0; // arg[2] := crushing value
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec);
          if LFloor.floordestheight > LSec.ceilingheight then
            LFloor.floordestheight := LSec.ceilingheight;
          LFloor.floordestheight := LSec.ceilingheight - 8 * FRACUNIT;
        end;
      FLEV_RAISEFLOOR:
        begin
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec);
          if LFloor.floordestheight > LSec.ceilingheight then
            LFloor.floordestheight := LSec.ceilingheight;
        end;
      FLEV_RAISEFLOORTONEAREST:
        begin
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindNextHighestFloor(LSec, LSec.floorheight);
        end;
      FLEV_RAISEFLOORBYVALUE:
        begin
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.floordestheight := LFloor.sector.floorheight + AArgs[2] * FRACUNIT;
        end;
      FLEV_RAISETOCEILING:
        begin
          LFloor.crush := AArgs[2] <> 0; // arg[2] := crushing value
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.floordestheight := LFloor.sector.ceilingheight - AArgs[3] * FRACUNIT;
        end;
      FLEV_RAISETOLOWESTCEILING:
        begin
          LFloor.crush := AArgs[2] <> 0; // arg[2] := crushing value
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.floordestheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec);
          if LFloor.floordestheight > LSec.ceilingheight then
            LFloor.floordestheight := LSec.ceilingheight;
        end;
      FLEV_RAISETIMES8INSTANT,
      FLEV_RAISEBYVALUETIMES8:
        begin
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.floordestheight := LFloor.sector.floorheight + AArgs[2] * FRACUNIT * 8;
        end;
      FLEV_FLOORTOCEILINGINSTANT:
        begin
          LFloor.crush := AArgs[2] <> 0; // arg[2] := crushing value
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LFloor.floordestheight := LSec.ceilingheight - AArgs[3] * FRACUNIT * 8;
        end;
      FLEV_MOVETOVALUETIMES8:
        begin
          LFloor.sector := LSec;
          LFloor.floordestheight := AArgs[2] * FRACUNIT * 8;
          if AArgs[3] <> 0 then
            LFloor.floordestheight := -LFloor.floordestheight;
          if LFloor.floordestheight > LFloor.sector.floorheight then
            LFloor.direction := 1
          else if LFloor.floordestheight < LFloor.sector.floorheight then
            LFloor.direction := -1
          else // already at lowest position
            result := false;
        end;
      FLEV_MOVETOVALUE:
        begin
          LFloor.sector := LSec;
          LFloor.floordestheight := PSmallInt(@AArgs[2])^ * FRACUNIT;
          if AArgs[4] <> 0 then
            LFloor.floordestheight := -LFloor.floordestheight;
          if LFloor.floordestheight > LFloor.sector.floorheight then
            LFloor.direction := 1
          else if LFloor.floordestheight < LFloor.sector.floorheight then
            LFloor.direction := -1
          else // already at lowest position
            result := false;
        end;
      FLEV_RAISETOTEXTURE:
        begin
          LFloor.direction := 1;
          LFloor.sector := LSec;
          LMinsize := 32000 * FRACUNIT; // Don't overflow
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
          LFloor.floordestheight := TEngineFixedRoutines.FixedInt(LFloor.sector.floorheight) + TEngineFixedRoutines.FixedInt(LMinsize);
          if LFloor.floordestheight > 32000 then
            LFloor.floordestheight := 32000 * FRACUNIT
          else
            LFloor.floordestheight := LFloor.floordestheight * FRACUNIT;
        end;
      else
        result := false;
    end;
    TSlopeRoutines.P_DynamicSlope(LSec);  // JVAL: Slopes
  end;

  if result then
  begin
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LFloor.sector.soundorg), Ord(SEQ_PLATFORM) + Ord(LFloor.sector.seqType));  // JVAL SOS
{$ELSE}
    TSoundRoutines.S_StartSound(@LFloor.sector.soundorg, LFloor.sector.seqType);
{$ENDIF}
  end;
end;

//==============================================================================
//
// EVH_DoFloorAndCeiling
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_DoFloorAndCeiling(ALine: Pline_t; AArgs: PByteArray; ADoraise: boolean): boolean;
var
  LFloor, LCeiling: boolean;
  LSecnum: integer;
  LSec: Psector_t;

  function _FindSectorFromTag: integer;
  begin
    LSecnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(AArgs[0], LSecnum);
    result := LSecnum;
  end;

begin
  if ADoraise then
  begin
    LFloor := EVH_DoFloor(ALine, AArgs, FLEV_RAISEFLOORBYVALUE);
    LSecnum := -1;
    while _FindSectorFromTag >= 0 do
    begin
      LSec := @TSetupBaseRoutines.sectors[LSecnum];
      LSec.specialdata := nil;
    end;
    LCeiling := TUdmfCeilingRoutines.EVH_DoCeiling(ALine, AArgs, CLEV_RAISEBYVALUE);
  end
  else
  begin
    LFloor := EVH_DoFloor(ALine, AArgs, FLEV_LOWERFLOORBYVALUE);
    LSecnum := -1;
    while _FindSectorFromTag >= 0 do
    begin
      LSec := @TSetupBaseRoutines.sectors[LSecnum];
      LSec.specialdata := nil;
    end;
    LCeiling := TUdmfCeilingRoutines.EVH_DoCeiling(ALine, AArgs, CLEV_LOWERBYVALUE);
  end;
  result := LFloor or LCeiling;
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
class procedure TUdmfFloorLocalRoutines.QueueStairSector(ASec: Psector_t; AType: integer; AHeight: integer);
begin
  if (TUdmfFloorData.QueueTail + 1) mod STAIR_QUEUE_SIZE = TUdmfFloorData.QueueHead then
    I_Error('BuildStairs(): Too many branches located.');

  TUdmfFloorData.StairQueue[TUdmfFloorData.QueueTail].sector := ASec;
  TUdmfFloorData.StairQueue[TUdmfFloorData.QueueTail]._type := AType;
  TUdmfFloorData.StairQueue[TUdmfFloorData.QueueTail].height := AHeight;

  TUdmfFloorData.QueueTail := (TUdmfFloorData.QueueTail + 1) mod STAIR_QUEUE_SIZE;
end;

//==============================================================================
//
// DequeueStairSector
//
//==============================================================================
class function TUdmfFloorLocalRoutines.DequeueStairSector(AType: PInteger; AHeight: PInteger): Psector_t;
begin
  if TUdmfFloorData.QueueHead = TUdmfFloorData.QueueTail then
  begin // queue is empty
    result := nil;
    exit;
  end;

  AType^ := TUdmfFloorData.StairQueue[TUdmfFloorData.QueueHead]._type;
  AHeight^ := TUdmfFloorData.StairQueue[TUdmfFloorData.QueueHead].height;
  result := TUdmfFloorData.StairQueue[TUdmfFloorData.QueueHead].sector;
  TUdmfFloorData.QueueHead := (TUdmfFloorData.QueueHead + 1) mod STAIR_QUEUE_SIZE;
end;

//==============================================================================
//
// ProcessStairSector
//
//==============================================================================
class procedure TUdmfFloorLocalRoutines.ProcessStairSector(ASec: Psector_t; AType: integer; AHeight: integer;
  AStairsType: stairs_e; ADelay: integer; AResetDelay: integer);
var
  LI: integer;
  LTsec: Psector_t;
  LFloor: Pfloormove_t;
begin
  //
  // new floor thinker
  //
  AHeight := AHeight + TUdmfFloorData.StepDelta;
  LFloor := TZoneRoutines.Z_Malloc(SizeOf(floormove_t), PU_LEVSPEC, nil);
  TDelphiRoutines.memset(LFloor, 0, SizeOf(floormove_t));
  TTickRoutines.P_AddThinker(@LFloor.thinker);
  ASec.specialdata := LFloor;
  LFloor.thinker._function.acp1 := @TUdmfFloorRoutines.TH_MoveFloor;
  LFloor._type := FLEV_RAISEBUILDSTEP;
  LFloor.direction := TUdmfFloorData.Direction;
  LFloor.sector := ASec;
  LFloor.floordestheight := AHeight;
  case AStairsType of
    STAIRS_NORMAL:
      begin
        LFloor.speed := TUdmfFloorData.Speed;
        if ADelay <> 0 then
        begin
          LFloor.delayTotal := ADelay;
          LFloor.stairsDelayHeight := ASec.floorheight+TUdmfFloorData.StepDelta;
          LFloor.stairsDelayHeightDelta := TUdmfFloorData.StepDelta;
        end;
        LFloor.resetDelay := AResetDelay;
        LFloor.resetDelayCount := AResetDelay;
        LFloor.resetHeight := ASec.floorheight;
      end;
    STAIRS_SYNC:
      begin
        LFloor.speed := TEngineFixedRoutines.FixedMul(TUdmfFloorData.Speed, TEngineFixedRoutines.FixedDiv(AHeight - TUdmfFloorData.StartHeight, TUdmfFloorData.StepDelta));
        LFloor.resetDelay := ADelay; //arg4
        LFloor.resetDelayCount := ADelay;
        LFloor.resetHeight := ASec.floorheight;
      end;
  end;
{$IFDEF HEXEN}
  TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@ASec.soundorg), Ord(SEQ_PLATFORM) + Ord(ASec.seqType));
{$ELSE}
  TSoundRoutines.S_StartSound(@ASec.soundorg, ASec.seqType);
{$ENDIF}

  //
  // Find next sector to doraise
  // Find nearby sector with sector special equal to type
  //
  for LI := 0 to ASec.linecount - 1 do
  begin
    if ASec.lines[LI].flags and ML_TWOSIDED = 0 then
      continue;

    LTsec := ASec.lines[LI].frontsector;
    if (LTsec.special = AType + STAIR_SECTOR_TYPE) and (not Assigned(LTsec.specialdata)) and
       (LTsec.floorpic = TUdmfFloorData.Texture) and (LTsec.validcount <> TRendererMain.validcount) then
    begin
      QueueStairSector(LTsec, AType xor 1, AHeight);
      LTsec.validcount := TRendererMain.validcount;
    end;
    LTsec := ASec.lines[LI].backsector;
    if (LTsec.special = AType + STAIR_SECTOR_TYPE) and (not Assigned(LTsec.specialdata)) and
       (LTsec.floorpic = TUdmfFloorData.Texture) and (LTsec.validcount <> TRendererMain.validcount) then
    begin
      QueueStairSector(LTsec, AType xor 1, AHeight);
      LTsec.validcount := TRendererMain.validcount;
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
class function TUdmfFloorRoutines.EVH_BuildStairs(ALine: Pline_t; AArgs: PByteArray; ADir: integer;
  AStairsType: stairs_e): boolean;
var
  LSecnum: integer;
  LHeight: integer;
  LDelay: integer;
  LResetDelay: integer;
  LSec: Psector_t;
  LQSec: Psector_t;
  LType: integer;

  function _FindSectorFromTag: integer;
  begin
    LSecnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(AArgs[0], LSecnum);
    result := LSecnum;
  end;

  function _DequeueStairSector: Psector_t;
  begin
    LQSec := TUdmfFloorLocalRoutines.DequeueStairSector(@LType, @LHeight);
    result := LQSec;
  end;

begin
  // Set global stairs variables
  TUdmfFloorData.TextureChange := 0;
  TUdmfFloorData.Direction := ADir;
  TUdmfFloorData.StepDelta := TUdmfFloorData.Direction * (AArgs[2] * FRACUNIT);
  TUdmfFloorData.Speed := AArgs[1] * (FRACUNIT div 8);
  LResetDelay := AArgs[4];
  LDelay := AArgs[3];
  if AStairsType = STAIRS_PHASED then
  begin
    TUdmfFloorData.StartDelayDelta := AArgs[3];
    TUdmfFloorData.StartDelay := TUdmfFloorData.StartDelayDelta;
    LResetDelay := TUdmfFloorData.StartDelayDelta;
    LDelay := 0;
    TUdmfFloorData.TextureChange := AArgs[4];
  end;

  LSecnum := -1;

  inc(TRendererMain.validcount);
  while _FindSectorFromTag >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

    TUdmfFloorData.Texture := LSec.floorpic;
    TUdmfFloorData.StartHeight := LSec.floorheight;

    // ALREADY MOVING?  IF SO, KEEP GOING...
    if Assigned(LSec.specialdata) then
      continue;

    TUdmfFloorLocalRoutines.QueueStairSector(LSec, 0, LSec.floorheight);
    LSec.special := 0;
  end;

  while _DequeueStairSector <> nil do // stile-ok: S14 chiamata di funzione: Assigned() vuole una variabile
    TUdmfFloorLocalRoutines.ProcessStairSector(LQSec, LType, LHeight, AStairsType, LDelay, LResetDelay);

  result := true;
end;

//==============================================================================
//
// TH_BuildPillar
//
//==============================================================================
class procedure TUdmfFloorRoutines.TH_BuildPillar(APillar: Ppillar_t);
var
  LRes1, LRes2: result_e;
begin
  // First, doraise the floor
  LRes1 := TH_MovePlane(APillar.sector, APillar.floorSpeed, APillar.floordest,
    APillar.crush, 0, APillar.direction); // floorOrCeiling, direction
  // Then, lower the ceiling
  LRes2 := TH_MovePlane(APillar.sector, APillar.ceilingSpeed,
     APillar.ceilingdest, APillar.crush, 1, -APillar.direction);
  if (LRes1 = RES_PASTDEST) and (LRes2 = RES_PASTDEST) then
  begin
    APillar.sector.specialdata := nil;
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@APillar.sector.soundorg));
{$ELSE}
    TSoundRoutines.S_StopSound(@APillar.sector.soundorg);
{$ENDIF}
    TAcsScriptRoutines.P_TagFinished(APillar.sector.tag);
    TTickRoutines.P_RemoveThinker(@APillar.thinker);
  end;
end;

//==============================================================================
//
// EVH_BuildPillar
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_BuildPillar(ALine: Pline_t; AArgs: PByteArray; ACrush: boolean): boolean;
var
  LSecnum: integer;
  LSec: Psector_t;
  LPillar: Ppillar_t;
  LNewHeight: integer;

  function _FindSectorFromTag: integer;
  begin
    LSecnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(AArgs[0], LSecnum);
    result := LSecnum;
  end;

begin
  result := false;
  LSecnum := -1;
  while _FindSectorFromTag >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];
    if Assigned(LSec.specialdata) then
      continue; // already moving

    if LSec.floorheight = LSec.ceilingheight then
      continue; // pillar is already closed

    result := true;
    if AArgs[2] = 0 then
      LNewHeight := LSec.floorheight + ((LSec.ceilingheight - LSec.floorheight) div 2)
    else
      LNewHeight := LSec.floorheight + (AArgs[2] shl FRACBITS);

    LPillar := TZoneRoutines.Z_Malloc(SizeOf(pillar_t), PU_LEVSPEC, nil);
    LSec.specialdata := LPillar;
    TTickRoutines.P_AddThinker(@LPillar.thinker);
    LPillar.thinker._function.acp1 := @TH_BuildPillar;
    LPillar.sector := LSec;
    if AArgs[2] = 0 then
    begin
      LPillar.ceilingSpeed := AArgs[1] * (FRACUNIT div 8);
      LPillar.floorSpeed := LPillar.ceilingSpeed;
    end
    else if (LNewHeight - LSec.floorheight) > (LSec.ceilingheight - LNewHeight) then
    begin
      LPillar.floorSpeed := AArgs[1] * (FRACUNIT div 8);
      LPillar.ceilingSpeed := TEngineFixedRoutines.FixedMul(LSec.ceilingheight - LNewHeight,
        TEngineFixedRoutines.FixedDiv(LPillar.floorSpeed, LNewHeight - LSec.floorheight));
    end
    else
    begin
      LPillar.ceilingSpeed := AArgs[1] * (FRACUNIT div 8);
      LPillar.floorSpeed := TEngineFixedRoutines.FixedMul(LNewHeight - LSec.floorheight,
        TEngineFixedRoutines.FixedDiv(LPillar.ceilingSpeed, LSec.ceilingheight - LNewHeight));
    end;
    LPillar.floordest := LNewHeight;
    LPillar.ceilingdest := LNewHeight;
    LPillar.direction := 1;
    LPillar.crush := ACrush and (AArgs[3] <> 0); // JVAL SOS
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPillar.sector.soundorg), Ord(SEQ_PLATFORM) + Ord(LPillar.sector.seqType));
{$ELSE}
    TSoundRoutines.S_StartSound(@LPillar.sector.soundorg, LPillar.sector.seqType);
{$ENDIF}
  end;
end;

//==============================================================================
//
// EVH_OpenPillar
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_OpenPillar(ALine: Pline_t; AArgs: PByteArray): boolean;
var
  LSecnum: integer;
  LSec: Psector_t;
  LPillar: Ppillar_t;

  function _FindSectorFromTag: integer;
  begin
    LSecnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(AArgs[0], LSecnum);
    result := LSecnum;
  end;

begin
  result := false;
  LSecnum := -1;
  while _FindSectorFromTag >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];
    if Assigned(LSec.specialdata) then
      continue; // already moving

    if LSec.floorheight <> LSec.ceilingheight then
      continue; // pillar isn't closed

    result := true;
    LPillar := TZoneRoutines.Z_Malloc(SizeOf(pillar_t), PU_LEVSPEC, nil);
    LSec.specialdata := LPillar;
    TTickRoutines.P_AddThinker(@LPillar.thinker);
    LPillar.thinker._function.acp1 := @TH_BuildPillar;
    LPillar.sector := LSec;
    if AArgs[2] = 0 then
      LPillar.floordest := TSpecBaseRoutines.P_FindLowestFloorSurrounding(LSec)
    else
      LPillar.floordest := LSec.floorheight - (AArgs[2] shl FRACBITS);

    if AArgs[3] = 0 then
      LPillar.ceilingdest := TSpecBaseRoutines.P_FindHighestCeilingSurrounding(LSec)
    else
      LPillar.ceilingdest := LSec.ceilingheight + (AArgs[3] shl FRACBITS);

    if (LSec.floorheight - LPillar.floordest) >=
       (LPillar.ceilingdest - LSec.ceilingheight) then
    begin
      LPillar.floorSpeed := AArgs[1] * (FRACUNIT div 8);
      LPillar.ceilingSpeed :=
        TEngineFixedRoutines.FixedMul(LSec.ceilingheight - LPillar.ceilingdest,
          TEngineFixedRoutines.FixedDiv(LPillar.floorSpeed, LPillar.floordest - LSec.floorheight));
    end
    else
    begin
      LPillar.ceilingSpeed := AArgs[1] * (FRACUNIT div 8);
      LPillar.floorSpeed :=
        TEngineFixedRoutines.FixedMul(LPillar.floordest - LSec.floorheight,
          TEngineFixedRoutines.FixedDiv(LPillar.ceilingSpeed, LSec.ceilingheight - LPillar.ceilingdest));
    end;
    LPillar.direction := -1; // open the pillar
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LPillar.sector.soundorg), Ord(SEQ_PLATFORM) + Ord(LPillar.sector.seqType));
{$ELSE}
    TSoundRoutines.S_StartSound(@LPillar.sector.soundorg, LPillar.sector.seqType);
{$ENDIF}
  end;
end;

//==============================================================================
//
// EVH_FloorCrushStop
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_FloorCrushStop(ALine: Pline_t; AArgs: PByteArray): boolean;
var
  LThink: Pthinker_t;
  LFloor: Pfloormove_t;
begin
  result := false;

  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 <> @TH_MoveFloor then
    begin
      LThink := LThink.next;
      continue;
    end;

    LFloor := Pfloormove_t(LThink);
    if LFloor._type <> FLEV_RAISEFLOORCRUSH then
    begin
      LThink := LThink.next;
      continue;
    end;

    // Completely remove the crushing floor
{$IFDEF HEXEN}
    TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@LFloor.sector.soundorg));
{$ELSE}
    TSoundRoutines.S_StopSound(@LFloor.sector.soundorg);
{$ENDIF}
    LFloor.sector.specialdata := nil;
    TAcsScriptRoutines.P_TagFinished(LFloor.sector.tag);
    TTickRoutines.P_RemoveThinker(@LFloor.thinker);
    LThink := LThink.next;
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
class procedure TUdmfFloorRoutines.TH_FloorWaggle(AWaggle: PfloorWaggle_t);
var
  LState: TPlaneWaggleState;
  LFinished: boolean;
begin
  // the waggle keeps its record (it is saved as it is); the library works on a copy of the fields
  LState.OriginalHeight := AWaggle.originalHeight;
  LState.Accumulator := AWaggle.accumulator;
  LState.AccDelta := AWaggle.accDelta;
  LState.TargetScale := AWaggle.targetScale;
  LState.Scale := AWaggle.scale;
  LState.ScaleDelta := AWaggle.scaleDelta;
  LState.Ticker := AWaggle.ticker;
  LState.State := AWaggle.state;

  LFinished := TPlaneWaggle.Tick(LState, AWaggle.sector.floorheight, FloatBobOffsets,
    PlaneHost, AWaggle.sector);

  AWaggle.accumulator := LState.Accumulator;
  AWaggle.scale := LState.Scale;
  AWaggle.ticker := LState.Ticker;
  AWaggle.state := LState.State;

  if LFinished then
  begin // Remove
    AWaggle.sector.specialdata := nil;
    TAcsScriptRoutines.P_TagFinished(AWaggle.sector.tag);
    TTickRoutines.P_RemoveThinker(@AWaggle.thinker);
  end;
end;

//==============================================================================
//
// EVH_StartFloorWaggle
//
//==============================================================================
class function TUdmfFloorRoutines.EVH_StartFloorWaggle(ATag: integer; AHeight: integer; ASpeed: integer;
  AOffset: integer; ATimer: integer): boolean;
var
  LSectorIndex: integer;
  LSector: Psector_t;
  LWaggle: PfloorWaggle_t;

  function _FindSectorFromTag: integer;
  begin
    result :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(ATag, LSectorIndex);
    LSectorIndex := result;
  end;

begin
  result := false;
  LSectorIndex := -1;

  while _FindSectorFromTag >= 0 do
  begin
    LSector := @TSetupBaseRoutines.sectors[LSectorIndex];
    if Assigned(LSector.specialdata) then
      continue; // Already busy with another thinker

    result := true;
    LWaggle := TZoneRoutines.Z_Malloc(SizeOf(floorWaggle_t), PU_LEVSPEC, nil);
    LSector.specialdata := LWaggle;
    LWaggle.thinker._function.acp1 := @TH_FloorWaggle;
    LWaggle.sector := LSector;
    LWaggle.originalHeight := LSector.floorheight;
    LWaggle.accumulator := AOffset * FRACUNIT;
    LWaggle.accDelta := TDelphiRoutines._SHL(ASpeed, 10);
    LWaggle.scale := 0;
    LWaggle.targetScale := TDelphiRoutines._SHL(AHeight, 10);
    LWaggle.scaleDelta := LWaggle.targetScale div (35 + ((3 * 35) * AHeight) div 255);
    if ATimer <> 0 then
      LWaggle.ticker := ATimer * TICRATE
    else
      LWaggle.ticker := -1;

    LWaggle.state := WGLSTATE_EXPAND;
    TTickRoutines.P_AddThinker(@LWaggle.thinker);
  end;
end;

end.

