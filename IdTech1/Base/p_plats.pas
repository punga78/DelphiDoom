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
//  Plats (i.e. elevator platforms) code, raising/lowering.
//  One copy for Doom, Heretic and Strife: what differs (the field of the sector that
//  holds the thinker, the toggle platforms, the search of the sectors) is TSpecGameRules.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_plats;

{$I Doom32.inc}

interface

uses
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TPlatRoutines = class sealed
  public
    //==============================================================================
    //
    // T_PlatRaise
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of a lift or platform: loads the plat_t record into a TPlatState, lets PlatMachine.Tick
    ///   move the sector floor for the platform kind, and stores the state back. The thinker stays the plat_t record
    ///   that savegames know.
    /// </summary>
    class procedure T_PlatRaise(APlat: Pplat_t); static;

    //==============================================================================
    //
    // EV_DoPlat
    //
    //==============================================================================
    /// <summary>
    ///   Starts the platform action of type _type for every sector with the tag of line. Toggle types wake up
    ///   platforms in stasis with the same tag (result 1), perpetualRaise also wakes them; otherwise each non busy
    ///   sector gets a new plat_t thinker (zone allocated, PU_LEVSPEC) configured by PlatMachine with the floor
    ///   picture of the line side for the change types and amount where the type needs it. Returns 1 if anything was
    ///   started or woken, else 0.
    /// </summary>
    class function EV_DoPlat(ALine: Pline_t; AType: plattype_e; AAmount: integer): integer; static;

    //==============================================================================
    //
    // P_ActivateInStasis
    //
    //==============================================================================
    /// <summary>
    ///   Wakes every active platform with the given tag that is in stasis: its status becomes the one
    ///   PlatMachine.WakeUpStatus gives (the toggle goes the other way, the others resume what they were doing) and
    ///   the thinker function is set back to T_PlatRaise.
    /// </summary>
    class procedure P_ActivateInStasis(ATag: integer); static;

    //==============================================================================
    //
    // EV_StopPlat
    //
    //==============================================================================
    /// <summary>
    ///   Puts to stasis every active platform with the tag of line that is moving: PlatMachine.Pause saves the old
    ///   status, the status changes to in stasis and the thinker function is cleared so it stops running. Returns 1
    ///   if at least one platform was stopped, else 0.
    /// </summary>
    class function EV_StopPlat(ALine: Pline_t): integer; static;

    //==============================================================================
    //
    // P_AddActivePlat
    //
    //==============================================================================
    /// <summary>
    ///   Stores plat in the first free slot of the world list of active platforms (ActivePlats); stops the game with
    ///   I_Error when the list is full.
    /// </summary>
    class procedure P_AddActivePlat(APlat: Pplat_t); static;

    //==============================================================================
    //
    // P_RemoveActivePlat
    //
    //==============================================================================
    /// <summary>
    ///   Removes plat from the active platforms list: detaches it from its sector, removes its thinker with
    ///   P_RemoveThinker and releases the slot. Stops the game with I_Error when the platform is not in the list.
    /// </summary>
    class procedure P_RemoveActivePlat(APlat: Pplat_t); static;
  end;

implementation

uses
  i_system,
  p_tick,
  p_setup,
  z_zone,
  DelphiDoom.Thinkers.Platform.Types,
  DelphiDoom.Engine.Plat.Services,
  DelphiDoom.Engine.Plat.Thinker;

//==============================================================================
//
// T_PlatRaise
//
// The tic of a platform: the calculation is TPlatMachine (IdTech1\Thinkers), the
// thinker stays the record that the savegames know
//
//==============================================================================
class procedure TPlatRoutines.T_PlatRaise(APlat: Pplat_t);
var
  LState: TPlatState;
begin
  TPlatThinkerRoutines.PlatLoadState(APlat, LState);
  PlatMachine.Tick(APlat, APlat.sector, TPlatThinkerRoutines.PlatKindOf(APlat._type), LState);
  TPlatThinkerRoutines.PlatStoreState(APlat, LState);
end;

//==============================================================================
// EV_DoPlat
//
// Do Platforms
//  "amount" is only used for SOME platforms.
//
//==============================================================================
class function TPlatRoutines.EV_DoPlat(ALine: Pline_t; AType: plattype_e; AAmount: integer): integer;
var
  LPlat: Pplat_t;
  LSecnum: integer;
  LSec: Psector_t;
  LKind: TPlatKind;
  LPicture: integer;
  LState: TPlatState;
begin
  // Activate all <type> plats that are in_stasis
  if TSpecGameRules.PlatIsToggle(AType) then
  begin
    P_ActivateInStasis(ALine.tag);
    result := 1;
  end
  else
  begin
    if AType = perpetualRaise then
      P_ActivateInStasis(ALine.tag);
    result := 0;
  end;

  LKind := TPlatThinkerRoutines.PlatKindOf(AType);

  LSecnum := -1;
  while TSpecGameRules.PlatNextSector(ALine, LSecnum) do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];

    // don't start a second floor function if already moving
    if TSpecGameRules.PlatSectorBusy(LSec) then
      continue;

    // Find lowest & highest floors around sector
    result := 1;
    LPlat := TZoneRoutines.Z_Malloc(SizeOf(plat_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LPlat.thinker);

    LPlat._type := AType;
    LPlat.sector := LSec;
    TSpecGameRules.PlatAttach(LPlat.sector, LPlat);
    LPlat.thinker._function.acp1 := @T_PlatRaise;
    LPlat.crush := false;
    LPlat.tag := ALine.tag;

    // only the two kinds that change the floor look at the side of the line
    if (LKind = TPlatKind.RaiseToNearestAndChange) or (LKind = TPlatKind.RaiseAndChange) then
      LPicture := TSetupBaseRoutines.sides[ALine.sidenum[0]].sector.floorpic
    else
      LPicture := 0;

    TPlatThinkerRoutines.PlatLoadState(LPlat, LState);
    PlatMachine.Configure(LSec, LKind, LPicture, AAmount, LState);
    TPlatThinkerRoutines.PlatStoreState(LPlat, LState);
    P_AddActivePlat(LPlat);
  end;
end;

//==============================================================================
//
// P_ActivateInStasis
//
//==============================================================================
class procedure TPlatRoutines.P_ActivateInStasis(ATag: integer);
var
  LI: integer;
  LPlt: Pplat_t;
begin
  for LI := 0 to TTickRoutines.P_World.ActivePlats.Capacity - 1 do
  begin
    LPlt := Pplat_t(TTickRoutines.P_World.ActivePlats[LI]);
    if (Assigned(LPlt)) and
      (LPlt.tag = ATag) and
      (LPlt.status = in_stasis) then
    begin
      // the toggle goes the other way, the others do what they were doing
      LPlt.status := TPlatThinkerRoutines.PlatEngineStatusOf(
        PlatMachine.WakeUpStatus(TPlatThinkerRoutines.PlatKindOf(LPlt._type), TPlatThinkerRoutines.PlatStatusOf(LPlt.oldstatus)));
      LPlt.thinker._function.acp1 := @T_PlatRaise;
    end;
  end;
end;

//==============================================================================
//
// EV_StopPlat
//
//==============================================================================
class function TPlatRoutines.EV_StopPlat(ALine: Pline_t): integer;
var
  LI: integer;
  LPlt: Pplat_t;
  LState: TPlatState;
begin
  result := 0;
  for LI := 0 to TTickRoutines.P_World.ActivePlats.Capacity - 1 do
  begin
    LPlt := Pplat_t(TTickRoutines.P_World.ActivePlats[LI]);
    if (Assigned(LPlt)) and
      (LPlt.status <> in_stasis) and
      (LPlt.tag = ALine.tag) then
    begin
      result := 1;
      TPlatThinkerRoutines.PlatLoadState(LPlt, LState);
      PlatMachine.Pause(LState);
      LPlt.oldstatus := TPlatThinkerRoutines.PlatEngineStatusOf(LState.OldStatus);
      LPlt.status := TPlatThinkerRoutines.PlatEngineStatusOf(LState.Status);
      LPlt.thinker._function.acv := nil;
    end;
  end;
end;

//==============================================================================
//
// P_AddActivePlat
//
//==============================================================================
class procedure TPlatRoutines.P_AddActivePlat(APlat: Pplat_t);
var
  LI: integer;
begin
  for LI := 0 to TTickRoutines.P_World.ActivePlats.Capacity - 1 do
    if not Assigned(Pplat_t(TTickRoutines.P_World.ActivePlats[LI])) then
    begin
      TTickRoutines.P_World.ActivePlats.Add(APlat);
      exit;
    end;

  I_Error('P_AddActivePlat(): no more plats!');
end;

//==============================================================================
//
// P_RemoveActivePlat
//
//==============================================================================
class procedure TPlatRoutines.P_RemoveActivePlat(APlat: Pplat_t);
var
  LI: integer;
begin
  for LI := 0 to TTickRoutines.P_World.ActivePlats.Capacity - 1 do
    if APlat = Pplat_t(TTickRoutines.P_World.ActivePlats[LI]) then
    begin
      TSpecGameRules.PlatDetach(Pplat_t(TTickRoutines.P_World.ActivePlats[LI]).sector);
      TTickRoutines.P_RemoveThinker(@Pplat_t(TTickRoutines.P_World.ActivePlats[LI]).thinker);
      TTickRoutines.P_World.ActivePlats.Release(LI);
      exit;
    end;

  I_Error('P_RemoveActivePlat(): can''t find plat!');
end;

end.
