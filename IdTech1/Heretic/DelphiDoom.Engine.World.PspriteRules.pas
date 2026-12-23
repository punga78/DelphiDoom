{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Heretic for the weapon sprites (p_pspr)   }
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
    class procedure A_WeaponReady(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BeakRaise
    //
    //==============================================================================
    /// <summary>
    ///   Raises the chicken beak to the top of the screen and returns it to its ready state for the current weapon
    ///   level.
    /// </summary>
    class procedure A_BeakRaise(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BeakAttackPL1
    //
    //==============================================================================
    /// <summary>
    ///   Chicken beak attack without Tome of Power: aims at melee range and hits for 1 to 4 damage with a beak puff.
    /// </summary>
    class procedure A_BeakAttackPL1(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BeakAttackPL2
    //
    //==============================================================================
    /// <summary>
    ///   Chicken beak attack with Tome of Power: aims at melee range and hits for HITDICE(4) damage with a beak puff.
    /// </summary>
    class procedure A_BeakAttackPL2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_StaffAttackPL1
    //
    //==============================================================================
    /// <summary>
    ///   Staff attack without Tome of Power: random angle jitter and 5 to 20 damage in melee range, with a staff hit
    ///   sound and turn toward the target.
    /// </summary>
    class procedure A_StaffAttackPL1(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_StaffAttackPL2
    //
    //==============================================================================
    /// <summary>
    ///   Powered staff attack: random angle jitter and 18 to 81 damage in melee range, with the powered puff and turn
    ///   toward the target.
    /// </summary>
    class procedure A_StaffAttackPL2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireBlasterPL1
    //
    //==============================================================================
    /// <summary>
    ///   Dragon Claw primary fire: uses blaster ammo, aims with bullet slope and fires an instant hit of HITDICE(4)
    ///   damage with a random spread.
    /// </summary>
    class procedure A_FireBlasterPL1(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireBlasterPL2
    //
    //==============================================================================
    /// <summary>
    ///   Dragon Claw powered fire: uses blaster ammo (reduced in deathmatch) and fires a blaster missile with a firing
    ///   sound.
    /// </summary>
    class procedure A_FireBlasterPL2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireGoldWandPL1
    //
    //==============================================================================
    /// <summary>
    ///   Elven Wand primary fire: uses wand ammo and fires an instant hit of 7 to 14 damage with a random angle spread.
    /// </summary>
    class procedure A_FireGoldWandPL1(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireGoldWandPL2
    //
    //==============================================================================
    /// <summary>
    ///   Elven Wand powered fire: uses ammo (less in deathmatch) and fires five bullet hits in a fan with 1d8-type
    ///   damage each.
    /// </summary>
    class procedure A_FireGoldWandPL2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireMacePL1B
    //
    //==============================================================================
    /// <summary>
    ///   Firestorm Mace special ball: spends ammo and launches a bouncing mace ball with momentum from the player's
    ///   view.
    /// </summary>
    class procedure A_FireMacePL1B(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireMacePL1
    //
    //==============================================================================
    /// <summary>
    ///   Firestorm Mace primary fire: sometimes fires the single ball variant, otherwise spends ammo and fires two mace
    ///   balls in a spread.
    /// </summary>
    class procedure A_FireMacePL1(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_MaceBallImpact
    //
    //==============================================================================
    /// <summary>
    ///   First impact of a mace ball: removes it if it lands in liquid, otherwise bounces it and shortens its life.
    /// </summary>
    class procedure A_MaceBallImpact(ABall: Pmobj_t); static;

    //==============================================================================
    //
    // A_MacePL1Check
    //
    //==============================================================================
    /// <summary>
    ///   Reduces the mace ball counter by 4 each tic and, when it runs out, removes gravity and speeds the ball up.
    /// </summary>
    class procedure A_MacePL1Check(ABall: Pmobj_t); static;

    //==============================================================================
    //
    // A_MaceBallImpact2
    //
    //==============================================================================
    /// <summary>
    ///   Impact of a powered mace ball: removes it if it lands in liquid, otherwise bounces it and spawns smaller balls
    ///   on a hit.
    /// </summary>
    class procedure A_MaceBallImpact2(ABall: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireMacePL2
    //
    //==============================================================================
    /// <summary>
    ///   Firestorm Mace powered fire: spends ammo (less in deathmatch) and fires the large mace missile, aimed at the
    ///   current target.
    /// </summary>
    class procedure A_FireMacePL2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_DeathBallImpact
    //
    //==============================================================================
    /// <summary>
    ///   Impact of the powered mace ball: removes it in liquid, otherwise bounces it or explodes it, aiming at nearby
    ///   targets.
    /// </summary>
    class procedure A_DeathBallImpact(ABall: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnRippers
    //
    //==============================================================================
    /// <summary>
    ///   Spawns eight ripper projectiles around the actor at 45 degree steps, owned by the actor's target.
    /// </summary>
    class procedure A_SpawnRippers(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireCrossbowPL1
    //
    //==============================================================================
    /// <summary>
    ///   Ethereal Crossbow primary fire: uses ammo and fires one bolt and two angled bolts at a small angle on each
    ///   side.
    /// </summary>
    class procedure A_FireCrossbowPL1(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireCrossbowPL2
    //
    //==============================================================================
    /// <summary>
    ///   Ethereal Crossbow powered fire: uses ammo (less in deathmatch) and fires a bolt plus four angled bolts.
    /// </summary>
    class procedure A_FireCrossbowPL2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BoltSpark
    //
    //==============================================================================
    /// <summary>With a random chance spawns a spark near the crossbow bolt with a small random offset.</summary>
    class procedure A_BoltSpark(ABolt: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireSkullRodPL1
    //
    //==============================================================================
    /// <summary>
    ///   Hellstaff primary fire: needs and uses skull rod ammo, fires a rune missile and randomly starts it from a
    ///   flipped state.
    /// </summary>
    class procedure A_FireSkullRodPL1(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireSkullRodPL2
    //
    //==============================================================================
    /// <summary>
    ///   Hellstaff powered fire: uses ammo (less in deathmatch) and fires the seeking rain-maker missile.
    /// </summary>
    class procedure A_FireSkullRodPL2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_SkullRodPL2Seek
    //
    //==============================================================================
    /// <summary>
    ///   Makes the powered Hellstaff missile home in on its target, turning up to 10 to 30 degrees per tic.
    /// </summary>
    class procedure A_SkullRodPL2Seek(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddPlayerRain
    //
    //==============================================================================
    /// <summary>
    ///   Registers the rain-maker as the active one for its player, removing an older one so only one rain storm runs
    ///   per player.
    /// </summary>
    class procedure A_AddPlayerRain(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkullRodStorm
    //
    //==============================================================================
    /// <summary>
    ///   Rain storm of the powered Hellstaff: counts down its life, then spawns rain drops at random positions near the
    ///   player.
    /// </summary>
    class procedure A_SkullRodStorm(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RainImpact
    //
    //==============================================================================
    /// <summary>
    ///   Rain drop frame: in the air it switches to the air impact state, otherwise it sometimes splashes on the floor.
    /// </summary>
    class procedure A_RainImpact(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HideInCeiling
    //
    //==============================================================================
    /// <summary>Moves the actor to just below the ceiling so it stays hidden there.</summary>
    class procedure A_HideInCeiling(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FirePhoenixPL1
    //
    //==============================================================================
    /// <summary>Phoenix Rod primary fire: uses ammo, fires a phoenix missile and pushes the player backwards.</summary>
    class procedure A_FirePhoenixPL1(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_PhoenixPuff
    //
    //==============================================================================
    /// <summary>
    ///   Phoenix missile trail: homes in on the target and spawns two puffs drifting to the sides of its path.
    /// </summary>
    class procedure A_PhoenixPuff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InitPhoenixPL2
    //
    //==============================================================================
    /// <summary>
    ///   Starts the powered Phoenix Rod flame thrower by setting the player's flame counter to FLAME_THROWER_TICS.
    /// </summary>
    class procedure A_InitPhoenixPL2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FirePhoenixPL2
    //
    //==============================================================================
    /// <summary>
    ///   Powered Phoenix Rod flame thrower tick: counts down flame time, ends the attack when it runs out, otherwise
    ///   fires a flame missile.
    /// </summary>
    class procedure A_FirePhoenixPL2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_ShutdownPhoenixPL2
    //
    //==============================================================================
    /// <summary>Ends the powered flame thrower and charges the phoenix rod ammo for it.</summary>
    class procedure A_ShutdownPhoenixPL2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FlameEnd
    //
    //==============================================================================
    /// <summary>Gives a dying flame a small upward momentum.</summary>
    class procedure A_FlameEnd(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatPuff
    //
    //==============================================================================
    /// <summary>Gives a puff upward momentum so it floats up.</summary>
    class procedure A_FloatPuff(APuff: Pmobj_t); static;

    //==============================================================================
    //
    // A_GauntletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Gauntlets attack: shakes the weapon sprite, hits in melee range for 1d2-type damage (more with the Tome) and
    ///   drains health into the player.
    /// </summary>
    class procedure A_GauntletAttack(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BeakReady
    //
    //==============================================================================
    /// <summary>
    ///   Chicken weapon ready frame: starts the beak attack when fire is pressed, otherwise lets the beak bob.
    /// </summary>
    class procedure A_BeakReady(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_UpdateBeak
    //
    //==============================================================================
    /// <summary>Sets the beak sprite height from the player's chicken peck counter so it pecks down and up.</summary>
    class procedure P_UpdateBeak(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // P_PostChickenWeapon
    //
    //==============================================================================
    /// <summary>
    ///   After the player turns back from a chicken, selects the given weapon as ready and lowers it to the bottom of
    ///   the screen.
    /// </summary>
    class procedure P_PostChickenWeapon(APlayer: Pplayer_t; AWeapon: weapontype_t); static;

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
    class procedure P_RepositionMace(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // P_AddMaceSpot
    //
    //==============================================================================
    /// <summary>
    ///   Stores a possible mace location from the map thing; raises an error when there are too many spots.
    /// </summary>
    class procedure P_AddMaceSpot(AMthing: Pmapthing_t); static;

    //==============================================================================
    //
    // P_ActivateBeak
    //
    //==============================================================================
    /// <summary>Switches the player to the chicken beak as ready weapon and starts its ready animation.</summary>
    class procedure P_ActivateBeak(APlayer: Pplayer_t); static;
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
    class function P_CheckAmmo(APlayer: Pplayer_t): boolean; static;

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
    class procedure P_BringUpWeapon(APlayer: Pplayer_t); static;

    //==============================================================================
    //
    // P_FireWeapon
    //
    //==============================================================================
    /// <summary>
    ///   Starts the attack of the ready weapon if there is ammo: sets the player attack pose and the weapon's attack
    ///   state for the weapon level.
    /// </summary>
    class procedure P_FireWeapon(APlayer: Pplayer_t); static;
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
class procedure THereticWeaponActions.P_AddMaceSpot(AMthing: Pmapthing_t);
begin
  if TPspriteRulesData.MaceSpotCount = MAX_MACE_SPOTS then
    I_Error('P_AddMaceSpot: Too many mace spots: %d.', [TPspriteRulesData.MaceSpotCount]);

  TPspriteRulesData.MaceSpots[TPspriteRulesData.MaceSpotCount].x := AMthing.x * FRACUNIT;
  TPspriteRulesData.MaceSpots[TPspriteRulesData.MaceSpotCount].y := AMthing.y * FRACUNIT;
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
class procedure THereticWeaponActions.P_RepositionMace(AMo: Pmobj_t);
var
  LSpot: integer;
  LSs: Psubsector_t;
begin
  TMapUtilRoutines.P_UnsetThingPosition(AMo);
  LSpot := TEngineRandomRoutines.P_Random mod TPspriteRulesData.MaceSpotCount;
  AMo.x := TPspriteRulesData.MaceSpots[LSpot].x;
  AMo.y := TPspriteRulesData.MaceSpots[LSpot].y;
  LSs := TRendererMain.R_PointInSubsector(AMo.x, AMo.y);
  AMo.z := LSs.sector.floorheight;
  AMo.floorz := AMo.z;
  AMo.ceilingz := LSs.sector.ceilingheight;
  TMapUtilRoutines.P_SetThingPosition(AMo);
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
  LSpot: integer;
begin
  if TPspriteRulesData.MaceSpotCount = 0 then // No maces placed
    exit;

  if (TGameSession.DeathMatch <> 0) and (TEngineRandomRoutines.P_Random < 64) then
  begin // Sometimes doesn't show up if not in deathmatch
    exit;
  end;

  LSpot := TEngineRandomRoutines.P_Random mod TPspriteRulesData.MaceSpotCount;
  TMobjBaseRoutines.P_SpawnMobj(TPspriteRulesData.MaceSpots[LSpot].x, TPspriteRulesData.MaceSpots[LSpot].y, ONFLOORZ, Ord(MT_WMACE));
end;

//==============================================================================
//
// P_BringUpWeapon
// Starts bringing the pending weapon up
// from the bottom of the screen.
// Uses player
//
//==============================================================================
class procedure TWeaponBaseActions.P_BringUpWeapon(APlayer: Pplayer_t);
var
  LNewstate: statenum_t;
begin
  if APlayer.pendingweapon = wp_nochange then
    APlayer.pendingweapon := APlayer.readyweapon;

  if APlayer.pendingweapon = wp_gauntlets then
    TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_gntact));

  if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
    LNewstate := statenum_t(TPspriteHState.wpnlev2info[Ord(APlayer.pendingweapon)].upstate)
  else
    LNewstate := statenum_t(TPspriteHState.wpnlev1info[Ord(APlayer.pendingweapon)].upstate);

  APlayer.pendingweapon := wp_nochange;
  APlayer.psprites[Ord(ps_weapon)].sy := WEAPONBOTTOM;

  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), LNewstate);
end;

//==============================================================================
//
// P_CheckAmmo
// Returns true if there is enough ammo to shoot.
// If not, selects the next weapon to use.
//
//==============================================================================
class function TWeaponBaseActions.P_CheckAmmo(APlayer: Pplayer_t): boolean;
var
  LAmmo: ammotype_t;
  LCount: integer;
  LAmmouse: PIntegerArray;
begin
  LAmmo := TPspriteHState.wpnlev1info[Ord(APlayer.readyweapon)].ammo;

  if (APlayer.powers[Ord(pw_weaponlevel2)] <> 0) and (TGameSession.DeathMatch = 0) then
    LAmmouse := @TPspriteGameRules.WeaponAmmoUsePL2
  else
    LAmmouse := @TPspriteGameRules.WeaponAmmoUsePL1;

  LCount := LAmmouse[Ord(APlayer.readyweapon)];
  if (LAmmo = am_noammo) or (APlayer.ammo[Ord(LAmmo)] >= LCount) then
  begin
    result := true;
    exit;
  end;

  // out of ammo, pick a weapon to change to
  repeat
    if (APlayer.weaponowned[Ord(wp_skullrod)] <> 0) and
      (APlayer.ammo[Ord(am_skullrod)] > LAmmouse[Ord(wp_skullrod)]) then
    begin
      APlayer.pendingweapon := wp_skullrod;
    end
    else if (APlayer.weaponowned[Ord(wp_blaster)] <> 0) and
            (APlayer.ammo[Ord(am_blaster)] > LAmmouse[Ord(wp_blaster)]) then
    begin
      APlayer.pendingweapon := wp_blaster;
    end
    else if (APlayer.weaponowned[Ord(wp_crossbow)] <> 0) and
            (APlayer.ammo[Ord(am_crossbow)] > LAmmouse[Ord(wp_crossbow)]) then
    begin
      APlayer.pendingweapon := wp_crossbow;
    end
    else if (APlayer.weaponowned[Ord(wp_mace)] <> 0) and
            (APlayer.ammo[Ord(am_mace)] > LAmmouse[Ord(wp_mace)]) then
    begin
      APlayer.pendingweapon := wp_mace;
    end
    else if APlayer.ammo[Ord(am_goldwand)] > LAmmouse[Ord(wp_goldwand)] then
    begin
      APlayer.pendingweapon := wp_goldwand;
    end
    else if APlayer.weaponowned[Ord(wp_gauntlets)] <> 0 then
    begin
      APlayer.pendingweapon := wp_gauntlets;
    end
    else if (APlayer.weaponowned[Ord(wp_phoenixrod)] <> 0) and
            (APlayer.ammo[Ord(am_phoenixrod)] > LAmmouse[Ord(wp_phoenixrod)]) then
    begin
      APlayer.pendingweapon := wp_phoenixrod;
    end
    else
    begin
      APlayer.pendingweapon := wp_staff;
    end;
  until APlayer.pendingweapon <> wp_nochange;

  if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), statenum_t(TPspriteHState.wpnlev2info[Ord(APlayer.readyweapon)].downstate))
  else
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon),  statenum_t(TPspriteHState.wpnlev1info[Ord(APlayer.readyweapon)].downstate));

  result := false;
end;

//==============================================================================
//
// P_FireWeapon.
//
//==============================================================================
class procedure TWeaponBaseActions.P_FireWeapon(APlayer: Pplayer_t);
var
  LNewstate: statenum_t;
  LWeaponinfo: Pweaponinfo_tArray;
begin
  if P_CheckAmmo(APlayer) then
  begin
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_ATK2);
    if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
      LWeaponinfo := @TPspriteHState.wpnlev2info
    else
      LWeaponinfo := @TPspriteHState.wpnlev1info;
    if APlayer.refire <> 0 then
      LNewstate := statenum_t(LWeaponinfo[Ord(APlayer.readyweapon)].holdatkstate)
    else
      LNewstate := statenum_t(LWeaponinfo[Ord(APlayer.readyweapon)].atkstate);
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), LNewstate);
    TEnemyBaseRoutines.P_NoiseAlert(APlayer.mo, APlayer.mo);
    if (APlayer.readyweapon = wp_gauntlets) and (APlayer.refire = 0) then
     // Play the sound for the initial gauntlet attack
      TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_gntuse));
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
class procedure THereticWeaponActions.A_WeaponReady(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LNewstate: statenum_t;
  LAngle: integer;
begin
  // get out of attack state
  if (APlayer.mo.state = @TInfoRoutines.states[Ord(S_PLAY_ATK1)]) or
     (APlayer.mo.state = @TInfoRoutines.states[Ord(S_PLAY_ATK2)]) then
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY);

  // Check for staff PL2 active sound
  if (APlayer.readyweapon = wp_staff) and
     (APsp.state = @TInfoRoutines.states[Ord(S_STAFFREADY2_1)]) then
    if TEngineRandomRoutines.P_Random < 128 then
      TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_stfcrk));

  // check for change
  //  if player is dead, put the weapon away
  if (APlayer.pendingweapon <> wp_nochange) or (APlayer.health = 0) then
  begin
    // change weapon
    //  (pending weapon should allready be validated)
    if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
      LNewstate := statenum_t(TPspriteHState.wpnlev2info[Ord(APlayer.readyweapon)].downstate)
    else
      LNewstate := statenum_t(TPspriteHState.wpnlev1info[Ord(APlayer.readyweapon)].downstate);
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), LNewstate);
    exit;
  end;

  // check for fire
  //  the missile launcher and bfg do not auto fire
  if APlayer.cmd.buttons and BT_ATTACK <> 0 then
  begin
    if not APlayer.attackdown or
       (APlayer.readyweapon <> wp_phoenixrod) then
    begin
      APlayer.attackdown := true;
      TWeaponBaseActions.P_FireWeapon(APlayer);
      exit;
    end;
  end
  else
    APlayer.attackdown := false;

  // bob the weapon based on movement speed
  LAngle := (128 * TTickState.LevelTime) and FINEMASK;
  APsp.sx := FRACUNIT + TEngineFixedRoutines.FixedMul(APlayer.bob, TEngineTableRoutines.finecosine[LAngle]);
  LAngle := LAngle and (FINEANGLES div 2 - 1);
  APsp.sy := WEAPONTOP + TEngineFixedRoutines.FixedMul(APlayer.bob, TEngineTableRoutines.finesine[LAngle]);
end;

//---------------------------------------------------------------------------
//
// PROC A_BeakRaise
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_BeakRaise(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  APsp.sy := WEAPONTOP;
  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), statenum_t(TPspriteHState.wpnlev1info[Ord(APlayer.readyweapon)].readystate));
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
class procedure THereticWeaponActions.A_BeakAttackPL1(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LDamage: integer;
  LSlope: integer;
  LMrange: integer;
begin
  LDamage := 1 + (TEngineRandomRoutines.P_Random and 3);
  LAngle := APlayer.mo.angle;
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer);
  LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, LMrange);
  TMobjRoutines.PuffType := MT_BEAKPUFF;
  TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, LMrange, LSlope, LDamage);
  if Assigned(TMapAim.LineTarget) then
  begin
    APlayer.mo.angle := TRendererMain.R_PointToAngle2(APlayer.mo.x, APlayer.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  end;
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_chicpk1) + (TEngineRandomRoutines.P_Random mod 3));
  APlayer.chickenPeck := 12;
  APsp.tics := APsp.tics - TEngineRandomRoutines.P_Random and 7;
end;

//----------------------------------------------------------------------------
//
// PROC A_BeakAttackPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_BeakAttackPL2(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LDamage: integer;
  LSlope: integer;
  LMrange: integer;
begin
  LDamage := TEngineMapBlockRoutines.HITDICE(4);
  LAngle := APlayer.mo.angle;
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer);
  LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, LMrange);
  TMobjRoutines.PuffType := MT_BEAKPUFF;
  TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, LMrange, LSlope, LDamage);
  if Assigned(TMapAim.LineTarget) then
    APlayer.mo.angle := TRendererMain.R_PointToAngle2(APlayer.mo.x,  APlayer.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_chicpk1) + (TEngineRandomRoutines.P_Random mod 3));
  APlayer.chickenPeck := 12;
  APsp.tics := APsp.tics - TEngineRandomRoutines.P_Random and 3;
end;

//----------------------------------------------------------------------------
//
// PROC A_StaffAttackPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_StaffAttackPL1(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LDamage: integer;
  LSlope: integer;
  LMrange: integer;
begin
  LDamage := 5 + (TEngineRandomRoutines.P_Random and 15);
  LAngle := APlayer.mo.angle;
  LAngle := LAngle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $40000);
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer);
  LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, LMrange);
  TMobjRoutines.PuffType := MT_STAFFPUFF;
  TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, LMrange, LSlope, LDamage);
  if Assigned(TMapAim.LineTarget) then
  begin
    //S_StartSound(player.mo, sfx_stfhit);
    // turn to face target
    APlayer.mo.angle := TRendererMain.R_PointToAngle2(APlayer.mo.x, APlayer.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_StaffAttackPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_StaffAttackPL2(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LDamage: integer;
  LSlope: integer;
  LMrange: integer;
begin
  // P_inter.c:P_DamageMobj handles target momentums
  LDamage := 18 + (TEngineRandomRoutines.P_Random and 63);
  LAngle := APlayer.mo.angle;
  LAngle := LAngle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $40000);
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer);
  LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, LMrange);
  TMobjRoutines.PuffType := MT_STAFFPUFF2;
  TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, LMrange, LSlope, LDamage);
  if Assigned(TMapAim.LineTarget) then
  begin
    //S_StartSound(player.mo, sfx_stfpow);
    // turn to face target
    APlayer.mo.angle := TRendererMain.R_PointToAngle2(APlayer.mo.x, APlayer.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_FireBlasterPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireBlasterPL1(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LMo: Pmobj_t;
  LAngle: angle_t;
  LDamage: integer;
begin
  LMo := APlayer.mo;
  TSoundRoutines.S_StartSound(LMo, Ord(sfx_gldhit));
  APlayer.ammo[Ord(am_blaster)] := APlayer.ammo[Ord(am_blaster)] - USE_BLSR_AMMO_1;
  TCommonAttackActions.P_BulletSlope(LMo);
  LDamage := TEngineMapBlockRoutines.HITDICE(4);
  LAngle := LMo.angle;
  if APlayer.refire <> 0 then
    LAngle := LAngle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $40000);

  TMobjRoutines.PuffType := MT_BLASTERPUFF1;
  TMapBaseRoutines.P_LineAttack(LMo, LAngle, MISSILERANGE, TCommonAttackActions.bulletslope, LDamage);
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_blssht));
end;

//----------------------------------------------------------------------------
//
// PROC A_FireBlasterPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireBlasterPL2(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LMo: Pmobj_t;
begin
  if TGameSession.DeathMatch <> 0 then
    APlayer.ammo[Ord(am_blaster)] := APlayer.ammo[Ord(am_blaster)] - USE_BLSR_AMMO_1
  else
    APlayer.ammo[Ord(am_blaster)] := APlayer.ammo[Ord(am_blaster)] - USE_BLSR_AMMO_2;

  LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_BLASTERFX1));

  if Assigned(LMo) then
    LMo.thinker._function.acp2 := @TMobjRoutines.P_BlasterMobjThinker;

  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_blssht));
end;

//----------------------------------------------------------------------------
//
// PROC A_FireGoldWandPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireGoldWandPL1(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LMo: Pmobj_t;
  LAngle: angle_t;
  LDamage: integer;
begin
  LMo := APlayer.mo;
  APlayer.ammo[Ord(am_goldwand)] := APlayer.ammo[Ord(am_goldwand)] - USE_GWND_AMMO_1;
  TCommonAttackActions.P_BulletSlope(LMo);
  LDamage := 7 + (TEngineRandomRoutines.P_Random and 7);
  LAngle := LMo.angle;
  if APlayer.refire <> 0 then
    LAngle := LAngle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $40000);
  TMobjRoutines.PuffType := MT_GOLDWANDPUFF1;
  TMapBaseRoutines.P_LineAttack(LMo, LAngle, MISSILERANGE, TCommonAttackActions.bulletslope, LDamage);
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_gldhit));
end;

//----------------------------------------------------------------------------
//
// PROC A_FireGoldWandPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireGoldWandPL2(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LI: integer;
  LMo: Pmobj_t;
  LAngle: angle_t;
  LDamage: integer;
  LMomz: fixed_t;
begin
  LMo := APlayer.mo;
  if TGameSession.DeathMatch <> 0 then
    APlayer.ammo[Ord(am_goldwand)] := APlayer.ammo[Ord(am_goldwand)] - USE_GWND_AMMO_1
  else
    APlayer.ammo[Ord(am_goldwand)] := APlayer.ammo[Ord(am_goldwand)] - USE_GWND_AMMO_2;
  TMobjRoutines.PuffType := MT_GOLDWANDPUFF2;
  TCommonAttackActions.P_BulletSlope(LMo);
  LMomz := TEngineFixedRoutines.FixedMul(TInfoRoutines.mobjinfo[Ord(MT_GOLDWANDFX2)].speed, TCommonAttackActions.bulletslope);
  TMobjRoutines.P_SpawnMissileAngle(LMo, Ord(MT_GOLDWANDFX2), LMo.angle - (ANG45 div 8), LMomz);
  TMobjRoutines.P_SpawnMissileAngle(LMo, Ord(MT_GOLDWANDFX2), LMo.angle + (ANG45 div 8), LMomz);
  LAngle := LMo.angle - (ANG45 div 8);
  for LI := 0 to 4 do
  begin
    LDamage := 1 + (TEngineRandomRoutines.P_Random and 7);
    TMapBaseRoutines.P_LineAttack(LMo, LAngle, MISSILERANGE, TCommonAttackActions.bulletslope, LDamage);
    LAngle := LAngle + ((ANG45 div 8) * 2) div 4;
  end;
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_gldhit));
end;

//----------------------------------------------------------------------------
//
// PROC A_FireMacePL1B
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireMacePL1B(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LPmo: Pmobj_t;
  LBall: Pmobj_t;
  LAngle: angle_t;
begin
  if APlayer.ammo[Ord(am_mace)] < USE_MACE_AMMO_1 then
    exit;

  APlayer.ammo[Ord(am_mace)] := APlayer.ammo[Ord(am_mace)] - USE_MACE_AMMO_1;
  LPmo := APlayer.mo;

  if LPmo.flags2 and MF2_FEETARECLIPPED <> 0 then
    LBall := TMobjBaseRoutines.P_SpawnMobj(LPmo.x, LPmo.y, LPmo.z + 28 * FRACUNIT - FOOTCLIPSIZE, Ord(MT_MACEFX2))
  else
    LBall := TMobjBaseRoutines.P_SpawnMobj(LPmo.x, LPmo.y, LPmo.z + 28 * FRACUNIT, Ord(MT_MACEFX2));

  LBall.momz := 2 * FRACUNIT + APlayer.lookdir * 2048;
  LAngle := LPmo.angle;
  LBall.target := LPmo;
  LBall.angle := LAngle;
  LBall.z := LBall.z + APlayer.lookdir * 4096;
  LAngle := LAngle shr ANGLETOFINESHIFT;
  LBall.momx := (LPmo.momx div 2) + TEngineFixedRoutines.FixedMul(LBall.info.speed, TEngineTableRoutines.finecosine[LAngle]);
  LBall.momy := (LPmo.momy div 2) + TEngineFixedRoutines.FixedMul(LBall.info.speed, TEngineTableRoutines.finesine[LAngle]);
  TSoundRoutines.S_StartSound(LBall, Ord(sfx_lobsht));
  TMobjBaseRoutines.P_CheckMissileSpawn(LBall);
end;

//----------------------------------------------------------------------------
//
// PROC A_FireMacePL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireMacePL1(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LBall: Pmobj_t;
begin
  if TEngineRandomRoutines.P_Random < 28 then
  begin
    A_FireMacePL1B(APlayer, APsp);
    exit;
  end;

  if APlayer.ammo[Ord(am_mace)] < USE_MACE_AMMO_1 then
    exit;

  APlayer.ammo[Ord(am_mace)] := APlayer.ammo[Ord(am_mace)] - USE_MACE_AMMO_1;
  APsp.sx := ((TEngineRandomRoutines.P_Random and 3) - 2) * FRACUNIT;
  APsp.sy := WEAPONTOP + (TEngineRandomRoutines.P_Random and 3) * FRACUNIT;
  LBall := TMobjRoutines.P_SPMAngle(APlayer.mo, Ord(MT_MACEFX1), APlayer.mo.angle + Cardinal(((TEngineRandomRoutines.P_Random and 7) - 4) * $1000000));
  if Assigned(LBall) then
    LBall.special1 := 16; // tics till dropoff
end;

//----------------------------------------------------------------------------
//
// PROC A_MacePL1Check
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_MacePL1Check(ABall: Pmobj_t);
var
  LAngle: angle_t;
begin
  if ABall.special1 = 0 then
    exit;

  ABall.special1 := ABall.special1 - 4;
  if ABall.special1 > 0 then
    exit;

  ABall.special1 := 0;
  ABall.flags2 := ABall.flags2 or MF2_LOGRAV;
  LAngle := ABall.angle shr ANGLETOFINESHIFT;
  ABall.momx := TEngineFixedRoutines.FixedMul(7 * FRACUNIT, TEngineTableRoutines.finecosine[LAngle]);
  ABall.momy := TEngineFixedRoutines.FixedMul(7 * FRACUNIT, TEngineTableRoutines.finesine[LAngle]);
  ABall.momz := ABall.momz div 2;
end;

//----------------------------------------------------------------------------
//
// PROC A_MaceBallImpact
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_MaceBallImpact(ABall: Pmobj_t);
begin
  if (ABall.z <= ABall.floorz) and (TMobjBaseRoutines.P_HitFloor(ABall) <> FLOOR_SOLID) then
  begin // Landed in some sort of liquid
    TMobjBaseRoutines.P_RemoveMobj(ABall);
    exit;
  end;

  if (ABall.health <> MAGIC_JUNK) and (ABall.z <= ABall.floorz) and (ABall.momz <> 0) then
  begin // Bounce
    ABall.health := MAGIC_JUNK;
    ABall.momz := (ABall.momz * 192) div 256;
    ABall.flags2 := ABall.flags2 and not MF2_FLOORBOUNCE;
    TMobjBaseRoutines.P_SetMobjState(ABall, statenum_t(ABall.info.spawnstate));
    TSoundRoutines.S_StartSound(ABall, Ord(sfx_bounce));
  end
  else
  begin // Explode
    ABall.flags := ABall.flags or MF_NOGRAVITY;
    ABall.flags2 := ABall.flags2 and not MF2_LOGRAV;
    TSoundRoutines.S_StartSound(ABall, Ord(sfx_lobhit));
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_MaceBallImpact2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_MaceBallImpact2(ABall: Pmobj_t);
var
  LTiny: Pmobj_t;
  LAngle: angle_t;
begin
  if (ABall.z <= ABall.floorz) and (TMobjBaseRoutines.P_HitFloor(ABall) <> FLOOR_SOLID) then
  begin // Landed in some sort of liquid
    TMobjBaseRoutines.P_RemoveMobj(ABall);
    exit;
  end;

  if (ABall.z <> ABall.floorz) or (ABall.momz < 2 * FRACUNIT) then
  begin // Explode
    ABall.momx := 0;
    ABall.momy := 0;
    ABall.momz := 0;
    ABall.flags := ABall.flags or MF_NOGRAVITY;
    ABall.flags2 := ABall.flags2 and not (MF2_LOGRAV or MF2_FLOORBOUNCE);
  end
  else
  begin // Bounce
    ABall.momz := (ABall.momz * 192) div 256;
    TMobjBaseRoutines.P_SetMobjState(ABall, statenum_t(ABall.info.spawnstate));

    LTiny := TMobjBaseRoutines.P_SpawnMobj(ABall.x, ABall.y, ABall.z, Ord(MT_MACEFX3));
    LAngle := ABall.angle + ANG90;
    LTiny.target := ABall.target;
    LTiny.angle := LAngle;
    LAngle := LAngle shr ANGLETOFINESHIFT;
    LTiny.momx := (ABall.momx div 2) + TEngineFixedRoutines.FixedMul(ABall.momz - FRACUNIT, TEngineTableRoutines.finecosine[LAngle]);
    LTiny.momy := (ABall.momy div 2) + TEngineFixedRoutines.FixedMul(ABall.momz - FRACUNIT, TEngineTableRoutines.finesine[LAngle]);
    LTiny.momz := ABall.momz;
    TMobjBaseRoutines.P_CheckMissileSpawn(LTiny);

    LTiny := TMobjBaseRoutines.P_SpawnMobj(ABall.x, ABall.y, ABall.z, Ord(MT_MACEFX3));
    LAngle := ABall.angle - ANG90;
    LTiny.target := ABall.target;
    LTiny.angle := LAngle;
    LAngle := LAngle shr ANGLETOFINESHIFT;
    LTiny.momx := (ABall.momx div 2) + TEngineFixedRoutines.FixedMul(ABall.momz - FRACUNIT, TEngineTableRoutines.finecosine[LAngle]);
    LTiny.momy := (ABall.momy div 2) + TEngineFixedRoutines.FixedMul(ABall.momz - FRACUNIT, TEngineTableRoutines.finesine[LAngle]);
    LTiny.momz := ABall.momz;
    TMobjBaseRoutines.P_CheckMissileSpawn(LTiny);
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_FireMacePL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireMacePL2(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LMo: Pmobj_t;
begin
  if TGameSession.DeathMatch <> 0 then
    APlayer.ammo[Ord(am_mace)] := APlayer.ammo[Ord(am_mace)] - USE_MACE_AMMO_1
  else
    APlayer.ammo[Ord(am_mace)] := APlayer.ammo[Ord(am_mace)] - USE_MACE_AMMO_2;

  LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_MACEFX4));
  if Assigned(LMo) then
  begin
    LMo.momx := LMo.momx + APlayer.mo.momx;
    LMo.momy := LMo.momy + APlayer.mo.momy;
    LMo.momz := 2 * FRACUNIT + (APlayer.lookdir * 2048);
    if Assigned(TMapAim.LineTarget) then
      LMo.special1 := NativeInt(TMapAim.LineTarget);
  end;
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_lobsht));
end;

//----------------------------------------------------------------------------
//
// PROC A_DeathBallImpact
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_DeathBallImpact(ABall: Pmobj_t);
var
  LI: integer;
  LTarget: Pmobj_t;
  LAngle: angle_t;
  LNewAngle: boolean;
begin
  if (ABall.z <= ABall.floorz) and (TMobjBaseRoutines.P_HitFloor(ABall) <> FLOOR_SOLID) then
  begin // Landed in some sort of liquid
    TMobjBaseRoutines.P_RemoveMobj(ABall);
    exit;
  end;

  if (ABall.z <= ABall.floorz) and (ABall.momz <> 0) then
  begin // Bounce
    LNewAngle := false;
    LAngle := 0;
    LTarget := Pmobj_t(ABall.special1);
    if Assigned(LTarget) then
    begin
      if LTarget.flags and MF_SHOOTABLE = 0 then
      begin // Target died
        ABall.special1 := 0;
      end
      else
      begin // Seek
        LAngle := TRendererMain.R_PointToAngle2(ABall.x, ABall.y, LTarget.x, LTarget.y);
        LNewAngle := true;
      end;
    end
    else
    begin // Find new target
      for LI := 0 to 15 do
      begin
        TMapBaseRoutines.P_AimLineAttack(ABall, LAngle, 10 * 64 * FRACUNIT);
        if (Assigned(TMapAim.LineTarget)) and (ABall.target <> TMapAim.LineTarget) then
        begin
          ABall.special1 := NativeInt(TMapAim.LineTarget);
          LAngle := TRendererMain.R_PointToAngle2(ABall.x, ABall.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
          LNewAngle := true;
          break;
        end;
        LAngle := LAngle + ANG45 div 2;
      end
    end;
    if LNewAngle then
    begin
      ABall.angle := LAngle;
      LAngle := LAngle shr ANGLETOFINESHIFT;
      ABall.momx := TEngineFixedRoutines.FixedMul(ABall.info.speed, TEngineTableRoutines.finecosine[LAngle]);
      ABall.momy := TEngineFixedRoutines.FixedMul(ABall.info.speed, TEngineTableRoutines.finesine[LAngle]);
    end;
    TMobjBaseRoutines.P_SetMobjState(ABall, statenum_t(ABall.info.spawnstate));
    TSoundRoutines.S_StartSound(ABall, Ord(sfx_pstop));
  end
  else
  begin // Explode
    ABall.flags := ABall.flags or MF_NOGRAVITY;
    ABall.flags2 := ABall.flags2 and not MF2_LOGRAV;
    TSoundRoutines.S_StartSound(ABall, Ord(sfx_phohit));
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_SpawnRippers
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_SpawnRippers(AActor: Pmobj_t);
var
  LI: integer;
  LAngle: angle_t;
  LRipper: Pmobj_t;
begin
  for LI := 0 to 7 do
  begin
    LRipper := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_RIPPER));
    LAngle := LI * ANG45;
    LRipper.target := AActor.target;
    LRipper.angle := LAngle;
    LAngle := LAngle shr ANGLETOFINESHIFT;
    LRipper.momx := TEngineFixedRoutines.FixedMul(LRipper.info.speed, TEngineTableRoutines.finecosine[LAngle]);
    LRipper.momy := TEngineFixedRoutines.FixedMul(LRipper.info.speed, TEngineTableRoutines.finesine[LAngle]);
    TMobjBaseRoutines.P_CheckMissileSpawn(LRipper);
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_FireCrossbowPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireCrossbowPL1(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LPmo: Pmobj_t;
begin
  LPmo := APlayer.mo;
  APlayer.ammo[Ord(am_crossbow)] := APlayer.ammo[Ord(am_crossbow)] - USE_CBOW_AMMO_1;
  TMobjBaseRoutines.P_SpawnPlayerMissile(LPmo, Ord(MT_CRBOWFX1));
  TMobjRoutines.P_SPMAngle(LPmo, Ord(MT_CRBOWFX3), LPmo.angle - (ANG45 div 10));
  TMobjRoutines.P_SPMAngle(LPmo, Ord(MT_CRBOWFX3), LPmo.angle + (ANG45 div 10));
end;

//----------------------------------------------------------------------------
//
// PROC A_FireCrossbowPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireCrossbowPL2(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LPmo: Pmobj_t;
begin
  LPmo := APlayer.mo;
  if TGameSession.DeathMatch <> 0 then
    APlayer.ammo[Ord(am_crossbow)] := APlayer.ammo[Ord(am_crossbow)] - USE_CBOW_AMMO_1
  else
    APlayer.ammo[Ord(am_crossbow)] := APlayer.ammo[Ord(am_crossbow)] - USE_CBOW_AMMO_2;

  TMobjBaseRoutines.P_SpawnPlayerMissile(LPmo, Ord(MT_CRBOWFX2));
  TMobjRoutines.P_SPMAngle(LPmo, Ord(MT_CRBOWFX2), LPmo.angle - (ANG45 div 10));
  TMobjRoutines.P_SPMAngle(LPmo, Ord(MT_CRBOWFX2), LPmo.angle + (ANG45 div 10));
  TMobjRoutines.P_SPMAngle(LPmo, Ord(MT_CRBOWFX3), LPmo.angle - (ANG45 div 5));
  TMobjRoutines.P_SPMAngle(LPmo, Ord(MT_CRBOWFX3), LPmo.angle + (ANG45 div 5));
end;

//----------------------------------------------------------------------------
//
// PROC A_BoltSpark
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_BoltSpark(ABolt: Pmobj_t);
var
  LSpark: Pmobj_t;
begin
  if TEngineRandomRoutines.P_Random > 50 then
  begin
    LSpark := TMobjBaseRoutines.P_SpawnMobj(ABolt.x, ABolt.y, ABolt.z, Ord(MT_CRBOWFX4));
    LSpark.x := LSpark.x + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
    LSpark.y := LSpark.y + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  end;
end;

//----------------------------------------------------------------------------
//
// PROC A_FireSkullRodPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FireSkullRodPL1(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LMo: Pmobj_t;
begin
  if APlayer.ammo[Ord(am_skullrod)] < USE_SKRD_AMMO_1 then
    exit;

  APlayer.ammo[Ord(am_skullrod)] := APlayer.ammo[Ord(am_skullrod)] - USE_SKRD_AMMO_1;
  LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_HORNRODFX1));
  // Randomize the first frame
  if (Assigned(LMo)) and (TEngineRandomRoutines.P_Random > 128) then
    TMobjBaseRoutines.P_SetMobjState(LMo, S_HRODFX1_2);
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
class procedure THereticWeaponActions.A_FireSkullRodPL2(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if TGameSession.DeathMatch <> 0 then
    APlayer.ammo[Ord(am_skullrod)] := APlayer.ammo[Ord(am_skullrod)] - USE_SKRD_AMMO_1
  else
    APlayer.ammo[Ord(am_skullrod)] := APlayer.ammo[Ord(am_skullrod)] - USE_SKRD_AMMO_2;

  TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_HORNRODFX2));

  // Use MissileMobj instead of the return value from
  // P_SpawnPlayerMissile because we need to give info to the mobj
  // even if it exploded immediately.

  if TGameSession.NetGame then // Multi-player game
    TMobjRoutines.MissileMobj.special2 := TPlayerArtifactRoutines.P_GetPlayerNum(APlayer)
  else // Always use red missiles in single player games
    TMobjRoutines.MissileMobj.special2 := 2;

  if Assigned(TMapAim.LineTarget) then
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
class procedure THereticWeaponActions.A_SkullRodPL2Seek(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SeekerMissile(AActor, ANG1 * 10, ANG1 * 30);
end;

//----------------------------------------------------------------------------
//
// PROC A_AddPlayerRain
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_AddPlayerRain(AActor: Pmobj_t);
var
  LPlayerNum: integer;
  LPlayer: Pplayer_t;
begin
  if TGameSession.NetGame then
    LPlayerNum := AActor.special2
  else
    LPlayerNum := 0;

  if not TGameSession.PlayerInGame[LPlayerNum] then // Player left the game
    exit;

  LPlayer := @TGameSession.Players[LPlayerNum];
  if LPlayer.health <= 0 then  // Player is dead
    exit;

  if (Assigned(LPlayer.rain1)) and (Assigned(LPlayer.rain2)) then
  begin // Terminate an active rain
    if (LPlayer.rain1.health < LPlayer.rain2.health) then
    begin
      if LPlayer.rain1.health > 16 then
        LPlayer.rain1.health := 16;
      LPlayer.rain1 := nil;
    end
    else
    begin
      if LPlayer.rain2.health > 16 then
        LPlayer.rain2.health := 16;
      LPlayer.rain2 := nil;
    end;
  end;
  // Add rain mobj to list
  if Assigned(LPlayer.rain1) then
    LPlayer.rain2 := AActor
  else
    LPlayer.rain1 := AActor;
end;

//----------------------------------------------------------------------------
//
// PROC A_SkullRodStorm
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_SkullRodStorm(AActor: Pmobj_t);
var
  LX: fixed_t;
  LY: fixed_t;
  LMo: Pmobj_t;
  LPlayerNum: integer;
  LPlayer: Pplayer_t;
begin
  dec(AActor.health);
  if AActor.health <= 0 then // JVAL: check!
  begin
    TMobjBaseRoutines.P_SetMobjState(AActor, S_NULL);
    if TGameSession.NetGame then
      LPlayerNum := AActor.special2
    else
      LPlayerNum := 0;

    if not TGameSession.PlayerInGame[LPlayerNum] then // Player left the game
      exit;

    LPlayer := @TGameSession.Players[LPlayerNum];
    if LPlayer.health <= 0 then  // Player is dead
      exit;

    if LPlayer.rain1 = AActor then
      LPlayer.rain1 := nil
    else if LPlayer.rain2 = AActor then
      LPlayer.rain2 := nil;
    exit;
  end;
  if TEngineRandomRoutines.P_Random < 25 then // Fudge rain frequency
    exit;

  LX := AActor.x + ((TEngineRandomRoutines.P_Random and 127) - 64) * FRACUNIT;
  LY := AActor.y + ((TEngineRandomRoutines.P_Random and 127) - 64) * FRACUNIT;
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, ONCEILINGZ, Ord(MT_RAINPLR1) + AActor.special2);
  LMo.target := AActor.target;
  LMo.momx := 1; // Force collision detection
  LMo.momz := -LMo.info.speed;
  LMo.special2 := AActor.special2; // Transfer player number
  TMobjBaseRoutines.P_CheckMissileSpawn(LMo);
  if AActor.special1 and 31 = 0 then
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_ramrain));

  inc(AActor.special1);
end;

//----------------------------------------------------------------------------
//
// PROC A_RainImpact
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_RainImpact(AActor: Pmobj_t);
begin
  if AActor.z > AActor.floorz then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(Ord(S_RAINAIRXPLR1_1) + AActor.special2))
  else if TEngineRandomRoutines.P_Random < 40 then
    TMobjBaseRoutines.P_HitFloor(AActor);
end;

//----------------------------------------------------------------------------
//
// PROC A_HideInCeiling
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_HideInCeiling(AActor: Pmobj_t);
begin
  AActor.z := AActor.ceilingz + 4 * FRACUNIT;
end;

//----------------------------------------------------------------------------
//
// PROC A_FirePhoenixPL1
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FirePhoenixPL1(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
begin
  APlayer.ammo[Ord(am_phoenixrod)] := APlayer.ammo[Ord(am_phoenixrod)] - USE_PHRD_AMMO_1;
  TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_PHOENIXFX1));
  //P_SpawnPlayerMissile(player.mo, MT_MNTRFX2);
  LAngle := APlayer.mo.angle+ANG180;
  LAngle := LAngle shr ANGLETOFINESHIFT;
  APlayer.mo.momx := APlayer.mo.momx + TEngineFixedRoutines.FixedMul(4 * FRACUNIT, TEngineTableRoutines.finecosine[LAngle]);
  APlayer.mo.momy := APlayer.mo.momy + TEngineFixedRoutines.FixedMul(4 * FRACUNIT, TEngineTableRoutines.finesine[LAngle]);
end;

//----------------------------------------------------------------------------
//
// PROC A_PhoenixPuff
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_PhoenixPuff(AActor: Pmobj_t);
var
  LPuff: Pmobj_t;
  LAngle: angle_t;
begin
  TMobjBaseRoutines.P_SeekerMissile(AActor, ANG1 * 5, ANG1 * 10);
  LPuff := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_PHOENIXPUFF));
  LAngle := AActor.angle + ANG90;
  LAngle := LAngle shr ANGLETOFINESHIFT;
  LPuff.momx := TEngineFixedRoutines.FixedMul(85196, TEngineTableRoutines.finecosine[LAngle]);
  LPuff.momy := TEngineFixedRoutines.FixedMul(85196, TEngineTableRoutines.finesine[LAngle]);
  LPuff.momz := 0;
  LPuff := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_PHOENIXPUFF));
  LAngle := AActor.angle - ANG90;
  LAngle := LAngle shr ANGLETOFINESHIFT;
  LPuff.momx := TEngineFixedRoutines.FixedMul(85196, TEngineTableRoutines.finecosine[LAngle]);
  LPuff.momy := TEngineFixedRoutines.FixedMul(85196, TEngineTableRoutines.finesine[LAngle]);
  LPuff.momz := 0;
end;

//----------------------------------------------------------------------------
//
// PROC A_InitPhoenixPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_InitPhoenixPL2(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  APlayer.flamecount := FLAME_THROWER_TICS;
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
class procedure THereticWeaponActions.A_FirePhoenixPL2(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LMo: Pmobj_t;
  LPmo: Pmobj_t;
  LAngle: angle_t;
  LX, LY, LZ: fixed_t;
  LSlope: fixed_t;
begin
  dec(APlayer.flamecount);
  if APlayer.flamecount = 0 then
  begin // Out of flame
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_PHOENIXATK2_4);
    APlayer.refire := 0;
    exit;
  end;

  LPmo := APlayer.mo;
  LAngle := LPmo.angle;
  LX := LPmo.x + ((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512);
  LY := LPmo.y + ((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512);
  LZ := LPmo.z + 26 * FRACUNIT + (APlayer.lookdir * FRACUNIT) div 173;
  if LPmo.flags2 and MF2_FEETARECLIPPED <> 0 then
    LZ := LZ - FOOTCLIPSIZE;

  LSlope := (APlayer.lookdir * FRACUNIT) div 173 + FRACUNIT div 10;
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PHOENIXFX2));
  LMo.target := LPmo;
  LMo.angle := LAngle;
  LMo.momx := LPmo.momx + TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
  LMo.momy := LPmo.momy + TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
  LMo.momz := TEngineFixedRoutines.FixedMul(LMo.info.speed, LSlope);
  if(APlayer.refire = 0) or (TTickState.LevelTime mod 38 = 0) then
    TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_phopow));

  TMobjBaseRoutines.P_CheckMissileSpawn(LMo);
end;

//----------------------------------------------------------------------------
//
// PROC A_ShutdownPhoenixPL2
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_ShutdownPhoenixPL2(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  APlayer.ammo[Ord(am_phoenixrod)] := APlayer.ammo[Ord(am_phoenixrod)] - USE_PHRD_AMMO_2;
end;

//----------------------------------------------------------------------------
//
// PROC A_FlameEnd
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FlameEnd(AActor: Pmobj_t);
begin
  AActor.momz := AActor.momz + $18000;
end;

//----------------------------------------------------------------------------
//
// PROC A_FloatPuff
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_FloatPuff(APuff: Pmobj_t);
begin
  APuff.momz := APuff.momz + 117964;
end;

//---------------------------------------------------------------------------
//
// PROC A_GauntletAttack
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_GauntletAttack(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LDamage: integer;
  LSlope: integer;
  LRandVal: integer;
  LDist: fixed_t;
begin
  APsp.sx := ((TEngineRandomRoutines.P_Random and 3) - 2) * FRACUNIT;
  APsp.sy := WEAPONTOP + (TEngineRandomRoutines.P_Random and 3) * FRACUNIT;
  LAngle := APlayer.mo.angle;
  if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
  begin
    LDamage := TEngineMapBlockRoutines.HITDICE(2);
    LDist := 4 * TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer);
    LAngle := LAngle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $20000);
    TMobjRoutines.PuffType := MT_GAUNTLETPUFF2;
  end
  else
  begin
    LDamage := TEngineMapBlockRoutines.HITDICE(2);
    LDist := TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer) + 1;
    LAngle := LAngle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $40000);
    TMobjRoutines.PuffType := MT_GAUNTLETPUFF1;
  end;
  LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, LDist);
  TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, LDist, LSlope, LDamage);
  if not Assigned(TMapAim.LineTarget) then
  begin
    if TEngineRandomRoutines.P_Random > 64 then
    begin
      if APlayer.extralight > 0 then
        APlayer.extralight := 0
      else
        APlayer.extralight := 1;
    end;
    TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_gntful));
    exit;
  end;
  LRandVal := TEngineRandomRoutines.P_Random;
  if LRandVal < 64 then
    APlayer.extralight := 0
  else if LRandVal < 160 then
    APlayer.extralight := 1
  else
    APlayer.extralight := 2;

  if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
  begin
    TInteractionRoutines.P_GiveBody(APlayer, LDamage div 2);
    TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_gntpow));
  end
  else
    TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_gnthit));

  // turn to face target
  LAngle := TRendererMain.R_PointToAngle2(APlayer.mo.x, APlayer.mo.y,  TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  if LAngle - APlayer.mo.angle > ANG180 then
  begin
    if LAngle - APlayer.mo.angle < $FFFFFFFF - ANG90 div 20 then
      APlayer.mo.angle := LAngle + ANG90 div 21
    else
      APlayer.mo.angle := APlayer.mo.angle - ANG90 div 20;
  end
  else
  begin
    if LAngle - APlayer.mo.angle > ANG90 div 20 then
      APlayer.mo.angle := LAngle - ANG90 div 21
    else
      APlayer.mo.angle := APlayer.mo.angle + ANG90 div 20;
  end;
  APlayer.mo.flags := APlayer.mo.flags or MF_JUSTATTACKED;
end;

//==============================================================================
//
// P_UpdateBeak
//
//==============================================================================
class procedure THereticWeaponActions.P_UpdateBeak(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  APsp.sy := WEAPONTOP + TDelphiRoutines._SHL(APlayer.chickenPeck, FRACBITS - 1);
end;

//---------------------------------------------------------------------------
//
// PROC A_BeakReady
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.A_BeakReady(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  if APlayer.cmd.buttons and BT_ATTACK <> 0 then
  begin // Chicken beak attack
    APlayer.attackdown := true;
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_CHICPLAY_ATK1);
    if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
      TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_BEAKATK2_1)
    else
      TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_BEAKATK1_1);

    TEnemyBaseRoutines.P_NoiseAlert(APlayer.mo, APlayer.mo);
  end
  else
  begin
    if APlayer.mo.state = @TInfoRoutines.states[Ord(S_CHICPLAY_ATK1)] then  // Take out of attack state
      TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_CHICPLAY);
    APlayer.attackdown := false;
  end;
end;

//---------------------------------------------------------------------------
//
// PROC P_ActivateBeak
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.P_ActivateBeak(APlayer: Pplayer_t);
begin
  APlayer.pendingweapon := wp_nochange;
  APlayer.readyweapon := wp_beak;
  APlayer.psprites[Ord(ps_weapon)].sy := WEAPONTOP;
  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), S_BEAKREADY);
end;

//---------------------------------------------------------------------------
//
// PROC P_PostChickenWeapon
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure THereticWeaponActions.P_PostChickenWeapon(APlayer: Pplayer_t; AWeapon: weapontype_t);
begin
  if AWeapon = wp_beak then // Should never happen
    AWeapon := wp_staff;

  APlayer.pendingweapon := wp_nochange;
  APlayer.readyweapon := AWeapon;
  APlayer.psprites[Ord(ps_weapon)].sy := WEAPONBOTTOM;
  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), statenum_t(TPspriteHState.wpnlev1info[Ord(AWeapon)].upstate));
end;

//==============================================================================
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
  if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
    result := statenum_t(TPspriteHState.wpnlev2info[Ord(APlayer.readyweapon)].downstate)
  else
    result := statenum_t(TPspriteHState.wpnlev1info[Ord(APlayer.readyweapon)].downstate);
end;

//==============================================================================
//
// TPspriteGameRules.RaisedState
//
//==============================================================================
class function TPspriteGameRules.RaisedState(const APlayer: Pplayer_t): statenum_t;
begin
  if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
    result := statenum_t(TPspriteHState.wpnlev2info[Ord(APlayer.readyweapon)].readystate)
  else
    result := statenum_t(TPspriteHState.wpnlev1info[Ord(APlayer.readyweapon)].readystate);
end;

//==============================================================================
//
// TPspriteGameRules.StaysLowered
//
//==============================================================================
class function TPspriteGameRules.StaysLowered(const APlayer: Pplayer_t): boolean;
begin
  result := APlayer.chickenTics <> 0;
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
  TWeaponBaseActions.P_CheckAmmo(APlayer);
end;

end.
