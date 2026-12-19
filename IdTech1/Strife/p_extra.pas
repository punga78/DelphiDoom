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
    ///   Gives the actor gravity at the low level: clears the no-gravity flag, sets low gravity and clears medium
    ///   gravity.
    /// </summary>
    class procedure A_LowGravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoGravity
    //
    //==============================================================================
    /// <summary>
    ///   Removes gravity from the actor: sets the no-gravity flag and clears the low and medium gravity flags.
    /// </summary>
    class procedure A_NoGravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Gravity
    //
    //==============================================================================
    /// <summary>Restores normal gravity: clears the no-gravity, low gravity and medium gravity flags.</summary>
    class procedure A_Gravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoBlocking
    //
    //==============================================================================
    /// <summary>Makes the actor non-solid so that other things can walk through it.</summary>
    class procedure A_NoBlocking(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Generic melee attack: faces the target and, in range, plays the melee sound and deals the thing's melee damage
    ///   or a random value between two state parameters.
    /// </summary>
    class procedure A_MeleeAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Die
    //
    //==============================================================================
    /// <summary>Kills the actor: clears invulnerability and no-damage flags, then inflicts lethal damage.</summary>
    class procedure A_Die(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomBulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Parameterized hitscan attack: fires a configurable number of bullets with given spread, damage and range at
    ///   the target.
    /// </summary>
    class procedure A_CustomBulletAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Countdown
    //
    //==============================================================================
    /// <summary>Counts down the reaction time and explodes the missile when it reaches zero.</summary>
    class procedure A_Countdown(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FastChase
    //
    //==============================================================================
    /// <summary>Chase action in fast mode: runs the shared chase logic with the fast strafing option enabled.</summary>
    class procedure A_FastChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetInvulnerable
    //
    //==============================================================================
    /// <summary>Makes the actor invulnerable by setting the extended invulnerable flag.</summary>
    class procedure A_SetInvulnerable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetInvulnerable
    //
    //==============================================================================
    /// <summary>Removes the actor's invulnerability by clearing the extended invulnerable flag.</summary>
    class procedure A_UnSetInvulnerable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatBob
    //
    //==============================================================================
    /// <summary>Makes the actor bob up and down by setting the float-bob flag.</summary>
    class procedure A_FloatBob(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoFloatBob
    //
    //==============================================================================
    /// <summary>Stops the actor from bobbing by clearing the float-bob flag.</summary>
    class procedure A_NoFloatBob(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ComboAttack
    //
    //==============================================================================
    /// <summary>
    ///   Combined attack: melee damage when in range, otherwise fires the actor's missile type at the target, making
    ///   seeker missiles track it.
    /// </summary>
    class procedure A_ComboAttack(actor: Pmobj_t); static;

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
    // A_HideThing
    //
    //==============================================================================
    /// <summary>Hides the actor from rendering by setting the do-not-draw flag.</summary>
    class procedure A_HideThing(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnHideThing
    //
    //==============================================================================
    /// <summary>Makes the actor visible again by clearing the do-not-draw flag.</summary>
    class procedure A_UnHideThing(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnDebris
    //
    //==============================================================================
    /// <summary>
    ///   Spawns several debris mobjs of a type given by parameter around the actor, with random offsets and scaled
    ///   horizontal and vertical speed.
    /// </summary>
    class procedure A_SpawnDebris(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeUp
    //
    //==============================================================================
    /// <summary>Spawns a lava smoke mobj on the floor under the actor that rises with random speed.</summary>
    class procedure A_SpawnSmokeUp(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeDown
    //
    //==============================================================================
    /// <summary>Spawns a lava smoke mobj on the ceiling above the actor that sinks with random speed.</summary>
    class procedure A_SpawnSmokeDown(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeHorz
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a lava smoke mobj at a height parameter above the actor that drifts sideways in the actor's facing
    ///   direction.
    /// </summary>
    class procedure A_SpawnSmokeHorz(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetShootable
    //
    //==============================================================================
    /// <summary>Makes the actor shootable by setting the shootable flag.</summary>
    class procedure A_SetShootable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetShootable
    //
    //==============================================================================
    /// <summary>Makes the actor non-shootable by clearing the shootable flag.</summary>
    class procedure A_UnSetShootable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerMessage
    //
    //==============================================================================
    /// <summary>
    ///   Shows the text of the state parameters as a message to the player that is the actor or its target.
    /// </summary>
    class procedure A_PlayerMessage(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerFaceMe
    //
    //==============================================================================
    /// <summary>
    ///   Turns the player that is the actor's target to face the actor, over the number of tics given by the first
    ///   parameter.
    /// </summary>
    class procedure A_PlayerFaceMe(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFloorClip
    //
    //==============================================================================
    /// <summary>Sets the feet-clipped flag and clips the actor's feet when it stands on a liquid floor.</summary>
    class procedure A_SetFloorClip(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetFloorClip
    //
    //==============================================================================
    /// <summary>Clears the feet-clipped flag so the actor is drawn at full height.</summary>
    class procedure A_UnSetFloorClip(actor: Pmobj_t); static;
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
  actor.flags_ex := actor.flags_ex and not MF_EX_LOWGRAVITY;
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
end;

//==============================================================================
// A_NoBlocking
//
// JVAL
// Remove blocking flag
//
//==============================================================================
class procedure TExtraRoutines.A_NoBlocking(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_SOLID;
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
    TMobjSoundRoutines.A_MeleeSound(actor, actor);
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
  if TGameRoutines.G_PlayingEngineVersion > VERSION121 then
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

  TMobjSoundRoutines.A_AttackSound1(actor);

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
  end;
end;

//==============================================================================
//
// A_FastChase
//
//==============================================================================
class procedure TExtraRoutines.A_FastChase(actor: Pmobj_t);
begin
  TStrifeMonsterActions.P_DoChase(actor, true);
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
end;

//==============================================================================
//
// A_NoFloatBob
//
//==============================================================================
class procedure TExtraRoutines.A_NoFloatBob(actor: Pmobj_t);
begin
  actor.flags_ex := actor.flags_ex and not MF_EX_FLOATBOB;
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
    TMobjSoundRoutines.A_MeleeSound(actor, actor);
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
// PROC A_HideThing
//
//==============================================================================
class procedure TExtraRoutines.A_HideThing(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex or MF2_EX_DONTDRAW;
end;

//==============================================================================
//
// A_UnHideThing
//
//==============================================================================
class procedure TExtraRoutines.A_UnHideThing(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_DONTDRAW;
end;

//==============================================================================
//
// A_SpawnDebris(mobj_no, count, mult_h, mult_v
//
//==============================================================================
class procedure TExtraRoutines.A_SpawnDebris(actor: Pmobj_t);
var
  i, count: integer;
  mult_h, mult_v: fixed_t;
  mobj_no: integer;
  mo: Pmobj_t;
  LX, LY, LZ: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  if actor.state.params.IsComputed[0] then
    mobj_no := actor.state.params.IntVal[0]
  else
  begin
    mobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.StrVal[0]);
    actor.state.params.IntVal[0] := mobj_no;
  end;

  count := actor.state.params.IntVal[1];
  if count <= 0 then
    count := 1;

  // JVAL 20180222 -> IntVal Changed to FixedVal
  mult_h := actor.state.params.FixedVal[2];
  if mult_h <= 0 then
    mult_h := FRACUNIT;

  // JVAL 20180222 -> IntVal Changed to FixedVal
  mult_v := actor.state.params.FixedVal[3];
  if mult_v <= 0 then
    mult_v := FRACUNIT;

  for i := 0 to count - 1 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := actor.z + ((TEngineRandomRoutines.N_Random * actor.height) div 256);
    LY := actor.y + ((TEngineRandomRoutines.N_Random - 128) shr 12);
    LX := actor.x + ((TEngineRandomRoutines.N_Random - 128) shr 12);
    mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, mobj_no);
    if mo <> nil then
    begin
      mo.momz := TEngineFixedRoutines.FixedMul(mult_v, ((TEngineRandomRoutines.N_Random and 7) + 5) * FRACUNIT);
      mo.momx := TEngineFixedRoutines.FixedMul(mult_h, (TEngineRandomRoutines.N_Random - TEngineRandomRoutines.N_Random) shl (FRACBITS - 6));
      mo.momy := TEngineFixedRoutines.FixedMul(mult_h, (TEngineRandomRoutines.N_Random - TEngineRandomRoutines.N_Random) shl (FRACBITS - 6));
    end;
  end;
end;

//==============================================================================
//
// A_SpawnSmokeUp
//
//==============================================================================
class procedure TExtraRoutines.A_SpawnSmokeUp(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, ONFLOORZ, Ord(MT_LAVASMOKE));
  mo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 128);
end;

//==============================================================================
//
// A_SpawnSmokeDown
//
//==============================================================================
class procedure TExtraRoutines.A_SpawnSmokeDown(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, ONCEILINGZ, Ord(MT_LAVASMOKE));
  mo.momz := -2 * FRACUNIT + (TEngineRandomRoutines.P_Random * 128);
end;

//==============================================================================
//
// A_SpawnSmokeHorz
//
//==============================================================================
class procedure TExtraRoutines.A_SpawnSmokeHorz(actor: Pmobj_t);
var
  mo: Pmobj_t;
  an: angle_t;
  speed: fixed_t;
  height: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor) then
    exit;

  // JVAL 20180222 -> IntVal Changed to FixedVal
  height := actor.state.params.FixedVal[0];

  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + height, Ord(MT_LAVASMOKE));
  an := actor.angle shr ANGLETOFINESHIFT;
  speed := (5 - (TEngineRandomRoutines.N_Random mod 3)) * FRACUNIT;
  mo.momx := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finecosine[an]);
  mo.momy := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finesine[an]);
end;

//==============================================================================
//
// A_SetShootable
//
//==============================================================================
class procedure TExtraRoutines.A_SetShootable(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_SHOOTABLE;
end;

//==============================================================================
//
// A_UnSetShootable
//
//==============================================================================
class procedure TExtraRoutines.A_UnSetShootable(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_SHOOTABLE;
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
    if p = nil then exit;
  end;

  msg := actor.state.params.StrVal[0];
  for i := 1 to actor.state.params.Count - 1 do
    msg := msg + ' ' + actor.state.params.StrVal[i];

  p._message := ShortString(msg);
end;

//==============================================================================
//
// A_PlayerFaceMe
//
//==============================================================================
class procedure TExtraRoutines.A_PlayerFaceMe(actor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(actor, 1) then
    exit;

  if actor.target = nil then
    Exit;

  if actor.target.player = nil then
    Exit;

  TPlayerExtrasRoutines.P_PlayerFaceMobj(actor.target.player, actor, actor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_SetFloorClip
//
//==============================================================================
class procedure TExtraRoutines.A_SetFloorClip(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_FEETCLIPPED;
  if (actor.z = Psubsector_t(actor.subsector).sector.floorheight) and
     (TMobjBaseRoutines.P_GetThingFloorType(actor) > FLOOR_SOLID) then
      actor.floorclip := FOOTCLIPSIZE
    else
      actor.floorclip := 0;
end;

//==============================================================================
//
// A_UnSetFloorClip
//
//==============================================================================
class procedure TExtraRoutines.A_UnSetFloorClip(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_FEETCLIPPED;
end;

end.

