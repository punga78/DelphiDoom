//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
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
    ///   Teleports a thing to the teleport destination in the tagged sector, spawning fog and sound as the flags allow,
    ///   and freezing a player briefly; returns 0 when it cannot teleport.
    /// </summary>
    class function EV_Teleport(ALine: Pline_t; ASide: integer; AThing: Pmobj_t; AFlags: integer): integer; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  d_think,
  d_player,
  info_h,
  g_game,
  p_3dfloors,
  p_setup,
  p_tick,
  p_mobj,
  p_map,
  p_spec_h,
  r_main,
  udmf_telept,
  DelphiDoom.Thinkers.Teleport.Geometry,
  DelphiDoom.Engine.Teleport.Services;

//==============================================================================
// EV_Teleport
//
// TELEPORTATION
//
// haleyjd 09/22/10: [STRIFE] Modified to take a flags parameter to control
// silent teleportation. Rogue also removed the check for missiles, and the
// z-set was replaced with one in P_TeleportMove.
//
//==============================================================================
class function TTeleportRoutines.EV_Teleport(ALine: Pline_t; ASide: integer; AThing: Pmobj_t; AFlags: integer): integer;
var
  LI: integer;
  LTag: integer;
  LM: Pmobj_t;
  LThinker: Pthinker_t;
  LSector: Psector_t;
  LP: Pplayer_t;
  LOldx: fixed_t;
  LOldy: fixed_t;
  LOldz: fixed_t;
  LDz: fixed_t; // JVAL: 3d Floors
begin
  // 19/9/2009 JVAL: NO TELEPORT FLAG
  if AThing.flags2_ex and MF2_EX_NOTELEPORT <> 0 then
  begin
    result := 0;
    exit;
  end;

  // Don't teleport if hit back of line,
  //  so you can get out of teleporter.
  if ASide = 1 then
  begin
    result := 0;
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

        LOldx := AThing.x;
        LOldy := AThing.y;
        LOldz := AThing.z;
        LDz := LOldz - AThing.floorz;

        if not TMapBaseRoutines.P_TeleportMove(AThing, LM.x, LM.y) then
        begin
          result := 0;
          exit;
        end;

        // JVAL: 3d Floors
        if (TGameRoutines.G_PlayingEngineVersion >= VERSION122) and (T3dFloorRoutines.P_3dFloorNumber(LM) > 0) then
        begin
          AThing.floorz := LM.floorz;
          AThing.ceilingz := LM.ceilingz;
          AThing.z := AThing.floorz + LDz;
        end;

        LP := Pplayer_t(AThing.player);
        if Assigned(LP) then
        begin
          LP.viewz := AThing.z + LP.viewheight;
          LP.lookdir := 0;
          LP.lookdir16 := 0; // JVAL Smooth Look Up/Down
        end;

        // spawn teleport fog at source and destination
        // haleyjd 09/22/10: [STRIFE] controlled by teleport flags
        // BUG: Behavior would be undefined if this function were passed
        // any combination of teleflags that has the NO*FOG but not the
        // corresponding NO*SND flag - fortunately this is never done
        // anywhere in the code.
        if AFlags and TF_NOSRCFOG = 0 then
          TeleportFogSpawner.SpawnFog(LOldx, LOldy, LOldz, AFlags and TF_NOSRCSND = 0);
        if AFlags and TF_NOSRCFOG = 0 then
          // emit sound, where? at the destination fog
          TeleportFogSpawner.SpawnFog(TTeleportGeometry.FogX(LM.x, LM.angle),
                                      TTeleportGeometry.FogY(LM.y, LM.angle),
                                      AThing.z, AFlags and TF_NOSRCSND = 0);

        // don't move for a bit
        if Assigned(AThing.player) then
        begin
          AThing.reactiontime := 18;
          Pplayer_t(AThing.player).teleporttics := TELEPORTZOOM;
        end;

        AThing.angle := LM.angle;
        AThing.momx := 0;
        AThing.momy := 0;
        AThing.momz := 0;
        result := 1;
        exit;
      end;
    end;
  end;
  result := 0;
end;

end.

