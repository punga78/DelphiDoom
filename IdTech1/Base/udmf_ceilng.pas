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
//  Ceiling aninmation (lowering, crushing, raising) (UDMF & Hexen)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit udmf_ceilng;

{$I Doom32.inc}

interface

uses
  d_delphi,
  z_zone,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUdmfCeilingRoutines = class sealed
  public
    //==============================================================================
    //
    // TH_MoveCeiling
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of a ceiling mover of the UDMF and Hexen specials: moves the ceiling up toward topheight or
    ///   down toward bottomheight (crushing if set). At the destination it stops the sound; crushers reverse
    ///   direction and change speed, other types remove the ceiling from the active list.
    /// </summary>
    class procedure TH_MoveCeiling(ACeiling: Pceiling_t); static;

    //==============================================================================
    //
    // EVH_DoCeiling
    //
    //==============================================================================
    /// <summary>
    ///   Starts a ceiling thinker of the given type for every sector with the tag args[0] that is not busy: speed
    ///   from args[1], crush flag and heights from the other args according to the type. Registers it in the active
    ///   ceilings, starts the sound and updates dynamic slopes. Returns True if a ceiling was started.
    /// </summary>
    class function EVH_DoCeiling(ALine: Pline_t; AArgs: PByteArray; AType: ceiling_e): boolean; static;

    //==============================================================================
    //
    // PH_AddActiveCeiling
    //
    //==============================================================================
    /// <summary>
    ///   Adds ceiling c to the list of active ceilings in the world (used to find them for crush stop and saves);
    ///   only a warning is printed if the list is full.
    /// </summary>
    class procedure PH_AddActiveCeiling(AC: Pceiling_t); static;

    //==============================================================================
    //
    // EVH_CeilingCrushStop
    //
    //==============================================================================
    /// <summary>
    ///   Stops the active crushing ceiling whose tag is args[0]: stops its sound, clears the sector specialdata,
    ///   removes the thinker, notifies ACS that the tag finished and releases it from the list. Returns True if one
    ///   was found.
    /// </summary>
    class function EVH_CeilingCrushStop(ALine: Pline_t; AArgs: PByteArray): boolean; static;
  end;

implementation

uses
  i_system,
  m_fixed,
  p_acs,
  p_mobj_h,
  p_tick,
  p_setup,
  p_slopes,
{$IFDEF HEXEN}
  s_sndseq,
{$ELSE}
  s_sound,
  udmf_spec,
{$ENDIF}
  udmf_floor;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUdmfCeilingLocalRoutines = class sealed
  public
    class procedure PH_RemoveActiveCeiling(AC: Pceiling_t); static;
  end;

//==============================================================================
// PH_AddActiveCeiling
//
// Add an active ceiling
//
//==============================================================================
class procedure TUdmfCeilingRoutines.PH_AddActiveCeiling(AC: Pceiling_t);
var
  LI: integer;
begin
  for LI := 0 to TTickRoutines.P_World.UdmfCeilings.Capacity - 1 do
    if not Assigned(Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI])) then
    begin
      TTickRoutines.P_World.UdmfCeilings.Add(AC);
      exit;
    end;
  I_Warning('PH_AddActiveCeiling(): Can not add ceiling, limit %d reached'#13#10, [MAXCEILINGS]);
end;

//==============================================================================
// P_RemoveActiveCeiling
//
// Remove a ceiling's thinker
//
//==============================================================================
class procedure TUdmfCeilingLocalRoutines.PH_RemoveActiveCeiling(AC: Pceiling_t);
var
  LI: integer;
begin
  for LI := 0 to TTickRoutines.P_World.UdmfCeilings.Capacity - 1 do
    if Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI]) = AC then
    begin
      Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI]).sector.specialdata := nil;
      TTickRoutines.P_RemoveThinker(@Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI]).thinker);
      TAcsScriptRoutines.P_TagFinished(Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI]).sector.tag);
      TTickRoutines.P_World.UdmfCeilings.Release(LI);
      exit;
    end;
end;

//==============================================================================
//
// TH_MoveCeiling
//
//==============================================================================
class procedure TUdmfCeilingRoutines.TH_MoveCeiling(ACeiling: Pceiling_t);
var
  LRes: result_e;
begin
  case ACeiling.direction of
    0:
    // IN STASIS
      begin
      end;
    1:
    // UP
      begin
        LRes := TUdmfFloorRoutines.TH_MovePlane(ACeiling.sector,
          ACeiling.speed,
          ACeiling.topheight,
          false, 1, ACeiling.direction);

        if LRes = RES_PASTDEST then
        begin
{$IFDEF HEXEN}
          TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@ACeiling.sector.soundorg));
{$ELSE}
          TSoundRoutines.S_StopSound(@ACeiling.sector.soundorg);
{$ENDIF}
          if ACeiling._type = CLEV_CRUSHANDRAISE then
          begin
            ACeiling.direction := -1;
            ACeiling.speed := ACeiling.speed * 2;
          end
          else
            TUdmfCeilingLocalRoutines.PH_RemoveActiveCeiling(ACeiling);
        end;
      end;
   -1:
    // DOWN
      begin
        LRes := TUdmfFloorRoutines.TH_MovePlane(ACeiling.sector,
          ACeiling.speed,
          ACeiling.bottomheight,
          ACeiling.crush, 1, ACeiling.direction);

        if LRes = RES_PASTDEST then
        begin
{$IFDEF HEXEN}
          TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@ACeiling.sector.soundorg));
{$ELSE}
          TSoundRoutines.S_StopSound(@ACeiling.sector.soundorg);
{$ENDIF}
          case ACeiling._type of
            CLEV_CRUSHANDRAISE,
            CLEV_CRUSHRAISEANDSTAY:
              begin
                ACeiling.direction := 1;
                ACeiling.speed := ACeiling.speed div 2;
              end;
          else
            TUdmfCeilingLocalRoutines.PH_RemoveActiveCeiling(ACeiling);
          end;
        end;
      end;
  end;
end;

//==============================================================================
//
// EVH_DoCeiling
// Move a ceiling up/down and all around!
//
//==============================================================================
class function TUdmfCeilingRoutines.EVH_DoCeiling(ALine: Pline_t; AArgs: PByteArray; AType: ceiling_e): boolean;
var
  LInitial: boolean;
  LSecnum: integer;
  LSec: Psector_t;
  LCeiling: Pceiling_t;
  LDestHeight: integer;
begin
  LSecnum := -1;
  result := false;

  LInitial := true;
  while (LSecnum >= 0) or LInitial do
  begin
    LInitial := false;
    LSecnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(AArgs[0], LSecnum);
    if LSecnum < 0 then
      break;

    LSec := @TSetupBaseRoutines.sectors[LSecnum];
    if Assigned(LSec.specialdata) then
      continue;

    // new door thinker
    result := true;
    LCeiling := TZoneRoutines.Z_Malloc(SizeOf(ceiling_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LCeiling.thinker);
    LSec.specialdata := LCeiling;
    LCeiling.thinker._function.acp1 := @TH_MoveCeiling;
    LCeiling.sector := LSec;
    LCeiling.crush := false;
    LCeiling.speed := AArgs[1] * (FRACUNIT div 8);

    case AType of
      CLEV_CRUSHRAISEANDSTAY:
        begin
          LCeiling.crush := AArgs[2] <> 0; // arg[2] := crushing value
          LCeiling.topheight := LSec.ceilingheight;
          LCeiling.bottomheight := LSec.floorheight + (8 * FRACUNIT);
          LCeiling.direction := -1;
        end;
      CLEV_CRUSHANDRAISE,
      CLEV_LOWERANDCRUSH,
      CLEV_LOWERTOFLOOR:
        begin
          if AType = CLEV_CRUSHANDRAISE then
            LCeiling.topheight := LSec.ceilingheight
          else if AType = CLEV_LOWERANDCRUSH then
          begin
            LCeiling.topheight := LSec.ceilingheight;
            if AArgs[2] <> 0 then
              LCeiling.crush := true // arg[2] := crushing value
            else
              LCeiling.crush := false;
          end;
          LCeiling.bottomheight := LSec.floorheight;
          if AType <> CLEV_LOWERTOFLOOR then
            LCeiling.bottomheight := LCeiling.bottomheight + 8 * FRACUNIT;
          LCeiling.direction := -1;
        end;
      CLEV_RAISETOHIGHEST:
        begin
          LCeiling.topheight := TSpecBaseRoutines.P_FindHighestCeilingSurrounding(LSec);
          LCeiling.direction := 1;
        end;
      CLEV_LOWERBYVALUE:
        begin
          LCeiling.bottomheight := LSec.ceilingheight - AArgs[2] * FRACUNIT;
          LCeiling.direction := -1;
        end;
      CLEV_LOWERBYVALUETIMES8:
        begin
          LCeiling.bottomheight := LSec.ceilingheight - 8 * AArgs[2] * FRACUNIT;
          LCeiling.direction := -1;
        end;
      CLEV_LOWERTOMAXFLOOR:
        begin
          LCeiling.bottomheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(LSec);
          LCeiling.direction := -1;
        end;
      CLEV_LOWERTOLOWEST:
        begin
          LCeiling.bottomheight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec);
          LCeiling.direction := -1;
        end;
      CLEV_RAISEBYVALUE:
        begin
          LCeiling.topheight := LSec.ceilingheight + AArgs[2] * FRACUNIT;
          LCeiling.direction := 1;
        end;
      CLEV_RAISEBYVALUETIMES8:
        begin
          LCeiling.topheight := LSec.ceilingheight + 8 * AArgs[2] * FRACUNIT;
          LCeiling.direction := 1;
        end;
      CLEV_MOVETOVALUETIMES8:
        begin
          LDestHeight := AArgs[2] * FRACUNIT * 8;
          if AArgs[3] <> 0 then
            LDestHeight := -LDestHeight;
          if LSec.ceilingheight <= LDestHeight then
          begin
            LCeiling.direction := 1;
            LCeiling.topheight := LDestHeight;
            if LSec.ceilingheight = LDestHeight then
              result := false;
          end
          else if LSec.ceilingheight > LDestHeight then
          begin
            LCeiling.direction := -1;
            LCeiling.bottomheight := LDestHeight;
          end;
        end;
      CLEV_MOVETOVALUEANDCRUSH:
        begin
          LDestHeight := PSmallInt(@AArgs[2])^ * FRACUNIT;
          if LSec.ceilingheight <= LDestHeight then
          begin
            LCeiling.direction := 1;
            LCeiling.topheight := LDestHeight;
            if LSec.ceilingheight = LDestHeight then
              result := false;
          end
          else if LSec.ceilingheight > LDestHeight then
          begin
            LCeiling.direction := -1;
            LCeiling.bottomheight := LDestHeight;
          end;
          if AArgs[4] <> 0 then
            LCeiling.crush := true // arg[4] := crushing value
          else
            LCeiling.crush := false;
        end;
      CLEV_MOVETOVALUE:
        begin
          LDestHeight := PSmallInt(@AArgs[2])^ * FRACUNIT;
          if AArgs[4] <> 0 then
            LDestHeight := -LDestHeight;
          if LSec.ceilingheight <= LDestHeight then
          begin
            LCeiling.direction := 1;
            LCeiling.topheight := LDestHeight;
            if LSec.ceilingheight = LDestHeight then
              result := false;
          end
          else if LSec.ceilingheight > LDestHeight then
          begin
            LCeiling.direction := -1;
            LCeiling.bottomheight := LDestHeight;
          end;
        end;
      CLEV_RAISETOHIGHESTFLOOR:
        begin
          LCeiling.topheight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(LSec);
          LCeiling.direction := 1;
        end;
      else
        result := false;
    end;

    LCeiling.tag := LSec.tag;
    LCeiling._type := AType;
    PH_AddActiveCeiling(LCeiling);
    if result then
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LCeiling.sector.soundorg), Ord(SEQ_PLATFORM) + Ord(LCeiling.sector.seqType));
{$ELSE}
      TSoundRoutines.S_StartSound(@LCeiling.sector.soundorg, LCeiling.sector.seqType);
{$ENDIF}
    TSlopeRoutines.P_DynamicSlope(LSec);  // JVAL: Slopes
  end;
end;

//==============================================================================
//
// EVH_CeilingCrushStop
// Stop a ceiling from crushing!
//
//==============================================================================
class function TUdmfCeilingRoutines.EVH_CeilingCrushStop(ALine: Pline_t; AArgs: PByteArray): boolean;
var
  LI: integer;
begin
  result := false;
  for LI := 0 to TTickRoutines.P_World.UdmfCeilings.Capacity - 1 do
    if (Assigned(Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI]))) and
       (Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI]).tag = AArgs[0]) then
    begin
{$IFDEF HEXEN}
      TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI]).sector.soundorg));
{$ELSE}
      TSoundRoutines.S_StopSound(@Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI]).sector.soundorg);
{$ENDIF}
      Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI]).sector.specialdata := nil;
      TTickRoutines.P_RemoveThinker(@Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI]).thinker);
      TAcsScriptRoutines.P_TagFinished(Pceiling_t(TTickRoutines.P_World.UdmfCeilings[LI]).sector.tag);
      TTickRoutines.P_World.UdmfCeilings.Release(LI);
      result := true;
      exit;
    end;
end;

end.
