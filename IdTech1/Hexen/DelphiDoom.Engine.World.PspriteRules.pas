{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Hexen for the weapon sprites (p_pspr)     }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.PspriteRules;

{$I Doom32.inc}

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
    class procedure AfterMovePsprites(const APlayer: Pplayer_t); static;
    /// <summary>The state the weapon of the player goes down to (P_DropWeapon)</summary>
    class function DropWeaponState(const APlayer: Pplayer_t): statenum_t; static;
    /// <summary>The state the weapon goes to when it is raised all the way (A_Raise)</summary>
    class function RaisedState(const APlayer: Pplayer_t): statenum_t; static;
    /// <summary>The weapon goes down at once, not by steps (the player is a chicken or a pig)</summary>
    class function StaysLowered(const APlayer: Pplayer_t): boolean; static;
    /// <summary>What A_Lower does when the weapon is down and before the new one comes up (Doom: the choice of the weapon of mbf21)</summary>
    class procedure AfterLowered(const APlayer: Pplayer_t); static;
    /// <summary>What A_ReFire does when the player does not fire again: the check of the ammo, or of the mana</summary>
    class procedure CheckSupplies(const APlayer: Pplayer_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  THexenWeaponActions = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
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
    class procedure P_SetPspriteNF(APlayer: Pplayer_t; APosition: integer; AStnum: statenum_t); static;

    //==============================================================================
    //
    // P_CheckMana
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the player has enough mana of the type(s) needed by the ready weapon, otherwise switches to a
    ///   weapon that can be fired
    /// </summary>
    class function P_CheckMana(APlayer: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_ActivateMorphWeapon
    //
    //==============================================================================
    /// <summary>Gives the morphed player the snout as only weapon and puts it in the ready state</summary>
    class procedure P_ActivateMorphWeapon(APlayer: Pplayer_t); static;

    //==============================================================================
    //
    // P_PostMorphWeapon
    //
    //==============================================================================
    /// <summary>Restores the weapon the player had before morphing and starts raising it</summary>
    class procedure P_PostMorphWeapon(APlayer: Pplayer_t; AWeapon: weapontype_t); static;

    //==============================================================================
    //
    // A_WeaponReady
    //
    //==============================================================================
    /// <summary>
    ///   Ready weapon frame: returns the player body to its normal state, handles weapon change, fire button and weapon
    ///   bobbing
    /// </summary>
    class procedure A_WeaponReady(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_AdjustPlayerAngle
    //
    //==============================================================================
    /// <summary>
    ///   Turns the player toward the auto-aim line target by at most MAX_ANGLE_ADJUST, used by the melee weapons
    /// </summary>
    class procedure P_AdjustPlayerAngle(APmo: Pmobj_t); static;

    //==============================================================================
    //
    // A_SnoutAttack
    //
    //==============================================================================
    /// <summary>
    ///   Pig snout attack of the morphed player: 3 to 6 melee damage with the snout puff and the pig attack sound
    /// </summary>
    class procedure A_SnoutAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FHammerAttack
    //
    //==============================================================================
    /// <summary>
    ///   Fighter Hammer of Retribution melee: hits in a fan, and throws no hammer if the target gets hit or mana is
    ///   short
    /// </summary>
    class procedure A_FHammerAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FHammerThrow
    //
    //==============================================================================
    /// <summary>Throws the Fighter hammer missile when the melee swing did not hit, spending the second mana</summary>
    class procedure A_FHammerThrow(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FSwordAttack
    //
    //==============================================================================
    /// <summary>
    ///   Fighter Quietus sword: spends both manas and fires a fan of five sword missiles at different heights and
    ///   angles
    /// </summary>
    class procedure A_FSwordAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FSwordAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Monster version of the Quietus attack: fires five sword missiles in a fan and plays the fire sound
    /// </summary>
    class procedure A_FSwordAttack2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FSwordFlames
    //
    //==============================================================================
    /// <summary>Spawns random flames around the Quietus sword missile</summary>
    class procedure A_FSwordFlames(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MWandAttack
    //
    //==============================================================================
    /// <summary>
    ///   Mage Sapphire Wand: fires a MWAND missile that moves in small steps and plays the wand fire sound
    /// </summary>
    class procedure A_MWandAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_LightningReady
    //
    //==============================================================================
    /// <summary>Ready frame of the Arc of Death with an occasional lightning crackle sound</summary>
    class procedure A_LightningReady(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_LightningClip
    //
    //==============================================================================
    /// <summary>
    ///   Keeps a lightning bolt on the floor or ceiling and zigzags it sideways while it moves toward its target
    /// </summary>
    class procedure A_LightningClip(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LightningZap
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic effect of the lightning missile: spends health, clips it, spawns a zap effect and damage over time
    /// </summary>
    class procedure A_LightningZap(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MLightningAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Spawns the floor and ceiling lightning missiles of the Arc of Death and links the ceiling bolt to the floor
    ///   one
    /// </summary>
    class procedure A_MLightningAttack2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MLightningAttack
    //
    //==============================================================================
    /// <summary>Mage Arc of Death attack: fires the lightning and spends the second mana</summary>
    class procedure A_MLightningAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_ZapMimic
    //
    //==============================================================================
    /// <summary>
    ///   Makes the ceiling bolt follow the floor bolt, exploding when the floor bolt is in its death state or has been
    ///   removed
    /// </summary>
    class procedure A_ZapMimic(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LastZap
    //
    //==============================================================================
    /// <summary>Spawns the last zap effect when the lightning ends, rising quickly</summary>
    class procedure A_LastZap(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LightningRemove
    //
    //==============================================================================
    /// <summary>Clears the link of the partner bolt and explodes it when this bolt is removed</summary>
    class procedure A_LightningRemove(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_MStaffSpawn
    //
    //==============================================================================
    /// <summary>
    ///   Spawns one Bloodscourge missile from the player at the given angle, with a homing target found by a rough
    ///   monster search
    /// </summary>
    class procedure P_MStaffSpawn(APmo: Pmobj_t; AAngle: angle_t); static;

    //==============================================================================
    //
    // A_MStaffAttack
    //
    //==============================================================================
    /// <summary>
    ///   Mage Bloodscourge: spends both manas and spawns three missiles in a spread of 5 degrees, flashing the palette
    /// </summary>
    class procedure A_MStaffAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_MStaffPalette
    //
    //==============================================================================
    /// <summary>
    ///   Sets the screen palette of the Bloodscourge flash from the current frame, for the console player only
    /// </summary>
    class procedure A_MStaffPalette(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_MStaffWeave
    //
    //==============================================================================
    /// <summary>Makes the Bloodscourge missile weave along the float bob table every tic</summary>
    class procedure A_MStaffWeave(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MStaffTrack
    //
    //==============================================================================
    /// <summary>Homes the Bloodscourge missile on a nearby monster, searching for a target when it has none</summary>
    class procedure A_MStaffTrack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_MStaffSpawn2
    //
    //==============================================================================
    /// <summary>Spawns one Bloodscourge missile for a monster at the given angle with a homing target</summary>
    class procedure P_MStaffSpawn2(AActor: Pmobj_t; AAngle: angle_t); static;

    //==============================================================================
    //
    // A_MStaffAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Monster version of the Bloodscourge attack: three missiles in a 5-degree spread and the fire sound
    /// </summary>
    class procedure A_MStaffAttack2(AActor: Pmobj_t); static;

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
    class procedure A_FPunchAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FAxeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Fighter Timon Axe attack: sweeps a fan of angles for a target in reach; with blue mana the hit does double
    ///   damage with a glowing puff and a thrust, and the mana is spent when the swing connects.
    /// </summary>
    class procedure A_FAxeAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CMaceAttack
    //
    //==============================================================================
    /// <summary>
    ///   Cleric Mace of Contrition: melee swing over several angles with damage 25 to 40 and the hammer puff
    /// </summary>
    class procedure A_CMaceAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CStaffCheck
    //
    //==============================================================================
    /// <summary>
    ///   Cleric Serpent Staff melee check: hits a target within reach with damage 20 to 35, healing the player,
    ///   otherwise nothing
    /// </summary>
    class procedure A_CStaffCheck(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CStaffAttack
    //
    //==============================================================================
    /// <summary>Cleric Serpent Staff: spends blue mana and fires two staff missiles at plus and minus angles</summary>
    class procedure A_CStaffAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CStaffInitBlink
    //
    //==============================================================================
    /// <summary>Sets a random delay before the staff blinks next</summary>
    class procedure A_CStaffInitBlink(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CStaffCheckBlink
    //
    //==============================================================================
    /// <summary>Counts down the blink timer and starts the staff blink animation when it reaches zero</summary>
    class procedure A_CStaffCheckBlink(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CFlameAttack
    //
    //==============================================================================
    /// <summary>Cleric Firestorm: fires a flame missile and spends green mana, playing the fire sound</summary>
    class procedure A_CFlameAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CFlamePuff
    //
    //==============================================================================
    /// <summary>Reveals the flame puff effect, stops it and plays the explosion sound</summary>
    class procedure A_CFlamePuff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CFlameMissile
    //
    //==============================================================================
    /// <summary>
    ///   Flame missile impact: unhides it and, when it hit a shootable thing, spawns four flames around that thing in a
    ///   circle
    /// </summary>
    class procedure A_CFlameMissile(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CFlameRotate
    //
    //==============================================================================
    /// <summary>Rotates the circling flame around its center by adding a sideways velocity and turning it</summary>
    class procedure A_CFlameRotate(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolyAttack3
    //
    //==============================================================================
    /// <summary>
    ///   Monster version of the Wraithverge attack: fires a holy missile at the target and plays the fire sound
    /// </summary>
    class procedure A_CHolyAttack3(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolyAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Spawns the four holy effects (HOLY_FX) of the Wraithverge missile in a circle with their tails and targets
    /// </summary>
    class procedure A_CHolyAttack2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolyAttack
    //
    //==============================================================================
    /// <summary>
    ///   Cleric Wraithverge: spends both manas, fires the holy missile and flashes the palette of the console player
    /// </summary>
    class procedure A_CHolyAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CHolyPalette
    //
    //==============================================================================
    /// <summary>
    ///   Sets the screen palette of the Wraithverge flash from the current frame, for the console player only
    /// </summary>
    class procedure A_CHolyPalette(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_CHolyFindTarget
    //
    //==============================================================================
    /// <summary>
    ///   Finds the nearest monster by a rough search and makes the holy spirit chase it, setting its seeking flags
    /// </summary>
    class procedure P_CHolyFindTarget(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CHolySeekerMissile
    //
    //==============================================================================
    /// <summary>
    ///   Turns the holy spirit toward its target within the given threshold and maximum turn, dropping targets that
    ///   died
    /// </summary>
    class procedure P_CHolySeekerMissile(AActor: Pmobj_t; AThresh: angle_t; ATurnMax: angle_t); static;

    //==============================================================================
    //
    // A_CHolyWeave
    //
    //==============================================================================
    /// <summary>Makes the holy spirit weave around its flight path using the float bob table</summary>
    class procedure A_CHolyWeave(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolySeek
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic seek of the holy spirit: counts down its life, fades it out at the end and steers it toward its target
    /// </summary>
    class procedure A_CHolySeek(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CHolyTailFollow
    //
    //==============================================================================
    /// <summary>
    ///   Moves the tail part of the holy spirit so that it follows the part before it at a given distance, then
    ///   continues with the child
    /// </summary>
    class procedure P_CHolyTailFollow(AActor: Pmobj_t; ADist: fixed_t); static;

    //==============================================================================
    //
    // P_CHolyTailRemove
    //
    //==============================================================================
    /// <summary>Removes the tail part of the holy spirit and, recursively, all the tail parts that follow it</summary>
    class procedure P_CHolyTailRemove(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolyTail
    //
    //==============================================================================
    /// <summary>
    ///   Makes the tail follow its parent, removing the tail when the spirit has reached its death state
    /// </summary>
    class procedure A_CHolyTail(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolyCheckScream
    //
    //==============================================================================
    /// <summary>
    ///   Seek step of the holy spirit with an occasional sound and a search for a target if it has none
    /// </summary>
    class procedure A_CHolyCheckScream(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CHolySpawnPuff
    //
    //==============================================================================
    /// <summary>Spawns a holy missile puff at the position of the actor</summary>
    class procedure A_CHolySpawnPuff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireConePL1
    //
    //==============================================================================
    /// <summary>
    ///   Mage Frost Shards: spends blue mana and either hits in melee with damage 90 to 105 or fires the shard missile
    /// </summary>
    class procedure A_FireConePL1(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_ShedShard
    //
    //==============================================================================
    /// <summary>
    ///   Splits the Frost Shard on impact, spawning shards left, right, up and down, according to the direction flags
    ///   stored in the missile
    /// </summary>
    class procedure A_ShedShard(AActor: Pmobj_t); static;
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
    class procedure P_FireWeapon(APlayer: Pplayer_t); static;

    //==============================================================================
    //
    // P_CheckAmmo
    //
    //==============================================================================
    /// <summary>Tells whether the player has enough mana for the ready weapon, switching weapon if not</summary>
    class function P_CheckAmmo(APlayer: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_BringUpWeapon
    // Starts bringing the pending weapon up from the bottom of the screen
    //
    //==============================================================================
    /// <summary>
    ///   Starts raising the pending weapon (the glowing axe state for a fighter with the second weapon and mana)
    /// </summary>
    class procedure P_BringUpWeapon(APlayer: Pplayer_t); static;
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
class procedure THexenWeaponActions.P_SetPspriteNF(APlayer: Pplayer_t; APosition: integer; AStnum: statenum_t);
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
    LPsp.tics := LState.tics; // could be 0

    // coordinate set
    if LState.misc1 <> 0 then
      LPsp.sx := LState.misc1 * FRACUNIT;

    if LState.misc2 <> 0 then
      LPsp.sy := LState.misc2 * FRACUNIT;

    AStnum := LPsp.state.nextstate;

    inc(LCycle_counter);
    if LCycle_counter > PSPR_CYCLE_LIMIT then
      I_Error('P_SetPsprite(): Infinite state cycle detected in player sprites (readyweapon=%d, pendinfweapon=%d)!',
        [Ord(APlayer.readyweapon), Ord(APlayer.pendingweapon)]);
  until LPsp.tics <> 0;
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
class procedure TWeaponBaseActions.P_BringUpWeapon(APlayer: Pplayer_t);
var
  LNewstate: statenum_t;
begin
  if APlayer.pendingweapon = WP_NOCHANGE then
    APlayer.pendingweapon := APlayer.readyweapon;

  if (APlayer._class = PCLASS_FIGHTER) and
     (APlayer.pendingweapon = WP_SECOND) and
     (APlayer.mana[Ord(MANA_1)] <> 0) then
    LNewstate := S_FAXEUP_G
  else
    LNewstate := statenum_t(TPsprHexenData.weaponinfo[Ord(APlayer.pendingweapon), Ord(APlayer._class)].upstate);

  APlayer.pendingweapon := WP_NOCHANGE;
  APlayer.psprites[Ord(ps_weapon)].sy := WEAPONBOTTOM;

  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), LNewstate);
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
class function THexenWeaponActions.P_CheckMana(APlayer: Pplayer_t): boolean;
var
  LMana: manatype_t;
  LCount: integer;
begin
  LMana := TPsprHexenData.weaponinfo[Ord(APlayer.readyweapon), Ord(APlayer._class)].mana;
  LCount := TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
  if LMana = MANA_BOTH then
  begin
    if (APlayer.mana[Ord(MANA_1)] >= LCount) and (APlayer.mana[Ord(MANA_2)] >= LCount) then
    begin
      result := true;
      exit;
    end;
  end
  else if (LMana = MANA_NONE) or (APlayer.mana[Ord(LMana)] >= LCount) then
  begin
    result := true;
    exit;
  end;

  // out of mana, pick a weapon to change to
  repeat
    if APlayer.weaponowned[Ord(WP_THIRD)] and
       (APlayer.mana[Ord(MANA_2)] >= TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(WP_THIRD)]) then
    begin
      APlayer.pendingweapon := WP_THIRD;
    end
    else if APlayer.weaponowned[Ord(WP_SECOND)] and
            (APlayer.mana[Ord(MANA_1)] >= TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(WP_SECOND)]) then
    begin
      APlayer.pendingweapon := WP_SECOND;
    end
    else if APlayer.weaponowned[Ord(WP_FOURTH)] and
            (APlayer.mana[Ord(MANA_1)] >= TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(WP_FOURTH)]) and
            (APlayer.mana[Ord(MANA_2)] >= TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(WP_FOURTH)]) then
    begin
      APlayer.pendingweapon := WP_FOURTH;
    end
    else
    begin
      APlayer.pendingweapon := WP_FIRST;
    end;
  until APlayer.pendingweapon <> WP_NOCHANGE;

  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), statenum_t(TPsprHexenData.weaponinfo[Ord(APlayer.readyweapon), Ord(APlayer._class)].downstate));
  result := false;
end;

//==============================================================================
//
// P_CheckAmmo
//
//==============================================================================
class function TWeaponBaseActions.P_CheckAmmo(APlayer: Pplayer_t): boolean;
begin
  result := THexenWeaponActions.P_CheckMana(APlayer);
end;

//---------------------------------------------------------------------------
//
// PROC P_FireWeapon
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TWeaponBaseActions.P_FireWeapon(APlayer: Pplayer_t);
var
  LAttackState: statenum_t;
begin
  if not THexenWeaponActions.P_CheckMana(APlayer) then
    exit;

  TMobjBaseRoutines.P_SetMobjState(APlayer.mo, PStateAttack[Ord(APlayer._class)]);
  if (APlayer._class = PCLASS_FIGHTER) and
     (APlayer.readyweapon = WP_SECOND) and
     (APlayer.mana[Ord(MANA_1)] > 0) then
  begin // Glowing axe
    LAttackState := S_FAXEATK_G1;
  end
  else
  begin
    if APlayer.refire <> 0 then
      LAttackState := statenum_t(TPsprHexenData.weaponinfo[Ord(APlayer.readyweapon), Ord(APlayer._class)].holdatkstate)
    else
      LAttackState := statenum_t(TPsprHexenData.weaponinfo[Ord(APlayer.readyweapon), Ord(APlayer._class)].atkstate);
  end;

  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), LAttackState);
  TEnemyBaseRoutines.P_NoiseAlert(APlayer.mo, APlayer.mo);
end;

//---------------------------------------------------------------------------
//
// PROC P_ActivateMorphWeapon
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenWeaponActions.P_ActivateMorphWeapon(APlayer: Pplayer_t);
begin
  APlayer.pendingweapon := WP_NOCHANGE;
  APlayer.psprites[Ord(ps_weapon)].sy := WEAPONTOP;
  APlayer.readyweapon := WP_FIRST;  // Snout is the first weapon
  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_SNOUTREADY);
end;

//---------------------------------------------------------------------------
//
// PROC P_PostMorphWeapon
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenWeaponActions.P_PostMorphWeapon(APlayer: Pplayer_t; AWeapon: weapontype_t);
begin
  APlayer.pendingweapon := WP_NOCHANGE;
  APlayer.readyweapon := AWeapon;
  APlayer.psprites[Ord(ps_weapon)].sy := WEAPONBOTTOM;
  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), statenum_t(TPsprHexenData.weaponinfo[Ord(AWeapon), Ord(APlayer._class)].upstate));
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
class procedure THexenWeaponActions.A_WeaponReady(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
begin
  // Change player from attack state
  if (NativeUInt(APlayer.mo.state) >= NativeUInt(@TInfoRoutines.states[Ord(PStateAttack[Ord(APlayer._class)])])) and
     (NativeUInt(APlayer.mo.state) <= NativeUInt(@TInfoRoutines.states[Ord(PStateAttackEnd[Ord(APlayer._class)])])) then
  begin
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, PStateNormal[Ord(APlayer._class)]);
  end;
  // Put the weapon away if the player has a pending weapon or has
  // died.
  if (APlayer.pendingweapon <> WP_NOCHANGE) or (APlayer.health = 0) then
  begin
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon),
      statenum_t(TPsprHexenData.weaponinfo[Ord(APlayer.readyweapon), Ord(APlayer._class)].downstate));
    exit;
  end;

  // Check for fire.
  if APlayer.cmd.buttons and BT_ATTACK <> 0 then
  begin
    APlayer.attackdown := true;
    TWeaponBaseActions.P_FireWeapon(APlayer);
    exit;
  end;

  APlayer.attackdown := false;

  if APlayer.morphTics = 0 then
  begin
    // Bob the weapon based on movement speed.
    LAngle := (128 * TTickState.LevelTime) and FINEMASK;
    APsp.sx := FRACUNIT + TEngineFixedRoutines.FixedMul(APlayer.bob, TEngineTableRoutines.finecosine[LAngle]);
    LAngle := LAngle and (FINEANGLES div 2-1);
    APsp.sy := WEAPONTOP + TEngineFixedRoutines.FixedMul(APlayer.bob, TEngineTableRoutines.finesine[LAngle]);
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
class procedure THexenWeaponActions.P_AdjustPlayerAngle(APmo: Pmobj_t);
var
  LAngle: angle_t;
  LDiff: angle_t;
begin
  LAngle := TRendererMain.R_PointToAngle2(APmo.x, APmo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  LDiff := LAngle - APmo.angle;
  if (LDiff > MAX_ANGLE_ADJUST) and (LDiff <= ANGLE_MAX - MAX_ANGLE_ADJUST) then // JVAL SOS
  begin
    if LDiff < ANG180 then
      APmo.angle := APmo.angle + MAX_ANGLE_ADJUST
    else
      APmo.angle := APmo.angle - MAX_ANGLE_ADJUST;
  end
  else
    APmo.angle := LAngle;
end;

//==============================================================================
//
// A_SnoutAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_SnoutAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LDamage: integer;
  LSlope: integer;
  LMrange: integer;
begin
  LDamage := 3 + (TEngineRandomRoutines.P_Random and 3);
  LAngle := APlayer.mo.angle;
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer);
  LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, LMrange);
  TMobjRoutines.PuffType := MT_SNOUTPUFF;
  TMapRoutines.PuffSpawned := nil;
  TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, LMrange, LSlope, LDamage);
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_PIG_ACTIVE1) + (TEngineRandomRoutines.P_Random and 1));
  if Assigned(TMapAim.LineTarget) then
  begin
    P_AdjustPlayerAngle(APlayer.mo);
    if Assigned(TMapRoutines.PuffSpawned) then
    begin // Bit something
      TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_PIG_ATTACK));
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
    class function HAMMER_RANGE(const AP: Pplayer_t): fixed_t; static;
    class function AXERANGE(const AP: Pplayer_t): fixed_t; static;
  end;

//==============================================================================
// HAMMER_RANGE
//
// A_FHammerAttack
//
//==============================================================================
class function TWeaponLocalActions.HAMMER_RANGE(const AP: Pplayer_t): fixed_t;
var
  LMrange: integer;
begin
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(AP);
  result := (LMrange + LMrange div 2);
end;

//==============================================================================
//
// A_FHammerAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_FHammerAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LD_an: angle_t;
  LPmo: Pmobj_t;
  LDamage: integer;
  LPower: fixed_t;
  LSlope: integer;
  LI: integer;

  procedure hammerdone;
  begin
    if APlayer.mana[Ord(MANA_2)] < TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)] then
    begin // Don't spawn a hammer if the player doesn't have enough mana
      LPmo.special1 := 0;
    end;
  end;

begin
  LPmo := APlayer.mo;
  LDamage := 60 + (TEngineRandomRoutines.P_Random and 63);
  LPower := 10 * FRACUNIT;
  TMobjRoutines.PuffType := MT_HAMMERPUFF;
  LD_an := 0;
  for LI := 0 to 15 do
  begin
    LAngle := LPmo.angle + LD_an;
    LSlope := TMapBaseRoutines.P_AimLineAttack(LPmo, LAngle, TWeaponLocalActions.HAMMER_RANGE(APlayer));
    if Assigned(TMapAim.LineTarget) then
    begin
      TMapBaseRoutines.P_LineAttack(LPmo, LAngle, TWeaponLocalActions.HAMMER_RANGE(APlayer), LSlope, LDamage);
      P_AdjustPlayerAngle(LPmo);
      if (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) or (Assigned(TMapAim.LineTarget.player)) then
      begin
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, LAngle, LPower);
      end;
      LPmo.special1 := 0; // Don't throw a hammer
      hammerdone;
      exit;
    end;
    LAngle := LPmo.angle - LD_an;
    LSlope := TMapBaseRoutines.P_AimLineAttack(LPmo, LAngle, TWeaponLocalActions.HAMMER_RANGE(APlayer));
    if Assigned(TMapAim.LineTarget) then
    begin
      TMapBaseRoutines.P_LineAttack(LPmo, LAngle, TWeaponLocalActions.HAMMER_RANGE(APlayer), LSlope, LDamage);
      P_AdjustPlayerAngle(LPmo);
      if (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) or (Assigned(TMapAim.LineTarget.player)) then
      begin
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, LAngle, LPower);
      end;
      LPmo.special1 := 0; // Don't throw a hammer
      hammerdone;
      exit;
    end;
    LD_an := LD_an + (ANG45 div 32);
  end;

  // didn't find any targets in meleerange, so set to throw out a hammer
  TMapRoutines.PuffSpawned := nil;
  LAngle := LPmo.angle;
  LSlope := TMapBaseRoutines.P_AimLineAttack(LPmo, LAngle, TWeaponLocalActions.HAMMER_RANGE(APlayer));
  TMapBaseRoutines.P_LineAttack(LPmo, LAngle, TWeaponLocalActions.HAMMER_RANGE(APlayer), LSlope, LDamage);
  if Assigned(TMapRoutines.PuffSpawned) then
  begin
    LPmo.special1 := 0;
  end
  else
  begin
    LPmo.special1 := 1;
  end;

  hammerdone;
end;

//==============================================================================
//
// A_FHammerThrow
//
//==============================================================================
class procedure THexenWeaponActions.A_FHammerThrow(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LMo: Pmobj_t;
begin
  if APlayer.mo.special1 = 0 then
    exit;

  APlayer.mana[Ord(MANA_2)] := APlayer.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
  LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_HAMMER_MISSILE));
  if Assigned(LMo) then
    LMo.special1 := 0;
end;

//==============================================================================
//
// A_FSwordAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_FSwordAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LPmo: Pmobj_t;
begin
  APlayer.mana[Ord(MANA_1)] := APlayer.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
  APlayer.mana[Ord(MANA_2)] := APlayer.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
  LPmo := APlayer.mo;
  TMobjRoutines.P_SPMAngleXYZ(LPmo, LPmo.x, LPmo.y, LPmo.z - 10 * FRACUNIT, Ord(MT_FSWORD_MISSILE), LPmo.angle + ANG45 div 4);
  TMobjRoutines.P_SPMAngleXYZ(LPmo, LPmo.x, LPmo.y, LPmo.z - 5 * FRACUNIT, Ord(MT_FSWORD_MISSILE), LPmo.angle + ANG45 div 8);
  TMobjRoutines.P_SPMAngleXYZ(LPmo, LPmo.x, LPmo.y, LPmo.z, Ord(MT_FSWORD_MISSILE), LPmo.angle);
  TMobjRoutines.P_SPMAngleXYZ(LPmo, LPmo.x, LPmo.y, LPmo.z + 5 * FRACUNIT, Ord(MT_FSWORD_MISSILE), LPmo.angle - ANG45 div 8);
  TMobjRoutines.P_SPMAngleXYZ(LPmo, LPmo.x, LPmo.y, LPmo.z + 10 * FRACUNIT, Ord(MT_FSWORD_MISSILE), LPmo.angle - ANG45 div 4);
  TSoundRoutines.S_StartSound(LPmo, Ord(SFX_FIGHTER_SWORD_FIRE));
end;

//==============================================================================
//
// A_FSwordAttack2
//
//==============================================================================
class procedure THexenWeaponActions.A_FSwordAttack2(AActor: Pmobj_t);
var
  LAngle: angle_t;
begin
  LAngle := AActor.angle;
  TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_FSWORD_MISSILE), LAngle + ANG45 div 4, 0);
  TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_FSWORD_MISSILE), LAngle + ANG45 div 8, 0);
  TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_FSWORD_MISSILE), LAngle, 0);
  TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_FSWORD_MISSILE), LAngle - ANG45 div 8, 0);
  TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_FSWORD_MISSILE), LAngle - ANG45 div 4, 0);
  TSoundRoutines.S_StartSound(AActor, Ord(SFX_FIGHTER_SWORD_FIRE));
end;

//==============================================================================
//
// A_FSwordFlames
//
//==============================================================================
class procedure THexenWeaponActions.A_FSwordFlames(AActor: Pmobj_t);
var
  LI: integer;
  LX, LY, LZ: fixed_t;
begin
  for LI := 1 + (TEngineRandomRoutines.P_Random and 3) downto 0 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := AActor.z + (TEngineRandomRoutines.P_Random - 128) * 2048;
    LY := AActor.y + (TEngineRandomRoutines.P_Random - 128) * 4096;
    LX := AActor.x + (TEngineRandomRoutines.P_Random - 128) * 4096;
    TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_FSWORD_FLAME));
  end;
end;

//==============================================================================
//
// A_MWandAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_MWandAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_MWAND_MISSILE));
  if Assigned(LMo) then
    LMo.thinker._function.acp1 := @TMobjRoutines.P_BlasterMobjThinker;
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_MAGE_WAND_FIRE));
end;

// ===== Mage Lightning Weapon =====

//==============================================================================
//
// A_LightningReady
//
//==============================================================================
class procedure THexenWeaponActions.A_LightningReady(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  A_WeaponReady(APlayer, APsp);
  if TEngineRandomRoutines.P_Random < 160 then
    TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_MAGE_LIGHTNING_READY));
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
class procedure THexenWeaponActions.A_LightningClip(AActor: Pmobj_t);
var
  LCMo: Pmobj_t;
  LTarget: Pmobj_t;
  LZigZag: integer;
begin
  LTarget := nil;

  if AActor._type = Ord(MT_LIGHTNING_FLOOR) then
  begin
    AActor.z := AActor.floorz;
    LTarget := Pmobj_t(Pmobj_t(AActor.special2).special1);

    // floor lightning zig-zags, and forces the ceiling lightning to mimic
    LCMo := Pmobj_t(AActor.special2);
    LZigZag := TEngineRandomRoutines.P_Random;
    if ((LZigZag > 128) and (AActor.special1 < 2)) or (AActor.special1 < -2) then
    begin
      TCommonMovementActions.P_ThrustMobj(AActor, AActor.angle + ANG90, ZAGSPEED);
      if Assigned(LCMo) then
        TCommonMovementActions.P_ThrustMobj(LCMo, AActor.angle + ANG90, ZAGSPEED);
      inc(AActor.special1);
    end
    else
    begin
      TCommonMovementActions.P_ThrustMobj(AActor, AActor.angle - ANG90, ZAGSPEED);
      if Assigned(LCMo) then
        TCommonMovementActions.P_ThrustMobj(LCMo, LCMo.angle - ANG90, ZAGSPEED);
      dec(AActor.special1);
    end;

  end
  else if AActor._type = Ord(MT_LIGHTNING_CEILING) then
  begin
    AActor.z := AActor.ceilingz - AActor.height;
    LTarget := Pmobj_t(AActor.special1);
  end;

  if Assigned(LTarget) then
  begin
    if LTarget.health <= 0 then
    begin
      TMobjBaseRoutines.P_ExplodeMissile(AActor);
    end
    else
    begin
      AActor.angle := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, LTarget.x, LTarget.y);
      AActor.momx := 0;
      AActor.momy := 0;
      TCommonMovementActions.P_ThrustMobj(AActor, AActor.angle, TDelphiRoutines._SHR1(AActor.info.speed));
    end;
  end;
end;

//==============================================================================
//
// A_LightningZap
//
//==============================================================================
class procedure THexenWeaponActions.A_LightningZap(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LDeltaZ: fixed_t;
  LX, LY: fixed_t;
begin
  A_LightningClip(AActor);

  AActor.health := AActor.health - 8;
  if AActor.health <= 0 then
  begin
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.deathstate));
    exit;
  end;

  if AActor._type = Ord(MT_LIGHTNING_FLOOR) then
    LDeltaZ := 10 * FRACUNIT
  else
    LDeltaZ := -10 * FRACUNIT;

  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := AActor.y + (TEngineRandomRoutines.P_Random - 128) * AActor.radius div 256;
  LX := AActor.x + (TEngineRandomRoutines.P_Random - 128) * AActor.radius div 256;
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, AActor.z + LDeltaZ, Ord(MT_LIGHTNING_ZAP));
  if Assigned(LMo) then
  begin
    LMo.special2 := NativeInt(AActor);
    LMo.momx := AActor.momx;
    LMo.momy := AActor.momy;
    LMo.target := AActor.target;
    if AActor._type = Ord(MT_LIGHTNING_FLOOR) then
      LMo.momz := 20 * FRACUNIT
    else
      LMo.momz := -20 * FRACUNIT;
  end;

  if (AActor._type = Ord(MT_LIGHTNING_FLOOR)) and (TEngineRandomRoutines.P_Random < 160) then
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_MAGE_LIGHTNING_CONTINUOUS));
end;

//==============================================================================
//
// A_MLightningAttack2
//
//==============================================================================
class procedure THexenWeaponActions.A_MLightningAttack2(AActor: Pmobj_t);
var
  LFmo, LCmo: Pmobj_t;
begin
  LFmo := TMobjBaseRoutines.P_SpawnPlayerMissile(AActor, Ord(MT_LIGHTNING_FLOOR));
  LCmo := TMobjBaseRoutines.P_SpawnPlayerMissile(AActor, Ord(MT_LIGHTNING_CEILING));

  if Assigned(LFmo) then
  begin
    LFmo.special1 := 0;
    LFmo.special2 := NativeInt(LCmo);
    A_LightningZap(LFmo);
  end;

  if Assigned(LCmo) then
  begin
    LCmo.special1 := 0;  // mobj that it will track
    LCmo.special2 := NativeInt(LFmo);
    A_LightningZap(LCmo);
  end;

  TSoundRoutines.S_StartSound(AActor, Ord(SFX_MAGE_LIGHTNING_FIRE));
end;

//==============================================================================
//
// A_MLightningAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_MLightningAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  A_MLightningAttack2(APlayer.mo);
  APlayer.mana[Ord(MANA_2)] := APlayer.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
end;

//==============================================================================
//
// A_ZapMimic
//
//==============================================================================
class procedure THexenWeaponActions.A_ZapMimic(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := Pmobj_t(AActor.special2);
  if Assigned(LMo) then
  begin
    if (NativeUInt(LMo.state) >= NativeUInt(@TInfoRoutines.states[LMo.info.deathstate])) or
       (LMo.state = @TInfoRoutines.states[Ord(S_FREETARGMOBJ)]) then
    begin
      TMobjBaseRoutines.P_ExplodeMissile(AActor);
    end
    else
    begin
      AActor.momx := LMo.momx;
      AActor.momy := LMo.momy;
    end;
  end;
end;

//==============================================================================
//
// A_LastZap
//
//==============================================================================
class procedure THexenWeaponActions.A_LastZap(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_LIGHTNING_ZAP));
  if Assigned(LMo) then
  begin
    TMobjBaseRoutines.P_SetMobjState(LMo, S_LIGHTNING_ZAP_X1);
    LMo.momz := 40 * FRACUNIT;
  end;
end;

//==============================================================================
//
// A_LightningRemove
//
//==============================================================================
class procedure THexenWeaponActions.A_LightningRemove(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := Pmobj_t(AActor.special2);
  if Assigned(LMo) then
  begin
    LMo.special2 := 0;
    TMobjBaseRoutines.P_ExplodeMissile(LMo);
  end;
end;

//==============================================================================
//
// P_MStaffSpawn
//
//==============================================================================
class procedure THexenWeaponActions.P_MStaffSpawn(APmo: Pmobj_t; AAngle: angle_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjRoutines.P_SPMAngle(APmo, Ord(MT_MSTAFF_FX2), AAngle);
  if Assigned(LMo) then
  begin
    LMo.target := APmo;
    LMo.special1 := NativeInt(TMapUtilRoutines.P_RoughMonsterSearch(LMo, 10));
  end;
end;

//==============================================================================
//
// A_MStaffAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_MStaffAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LPmo: Pmobj_t;
  LPalette, LPal: PByteArray;
begin
  APlayer.mana[Ord(MANA_1)] := APlayer.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
  APlayer.mana[Ord(MANA_2)] := APlayer.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
  LPmo := APlayer.mo;
  LAngle := LPmo.angle;

  P_MStaffSpawn(LPmo, LAngle);
  P_MStaffSpawn(LPmo, LAngle - ANG5);
  P_MStaffSpawn(LPmo, LAngle + ANG5);
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_MAGE_STAFF_FIRE));
  if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    APlayer.damagecount := 0;
    APlayer.bonuscount := 0;

    LPalette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    LPal := @LPalette[STARTSCOURGEPAL * 768];
    TVideoRoutines.V_SetDisplayPalette(LPal);
    TVideoRoutines.V_SetPalette(LPal);
    TZoneRoutines.Z_ChangeTag(LPalette, PU_CACHE);
    TRendererHires.R_SetPalette(STARTSCOURGEPAL);
  end;
end;

//==============================================================================
//
// A_MStaffPalette
//
//==============================================================================
class procedure THexenWeaponActions.A_MStaffPalette(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LPl: integer;
  LPalette, LPal: PByteArray;
begin
  if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    LPl := STARTSCOURGEPAL + (NativeInt(APsp.state) - NativeInt(@TInfoRoutines.states[Ord(S_MSTAFFATK_2)])) div SizeOf(state_t);
    TRendererHires.R_SetPalette(LPl);
    if LPl = STARTSCOURGEPAL + 3 then
    begin // reset back to original playpal
      LPl := 0;
    end;
    LPalette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    LPal := @LPalette[LPl * 768];
    TVideoRoutines.V_SetDisplayPalette(LPal);
    TVideoRoutines.V_SetPalette(LPal);
    TZoneRoutines.Z_ChangeTag(LPalette, PU_CACHE);
    TRendererHires.R_SetPalette(LPl);
  end;
end;

//==============================================================================
//
// A_MStaffWeave
//
//==============================================================================
class procedure THexenWeaponActions.A_MStaffWeave(AActor: Pmobj_t);
var
  LNewX, LNewY: fixed_t;
  LWeaveXY, LWeaveZ: integer;
  LAngle: integer;
begin
  LWeaveXY := TEngineFixedRoutines.FixedInt(AActor.special2);
  LWeaveZ := AActor.special2 and $FFFF;
  LAngle := (AActor.angle + ANG90) shr ANGLETOFINESHIFT;
  LNewX := AActor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  LNewY := AActor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  LWeaveXY := (LWeaveXY + 6) and 63;
  LNewX := LNewX + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  LNewY := LNewY + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  TMapBaseRoutines.P_TryMove(AActor, LNewX, LNewY);
  AActor.z := AActor.z - FloatBobOffsets[LWeaveZ] * 2;
  LWeaveZ := (LWeaveZ + 3) and 63;
  AActor.z := AActor.z + FloatBobOffsets[LWeaveZ] * 2;
  if AActor.z <= AActor.floorz then
    AActor.z := AActor.floorz + FRACUNIT;

  AActor.special2 := LWeaveZ + (LWeaveXY * FRACUNIT);
end;

//==============================================================================
//
// A_MStaffTrack
//
//==============================================================================
class procedure THexenWeaponActions.A_MStaffTrack(AActor: Pmobj_t);
begin
  if (AActor.special1 = 0) and (TEngineRandomRoutines.P_Random < 50) then
    AActor.special1 := NativeInt(TMapUtilRoutines.P_RoughMonsterSearch(AActor, 10));
  TMobjBaseRoutines.P_SeekerMissile(AActor, ANG1 * 2, ANG1 * 10);
end;

//==============================================================================
//
// P_MStaffSpawn2 - for use by mage class boss
//
//==============================================================================
class procedure THexenWeaponActions.P_MStaffSpawn2(AActor: Pmobj_t; AAngle: angle_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_MSTAFF_FX2), AAngle, 0);
  if Assigned(LMo) then
  begin
    LMo.target := AActor;
    LMo.special1 := NativeInt(TMapUtilRoutines.P_RoughMonsterSearch(LMo, 10));
  end;
end;

//==============================================================================
//
// A_MStaffAttack2 - for use by mage class boss
//
//==============================================================================
class procedure THexenWeaponActions.A_MStaffAttack2(AActor: Pmobj_t);
var
  LAngle: angle_t;
begin
  LAngle := AActor.angle;
  P_MStaffSpawn2(AActor, LAngle);
  P_MStaffSpawn2(AActor, LAngle - ANG5);
  P_MStaffSpawn2(AActor, LAngle + ANG5);
  TSoundRoutines.S_StartSound(AActor, Ord(SFX_MAGE_STAFF_FIRE));
end;

//==============================================================================
//
// A_FPunchAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_FPunchAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LDamage: integer;
  LSlope: integer;
  LPmo: Pmobj_t;
  LPower: fixed_t;
  LI: integer;
  LD_an: angle_t;
  LMrange: integer;

  procedure punchdone;
  begin
    if LPmo.special1 = 3 then
    begin
      LPmo.special1 := 0;
      TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_PUNCHATK2_1);
      TSoundRoutines.S_StartSound(LPmo, Ord(SFX_FIGHTER_GRUNT));
    end;
  end;

begin
  LPmo := APlayer.mo;
  LDamage := 40 + (TEngineRandomRoutines.P_Random and 15);
  LPower := 2 * FRACUNIT;
  TMobjRoutines.PuffType := MT_PUNCHPUFF;
  LD_an := 0;
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer);
  for LI := 0 to 15 do
  begin
    LAngle := LPmo.angle + LD_an;
    LSlope := TMapBaseRoutines.P_AimLineAttack(LPmo, LAngle, 2 * LMrange);
    if Assigned(TMapAim.LineTarget) then
    begin
      inc(APlayer.mo.special1);
      if LPmo.special1 = 3 then
      begin
        LDamage := LDamage * 2;
        LPower := 6 * FRACUNIT;
        TMobjRoutines.PuffType := MT_HAMMERPUFF;
      end;
      TMapBaseRoutines.P_LineAttack(LPmo, LAngle, 2 * LMrange, LSlope, LDamage);
      if (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) or (Assigned(TMapAim.LineTarget.player)) then
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, LAngle, LPower);
      P_AdjustPlayerAngle(LPmo);
      punchdone;
      exit;
    end;
    LAngle := LPmo.angle - LD_an;
    LSlope := TMapBaseRoutines.P_AimLineAttack(LPmo, LAngle, 2 * LMrange);
    if Assigned(TMapAim.LineTarget) then
    begin
      inc(LPmo.special1);
      if LPmo.special1 = 3 then
      begin
        LDamage := LDamage * 2;
        LPower := 6 * FRACUNIT;
        TMobjRoutines.PuffType := MT_HAMMERPUFF;
      end;
      TMapBaseRoutines.P_LineAttack(LPmo, LAngle, 2 * LMrange, LSlope, LDamage);
      if (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) or (Assigned(TMapAim.LineTarget.player)) then
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, LAngle, LPower);
      P_AdjustPlayerAngle(LPmo);
      punchdone;
      exit;
    end;
    LD_an := LD_an + (ANG45 div 16);
  end;
  // didn't find any creatures, so try to strike any walls
  LPmo.special1 := 0;

  LAngle := LPmo.angle;
  LSlope := TMapBaseRoutines.P_AimLineAttack(LPmo, LAngle, LMrange);
  TMapBaseRoutines.P_LineAttack(LPmo, LAngle, LMrange, LSlope, LDamage);

  punchdone;
end;

//==============================================================================
// AXERANGE
//
// A_FAxeAttack
//
//==============================================================================
class function TWeaponLocalActions.AXERANGE(const AP: Pplayer_t): fixed_t;
var
  LMrange: integer;
begin
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(AP);
  result := 10 * LMrange div 4;
end;

//==============================================================================
//
// A_FAxeAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_FAxeAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LD_an: angle_t;
  LPmo: Pmobj_t;
  LPower: fixed_t;
  LDamage: integer;
  LSlope: integer;
  LI: integer;
  LUseMana: integer;
  LMrange: integer;

  procedure axedone;
  begin
    if LUseMana = 2 then
    begin
      APlayer.mana[Ord(MANA_1)] := APlayer.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
      if APlayer.mana[Ord(MANA_1)] <= 0 then
        TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_FAXEATK_5);
    end;
  end;

begin
  LPmo := APlayer.mo;
  LDamage := 40 + (TEngineRandomRoutines.P_Random and 15) + (TEngineRandomRoutines.P_Random and 7);
  LPower := 0;
  if APlayer.mana[Ord(MANA_1)] > 0 then
  begin
    LDamage := LDamage * 2;
    LPower := 6 * FRACUNIT;
    TMobjRoutines.PuffType := MT_AXEPUFF_GLOW;
    LUseMana := 1;
  end
  else
  begin
    TMobjRoutines.PuffType := MT_AXEPUFF;
    LUseMana := 0;
  end;

  LD_an := 0;
  for LI := 0 to 15 do
  begin
    LAngle := LPmo.angle + LD_an;
    LSlope := TMapBaseRoutines.P_AimLineAttack(LPmo, LAngle, TWeaponLocalActions.AXERANGE(APlayer));
    if Assigned(TMapAim.LineTarget) then
    begin
      TMapBaseRoutines.P_LineAttack(LPmo, LAngle, TWeaponLocalActions.AXERANGE(APlayer), LSlope, LDamage);
      if (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) or (Assigned(TMapAim.LineTarget.player)) then
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, LAngle, LPower);
      P_AdjustPlayerAngle(LPmo);
      inc(LUseMana);
      axedone;
      exit;
    end;
    LAngle := LPmo.angle - LD_an;
    LSlope := TMapBaseRoutines.P_AimLineAttack(LPmo, LAngle, TWeaponLocalActions.AXERANGE(APlayer));
    if Assigned(TMapAim.LineTarget) then
    begin
      TMapBaseRoutines.P_LineAttack(LPmo, LAngle, TWeaponLocalActions.AXERANGE(APlayer), LSlope, LDamage);
      if TMapAim.LineTarget.flags and MF_COUNTKILL <> 0 then
        TCommonMovementActions.P_ThrustMobj(TMapAim.LineTarget, LAngle, LPower);
      P_AdjustPlayerAngle(LPmo);
      inc(LUseMana);
      axedone;
      exit;
    end;
    LD_an := LD_an + (ANG45 div 16);
  end;
  // didn't find any creatures, so try to strike any walls
  LPmo.special1 := 0;

  LAngle := LPmo.angle;
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer);
  LSlope := TMapBaseRoutines.P_AimLineAttack(LPmo, LAngle, LMrange);
  TMapBaseRoutines.P_LineAttack(LPmo, LAngle, LMrange, LSlope, LDamage);

  axedone;
end;

//==============================================================================
//
// A_CMaceAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_CMaceAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LD_an: angle_t;
  LDamage: integer;
  LSlope: integer;
  LI: integer;
  LMrange: integer;
begin
  LDamage := 25 + (TEngineRandomRoutines.P_Random and 15);
  TMobjRoutines.PuffType := MT_HAMMERPUFF;
  LD_an := 0;
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer);
  for LI := 0 to 15 do
  begin
    LAngle := APlayer.mo.angle + LD_an;
    LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, 2 * LMrange);
    if Assigned(TMapAim.LineTarget) then
    begin
      TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, 2 * LMrange, LSlope, LDamage);
      P_AdjustPlayerAngle(APlayer.mo);
      exit;
    end;
    LAngle := APlayer.mo.angle - LD_an;
    LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, 2 * LMrange);
    if Assigned(TMapAim.LineTarget) then
    begin
      TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, 2 * LMrange, LSlope, LDamage);
      P_AdjustPlayerAngle(APlayer.mo);
      exit;
    end;
    LD_an := LD_an + (ANG45 div 16);
  end;
  // didn't find any creatures, so try to strike any walls
  APlayer.mo.special1 := 0;

  LAngle := APlayer.mo.angle;
  LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, LMrange);
  TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, LMrange, LSlope, LDamage);
end;

//==============================================================================
//
// A_CStaffCheck
//
//==============================================================================
class procedure THexenWeaponActions.A_CStaffCheck(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LPmo: Pmobj_t;
  LDamage: integer;
  LNewLife: integer;
  LAngle: angle_t;
  LD_an: angle_t;
  LSlope: integer;
  LI: integer;
  LMrange: integer;
begin
  LPmo := APlayer.mo;
  LDamage := 20 + (TEngineRandomRoutines.P_Random and 15);
  TMobjRoutines.PuffType := MT_CSTAFFPUFF;
  LD_an := 0;
  LMrange := 3 * TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer) div 2;
  for LI := 0 to 2 do
  begin
    LAngle := LPmo.angle + LD_an;
    LSlope := TMapBaseRoutines.P_AimLineAttack(LPmo, LAngle, LMrange);
    if Assigned(TMapAim.LineTarget) then
    begin
      TMapBaseRoutines.P_LineAttack(LPmo, LAngle, LMrange, LSlope, LDamage);
      LPmo.angle := TRendererMain.R_PointToAngle2(LPmo.x, LPmo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
      if ((Assigned(TMapAim.LineTarget.player)) or (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0)) and
         (TMapAim.LineTarget.flags2 and (MF2_DORMANT + MF2_INVULNERABLE) = 0) then
      begin
        LNewLife := APlayer.health + TDelphiRoutines._SHR3(LDamage);
        if LNewLife > 100 then
          LNewLife := 100;
        LPmo.health := LNewLife;
        APlayer.health := LNewLife;
        TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_CSTAFFATK2_1);
      end;
      APlayer.mana[Ord(MANA_1)] := APlayer.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
      break;
    end;
    LAngle := LPmo.angle - LD_an;
    LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, LMrange);
    if Assigned(TMapAim.LineTarget) then
    begin
      TMapBaseRoutines.P_LineAttack(LPmo, LAngle, LMrange, LSlope, LDamage);
      LPmo.angle := TRendererMain.R_PointToAngle2(LPmo.x, LPmo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
      if (Assigned(TMapAim.LineTarget.player)) or (TMapAim.LineTarget.flags and MF_COUNTKILL <> 0) then
      begin
        LNewLife := APlayer.health + TDelphiRoutines._SHR4(LDamage);
        if LNewLife > 100 then
          LNewLife := 100;
        LPmo.health := LNewLife;
        APlayer.health := LNewLife;
        TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_CSTAFFATK2_1);
      end;
      APlayer.mana[Ord(MANA_1)] := APlayer.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
      break;
    end;
    LD_an := LD_an + (ANG45 div 16);
  end;
end;

//==============================================================================
//
// A_CStaffAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_CStaffAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LMo: Pmobj_t;
  LPmo: Pmobj_t;
begin
  APlayer.mana[Ord(MANA_1)] := APlayer.mana[Ord(MANA_1)] -  TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
  LPmo := APlayer.mo;
  LMo := TMobjRoutines.P_SPMAngle(LPmo, Ord(MT_CSTAFF_MISSILE), LPmo.angle - (ANG45 div 15));
  if Assigned(LMo) then
    LMo.special2 := 32;
  LMo := TMobjRoutines.P_SPMAngle(LPmo, Ord(MT_CSTAFF_MISSILE), LPmo.angle + (ANG45 div 15));
  if Assigned(LMo) then
    LMo.special2 := 0;
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_CLERIC_CSTAFF_FIRE));
end;

//==============================================================================
//
// A_CStaffInitBlink
//
//==============================================================================
class procedure THexenWeaponActions.A_CStaffInitBlink(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  APlayer.mo.special1 := TDelphiRoutines._SHR1(TEngineRandomRoutines.P_Random) + 20;
end;

//==============================================================================
//
// A_CStaffCheckBlink
//
//==============================================================================
class procedure THexenWeaponActions.A_CStaffCheckBlink(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if APlayer.mo.special1 > 0 then
    dec(APlayer.mo.special1);
  if APlayer.mo.special1 = 0 then
  begin
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_CSTAFFBLINK1);
    APlayer.mo.special1 := TDelphiRoutines._SHR2(TEngineRandomRoutines.P_Random + 50);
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
class procedure THexenWeaponActions.A_CFlameAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_CFLAME_MISSILE));
  if Assigned(LMo) then
  begin
    LMo.thinker._function.acp1 := @TMobjRoutines.P_BlasterMobjThinker;
    LMo.special1 := 2;
  end;

  APlayer.mana[Ord(MANA_2)] := APlayer.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_CLERIC_FLAME_FIRE));
end;

//==============================================================================
//
// A_CFlamePuff
//
//==============================================================================
class procedure THexenWeaponActions.A_CFlamePuff(AActor: Pmobj_t);
begin
  THexenActions.A_UnHideThing(AActor);
  AActor.momx := 0;
  AActor.momy := 0;
  AActor.momz := 0;
  TSoundRoutines.S_StartSound(AActor, Ord(SFX_CLERIC_FLAME_EXPLODE));
end;

//==============================================================================
//
// A_CFlameMissile
//
//==============================================================================
class procedure THexenWeaponActions.A_CFlameMissile(AActor: Pmobj_t);
var
  LI: integer;
  LAn: angle_t;
  LDist: fixed_t;
  LMo: Pmobj_t;
begin
  THexenActions.A_UnHideThing(AActor);
  TSoundRoutines.S_StartSound(AActor, Ord(SFX_CLERIC_FLAME_EXPLODE));
  if (Assigned(TMapRoutines.BlockingMobj)) and (TMapRoutines.BlockingMobj.flags and MF_SHOOTABLE <> 0) then
  begin // Hit something, so spawn the flame circle around the thing
    LDist := TMapRoutines.BlockingMobj.radius + 18 * FRACUNIT;
    for LI := 0 to 3 do
    begin
      LAn := (LI * ANG45) shr ANGLETOFINESHIFT;

      LMo := TMobjBaseRoutines.P_SpawnMobj(TMapRoutines.BlockingMobj.x + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finecosine[LAn]),
                        TMapRoutines.BlockingMobj.y + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finesine[LAn]),
                        TMapRoutines.BlockingMobj.z + 5 * FRACUNIT,
                        Ord(MT_CIRCLEFLAME));
      if Assigned(LMo) then
      begin
        LMo.angle := LAn shl ANGLETOFINESHIFT;
        LMo.target := AActor.target;
        LMo.momx := TEngineFixedRoutines.FixedMul(FLAMESPEED, TEngineTableRoutines.finecosine[LAn]);
        LMo.special1 := LMo.momx;
        LMo.momy := TEngineFixedRoutines.FixedMul(FLAMESPEED, TEngineTableRoutines.finesine[LAn]);
        LMo.special2 := LMo.momy;
        LMo.tics := LMo.tics - (TEngineRandomRoutines.P_Random and 3);
      end;

      LMo := TMobjBaseRoutines.P_SpawnMobj(TMapRoutines.BlockingMobj.x - TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finecosine[LAn]),
                        TMapRoutines.BlockingMobj.y - TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finesine[LAn]),
                        TMapRoutines.BlockingMobj.z + 5 * FRACUNIT,
                        Ord(MT_CIRCLEFLAME));
      if Assigned(LMo) then
      begin
        LMo.angle := ANG180 + (LAn shl ANGLETOFINESHIFT);
        LMo.target := AActor.target;
        LMo.momx := TEngineFixedRoutines.FixedMul(-FLAMESPEED, TEngineTableRoutines.finecosine[LAn]);
        LMo.special1 := LMo.momx;
        LMo.momy := TEngineFixedRoutines.FixedMul(-FLAMESPEED, TEngineTableRoutines.finesine[LAn]);
        LMo.special2 := LMo.momy;
        LMo.tics := LMo.tics - (TEngineRandomRoutines.P_Random and 3);
      end;
    end;
    TMobjBaseRoutines.P_SetMobjState(AActor, S_FLAMEPUFF2_1);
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
class procedure THexenWeaponActions.A_CFlameRotate(AActor: Pmobj_t);
var
  LAn: angle_t;
begin
  LAn := (AActor.angle + ANG90) shr ANGLETOFINESHIFT;
  AActor.momx := AActor.special1 + TEngineFixedRoutines.FixedMul(FLAMEROTSPEED, TEngineTableRoutines.finecosine[LAn]);
  AActor.momy := AActor.special2 + TEngineFixedRoutines.FixedMul(FLAMEROTSPEED, TEngineTableRoutines.finesine[LAn]);
  AActor.angle := AActor.angle + ANG90 div 15;
end;

//==============================================================================
//
// A_CHolyAttack3
//
//   Spawns the spirits
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyAttack3(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_HOLY_MISSILE));
  TSoundRoutines.S_StartSound(AActor, Ord(SFX_CHOLY_FIRE));
end;

//==============================================================================
//
// A_CHolyAttack2
//
//   Spawns the spirits
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyAttack2(AActor: Pmobj_t);
var
  LI, LJ: integer;
  LMo: Pmobj_t;
  LTail, LNext: Pmobj_t;
  LD_an: angle_t;
begin
  LD_an := 0;
  for LJ := 0 to 3 do
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_HOLY_FX));
    if not Assigned(LMo) then
    begin
      LD_an := LD_an + ANG45;
      continue;
    end;

    case LJ of // float bob index
      0: LMo.special2 := TEngineRandomRoutines.P_Random and 7; // upper-left
      1: LMo.special2 := 32 + (TEngineRandomRoutines.P_Random and 7); // upper-right
      2: LMo.special2 := (32 + (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT; // lower-left
      3: LMo.special2 := ((32 + (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT) + 32 + (TEngineRandomRoutines.P_Random and 7);
    end;
    LMo.z := AActor.z;
    LMo.angle := AActor.angle + (ANG45 + ANG45 div 2) - LD_an;
    TCommonMovementActions.P_ThrustMobj(LMo, LMo.angle, LMo.info.speed);
    LMo.target := AActor.target;
    LMo.args[0] := 10; // initial turn value
    LMo.args[1] := 0; // initial look angle

    if TGameSession.DeathMatch <> 0 then
    begin // Ghosts last slightly less longer in DeathMatch
      LMo.health := 85;
    end;

    if Assigned(TMapAim.LineTarget) then
    begin
      LMo.special1 := NativeInt(TMapAim.LineTarget);
      LMo.flags := LMo.flags or MF_NOCLIP or MF_SKULLFLY;
      LMo.flags := LMo.flags and not MF_MISSILE;
    end;

    LTail := TMobjBaseRoutines.P_SpawnMobj(LMo.x, LMo.y, LMo.z, Ord(MT_HOLY_TAIL));
    LTail.special2 := NativeInt(LMo); // parent
    for LI := 0 to 1 do
    begin
      LNext := TMobjBaseRoutines.P_SpawnMobj(LMo.x, LMo.y, LMo.z, Ord(MT_HOLY_TAIL));
      TMobjBaseRoutines.P_SetMobjState(LNext, statenum_t(LNext.info.spawnstate + 1));
      LTail.special1 := NativeInt(LNext);
      LTail := LNext;
    end;
    LTail.special1 := 0; // last tail bit
    LD_an := LD_an + ANG45;
  end;
end;

//==============================================================================
//
// A_CHolyAttack
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LPalette, LPal: PByteArray;
begin
  APlayer.mana[Ord(MANA_1)] := APlayer.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
  APlayer.mana[Ord(MANA_2)] := APlayer.mana[Ord(MANA_2)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
  TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_HOLY_MISSILE));
  if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    APlayer.damagecount := 0;
    APlayer.bonuscount := 0;

    LPalette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    LPal := @LPalette[STARTHOLYPAL * 768];
    TVideoRoutines.V_SetDisplayPalette(LPal);
    TVideoRoutines.V_SetPalette(LPal);
    TZoneRoutines.Z_ChangeTag(LPalette, PU_CACHE);
    TRendererHires.R_SetPalette(STARTHOLYPAL);
  end;
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(SFX_CHOLY_FIRE));
end;

//==============================================================================
//
// A_CHolyPalette
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyPalette(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LPl: integer;
  LPalette, LPal: PByteArray;
begin
  if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    LPl := STARTHOLYPAL + (NativeInt(APsp.state) - NativeInt(@TInfoRoutines.states[Ord(S_CHOLYATK_6)])) div SizeOf(state_t);
    if LPl = STARTHOLYPAL + 3 then
    begin // reset back to original playpal
      LPl := 0;
    end;
    LPalette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    LPal := @LPalette[LPl * 768];
    TVideoRoutines.V_SetDisplayPalette(LPal);
    TVideoRoutines.V_SetPalette(LPal);
    TZoneRoutines.Z_ChangeTag(LPalette, PU_CACHE);
    TRendererHires.R_SetPalette(LPl);
  end;
end;

//==============================================================================
//
// P_CHolyFindTarget
//
//==============================================================================
class procedure THexenWeaponActions.P_CHolyFindTarget(AActor: Pmobj_t);
var
  LTarget: Pmobj_t;
begin
  LTarget := TMapUtilRoutines.P_RoughMonsterSearch(AActor, 6);
  if Assigned(LTarget) then
  begin
    AActor.special1 := NativeInt(LTarget);
    AActor.flags := AActor.flags or MF_NOCLIP or MF_SKULLFLY;
    AActor.flags := AActor.flags and not MF_MISSILE;
  end;
end;

//==============================================================================
//
// P_CHolySeekerMissile
//
//    Similar to P_SeekerMissile, but seeks to a random Z on the target
//
//==============================================================================
class procedure THexenWeaponActions.P_CHolySeekerMissile(AActor: Pmobj_t; AThresh: angle_t; ATurnMax: angle_t);
var
  LDir: integer;
  LDist: integer;
  LDelta: angle_t;
  LAngle: angle_t;
  LTarget: Pmobj_t;
  LNewZ: fixed_t;
  LDeltaZ: fixed_t;
begin
  LTarget := Pmobj_t(AActor.special1);
  if not Assigned(LTarget) then
    exit;

  if (LTarget.flags and MF_SHOOTABLE = 0) or
     ((LTarget.flags and MF_COUNTKILL = 0) and (not Assigned(LTarget.player))) then
  begin // Target died/target isn't a player or creature
    AActor.special1 := 0;
    AActor.flags := AActor.flags and not (MF_NOCLIP or MF_SKULLFLY);
    AActor.flags := AActor.flags or MF_MISSILE;
    P_CHolyFindTarget(AActor);
    exit;
  end;

  LDir := TCommonMovementActions.P_FaceMobj(AActor, LTarget, LDelta);
  if LDelta > AThresh then
  begin
    LDelta := TDelphiRoutines._SHR1(LDelta);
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
  AActor.momx := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finecosine[LAngle]);
  AActor.momy := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finesine[LAngle]);
  if (TTickState.LevelTime and 15 = 0) or
     (AActor.z > LTarget.z + LTarget.height) or
     (AActor.z + AActor.height < LTarget.z) then
  begin
    LNewZ := LTarget.z + TDelphiRoutines._SHR8(TEngineRandomRoutines.P_Random * LTarget.height);
    LDeltaZ := LNewZ - AActor.z;
    if abs(LDeltaZ) > 15 * FRACUNIT then
    begin
      if LDeltaZ > 0 then
      begin
        LDeltaZ := 15 * FRACUNIT;
      end
      else
      begin
        LDeltaZ := -15 * FRACUNIT;
      end;
    end;
    LDist := TMapUtilRoutines.P_AproxDistance(LTarget.x - AActor.x, LTarget.y - AActor.y);
    if AActor.info.speed = 0 then
      LDist := 1
    else
    begin
      LDist := LDist div AActor.info.speed;
      if LDist < 1 then
        LDist := 1;
    end;
    AActor.momz := LDeltaZ div LDist;
  end;
end;

//==============================================================================
//
// A_CHolyWeave
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyWeave(AActor: Pmobj_t);
var
  LNewX, LNewY: fixed_t;
  LWeaveXY, LWeaveZ: integer;
  LAngle: angle_t;
begin
  LWeaveXY := TEngineFixedRoutines.FixedInt(AActor.special2);
  LWeaveZ := AActor.special2 and $FFFF;
  LAngle := (AActor.angle + ANG90) shr ANGLETOFINESHIFT;
  LNewX := AActor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  LNewY := AActor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  LWeaveXY := (LWeaveXY + (TEngineRandomRoutines.P_Random mod 5)) and 63;
  LNewX := LNewX + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  LNewY := LNewY + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  TMapBaseRoutines.P_TryMove(AActor, LNewX, LNewY);
  AActor.z := AActor.z - FloatBobOffsets[LWeaveZ] * 2;
  LWeaveZ := (LWeaveZ + (TEngineRandomRoutines.P_Random mod 5)) and 63;
  AActor.z := AActor.z + FloatBobOffsets[LWeaveZ] * 2;
  AActor.special2 := LWeaveZ + (LWeaveXY * FRACUNIT);
end;

//==============================================================================
//
// A_CHolySeek
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolySeek(AActor: Pmobj_t);
begin
  dec(AActor.health);
  if AActor.health <= 0 then
  begin
    AActor.momx := TDelphiRoutines._SHR2(AActor.momx);
    AActor.momy := TDelphiRoutines._SHR2(AActor.momy);
    AActor.momz := 0;
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.deathstate));
    AActor.tics := AActor.tics - TEngineRandomRoutines.P_Random and 3;
    exit;
  end;

  if AActor.special1 <> 0 then
  begin
    P_CHolySeekerMissile(AActor, AActor.args[0] * ANG1, AActor.args[0] * ANG1 * 2);
    if (TTickState.LevelTime + 7) and 15 <> 0 then
      AActor.args[0] := 5 + (TEngineRandomRoutines.P_Random div 20);
  end;
  A_CHolyWeave(AActor);
end;

//==============================================================================
//
// P_CHolyTailFollow
//
//==============================================================================
class procedure THexenWeaponActions.P_CHolyTailFollow(AActor: Pmobj_t; ADist: fixed_t);
var
  LChild: Pmobj_t;
  LAn: angle_t;
  LOldDistance, LNewDistance: fixed_t;
begin
  LChild := Pmobj_t(AActor.special1);
  if Assigned(LChild) then
  begin
    LAn := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, LChild.x, LChild.y) shr ANGLETOFINESHIFT;
    LOldDistance := TMapUtilRoutines.P_AproxDistance(LChild.x - AActor.x, LChild.y - AActor.y);
    if TMapBaseRoutines.P_TryMove(LChild, AActor.x + TEngineFixedRoutines.FixedMul(ADist, TEngineTableRoutines.finecosine[LAn]), AActor.y + TEngineFixedRoutines.FixedMul(ADist, TEngineTableRoutines.finesine[LAn])) then
    begin
      LNewDistance := TMapUtilRoutines.P_AproxDistance(LChild.x - AActor.x, LChild.y - AActor.y) - FRACUNIT;
      if LOldDistance < FRACUNIT then
      begin
        if LChild.z < AActor.z then
        begin
          LChild.z := AActor.z - ADist;
        end
        else
        begin
          LChild.z := AActor.z + ADist;
        end;
      end
      else
      begin
        LChild.z := AActor.z + TEngineFixedRoutines.FixedMul(TEngineFixedRoutines.FixedDiv(LNewDistance, LOldDistance), LChild.z - AActor.z);
      end;
    end;
    P_CHolyTailFollow(LChild, ADist - FRACUNIT);
  end;
end;

//==============================================================================
//
// P_CHolyTailRemove
//
//==============================================================================
class procedure THexenWeaponActions.P_CHolyTailRemove(AActor: Pmobj_t);
var
  LChild: Pmobj_t;
begin
  LChild := Pmobj_t(AActor.special1);
  if Assigned(LChild) then
    P_CHolyTailRemove(LChild);
  TMobjBaseRoutines.P_RemoveMobj(AActor);
end;

//==============================================================================
//
// A_CHolyTail
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyTail(AActor: Pmobj_t);
var
  LParent: Pmobj_t;
begin
  LParent := Pmobj_t(AActor.special2);

  if Assigned(LParent) then
  begin
    if NativeUInt(LParent.state) >= NativeUInt(@TInfoRoutines.states[LParent.info.deathstate]) then
    begin // Ghost removed, so remove all tail parts
      P_CHolyTailRemove(AActor);
      exit;
    end;

    if TMapBaseRoutines.P_TryMove(AActor,
          LParent.x - TEngineFixedRoutines.FixedMul(14 * FRACUNIT, TEngineTableRoutines.finecosine[LParent.angle shr ANGLETOFINESHIFT]),
          LParent.y - TEngineFixedRoutines.FixedMul(14 * FRACUNIT, TEngineTableRoutines.finesine[LParent.angle shr ANGLETOFINESHIFT])) then
      AActor.z := LParent.z - 5 * FRACUNIT;
    P_CHolyTailFollow(AActor, 10 * FRACUNIT);
  end;
end;

//==============================================================================
//
// A_CHolyCheckScream
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolyCheckScream(AActor: Pmobj_t);
begin
  A_CHolySeek(AActor);
  if TEngineRandomRoutines.P_Random < 20 then
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_SPIRIT_ACTIVE));

  if AActor.special1 = 0 then
    P_CHolyFindTarget(AActor);
end;

//==============================================================================
//
// A_CHolySpawnPuff
//
//==============================================================================
class procedure THexenWeaponActions.A_CHolySpawnPuff(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_HOLY_MISSILE_PUFF));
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
class procedure THexenWeaponActions.A_FireConePL1(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LDamage: integer;
  LI: integer;
  LPmo, LMo: Pmobj_t;
  LConedone: boolean;
  LMrange: integer;
begin
  LConedone := false;
  LPmo := APlayer.mo;
  APlayer.mana[Ord(MANA_1)] := APlayer.mana[Ord(MANA_1)] - TPspriteGameRules.WeaponManaUse[Ord(APlayer._class), Ord(APlayer.readyweapon)];
  TSoundRoutines.S_StartSound(LPmo, Ord(SFX_MAGE_SHARDS_FIRE));

  LDamage := 90 + (TEngineRandomRoutines.P_Random and 15);
  LAngle := LPmo.angle;
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer);
  for LI := 0 to 15 do
  begin
    TMapBaseRoutines.P_AimLineAttack(LPmo, LAngle, LMrange);
    if Assigned(TMapAim.LineTarget) then
    begin
      LPmo.flags2 := LPmo.flags2 or MF2_ICEDAMAGE;
      TInteractionRoutines.P_DamageMobj(TMapAim.LineTarget, LPmo, LPmo, LDamage);
      LPmo.flags2 := LPmo.flags2 and not MF2_ICEDAMAGE;
      LConedone := true;
      break;
    end;
    LAngle := LAngle + (ANG45 div 16);
  end;

  // didn't find any creatures, so fire projectiles
  if not LConedone then
  begin
    LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(LPmo, Ord(MT_SHARDFX1));
    if Assigned(LMo) then
    begin
      LMo.special1 := SHARDSPAWN_LEFT or SHARDSPAWN_DOWN or SHARDSPAWN_UP or SHARDSPAWN_RIGHT;
      LMo.special2 := 3; // Set sperm count (levels of reproductivity)
      LMo.target := LPmo;
      LMo.args[0] := 3;    // Mark Initial shard as super damage
    end;
  end;
end;

//==============================================================================
//
// A_ShedShard
//
//==============================================================================
class procedure THexenWeaponActions.A_ShedShard(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LSpawndir: integer;
  LSpermcount: integer;
begin
  LSpermcount := AActor.special2;
  if LSpermcount <= 0 then // No sperm left
    exit;

  AActor.special2 := 0;
  LSpawndir := AActor.special1;
  dec(LSpermcount);

  // every so many calls, spawn a new missile in it's set directions
  if LSpawndir and SHARDSPAWN_LEFT <> 0 then
  begin
    LMo := TMobjRoutines.P_SpawnMissileAngleSpeed(
            AActor, Ord(MT_SHARDFX1),
              AActor.angle + (ANG45 div 9), 0, (20 + 2 * LSpermcount) * FRACUNIT);
    if Assigned(LMo) then
    begin
      LMo.special1 := SHARDSPAWN_LEFT;
      LMo.special2 := LSpermcount;
      LMo.momz := AActor.momz;
      LMo.target := AActor.target;
      if LSpermcount = 3 then
        LMo.args[0] := 2
      else
        LMo.args[0] := 0;
    end;
  end;

  if LSpawndir and SHARDSPAWN_RIGHT <> 0 then
  begin
    LMo := TMobjRoutines.P_SpawnMissileAngleSpeed(
            AActor, Ord(MT_SHARDFX1), AActor.angle - (ANG45 div 9), 0, (20 + 2 * LSpermcount) * FRACUNIT);
    if Assigned(LMo) then
    begin
      LMo.special1 := SHARDSPAWN_RIGHT;
      LMo.special2 := LSpermcount;
      LMo.momz := AActor.momz;
      LMo.target := AActor.target;
      if LSpermcount = 3 then
        LMo.args[0] := 2
      else
        LMo.args[0] := 0;
    end;
  end;

  if LSpawndir and SHARDSPAWN_UP <> 0 then
  begin
    LMo := TMobjRoutines.P_SpawnMissileAngleSpeed(
            AActor, Ord(MT_SHARDFX1), AActor.angle, 0, (15 + 2 * LSpermcount) * FRACUNIT);
    if Assigned(LMo) then
    begin
      LMo.momz := AActor.momz;
      LMo.z := LMo.z + 8 * FRACUNIT;
      if LSpermcount and 1 <> 0 then // Every other reproduction
        LMo.special1 := SHARDSPAWN_UP or SHARDSPAWN_LEFT or SHARDSPAWN_RIGHT
      else
        LMo.special1 := SHARDSPAWN_UP;
      LMo.special2 := LSpermcount;
      LMo.target := AActor.target;
      if LSpermcount = 3 then
        LMo.args[0] := 2
      else
        LMo.args[0] := 0;
    end;
  end;

  if LSpawndir and SHARDSPAWN_DOWN <> 0 then
  begin
    LMo := TMobjRoutines.P_SpawnMissileAngleSpeed(
            AActor, Ord(MT_SHARDFX1),
              AActor.angle, 0, (15 + 2 * LSpermcount) * FRACUNIT);
    if Assigned(LMo) then
    begin
      LMo.momz := AActor.momz;
      LMo.z := LMo.z - 4 * FRACUNIT;
      if LSpermcount and 1 <> 0 then // Every other reproduction
        LMo.special1 := SHARDSPAWN_DOWN or SHARDSPAWN_LEFT or SHARDSPAWN_RIGHT
      else
        LMo.special1 := SHARDSPAWN_DOWN;
      LMo.special2 := LSpermcount;
      LMo.target := AActor.target;
      if LSpermcount = 3 then
        LMo.args[0] := 2
      else
        LMo.args[0] := 0;
    end;
  end;
end;

//
// TPspriteGameRules.AfterMovePsprites
//
//==============================================================================
class procedure TPspriteGameRules.AfterMovePsprites(const APlayer: Pplayer_t);
begin
end;

//==============================================================================
//
// TPspriteGameRules.DropWeaponState
//
//==============================================================================
class function TPspriteGameRules.DropWeaponState(const APlayer: Pplayer_t): statenum_t;
begin
  result := statenum_t(TPsprHexenData.weaponinfo[Ord(APlayer.readyweapon), Ord(APlayer._class)].downstate);
end;

//==============================================================================
//
// TPspriteGameRules.RaisedState
//
//==============================================================================
class function TPspriteGameRules.RaisedState(const APlayer: Pplayer_t): statenum_t;
begin
  if (APlayer._class = PCLASS_FIGHTER) and
     (APlayer.readyweapon = WP_SECOND) and
     (APlayer.mana[Ord(MANA_1)] <> 0) then
    result := S_FAXEREADY_G
  else
    result := statenum_t(TPsprHexenData.weaponinfo[Ord(APlayer.readyweapon), Ord(APlayer._class)].readystate);
end;

//==============================================================================
//
// TPspriteGameRules.StaysLowered
//
//==============================================================================
class function TPspriteGameRules.StaysLowered(const APlayer: Pplayer_t): boolean;
begin
  result := APlayer.morphTics <> 0;
end;

//==============================================================================
//
// TPspriteGameRules.AfterLowered
//
//==============================================================================
class procedure TPspriteGameRules.AfterLowered(const APlayer: Pplayer_t);
begin
end;

//==============================================================================
//
// TPspriteGameRules.CheckSupplies
//
//==============================================================================
class procedure TPspriteGameRules.CheckSupplies(const APlayer: Pplayer_t);
begin
  THexenWeaponActions.P_CheckMana(APlayer);
end;

end.
