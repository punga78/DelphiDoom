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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit udmf_plats;

interface

uses
  d_delphi,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUdmfPlatRoutines = class sealed
  public
    //==============================================================================
    //
    // TH_PlatRaise
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of a platform in UDMF maps: loads the plat state from the plat_t record, advances the
    ///   platform machine one tic (moving the sector floor up or down, waiting or stopping) and stores the state
    ///   back, so savegames keep seeing the plat_t record.
    /// </summary>
    class procedure TH_PlatRaise(plat: Pplat_t); static;

    //==============================================================================
    //
    // EVH_DoPlat
    //
    //==============================================================================
    /// <summary>
    ///   Starts a platform of kind _type on every sector with tag args[0] that has no special thinker yet: allocates
    ///   a plat_t in the zone, adds it as a thinker (TH_PlatRaise), configures it from the arguments, registers it as
    ///   an active plat and announces the start. Returns True if at least one platform was started.
    /// </summary>
    class function EVH_DoPlat(line: Pline_t; args: PByteArray; _type: plattype_e; amount: integer): boolean; static;

    //==============================================================================
    //
    // EVH_StopPlat
    //
    //==============================================================================
    /// <summary>
    ///   Stops active platforms: for the active plat entries it sets the tag from args[0] and, when args[0] is not 0,
    ///   clears the sector special data, tells the scripts that the tag is finished, removes the thinker and releases
    ///   the entry, then returns after the first one.
    /// </summary>
    class procedure EVH_StopPlat(line: Pline_t; args: PByteArray); static;

    //==============================================================================
    //
    // PH_AddActivePlat
    //
    //==============================================================================
    /// <summary>
    ///   Adds the plat to the list of active plats of the world (P_World.UdmfPlats); stops with an I_Error when the
    ///   list has no free slot.
    /// </summary>
    class procedure PH_AddActivePlat(plat: Pplat_t); static;

    //==============================================================================
    //
    // PH_RemoveActivePlat
    //
    //==============================================================================
    /// <summary>
    ///   Removes the plat from the active list: clears the specialdata of its sector, signals P_TagFinished for the
    ///   sector tag to the scripts, removes the thinker and releases the list entry. Stops with an I_Error if the
    ///   plat is not in the list.
    /// </summary>
    class procedure PH_RemoveActivePlat(plat: Pplat_t); static;
  end;

implementation

uses
  i_system,
  p_setup,
  p_tick,
  p_acs,
{$IFNDEF HEXEN}
  udmf_spec,
{$ENDIF}
  z_zone,
  DelphiDoom.Thinkers.Platform.Types,
  DelphiDoom.Engine.Plat.Services,
  DelphiDoom.Engine.Plat.Thinker;

//==============================================================================
// TH_PlatRaise
//
//      Move a plat up and down
//      The calculation is TUdmfPlatMachine (IdTech1\Thinkers), the thinker stays
//      the record that the savegames know
//
//==============================================================================
class procedure TUdmfPlatRoutines.TH_PlatRaise(plat: Pplat_t);
var
  state: TPlatState;
begin
  TPlatThinkerRoutines.UdmfPlatLoadState(plat, state);
  UdmfPlatMachine.Tick(plat, plat.sector, TPlatThinkerRoutines.UdmfPlatKindOf(plat._type), state);
  TPlatThinkerRoutines.UdmfPlatStoreState(plat, state);
end;

//==============================================================================
// EVH_DoPlat
//
//      Do Platforms
//      "amount" is only used for SOME platforms.
//
//==============================================================================
class function TUdmfPlatRoutines.EVH_DoPlat(line: Pline_t; args: PByteArray; _type: plattype_e; amount: integer): boolean;
var
  plat: Pplat_t;
  secnum: integer;
  sec: Psector_t;
  state: TPlatState;
begin
  result := false;
  secnum := -1;

  while
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag2(args[0], secnum) >= 0 do
  begin
    sec := @TSetupBaseRoutines.sectors[secnum];
    if sec.specialdata <> nil then
      continue;

    //
    // Find lowest & highest floors around sector
    //
    result := true;
    plat := TZoneRoutines.Z_Malloc(SizeOf(plat_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@plat.thinker);

    plat._type := _type;
    plat.sector := sec;
    plat.sector.specialdata := plat;
    plat.thinker._function.acp1 := @TH_PlatRaise;

    TPlatThinkerRoutines.UdmfPlatLoadState(plat, state);
    UdmfPlatMachine.Configure(sec, TPlatThinkerRoutines.UdmfPlatKindOf(_type), args[0], args[1], args[2], args[3], state);
    TPlatThinkerRoutines.UdmfPlatStoreState(plat, state);

    PH_AddActivePlat(plat);
    UdmfPlatMachine.AnnounceStart(sec);
  end;
end;

//==============================================================================
//
// EVH_StopPlat
//
//==============================================================================
class procedure TUdmfPlatRoutines.EVH_StopPlat(line: Pline_t; args: PByteArray);
var
  i: integer;
begin
  for i := 0 to TTickRoutines.P_World.UdmfPlats.Capacity - 1 do
  begin
    Pplat_t(TTickRoutines.P_World.UdmfPlats[i]).tag := args[0]; // JVAL SOS
    if args[0] <> 0 then
    begin
      Pplat_t(TTickRoutines.P_World.UdmfPlats[i]).sector.specialdata := nil;
      TAcsScriptRoutines.P_TagFinished(Pplat_t(TTickRoutines.P_World.UdmfPlats[i]).sector.tag);
      TTickRoutines.P_RemoveThinker(@Pplat_t(TTickRoutines.P_World.UdmfPlats[i]).thinker);
      TTickRoutines.P_World.UdmfPlats.Release(i);

      exit;
    end;
  end;

end;

//==============================================================================
//
// PH_AddActivePlat
//
//==============================================================================
class procedure TUdmfPlatRoutines.PH_AddActivePlat(plat: Pplat_t);
var
  i: integer;
begin
  for i := 0 to TTickRoutines.P_World.UdmfPlats.Capacity - 1 do
    if Pplat_t(TTickRoutines.P_World.UdmfPlats[i]) = nil then
    begin
      TTickRoutines.P_World.UdmfPlats.Add(plat);
      exit;
    end;
  I_Error('PH_AddActivePlat(): no more plats!');
end;

//==============================================================================
//
// PH_RemoveActivePlat
//
//==============================================================================
class procedure TUdmfPlatRoutines.PH_RemoveActivePlat(plat: Pplat_t);
var
  i: integer;
begin
  for i := 0 to TTickRoutines.P_World.UdmfPlats.Capacity - 1 do
    if plat = Pplat_t(TTickRoutines.P_World.UdmfPlats[i]) then
    begin
      Pplat_t(TTickRoutines.P_World.UdmfPlats[i]).sector.specialdata := nil;
      TAcsScriptRoutines.P_TagFinished(plat.sector.tag);
      TTickRoutines.P_RemoveThinker(@Pplat_t(TTickRoutines.P_World.UdmfPlats[i]).thinker);
      TTickRoutines.P_World.UdmfPlats.Release(i);
      exit;
    end;
  I_Error('PH_RemoveActivePlat(): can''t find plat!');
end;

end.
