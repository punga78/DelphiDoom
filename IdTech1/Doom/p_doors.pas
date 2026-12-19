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
//    Door animation code (opening/closing)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit p_doors;

interface

uses
  z_zone,
  doomdef,
  p_mobj_h,
  DelphiDoom.Engine.World.SectorSearch,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  r_defs,
  s_sound,
  sounddata,
  dstrings,
  d_englsh;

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
    ///   Thinker of a vertical door: moves the ceiling for the current state (opening, waiting, closing) and removes
    ///   the thinker when the door finished.
    /// </summary>
    class procedure T_VerticalDoor(door: Pvldoor_t); static;

    //==============================================================================
    //
    // EV_DoLockedDoor
    //
    //==============================================================================
    /// <summary>
    ///   Triggers a locked door (blue, red or yellow key): opens it only when the player thing holds the required key,
    ///   otherwise shows the message and plays the no-way sound; monsters cannot open it.
    /// </summary>
    class function EV_DoLockedDoor(line: Pline_t; _type: vldoor_e; thing: Pmobj_t): integer; static;

    //==============================================================================
    //
    // EV_DoDoor
    //
    //==============================================================================
    /// <summary>
    ///   Starts a door of the given type (open, close, normal, blazing and their variants) in every sector with the tag
    ///   of the line; returns 1 when at least one door was started.
    /// </summary>
    class function EV_DoDoor(line: Pline_t; _type: vldoor_e): integer; static;

    //==============================================================================
    //
    // EV_VerticalDoor
    //
    //==============================================================================
    /// <summary>
    ///   Handles the use of a manual door line: checks the keys for the locked types, reverses a moving door or creates
    ///   a new door thinker of the type of the line special.
    /// </summary>
    class procedure EV_VerticalDoor(line: Pline_t; thing: Pmobj_t); static;

    //==============================================================================
    //
    // P_SpawnDoorCloseIn30
    //
    //==============================================================================
    /// <summary>Spawns a door thinker that closes the sector after 30 seconds (sector special 10).</summary>
    class procedure P_SpawnDoorCloseIn30(sec: Psector_t); static;

    //==============================================================================
    //
    // P_SpawnDoorRaiseIn5Mins
    //
    //==============================================================================
    /// <summary>Spawns a door thinker that opens the sector after 5 minutes (sector special 14).</summary>
    class procedure P_SpawnDoorRaiseIn5Mins(sec: Psector_t; secnum: integer); static;
  end;

implementation

uses
  d_player,
  g_game,
  p_genlin,
  p_lights,
  p_plats,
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
class procedure TDoorRoutines.T_VerticalDoor(door: Pvldoor_t);
begin
  // the state machine of the door is in IdTech1\Thinkers (DelphiDoom.Thinkers.Door.*)
  if TDoorThinkerRoutines.DoorTickClassic(door) then
  begin
    door.sector.ceilingdata := nil;
    TTickRoutines.P_RemoveThinker(@door.thinker); // unlink and free
  end;
end;

//==============================================================================
//
// EV_DoLockedDoor
// Move a locked door up/down
//
//==============================================================================
class function TDoorRoutines.EV_DoLockedDoor(line: Pline_t; _type: vldoor_e; thing: Pmobj_t): integer;
var
  p: Pplayer_t;
begin
  p := thing.player;

  // only players can open locked doors
  if p = nil then
  begin
    result := 0;
    exit;
  end;

  case line.special of
    99,  // Blue Lock
   133:
      begin
        if (not p.cards[Ord(it_bluecard)]) and
           (not p.cards[Ord(it_blueskull)]) then
        begin
          p._message := ShortString(TDoomTexts.PD_BLUEO);
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   134, // Red Lock
   135:
      begin
        if (not p.cards[Ord(it_redcard)]) and
           (not p.cards[Ord(it_redskull)]) then
        begin
          p._message := ShortString(TDoomTexts.PD_REDO);
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;

   136,  // Yellow Lock
   137:
      begin
        if (not p.cards[Ord(it_yellowcard)]) and
           (not p.cards[Ord(it_yellowskull)]) then
        begin
          p._message := ShortString(TDoomTexts.PD_YELLOWO);
          TSoundRoutines.S_StartSound(nil, Ord(sfx_oof));
          result := 0;
          exit;
        end;
      end;
  end;

  result := EV_DoDoor(line, _type);
end;

//==============================================================================
//
// EV_DoDoor
//
//==============================================================================
class function TDoorRoutines.EV_DoDoor(line: Pline_t; _type: vldoor_e): integer;
var
  initial: boolean;
  secnum: integer;
  sec: Psector_t;
  door: Pvldoor_t;
begin
  secnum := -1;
  result := 0;

  initial := true;
  while (secnum >= 0) or initial do
  begin
    initial := false;
    secnum := TSpecBaseRoutines.P_FindSectorFromLineTag(line, secnum);
    if secnum < 0 then
      break;

    sec := @TSetupBaseRoutines.sectors[secnum];
    if TSectorSearchRoutines.P_SectorActive(ceiling_special, sec) then
      continue;

    // new door thinker
    result := 1;
    door := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
    TTickRoutines.P_AddThinker(@door.thinker);
    sec.ceilingdata := door;

    door.thinker._function.acp1 := @T_VerticalDoor;
    door.sector := sec;
    door.line := nil;
    // direction, top, speed and sound of the kind: IdTech1\Thinkers
    TDoorThinkerRoutines.DoorInitTagged(door, _type, VDOORSPEED, VDOORWAIT, false);
  end;
end;

//==============================================================================
//
// EV_VerticalDoor : open a door manually, no tag value
//
//==============================================================================
class procedure TDoorRoutines.EV_VerticalDoor(line: Pline_t; thing: Pmobj_t);
var
  player: Pplayer_t;
  sec: Psector_t;
  door: Pvldoor_t;
  plat: Pplat_t;
  sd: integer;
  action: TDoorRetrigger;
begin
  // Check for locks
  player := thing.player;

  case line.special of
    26, // Blue Lock
    32:
      begin
        if player = nil then
          exit;

        if not player.cards[Ord(it_bluecard)] and
           not player.cards[Ord(it_blueskull)] then
        begin
          player._message := ShortString(TDoomTexts.PD_BLUEK);
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));
          exit;
        end;
      end;
    27, // Yellow Lock
    34:
      begin
        if player = nil then
          exit;

        if not player.cards[Ord(it_yellowcard)] and
           not player.cards[Ord(it_yellowskull)] then
        begin
          player._message := ShortString(TDoomTexts.PD_YELLOWK);
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));
          exit;
        end;
      end;
    28, // Red Lock
    33:
      begin
        if player = nil then
          exit;

        if not player.cards[Ord(it_redcard)] and
           not player.cards[Ord(it_redskull)] then
        begin
          player._message := ShortString(TDoomTexts.PD_REDK);
          TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));
          exit;
        end;
      end;
  end;

  // if the sector has an active thinker, use it

  sd := line.sidenum[1];

  // if the wrong side of door is pushed, give oof sound
  if sd = -1 then
  begin
    if player <> nil then                     // JVAL: 20210203
      TSoundRoutines.S_StartSound(player.mo, Ord(sfx_oof));  // killough 3/20/98
    exit;
  end;

  // back sides
  sec := TSetupBaseRoutines.sides[sd].sector;

  if TSectorSearchRoutines.P_SectorActive(ceiling_special, sec) then
  begin
    door := sec.ceilingdata;
    if TDoorThinkerRoutines.DoorRetrigger(line.special, door.direction, thing.player <> nil, false, action) then
    begin
      case action of
        TDoorRetrigger.GoUp:
          door.direction := 1; // go back up
        TDoorRetrigger.GoDown:
          begin
            // JVAL: 20210203 - From chocolate-doom
            // When is a door not a door?
            // In Vanilla, door->direction is set, even though
            // "specialdata" might not actually point at a door.
            if @door.thinker._function.acp1 = @ T_VerticalDoor then
              door.direction := -1  // start going down immediately
            else if @door.thinker._function.acp1 = @TPlatRoutines.T_PlatRaise then
            begin
              // Erm, this is a plat, not a door.
              // This notably causes a problem in ep1-0500.lmp where
              // a plat and a door are cross-referenced; the door
              // doesn't open on 64-bit.
              // The direction field in vldoor_t corresponds to the wait
              // field in plat_t.  Let's set that to -1 instead.
              plat := sec.ceilingdata;
              plat.wait := -1;
            end;
          end;
      end;
      exit;
    end;
  end;

  // new door thinker
  door := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@door.thinker);
  sec.ceilingdata := door;
  door.thinker._function.acp1 := @T_VerticalDoor;
  door.sector := sec;
  door.line := nil;

  // kind, speed, top and sound (blazing doors and locked doors have their own)
  // of the special of the line: IdTech1\Thinkers
  if TDoorThinkerRoutines.DoorInitManual(door, line.special, VDOORSPEED, VDOORWAIT, false) then
    line.special := 0;
end;

//==============================================================================
// P_SpawnDoorCloseIn30
//
// Spawn a door that closes after 30 seconds
//
//==============================================================================
class procedure TDoorRoutines.P_SpawnDoorCloseIn30(sec: Psector_t);
var
  door: Pvldoor_t;
begin
  door := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@door.thinker);

  sec.ceilingdata := door;
  sec.special := 0;

  door.thinker._function.acp1 := @T_VerticalDoor;
  door.sector := sec;
  door.line := nil; // remember line that triggered us
  TDoorThinkerRoutines.DoorInitCloseIn30(door);
end;

//==============================================================================
// P_SpawnDoorRaiseIn5Mins
//
// Spawn a door that opens after 5 minutes
//
//==============================================================================
class procedure TDoorRoutines.P_SpawnDoorRaiseIn5Mins(sec: Psector_t; secnum: integer);
var
  door: Pvldoor_t;
begin
  door := TZoneRoutines.Z_Malloc(SizeOf(vldoor_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@door.thinker);

  sec.ceilingdata := door;
  sec.special := 0;

  door.thinker._function.acp1 := @T_VerticalDoor;
  door.sector := sec;
  door.line := nil; // remember line that triggered us
  TDoorThinkerRoutines.DoorInitRaiseIn5Mins(door);
end;

end.
