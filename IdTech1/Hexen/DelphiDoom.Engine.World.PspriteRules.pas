{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Hexen for the weapon sprites (p_pspr)     }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}

unit DelphiDoom.Engine.World.PspriteRules;

interface

uses
  doomdef,
// Basic data types.
// Needs fixed point, and BAM angles.
  m_fixed,
  tables,
  info_h,
  p_pspr_h,
  p_mobj_h,
  d_player;

//-----------------------------------------------------------------------------
//
// DESCRIPTION:
//  Sprite animation.
//  Weapon sprite animation, weapon objects.
//  Action functions for weapons.
//
//-----------------------------------------------------------------------------

const
//
// Frame flags:
// handles maximum brightness (torches, muzzle flare, light sources)
//
  FF_FULLBRIGHT = $8000; // flag in thing.frame
  FF_FRAMEMASK = $7fff;

type
  /// <summary>
  ///   What Hexen does in the weapon sprite code of p_pspr (issue #185, step 2f-3). The routines that
  ///   are the same in the games are in IdTech1\Base\p_pspr.pas; the weapons and what depends on the record of the player stay here
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TPspriteGameRules = class sealed
  public
    const
      // Typed constant the game writes (DeHackEd): the same data as the old variable (issue #277)
      WeaponManaUse: array[0..Ord(NUMCLASSES) - 1, 0..Ord(NUMWEAPONS) - 1] of integer = (
        (0, 2, 3, 14),
        (0, 1, 4, 18),
        (0, 3, 5, 15),
        (0, 0, 0, 0 )
      );

    /// <summary>What comes after the weapon sprites moved (Strife: the targeter)</summary>
    class procedure AfterMovePsprites(const player: Pplayer_t); static;
    /// <summary>The state the weapon of the player goes down to (P_DropWeapon)</summary>
    class function DropWeaponState(const player: Pplayer_t): statenum_t; static;
    /// <summary>The state the weapon goes to when it is raised all the way (A_Raise)</summary>
    class function RaisedState(const player: Pplayer_t): statenum_t; static;
    /// <summary>The weapon goes down at once, not by steps (the player is a chicken or a pig)</summary>
    class function StaysLowered(const player: Pplayer_t): boolean; static;
    /// <summary>What A_Lower does when the weapon is down and before the new one comes up (Doom: the choice of the weapon of mbf21)</summary>
    class procedure AfterLowered(const player: Pplayer_t); static;
    /// <summary>What A_ReFire does when the player does not fire again: the check of the ammo, or of the mana</summary>
    class procedure CheckSupplies(const player: Pplayer_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  THexenWeaponActions = class sealed
  public
    //==============================================================================
    //
    // P_SetPspriteNF
    //
    //==============================================================================
    /// <summary>
    ///   Sets the weapon sprite state of the player without running its action function, following zero-tic states
    ///   until one has tics
    /// </summary>
    class procedure P_SetPspriteNF(player: Pplayer_t; position: integer; stnum: statenum_t); static;

    //==============================================================================
    //
    // P_CheckMana
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the player has enough mana of the type(s) needed by the ready weapon, otherwise switches to a
    ///   weapon that can be fired
    /// </summary>
    class function P_CheckMana(player: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_ActivateMorphWeapon
    //
    //==============================================================================
    /// <summary>Gives the morphed player the snout as only weapon and puts it in the ready state</summary>
    class procedure P_ActivateMorphWeapon(player: Pplayer_t); static;

    //==============================================================================
    //
    // P_PostMorphWeapon
    //
    //==============================================================================
    /// <summary>Restores the weapon the player had before morphing and starts raising it</summary>
    class procedure P_PostMorphWeapon(player: Pplayer_t; weapon: weapontype_t); static;

    //==============================================================================
    //
    // A_WeaponReady
    //
    //==============================================================================
    /// <summary>
    ///   Ready weapon frame: returns the player body to its normal state, handles weapon change, fire button and weapon
    ///   bobbing
    /// </summary>
    class procedure A_WeaponReady(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_AdjustPlayerAngle
    //
    //==============================================================================
    /// <summary>
    ///   Turns the player toward the auto-aim line target by at most MAX_ANGLE_ADJUST, used by the melee weapons
    /// </summary>
    class procedure P_AdjustPlayerAngle(pmo: Pmobj_t); static;

    //==============================================================================
    //
    // A_SnoutAttack
    //
    //==============================================================================
    /// <summary>
    ///   Pig snout attack of the morphed player: 3 to 6 melee damage with the snout puff and the pig attack sound
    /// </summary>
    class procedure A_SnoutAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FHammerAttack
    //
    //==============================================================================
    /// <summary>
    ///   Fighter Hammer of Retribution melee: hits in a fan, and throws no hammer if the target gets hit or mana is
    ///   short
    /// </summary>
    class procedure A_FHammerAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FHammerThrow
    //
    //==============================================================================
    /// <summary>Throws the Fighter hammer missile when the melee swing did not hit, spending the second mana</summary>
    class procedure A_FHammerThrow(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FSwordAttack
    //
    //==============================================================================
    /// <summary>
    ///   Fighter Quietus sword: spends both manas and fires a fan of five sword missiles at different heights and
    ///   angles
    /// </summary>
    class procedure A_FSwordAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FSwordAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Monster version of the Quietus attack: fires five sword missiles in a fan and plays the fire sound
    /// </summary>
    class procedure A_FSwordAttack2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FSwordFlames
    //
    //==============================================================================
    /// <summary>Spawns random flames around the Quietus sword missile</summary>
    class procedure A_FSwordFlames(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MWandAttack
    //
    //==============================================================================
    /// <summary>
    ///   Mage Sapphire Wand: fires a MWAND missile that moves in small steps and plays the wand fire sound
    /// </summary>
    class procedure A_MWandAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_LightningReady
    //
    //==============================================================================
    /// <summary>Ready frame of the Arc of Death with an occasional lightning crackle sound</summary>
    class procedure A_LightningReady(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_LightningClip
    //
    //==============================================================================
    /// <summary>
    ///   Keeps a lightning bolt on the floor or ceiling and zigzags it sideways while it moves toward its target
    /// </summary>
    class procedure A_LightningClip(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LightningZap
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic effect of the lightning missile: spends health, clips it, spawns a zap effect and damage over time
    /// </summary>
    class procedure A_LightningZap(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MLightningAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Spawns the floor and ceiling lightning missiles of the Arc of Death and links the ceiling bolt to the floor
    ///   one
    /// </summary>
    class procedure A_MLightningAttack2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MLightningAttack
    //
    //==============================================================================
    /// <summary>Mage Arc of Death attack: fires the lightning and spends the second mana</summary>
    class procedure A_MLightningAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_ZapMimic
    //
    //==============================================================================
    /// <summary>
    ///   Makes the ceiling bolt follow the floor bolt, exploding when the floor bolt is in its death state or has been
    ///   removed
    /// </summary>
    class procedure A_ZapMimic(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LastZap
    //
    //==============================================================================
    /// <summary>Spawns the last zap effect when the lightning ends, rising quickly</summary>
    class procedure A_LastZap(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LightningRemove
    //
    //==============================================================================
    /// <summary>Clears the link of the partner bolt and explodes it when this bolt is removed</summary>
    class procedure A_LightningRemove(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_MStaffSpawn
    //
    //==============================================================================
    /// <summary>
    ///   Spawns one Bloodscourge missile from the player at the given angle, with a homing target found by a rough
    ///   monster search
    /// </summary>
    class procedure P_MStaffSpawn(pmo: Pmobj_t; angle: angle_t); static;

    //==============================================================================
    //
    // A_MStaffAttack
    //
    //==============================================================================
    /// <summary>
    ///   Mage Bloodscourge: spends both manas and spawns three missiles in a spread of 5 degrees, flashing the palette
    /// </summary>
    class procedure A_MStaffAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_MStaffPalette
    //
    //==============================================================================
    /// <summary>
    ///   Sets the screen palette of the Bloodscourge flash from the current frame, for the console player only
    /// </summary>
    class procedure A_MStaffPalette(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_MStaffWeave
    //
    //==============================================================================
    /// <summary>Makes the Bloodscourge missile weave along the float bob table every tic</summary>
    class procedure A_MStaffWeave(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MStaffTrack
    //
    //==============================================================================
    /// <summary>Homes the Bloodscourge missile on a nearby monster, searching for a target when it has none</summary>
    class procedure A_MStaffTrack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_MStaffSpawn2
    //
    //==============================================================================
    /// <summary>Spawns one Bloodscourge missile for a monster at the given angle with a homing target</summary>
    class procedure P_MStaffSpawn2(actor: Pmobj_t; angle: angle_t); static;

    //==============================================================================
    //
    // A_MStaffAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Monster version of the Bloodscourge attack: three missiles in a 5-degree spread and the fire sound
    /// </summary>
    class procedure A_MStaffAttack2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FPunchAttack
    //
    //==============================================================================
    /// <summary>
    ///   Fighter Spiked Gauntlets punch: sweeps a fan of angles for a target in melee reach and hits it; the third
    ///   consecutive hit does double damage, stronger thrust and a hammer puff, then plays the grunt and the finishing
    ///   punch animation.
    /// </summary>
    class procedure A_FPunchAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FAxeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Fighter Timon Axe attack: sweeps a fan of angles for a target in reach; with blue mana the hit does double
    ///   damage with a glowing puff and a thrust, and the mana is spent when the swing connects.
    /// </summary>
    class procedure A_FAxeAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CMaceAttack
    //
    //==============================================================================
    /// <summary>
    ///   Cleric Mace of Contrition: melee swing over several angles with damage 25 to 40 and the hammer puff
    /// </summary>
    class procedure A_CMaceAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CStaffCheck
    //
    //==============================================================================
    /// <summary>
    ///   Cleric Serpent Staff melee check: hits a target within reach with damage 20 to 35, healing the player,
    ///   otherwise nothing
    /// </summary>
    class procedure A_CStaffCheck(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CStaffAttack
    //
    //==============================================================================
    /// <summary>Cleric Serpent Staff: spends blue mana and fires two staff missiles at plus and minus angles</summary>
    class procedure A_CStaffAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CStaffInitBlink
    //
    //==============================================================================
    /// <summary>Sets a random delay before the staff blinks next</summary>
    class procedure A_CStaffInitBlink(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CStaffCheckBlink
    //
    //==============================================================================
    /// <summary>Counts down the blink timer and starts the staff blink animation when it reaches zero</summary>
    class procedure A_CStaffCheckBlink(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CFlameAttack
    //
    //==============================================================================
    /// <summary>Cleric Firestorm: fires a flame missile and spends green mana, playing the fire sound</summary>
    class procedure A_CFlameAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CFlamePuff
    //
    //==============================================================================
    /// <summary>Reveals the flame puff effect, stops it and plays the explosion sound</summary>
    class procedure A_CFlamePuff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CFlameMissile
    //
    //==============================================================================
    /// <summary>
    ///   Flame missile impact: unhides it and, when it hit a shootable thing, spawns four flames around that thing in a
    ///   circle
    /// </summary>
    class procedure A_CFlameMissile(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CFlameRotate
    //
    //==============================================================================
    /// <summary>Rotates the circling flame around its center by adding a sideways velocity and turning it</summary>
    class procedure A_CFlameRotate(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolyAttack3
    //
    //==============================================================================
    /// <summary>
    ///   Monster version of the Wraithverge attack: fires a holy missile at the target and plays the fire sound
    /// </summary>
    class procedure A_CHolyAttack3(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolyAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Spawns the four holy effects (HOLY_FX) of the Wraithverge missile in a circle with their tails and targets
    /// </summary>
    class procedure A_CHolyAttack2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolyAttack
    //
    //==============================================================================
    /// <summary>
    ///   Cleric Wraithverge: spends both manas, fires the holy missile and flashes the palette of the console player
    /// </summary>
    class procedure A_CHolyAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CHolyPalette
    //
    //==============================================================================
    /// <summary>
    ///   Sets the screen palette of the Wraithverge flash from the current frame, for the console player only
    /// </summary>
    class procedure A_CHolyPalette(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_CHolyFindTarget
    //
    //==============================================================================
    /// <summary>
    ///   Finds the nearest monster by a rough search and makes the holy spirit chase it, setting its seeking flags
    /// </summary>
    class procedure P_CHolyFindTarget(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CHolySeekerMissile
    //
    //==============================================================================
    /// <summary>
    ///   Turns the holy spirit toward its target within the given threshold and maximum turn, dropping targets that
    ///   died
    /// </summary>
    class procedure P_CHolySeekerMissile(actor: Pmobj_t; thresh: angle_t; turnMax: angle_t); static;

    //==============================================================================
    //
    // A_CHolyWeave
    //
    //==============================================================================
    /// <summary>Makes the holy spirit weave around its flight path using the float bob table</summary>
    class procedure A_CHolyWeave(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolySeek
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic seek of the holy spirit: counts down its life, fades it out at the end and steers it toward its target
    /// </summary>
    class procedure A_CHolySeek(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CHolyTailFollow
    //
    //==============================================================================
    /// <summary>
    ///   Moves the tail part of the holy spirit so that it follows the part before it at a given distance, then
    ///   continues with the child
    /// </summary>
    class procedure P_CHolyTailFollow(actor: Pmobj_t; dist: fixed_t); static;

    //==============================================================================
    //
    // P_CHolyTailRemove
    //
    //==============================================================================
    /// <summary>Removes the tail part of the holy spirit and, recursively, all the tail parts that follow it</summary>
    class procedure P_CHolyTailRemove(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolyTail
    //
    //==============================================================================
    /// <summary>
    ///   Makes the tail follow its parent, removing the tail when the spirit has reached its death state
    /// </summary>
    class procedure A_CHolyTail(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolyCheckScream
    //
    //==============================================================================
    /// <summary>
    ///   Seek step of the holy spirit with an occasional sound and a search for a target if it has none
    /// </summary>
    class procedure A_CHolyCheckScream(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolySpawnPuff
    //
    //==============================================================================
    /// <summary>Spawns a holy missile puff at the position of the actor</summary>
    class procedure A_CHolySpawnPuff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireConePL1
    //
    //==============================================================================
    /// <summary>
    ///   Mage Frost Shards: spends blue mana and either hits in melee with damage 90 to 105 or fires the shard missile
    /// </summary>
    class procedure A_FireConePL1(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_ShedShard
    //
    //==============================================================================
    /// <summary>
    ///   Splits the Frost Shard on impact, spawning shards left, right, up and down, according to the direction flags
    ///   stored in the missile
    /// </summary>
    class procedure A_ShedShard(actor: Pmobj_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TWeaponBaseActions = class sealed
  public
    //==============================================================================
    //
    // P_FireWeapon
    //
    //==============================================================================
    /// <summary>
    ///   Starts the attack of the player: checks mana, sets the class attack state of the body and the weapon attack
    ///   state
    /// </summary>
    class procedure P_FireWeapon(player: Pplayer_t); static;

    //==============================================================================
    //
    // P_CheckAmmo
    //
    //==============================================================================
    /// <summary>Tells whether the player has enough mana for the ready weapon, switching weapon if not</summary>
    class function P_CheckAmmo(player: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_BringUpWeapon
    // Starts bringing the pending weapon up from the bottom of the screen
    //
    //==============================================================================
    /// <summary>
    ///   Starts raising the pending weapon (the glowing axe state for a fighter with the second weapon and mana)
    /// </summary>
    class procedure P_BringUpWeapon(player: Pplayer_t); static;
  end;


implementation

uses
  p_pspr,
  d_delphi,
  a_action,
  g_game,
  i_system,
  p_user,
  DelphiDoom.Engine.World.UserRules,
  r_hires,
  info,
//
// Needs to include the precompiled
//  sprite animation tables.
// Header generated by multigen utility.
// This includes all the data for thing animation,
// i.e. the Thing Atrributes table
// and the Frame Sequence table.
  d_event,
  m_rnd,
  p_local,
  p_tick,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_map,
  DelphiDoom.Engine.World.MapRules,
  p_inter,
  p_maputl,
  p_common,
  r_main,
  s_sound,
// Data.
  sounddata,
  v_data,
  v_video,
  z_zone;

//---------------------------------------------------------------------------
//
// PROC P_SetPspriteNF
//
// Identical to P_SetPsprite, without calling the action function
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenWeaponActions.P_SetPspriteNF(player: Pplayer_t; position: integer; stnum: statenum_t);
var
  psp: Ppspdef_t;
  state: Pstate_t;
  cycle_counter: integer;
begin
  cycle_counter := 0;
  psp := @player.psprites[position];
  repeat
    if Ord(stnum) = 0 then
    begin
      // object removed itself
      psp.state := nil;
      break;
    end;

    state := @TInfoRoutines.states[Ord(stnum)];
    psp.state := state;
    psp.tics := state.tics; // could be 0

    // coordinate set
    if state.misc1 <> 0 then
      psp.sx := state.misc1 * FRACUNIT;

    if state.misc2 <> 0 then
      psp.sy := state.misc2 * FRACUNIT;

    stnum := psp.state.nextstate;

    inc(cycle_counter);
    if cycle_counter > PSPR_CYCLE_LIMIT then
      I_Error('P_SetPsprite(): Infinite state cycle detected in player sprites (readyweapon=%d, pendinfweapon=%d)!',
        [Ord(player.readyweapon), Ord(player.pendingweapon)]);
  until psp.tics <> 0;
  // an initial state of 0 could cycle through
end;

//---------------------------------------------------------------------------
//
// PROC P_BringUpWeapon
//
// Starts bringing the pending weapon up from the bottom of the screen.
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TWeaponBaseActions.P_BringUpWeapon(player: Pplayer_t);
var
  newstate: statenum_t;
begin
  if player.pendingweapon = WP_NOCHANGE then
    player.pendingweapon := player.readyweapon;

  if (player._class = PCLASS_FIGHTER) and
     (player.pendingweapon = WP_SECOND) and
     (player.mana[Ord(MANA_1)] <> 0) then
    newstate := S_FAXEUP_G
  else
    newstate := statenum_t(TPsprHexenData.weaponinfo[Ord(player.pendingweapon), Ord(player._class)].upstate);

  player.pendingweapon := WP_NOCHANGE;
  player.psprites[Ord(ps_weapon)].sy := WEAPONBOTTOM;

  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), newstate);
end;

//---------------------------------------------------------------------------
//
// FUNC P_CheckMana
//
// Returns true if there is enough mana to shoot.  If not, selects the
// next weapon to use.
//
//---------------------------------------------------------------------------
//
//==============================================================================
class function THexenWeaponActions.P_CheckMana(player: Pplayer_t): boolean;
var
  mana: manatype_t;
  count: integer;
begin
  mana := TPsprHexenData.weaponinfo[Ord(player.readyweapon), Ord(player._class)].mana;
  count := TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
  if mana = MANA_BOTH then
  begin
    if (player.mana[Ord(MANA_1)] >= count) and (player.mana[Ord(MANA_2)] >= count) then
    begin
      result := true;
      exit;
    end;
  end
  else if (mana = MANA_NONE) or (player.mana[Ord(mana)] >= count) then
  begin
    result := true;
    exit;
  end;

  // out of mana, pick a weapon to change to
  repeat
    if player.weaponowned[Ord(WP_THIRD)] and
       (player.mana[Ord(MANA_2)] >= TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(WP_THIRD)]) then
    begin
      player.pendingweapon := WP_THIRD;
    end
    else if player.weaponowned[Ord(WP_SECOND)] and
            (player.mana[Ord(MANA_1)] >= TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(WP_SECOND)]) then
    begin
      player.pendingweapon := WP_SECOND;
    end
    else if player.weaponowned[Ord(WP_FOURTH)] and
            (player.mana[Ord(MANA_1)] >= TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(WP_FOURTH)]) and
            (player.mana[Ord(MANA_2)] >= TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(WP_FOURTH)]) then
    begin
      player.pendingweapon := WP_FOURTH;
    end
    else
    begin
      player.pendingweapon := WP_FIRST;
    end;
  until player.pendingweapon <> WP_NOCHANGE;

  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), statenum_t(TPsprHexenData.weaponinfo[Ord(player.readyweapon), Ord(player._class)].downstate));
  result := false;
end;

//==============================================================================
//
// P_CheckAmmo
//
//==============================================================================
class function TWeaponBaseActions.P_CheckAmmo(player: Pplayer_t): boolean;
begin
  result := THexenWeaponActions.P_CheckMana(player);
end;

//---------------------------------------------------------------------------
//
// PROC P_FireWeapon
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TWeaponBaseActions.P_FireWeapon(player: Pplayer_t);
var
  attackState: statenum_t;
begin
  if not THexenWeaponActions.P_CheckMana(player) then
    exit;

  TMobjBaseRoutines.P_SetMobjState(player.mo, PStateAttack[Ord(player._class)]);
  if (player._class = PCLASS_FIGHTER) and
     (player.readyweapon = WP_SECOND) and
     (player.mana[Ord(MANA_1)] > 0) then
  begin // Glowing axe
    attackState := S_FAXEATK_G1;
  end
  else
  begin
    if player.refire <> 0 then
      attackState := statenum_t(TPsprHexenData.weaponinfo[Ord(player.readyweapon), Ord(player._class)].holdatkstate)
    else
      attackState := statenum_t(TPsprHexenData.weaponinfo[Ord(player.readyweapon), Ord(player._class)].atkstate);
  end;

  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), attackState);
  TEnemyBaseRoutines.P_NoiseAlert(player.mo, player.mo);
end;

//---------------------------------------------------------------------------
//
// PROC P_ActivateMorphWeapon
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenWeaponActions.P_ActivateMorphWeapon(player: Pplayer_t);
begin
  player.pendingweapon := WP_NOCHANGE;
  player.psprites[Ord(ps_weapon)].sy := WEAPONTOP;
  player.readyweapon := WP_FIRST;  // Snout is the first weapon
  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), S_SNOUTREADY);
end;

//---------------------------------------------------------------------------
//
// PROC P_PostMorphWeapon
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenWeaponActions.P_PostMorphWeapon(player: Pplayer_t; weapon: weapontype_t);
begin
  player.pendingweapon := WP_NOCHANGE;
  player.readyweapon := weapon;
  player.psprites[Ord(ps_weapon)].sy := WEAPONBOTTOM;
  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), statenum_t(TPsprHexenData.weaponinfo[Ord(weapon), Ord(player._class)].upstate));
end;

//---------------------------------------------------------------------------
//
// PROC A_WeaponReady
//
// The player can fire the weapon or change to another weapon at this time.
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenWeaponActions.A_WeaponReady(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
begin
  // Change player from attack state
  if (NativeUInt(player.mo.state) >= NativeUInt(@TInfoRoutines.states[Ord(PStateAttack[Ord(player._class)])])) and
     (NativeUInt(player.mo.state) <= NativeUInt(@TInfoRoutines.states[Ord(PStateAttackEnd[Ord(player._class)])])) then
  begin
    TMobjBaseRoutines.P_SetMobjState(player.mo, PStateNormal[Ord(player._class)]);
  end;
  // Put the weapon away if the player has a pending weapon or has
  // died.
  if (player.pendingweapon <> WP_NOCHANGE) or (player.health = 0) then
  begin
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon),
      statenum_t(TPsprHexenData.weaponinfo[Ord(player.readyweapon), Ord(player._class)].downstate));
    exit;
  end;

  // Check for fire.
  if player.cmd.buttons and BT_ATTACK <> 0 then
  begin
    player.attackdown := true;
    TWeaponBaseActions.P_FireWeapon(player);
    exit;
  end;

  player.attackdown := false;

  if player.morphTics = 0 then
  begin
    // Bob the weapon based on movement speed.
    angle := (128 * TTickState.LevelTime) and FINEMASK;
    psp.sx := FRACUNIT + TEngineFixedRoutines.FixedMul(player.bob, TEngineTableRoutines.finecosine[angle]);
    angle := angle and (FINEANGLES div 2-1);
    psp.sy := WEAPONTOP + TEngineFixedRoutines.FixedMul(player.bob, TEngineTableRoutines.finesine[angle]);
  end;
end;

//****************************************************************************
//
// WEAPON ATTACKS
//
//****************************************************************************

//
//  P_AdjustPlayerAngle
//

const
  MAX_ANGLE_ADJUST = (5 * ANG1);

//==============================================================================
//
// P_AdjustPlayerAngle
//
//==============================================================================
class procedure THexenWeaponActions.P_AdjustPlayerAngle(pmo: Pmobj_t);
var
  angle: angle_t;
  diff: angle_t;
begin
  angle := TRendererMain.R_PointToAngle2(pmo.x, pmo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  diff := angle - pmo.angle;
  if (diff > MAX_ANGLE_ADJUST) and (diff <= ANGLE_MAX - MAX_ANGLE_ADJUST) then // JVAL SOS
  begin
    if diff < ANG180 then
      pmo.angle := pmo.angle + MAX_ANGLE_ADJUST
    else
      pmo.angle := pmo.angle - MAX_ANGLE_ADJUST;
  end
  else
    pmo.angle := angle;
end;

//==============================================================================
//
// A_SnoutAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_SnoutAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  damage: integer;
  slope: integer;
  mrange: integer;
begin
  damage := 3 + (TEngineRandomRoutines.P_Random and 3);
  angle := player.mo.angle;
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange);
  TMobjRoutines.PuffType := MT_SNOUTPUFF;
  TMapRoutines.PuffSpawned := nil;
  TMapBaseRoutines.P_LineAttack(player.mo, angle, mrange, slope, damage);
  TSoundRoutines.S_StartSound(player.mo, Ord(SFX_PIG_ACTIVE1) + (TEngineRandomRoutines.P_Random and 1));
  if TMapAim.LineTarget <> nil then
  begin
    P_AdjustPlayerAngle(player.mo);
    if TMapRoutines.PuffSpawned <> nil then
    begin // Bit something
      TSoundRoutines.S_StartSound(player.mo, Ord(SFX_PIG_ATTACK));
    end;
  end;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TWeaponLocalActions = class sealed
  public
    class function HAMMER_RANGE(const p: Pplayer_t): fixed_t; static;
    class function AXERANGE(const p: Pplayer_t): fixed_t; static;
  end;

//==============================================================================
// HAMMER_RANGE
//
// A_FHammerAttack
//
//==============================================================================
class function TWeaponLocalActions.HAMMER_RANGE(const p: Pplayer_t): fixed_t;
var
  mrange: integer;
begin
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(p);
  result := (mrange + mrange div 2);
end;

//==============================================================================
//
// A_FHammerAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_FHammerAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  d_an: angle_t;
  pmo: Pmobj_t;
  damage: integer;
  power: fixed_t;
  slope: integer;
  i: integer;

  procedure hammerdone;
  begin
    if player.mana[Ord(MANA_2)] < TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)] then
    begin // Don't spawn a hammer if the player doesn't have enough mana
      pmo.special1 := 0;
    end;
  end;

begin
  pmo := player.mo;
  damage := 60 + (TEngineRandomRoutines.P_Random and 63);
  power := 10 * FRACUNIT;
  TMobjRoutines.PuffType := MT_HAMMERPUFF;
  d_an := 0;
  for i := 0 to 15 do
  begin
    angle := pmo.angle + d_an;
    slope := TMapBaseRoutines.P_AimLineAttack(pmo, angle, TWeaponLocalActions.HAMMER_RANGE(player));
    if TMapAim.LineTarget <> nil then
    begin
      TMapBaseRoutines.P_LineAttack(pmo, angle, TWeaponLocalActions.HAMMER_RANGE(player), slope, damage);
      P_AdjustPlayerAngle(pmo);
      if (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) or (TMapAim.LineTarget.player <> nil) then
      begin
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, angle, power);
      end;
      pmo.special1 := 0; // Don't throw a hammer
      hammerdone;
      exit;
    end;
    angle := pmo.angle - d_an;
    slope := TMapBaseRoutines.P_AimLineAttack(pmo, angle, TWeaponLocalActions.HAMMER_RANGE(player));
    if TMapAim.LineTarget <> nil then
    begin
      TMapBaseRoutines.P_LineAttack(pmo, angle, TWeaponLocalActions.HAMMER_RANGE(player), slope, damage);
      P_AdjustPlayerAngle(pmo);
      if (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) or (TMapAim.LineTarget.player <> nil) then
      begin
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, angle, power);
      end;
      pmo.special1 := 0; // Don't throw a hammer
      hammerdone;
      exit;
    end;
    d_an := d_an + (ANG45 div 32);
  end;

  // didn't find any targets in meleerange, so set to throw out a hammer
  TMapRoutines.PuffSpawned := nil;
  angle := pmo.angle;
  slope := TMapBaseRoutines.P_AimLineAttack(pmo, angle, TWeaponLocalActions.HAMMER_RANGE(player));
  TMapBaseRoutines.P_LineAttack(pmo, angle, TWeaponLocalActions.HAMMER_RANGE(player), slope, damage);
  if TMapRoutines.PuffSpawned <> nil then
  begin
    pmo.special1 := 0;
  end
  else
  begin
    pmo.special1 := 1;
  end;

  hammerdone;
end;

//==============================================================================
//
// A_FHammerThrow
//
//==============================================================================
class procedure THexenWeaponActions.A_FHammerThrow(player: Pplayer_t; psp: Ppspdef_t);
var
  mo: Pmobj_t;
begin
  if player.mo.special1 = 0 then
    exit;

  player.mana[Ord(MANA_2)] := player.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
  mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_HAMMER_MISSILE));
  if mo <> nil then
    mo.special1 := 0;
end;

//==============================================================================
//
// A_FSwordAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_FSwordAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  pmo: Pmobj_t;
begin
  player.mana[Ord(MANA_1)] := player.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
  player.mana[Ord(MANA_2)] := player.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
  pmo := player.mo;
  TMobjRoutines.P_SPMAngleXYZ(pmo, pmo.x, pmo.y, pmo.z - 10 * FRACUNIT, Ord(MT_FSWORD_MISSILE), pmo.angle + ANG45 div 4);
  TMobjRoutines.P_SPMAngleXYZ(pmo, pmo.x, pmo.y, pmo.z - 5 * FRACUNIT, Ord(MT_FSWORD_MISSILE), pmo.angle + ANG45 div 8);
  TMobjRoutines.P_SPMAngleXYZ(pmo, pmo.x, pmo.y, pmo.z, Ord(MT_FSWORD_MISSILE), pmo.angle);
  TMobjRoutines.P_SPMAngleXYZ(pmo, pmo.x, pmo.y, pmo.z + 5 * FRACUNIT, Ord(MT_FSWORD_MISSILE), pmo.angle - ANG45 div 8);
  TMobjRoutines.P_SPMAngleXYZ(pmo, pmo.x, pmo.y, pmo.z + 10 * FRACUNIT, Ord(MT_FSWORD_MISSILE), pmo.angle - ANG45 div 4);
  TSoundRoutines.S_StartSound(pmo, Ord(SFX_FIGHTER_SWORD_FIRE));
end;

//==============================================================================
//
// A_FSwordAttack2
//
//==============================================================================
class procedure THexenWeaponActions.A_FSwordAttack2(actor: Pmobj_t);
var
  angle: angle_t;
begin
  angle := actor.angle;
  TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_FSWORD_MISSILE), angle + ANG45 div 4, 0);
  TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_FSWORD_MISSILE), angle + ANG45 div 8, 0);
  TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_FSWORD_MISSILE), angle, 0);
  TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_FSWORD_MISSILE), angle - ANG45 div 8, 0);
  TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_FSWORD_MISSILE), angle - ANG45 div 4, 0);
  TSoundRoutines.S_StartSound(actor, Ord(SFX_FIGHTER_SWORD_FIRE));
end;

//==============================================================================
//
// A_FSwordFlames
//
//==============================================================================
class procedure THexenWeaponActions.A_FSwordFlames(actor: Pmobj_t);
var
  i: integer;
  LX, LY, LZ: fixed_t;
begin
  for i := 1 + (TEngineRandomRoutines.P_Random and 3) downto 0 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := actor.z + (TEngineRandomRoutines.P_Random - 128) * 2048;
    LY := actor.y + (TEngineRandomRoutines.P_Random - 128) * 4096;
    LX := actor.x + (TEngineRandomRoutines.P_Random - 128) * 4096;
    TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_FSWORD_FLAME));
  end;
end;

//==============================================================================
//
// A_MWandAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_MWandAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_MWAND_MISSILE));
  if mo <> nil then
    mo.thinker._function.acp1 := @TMobjRoutines.P_BlasterMobjThinker;
  TSoundRoutines.S_StartSound(player.mo, Ord(SFX_MAGE_WAND_FIRE));
end;

// ===== Mage Lightning Weapon =====

//==============================================================================
//
// A_LightningReady
//
//==============================================================================
class procedure THexenWeaponActions.A_LightningReady(player: Pplayer_t; psp: Ppspdef_t);
begin
  A_WeaponReady(player, psp);
  if TEngineRandomRoutines.P_Random < 160 then
    TSoundRoutines.S_StartSound(player.mo, Ord(SFX_MAGE_LIGHTNING_READY));
end;

//
// A_LightningClip
//

const
  ZAGSPEED = FRACUNIT;

//==============================================================================
//
// A_LightningClip
//
//==============================================================================
class procedure THexenWeaponActions.A_LightningClip(actor: Pmobj_t);
var
  cMo: Pmobj_t;
  target: Pmobj_t;
  zigZag: integer;
begin
  target := nil;

  if actor._type = Ord(MT_LIGHTNING_FLOOR) then
  begin
    actor.z := actor.floorz;
    target := Pmobj_t(Pmobj_t(actor.special2).special1);

    // floor lightning zig-zags, and forces the ceiling lightning to mimic
    cMo := Pmobj_t(actor.special2);
    zigZag := TEngineRandomRoutines.P_Random;
    if ((zigZag > 128) and (actor.special1 < 2)) or (actor.special1 < -2) then
    begin
      TCommonMovementActions.P_ThrustMobj(actor, actor.angle + ANG90, ZAGSPEED);
      if cMo <> nil then
        TCommonMovementActions.P_ThrustMobj(cMo, actor.angle + ANG90, ZAGSPEED);
      inc(actor.special1);
    end
    else
    begin
      TCommonMovementActions.P_ThrustMobj(actor, actor.angle - ANG90, ZAGSPEED);
      if cMo <> nil then
        TCommonMovementActions.P_ThrustMobj(cMo, cMo.angle - ANG90, ZAGSPEED);
      dec(actor.special1);
    end;

  end
  else if actor._type = Ord(MT_LIGHTNING_CEILING) then
  begin
    actor.z := actor.ceilingz - actor.height;
    target := Pmobj_t(actor.special1);
  end;

  if target <> nil then
  begin
    if target.health <= 0 then
    begin
      TMobjBaseRoutines.P_ExplodeMissile(actor);
    end
    else
    begin
      actor.angle := TRendererMain.R_PointToAngle2(actor.x, actor.y, target.x, target.y);
      actor.momx := 0;
      actor.momy := 0;
      TCommonMovementActions.P_ThrustMobj(actor, actor.angle, TDelphiRoutines._SHR1(actor.info.speed));
    end;
  end;
end;

//==============================================================================
//
// A_LightningZap
//
//==============================================================================
class procedure THexenWeaponActions.A_LightningZap(actor: Pmobj_t);
var
  mo: Pmobj_t;
  deltaZ: fixed_t;
  LX, LY: fixed_t;
begin
  A_LightningClip(actor);

  actor.health := actor.health - 8;
  if actor.health <= 0 then
  begin
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.deathstate));
    exit;
  end;

  if actor._type = Ord(MT_LIGHTNING_FLOOR) then
    deltaZ := 10 * FRACUNIT
  else
    deltaZ := -10 * FRACUNIT;

  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := actor.y + (TEngineRandomRoutines.P_Random - 128) * actor.radius div 256;
  LX := actor.x + (TEngineRandomRoutines.P_Random - 128) * actor.radius div 256;
  mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, actor.z + deltaZ, Ord(MT_LIGHTNING_ZAP));
  if mo <> nil then
  begin
    mo.special2 := NativeInt(actor);
    mo.momx := actor.momx;
    mo.momy := actor.momy;
    mo.target := actor.target;
    if actor._type = Ord(MT_LIGHTNING_FLOOR) then
      mo.momz := 20 * FRACUNIT
    else
      mo.momz := -20 * FRACUNIT;
  end;

  if (actor._type = Ord(MT_LIGHTNING_FLOOR)) and (TEngineRandomRoutines.P_Random < 160) then
    TSoundRoutines.S_StartSound(actor, Ord(SFX_MAGE_LIGHTNING_CONTINUOUS));
end;

//==============================================================================
//
// A_MLightningAttack2
//
//==============================================================================
class procedure THexenWeaponActions.A_MLightningAttack2(actor: Pmobj_t);
var
  fmo, cmo: Pmobj_t;
begin
  fmo := TMobjBaseRoutines.P_SpawnPlayerMissile(actor, Ord(MT_LIGHTNING_FLOOR));
  cmo := TMobjBaseRoutines.P_SpawnPlayerMissile(actor, Ord(MT_LIGHTNING_CEILING));

  if fmo <> nil then
  begin
    fmo.special1 := 0;
    fmo.special2 := NativeInt(cmo);
    A_LightningZap(fmo);
  end;

  if cmo <> nil then
  begin
    cmo.special1 := 0;  // mobj that it will track
    cmo.special2 := NativeInt(fmo);
    A_LightningZap(cmo);
  end;

  TSoundRoutines.S_StartSound(actor, Ord(SFX_MAGE_LIGHTNING_FIRE));
end;

//==============================================================================
//
// A_MLightningAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_MLightningAttack(player: Pplayer_t; psp: Ppspdef_t);
begin
  A_MLightningAttack2(player.mo);
  player.mana[Ord(MANA_2)] := player.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
end;

//==============================================================================
//
// A_ZapMimic
//
//==============================================================================
class procedure THexenWeaponActions.A_ZapMimic(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := Pmobj_t(actor.special2);
  if mo <> nil then
  begin
    if (NativeUInt(mo.state) >= NativeUInt(@TInfoRoutines.states[mo.info.deathstate])) or
       (mo.state = @TInfoRoutines.states[Ord(S_FREETARGMOBJ)]) then
    begin
      TMobjBaseRoutines.P_ExplodeMissile(actor);
    end
    else
    begin
      actor.momx := mo.momx;
      actor.momy := mo.momy;
    end;
  end;
end;

//==============================================================================
//
// A_LastZap
//
//==============================================================================
class procedure THexenWeaponActions.A_LastZap(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_LIGHTNING_ZAP));
  if mo <> nil then
  begin
    TMobjBaseRoutines.P_SetMobjState(mo, S_LIGHTNING_ZAP_X1);
    mo.momz := 40 * FRACUNIT;
  end;
end;

//==============================================================================
//
// A_LightningRemove
//
//==============================================================================
class procedure THexenWeaponActions.A_LightningRemove(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := Pmobj_t(actor.special2);
  if mo <> nil then
  begin
    mo.special2 := 0;
    TMobjBaseRoutines.P_ExplodeMissile(mo);
  end;
end;

//==============================================================================
//
// P_MStaffSpawn
//
//==============================================================================
class procedure THexenWeaponActions.P_MStaffSpawn(pmo: Pmobj_t; angle: angle_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjRoutines.P_SPMAngle(pmo, Ord(MT_MSTAFF_FX2), angle);
  if mo <> nil then
  begin
    mo.target := pmo;
    mo.special1 := NativeInt(TMapUtilRoutines.P_RoughMonsterSearch(mo, 10));
  end;
end;

//==============================================================================
//
// A_MStaffAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_MStaffAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  pmo: Pmobj_t;
  palette, pal: PByteArray;
begin
  player.mana[Ord(MANA_1)] := player.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
  player.mana[Ord(MANA_2)] := player.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
  pmo := player.mo;
  angle := pmo.angle;

  P_MStaffSpawn(pmo, angle);
  P_MStaffSpawn(pmo, angle - ANG5);
  P_MStaffSpawn(pmo, angle + ANG5);
  TSoundRoutines.S_StartSound(player.mo, Ord(SFX_MAGE_STAFF_FIRE));
  if player = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    player.damagecount := 0;
    player.bonuscount := 0;

    palette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    pal := @palette[STARTSCOURGEPAL * 768];
    TVideoRoutines.V_SetDisplayPalette(pal);
    TVideoRoutines.V_SetPalette(pal);
    TZoneRoutines.Z_ChangeTag(palette, PU_CACHE);
    TRendererHires.R_SetPalette(STARTSCOURGEPAL);
  end;
end;

//==============================================================================
//
// A_MStaffPalette
//
//==============================================================================
class procedure THexenWeaponActions.A_MStaffPalette(player: Pplayer_t; psp: Ppspdef_t);
var
  pl: integer;
  palette, pal: PByteArray;
begin
  if player = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    pl := STARTSCOURGEPAL + (NativeInt(psp.state) - NativeInt(@TInfoRoutines.states[Ord(S_MSTAFFATK_2)])) div SizeOf(state_t);
    TRendererHires.R_SetPalette(pl);
    if pl = STARTSCOURGEPAL + 3 then
    begin // reset back to original playpal
      pl := 0;
    end;
    palette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    pal := @palette[pl * 768];
    TVideoRoutines.V_SetDisplayPalette(pal);
    TVideoRoutines.V_SetPalette(pal);
    TZoneRoutines.Z_ChangeTag(palette, PU_CACHE);
    TRendererHires.R_SetPalette(pl);
  end;
end;

//==============================================================================
//
// A_MStaffWeave
//
//==============================================================================
class procedure THexenWeaponActions.A_MStaffWeave(actor: Pmobj_t);
var
  newX, newY: fixed_t;
  weaveXY, weaveZ: integer;
  angle: integer;
begin
  weaveXY := TEngineFixedRoutines.FixedInt(actor.special2);
  weaveZ := actor.special2 and $FFFF;
  angle := (actor.angle + ANG90) shr ANGLETOFINESHIFT;
  newX := actor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], FloatBobOffsets[weaveXY] * 4);
  newY := actor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], FloatBobOffsets[weaveXY] * 4);
  weaveXY := (weaveXY + 6) and 63;
  newX := newX + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], FloatBobOffsets[weaveXY] * 4);
  newY := newY + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], FloatBobOffsets[weaveXY] * 4);
  TMapBaseRoutines.P_TryMove(actor, newX, newY);
  actor.z := actor.z - FloatBobOffsets[weaveZ] * 2;
  weaveZ := (weaveZ + 3) and 63;
  actor.z := actor.z + FloatBobOffsets[weaveZ] * 2;
  if actor.z <= actor.floorz then
    actor.z := actor.floorz + FRACUNIT;

  actor.special2 := weaveZ + (weaveXY * FRACUNIT);
end;

//==============================================================================
//
// A_MStaffTrack
//
//==============================================================================
class procedure THexenWeaponActions.A_MStaffTrack(actor: Pmobj_t);
begin
  if (actor.special1 = 0) and (TEngineRandomRoutines.P_Random < 50) then
    actor.special1 := NativeInt(TMapUtilRoutines.P_RoughMonsterSearch(actor, 10));
  TMobjBaseRoutines.P_SeekerMissile(actor, ANG1 * 2, ANG1 * 10);
end;

//==============================================================================
//
// P_MStaffSpawn2 - for use by mage class boss
//
//==============================================================================
class procedure THexenWeaponActions.P_MStaffSpawn2(actor: Pmobj_t; angle: angle_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_MSTAFF_FX2), angle, 0);
  if mo <> nil then
  begin
    mo.target := actor;
    mo.special1 := NativeInt(TMapUtilRoutines.P_RoughMonsterSearch(mo, 10));
  end;
end;

//==============================================================================
//
// A_MStaffAttack2 - for use by mage class boss
//
//==============================================================================
class procedure THexenWeaponActions.A_MStaffAttack2(actor: Pmobj_t);
var
  angle: angle_t;
begin
  angle := actor.angle;
  P_MStaffSpawn2(actor, angle);
  P_MStaffSpawn2(actor, angle - ANG5);
  P_MStaffSpawn2(actor, angle + ANG5);
  TSoundRoutines.S_StartSound(actor, Ord(SFX_MAGE_STAFF_FIRE));
end;

//==============================================================================
//
// A_FPunchAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_FPunchAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  damage: integer;
  slope: integer;
  pmo: Pmobj_t;
  power: fixed_t;
  i: integer;
  d_an: angle_t;
  mrange: integer;

  procedure punchdone;
  begin
    if pmo.special1 = 3 then
    begin
      pmo.special1 := 0;
      TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), S_PUNCHATK2_1);
      TSoundRoutines.S_StartSound(pmo, Ord(SFX_FIGHTER_GRUNT));
    end;
  end;

begin
  pmo := player.mo;
  damage := 40 + (TEngineRandomRoutines.P_Random and 15);
  power := 2 * FRACUNIT;
  TMobjRoutines.PuffType := MT_PUNCHPUFF;
  d_an := 0;
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  for i := 0 to 15 do
  begin
    angle := pmo.angle + d_an;
    slope := TMapBaseRoutines.P_AimLineAttack(pmo, angle, 2 * mrange);
    if TMapAim.LineTarget <> nil then
    begin
      inc(player.mo.special1);
      if pmo.special1 = 3 then
      begin
        damage := damage * 2;
        power := 6 * FRACUNIT;
        TMobjRoutines.PuffType := MT_HAMMERPUFF;
      end;
      TMapBaseRoutines.P_LineAttack(pmo, angle, 2 * mrange, slope, damage);
      if (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) or (TMapAim.LineTarget.player <> nil) then
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, angle, power);
      P_AdjustPlayerAngle(pmo);
      punchdone;
      exit;
    end;
    angle := pmo.angle - d_an;
    slope := TMapBaseRoutines.P_AimLineAttack(pmo, angle, 2 * mrange);
    if TMapAim.LineTarget <> nil then
    begin
      inc(pmo.special1);
      if pmo.special1 = 3 then
      begin
        damage := damage * 2;
        power := 6 * FRACUNIT;
        TMobjRoutines.PuffType := MT_HAMMERPUFF;
      end;
      TMapBaseRoutines.P_LineAttack(pmo, angle, 2 * mrange, slope, damage);
      if (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) or (TMapAim.LineTarget.player <> nil) then
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, angle, power);
      P_AdjustPlayerAngle(pmo);
      punchdone;
      exit;
    end;
    d_an := d_an + (ANG45 div 16);
  end;
  // didn't find any creatures, so try to strike any walls
  pmo.special1 := 0;

  angle := pmo.angle;
  slope := TMapBaseRoutines.P_AimLineAttack(pmo, angle, mrange);
  TMapBaseRoutines.P_LineAttack(pmo, angle, mrange, slope, damage);

  punchdone;
end;

//==============================================================================
// AXERANGE
//
// A_FAxeAttack
//
//==============================================================================
class function TWeaponLocalActions.AXERANGE(const p: Pplayer_t): fixed_t;
var
  mrange: integer;
begin
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(p);
  result := 10 * mrange div 4;
end;

//==============================================================================
//
// A_FAxeAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_FAxeAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  d_an: angle_t;
  pmo: Pmobj_t;
  power: fixed_t;
  damage: integer;
  slope: integer;
  i: integer;
  useMana: integer;
  mrange: integer;

  procedure axedone;
  begin
    if useMana = 2 then
    begin
      player.mana[Ord(MANA_1)] := player.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
      if player.mana[Ord(MANA_1)] <= 0 then
        TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), S_FAXEATK_5);
    end;
  end;

begin
  pmo := player.mo;
  damage := 40 + (TEngineRandomRoutines.P_Random and 15) + (TEngineRandomRoutines.P_Random and 7);
  power := 0;
  if player.mana[Ord(MANA_1)] > 0 then
  begin
    damage := damage * 2;
    power := 6 * FRACUNIT;
    TMobjRoutines.PuffType := MT_AXEPUFF_GLOW;
    useMana := 1;
  end
  else
  begin
    TMobjRoutines.PuffType := MT_AXEPUFF;
    useMana := 0;
  end;

  d_an := 0;
  for i := 0 to 15 do
  begin
    angle := pmo.angle + d_an;
    slope := TMapBaseRoutines.P_AimLineAttack(pmo, angle, TWeaponLocalActions.AXERANGE(player));
    if TMapAim.LineTarget <> nil then
    begin
      TMapBaseRoutines.P_LineAttack(pmo, angle, TWeaponLocalActions.AXERANGE(player), slope, damage);
      if (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) or (TMapAim.LineTarget.player <> nil) then
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, angle, power);
      P_AdjustPlayerAngle(pmo);
      inc(useMana);
      axedone;
      exit;
    end;
    angle := pmo.angle - d_an;
    slope := TMapBaseRoutines.P_AimLineAttack(pmo, angle, TWeaponLocalActions.AXERANGE(player));
    if TMapAim.LineTarget <> nil then
    begin
      TMapBaseRoutines.P_LineAttack(pmo, angle, TWeaponLocalActions.AXERANGE(player), slope, damage);
      if TMapAim.LineTarget.flags and MF_COUNTKILL <> 0 then
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, angle, power);
      P_AdjustPlayerAngle(pmo);
      inc(useMana);
      axedone;
      exit;
    end;
    d_an := d_an + (ANG45 div 16);
  end;
  // didn't find any creatures, so try to strike any walls
  pmo.special1 := 0;

  angle := pmo.angle;
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  slope := TMapBaseRoutines.P_AimLineAttack(pmo, angle, mrange);
  TMapBaseRoutines.P_LineAttack(pmo, angle, mrange, slope, damage);

  axedone;
end;

//==============================================================================
//
// A_CMaceAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_CMaceAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  d_an: angle_t;
  damage: integer;
  slope: integer;
  i: integer;
  mrange: integer;
begin
  damage := 25 + (TEngineRandomRoutines.P_Random and 15);
  TMobjRoutines.PuffType := MT_HAMMERPUFF;
  d_an := 0;
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  for i := 0 to 15 do
  begin
    angle := player.mo.angle + d_an;
    slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, 2 * mrange);
    if TMapAim.LineTarget <> nil then
    begin
      TMapBaseRoutines.P_LineAttack(player.mo, angle, 2 * mrange, slope, damage);
      P_AdjustPlayerAngle(player.mo);
      exit;
    end;
    angle := player.mo.angle - d_an;
    slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, 2 * mrange);
    if TMapAim.LineTarget <> nil then
    begin
      TMapBaseRoutines.P_LineAttack(player.mo, angle, 2 * mrange, slope, damage);
      P_AdjustPlayerAngle(player.mo);
      exit;
    end;
    d_an := d_an + (ANG45 div 16);
  end;
  // didn't find any creatures, so try to strike any walls
  player.mo.special1 := 0;

  angle := player.mo.angle;
  slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange);
  TMapBaseRoutines.P_LineAttack(player.mo, angle, mrange, slope, damage);
end;

//==============================================================================
//
// A_CStaffCheck
//
//==============================================================================
class procedure THexenWeaponActions.A_CStaffCheck(player: Pplayer_t; psp: Ppspdef_t);
var
  pmo: Pmobj_t;
  damage: integer;
  newLife: integer;
  angle: angle_t;
  d_an: angle_t;
  slope: integer;
  i: integer;
  mrange: integer;
begin
  pmo := player.mo;
  damage := 20 + (TEngineRandomRoutines.P_Random and 15);
  TMobjRoutines.PuffType := MT_CSTAFFPUFF;
  d_an := 0;
  mrange := 3 * TCommonGameDependentActions.P_GetPlayerMeleeRange(player) div 2;
  for i := 0 to 2 do
  begin
    angle := pmo.angle + d_an;
    slope := TMapBaseRoutines.P_AimLineAttack(pmo, angle, mrange);
    if TMapAim.LineTarget <> nil then
    begin
      TMapBaseRoutines.P_LineAttack(pmo, angle, mrange, slope, damage);
      pmo.angle := TRendererMain.R_PointToAngle2(pmo.x, pmo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
      if ((TMapAim.LineTarget.player <> nil) or (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0)) and
         (TMapAim.LineTarget.flags2 and (MF2_DORMANT + MF2_INVULNERABLE) = 0) then
      begin
        newLife := player.health + TDelphiRoutines._SHR3(damage);
        if newLife > 100 then
          newlife := 100;
        pmo.health := newLife;
        player.health := newLife;
        TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), S_CSTAFFATK2_1);
      end;
      player.mana[Ord(MANA_1)] := player.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
      break;
    end;
    angle := pmo.angle - d_an;
    slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange);
    if TMapAim.LineTarget <> nil then
    begin
      TMapBaseRoutines.P_LineAttack(pmo, angle, mrange, slope, damage);
      pmo.angle := TRendererMain.R_PointToAngle2(pmo.x, pmo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
      if (TMapAim.LineTarget.player <> nil) or (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) then
      begin
        newLife := player.health + TDelphiRoutines._SHR4(damage);
        if newLife > 100 then
          newLife := 100;
        pmo.health := newLife;
        player.health := newLife;
        TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), S_CSTAFFATK2_1);
      end;
      player.mana[Ord(MANA_1)] := player.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
      break;
    end;
    d_an := d_an + (ANG45 div 16);
  end;
end;

//==============================================================================
//
// A_CStaffAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_CStaffAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  mo: Pmobj_t;
  pmo: Pmobj_t;
begin
  player.mana[Ord(MANA_1)] := player.mana[Ord(MANA_1)] -  TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
  pmo := player.mo;
  mo := TMobjRoutines.P_SPMAngle(pmo, Ord(MT_CSTAFF_MISSILE), pmo.angle - (ANG45 div 15));
  if mo <> nil then
    mo.special2 := 32;
  mo := TMobjRoutines.P_SPMAngle(pmo, Ord(MT_CSTAFF_MISSILE), pmo.angle + (ANG45 div 15));
  if mo <> nil then
    mo.special2 := 0;
  TSoundRoutines.S_StartSound(player.mo, Ord(SFX_CLERIC_CSTAFF_FIRE));
end;

//==============================================================================
//
// A_CStaffInitBlink
//
//==============================================================================
class procedure THexenWeaponActions.A_CStaffInitBlink(player: Pplayer_t; psp: Ppspdef_t);
begin
  player.mo.special1 := TDelphiRoutines._SHR1(TEngineRandomRoutines.P_Random) + 20;
end;

//==============================================================================
//
// A_CStaffCheckBlink
//
//==============================================================================
class procedure THexenWeaponActions.A_CStaffCheckBlink(player: Pplayer_t; psp: Ppspdef_t);
begin
  if player.mo.special1 > 0 then
    dec(player.mo.special1);
  if player.mo.special1 = 0 then
  begin
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), S_CSTAFFBLINK1);
    player.mo.special1 := TDelphiRoutines._SHR2(TEngineRandomRoutines.P_Random + 50);
  end;
end;

//
// A_CFlameAttack
//

const
  FLAMESPEED = 9 * FRACUNIT div 20;
  CFLAMERANGE = 12 * 64 * FRACUNIT;

//==============================================================================
//
// A_CFlameAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_CFlameAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_CFLAME_MISSILE));
  if mo <> nil then
  begin
    mo.thinker._function.acp1 := @TMobjRoutines.P_BlasterMobjThinker;
    mo.special1 := 2;
  end;

  player.mana[Ord(MANA_2)] := player.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
  TSoundRoutines.S_StartSound(player.mo, Ord(SFX_CLERIC_FLAME_FIRE));
end;

//==============================================================================
//
// A_CFlamePuff
//
//==============================================================================
class procedure THexenWeaponActions.A_CFlamePuff(actor: Pmobj_t);
begin
  THexenActions.A_UnHideThing(actor);
  actor.momx := 0;
  actor.momy := 0;
  actor.momz := 0;
  TSoundRoutines.S_StartSound(actor, Ord(SFX_CLERIC_FLAME_EXPLODE));
end;

//==============================================================================
//
// A_CFlameMissile
//
//==============================================================================
class procedure THexenWeaponActions.A_CFlameMissile(actor: Pmobj_t);
var
  i: integer;
  an: angle_t;
  dist: fixed_t;
  mo: Pmobj_t;
begin
  THexenActions.A_UnHideThing(actor);
  TSoundRoutines.S_StartSound(actor, Ord(SFX_CLERIC_FLAME_EXPLODE));
  if (TMapRoutines.BlockingMobj <> nil) and (TMapRoutines.BlockingMobj.flags and MF_SHOOTABLE <> 0) then
  begin // Hit something, so spawn the flame circle around the thing
    dist := TMapRoutines.BlockingMobj.radius + 18 * FRACUNIT;
    for i := 0 to 3 do
    begin
      an := (i * ANG45) shr ANGLETOFINESHIFT;

      mo := TMobjBaseRoutines.P_SpawnMobj(TMapRoutines.BlockingMobj.x + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finecosine[an]),
                        TMapRoutines.BlockingMobj.y + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finesine[an]),
                        TMapRoutines.BlockingMobj.z + 5 * FRACUNIT,
                        Ord(MT_CIRCLEFLAME));
      if mo <> nil then
      begin
        mo.angle := an shl ANGLETOFINESHIFT;
        mo.target := actor.target;
        mo.momx := TEngineFixedRoutines.FixedMul(FLAMESPEED, TEngineTableRoutines.finecosine[an]);
        mo.special1 := mo.momx;
        mo.momy := TEngineFixedRoutines.FixedMul(FLAMESPEED, TEngineTableRoutines.finesine[an]);
        mo.special2 := mo.momy;
        mo.tics := mo.tics - (TEngineRandomRoutines.P_Random and 3);
      end;

      mo := TMobjBaseRoutines.P_SpawnMobj(TMapRoutines.BlockingMobj.x - TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finecosine[an]),
                        TMapRoutines.BlockingMobj.y - TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finesine[an]),
                        TMapRoutines.BlockingMobj.z + 5 * FRACUNIT,
                        Ord(MT_CIRCLEFLAME));
      if mo <> nil then
      begin
        mo.angle := ANG180 + (an shl ANGLETOFINESHIFT);
        mo.target := actor.target;
        mo.momx := TEngineFixedRoutines.FixedMul(-FLAMESPEED, TEngineTableRoutines.finecosine[an]);
        mo.special1 := mo.momx;
        mo.momy := TEngineFixedRoutines.FixedMul(-FLAMESPEED, TEngineTableRoutines.finesine[an]);
        mo.special2 := mo.momy;
        mo.tics := mo.tics - (TEngineRandomRoutines.P_Random and 3);
      end;
    end;
    TMobjBaseRoutines.P_SetMobjState(actor, S_FLAMEPUFF2_1);
  end;
end;

//
// A_CFlameRotate
//

const
  FLAMEROTSPEED = 2 * FRACUNIT;

//==============================================================================
//
// A_CFlameRotate
//
//==============================================================================
class procedure THexenWeaponActions.A_CFlameRotate(actor: Pmobj_t);
var
  an: angle_t;
begin
  an := (actor.angle + ANG90) shr ANGLETOFINESHIFT;
  actor.momx := actor.special1 + TEngineFixedRoutines.FixedMul(FLAMEROTSPEED, TEngineTableRoutines.finecosine[an]);
  actor.momy := actor.special2 + TEngineFixedRoutines.FixedMul(FLAMEROTSPEED, TEngineTableRoutines.finesine[an]);
  actor.angle := actor.angle + ANG90 div 15;
end;

//==============================================================================
//
// A_CHolyAttack3
//
//   Spawns the spirits
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyAttack3(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_HOLY_MISSILE));
  TSoundRoutines.S_StartSound(actor, Ord(SFX_CHOLY_FIRE));
end;

//==============================================================================
//
// A_CHolyAttack2
//
//   Spawns the spirits
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyAttack2(actor: Pmobj_t);
var
  i, j: integer;
  mo: Pmobj_t;
  tail, next: Pmobj_t;
  d_an: angle_t;
begin
  d_an := 0;
  for j := 0 to 3 do
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_HOLY_FX));
    if mo = nil then
    begin
      d_an := d_an + ANG45;
      continue;
    end;

    case j of // float bob index
      0: mo.special2 := TEngineRandomRoutines.P_Random and 7; // upper-left
      1: mo.special2 := 32 + (TEngineRandomRoutines.P_Random and 7); // upper-right
      2: mo.special2 := (32 + (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT; // lower-left
      3: mo.special2 := ((32 + (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT) + 32 + (TEngineRandomRoutines.P_Random and 7);
    end;
    mo.z := actor.z;
    mo.angle := actor.angle + (ANG45 + ANG45 div 2) - d_an;
    TCommonMovementActions.P_ThrustMobj(mo, mo.angle, mo.info.speed);
    mo.target := actor.target;
    mo.args[0] := 10; // initial turn value
    mo.args[1] := 0; // initial look angle

    if TGameSession.DeathMatch <> 0 then
    begin // Ghosts last slightly less longer in DeathMatch
      mo.health := 85;
    end;

    if TMapAim.LineTarget <> nil then
    begin
      mo.special1 := NativeInt(TMapAim.LineTarget);
      mo.flags := mo.flags or MF_NOCLIP or MF_SKULLFLY;
      mo.flags := mo.flags and not MF_MISSILE;
    end;

    tail := TMobjBaseRoutines.P_SpawnMobj(mo.x, mo.y, mo.z, Ord(MT_HOLY_TAIL));
    tail.special2 := NativeInt(mo); // parent
    for i := 0 to 1 do
    begin
      next := TMobjBaseRoutines.P_SpawnMobj(mo.x, mo.y, mo.z, Ord(MT_HOLY_TAIL));
      TMobjBaseRoutines.P_SetMobjState(next, statenum_t(next.info.spawnstate + 1));
      tail.special1 := NativeInt(next);
      tail := next;
    end;
    tail.special1 := 0; // last tail bit
    d_an := d_an + ANG45;
  end;
end;

//==============================================================================
//
// A_CHolyAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  palette, pal: PByteArray;
begin
  player.mana[Ord(MANA_1)] := player.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
  player.mana[Ord(MANA_2)] := player.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
  TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_HOLY_MISSILE));
  if player = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    player.damagecount := 0;
    player.bonuscount := 0;

    palette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    pal := @palette[STARTHOLYPAL * 768];
    TVideoRoutines.V_SetDisplayPalette(pal);
    TVideoRoutines.V_SetPalette(pal);
    TZoneRoutines.Z_ChangeTag(palette, PU_CACHE);
    TRendererHires.R_SetPalette(STARTHOLYPAL);
  end;
  TSoundRoutines.S_StartSound(player.mo, Ord(SFX_CHOLY_FIRE));
end;

//==============================================================================
//
// A_CHolyPalette
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyPalette(player: Pplayer_t; psp: Ppspdef_t);
var
  pl: integer;
  palette, pal: PByteArray;
begin
  if player = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    pl := STARTHOLYPAL + (NativeInt(psp.state) - NativeInt(@TInfoRoutines.states[Ord(S_CHOLYATK_6)])) div SizeOf(state_t);
    if pl = STARTHOLYPAL + 3 then
    begin // reset back to original playpal
      pl := 0;
    end;
    palette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    pal := @palette[pl * 768];
    TVideoRoutines.V_SetDisplayPalette(pal);
    TVideoRoutines.V_SetPalette(pal);
    TZoneRoutines.Z_ChangeTag(palette, PU_CACHE);
    TRendererHires.R_SetPalette(pl);
  end;
end;

//==============================================================================
//
// P_CHolyFindTarget
//
//==============================================================================
class procedure THexenWeaponActions.P_CHolyFindTarget(actor: Pmobj_t);
var
  target: Pmobj_t;
begin
  target := TMapUtilRoutines.P_RoughMonsterSearch(actor, 6);
  if target <> nil then
  begin
    actor.special1 := NativeInt(target);
    actor.flags := actor.flags or MF_NOCLIP or MF_SKULLFLY;
    actor.flags := actor.flags and not MF_MISSILE;
  end;
end;

//==============================================================================
//
// P_CHolySeekerMissile
//
//    Similar to P_SeekerMissile, but seeks to a random Z on the target
//
//==============================================================================
class procedure THexenWeaponActions.P_CHolySeekerMissile(actor: Pmobj_t; thresh: angle_t; turnMax: angle_t);
var
  dir: integer;
  dist: integer;
  delta: angle_t;
  angle: angle_t;
  target: Pmobj_t;
  newZ: fixed_t;
  deltaZ: fixed_t;
begin
  target := Pmobj_t(actor.special1);
  if target = nil then
    exit;

  if (target.flags and MF_SHOOTABLE = 0) or
     ((target.flags and MF_COUNTKILL = 0) and (target.player = nil)) then
  begin // Target died/target isn't a player or creature
    actor.special1 := 0;
    actor.flags := actor.flags and not (MF_NOCLIP or MF_SKULLFLY);
    actor.flags := actor.flags or MF_MISSILE;
    P_CHolyFindTarget(actor);
    exit;
  end;

  dir := TCommonMovementActions.P_FaceMobj(actor, target, delta);
  if delta > thresh then
  begin
    delta := TDelphiRoutines._SHR1(delta);
    if delta > turnMax then
      delta := turnMax;
  end;
  if dir <> 0 then
  begin // Turn clockwise
    actor.angle := actor.angle + delta;
  end
  else
  begin // Turn counter clockwise
    actor.angle := actor.angle - delta;
  end;

  angle := actor.angle shr ANGLETOFINESHIFT;
  actor.momx := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finecosine[angle]);
  actor.momy := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finesine[angle]);
  if (TTickState.LevelTime and 15 = 0) or
     (actor.z > target.z + target.height) or
     (actor.z + actor.height < target.z) then
  begin
    newZ := target.z + TDelphiRoutines._SHR8(TEngineRandomRoutines.P_Random * target.height);
    deltaZ := newZ - actor.z;
    if abs(deltaZ) > 15 * FRACUNIT then
    begin
      if deltaZ > 0 then
      begin
        deltaZ := 15 * FRACUNIT;
      end
      else
      begin
        deltaZ := -15 * FRACUNIT;
      end;
    end;
    dist := TMapUtilRoutines.P_AproxDistance(target.x - actor.x, target.y - actor.y);
    if actor.info.speed = 0 then
      dist := 1
    else
    begin
      dist := dist div actor.info.speed;
      if dist < 1 then
        dist := 1;
    end;
    actor.momz := deltaZ div dist;
  end;
end;

//==============================================================================
//
// A_CHolyWeave
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyWeave(actor: Pmobj_t);
var
  newX, newY: fixed_t;
  weaveXY, weaveZ: integer;
  angle: angle_t;
begin
  weaveXY := TEngineFixedRoutines.FixedInt(actor.special2);
  weaveZ := actor.special2 and $FFFF;
  angle := (actor.angle + ANG90) shr ANGLETOFINESHIFT;
  newX := actor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], FloatBobOffsets[weaveXY] * 4);
  newY := actor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], FloatBobOffsets[weaveXY] * 4);
  weaveXY := (weaveXY + (TEngineRandomRoutines.P_Random mod 5)) and 63;
  newX := newX + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], FloatBobOffsets[weaveXY] * 4);
  newY := newY + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], FloatBobOffsets[weaveXY] * 4);
  TMapBaseRoutines.P_TryMove(actor, newX, newY);
  actor.z := actor.z - FloatBobOffsets[weaveZ] * 2;
  weaveZ := (weaveZ + (TEngineRandomRoutines.P_Random mod 5)) and 63;
  actor.z := actor.z + FloatBobOffsets[weaveZ] * 2;
  actor.special2 := weaveZ + (weaveXY * FRACUNIT);
end;

//==============================================================================
//
// A_CHolySeek
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolySeek(actor: Pmobj_t);
begin
  dec(actor.health);
  if actor.health <= 0 then
  begin
    actor.momx := TDelphiRoutines._SHR2(actor.momx);
    actor.momy := TDelphiRoutines._SHR2(actor.momy);
    actor.momz := 0;
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.deathstate));
    actor.tics := actor.tics - TEngineRandomRoutines.P_Random and 3;
    exit;
  end;

  if actor.special1 <> 0 then
  begin
    P_CHolySeekerMissile(actor, actor.args[0] * ANG1, actor.args[0] * ANG1 * 2);
    if (TTickState.LevelTime + 7) and 15 <> 0 then
      actor.args[0] := 5 + (TEngineRandomRoutines.P_Random div 20);
  end;
  A_CHolyWeave(actor);
end;

//==============================================================================
//
// P_CHolyTailFollow
//
//==============================================================================
class procedure THexenWeaponActions.P_CHolyTailFollow(actor: Pmobj_t; dist: fixed_t);
var
  child: Pmobj_t;
  an: angle_t;
  oldDistance, newDistance: fixed_t;
begin
  child := Pmobj_t(actor.special1);
  if child <> nil then
  begin
    an := TRendererMain.R_PointToAngle2(actor.x, actor.y, child.x, child.y) shr ANGLETOFINESHIFT;
    oldDistance := TMapUtilRoutines.P_AproxDistance(child.x - actor.x, child.y - actor.y);
    if TMapBaseRoutines.P_TryMove(child, actor.x + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finecosine[an]), actor.y + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finesine[an])) then
    begin
      newDistance := TMapUtilRoutines.P_AproxDistance(child.x - actor.x, child.y - actor.y) - FRACUNIT;
      if oldDistance < FRACUNIT then
      begin
        if child.z < actor.z then
        begin
          child.z := actor.z - dist;
        end
        else
        begin
          child.z := actor.z + dist;
        end;
      end
      else
      begin
        child.z := actor.z + TEngineFixedRoutines.FixedMul(TEngineFixedRoutines.FixedDiv(newDistance, oldDistance), child.z - actor.z);
      end;
    end;
    P_CHolyTailFollow(child, dist - FRACUNIT);
  end;
end;

//==============================================================================
//
// P_CHolyTailRemove
//
//==============================================================================
class procedure THexenWeaponActions.P_CHolyTailRemove(actor: Pmobj_t);
var
  child: Pmobj_t;
begin
  child := Pmobj_t(actor.special1);
  if child <> nil then
    P_CHolyTailRemove(child);
  TMobjBaseRoutines.P_RemoveMobj(actor);
end;

//==============================================================================
//
// A_CHolyTail
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyTail(actor: Pmobj_t);
var
  parent: Pmobj_t;
begin
  parent := Pmobj_t(actor.special2);

  if parent <> nil then
  begin
    if NativeUInt(parent.state) >= NativeUInt(@TInfoRoutines.states[parent.info.deathstate]) then
    begin // Ghost removed, so remove all tail parts
      P_CHolyTailRemove(actor);
      exit;
    end;

    if TMapBaseRoutines.P_TryMove(actor,
          parent.x - TEngineFixedRoutines.FixedMul(14 * FRACUNIT, TEngineTableRoutines.finecosine[parent.angle shr ANGLETOFINESHIFT]),
          parent.y - TEngineFixedRoutines.FixedMul(14 * FRACUNIT, TEngineTableRoutines.finesine[parent.angle shr ANGLETOFINESHIFT])) then
      actor.z := parent.z - 5 * FRACUNIT;
    P_CHolyTailFollow(actor, 10 * FRACUNIT);
  end;
end;

//==============================================================================
//
// A_CHolyCheckScream
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyCheckScream(actor: Pmobj_t);
begin
  A_CHolySeek(actor);
  if TEngineRandomRoutines.P_Random < 20 then
    TSoundRoutines.S_StartSound(actor, Ord(SFX_SPIRIT_ACTIVE));

  if actor.special1 = 0 then
    P_CHolyFindTarget(actor);
end;

//==============================================================================
//
// A_CHolySpawnPuff
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolySpawnPuff(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_HOLY_MISSILE_PUFF));
end;

//----------------------------------------------------------------------------
//
// PROC A_FireConePL1
//
//----------------------------------------------------------------------------

const
  SHARDSPAWN_LEFT = 1;
  SHARDSPAWN_RIGHT = 2;
  SHARDSPAWN_UP = 4;
  SHARDSPAWN_DOWN = 8;

//==============================================================================
//
// A_FireConePL1
//
//==============================================================================
class procedure THexenWeaponActions.A_FireConePL1(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  damage: integer;
  i: integer;
  pmo, mo: Pmobj_t;
  conedone: boolean;
  mrange: integer;
begin
  conedone := false;
  pmo := player.mo;
  player.mana[Ord(MANA_1)] := player.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(player._class), Ord(player.readyweapon)];
  TSoundRoutines.S_StartSound(pmo, Ord(SFX_MAGE_SHARDS_FIRE));

  damage := 90 + (TEngineRandomRoutines.P_Random and 15);
  angle := pmo.angle;
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  for i := 0 to 15 do
  begin
    TMapBaseRoutines.P_AimLineAttack(pmo, angle, mrange);
    if TMapAim.LineTarget <> nil then
    begin
      pmo.flags2 := pmo.flags2 or MF2_ICEDAMAGE;
      TInteractionRoutines.P_DamageMobj(TMapAim.LineTarget, pmo, pmo, damage);
      pmo.flags2 := pmo.flags2 and not MF2_ICEDAMAGE;
      conedone := true;
      break;
    end;
    angle := angle + (ANG45 div 16);
  end;

  // didn't find any creatures, so fire projectiles
  if not conedone then
  begin
    mo := TMobjBaseRoutines.P_SpawnPlayerMissile(pmo, Ord(MT_SHARDFX1));
    if mo <> nil then
    begin
      mo.special1 := SHARDSPAWN_LEFT or SHARDSPAWN_DOWN or SHARDSPAWN_UP or SHARDSPAWN_RIGHT;
      mo.special2 := 3; // Set sperm count (levels of reproductivity)
      mo.target := pmo;
      mo.args[0] := 3;    // Mark Initial shard as super damage
    end;
  end;
end;

//==============================================================================
//
// A_ShedShard
//
//==============================================================================
class procedure THexenWeaponActions.A_ShedShard(actor: Pmobj_t);
var
  mo: Pmobj_t;
  spawndir: integer;
  spermcount: integer;
begin
  spermcount := actor.special2;
  if spermcount <= 0 then // No sperm left
    exit;

  actor.special2 := 0;
  spawndir := actor.special1;
  dec(spermcount);

  // every so many calls, spawn a new missile in it's set directions
  if spawndir and SHARDSPAWN_LEFT <> 0 then
  begin
    mo := TMobjRoutines.P_SpawnMissileAngleSpeed(
            actor, Ord(MT_SHARDFX1),
              actor.angle + (ANG45 div 9), 0, (20 + 2 * spermcount) * FRACUNIT);
    if mo <> nil then
    begin
      mo.special1 := SHARDSPAWN_LEFT;
      mo.special2 := spermcount;
      mo.momz := actor.momz;
      mo.target := actor.target;
      if spermcount = 3 then
        mo.args[0] := 2
      else
        mo.args[0] := 0;
    end;
  end;

  if spawndir and SHARDSPAWN_RIGHT <> 0 then
  begin
    mo := TMobjRoutines.P_SpawnMissileAngleSpeed(
            actor, Ord(MT_SHARDFX1), actor.angle - (ANG45 div 9), 0, (20 + 2 * spermcount) * FRACUNIT);
    if mo <> nil then
    begin
      mo.special1 := SHARDSPAWN_RIGHT;
      mo.special2 := spermcount;
      mo.momz := actor.momz;
      mo.target := actor.target;
      if spermcount = 3 then
        mo.args[0] := 2
      else
        mo.args[0] := 0;
    end;
  end;

  if spawndir and SHARDSPAWN_UP <> 0 then
  begin
    mo := TMobjRoutines.P_SpawnMissileAngleSpeed(
            actor, Ord(MT_SHARDFX1), actor.angle, 0, (15 + 2 * spermcount) * FRACUNIT);
    if mo <> nil then
    begin
      mo.momz := actor.momz;
      mo.z := mo.z + 8 * FRACUNIT;
      if spermcount and 1 <> 0 then // Every other reproduction
        mo.special1 := SHARDSPAWN_UP or SHARDSPAWN_LEFT or SHARDSPAWN_RIGHT
      else
        mo.special1 := SHARDSPAWN_UP;
      mo.special2 := spermcount;
      mo.target := actor.target;
      if spermcount = 3 then
        mo.args[0] := 2
      else
        mo.args[0] := 0;
    end;
  end;

  if spawndir and SHARDSPAWN_DOWN <> 0 then
  begin
    mo := TMobjRoutines.P_SpawnMissileAngleSpeed(
            actor, Ord(MT_SHARDFX1),
              actor.angle, 0, (15 + 2 * spermcount) * FRACUNIT);
    if mo <> nil then
    begin
      mo.momz := actor.momz;
      mo.z := mo.z - 4 * FRACUNIT;
      if spermcount and 1 <> 0 then // Every other reproduction
        mo.special1 := SHARDSPAWN_DOWN or SHARDSPAWN_LEFT or SHARDSPAWN_RIGHT
      else
        mo.special1 := SHARDSPAWN_DOWN;
      mo.special2 := spermcount;
      mo.target := actor.target;
      if spermcount = 3 then
        mo.args[0] := 2
      else
        mo.args[0] := 0;
    end;
  end;
end;

//
// TPspriteGameRules.AfterMovePsprites
//
//==============================================================================
class procedure TPspriteGameRules.AfterMovePsprites(const player: Pplayer_t);
begin
end;

//==============================================================================
//
// TPspriteGameRules.DropWeaponState
//
//==============================================================================
class function TPspriteGameRules.DropWeaponState(const player: Pplayer_t): statenum_t;
begin
  result := statenum_t(TPsprHexenData.weaponinfo[Ord(player.readyweapon), Ord(player._class)].downstate);
end;

//==============================================================================
//
// TPspriteGameRules.RaisedState
//
//==============================================================================
class function TPspriteGameRules.RaisedState(const player: Pplayer_t): statenum_t;
begin
  if (player._class = PCLASS_FIGHTER) and
     (player.readyweapon = WP_SECOND) and
     (player.mana[Ord(MANA_1)] <> 0) then
    result := S_FAXEREADY_G
  else
    result := statenum_t(TPsprHexenData.weaponinfo[Ord(player.readyweapon), Ord(player._class)].readystate);
end;

//==============================================================================
//
// TPspriteGameRules.StaysLowered
//
//==============================================================================
class function TPspriteGameRules.StaysLowered(const player: Pplayer_t): boolean;
begin
  result := player.morphTics <> 0;
end;

//==============================================================================
//
// TPspriteGameRules.AfterLowered
//
//==============================================================================
class procedure TPspriteGameRules.AfterLowered(const player: Pplayer_t);
begin
end;

//==============================================================================
//
// TPspriteGameRules.CheckSupplies
//
//==============================================================================
class procedure TPspriteGameRules.CheckSupplies(const player: Pplayer_t);
begin
  THexenWeaponActions.P_CheckMana(player);
end;

end.
