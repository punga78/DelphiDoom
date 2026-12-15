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
//  Ceiling aninmation (lowering, crushing, raising)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_ceilng;

{$I Doom32.inc}

interface

uses
  z_zone,
  p_spec_h,
  p_spec,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TCeilingRoutines = class sealed
  strict private
    /// <summary>Removes a ceiling and its thinker from the active list</summary>
    class procedure P_RemoveActiveCeiling(AC: Pceiling_t); static;
  public
    /// <summary>The tic of a classic ceiling</summary>
    class procedure T_MoveCeiling(ACeiling: Pceiling_t); static;
    /// <summary>Starts the ceilings tagged by the line</summary>
    class function EV_DoCeiling(ALine: Pline_t; A_type: ceiling_e): integer; static;
    /// <summary>Adds a ceiling to the list of the active ones</summary>
    class procedure P_AddActiveCeiling(AC: Pceiling_t); static;
    /// <summary>Stops the crushers tagged by the line</summary>
    class function EV_CeilingCrushStop(ALine: Pline_t): integer; static;
    /// <summary>Restarts the ceilings in stasis with the tag of the line</summary>
    class function P_ActivateInStasisCeiling(ALine: Pline_t): integer; static;
  end;

implementation

uses
  i_system,
  p_tick,
  p_setup,
  p_slopes,
  p_floor,
  DelphiDoom.Thinkers.Plane.Types,
  DelphiDoom.Thinkers.Ceiling.Types,
  DelphiDoom.Thinkers.Ceiling.Machine,
  DelphiDoom.Engine.Plane.Services,
  DelphiDoom.Engine.Ceiling.Thinker;

//==============================================================================
// P_AddActiveCeiling
//
// Add an active ceiling
//
//==============================================================================
class procedure TCeilingRoutines.P_AddActiveCeiling(AC: Pceiling_t);
var
  LI: integer;
begin
  for LI := 0 to TTickRoutines.P_World.ActiveCeilings.Capacity - 1 do
    if not Assigned(Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI])) then
    begin
      TTickRoutines.P_World.ActiveCeilings.Add(AC);
      exit;
    end;
  I_Warning('P_AddActiveCeiling(): Can not add ceiling, limit %d reached'#13#10, [MAXCEILINGS]);
end;

//==============================================================================
// P_RemoveActiveCeiling
//
// Remove a ceiling's thinker
//
//==============================================================================
class procedure TCeilingRoutines.P_RemoveActiveCeiling(AC: Pceiling_t);
var
  LI: integer;
begin
  for LI := 0 to TTickRoutines.P_World.ActiveCeilings.Capacity - 1 do
    if Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]) = AC then
    begin
      TCeilingThinkerRoutines.CeilingAttach(Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).sector, nil);
      TTickRoutines.P_RemoveThinker(@Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).thinker);
      TTickRoutines.P_World.ActiveCeilings.Release(LI);
      exit;
    end;
end;

//==============================================================================
// P_ActivateInStasisCeiling
//
// Restart a ceiling that's in-stasis
//
//==============================================================================
class function TCeilingRoutines.P_ActivateInStasisCeiling(ALine: Pline_t): integer;
var
  LI: integer;
begin
  result := 0;
  for LI := 0 to TTickRoutines.P_World.ActiveCeilings.Capacity - 1 do
    if (Assigned(Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]))) and
       (Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).tag = ALine.tag) and
       (Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).direction = 0) then
    begin
      Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).direction := Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).olddirection;
      Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).thinker._function.acp1 := @T_MoveCeiling;
      result := 1;
    end;
end;

//==============================================================================
//
// T_MoveCeiling
//
// The tic of a ceiling of Doom, Heretic and Strife: the step is T_MovePlane,
// what follows it is TCeilingMachine (IdTech1\Thinkers); the thinker stays the
// record that the savegames know
//
//==============================================================================
class procedure TCeilingRoutines.T_MoveCeiling(ACeiling: Pceiling_t);
var
  LRes: result_e;
  LMoved: TPlaneMoveResult;
  LState: TCeilingState;
  LActions: TCeilingActions;
begin
  case ACeiling.direction of
    1:
    // UP
      LRes := TFloorRoutines.T_MovePlane(ACeiling.sector,
        ACeiling.speed,
        ACeiling.topheight,
        false, 1, ACeiling.direction);
   -1:
    // DOWN
      LRes := TFloorRoutines.T_MovePlane(ACeiling.sector,
        ACeiling.speed,
        ACeiling.bottomheight,
        ACeiling.crush, 1, ACeiling.direction);
  else
    // IN STASIS
    exit;
  end;

  if LRes = pastdest then
    LMoved := TPlaneMoveResult.PastDest
  else if LRes = crushed then
    LMoved := TPlaneMoveResult.Crushed
  else
    LMoved := TPlaneMoveResult.Ok;

  TCeilingThinkerRoutines.CeilingLoadState(ACeiling, LState);
  LActions := TCeilingMachine.AfterMove(TCeilingThinkerRoutines.CeilingKindOf(ACeiling._type), LState, LMoved,
    TTickState.LevelTime and 7 = 0);
  TCeilingThinkerRoutines.CeilingStoreState(ACeiling, LState);

  if LActions <> [] then
  begin
    TCeilingThinkerRoutines.CeilingApply(ACeiling, LActions);
    if TCeilingAction.Remove in LActions then
      TCeilingRoutines.P_RemoveActiveCeiling(ACeiling);
  end;
end;

//==============================================================================
//
// EV_DoCeiling
// Move a ceiling up/down and all around!
//
//==============================================================================
class function TCeilingRoutines.EV_DoCeiling(ALine: Pline_t; A_type: ceiling_e): integer;
var
  LInitial: boolean;
  LSecnum: integer;
  LSec: Psector_t;
  LCeiling: Pceiling_t;
  LKind: TCeilingKind;
  LProfile: TCeilingProfile;
  LSpawn: TCeilingSpawn;
begin
  LSecnum := -1;
  LKind := TCeilingThinkerRoutines.CeilingKindOf(A_type);
  LProfile := CeilingProfile;

  // Reactivate in-stasis ceilings...for certain types.
  result := 0;
  if TCeilingMachine.WakesUpStopped(LKind) then
  begin
    result := P_ActivateInStasisCeiling(ALine);
    if not LProfile.WakeUpCounts then
      result := 0;
  end;

  LInitial := true;
  while (LSecnum >= 0) or LInitial do
  begin
    LInitial := false;
    LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, LSecnum);
    if LSecnum < 0 then
      break;

    LSec := @TSetupBaseRoutines.sectors[LSecnum];
    if TCeilingThinkerRoutines.CeilingSectorBusy(LSec) then
      continue;

    // new door thinker
    result := 1;
    LCeiling := TZoneRoutines.Z_Malloc(SizeOf(ceiling_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LCeiling.thinker);
    TCeilingThinkerRoutines.CeilingAttach(LSec, LCeiling);
    LCeiling.thinker._function.acp1 := @T_MoveCeiling;
    LCeiling.sector := LSec;
    LCeiling.crush := false;

    // the values of the kind with the rules of the game (TCeilingMachine); a
    // field that the kind does not set stays as the memory of the thinker had it
    LSpawn.Crush := LCeiling.crush;
    LSpawn.TopHeight := LCeiling.topheight;
    LSpawn.BottomHeight := LCeiling.bottomheight;
    LSpawn.Direction := LCeiling.direction;
    LSpawn.Speed := LCeiling.speed;
    case TCeilingMachine.Configure(LKind, LSec.floorheight, LSec.ceilingheight, LProfile, LSpawn) of
      TCeilingNeighbor.TopHighestCeiling:
        LSpawn.TopHeight := TSpecBaseRoutines.P_FindHighestCeilingSurrounding(LSec);
      TCeilingNeighbor.BottomLowestCeiling:
        LSpawn.BottomHeight := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(LSec);
      TCeilingNeighbor.BottomHighestFloor:
        LSpawn.BottomHeight := TSpecBaseRoutines.P_FindHighestFloorSurrounding(LSec);
    end;
    LCeiling.crush := LSpawn.Crush;
    LCeiling.topheight := LSpawn.TopHeight;
    LCeiling.bottomheight := LSpawn.BottomHeight;
    LCeiling.direction := LSpawn.Direction;
    LCeiling.speed := LSpawn.Speed;

    LCeiling.tag := LSec.tag;
    LCeiling._type := A_type;
    P_AddActiveCeiling(LCeiling);
    TSlopeRoutines.P_DynamicSlope(LSec);  // JVAL: Slopes
  end;
end;

//==============================================================================
//
// EV_CeilingCrushStop
// Stop a ceiling from crushing!
//
//==============================================================================
class function TCeilingRoutines.EV_CeilingCrushStop(ALine: Pline_t): integer;
var
  LI: integer;
begin
  result := 0;
  for LI := 0 to TTickRoutines.P_World.ActiveCeilings.Capacity - 1 do
    if (Assigned(Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]))) and
       (Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).tag = ALine.tag) and
       (Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).direction <> 0) then
    begin
      Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).olddirection := Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).direction;
      Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).thinker._function.acv := nil;
      Pceiling_t(TTickRoutines.P_World.ActiveCeilings[LI]).direction := 0; // in-stasis
      result := 1;
    end;
end;

end.
