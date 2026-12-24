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
    ///   Decorate action: gives the thing low gravity (sets MF_EX_LOWGRAVITY) and clears MF_NOGRAVITY and the medium
    ///   gravity flag.
    /// </summary>
    class procedure A_LowGravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoGravity
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: sets MF_NOGRAVITY so the thing floats, and clears the low and medium gravity flags.
    /// </summary>
    class procedure A_NoGravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Gravity
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: restores normal gravity by clearing MF_NOGRAVITY and the low and medium gravity flags.
    /// </summary>
    class procedure A_Gravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoBlocking
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: clears MF_SOLID so the thing stops blocking movement (what A_Fall does for the standard
    ///   corpse).
    /// </summary>
    class procedure A_NoBlocking(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: faces the target and, if in melee range, plays the melee sound and applies a random damage
    ///   between two state parameters (or the thing melee damage when no parameters are given).
    /// </summary>
    class procedure A_MeleeAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Die
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: removes invulnerability and kills the thing with 10000 damage (older engine versions simply
    ///   set the health to zero).
    /// </summary>
    class procedure A_Die(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomBulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: fires a configurable volley of hitscan bullets; state parameters give the horizontal spread,
    ///   number of bullets, damage per bullet and range.
    /// </summary>
    class procedure A_CustomBulletAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Countdown
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: decrements the reaction time and explodes the missile when it reaches zero; also clears
    ///   MF_SKULLFLY.
    /// </summary>
    class procedure A_Countdown(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FastChase
    //
    //==============================================================================
    /// <summary>Chase action for fast monsters: runs the common chase code with the fast flag set.</summary>
    class procedure A_FastChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetInvulnerable
    //
    //==============================================================================
    /// <summary>Decorate action: makes the thing invulnerable (sets MF_EX_INVULNERABLE).</summary>
    class procedure A_SetInvulnerable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetInvulnerable
    //
    //==============================================================================
    /// <summary>Decorate action: clears MF_EX_INVULNERABLE so the thing can be damaged again.</summary>
    class procedure A_UnSetInvulnerable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatBob
    //
    //==============================================================================
    /// <summary>Decorate action: enables the floating bob motion (sets MF_EX_FLOATBOB).</summary>
    class procedure A_FloatBob(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoFloatBob
    //
    //==============================================================================
    /// <summary>Decorate action: disables the floating bob motion (clears MF_EX_FLOATBOB).</summary>
    class procedure A_NoFloatBob(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ComboAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: faces the target, applies melee damage when in melee range, otherwise launches the thing
    ///   missile.
    /// </summary>
    class procedure A_ComboAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: faces the target and fires a number of hitscan bullets (the thing damage value, or the state
    ///   parameter) with random spread and 1d5 times 3 damage each.
    /// </summary>
    class procedure A_BulletAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MediumGravity
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: gives the thing medium gravity (sets MF2_EX_MEDIUMGRAVITY) and clears MF_NOGRAVITY and the
    ///   low gravity flag.
    /// </summary>
    class procedure A_MediumGravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HideThing
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: stops the thing from being drawn (sets MF2_EX_DONTDRAW) while it keeps existing and acting.
    /// </summary>
    class procedure A_HideThing(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnHideThing
    //
    //==============================================================================
    /// <summary>Decorate action: draws the thing again (clears MF2_EX_DONTDRAW).</summary>
    class procedure A_UnHideThing(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnDebris
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: spawns a number of debris things, given by state parameters (type, count, horizontal and
    ///   vertical speed multipliers), at random positions inside the actor with random momentum.
    /// </summary>
    class procedure A_SpawnDebris(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeUp
    //
    //==============================================================================
    /// <summary>Decorate action: spawns a lava smoke puff on the floor under the thing that drifts upward.</summary>
    class procedure A_SpawnSmokeUp(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeDown
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: spawns a lava smoke puff at the ceiling above the thing that drifts downward.
    /// </summary>
    class procedure A_SpawnSmokeDown(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeHorz
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: spawns a lava smoke puff at a height given by the state parameter, moving horizontally along
    ///   the actor angle at a random speed.
    /// </summary>
    class procedure A_SpawnSmokeHorz(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetShootable
    //
    //==============================================================================
    /// <summary>Decorate action: sets MF_SHOOTABLE so projectiles and hitscan attacks can hit the thing.</summary>
    class procedure A_SetShootable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetShootable
    //
    //==============================================================================
    /// <summary>Decorate action: clears MF_SHOOTABLE so attacks pass through the thing.</summary>
    class procedure A_UnSetShootable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerMessage
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: shows the message built from the state parameters to the player owning the thing (or to the
    ///   player target of the actor).
    /// </summary>
    class procedure A_PlayerMessage(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerFaceMe
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: turns the player target of the actor to look at the actor, over the number of tics given by
    ///   the state parameter.
    /// </summary>
    class procedure A_PlayerFaceMe(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFloorClip
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: enables floor clipping (sets MF2_EX_FLOORCLIP) and clips the thing into liquid when it stands
    ///   on a non-solid floor type.
    /// </summary>
    class procedure A_SetFloorClip(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetFloorClip
    //
    //==============================================================================
    /// <summary>Decorate action: disables floor clipping (clears MF2_EX_FLOORCLIP).</summary>
    class procedure A_UnSetFloorClip(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AnnihilatorAttack
    //
    //==============================================================================
    /// <summary>
    ///   Annihilator attack: faces the target and fires two MT_ROCKET missiles with random angle offsets to each side,
    ///   random speed and a raised start height.
    /// </summary>
    class procedure A_AnnihilatorAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Mushroom
    //
    //==============================================================================
    /// <summary>
    ///   Mushroom explosion (MBF A_Mushroom): makes a normal explosion and then launches a grid of MT_FATSHOT fireballs
    ///   radiating from the thing, with parameters taken from the state misc fields.
    /// </summary>
    class procedure A_Mushroom(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BetaSkullAttack
    //
    //==============================================================================
    /// <summary>
    ///   Beta lost soul attack: plays the attack sound, faces the target and damages it for 1d8 times the thing damage
    ///   (does nothing against another skull).
    /// </summary>
    class procedure A_BetaSkullAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireOldBFG
    //
    //==============================================================================
    /// <summary>Placeholder for the beta BFG fire action; the body is intentionally empty.</summary>
    class procedure A_FireOldBFG(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SinglePainAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: faces the target and shoots one monster along the actor angle, of the type given by the state
    ///   parameter (lost soul by default).
    /// </summary>
    class procedure A_SinglePainAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DualPainAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: faces the target and shoots two monsters, 45 degrees to each side of the actor angle, of the
    ///   type given by the state parameter (lost soul by default).
    /// </summary>
    class procedure A_DualPainAttack(AActor: Pmobj_t); static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  d_player,
  g_game,
  info_h,
  info,
  info_common,
  r_defs,
  m_rnd,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_mobj,
  p_inter,
  DelphiDoom.Engine.World.PlayerExtras,
  p_map,
  p_maputl,
  p_local,
  p_sounds,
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
    class procedure P_PainShootSkull(AActor: Pmobj_t; AAngle: angle_t; ATyp: integer); static;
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
  AActor.flags_ex := AActor.flags_ex and not MF_EX_LOWGRAVITY;
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
end;

//==============================================================================
// A_NoBlocking
//
// JVAL
// Remove blocking flag
//
//==============================================================================
class procedure TExtraRoutines.A_NoBlocking(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_SOLID;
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
    TMobjSoundRoutines.A_MeleeSound(AActor, AActor);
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
      if (LDmin = 0) and (LDmax = 0) then
        LDamage := AActor.info.meleedamage
      else
      begin
        if LDmax < LDmin then
        begin
          LDamage := LDmax;
          LDmax := LDmin;
          LDmin := LDamage;
        end;
        LDamage := LDmin + TEngineRandomRoutines.N_Random mod (LDmax - LDmin + 1);
      end;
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
  if TGameRoutines.G_PlayingEngineVersion > VERSION121 then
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

  TMobjSoundRoutines.A_AttackSound(AActor, AActor);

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
  TDoomMonsterActions.P_DoChase(AActor, true);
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
end;

//==============================================================================
//
// A_NoFloatBob
//
//==============================================================================
class procedure TExtraRoutines.A_NoFloatBob(AActor: Pmobj_t);
begin
  AActor.flags_ex := AActor.flags_ex and not MF_EX_FLOATBOB;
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
    TMobjSoundRoutines.A_MeleeSound(AActor, AActor);
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, AActor.info.meleedamage);
  end
  else
  begin
    LMobj_no := AActor.info.missiletype;

    if LMobj_no <= 0 then
      exit;

    if TInfoRoutines.mobjinfo[LMobj_no].speed < 256 then
      TInfoRoutines.mobjinfo[LMobj_no].speed := TInfoRoutines.mobjinfo[LMobj_no].speed * FRACUNIT;  // JVAL fix me!!!

    LMissile := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, LMobj_no);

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

  TMobjSoundRoutines.A_AttackSound(AActor, AActor);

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
// PROC A_HideThing
//
//==============================================================================
class procedure TExtraRoutines.A_HideThing(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex or MF2_EX_DONTDRAW;
end;

//==============================================================================
//
// A_UnHideThing
//
//==============================================================================
class procedure TExtraRoutines.A_UnHideThing(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_DONTDRAW;
end;

//==============================================================================
//
// A_SpawnDebris(mobj_no, count, mult_h, mult_v)
//
//==============================================================================
class procedure TExtraRoutines.A_SpawnDebris(AActor: Pmobj_t);
var
  LI, LCount: integer;
  LMult_h, LMult_v: fixed_t;
  LMobj_no: integer;
  LMo: Pmobj_t;
  LX, LY, LZ: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  if AActor.state.params.IsComputed[0] then
    LMobj_no := AActor.state.params.IntVal[0]
  else
  begin
    LMobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[0]);
    AActor.state.params.IntVal[0] := LMobj_no;
  end;

  LCount := AActor.state.params.IntVal[1];
  if LCount <= 0 then LCount := 1;

  // JVAL 20180222 -> IntVal Changed to FixedVal
  LMult_h := AActor.state.params.FixedVal[2];
  if LMult_h <= 0 then LMult_h := FRACUNIT;

  // JVAL 20180222 -> IntVal Changed to FixedVal
  LMult_v := AActor.state.params.FixedVal[3];
  if LMult_v <= 0 then LMult_v := FRACUNIT;

  for LI := 0 to LCount - 1 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := AActor.z + ((TEngineRandomRoutines.N_Random * AActor.height) div 256);
    LY := AActor.y + ((TEngineRandomRoutines.N_Random - 128) shr 12);
    LX := AActor.x + ((TEngineRandomRoutines.N_Random - 128) shr 12);
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LMobj_no);
    if Assigned(LMo) then
    begin
      LMo.momz := TEngineFixedRoutines.FixedMul(LMult_v, ((TEngineRandomRoutines.N_Random and 7) + 5) * FRACUNIT);
      LMo.momx := TEngineFixedRoutines.FixedMul(LMult_h, (TEngineRandomRoutines.N_Random - TEngineRandomRoutines.N_Random) shl (FRACBITS - 6));
      LMo.momy := TEngineFixedRoutines.FixedMul(LMult_h, (TEngineRandomRoutines.N_Random - TEngineRandomRoutines.N_Random) shl (FRACBITS - 6));
    end;
  end;
end;

//==============================================================================
//
// A_SpawnSmokeUp
//
//==============================================================================
class procedure TExtraRoutines.A_SpawnSmokeUp(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, ONFLOORZ, TSplashTypes.MT_LAVASMOKE);
  LMo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 128);
end;

//==============================================================================
//
// A_SpawnSmokeDown
//
//==============================================================================
class procedure TExtraRoutines.A_SpawnSmokeDown(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, ONCEILINGZ, TSplashTypes.MT_LAVASMOKE);
  LMo.momz := -2 * FRACUNIT + (TEngineRandomRoutines.P_Random * 128);
end;

//==============================================================================
//
// A_SpawnSmokeHorz
//
//==============================================================================
class procedure TExtraRoutines.A_SpawnSmokeHorz(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAn: angle_t;
  LSpeed: fixed_t;
  LHeight: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    exit;

  LHeight := AActor.state.params.IntVal[0];

  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + LHeight * FRACUNIT, TSplashTypes.MT_LAVASMOKE);
  LAn := AActor.angle shr ANGLETOFINESHIFT;
  LSpeed := (5 - (TEngineRandomRoutines.N_Random mod 3)) * FRACUNIT;
  LMo.momx := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finecosine[LAn]);
  LMo.momy := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finesine[LAn]);
end;

//==============================================================================
//
// A_SetShootable
//
//==============================================================================
class procedure TExtraRoutines.A_SetShootable(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_SHOOTABLE;
end;

//==============================================================================
//
// A_UnSetShootable
//
//==============================================================================
class procedure TExtraRoutines.A_UnSetShootable(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_SHOOTABLE;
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

//==============================================================================
//
// A_PlayerFaceMe
//
//==============================================================================
class procedure TExtraRoutines.A_PlayerFaceMe(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  if not Assigned(AActor.target) then
    Exit;

  if not Assigned(AActor.target.player) then
    Exit;

  TPlayerExtrasRoutines.P_PlayerFaceMobj(AActor.target.player, AActor, AActor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_SetFloorClip
//
//==============================================================================
class procedure TExtraRoutines.A_SetFloorClip(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex or MF2_EX_FLOORCLIP;
  if (AActor.z = Psubsector_t(AActor.subsector).sector.floorheight) and
     (TMobjBaseRoutines.P_GetThingFloorType(AActor) > FLOOR_SOLID) then
      AActor.floorclip := FOOTCLIPSIZE
    else
      AActor.floorclip := 0;
end;

//==============================================================================
//
// A_UnSetFloorClip
//
//==============================================================================
class procedure TExtraRoutines.A_UnSetFloorClip(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_FLOORCLIP;
end;

//==============================================================================
//
// A_AnnihilatorAttack
//
//==============================================================================
class procedure TExtraRoutines.A_AnnihilatorAttack(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAn: angle_t;
  LRnd: byte;
  LSpeed: fixed_t;
begin
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_ROCKET));
  if not Assigned(LMo) then
    exit;
  LRnd := TEngineRandomRoutines.N_Random;
  LMo.angle := LMo.angle - ANG1 * (2 + (LRnd mod 5));
  LAn := LMo.angle shr ANGLETOFINESHIFT;
  LSpeed := LMo.info.speed + (2 - (TEngineRandomRoutines.N_Random mod 5)) * FRACUNIT;
  LMo.momx := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finecosine[LAn]);
  LMo.momy := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finesine[LAn]);
  LMo.z := LMo.z + 5 * FRACUNIT;

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_ROCKET));
  if not Assigned(LMo) then
    exit;
  LRnd := TEngineRandomRoutines.N_Random;
  LMo.angle := LMo.angle + ANG1 * (2 + (LRnd mod 5));
  LAn := LMo.angle shr ANGLETOFINESHIFT;
  LSpeed := LMo.info.speed + (2 - (TEngineRandomRoutines.N_Random mod 5)) * FRACUNIT;
  LMo.momx := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finecosine[LAn]);
  LMo.momy := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finesine[LAn]);
  LMo.z := LMo.z + 5 * FRACUNIT;

end;

//==============================================================================
// A_Mushroom
//
// killough 9/98: a mushroom explosion effect, sorta :)
// Original idea: Linguica
//
//==============================================================================
class procedure TExtraRoutines.A_Mushroom(AActor: Pmobj_t);
var
  LI, LJ, LN: integer;
  LMisc1, LMisc2: fixed_t;
  LTarget: mobj_t;
  LMo: Pmobj_t;
begin
  LN := AActor.info.damage;

  // Mushroom parameters are part of code pointer's state
  if AActor.state.misc1 <> 0 then
    LMisc1 := AActor.state.misc1
  else
    LMisc1 := 4 * FRACUNIT;

  if AActor.state.misc2 <> 0 then
    LMisc2 := AActor.state.misc2
  else
    LMisc2 := 4 * FRACUNIT;

  TDoomMonsterActions.A_Explode(AActor);  // make normal explosion

  LI := -LN;
  while LI <= LN do    // launch mushroom cloud
  begin
    LJ := -LN;
    while LJ <= LN do
    begin
      LTarget := AActor^;
      LTarget.x := LTarget.x + LI * FRACUNIT;   // Aim in many directions from source
      LTarget.y := LTarget.y + LJ * FRACUNIT;
      LTarget.z := LTarget.z + TMapUtilRoutines.P_AproxDistance(LI, LJ) * LMisc1; // Aim fairly high
      LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, @LTarget, Ord(MT_FATSHOT));    // Launch fireball
      LMo.momx := TEngineFixedRoutines.FixedMul(LMo.momx, LMisc2);
      LMo.momy := TEngineFixedRoutines.FixedMul(LMo.momy, LMisc2); // Slow down a bit
      LMo.momz := TEngineFixedRoutines.FixedMul(LMo.momz, LMisc2);
      LMo.flags := LMo.flags and not MF_NOGRAVITY;// Make debris fall under gravity
      LJ := LJ + 8;
    end;
    LI := LI + 8;
  end;
end;

//==============================================================================
//
// A_BetaSkullAttack()
// killough 10/98: this emulates the beta version's lost soul attacks
//
//==============================================================================
class procedure TExtraRoutines.A_BetaSkullAttack(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if (not Assigned(AActor.target)) or (AActor.target._type = Ord(MT_SKULL)) then
    exit;

  TSoundRoutines.S_StartSound(AActor, AActor.info.attacksound);
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  LDamage := (TEngineRandomRoutines.P_Random mod 8 + 1) * AActor.info.damage;
  TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
end;

//
// This allows linedef effects to be activated inside deh frames.
//

//==============================================================================
//
// A_FireOldBFG
//
// This function emulates Doom's Pre-Beta BFG
// By Lee Killough 6/6/98, 7/11/98, 7/19/98, 8/20/98
//
// This code may not be used in other mods without appropriate credit given.
// Code leeches will be telefragged.
//
//==============================================================================
class procedure TExtraRoutines.A_FireOldBFG(AActor: Pmobj_t);
begin
  // Hmmm?
end;

//==============================================================================
//
// P_PainShootSkull
//
//==============================================================================
class procedure TExtraLocalRoutines.P_PainShootSkull(AActor: Pmobj_t; AAngle: angle_t; ATyp: integer);
var
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;

  LNewmobj: Pmobj_t;
  LAn: angle_t;
  LPrestep: integer;
begin
  if ATyp <= 0 then
    ATyp := Ord(MT_SKULL);

  LAn := AAngle shr ANGLETOFINESHIFT;

  LPrestep := 4 * FRACUNIT +
             3 * (AActor.info.radius + TInfoRoutines.mobjinfo[ATyp].radius) div 2;

  LX := AActor.x + TEngineFixedRoutines.FixedMul(LPrestep, TEngineTableRoutines.finecosine[LAn]);
  LY := AActor.y + TEngineFixedRoutines.FixedMul(LPrestep, TEngineTableRoutines.finesine[LAn]);
  LZ := AActor.z + 8 * FRACUNIT;

  LNewmobj := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, ATyp);

  // Check for movements.
  if not TMapBaseRoutines.P_TryMove(LNewmobj, LNewmobj.x, LNewmobj.y) then
  begin
    // kill it immediately
    TInteractionRoutines.P_DamageMobj(LNewmobj, AActor, AActor, 10000);
    exit;
  end;

  // killough 7/20/98: PEs shoot lost souls with the same friendliness
  if AActor.flags2_ex and MF2_EX_FRIEND = 0 then
    LNewmobj.flags2_ex := LNewmobj.flags2_ex and not MF2_EX_FRIEND
  else
    LNewmobj.flags2_ex := LNewmobj.flags2_ex or MF2_EX_FRIEND;

  LNewmobj.target := AActor.target;
  TDoomMonsterActions.A_SkullAttack(LNewmobj);
end;

//==============================================================================
//
// A_SinglePainAttack([classname: string])
//
//==============================================================================
class procedure TExtraRoutines.A_SinglePainAttack(AActor: Pmobj_t);
var
  LTyp: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  LTyp := 0;
  if Assigned(AActor.state.params) then
    if AActor.state.params.Count > 0 then
    begin
      if AActor.state.params.IsComputed[0] then
        LTyp := AActor.state.params.IntVal[0]
      else
      begin
        LTyp := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[0]);
        AActor.state.params.IntVal[0] := LTyp;
      end;
    end;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  TExtraLocalRoutines.P_PainShootSkull(AActor, AActor.angle, LTyp);
end;

//==============================================================================
//
// A_DualPainAttack([classname: string])
//
//==============================================================================
class procedure TExtraRoutines.A_DualPainAttack(AActor: Pmobj_t);
var
  LTyp: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  LTyp := 0;
  if Assigned(AActor.state.params) then
    if AActor.state.params.Count > 0 then
    begin
      if AActor.state.params.IsComputed[0] then
        LTyp := AActor.state.params.IntVal[0]
      else
      begin
        LTyp := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.EvaluateStrVal[0]);
        AActor.state.params.IntVal[0] := LTyp;
      end;
    end;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  TExtraLocalRoutines.P_PainShootSkull(AActor, AActor.angle + ANG45, LTyp);
  TExtraLocalRoutines.P_PainShootSkull(AActor, AActor.angle - ANG45, LTyp);
end;

                     {

//==============================================================================
//
// A_PlayPlayerWalkSound
//
//==============================================================================
class procedure TExtraLocalRoutines.A_PlayPlayerWalkSound(actor: Pmobj_t);
begin
  if actor.player = nil then
    exit;

  if actor.health <= 0 then
    exit;

  if TMapUtilRoutines.P_AproxDistance(actor.x - Pplayer_t(actor.player).lastsoundstepx,
                     actor.y - Pplayer_t(actor.player).lastsoundstepy) < 128 * FRACUNIT then
    exit;

  Pplayer_t(actor.player).lastsoundstepx := actor.x;
  Pplayer_t(actor.player).lastsoundstepy := actor.y;

  A_PlaysoundIfMoving(actor);
end;          }

end.

