{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Doom for the enemies (p_enemy)            }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}

unit DelphiDoom.Engine.World.EnemyRules;

interface

uses
  doomdef,
  p_local,
  p_mobj_h,
  s_sound,
  d_player,
  p_pspr_h,
// State.
  doomstat,
// Data.
  sounddata;

type
  /// <summary>
  ///   What Doom does in the enemy code of p_enemy (issue #185, step 2f-4). The routines that
  ///   are the same in the games are in IdTech1\Base\p_enemy.pas; the actions of the monsters stay here
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TEnemyGameRules = class sealed
  public
    const
      /// <summary>P_Move is a method of the rules (Hexen: the blasted monsters and the way the specials are tried)</summary>
      OwnsMove = False;
      /// <summary>The message of the error of P_Move for a movedir that is not a direction</summary>
      WeirdMoveDirMessage = 'P_Move(): Weird actor->movedir = %d';

    /// <summary>The special lines that the move bumped into are used (Doom, Heretic, Strife: scripts and use of the line)</summary>
    class function UseSpecialLines(actor: Pmobj_t): boolean; static;
    /// <summary>The aim of a monster that turns to its target is blurred by an invisible target (A_FaceTarget)</summary>
    class procedure BlurAim(actor: Pmobj_t); static;
    /// <summary>The move of the monster (only when OwnsMove)</summary>
    class function Move(actor: Pmobj_t): boolean; static;
    /// <summary>What P_Move does when the monster did not float and moved (Strife: the feet clip with the terrain)</summary>
    class procedure ClearFloating(actor: Pmobj_t); static;
    /// <summary>P_NewChaseDir was called with no target (Strife: back to the spawn state, the others stop with an error)</summary>
    class procedure NoTarget(actor: Pmobj_t); static;
    /// <summary>The monster with a missile attack may back away from the melee attacker (Doom: not the skull and its heirs)</summary>
    class function CanBackAway(actor: Pmobj_t): boolean; static;
    /// <summary>The weapon in the hand of the player makes the monsters flee from the melee (WPF_FLEEMELEE)</summary>
    class function FleesMeleeWeapon(player: Pplayer_t): boolean; static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TDoomMonsterActions = class sealed
  public
    class var
      continueafterplayerdeath: boolean;
  public
    //==============================================================================
    //
    // A_Fall
    //
    //==============================================================================
    /// <summary>Death action: clears MF_SOLID so the corpse no longer blocks movement or projectiles.</summary>
    class procedure A_Fall(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KeenDie
    //
    //==============================================================================
    /// <summary>
    ///   Death action of a Commander Keen: applies A_Fall, then opens the tagged doors (tag 666) once no other Keen of
    ///   the same type is still alive.
    /// </summary>
    class procedure A_KeenDie(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_Look
    //
    //==============================================================================
    /// <summary>
    ///   Idle monster action: wakes up when the sector sound target or a player in sight is found, plays the see sound
    ///   and switches to the chase state; also handles the dog follow-player handler.
    /// </summary>
    class procedure A_Look(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PosAttack
    //
    //==============================================================================
    /// <summary>
    ///   Former human (zombieman) attack: faces the target and fires a single hitscan pistol bullet with random spread
    ///   and 1d5 times 3 damage.
    /// </summary>
    class procedure A_PosAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SPosAttack
    //
    //==============================================================================
    /// <summary>
    ///   Shotgun guy attack: plays the shotgun sound, faces the target and fires three hitscan pellets with random
    ///   spread.
    /// </summary>
    class procedure A_SPosAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CPosAttack
    //
    //==============================================================================
    /// <summary>
    ///   Chaingunner attack: plays the shotgun sound, faces the target and fires one hitscan bullet with random spread
    ///   per call.
    /// </summary>
    class procedure A_CPosAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CPosRefire
    //
    //==============================================================================
    /// <summary>
    ///   Chaingunner refire check: keeps firing with a random chance, otherwise returns to the see state when the
    ///   target is gone, dead or out of sight.
    /// </summary>
    class procedure A_CPosRefire(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpidRefire
    //
    //==============================================================================
    /// <summary>
    ///   Spider mastermind refire check: keeps firing with a low random exit chance, otherwise returns to the see state
    ///   when the target is gone, dead or out of sight.
    /// </summary>
    class procedure A_SpidRefire(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BspiAttack
    //
    //==============================================================================
    /// <summary>Arachnotron attack: faces the target and launches an MT_ARACHPLAZ plasma missile.</summary>
    class procedure A_BspiAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TroopAttack
    //
    //==============================================================================
    /// <summary>
    ///   Imp attack: claws the target for 1d8 times 3 damage in melee range, otherwise throws an MT_TROOPSHOT fireball.
    /// </summary>
    class procedure A_TroopAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SargAttack
    //
    //==============================================================================
    /// <summary>Demon (pinky) bite: in melee range damages the target for 1d10 times 4.</summary>
    class procedure A_SargAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HeadAttack
    //
    //==============================================================================
    /// <summary>
    ///   Cacodemon attack: bites for 1d6 times 10 in melee range, otherwise fires an MT_HEADSHOT lightning ball.
    /// </summary>
    class procedure A_HeadAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CyberAttack
    //
    //==============================================================================
    /// <summary>Cyberdemon attack: faces the target and launches an MT_ROCKET.</summary>
    class procedure A_CyberAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BruisAttack
    //
    //==============================================================================
    /// <summary>
    ///   Baron of Hell and Hell Knight attack: claws for 1d8 times 10 in melee range, otherwise throws an
    ///   MT_BRUISERSHOT fireball.
    /// </summary>
    class procedure A_BruisAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkelMissile
    //
    //==============================================================================
    /// <summary>
    ///   Revenant missile attack: launches a homing MT_TRACER from slightly above the monster and sets the missile
    ///   target to track the victim.
    /// </summary>
    class procedure A_SkelMissile(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Tracer
    //
    //==============================================================================
    /// <summary>
    ///   Homing logic of the revenant missile: every few tics spawns a puff and smoke, then steers the missile toward
    ///   its target and adjusts its vertical speed.
    /// </summary>
    class procedure A_Tracer(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkelWhoosh
    //
    //==============================================================================
    /// <summary>Revenant wind-up before the punch: faces the target and plays the swing sound.</summary>
    class procedure A_SkelWhoosh(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkelFist
    //
    //==============================================================================
    /// <summary>Revenant punch: in melee range damages the target for 1d10 times 6 and plays the punch sound.</summary>
    class procedure A_SkelFist(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_VileChase
    //
    //==============================================================================
    /// <summary>
    ///   Arch-vile chase action: scans the blockmap near the next step for a corpse that can be revived, resurrects it
    ///   with its raise state and full health, otherwise continues with the normal chase.
    /// </summary>
    class procedure A_VileChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_VileStart
    //
    //==============================================================================
    /// <summary>Arch-vile attack start: plays the attack sound.</summary>
    class procedure A_VileStart(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Fire
    //
    //==============================================================================
    /// <summary>
    ///   Keeps the arch-vile fire object glued to the position of its tracer target, moved in front of the target along
    ///   its angle, if the vile still sees the target.
    /// </summary>
    class procedure A_Fire(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StartFire
    //
    //==============================================================================
    /// <summary>Arch-vile fire spawn: plays the flame start sound and positions the fire with A_Fire.</summary>
    class procedure A_StartFire(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireCrackle
    //
    //==============================================================================
    /// <summary>Arch-vile fire flicker: plays the crackle sound and repositions the fire with A_Fire.</summary>
    class procedure A_FireCrackle(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_VileTarget
    //
    //==============================================================================
    /// <summary>
    ///   Arch-vile aiming: spawns the fire object at the target position and binds it as the tracer of the vile and of
    ///   the fire.
    /// </summary>
    class procedure A_VileTarget(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_VileAttack
    //
    //==============================================================================
    /// <summary>
    ///   Arch-vile blast: if the target is still visible damages it for 20 and applies the upward thrust, then
    ///   radius-damages around the fire object.
    /// </summary>
    class procedure A_VileAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FatRaise
    //
    //==============================================================================
    /// <summary>Mancubus wind-up before firing: faces the target and plays the attack sound.</summary>
    class procedure A_FatRaise(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FatAttack1
    //
    //==============================================================================
    /// <summary>
    ///   Mancubus first volley: fires two MT_FATSHOT fireballs, the actor turned a fixed spread to one side and the
    ///   second fireball diverging further.
    /// </summary>
    class procedure A_FatAttack1(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FatAttack2
    //
    //==============================================================================
    /// <summary>Mancubus second volley: same as the first but with the spread mirrored to the opposite side.</summary>
    class procedure A_FatAttack2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FatAttack3
    //
    //==============================================================================
    /// <summary>
    ///   Mancubus third volley: fires two MT_FATSHOT fireballs spread in both directions around the aim direction.
    /// </summary>
    class procedure A_FatAttack3(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkullAttack
    //
    //==============================================================================
    /// <summary>
    ///   Lost soul charge: sets MF_SKULLFLY, plays the attack sound and launches the skull at its target at speed 20
    ///   along the aim direction.
    /// </summary>
    class procedure A_SkullAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PainAttack
    //
    //==============================================================================
    /// <summary>Pain elemental attack: faces the target and shoots a lost soul along the actor angle.</summary>
    class procedure A_PainAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PainDie
    //
    //==============================================================================
    /// <summary>
    ///   Pain elemental death: applies A_Fall and releases three lost souls at 90, 180 and 270 degrees from the actor
    ///   angle.
    /// </summary>
    class procedure A_PainDie(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_XScream
    //
    //==============================================================================
    /// <summary>Gib scream: plays the slop sound used when a monster or player is gibbed.</summary>
    class procedure A_XScream(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Pain
    //
    //==============================================================================
    /// <summary>Pain action: plays the pain sound of the actor info.</summary>
    class procedure A_Pain(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Explode
    //
    //==============================================================================
    /// <summary>
    ///   Explosion action (barrels, rockets): radius damage around the thing, using the custom explosion damage and
    ///   radius when the thing defines them, otherwise the default 128.
    /// </summary>
    class procedure A_Explode(thingy: Pmobj_t); static;

    //==============================================================================
    //
    // A_BossDeath
    //
    //==============================================================================
    /// <summary>
    ///   Boss death trigger: when every boss of the map is dead, runs the map boss actions (UMAPINFO) or the vanilla
    ///   per-episode special (floor lowering, door opening, level exit).
    /// </summary>
    class procedure A_BossDeath(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_Hoof
    //
    //==============================================================================
    /// <summary>Cyberdemon step: plays the hoof sound and continues with A_Chase.</summary>
    class procedure A_Hoof(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_Metal
    //
    //==============================================================================
    /// <summary>
    ///   Mechanical step of the spider mastermind and cyberdemon: plays the metal sound and continues with A_Chase.
    /// </summary>
    class procedure A_Metal(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BabyMetal
    //
    //==============================================================================
    /// <summary>Arachnotron step: plays the baby spider walk sound and continues with A_Chase.</summary>
    class procedure A_BabyMetal(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_OpenShotgun2
    //
    //==============================================================================
    /// <summary>Super shotgun reload, first phase: plays the barrel-open sound for the player.</summary>
    class procedure A_OpenShotgun2(player: Pplayer_t; psp: Pplayer_t); static;

    //==============================================================================
    //
    // A_LoadShotgun2
    //
    //==============================================================================
    /// <summary>Super shotgun reload, second phase: plays the shell-load sound for the player.</summary>
    class procedure A_LoadShotgun2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CloseShotgun2
    //
    //==============================================================================
    /// <summary>Super shotgun reload, last phase: plays the barrel-close sound and then runs A_ReFire.</summary>
    class procedure A_CloseShotgun2(player: Pplayer_t; psp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BrainAwakeVanilla
    //
    //==============================================================================
    /// <summary>
    ///   Vanilla version of the Icon of Sin awakening: scans all thinkers and collects the MT_BOSSTARGET things as
    ///   spawn targets.
    /// </summary>
    class procedure A_BrainAwakeVanilla(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainAwake
    //
    //==============================================================================
    /// <summary>
    ///   Icon of Sin awakening: in compatibility mode uses the vanilla routine, otherwise collects the boss targets of
    ///   the map and plays the awake sound.
    /// </summary>
    class procedure A_BrainAwake(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainPain
    //
    //==============================================================================
    /// <summary>Icon of Sin pain: plays the boss pain sound at full volume.</summary>
    class procedure A_BrainPain(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainScream
    //
    //==============================================================================
    /// <summary>
    ///   Icon of Sin death scream: spawns rows of rockets exploding along the boss body and plays the explosion sound.
    /// </summary>
    class procedure A_BrainScream(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainExplode
    //
    //==============================================================================
    /// <summary>Icon of Sin death explosion: spawns one exploding rocket at a random position over the boss.</summary>
    class procedure A_BrainExplode(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainDie
    //
    //==============================================================================
    /// <summary>Icon of Sin death: exits the level.</summary>
    class procedure A_BrainDie(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainSpitVanilla
    //
    //==============================================================================
    /// <summary>
    ///   Vanilla Icon of Sin cube spit: alternates targets, spawns an MT_SPAWNSHOT toward the next boss target and sets
    ///   its reaction time from the distance.
    /// </summary>
    class procedure A_BrainSpitVanilla(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainSpit
    //
    //==============================================================================
    /// <summary>
    ///   Icon of Sin cube spit: in compatibility mode uses the vanilla routine, otherwise spits towards the next boss
    ///   target honouring the easy-skill rule and the map variables.
    /// </summary>
    class procedure A_BrainSpit(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnFly
    //
    //==============================================================================
    /// <summary>
    ///   Spawn cube flight: counts down the reaction time, then spawns a fire and a random monster at the target and
    ///   removes the cube.
    /// </summary>
    class procedure A_SpawnFly(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSound
    //
    //==============================================================================
    /// <summary>Spawn cube sound: plays the cube sound and continues with A_SpawnFly.</summary>
    class procedure A_SpawnSound(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerScream
    //
    //==============================================================================
    /// <summary>
    ///   Player death scream: picks the hard-death sound when health is very low in commercial games, otherwise the
    ///   normal one.
    /// </summary>
    class procedure A_PlayerScream(mo: Pmobj_t); static;

    //==============================================================================
    //
    // P_DoChase
    //
    //==============================================================================
    /// <summary>
    ///   Shared body of A_Chase and A_FastChase: counts down reaction time, turns toward the move direction, handles
    ///   melee and missile attacks and moves, with the faster variant for fast monsters.
    /// </summary>
    class procedure P_DoChase(actor: Pmobj_t; const fast: boolean); static;

    //==============================================================================
    //
    // P_Massacre
    //
    //==============================================================================
    /// <summary>
    ///   Kills every monster on the map (all MT_SKULL and MF_COUNTKILL things with positive health) with 10000 damage,
    ///   removing invulnerability; used by the massacre cheat.
    /// </summary>
    class procedure P_Massacre; static;

    //==============================================================================
    //
    // A_TurretChase
    //
    //==============================================================================
    /// <summary>
    ///   Chase action for turrets: like A_Chase but the actor never moves, only turns toward the target and fires its
    ///   attacks.
    /// </summary>
    class procedure A_TurretChase(actor: Pmobj_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMonsterBaseActions = class sealed
  public
    //==============================================================================
    //
    // A_Chase
    //
    //==============================================================================
    /// <summary>
    ///   Standard monster chase action: faces the target, attacks in melee or with missiles when allowed, otherwise
    ///   moves toward the target and plays the active sound.
    /// </summary>
    class procedure A_Chase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Scream
    //
    //==============================================================================
    /// <summary>
    ///   Death scream: plays the death sound of the actor, randomised among the variants for zombies and imps, at full
    ///   volume for bosses.
    /// </summary>
    class procedure A_Scream(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the actor target is within melee range (scaled by factor), alive, visible and reachable without
    ///   a height step that blocks the attack.
    /// </summary>
    class function P_CheckMeleeRange(actor: Pmobj_t; const factor: Integer = 1): boolean; static;

    //==============================================================================
    //
    // P_LookForPlayers
    //
    //==============================================================================
    /// <summary>
    ///   Looks for a visible player to target, starting from the last looked-at one; with allaround false only players
    ///   in front are considered; falls back to monsters when the player died and the continue option is on.
    /// </summary>
    class function P_LookForPlayers(actor: Pmobj_t; allaround: boolean): boolean; static;
  end;


implementation

uses
  p_enemy,
  DelphiDoom.Engine.World.EnemyMoveSpecials,
  d_delphi,
  d_think,
  d_items,
  g_game,
  m_fixed,
  tables,
  i_system,
  info_h,
  info,
  info_common,
  m_rnd,
  p_playertrace,
  p_common,
  p_floor,
  p_friends,
  p_map,
  p_maputl,
  p_setup,
  p_sight,
  DelphiDoom.Engine.World.SwitchRules,
  p_tick,
  p_mobj,
  p_doors,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_inter,
  p_pspr,
  p_sounds,
  psi_globals,
  r_defs,
  r_main;

//==============================================================================
//
// A_Fall
//
//==============================================================================
class procedure TDoomMonsterActions.A_Fall(actor: Pmobj_t);
begin
  // actor is on ground, it can be walked over
  actor.flags := actor.flags and not MF_SOLID;

  // So change this if corpse objects
  // are meant to be obstacles.
end;

//
// ENEMY THINKING
// Enemies are allways spawned
// with targetplayer = -1, threshold = 0
// Most monsters are spawned unaware of all players,
// but some can be made preaware
//

//==============================================================================
//
// P_CheckMeleeRange
//
//==============================================================================
class function TMonsterBaseActions.P_CheckMeleeRange(actor: Pmobj_t; const factor: Integer = 1): boolean;
var
  mo: Pmobj_t;
  dist: fixed_t;
  mrange: integer;
begin
  mo := actor.target;
  if mo = nil then
  begin
    result := false;
    exit;
  end;

  // Friendly monsters do not attack each other
  if TFriendRoutines.P_BothFriends(mo, actor) then
  begin
    result := false;
    exit;
  end;

  dist := TMapUtilRoutines.P_AproxDistance(mo.x - actor.x, mo.y - actor.y);

  mrange := TEnemyBaseRoutines.P_MeleeRange(actor) * factor;

  if dist >= mrange - 20 * FRACUNIT + mo.info.radius then
  begin
    result := false;
    exit;
  end;

  // JVAL: 20210207 - Added MF3_EX_MELEECHECKZ
  if actor.flags3_ex and MF3_EX_MELEECHECKZ <> 0 then
  begin
    if mo.z > actor.z + actor.height then
    begin // Target is higher than the attacker
      result := false;
      exit;
    end;

    if actor.z > mo.z + mo.height then
    begin // Attacker is higher
      result := false;
      exit;
    end;
  end;

  result := TSightRoutines.P_CheckSight(actor, actor.target);
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMonsterLocalActions = class sealed
  public
    class function P_CheckMissileRange(actor: Pmobj_t): boolean; static;
    class function P_DogFollowPlayerHandler(actor: Pmobj_t): boolean; static;
    class procedure P_DoChaseVanilla(actor: Pmobj_t); static;
    class function PIT_VileCheck(thing: Pmobj_t): boolean; static;
    class procedure A_PainShootSkull(actor: Pmobj_t; angle: angle_t); static;
  end;

//==============================================================================
//
// P_CheckMissileRange
//
//==============================================================================
class function TMonsterLocalActions.P_CheckMissileRange(actor: Pmobj_t): boolean;
var
  dist: fixed_t;
begin
  if not TSightRoutines.P_CheckSight(actor, actor.target) then
  begin
    result := false;
    exit;
  end;

  if actor.flags and MF_JUSTHIT <> 0 then
  begin
    // The target just hit the enemy,
    // so fight back!
    actor.flags := actor.flags and not MF_JUSTHIT;
    result := true;
    exit;
  end;

  if actor.reactiontime <> 0 then
  begin
    result := false; // Don't attack yet
    exit;
  end;

  // Friendly monsters do not attack each other
  if TFriendRoutines.P_BothFriends(actor, actor.target) then
  begin
    result := false;
    exit;
  end;

  // OPTIMIZE: get this from a global checksight
  dist := TMapUtilRoutines.P_AproxDistance(actor.x - actor.target.x, actor.y - actor.target.y) -
            64 * FRACUNIT;

  if actor.info.meleestate = 0 then
    dist := dist - 128 * FRACUNIT;  // no melee attack, so fire more

  dist := TEngineFixedRoutines.FixedInt(dist);

  if actor.flags4_ex and MF4_EX_SHORTMRANGE <> 0 then  // MT_VILE
    if dist > 14 * 64 then
    begin
      result := false; // too far away
      exit;
    end;

  if actor.info.meleethreshold > 0 then
    if dist < actor.info.meleethreshold then
    begin
      result := false; // close for fist attack
      exit;
    end;

  if actor.flags4_ex and MF4_EX_LONGMELEERANGE <> 0 then
    if dist < 196 then
    begin
      result := false; // close for fist attack
      exit;
    end;

  if actor.flags4_ex and MF4_EX_RANGEHALF <> 0 then
    dist := TDelphiRoutines._SHR1(dist);

  if dist > 200 then
    dist := 200;

  if (actor.flags4_ex and MF4_EX_HIGHERMPROB <> 0) and (dist > 160) then
    dist := 160;

  if actor.flags3_ex and MF3_EX_MISSILEMORE <> 0 then
    dist := dist div 2;
  if actor.flags3_ex and MF3_EX_MISSILEEVENMORE <> 0 then
    dist := dist div 8;

  if actor.info.minmissilechance > 0 then
    if actor.info.minmissilechance < dist then
      dist := actor.info.minmissilechance;

  if TEngineRandomRoutines.P_Random < dist then
    result := false
  else
    result := true;
end;

//==============================================================================
//
// P_LookForPlayers
// If allaround is false, only look 180 degrees in front.
// Returns true if a player is targeted.
//
//==============================================================================
class function TMonsterBaseActions.P_LookForPlayers(actor: Pmobj_t; allaround: boolean): boolean;
var
  c: integer;
  stop: integer;
  player: Pplayer_t;
  an: angle_t;
  dist: fixed_t;
  initial: boolean;
begin
  if TDoomMonsterActions.continueafterplayerdeath then
    if not TGameSession.NetGame and (TGameSession.Players[0].health <= 0) then
    begin
      result := TFriendRoutines.P_LookForMonsters(actor);
      exit;
    end;

  c := 0;
  stop := (actor.lastlook - 1) and 3;

  initial := true;
  while true do
  begin
    if initial then
      initial := false
    else
      actor.lastlook := (actor.lastlook + 1) and 3;

    if not TGameSession.PlayerInGame[actor.lastlook] then
      continue;

    if (c = 2) or (actor.lastlook = stop) then
    begin
      // done looking
      result := false;
      exit;
    end;
    inc(c);

    player := @TGameSession.Players[actor.lastlook];

    if player.health <= 0 then
      continue;   // dead

    if actor.info.maxtargetrange > 0 then
      if TMapUtilRoutines.P_AproxDistance(actor.x - player.mo.x, actor.y - player.mo.y) > actor.info.maxtargetrange * FRACUNIT then
        continue; // JVAL: 20210211 - Out of range

    if not TSightRoutines.P_CheckSight(actor, player.mo) then
      continue;   // out of sight

    if not allaround then
    begin
      an := TRendererMain.R_PointToAngle2(actor.x, actor.y, player.mo.x, player.mo.y) - actor.angle;

      if (an > ANG90) and (an < ANG270) then
      begin
        dist := TMapUtilRoutines.P_AproxDistance(player.mo.x - actor.x, player.mo.y - actor.y);
        // if real close, react anyway
        if dist > MELEERANGE then
          continue; // behind back
      end;
    end;

    actor.target := player.mo;
    result := true;
    exit;
  end;

  result := false;
end;

//==============================================================================
//
// A_KeenDie
// DOOM II special, map 32.
// Uses special tag 666.
//
//==============================================================================
class procedure TDoomMonsterActions.A_KeenDie(mo: Pmobj_t);
var
  th: Pthinker_t;
  mo2: Pmobj_t;
  junk: line_t;
begin
  A_Fall(mo);

  // scan the remaining thinkers
  // to see if all Keens are dead

  th := TTickState.ThinkerCap.next;
  while th <> @TTickState.ThinkerCap do
  begin
    if @th._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo2 := Pmobj_t(th);
      if (mo2 <> mo) and (mo2._type = mo._type) and (mo2.health > 0) then
        exit; // other Keen not dead
    end;
    th := th.next;
  end;

  junk.tag := 666;
  TDoorRoutines.EV_DoDoor(@junk, open);
end;

//==============================================================================
// P_DogFollowPlayerHandler
//
// ACTION ROUTINES
//
//==============================================================================
class function TMonsterLocalActions.P_DogFollowPlayerHandler(actor: Pmobj_t): boolean;
begin
  // JVAL: 20200512 - Drones follow player 's trace
  if actor.info.doomednum = 888 then
    if TTickState.LevelTime > actor.playerfollowtime then
      if actor.flags2_ex and MF2_EX_FRIEND <> 0 then
      begin
        if TPlayerTraceRoutines.P_FollowPlayer(actor, TCommonSearchActions.P_NearestPlayer(actor)) then
        begin
          result := true;
          exit;
        end;
        if TEngineRandomRoutines.P_Random < 24 then
        begin
          actor.target := nil;
          TCommonMovementActions.A_Wander(actor);
          result := true;
          exit;
        end;
      end;
  result := false;
end;

//==============================================================================
//
// A_Look
// Stay in state until a player is sighted.
//
//==============================================================================
class procedure TDoomMonsterActions.A_Look(actor: Pmobj_t);
var
  targ: Pmobj_t;
  seeyou: boolean;
  sound: integer;
begin
  if TMonsterLocalActions.P_DogFollowPlayerHandler(actor) then
    exit;

  actor.threshold := 0; // any shot will wake up
  targ := Psubsector_t(actor.subsector).sector.soundtarget;
  seeyou := false;
  if (targ <> nil) and (targ.flags and MF_SHOOTABLE <> 0) then
  begin
    actor.target := targ;

    if actor.flags and MF_AMBUSH <> 0 then
    begin
      if TSightRoutines.P_CheckSight(actor, targ) then
        seeyou := true;
    end
    else
      seeyou := true;
  end;

  if not seeyou then
  begin
    if not TEnemyBaseRoutines.P_LookForTargets(actor, actor.flags_ex and MF_EX_LOOKALLAROUND <> 0) then
      exit;
  end;

  // go into chase state
  if actor.info.seesound <> 0 then
  begin
    case sfxenum_t(actor.info.seesound) of
      sfx_posit1,
      sfx_posit2,
      sfx_posit3:
        sound := Ord(sfx_posit1) + TEngineRandomRoutines.P_Random mod 3;

      sfx_bgsit1,
      sfx_bgsit2:
        sound := Ord(sfx_bgsit1) + TEngineRandomRoutines.P_Random mod 2;
    else
      sound := actor.info.seesound;
    end;

    if actor.flags_ex and MF_EX_RANDOMSEESOUND <> 0 then
    begin
      if (actor._type = Ord(MT_SPIDER)) or (actor._type = Ord(MT_CYBORG)) or (actor.flags_ex and MF_EX_BOSS <> 0) then
        // full volume
        TCommonSoundActions.P_RandomSound(nil, sound)
      else
        TCommonSoundActions.P_RandomSound(actor, sound)
    end
    else
    begin
      if (actor._type = Ord(MT_SPIDER)) or (actor._type = Ord(MT_CYBORG)) or (actor.flags_ex and MF_EX_BOSS <> 0) then
        // full volume
        TSoundRoutines.S_StartSound(nil, sound)
      else
        TSoundRoutines.S_StartSound(actor, sound);
    end;
  end;

  TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
end;

//==============================================================================
// P_DoChase
//
// A_Chase
// Actor has a melee attack,
// so it tries to close as fast as possible
//
//==============================================================================
class procedure TDoomMonsterActions.P_DoChase(actor: Pmobj_t; const fast: boolean);
var
  delta: integer;
  nomissile: boolean;
  dist: fixed_t;
  ang: angle_t;
begin
  if actor.reactiontime <> 0 then
    actor.reactiontime := actor.reactiontime - 1;

  if TMonsterLocalActions.P_DogFollowPlayerHandler(actor) then
    exit;

  // modify target threshold
  if actor.threshold <> 0 then
  begin
    if (actor.target = nil) or (actor.target.health <= 0) then
      actor.threshold := 0
    else
      actor.threshold := actor.threshold - 1;
  end;

  // turn towards movement direction if not there yet
  // killough 9/7/98: keep facing towards target if strafing or backing out
  if actor.strafecount > 0 then
    TEnemyBaseRoutines.A_FaceTarget(actor)
  else if actor.movedir < 8 then
  begin
    actor.angle := actor.angle and $E0000000;
    delta := actor.angle - TDelphiRoutines._SHLW(actor.movedir, 29);

    if delta > 0 then
      actor.angle := actor.angle - ANG90 div 2
    else if delta < 0 then
      actor.angle := actor.angle + ANG90 div 2;
  end;

  if (actor.target = nil) or
     (actor.target.flags and MF_SHOOTABLE = 0) then
  begin
    // look for a new target
    if TEnemyBaseRoutines.P_LookForTargets(actor, true) then
      exit; // got a new target

    if actor.state <> @TInfoRoutines.states[actor.info.spawnstate] then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.spawnstate));
    exit;
  end;

  // do not attack twice in a row
  if actor.flags and MF_JUSTATTACKED <> 0 then
  begin
    actor.flags := actor.flags and not MF_JUSTATTACKED;
    if (TGameSession.GameSkill <> sk_nightmare) and not TGameSession.FastParm then
      TEnemyBaseRoutines.P_NewChaseDir(actor);
    exit;
  end;

  // check for melee attack
  if (actor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TMobjSoundRoutines.A_AttackSound(actor, actor);
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.meleestate));
    exit;
  end;

  // check for missile attack
  if actor.info.missilestate <> 0 then
  begin
    nomissile := false;
    if (TGameSession.GameSkill < sk_nightmare) and not TGameSession.FastParm and (actor.movecount <> 0) then
      nomissile := true
    else if not TMonsterLocalActions.P_CheckMissileRange(actor) then
      nomissile := true;
    if not nomissile then
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.missilestate));
      actor.flags := actor.flags or MF_JUSTATTACKED;
      exit;
    end;
  end;

  // possibly choose another target
  if TGameSession.NetGame and
    (actor.threshold = 0) and
    not TSightRoutines.P_CheckSight(actor, actor.target) then
  begin
    if TEnemyBaseRoutines.P_LookForTargets(actor, true) then
      exit;  // got a new target
  end;

  // chase towards player
  actor.movecount := actor.movecount - 1;
  if (actor.movecount < 0) or not TEnemyBaseRoutines.P_Move(actor) then
    TEnemyBaseRoutines.P_NewChaseDir(actor);

  if fast then
  begin
    if actor.fastchasetics > 0 then
      dec(actor.fastchasetics)
    else
    begin
      actor.fastchasetics := 0;
      actor.momx := 0;
      actor.momy := 0;
      dist := TMapUtilRoutines.P_AproxDistance(actor.x - actor.target.x, actor.y - actor.target.y);
      if dist < 64 * 10 * FRACUNIT then
        if TEngineRandomRoutines.P_Random < 100 then
        begin
          ang := TRendererMain.R_PointToAngle2(actor.x, actor.y, actor.target.x, actor.target.y);
          if TEngineRandomRoutines.P_Random < 128 then
            ang := ang + ANG90
          else
            ang := ang - ANG90;
          ang := ang shr ANGLETOFINESHIFT;
          actor.momx := 2 * actor.info.speed * TEngineTableRoutines.finecosine[ang];
          actor.momy := 2 * actor.info.speed * TEngineTableRoutines.finesine[ang];
          actor.fastchasetics := 3;
        end;
    end;
  end;

  if actor.strafecount > 0 then
    Dec(actor.strafecount);

  // make active sound
  if (actor.info.activesound <> 0) and (TEngineRandomRoutines.P_Random < 3) then
    TMobjSoundRoutines.A_ActiveSound(actor, actor);
end;

//==============================================================================
//
// P_DoChaseVanilla
//
//==============================================================================
class procedure TMonsterLocalActions.P_DoChaseVanilla(actor: Pmobj_t);
var
  delta: integer;
  nomissile: boolean;
begin
  if actor.reactiontime <> 0 then
    actor.reactiontime := actor.reactiontime - 1;

  // modify target threshold
  if actor.threshold <> 0 then
  begin
    if (actor.target = nil) or (actor.target.health <= 0) then
      actor.threshold := 0
    else
      actor.threshold := actor.threshold - 1;
  end;

  // turn towards movement direction if not there yet
  if actor.movedir < 8 then
  begin
    actor.angle := actor.angle and $E0000000;
    delta := actor.angle - TDelphiRoutines._SHLW(actor.movedir, 29);

    if delta > 0 then
      actor.angle := actor.angle - ANG90 div 2
    else if delta < 0 then
      actor.angle := actor.angle + ANG90 div 2;
  end;

  if (actor.target = nil) or (actor.target.flags and MF_SHOOTABLE = 0) then
  begin
    // look for a new target
    if TMonsterBaseActions.P_LookForPlayers(actor, True) then
      exit; // got a new target

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.spawnstate));
    exit;
  end;

  // do not attack twice in a row
  if actor.flags and MF_JUSTATTACKED <> 0 then
  begin
    actor.flags := actor.flags and not MF_JUSTATTACKED;
    if (TGameSession.GameSkill <> sk_nightmare) and not TGameSession.FastParm then
      TEnemyBaseRoutines.P_NewChaseDir(actor);
    exit;
  end;

  // check for melee attack
  if (actor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    if actor.info.attacksound <> 0 then
      TSoundRoutines.S_StartSound(actor, actor.info.attacksound);

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.meleestate));
    exit;
  end;

  // check for missile attack
  if actor.info.missilestate <> 0 then
  begin
    if (TGameRoutines.G_PlayingEngineVersion <= VERSION110) or (TGameRoutines.G_PlayingEngineVersion > VERSION205) then
    begin
      if not ((TGameSession.GameSkill < sk_nightmare) and not TGameSession.FastParm and (actor.movecount <> 0)) then
        if P_CheckMissileRange(actor) then
        begin
          TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.missilestate));
          actor.flags := actor.flags or MF_JUSTATTACKED;
          exit;
        end;
    end
    else
    begin
      nomissile := False;
      if (TGameSession.GameSkill < sk_nightmare) and not TGameSession.FastParm and (actor.movecount <> 0) then
        nomissile := True
      else if not P_CheckMissileRange(actor) then
        nomissile := True;
      if not nomissile then
      begin
        TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.missilestate));
        actor.flags := actor.flags or MF_JUSTATTACKED;
        exit;
      end;
    end;
  end;

  // possibly choose another target
  if TGameSession.NetGame and (actor.threshold = 0) and not TSightRoutines.P_CheckSight(actor, actor.target) then
  begin
    if TMonsterBaseActions.P_LookForPlayers(actor, True) then
      exit;  // got a new target
  end;

  // chase towards player
  actor.movecount := actor.movecount - 1;
  if (actor.movecount < 0) or not TEnemyBaseRoutines.P_Move(actor) then
    TEnemyBaseRoutines.P_NewChaseDir(actor);

  // make active sound
  if (actor.info.activesound <> 0) and (TEngineRandomRoutines.P_Random < 3) then
    TSoundRoutines.S_StartSound(actor, actor.info.activesound);
end;

//==============================================================================
//
// A_Chase
//
//==============================================================================
class procedure TMonsterBaseActions.A_Chase(actor: Pmobj_t);
begin
  if TGameRoutines.G_PlayingEngineVersion <= VERSION110 then // JVAL: 20210103 - Vanilla demo
    TMonsterLocalActions.P_DoChaseVanilla(actor)
  else
    TDoomMonsterActions.P_DoChase(actor, false);
end;

//==============================================================================
//
// A_PosAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_PosAttack(actor: Pmobj_t);
var
  angle: angle_t;
  damage: integer;
  slope: integer;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  angle := actor.angle;
  slope := TMapBaseRoutines.P_AimLineAttack(actor, angle, MISSILERANGE);

  TSoundRoutines.S_StartSound(actor, Ord(sfx_pistol));
  angle := angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20);
  damage := ((TEngineRandomRoutines.P_Random mod 5) + 1) * 3;
  TMapBaseRoutines.P_LineAttack(actor, angle, MISSILERANGE, slope, damage);
end;

//==============================================================================
//
// A_SPosAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_SPosAttack(actor: Pmobj_t);
var
  i: integer;
  angle: angle_t;
  bangle: angle_t;
  damage: integer;
  slope: integer;
begin
  if actor.target = nil then
    exit;

  TSoundRoutines.S_StartSound(actor, Ord(sfx_shotgn));
  TEnemyBaseRoutines.A_FaceTarget(actor);
  bangle := actor.angle;
  slope := TMapBaseRoutines.P_AimLineAttack(actor, bangle, MISSILERANGE);

  for i := 0 to 2 do
  begin
    angle := bangle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20);
    damage := ((TEngineRandomRoutines.P_Random mod 5) + 1) * 3;
    TMapBaseRoutines.P_LineAttack(actor, angle, MISSILERANGE, slope, damage);
  end;
end;

//==============================================================================
//
// A_CPosAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_CPosAttack(actor: Pmobj_t);
var
  angle: angle_t;
  bangle: angle_t;
  damage: integer;
  slope: integer;
begin
  if actor.target = nil then
    exit;

  TSoundRoutines.S_StartSound(actor, Ord(sfx_shotgn));
  TEnemyBaseRoutines.A_FaceTarget(actor);
  bangle := actor.angle;

  slope := TMapBaseRoutines.P_AimLineAttack(actor, bangle, MISSILERANGE);

  angle := bangle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20);
  damage := ((TEngineRandomRoutines.P_Random mod 5) + 1) * 3;
  TMapBaseRoutines.P_LineAttack(actor, angle, MISSILERANGE, slope, damage);
end;

//==============================================================================
//
// A_CPosRefire
//
//==============================================================================
class procedure TDoomMonsterActions.A_CPosRefire(actor: Pmobj_t);
begin
  // keep firing unless target got out of sight
  TEnemyBaseRoutines.A_FaceTarget(actor);

  if TEngineRandomRoutines.P_Random < 40 then
    exit;

  if (actor.target = nil) or (actor.target.health <= 0) or
     not TSightRoutines.P_CheckSight(actor, actor.target) then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
end;

//==============================================================================
//
// A_SpidRefire
//
//==============================================================================
class procedure TDoomMonsterActions.A_SpidRefire(actor: Pmobj_t);
begin
  // keep firing unless target got out of sight
  TEnemyBaseRoutines.A_FaceTarget(actor);

  if TEngineRandomRoutines.P_Random < 10 then
    exit;

  if (actor.target = nil) or (actor.target.health <= 0) or
     not TSightRoutines.P_CheckSight(actor, actor.target) then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
end;

//==============================================================================
//
// A_BspiAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_BspiAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);

  // launch a missile
  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_ARACHPLAZ));
end;

//==============================================================================
//
// A_TroopAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_TroopAttack(actor: Pmobj_t);
var
  damage: integer;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TSoundRoutines.S_StartSound(actor, Ord(sfx_claw));
    damage := (TEngineRandomRoutines.P_Random mod 8 + 1) * 3;
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
    exit;
  end;

  // launch a missile
  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_TROOPSHOT));
end;

//==============================================================================
//
// A_SargAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_SargAttack(actor: Pmobj_t);
var
  damage: integer;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    damage := ((TEngineRandomRoutines.P_Random mod 10) + 1) * 4;
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
  end;
end;

//==============================================================================
//
// A_HeadAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_HeadAttack(actor: Pmobj_t);
var
  damage: integer;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    damage := (TEngineRandomRoutines.P_Random mod 6 + 1) * 10;
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
    exit;
  end;

  // launch a missile
  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_HEADSHOT));
end;

//==============================================================================
//
// A_CyberAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_CyberAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_ROCKET));
end;

//==============================================================================
//
// A_BruisAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_BruisAttack(actor: Pmobj_t);
var
  damage: integer;
begin
  if actor.target = nil then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TSoundRoutines.S_StartSound(actor, Ord(sfx_claw));
    damage := (TEngineRandomRoutines.P_Random mod 8 + 1) * 10;
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
    exit;
  end;

  // launch a missile
  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_BRUISERSHOT));
end;

//==============================================================================
//
// A_SkelMissile
//
//==============================================================================
class procedure TDoomMonsterActions.A_SkelMissile(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  actor.z := actor.z + 16 * FRACUNIT; // so missile spawns higher

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_TRACER));

  actor.z := actor.z - 16 * FRACUNIT; // back to normal

  if mo <> nil then
  begin
    mo.x := mo.x + mo.momx;
    mo.y := mo.y + mo.momy;
    mo.tracer := actor.target;
  end;
end;

const
  TRACEANGLE = $c000000;

//==============================================================================
//
// A_Tracer
//
//==============================================================================
class procedure TDoomMonsterActions.A_Tracer(actor: Pmobj_t);
var
  exact: angle_t;
  dist: fixed_t;
  slope: fixed_t;
  dest: Pmobj_t;
  th: Pmobj_t;
begin
  if (TGameSession.GameTic - TGameSession.DemoStartTic) and 3 <> 0 then // [crispy] fix revenant internal demo bug
    exit;

  // spawn a puff of smoke behind the rocket
  TMobjBaseRoutines.P_SpawnPuff(actor.x, actor.y, actor.z);

  th := TMobjBaseRoutines.P_SpawnMobj(actor.x - actor.momx,
                    actor.y - actor.momy,
                    actor.z, Ord(MT_SMOKE));

  th.momz := FRACUNIT;
  th.tics := th.tics - TEngineRandomRoutines.P_Random and 3;
  if th.tics < 1 then
    th.tics := 1;

  // adjust direction
  dest := actor.tracer;

  if (dest = nil) or (dest.health <= 0) then
    exit;

  // change angle
  exact := TRendererMain.R_PointToAngle2(actor.x, actor.y, dest.x, dest.y);

  if exact <> actor.angle then
  begin
    if exact - actor.angle > ANG180 then
    begin
      actor.angle := actor.angle - TRACEANGLE;
      if exact - actor.angle < ANG180 then
        actor.angle := exact;
    end
    else
    begin
      actor.angle := actor.angle + TRACEANGLE;
      if exact - actor.angle > ANG180 then
        actor.angle := exact;
    end;
  end;

{$IFDEF FPC}
  exact := TDelphiRoutines._SHRW(actor.angle, ANGLETOFINESHIFT);
{$ELSE}
  exact := actor.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  actor.momx := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finecosine[exact]);
  actor.momy := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finesine[exact]);

  // change slope
  dist := TMapUtilRoutines.P_AproxDistance(dest.x - actor.x, dest.y - actor.y);

  dist := dist div actor.info.speed;

  if dist < 1 then
    dist := 1;
  slope := (dest.z + 40 * FRACUNIT - actor.z) div dist;

  if slope < actor.momz then
    actor.momz := actor.momz - FRACUNIT div 8
  else
    actor.momz := actor.momz + FRACUNIT div 8;
end;

//==============================================================================
//
// A_SkelWhoosh
//
//==============================================================================
class procedure TDoomMonsterActions.A_SkelWhoosh(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  TSoundRoutines.S_StartSound(actor, Ord(sfx_skeswg));
end;

//==============================================================================
//
// A_SkelFist
//
//==============================================================================
class procedure TDoomMonsterActions.A_SkelFist(actor: Pmobj_t);
var
  damage: integer;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    damage := ((TEngineRandomRoutines.P_Random mod 10) + 1) * 6;
    TSoundRoutines.S_StartSound(actor, Ord(sfx_skepch));
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
  end;
end;

//
// PIT_VileCheck
// Detect a corpse that could be raised.
//
const
  MAXBRAINTARGETS = 32;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TEnemyRulesData = class sealed
  public
    class var
      corpsehit: Pmobj_t;
      viletryx: fixed_t;
      viletryy: fixed_t;
      braintargets: array[0..MAXBRAINTARGETS - 1] of Pmobj_t;
      numbraintargets: integer;
      braintargeton: integer;
      easy: integer;
  end;

//==============================================================================
//
// PIT_VileCheck
//
//==============================================================================
class function TMonsterLocalActions.PIT_VileCheck(thing: Pmobj_t): boolean;
var
  maxdist: integer;
  check: boolean;
begin
  if thing.flags and MF_CORPSE = 0 then
  begin
    result := true; // not a monster
    exit;
  end;

  if thing.tics <> -1 then
  begin
    result := true; // not lying still yet
    exit;
  end;

  if thing.info.raisestate = Ord(S_NULL) then
  begin
    result := true; // monster doesn't have a raise state
    exit;
  end;

  maxdist := thing.info.radius + TInfoRoutines.mobjinfo[Ord(MT_VILE)].radius;

  if (abs(thing.x - TEnemyRulesData.viletryx) > maxdist) or
     (abs(thing.y - TEnemyRulesData.viletryy) > maxdist) then
  begin
    result := true; // not actually touching
    exit;
  end;

  TEnemyRulesData.corpsehit := thing;
  TEnemyRulesData.corpsehit.momx := 0;
  TEnemyRulesData.corpsehit.momy := 0;
  TEnemyRulesData.corpsehit.height := TDelphiRoutines._SHL(TEnemyRulesData.corpsehit.height, 2);
  check := TMapBaseRoutines.P_CheckPosition(TEnemyRulesData.corpsehit, TEnemyRulesData.corpsehit.x, TEnemyRulesData.corpsehit.y);
  TEnemyRulesData.corpsehit.height := TDelphiRoutines._SHR2(TEnemyRulesData.corpsehit.height);

  if not check then
    result := true    // doesn't fit here
  else
    result := false;  // got one, so stop checking
end;

//==============================================================================
//
// A_VileChase
// Check for ressurecting a body
//
//==============================================================================
class procedure TDoomMonsterActions.A_VileChase(actor: Pmobj_t);
var
  xl: integer;
  xh: integer;
  yl: integer;
  yh: integer;

  bx: integer;
  by: integer;

  info: Pmobjinfo_t;
  temp: Pmobj_t;
begin
  if actor.movedir <> Ord(DI_NODIR) then
  begin
    // check for corpses to raise
    TEnemyRulesData.viletryx := actor.x + actor.info.speed * xspeed[actor.movedir];
    TEnemyRulesData.viletryy := actor.y + actor.info.speed * yspeed[actor.movedir];

    if TSetupBaseRoutines.internalblockmapformat then
    begin
      xl := TEngineMapBlockRoutines.MapBlockIntX(int64(TEnemyRulesData.viletryx) - int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS * 2);
      xh := TEngineMapBlockRoutines.MapBlockIntX(int64(TEnemyRulesData.viletryx) - int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS * 2);
      yl := TEngineMapBlockRoutines.MapBlockIntY(int64(TEnemyRulesData.viletryy) - int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS * 2);
      yh := TEngineMapBlockRoutines.MapBlockIntY(int64(TEnemyRulesData.viletryy) - int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS * 2);
    end
    else
    begin
      xl := TEngineMapBlockRoutines.MapBlockInt(TEnemyRulesData.viletryx - TSetupBaseRoutines.bmaporgx - MAXRADIUS * 2);
      xh := TEngineMapBlockRoutines.MapBlockInt(TEnemyRulesData.viletryx - TSetupBaseRoutines.bmaporgx + MAXRADIUS * 2);
      yl := TEngineMapBlockRoutines.MapBlockInt(TEnemyRulesData.viletryy - TSetupBaseRoutines.bmaporgy - MAXRADIUS * 2);
      yh := TEngineMapBlockRoutines.MapBlockInt(TEnemyRulesData.viletryy - TSetupBaseRoutines.bmaporgy + MAXRADIUS * 2);
    end;

    for bx := xl to xh do
    begin
      for by := yl to yh do
      begin
      // Call PIT_VileCheck to check
      // whether object is a corpse
      // that canbe raised.
        if not TMapUtilRoutines.P_BlockThingsIterator(bx, by, TMonsterLocalActions.PIT_VileCheck) then
        begin
        // got one!
          temp := actor.target;
          actor.target := TEnemyRulesData.corpsehit;
          TEnemyBaseRoutines.A_FaceTarget(actor);
          actor.target := temp;

          if actor.info.healstate <> Ord(S_NULL) then
            TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.healstate))
          else
            TMobjBaseRoutines.P_SetMobjState(actor, S_VILE_HEAL1);

          TSoundRoutines.S_StartSound(TEnemyRulesData.corpsehit, Ord(sfx_slop));
          info := TEnemyRulesData.corpsehit.info;

          TMobjBaseRoutines.P_SetMobjState(TEnemyRulesData.corpsehit, statenum_t(info.raisestate));

          if TGameRoutines.G_PlayingEngineVersion >= VERSION205 then
          begin
            TEnemyRulesData.corpsehit.height := info.height; // fix Ghost bug
            TEnemyRulesData.corpsehit.radius := info.radius; // fix Ghost bug
          end
          else
            TEnemyRulesData.corpsehit.height := TDelphiRoutines._SHL(TEnemyRulesData.corpsehit.height, 2);
          TEnemyRulesData.corpsehit.flags := info.flags;
          TEnemyRulesData.corpsehit.flags_ex := info.flags_ex;
          TEnemyRulesData.corpsehit.flags2_ex := info.flags2_ex;
          // Inherit friend flag
          if actor.flags2_ex and MF2_EX_FRIEND = 0 then
            TEnemyRulesData.corpsehit.flags2_ex := TEnemyRulesData.corpsehit.flags2_ex and not MF2_EX_FRIEND
          else
            TEnemyRulesData.corpsehit.flags2_ex := TEnemyRulesData.corpsehit.flags2_ex or MF2_EX_FRIEND;
          TEnemyRulesData.corpsehit.flags3_ex := info.flags3_ex;
          TEnemyRulesData.corpsehit.flags4_ex := info.flags4_ex;
          TEnemyRulesData.corpsehit.flags5_ex := info.flags5_ex;
          TEnemyRulesData.corpsehit.flags6_ex := info.flags6_ex;
          TEnemyRulesData.corpsehit.health := info.spawnhealth;
          TEnemyRulesData.corpsehit.target := nil;
          exit;
        end;
      end;
    end;
  end;

  // Return to normal attack.
  TMonsterBaseActions.A_Chase(actor);
end;

//==============================================================================
//
// A_VileStart
//
//==============================================================================
class procedure TDoomMonsterActions.A_VileStart(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(actor, Ord(sfx_vilatk));
end;

//==============================================================================
//
// A_Fire
// Keep fire in front of player unless out of sight
//
//==============================================================================
class procedure TDoomMonsterActions.A_Fire(actor: Pmobj_t);
var
  dest: Pmobj_t;
  an: Cardinal;
begin
  dest := actor.tracer;
  if dest = nil then
    exit;

  // don't move it if the vile lost sight
  if not TSightRoutines.P_CheckSight(actor.target, dest) then
    exit;

{$IFDEF FPC}
  an := TDelphiRoutines._SHRW(dest.angle, ANGLETOFINESHIFT);
{$ELSE}
  an := dest.angle shr ANGLETOFINESHIFT;
{$ENDIF}

  TMapUtilRoutines.P_UnsetThingPosition(actor);
  actor.x := dest.x + TEngineFixedRoutines.FixedMul(24 * FRACUNIT, TEngineTableRoutines.finecosine[an]);
  actor.y := dest.y + TEngineFixedRoutines.FixedMul(24 * FRACUNIT, TEngineTableRoutines.finesine[an]);
  actor.z := dest.z;
  TMapUtilRoutines.P_SetThingPosition(actor);
end;

//==============================================================================
//
// A_StartFire
//
//==============================================================================
class procedure TDoomMonsterActions.A_StartFire(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(actor, Ord(sfx_flamst));
  A_Fire(actor);
end;

//==============================================================================
//
// A_FireCrackle
//
//==============================================================================
class procedure TDoomMonsterActions.A_FireCrackle(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(actor, Ord(sfx_flame));
  A_Fire(actor);
end;

//==============================================================================
//
// A_VileTarget
// Spawn the hellfire
//
//==============================================================================
class procedure TDoomMonsterActions.A_VileTarget(actor: Pmobj_t);
var
  fog: Pmobj_t;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);

  // JVAL: Correct the Arch-Vile fire spawned at the wrong location bug
  //       https://doomwiki.org/wiki/Arch-Vile_fire_spawned_at_the_wrong_location
  if TGameRoutines.G_PlayingEngineVersion <= VERSION203 then
    fog := TMobjBaseRoutines.P_SpawnMobj(actor.target.x, actor.target.x, actor.target.z, Ord(MT_FIRE))
  else
    fog := TMobjBaseRoutines.P_SpawnMobj(actor.target.x, actor.target.y, actor.target.z, Ord(MT_FIRE));

  actor.tracer := fog;
  fog.target := actor;
  fog.tracer := actor.target;
  A_Fire(fog);
end;

//==============================================================================
//
// A_VileAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_VileAttack(actor: Pmobj_t);
var
  fire: Pmobj_t;
  an: angle_t;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);

  if not TSightRoutines.P_CheckSight(actor, actor.target) then
    exit;

  TSoundRoutines.S_StartSound(actor, Ord(sfx_barexp));
  TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, 20);
  actor.target.momz := 1000 * FRACUNIT div actor.target.mass;

{$IFDEF FPC}
  an := TDelphiRoutines._SHRW(actor.angle, ANGLETOFINESHIFT);
{$ELSE}
  an := actor.angle shr ANGLETOFINESHIFT;
{$ENDIF}

  fire := actor.tracer;

  if fire = nil then
    exit;

  // move the fire between the vile and the player
  fire.x := actor.target.x - TEngineFixedRoutines.FixedMul(24 * FRACUNIT, TEngineTableRoutines.finecosine[an]);
  fire.y := actor.target.y - TEngineFixedRoutines.FixedMul(24 * FRACUNIT, TEngineTableRoutines.finesine[an]);
  TMapBaseRoutines.P_RadiusAttack(fire, actor, 70);
end;

//
// Mancubus attack,
// firing three missiles (bruisers)
// in three different directions?
// Doesn't look like it.
//
const
  FATSPREAD = ANG90 div 8;

//==============================================================================
//
// A_FatRaise
//
//==============================================================================
class procedure TDoomMonsterActions.A_FatRaise(actor: Pmobj_t);
begin
  TEnemyBaseRoutines.A_FaceTarget(actor);
  TSoundRoutines.S_StartSound(actor, Ord(sfx_manatk));
end;

//==============================================================================
//
// A_FatAttack1
//
//==============================================================================
class procedure TDoomMonsterActions.A_FatAttack1(actor: Pmobj_t);
var
  mo: Pmobj_t;
  an: angle_t;
begin
  TEnemyBaseRoutines.A_FaceTarget(actor);
  // Change direction  to ...
  actor.angle := actor.angle + FATSPREAD;
  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_FATSHOT));

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_FATSHOT));
  if mo = nil then // JVAL: Prevent savegame bug
    exit;

  mo.angle := mo.angle + FATSPREAD;
{$IFDEF FPC}
  an := TDelphiRoutines._SHRW(mo.angle, ANGLETOFINESHIFT);
{$ELSE}
  an := mo.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  mo.momx := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finecosine[an]);
  mo.momy := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finesine[an]);
end;

//==============================================================================
//
// A_FatAttack2
//
//==============================================================================
class procedure TDoomMonsterActions.A_FatAttack2(actor: Pmobj_t);
var
  mo: Pmobj_t;
  an: angle_t;
begin
  TEnemyBaseRoutines.A_FaceTarget(actor);
  // Now here choose opposite deviation.
  actor.angle := actor.angle - FATSPREAD;
  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_FATSHOT));

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_FATSHOT));
  if mo = nil then  // JVAL: Prevent savegame bug
    exit;

  mo.angle := mo.angle - FATSPREAD * 2;
{$IFDEF FPC}
  an := TDelphiRoutines._SHRW(mo.angle, ANGLETOFINESHIFT);
{$ELSE}
  an := mo.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  mo.momx := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finecosine[an]);
  mo.momy := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finesine[an]);
end;

//==============================================================================
//
// A_FatAttack3
//
//==============================================================================
class procedure TDoomMonsterActions.A_FatAttack3(actor: Pmobj_t);
var
  mo: Pmobj_t;
  an: angle_t;
begin
  TEnemyBaseRoutines.A_FaceTarget(actor);

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_FATSHOT));
  if mo = nil then  // JVAL: Prevent savegame bug
    exit;

  mo.angle := mo.angle - FATSPREAD div 2;
{$IFDEF FPC}
  an := TDelphiRoutines._SHRW(mo.angle, ANGLETOFINESHIFT);
{$ELSE}
  an := mo.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  mo.momx := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finecosine[an]);
  mo.momy := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finesine[an]);

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_FATSHOT));
  if mo = nil then
    exit;

  mo.angle := mo.angle + FATSPREAD div 2;
{$IFDEF FPC}
  an := TDelphiRoutines._SHRW(mo.angle, ANGLETOFINESHIFT);
{$ELSE}
  an := mo.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  mo.momx := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finecosine[an]);
  mo.momy := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finesine[an]);
end;

//
// SkullAttack
// Fly at the player like a missile.
//
const
  SKULLSPEED = 20 * FRACUNIT;

//==============================================================================
//
// A_SkullAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_SkullAttack(actor: Pmobj_t);
var
  dest: Pmobj_t;
  an: angle_t;
  dist: integer;
begin
  if actor.target = nil then
    exit;

  dest := actor.target;
  actor.flags := actor.flags or MF_SKULLFLY;

  TMobjSoundRoutines.A_AttackSound(actor, actor);
  TEnemyBaseRoutines.A_FaceTarget(actor);
{$IFDEF FPC}
  an := TDelphiRoutines._SHRW(actor.angle, ANGLETOFINESHIFT);
{$ELSE}
  an := actor.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  actor.momx := TEngineFixedRoutines.FixedMul(SKULLSPEED, TEngineTableRoutines.finecosine[an]);
  actor.momy := TEngineFixedRoutines.FixedMul(SKULLSPEED, TEngineTableRoutines.finesine[an]);
  dist := TMapUtilRoutines.P_AproxDistance(dest.x - actor.x, dest.y - actor.y);
  dist := dist div SKULLSPEED;

  if dist < 1 then
    dist := 1;
  actor.momz := (dest.z + TDelphiRoutines._SHR1(dest.height) - actor.z) div dist;
end;

//==============================================================================
//
// A_PainShootSkull
// Spawn a lost soul and launch it at the target
//
//==============================================================================
class procedure TMonsterLocalActions.A_PainShootSkull(actor: Pmobj_t; angle: angle_t);
var
  x: fixed_t;
  y: fixed_t;
  z: fixed_t;

  newmobj: Pmobj_t;
  an: angle_t;
  prestep: integer;
  count: integer;
  currentthinker: Pthinker_t;
begin
  // count total number of skull currently on the level
  count := 0;

  currentthinker := TTickState.ThinkerCap.next;
  while currentthinker <> @TTickState.ThinkerCap do
  begin
    if (@currentthinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker) and
       (Pmobj_t(currentthinker)._type = Ord(MT_SKULL)) then
      inc(count);
    currentthinker := currentthinker.next;
  end;

  // if there are allready 20 skulls on the level,
  // don't spit another one
  if count > 20 then
    exit;

  // okay, there's playe for another one
{$IFDEF FPC}
  an := TDelphiRoutines._SHRW(angle, ANGLETOFINESHIFT);
{$ELSE}
  an := angle shr ANGLETOFINESHIFT;
{$ENDIF}

  prestep := 4 * FRACUNIT +
             3 * (actor.info.radius + TInfoRoutines.mobjinfo[Ord(MT_SKULL)].radius) div 2;

  x := actor.x + TEngineFixedRoutines.FixedMul(prestep, TEngineTableRoutines.finecosine[an]);
  y := actor.y + TEngineFixedRoutines.FixedMul(prestep, TEngineTableRoutines.finesine[an]);
  z := actor.z + 8 * FRACUNIT;

  newmobj := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_SKULL));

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
// A_PainAttack
// Spawn a lost soul and launch it at the target
//
//==============================================================================
class procedure TDoomMonsterActions.A_PainAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  TMonsterLocalActions.A_PainShootSkull(actor, actor.angle);
end;

//==============================================================================
//
// A_PainDie
//
//==============================================================================
class procedure TDoomMonsterActions.A_PainDie(actor: Pmobj_t);
begin
  A_Fall(actor);
  TMonsterLocalActions.A_PainShootSkull(actor, actor.angle + ANG90);
  TMonsterLocalActions.A_PainShootSkull(actor, actor.angle + ANG180);
  TMonsterLocalActions.A_PainShootSkull(actor, actor.angle + ANG270);
end;

//==============================================================================
//
// A_Scream
//
//==============================================================================
class procedure TMonsterBaseActions.A_Scream(actor: Pmobj_t);
var
  sound: integer;
begin
  case actor.info.deathsound of
    0: exit;
    Ord(sfx_podth1),
    Ord(sfx_podth2),
    Ord(sfx_podth3):
      sound := Ord(sfx_podth1) + TEngineRandomRoutines.P_Random mod 3;

    Ord(sfx_bgdth1),
    Ord(sfx_bgdth2):
      sound := Ord(sfx_bgdth1) + TEngineRandomRoutines.P_Random mod 2;
  else
    sound := actor.info.deathsound;
  end;

  // Check for bosses.
  if (actor._type = Ord(MT_SPIDER)) or
     (actor._type = Ord(MT_CYBORG)) or
     (actor.flags_ex and MF_EX_BOSS <> 0) or
     (actor.flags2_ex and MF2_EX_FULLVOLDEATH <> 0) then
    // full volume
    TSoundRoutines.S_StartSound(nil, sound)
  else
    TSoundRoutines.S_StartSound(actor, sound);
end;

//==============================================================================
//
// A_XScream
//
//==============================================================================
class procedure TDoomMonsterActions.A_XScream(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(actor, Ord(sfx_slop));
end;

//==============================================================================
//
// A_Pain
//
//==============================================================================
class procedure TDoomMonsterActions.A_Pain(actor: Pmobj_t);
begin
  TMobjSoundRoutines.A_PainSound1(actor);
end;

//==============================================================================
//
// A_Explode
//
//==============================================================================
class procedure TDoomMonsterActions.A_Explode(thingy: Pmobj_t);
begin
  if TGameRoutines.G_PlayingEngineVersion >= VERSION205 then
  begin
    if thingy.flags_ex and MF_EX_CUSTOMEXPLODE <> 0 then
      TMapBaseRoutines.P_RadiusAttackEx(thingy, thingy.target, thingy.info.explosiondamage, thingy.info.explosionradius)
    else if thingy.state.params <> nil then
      TMapBaseRoutines.P_RadiusAttackEx(thingy, thingy.target, thingy.state.params.IntVal[0], thingy.state.params.IntVal[1])
    else
      TMapBaseRoutines.P_RadiusAttack(thingy, thingy.target, 128);
    if thingy.z <= thingy.floorz then
      TMobjBaseRoutines.P_HitFloor(thingy);
  end
  else
  begin
    if thingy.flags_ex and MF_EX_CUSTOMEXPLODE <> 0 then
      TMapBaseRoutines.P_RadiusAttackEx(thingy, thingy.target, thingy.info.explosiondamage, thingy.info.explosionradius)
    else if thingy.state.params <> nil then
      TMapBaseRoutines.P_RadiusAttackEx(thingy, thingy.target, thingy.state.params.IntVal[0], thingy.state.params.IntVal[1])
    else
    begin
      TMapBaseRoutines.P_RadiusAttack(thingy, thingy.target, 128);
      TMobjBaseRoutines.P_HitFloor(thingy);
    end;
  end;
end;

//==============================================================================
//
// A_BossDeath
// Possibly trigger special effects
// if on first boss level
//
//==============================================================================
class procedure TDoomMonsterActions.A_BossDeath(mo: Pmobj_t);
var
  th: Pthinker_t;
  mo2: Pmobj_t;
  junk: line_t;
  i: integer;
begin
  // numbossactions == 0 means to use the defaults.
  // numbossactions == -1 means to do nothing.
  // positive values mean to check the list of boss actions and run all that apply.
  if (TGameSession.GameMapInfo <> nil) and (TGameSession.GameMapInfo.numbossactions <> 0) then
  begin
    if TGameSession.GameMapInfo.numbossactions < 0 then
      exit;

    // make sure there is a player alive for victory
    i := 0;
    while i < MAXPLAYERS do
    begin
      if TGameSession.PlayerInGame[i] and (TGameSession.Players[i].health > 0) then
        break;
      Inc(i);
    end;

    if i = MAXPLAYERS then
      exit; // no one left alive, so do not end game

    i := 0;
    while i < TGameSession.GameMapInfo.numbossactions do
    begin
      if TGameSession.GameMapInfo.bossactions[i].typ = mo._type then
        break;
      Inc(i);
    end;

    if i >= TGameSession.GameMapInfo.numbossactions then
      exit; // no matches found

    // scan the remaining thinkers to see
    // if all bosses are dead
    th := TTickState.ThinkerCap.next;
    while th <> @TTickState.ThinkerCap do
    begin
      if @th._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      begin
        mo2 := Pmobj_t(th);
        if (mo2 <> mo) and (mo2._type = mo._type) and (mo2.health > 0) then
        begin
          // other boss not dead
          exit;
        end;
      end;
      th := th.next;
    end;

    for i := 0 to TGameSession.GameMapInfo.numbossactions - 1 do
      if TGameSession.GameMapInfo.bossactions[i].typ = mo._type then
      begin
        junk := TSetupBaseRoutines.lines[0];
        junk.special := TGameSession.GameMapInfo.bossactions[i].special;
        junk.tag := TGameSession.GameMapInfo.bossactions[i].tag;
        // use special semantics for line activation to block problem types.
        if not TSwitchRoutines.P_UseSpecialLine(mo, @junk, 0, true) then
          TSpecRoutines.P_CrossSpecialLinePtr(@junk, 0, mo, true);
      end;

    exit;
  end;

  if TGameStatState.gamemode = commercial then
  begin
    if TGameSession.GameMap <> 7 then
      exit;

    if mo.flags4_ex and MF4_EX_MAP07BOSS = 0 then
      exit;
  end
  else
  begin
    case TGameSession.GameEpisode of
      1:
        begin
          if TGameSession.GameMap <> 8 then
            exit;
          if mo.flags4_ex and MF4_EX_E1M8BOSS = 0 then
            exit;
        end;
      2:
        begin
          if TGameSession.GameMap <> 8 then
            exit;
          if mo.flags4_ex and MF4_EX_E2M8BOSS = 0 then
            exit;
        end;
      3:
        begin
          if TGameSession.GameMap <> 8 then
            exit;
          if mo.flags4_ex and MF4_EX_E3M8BOSS = 0 then
            exit;
        end;
      4:
        begin
          case TGameSession.GameMap of
            6: if mo.flags4_ex and MF4_EX_E4M6BOSS = 0 then
                 exit;
            8: if mo.flags4_ex and MF4_EX_E4M8BOSS = 0 then
                 exit;
          else  // JVAL 21/9/2007 Fixed bug that ended E4M2 after cyberdeamon death
            begin
              if not TGameSession.majorbossdeathendsdoom1level then
                exit;
            end;
          end;
        end;
    else
      begin
        if TGameSession.GameMap <> 8 then
          exit;
      end;
    end;
  end;

  // make sure there is a player alive for victory
  i := 0;
  while i < MAXPLAYERS do
  begin
    if TGameSession.PlayerInGame[i] and (TGameSession.Players[i].health > 0) then
      break;
    inc(i);
  end;

  if i = MAXPLAYERS then
    exit;  // no one left alive, so do not end game

  // scan the remaining thinkers to see
  // if all bosses are dead
  th := TTickState.ThinkerCap.next;
  while th <> @TTickState.ThinkerCap do
  begin
    if @th._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo2 := Pmobj_t(th);
      if (mo2 <> mo) and (mo2._type = mo._type) and (mo2.health > 0) then
      begin
        // other boss not dead
        exit;
      end;
    end;
    th := th.next;
  end;

  // victory!
  if TGameStatState.gamemode = commercial then
  begin
    if TGameSession.GameMap = 7 then
    begin
      if mo.flags4_ex and MF4_EX_MAP07BOSS1 <> 0 then
      begin
        junk.tag := 666;
        TFloorRoutines.EV_DoFloor(@junk, lowerFloorToLowest);
        exit;
      end;
      if mo.flags4_ex and MF4_EX_MAP07BOSS2 <> 0 then
      begin
        junk.tag := 667;
        TFloorRoutines.EV_DoFloor(@junk, raiseToTexture);
        exit;
      end;
    end;
  end
  else
  begin
    case TGameSession.GameEpisode of
      1:
        begin
          junk.tag := 666;
          TFloorRoutines.EV_DoFloor(@junk, lowerFloorToLowest);
          exit;
        end;
      4:
        begin
          if TGameSession.GameMap = 6 then
          begin
            junk.tag := 666;
            TDoorRoutines.EV_DoDoor(@junk, blazeOpen);
            exit;
          end
          else if TGameSession.GameMap = 8 then
          begin
            junk.tag := 666;
            TFloorRoutines.EV_DoFloor(@junk, lowerFloorToLowest);
            exit;
          end;
        end;
    end;
  end;
  TGameRoutines.G_ExitLevel;
end;

//==============================================================================
//
// A_Hoof
//
//==============================================================================
class procedure TDoomMonsterActions.A_Hoof(mo: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(mo, Ord(sfx_hoof));
  TMonsterBaseActions.A_Chase(mo);
end;

//==============================================================================
//
// A_Metal
//
//==============================================================================
class procedure TDoomMonsterActions.A_Metal(mo: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(mo, Ord(sfx_metal));
  TMonsterBaseActions.A_Chase(mo);
end;

//==============================================================================
//
// A_BabyMetal
//
//==============================================================================
class procedure TDoomMonsterActions.A_BabyMetal(mo: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(mo, Ord(sfx_bspwlk));
  TMonsterBaseActions.A_Chase(mo);
end;

//==============================================================================
//
// A_OpenShotgun2
//
//==============================================================================
class procedure TDoomMonsterActions.A_OpenShotgun2(player: Pplayer_t; psp: Pplayer_t);
begin
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_dbopn));
end;

//==============================================================================
//
// A_LoadShotgun2
//
//==============================================================================
class procedure TDoomMonsterActions.A_LoadShotgun2(player: Pplayer_t; psp: Ppspdef_t);
begin
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_dbload));
end;

//==============================================================================
//
// A_CloseShotgun2
//
//==============================================================================
class procedure TDoomMonsterActions.A_CloseShotgun2(player: Pplayer_t; psp: Ppspdef_t);
begin
  TSoundRoutines.S_StartSound(player.mo, Ord(sfx_dbcls));
  TPspriteRoutines.A_ReFire(player, psp);
end;

//==============================================================================
//
// A_BrainAwakeVanilla
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainAwakeVanilla(mo: Pmobj_t);
var
  thinker: Pthinker_t;
  m: Pmobj_t;
begin
  // find all the target spots
  TEnemyRulesData.numbraintargets := 0;
  TEnemyRulesData.braintargeton := 0;

  thinker := TTickState.ThinkerCap.next;
  while Pointer(thinker) <> Pointer(@TTickState.ThinkerCap) do
  begin
    if @thinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then // is a mobj
    begin
      m := Pmobj_t(thinker);
      if m._type = Ord(MT_BOSSTARGET) then
      begin
        if TEnemyRulesData.numbraintargets >= MAXBRAINTARGETS then
          I_Error('A_BrainAwakeVanilla(): numbraintargets = %d >= MAXBRAINTARGETS', [TEnemyRulesData.numbraintargets]);
        TEnemyRulesData.braintargets[TEnemyRulesData.numbraintargets] := m;
        inc(TEnemyRulesData.numbraintargets);
      end;
    end;
    thinker := thinker.next;
  end;

  TSoundRoutines.S_StartSound(nil, Ord(sfx_bossit));
end;

const
  S_BRAINTARGETON = 'user_braintargeton';
  S_NUMBRAINSTARGETS = 'user_numbrainstargets';
  S_BRAINTARGETS = 'user_braintargets';

//==============================================================================
//
// A_BrainAwake
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainAwake(mo: Pmobj_t);
var
  thinker: Pthinker_t;
  m: Pmobj_t;
  fnumbraintargets: integer;
begin
  if TGameRoutines.G_NeedsCompatibilityMode then
  begin
    A_BrainAwakeVanilla(mo);
    Exit;
  end;

  // find all the target spots
  fnumbraintargets := 0;
  TScriptGlobalImports.mapvars.IntVal[S_BRAINTARGETON] := 0;

  thinker := TTickState.ThinkerCap.next;
  while Pointer(thinker) <> Pointer(@TTickState.ThinkerCap) do
  begin
    if @thinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then // is a mobj
    begin
      m := Pmobj_t(thinker);
      if m._type = Ord(MT_BOSSTARGET) then
      begin
        TScriptGlobalImports.mapvars.IntValArray[S_BRAINTARGETS, fnumbraintargets] := m.key;
        inc(fnumbraintargets);
      end;
    end;
    thinker := thinker.next;
  end;

  TScriptGlobalImports.mapvars.IntVal[S_NUMBRAINSTARGETS] := fnumbraintargets;

  TSoundRoutines.S_StartSound(nil, Ord(sfx_bossit));
end;

//==============================================================================
//
// A_BrainPain
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainPain(mo: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_bospn));
end;

//==============================================================================
//
// A_BrainScream
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainScream(mo: Pmobj_t);
var
  x: integer;
  y: integer;
  z: integer;
  th: Pmobj_t;
begin
  x := mo.x - 196 * FRACUNIT;
  while x < mo.x + 320 * FRACUNIT do
  begin
    y := mo.y - 320 * FRACUNIT;
    z := 128 + TEngineRandomRoutines.P_Random * 2 * FRACUNIT;
    th := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_ROCKET));
    th.momz := TEngineRandomRoutines.P_Random * 512;

    TMobjBaseRoutines.P_SetMobjState(th, S_BRAINEXPLODE1);

    th.tics := th.tics - (TEngineRandomRoutines.P_Random and 7);
    if th.tics < 1 then
      th.tics := 1;
    x := x + FRACUNIT * 8;
  end;

  TSoundRoutines.S_StartSound(nil, Ord(sfx_bosdth));
end;

//==============================================================================
//
// A_BrainExplode
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainExplode(mo: Pmobj_t);
var
  x: integer;
  y: integer;
  z: integer;
  th: Pmobj_t;
begin
  x := mo.x + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 2048;
  y := mo.y;
  z := 128 + TEngineRandomRoutines.P_Random * 2 * FRACUNIT;
  th := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_ROCKET));
  th.momz := TEngineRandomRoutines.P_Random * 512;

  TMobjBaseRoutines.P_SetMobjState(th, S_BRAINEXPLODE1);

  th.tics := th.tics - (TEngineRandomRoutines.P_Random and 7);
  if th.tics < 1 then
    th.tics := 1;
end;

//==============================================================================
//
// A_BrainDie
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainDie(mo: Pmobj_t);
begin
  TGameRoutines.G_ExitLevel;
end;

//==============================================================================
//
// A_BrainSpitVanilla
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainSpitVanilla(mo: Pmobj_t);
var
  targ: Pmobj_t;
  newmobj: Pmobj_t;
begin
  TEnemyRulesData.easy := TEnemyRulesData.easy xor 1;
  if (TGameSession.GameSkill <= sk_easy) and (TEnemyRulesData.easy = 0) then
    exit;

  if TEnemyRulesData.numbraintargets = 0 then // JVAL
  begin
    A_BrainAwakeVanilla(mo);
    exit;
  end;

  // shoot a cube at current target
  targ := TEnemyRulesData.braintargets[TEnemyRulesData.braintargeton];
  TEnemyRulesData.braintargeton := (TEnemyRulesData.braintargeton + 1) mod TEnemyRulesData.numbraintargets;

  // spawn brain missile
  newmobj := TMobjBaseRoutines.P_SpawnMissile(mo, targ, Ord(MT_SPAWNSHOT));
  if newmobj = nil then
    exit;

  newmobj.target := targ;
  newmobj.reactiontime := ((targ.y - mo.y) div newmobj.momy) div newmobj.state.tics;

  TSoundRoutines.S_StartSound(nil, Ord(sfx_bospit));
end;

//==============================================================================
//
// A_BrainSpit
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainSpit(mo: Pmobj_t);
const
  S_EASY = 'user_braineasy';
var
  targ: Pmobj_t;
  newmobj: Pmobj_t;
  fbraineasy: integer;
  fbraintargeton: integer;
  fnumbraintargets: integer;
begin
  if TGameRoutines.G_NeedsCompatibilityMode then
  begin
    A_BrainSpitVanilla(mo);
    Exit;
  end;

  fbraineasy := TScriptGlobalImports.mapvars.IntVal[S_EASY];
  fbraineasy := fbraineasy xor 1;
  TScriptGlobalImports.mapvars.IntVal[S_EASY] := fbraineasy;
  if (TGameSession.GameSkill <= sk_easy) and (fbraineasy = 0) then
    exit;

  fnumbraintargets := TScriptGlobalImports.mapvars.IntVal[S_NUMBRAINSTARGETS];

  if fnumbraintargets = 0 then // JVAL
  begin
    A_BrainAwake(mo);
    exit;
  end;

  // shoot a cube at current target
  fbraintargeton := TScriptGlobalImports.mapvars.IntVal[S_BRAINTARGETON];
  fbraintargeton := TDelphiRoutines.GetIntegerInRange(fbraintargeton, 0, fnumbraintargets - 1);
  targ := TMobjBaseRoutines.P_FindMobjFromKey(TScriptGlobalImports.mapvars.IntValArray[S_BRAINTARGETS, fbraintargeton]);
  if targ = nil then
  begin
    A_BrainAwake(mo);
    exit;
  end;

  fbraintargeton := (fbraintargeton + 1) mod fnumbraintargets;
  TScriptGlobalImports.mapvars.IntVal[S_BRAINTARGETON] := fbraintargeton;

  // spawn brain missile
  newmobj := TMobjBaseRoutines.P_SpawnMissile(mo, targ, Ord(MT_SPAWNSHOT));
  if newmobj = nil then
    exit;

  // killough 7/18/98: brain friendliness is transferred
  if mo.flags2_ex and MF2_EX_FRIEND = 0 then
    newmobj.flags2_ex := newmobj.flags2_ex and not MF2_EX_FRIEND
  else
    newmobj.flags2_ex := newmobj.flags2_ex or MF2_EX_FRIEND;

  newmobj.target := targ;
  newmobj.reactiontime := ((targ.y - mo.y) div newmobj.momy) div newmobj.state.tics;

  TSoundRoutines.S_StartSound(nil, Ord(sfx_bospit));
end;

//==============================================================================
//
// A_SpawnFly
//
//==============================================================================
class procedure TDoomMonsterActions.A_SpawnFly(mo: Pmobj_t);
var
  newmobj: Pmobj_t;
  fog: Pmobj_t;
  targ: Pmobj_t;
  r: integer;
  _type: mobjtype_t;
begin
  mo.reactiontime := mo.reactiontime - 1;
  if mo.reactiontime > 0 then
    exit; // still flying

  targ := mo.target;

  if targ = nil then  // JVAL
  begin
    TMobjBaseRoutines.P_RemoveMobj(mo);
    exit;
  end;

  // First spawn teleport fog.
  fog := TMobjBaseRoutines.P_SpawnMobj(targ.x, targ.y, targ.z, Ord(MT_SPAWNFIRE));
  TSoundRoutines.S_StartSound(fog, Ord(sfx_telept));

  // Randomly select monster to spawn.
  r := TEngineRandomRoutines.P_Random;

  // Probability distribution (kind of :),
  // decreasing likelihood.
  if r < 50 then
    _type := MT_TROOP
  else if r < 90 then
    _type := MT_SERGEANT
  else if r < 120 then
    _type := MT_SHADOWS
  else if r < 130 then
    _type := MT_PAIN
  else if r < 160 then
    _type := MT_HEAD
  else if r < 162 then
    _type := MT_VILE
  else if r < 172 then
    _type := MT_UNDEAD
  else if r < 192 then
    _type := MT_BABY
  else if r < 222 then
    _type := MT_FATSO
  else if r < 246 then
    _type := MT_KNIGHT
  else
    _type := MT_BRUISER;

  newmobj := TMobjBaseRoutines.P_SpawnMobj(targ.x, targ.y, targ.z, Ord(_type));
  if newmobj = nil then
    exit;

  // killough 7/18/98: brain friendliness is transferred
  if mo.flags2_ex and MF2_EX_FRIEND = 0 then
    newmobj.flags2_ex := newmobj.flags2_ex and not MF2_EX_FRIEND
  else
    newmobj.flags2_ex := newmobj.flags2_ex or MF2_EX_FRIEND;

  if TEnemyBaseRoutines.P_LookForTargets(newmobj, true) then
    TMobjBaseRoutines.P_SetMobjState(newmobj, statenum_t(newmobj.info.seestate));

  // telefrag anything in this spot
  TMapBaseRoutines.P_TeleportMove(newmobj, newmobj.x, newmobj.y);

  // remove self (i.e., cube).
  TMobjBaseRoutines.P_RemoveMobj(mo);
end;

//==============================================================================
// A_SpawnSound
//
// travelling cube sound
//
//==============================================================================
class procedure TDoomMonsterActions.A_SpawnSound(mo: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(mo, Ord(sfx_boscub));
  A_SpawnFly(mo);
end;

//==============================================================================
//
// A_PlayerScream
//
//==============================================================================
class procedure TDoomMonsterActions.A_PlayerScream(mo: Pmobj_t);
var
  sound: integer;
begin
  if (TGameStatState.gamemode = commercial) and (mo.health < -50) then
  begin
    // IF THE PLAYER DIES
    // LESS THAN -50% WITHOUT GIBBING
    sound := Ord(sfx_pdiehi);
  end
  else
  begin
    // Default death sound.
    sound := Ord(sfx_pldeth);
  end;

  TSoundRoutines.S_StartSound(mo, sound);
end;

//----------------------------------------------------------------------------
//
// PROC P_Massacre
//
// Kills all monsters.
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TDoomMonsterActions.P_Massacre;
var
  mo: Pmobj_t;
  think: Pthinker_t;
begin
  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(think);
      if ((mo._type = Ord(MT_SKULL)) or (mo.flags and MF_COUNTKILL <> 0)) and (mo.health > 0) then
      begin
        mo.flags_ex := mo.flags_ex and not MF_EX_INVULNERABLE;
        mo.flags := mo.flags or MF_SHOOTABLE;
        TInteractionRoutines.P_DamageMobj(mo, nil, nil, 10000);
      end;
    end;
    think := think.next;
  end;
end;

//==============================================================================
//
// A_TurretChase
//
//==============================================================================
class procedure TDoomMonsterActions.A_TurretChase(actor: Pmobj_t);
var
  delta: integer;
  nomissile: boolean;
begin
  if actor.reactiontime <> 0 then
    actor.reactiontime := actor.reactiontime - 1;

  // modify target threshold
  if actor.threshold <> 0 then
  begin
    if (actor.target = nil) or (actor.target.health <= 0) then
      actor.threshold := 0
    else
      actor.threshold := actor.threshold - 1;
  end;

  // turn towards movement direction if not there yet
  if actor.movedir < 8 then
  begin
    actor.angle := actor.angle and $E0000000;
    delta := actor.angle - TDelphiRoutines._SHLW(actor.movedir, 29);

    if delta > 0 then
      actor.angle := actor.angle - ANG90 div 2
    else if delta < 0 then
      actor.angle := actor.angle + ANG90 div 2;
  end;

  if TFriendRoutines.P_BothFriends(actor, actor.target) then
  begin
    if TEnemyBaseRoutines.P_LookForTargets(actor, actor.flags_ex and MF_EX_LOOKALLAROUND <> 0) then
      exit; // got a new target
    if actor.state <> @TInfoRoutines.states[actor.info.spawnstate] then
      TMobjBaseRoutines.P_SetMobjStateNF(actor, statenum_t(actor.info.spawnstate));
    exit;
  end;

  if (actor.target = nil) or
     (actor.target.flags and MF_SHOOTABLE = 0) then
  begin
    // look for a new target
    if TEnemyBaseRoutines.P_LookForTargets(actor, true) then
      exit; // got a new target

    if actor.state <> @TInfoRoutines.states[actor.info.spawnstate] then
      TMobjBaseRoutines.P_SetMobjStateNF(actor, statenum_t(actor.info.spawnstate));
    exit;
  end;

  // do not attack twice in a row
  if actor.flags and MF_JUSTATTACKED <> 0 then
  begin
    actor.flags := actor.flags and not MF_JUSTATTACKED;
    exit;
  end;

  // check for melee attack
  if (actor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TMobjSoundRoutines.A_MeleeSound(actor, actor);
    if actor.state <> @TInfoRoutines.states[actor.info.meleestate] then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.meleestate));
    exit;
  end;

  nomissile := false;
  // check for missile attack
  if actor.info.missilestate <> 0 then
  begin
    if (TGameSession.GameSkill < sk_nightmare) and not TGameSession.FastParm and (actor.movecount <> 0) then
      nomissile := true
    else if not TMonsterLocalActions.P_CheckMissileRange(actor) then
      nomissile := true;
    if not nomissile then
    begin
      if actor.state <> @TInfoRoutines.states[actor.info.missilestate] then
        TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.missilestate));
      actor.flags := actor.flags or MF_JUSTATTACKED;
      exit;
    end;
  end;

  // possibly choose another target
  if TGameSession.NetGame and
    (actor.threshold = 0) and
    not TSightRoutines.P_CheckSight(actor, actor.target) then
  begin
    if TEnemyBaseRoutines.P_LookForTargets(actor, true) then
      exit;  // got a new target
  end;

  // make active sound
  if (actor.info.activesound <> 0) and (TEngineRandomRoutines.P_Random < 3) then
    TMobjSoundRoutines.A_ActiveSound(actor, actor);
end;

//==============================================================================
//
// TEnemyGameRules.Move
//
//==============================================================================
class function TEnemyGameRules.Move(actor: Pmobj_t): boolean;
begin
  result := false; // not used: P_Move of p_enemy does the move
end;

//==============================================================================
//
// TEnemyGameRules.BlurAim
//
//==============================================================================
class procedure TEnemyGameRules.BlurAim(actor: Pmobj_t);
begin
  if actor.target.flags and MF_SHADOW <> 0 then
    if actor.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
      actor.angle := actor.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 21);
end;

//==============================================================================
//
// TEnemyGameRules.UseSpecialLines
//
//==============================================================================
class function TEnemyGameRules.UseSpecialLines(actor: Pmobj_t): boolean;
begin
  result := TEnemyMoveSpecials.UseHitLines(actor);
end;

//==============================================================================
//
// TEnemyGameRules.ClearFloating
//
//==============================================================================
class procedure TEnemyGameRules.ClearFloating(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_INFLOAT;
end;

//==============================================================================
//
// TEnemyGameRules.NoTarget
//
//==============================================================================
class procedure TEnemyGameRules.NoTarget(actor: Pmobj_t);
begin
  I_Error('P_NewChaseDir(): called with no target');
end;

//==============================================================================
//
// TEnemyGameRules.CanBackAway
//
//==============================================================================
class function TEnemyGameRules.CanBackAway(actor: Pmobj_t): boolean;
begin
  result := (actor._type <> Ord(MT_SKULL)) or (TInfoCommonRoutines.Info_GetInheritance(actor.info) <> Ord(MT_SKULL));
end;

//==============================================================================
//
// TEnemyGameRules.FleesMeleeWeapon
//
//==============================================================================
class function TEnemyGameRules.FleesMeleeWeapon(player: Pplayer_t): boolean;
begin
  result := TItemsState.weaponinfo[Ord(player.readyweapon)].mbf21bits and WPF_FLEEMELEE <> 0;
end;

end.

