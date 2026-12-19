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
//  Map Objects, MObj, definition and handling.
//  Moving object handling. Spawn functions.
//
//  One copy for Doom, Heretic, Hexen and Strife (issue #185, step 2c-2): what a game does
//  differently is in TMobjGameRules, the unit DelphiDoom.Engine.World.MobjRules of its folder
//  (bound at compile time by the search path of the project: no virtual call, no interface).
//  A routine that is all of one game is a method of the rules with the text of the game, and
//  the routine here only calls it: the callers find every name where it was.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_mobj;

{$I Doom32.inc}

interface

uses
  p_mobj_h,
  tables,
// We need the WAD data structure for Map things,
// from the THINGS lump.
  doomdata,
// States are tied to finite states are
//  tied to animation frames.
// Needs precompiled tables/data structures.
  info_h,
  p_udmf,
  m_fixed;

// The queue of the items that respawn is World.ItemRespawn (DelphiDoom.Engine.World):
// the rules of the game put the items in it (TMobjGameRules.BeforeRemove)

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TMobjBaseRoutines = class sealed
  strict private
    class procedure CmdSpawnMobj(const AParm1, AParm2: string); static;
    class procedure CmdSummon(const AParm1, AParm2: string); static;
    class procedure P_XYMovement(AMo: Pmobj_t); static;
  public
    /// <summary>Sets the state of a mobj, running the thinker when asked; false when the mobj is removed</summary>
    class function P_DoSetMobjState(AMobj: Pmobj_t; AState: statenum_t; const ARunthinker: boolean): boolean; static;
    /// <summary>Sets the state of a mobj; false when the mobj is removed</summary>
    class function P_SetMobjState(AMobj: Pmobj_t; AState: statenum_t): boolean; static;
    /// <summary>Sets the state of a mobj without calling the actions</summary>
    class function P_SetMobjStateNF(AMobj: Pmobj_t; AState: statenum_t): boolean; static;
    /// <summary>Sets one state without its action and without going on through the states of no tics (Heretic and Hexen)</summary>
    class function P_SetMobjStateOnce(AMobj: Pmobj_t; AState: statenum_t): boolean; static;
    /// <summary>Explodes a missile</summary>
    class procedure P_ExplodeMissile(AMo: Pmobj_t); static;
    /// <summary>Vertical movement of a mobj</summary>
    class procedure P_ZMovement(AMo: Pmobj_t); static;
    /// <summary>The thinker of every mobj, for one tic</summary>
    class procedure P_MobjThinker(AMobj: Pmobj_t); static;
    /// <summary>Spawns a mobj of a type at a position</summary>
    class function P_SpawnMobj(AX, AY, AZ: fixed_t; AType: integer; const AMthing: Pmapthing_t = nil): Pmobj_t; static;
    /// <summary>Removes a mobj from the world</summary>
    class procedure P_RemoveMobj(AMobj: Pmobj_t); static;
    /// <summary>Spawns a player at its map start</summary>
    class function P_SpawnPlayer(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t; static;
    /// <summary>Spawns a thing of the map</summary>
    class function P_SpawnMapThing(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t; static;
    /// <summary>Spawns a bullet puff</summary>
    class procedure P_SpawnPuff(AX, AY, AZ: fixed_t); static;
    /// <summary>Fires a missile from the source at the destination</summary>
    class function P_SpawnMissile(ASource: Pmobj_t; ADest: Pmobj_t; AType: integer): Pmobj_t; static;
    /// <summary>Fires a missile from a position at the destination</summary>
    class function P_SpawnMissileXYZ(AX, AY, AZ: fixed_t; ASource: Pmobj_t; ADest: Pmobj_t; AType: integer): Pmobj_t; static;
    /// <summary>Fires a missile along an angle from a height</summary>
    class function P_SpawnMissileAngleZ(ASource: Pmobj_t; AZ: fixed_t; AType: integer; AAngle: angle_t;
      AMomz: fixed_t; ASpeed: fixed_t): Pmobj_t; static;
    /// <summary>Fires a missile along an angle from a height with a speed and an owner</summary>
    class function P_SpawnMissileAngleZSpeed(ASource: Pmobj_t; AZ: fixed_t; AType: integer; AAngle: angle_t;
      AMomz: fixed_t; ASpeed: fixed_t; AOwner: Pmobj_t): Pmobj_t; static;
    /// <summary>Fires a missile of the player, aiming it</summary>
    class function P_SpawnPlayerMissile(ASource: Pmobj_t; AType: integer): Pmobj_t; static;
    /// <summary>Respawns the picked up items (deathmatch)</summary>
    class procedure P_RespawnSpecials; static;
    /// <summary>Moves a new missile forward, exploding it when blocked</summary>
    class function P_CheckMissileSpawn(ATh: Pmobj_t): boolean; static;
    /// <summary>Turns a seeker missile towards its target</summary>
    class function P_SeekerMissile(AActor: Pmobj_t; AThresh, ATurnMax: angle_t): boolean; static;
    /// <summary>The splash of a thing that hits the floor</summary>
    class function P_HitFloor(AThing: Pmobj_t): integer; static;
    /// <summary>The terrain type of the floor under a thing</summary>
    class function P_GetThingFloorType(AThing: Pmobj_t): integer; static;
    /// <summary>Builds the list of the thing identifiers</summary>
    class procedure P_CreateTIDList; static;
    /// <summary>Initializes the module and its console commands</summary>
    class procedure MObj_Init; static;
    /// <summary>Releases the module</summary>
    class procedure MObj_ShutDown; static;
    /// <summary>The mobj with that key</summary>
    class function P_FindMobjFromKey(const AKey: Cardinal): Pmobj_t; static;
  end;

implementation

// Only units that every game has; the rules of the game last, so that a name of the
// old p_mobj.pas is not found there before it is found in the units it came from
uses
  d_delphi,
  c_cmds,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Engine.Scanner.Log,
  doomstat,
  d_player,
  d_think,
  d_main,
  g_game,
  i_system,
  z_zone,
  m_rnd,
  doomdef,
  p_gravity,
  p_local,
  p_map,
  DelphiDoom.Engine.World.MapRules,
  p_maputl,
  p_mobjlist,
  DelphiDoom.Thinkers.RespawnQueue,
  p_tick,
  p_pspr,
  p_setup,
  p_common,
  p_3dfloors, // JVAL: 3d floors
  p_slopes, // JVAL: Slopes
  po_man,
  p_params,
  r_defs,
  r_sky,
  r_main,
  r_data,
  r_translations,
  s_sound,
  sounddata,
  info,
  info_rnd,
  info_common,
  DelphiDoom.Engine.World.MobjRules;

// From Chocolate-Doom
// Use a heuristic approach to detect infinite state cycles: Count the number
// of times the loop in P_SetMobjState() executes and exit with an error once
// an arbitrary very large limit is reached.
const
  MOBJ_CYCLE_LIMIT = 1000000;

//==============================================================================
//
// P_SpawnMissileAngleZ
//
//==============================================================================
class function TMobjBaseRoutines.P_SpawnMissileAngleZ(ASource: Pmobj_t; AZ: fixed_t; AType: integer; AAngle: angle_t;
  AMomz: fixed_t; ASpeed: fixed_t): Pmobj_t;
begin
  result := P_SpawnMissileAngleZSpeed(ASource, AZ, AType, AAngle, AMomz, TInfoRoutines.mobjinfo[Ord(AType)].speed, nil);
end;


//==============================================================================
//
// CmdSpawnMobj
//
//==============================================================================
class procedure TMobjBaseRoutines.CmdSpawnMobj(const AParm1, AParm2: string);
var
  LSc: TScriptScanner;
  LX, LY, LZ: fixed_t;
  LMobjno, LDn: integer;
  LAngle: angle_t;
  LParm, LTmp: string;
  LMo: Pmobj_t;
begin
  if TMobjGameRules.ConsoleSpawnForbidden then
  begin
    TDelphiRoutines.printf('You can''t specify the command at this time.'#13#10);
    exit;
  end;

  LParm := TDelphiRoutines.strtrim(AParm1 + ' ' + AParm2);
  if LParm = '' then
  begin
    TDelphiRoutines.printf('Usage:'#13#10' spawnmobj [x y z angle doomednum/doomname]'#13#10);
    exit;
  end;

  LSc := TScriptScanner.Create(LParm, TEngineScannerLog.Create);
  LSc.MustGetInteger;
  LX := LSc.AsInteger * FRACUNIT;
  LSc.MustGetInteger;
  LY := LSc.AsInteger * FRACUNIT;
  LSc.MustGetString;
  LTmp := TDelphiRoutines.strupper(LSc.AsString);
  if (LTmp = 'ONFLOORZ') or (LTmp = 'FLOORZ') then
    LZ := ONFLOORZ
  else if TMobjGameRules.IsFloatHeightName(LTmp) then
    LZ := TMobjGameRules.FloatSpawnZ
  else if (LTmp = 'ONCEILINGZ') or (LTmp = 'CEILINGZ') then
    LZ := ONCEILINGZ
  else
    LZ := TDelphiRoutines.atoi(LTmp, ONFLOORZ) * FRACUNIT;

  LSc.MustGetInteger;
  LAngle := LSc.AsInteger * ANG1;

  LTmp := '';
  while LSc.GetString do
    LTmp := LTmp + LSc.AsString + ' ';
  TDelphiRoutines.trimprocU(LTmp);

  LDn := TDelphiRoutines.atoi(LTmp, 0);
  if LDn >= 1 then
    LMobjno := TInfoCommonRoutines.Info_GetMobjNumForDoomNum(LDn)
  else
    LMobjno := TInfoCommonRoutines.Info_GetMobjNumForName(LTmp);
  if (LMobjno > 0) and (LMobjno < TInfoRoutines.nummobjtypes) then
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LMobjno);
    if Assigned(LMo) then
    begin
      LMo.angle := LAngle;
      TDelphiRoutines.printf('spawnmobj: mobj %s spawned, key=%d'#13#10, [LTmp, LMo.key]);
    end
    else
      TDelphiRoutines.printf('spawnmobj: mobj %s can not be spawned'#13#10, [LTmp]);
  end
  else
    TDelphiRoutines.printf('Unknown mobj %s'#13#10, [LTmp]);
  LSc.Free;
end;

//==============================================================================
//
// CmdSummon
//
//==============================================================================
class procedure TMobjBaseRoutines.CmdSummon(const AParm1, AParm2: string);
var
  LX, LY, LZ: fixed_t;
  LMobjno, LDn: integer;
  LAn, LAngle: angle_t;
  LParm: string;
  LMo: Pmobj_t;
  LDist: fixed_t;
begin
  if TMobjGameRules.ConsoleSpawnForbidden then
  begin
    TDelphiRoutines.printf('You can''t specify the command at this time.'#13#10);
    exit;
  end;

  LParm := TDelphiRoutines.strtrim(AParm1);
  if LParm = '' then
  begin
    TDelphiRoutines.printf('Usage:'#13#10' summon doomednum/doomname'#13#10);
    exit;
  end;

  LDn := TDelphiRoutines.atoi(LParm, 0);
  if LDn >= 1 then
    LMobjno := TInfoCommonRoutines.Info_GetMobjNumForDoomNum(LDn)
  else
    LMobjno := TInfoCommonRoutines.Info_GetMobjNumForName(LParm);

  if (LMobjno <= 0) or (LMobjno >= TInfoRoutines.nummobjtypes) then
  begin
    TDelphiRoutines.printf('Unknown mobj %s'#13#10, [LParm]);
    exit;
  end;

  if not Assigned(TGameSession.Players[TGameSession.ConsolePlayer].mo) then
    exit;

  LAngle := TGameSession.Players[TGameSession.ConsolePlayer].mo.angle;
  LAn := LAngle shr ANGLETOFINESHIFT;
  LDist := TMobjGameRules.SummonerRadius + TInfoRoutines.mobjinfo[LMobjno].radius + 32 * FRACUNIT;
  LX := TGameSession.Players[TGameSession.ConsolePlayer].mo.x + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finecosine[LAn]);
  LY := TGameSession.Players[TGameSession.ConsolePlayer].mo.y + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finesine[LAn]);
  LZ := TMobjGameRules.SpawnHeightOfType(LMobjno);

  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LMobjno);
  if Assigned(LMo) then
  begin
    LMo.angle := LAngle;
    TDelphiRoutines.printf('summon: mobj %s spawned, key=%d'#13#10, [LParm, LMo.key]);
  end
  else
    TDelphiRoutines.printf('summon: mobj %s can not be spawned'#13#10, [LParm]);
end;

//==============================================================================
//
// MObj_Init
//
//==============================================================================
class procedure TMobjBaseRoutines.MObj_Init;
begin
  TMobjListState.mobjlist := TMobjList.Create;
  TConsoleCommandRoutines.C_AddCmd('spawnmobj, p_spawnmobj', @CmdSpawnMobj);
  TConsoleCommandRoutines.C_AddCmd('summon', @CmdSummon);
end;

//==============================================================================
//
// MObj_ShutDown
//
//==============================================================================
class procedure TMobjBaseRoutines.MObj_ShutDown;
begin
  TMobjListState.mobjlist.Free;
end;

//==============================================================================
//
// FUNC P_FindMobjFromKey
//
//==============================================================================
class function TMobjBaseRoutines.P_FindMobjFromKey(const AKey: Cardinal): Pmobj_t;
var
  LCurrentthinker: Pthinker_t;
begin
  LCurrentthinker := TTickState.ThinkerCap.next;
  while Pointer(LCurrentthinker) <> Pointer(@TTickState.ThinkerCap) do
  begin
    if (@LCurrentthinker._function.acp1 = @P_MobjThinker) and
       (Pmobj_t(LCurrentthinker).key = AKey) then
    begin
      result := Pmobj_t(LCurrentthinker);
      exit;
    end;
    LCurrentthinker := LCurrentthinker.next;
  end;

  result := nil;
end;

//==============================================================================
// P_DoSetMobjState
//
// P_SetMobjState
// Returns true if the mobj is still present.
//
//==============================================================================
class function TMobjBaseRoutines.P_DoSetMobjState(AMobj: Pmobj_t; AState: statenum_t; const ARunthinker: boolean): boolean;
var
  LSt: Pstate_t;
  LCycle_counter: integer;
begin
  LCycle_counter := 0;
  repeat
    if AState = S_NULL then
    begin
      if AMobj.flags_ex and MF_EX_DONOTREMOVE = 0 then // JVAL Do not remove missile
      begin
        AMobj.state := @TInfoRoutines.states[Ord(S_NULL)];
        P_RemoveMobj(AMobj);
      end;
      result := false;
      exit;
    end;

    TMobjGameRules.KeepPreviousState(AMobj);

    LSt := @TInfoRoutines.states[Ord(AState)];

    AMobj.state := LSt;
    AMobj.tics := TCommonStateParamActions.P_TicsFromState(LSt);
    AMobj.sprite := LSt.sprite;
    AMobj.frame := LSt.frame;

    // Modified handling.
    // Call action functions when the state is set
    if Assigned(LSt.action.acp1) and ARunthinker then
    begin
      if Assigned(LSt.params) then
        LSt.params.Actor := AMobj;
      LSt.action.acp2(AMobj, nil);
    end;

    AState := LSt.nextstate;

    inc(LCycle_counter);
    if LCycle_counter > MOBJ_CYCLE_LIMIT then
      I_Error('P_SetMobjState(): Infinite state cycle detected in object "%s"!', [TInfoCommonRoutines.Info_GetMobjName(AMobj.info)]);
  until AMobj.tics <> 0;

  result := true;
end;

//==============================================================================
//
// P_SetMobjState
//
//==============================================================================
class function TMobjBaseRoutines.P_SetMobjState(AMobj: Pmobj_t; AState: statenum_t): boolean;
begin
  result := P_DoSetMobjState(AMobj, AState, true);
end;

//==============================================================================
//
// P_SetMobjStateNF
//
//==============================================================================
class function TMobjBaseRoutines.P_SetMobjStateNF(AMobj: Pmobj_t; AState: statenum_t): boolean;
begin
  result := TMobjGameRules.SetMobjStateNF(AMobj, AState);
end;

//==============================================================================
//
// P_SetMobjStateOnce
//
//==============================================================================
class function TMobjBaseRoutines.P_SetMobjStateOnce(AMobj: Pmobj_t; AState: statenum_t): boolean;
var
  LSt: Pstate_t;
begin
  if AState = S_NULL then
  begin // Remove mobj
    AMobj.state := @TInfoRoutines.states[Ord(S_NULL)];
    P_RemoveMobj(AMobj);
    result := false;
  end
  else
  begin
    LSt := @TInfoRoutines.states[Ord(AState)];
    AMobj.state := LSt;
    AMobj.tics := TCommonStateParamActions.P_TicsFromState(LSt);
    AMobj.sprite := LSt.sprite;
    AMobj.frame := LSt.frame;
    result := true;
  end;
end;
//==============================================================================
//
// P_ExplodeMissile
//
//==============================================================================
class procedure TMobjBaseRoutines.P_ExplodeMissile(AMo: Pmobj_t);
begin
  AMo.momx := 0;
  AMo.momy := 0;
  AMo.momz := 0;

  P_SetMobjState(AMo, TMobjGameRules.DeathState(AMo));

  TMobjGameRules.RandomizeExplosionTics(AMo);

  AMo.flags := AMo.flags and not MF_MISSILE;

  TMobjGameRules.ExplosionSound(AMo);
end;

//
// P_XYMovement
//
const
  STOPSPEED = $1000;

//==============================================================================
//
// P_XYMovement
//
//==============================================================================
class procedure TMobjBaseRoutines.P_XYMovement(AMo: Pmobj_t);
var
  LPtryx: fixed_t;
  LPtryy: fixed_t;
  LPlayer: Pplayer_t;
  LXmove: fixed_t;
  LYmove: fixed_t;
  LSpecial: integer;
  LWasonfloorz: boolean;
  LWasonslope: boolean;
  LOldsector: Psector_t;
begin
  if TMobjGameRules.StoppedBeforeMoving(AMo) then
    exit;

  LSpecial := TMobjGameRules.SectorWind(AMo);

  LWasonfloorz := AMo.z <= AMo.floorz;
  LOldsector := Psubsector_t(AMo.subsector).sector;

  // JVAL: 20220222 - Wind thrust
  if TMobjGameRules.HasWindThrust(AMo) then
    if LOldsector.windthrust <> 0 then
      TCommonMovementActions.P_ThrustMobj(AMo, LOldsector.windangle, LOldsector.windthrust);

  LWasonslope := LOldsector.renderflags and SRF_SLOPED <> 0;

  LPlayer := AMo.player;

  if AMo.flags3_ex and MF3_EX_NOMAXMOVE = 0 then
  begin
    if AMo.momx > MAXMOVE then
      AMo.momx := MAXMOVE
    else if AMo.momx < -MAXMOVE then
      AMo.momx := -MAXMOVE;

    if AMo.momy > MAXMOVE then
      AMo.momy := MAXMOVE
    else if AMo.momy < -MAXMOVE then
      AMo.momy := -MAXMOVE;
  end;

  LXmove := AMo.momx;
  LYmove := AMo.momy;

  repeat
    if (LXmove > MAXMOVE div 2) or (LYmove > MAXMOVE div 2) or
       (TMobjGameRules.HalvesBackwardMoves and ((LXmove < -MAXMOVE div 2) or (LYmove < -MAXMOVE div 2))) then
    begin
    // JVAL 20180107
    // Please do not change, the div and the _SHR1, problem with demo compatibility..
      LPtryx := AMo.x + LXmove div 2;
      LPtryy := AMo.y + LYmove div 2;
      LXmove := TDelphiRoutines._SHR1(LXmove);
      LYmove := TDelphiRoutines._SHR1(LYmove);
    end
    else
    begin
      LPtryx := AMo.x + LXmove;
      LPtryy := AMo.y + LYmove;
      LXmove := 0;
      LYmove := 0;
    end;

    // JVAL: Slopes
    // JVAL 20191209 - Fix 3d floor problem
    TMapCheck.FloorZ := T3dFloorRoutines.P_3dFloorHeight(LPtryx, LPtryy, AMo.z);
    TMapCheck.CeilingZ := T3dFloorRoutines.P_3dCeilingHeight(LPtryx, LPtryy, AMo.z);

    if not TMapBaseRoutines.P_TryMove(AMo, LPtryx, LPtryy) then
      if TMobjGameRules.BlockedMove(AMo, LPtryx, LPtryy, LXmove, LYmove) then
        exit;
  until not ((LXmove <> 0) or (LYmove <> 0));

  // slow down
  if (Assigned(LPlayer)) and (LPlayer.cheats and CF_NOMOMENTUM <> 0) then
  begin
    // debug option for no sliding at all
    AMo.momx := 0;
    AMo.momy := 0;
    exit;
  end;

  if AMo.flags and TMobjGameRules.NoFrictionFlags <> 0 then
    exit; // no friction for missiles ever

  if AMo.flags3_ex and MF3_EX_BOUNCE <> 0 then
    if TGameRoutines.G_PlayingEngineVersion <= VERSION206 then
      exit; // no friction for bouncing objects

  if TMobjGameRules.AirborneFriction(AMo, LPlayer, LWasonfloorz, LWasonslope, LOldsector) then
    exit;

  if TMobjGameRules.FallsFree(AMo, LPlayer) then
  begin
    if TGameRoutines.G_PlayingEngineVersion <= VERSION203 then
      exit; // no friction when airborne
    if LWasonfloorz and LWasonslope and (LOldsector = Psubsector_t(AMo.subsector).sector) then
    begin
      if LOldsector.flags and SF_SLIPSLOPEDESCENT <> 0 then
        exit; // Slip sector while descenting slope
      AMo.z := AMo.floorz;
    end
    else
      exit;
  end;

  if AMo.flags and MF_CORPSE <> 0 then
  begin
    // do not stop sliding
    //  if halfway off a step with some momentum
    if (AMo.momx > FRACUNIT div 4) or
       (AMo.momx < -FRACUNIT div 4) or
       (AMo.momy > FRACUNIT div 4) or
       (AMo.momy < -FRACUNIT div 4) then
    begin
      if AMo.floorz <> T3dFloorRoutines.P_3dFloorHeight(AMo) then // JVAL: 3d floors
        exit;
    end;
  end;

  if (AMo.momx > -STOPSPEED) and
     (AMo.momx < STOPSPEED) and
     (AMo.momy > -STOPSPEED) and
     (AMo.momy < STOPSPEED) and
     ((not Assigned(LPlayer)) or
      ((LPlayer.cmd.forwardmove = 0) and
       (LPlayer.cmd.sidemove = 0))) then
  begin
    TMobjGameRules.StopWalking(LPlayer);

    AMo.momx := 0;
    AMo.momy := 0;
  end
  else
    TMobjGameRules.ApplyFriction(AMo, LSpecial);
end;

//==============================================================================
//
// P_ZMovement
//
// One routine for Doom, Heretic, Hexen and Strife (issue #185, step 2c-3): the four games did the
// same things in the same order; what a game does at each stage is in TMobjGameRules. The floor
// stage, the longest, is a rule of its own because the order of what happens when a thing lands
// (splash, state, bounce, damage, explosion) is different in every game and decides states and sounds.
//
//==============================================================================
class procedure TMobjBaseRoutines.P_ZMovement(AMo: Pmobj_t);
var
  LLadderticks: integer;
  LCeilz: fixed_t;
begin
  LLadderticks := TMobjGameRules.ZPrelude(AMo);

  // adjust height
  if LLadderticks > 0 then
  begin
    AMo.z := AMo.z + AMo.momz;
    AMo.momz := (AMo.momz * 7) div 8;
    if AMo.momz < TMobjGameRules.LadderStopMomz then
      AMo.momz := 0;
  end
  else
    AMo.z := AMo.z + AMo.momz;

  TMobjGameRules.AfterZAdjust(AMo);

  TMobjGameRules.ZFloat(AMo);

  // clip movement
  if AMo.z <= AMo.floorz then
  begin
    if not TMobjGameRules.ZHitFloor(AMo) then
      exit;
  end
  else
    TMobjGameRules.ZGravity(AMo);

  LCeilz := TMobjGameRules.CeilingLimit(AMo);

  if AMo.z + AMo.height > LCeilz then
    TMobjGameRules.ZHitCeiling(AMo, LCeilz);
end;

//==============================================================================
//
// P_MobjThinker
//
// The one thinker of the map objects: its address is what marks a thinker as a mobj
//
//==============================================================================
class procedure TMobjBaseRoutines.P_MobjThinker(AMobj: Pmobj_t);
begin
  // JVAL: Clear just spawned flag
  TMobjGameRules.ClearJustAppeared(AMobj);

  // momentum movement
  TMobjGameRules.BeginThink;
  if (AMobj.momx <> 0) or
     (AMobj.momy <> 0) or
     TMapGameRules.IsSkullFlying(AMobj) then
  begin
    P_XYMovement(AMobj);

    if TTickRoutines.P_ThinkerIsRemoved(@AMobj.thinker) then
      exit; // mobj was removed

    TMobjGameRules.AfterXYMovement(AMobj);
  end
  else
    TMobjGameRules.StandsStill(AMobj);

  if not TMobjGameRules.ZPhase(AMobj) then
    exit; // mobj was removed

  // cycle through states,
  // calling action functions at transitions
  if AMobj.tics <> -1 then
  begin
    dec(AMobj.tics);

    TMobjGameRules.BeforeStateCycle(AMobj);

    // you can cycle through multiple states in a tic
    if TMobjGameRules.CyclesStatesWhileNoTics then
    begin
      while AMobj.tics = 0 do
        if not P_SetMobjState(AMobj, AMobj.state.nextstate) then
          exit; // freed itself
    end
    else if AMobj.tics = 0 then
      if not P_SetMobjState(AMobj, AMobj.state.nextstate) then
        exit; // freed itself
  end
  else if TMobjGameRules.MonstersRespawn then
  begin
    // check for nightmare respawn
    if AMobj.flags and MF_COUNTKILL = 0 then
      exit;

    if not TGameSession.RespawnMonsters then
      exit;

    AMobj.movecount := AMobj.movecount + 1;

    if AMobj.movecount < TMobjGameRules.RespawnTime then
      exit;

    if TTickState.LevelTime and 31 <> 0 then
      exit;

    if TEngineRandomRoutines.P_Random > 4 then
      exit;

    if TMobjGameRules.NeverRespawns(AMobj) then
      exit;

    TMobjGameRules.NightmareRespawn(AMobj);
  end;
end;

//==============================================================================
//
// P_SpawnMobj
//
//==============================================================================
class function TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ: fixed_t; AType: integer; const AMthing: Pmapthing_t = nil): Pmobj_t;
var
  LMobj: Pmobj_t;
  LSt: Pstate_t;
  LInfo: Pmobjinfo_t;
  LSpace: fixed_t;
  LSec: Psector_t;
  LMsec: Psector_t;  // JVAL: 3d floors
  LLowfloorheight, LHifloorheight: fixed_t; // JVAL: 3d floors
  LOnmidfloor: Boolean;
  LSpawnfloorheight, LSpawnceilingheight: fixed_t;  // JVAL: Slopes
begin
  LMobj := TZoneRoutines.Z_Malloc(SizeOf(mobj_t), PU_LEVEL, nil);

  TDelphiRoutines.ZeroMemory(LMobj, SizeOf(mobj_t));

  LMobj.key := TMobjList.P_GenGlobalMobjKey;

  LInfo := @TInfoRoutines.mobjinfo[AType];
  LMobj._type := AType;
  LMobj.info := LInfo;
  LMobj.x := AX;
  LMobj.y := AY;
  LMobj.radius := LInfo.radius;
  LMobj.height := LInfo.height;
  LMobj.flags := LInfo.flags;
  LMobj.flags_ex := LInfo.flags_ex;
  // The flags of the game, the "just appeared" flag, the fields only some games have
  TMobjGameRules.InitGameFields(LMobj, LInfo);
  LMobj.flags3_ex := LInfo.flags3_ex;
  LMobj.flags5_ex := LInfo.flags5_ex;
  LMobj.flags6_ex := LInfo.flags6_ex;
  LMobj.scale := LInfo.scale;
  LMobj.gravity := LInfo.gravity;
  LMobj.pushfactor := LInfo.pushfactor;
  LMobj.friction := LInfo.friction;
  LMobj.renderstyle := LInfo.renderstyle;
  LMobj.alpha := LInfo.alpha;
  TMobjGameRules.InitBob(LMobj);
  LMobj.health := LInfo.spawnhealth;
  LMobj.mass := LInfo.mass;
  LMobj.WeaveIndexXY := LInfo.WeaveIndexXY;
  LMobj.WeaveIndexZ := LInfo.WeaveIndexZ;
  LMobj.painchance := LInfo.painchance;
  LMobj.spriteDX := LInfo.spriteDX;
  LMobj.spriteDY := LInfo.spriteDY;
  // mbf21+
  LMobj.infighting_group := LInfo.infighting_group;
  LMobj.projectile_group := LInfo.projectile_group;
  LMobj.splash_group := LInfo.splash_group;
  LMobj.bloodcolor := LInfo.bloodcolor;
  LMobj.translationname := LInfo.translationname;
  TRendererTranslations.R_InitMobjTranslation(LMobj);

  if TMobjGameRules.HasReactionTime then
    LMobj.reactiontime := LInfo.reactiontime;

  LMobj.lastlook := TEngineRandomRoutines.P_Random mod MAXPLAYERS;
  // do not set the state with P_SetMobjState,
  // because action routines can not be called yet

  // Set the state, but do not use P_SetMobjState, because action
  // routines can't be called yet.  If the spawnstate has an action
  // routine, it will not be called.
  LSt := @TInfoRoutines.states[LInfo.spawnstate];

  LMobj.state := LSt;
  LMobj.tics := TCommonStateParamActions.P_TicsFromState(LSt);
  LMobj.sprite := LSt.sprite;
  LMobj.frame := LSt.frame;
  TMobjGameRules.InitStateMemory(LMobj, LSt);

  // set subsector and/or block links
  TMapUtilRoutines.P_SetThingPosition(LMobj);

  LSec := Psubsector_t(LMobj.subsector).sector;

  // JVAL: Slopes
  LSpawnfloorheight := TSlopeRoutines.P_FloorHeight(LSec, AX, AY);
  LSpawnceilingheight := TSlopeRoutines.P_CeilingHeight(LSec, AX, AY);
  LMobj.floorz := LSpawnfloorheight;  // JVAL: Slopes
  LMobj.ceilingz := LSpawnceilingheight;  // JVAL: Slopes
  LOnmidfloor := false;

// JVAL: 3d floors
  if LSec.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[LSec.midsec];
    if Assigned(AMthing) then
      if AMthing.options and MTF_ONMIDSECTOR <> 0 then
        LOnmidfloor := true;
    if LOnmidfloor then
      LMobj.floorz := LMsec.ceilingheight
    else if not LOnmidfloor and (AZ = ONCEILINGZ) then
      LMobj.ceilingz := LMsec.floorheight
    else if AZ = TMobjGameRules.FloatSpawnZ then
    begin
      LLowfloorheight := LMsec.floorheight - LSpawnfloorheight;  // JVAL: Slopes
      LHifloorheight := LSpawnceilingheight - LMsec.ceilingheight; // JVAL: Slopes
      if LLowfloorheight < LMobj.info.height then
        LMobj.floorz := LMsec.ceilingheight
      else if LHifloorheight < LMobj.info.height then
        LMobj.ceilingz := LMsec.floorheight
      else if not Assigned(AMthing) then
      begin
        if TEngineRandomRoutines.N_Random < Round(LLowfloorheight / (LLowfloorheight + LHifloorheight) * 255) then
          LMobj.ceilingz := LMsec.floorheight
        else
          LMobj.floorz := LMsec.ceilingheight;
      end;
    end
    else
    begin
      if AZ > LMsec.floorheight then
        LMobj.floorz := LMsec.ceilingheight
      else
        LMobj.ceilingz := LMsec.floorheight;
    end;
  end
  else
    LMsec := nil;

  if AZ = ONFLOORZ then
  begin
    LMobj.z := LMobj.floorz;
    TMobjGameRules.SpawnedOnFloor(LMobj);
  end
  else if AZ = ONCEILINGZ then
    LMobj.z := LMobj.ceilingz - LMobj.info.height
  else if AZ = TMobjGameRules.FloatSpawnZ then
  begin
    LSpace := LMobj.ceilingz - LMobj.info.height - LMobj.floorz;
    if LSpace > 48 * FRACUNIT then
    begin
      LSpace := LSpace - 40 * FRACUNIT;
      LMobj.z := TMobjGameRules.RandomFloatHeight(LSpace) + LMobj.floorz + 40 * FRACUNIT;
    end
    else
      LMobj.z := LMobj.floorz
  end
  else if TMobjGameRules.SpawnZIsHeight(LMobj) then
    LMobj.z := LMobj.floorz + AZ    // artifact z passed in as height
  else
    LMobj.z := AZ;

  if (Assigned(LMsec)) or (LSec.renderflags and SRF_SLOPED <> 0) then  // JVAL: Slopes
  begin
    if LMobj.z > LMobj.ceilingz - LMobj.info.height then
      LMobj.z := LMobj.ceilingz - LMobj.info.height;
    if LMobj.z < LMobj.floorz then
      LMobj.z := LMobj.floorz;

    TMobjGameRules.FootClipOnMidOrSlope(LMobj);
  end
  else
    TMobjGameRules.FootClipOnFloor(LMobj, LSec);

  LMobj.momz := LMobj.info.vspeed;

  LMobj.thinker._function.acp1 := @P_MobjThinker;

  TTickRoutines.P_AddThinker(@LMobj.thinker);

  LMobj.prevx := LMobj.x;
  LMobj.prevy := LMobj.y;
  LMobj.prevz := LMobj.z;
  LMobj.nextx := LMobj.x;
  LMobj.nexty := LMobj.y;
  LMobj.nextz := LMobj.z;
  LMobj.prevangle := LMobj.angle;
  LMobj.nextangle := LMobj.angle;
  LMobj.intrplcnt := 0;

  result := LMobj;
end;

//==============================================================================
//
// P_RemoveMobj
//
//==============================================================================
class procedure TMobjBaseRoutines.P_RemoveMobj(AMobj: Pmobj_t);
begin
  TMobjGameRules.BeforeRemove(AMobj);

  // unlink from sector and block lists
  TMapUtilRoutines.P_UnsetThingPosition(AMobj);

  // Delete all nodes on the current sector_list               phares 3/16/98

  TMobjGameRules.ReleaseSectorList;

  if AMobj.flags4_ex and MF4_EX_ALWAYSFINISHSOUND <> 0 then
    TSoundRoutines.S_UnlinkSound(AMobj)
  else if AMobj.flags4_ex and MF4_EX_NEVERFINISHSOUND <> 0 then
    TSoundRoutines.S_StopSound(AMobj)
  // From Woof: [FG] removed map objects may finish their sounds
  else if TSoundRoutines.full_sounds then
    TSoundRoutines.S_UnlinkSound(AMobj)
  else
    // stop any playing sound
    TSoundRoutines.S_StopSound(AMobj);

  TMobjParamRoutines.P_RemoveMobjCustomParams(AMobj.customparams);

  // free block
  TTickRoutines.P_RemoveThinker(Pthinker_t(AMobj));
end;

//==============================================================================
//
// P_RespawnSpecials
//
//==============================================================================
class procedure TMobjBaseRoutines.P_RespawnSpecials;
var
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LSs: Psector_t;
  LMo: Pmobj_t;
  LMthing: Pmapthing_t;
  LI: integer;
  LQueue: TRespawnQueue<mapthing_t>;
begin
  // only respawn items in deathmatch
  if TGameSession.DeathMatch <> 2 then
    exit; //

  LQueue := TTickRoutines.P_World.ItemRespawn;

  // nothing left to respawn?
  if LQueue.IsEmpty then
    exit;

  // wait at least 30 seconds
  if TMobjGameRules.ItemRespawnWaits(LQueue.OldestTime) then
    exit;

  LMthing := Pmapthing_t(LQueue.Oldest);

  LX := LMthing.x * FRACUNIT;
  LY := LMthing.y * FRACUNIT;

  // spawn a teleport fog at the new spot
  LSs := TMapGameRules.PointInSector(LX, LY);
  TMobjGameRules.SpawnItemFog(LX, LY, LSs.floorheight, LMthing);

  // find which type to spawn
  LI := 0;
  while LI < TInfoRoutines.nummobjtypes do
  begin
    if LMthing._type = TInfoRoutines.mobjinfo[LI].doomednum then
      break;
    inc(LI);
  end;

  // spawn it
  LZ := TMobjGameRules.SpawnHeightOfType(LI);

  LMo := P_SpawnMobj(LX, LY, LZ, LI, LMthing);
  LMo.spawnpoint := LMthing^;
  if LMo.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
    LMo.angle := ANG1 * LMthing.angle
  else
    LMo.angle := ANG45 * (LMthing.angle div 45);

  // pull it from the que
  LQueue.DropOldest;
end;

//==============================================================================
//
// P_SpawnPlayer
//
//==============================================================================
class function TMobjBaseRoutines.P_SpawnPlayer(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t;
begin
  result := TMobjGameRules.SpawnPlayer(AMthing, AUthing);
end;

//==============================================================================
//
// P_SpawnMapThing
//
//==============================================================================
class function TMobjBaseRoutines.P_SpawnMapThing(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t;
begin
  result := TMobjGameRules.SpawnMapThing(AMthing, AUthing);
end;

//
// GAME SPAWN FUNCTIONS
//

//==============================================================================
//
// P_SpawnPuff
//
//==============================================================================
class procedure TMobjBaseRoutines.P_SpawnPuff(AX, AY, AZ: fixed_t);
begin
  TMobjGameRules.SpawnPuff(AX, AY, AZ);
end;

//==============================================================================
//
// P_CheckMissileSpawn
// Moves the missile forward a bit
//  and possibly explodes it right there.
//
//==============================================================================
class function TMobjBaseRoutines.P_CheckMissileSpawn(ATh: Pmobj_t): boolean;
begin
  TMobjGameRules.RandomizeSpawnTics(ATh);

  // move a little forward so an angle can
  // be computed if it immediately explodes
  if TMobjGameRules.HalvesMissileStepByDivision then
  begin
    ATh.x := ATh.x + ATh.momx div 2;
    ATh.y := ATh.y + ATh.momy div 2;
    ATh.z := ATh.z + ATh.momz div 2;
  end
  else
  begin
    ATh.x := ATh.x + TDelphiRoutines._SHR1(ATh.momx);
    ATh.y := ATh.y + TDelphiRoutines._SHR1(ATh.momy);
    ATh.z := ATh.z + TDelphiRoutines._SHR1(ATh.momz);
  end;

  if not TMapBaseRoutines.P_TryMove(ATh, ATh.x, ATh.y) then
  begin
    P_ExplodeMissile(ATh);
    result := false;
  end
  else
    result := true;
end;

//==============================================================================
//
// P_SpawnMissile
//
//==============================================================================
class function TMobjBaseRoutines.P_SpawnMissile(ASource: Pmobj_t; ADest: Pmobj_t; AType: integer): Pmobj_t;
begin
  result := TMobjGameRules.SpawnMissile(ASource, ADest, AType);
end;

//==============================================================================
//
// P_SpawnMissileXYZ
//
//==============================================================================
class function TMobjBaseRoutines.P_SpawnMissileXYZ(AX, AY, AZ: fixed_t; ASource: Pmobj_t; ADest: Pmobj_t; AType: integer): Pmobj_t;
begin
  result := TMobjGameRules.SpawnMissileXYZ(AX, AY, AZ, ASource, ADest, AType);
end;

//==============================================================================
//
// P_SpawnMissileAngleZSpeed
//
//==============================================================================
class function TMobjBaseRoutines.P_SpawnMissileAngleZSpeed(ASource: Pmobj_t; AZ: fixed_t; AType: integer; AAngle: angle_t;
  AMomz: fixed_t; ASpeed: fixed_t; AOwner: Pmobj_t): Pmobj_t;
var
  LMo: Pmobj_t;
  LFlags_ex: integer;
begin
  TMobjGameRules.SaveRandom;

  LFlags_ex := TInfoRoutines.mobjinfo[Ord(AType)].flags_ex;

  if LFlags_ex and MF_EX_FLOORHUGGER <> 0 then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= TMapGameRules.SlopesVersion then
      AZ := ASource.floorz
    else
      AZ := ONFLOORZ;
  end
  else if LFlags_ex and MF_EX_CEILINGHUGGER <> 0 then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= TMapGameRules.SlopesVersion then
      AZ := ASource.ceilingz
    else
      AZ := ONCEILINGZ;
  end
  else if AZ <> ONFLOORZ then
    AZ := AZ - ASource.floorz;

  LMo := P_SpawnMobj(ASource.x, ASource.y, AZ, AType);

  TMobjGameRules.MissileSeeSound(LMo);

  if Assigned(AOwner) then
    LMo.target := AOwner
  else
    LMo.target := ASource;  // Originator
  LMo.angle := AAngle;
  AAngle := AAngle shr ANGLETOFINESHIFT;
  LMo.momx := TEngineFixedRoutines.FixedMul(ASpeed, TEngineTableRoutines.finecosine[AAngle]);
  LMo.momy := TEngineFixedRoutines.FixedMul(ASpeed, TEngineTableRoutines.finesine[AAngle]);
  LMo.momz := AMomz;
  if P_CheckMissileSpawn(LMo) then
    result := LMo
  else
    result := nil;

  TMobjGameRules.RestoreRandom;
end;

//==============================================================================
//
// P_SpawnPlayerMissile
// Tries to aim at a nearby monster
//
//==============================================================================
class function TMobjBaseRoutines.P_SpawnPlayerMissile(ASource: Pmobj_t; AType: integer): Pmobj_t;
begin
  result := TMobjGameRules.SpawnPlayerMissile(ASource, AType);
end;

//==============================================================================
//
// FUNC P_SeekerMissile
//
// The missile's tracer field must be the target.  Returns true if
// target was tracked, false if not.
//
//==============================================================================
class function TMobjBaseRoutines.P_SeekerMissile(AActor: Pmobj_t; AThresh, ATurnMax: angle_t): boolean;
var
  LDir: integer;
  LDist: integer;
  LDelta: angle_t;
  LAngle: angle_t;
  LTarget: Pmobj_t;
  LSpeed: fixed_t;
begin
  LTarget := TMobjGameRules.SeekerTarget(AActor);
  LSpeed := TMobjGameRules.SeekerSpeed(AActor);
  if (not Assigned(LTarget)) or (TMobjGameRules.SeekerNeedsSpeed and (LSpeed = 0)) then
  begin
    result := false;
    exit;
  end;

  if LTarget.flags and MF_SHOOTABLE = 0 then
  begin // Target died
    AActor.tracer := nil;
    result := false;
    exit;
  end;

  LDir := TCommonMovementActions.P_FaceMobj(AActor, LTarget, LDelta);
  if LDelta > AThresh then
  begin
    LDelta := LDelta shr 1;
    if LDelta > ATurnMax then
      LDelta := ATurnMax;
  end;

  if LDir <> 0 then
  begin // Turn clockwise
    AActor.angle := AActor.angle + LDelta;
  end
  else
  begin // Turn counter clockwise
    AActor.angle := AActor.angle - LDelta;
  end;

  LAngle := AActor.angle shr ANGLETOFINESHIFT;
  AActor.momx := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finecosine[LAngle]);
  AActor.momy := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finesine[LAngle]);
  if (AActor.z + AActor.height < LTarget.z) or
     (LTarget.z + LTarget.height < AActor.z) then
  begin // Need to seek vertically
    LDist := TMapUtilRoutines.P_AproxDistance(LTarget.x - AActor.x, LTarget.y - AActor.y);
    if LSpeed = 0 then
      LDist := 1
    else
    begin
      LDist := LDist div LSpeed;
      if LDist < 1 then
        LDist := 1;
    end;
    AActor.momz := ((LTarget.z + LTarget.height div 2) - (AActor.z + AActor.height div 2)) div LDist;
  end;
  result := true;
end;

//==============================================================================
//
// FUNC P_GetThingFloorType
//
// JVAL: 9 December 2007, Added terrain types
//
//==============================================================================
class function TMobjBaseRoutines.P_GetThingFloorType(AThing: Pmobj_t): integer;
begin
  result := TRendererData.flats[TMobjGameRules.TerrainFloorPic(AThing)].terraintype;
end;

//==============================================================================
//
// FUNC P_HitFloor
//
//==============================================================================
class function TMobjBaseRoutines.P_HitFloor(AThing: Pmobj_t): integer;
begin
  result := TMobjGameRules.HitFloor(AThing);
end;

//==============================================================================
//
// P_CreateTIDList
//
//==============================================================================
class procedure TMobjBaseRoutines.P_CreateTIDList;
begin
  TMobjGameRules.CreateTIDList;
end;

end.

