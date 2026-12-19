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
//  Teleportation. (UDMF & Hexen)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit udmf_telept;

interface

uses
  m_fixed,
  tables,
  p_mobj_h;

const
  TELEPORTZOOM = 15 * FRACUNIT;

const
  TELEFOGHEIGHT = 32 * FRACUNIT;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TUdmfTeleportRoutines = class sealed
  public
    //==============================================================================
    //
    // PH_Teleport
    //
    // TELEPORTATION
    //
    //==============================================================================
    /// <summary>
    ///   Teleports thing to x, y with the given angle and floor and ceiling heights: moves it (P_TeleportMove, False
    ///   if blocked), sets its height, optionally spawns fog at both ends, freezes a player for a moment, fixes foot
    ///   clipping and sets the momentum. The result is False if the destination is blocked.
    /// </summary>
    class function PH_Teleport(thing: Pmobj_t; x, y: fixed_t; angle: angle_t; useFog: boolean; floorz, ceilingz: fixed_t): boolean; static;

    //==============================================================================
    //
    // EVH_Teleport
    //
    //==============================================================================
    /// <summary>
    ///   Teleports thing to a randomly chosen map spot with thing id tid; fog tells whether teleport fog and a reset
    ///   of momentum are used. Returns False for a nil thing, a thing that cannot teleport or when no spot exists;
    ///   stops the game if the chosen spot cannot be found.
    /// </summary>
    class function EVH_Teleport(tid: integer; thing: Pmobj_t; fog: boolean): boolean; static;
  end;

implementation

uses
  d_player,
  i_system,
  info_h,
  m_rnd,
  p_map,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_local,
  s_sound,
  sounddata,
{$IFNDEF HEXEN}
  d_think,
  p_tick,
  udmf_mobj,
{$ENDIF}
  doomdef,
  DelphiDoom.Thinkers.Teleport.Geometry,
  DelphiDoom.Thinkers.Teleport.Placement,
  DelphiDoom.Engine.Teleport.Services;

//==============================================================================
//
// PH_Teleport
//
//==============================================================================
class function TUdmfTeleportRoutines.PH_Teleport(thing: Pmobj_t; x, y: fixed_t; angle: angle_t; useFog: boolean; floorz, ceilingz: fixed_t): boolean;
var
  oldx: fixed_t;
  oldy: fixed_t;
  oldz: fixed_t;
  aboveFloor: fixed_t;
  fogDelta: fixed_t;
  player: Pplayer_t;
  settleinput: TTeleportSettleInput;
  settleoutput: TTeleportSettleOutput;
begin
  oldx := thing.x;
  oldy := thing.y;
  oldz := thing.z;
  aboveFloor := thing.z - thing.floorz;
  if not TMapBaseRoutines.P_TeleportMove(thing, x, y) then
  begin
    result := false;
    exit;
  end;

  thing.floorz := floorz;
  thing.ceilingz := ceilingz;

  // The height of the thing at the destination (TTeleportPlacement, IdTech1\Thinkers): on the
  // floor, except a flying player (Heretic and Hexen) and a missile, which keep their
  // height above it
  player := thing.player;
  settleinput.IsPlayer := player <> nil;
  settleinput.IsMissile := thing.flags and MF_MISSILE <> 0;
  settleinput.IsFlying := false;
{$IFDEF HERETIC_OR_HEXEN}
  settleinput.IsFlying := (player <> nil) and (player.powers[Ord(pw_flight)] <> 0);
{$ENDIF}
  settleinput.AboveFloor := aboveFloor;
  settleinput.FloorZ := thing.floorz;
  settleinput.CeilingZ := thing.ceilingz;
  settleinput.Height := thing.height;
  settleinput.UseFog := useFog;
  TTeleportPlacement.Settle(settleinput, settleoutput);
  thing.z := settleoutput.Z;
  if settleoutput.UpdatesViewHeight then
    player.viewz := thing.z + player.viewheight;
  if settleoutput.ResetsLook then
  begin
    player.lookdir := 0;
    player.lookdir16 := 0; // JVAL Smooth Look Up/Down
  end;

  // Spawn teleport fog at source and destination
  if useFog then
  begin
    fogDelta := TTeleportGeometry.FogHeight(thing.flags and MF_MISSILE <> 0);
    TeleportFogSpawner.SpawnFog(oldx, oldy, oldz + fogDelta, true);
    TeleportFogSpawner.SpawnFog(TTeleportGeometry.FogX(x, angle), TTeleportGeometry.FogY(y, angle),
      thing.z + fogDelta, true);
    if (thing.player <> nil)
{$IFDEF HEXEN}and (Pplayer_t(thing.player).powers[Ord(pw_speed)] = 0)
{$ENDIF} then
    begin // Freeze player for about .5 sec
      thing.reactiontime := 18;
    end;
    if thing.player <> nil then
      Pplayer_t(thing.player).teleporttics := TELEPORTZOOM;
    thing.angle := angle;
  end;

{$IFDEF DOOM}
  if thing.flags2_ex and  MF2_EX_FLOORCLIP <> 0 then
  begin
    if (thing.z = thing.floorz) and
       (TMobjBaseRoutines.P_GetThingFloorType(thing) > FLOOR_SOLID) then
      thing.floorclip := FOOTCLIPSIZE
    else
      thing.floorclip := 0;
  end;
{$ENDIF}
{$IFDEF HERETIC}
  if (thing.flags2 and MF2_FOOTCLIP <> 0) and (TMobjBaseRoutines.P_GetThingFloorType(thing) <> FLOOR_SOLID) then
    thing.flags2 := thing.flags2 or MF2_FEETARECLIPPED
  else if thing.flags2 and MF2_FEETARECLIPPED <> 0 then
    thing.flags2 := thing.flags2 and not MF2_FEETARECLIPPED;
{$ENDIF}
{$IFDEF HEXEN}
  if thing.flags2 and MF2_FLOORCLIP <> 0 then
  begin
    if (thing.z = thing.floorz) and
       (TMobjBaseRoutines.P_GetThingFloorType(thing) > FLOOR_SOLID) then
      thing.floorclip := FOOTCLIPSIZE
    else
      thing.floorclip := 0;
  end;
{$ENDIF}
{$IFDEF STRIFE}
  if thing.flags and  MF_FEETCLIPPED <> 0 then
  begin
    if (thing.z = thing.floorz) and
       (TMobjBaseRoutines.P_GetThingFloorType(thing) > FLOOR_SOLID) then
      thing.floorclip := FOOTCLIPSIZE
    else
      thing.floorclip := 0;
  end;
{$ENDIF}

  if thing.flags and MF_MISSILE <> 0 then
  begin
    thing.momx := TTeleportGeometry.MissileMomentumX(thing.info.speed, angle);
    thing.momy := TTeleportGeometry.MissileMomentumY(thing.info.speed, angle);
  end
  else if useFog then // no fog doesn't alter the player's momentums
  begin
    thing.momx := 0;
    thing.momy := 0;
    thing.momz := 0;
  end;
  result := true;
end;

//==============================================================================
//
// EVH_Teleport
//
//==============================================================================
class function TUdmfTeleportRoutines.EVH_Teleport(tid: integer; thing: Pmobj_t; fog: boolean): boolean;
var
  i: integer;
  count: integer;
  mo: Pmobj_t;
  searcher:
{$IFDEF HEXEN}integer
{$ELSE}Pthinker_t
{$ENDIF};
begin
  if thing = nil then
  begin // Teleport function called with an invalid mobj
    result := false;
    exit;
  end;

{$IFDEF DOOM_OR_STRIFE}
  if thing.flags2_ex and MF2_EX_NOTELEPORT <> 0 then
{$ELSE}
  if thing.flags2 and MF2_NOTELEPORT <> 0 then
{$ENDIF}
  begin
    result := false;
    exit;
  end;

  count := 0;
  searcher :=
{$IFDEF HEXEN}-1
{$ELSE}@TTickState.ThinkerCap
{$ENDIF};
  while
{$IFNDEF HEXEN}TUdmfMobjRoutines.
{$ENDIF}P_FindMobjFromTID(tid,
{$IFDEF HEXEN}@searcher
{$ELSE}Pointer(searcher)
{$ENDIF}) <> nil do
    inc(count);

  if count = 0 then
  begin
    result := false;
    exit;
  end;

  count := TTeleportGeometry.PickDestination(count, TeleportRandom);
  searcher :=
{$IFDEF HEXEN}-1
{$ELSE}@TTickState.ThinkerCap
{$ENDIF};
  mo := nil;
  for i := 0 to count - 1 do
  begin
    mo :=
{$IFNDEF HEXEN}TUdmfMobjRoutines.
{$ENDIF}P_FindMobjFromTID(tid,
{$IFDEF HEXEN}@searcher
{$ELSE}Pointer(searcher)
{$ENDIF});
  end;
  if mo = nil then
    I_Error('EV_Teleport(): Can''t find teleport mapspot');

  result := PH_Teleport(thing, mo.x, mo.y, mo.angle, fog, mo.floorz, mo.ceilingz);
end;

end.
