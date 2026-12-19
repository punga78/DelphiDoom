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
    ///   Decorate action: gives the thing low gravity (sets MF_EX_LOWGRAVITY) and clears MF_NOGRAVITY and the medium
    ///   gravity flag.
    /// </summary>
    class procedure A_LowGravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoGravity
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: sets MF_NOGRAVITY so the thing floats, and clears the low and medium gravity flags.
    /// </summary>
    class procedure A_NoGravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Gravity
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: restores normal gravity by clearing MF_NOGRAVITY and the low and medium gravity flags.
    /// </summary>
    class procedure A_Gravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoBlocking
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: clears MF_SOLID so the thing stops blocking movement (what A_Fall does for the standard
    ///   corpse).
    /// </summary>
    class procedure A_NoBlocking(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: faces the target and, if in melee range, plays the melee sound and applies a random damage
    ///   between two state parameters (or the thing melee damage when no parameters are given).
    /// </summary>
    class procedure A_MeleeAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Die
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: removes invulnerability and kills the thing with 10000 damage (older engine versions simply
    ///   set the health to zero).
    /// </summary>
    class procedure A_Die(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CustomBulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: fires a configurable volley of hitscan bullets; state parameters give the horizontal spread,
    ///   number of bullets, damage per bullet and range.
    /// </summary>
    class procedure A_CustomBulletAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Countdown
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: decrements the reaction time and explodes the missile when it reaches zero; also clears
    ///   MF_SKULLFLY.
    /// </summary>
    class procedure A_Countdown(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FastChase
    //
    //==============================================================================
    /// <summary>Chase action for fast monsters: runs the common chase code with the fast flag set.</summary>
    class procedure A_FastChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetInvulnerable
    //
    //==============================================================================
    /// <summary>Decorate action: makes the thing invulnerable (sets MF_EX_INVULNERABLE).</summary>
    class procedure A_SetInvulnerable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetInvulnerable
    //
    //==============================================================================
    /// <summary>Decorate action: clears MF_EX_INVULNERABLE so the thing can be damaged again.</summary>
    class procedure A_UnSetInvulnerable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatBob
    //
    //==============================================================================
    /// <summary>Decorate action: enables the floating bob motion (sets MF_EX_FLOATBOB).</summary>
    class procedure A_FloatBob(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NoFloatBob
    //
    //==============================================================================
    /// <summary>Decorate action: disables the floating bob motion (clears MF_EX_FLOATBOB).</summary>
    class procedure A_NoFloatBob(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ComboAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: faces the target, applies melee damage when in melee range, otherwise launches the thing
    ///   missile.
    /// </summary>
    class procedure A_ComboAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: faces the target and fires a number of hitscan bullets (the thing damage value, or the state
    ///   parameter) with random spread and 1d5 times 3 damage each.
    /// </summary>
    class procedure A_BulletAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MediumGravity
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: gives the thing medium gravity (sets MF2_EX_MEDIUMGRAVITY) and clears MF_NOGRAVITY and the
    ///   low gravity flag.
    /// </summary>
    class procedure A_MediumGravity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HideThing
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: stops the thing from being drawn (sets MF2_EX_DONTDRAW) while it keeps existing and acting.
    /// </summary>
    class procedure A_HideThing(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnHideThing
    //
    //==============================================================================
    /// <summary>Decorate action: draws the thing again (clears MF2_EX_DONTDRAW).</summary>
    class procedure A_UnHideThing(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnDebris
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: spawns a number of debris things, given by state parameters (type, count, horizontal and
    ///   vertical speed multipliers), at random positions inside the actor with random momentum.
    /// </summary>
    class procedure A_SpawnDebris(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeUp
    //
    //==============================================================================
    /// <summary>Decorate action: spawns a lava smoke puff on the floor under the thing that drifts upward.</summary>
    class procedure A_SpawnSmokeUp(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeDown
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: spawns a lava smoke puff at the ceiling above the thing that drifts downward.
    /// </summary>
    class procedure A_SpawnSmokeDown(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSmokeHorz
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: spawns a lava smoke puff at a height given by the state parameter, moving horizontally along
    ///   the actor angle at a random speed.
    /// </summary>
    class procedure A_SpawnSmokeHorz(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetShootable
    //
    //==============================================================================
    /// <summary>Decorate action: sets MF_SHOOTABLE so projectiles and hitscan attacks can hit the thing.</summary>
    class procedure A_SetShootable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetShootable
    //
    //==============================================================================
    /// <summary>Decorate action: clears MF_SHOOTABLE so attacks pass through the thing.</summary>
    class procedure A_UnSetShootable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerMessage
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: shows the message built from the state parameters to the player owning the thing (or to the
    ///   player target of the actor).
    /// </summary>
    class procedure A_PlayerMessage(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerFaceMe
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: turns the player target of the actor to look at the actor, over the number of tics given by
    ///   the state parameter.
    /// </summary>
    class procedure A_PlayerFaceMe(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetFloorClip
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: enables floor clipping (sets MF2_EX_FLOORCLIP) and clips the thing into liquid when it stands
    ///   on a non-solid floor type.
    /// </summary>
    class procedure A_SetFloorClip(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetFloorClip
    //
    //==============================================================================
    /// <summary>Decorate action: disables floor clipping (clears MF2_EX_FLOORCLIP).</summary>
    class procedure A_UnSetFloorClip(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AnnihilatorAttack
    //
    //==============================================================================
    /// <summary>
    ///   Annihilator attack: faces the target and fires two MT_ROCKET missiles with random angle offsets to each side,
    ///   random speed and a raised start height.
    /// </summary>
    class procedure A_AnnihilatorAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Mushroom
    //
    //==============================================================================
    /// <summary>
    ///   Mushroom explosion (MBF A_Mushroom): makes a normal explosion and then launches a grid of MT_FATSHOT fireballs
    ///   radiating from the thing, with parameters taken from the state misc fields.
    /// </summary>
    class procedure A_Mushroom(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BetaSkullAttack
    //
    //==============================================================================
    /// <summary>
    ///   Beta lost soul attack: plays the attack sound, faces the target and damages it for 1d8 times the thing damage
    ///   (does nothing against another skull).
    /// </summary>
    class procedure A_BetaSkullAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireOldBFG
    //
    //==============================================================================
    /// <summary>Placeholder for the beta BFG fire action; the body is intentionally empty.</summary>
    class procedure A_FireOldBFG(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SinglePainAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: faces the target and shoots one monster along the actor angle, of the type given by the state
    ///   parameter (lost soul by default).
    /// </summary>
    class procedure A_SinglePainAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DualPainAttack
    //
    //==============================================================================
    /// <summary>
    ///   Decorate action: faces the target and shoots two monsters, 45 degrees to each side of the actor angle, of the
    ///   type given by the state parameter (lost soul by default).
    /// </summary>
    class procedure A_DualPainAttack(actor: Pmobj_t); static;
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
    class procedure P_PainShootSkull(actor: Pmobj_t; angle: angle_t; typ: integer); static;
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
      if (dmin = 0) and (dmax = 0) then
        damage := actor.info.meleedamage
      else
      begin
        if dmax < dmin then
        begin
          damage := dmax;
          dmax := dmin;
          dmin := damage;
        end;
        damage := dmin + TEngineRandomRoutines.N_Random mod (dmax - dmin + 1);
      end;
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

  TMobjSoundRoutines.A_AttackSound(actor, actor);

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
  TDoomMonsterActions.P_DoChase(actor, true);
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

    missile := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, mobj_no);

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

  TMobjSoundRoutines.A_AttackSound(actor, actor);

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
// A_SpawnDebris(mobj_no, count, mult_h, mult_v)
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
    mobj_no := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[0]);
    actor.state.params.IntVal[0] := mobj_no;
  end;

  count := actor.state.params.IntVal[1];
  if count <= 0 then count := 1;

  // JVAL 20180222 -> IntVal Changed to FixedVal
  mult_h := actor.state.params.FixedVal[2];
  if mult_h <= 0 then mult_h := FRACUNIT;

  // JVAL 20180222 -> IntVal Changed to FixedVal
  mult_v := actor.state.params.FixedVal[3];
  if mult_v <= 0 then mult_v := FRACUNIT;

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

  height := actor.state.params.IntVal[0];

  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + height * FRACUNIT, Ord(MT_LAVASMOKE));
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
    if p = nil then
      exit;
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
  actor.flags2_ex := actor.flags2_ex or MF2_EX_FLOORCLIP;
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
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_FLOORCLIP;
end;

//==============================================================================
//
// A_AnnihilatorAttack
//
//==============================================================================
class procedure TExtraRoutines.A_AnnihilatorAttack(actor: Pmobj_t);
var
  mo: Pmobj_t;
  an: angle_t;
  rnd: byte;
  speed: fixed_t;
begin
  TEnemyBaseRoutines.A_FaceTarget(actor);
  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_ROCKET));
  if mo = nil then
    exit;
  rnd := TEngineRandomRoutines.N_Random;
  mo.angle := mo.angle - ANG1 * (2 + (rnd mod 5));
  an := mo.angle shr ANGLETOFINESHIFT;
  speed := mo.info.speed + (2 - (TEngineRandomRoutines.N_Random mod 5)) * FRACUNIT;
  mo.momx := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finecosine[an]);
  mo.momy := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finesine[an]);
  mo.z := mo.z + 5 * FRACUNIT;

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_ROCKET));
  if mo = nil then
    exit;
  rnd := TEngineRandomRoutines.N_Random;
  mo.angle := mo.angle + ANG1 * (2 + (rnd mod 5));
  an := mo.angle shr ANGLETOFINESHIFT;
  speed := mo.info.speed + (2 - (TEngineRandomRoutines.N_Random mod 5)) * FRACUNIT;
  mo.momx := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finecosine[an]);
  mo.momy := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finesine[an]);
  mo.z := mo.z + 5 * FRACUNIT;

end;

//==============================================================================
// A_Mushroom
//
// killough 9/98: a mushroom explosion effect, sorta :)
// Original idea: Linguica
//
//==============================================================================
class procedure TExtraRoutines.A_Mushroom(actor: Pmobj_t);
var
  i, j, n: integer;
  misc1, misc2: fixed_t;
  target: mobj_t;
  mo: Pmobj_t;
begin
  n := actor.info.damage;

  // Mushroom parameters are part of code pointer's state
  if actor.state.misc1 <> 0 then
    misc1 := actor.state.misc1
  else
    misc1 := 4 * FRACUNIT;

  if actor.state.misc2 <> 0 then
    misc2 := actor.state.misc2
  else
    misc2 := 4 * FRACUNIT;

  TDoomMonsterActions.A_Explode(actor);  // make normal explosion

  i := -n;
  while i <= n do    // launch mushroom cloud
  begin
    j := -n;
    while j <= n do
    begin
      target := actor^;
      target.x := target.x + i * FRACUNIT;   // Aim in many directions from source
      target.y := target.y + j * FRACUNIT;
      target.z := target.z + TMapUtilRoutines.P_AproxDistance(i, j) * misc1; // Aim fairly high
      mo := TMobjBaseRoutines.P_SpawnMissile(actor, @target, Ord(MT_FATSHOT));    // Launch fireball
      mo.momx := TEngineFixedRoutines.FixedMul(mo.momx, misc2);
      mo.momy := TEngineFixedRoutines.FixedMul(mo.momy, misc2); // Slow down a bit
      mo.momz := TEngineFixedRoutines.FixedMul(mo.momz, misc2);
      mo.flags := mo.flags and not MF_NOGRAVITY;// Make debris fall under gravity
      j := j + 8;
    end;
    i := i + 8;
  end;
end;

//==============================================================================
//
// A_BetaSkullAttack()
// killough 10/98: this emulates the beta version's lost soul attacks
//
//==============================================================================
class procedure TExtraRoutines.A_BetaSkullAttack(actor: Pmobj_t);
var
  damage: integer;
begin
  if (actor.target = nil) or (actor.target._type = Ord(MT_SKULL)) then
    exit;

  TSoundRoutines.S_StartSound(actor, actor.info.attacksound);
  TEnemyBaseRoutines.A_FaceTarget(actor);
  damage := (TEngineRandomRoutines.P_Random mod 8 + 1) * actor.info.damage;
  TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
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
class procedure TExtraRoutines.A_FireOldBFG(actor: Pmobj_t);
begin
  // Hmmm?
end;

//==============================================================================
//
// P_PainShootSkull
//
//==============================================================================
class procedure TExtraLocalRoutines.P_PainShootSkull(actor: Pmobj_t; angle: angle_t; typ: integer);
var
  x: fixed_t;
  y: fixed_t;
  z: fixed_t;

  newmobj: Pmobj_t;
  an: angle_t;
  prestep: integer;
begin
  if typ <= 0 then
    typ := Ord(MT_SKULL);

  an := angle shr ANGLETOFINESHIFT;

  prestep := 4 * FRACUNIT +
             3 * (actor.info.radius + TInfoRoutines.mobjinfo[typ].radius) div 2;

  x := actor.x + TEngineFixedRoutines.FixedMul(prestep, TEngineTableRoutines.finecosine[an]);
  y := actor.y + TEngineFixedRoutines.FixedMul(prestep, TEngineTableRoutines.finesine[an]);
  z := actor.z + 8 * FRACUNIT;

  newmobj := TMobjBaseRoutines.P_SpawnMobj(x, y, z, typ);

  // Check for movements.
  if not TMapBaseRoutines.P_TryMove(newmobj, newmobj.x, newmobj.y) then
  begin
    // kill it immediately
    TInteractionRoutines.P_DamageMobj(newmobj, actor, actor, 10000);
    exit;
  end;

  // killough 7/20/98: PEs shoot lost souls with the same friendliness
  if actor.flags2_ex and MF2_EX_FRIEND = 0 then
    newmobj.flags2_ex := newmobj.flags2_ex and not MF2_EX_FRIEND
  else
    newmobj.flags2_ex := newmobj.flags2_ex or MF2_EX_FRIEND;

  newmobj.target := actor.target;
  TDoomMonsterActions.A_SkullAttack(newmobj);
end;

//==============================================================================
//
// A_SinglePainAttack([classname: string])
//
//==============================================================================
class procedure TExtraRoutines.A_SinglePainAttack(actor: Pmobj_t);
var
  typ: integer;
begin
  if actor.target = nil then
    exit;

  typ := 0;
  if actor.state.params <> nil then
    if actor.state.params.Count > 0 then
    begin
      if actor.state.params.IsComputed[0] then
        typ := actor.state.params.IntVal[0]
      else
      begin
        typ := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[0]);
        actor.state.params.IntVal[0] := typ;
      end;
    end;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  TExtraLocalRoutines.P_PainShootSkull(actor, actor.angle, typ);
end;

//==============================================================================
//
// A_DualPainAttack([classname: string])
//
//==============================================================================
class procedure TExtraRoutines.A_DualPainAttack(actor: Pmobj_t);
var
  typ: integer;
begin
  if actor.target = nil then
    exit;

  typ := 0;
  if actor.state.params <> nil then
    if actor.state.params.Count > 0 then
    begin
      if actor.state.params.IsComputed[0] then
        typ := actor.state.params.IntVal[0]
      else
      begin
        typ := TInfoCommonRoutines.Info_GetMobjNumForName(actor.state.params.EvaluateStrVal[0]);
        actor.state.params.IntVal[0] := typ;
      end;
    end;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  TExtraLocalRoutines.P_PainShootSkull(actor, actor.angle + ANG45, typ);
  TExtraLocalRoutines.P_PainShootSkull(actor, actor.angle - ANG45, typ);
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

