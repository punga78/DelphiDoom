{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Strife for the weapon sprites (p_pspr)    }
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
  TStrifeWeaponActions = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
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
    class procedure A_WeaponReady(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CheckReload
    //
    //==============================================================================
    /// <summary>
    ///   Checks whether there is ammo for the ready weapon (switching away if not) and restarts the crossbow animation
    ///   sprite.
    /// </summary>
    class procedure A_CheckReload(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_GunFlash
    //
    //==============================================================================
    /// <summary>Puts the player in the firing pose and starts the weapon's muzzle flash state.</summary>
    class procedure A_GunFlash(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Punch
    //
    //==============================================================================
    /// <summary>
    ///   Punch dagger attack: damage scales with stamina and strength, aims within melee range, plays a flesh or metal
    ///   hit sound, turns to the target and alerts nearby Acolytes.
    /// </summary>
    class procedure A_Punch(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireMissile
    //
    //==============================================================================
    /// <summary>Fires a mini-missile with accuracy-dependent angle spread and uses one missile ammo.</summary>
    class procedure A_FireMissile(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Light1
    //
    //==============================================================================
    /// <summary>Sets the player's extra light to 1 for a weapon flash.</summary>
    class procedure A_Light1(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_Light2
    //
    //==============================================================================
    /// <summary>Sets the player's extra light to 2 for a weapon flash.</summary>
    class procedure A_Light2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_GunFlashThinker
    //
    //==============================================================================
    /// <summary>
    ///   Restores the flash sprite after firing: the Sigil's level-specific glow when it is upgraded, otherwise no
    ///   flash.
    /// </summary>
    class procedure A_GunFlashThinker(APlayer: Pplayer_t; APspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireElectricBolt
    //
    //==============================================================================
    /// <summary>
    ///   Fires an electric crossbow bolt with accuracy-dependent angle error, uses one bolt and plays the crossbow
    ///   sound.
    /// </summary>
    class procedure A_FireElectricBolt(APlayer: Pplayer_t; APspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FirePoisonBolt
    //
    //==============================================================================
    /// <summary>
    ///   Fires a poison crossbow bolt with accuracy-dependent angle error, uses one bolt and plays the crossbow sound.
    /// </summary>
    class procedure A_FirePoisonBolt(APlayer: Pplayer_t; APspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireRifle
    //
    //==============================================================================
    /// <summary>
    ///   Fires the assault rifle: plays the sound and, with ammo, uses one bullet and fires one hitscan shot that is
    ///   accurate on the first shot of a burst.
    /// </summary>
    class procedure A_FireRifle(APlayer: Pplayer_t; APspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireFlameThrower
    //
    //==============================================================================
    /// <summary>
    ///   Fires the flamethrower: uses one cell and spawns a fireball missile with random spread and a small upward
    ///   kick.
    /// </summary>
    class procedure A_FireFlameThrower(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireMauler1
    //
    //==============================================================================
    /// <summary>
    ///   Mauler primary fire: with at least 20 cells, spends 20 and fires twenty spread hitscan pellets.
    /// </summary>
    class procedure A_FireMauler1(APlayer: Pplayer_t; APspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireMauler2
    //
    //==============================================================================
    /// <summary>
    ///   Mauler alternate fire: hurts the player for 20, spends 30 cells, launches a torpedo and pushes the player
    ///   backwards.
    /// </summary>
    class procedure A_FireMauler2(APlayer: Pplayer_t; APspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_MaulerSound
    //
    //==============================================================================
    /// <summary>Plays the Mauler charge sound and jitters the weapon sprite randomly.</summary>
    class procedure A_MaulerSound(APlayer: Pplayer_t; APsp: pspdef_t); static;

    //==============================================================================
    //
    // A_FireGrenade
    //
    //==============================================================================
    /// <summary>
    ///   Fires a high-explosive or phosphorus grenade lobbed from the left or right side, with pitch-based lift, bounce
    ///   flag and one ammo used.
    /// </summary>
    class procedure A_FireGrenade(APlayer: Pplayer_t; APspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_SigilSound
    //
    //==============================================================================
    /// <summary>Plays the Sigil charge sound and raises the extra light to 2.</summary>
    class procedure A_SigilSound(APlayer: Pplayer_t; APspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_FireSigil
    //
    //==============================================================================
    /// <summary>
    ///   Fires the Sigil: first hurts the player (ignoring armor), then performs the attack of its current level
    ///   (lightning, projectile, spread, tracer or mega blast).
    /// </summary>
    class procedure A_FireSigil(APlayer: Pplayer_t; APspr: Ppspdef_t); static;

    //==============================================================================
    //
    // A_SigilShock
    //
    //==============================================================================
    /// <summary>Sets the extra light to -3 for the dark flash of the Sigil.</summary>
    class procedure A_SigilShock(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_TorpedoExplode
    //
    //==============================================================================
    /// <summary>
    ///   Mauler torpedo explosion: scatters eighty torpedo spread mortars around the compass, owned by the torpedo's
    ///   shooter.
    /// </summary>
    class procedure A_TorpedoExplode(AActor: Pmobj_t); static;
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
    class function P_CheckAmmo(APlayer: Pplayer_t): boolean; static;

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
    class procedure P_BringUpWeapon(APlayer: Pplayer_t); static;

    //==============================================================================
    //
    // P_FireWeapon
    //
    //==============================================================================
    /// <summary>
    ///   Starts the weapon's attack (or hold-attack) state if ammo allows, poses the player and raises a noise alert
    ///   for loud weapons.
    /// </summary>
    class procedure P_FireWeapon(APlayer: Pplayer_t); static;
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
class procedure TWeaponBaseActions.P_BringUpWeapon(APlayer: Pplayer_t);
var
  LNewstate: statenum_t;
begin
  if APlayer.pendingweapon = wp_nochange then
    APlayer.pendingweapon := APlayer.readyweapon;

  if APlayer.pendingweapon = wp_flame then
    TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_flidl));  // villsa [STRIFE] flame sounds

  LNewstate := statenum_t(TItemsState.weaponinfo[Ord(APlayer.pendingweapon)].upstate);

  APlayer.psprites[Ord(ps_weapon)].sy := WEAPONBOTTOM;

  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), LNewstate);

  // villsa [STRIFE] set various flash states
  if APlayer.pendingweapon = wp_elecbow then
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_flash), S_XBOW_10) // 31
  else if (APlayer.pendingweapon = wp_sigil) and (APlayer.sigiltype <> 0) then
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_flash), statenum_t(Ord(S_SIGH_00) + APlayer.sigiltype)) // 117
  else
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_flash), S_NULL);

  APlayer.pendingweapon := wp_nochange;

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
class function TWeaponBaseActions.P_CheckAmmo(APlayer: Pplayer_t): boolean;
var
  LAmmo: ammotype_t;
  LCount: integer;
begin
  LAmmo := TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo;

  // Minimal amount for one shot varies.
  if TItemsState.weaponinfo[Ord(APlayer.readyweapon)].intflags and WIF_ENABLEAPS <> 0 then
    LCount := TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammopershot
  else if APlayer.readyweapon = wp_torpedo then
    LCount := 30
  else if APlayer.readyweapon = wp_mauler then
    LCount := 20
  else
    LCount := 1;      // Regular.

  // Some do not need ammunition anyway.
  // Return if current ammunition sufficient.
  if (LAmmo = am_noammo) or (APlayer.ammo[Ord(LAmmo)] >= LCount) then
  begin
    result := true;
    exit;
  end;

  // Out of ammo, pick a weapon to change to.
  // Preferences are set here.

  // villsa [STRIFE] new weapon preferences
  if APlayer.weaponowned[Ord(wp_mauler)] and (APlayer.ammo[Ord(am_cell)] >= 20) then
    APlayer.pendingweapon := wp_mauler

  else if APlayer.weaponowned[Ord(wp_rifle)] and (APlayer.ammo[Ord(am_bullets)] > 0) then
    APlayer.pendingweapon := wp_rifle

  else if APlayer.weaponowned[Ord(wp_elecbow)] and (APlayer.ammo[Ord(am_elecbolts)] > 0) then
    APlayer.pendingweapon := wp_elecbow

  else if APlayer.weaponowned[Ord(wp_missile)] and (APlayer.ammo[Ord(am_missiles)] > 0) then
    APlayer.pendingweapon := wp_missile

  else if APlayer.weaponowned[Ord(wp_flame)] and (APlayer.ammo[Ord(am_cell)] > 0) then
    APlayer.pendingweapon := wp_flame

  else if APlayer.weaponowned[Ord(wp_hegrenade)] and (APlayer.ammo[Ord(am_hegrenades)] > 0) then
    APlayer.pendingweapon := wp_hegrenade

  else if APlayer.weaponowned[Ord(wp_poisonbow)] and (APlayer.ammo[Ord(am_poisonbolts)] > 0) then
    APlayer.pendingweapon := wp_poisonbow

  else if APlayer.weaponowned[Ord(wp_wpgrenade)] and (APlayer.ammo[Ord(am_wpgrenades)] > 0) then
    APlayer.pendingweapon := wp_wpgrenade

    // BUG: This will *never* be selected for an automatic switch because the
    // normal Mauler is higher priority and uses less ammo.
  else if APlayer.weaponowned[Ord(wp_torpedo)] and (APlayer.ammo[Ord(am_cell)] >= 30) then
    APlayer.pendingweapon := wp_torpedo

  else
    APlayer.pendingweapon := wp_fist;

  // Now set appropriate weapon overlay.
  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), statenum_t(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].downstate));

  result := false;
end;

//==============================================================================
//
// P_FireWeapon.
//
// villsa [STRIFE] Changes for player state and weapons
//
//==============================================================================
class procedure TWeaponBaseActions.P_FireWeapon(APlayer: Pplayer_t);
var
  LNewstate: statenum_t;
begin
  if P_CheckAmmo(APlayer) then
  begin
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_05); // 292
    if (APlayer.refire > 0) and (TItemsState.weaponinfo[Ord(APlayer.readyweapon)].holdatkstate > 0) then
      LNewstate := statenum_t(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].holdatkstate)
    else
      LNewstate := statenum_t(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].atkstate);
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), LNewstate);
    // villsa [STRIFE] exclude these weapons from causing noise
    if (Ord(APlayer.readyweapon) > Ord(wp_elecbow)) and (APlayer.readyweapon <> wp_poisonbow) then
      TEnemyBaseRoutines.P_NoiseAlert(APlayer.mo, APlayer.mo);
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
class procedure TStrifeWeaponActions.A_WeaponReady(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LNewstate: statenum_t;
  LAngle: integer;
begin
  // get out of attack state
  if (APlayer.mo.state = @TInfoRoutines.states[Ord(S_PLAY_05)]) or     // 292
     (APlayer.mo.state = @TInfoRoutines.states[Ord(S_PLAY_06)]) then   // 293
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_00); // 287

  // villsa [STRIFE] check for wp_flame instead of chainsaw
  // haleyjd 09/06/10: fixed state (00 rather than 01)
  if (APlayer.readyweapon = wp_flame) and
     (APsp.state = @TInfoRoutines.states[Ord(S_FLMT_00)]) then // 62
    TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_flidl));

  // check for change
  //  if player is dead, put the weapon away
  if (APlayer.pendingweapon <> wp_nochange) or (APlayer.health = 0) then
  begin
    // change weapon
    //  (pending weapon should allready be validated)
    LNewstate := statenum_t(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].downstate);
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_weapon), LNewstate);
    exit;
  end;

  // check for fire
  //  the missile launcher and bfg do not auto fire
  if APlayer.cmd.buttons and BT_ATTACK <> 0 then
  begin
    if (not APlayer.attackdown) or
       ((APlayer.readyweapon <> wp_missile) and (APlayer.readyweapon <> wp_torpedo)) then // villsa [STRIFE] replace bfg with torpedo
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

//==============================================================================
//
// A_CheckReload
//
//==============================================================================
class procedure TStrifeWeaponActions.A_CheckReload(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TWeaponBaseActions.P_CheckAmmo(APlayer);

  // villsa [STRIFE] set animating sprite for crossbow
  if APlayer.readyweapon = wp_elecbow then
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(APlayer.readyweapon), S_XBOW_10);
end;

//==============================================================================
//
// A_GunFlash
//
//==============================================================================
class procedure TStrifeWeaponActions.A_GunFlash(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_06);
  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_flash), statenum_t(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].flashstate));
end;

//
// WEAPON ATTACKS
//

//==============================================================================
//
// A_Punch
//
//==============================================================================
class procedure TStrifeWeaponActions.A_Punch(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAngle: angle_t;
  LDamage: integer;
  LSlope: integer;
  LStamina: integer;
  LMrange: integer;
begin
  // villsa [STRIFE] new damage formula
  // haleyjd 09/19/10: seriously corrected...
  LStamina := APlayer.stamina;
  LDamage := (TEngineRandomRoutines.P_Random and ((LStamina div 10) + 7)) * ((LStamina div 10) + 2);

  if APlayer.powers[Ord(pw_strength)] <> 0 then
    LDamage := LDamage * 10;

  LAngle := APlayer.mo.angle;
  LAngle := LAngle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 18);
  LMrange := TCommonGameDependentActions.P_GetPlayerMeleeRange(APlayer);
  LSlope := TMapBaseRoutines.P_AimLineAttack(APlayer.mo, LAngle, LMrange);
  TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, LMrange, LSlope, LDamage);

  // turn to face target
  if Assigned(TMapAim.LineTarget) then
  begin
    // villsa [STRIFE] check for non-flesh types
    if TMapAim.LineTarget.flags and MF_NOBLOOD <> 0 then
      TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_mtalht))
    else
      TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_meatht));

    APlayer.mo.angle :=
      TRendererMain.R_PointToAngle2(APlayer.mo.x, APlayer.mo.y, TMapAim.LineTarget.x, TMapAim.LineTarget.y);

    // villsa [STRIFE] apply flag
    APlayer.mo.flags := APlayer.mo.flags or MF_JUSTATTACKED;

    // villsa [STRIFE] do punch alert routine
    TStrifeMonsterActions.P_DoPunchAlert(APlayer.mo, TMapAim.LineTarget);
  end
  else
    TSoundRoutines.S_StartSound (APlayer.mo, Ord(sfx_swish));
end;

//==============================================================================
//
// A_FireFlameThrower
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireFlameThrower(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LMo: Pmobj_t;
begin
  TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_06);
  dec(APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo)]);
  APlayer.mo.angle := APlayer.mo.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 18);

  LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_SFIREBALL));
  LMo.momz := LMo.momz + (5 * FRACUNIT);
end;

//==============================================================================
//
// A_FireMissile
//
// villsa [STRIFE] completly new compared to the original
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireMissile(APlayer: Pplayer_t; APsp: Ppspdef_t);
var
  LAn: angle_t;
begin
  // haleyjd 09/19/10: I previously missed an add op that meant it should be
  // accuracy * 5, not 4. Checks out with other sources.
  LAn := APlayer.mo.angle;
  APlayer.mo.angle := APlayer.mo.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 19 - (APlayer.accuracy * 5) div 100);
  TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_06);
  dec(APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo)]);
  TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_MINIMISSLE));
  APlayer.mo.angle := LAn;
end;

//==============================================================================
//
// A_FireMauler2
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireMauler2(APlayer: Pplayer_t; APspr: Ppspdef_t);
begin
  TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_06);
  TInteractionRoutines.P_DamageMobj(APlayer.mo, APlayer.mo, nil, 20);
  APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo)] :=
    APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo)] - 30;
  TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_TORPEDO));
  TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle + ANG180, 512000);
end;

//==============================================================================
//
// A_FireGrenade
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireGrenade(APlayer: Pplayer_t; APspr: Ppspdef_t);
var
  L_type: integer;
  LMo: Pmobj_t;
  LSt1, LSt2: Pstate_t;
  LAn: angle_t;
  LRadius: fixed_t;
begin
  // decide on what type of grenade to spawn
  if APlayer.readyweapon = wp_hegrenade then
    L_type := Ord(MT_HEGRENADE)
  else if APlayer.readyweapon = wp_wpgrenade then
    L_type := Ord(MT_PGRENADE)
  else
  begin
    L_type := Ord(MT_HEGRENADE);
    I_Warning('A_FireGrenade(): A_FireGrenade used on wrong weapon!'#13#10);
  end;

  dec(APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo)]);

  // set flash frame
  LSt1 := @TInfoRoutines.states[(NativeInt(APspr.state) - NativeInt(@TInfoRoutines.states[0])) div SizeOf(state_t) + TItemsState.weaponinfo[Ord(APlayer.readyweapon)].flashstate];
  LSt2 := @TInfoRoutines.states[TItemsState.weaponinfo[Ord(APlayer.readyweapon)].atkstate];
  TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_flash), statenum_t((NativeInt(LSt1) - NativeInt(LSt2)) div SizeOf(state_t)));

  APlayer.mo.z := APlayer.mo.z + 32 * FRACUNIT; // ugh
  LMo := TMobjRoutines.P_SpawnMortar(APlayer.mo, L_type);
  APlayer.mo.z := APlayer.mo.z - 32 * FRACUNIT; // ugh

  // change momz based on player's pitch
  LMo.momz := TEngineFixedRoutines.FixedMul((APlayer.lookdir * FRACUNIT) div 160, LMo.info.speed) + (8 * FRACUNIT);
  TSoundRoutines.S_StartSound(LMo, LMo.info.seesound);

  LRadius := TInfoRoutines.mobjinfo[L_type].radius + APlayer.mo.info.radius;
  LAn := APlayer.mo.angle div ANGLETOFINEUNIT;

  LMo.x := LMo.x + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAn], LRadius + (4 * FRACUNIT));
  LMo.y := LMo.y + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAn], LRadius + (4 * FRACUNIT));

  // shoot grenade from left or right side?
  if @TInfoRoutines.states[TItemsState.weaponinfo[Ord(APlayer.readyweapon)].atkstate] = APspr.state then
    LAn := (APlayer.mo.angle - ANG90) div ANGLETOFINEUNIT
  else
    LAn := (APlayer.mo.angle + ANG90) div ANGLETOFINEUNIT;

  LMo.x := LMo.x + TEngineFixedRoutines.FixedMul(15 * FRACUNIT, TEngineTableRoutines.finecosine[LAn]);
  LMo.y := LMo.y + TEngineFixedRoutines.FixedMul(15 * FRACUNIT, TEngineTableRoutines.finesine[LAn]);

  // set bounce flag
  LMo.flags := LMo.flags or MF_BOUNCE;
end;

//==============================================================================
//
// A_FireElectricBolt
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireElectricBolt(APlayer: Pplayer_t; APspr: Ppspdef_t);
var
  LAn: angle_t;
begin
  LAn := APlayer.mo.angle;
  // haleyjd 09/19/10: Use 5 mul on accuracy here as well
  APlayer.mo.angle := APlayer.mo.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 18 - (APlayer.accuracy * 5) div 100);
  dec(APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo)]);
  TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_ELECARROW));
  APlayer.mo.angle := LAn;
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_xbow));
end;

//==============================================================================
//
// A_FirePoisonBolt
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FirePoisonBolt(APlayer: Pplayer_t; APspr: Ppspdef_t);
var
  LAn: angle_t;
begin
  LAn := APlayer.mo.angle;
  // haleyjd 09/19/10: Use 5 mul on accuracy here as well
  APlayer.mo.angle := APlayer.mo.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 18 - (APlayer.accuracy * 5) div 100);
  dec(APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo)]);
  TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_POISARROW));
  APlayer.mo.angle := LAn;
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_xbow));
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TWeaponLocalActions = class sealed
  public
    class procedure P_GunShot(AMo: Pmobj_t; AAccurate: boolean); static;
  end;

//==============================================================================
//
// P_GunShot
//
// [STRIFE] Modifications to support accuracy.
//
//==============================================================================
class procedure TWeaponLocalActions.P_GunShot(AMo: Pmobj_t; AAccurate: boolean);
var
  LAngle: angle_t;
  LDamage: integer;
begin
  LAngle := AMo.angle;

  // villsa [STRIFE] apply player accuracy
  // haleyjd 09/18/10: made some corrections: use 5x accuracy;
  // eliminated order-of-evaluation dependency
  if not AAccurate then
    LAngle := LAngle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20 - (Pplayer_t(AMo.player).accuracy * 5) div 100);

  // haleyjd 09/18/10 [STRIFE] corrected damage formula and moved down to
  // preserve proper P_Random call order.
  LDamage := 4 * ((TEngineRandomRoutines.P_Random mod 3) + 1);

  TMapBaseRoutines.P_LineAttack(AMo, LAngle, MISSILERANGE, TCommonAttackActions.bulletslope, LDamage);
end;

//==============================================================================
//
// A_FireRifle
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireRifle(APlayer: Pplayer_t; APspr: Ppspdef_t);
begin
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_rifle));

  if APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo)] > 0 then
  begin
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_06); // 293
    dec(APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo)]);
    TCommonAttackActions.P_BulletSlope(APlayer.mo);
    if Assigned(TMapAim.LineTarget) then
      APlayer.mo.target := TMapAim.LineTarget;
    TWeaponLocalActions.P_GunShot(APlayer.mo, APlayer.refire = 0);
  end;
end;

//==============================================================================
//
// A_FireMauler1
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireMauler1(APlayer: Pplayer_t; APspr: Ppspdef_t);
var
  LI: integer;
  LAngle: angle_t;
  LDamage: integer;
begin
  // haleyjd 09/18/10: Corrected ammo check to use >=
  if APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo)] >= 20 then
  begin
    dec(APlayer.ammo[Ord(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].ammo)], 20);
    TCommonAttackActions.P_BulletSlope(APlayer.mo);
    if Assigned(TMapAim.LineTarget) then
      APlayer.mo.target := TMapAim.LineTarget;
    TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_pgrdat));

    for LI := 0 to 19 do
    begin
      LDamage := 5 * ((TEngineRandomRoutines.P_Random and 3) + 1);
      LAngle := APlayer.mo.angle;
      LAngle := LAngle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 19);
      TMapBaseRoutines.P_LineAttack(APlayer.mo, LAngle, 2112 * FRACUNIT,
                         TCommonAttackActions.bulletslope + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 32, LDamage);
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
class procedure TStrifeWeaponActions.A_SigilSound(APlayer: Pplayer_t; APspr: Ppspdef_t);
begin
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_siglup));
  APlayer.extralight := 2;
end;

//==============================================================================
//
// A_FireSigil
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_FireSigil(APlayer: Pplayer_t; APspr: Ppspdef_t);
var
  LMo: Pmobj_t;
  LAn: angle_t;
  LI: integer;
  LDamage: integer;
  LThrust: fixed_t;
begin
  // keep info on armor because sigil does piercing damage
  LI := APlayer.armortype;
  APlayer.armortype := 0;

  // BUG: setting inflictor causes firing the Sigil to always push the player
  // toward the east, no matter what direction he is facing.
  LDamage := 4 * (APlayer.sigiltype + 1);
  if TGameRoutines.G_NeedsCompatibilityMode then
    TInteractionRoutines.P_DamageMobj(APlayer.mo, APlayer.mo, nil, LDamage)
  else
  // haleyjd 20140817: [SVE] fix sigil damage thrust to be directional
  // JVAL: Only if not compatibility mode.
  begin
    TInteractionRoutines.P_DamageMobj(APlayer.mo, nil, APlayer.mo, LDamage);
    if APlayer.mo.mass > 0 then
      LThrust := (LDamage * (FRACUNIT div 8) * 100) div APlayer.mo.mass
    else
      LThrust := (LDamage * (FRACUNIT div 8) * 100) div 500;
    TPlayerThinkRoutines.P_Thrust(APlayer, APlayer.mo.angle + ANG180, LThrust);
  end;

  // restore armor
  APlayer.armortype := LI;

  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_siglup));

  case APlayer.sigiltype of
    // falling lightning bolts from the sky
    0:
      begin
        TCommonAttackActions.P_BulletSlope(APlayer.mo);
        if Assigned(TMapAim.LineTarget) then
          APlayer.mo.target := TMapAim.LineTarget;
        if Assigned(TMapAim.LineTarget) then
        begin
          // haleyjd 09/18/10: corrected z coordinate
          LMo := TMobjBaseRoutines.P_SpawnMobj(TMapAim.LineTarget.x, TMapAim.LineTarget.y, ONFLOORZ,
                            Ord(MT_SIGIL_A_GROUND));
          LMo.tracer := TMapAim.LineTarget;
        end
        else
        begin
            LAn := APlayer.mo.angle div ANGLETOFINEUNIT;
            LMo := TMobjBaseRoutines.P_SpawnMobj(APlayer.mo.x, APlayer.mo.y, APlayer.mo.z, Ord(MT_SIGIL_A_GROUND));
            LMo.momx := LMo.momx + TEngineFixedRoutines.FixedMul(28 * FRACUNIT, TEngineTableRoutines.finecosine[LAn]);
            LMo.momy := LMo.momy + TEngineFixedRoutines.FixedMul(28 * FRACUNIT, TEngineTableRoutines.finesine[LAn]);
        end;
        LMo.health := -1;
        LMo.target := APlayer.mo;
      end;

    // simple projectile
    1:
      begin
        TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_SIGIL_B_SHOT)).health := -1;
      end;

    // spread shot
    2:
      begin
        APlayer.mo.angle := APlayer.mo.angle - ANG90; // starting at 270...
        for LI := 0 to 19 do // increment by 1/10 of 90, 20 times.
        begin
          APlayer.mo.angle := APlayer.mo.angle + (ANG90 div 10);
          LMo := TMobjRoutines.P_SpawnMortar(APlayer.mo, Ord(MT_SIGIL_C_SHOT));
          LMo.health := -1;
          LMo.z := APlayer.mo.z + (32 * FRACUNIT);
        end;
        APlayer.mo.angle := APlayer.mo.angle - ANG90; // subtract off the extra 90
      end;

    // tracer attack
    3:
      begin
        TCommonAttackActions.P_BulletSlope(APlayer.mo);
        if Assigned(TMapAim.LineTarget) then
          APlayer.mo.target := TMapAim.LineTarget;
        if Assigned(TMapAim.LineTarget) then
        begin
          LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_SIGIL_D_SHOT));
          LMo.tracer := TMapAim.LineTarget;
        end
        else
        begin
          LAn := APlayer.mo.angle div ANGLETOFINEUNIT;
          LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_SIGIL_D_SHOT));
          LMo.momx := LMo.momx + TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finecosine[LAn]);
          LMo.momy := LMo.momy + TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finesine[LAn]);
        end;
        LMo.health := -1;
      end;

    // mega blast
    // JVAL: Doomworld forum thread: https://www.doomworld.com/vb/source-ports/84524-chocolate-strife-a-firesigil/
    4:
      begin
        LMo := TMobjBaseRoutines.P_SpawnPlayerMissile(APlayer.mo, Ord(MT_SIGIL_E_SHOT));
        LMo.health := -1;
        if not Assigned(TMapAim.LineTarget) then
        begin
          if APlayer.lookdir < 0 then
            LMo.momz := LMo.momz + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[8192], LMo.info.speed)
          else
            LMo.momz := LMo.momz + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[0], LMo.info.speed);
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
class procedure TStrifeWeaponActions.A_GunFlashThinker(APlayer: Pplayer_t; APspr: Ppspdef_t);
begin
  if (APlayer.readyweapon = wp_sigil) and (APlayer.sigiltype <> 0) then
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_flash), statenum_t(Ord(S_SIGH_00) + APlayer.sigiltype))
  else
    TPspriteRoutines.P_SetPsprite(APlayer, Ord(ps_flash), S_NULL);
end;

//==============================================================================
//
// A_Light1
//
//==============================================================================
class procedure TStrifeWeaponActions.A_Light1(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  APlayer.extralight := 1;
end;

//==============================================================================
//
// A_Light2
//
//==============================================================================
class procedure TStrifeWeaponActions.A_Light2(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  APlayer.extralight := 2;
end;

//==============================================================================
//
// A_SigilShock
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_SigilShock(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  APlayer.extralight := -3;
end;

//==============================================================================
//
// A_TorpedoExplode
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_TorpedoExplode(AActor: Pmobj_t);
var
  LI: integer;
begin
  AActor.angle := AActor.angle - ANG180;

  for LI := 0 to 79 do
  begin
    AActor.angle := AActor.angle + (ANG90 div 20);
    TMobjRoutines.P_SpawnMortar(AActor, Ord(MT_TORPEDOSPREAD)).target := AActor.target;
  end;
end;

//==============================================================================
//
// A_MaulerSound
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeWeaponActions.A_MaulerSound(APlayer: Pplayer_t; APsp: pspdef_t);
begin
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_proton));
  APsp.sx := APsp.sx + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  APsp.sy := APsp.sy + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
end;

//==============================================================================
//
// TPspriteGameRules.AfterMovePsprites
//
//==============================================================================
class procedure TPspriteGameRules.AfterMovePsprites(const APlayer: Pplayer_t);
begin
  // villsa [STRIFE] extra stuff for targeter
  APlayer.psprites[Ord(ps_targleft)].sx :=
        (160 * FRACUNIT) - ((100 - APlayer.accuracy) * FRACUNIT);

  APlayer.psprites[Ord(ps_targright)].sx :=
        ((100 - APlayer.accuracy) * FRACUNIT) + (160 * FRACUNIT);
end;

//==============================================================================
//
// TPspriteGameRules.DropWeaponState
//
//==============================================================================
class function TPspriteGameRules.DropWeaponState(const APlayer: Pplayer_t): statenum_t;
begin
  result := statenum_t(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].downstate);
end;

//==============================================================================
//
// TPspriteGameRules.RaisedState
//
//==============================================================================
class function TPspriteGameRules.RaisedState(const APlayer: Pplayer_t): statenum_t;
begin
  result := statenum_t(TItemsState.weaponinfo[Ord(APlayer.readyweapon)].readystate);
end;

//==============================================================================
//
// TPspriteGameRules.StaysLowered
//
//==============================================================================
class function TPspriteGameRules.StaysLowered(const APlayer: Pplayer_t): boolean;
begin
  result := false;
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
