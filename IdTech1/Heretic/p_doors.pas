//------------------------------------------------------------------------------
//
//  DelphiHeretic is a source port of the game Heretic and it is
//  based on original Linux Doom as published by "id Software", on
//  Heretic source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION: Door animation code (opening/closing)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_doors;

{$I Doom32.inc}

interface

uses
  doomdef,
  z_zone,
  m_fixed,
  p_mobj_h,
  p_spec_h,
  p_spec,
  r_defs,
  s_sound,
// State.
  
// Data.
  sounddata;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TDoorRoutines = class sealed
  public
    //==============================================================================
    //
    // T_VerticalDoor
    //
    //==============================================================================
    /// <summary>
    ///   Thinker of a vertical door: runs one tic of the classic door logic and removes the thinker when the door
    ///   finishes.
    /// </summary>
    class procedure T_VerticalDoor(ADoor: Pvldoor_t); static;

    //==============================================================================
    //
    // EV_DoDoor
    //
    //==============================================================================
    /// <summary>
    ///   Starts a door of the given type (open, close, raise and so on) at the given speed in every sector with the
    ///   line tag; returns non-zero if one started.
    /// </summary>
    class function EV_DoDoor(ALine: Pline_t; A_type: vldoor_e; ASpeed: fixed_t = VDOORSPEED): integer; static;

    //==============================================================================
    //
    // EV_VerticalDoor
    //
    //==============================================================================
    /// <summary>
    ///   Handles the use of a door line: checks the key needed for Heretic key locks, then opens, closes or reverses
    ///   the door.
    /// </summary>
    class procedure EV_VerticalDoor(ALine: Pline_t; AThing: Pmobj_t); static;

    //==============================================================================
    //
    // P_SpawnDoorCloseIn30
    //
    //==============================================================================
    /// <summary>Turns the sector into a door that closes 30 seconds after the level starts.</summary>
    class procedure P_SpawnDoorCloseIn30(ASec: Psector_t); static;

    //==============================================================================
    //
    // P_SpawnDoorRaiseIn5Mins
    //
    //==============================================================================
    /// <summary>Turns the sector into a door that opens 5 minutes after the level starts.</summary>
    class procedure P_SpawnDoorRaiseIn5Mins(ASec: Psector_t; ASecnum: integer); static;
  end;

implementation

uses
  d_player,
  h_strings,
  p_tick,
  p_setup,
  p_floor,
  DelphiDoom.Thinkers.Door.Types,
  DelphiDoom.Engine.Door.Thinker;

//==============================================================================
//
// VERTICAL DOORS
//
// T_VerticalDoor
//
//==============================================================================
class procedure TDoorRoutines.T_VerticalDoor(ADoor: Pvldoor_t);
begin
  // the state machine of the door is in IdTech1\Thinkers (DelphiDoom.Thinkers.Door.*)
  if TDoorThinkerRoutines.DoorTickClassic(ADoor) then
  begin
    ADoor.sector.specialdata := nil;
    TTickRoutines.P_RemoveThinker(@ADoor.thinker); // unlink and free
  end;
end;

//==============================================================================
//
// EV_DoDoor
//
//==============================================================================
class function TDoorRoutines.EV_DoDoor(ALine: Pline_t; A_type: vldoor_e; ASpeed: fixed_t = VDOORSPEED): integer;
var
  LInitial: boolean;
  LSecnum: integer;
  LSec: Psector_t;
  LDoor: Pvldoor_t;
begin
  LSecnum := -1;
  result := 0;

  LInitial := true;
  while (LSecnum >= 0) or LInitial do
  begin
    LInitial := false;
    LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, LSecnum);
    if LSecnum < 0 then
      break;

    LSec := @TSetupBaseRoutines.sectors[LSecnum];
    if Assigned(LSec.specialdata) then
      continue;

    // new door thinker
    result := 1;
    LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@LDoor.thinker);
    LSec.specialdata := LDoor;

    LDoor.thinker._function.acp1 := @T_VerticalDoor;
    LDoor.sector := LSec;
    // direction, top, speed and sound of the kind: IdTech1\Thinkers
    TDoorThinkerRoutines.DoorInitTagged(LDoor, A_type, ASpeed, VDOORWAIT, false);
  end;
end;

//==============================================================================
//
// EV_VerticalDoor : open a door manually, no tag value
//
//==============================================================================
class procedure TDoorRoutines.EV_VerticalDoor(ALine: Pline_t; AThing: Pmobj_t);
var
  LPlayer: Pplayer_t;
  LSec: Psector_t;
  LDoor: Pvldoor_t;
  LSide: integer;
  LAction: TDoorRetrigger;
begin
  LSide := 0;  // only front sides can be used

  // Check for locks
  LPlayer := AThing.player;

  case ALine.special of
    26, // Blue Lock
    32:
      begin
        if not Assigned(LPlayer) then
          exit;

        if not LPlayer.keys[Ord(key_blue)] then
        begin
          LPlayer._message := ShortString(THereticTexts.TXT_NEEDBLUEKEY);
          TSoundRoutines.S_StartSound(nil, Ord(sfx_plroof));
          exit;
        end;
      end;
    27, // Yellow Lock
    34:
      begin
        if not Assigned(LPlayer) then
          exit;

        if not LPlayer.keys[Ord(key_yellow)] then
        begin
          LPlayer._message := ShortString(THereticTexts.TXT_NEEDYELLOWKEY);
          TSoundRoutines.S_StartSound(nil, Ord(sfx_plroof));
          exit;
        end;
      end;
    28, // Green Lock
    33:
      begin
        if not Assigned(LPlayer) then
          exit;

        if not LPlayer.keys[Ord(key_green)] then
        begin
          LPlayer._message := ShortString(THereticTexts.TXT_NEEDGREENKEY);
          TSoundRoutines.S_StartSound(nil, Ord(sfx_plroof));
          exit;
        end;
      end;
  end;

  // if the sector has an active thinker, use it
  LSec := TSetupBaseRoutines.sides[ALine.sidenum[LSide xor 1]].sector;

  if Assigned(LSec.specialdata) then
  begin
    LDoor := LSec.specialdata;
    if TDoorThinkerRoutines.DoorRetrigger(ALine.special, LDoor.direction, Assigned(AThing.player), false, LAction) then
    begin
      case LAction of
        TDoorRetrigger.GoUp:
          LDoor.direction := 1; // go back up
        TDoorRetrigger.GoDown:
          LDoor.direction := -1; // start going down immediately
      end;
      exit;
    end;
  end;

  // new door thinker
  LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@LDoor.thinker);
  LSec.specialdata := LDoor;
  LDoor.thinker._function.acp1 := @T_VerticalDoor;
  LDoor.sector := LSec;

  // kind, speed, top and sound of the special of the line: IdTech1\Thinkers
  if TDoorThinkerRoutines.DoorInitManual(LDoor, ALine.special, VDOORSPEED, VDOORWAIT, false) then
    ALine.special := 0;
end;

//==============================================================================
// P_SpawnDoorCloseIn30
//
// Spawn a door that closes after 30 seconds
//
//==============================================================================
class procedure TDoorRoutines.P_SpawnDoorCloseIn30(ASec: Psector_t);
var
  LDoor: Pvldoor_t;
begin
  LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@LDoor.thinker);

  ASec.specialdata := LDoor;
  ASec.special := 0;

  LDoor.thinker._function.acp1 := @T_VerticalDoor;
  LDoor.sector := ASec;
  TDoorThinkerRoutines.DoorInitCloseIn30(LDoor);
end;

//==============================================================================
// P_SpawnDoorRaiseIn5Mins
//
// Spawn a door that opens after 5 minutes
//
//==============================================================================
class procedure TDoorRoutines.P_SpawnDoorRaiseIn5Mins(ASec: Psector_t; ASecnum: integer);
var
  LDoor: Pvldoor_t;
begin
  LDoor := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@LDoor.thinker);

  ASec.specialdata := LDoor;
  ASec.special := 0;

  LDoor.thinker._function.acp1 := @T_VerticalDoor;
  LDoor.sector := ASec;
  TDoorThinkerRoutines.DoorInitRaiseIn5Mins(LDoor);
end;

end.
