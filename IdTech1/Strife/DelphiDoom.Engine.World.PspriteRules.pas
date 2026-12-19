{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Strife for the weapon sprites (p_pspr)    }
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
  ///   What Strife does in the weapon sprite code of p_pspr (issue #185, step 2f-3). The routines that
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
  TStrifeWeaponActions = class sealed
  public
    //==============================================================================
    //
    // A_WeaponReady
    //
    //==============================================================================
    /// <summary>
    ///   Ready weapon frame: leaves the attack pose, starts the flamethrower idle sound, lowers the weapon if a change
    ///   is pending or the player is dead, fires on attack, and bobs the weapon sprite.
    /// </summary>
    class procedure A_WeaponReady(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CheckReload
    //
    //==============================================================================
    /// <summary>
    ///   Checks whether there is ammo for the ready weapon (switching away if not) and restarts the crossbow animation
    ///   sprite.
    /// </summary>
    class procedure A_CheckReload(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_GunFlash
    //
    //==============================================================================
    /// <summary>Puts the player in the firing pose and starts the weapon's muzzle flash state.</summary>
    class procedure A_GunFlash(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Punch
    //
    //==============================================================================
    /// <summary>
    ///   Punch dagger attack: damage scales with stamina and strength, aims within melee range, plays a flesh or metal
    ///   hit sound, turns to the target and alerts nearby Acolytes.
    /// </summary>
    class procedure A_Punch(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireMissile
    //
    //==============================================================================
    /// <summary>Fires a mini-missile with accuracy-dependent angle spread and uses one missile ammo.</summary>
    class procedure A_FireMissile(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Light1
    //
    //==============================================================================
    /// <summary>Sets the player's extra light to 1 for a weapon flash.</summary>
    class procedure A_Light1(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Light2
    //
    //==============================================================================
    /// <summary>Sets the player's extra light to 2 for a weapon flash.</summary>
    class procedure A_Light2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_GunFlashThinker
    //
    //==============================================================================
    /// <summary>
    ///   Restores the flash sprite after firing: the Sigil's level-specific glow when it is upgraded, otherwise no
    ///   flash.
    /// </summary>
    class procedure A_GunFlashThinker(player: Pplayer_t; pspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireElectricBolt
    //
    //==============================================================================
    /// <summary>
    ///   Fires an electric crossbow bolt with accuracy-dependent angle error, uses one bolt and plays the crossbow
    ///   sound.
    /// </summary>
    class procedure A_FireElectricBolt(player: Pplayer_t; pspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FirePoisonBolt
    //
    //==============================================================================
    /// <summary>
    ///   Fires a poison crossbow bolt with accuracy-dependent angle error, uses one bolt and plays the crossbow sound.
    /// </summary>
    class procedure A_FirePoisonBolt(player: Pplayer_t; pspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireRifle
    //
    //==============================================================================
    /// <summary>
    ///   Fires the assault rifle: plays the sound and, with ammo, uses one bullet and fires one hitscan shot that is
    ///   accurate on the first shot of a burst.
    /// </summary>
    class procedure A_FireRifle(player: Pplayer_t; pspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireFlameThrower
    //
    //==============================================================================
    /// <summary>
    ///   Fires the flamethrower: uses one cell and spawns a fireball missile with random spread and a small upward
    ///   kick.
    /// </summary>
    class procedure A_FireFlameThrower(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireMauler1
    //
    //==============================================================================
    /// <summary>
    ///   Mauler primary fire: with at least 20 cells, spends 20 and fires twenty spread hitscan pellets.
    /// </summary>
    class procedure A_FireMauler1(player: Pplayer_t; pspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireMauler2
    //
    //==============================================================================
    /// <summary>
    ///   Mauler alternate fire: hurts the player for 20, spends 30 cells, launches a torpedo and pushes the player
    ///   backwards.
    /// </summary>
    class procedure A_FireMauler2(player: Pplayer_t; pspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_MaulerSound
    //
    //==============================================================================
    /// <summary>Plays the Mauler charge sound and jitters the weapon sprite randomly.</summary>
    class procedure A_MaulerSound(player: Pplayer_t; psp: pspdef_t); static;

    //==============================================================================
    //
    // A_FireGrenade
    //
    //==============================================================================
    /// <summary>
    ///   Fires a high-explosive or phosphorus grenade lobbed from the left or right side, with pitch-based lift, bounce
    ///   flag and one ammo used.
    /// </summary>
    class procedure A_FireGrenade(player: Pplayer_t; pspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_SigilSound
    //
    //==============================================================================
    /// <summary>Plays the Sigil charge sound and raises the extra light to 2.</summary>
    class procedure A_SigilSound(player: Pplayer_t; pspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireSigil
    //
    //==============================================================================
    /// <summary>
    ///   Fires the Sigil: first hurts the player (ignoring armor), then performs the attack of its current level
    ///   (lightning, projectile, spread, tracer or mega blast).
    /// </summary>
    class procedure A_FireSigil(player: Pplayer_t; pspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_SigilShock
    //
    //==============================================================================
    /// <summary>Sets the extra light to -3 for the dark flash of the Sigil.</summary>
    class procedure A_SigilShock(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_TorpedoExplode
    //
    //==============================================================================
    /// <summary>
    ///   Mauler torpedo explosion: scatters eighty torpedo spread mortars around the compass, owned by the torpedo's
    ///   shooter.
    /// </summary>
    class procedure A_TorpedoExplode(actor: Pmobj_t); static;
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
    ///   Returns True if the ready weapon has enough ammo; otherwise picks the next best Strife weapon, starts lowering
    ///   the current one and returns False.
    /// </summary>
    class function P_CheckAmmo(player: Pplayer_t): boolean; static;

    //==============================================================================
    //
    // P_BringUpWeapon
    // Starts bringing the pending weapon up from the bottom of the screen
    //
    //==============================================================================
    /// <summary>
    ///   Raises the pending weapon from the screen bottom, starts the flamethrower idle sound and sets the crossbow or
    ///   Sigil flash sprite.
    /// </summary>
    class procedure P_BringUpWeapon(player: Pplayer_t); static;

    //==============================================================================
    //
    // P_FireWeapon
    //
    //==============================================================================
    /// <summary>
    ///   Starts the weapon's attack (or hold-attack) state if ammo allows, poses the player and raises a noise alert
    ///   for loud weapons.
    /// </summary>
    class procedure P_FireWeapon(player: Pplayer_t); static;
  end;


implementation

uses
  p_pspr,
  d_delphi,
  g_game,
  info,
  doomdef,
  d_event,
  d_items,
  m_rnd,
  i_system,
  p_common,
  p_local,
  p_tick,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_map,
  p_inter,
  p_user,
  r_main,
  s_sound,
// Data.
  sounddata;

const
// plasma cells for a bfg attack
  BFGCELLS = 40;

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

  if player.pendingweapon = wp_flame then
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_flidl));  // villsa [STRIFE] flame sounds

  newstate := statenum_t(TItemsState.weaponinfo[Ord(player.pendingweapon)].upstate);

  player.psprites[Ord(ps_weapon)].sy := WEAPONBOTTOM;

  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), newstate);

  // villsa [STRIFE] set various flash states
  if player.pendingweapon = wp_elecbow then
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_flash), S_XBOW_10) // 31
  else if (player.pendingweapon = wp_sigil) and (player.sigiltype <> 0) then
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_flash), statenum_t(Ord(S_SIGH_00) + player.sigiltype)) // 117
  else
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_flash), S_NULL);

  player.pendingweapon := wp_nochange;

end;

//==============================================================================
//
// P_CheckAmmo
// Returns true if there is enough ammo to shoot.
// If not, selects the next weapon to use.
//
// villsa [STRIFE] Changes to handle Strife weapons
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
  else if player.readyweapon = wp_torpedo then
    count := 30
  else if player.readyweapon = wp_mauler then
    count := 20
  else
    count := 1;      // Regular.

  // Some do not need ammunition anyway.
  // Return if current ammunition sufficient.
  if (ammo = am_noammo) or (player.ammo[Ord(ammo)] >= count) then
  begin
    result := true;
    exit;
  end;

  // Out of ammo, pick a weapon to change to.
  // Preferences are set here.

  // villsa [STRIFE] new weapon preferences
  if player.weaponowned[Ord(wp_mauler)] and (player.ammo[Ord(am_cell)] >= 20) then
    player.pendingweapon := wp_mauler

  else if player.weaponowned[Ord(wp_rifle)] and (player.ammo[Ord(am_bullets)] > 0) then
    player.pendingweapon := wp_rifle

  else if player.weaponowned[Ord(wp_elecbow)] and (player.ammo[Ord(am_elecbolts)] > 0) then
    player.pendingweapon := wp_elecbow

  else if player.weaponowned[Ord(wp_missile)] and (player.ammo[Ord(am_missiles)] > 0) then
    player.pendingweapon := wp_missile

  else if player.weaponowned[Ord(wp_flame)] and (player.ammo[Ord(am_cell)] > 0) then
    player.pendingweapon := wp_flame

  else if player.weaponowned[Ord(wp_hegrenade)] and (player.ammo[Ord(am_hegrenades)] > 0) then
    player.pendingweapon := wp_hegrenade

  else if player.weaponowned[Ord(wp_poisonbow)] and (player.ammo[Ord(am_poisonbolts)] > 0) then
    player.pendingweapon := wp_poisonbow

  else if player.weaponowned[Ord(wp_wpgrenade)] and (player.ammo[Ord(am_wpgrenades)] > 0) then
    player.pendingweapon := wp_wpgrenade

    // BUG: This will *never* be selected for an automatic switch because the
    // normal Mauler is higher priority and uses less ammo.
  else if player.weaponowned[Ord(wp_torpedo)] and (player.ammo[Ord(am_cell)] >= 30) then
    player.pendingweapon := wp_torpedo

  else
    player.pendingweapon := wp_fist;

  // Now set appropriate weapon overlay.
  TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].downstate));

  result := false;
end;

//==============================================================================
//
// P_FireWeapon.
//
// villsa [STRIFE] Changes for player state and weapons
//
//==============================================================================
class procedure TWeaponBaseActions.P_FireWeapon(player: Pplayer_t);
var
  newstate: statenum_t;
begin
  if P_CheckAmmo(player) then
  begin
    TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_05); // 292
    if (player.refire > 0) and (TItemsState.weaponinfo[Ord(player.readyweapon)].holdatkstate > 0) then
      newstate := statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].holdatkstate)
    else
      newstate := statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].atkstate);
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_weapon), newstate);
    // villsa [STRIFE] exclude these weapons from causing noise
    if (Ord(player.readyweapon) > Ord(wp_elecbow)) and (player.readyweapon <> wp_poisonbow) then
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
class procedure TStrifeWeaponActions.A_WeaponReady(player: Pplayer_t; psp: Ppspdef_t);
var
  newstate: statenum_t;
  angle: integer;
begin
  // get out of attack state
  if (player.mo.state = @TInfoRoutines.states[Ord(S_PLAY_05)]) or     // 292
     (player.mo.state = @TInfoRoutines.states[Ord(S_PLAY_06)]) then   // 293
    TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_00); // 287

  // villsa [STRIFE] check for wp_flame instead of chainsaw
  // haleyjd 09/06/10: fixed state (00 rather than 01)
  if (player.readyweapon = wp_flame) and
     (psp.state = @TInfoRoutines.states[Ord(S_FLMT_00)]) then // 62
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_flidl));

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
    if (not player.attackdown) or
       ((player.readyweapon <> wp_missile) and (player.readyweapon <> wp_torpedo)) then // villsa [STRIFE] replace bfg with torpedo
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
class procedure TStrifeWeaponActions.A_CheckReload(player: Pplayer_t; psp: Ppspdef_t);
begin
  TWeaponBaseActions.P_CheckAmmo(player);

  // villsa [STRIFE] set animating sprite for crossbow
  if player.readyweapon = wp_elecbow then
    TPspriteRoutines.P_SetPsprite(player, Ord(player.readyweapon), S_XBOW_10);
end;

//==============================================================================
//
// A_GunFlash
//
//==============================================================================
class procedure TStrifeWeaponActions.A_GunFlash(player: Pplayer_t; psp: Ppspdef_t);
begin
  TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_06);
  TPspriteRoutines.P_SetPsprite(player, Ord(ps_flash), statenum_t(TItemsState.weaponinfo[Ord(player.readyweapon)].flashstate));
end;

//
// WEAPON ATTACKS
//

//==============================================================================
//
// A_Punch
//
//==============================================================================
class procedure TStrifeWeaponActions.A_Punch(player: Pplayer_t; psp: Ppspdef_t);
var
  angle: angle_t;
  damage: integer;
  slope: integer;
  stamina: integer;
  mrange: integer;
begin
  // villsa [STRIFE] new damage formula
  // haleyjd 09/19/10: seriously corrected...
  stamina := player.stamina;
  damage := (TEngineRandomRoutines.P_Random and ((stamina div 10) + 7)) * ((stamina div 10) + 2);

  if player.powers[Ord(pw_strength)] <> 0 then
    damage := damage * 10;

  angle := player.mo.angle;
  angle := angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 18);
  mrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(player);
  slope := TMapBaseRoutines.P_AimLineAttack(player.mo, angle, mrange);
  TMapBaseRoutines.P_LineAttack(player.mo, angle, mrange, slope, damage);

  // turn to face target
  if TMapAim.LineTarget <> nil then
  begin
    // villsa [STRIFE] check for non-flesh types
    if TMapAim.LineTarget.flags and MF_NOBLOOD <> 0 then
      TSoundRoutines.S_StartSound(player.mo, Ord(sfx_mtalht))
    else
      TSoundRoutines.S_StartSound(player.mo, Ord(sfx_meatht));

    player.mo.angle :=
      TRendererMain.R_PointToAngle2(player.mo.x, player.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);

    // villsa [STRIFE] apply flag
    player.mo.flags := player.mo.flags or MF_JUSTATTACKED;

    // villsa [STRIFE] do punch alert routine
    TStrifeMonsterActions.P_DoPunchAlert(player.mo, TMapAim.LineTarget);
  end
  else
    TSoundRoutines.S_StartSound (player.mo, Ord(sfx_swish));
end;

//==============================================================================
//
// A_FireFlameThrower
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireFlameThrower(player: Pplayer_t; psp: Ppspdef_t);
var
  mo: Pmobj_t;
begin
  TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_06);
  dec(player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)]);
  player.mo.angle := player.mo.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 18);

  mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_SFIREBALL));
  mo.momz := mo.momz + (5 * FRACUNIT);
end;

//==============================================================================
//
// A_FireMissile
//
// villsa [STRIFE] completly new compared to the original
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireMissile(player: Pplayer_t; psp: Ppspdef_t);
var
  an: angle_t;
begin
  // haleyjd 09/19/10: I previously missed an add op that meant it should be
  // accuracy * 5, not 4. Checks out with other sources.
  an := player.mo.angle;
  player.mo.angle := player.mo.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 19 - (player.accuracy * 5) div 100);
  TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_06);
  dec(player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)]);
  TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_MINIMISSLE));
  player.mo.angle := an;
end;

//==============================================================================
//
// A_FireMauler2
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireMauler2(player: Pplayer_t; pspr: Ppspdef_t);
begin
  TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_06);
  TInteractionRoutines.P_DamageMobj(player.mo, player.mo, nil, 20);
  player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)] :=
    player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)] - 30;
  TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_TORPEDO));
  TPlayerThinkRoutines.P_Thrust(player, player.mo.angle + ANG180, 512000);
end;

//==============================================================================
//
// A_FireGrenade
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireGrenade(player: Pplayer_t; pspr: Ppspdef_t);
var
  _type: integer;
  mo: Pmobj_t;
  st1, st2: Pstate_t;
  an: angle_t;
  radius: fixed_t;
begin
  // decide on what type of grenade to spawn
  if player.readyweapon = wp_hegrenade then
    _type := Ord(MT_HEGRENADE)
  else if player.readyweapon = wp_wpgrenade then
    _type := Ord(MT_PGRENADE)
  else
  begin
    _type := Ord(MT_HEGRENADE);
    I_Warning('A_FireGrenade(): A_FireGrenade used on wrong weapon!'#13#10);
  end;

  dec(player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)]);

  // set flash frame
  st1 := @TInfoRoutines.states[(NativeInt(pspr.state) - NativeInt(@TInfoRoutines.states[0])) div SizeOf(state_t) + TItemsState.weaponinfo[Ord(player.readyweapon)].flashstate];
  st2 := @TInfoRoutines.states[TItemsState.weaponinfo[Ord(player.readyweapon)].atkstate];
  TPspriteRoutines.P_SetPsprite(player, Ord(ps_flash), statenum_t((NativeInt(st1) - NativeInt(st2)) div SizeOf(state_t)));

  player.mo.z := player.mo.z + 32 * FRACUNIT; // ugh
  mo := TMobjRoutines.P_SpawnMortar(player.mo, _type);
  player.mo.z := player.mo.z - 32 * FRACUNIT; // ugh

  // change momz based on player's pitch
  mo.momz := TEngineFixedRoutines.FixedMul((player.lookdir * FRACUNIT) div 160, mo.info.speed) + (8 * FRACUNIT);
  TSoundRoutines.S_StartSound(mo, mo.info.seesound);

  radius := TInfoRoutines.mobjinfo[_type].radius + player.mo.info.radius;
  an := player.mo.angle div ANGLETOFINEUNIT;

  mo.x := mo.x + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[an], radius + (4 * FRACUNIT));
  mo.y := mo.y + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[an], radius + (4 * FRACUNIT));

  // shoot grenade from left or right side?
  if @TInfoRoutines.states[TItemsState.weaponinfo[Ord(player.readyweapon)].atkstate] = pspr.state then
    an := (player.mo.angle - ANG90) div ANGLETOFINEUNIT
  else
    an := (player.mo.angle + ANG90) div ANGLETOFINEUNIT;

  mo.x := mo.x + TEngineFixedRoutines.FixedMul(15 * FRACUNIT, TEngineTableRoutines.finecosine[an]);
  mo.y := mo.y + TEngineFixedRoutines.FixedMul(15 * FRACUNIT, TEngineTableRoutines.finesine[an]);

  // set bounce flag
  mo.flags := mo.flags or MF_BOUNCE;
end;

//==============================================================================
//
// A_FireElectricBolt
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireElectricBolt(player: Pplayer_t; pspr: Ppspdef_t);
var
  an: angle_t;
begin
  an := player.mo.angle;
  // haleyjd 09/19/10: Use 5 mul on accuracy here as well
  player.mo.angle := player.mo.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 18 - (player.accuracy * 5) div 100);
  dec(player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)]);
  TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_ELECARROW));
  player.mo.angle := an;
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_xbow));
end;

//==============================================================================
//
// A_FirePoisonBolt
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FirePoisonBolt(player: Pplayer_t; pspr: Ppspdef_t);
var
  an: angle_t;
begin
  an := player.mo.angle;
  // haleyjd 09/19/10: Use 5 mul on accuracy here as well
  player.mo.angle := player.mo.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 18 - (player.accuracy * 5) div 100);
  dec(player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)]);
  TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_POISARROW));
  player.mo.angle := an;
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_xbow));
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TWeaponLocalActions = class sealed
  public
    class procedure P_GunShot(mo: Pmobj_t; accurate: boolean); static;
  end;

//==============================================================================
//
// P_GunShot
//
// [STRIFE] Modifications to support accuracy.
//
//==============================================================================
class procedure TWeaponLocalActions.P_GunShot(mo: Pmobj_t; accurate: boolean);
var
  angle: angle_t;
  damage: integer;
begin
  angle := mo.angle;

  // villsa [STRIFE] apply player accuracy
  // haleyjd 09/18/10: made some corrections: use 5x accuracy;
  // eliminated order-of-evaluation dependency
  if not accurate then
    angle := angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20 - (Pplayer_t(mo.player).accuracy * 5) div 100);

  // haleyjd 09/18/10 [STRIFE] corrected damage formula and moved down to
  // preserve proper P_Random call order.
  damage := 4 * ((TEngineRandomRoutines.P_Random mod 3) + 1);

  TMapBaseRoutines.P_LineAttack(mo, angle, MISSILERANGE, TCommonAttackActions.bulletslope, damage);
end;

//==============================================================================
//
// A_FireRifle
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireRifle(player: Pplayer_t; pspr: Ppspdef_t);
begin
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_rifle));

  if player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)] > 0 then
  begin
    TMobjBaseRoutines.P_SetMobjState(player.mo, S_PLAY_06); // 293
    dec(player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)]);
    TCommonAttackActions.P_BulletSlope(player.mo);
    if TMapAim.LineTarget <> nil then
      player.mo.target := TMapAim.LineTarget;
    TWeaponLocalActions.P_GunShot(player.mo, player.refire = 0);
  end;
end;

//==============================================================================
//
// A_FireMauler1
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireMauler1(player: Pplayer_t; pspr: Ppspdef_t);
var
  i: integer;
  angle: angle_t;
  damage: integer;
begin
  // haleyjd 09/18/10: Corrected ammo check to use >=
  if player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)] >= 20 then
  begin
    dec(player.ammo[Ord(TItemsState.weaponinfo[Ord(player.readyweapon)].ammo)], 20);
    TCommonAttackActions.P_BulletSlope(player.mo);
    if TMapAim.LineTarget <> nil then
      player.mo.target := TMapAim.LineTarget;
    TSoundRoutines.S_StartSound(player.mo, Ord(sfx_pgrdat));

    for i := 0 to 19 do
    begin
      damage := 5 * ((TEngineRandomRoutines.P_Random and 3) + 1);
      angle := player.mo.angle;
      angle := angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 19);
      TMapBaseRoutines.P_LineAttack(player.mo, angle, 2112 * FRACUNIT,
                         TCommonAttackActions.bulletslope + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 32, damage);
    end;
  end;
end;

//==============================================================================
//
// A_SigilSound
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_SigilSound(player: Pplayer_t; pspr: Ppspdef_t);
begin
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_siglup));
  player.extralight := 2;
end;

//==============================================================================
//
// A_FireSigil
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireSigil(player: Pplayer_t; pspr: Ppspdef_t);
var
  mo: Pmobj_t;
  an: angle_t;
  i: integer;
  damage: integer;
  thrust: fixed_t;
begin
  // keep info on armor because sigil does piercing damage
  i := player.armortype;
  player.armortype := 0;

  // BUG: setting inflictor causes firing the Sigil to always push the player
  // toward the east, no matter what direction he is facing.
  damage := 4 * (player.sigiltype + 1);
  if TGameRoutines.G_NeedsCompatibilityMode then
    TInteractionRoutines.P_DamageMobj(player.mo, player.mo, nil, damage)
  else
  // haleyjd 20140817: [SVE] fix sigil damage thrust to be directional
  // JVAL: Only if not compatibility mode.
  begin
    TInteractionRoutines.P_DamageMobj(player.mo, nil, player.mo, damage);
    if player.mo.mass > 0 then
      thrust := (damage * (FRACUNIT div 8) * 100) div player.mo.mass
    else
      thrust := (damage * (FRACUNIT div 8) * 100) div 500;
    TPlayerThinkRoutines.P_Thrust(player, player.mo.angle + ANG180, thrust);
  end;

  // restore armor
  player.armortype := i;

  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_siglup));

  case player.sigiltype of
    // falling lightning bolts from the sky
    0:
      begin
        TCommonAttackActions.P_BulletSlope(player.mo);
        if TMapAim.LineTarget <> nil then
          player.mo.target := TMapAim.LineTarget;
        if TMapAim.LineTarget <> nil then
        begin
          // haleyjd 09/18/10: corrected z coordinate
          mo := TMobjBaseRoutines.P_SpawnMobj(TMapAim.LineTarget.x, TMapAim.LineTarget.y, ONFLOORZ,
                            Ord(MT_SIGIL_A_GROUND));
          mo.tracer := TMapAim.LineTarget;
        end
        else
        begin
            an := player.mo.angle div ANGLETOFINEUNIT;
            mo := TMobjBaseRoutines.P_SpawnMobj(player.mo.x, player.mo.y, player.mo.z, Ord(MT_SIGIL_A_GROUND));
            mo.momx := mo.momx + TEngineFixedRoutines.FixedMul(28 * FRACUNIT, TEngineTableRoutines.finecosine[an]);
            mo.momy := mo.momy + TEngineFixedRoutines.FixedMul(28 * FRACUNIT, TEngineTableRoutines.finesine[an]);
        end;
        mo.health := -1;
        mo.target := player.mo;
      end;

    // simple projectile
    1:
      begin
        TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_SIGIL_B_SHOT)).health := -1;
      end;

    // spread shot
    2:
      begin
        player.mo.angle := player.mo.angle - ANG90; // starting at 270...
        for i := 0 to 19 do // increment by 1/10 of 90, 20 times.
        begin
          player.mo.angle := player.mo.angle + (ANG90 div 10);
          mo := TMobjRoutines.P_SpawnMortar(player.mo, Ord(MT_SIGIL_C_SHOT));
          mo.health := -1;
          mo.z := player.mo.z + (32 * FRACUNIT);
        end;
        player.mo.angle := player.mo.angle - ANG90; // subtract off the extra 90
      end;

    // tracer attack
    3:
      begin
        TCommonAttackActions.P_BulletSlope(player.mo);
        if TMapAim.LineTarget <> nil then
          player.mo.target := TMapAim.LineTarget;
        if TMapAim.LineTarget <> nil then
        begin
          mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_SIGIL_D_SHOT));
          mo.tracer := TMapAim.LineTarget;
        end
        else
        begin
          an := player.mo.angle div ANGLETOFINEUNIT;
          mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_SIGIL_D_SHOT));
          mo.momx := mo.momx + TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finecosine[an]);
          mo.momy := mo.momy + TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finesine[an]);
        end;
        mo.health := -1;
      end;

    // mega blast
    // JVAL: Doomworld forum thread: https://www.doomworld.com/vb/source-ports/84524-chocolate-strife-a-firesigil/
    4:
      begin
        mo := TMobjBaseRoutines.P_SpawnPlayerMissile(player.mo, Ord(MT_SIGIL_E_SHOT));
        mo.health := -1;
        if TMapAim.LineTarget = nil then
        begin
          if player.lookdir < 0 then
            mo.momz := mo.momz + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[8192], mo.info.speed)
          else
            mo.momz := mo.momz + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[0], mo.info.speed);
        end;
      end;
  end;
end;

//==============================================================================
//
// A_GunFlashThinker
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_GunFlashThinker(player: Pplayer_t; pspr: Ppspdef_t);
begin
  if (player.readyweapon = wp_sigil) and (player.sigiltype <> 0) then
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_flash), statenum_t(Ord(S_SIGH_00) + player.sigiltype))
  else
    TPspriteRoutines.P_SetPsprite(player, Ord(ps_flash), S_NULL);
end;

//==============================================================================
//
// A_Light1
//
//==============================================================================
class procedure TStrifeWeaponActions.A_Light1(player: Pplayer_t; psp: Ppspdef_t);
begin
  player.extralight := 1;
end;

//==============================================================================
//
// A_Light2
//
//==============================================================================
class procedure TStrifeWeaponActions.A_Light2(player: Pplayer_t; psp: Ppspdef_t);
begin
  player.extralight := 2;
end;

//==============================================================================
//
// A_SigilShock
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_SigilShock(player: Pplayer_t; psp: Ppspdef_t);
begin
  player.extralight := -3;
end;

//==============================================================================
//
// A_TorpedoExplode
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_TorpedoExplode(actor: Pmobj_t);
var
  i: integer;
begin
  actor.angle := actor.angle - ANG180;

  for i := 0 to 79 do
  begin
    actor.angle := actor.angle + (ANG90 div 20);
    TMobjRoutines.P_SpawnMortar(actor, Ord(MT_TORPEDOSPREAD)).target := actor.target;
  end;
end;

//==============================================================================
//
// A_MaulerSound
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_MaulerSound(player: Pplayer_t; psp: pspdef_t);
begin
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_proton));
  psp.sx := psp.sx + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  psp.sy := psp.sy + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
end;

//==============================================================================
//
// TPspriteGameRules.AfterMovePsprites
//
//==============================================================================
class procedure TPspriteGameRules.AfterMovePsprites(const player: Pplayer_t);
begin
  // villsa [STRIFE] extra stuff for targeter
  player.psprites[Ord(ps_targleft)].sx :=
        (160 * FRACUNIT) - ((100 - player.accuracy) * FRACUNIT);

  player.psprites[Ord(ps_targright)].sx :=
        ((100 - player.accuracy) * FRACUNIT) + (160 * FRACUNIT);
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
