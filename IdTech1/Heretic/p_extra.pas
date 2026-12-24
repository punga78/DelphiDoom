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

unit p_extra;

{$I Doom32.inc}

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
    class procedure A_LowGravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoGravity
    //
    //==============================================================================
    /// <summary>Removes gravity from the actor (MF_NOGRAVITY) and clears the low and medium gravity flags.</summary>
    class procedure A_NoGravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Gravity
    //
    //==============================================================================
    /// <summary>Restores normal gravity to the actor, clearing no-gravity, low and medium gravity flags.</summary>
    class procedure A_Gravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Generic melee attack with optional state parameters for damage range; faces the target and hits it if in melee
    ///   range.
    /// </summary>
    class procedure A_MeleeAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Die
    //
    //==============================================================================
    /// <summary>
    ///   Kills the actor: clears invulnerability and no-damage flags and applies lethal damage (or its older equivalent
    ///   below engine version 1.14).
    /// </summary>
    class procedure A_Die(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomBulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Parameterized bullet attack: reads spread, number of bullets, damage and puff from the state parameters and
    ///   fires them at the target.
    /// </summary>
    class procedure A_CustomBulletAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Countdown
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the reaction time and explodes the missile when it reaches zero, also clearing the skull-fly flag.
    /// </summary>
    class procedure A_Countdown(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FastChase
    //
    //==============================================================================
    /// <summary>Chase action that runs the Heretic chase logic in its fast mode.</summary>
    class procedure A_FastChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetInvulnerable
    //
    //==============================================================================
    /// <summary>Makes the actor invulnerable by setting MF_EX_INVULNERABLE.</summary>
    class procedure A_SetInvulnerable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetInvulnerable
    //
    //==============================================================================
    /// <summary>Removes the actor's invulnerability by clearing MF_EX_INVULNERABLE.</summary>
    class procedure A_UnSetInvulnerable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatBob
    //
    //==============================================================================
    /// <summary>
    ///   Enables the floating bob on the actor, setting both the extended and the Heretic float bob flags.
    /// </summary>
    class procedure A_FloatBob(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoFloatBob
    //
    //==============================================================================
    /// <summary>Disables the floating bob on the actor, clearing both flags.</summary>
    class procedure A_NoFloatBob(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ComboAttack
    //
    //==============================================================================
    /// <summary>
    ///   Combined melee and missile attack: faces the target and, if in melee range, plays the melee sound and does
    ///   melee damage, otherwise fires its missile.
    /// </summary>
    class procedure A_ComboAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Hitscan bullet attack: faces the target, aims along the line of sight with a random spread and fires bullets
    ///   with damage from the actor info.
    /// </summary>
    class procedure A_BulletAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MediumGravity
    //
    //==============================================================================
    /// <summary>
    ///   Gives the actor medium gravity: clears no-gravity and low gravity and sets the medium gravity flag.
    /// </summary>
    class procedure A_MediumGravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerMessage
    //
    //==============================================================================
    /// <summary>
    ///   Shows a message from the state parameters to the player (the actor or its target); needs valid state
    ///   parameters.
    /// </summary>
    class procedure A_PlayerMessage(AActor: Pmobj_t); static;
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
    class procedure A_Missile(AActor: Pmobj_t); static;
    class procedure A_NoMissile(AActor: Pmobj_t); static;
  end;

//==============================================================================
// A_LowGravity
//
// JVAL
// Low gravity
//
//==============================================================================
class procedure TExtraRoutines.A_LowGravity(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_NOGRAVITY;
  AActor.flags2 := AActor.flags2 or MF2_LOGRAV;
  AActor.flags_ex := AActor.flags_ex or MF_EX_LOWGRAVITY;
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
end;

//==============================================================================
// A_NoGravity
//
// JVAL
// Remove gravity
//
//==============================================================================
class procedure TExtraRoutines.A_NoGravity(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_NOGRAVITY;
  AActor.flags2 := AActor.flags2 and not MF2_LOGRAV;
  AActor.flags_ex := AActor.flags_ex and not MF_EX_LOWGRAVITY;
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
end;

//==============================================================================
// A_Gravity
//
// JVAL
// Normal gravity
//
//==============================================================================
class procedure TExtraRoutines.A_Gravity(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_NOGRAVITY;
  AActor.flags2 := AActor.flags2 and not MF2_LOGRAV;
  AActor.flags_ex := AActor.flags_ex and not MF_EX_LOWGRAVITY;
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
end;

//==============================================================================
//
// JVAL
// Close distance attack
// A_MeleeAttack(mindamage=0; maxdamage=0);
//
//==============================================================================
class procedure TExtraRoutines.A_MeleeAttack(AActor: Pmobj_t);
var
  LDmin, LDmax: integer;  // Minimum and maximum damage
  LDamage: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    if AActor.info.meleesound > 0 then
    begin
      if AActor.flags_ex and MF_EX_RANDOMMELEESOUND <> 0 then
        TCommonSoundActions.P_RandomSound(AActor, AActor.info.meleesound)
      else
        TSoundRoutines.S_StartSound(AActor, AActor.info.meleesound);
    end;
    if not Assigned(AActor.state.params) then
      LDamage := AActor.info.meleedamage
    else
    begin
      if AActor.state.params.Count = 1 then
      begin
        LDmin := AActor.state.params.IntVal[0];
        LDmax := LDmin;
      end
      else
      begin
        LDmin := AActor.state.params.IntVal[0];
        LDmax := AActor.state.params.IntVal[1];
      end;
      if LDmax < LDmin then
      begin
        LDamage := LDmax;
        LDmax := LDmin;
        LDmin := LDamage;
      end;
      LDamage := LDmin + TEngineRandomRoutines.N_Random mod (LDmax - LDmin + 1);
    end;
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
  end;
end;

//==============================================================================
//
// A_Die
//
//==============================================================================
class procedure TExtraRoutines.A_Die(AActor: Pmobj_t);
begin
  AActor.flags_ex := AActor.flags_ex and not MF_EX_INVULNERABLE;  // Clear invulnerability flag
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_NODAMAGE;   // Clear no damage flag
  if TGameRoutines.G_PlayingEngineVersion > VERSION114 then
    TInteractionRoutines.P_DamageMobj(AActor, nil, nil, 10000)
  else
    TInteractionRoutines.P_DamageMobj(AActor, nil, nil, AActor.health);
end;

//==============================================================================
// A_CustomBulletAttack
//
// CustomBulletAttack(spread_xy, numbullets, damageperbullet, range)
//
//==============================================================================
class procedure TExtraRoutines.A_CustomBulletAttack(AActor: Pmobj_t);
var
  LSpread_xy: angle_t;
  LNumbullets: integer;
  LDamageperbullet: integer;
  LRange: fixed_t;
  LI: integer;
  LAngle, LBangle: angle_t;
  LSlope: fixed_t;
  LRnd: byte;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  LSpread_xy := round(AActor.state.params.FloatVal[0] * ANG1);
  LNumbullets := AActor.state.params.IntVal[1];
  LDamageperbullet := AActor.state.params.IntVal[2];
  LRange := AActor.state.params.FixedVal[3];

  if LRange <= 0 then
    LRange := MISSILERANGE;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  LBangle := AActor.angle;

  LSlope := TMapBaseRoutines.P_AimLineAttack(AActor, LBangle, LRange);

  if AActor.flags_ex and MF_EX_RANDOMATTACKSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(AActor, AActor.info.attacksound)
  else
    TSoundRoutines.S_StartSound(AActor, AActor.info.attacksound);

  LSpread_xy := LSpread_xy div 256;
  for LI := 0 to LNumbullets - 1 do
  begin
    LRnd := TEngineRandomRoutines.N_Random;
    LAngle := LBangle + 128 * LSpread_xy - LRnd * LSpread_xy;
    TMapBaseRoutines.P_LineAttack(AActor, LAngle, LRange, LSlope, LDamageperbullet);
  end;
end;

//==============================================================================
//
// A_Countdown(void)
//
//==============================================================================
class procedure TExtraRoutines.A_Countdown(AActor: Pmobj_t);
begin
  dec(AActor.reactiontime);
  if AActor.reactiontime <= 0 then
  begin
    TMobjBaseRoutines.P_ExplodeMissile(AActor);
    AActor.flags := AActor.flags and not MF_SKULLFLY;
  end;
end;

//==============================================================================
//
// A_FastChase
//
//==============================================================================
class procedure TExtraRoutines.A_FastChase(AActor: Pmobj_t);
begin
  THereticMonsterActions.P_DoChase(AActor, true);
end;

//==============================================================================
//
// A_SetInvulnerable
//
//==============================================================================
class procedure TExtraRoutines.A_SetInvulnerable(AActor: Pmobj_t);
begin
  AActor.flags_ex := AActor.flags_ex or MF_EX_INVULNERABLE;
end;

//==============================================================================
//
// A_UnSetInvulnerable
//
//==============================================================================
class procedure TExtraRoutines.A_UnSetInvulnerable(AActor: Pmobj_t);
begin
  AActor.flags_ex := AActor.flags_ex and not MF_EX_INVULNERABLE;
end;

//==============================================================================
//
// A_FloatBob
//
//==============================================================================
class procedure TExtraRoutines.A_FloatBob(AActor: Pmobj_t);
begin
  AActor.flags_ex := AActor.flags_ex or MF_EX_FLOATBOB;
  AActor.flags2 := AActor.flags2 or MF2_FLOATBOB;
end;

//==============================================================================
//
// A_NoFloatBob
//
//==============================================================================
class procedure TExtraRoutines.A_NoFloatBob(AActor: Pmobj_t);
begin
  AActor.flags_ex := AActor.flags_ex and not MF_EX_FLOATBOB;
  AActor.flags2 := AActor.flags2 and not MF2_FLOATBOB;
end;

//==============================================================================
//
// A_Missile
//
//==============================================================================
class procedure TExtraLocalRoutines.A_Missile(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_MISSILE;
end;

//==============================================================================
//
// A_NoMissile
//
//==============================================================================
class procedure TExtraLocalRoutines.A_NoMissile(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_MISSILE;
end;

//==============================================================================
//
// A_ComboAttack(void)
//
//==============================================================================
class procedure TExtraRoutines.A_ComboAttack(AActor: Pmobj_t);
var
  LMissile: Pmobj_t;
  LMobj_no: integer;
begin
  TEnemyBaseRoutines.A_FaceTarget(AActor);

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    if AActor.info.meleesound > 0 then
    begin
      if AActor.flags_ex and MF_EX_RANDOMMELEESOUND <> 0 then
        TCommonSoundActions.P_RandomSound(AActor, AActor.info.meleesound)
      else
        TSoundRoutines.S_StartSound(AActor, AActor.info.meleesound);
    end;
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, AActor.info.meleedamage);
  end
  else
  begin
    LMobj_no := AActor.info.missiletype;

    if LMobj_no <= 0 then
      exit;

    if TInfoRoutines.mobjinfo[LMobj_no].speed < 256 then
      TInfoRoutines.mobjinfo[LMobj_no].speed := TInfoRoutines.mobjinfo[LMobj_no].speed * FRACUNIT;  // JVAL fix me!!!

    AActor.z := AActor.z;
    LMissile := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, LMobj_no);
    AActor.z := AActor.z;

    if Assigned(LMissile) then
    begin
      if LMissile.flags_ex and MF_EX_SEEKERMISSILE <> 0 then
        LMissile.tracer := AActor.target;
    end;
  end;
end;

//==============================================================================
//
// A_BulletAttack(numbullets: integer [optional])
//
//==============================================================================
class procedure TExtraRoutines.A_BulletAttack(AActor: Pmobj_t);
var
  LI: integer;
  LAngle, LBangle: angle_t;
  LSlope: fixed_t;
  LDamage: integer;
  LNumbullets: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  LBangle := AActor.angle;

  LSlope := TMapBaseRoutines.P_AimLineAttack(AActor, LBangle, MISSILERANGE);

  if AActor.flags_ex and MF_EX_RANDOMATTACKSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(AActor, AActor.info.attacksound)
  else
    TSoundRoutines.S_StartSound(AActor, AActor.info.attacksound);

// Attack with a customizable amount of bullets (specified in damage)
  LNumbullets := AActor.info.damage;
// If parameter specified, then use parameter as custom number of bullets
  if Assigned(AActor.state.params) then
    if AActor.state.params.Count = 1 then
      LNumbullets := AActor.state.params.IntVal[0];

  for LI := 0 to LNumbullets - 1 do
  begin
    LAngle := LBangle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20);
    LDamage := ((TEngineRandomRoutines.P_Random mod 5) + 1) * 3;
    TMapBaseRoutines.P_LineAttack(AActor, LAngle, MISSILERANGE, LSlope, LDamage);
  end;
end;

//==============================================================================
// A_MediumGravity
//
// JVAL
// Medium gravity
//
//==============================================================================
class procedure TExtraRoutines.A_MediumGravity(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_NOGRAVITY;
  AActor.flags_ex := AActor.flags_ex and not MF_EX_LOWGRAVITY;
  AActor.flags2_ex := AActor.flags2_ex or MF2_EX_MEDIUMGRAVITY;
end;

//==============================================================================
//
// A_PlayerMessage
//
//==============================================================================
class procedure TExtraRoutines.A_PlayerMessage(AActor: Pmobj_t);
var
  LP: Pplayer_t;
  LMsg: string;
  LI: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  LP := AActor.player;
  if not Assigned(LP) then
  begin
    if not Assigned(AActor.target) then
      Exit;
    LP := AActor.target.player;
    if not Assigned(LP) then
      exit;
  end;

  LMsg := AActor.state.params.StrVal[0];
  for LI := 1 to AActor.state.params.Count - 1 do
    LMsg := LMsg + ' ' + AActor.state.params.StrVal[LI];

  LP._message := ShortString(LMsg);
end;

end.

