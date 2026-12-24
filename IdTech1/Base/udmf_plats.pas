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

unit udmf_plats;

{$I Doom32.inc}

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
    class procedure TH_PlatRaise(APlat: Pplat_t); static;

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
    class function EVH_DoPlat(ALine: Pline_t; AArgs: PByteArray; AType: plattype_e; AAmount: integer): boolean; static;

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
    class procedure EVH_StopPlat(ALine: Pline_t; AArgs: PByteArray); static;

    //==============================================================================
    //
    // PH_AddActivePlat
    //
    //==============================================================================
    /// <summary>
    ///   Adds the plat to the list of active plats of the world (P_World.UdmfPlats); stops with an I_Error when the
    ///   list has no free slot.
    /// </summary>
    class procedure PH_AddActivePlat(APlat: Pplat_t); static;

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
    class procedure PH_RemoveActivePlat(APlat: Pplat_t); static;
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
class procedure TUdmfPlatRoutines.TH_PlatRaise(APlat: Pplat_t);
var
  LState: TPlatState;
begin
  TPlatThinkerRoutines.UdmfPlatLoadState(APlat, LState);
  UdmfPlatMachine.Tick(APlat, APlat.sector, TPlatThinkerRoutines.UdmfPlatKindOf(APlat._type), LState);
  TPlatThinkerRoutines.UdmfPlatStoreState(APlat, LState);
end;

//==============================================================================
// EVH_DoPlat
//
//      Do Platforms
//      "amount" is only used for SOME platforms.
//
//==============================================================================
class function TUdmfPlatRoutines.EVH_DoPlat(ALine: Pline_t; AArgs: PByteArray; AType: plattype_e; AAmount: integer): boolean;
var
  LPlat: Pplat_t;
  LSecnum: integer;
  LSec: Psector_t;
  LState: TPlatState;
begin
  result := false;
  LSecnum := -1;

  while
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag2(AArgs[0], LSecnum) >= 0 do
  begin
    LSec := @TSetupBaseRoutines.sectors[LSecnum];
    if Assigned(LSec.specialdata) then
      continue;

    //
    // Find lowest & highest floors around sector
    //
    result := true;
    LPlat := TZoneRoutines.Z_Malloc(SizeOf(plat_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LPlat.thinker);

    LPlat._type := AType;
    LPlat.sector := LSec;
    LPlat.sector.specialdata := LPlat;
    LPlat.thinker._function.acp1 := @TH_PlatRaise;

    TPlatThinkerRoutines.UdmfPlatLoadState(LPlat, LState);
    UdmfPlatMachine.Configure(LSec, TPlatThinkerRoutines.UdmfPlatKindOf(AType), AArgs[0], AArgs[1], AArgs[2], AArgs[3], LState);
    TPlatThinkerRoutines.UdmfPlatStoreState(LPlat, LState);

    PH_AddActivePlat(LPlat);
    UdmfPlatMachine.AnnounceStart(LSec);
  end;
end;

//==============================================================================
//
// EVH_StopPlat
//
//==============================================================================
class procedure TUdmfPlatRoutines.EVH_StopPlat(ALine: Pline_t; AArgs: PByteArray);
var
  LI: integer;
begin
  for LI := 0 to TTickRoutines.P_World.UdmfPlats.Capacity - 1 do
  begin
    Pplat_t(TTickRoutines.P_World.UdmfPlats[LI]).tag := AArgs[0]; // JVAL SOS
    if AArgs[0] <> 0 then
    begin
      Pplat_t(TTickRoutines.P_World.UdmfPlats[LI]).sector.specialdata := nil;
      TAcsScriptRoutines.P_TagFinished(Pplat_t(TTickRoutines.P_World.UdmfPlats[LI]).sector.tag);
      TTickRoutines.P_RemoveThinker(@Pplat_t(TTickRoutines.P_World.UdmfPlats[LI]).thinker);
      TTickRoutines.P_World.UdmfPlats.Release(LI);

      exit;
    end;
  end;

end;

//==============================================================================
//
// PH_AddActivePlat
//
//==============================================================================
class procedure TUdmfPlatRoutines.PH_AddActivePlat(APlat: Pplat_t);
var
  LI: integer;
begin
  for LI := 0 to TTickRoutines.P_World.UdmfPlats.Capacity - 1 do
    if not Assigned(Pplat_t(TTickRoutines.P_World.UdmfPlats[LI])) then
    begin
      TTickRoutines.P_World.UdmfPlats.Add(APlat);
      exit;
    end;
  I_Error('PH_AddActivePlat(): no more plats!');
end;

//==============================================================================
//
// PH_RemoveActivePlat
//
//==============================================================================
class procedure TUdmfPlatRoutines.PH_RemoveActivePlat(APlat: Pplat_t);
var
  LI: integer;
begin
  for LI := 0 to TTickRoutines.P_World.UdmfPlats.Capacity - 1 do
    if APlat = Pplat_t(TTickRoutines.P_World.UdmfPlats[LI]) then
    begin
      Pplat_t(TTickRoutines.P_World.UdmfPlats[LI]).sector.specialdata := nil;
      TAcsScriptRoutines.P_TagFinished(APlat.sector.tag);
      TTickRoutines.P_RemoveThinker(@Pplat_t(TTickRoutines.P_World.UdmfPlats[LI]).thinker);
      TTickRoutines.P_World.UdmfPlats.Release(LI);
      exit;
    end;
  I_Error('PH_RemoveActivePlat(): can''t find plat!');
end;

end.
