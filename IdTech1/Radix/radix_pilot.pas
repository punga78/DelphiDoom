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
//  Radix: the flight of the craft (the part of P_MovePlayer and G_PlayerReborn
//  that Rad-X changed). The player code of Doom is not touched: a thinker of the
//  level runs after it at every tic and
//   - makes the player of Doom a craft when a body is born (weapons, armour,
//     energy; the thrust in the air is the "low gravity" flight that the engine
//     already has);
//   - applies the drag and the climb/dive of the pitch (TRadixFlightModel).
//
//------------------------------------------------------------------------------

unit radix_pilot;

{$I Doom32.inc}

interface

uses
  d_player,
  d_think,
  p_mobj_h,
  radix_playerstate;

type
  radixpilot_t = record  // stile-ok: S05, S06 historic record beside the class of the routines
    thinker: thinker_t;
  end;
  Pradixpilot_t = ^radixpilot_t;

  // the body a craft had at the end of the tic before
  pilotlastmove_t = record  // stile-ok: S05, S06 historic record beside the class of the routines
    mo: Pmobj_t;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic records of the unit
  TRadixPilotRoutines = class sealed
  public
    class var
      // For how many tics each craft was stopped by a wall in this level (wallhits of the player_t of
      // Rad-X): the debriefing takes them from the "proficient flying" mark
      radixwallhits: array[0..3] of integer;
  strict private
    class procedure RX_PilotStartup(const APnum: integer; const AP: Pplayer_t); static;
    class procedure RX_PlayerBecomesCraft(const AP: Pplayer_t); static;
    class procedure RX_PilotFly(const AP: Pplayer_t; const ARp: Pradixplayer_t); static;
    class procedure RX_PilotControls(const AP: Pplayer_t; const ARp: Pradixplayer_t); static;
    class procedure RX_PilotFindsSecret(const AP: Pplayer_t); static;
    class procedure T_RadixPilot(APilot: Pradixpilot_t); static;

  public
    /// <summary>
    ///   Adds the thinker of the crafts to the level that has just been loaded, or to
    ///   the one of a saved game that the engine has just read; nothing when the level
    ///   already has it
    /// </summary>
    class procedure RX_SpawnPilotThinker; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  d_ticcmd,
  d_englsh,
  g_game,
  m_argv,
  m_fixed,
  tables,
  p_genlin,
  p_map,
  p_tick,
  r_defs,
  r_main,
  z_zone,
  radix_pickups,
  radix_weapons,
  radix_controls,
  radix_pilotsound,
  radix_physics,
  radix_statelog,
  DelphiDoom.Radix.Control.Rules,
  DelphiDoom.Radix.Flight.Model,
  DelphiDoom.Radix.Messages;

const
  STARTUPMESSAGETICS = 2;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TRadixPilotData = class sealed
  public
    class var
      pilotlastmoves: array[0..MAXPLAYERS - 1] of pilotlastmove_t;
  end;

//==============================================================================
//
// RX_PilotStartup
// The hits of a craft against the walls are counted where the engine blocks the move
// (TPhysicsExtension.PlayerHitWall); here only the message of a craft at the start of a level
// (P_SpawnPlayer of Rad-X)
//
//==============================================================================
class procedure TRadixPilotRoutines.RX_PilotStartup(const APnum: integer; const AP: Pplayer_t);
var
  LLast: ^pilotlastmove_t;
begin
  LLast := @TRadixPilotData.pilotlastmoves[APnum];
  // a saved game that is loaded has a new body too, later in the level
  if (LLast.mo <> AP.mo) and (TTickState.LevelTime <= STARTUPMESSAGETICS) then
    AP._message := ShortString(TRadixMessages.StartUp(TGameSession.GameEpisode, TGameSession.GameMap));
  LLast.mo := AP.mo;
end;

//==============================================================================
//
// RX_PlayerBecomesCraft
// What G_PlayerReborn of Rad-X gave to a new pilot
//
//==============================================================================
class procedure TRadixPilotRoutines.RX_PlayerBecomesCraft(const AP: Pplayer_t);
var
  LIndex: integer;
begin
  TRadixPlayerStateRoutines.RX_ResetPlayerState(AP);
  AP.armorpoints := TRadixPlayerStateRoutines.PLAYERSPAWNARMOR;
  AP.armortype := AP.armorpoints div 100;
  // the neutron cannons are the first weapon (the slot of the fist of Doom) and need no ammo
  for LIndex := 0 to Ord(NUMWEAPONS) - 1 do
    AP.weaponowned[LIndex] := 0;
  AP.weaponowned[Ord(rwp_neutroncannons)] := 1;
  AP.readyweapon := weapontype_t(Ord(rwp_neutroncannons));
  AP.pendingweapon := weapontype_t(Ord(rwp_neutroncannons));
  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    AP.ammo[LIndex] := 0;
  // for the tests at runtime: at the skills of a script no plasma bomb of E1M1 can be reached
  LIndex := TArgvRoutines.M_CheckParm('-radixbombs');
  if (LIndex > 0) and (LIndex < TArgvRoutines.myargc - 1) then
    TRadixPlayerStateRoutines.RX_PlayerState(AP).plasmabombs := TDelphiRoutines.atoi(TArgvRoutines.myargv[LIndex + 1]);
end;

//==============================================================================
//
// RX_PilotFly
//
//==============================================================================
class procedure TRadixPilotRoutines.RX_PilotFly(const AP: Pplayer_t; const ARp: Pradixplayer_t);
var
  LPmo: Pmobj_t;
  LHas_mj: boolean;
  LAn: angle_t;
  LXyspeed: fixed_t;
  LNewthrust: fixed_t;
begin
  LPmo := AP.mo;

  // the engine thrusts a player in the air only in its "low gravity" flight
  AP.cheats := AP.cheats or CF_LOWGRAVITY;
  LPmo.flags := LPmo.flags or MF_NOGRAVITY;

  // what hits a craft is scaled by the skill and by a random factor in TInterGameRules.DamageMobj
  // (the hook ScalesPlayerDamage of DelphiDoom.Engine.World.PhysicsExtension), as in P_DamageMobj
  // of Rad-X: the approximation that stood here (MF_EX_FIRERESIST, half the damage) is gone

  LHas_mj := ARp.radixpowers[Ord(rpu_maneuverjets)] > 0;
  LPmo.momx := TRadixFlightModel.Drag(LPmo.momx, LHas_mj);
  LPmo.momy := TRadixFlightModel.Drag(LPmo.momy, LHas_mj);

  LNewthrust := 0;
  if AP.lookdir16 <> 0 then
  begin
    LAn := (TRendererMain.R_PointToAngle2(0, 0, LPmo.momx, LPmo.momy) - LPmo.angle) shr FRACBITS;
    LXyspeed := TEngineFixedRoutines.FixedMul(TEngineFixedRoutines.FixedSqrt(TEngineFixedRoutines.FixedMul(LPmo.momx, LPmo.momx) + TEngineFixedRoutines.FixedMul(LPmo.momy, LPmo.momy)), TEngineTableRoutines.fixedcosine[LAn]);
    LNewthrust := TRadixFlightModel.PitchThrust(LXyspeed, AP.lookdir16);
  end;
  LPmo.momz := TRadixFlightModel.VerticalMomentum(LPmo.momz, ARp.thrustmomz, LNewthrust);
  ARp.thrustmomz := LNewthrust;

  // the keys "fly up" and "fly down" of Rad-X are the jump and the crouch keys of the engine: its
  // ticcmd has no field for them (the jump of Doom pushes up only when the key goes down)
  if AP.cmd.jump_crouch and CMD_JUMP_MASK <> 0 then
    LPmo.momz := TRadixFlightModel.FLY_KEY_SPEED
  else if AP.cmd.jump_crouch and CMD_CROUCH_MASK <> 0 then
    LPmo.momz := -TRadixFlightModel.FLY_KEY_SPEED;
end;

//==============================================================================
//
// RX_PilotControls
// The afterburner and the plasma bomb (the bits of the ticcmd of radix_controls).
// Rad-X made the ticcmd of the afterburner larger (70 instead of 50) and its
// P_MovePlayer had no top speed; P_MovePlayer of Doom stops a flying player at
// 18 units a tic, so a larger thrust would change nothing: the craft slides
// 2/5 farther along its momentum instead (the same ratio, 70 / 50).
// The energy is asked again here: a ticcmd of a script (-autoscript) has not
// passed through RX_TiccmdKeys
//
//==============================================================================
class procedure TRadixPilotRoutines.RX_PilotControls(const AP: Pplayer_t; const ARp: Pradixplayer_t);
var
  LPmo: Pmobj_t;
begin
  LPmo := AP.mo;

  ARp.afterburner := TRadixControlRules.AfterburnerOn(AP.cmd.jump_crouch and RXCMD_AFTERBURNER <> 0,
    ARp.energy, AP.cmd.forwardmove, AP.cmd.sidemove);
  if ARp.afterburner then
  begin
    TRadixControlRules.DrainAfterburner(TTickState.LevelTime, ARp.energy_reserve, ARp.energy);
    // a wall in the way: no slide, the move of the engine has already found it
    TMapBaseRoutines.P_TryMove(LPmo,
      LPmo.x + TRadixControlRules.AfterburnerSlide(LPmo.momx),
      LPmo.y + TRadixControlRules.AfterburnerSlide(LPmo.momy));
  end;

  if TRadixControlRules.PlasmaBombAsked(AP.cmd.jump_crouch and RXCMD_PLASMABOMB <> 0, ARp.plasmabombdown) then
    TRadixWeaponsRoutines.RX_FirePlasmaBomb(AP);
end;

//==============================================================================
//
// RX_PilotFindsSecret
// JVAL: 20200409 - Secret sector handling does not require to be on ground.
// P_PlayerInSpecialSector of Doom looks at the sector only when the player
// stands on its floor, and a craft never does: the secret sectors of Radix
// (RA_SecretSprite marks them with the generalized type) are counted here
//
//==============================================================================
class procedure TRadixPilotRoutines.RX_PilotFindsSecret(const AP: Pplayer_t);
var
  LSec: Psector_t;
begin
  LSec := Psubsector_t(AP.mo.subsector).sector;
  if LSec.special and SECRET_MASK = 0 then
    exit;
  inc(AP.secretcount);
  AP._message := ShortString(TDoomTexts.MSGSECRETSECTOR);
  LSec.special := LSec.special and not SECRET_MASK;
  if LSec.special < 32 then // if all extended bits clear,
    LSec.special := 0;      // sector is not special anymore
end;

//==============================================================================
//
// T_RadixPilot
//
//==============================================================================
class procedure TRadixPilotRoutines.T_RadixPilot(APilot: Pradixpilot_t);
var
  LIndex: integer;
  LP: Pplayer_t;
begin
  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
    begin
      LP := @TGameSession.Players[LIndex];
      if not Assigned(LP.mo) then
        continue;
      // G_PlayerReborn clears the whole player and a level that ends does not: the flag of the
      // backpack of Doom (Radix has no backpack) tells a pilot that is already a craft, and it
      // goes into the savegames with the player
      if not LP.backpack then
      begin
        LP.backpack := true;
        RX_PlayerBecomesCraft(LP);
      end;
      if LP.playerstate = PST_LIVE then
      begin
        RX_PilotStartup(LIndex, LP);
        TRadixPhysicsRoutines.RX_PilotImpacts(LIndex, LP);
        RX_PilotFly(LP, TRadixPlayerStateRoutines.RX_PlayerState(LP));
        RX_PilotControls(LP, TRadixPlayerStateRoutines.RX_PlayerState(LP));
        RX_PilotFindsSecret(LP);
        TRadixPickupsRoutines.RX_PilotInventoryTick(LP);
        TRadixWeaponsRoutines.RX_PilotWeaponsTick(LP);
        TRadixPilotSoundRoutines.RX_PilotEngineSound(LIndex, LP, TRadixPlayerStateRoutines.RX_PlayerState(LP));
        TRadixPilotSoundRoutines.RX_PilotSiren(LIndex, LP, TRadixPlayerStateRoutines.RX_PlayerState(LP));
      end;
    end;
  TRadixStateLogRoutines.RX_StateLogTick;
end;

//==============================================================================
//
// RX_SpawnPilotThinker
//
//==============================================================================
class procedure TRadixPilotRoutines.RX_SpawnPilotThinker;
var
  LPilot: Pradixpilot_t;
  LThink: Pthinker_t;
begin
  // one for a level: a saved game that is loaded asks again (the engine frees the thinkers it
  // does not know when it loads its own)
  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @T_RadixPilot then
      exit;
    LThink := LThink.next;
  end;

  // a level that starts (a saved game puts its count back after this)
  TDelphiRoutines.ZeroMemory(@TRadixPilotRoutines.radixwallhits, SizeOf(TRadixPilotRoutines.radixwallhits));
  TDelphiRoutines.ZeroMemory(@TRadixPilotData.pilotlastmoves, SizeOf(TRadixPilotData.pilotlastmoves));
  TRadixPilotSoundRoutines.RX_PilotSoundsReset;
  TRadixPhysicsRoutines.RX_PhysicsReset;

  LPilot := TZoneRoutines.Z_Malloc(SizeOf(radixpilot_t), PU_LEVSPEC, nil);
  TTickRoutines.P_AddThinker(@LPilot.thinker);
  LPilot.thinker._function.acp1 := @T_RadixPilot;
end;

end.
