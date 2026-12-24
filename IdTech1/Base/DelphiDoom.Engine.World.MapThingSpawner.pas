{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - a thing of the map is spawned (P_SpawnMapThing)        }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.MapThingSpawner;

{$I Doom32.inc}

interface

uses
  doomdata,
  p_mobj_h,
  p_udmf;

type
  /// <summary>
  ///   P_SpawnMapThing for Doom, Heretic and Strife (issue #185, step 2c-4): the three copies had
  ///   the same skeleton (deathmatch starts, polyobjects, player starts, filters of the game
  ///   type and of the skill, type to spawn, height, 3d floors, fields of the new thing); what a
  ///   game does differently is in TMobjGameRules of the game (MapThingPrologue,
  ///   IgnoresMapThing, SpawnStartSpot, ExcludedByNetOptions, SkipsMonster, KeepsMapThingOff,
  ///   MapThingFlags, CountItem). The order of the random draws is the one of every game.
  ///   Hexen has another skeleton (classes, spawn flags of its own, dormant things, floating
  ///   bob) and keeps its method: its project does not compile this unit
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TMobjMapThingSpawner = class sealed
  public
    /// <summary>
    ///   Called when the things of the level are loaded: spawns the thing of the map, or records
    ///   it (deathmatch starts, player starts, polyobjects). The fields of the mapthing should
    ///   already be in host byte order. Gives nil when nothing is spawned
    /// </summary>
    class function Spawn(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t; static;
  end;

implementation

uses
  d_delphi,
  doomstat,
  doomdef,
  tables,
  m_fixed,
  info_h,
  info,
  info_common,
  info_rnd,
  r_defs,
  r_main,
  i_system,
  p_tick,
  g_game,
  d_main,
  m_rnd,
  p_local,
  p_setup,
  p_params,
  p_musinfo,
  p_slopes,
  p_3dfloors, // JVAL: 3d floors
  po_man,
  p_mobj,
  DelphiDoom.Engine.World.MapRules,
  DelphiDoom.Engine.World.MobjRules;

class function TMobjMapThingSpawner.Spawn(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t;
var
  LI: integer;
  LBit: integer;
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LSs: Psector_t; // JVAL: 3d floors
  LMsec: Psector_t;  // JVAL: 3d floors
  LMusinfoparam: integer;
begin
  result := nil;

  TMobjGameRules.MapThingPrologue(AMthing);

  // Count deathmatch start positions
  if AMthing._type = 11 then
  begin
    if TSetupBaseRoutines.deathmatch_p < MAX_DEATHMATCH_STARTS then
    begin
      TDelphiRoutines.memcpy(@TSetupBaseRoutines.deathmatchstarts[TSetupBaseRoutines.deathmatch_p], AMthing, SizeOf(AMthing^));
      if Assigned(AUthing) then
        TDelphiRoutines.memcpy(@TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p], AUthing, SizeOf(AUthing^))
      else
      begin
        TDelphiRoutines.ZeroMemory(@TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p], SizeOf(AUthing^));
        if AMthing.options and 1 <> 0 then
          TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags :=
            TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags or UDMF_TF_SKILL1 or UDMF_TF_SKILL2;
        if AMthing.options and 2 <> 0 then
          TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags :=
            TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags or UDMF_TF_SKILL3;
        if AMthing.options and 4 <> 0 then
          TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags :=
            TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags or UDMF_TF_SKILL4 or UDMF_TF_SKILL5;
        TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].x := AMthing.x * FRACUNIT;
        TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].y := AMthing.y * FRACUNIT;
      end;
      inc(TSetupBaseRoutines.deathmatch_p);
    end;
    exit;
  end;

  if TMobjGameRules.IgnoresMapThing(AMthing) then
    exit;

  if AMthing._type = PO_ANCHOR_TYPE then
  begin // Polyobj Anchor Pt.
    exit;
  end
  else if (AMthing._type = PO_SPAWN_TYPE) or
          (AMthing._type = PO_SPAWNCRUSH_TYPE) then
  begin // Polyobj Anchor Pt.
    inc(TPolyobjRoutines.po_NumPolyobjs);
    exit;
  end;

  if TMobjGameRules.SpawnStartSpot(AMthing, AUthing, result) then
    exit;

  if Assigned(AUthing) then
  begin
    if not TGameSession.NetGame then
      if AUthing.extraflags and UDMF_TF_SINGLE = 0 then
        exit;

    if TGameSession.NetGame and (TGameSession.DeathMatch <> 0) then
      if AUthing.extraflags and UDMF_TF_DM = 0 then
        exit;

    if TGameSession.NetGame and (TGameSession.DeathMatch = 0) then
      if AUthing.extraflags and UDMF_TF_COOP = 0 then
        exit;
  end
  else
  begin
    // check for apropriate skill level
    if not TGameSession.NetGame and (AMthing.options and 16 <> 0) then
      exit;

    if TMobjGameRules.ExcludedByNetOptions(AMthing) then
      exit;
  end;

  if Assigned(AUthing) then
  begin
    LBit := TDelphiRoutines._SHL(1, Ord(TGameSession.GameSkill));
    if LBit and AUthing.extraflags = 0 then
      exit;
  end
  else
  begin
    if TGameSession.GameSkill = sk_baby then
      LBit := 1
    else if TGameSession.GameSkill = sk_nightmare then
      LBit := 4
    else
      LBit := TDelphiRoutines._SHL(1, Ord(TGameSession.GameSkill) - 1);

    if AMthing.options and LBit = 0 then
      exit;
  end;

  LMusinfoparam := -1;
  if (AMthing._type >= MUSICCHANGER_LO) and (AMthing._type <= MUSICCHANGER_HI) then
  begin
    LMusinfoparam := AMthing._type - MUSICCHANGER_LO;
    AMthing._type := MUSICCHANGER;
  end;

  // find which type to spawn
  LI := TInfoCommonRoutines.Info_GetMobjNumForDoomNum(AMthing._type);
  if LI < 0 then
  begin
    I_Warning('P_SpawnMapThing(): Unknown type %d at (%d, %d)'#13#10,
      [AMthing._type, AMthing.x, AMthing.y]);
    LI := TInfoCommonRoutines.Info_GetMobjNumForName('UNKNOWN');
    if LI < 0 then
      exit;
  end;

  // don't spawn keycards and players in deathmatch
  if (TGameSession.DeathMatch <> 0) and (TInfoRoutines.mobjinfo[LI].flags and MF_NOTDMATCH <> 0) then
    exit;

  // don't spawn any monsters if -nomonsters
  if TGameSession.NoMonsters and TMobjGameRules.SkipsMonster(LI) then
    exit;

  if TMobjGameRules.KeepsMapThingOff(LI, AMthing) then
    exit;

  // spawn it
  if Assigned(AUthing) then
  begin
    LX := AUthing.x;
    LY := AUthing.y;
  end
  else
  begin
    LX := AMthing.x * FRACUNIT;
    LY := AMthing.y * FRACUNIT;
  end;

  // JVAL
  // Random map enemies
  if TMobjOptionsData.spawnrandommonsters and TInfoRandomRoutines.Info_IsMonster(LI) then
    LI := TInfoRandomRoutines.Info_SelectRandomMonster(LI);

  LZ := TMobjGameRules.SpawnHeightOfType(LI);

  if Assigned(AUthing) then
    if AUthing.extraflags and UDMF_TF_HASZ <> 0 then
      LZ := AUthing.z;

// JVAL: 3d floors
  LSs := TMapGameRules.PointInSector(LX, LY);
  if LSs.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[LSs.midsec];
    if AMthing.options and MTF_ONMIDSECTOR <> 0 then
    begin
      if LZ = ONFLOATZ then
        LZ := (LMsec.ceilingheight + TSlopeRoutines.P_CeilingHeight(LSs, LX, LY)) div 2
      else if LZ = ONFLOORZ then
        LZ := LMsec.ceilingheight;
    end
    else
    begin
      if LZ = ONFLOATZ then
        LZ := (TSlopeRoutines.P_FloorHeight(LSs, LX, LY) + LMsec.floorheight) div 2
      else if LZ = ONCEILINGZ then
        LZ := LMsec.floorheight;
    end;
  end;

  result := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LI, AMthing);
  result.spawnpoint := AMthing^;

  if AMthing.options and MTF_FRIEND <> 0 then
    result.flags2_ex := result.flags2_ex or MF2_EX_FRIEND;

  if LMusinfoparam >= 0 then
    TMobjParamRoutines.P_SetMobjCustomParam(result, S_MUSINFO_PARAM, LMusinfoparam);

  if result.tics > 0 then
    result.tics := 1 + (TEngineRandomRoutines.P_Random mod result.tics);
  if result.flags and MF_COUNTKILL <> 0 then
    TTickRoutines.P_World.Totals.CountKill;
  TMobjGameRules.CountItem(result);

  if result.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
    result.angle := ANG1 * AMthing.angle
  else
    result.angle := ANG45 * (AMthing.angle div 45);

  if AMthing.options and MTF_DONOTTRIGGERSCRIPTS <> 0 then
    result.flags2_ex := result.flags2_ex or MF2_EX_DONTRUNSCRIPTS;

  if AMthing.options and MTF_AMBUSH <> 0 then
    result.flags := result.flags or MF_AMBUSH;

  TMobjGameRules.MapThingFlags(result, AMthing);

  // JVAL: 20220123 - Gravity & Health from UDMF
  if Assigned(AUthing) then
  begin
    if AUthing.extraflags and UDMF_TF_HASGRAVITY <> 0 then
    begin
      if AUthing.gravity < 0.0 then
        result.gravity := -Round(AUthing.gravity * FRACUNIT)
      else
        result.gravity := Round(result.gravity * AUthing.gravity);
    end;
    if AUthing.extraflags and UDMF_TF_HASHEALTH <> 0 then
    begin
      if AUthing.health < 0.0 then
        result.health := -Round(AUthing.health)
      else
        result.health := Round(result.health * AUthing.health);
    end;
    result.special := AUthing.special;
    result.args[0] := AUthing.arg1;
    result.args[1] := AUthing.arg2;
    result.args[2] := AUthing.arg3;
    result.args[3] := AUthing.arg4;
    result.args[4] := AUthing.arg5;
    result.tid := AUthing.id;
  end;
end;

end.
