{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Doom for the weapon sprites (p_pspr)      }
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
  FF_FULLBRIGHT = $8000; // flag in thing->frame
  FF_FRAMEMASK = $7fff;

type
  /// <summary>
  ///   What Doom does in the weapon sprite code of p_pspr (issue #185, step 2f-3). The routines that
  ///   are the same in the games are in IdTech1\Base\p_pspr.pas; the weapons and what depends on the record of the player stay here
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TPspriteGameRules = class sealed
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
  TDoomWeaponActions = class sealed
  public
    // Typed constant made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old variable
    const
      // plasma cells for a bfg attack
      p_bfgcells: integer = 40;
  public
    //==============================================================================
    //
    // A_WeaponReady
    //
    //==============================================================================
    /// <summary>
    ///   Weapon idle action: leaves the attack animation, plays the chainsaw idle sound, handles pending weapon changes
    ///   (lowering the weapon), fires when the attack key is held, and applies the weapon bob.
    /// </summary>
    class procedure A_WeaponReady(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CheckReload
    //
    //==============================================================================
    /// <summary>
    ///   Checks the ammo of the ready weapon after a shot and switches to another weapon if it is out (the super
    ///   shotgun reload check is disabled in the code).
    /// </summary>
    class procedure A_CheckReload(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_GunFlash
    //
    //==============================================================================
    /// <summary>Puts the player in the second attack frame and starts the muzzle flash overlay of the weapon.</summary>
    class procedure A_GunFlash(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Punch
    //
    //==============================================================================
    /// <summary>
    ///   Fist attack: hits the target in melee range with 1d10 times 2 damage (times 10 with the berserk strength
    ///   power), turning the player toward the victim.
    /// </summary>
    class procedure A_Punch(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Saw
    //
    //==============================================================================
    /// <summary>
    ///   Chainsaw attack: cuts the target in melee range for 2 times 1d10 damage, plays the hit or miss sound and turns
    ///   the player toward the victim.
    /// </summary>
    class procedure A_Saw(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireMissile
    //
    //==============================================================================
    /// <summary>Rocket launcher fire: consumes one rocket and spawns an MT_ROCKET missile from the player.</summary>
    class procedure A_FireMissile(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireBFG
    //
    //==============================================================================
    /// <summary>BFG9000 fire: consumes the BFG cell cost and spawns an MT_BFG projectile from the player.</summary>
    class procedure A_FireBFG(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FirePlasma
    //
    //==============================================================================
    /// <summary>
    ///   Plasma rifle fire: consumes one cell, picks a random flash frame and spawns an MT_PLASMA projectile.
    /// </summary>
    class procedure A_FirePlasma(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FirePistol
    //
    //==============================================================================
    /// <summary>
    ///   Pistol fire: plays the pistol sound, consumes one bullet, starts the flash and shoots one hitscan bullet
    ///   (accurate on the first shot, with spread while refiring).
    /// </summary>
    class procedure A_FirePistol(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireShotgun
    //
    //==============================================================================
    /// <summary>
    ///   Shotgun fire: plays the shotgun sound, consumes one shell, starts the flash and shoots seven hitscan pellets.
    /// </summary>
    class procedure A_FireShotgun(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireShotgun2
    //
    //==============================================================================
    /// <summary>
    ///   Super shotgun fire: plays the double barrel sound, consumes two shells, starts the flash and shoots twenty
    ///   hitscan pellets with wide horizontal and vertical spread.
    /// </summary>
    class procedure A_FireShotgun2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireCGun
    //
    //==============================================================================
    /// <summary>
    ///   Chaingun fire: plays the pistol sound and, when ammo is left, consumes one bullet, picks the flash frame from
    ///   the current chaingun frame and shoots one hitscan bullet (accurate on the first shot).
    /// </summary>
    class procedure A_FireCGun(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Light1
    //
    //==============================================================================
    /// <summary>Weapon flash action: lights the area slightly by setting the player extra light to 1.</summary>
    class procedure A_Light1(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Light2
    //
    //==============================================================================
    /// <summary>Weapon flash action: lights the area more by setting the player extra light to 2.</summary>
    class procedure A_Light2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BFGSpray
    //
    //==============================================================================
    /// <summary>
    ///   Explosion of the BFG ball: casts 40 aim rays over a 90 degree fan centred on the projectile angle from the
    ///   player who fired it, and damages every target hit (15 times 1d8, summed) with a flash on each victim.
    /// </summary>
    class procedure A_BFGSpray(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BFGsound
    //
    //==============================================================================
    /// <summary>BFG wind-up: plays the BFG charge sound for the player.</summary>
    class procedure A_BFGsound(player: Pplayer_t; psp: Ppspdef_t); static;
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
    ///   Tells whether the ready weapon has enough ammo for one shot (the BFG cell cost, 2 shells for the super
    ///   shotgun, the per-shot amount of MBF21 weapons, else 1); when not, picks the best other weapon as pending,
    ///   starts lowering the current one and returns False.
    /// </summary>
    class function P_CheckAmmo(player: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_BringUpWeapon
    // Starts bringing the pending weapon up from the bottom of the screen
    //
    //==============================================================================
    /// <summary>
    ///   Starts raising the pending weapon (the ready one when none is pending), plays the chainsaw start sound and
    ///   sets the first state of the new weapon.
    /// </summary>
    class procedure P_BringUpWeapon(player: Pplayer_t); static;

    //==============================================================================
    //
    // P_FireWeapon
    //
    //==============================================================================
    /// <summary>
    ///   Starts the attack of the ready weapon if there is ammo: puts the player in the attack frame, enters the weapon
    ///   attack state (the hold state when refiring) and, unless the weapon is silent, alerts the monsters that hear
    ///   the noise.
    /// </summary>
    class procedure P_FireWeapon(player: Pplayer_t); static;
  end;


implementation

uses
  p_pspr,
  d_delphi,
  g_game,
  i_system,
  info,
//
// Needs to include the precompiled
//  sprite animation tables.
// Header generated by multigen utility.
// This includes all the data for thing animation,
// i.e. the Thing Atrributes table
// and the Frame Sequence table.
  doomdef,
  d_event,
  d_items,
  m_rnd,
  p_common,
  p_local,
  p_tick,
  p_mobj,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_map,
  p_inter,
  p_user,
  r_main,
  s_sound,
// State.
  doomstat,
// Data.
  sounddata;

//
// P_CalcSwing
//

// The first set is where the weapon preferences from             // killough,
// default.cfg are stored. These values represent the keys used   // phares
// in DOOM2 to bring up the weapon, i.e. 6 = plasma gun. These    //    |
// are NOT the wp_* constants.                                    //    V
// They are TWeaponLocalActions.weapon_preferences.

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TWeaponLocalActions = class sealed
  public
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old variables
    const
      weapon_preferences: array[0..1] of array [0..Ord(NUMWEAPONS)] of integer = (
        (6, 9, 4, 3, 2, 8, 5, 7, 1, 0),  // !compatibility preferences
        (6, 9, 4, 3, 2, 8, 5, 7, 1, 0)   //  compatibility preferences
      );
      // Weapons recoil, amount depending on the weapon (phares)
      recoil_values: array[0..Ord(NUMWEAPONS) - 1] of integer = ( // phares
        10, // wp_fist
        10, // wp_pistol
        30, // wp_shotgun
        10, // wp_chaingun
        100,// wp_missile
        20, // wp_plasma
        100,// wp_bfg
        0,  // wp_chainsaw
        80  // wp_supershotgun
      );
  public
    class function P_SwitchWeaponMBF21(player: Pplayer_t): weapontype_t; static;
    class procedure P_SubtractAmmo(player: Pplayer_t; const vanilla_amount: integer); static;
    class procedure A_FireSomething(player: Pplayer_t; adder: integer); static;
    class procedure P_GunShot(mo: Pmobj_t; accurate: boolean); static;
  end;

//==============================================================================
// P_SwitchWeaponMBF21
//
// mbf21: [XA] fixed version of P_SwitchWeapon that correctly
// takes each weapon's ammotype and ammopershot into account,
// instead of blindly assuming both.
//
//==============================================================================
class function TWeaponLocalActions.P_SwitchWeaponMBF21(player: Pplayer_t): weapontype_t;
var
  currentweapon, newweapon: weapontype_t;
  i: integer;
  checkweapon: weapontype_t;
  ammotype: ammotype_t;
begin
  currentweapon := player.readyweapon;
  newweapon := currentweapon;

  for i := 0 to Ord(NUMWEAPONS) do
  begin
    checkweapon := wp_nochange;
    case TWeaponLocalActions.weapon_preferences[0][i] of
      1:
        if player.powers[Ord(pw_strength)] <> 0 then // allow chainsaw override
          checkweapon := wp_fist;
      0:
        checkweapon := wp_fist;
      2:
        checkweapon := wp_pistol;
      3:
        checkweapon := wp_shotgun;
      4:
        checkweapon := wp_chaingun;
      5:
        checkweapon := wp_missile;
      6:
        if TGameStatState.gamemode <> shareware then
          checkweapon := wp_plasma;
      7:
        if TGameStatState.gamemode <> shareware then
          checkweapon := wp_bfg;
      8:
        checkweapon := wp_chainsaw;
      9:
        if TGameStatState.gamemode = commercial then
          checkweapon := wp_supershotgun;
    end;

    if (checkweapon <> wp_nochange) and (player.weaponowned[Ord(checkweapon)] <> 0) then
    begin
      ammotype := TItemsState.weaponinfo[Ord(checkweapon)].ammo;
      if (ammotype = am_noammo) or (player.ammo[Ord(ammotype)] >= TItemsState.weaponinfo[Ord(checkweapon)].ammopershot) then
      begin
        newweapon := checkweapon;
        break;
      end;
    end;
  end;
  result := newweapon;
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

  if player.pendingweapon = wp_chainsaw then
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_sawup));

  if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
    if player.pendingweapon = wp_nochange then
      player.pendingweapon := TWeaponLocalActions.P_SwitchWeaponMBF21(player);

  newstate := statenum_t(TItemsState.weaponinfo[Ord(player.pendingweapon)].upstate);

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
begin
  ammo := TItemsState.weaponinfo[Ord(player.readyweapon)].ammo;

  // Minimal amount for one shot varies.
  if TItemsState.weaponinfo[Ord(player.readyweapon)].intflags and WIF_ENABLEAPS <> 0 then
    count := TItemsState.weaponinfo[Ord(player.readyweapon)].ammopershot
  else if player.readyweapon = wp_bfg then
    count := TDoomWeaponActions.p_bfgcells
  else if player.readyweapon = wp_supershotgun then
    count := 2 // Double barrel.
  else
    count := 1; // Regular.

  // Some do not need ammunition anyway.
  // Return if current ammunition sufficient.
  if (ammo = am_noammo) or (player.ammo[Ord(ammo)] >= count) then
  begin
    result := true;
    exit;
  end;

  // Out of ammo, pick a weapon to change to.
  // Preferences are set here.
  if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
    player.pendingweapon := TWeaponLocalActions.P_SwitchWeaponMBF21(player)
  else
  begin
    repeat
      if (player.weaponowned[Ord(wp_plasma)] <> 0) and
         (player.ammo[Ord(am_cell)] <> 0) and
        (TGameStatState.gamemode <> shareware) then
        player.pendingweapon := wp_plasma
      else if (player.weaponowned[Ord(wp_supershotgun)] <> 0) and
              (player.ammo[Ord(am_shell)] > 2) and
              (TGameStatState.gamemode = commercial) then
        player.pendingweapon := wp_supershotgun
      else if (player.weaponowned[Ord(wp_chaingun)] <> 0) and
              (player.ammo[Ord(am_clip)] <> 0) then
        player.pendingweapon := wp_chaingun
      else if (player.weaponowned[Ord(wp_shotgun)] <> 0) and
              (player.ammo[Ord(am_shell)] <> 0) then
        player.pendingweapon := wp_shotgun
      else if (player.ammo[Ord(am_clip)] <> 0) then
        player.pendingweapon := wp_pistol
      else if (player.weaponowned[Ord(wp_chainsaw)] <> 0) then
        player.pendingweapon := wp_chainsaw
      else if (player.weaponowned[Ord(wp_missile)] <> 0) and
              (player.ammo[Ord(am_misl)] <> 0) then
        player.pendingweapon := wp_missile
      else if (player.weaponowned[Ord(wp_bfg)] <> 0) and
              (player.ammo[Ord(am_cell)] > TDoomWeaponActions.p_bfgcells) and
              (TGameStatState.gamemode <> shareware) then
        player.pendingweapon := wp_bfg
      else
        // If everything fails.
        player.pendingweapon := wp_fist;

    until not (player.pendingweapon = wp_nochange);
  end;

  // Now set appropriate weapon overlay.
  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].downstate));

  result := false;
end;

//==============================================================================
//
// P_SubtractAmmo
// Subtracts ammo, w/compat handling. In mbf21, use
// readyweapon's "ammopershot" field if it's explicitly
// defined in dehacked; otherwise use the amount specified
// by the codepointer instead (Doom behavior)
//
// [XA] NOTE: this function is for handling Doom's native
// attack pointers; of note, the new A_ConsumeAmmo mbf21
// codepointer does NOT call this function, since it doesn't
// have to worry about any compatibility shenanigans.
//
//==============================================================================
class procedure TWeaponLocalActions.P_SubtractAmmo(player: Pplayer_t; const vanilla_amount: integer);
var
  amount: integer;
  ammotype: ammotype_t;
begin
  ammotype := TItemsState.weaponinfo[Ord(player.readyweapon)].ammo;
  if TGameRoutines.G_PlayingEngineVersion < VERSION207 then
  begin
    if Ord(ammotype) < Ord(NUMAMMO) then
      Dec(player.ammo[Ord(ammotype)], vanilla_amount);
    exit;
  end;

  if ammotype = am_noammo then
    exit; // [XA] hmm... I guess vanilla/boom will go out of bounds then?

  if TItemsState.weaponinfo[Ord(player.readyweapon)].intflags and WIF_ENABLEAPS <> 0 then
    amount := TItemsState.weaponinfo[Ord(player.readyweapon)].ammopershot
  else
    amount := vanilla_amount;

  Dec(player.ammo[Ord(ammotype)], amount);

  if player.ammo[Ord(ammotype)] < 0 then
    player.ammo[Ord(ammotype)] := 0;
end;

//==============================================================================
//
// P_FireWeapon.
//
//==============================================================================
class procedure TWeaponBaseActions.P_FireWeapon(player: Pplayer_t);
var
  newstate: statenum_t;
begin
  if P_CheckAmmo(player) then
  begin
    TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_ATK1);
    if (player.refire > 0) and (TItemsState.weaponinfo[Ord(player.readyweapon)].holdatkstate > 0) then
      newstate := statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].holdatkstate)
    else
      newstate := statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].atkstate);
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), newstate);
    if TItemsState.weaponinfo[Ord(player.readyweapon)].mbf21bits and WPF_SILENT = 0 then
      TEnemyBaseRoutines.P_NoiseAlert(player.mo, player.mo);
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
class procedure TDoomWeaponActions.A_WeaponReady(player: Pplayer_t; psp: Ppspdef_t);
var
  newstate: statenum_t;
  angle: integer;
begin
  // get out of attack state
  if (player.mo.state = @TInfoRoutines.states[Ord(S_PLAY_ATK1)]) or
     (player.mo.state = @TInfoRoutines.states[Ord(S_PLAY_ATK2)]) then
    TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY);

  if (player.readyweapon = wp_chainsaw) and
     (psp.state = @TInfoRoutines.states[Ord(S_SAW)]) then
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_sawidl));

  // check for change
  //  if player is dead, put the weapon away
  if (player.pendingweapon <> wp_nochange) or (player.health = 0) then
  begin
    // change weapon
    //  (pending weapon should allready be validated)
    newstate := statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].downstate);
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), newstate);
    exit;
  end;

  // check for fire
  //  the missile launcher and bfg do not auto fire
  if player.cmd.buttons and BT_ATTACK <> 0 then
  begin
    if not player.attackdown or (TItemsState.weaponinfo[Ord(player.readyweapon)].mbf21bits and WPF_NOAUTOFIRE = 0) then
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

//==============================================================================
//
// A_CheckReload
//
//==============================================================================
class procedure TDoomWeaponActions.A_CheckReload(player: Pplayer_t; psp: Ppspdef_t);
begin
  TWeaponBaseActions.P_CheckAmmo(player);
{
#if 0
    if (player->ammo[am_shell]<2)
  TPspriteRoutines.P_SetPsprite (player, ps_weapon, S_DSNR1);
#endif
}
end;

// Weapons now recoil, amount depending on the weapon.              // phares
//                                                                  //   |
// The P_SetPsprite call in each of the weapon firing routines      //   V
// was moved here so the recoil could be synched with the
// muzzle flash, rather than the pressing of the trigger.
// The BFG delay caused this to be necessary.
// The amounts are TWeaponLocalActions.recoil_values.

//==============================================================================
//
// A_FireSomething
//
//==============================================================================
class procedure TWeaponLocalActions.A_FireSomething(player: Pplayer_t; adder: integer);
begin
  TPspriteRoutines.P_SetPsprite(player, Ord(ps_flash),
    statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].flashstate + adder));

  // killough 3/27/98: prevent recoil in no-clipping mode
  if player.mo.flags and MF_NOCLIP = 0 then
    if player.mo.flags4_ex and MF4_EX_RECOIL <> 0 then
      TPlayerThinkRoutines.P_Thrust(player, ANG180 + player.mo.angle,
               2048 * TWeaponLocalActions.recoil_values[Ord(player.readyweapon)]);  // phares
end;

//==============================================================================
//
// A_GunFlash
//
//==============================================================================
class procedure TDoomWeaponActions.A_GunFlash(player: Pplayer_t; psp: Ppspdef_t);
begin
  TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_ATK2);
  TWeaponLocalActions.A_FireSomething(player, 0);
end;

//==============================================================================
//
// WEAPON ATTACKS
//
// A_Punch
//
//==============================================================================
class procedure TDoomWeaponActions.A_Punch(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  damage: integer;
  slope: integer;
  mrange: integer;
begin
  damage := (TEngineRandomRoutines.P_Random mod 10 + 1) * 2;

  if player.powers[Ord(pw_strength)] <> 0 then
    damage := damage * 10;

  angle := player.mo.angle;
  angle := angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 18);
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
  begin
    slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange, MF2_EX_FRIEND);
    if TMapAim.LineTarget = nil then
      slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange);
  end
  else
    slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange);

  TMapBaseRoutines.P_LineAttack(player.mo, angle, mrange, slope, damage);

  // turn to face target
  if TMapAim.LineTarget <> nil then
  begin
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_punch));
    player.mo.angle :=
      TRendererMain.R_PointToAngle2(player.mo.x, player.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  end;
end;

//==============================================================================
//
// A_Saw
//
//==============================================================================
class procedure TDoomWeaponActions.A_Saw(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  damage: integer;
  slope: integer;
  mrange: integer;
begin
  damage := 2 * (TEngineRandomRoutines.P_Random mod 10 + 1);
  angle := player.mo.angle;
  angle := angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 18);

  // use meleerange + 1 so that the puff doesn't skip the flash
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
  begin
    slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange + 1, MF2_EX_FRIEND);
    if TMapAim.LineTarget = nil then
      slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange + 1);
  end
  else
    slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange + 1);

  TMapBaseRoutines.P_LineAttack(player.mo, angle, mrange + 1, slope, damage);

  if TMapAim.LineTarget = nil then
  begin
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_sawful));
    exit;
  end;

  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_sawhit));

  // turn to face target
  angle :=
    TRendererMain.R_PointToAngle2(player.mo.x, player.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);
  if angle - player.mo.angle > ANG180 then
  begin
    if integer(angle - player.mo.angle) < - integer(ANG90 div 20) then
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
// A_FireMissile
//
//==============================================================================
class procedure TDoomWeaponActions.A_FireMissile(player: Pplayer_t; psp: Ppspdef_t);
begin
  TWeaponLocalActions.P_SubtractAmmo(player, 1);
  TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_ROCKET));
end;

//==============================================================================
//
// A_FireBFG
//
//==============================================================================
class procedure TDoomWeaponActions.A_FireBFG(player: Pplayer_t; psp: Ppspdef_t);
begin
  TWeaponLocalActions.P_SubtractAmmo(player, TDoomWeaponActions.p_bfgcells);
  TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_BFG));
end;

//==============================================================================
//
// A_FirePlasma
//
//==============================================================================
class procedure TDoomWeaponActions.A_FirePlasma(player: Pplayer_t; psp: Ppspdef_t);
begin
  TWeaponLocalActions.P_SubtractAmmo(player, 1);
  TWeaponLocalActions.A_FireSomething(player, TEngineRandomRoutines.P_Random and 1);

  TPspriteRoutines.P_SetPsprite(player,
    Ord(ps_flash), statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].flashstate + (TEngineRandomRoutines.P_Random and 1)));

  TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_PLASMA));
end;

//==============================================================================
//
// P_GunShot
//
//==============================================================================
class procedure TWeaponLocalActions.P_GunShot(mo: Pmobj_t; accurate: boolean);
var
  angle: angle_t;
  damage: integer;
begin
  damage := 5 * ((TEngineRandomRoutines.P_Random mod 3) + 1);
  angle := mo.angle;

  if not accurate then
    angle := angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 18);

  TMapBaseRoutines.P_LineAttack(mo, angle, MISSILERANGE, TCommonAttackActions.bulletslope, damage);
end;

//==============================================================================
//
// A_FirePistol
//
//==============================================================================
class procedure TDoomWeaponActions.A_FirePistol(player: Pplayer_t; psp: Ppspdef_t);
begin
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_pistol));

  TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_ATK2);

  TWeaponLocalActions.P_SubtractAmmo(player, 1);

  TWeaponLocalActions.A_FireSomething(player,0);  // phares

  TCommonAttackActions.P_BulletSlope(player.mo);
  TWeaponLocalActions.P_GunShot(player.mo, player.refire = 0);
end;

//==============================================================================
//
// A_FireShotgun
//
//==============================================================================
class procedure TDoomWeaponActions.A_FireShotgun(player: Pplayer_t; psp: Ppspdef_t);
var
  i: integer;
begin
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_shotgn));
  TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_ATK2);

  TWeaponLocalActions.P_SubtractAmmo(player, 1);

  TWeaponLocalActions.A_FireSomething(player, 0); // phares

  TCommonAttackActions.P_BulletSlope(player.mo);

  for i := 0 to 6 do
    TWeaponLocalActions.P_GunShot(player.mo, false);
end;

//==============================================================================
//
// A_FireShotgun2
//
//==============================================================================
class procedure TDoomWeaponActions.A_FireShotgun2(player: Pplayer_t; psp: Ppspdef_t);
var
  i: integer;
  angle: angle_t;
  damage: integer;
begin
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_dshtgn));
  TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_ATK2);

  TWeaponLocalActions.P_SubtractAmmo(player, 2);

  TWeaponLocalActions.A_FireSomething(player, 0); // phares

  TCommonAttackActions.P_BulletSlope(player.mo);

  for i := 0 to 19 do
  begin
    damage := 5 * ((TEngineRandomRoutines.P_Random mod 3) + 1);
    angle := player.mo.angle;
    angle := angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 19);
    TMapBaseRoutines.P_LineAttack(player.mo, angle, MISSILERANGE,
      TCommonAttackActions.bulletslope + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 5), damage);
  end;
end;

//==============================================================================
//
// A_FireCGun
//
//==============================================================================
class procedure TDoomWeaponActions.A_FireCGun(player: Pplayer_t; psp: Ppspdef_t);
begin
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_pistol));

  if player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)] = 0 then
    exit;

  TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_ATK2);

  TWeaponLocalActions.P_SubtractAmmo(player, 1);

  TWeaponLocalActions.A_FireSomething(player, TDelphiRoutines.pDiff(psp.state, @TInfoRoutines.states[Ord(S_CHAIN1)], SizeOf(state_t))); // phares

  TCommonAttackActions.P_BulletSlope(player.mo);

  TWeaponLocalActions.P_GunShot(player.mo, player.refire = 0);
end;

//==============================================================================
//
// A_Light1
//
//==============================================================================
class procedure TDoomWeaponActions.A_Light1(player: Pplayer_t; psp: Ppspdef_t);
begin
  player.extralight := 1;
end;

//==============================================================================
//
// A_Light2
//
//==============================================================================
class procedure TDoomWeaponActions.A_Light2(player: Pplayer_t; psp: Ppspdef_t);
begin
  player.extralight := 2;
end;

//==============================================================================
//
// A_BFGSpray
// Spawn a BFG explosion on every monster in view
//
//==============================================================================
class procedure TDoomWeaponActions.A_BFGSpray(mo: Pmobj_t);
var
  i: integer;
  j: integer;
  damage: integer;
  an: angle_t;
  dan: angle_t;
begin
  // offset angles from its attack angle
{ JVAL -> original code was: ---------------
  for i := 0 to 39 do
  begin
    an := mo.angle - ANG90 div 2 + (ANG90 div 40) * i;
-----------------}
  an := mo.angle - ANG90 div 2;
  dan := ANG90 div 40;
  for i := 0 to 39 do
  begin
    an := an + dan;

    // mo->target is the originator (player)
    //  of the missile
    TMapBaseRoutines.P_AimLineAttack(mo.target, an, 16 * 64 * FRACUNIT);

    if TMapAim.LineTarget = nil then
      continue;

    TMobjBaseRoutines.P_SpawnMobj(
      TMapAim.LineTarget.x, TMapAim.LineTarget.y, TMapAim.LineTarget.z + TDelphiRoutines._SHR(TMapAim.LineTarget.height, 2), Ord(MT_EXTRABFG));

    damage := 0;
    for j := 0 to 14 do
      damage := damage + (TEngineRandomRoutines.P_Random and 7) + 1;

    TInteractionRoutines.P_DamageMobj(TMapAim.LineTarget, mo.target, mo.target, damage);
  end;
end;

//==============================================================================
//
// A_BFGsound
//
//==============================================================================
class procedure TDoomWeaponActions.A_BFGsound(player: Pplayer_t; psp: Ppspdef_t);
begin
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_bfg));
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
  result := statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].downstate);
end;

//==============================================================================
//
// TPspriteGameRules.RaisedState
//
//==============================================================================
class function TPspriteGameRules.RaisedState(const player: Pplayer_t): statenum_t;
begin
  result := statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].readystate);
end;

//==============================================================================
//
// TPspriteGameRules.StaysLowered
//
//==============================================================================
class function TPspriteGameRules.StaysLowered(const player: Pplayer_t): boolean;
begin
  result := false;
end;

//==============================================================================
//
// TPspriteGameRules.AfterLowered
//
//==============================================================================
class procedure TPspriteGameRules.AfterLowered(const player: Pplayer_t);
begin
  if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
    if player.pendingweapon = wp_nochange then
      player.pendingweapon := TWeaponLocalActions.P_SwitchWeaponMBF21(player);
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
