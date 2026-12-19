//------------------------------------------------------------------------------
//
//  DelphiHeretic is a source port of the game Heretic and it is
//  based on original Linux Doom as published by "id Software", on
//  Heretic source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit p_extra;

//
// JVAL
// Extra mobj functions

interface

uses
  m_fixed,
  p_mobj_h;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TExtraRoutines = class sealed
  public
    //==============================================================================
    //
    // A_LowGravity
    //
    //==============================================================================
    /// <summary>
    ///   Gives the actor low gravity: enables gravity and sets the low gravity flags while clearing medium gravity.
    /// </summary>
    class procedure A_LowGravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoGravity
    //
    //==============================================================================
    /// <summary>Removes gravity from the actor (MF_NOGRAVITY) and clears the low and medium gravity flags.</summary>
    class procedure A_NoGravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Gravity
    //
    //==============================================================================
    /// <summary>Restores normal gravity to the actor, clearing no-gravity, low and medium gravity flags.</summary>
    class procedure A_Gravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Generic melee attack with optional state parameters for damage range; faces the target and hits it if in melee
    ///   range.
    /// </summary>
    class procedure A_MeleeAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Die
    //
    //==============================================================================
    /// <summary>
    ///   Kills the actor: clears invulnerability and no-damage flags and applies lethal damage (or its older equivalent
    ///   below engine version 1.14).
    /// </summary>
    class procedure A_Die(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomBulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Parameterized bullet attack: reads spread, number of bullets, damage and puff from the state parameters and
    ///   fires them at the target.
    /// </summary>
    class procedure A_CustomBulletAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Countdown
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the reaction time and explodes the missile when it reaches zero, also clearing the skull-fly flag.
    /// </summary>
    class procedure A_Countdown(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FastChase
    //
    //==============================================================================
    /// <summary>Chase action that runs the Heretic chase logic in its fast mode.</summary>
    class procedure A_FastChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetInvulnerable
    //
    //==============================================================================
    /// <summary>Makes the actor invulnerable by setting MF_EX_INVULNERABLE.</summary>
    class procedure A_SetInvulnerable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetInvulnerable
    //
    //==============================================================================
    /// <summary>Removes the actor's invulnerability by clearing MF_EX_INVULNERABLE.</summary>
    class procedure A_UnSetInvulnerable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatBob
    //
    //==============================================================================
    /// <summary>
    ///   Enables the floating bob on the actor, setting both the extended and the Heretic float bob flags.
    /// </summary>
    class procedure A_FloatBob(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoFloatBob
    //
    //==============================================================================
    /// <summary>Disables the floating bob on the actor, clearing both flags.</summary>
    class procedure A_NoFloatBob(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ComboAttack
    //
    //==============================================================================
    /// <summary>
    ///   Combined melee and missile attack: faces the target and, if in melee range, plays the melee sound and does
    ///   melee damage, otherwise fires its missile.
    /// </summary>
    class procedure A_ComboAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Hitscan bullet attack: faces the target, aims along the line of sight with a random spread and fires bullets
    ///   with damage from the actor info.
    /// </summary>
    class procedure A_BulletAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MediumGravity
    //
    //==============================================================================
    /// <summary>
    ///   Gives the actor medium gravity: clears no-gravity and low gravity and sets the medium gravity flag.
    /// </summary>
    class procedure A_MediumGravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerMessage
    //
    //==============================================================================
    /// <summary>
    ///   Shows a message from the state parameters to the player (the actor or its target); needs valid state
    ///   parameters.
    /// </summary>
    class procedure A_PlayerMessage(actor: Pmobj_t); static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  d_player,
  g_game,
  info,
  m_rnd,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_mobj,
  p_inter,
  p_map,
  p_local,
  p_common,
  s_sound,
  tables;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TExtraLocalRoutines = class sealed
  public
    class procedure A_Missile(actor: Pmobj_t); static;
    class procedure A_NoMissile(actor: Pmobj_t); static;
  end;

//==============================================================================
// A_LowGravity
//
// JVAL
// Low gravity
//
//==============================================================================
class procedure TExtraRoutines.A_LowGravity(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_NOGRAVITY;
  actor.flags2 := actor.flags2 or MF2_LOGRAV;
  actor.flags_ex := actor.flags_ex or MF_EX_LOWGRAVITY;
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
end;

//==============================================================================
// A_NoGravity
//
// JVAL
// Remove gravity
//
//==============================================================================
class procedure TExtraRoutines.A_NoGravity(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_NOGRAVITY;
  actor.flags2 := actor.flags2 and not MF2_LOGRAV;
  actor.flags_ex := actor.flags_ex and not MF_EX_LOWGRAVITY;
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
end;

//==============================================================================
// A_Gravity
//
// JVAL
// Normal gravity
//
//==============================================================================
class procedure TExtraRoutines.A_Gravity(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_NOGRAVITY;
  actor.flags2 := actor.flags2 and not MF2_LOGRAV;
  actor.flags_ex := actor.flags_ex and not MF_EX_LOWGRAVITY;
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
end;

//==============================================================================
//
// JVAL
// Close distance attack
// A_MeleeAttack(mindamage=0; maxdamage=0);
//
//==============================================================================
class procedure TExtraRoutines.A_MeleeAttack(actor: Pmobj_t);
var
  dmin, dmax: integer;  // Minimum and maximum damage
  damage: integer;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    if actor.info.meleesound > 0 then
    begin
      if actor.flags_ex and MF_EX_RANDOMMELEESOUND <> 0 then
        TCommonSoundActions.P_RandomSound(actor, actor.info.meleesound)
      else
        TSoundRoutines.S_StartSound(actor, actor.info.meleesound);
    end;
    if actor.state.params = nil then
      damage := actor.info.meleedamage
    else
    begin
      if actor.state.params.Count = 1 then
      begin
        dmin := actor.state.params.IntVal[0];
        dmax := dmin;
      end
      else
      begin
        dmin := actor.state.params.IntVal[0];
        dmax := actor.state.params.IntVal[1];
      end;
      if dmax < dmin then
      begin
        damage := dmax;
        dmax := dmin;
        dmin := damage;
      end;
      damage := dmin + TEngineRandomRoutines.N_Random mod (dmax - dmin + 1);
    end;
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
  end;
end;

//==============================================================================
//
// A_Die
//
//==============================================================================
class procedure TExtraRoutines.A_Die(actor: Pmobj_t);
begin
  actor.flags_ex := actor.flags_ex and not MF_EX_INVULNERABLE;  // Clear invulnerability flag
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_NODAMAGE;   // Clear no damage flag
  if TGameRoutines.G_PlayingEngineVersion > VERSION114 then
    TInteractionRoutines.P_DamageMobj(actor, nil, nil, 10000)
  else
    TInteractionRoutines.P_DamageMobj(actor, nil, nil, actor.health);
end;

//==============================================================================
// A_CustomBulletAttack
//
// CustomBulletAttack(spread_xy, numbullets, damageperbullet, range)
//
//==============================================================================
class procedure TExtraRoutines.A_CustomBulletAttack(actor: Pmobj_t);
var
  spread_xy: angle_t;
  numbullets: integer;
  damageperbullet: integer;
  range: fixed_t;
  i: integer;
  angle, bangle: angle_t;
  slope: fixed_t;
  rnd: byte;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  if actor.target = nil then
    exit;

  spread_xy := round(actor.state.params.FloatVal[0] * ANG1);
  numbullets := actor.state.params.IntVal[1];
  damageperbullet := actor.state.params.IntVal[2];
  range := actor.state.params.FixedVal[3];

  if range <= 0 then
    range := MISSILERANGE;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  bangle := actor.angle;

  slope := TMapBaseRoutines.P_AimLineAttack(actor, bangle, range);

  if actor.flags_ex and MF_EX_RANDOMATTACKSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(actor, actor.info.attacksound)
  else
    TSoundRoutines.S_StartSound(actor, actor.info.attacksound);

  spread_xy := spread_xy div 256;
  for i := 0 to numbullets - 1 do
  begin
    rnd := TEngineRandomRoutines.N_Random;
    angle := bangle + 128 * spread_xy - rnd * spread_xy;
    TMapBaseRoutines.P_LineAttack(actor, angle, range, slope, damageperbullet);
  end;
end;

//==============================================================================
//
// A_Countdown(void)
//
//==============================================================================
class procedure TExtraRoutines.A_Countdown(actor: Pmobj_t);
begin
  dec(actor.reactiontime);
  if actor.reactiontime <= 0 then
  begin
    TMobjBaseRoutines.P_ExplodeMissile(actor);
    actor.flags := actor.flags and not MF_SKULLFLY;
  end;
end;

//==============================================================================
//
// A_FastChase
//
//==============================================================================
class procedure TExtraRoutines.A_FastChase(actor: Pmobj_t);
begin
  THereticMonsterActions.P_DoChase(actor, true);
end;

//==============================================================================
//
// A_SetInvulnerable
//
//==============================================================================
class procedure TExtraRoutines.A_SetInvulnerable(actor: Pmobj_t);
begin
  actor.flags_ex := actor.flags_ex or MF_EX_INVULNERABLE;
end;

//==============================================================================
//
// A_UnSetInvulnerable
//
//==============================================================================
class procedure TExtraRoutines.A_UnSetInvulnerable(actor: Pmobj_t);
begin
  actor.flags_ex := actor.flags_ex and not MF_EX_INVULNERABLE;
end;

//==============================================================================
//
// A_FloatBob
//
//==============================================================================
class procedure TExtraRoutines.A_FloatBob(actor: Pmobj_t);
begin
  actor.flags_ex := actor.flags_ex or MF_EX_FLOATBOB;
  actor.flags2 := actor.flags2 or MF2_FLOATBOB;
end;

//==============================================================================
//
// A_NoFloatBob
//
//==============================================================================
class procedure TExtraRoutines.A_NoFloatBob(actor: Pmobj_t);
begin
  actor.flags_ex := actor.flags_ex and not MF_EX_FLOATBOB;
  actor.flags2 := actor.flags2 and not MF2_FLOATBOB;
end;

//==============================================================================
//
// A_Missile
//
//==============================================================================
class procedure TExtraLocalRoutines.A_Missile(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_MISSILE;
end;

//==============================================================================
//
// A_NoMissile
//
//==============================================================================
class procedure TExtraLocalRoutines.A_NoMissile(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_MISSILE;
end;

//==============================================================================
//
// A_ComboAttack(void)
//
//==============================================================================
class procedure TExtraRoutines.A_ComboAttack(actor: Pmobj_t);
var
  missile: Pmobj_t;
  mobj_no: integer;
begin
  TEnemyBaseRoutines.A_FaceTarget(actor);

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    if actor.info.meleesound > 0 then
    begin
      if actor.flags_ex and MF_EX_RANDOMMELEESOUND <> 0 then
        TCommonSoundActions.P_RandomSound(actor, actor.info.meleesound)
      else
        TSoundRoutines.S_StartSound(actor, actor.info.meleesound);
    end;
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, actor.info.meleedamage);
  end
  else
  begin
    mobj_no := actor.info.missiletype;

    if mobj_no <= 0 then
      exit;

    if TInfoRoutines.mobjinfo[mobj_no].speed < 256 then
      TInfoRoutines.mobjinfo[mobj_no].speed := TInfoRoutines.mobjinfo[mobj_no].speed * FRACUNIT;  // JVAL fix me!!!

    actor.z := actor.z;
    missile := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, mobj_no);
    actor.z := actor.z;

    if missile <> nil then
    begin
      if missile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
        missile.tracer := actor.target;
    end;
  end;
end;

//==============================================================================
//
// A_BulletAttack(numbullets: integer [optional])
//
//==============================================================================
class procedure TExtraRoutines.A_BulletAttack(actor: Pmobj_t);
var
  i: integer;
  angle, bangle: angle_t;
  slope: fixed_t;
  damage: integer;
  numbullets: integer;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  bangle := actor.angle;

  slope := TMapBaseRoutines.P_AimLineAttack(actor, bangle, MISSILERANGE);

  if actor.flags_ex and MF_EX_RANDOMATTACKSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(actor, actor.info.attacksound)
  else
    TSoundRoutines.S_StartSound(actor, actor.info.attacksound);

// Attack with a customizable amount of bullets (specified in damage)
  numbullets := actor.info.damage;
// If parameter specified, then use parameter as custom number of bullets
  if actor.state.params <> nil then
    if actor.state.params.Count = 1 then
      numbullets := actor.state.params.IntVal[0];

  for i := 0 to numbullets - 1 do
  begin
    angle := bangle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20);
    damage := ((TEngineRandomRoutines.P_Random mod 5) + 1) * 3;
    TMapBaseRoutines.P_LineAttack(actor, angle, MISSILERANGE, slope, damage);
  end;
end;

//==============================================================================
// A_MediumGravity
//
// JVAL
// Medium gravity
//
//==============================================================================
class procedure TExtraRoutines.A_MediumGravity(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_NOGRAVITY;
  actor.flags_ex := actor.flags_ex and not MF_EX_LOWGRAVITY;
  actor.flags2_ex := actor.flags2_ex or MF2_EX_MEDIUMGRAVITY;
end;

//==============================================================================
//
// A_PlayerMessage
//
//==============================================================================
class procedure TExtraRoutines.A_PlayerMessage(actor: Pmobj_t);
var
  p: Pplayer_t;
  msg: string;
  i: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  p := actor.player;
  if p = nil then
  begin
    if actor.target = nil then
      Exit;
    p := actor.target.player;
    if p = nil then
      exit;
  end;

  msg := actor.state.params.StrVal[0];
  for i := 1 to actor.state.params.Count - 1 do
    msg := msg + ' ' + actor.state.params.StrVal[i];

  p._message := ShortString(msg);
end;

end.

