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

{$I Doom32.inc}

unit p_plats;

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
    class procedure T_PlatRaise(plat: Pplat_t); static;

    //==============================================================================
    //
    // EV_DoPlat
    //
    //==============================================================================
    class function EV_DoPlat(line: Pline_t; _type: plattype_e; amount: integer): integer; static;

    //==============================================================================
    //
    // P_ActivateInStasis
    //
    //==============================================================================
    class procedure P_ActivateInStasis(tag: integer); static;

    //==============================================================================
    //
    // EV_StopPlat
    //
    //==============================================================================
    class function EV_StopPlat(line: Pline_t): integer; static;

    //==============================================================================
    //
    // P_AddActivePlat
    //
    //==============================================================================
    class procedure P_AddActivePlat(plat: Pplat_t); static;

    //==============================================================================
    //
    // P_RemoveActivePlat
    //
    //==============================================================================
    class procedure P_RemoveActivePlat(plat: Pplat_t); static;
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
class procedure TPlatRoutines.T_PlatRaise(plat: Pplat_t);
var
  state: TPlatState;
begin
  TPlatThinkerRoutines.PlatLoadState(plat, state);
  PlatMachine.Tick(plat, plat.sector, TPlatThinkerRoutines.PlatKindOf(plat._type), state);
  TPlatThinkerRoutines.PlatStoreState(plat, state);
end;

//==============================================================================
// EV_DoPlat
//
// Do Platforms
//  "amount" is only used for SOME platforms.
//
//==============================================================================
class function TPlatRoutines.EV_DoPlat(line: Pline_t; _type: plattype_e; amount: integer): integer;
var
  plat: Pplat_t;
  secnum: integer;
  sec: Psector_t;
  kind: TPlatKind;
  picture: integer;
  state: TPlatState;
begin
  // Activate all <type> plats that are in_stasis
  if TSpecGameRules.PlatIsToggle(_type) then
  begin
    P_ActivateInStasis(line.tag);
    result := 1;
  end
  else
  begin
    if _type = perpetualRaise then
      P_ActivateInStasis(line.tag);
    result := 0;
  end;

  kind := TPlatThinkerRoutines.PlatKindOf(_type);

  secnum := -1;
  while TSpecGameRules.PlatNextSector(line, secnum) do
  begin
    sec := @TSetupBaseRoutines.sectors[secnum];

    // don't start a second floor function if already moving
    if TSpecGameRules.PlatSectorBusy(sec) then
      continue;

    // Find lowest & highest floors around sector
    result := 1;
    plat := TZoneRoutines.Z_Malloc(SizeOf(plat_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@plat.thinker);

    plat._type := _type;
    plat.sector := sec;
    TSpecGameRules.PlatAttach(plat.sector, plat);
    plat.thinker._function.acp1 := @T_PlatRaise;
    plat.crush := false;
    plat.tag := line.tag;

    // only the two kinds that change the floor look at the side of the line
    if (kind = TPlatKind.RaiseToNearestAndChange) or (kind = TPlatKind.RaiseAndChange) then
      picture := TSetupBaseRoutines.sides[line.sidenum[0]].sector.floorpic
    else
      picture := 0;

    TPlatThinkerRoutines.PlatLoadState(plat, state);
    PlatMachine.Configure(sec, kind, picture, amount, state);
    TPlatThinkerRoutines.PlatStoreState(plat, state);
    P_AddActivePlat(plat);
  end;
end;

//==============================================================================
//
// P_ActivateInStasis
//
//==============================================================================
class procedure TPlatRoutines.P_ActivateInStasis(tag: integer);
var
  i: integer;
  plt: Pplat_t;
begin
  for i := 0 to TTickRoutines.P_World.ActivePlats.Capacity - 1 do
  begin
    plt := Pplat_t(TTickRoutines.P_World.ActivePlats[i]);
    if (plt <> nil) and
      (plt.tag = tag) and
      (plt.status = in_stasis) then
    begin
      // the toggle goes the other way, the others do what they were doing
      plt.status := TPlatThinkerRoutines.PlatEngineStatusOf(
        PlatMachine.WakeUpStatus(TPlatThinkerRoutines.PlatKindOf(plt._type), TPlatThinkerRoutines.PlatStatusOf(plt.oldstatus)));
      plt.thinker._function.acp1 := @T_PlatRaise;
    end;
  end;
end;

//==============================================================================
//
// EV_StopPlat
//
//==============================================================================
class function TPlatRoutines.EV_StopPlat(line: Pline_t): integer;
var
  i: integer;
  plt: Pplat_t;
  state: TPlatState;
begin
  result := 0;
  for i := 0 to TTickRoutines.P_World.ActivePlats.Capacity - 1 do
  begin
    plt := Pplat_t(TTickRoutines.P_World.ActivePlats[i]);
    if (plt <> nil) and
      (plt.status <> in_stasis) and
      (plt.tag = line.tag) then
    begin
      result := 1;
      TPlatThinkerRoutines.PlatLoadState(plt, state);
      PlatMachine.Pause(state);
      plt.oldstatus := TPlatThinkerRoutines.PlatEngineStatusOf(state.OldStatus);
      plt.status := TPlatThinkerRoutines.PlatEngineStatusOf(state.Status);
      plt.thinker._function.acv := nil;
    end;
  end;
end;

//==============================================================================
//
// P_AddActivePlat
//
//==============================================================================
class procedure TPlatRoutines.P_AddActivePlat(plat: Pplat_t);
var
  i: integer;
begin
  for i := 0 to TTickRoutines.P_World.ActivePlats.Capacity - 1 do
    if Pplat_t(TTickRoutines.P_World.ActivePlats[i]) = nil then
    begin
      TTickRoutines.P_World.ActivePlats.Add(plat);
      exit;
    end;

  I_Error('P_AddActivePlat(): no more plats!');
end;

//==============================================================================
//
// P_RemoveActivePlat
//
//==============================================================================
class procedure TPlatRoutines.P_RemoveActivePlat(plat: Pplat_t);
var
  i: integer;
begin
  for i := 0 to TTickRoutines.P_World.ActivePlats.Capacity - 1 do
    if plat = Pplat_t(TTickRoutines.P_World.ActivePlats[i]) then
    begin
      TSpecGameRules.PlatDetach(Pplat_t(TTickRoutines.P_World.ActivePlats[i]).sector);
      TTickRoutines.P_RemoveThinker(@Pplat_t(TTickRoutines.P_World.ActivePlats[i]).thinker);
      TTickRoutines.P_World.ActivePlats.Release(i);
      exit;
    end;

  I_Error('P_RemoveActivePlat(): can''t find plat!');
end;

end.
