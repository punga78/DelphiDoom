{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Heretic for the weapon sprites (p_pspr)   }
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
  doomdata,
// Basic data types.
// Needs fixed point, and BAM angles.
  m_fixed,
  tables,
  info_h,
  p_pspr_h,
  p_mobj_h,
  d_player;

const
//
// Frame flags:
// handles maximum brightness (torches, muzzle flare, light sources)
//
  FF_FULLBRIGHT = $8000; // flag in thing.frame
  FF_FRAMEMASK = $7fff;

const
  USE_GWND_AMMO_1 = 1;
  USE_GWND_AMMO_2 = 1;
  USE_CBOW_AMMO_1 = 1;
  USE_CBOW_AMMO_2 = 1;
  USE_BLSR_AMMO_1 = 1;
  USE_BLSR_AMMO_2 = 5;
  USE_SKRD_AMMO_1 = 1;
  USE_SKRD_AMMO_2 = 5;
  USE_PHRD_AMMO_1 = 1;
  USE_PHRD_AMMO_2 = 1;
  USE_MACE_AMMO_1 = 1;
  USE_MACE_AMMO_2 = 5;

type
  /// <summary>
  ///   What Heretic does in the weapon sprite code of p_pspr (issue #185, step 2f-3). The routines that
  ///   are the same in the games are in IdTech1\Base\p_pspr.pas; the weapons and what depends on the record of the player stay here
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TPspriteGameRules = class sealed
  public
    const
      WeaponAmmoUsePL1: array[0..Ord(NUMWEAPONS) - 1] of integer = (
        0,          // staff
        USE_GWND_AMMO_1,  // gold wand
        USE_CBOW_AMMO_1,  // crossbow
        USE_BLSR_AMMO_1,  // blaster
        USE_SKRD_AMMO_1,  // skull rod
        USE_PHRD_AMMO_1,  // phoenix rod
        USE_MACE_AMMO_1,  // mace
        0,          // gauntlets
        0          // beak
      );

      WeaponAmmoUsePL2: array[0..Ord(NUMWEAPONS) - 1] of integer = (
        0,          // staff
        USE_GWND_AMMO_2,  // gold wand
        USE_CBOW_AMMO_2,  // crossbow
        USE_BLSR_AMMO_2,  // blaster
        USE_SKRD_AMMO_2,  // skull rod
        USE_PHRD_AMMO_2,  // phoenix rod
        USE_MACE_AMMO_2,  // mace
        0,          // gauntlets
        0          // beak
      );
  public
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
  THereticWeaponActions = class sealed
  public
    //==============================================================================
    //
    // A_WeaponReady
    //
    //==============================================================================
    /// <summary>
    ///   Weapon ready frame: leaves the attack pose, plays staff and gauntlet idle sounds, handles weapon change or
    ///   fire input and bobs the weapon.
    /// </summary>
    class procedure A_WeaponReady(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BeakRaise
    //
    //==============================================================================
    /// <summary>
    ///   Raises the chicken beak to the top of the screen and returns it to its ready state for the current weapon
    ///   level.
    /// </summary>
    class procedure A_BeakRaise(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BeakAttackPL1
    //
    //==============================================================================
    /// <summary>
    ///   Chicken beak attack without Tome of Power: aims at melee range and hits for 1 to 4 damage with a beak puff.
    /// </summary>
    class procedure A_BeakAttackPL1(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BeakAttackPL2
    //
    //==============================================================================
    /// <summary>
    ///   Chicken beak attack with Tome of Power: aims at melee range and hits for HITDICE(4) damage with a beak puff.
    /// </summary>
    class procedure A_BeakAttackPL2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_StaffAttackPL1
    //
    //==============================================================================
    /// <summary>
    ///   Staff attack without Tome of Power: random angle jitter and 5 to 20 damage in melee range, with a staff hit
    ///   sound and turn toward the target.
    /// </summary>
    class procedure A_StaffAttackPL1(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_StaffAttackPL2
    //
    //==============================================================================
    /// <summary>
    ///   Powered staff attack: random angle jitter and 18 to 81 damage in melee range, with the powered puff and turn
    ///   toward the target.
    /// </summary>
    class procedure A_StaffAttackPL2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireBlasterPL1
    //
    //==============================================================================
    /// <summary>
    ///   Dragon Claw primary fire: uses blaster ammo, aims with bullet slope and fires an instant hit of HITDICE(4)
    ///   damage with a random spread.
    /// </summary>
    class procedure A_FireBlasterPL1(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireBlasterPL2
    //
    //==============================================================================
    /// <summary>
    ///   Dragon Claw powered fire: uses blaster ammo (reduced in deathmatch) and fires a blaster missile with a firing
    ///   sound.
    /// </summary>
    class procedure A_FireBlasterPL2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireGoldWandPL1
    //
    //==============================================================================
    /// <summary>
    ///   Elven Wand primary fire: uses wand ammo and fires an instant hit of 7 to 14 damage with a random angle spread.
    /// </summary>
    class procedure A_FireGoldWandPL1(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireGoldWandPL2
    //
    //==============================================================================
    /// <summary>
    ///   Elven Wand powered fire: uses ammo (less in deathmatch) and fires five bullet hits in a fan with 1d8-type
    ///   damage each.
    /// </summary>
    class procedure A_FireGoldWandPL2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireMacePL1B
    //
    //==============================================================================
    /// <summary>
    ///   Firestorm Mace special ball: spends ammo and launches a bouncing mace ball with momentum from the player's
    ///   view.
    /// </summary>
    class procedure A_FireMacePL1B(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireMacePL1
    //
    //==============================================================================
    /// <summary>
    ///   Firestorm Mace primary fire: sometimes fires the single ball variant, otherwise spends ammo and fires two mace
    ///   balls in a spread.
    /// </summary>
    class procedure A_FireMacePL1(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_MaceBallImpact
    //
    //==============================================================================
    /// <summary>
    ///   First impact of a mace ball: removes it if it lands in liquid, otherwise bounces it and shortens its life.
    /// </summary>
    class procedure A_MaceBallImpact(ball: Pmobj_t); static;

    //==============================================================================
    //
    // A_MacePL1Check
    //
    //==============================================================================
    /// <summary>
    ///   Reduces the mace ball counter by 4 each tic and, when it runs out, removes gravity and speeds the ball up.
    /// </summary>
    class procedure A_MacePL1Check(ball: Pmobj_t); static;

    //==============================================================================
    //
    // A_MaceBallImpact2
    //
    //==============================================================================
    /// <summary>
    ///   Impact of a powered mace ball: removes it if it lands in liquid, otherwise bounces it and spawns smaller balls
    ///   on a hit.
    /// </summary>
    class procedure A_MaceBallImpact2(ball: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireMacePL2
    //
    //==============================================================================
    /// <summary>
    ///   Firestorm Mace powered fire: spends ammo (less in deathmatch) and fires the large mace missile, aimed at the
    ///   current target.
    /// </summary>
    class procedure A_FireMacePL2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_DeathBallImpact
    //
    //==============================================================================
    /// <summary>
    ///   Impact of the powered mace ball: removes it in liquid, otherwise bounces it or explodes it, aiming at nearby
    ///   targets.
    /// </summary>
    class procedure A_DeathBallImpact(ball: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnRippers
    //
    //==============================================================================
    /// <summary>
    ///   Spawns eight ripper projectiles around the actor at 45 degree steps, owned by the actor's target.
    /// </summary>
    class procedure A_SpawnRippers(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireCrossbowPL1
    //
    //==============================================================================
    /// <summary>
    ///   Ethereal Crossbow primary fire: uses ammo and fires one bolt and two angled bolts at a small angle on each
    ///   side.
    /// </summary>
    class procedure A_FireCrossbowPL1(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireCrossbowPL2
    //
    //==============================================================================
    /// <summary>
    ///   Ethereal Crossbow powered fire: uses ammo (less in deathmatch) and fires a bolt plus four angled bolts.
    /// </summary>
    class procedure A_FireCrossbowPL2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BoltSpark
    //
    //==============================================================================
    /// <summary>With a random chance spawns a spark near the crossbow bolt with a small random offset.</summary>
    class procedure A_BoltSpark(bolt: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireSkullRodPL1
    //
    //==============================================================================
    /// <summary>
    ///   Hellstaff primary fire: needs and uses skull rod ammo, fires a rune missile and randomly starts it from a
    ///   flipped state.
    /// </summary>
    class procedure A_FireSkullRodPL1(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireSkullRodPL2
    //
    //==============================================================================
    /// <summary>
    ///   Hellstaff powered fire: uses ammo (less in deathmatch) and fires the seeking rain-maker missile.
    /// </summary>
    class procedure A_FireSkullRodPL2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_SkullRodPL2Seek
    //
    //==============================================================================
    /// <summary>
    ///   Makes the powered Hellstaff missile home in on its target, turning up to 10 to 30 degrees per tic.
    /// </summary>
    class procedure A_SkullRodPL2Seek(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddPlayerRain
    //
    //==============================================================================
    /// <summary>
    ///   Registers the rain-maker as the active one for its player, removing an older one so only one rain storm runs
    ///   per player.
    /// </summary>
    class procedure A_AddPlayerRain(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkullRodStorm
    //
    //==============================================================================
    /// <summary>
    ///   Rain storm of the powered Hellstaff: counts down its life, then spawns rain drops at random positions near the
    ///   player.
    /// </summary>
    class procedure A_SkullRodStorm(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RainImpact
    //
    //==============================================================================
    /// <summary>
    ///   Rain drop frame: in the air it switches to the air impact state, otherwise it sometimes splashes on the floor.
    /// </summary>
    class procedure A_RainImpact(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HideInCeiling
    //
    //==============================================================================
    /// <summary>Moves the actor to just below the ceiling so it stays hidden there.</summary>
    class procedure A_HideInCeiling(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FirePhoenixPL1
    //
    //==============================================================================
    /// <summary>Phoenix Rod primary fire: uses ammo, fires a phoenix missile and pushes the player backwards.</summary>
    class procedure A_FirePhoenixPL1(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_PhoenixPuff
    //
    //==============================================================================
    /// <summary>
    ///   Phoenix missile trail: homes in on the target and spawns two puffs drifting to the sides of its path.
    /// </summary>
    class procedure A_PhoenixPuff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InitPhoenixPL2
    //
    //==============================================================================
    /// <summary>
    ///   Starts the powered Phoenix Rod flame thrower by setting the player's flame counter to FLAME_THROWER_TICS.
    /// </summary>
    class procedure A_InitPhoenixPL2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FirePhoenixPL2
    //
    //==============================================================================
    /// <summary>
    ///   Powered Phoenix Rod flame thrower tick: counts down flame time, ends the attack when it runs out, otherwise
    ///   fires a flame missile.
    /// </summary>
    class procedure A_FirePhoenixPL2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_ShutdownPhoenixPL2
    //
    //==============================================================================
    /// <summary>Ends the powered flame thrower and charges the phoenix rod ammo for it.</summary>
    class procedure A_ShutdownPhoenixPL2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FlameEnd
    //
    //==============================================================================
    /// <summary>Gives a dying flame a small upward momentum.</summary>
    class procedure A_FlameEnd(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatPuff
    //
    //==============================================================================
    /// <summary>Gives a puff upward momentum so it floats up.</summary>
    class procedure A_FloatPuff(puff: Pmobj_t); static;

    //==============================================================================
    //
    // A_GauntletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Gauntlets attack: shakes the weapon sprite, hits in melee range for 1d2-type damage (more with the Tome) and
    ///   drains health into the player.
    /// </summary>
    class procedure A_GauntletAttack(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BeakReady
    //
    //==============================================================================
    /// <summary>
    ///   Chicken weapon ready frame: starts the beak attack when fire is pressed, otherwise lets the beak bob.
    /// </summary>
    class procedure A_BeakReady(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_UpdateBeak
    //
    //==============================================================================
    /// <summary>Sets the beak sprite height from the player's chicken peck counter so it pecks down and up.</summary>
    class procedure P_UpdateBeak(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_PostChickenWeapon
    //
    //==============================================================================
    /// <summary>
    ///   After the player turns back from a chicken, selects the given weapon as ready and lowers it to the bottom of
    ///   the screen.
    /// </summary>
    class procedure P_PostChickenWeapon(player: Pplayer_t; weapon: weapontype_t); static;

    //==============================================================================
    //
    // P_OpenWeapons
    //
    //==============================================================================
    /// <summary>Starts a level's weapon setup by resetting the list of mace spots.</summary>
    class procedure P_OpenWeapons; static;

    //==============================================================================
    //
    // P_CloseWeapons
    //
    //==============================================================================
    /// <summary>
    ///   Ends the level's weapon setup: if mace spots exist, spawns one Firestorm Mace at a random spot (not always in
    ///   deathmatch).
    /// </summary>
    class procedure P_CloseWeapons; static;

    //==============================================================================
    //
    // P_RepositionMace
    //
    //==============================================================================
    /// <summary>
    ///   Moves a mace thing to a randomly chosen mace spot and updates its position and floor and ceiling.
    /// </summary>
    class procedure P_RepositionMace(mo: Pmobj_t); static;

    //==============================================================================
    //
    // P_AddMaceSpot
    //
    //==============================================================================
    /// <summary>
    ///   Stores a possible mace location from the map thing; raises an error when there are too many spots.
    /// </summary>
    class procedure P_AddMaceSpot(mthing: Pmapthing_t); static;

    //==============================================================================
    //
    // P_ActivateBeak
    //
    //==============================================================================
    /// <summary>Switches the player to the chicken beak as ready weapon and starts its ready animation.</summary>
    class procedure P_ActivateBeak(player: Pplayer_t); static;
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
    // P_CheckAmmo
    //
    //==============================================================================
    /// <summary>
    ///   Checks that the player has ammo for the ready weapon at the current power level; if not, selects another
    ///   weapon and returns False.
    /// </summary>
    class function P_CheckAmmo(player: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_BringUpWeapon
    // Starts bringing the pending weapon up from the bottom of the screen
    //
    //==============================================================================
    /// <summary>
    ///   Starts raising the pending weapon: plays the gauntlet sound if needed and sets its raise state for the current
    ///   weapon power level.
    /// </summary>
    class procedure P_BringUpWeapon(player: Pplayer_t); static;

    //==============================================================================
    //
    // P_FireWeapon
    //
    //==============================================================================
    /// <summary>
    ///   Starts the attack of the ready weapon if there is ammo: sets the player attack pose and the weapon's attack
    ///   state for the weapon level.
    /// </summary>
    class procedure P_FireWeapon(player: Pplayer_t); static;
  end;


implementation

uses
  p_pspr,
  d_delphi,
  g_game,
  i_system,
  p_user,
  DelphiDoom.Engine.World.UserRules,
  DelphiDoom.Engine.World.PlayerArtifacts,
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
  p_common,
  p_local,
  p_tick,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_map,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_maputl,
  r_main,
  r_defs,
  s_sound,
// Data.
  sounddata;

const
  FLAME_THROWER_TICS = 10 * TICRATE;
  MAGIC_JUNK = 1234;

const
  MAX_MACE_SPOTS = 8;

type
  macespot_t = record
    x, y: fixed_t;
  end;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TPspriteRulesData = class sealed
  public
    class var
      MaceSpotCount: integer;
      MaceSpots: array[0..MAX_MACE_SPOTS - 1] of macespot_t;
  end;

//---------------------------------------------------------------------------
//
// PROC P_OpenWeapons
//
// Called at level load before things are loaded.
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.P_OpenWeapons;
begin
  TPspriteRulesData.MaceSpotCount := 0;
end;

//---------------------------------------------------------------------------
//
// PROC P_AddMaceSpot
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.P_AddMaceSpot(mthing: Pmapthing_t);
begin
  if TPspriteRulesData.MaceSpotCount = MAX_MACE_SPOTS then
    I_Error('P_AddMaceSpot: Too many mace spots: %d.', [TPspriteRulesData.MaceSpotCount]);

  TPspriteRulesData.MaceSpots[TPspriteRulesData.MaceSpotCount].x := mthing.x * FRACUNIT;
  TPspriteRulesData.MaceSpots[TPspriteRulesData.MaceSpotCount].y := mthing.y * FRACUNIT;
  inc(TPspriteRulesData.MaceSpotCount);
end;

//---------------------------------------------------------------------------
//
// PROC P_RepositionMace
//
// Chooses the next spot to place the mace.
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.P_RepositionMace(mo: Pmobj_t);
var
  spot: integer;
  ss: Psubsector_t;
begin
  TMapUtilRoutines.P_UnsetThingPosition(mo);
  spot := TEngineRandomRoutines.P_Random mod TPspriteRulesData.MaceSpotCount;
  mo.x := TPspriteRulesData.MaceSpots[spot].x;
  mo.y := TPspriteRulesData.MaceSpots[spot].y;
  ss := TRendererMain.R_PointInSubsector(mo.x, mo.y);
  mo.z := ss.sector.floorheight;
  mo.floorz := mo.z;
  mo.ceilingz := ss.sector.ceilingheight;
  TMapUtilRoutines.P_SetThingPosition(mo);
end;

//---------------------------------------------------------------------------
//
// PROC P_CloseWeapons
//
// Called at level load after things are loaded.
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.P_CloseWeapons;
var
  spot: integer;
begin
  if TPspriteRulesData.MaceSpotCount = 0 then // No maces placed
    exit;

  if (TGameSession.DeathMatch <> 0) and (TEngineRandomRoutines.P_Random < 64) then
  begin // Sometimes doesn't show up if not in deathmatch
    exit;
  end;

  spot := TEngineRandomRoutines.P_Random mod TPspriteRulesData.MaceSpotCount;
  TMobjBaseRoutines.P_SpawnMobj(TPspriteRulesData.MaceSpots[spot].x, TPspriteRulesData.MaceSpots[spot].y, ONFLOORZ, Ord(MT_WMACE));
end;

//==============================================================================
//
// P_BringUpWeapon
// Starts bringing the pending weapon up
// from the bottom of the screen.
// Uses player
//
//==============================================================================
class procedure TWeaponBaseActions.P_BringUpWeapon(player: Pplayer_t);
var
  newstate: statenum_t;
begin
  if player.pendingweapon = wp_nochange then
    player.pendingweapon := player.readyweapon;

  if player.pendingweapon = wp_gauntlets then
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_gntact));

  if player.powers[Ord(pw_weaponlevel2)] <> 0 then
    newstate := statenum_t(TPspriteHState.wpnlev2info[Ord(player.pendingweapon)].upstate)
  else
    newstate := statenum_t(TPspriteHState.wpnlev1info[Ord(player.pendingweapon)].upstate);

  player.pendingweapon := wp_nochange;
  player.psprites[Ord(ps_weapon)].sy := WEAPONBOTTOM;

  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), newstate);
end;

//==============================================================================
//
// P_CheckAmmo
// Returns true if there is enough ammo to shoot.
// If not, selects the next weapon to use.
//
//==============================================================================
class function TWeaponBaseActions.P_CheckAmmo(player: Pplayer_t): boolean;
var
  ammo: ammotype_t;
  count: integer;
  ammouse: PIntegerArray;
begin
  ammo := TPspriteHState.wpnlev1info[Ord(player.readyweapon)].ammo;

  if (player.powers[Ord(pw_weaponlevel2)] <> 0) and (TGameSession.DeathMatch = 0) then
    ammoUse := @TPspriteGameRules.WeaponAmmoUsePL2
  else
    ammoUse := @TPspriteGameRules.WeaponAmmoUsePL1;

  count := ammoUse[Ord(player.readyweapon)];
  if (ammo = am_noammo) or (player.ammo[Ord(ammo)] >= count) then
  begin
    result := true;
    exit;
  end;

  // out of ammo, pick a weapon to change to
  repeat
    if (player.weaponowned[Ord(wp_skullrod)] <> 0) and
      (player.ammo[Ord(am_skullrod)] > ammoUse[Ord(wp_skullrod)]) then
    begin
      player.pendingweapon := wp_skullrod;
    end
    else if (player.weaponowned[Ord(wp_blaster)] <> 0) and
            (player.ammo[Ord(am_blaster)] > ammoUse[Ord(wp_blaster)]) then
    begin
      player.pendingweapon := wp_blaster;
    end
    else if (player.weaponowned[Ord(wp_crossbow)] <> 0) and
            (player.ammo[Ord(am_crossbow)] > ammoUse[Ord(wp_crossbow)]) then
    begin
      player.pendingweapon := wp_crossbow;
    end
    else if (player.weaponowned[Ord(wp_mace)] <> 0) and
            (player.ammo[Ord(am_mace)] > ammoUse[Ord(wp_mace)]) then
    begin
      player.pendingweapon := wp_mace;
    end
    else if player.ammo[Ord(am_goldwand)] > ammoUse[Ord(wp_goldwand)] then
    begin
      player.pendingweapon := wp_goldwand;
    end
    else if player.weaponowned[Ord(wp_gauntlets)] <> 0 then
    begin
      player.pendingweapon := wp_gauntlets;
    end
    else if (player.weaponowned[Ord(wp_phoenixrod)] <> 0) and
            (player.ammo[Ord(am_phoenixrod)] > ammoUse[Ord(wp_phoenixrod)]) then
    begin
      player.pendingweapon := wp_phoenixrod;
    end
    else
    begin
      player.pendingweapon := wp_staff;
    end;
  until player.pendingweapon <> wp_nochange;

  if player.powers[Ord(pw_weaponlevel2)] <> 0 then
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), statenum_t(TPspriteHState.wpnlev2info[Ord(player.readyweapon)].downstate))
  else
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon),  statenum_t(TPspriteHState.wpnlev1info[Ord(player.readyweapon)].downstate));

  result := false;
end;

//==============================================================================
//
// P_FireWeapon.
//
//==============================================================================
class procedure TWeaponBaseActions.P_FireWeapon(player: Pplayer_t);
var
  newstate: statenum_t;
  weaponinfo: Pweaponinfo_tArray;
begin
  if P_CheckAmmo(player) then
  begin
    TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_ATK2);
    if player.powers[Ord(pw_weaponlevel2)] <> 0 then
      weaponinfo := @TPspriteHState.wpnlev2info
    else
      weaponinfo := @TPspriteHState.wpnlev1info;
    if player.refire <> 0 then
      newstate := statenum_t(weaponinfo[Ord(player.readyweapon)].holdatkstate)
    else
      newstate := statenum_t(weaponinfo[Ord(player.readyweapon)].atkstate);
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), newstate);
    TEnemyBaseRoutines.P_NoiseAlert(player.mo, player.mo);
    if (player.readyweapon = wp_gauntlets) and (player.refire = 0) then
     // Play the sound for the initial gauntlet attack
      TSoundRoutines.S_StartSound(player.mo, Ord(sfx_gntuse));
  end;
end;

//==============================================================================
//
// A_WeaponReady
// The player can fire the weapon
// or change to another weapon at this time.
// Follows after getting weapon up,
// or after previous attack/fire sequence.
//
//==============================================================================
class procedure THereticWeaponActions.A_WeaponReady(player: Pplayer_t; psp: Ppspdef_t);
var
  newstate: statenum_t;
  angle: integer;
begin
  // get out of attack state
  if (player.mo.state = @TInfoRoutines.states[Ord(S_PLAY_ATK1)]) or
     (player.mo.state = @TInfoRoutines.states[Ord(S_PLAY_ATK2)]) then
    TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY);

  // Check for staff PL2 active sound
  if (player.readyweapon = wp_staff) and
     (psp.state = @TInfoRoutines.states[Ord(S_STAFFREADY2_1)]) then
    if TEngineRandomRoutines.P_Random < 128 then
      TSoundRoutines.S_StartSound(player.mo, Ord(sfx_stfcrk));

  // check for change
  //  if player is dead, put the weapon away
  if (player.pendingweapon <> wp_nochange) or (player.health = 0) then
  begin
    // change weapon
    //  (pending weapon should allready be validated)
    if player.powers[Ord(pw_weaponlevel2)] <> 0 then
      newstate := statenum_t(TPspriteHState.wpnlev2info[Ord(player.readyweapon)].downstate)
    else
      newstate := statenum_t(TPspriteHState.wpnlev1info[Ord(player.readyweapon)].downstate);
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), newstate);
    exit;
  end;

  // check for fire
  //  the missile launcher and bfg do not auto fire
  if player.cmd.buttons and BT_ATTACK <> 0 then
  begin
    if not player.attackdown or
       (player.readyweapon <> wp_phoenixrod) then
    begin
      player.attackdown := true;
      TWeaponBaseActions.P_FireWeapon(player);
      exit;
    end;
  end
  else
    player.attackdown := false;

  // bob the weapon based on movement speed
  angle := (128 * TTickState.LevelTime) and FINEMASK;
  psp.sx := FRACUNIT + TEngineFixedRoutines.FixedMul(player.bob, TEngineTableRoutines.finecosine[angle]);
  angle := angle and (FINEANGLES div 2 - 1);
  psp.sy := WEAPONTOP + TEngineFixedRoutines.FixedMul(player.bob, TEngineTableRoutines.finesine[angle]);
end;

//---------------------------------------------------------------------------
//
// PROC A_BeakRaise
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_BeakRaise(player: Pplayer_t; psp: Ppspdef_t);
begin
  psp.sy := WEAPONTOP;
  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), statenum_t(TPspriteHState.wpnlev1info[Ord(player.readyweapon)].readystate));
end;

//****************************************************************************
//
// WEAPON ATTACKS
//
//****************************************************************************

//----------------------------------------------------------------------------
//
// PROC A_BeakAttackPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_BeakAttackPL1(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  damage: integer;
  slope: integer;
  mrange: integer;
begin
  damage := 1 + (TEngineRandomRoutines.P_Random and 3);
  angle := player.mo.angle;
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange);
  TMobjRoutines.PuffType := MT_BEAKPUFF;
  TMapBaseRoutines.P_LineAttack(player.mo, angle, mrange, slope, damage);
  if TMapAim.LineTarget <> nil then
  begin
    player.mo.angle := TRendererMain.R_PointToAngle2(player.mo.x, player.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  end;
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_chicpk1) + (TEngineRandomRoutines.P_Random mod 3));
  player.chickenPeck := 12;
  psp.tics := psp.tics - TEngineRandomRoutines.P_Random and 7;
end;

//----------------------------------------------------------------------------
//
// PROC A_BeakAttackPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_BeakAttackPL2(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  damage: integer;
  slope: integer;
  mrange: integer;
begin
  damage := TEngineMapBlockRoutines.HITDICE(4);
  angle := player.mo.angle;
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange);
  TMobjRoutines.PuffType := MT_BEAKPUFF;
  TMapBaseRoutines.P_LineAttack(player.mo, angle, mrange, slope, damage);
  if TMapAim.LineTarget <> nil then
    player.mo.angle := TRendererMain.R_PointToAngle2(player.mo.x,  player.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_chicpk1) + (TEngineRandomRoutines.P_Random mod 3));
  player.chickenPeck := 12;
  psp.tics := psp.tics - TEngineRandomRoutines.P_Random and 3;
end;

//----------------------------------------------------------------------------
//
// PROC A_StaffAttackPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_StaffAttackPL1(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  damage: integer;
  slope: integer;
  mrange: integer;
begin
  damage := 5 + (TEngineRandomRoutines.P_Random and 15);
  angle := player.mo.angle;
  angle := angle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $40000);
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange);
  TMobjRoutines.PuffType := MT_STAFFPUFF;
  TMapBaseRoutines.P_LineAttack(player.mo, angle, mrange, slope, damage);
  if TMapAim.LineTarget <> nil then
  begin
    //S_StartSound(player.mo, sfx_stfhit);
    // turn to face target
    player.mo.angle := TRendererMain.R_PointToAngle2(player.mo.x, player.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_StaffAttackPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_StaffAttackPL2(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  damage: integer;
  slope: integer;
  mrange: integer;
begin
  // P_inter.c:P_DamageMobj handles target momentums
  damage := 18 + (TEngineRandomRoutines.P_Random and 63);
  angle := player.mo.angle;
  angle := angle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $40000);
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange);
  TMobjRoutines.PuffType := MT_STAFFPUFF2;
  TMapBaseRoutines.P_LineAttack(player.mo, angle, mrange, slope, damage);
  if TMapAim.LineTarget <> nil then
  begin
    //S_StartSound(player.mo, sfx_stfpow);
    // turn to face target
    player.mo.angle := TRendererMain.R_PointToAngle2(player.mo.x, player.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_FireBlasterPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireBlasterPL1(player: Pplayer_t; psp: Ppspdef_t);
var
  mo: Pmobj_t;
  angle: angle_t;
  damage: integer;
begin
  mo := player.mo;
  TSoundRoutines.S_StartSound(mo, Ord(sfx_gldhit));
  player.ammo[Ord(am_blaster)] := player.ammo[Ord(am_blaster)] - USE_BLSR_AMMO_1;
  TCommonAttackActions.P_BulletSlope(mo);
  damage := TEngineMapBlockRoutines.HITDICE(4);
  angle := mo.angle;
  if player.refire <> 0 then
    angle := angle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $40000);

  TMobjRoutines.PuffType := MT_BLASTERPUFF1;
  TMapBaseRoutines.P_LineAttack(mo, angle, MISSILERANGE, TCommonAttackActions.bulletslope, damage);
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_blssht));
end;

//----------------------------------------------------------------------------
//
// PROC A_FireBlasterPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireBlasterPL2(player: Pplayer_t; psp: Ppspdef_t);
var
  mo: Pmobj_t;
begin
  if TGameSession.DeathMatch <> 0 then
    player.ammo[Ord(am_blaster)] := player.ammo[Ord(am_blaster)] - USE_BLSR_AMMO_1
  else
    player.ammo[Ord(am_blaster)] := player.ammo[Ord(am_blaster)] - USE_BLSR_AMMO_2;

  mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_BLASTERFX1));

  if mo <> nil then
    mo.thinker._function.acp2 := @TMobjRoutines.P_BlasterMobjThinker;

  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_blssht));
end;

//----------------------------------------------------------------------------
//
// PROC A_FireGoldWandPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireGoldWandPL1(player: Pplayer_t; psp: Ppspdef_t);
var
  mo: Pmobj_t;
  angle: angle_t;
  damage: integer;
begin
  mo := player.mo;
  player.ammo[Ord(am_goldwand)] := player.ammo[Ord(am_goldwand)] - USE_GWND_AMMO_1;
  TCommonAttackActions.P_BulletSlope(mo);
  damage := 7 + (TEngineRandomRoutines.P_Random and 7);
  angle := mo.angle;
  if player.refire <> 0 then
    angle := angle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $40000);
  TMobjRoutines.PuffType := MT_GOLDWANDPUFF1;
  TMapBaseRoutines.P_LineAttack(mo, angle, MISSILERANGE, TCommonAttackActions.bulletslope, damage);
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_gldhit));
end;

//----------------------------------------------------------------------------
//
// PROC A_FireGoldWandPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireGoldWandPL2(player: Pplayer_t; psp: Ppspdef_t);
var
  i: integer;
  mo: Pmobj_t;
  angle: angle_t;
  damage: integer;
  momz: fixed_t;
begin
  mo := player.mo;
  if TGameSession.DeathMatch <> 0 then
    player.ammo[Ord(am_goldwand)] := player.ammo[Ord(am_goldwand)] - USE_GWND_AMMO_1
  else
    player.ammo[Ord(am_goldwand)] := player.ammo[Ord(am_goldwand)] - USE_GWND_AMMO_2;
  TMobjRoutines.PuffType := MT_GOLDWANDPUFF2;
  TCommonAttackActions.P_BulletSlope(mo);
  momz := TEngineFixedRoutines.FixedMul(TInfoRoutines.mobjinfo[Ord(MT_GOLDWANDFX2)].speed, TCommonAttackActions.bulletslope);
  TMobjRoutines.P_SpawnMissileAngle(mo, Ord(MT_GOLDWANDFX2), mo.angle - (ANG45 div 8), momz);
  TMobjRoutines.P_SpawnMissileAngle(mo, Ord(MT_GOLDWANDFX2), mo.angle + (ANG45 div 8), momz);
  angle := mo.angle - (ANG45 div 8);
  for i := 0 to 4 do
  begin
    damage := 1 + (TEngineRandomRoutines.P_Random and 7);
    TMapBaseRoutines.P_LineAttack(mo, angle, MISSILERANGE, TCommonAttackActions.bulletslope, damage);
    angle := angle + ((ANG45 div 8) * 2) div 4;
  end;
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_gldhit));
end;

//----------------------------------------------------------------------------
//
// PROC A_FireMacePL1B
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireMacePL1B(player: Pplayer_t; psp: Ppspdef_t);
var
  pmo: Pmobj_t;
  ball: Pmobj_t;
  angle: angle_t;
begin
  if player.ammo[Ord(am_mace)] < USE_MACE_AMMO_1 then
    exit;

  player.ammo[Ord(am_mace)] := player.ammo[Ord(am_mace)] - USE_MACE_AMMO_1;
  pmo := player.mo;

  if pmo.flags2 and MF2_FEETARECLIPPED <> 0 then
    ball := TMobjBaseRoutines.P_SpawnMobj(pmo.x, pmo.y, pmo.z + 28 * FRACUNIT - FOOTCLIPSIZE, Ord(MT_MACEFX2))
  else
    ball := TMobjBaseRoutines.P_SpawnMobj(pmo.x, pmo.y, pmo.z + 28 * FRACUNIT, Ord(MT_MACEFX2));

  ball.momz := 2 * FRACUNIT + player.lookdir * 2048;
  angle := pmo.angle;
  ball.target := pmo;
  ball.angle := angle;
  ball.z := ball.z + player.lookdir * 4096;
  angle := angle shr ANGLETOFINESHIFT;
  ball.momx := (pmo.momx div 2) + TEngineFixedRoutines.FixedMul(ball.info.speed, TEngineTableRoutines.finecosine[angle]);
  ball.momy := (pmo.momy div 2) + TEngineFixedRoutines.FixedMul(ball.info.speed, TEngineTableRoutines.finesine[angle]);
  TSoundRoutines.S_StartSound(ball, Ord(sfx_lobsht));
  TMobjBaseRoutines.P_CheckMissileSpawn(ball);
end;

//----------------------------------------------------------------------------
//
// PROC A_FireMacePL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireMacePL1(player: Pplayer_t; psp: Ppspdef_t);
var
  ball: Pmobj_t;
begin
  if TEngineRandomRoutines.P_Random < 28 then
  begin
    A_FireMacePL1B(player, psp);
    exit;
  end;

  if player.ammo[Ord(am_mace)] < USE_MACE_AMMO_1 then
    exit;

  player.ammo[Ord(am_mace)] := player.ammo[Ord(am_mace)] - USE_MACE_AMMO_1;
  psp.sx := ((TEngineRandomRoutines.P_Random and 3) - 2) * FRACUNIT;
  psp.sy := WEAPONTOP + (TEngineRandomRoutines.P_Random and 3) * FRACUNIT;
  ball := TMobjRoutines.P_SPMAngle(player.mo, Ord(MT_MACEFX1), player.mo.angle + Cardinal(((TEngineRandomRoutines.P_Random and 7) - 4) * $1000000));
  if ball <> nil then
    ball.special1 := 16; // tics till dropoff
end;

//----------------------------------------------------------------------------
//
// PROC A_MacePL1Check
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_MacePL1Check(ball: Pmobj_t);
var
  angle: angle_t;
begin
  if ball.special1 = 0 then
    exit;

  ball.special1 := ball.special1 - 4;
  if ball.special1 > 0 then
    exit;

  ball.special1 := 0;
  ball.flags2 := ball.flags2 or MF2_LOGRAV;
  angle := ball.angle shr ANGLETOFINESHIFT;
  ball.momx := TEngineFixedRoutines.FixedMul(7 * FRACUNIT, TEngineTableRoutines.finecosine[angle]);
  ball.momy := TEngineFixedRoutines.FixedMul(7 * FRACUNIT, TEngineTableRoutines.finesine[angle]);
  ball.momz := ball.momz div 2;
end;

//----------------------------------------------------------------------------
//
// PROC A_MaceBallImpact
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_MaceBallImpact(ball: Pmobj_t);
begin
  if (ball.z <= ball.floorz) and (TMobjBaseRoutines.P_HitFloor(ball) <> FLOOR_SOLID) then
  begin // Landed in some sort of liquid
    TMobjBaseRoutines.P_RemoveMobj(ball);
    exit;
  end;

  if (ball.health <> MAGIC_JUNK) and (ball.z <= ball.floorz) and (ball.momz <> 0) then
  begin // Bounce
    ball.health := MAGIC_JUNK;
    ball.momz := (ball.momz * 192) div 256;
    ball.flags2 := ball.flags2 and not MF2_FLOORBOUNCE;
    TMobjBaseRoutines.P_SetMobjState(ball, statenum_t(ball.info.spawnstate));
    TSoundRoutines.S_StartSound(ball, Ord(sfx_bounce));
  end
  else
  begin // Explode
    ball.flags := ball.flags or MF_NOGRAVITY;
    ball.flags2 := ball.flags2 and not MF2_LOGRAV;
    TSoundRoutines.S_StartSound(ball, Ord(sfx_lobhit));
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_MaceBallImpact2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_MaceBallImpact2(ball: Pmobj_t);
var
  tiny: Pmobj_t;
  angle: angle_t;
begin
  if (ball.z <= ball.floorz) and (TMobjBaseRoutines.P_HitFloor(ball) <> FLOOR_SOLID) then
  begin // Landed in some sort of liquid
    TMobjBaseRoutines.P_RemoveMobj(ball);
    exit;
  end;

  if (ball.z <> ball.floorz) or (ball.momz < 2 * FRACUNIT) then
  begin // Explode
    ball.momx := 0;
    ball.momy := 0;
    ball.momz := 0;
    ball.flags := ball.flags or MF_NOGRAVITY;
    ball.flags2 := ball.flags2 and not (MF2_LOGRAV or MF2_FLOORBOUNCE);
  end
  else
  begin // Bounce
    ball.momz := (ball.momz * 192) div 256;
    TMobjBaseRoutines.P_SetMobjState(ball, statenum_t(ball.info.spawnstate));

    tiny := TMobjBaseRoutines.P_SpawnMobj(ball.x, ball.y, ball.z, Ord(MT_MACEFX3));
    angle := ball.angle + ANG90;
    tiny.target := ball.target;
    tiny.angle := angle;
    angle := angle shr ANGLETOFINESHIFT;
    tiny.momx := (ball.momx div 2) + TEngineFixedRoutines.FixedMul(ball.momz - FRACUNIT, TEngineTableRoutines.finecosine[angle]);
    tiny.momy := (ball.momy div 2) + TEngineFixedRoutines.FixedMul(ball.momz - FRACUNIT, TEngineTableRoutines.finesine[angle]);
    tiny.momz := ball.momz;
    TMobjBaseRoutines.P_CheckMissileSpawn(tiny);

    tiny := TMobjBaseRoutines.P_SpawnMobj(ball.x, ball.y, ball.z, Ord(MT_MACEFX3));
    angle := ball.angle - ANG90;
    tiny.target := ball.target;
    tiny.angle := angle;
    angle := angle shr ANGLETOFINESHIFT;
    tiny.momx := (ball.momx div 2) + TEngineFixedRoutines.FixedMul(ball.momz - FRACUNIT, TEngineTableRoutines.finecosine[angle]);
    tiny.momy := (ball.momy div 2) + TEngineFixedRoutines.FixedMul(ball.momz - FRACUNIT, TEngineTableRoutines.finesine[angle]);
    tiny.momz := ball.momz;
    TMobjBaseRoutines.P_CheckMissileSpawn(tiny);
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_FireMacePL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireMacePL2(player: Pplayer_t; psp: Ppspdef_t);
var
  mo: Pmobj_t;
begin
  if TGameSession.DeathMatch <> 0 then
    player.ammo[Ord(am_mace)] := player.ammo[Ord(am_mace)] - USE_MACE_AMMO_1
  else
    player.ammo[Ord(am_mace)] := player.ammo[Ord(am_mace)] - USE_MACE_AMMO_2;

  mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_MACEFX4));
  if mo <> nil then
  begin
    mo.momx := mo.momx + player.mo.momx;
    mo.momy := mo.momy + player.mo.momy;
    mo.momz := 2 * FRACUNIT + (player.lookdir * 2048);
    if TMapAim.LineTarget <> nil then
      mo.special1 := NativeInt(TMapAim.LineTarget);
  end;
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_lobsht));
end;

//----------------------------------------------------------------------------
//
// PROC A_DeathBallImpact
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_DeathBallImpact(ball: Pmobj_t);
var
  i: integer;
  target: Pmobj_t;
  angle: angle_t;
  newAngle: boolean;
begin
  if (ball.z <= ball.floorz) and (TMobjBaseRoutines.P_HitFloor(ball) <> FLOOR_SOLID) then
  begin // Landed in some sort of liquid
    TMobjBaseRoutines.P_RemoveMobj(ball);
    exit;
  end;

  if (ball.z <= ball.floorz) and (ball.momz <> 0) then
  begin // Bounce
    newAngle := false;
    angle := 0;
    target := Pmobj_t(ball.special1);
    if target <> nil then
    begin
      if target.flags and MF_SHOOTABLE = 0 then
      begin // Target died
        ball.special1 := 0;
      end
      else
      begin // Seek
        angle := TRendererMain.R_PointToAngle2(ball.x, ball.y, target.x, target.y);
        newAngle := true;
      end;
    end
    else
    begin // Find new target
      for i := 0 to 15 do
      begin
        TMapBaseRoutines.P_AimLineAttack(ball, angle, 10 * 64 * FRACUNIT);
        if (TMapAim.LineTarget <> nil) and (ball.target <> TMapAim.LineTarget) then
        begin
          ball.special1 := NativeInt(TMapAim.LineTarget);
          angle := TRendererMain.R_PointToAngle2(ball.x, ball.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
          newAngle := true;
          break;
        end;
        angle := angle + ANG45 div 2;
      end
    end;
    if newAngle then
    begin
      ball.angle := angle;
      angle := angle shr ANGLETOFINESHIFT;
      ball.momx := TEngineFixedRoutines.FixedMul(ball.info.speed, TEngineTableRoutines.finecosine[angle]);
      ball.momy := TEngineFixedRoutines.FixedMul(ball.info.speed, TEngineTableRoutines.finesine[angle]);
    end;
    TMobjBaseRoutines.P_SetMobjState(ball, statenum_t(ball.info.spawnstate));
    TSoundRoutines.S_StartSound(ball, Ord(sfx_pstop));
  end
  else
  begin // Explode
    ball.flags := ball.flags or MF_NOGRAVITY;
    ball.flags2 := ball.flags2 and not MF2_LOGRAV;
    TSoundRoutines.S_StartSound(ball, Ord(sfx_phohit));
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_SpawnRippers
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_SpawnRippers(actor: Pmobj_t);
var
  i: integer;
  angle: angle_t;
  ripper: Pmobj_t;
begin
  for i := 0 to 7 do
  begin
    ripper := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_RIPPER));
    angle := i * ANG45;
    ripper.target := actor.target;
    ripper.angle := angle;
    angle := angle shr ANGLETOFINESHIFT;
    ripper.momx := TEngineFixedRoutines.FixedMul(ripper.info.speed, TEngineTableRoutines.finecosine[angle]);
    ripper.momy := TEngineFixedRoutines.FixedMul(ripper.info.speed, TEngineTableRoutines.finesine[angle]);
    TMobjBaseRoutines.P_CheckMissileSpawn(ripper);
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_FireCrossbowPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireCrossbowPL1(player: Pplayer_t; psp: Ppspdef_t);
var
  pmo: Pmobj_t;
begin
  pmo := player.mo;
  player.ammo[Ord(am_crossbow)] := player.ammo[Ord(am_crossbow)] - USE_CBOW_AMMO_1;
  TMobjBaseRoutines.P_SpawnPlayerMissile(pmo, Ord(MT_CRBOWFX1));
  TMobjRoutines.P_SPMAngle(pmo, Ord(MT_CRBOWFX3), pmo.angle - (ANG45 div 10));
  TMobjRoutines.P_SPMAngle(pmo, Ord(MT_CRBOWFX3), pmo.angle + (ANG45 div 10));
end;

//----------------------------------------------------------------------------
//
// PROC A_FireCrossbowPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireCrossbowPL2(player: Pplayer_t; psp: Ppspdef_t);
var
  pmo: Pmobj_t;
begin
  pmo := player.mo;
  if TGameSession.DeathMatch <> 0 then
    player.ammo[Ord(am_crossbow)] := player.ammo[Ord(am_crossbow)] - USE_CBOW_AMMO_1
  else
    player.ammo[Ord(am_crossbow)] := player.ammo[Ord(am_crossbow)] - USE_CBOW_AMMO_2;

  TMobjBaseRoutines.P_SpawnPlayerMissile(pmo, Ord(MT_CRBOWFX2));
  TMobjRoutines.P_SPMAngle(pmo, Ord(MT_CRBOWFX2), pmo.angle - (ANG45 div 10));
  TMobjRoutines.P_SPMAngle(pmo, Ord(MT_CRBOWFX2), pmo.angle + (ANG45 div 10));
  TMobjRoutines.P_SPMAngle(pmo, Ord(MT_CRBOWFX3), pmo.angle - (ANG45 div 5));
  TMobjRoutines.P_SPMAngle(pmo, Ord(MT_CRBOWFX3), pmo.angle + (ANG45 div 5));
end;

//----------------------------------------------------------------------------
//
// PROC A_BoltSpark
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_BoltSpark(bolt: Pmobj_t);
var
  spark: Pmobj_t;
begin
  if TEngineRandomRoutines.P_Random > 50 then
  begin
    spark := TMobjBaseRoutines.P_SpawnMobj(bolt.x, bolt.y, bolt.z, Ord(MT_CRBOWFX4));
    spark.x := spark.x + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
    spark.y := spark.y + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_FireSkullRodPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireSkullRodPL1(player: Pplayer_t; psp: Ppspdef_t);
var
  mo: Pmobj_t;
begin
  if player.ammo[Ord(am_skullrod)] < USE_SKRD_AMMO_1 then
    exit;

  player.ammo[Ord(am_skullrod)] := player.ammo[Ord(am_skullrod)] - USE_SKRD_AMMO_1;
  mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_HORNRODFX1));
  // Randomize the first frame
  if (mo <> nil) and (TEngineRandomRoutines.P_Random > 128) then
    TMobjBaseRoutines.P_SetMobjState(mo, S_HRODFX1_2);
end;

//----------------------------------------------------------------------------
//
// PROC A_FireSkullRodPL2
//
// The special2 field holds the player number that shot the rain missile.
// The special1 field is used for the seeking routines, then as a counter
// for the sound looping.
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireSkullRodPL2(player: Pplayer_t; psp: Ppspdef_t);
begin
  if TGameSession.DeathMatch <> 0 then
    player.ammo[Ord(am_skullrod)] := player.ammo[Ord(am_skullrod)] - USE_SKRD_AMMO_1
  else
    player.ammo[Ord(am_skullrod)] := player.ammo[Ord(am_skullrod)] - USE_SKRD_AMMO_2;

  TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_HORNRODFX2));

  // Use MissileMobj instead of the return value from
  // P_SpawnPlayerMissile because we need to give info to the mobj
  // even if it exploded immediately.

  if TGameSession.NetGame then // Multi-player game
    TMobjRoutines.MissileMobj.special2 := TPlayerArtifactRoutines.P_GetPlayerNum(player)
  else // Always use red missiles in single player games
    TMobjRoutines.MissileMobj.special2 := 2;

  if TMapAim.LineTarget <> nil then
    TMobjRoutines.MissileMobj.special1 := NativeInt(TMapAim.LineTarget);

  TSoundRoutines.S_StartSound(TMobjRoutines.MissileMobj, Ord(sfx_hrnpow));
end;

//----------------------------------------------------------------------------
//
// PROC A_SkullRodPL2Seek
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_SkullRodPL2Seek(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SeekerMissile(actor, ANG1 * 10, ANG1 * 30);
end;

//----------------------------------------------------------------------------
//
// PROC A_AddPlayerRain
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_AddPlayerRain(actor: Pmobj_t);
var
  playerNum: integer;
  player: Pplayer_t;
begin
  if TGameSession.NetGame then
    playerNum := actor.special2
  else
    playerNum := 0;

  if not TGameSession.PlayerInGame[playerNum] then // Player left the game
    exit;

  player := @TGameSession.Players[playerNum];
  if player.health <= 0 then  // Player is dead
    exit;

  if (player.rain1 <> nil) and (player.rain2 <> nil) then
  begin // Terminate an active rain
    if (player.rain1.health < player.rain2.health) then
    begin
      if player.rain1.health > 16 then
        player.rain1.health := 16;
      player.rain1 := nil;
    end
    else
    begin
      if player.rain2.health > 16 then
        player.rain2.health := 16;
      player.rain2 := nil;
    end;
  end;
  // Add rain mobj to list
  if player.rain1 <> nil then
    player.rain2 := actor
  else
    player.rain1 := actor;
end;

//----------------------------------------------------------------------------
//
// PROC A_SkullRodStorm
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_SkullRodStorm(actor: Pmobj_t);
var
  x: fixed_t;
  y: fixed_t;
  mo: Pmobj_t;
  playerNum: integer;
  player: Pplayer_t;
begin
  dec(actor.health);
  if actor.health <= 0 then // JVAL: check!
  begin
    TMobjBaseRoutines.P_SetMobjState(actor, S_NULL);
    if TGameSession.NetGame then
      playerNum := actor.special2
    else
      playerNum := 0;

    if not TGameSession.PlayerInGame[playerNum] then // Player left the game
      exit;

    player := @TGameSession.Players[playerNum];
    if player.health <= 0 then  // Player is dead
      exit;

    if player.rain1 = actor then
      player.rain1 := nil
    else if player.rain2 = actor then
      player.rain2 := nil;
    exit;
  end;
  if TEngineRandomRoutines.P_Random < 25 then // Fudge rain frequency
    exit;

  x := actor.x + ((TEngineRandomRoutines.P_Random and 127) - 64) * FRACUNIT;
  y := actor.y + ((TEngineRandomRoutines.P_Random and 127) - 64) * FRACUNIT;
  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, ONCEILINGZ, Ord(MT_RAINPLR1) + actor.special2);
  mo.target := actor.target;
  mo.momx := 1; // Force collision detection
  mo.momz := -mo.info.speed;
  mo.special2 := actor.special2; // Transfer player number
  TMobjBaseRoutines.P_CheckMissileSpawn(mo);
  if actor.special1 and 31 = 0 then
    TSoundRoutines.S_StartSound(actor, Ord(sfx_ramrain));

  inc(actor.special1);
end;

//----------------------------------------------------------------------------
//
// PROC A_RainImpact
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_RainImpact(actor: Pmobj_t);
begin
  if actor.z > actor.floorz then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(Ord(S_RAINAIRXPLR1_1) + actor.special2))
  else if TEngineRandomRoutines.P_Random < 40 then
    TMobjBaseRoutines.P_HitFloor(actor);
end;

//----------------------------------------------------------------------------
//
// PROC A_HideInCeiling
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_HideInCeiling(actor: Pmobj_t);
begin
  actor.z := actor.ceilingz + 4 * FRACUNIT;
end;

//----------------------------------------------------------------------------
//
// PROC A_FirePhoenixPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FirePhoenixPL1(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
begin
  player.ammo[Ord(am_phoenixrod)] := player.ammo[Ord(am_phoenixrod)] - USE_PHRD_AMMO_1;
  TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_PHOENIXFX1));
  //P_SpawnPlayerMissile(player.mo, MT_MNTRFX2);
  angle := player.mo.angle+ANG180;
  angle := angle shr ANGLETOFINESHIFT;
  player.mo.momx := player.mo.momx + TEngineFixedRoutines.FixedMul(4 * FRACUNIT, TEngineTableRoutines.finecosine[angle]);
  player.mo.momy := player.mo.momy + TEngineFixedRoutines.FixedMul(4 * FRACUNIT, TEngineTableRoutines.finesine[angle]);
end;

//----------------------------------------------------------------------------
//
// PROC A_PhoenixPuff
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_PhoenixPuff(actor: Pmobj_t);
var
  puff: Pmobj_t;
  angle: angle_t;
begin
  TMobjBaseRoutines.P_SeekerMissile(actor, ANG1 * 5, ANG1 * 10);
  puff := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_PHOENIXPUFF));
  angle := actor.angle + ANG90;
  angle := angle shr ANGLETOFINESHIFT;
  puff.momx := TEngineFixedRoutines.FixedMul(85196, TEngineTableRoutines.finecosine[angle]);
  puff.momy := TEngineFixedRoutines.FixedMul(85196, TEngineTableRoutines.finesine[angle]);
  puff.momz := 0;
  puff := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_PHOENIXPUFF));
  angle := actor.angle - ANG90;
  angle := angle shr ANGLETOFINESHIFT;
  puff.momx := TEngineFixedRoutines.FixedMul(85196, TEngineTableRoutines.finecosine[angle]);
  puff.momy := TEngineFixedRoutines.FixedMul(85196, TEngineTableRoutines.finesine[angle]);
  puff.momz := 0;
end;

//----------------------------------------------------------------------------
//
// PROC A_InitPhoenixPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_InitPhoenixPL2(player: Pplayer_t; psp: Ppspdef_t);
begin
  player.flamecount := FLAME_THROWER_TICS;
end;

//----------------------------------------------------------------------------
//
// PROC A_FirePhoenixPL2
//
// Flame thrower effect.
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FirePhoenixPL2(player: Pplayer_t; psp: Ppspdef_t);
var
  mo: Pmobj_t;
  pmo: Pmobj_t;
  angle: angle_t;
  x, y, z: fixed_t;
  slope: fixed_t;
begin
  dec(player.flamecount);
  if player.flamecount = 0 then
  begin // Out of flame
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), S_PHOENIXATK2_4);
    player.refire := 0;
    exit;
  end;

  pmo := player.mo;
  angle := pmo.angle;
  x := pmo.x + ((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512);
  y := pmo.y + ((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512);
  z := pmo.z + 26 * FRACUNIT + (player.lookdir * FRACUNIT) div 173;
  if pmo.flags2 and MF2_FEETARECLIPPED <> 0 then
    z := z - FOOTCLIPSIZE;

  slope := (player.lookdir * FRACUNIT) div 173 + FRACUNIT div 10;
  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_PHOENIXFX2));
  mo.target := pmo;
  mo.angle := angle;
  mo.momx := pmo.momx + TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
  mo.momy := pmo.momy + TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
  mo.momz := TEngineFixedRoutines.FixedMul(mo.info.speed, slope);
  if(player.refire = 0) or (TTickState.LevelTime mod 38 = 0) then
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_phopow));

  TMobjBaseRoutines.P_CheckMissileSpawn(mo);
end;

//----------------------------------------------------------------------------
//
// PROC A_ShutdownPhoenixPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_ShutdownPhoenixPL2(player: Pplayer_t; psp: Ppspdef_t);
begin
  player.ammo[Ord(am_phoenixrod)] := player.ammo[Ord(am_phoenixrod)] - USE_PHRD_AMMO_2;
end;

//----------------------------------------------------------------------------
//
// PROC A_FlameEnd
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FlameEnd(actor: Pmobj_t);
begin
  actor.momz := actor.momz + $18000;
end;

//----------------------------------------------------------------------------
//
// PROC A_FloatPuff
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FloatPuff(puff: Pmobj_t);
begin
  puff.momz := puff.momz + 117964;
end;

//---------------------------------------------------------------------------
//
// PROC A_GauntletAttack
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_GauntletAttack(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  damage: integer;
  slope: integer;
  randVal: integer;
  dist: fixed_t;
begin
  psp.sx := ((TEngineRandomRoutines.P_Random and 3) - 2) * FRACUNIT;
  psp.sy := WEAPONTOP + (TEngineRandomRoutines.P_Random and 3) * FRACUNIT;
  angle := player.mo.angle;
  if player.powers[Ord(pw_weaponlevel2)] <> 0 then
  begin
    damage := TEngineMapBlockRoutines.HITDICE(2);
    dist := 4 * TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
    angle := angle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $20000);
    TMobjRoutines.PuffType := MT_GAUNTLETPUFF2;
  end
  else
  begin
    damage := TEngineMapBlockRoutines.HITDICE(2);
    dist := TCommonGameDependentActions.P_GetPlayerMeleeRange(player) + 1;
    angle := angle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $40000);
    TMobjRoutines.PuffType := MT_GAUNTLETPUFF1;
  end;
  slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, dist);
  TMapBaseRoutines.P_LineAttack(player.mo, angle, dist, slope, damage);
  if TMapAim.LineTarget = nil then
  begin
    if TEngineRandomRoutines.P_Random > 64 then
    begin
      if player.extralight > 0 then
        player.extralight := 0
      else
        player.extralight := 1;
    end;
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_gntful));
    exit;
  end;
  randVal := TEngineRandomRoutines.P_Random;
  if randVal < 64 then
    player.extralight := 0
  else if randVal < 160 then
    player.extralight := 1
  else
    player.extralight := 2;

  if player.powers[Ord(pw_weaponlevel2)] <> 0 then
  begin
    TInteractionRoutines.P_GiveBody(player, damage div 2);
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_gntpow));
  end
  else
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_gnthit));

  // turn to face target
  angle := TRendererMain.R_PointToAngle2(player.mo.x, player.mo.y,  TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  if angle - player.mo.angle > ANG180 then
  begin
    if angle - player.mo.angle < $FFFFFFFF - ANG90 div 20 then
      player.mo.angle := angle + ANG90 div 21
    else
      player.mo.angle := player.mo.angle - ANG90 div 20;
  end
  else
  begin
    if angle - player.mo.angle > ANG90 div 20 then
      player.mo.angle := angle - ANG90 div 21
    else
      player.mo.angle := player.mo.angle + ANG90 div 20;
  end;
  player.mo.flags := player.mo.flags or MF_JUSTATTACKED;
end;

//==============================================================================
//
// P_UpdateBeak
//
//==============================================================================
class procedure THereticWeaponActions.P_UpdateBeak(player: Pplayer_t; psp: Ppspdef_t);
begin
  psp.sy := WEAPONTOP + TDelphiRoutines._SHL(player.chickenPeck, FRACBITS - 1);
end;

//---------------------------------------------------------------------------
//
// PROC A_BeakReady
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_BeakReady(player: Pplayer_t; psp: Ppspdef_t);
begin
  if player.cmd.buttons and BT_ATTACK <> 0 then
  begin // Chicken beak attack
    player.attackdown := true;
    TMobjBaseRoutines.P_SetMobjState(player.mo, S_CHICPLAY_ATK1);
    if player.powers[Ord(pw_weaponlevel2)] <> 0 then
      TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), S_BEAKATK2_1)
    else
      TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), S_BEAKATK1_1);

    TEnemyBaseRoutines.P_NoiseAlert(player.mo, player.mo);
  end
  else
  begin
    if player.mo.state = @TInfoRoutines.states[Ord(S_CHICPLAY_ATK1)] then  // Take out of attack state
      TMobjBaseRoutines.P_SetMobjState(player.mo, S_CHICPLAY);
    player.attackdown := false;
  end;
end;

//---------------------------------------------------------------------------
//
// PROC P_ActivateBeak
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.P_ActivateBeak(player: Pplayer_t);
begin
  player.pendingweapon := wp_nochange;
  player.readyweapon := wp_beak;
  player.psprites[Ord(ps_weapon)].sy := WEAPONTOP;
  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), S_BEAKREADY);
end;

//---------------------------------------------------------------------------
//
// PROC P_PostChickenWeapon
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.P_PostChickenWeapon(player: Pplayer_t; weapon: weapontype_t);
begin
  if weapon = wp_beak then // Should never happen
    weapon := wp_staff;

  player.pendingweapon := wp_nochange;
  player.readyweapon := weapon;
  player.psprites[Ord(ps_weapon)].sy := WEAPONBOTTOM;
  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), statenum_t(TPspriteHState.wpnlev1info[Ord(weapon)].upstate));
end;

//==============================================================================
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
  if player.powers[Ord(pw_weaponlevel2)] <> 0 then
    result := statenum_t(TPspriteHState.wpnlev2info[Ord(player.readyweapon)].downstate)
  else
    result := statenum_t(TPspriteHState.wpnlev1info[Ord(player.readyweapon)].downstate);
end;

//==============================================================================
//
// TPspriteGameRules.RaisedState
//
//==============================================================================
class function TPspriteGameRules.RaisedState(const player: Pplayer_t): statenum_t;
begin
  if player.powers[Ord(pw_weaponlevel2)] <> 0 then
    result := statenum_t(TPspriteHState.wpnlev2info[Ord(player.readyweapon)].readystate)
  else
    result := statenum_t(TPspriteHState.wpnlev1info[Ord(player.readyweapon)].readystate);
end;

//==============================================================================
//
// TPspriteGameRules.StaysLowered
//
//==============================================================================
class function TPspriteGameRules.StaysLowered(const player: Pplayer_t): boolean;
begin
  result := player.chickenTics <> 0;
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
  TWeaponBaseActions.P_CheckAmmo(player);
end;

end.
