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
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Teleportation.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_telept;

{$I Doom32.inc}

interface

uses
  m_fixed,
  tables,
  p_local,
  p_mobj_h,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TTeleportRoutines = class sealed
  public
    //==============================================================================
    // EV_Teleport
    //
    // TELEPORTATION
    //
    //==============================================================================
    /// <summary>
    ///   Line teleport: finds the destination spot with the line tag in another sector and teleports the thing there;
    ///   missiles are ignored.
    /// </summary>
    class function EV_Teleport(ALine: Pline_t; ASide: integer; AThing: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_Teleport
    //
    //==============================================================================
    /// <summary>
    ///   Moves a thing to the position and angle with fog, sound and reset momentum; handles the player's view and feet
    ///   clipping; returns False if blocked.
    /// </summary>
    class function P_Teleport(AThing: Pmobj_t; AX, AY: fixed_t; AAngle: angle_t; ADestfogdz: fixed_t = 0): boolean; static;
  end;

implementation

uses
  doomdef,
  d_think,
  d_player,
  g_game,
  info_h,
  p_3dfloors,
  p_setup,
  p_tick,
  p_mobj,
  p_map,
  udmf_telept,
  DelphiDoom.Thinkers.Teleport.Geometry,
  DelphiDoom.Thinkers.Teleport.Placement,
  DelphiDoom.Engine.Teleport.Services;

//==============================================================================
//
// EV_Teleport
//
//==============================================================================
class function TTeleportRoutines.EV_Teleport(ALine: Pline_t; ASide: integer; AThing: Pmobj_t): boolean;
var
  LI: integer;
  LTag: integer;
  LM: Pmobj_t;
  LThinker: Pthinker_t;
  LSector: Psector_t;
  LDestfogdz: fixed_t; // JVAL: 3d Floors
  LDz: fixed_t;
begin
  // don't teleport missiles
  if AThing.flags and MF_MISSILE <> 0 then
  begin
    result := false;
    exit;
  end;

  if AThing.flags2 and MF2_NOTELEPORT <> 0 then
  begin
    result := false;
    exit;
  end;

  // Don't teleport if hit back of line,
  //  so you can get out of teleporter.
  if ASide = 1 then
  begin
    result := false;
    exit;
  end;

  LTag := ALine.tag;
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    if TSetupBaseRoutines.sectors[LI].tag = LTag then
    begin
      LThinker := TTickState.ThinkerCap.next;
      while LThinker <> @TTickState.ThinkerCap do
      begin
        // not a mobj
        if @LThinker._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
        begin
          LThinker := LThinker.next;
          continue;
        end;

        LM := Pmobj_t(LThinker);

        // not a teleportman
        if LM._type <> Ord(MT_TELEPORTMAN) then
        begin
          LThinker := LThinker.next;
          continue;
        end;

        LSector := Psubsector_t(LM.subsector).sector;
        // wrong sector
        if LSector <> @TSetupBaseRoutines.sectors[LI] then
        begin
          LThinker := LThinker.next;
          continue;
        end;

        // JVAL: 3d Floors
        if (TGameRoutines.G_PlayingEngineVersion >= VERSION115) and (T3dFloorRoutines.P_3dFloorNumber(LM) > 0) then
        begin
          LDestfogdz := LM.floorz - Psubsector_t(LM.subsector).sector.floorheight;
          LDz := AThing.z - AThing.floorz;
          result := P_Teleport(AThing, LM.x, LM.y, LM.angle, LDestfogdz);
          AThing.floorz := LM.floorz;
          AThing.ceilingz := LM.ceilingz;
          AThing.z := AThing.floorz + LDz;
        end
        else
          result := P_Teleport(AThing, LM.x, LM.y, LM.angle);

        exit;
      end;
    end;
  end;
  result := false;
end;

//----------------------------------------------------------------------------
//
// FUNC P_Teleport
//
//----------------------------------------------------------------------------
//
//==============================================================================
class function TTeleportRoutines.P_Teleport(AThing: Pmobj_t; AX, AY: fixed_t; AAngle: angle_t; ADestfogdz: fixed_t = 0): boolean;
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

  // The height of the thing at the destination (TTeleportPlacement, IdTech1\Thinkers): on the
  // floor, except a flying player and a missile, which keep their height above it
  LPlayer := AThing.player;
  LSettleinput.IsPlayer := Assigned(LPlayer);
  LSettleinput.IsMissile := AThing.flags and MF_MISSILE <> 0;
  LSettleinput.IsFlying := (Assigned(LPlayer)) and (LPlayer.powers[Ord(pw_flight)] <> 0);
  LSettleinput.AboveFloor := LAboveFloor;
  LSettleinput.FloorZ := AThing.floorz;
  LSettleinput.CeilingZ := AThing.ceilingz;
  LSettleinput.Height := AThing.height;
  LSettleinput.UseFog := true;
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
  LFogDelta := TTeleportGeometry.FogHeight(AThing.flags and MF_MISSILE <> 0);
  TeleportFogSpawner.SpawnFog(LOldx, LOldy, LOldz + LFogDelta, true);
  TeleportFogSpawner.SpawnFog(TTeleportGeometry.FogX(AX, AAngle), TTeleportGeometry.FogY(AY, AAngle),
    AThing.z + LFogDelta + ADestfogdz, true);
  if (Assigned(AThing.player)) and (Pplayer_t(AThing.player).powers[Ord(pw_weaponlevel2)] = 0) then // Freeze player for about .5 sec
    AThing.reactiontime := 18;

  if Assigned(AThing.player) then
    Pplayer_t(AThing.player).teleporttics := TELEPORTZOOM;

  AThing.angle := AAngle;
  if (AThing.flags2 and MF2_FOOTCLIP <> 0) and (TMobjBaseRoutines.P_GetThingFloorType(AThing) <> FLOOR_SOLID) then
    AThing.flags2 := AThing.flags2 or MF2_FEETARECLIPPED
  else if AThing.flags2 and MF2_FEETARECLIPPED <> 0 then
    AThing.flags2 := AThing.flags2 and not MF2_FEETARECLIPPED;

  if AThing.flags and MF_MISSILE <> 0 then
  begin
    AThing.momx := TTeleportGeometry.MissileMomentumX(AThing.info.speed, AAngle);
    AThing.momy := TTeleportGeometry.MissileMomentumY(AThing.info.speed, AAngle);
  end
  else
  begin
    AThing.momx := 0;
    AThing.momy := 0;
    AThing.momz := 0;
  end;
  result := true;
end;

end.
