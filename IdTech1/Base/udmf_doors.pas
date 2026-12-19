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

{$I Doom32.inc}

unit udmf_doors;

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
    class procedure TH_VerticalDoor(door: Pvldoor_t); static;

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
    class function EVH_DoDoor(line: Pline_t; args: PByteArray; _type: vldoor_e): boolean; static;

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
    class function EVH_VerticalDoor(line: Pline_t; thing: Pmobj_t): boolean; static;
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
class procedure TUdmfDoorRoutines.TH_VerticalDoor(door: Pvldoor_t);
begin
  if TDoorThinkerRoutines.DoorTickUdmf(door) then
  begin
    door.sector.specialdata := nil;
    TAcsScriptRoutines.P_TagFinished(door.sector.tag);
    TTickRoutines.P_RemoveThinker(@door.thinker); // unlink and free
  end;
end;

//==============================================================================
//
// EVH_DoDoor
//
// Move a door up/down
//
//==============================================================================
class function TUdmfDoorRoutines.EVH_DoDoor(line: Pline_t; args: PByteArray; _type: vldoor_e): boolean;
var
  initial: boolean;
  secnum: integer;
  sec: Psector_t;
  door: Pvldoor_t;
  speed: fixed_t;
begin
  speed := args[1] * (FRACUNIT div 8);
  secnum := -1;
  result := false;

  initial := true;
  while (secnum >= 0) or initial do
  begin
    initial := false;
    secnum :=
{$IFNDEF HEXEN}TUdmfSpecRoutines.
{$ENDIF}P_FindSectorFromTag(args[0], secnum);
    if secnum < 0 then
      break;

    sec := @TSetupBaseRoutines.sectors[secnum];
    if sec.specialdata <> nil then
      continue;

    // new door thinker
    result := true;
    door := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@door.thinker);
    sec.specialdata := door;

    door.thinker._function.acp1 := @TH_VerticalDoor;
    door.sector := sec;
    // direction, top, wait and sound of the kind: IdTech1\Thinkers
    TDoorThinkerRoutines.DoorInitTagged(door, _type, speed, args[2], true);
  end;
end;

//==============================================================================
//
// EVH_VerticalDoor : open a door manually, no tag value
//
//==============================================================================
class function TUdmfDoorRoutines.EVH_VerticalDoor(line: Pline_t; thing: Pmobj_t): boolean;
var
  sec: Psector_t;
  door: Pvldoor_t;
  side: integer;
begin
  side := 0; // only front sides can be used

  // if the sector has an active thinker, use it
  sec := TSetupBaseRoutines.sides[line.sidenum[side xor 1]].sector;
  if sec.specialdata <> nil then
  begin
    result := false;
    exit;
  end;

  //
  // new door thinker
  //
  door := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@door.thinker);
  sec.specialdata := door;
  door.thinker._function.acp1 := @TH_VerticalDoor;
  door.sector := sec;

  // kind, speed, wait, top and sound of the special of the line: IdTech1\Thinkers
  if TDoorThinkerRoutines.DoorInitManual(door, line.special, line.arg2 * (FRACUNIT div 8), line.arg3, true) then
    line.special := 0;
  result := true;
end;

end.
