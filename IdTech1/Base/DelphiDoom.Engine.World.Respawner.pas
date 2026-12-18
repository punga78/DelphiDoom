{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - a dead monster respawns (P_NightmareRespawn)           }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.World.Respawner;

interface

uses
  p_mobj_h;

type
  /// <summary>
  ///   P_NightmareRespawn for Doom, Heretic and Strife (issue #185, step 2c-3): the three copies
  ///   did the same things in the same order, and what differs is in TMobjGameRules of the game
  ///   (RespawnOldFog, RespawnFogFloor, RespawnSpawnZ, RespawnInherit). Hexen never respawns a
  ///   monster: its project does not compile this unit
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface. The order
  ///   of the calls that draw random numbers (every P_SpawnMobj) is the one of the old routines
  /// </remarks>
  TMobjRespawner = class sealed
  public
    /// <summary>Respawns the monster at its spawn point, with the fogs, and removes the old body</summary>
    class procedure Respawn(AMobj: Pmobj_t); static;
  end;

implementation

uses
  doomdata,
  doomdef,
  tables,
  m_fixed,
  info_h,
  r_defs,
  p_setup,
  r_main,
  p_map,
  p_slopes,
  s_sound,
  sounddata,
  p_mobj,
  DelphiDoom.Engine.World.MapRules,
  DelphiDoom.Engine.World.MobjRules;

class procedure TMobjRespawner.Respawn(AMobj: Pmobj_t);
var
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LSs: Psector_t;
  LMo: Pmobj_t;
  LMthing: Pmapthing_t;
  LH: fixed_t; // JVAL: 3d floors
begin
  LX := AMobj.spawnpoint.x * FRACUNIT;
  LY := AMobj.spawnpoint.y * FRACUNIT;

  // somthing is occupying it's position?
  if not TMapBaseRoutines.P_CheckPosition(AMobj, LX, LY) then
    exit; // no respwan

  // spawn a teleport fog at old spot
  // because of removal of the body?
  LMo := TMobjGameRules.RespawnOldFog(AMobj);

  // initiate teleport sound
  TSoundRoutines.S_StartSound(LMo, Ord(sfx_telept));

  // spawn a teleport fog at the new spot
  LSs := TMapGameRules.PointInSector(LX, LY);

// JVAL: 3d floors
  LH := TMobjGameRules.RespawnFogFloor(LSs, LMo);
  if LSs.midsec >= 0 then
    if AMobj.spawnpoint.options and MTF_ONMIDSECTOR <> 0 then
      LH := TSetupBaseRoutines.sectors[LSs.midsec].ceilingheight;

  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LH, Ord(MT_TFOG));

  TSoundRoutines.S_StartSound(LMo, Ord(sfx_telept));

  // spawn the new monster
  LMthing := @(AMobj.spawnpoint);

  // spawn it
  LZ := TMobjGameRules.RespawnSpawnZ(AMobj);

  // inherit attributes from deceased one
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(AMobj._type), LMthing);
  LMo.spawnpoint := AMobj.spawnpoint;
  if LMo.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
    LMo.angle := ANG1 * LMthing.angle
  else
    LMo.angle := ANG45 * (LMthing.angle div 45);

  if LMthing.options and MTF_DONOTTRIGGERSCRIPTS <> 0 then
    AMobj.flags2_ex := AMobj.flags2_ex or MF2_EX_DONTRUNSCRIPTS;

  if LMthing.options and MTF_AMBUSH <> 0 then
    LMo.flags := LMo.flags or MF_AMBUSH;

  TMobjGameRules.RespawnInherit(LMo, AMobj, LMthing);

  LMo.reactiontime := 18;

  // remove the old monster,
  TMobjBaseRoutines.P_RemoveMobj(AMobj);
end;

end.
