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

unit udmf_telept;

{$I Doom32.inc}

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
    class function PH_Teleport(AThing: Pmobj_t; AX, AY: fixed_t; AAngle: angle_t; AUseFog: boolean; AFloorz, ACeilingz: fixed_t): boolean; static;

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
    class function EVH_Teleport(ATid: integer; AThing: Pmobj_t; AFog: boolean): boolean; static;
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
class function TUdmfTeleportRoutines.PH_Teleport(AThing: Pmobj_t; AX, AY: fixed_t; AAngle: angle_t; AUseFog: boolean; AFloorz, ACeilingz: fixed_t): boolean;
var
  LOldx: fixed_t;
  LOldy: fixed_t;
  LOldz: fixed_t;
  LAboveFloor: fixed_t;
  LFogDelta: fixed_t;
  LPlayer: Pplayer_t;
  LSettleinput: TTeleportSettleInput;
  LSettleoutput: TTeleportSettleOutput;
begin
  LOldx := AThing.x;
  LOldy := AThing.y;
  LOldz := AThing.z;
  LAboveFloor := AThing.z - AThing.floorz;
  if not TMapBaseRoutines.P_TeleportMove(AThing, AX, AY) then
  begin
    result := false;
    exit;
  end;

  AThing.floorz := AFloorz;
  AThing.ceilingz := ACeilingz;

  // The height of the thing at the destination (TTeleportPlacement, IdTech1\Thinkers): on the
  // floor, except a flying player (Heretic and Hexen) and a missile, which keep their
  // height above it
  LPlayer := AThing.player;
  LSettleinput.IsPlayer := Assigned(LPlayer);
  LSettleinput.IsMissile := AThing.flags and MF_MISSILE <> 0;
  LSettleinput.IsFlying := false;
{$IFDEF HERETIC_OR_HEXEN}
  LSettleinput.IsFlying := (Assigned(LPlayer)) and (LPlayer.powers[Ord(pw_flight)] <> 0);
{$ENDIF}
  LSettleinput.AboveFloor := LAboveFloor;
  LSettleinput.FloorZ := AThing.floorz;
  LSettleinput.CeilingZ := AThing.ceilingz;
  LSettleinput.Height := AThing.height;
  LSettleinput.UseFog := AUseFog;
  TTeleportPlacement.Settle(LSettleinput, LSettleoutput);
  AThing.z := LSettleoutput.Z;
  if LSettleoutput.UpdatesViewHeight then
    LPlayer.viewz := AThing.z + LPlayer.viewheight;
  if LSettleoutput.ResetsLook then
  begin
    LPlayer.lookdir := 0;
    LPlayer.lookdir16 := 0; // JVAL Smooth Look Up/Down
  end;

  // Spawn teleport fog at source and destination
  if AUseFog then
  begin
    LFogDelta := TTeleportGeometry.FogHeight(AThing.flags and MF_MISSILE <> 0);
    TeleportFogSpawner.SpawnFog(LOldx, LOldy, LOldz + LFogDelta, true);
    TeleportFogSpawner.SpawnFog(TTeleportGeometry.FogX(AX, AAngle), TTeleportGeometry.FogY(AY, AAngle),
      AThing.z + LFogDelta, true);
    if (Assigned(AThing.player))
{$IFDEF HEXEN}and (Pplayer_t(AThing.player).powers[Ord(pw_speed)] = 0)
{$ENDIF} then
    begin // Freeze player for about .5 sec
      AThing.reactiontime := 18;
    end;
    if Assigned(AThing.player) then
      Pplayer_t(AThing.player).teleporttics := TELEPORTZOOM;
    AThing.angle := AAngle;
  end;

{$IFDEF DOOM}
  if AThing.flags2_ex and  MF2_EX_FLOORCLIP <> 0 then
  begin
    if (AThing.z = AThing.floorz) and
       (TMobjBaseRoutines.P_GetThingFloorType(AThing) > FLOOR_SOLID) then
      AThing.floorclip := FOOTCLIPSIZE
    else
      AThing.floorclip := 0;
  end;
{$ENDIF}
{$IFDEF HERETIC}
  if (AThing.flags2 and MF2_FOOTCLIP <> 0) and (TMobjBaseRoutines.P_GetThingFloorType(AThing) <> FLOOR_SOLID) then
    AThing.flags2 := AThing.flags2 or MF2_FEETARECLIPPED
  else if AThing.flags2 and MF2_FEETARECLIPPED <> 0 then
    AThing.flags2 := AThing.flags2 and not MF2_FEETARECLIPPED;
{$ENDIF}
{$IFDEF HEXEN}
  if AThing.flags2 and MF2_FLOORCLIP <> 0 then
  begin
    if (AThing.z = AThing.floorz) and
       (TMobjBaseRoutines.P_GetThingFloorType(AThing) > FLOOR_SOLID) then
      AThing.floorclip := FOOTCLIPSIZE
    else
      AThing.floorclip := 0;
  end;
{$ENDIF}
{$IFDEF STRIFE}
  if AThing.flags and  MF_FEETCLIPPED <> 0 then
  begin
    if (AThing.z = AThing.floorz) and
       (TMobjBaseRoutines.P_GetThingFloorType(AThing) > FLOOR_SOLID) then
      AThing.floorclip := FOOTCLIPSIZE
    else
      AThing.floorclip := 0;
  end;
{$ENDIF}

  if AThing.flags and MF_MISSILE <> 0 then
  begin
    AThing.momx := TTeleportGeometry.MissileMomentumX(AThing.info.speed, AAngle);
    AThing.momy := TTeleportGeometry.MissileMomentumY(AThing.info.speed, AAngle);
  end
  else if AUseFog then // no fog doesn't alter the player's momentums
  begin
    AThing.momx := 0;
    AThing.momy := 0;
    AThing.momz := 0;
  end;
  result := true;
end;

//==============================================================================
//
// EVH_Teleport
//
//==============================================================================
class function TUdmfTeleportRoutines.EVH_Teleport(ATid: integer; AThing: Pmobj_t; AFog: boolean): boolean;
var
  LI: integer;
  LCount: integer;
  LMo: Pmobj_t;
  LSearcher:
{$IFDEF HEXEN}integer
{$ELSE}Pthinker_t
{$ENDIF};
begin
  if not Assigned(AThing) then
  begin // Teleport function called with an invalid mobj
    result := false;
    exit;
  end;

{$IFDEF DOOM_OR_STRIFE}
  if AThing.flags2_ex and MF2_EX_NOTELEPORT <> 0 then
{$ELSE}
  if AThing.flags2 and MF2_NOTELEPORT <> 0 then
{$ENDIF}
  begin
    result := false;
    exit;
  end;

  LCount := 0;
  LSearcher :=
{$IFDEF HEXEN}-1
{$ELSE}@TTickState.ThinkerCap
{$ENDIF};
  while
{$IFNDEF HEXEN}TUdmfMobjRoutines.
{$ENDIF}P_FindMobjFromTID(ATid,
{$IFDEF HEXEN}@LSearcher
{$ELSE}Pointer(LSearcher)
// stile-ok: S14 chiamata di funzione: Assigned() vuole una variabile
{$ENDIF}) <> nil do
    inc(LCount);

  if LCount = 0 then
  begin
    result := false;
    exit;
  end;

  LCount := TTeleportGeometry.PickDestination(LCount, TeleportRandom);
  LSearcher :=
{$IFDEF HEXEN}-1
{$ELSE}@TTickState.ThinkerCap
{$ENDIF};
  LMo := nil;
  for LI := 0 to LCount - 1 do
  begin
    LMo :=
{$IFNDEF HEXEN}TUdmfMobjRoutines.
{$ENDIF}P_FindMobjFromTID(ATid,
{$IFDEF HEXEN}@LSearcher
{$ELSE}Pointer(LSearcher)
{$ENDIF});
  end;
  if not Assigned(LMo) then
    I_Error('EV_Teleport(): Can''t find teleport mapspot');

  result := PH_Teleport(AThing, LMo.x, LMo.y, LMo.angle, AFog, LMo.floorz, LMo.ceilingz);
end;

end.
