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
//  Sprite animation.
//  Weapon sprite animation, weapon objects.
//
//  One copy for the four games (issue #185, step 2f-3). What a game does
//  differently (the weapons and the actions of the weapons, what depends on the
//  record of the player) is in the unit
//  DelphiDoom.Engine.World.PspriteRules of the folder of the game (chosen by
//  the project: static calls, no virtual call and no interface in this path).
//  This unit has the code that the games share: the state machine of the
//  weapon sprites (P_SetPsprite) and what moves and lowers them.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_pspr;

{$I Doom32.inc}

interface

uses
// Basic data types.
// Needs fixed point, and BAM angles.
  m_fixed,
  info_h,
  p_pspr_h,
  d_player;

const
//
// Frame flags:
// handles maximum brightness (torches, muzzle flare, light sources)
//
  FF_FULLBRIGHT = $8000; // flag in thing->frame
  FF_FRAMEMASK = $7fff;

//
// Adjust weapon bottom and top
//
  WEAPONTOP = 32 * FRACUNIT;
  WEAPONBOTTOM = WEAPONTOP + 96 * FRACUNIT;

  LOWERSPEED = 6 * FRACUNIT;
  RAISESPEED = 6 * FRACUNIT;

// the most states that P_SetPsprite follows in a row (a state of 0 tics
// chains to the next one) before it takes them for an infinite cycle
  PSPR_CYCLE_LIMIT = 1000000;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TPspriteRoutines = class sealed
  public
    /// <summary>Sets the state of a player sprite, running its actions</summary>
    class procedure P_SetPsprite(APlayer: Pplayer_t; APosition: integer; AStnum: statenum_t); static;
    /// <summary>Action: no extra light</summary>
    class procedure A_Light0(APlayer: Pplayer_t; APsp: Ppspdef_t); static;
    /// <summary>The player lowers the weapon as it dies</summary>
    class procedure P_DropWeapon(APlayer: Pplayer_t); static;
    /// <summary>Action: fires again while the button is held</summary>
    class procedure A_ReFire(APlayer: Pplayer_t; APsp: Ppspdef_t); static;
    /// <summary>Action: lowers the weapon and changes it</summary>
    class procedure A_Lower(APlayer: Pplayer_t; APsp: Ppspdef_t); static;
    /// <summary>Action: raises the weapon</summary>
    class procedure A_Raise(APlayer: Pplayer_t; APsp: Ppspdef_t); static;
    /// <summary>Sets up the player sprites at the start of a level</summary>
    class procedure P_SetupPsprites(APlayer: Pplayer_t); static;
    /// <summary>Moves the player sprites; called every tic</summary>
    class procedure P_MovePsprites(APlayer: Pplayer_t); static;
  end;

implementation

uses
  d_delphi,
  d_event,
  doomdef,
  i_system,
  info,
  p_common,
  DelphiDoom.Engine.World.PspriteRules;

//==============================================================================
//
// P_SetPsprite
//
//==============================================================================
class procedure TPspriteRoutines.P_SetPsprite(APlayer: Pplayer_t; APosition: integer; AStnum: statenum_t);
var
  LPsp: Ppspdef_t;
  LState: Pstate_t;
  LCycle_counter: integer;
begin
  LCycle_counter := 0;
  LPsp := @APlayer.psprites[APosition];
  repeat
    if Ord(AStnum) = 0 then
    begin
      // object removed itself
      LPsp.state := nil;
      break;
    end;

    LState := @TInfoRoutines.states[Ord(AStnum)];
    LPsp.state := LState;
    LPsp.tics := TCommonStateParamActions.P_TicsFromState(LState); // could be 0

    // coordinate set
    if LState.misc1 <> 0 then
      LPsp.sx := LState.misc1 * FRACUNIT;

    if LState.misc2 <> 0 then
      LPsp.sy := LState.misc2 * FRACUNIT;

    // Call action routine.
    // Modified handling.
    if Assigned(LState.action.acp2) then
    begin
      if Assigned(LState.params) then
        LState.params.actor := APlayer.mo;
      LState.action.acp2(APlayer, LPsp);
      if not Assigned(LPsp.state) then
        break;
    end;

    AStnum := LPsp.state.nextstate;

    inc(LCycle_counter);
    if LCycle_counter > PSPR_CYCLE_LIMIT then
      I_Error('P_SetPsprite(): Infinite state cycle detected in player sprites (readyweapon=%d, pendinfweapon=%d)!',
        [Ord(APlayer.readyweapon), Ord(APlayer.pendingweapon)]);
  until LPsp.tics <> 0;
  // an initial state of 0 could cycle through
end;

//==============================================================================
//
// A_Light0
//
//==============================================================================
class procedure TPspriteRoutines.A_Light0(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  APlayer.extralight := 0;
end;

//==============================================================================
//
// P_DropWeapon
// The player died, so put the weapon away.
//
//==============================================================================
class procedure TPspriteRoutines.P_DropWeapon(APlayer: Pplayer_t);
begin
  P_SetPsprite(APlayer, Ord(ps_weapon), TPspriteGameRules.DropWeaponState(APlayer));
end;

//==============================================================================
//
// A_ReFire
// The player can re fire the weapon without lowering it entirely.
//
//==============================================================================
class procedure TPspriteRoutines.A_ReFire(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  // check for fire
  //  (if a weaponchange is pending, let it go through instead)
  if (APlayer.cmd.buttons and BT_ATTACK <> 0) and
     (APlayer.pendingweapon = wp_nochange) and
     (APlayer.health > 0) then
  begin
    APlayer.refire := APlayer.refire + 1;
    TWeaponBaseActions.P_FireWeapon(APlayer);
  end
  else
  begin
    APlayer.refire := 0;
    TPspriteGameRules.CheckSupplies(APlayer);
  end;
end;

//==============================================================================
//
// A_Lower
// Lowers current weapon, and changes weapon at bottom.
//
//==============================================================================
class procedure TPspriteRoutines.A_Lower(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if TPspriteGameRules.StaysLowered(APlayer) then
    APsp.sy := WEAPONBOTTOM
  else
    APsp.sy := APsp.sy + LOWERSPEED;

  // Is already down.
  if APsp.sy < WEAPONBOTTOM then
    exit;

  // Player is dead.
  if APlayer.playerstate = PST_DEAD then
  begin
    APsp.sy := WEAPONBOTTOM;
    // don't bring weapon back up
    exit;
  end;

  // The old weapon has been lowered off the screen,
  // so change the weapon and start raising it
  if APlayer.health = 0 then
  begin
    // Player is dead, so keep the weapon off screen.
    P_SetPsprite(APlayer, Ord(ps_weapon), S_NULL);
    exit;
  end;

  TPspriteGameRules.AfterLowered(APlayer);

  APlayer.readyweapon := APlayer.pendingweapon;

  TWeaponBaseActions.P_BringUpWeapon(APlayer);
end;

//==============================================================================
//
// A_Raise
//
//==============================================================================
class procedure TPspriteRoutines.A_Raise(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  APsp.sy := APsp.sy - RAISESPEED;

  if APsp.sy > WEAPONTOP then // Not raised all the way yet
    exit;

  APsp.sy := WEAPONTOP;

  // The weapon has been raised all the way,
  //  so change to the ready state.
  P_SetPsprite(APlayer, Ord(ps_weapon), TPspriteGameRules.RaisedState(APlayer));
end;
//==============================================================================
//
// P_SetupPsprites
// Called at start of level for each player.
//
//==============================================================================
class procedure TPspriteRoutines.P_SetupPsprites(APlayer: Pplayer_t);
var
  LI: integer;
begin
  // remove all psprites
  for LI := 0 to Ord(NUMPSPRITES) - 1 do
    APlayer.psprites[LI].state := nil;

  // spawn the gun
  APlayer.pendingweapon := APlayer.readyweapon;
  TWeaponBaseActions.P_BringUpWeapon(APlayer);
end;

//==============================================================================
//
// P_MovePsprites
// Called every tic by player thinking routine.
//
//==============================================================================
class procedure TPspriteRoutines.P_MovePsprites(APlayer: Pplayer_t);
var
  LI: integer;
  LPsp: Ppspdef_t;
  LState: Pstate_t;
begin
  for LI := 0 to Ord(NUMPSPRITES) - 1 do
  begin
    LPsp := @APlayer.psprites[LI];
    // a null state means not active
    LState := LPsp.state;
    if Assigned(LState) then
    begin
      // drop tic count and possibly change state
      // a -1 tic count never changes
      if LPsp.tics <> -1 then
      begin
        LPsp.tics := LPsp.tics - 1;
        if LPsp.tics = 0 then
          P_SetPsprite(APlayer, LI, LPsp.state.nextstate);
      end;
    end;
  end;

  APlayer.psprites[Ord(ps_flash)].sx := APlayer.psprites[Ord(ps_weapon)].sx;
  APlayer.psprites[Ord(ps_flash)].sy := APlayer.psprites[Ord(ps_weapon)].sy;

  TPspriteGameRules.AfterMovePsprites(APlayer);
end;

end.
