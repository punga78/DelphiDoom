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
    ///   Teleports the thing to the teleport destination found in the sector tagged by the line: refuses missiles and
    ///   non-teleporting things, moves it with telefrag, spawns the fog at the origin and destination and plays the
    ///   teleport sound.
    /// </summary>
    class function EV_Teleport(ALine: Pline_t; ASide: integer; AThing: Pmobj_t): integer; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  doomstat,
  d_think,
  d_player,
  info_h,
  g_game,
  p_3dfloors,
  p_setup,
  p_tick,
  p_mobj,
  p_map,
  DelphiDoom.Engine.World.SectorSearch,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_user,
  r_main,
  sounddata,
  udmf_telept,
  tables,
  DelphiDoom.Thinkers.Teleport.Geometry,
  DelphiDoom.Thinkers.Teleport.LineExit,
  DelphiDoom.Engine.Teleport.Services,
  DelphiDoom.Engine.Teleport.LineSide;

//==============================================================================
//
// EV_Teleport
//
//==============================================================================
class function TTeleportRoutines.EV_Teleport(ALine: Pline_t; ASide: integer; AThing: Pmobj_t): integer;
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
  // don't teleport missiles
  if AThing.flags and MF_MISSILE <> 0 then
  begin
    result := 0;
    exit;
  end;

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

        // fraggle: this was changed in final doom,
        // problem between normal doom2 1.9 and final doom
        //
        // Note that although chex.exe is based on Final Doom,
        // it does not have this quirk.

        if (TGameStatState.gameversion < exe_final) or (TGameStatState.gameversion = exe_chex) or (TGameRoutines.G_PlayingEngineVersion in [VERSION111..VERSION118]) then
          AThing.z := AThing.floorz;  //fixme: not needed?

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
        TeleportFogSpawner.SpawnFog(LOldx, LOldy, LOldz, true);
        // emit sound, where? at the destination fog
        TeleportFogSpawner.SpawnFog(TTeleportGeometry.FogX(LM.x, LM.angle),
                                    TTeleportGeometry.FogY(LM.y, LM.angle),
                                    AThing.z, true);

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

