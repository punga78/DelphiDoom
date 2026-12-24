//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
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
    ///   Gives the actor gravity at the low level: clears the no-gravity flag, sets low gravity and clears medium
    ///   gravity.
    /// </summary>
    class procedure A_LowGravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoGravity
    //
    //==============================================================================
    /// <summary>
    ///   Removes gravity from the actor: sets the no-gravity flag and clears the low and medium gravity flags.
    /// </summary>
    class procedure A_NoGravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Gravity
    //
    //==============================================================================
    /// <summary>Restores normal gravity: clears the no-gravity, low gravity and medium gravity flags.</summary>
    class procedure A_Gravity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoBlocking
    //
    //==============================================================================
    /// <summary>Makes the actor non-solid so that other things can walk through it.</summary>
    class procedure A_NoBlocking(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Generic melee attack: faces the target and, in range, plays the melee sound and deals the thing's melee damage
    ///   or a random value between two state parameters.
    /// </summary>
    class procedure A_MeleeAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Die
    //
    //==============================================================================
    /// <summary>Kills the actor: clears invulnerability and no-damage flags, then inflicts lethal damage.</summary>
    class procedure A_Die(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomBulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Parameterized hitscan attack: fires a configurable number of bullets with given spread, damage and range at
    ///   the target.
    /// </summary>
    class procedure A_CustomBulletAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Countdown
    //
    //==============================================================================
    /// <summary>Counts down the reaction time and explodes the missile when it reaches zero.</summary>
    class procedure A_Countdown(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FastChase
    //
    //==============================================================================
    /// <summary>Chase action in fast mode: runs the shared chase logic with the fast strafing option enabled.</summary>
    class procedure A_FastChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetInvulnerable
    //
    //==============================================================================
    /// <summary>Makes the actor invulnerable by setting the extended invulnerable flag.</summary>
    class procedure A_SetInvulnerable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetInvulnerable
    //
    //==============================================================================
    /// <summary>Removes the actor's invulnerability by clearing the extended invulnerable flag.</summary>
    class procedure A_UnSetInvulnerable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatBob
    //
    //==============================================================================
    /// <summary>Makes the actor bob up and down by setting the float-bob flag.</summary>
    class procedure A_FloatBob(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoFloatBob
    //
    //==============================================================================
    /// <summary>Stops the actor from bobbing by clearing the float-bob flag.</summary>
    class procedure A_NoFloatBob(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ComboAttack
    //
    //==============================================================================
    /// <summary>
    ///   Combined attack: melee damage when in range, otherwise fires the actor's missile type at the target, making
    ///   seeker missiles track it.
    /// </summary>
    class procedure A_ComboAttack(AActor: Pmobj_t); static;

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
    // A_HideThing
    //
    //==============================================================================
    /// <summary>Hides the actor from rendering by setting the do-not-draw flag.</summary>
    class procedure A_HideThing(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnHideThing
    //
    //==============================================================================
    /// <summary>Makes the actor visible again by clearing the do-not-draw flag.</summary>
    class procedure A_UnHideThing(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnDebris
    //
    //==============================================================================
    /// <summary>
    ///   Spawns several debris mobjs of a type given by parameter around the actor, with random offsets and scaled
    ///   horizontal and vertical speed.
    /// </summary>
    class procedure A_SpawnDebris(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeUp
    //
    //==============================================================================
    /// <summary>Spawns a lava smoke mobj on the floor under the actor that rises with random speed.</summary>
    class procedure A_SpawnSmokeUp(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeDown
    //
    //==============================================================================
    /// <summary>Spawns a lava smoke mobj on the ceiling above the actor that sinks with random speed.</summary>
    class procedure A_SpawnSmokeDown(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeHorz
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a lava smoke mobj at a height parameter above the actor that drifts sideways in the actor's facing
    ///   direction.
    /// </summary>
    class procedure A_SpawnSmokeHorz(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetShootable
    //
    //==============================================================================
    /// <summary>Makes the actor shootable by setting the shootable flag.</summary>
    class procedure A_SetShootable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetShootable
    //
    //==============================================================================
    /// <summary>Makes the actor non-shootable by clearing the shootable flag.</summary>
    class procedure A_UnSetShootable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerMessage
    //
    //==============================================================================
    /// <summary>
    ///   Shows the text of the state parameters as a message to the player that is the actor or its target.
    /// </summary>
    class procedure A_PlayerMessage(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerFaceMe
    //
    //==============================================================================
    /// <summary>
    ///   Turns the player that is the actor's target to face the actor, over the number of tics given by the first
    ///   parameter.
    /// </summary>
    class procedure A_PlayerFaceMe(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFloorClip
    //
    //==============================================================================
    /// <summary>Sets the feet-clipped flag and clips the actor's feet when it stands on a liquid floor.</summary>
    class procedure A_SetFloorClip(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetFloorClip
    //
    //==============================================================================
    /// <summary>Clears the feet-clipped flag so the actor is drawn at full height.</summary>
    class procedure A_UnSetFloorClip(AActor: Pmobj_t); static;
  end;

implementation

uses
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
  p_local,
  p_sounds,
  p_common,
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

  TMobjSoundRoutines.A_AttackSound1(AActor);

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
  end;
end;

//==============================================================================
//
// A_FastChase
//
//==============================================================================
class procedure TExtraRoutines.A_FastChase(AActor: Pmobj_t);
begin
  TStrifeMonsterActions.P_DoChase(AActor, true);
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
// A_SpawnDebris(mobj_no, count, mult_h, mult_v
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
    LMobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(AActor.state.params.StrVal[0]);
    AActor.state.params.IntVal[0] := LMobj_no;
  end;

  LCount := AActor.state.params.IntVal[1];
  if LCount <= 0 then
    LCount := 1;

  // JVAL 20180222 -> IntVal Changed to FixedVal
  LMult_h := AActor.state.params.FixedVal[2];
  if LMult_h <= 0 then
    LMult_h := FRACUNIT;

  // JVAL 20180222 -> IntVal Changed to FixedVal
  LMult_v := AActor.state.params.FixedVal[3];
  if LMult_v <= 0 then
    LMult_v := FRACUNIT;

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
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, ONFLOORZ, Ord(MT_LAVASMOKE));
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
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, ONCEILINGZ, Ord(MT_LAVASMOKE));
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

  // JVAL 20180222 -> IntVal Changed to FixedVal
  LHeight := AActor.state.params.FixedVal[0];

  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + LHeight, Ord(MT_LAVASMOKE));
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
    if not Assigned(LP) then exit;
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
  AActor.flags := AActor.flags or MF_FEETCLIPPED;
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
  AActor.flags := AActor.flags and not MF_FEETCLIPPED;
end;

end.

