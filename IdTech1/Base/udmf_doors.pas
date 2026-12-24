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
//  Door animation code (opening/closing) (UDMF & Hexen)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit udmf_doors;

{$I Doom32.inc}

interface

uses
  d_delphi,
  z_zone,
  m_fixed,
  p_mobj_h,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUdmfDoorRoutines = class sealed
  public
    //==============================================================================
    //
    // TH_VerticalDoor
    //
    //==============================================================================
    /// <summary>
    ///   Thinker function of a door made by UDMF specials: runs one tic of the door state machine (DoorTickUdmf).
    ///   When the door is finished it clears specialdata of the sector, tells the ACS system that the tag finished
    ///   and removes the thinker.
    /// </summary>
    class procedure TH_VerticalDoor(ADoor: Pvldoor_t); static;

    //==============================================================================
    //
    // EVH_DoDoor
    //
    //==============================================================================
    /// <summary>
    ///   Moves the doors of every sector with the tag args[0] that has no special data: allocates a door thinker,
    ///   sets its function and sector, and initializes it for the kind _type with speed args[1] times 1/8 and wait
    ///   args[2]. Returns True if any door was started.
    /// </summary>
    class function EVH_DoDoor(ALine: Pline_t; AArgs: PByteArray; AType: vldoor_e): boolean; static;

    //==============================================================================
    //
    // EVH_VerticalDoor
    //
    //==============================================================================
    /// <summary>
    ///   Opens a door by using the line: the door sector is the one behind the front side. If it is busy returns
    ///   False; otherwise it adds a door thinker initialized from the special and arguments of the line, clears the
    ///   line special when the door is one use, and returns True.
    /// </summary>
    class function EVH_VerticalDoor(ALine: Pline_t; AThing: Pmobj_t): boolean; static;
  end;

implementation

uses
  p_tick,
  p_acs,
{$IFNDEF HEXEN}
  udmf_spec,
{$ENDIF}
  p_setup,
  DelphiDoom.Engine.Door.Thinker;

//==============================================================================
//
// VERTICAL DOORS
//
// TH_VerticalDoor
//
// The state machine of the door (waiting, going down, going up, the sounds and
// the sequences) is in IdTech1\Thinkers (DelphiDoom.Thinkers.Door.*); the thinker
// stays the vldoor_t of the zone memory
//
//==============================================================================
class procedure TUdmfDoorRoutines.TH_VerticalDoor(ADoor: Pvldoor_t);
begin
  if TDoorThinkerRoutines.DoorTickUdmf(ADoor) then
  begin
    ADoor.sector.specialdata := nil;
    TAcsScriptRoutines.P_TagFinished(ADoor.sector.tag);
    TTickRoutines.P_RemoveThinker(@ADoor.thinker); // unlink and free
  end;
end;

//==============================================================================
//
// EVH_DoDoor
//
// Move a door up/down
//
//==============================================================================
class function TUdmfDoorRoutines.EVH_DoDoor(ALine: Pline_t; AArgs: PByteArray; AType: vldoor_e): boolean;
var
  LInitial: boolean;
  LSecnum: integer;
  LSec: Psector_t;
  LDoor: Pvldoor_t;
  LSpeed: fixed_t;
begin
  LSpeed := AArgs[1] * (FRACUNIT div 8);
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
    LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LDoor.thinker);
    LSec.specialdata := LDoor;

    LDoor.thinker._function.acp1 := @TH_VerticalDoor;
    LDoor.sector := LSec;
    // direction, top, wait and sound of the kind: IdTech1\Thinkers
    TDoorThinkerRoutines.DoorInitTagged(LDoor, AType, LSpeed, AArgs[2], true);
  end;
end;

//==============================================================================
//
// EVH_VerticalDoor : open a door manually, no tag value
//
//==============================================================================
class function TUdmfDoorRoutines.EVH_VerticalDoor(ALine: Pline_t; AThing: Pmobj_t): boolean;
var
  LSec: Psector_t;
  LDoor: Pvldoor_t;
  LSide: integer;
begin
  LSide := 0; // only front sides can be used

  // if the sector has an active thinker, use it
  LSec := TSetupBaseRoutines.sides[ALine.sidenum[LSide xor 1]].sector;
  if Assigned(LSec.specialdata) then
  begin
    result := false;
    exit;
  end;

  //
  // new door thinker
  //
  LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@LDoor.thinker);
  LSec.specialdata := LDoor;
  LDoor.thinker._function.acp1 := @TH_VerticalDoor;
  LDoor.sector := LSec;

  // kind, speed, wait, top and sound of the special of the line: IdTech1\Thinkers
  if TDoorThinkerRoutines.DoorInitManual(LDoor, ALine.special, ALine.arg2 * (FRACUNIT div 8), ALine.arg3, true) then
    ALine.special := 0;
  result := true;
end;

end.
