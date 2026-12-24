{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Doom for the enemies (p_enemy)            }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.EnemyRules;

{$I Doom32.inc}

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
    class function UseSpecialLines(AActor: Pmobj_t): boolean; static;
    /// <summary>The aim of a monster that turns to its target is blurred by an invisible target (A_FaceTarget)</summary>
    class procedure BlurAim(AActor: Pmobj_t); static;
    /// <summary>The move of the monster (only when OwnsMove)</summary>
    class function Move(AActor: Pmobj_t): boolean; static;
    /// <summary>What P_Move does when the monster did not float and moved (Strife: the feet clip with the terrain)</summary>
    class procedure ClearFloating(AActor: Pmobj_t); static;
    /// <summary>P_NewChaseDir was called with no target (Strife: back to the spawn state, the others stop with an error)</summary>
    class procedure NoTarget(AActor: Pmobj_t); static;
    /// <summary>The monster with a missile attack may back away from the melee attacker (Doom: not the skull and its heirs)</summary>
    class function CanBackAway(AActor: Pmobj_t): boolean; static;
    /// <summary>The weapon in the hand of the player makes the monsters flee from the melee (WPF_FLEEMELEE)</summary>
    class function FleesMeleeWeapon(APlayer: Pplayer_t): boolean; static;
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
    class procedure A_Fall(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KeenDie
    //
    //==============================================================================
    /// <summary>
    ///   Death action of a Commander Keen: applies A_Fall, then opens the tagged doors (tag 666) once no other Keen of
    ///   the same type is still alive.
    /// </summary>
    class procedure A_KeenDie(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_Look
    //
    //==============================================================================
    /// <summary>
    ///   Idle monster action: wakes up when the sector sound target or a player in sight is found, plays the see sound
    ///   and switches to the chase state; also handles the dog follow-player handler.
    /// </summary>
    class procedure A_Look(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PosAttack
    //
    //==============================================================================
    /// <summary>
    ///   Former human (zombieman) attack: faces the target and fires a single hitscan pistol bullet with random spread
    ///   and 1d5 times 3 damage.
    /// </summary>
    class procedure A_PosAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SPosAttack
    //
    //==============================================================================
    /// <summary>
    ///   Shotgun guy attack: plays the shotgun sound, faces the target and fires three hitscan pellets with random
    ///   spread.
    /// </summary>
    class procedure A_SPosAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CPosAttack
    //
    //==============================================================================
    /// <summary>
    ///   Chaingunner attack: plays the shotgun sound, faces the target and fires one hitscan bullet with random spread
    ///   per call.
    /// </summary>
    class procedure A_CPosAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CPosRefire
    //
    //==============================================================================
    /// <summary>
    ///   Chaingunner refire check: keeps firing with a random chance, otherwise returns to the see state when the
    ///   target is gone, dead or out of sight.
    /// </summary>
    class procedure A_CPosRefire(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpidRefire
    //
    //==============================================================================
    /// <summary>
    ///   Spider mastermind refire check: keeps firing with a low random exit chance, otherwise returns to the see state
    ///   when the target is gone, dead or out of sight.
    /// </summary>
    class procedure A_SpidRefire(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BspiAttack
    //
    //==============================================================================
    /// <summary>Arachnotron attack: faces the target and launches an MT_ARACHPLAZ plasma missile.</summary>
    class procedure A_BspiAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TroopAttack
    //
    //==============================================================================
    /// <summary>
    ///   Imp attack: claws the target for 1d8 times 3 damage in melee range, otherwise throws an MT_TROOPSHOT fireball.
    /// </summary>
    class procedure A_TroopAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SargAttack
    //
    //==============================================================================
    /// <summary>Demon (pinky) bite: in melee range damages the target for 1d10 times 4.</summary>
    class procedure A_SargAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HeadAttack
    //
    //==============================================================================
    /// <summary>
    ///   Cacodemon attack: bites for 1d6 times 10 in melee range, otherwise fires an MT_HEADSHOT lightning ball.
    /// </summary>
    class procedure A_HeadAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CyberAttack
    //
    //==============================================================================
    /// <summary>Cyberdemon attack: faces the target and launches an MT_ROCKET.</summary>
    class procedure A_CyberAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BruisAttack
    //
    //==============================================================================
    /// <summary>
    ///   Baron of Hell and Hell Knight attack: claws for 1d8 times 10 in melee range, otherwise throws an
    ///   MT_BRUISERSHOT fireball.
    /// </summary>
    class procedure A_BruisAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkelMissile
    //
    //==============================================================================
    /// <summary>
    ///   Revenant missile attack: launches a homing MT_TRACER from slightly above the monster and sets the missile
    ///   target to track the victim.
    /// </summary>
    class procedure A_SkelMissile(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Tracer
    //
    //==============================================================================
    /// <summary>
    ///   Homing logic of the revenant missile: every few tics spawns a puff and smoke, then steers the missile toward
    ///   its target and adjusts its vertical speed.
    /// </summary>
    class procedure A_Tracer(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkelWhoosh
    //
    //==============================================================================
    /// <summary>Revenant wind-up before the punch: faces the target and plays the swing sound.</summary>
    class procedure A_SkelWhoosh(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkelFist
    //
    //==============================================================================
    /// <summary>Revenant punch: in melee range damages the target for 1d10 times 6 and plays the punch sound.</summary>
    class procedure A_SkelFist(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_VileChase
    //
    //==============================================================================
    /// <summary>
    ///   Arch-vile chase action: scans the blockmap near the next step for a corpse that can be revived, resurrects it
    ///   with its raise state and full health, otherwise continues with the normal chase.
    /// </summary>
    class procedure A_VileChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_VileStart
    //
    //==============================================================================
    /// <summary>Arch-vile attack start: plays the attack sound.</summary>
    class procedure A_VileStart(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Fire
    //
    //==============================================================================
    /// <summary>
    ///   Keeps the arch-vile fire object glued to the position of its tracer target, moved in front of the target along
    ///   its angle, if the vile still sees the target.
    /// </summary>
    class procedure A_Fire(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StartFire
    //
    //==============================================================================
    /// <summary>Arch-vile fire spawn: plays the flame start sound and positions the fire with A_Fire.</summary>
    class procedure A_StartFire(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireCrackle
    //
    //==============================================================================
    /// <summary>Arch-vile fire flicker: plays the crackle sound and repositions the fire with A_Fire.</summary>
    class procedure A_FireCrackle(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_VileTarget
    //
    //==============================================================================
    /// <summary>
    ///   Arch-vile aiming: spawns the fire object at the target position and binds it as the tracer of the vile and of
    ///   the fire.
    /// </summary>
    class procedure A_VileTarget(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_VileAttack
    //
    //==============================================================================
    /// <summary>
    ///   Arch-vile blast: if the target is still visible damages it for 20 and applies the upward thrust, then
    ///   radius-damages around the fire object.
    /// </summary>
    class procedure A_VileAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FatRaise
    //
    //==============================================================================
    /// <summary>Mancubus wind-up before firing: faces the target and plays the attack sound.</summary>
    class procedure A_FatRaise(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FatAttack1
    //
    //==============================================================================
    /// <summary>
    ///   Mancubus first volley: fires two MT_FATSHOT fireballs, the actor turned a fixed spread to one side and the
    ///   second fireball diverging further.
    /// </summary>
    class procedure A_FatAttack1(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FatAttack2
    //
    //==============================================================================
    /// <summary>Mancubus second volley: same as the first but with the spread mirrored to the opposite side.</summary>
    class procedure A_FatAttack2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FatAttack3
    //
    //==============================================================================
    /// <summary>
    ///   Mancubus third volley: fires two MT_FATSHOT fireballs spread in both directions around the aim direction.
    /// </summary>
    class procedure A_FatAttack3(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkullAttack
    //
    //==============================================================================
    /// <summary>
    ///   Lost soul charge: sets MF_SKULLFLY, plays the attack sound and launches the skull at its target at speed 20
    ///   along the aim direction.
    /// </summary>
    class procedure A_SkullAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PainAttack
    //
    //==============================================================================
    /// <summary>Pain elemental attack: faces the target and shoots a lost soul along the actor angle.</summary>
    class procedure A_PainAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PainDie
    //
    //==============================================================================
    /// <summary>
    ///   Pain elemental death: applies A_Fall and releases three lost souls at 90, 180 and 270 degrees from the actor
    ///   angle.
    /// </summary>
    class procedure A_PainDie(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_XScream
    //
    //==============================================================================
    /// <summary>Gib scream: plays the slop sound used when a monster or player is gibbed.</summary>
    class procedure A_XScream(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Pain
    //
    //==============================================================================
    /// <summary>Pain action: plays the pain sound of the actor info.</summary>
    class procedure A_Pain(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Explode
    //
    //==============================================================================
    /// <summary>
    ///   Explosion action (barrels, rockets): radius damage around the thing, using the custom explosion damage and
    ///   radius when the thing defines them, otherwise the default 128.
    /// </summary>
    class procedure A_Explode(AThingy: Pmobj_t); static;

    //==============================================================================
    //
    // A_BossDeath
    //
    //==============================================================================
    /// <summary>
    ///   Boss death trigger: when every boss of the map is dead, runs the map boss actions (UMAPINFO) or the vanilla
    ///   per-episode special (floor lowering, door opening, level exit).
    /// </summary>
    class procedure A_BossDeath(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_Hoof
    //
    //==============================================================================
    /// <summary>Cyberdemon step: plays the hoof sound and continues with A_Chase.</summary>
    class procedure A_Hoof(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_Metal
    //
    //==============================================================================
    /// <summary>
    ///   Mechanical step of the spider mastermind and cyberdemon: plays the metal sound and continues with A_Chase.
    /// </summary>
    class procedure A_Metal(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BabyMetal
    //
    //==============================================================================
    /// <summary>Arachnotron step: plays the baby spider walk sound and continues with A_Chase.</summary>
    class procedure A_BabyMetal(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_OpenShotgun2
    //
    //==============================================================================
    /// <summary>Super shotgun reload, first phase: plays the barrel-open sound for the player.</summary>
    class procedure A_OpenShotgun2(APlayer: Pplayer_t; APsp: Pplayer_t); static;

    //==============================================================================
    //
    // A_LoadShotgun2
    //
    //==============================================================================
    /// <summary>Super shotgun reload, second phase: plays the shell-load sound for the player.</summary>
    class procedure A_LoadShotgun2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_CloseShotgun2
    //
    //==============================================================================
    /// <summary>Super shotgun reload, last phase: plays the barrel-close sound and then runs A_ReFire.</summary>
    class procedure A_CloseShotgun2(APlayer: Pplayer_t; APsp: Ppspdef_t); static;

    //==============================================================================
    //
    // A_BrainAwakeVanilla
    //
    //==============================================================================
    /// <summary>
    ///   Vanilla version of the Icon of Sin awakening: scans all thinkers and collects the MT_BOSSTARGET things as
    ///   spawn targets.
    /// </summary>
    class procedure A_BrainAwakeVanilla(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainAwake
    //
    //==============================================================================
    /// <summary>
    ///   Icon of Sin awakening: in compatibility mode uses the vanilla routine, otherwise collects the boss targets of
    ///   the map and plays the awake sound.
    /// </summary>
    class procedure A_BrainAwake(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainPain
    //
    //==============================================================================
    /// <summary>Icon of Sin pain: plays the boss pain sound at full volume.</summary>
    class procedure A_BrainPain(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainScream
    //
    //==============================================================================
    /// <summary>
    ///   Icon of Sin death scream: spawns rows of rockets exploding along the boss body and plays the explosion sound.
    /// </summary>
    class procedure A_BrainScream(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainExplode
    //
    //==============================================================================
    /// <summary>Icon of Sin death explosion: spawns one exploding rocket at a random position over the boss.</summary>
    class procedure A_BrainExplode(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainDie
    //
    //==============================================================================
    /// <summary>Icon of Sin death: exits the level.</summary>
    class procedure A_BrainDie(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainSpitVanilla
    //
    //==============================================================================
    /// <summary>
    ///   Vanilla Icon of Sin cube spit: alternates targets, spawns an MT_SPAWNSHOT toward the next boss target and sets
    ///   its reaction time from the distance.
    /// </summary>
    class procedure A_BrainSpitVanilla(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_BrainSpit
    //
    //==============================================================================
    /// <summary>
    ///   Icon of Sin cube spit: in compatibility mode uses the vanilla routine, otherwise spits towards the next boss
    ///   target honouring the easy-skill rule and the map variables.
    /// </summary>
    class procedure A_BrainSpit(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnFly
    //
    //==============================================================================
    /// <summary>
    ///   Spawn cube flight: counts down the reaction time, then spawns a fire and a random monster at the target and
    ///   removes the cube.
    /// </summary>
    class procedure A_SpawnFly(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSound
    //
    //==============================================================================
    /// <summary>Spawn cube sound: plays the cube sound and continues with A_SpawnFly.</summary>
    class procedure A_SpawnSound(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerScream
    //
    //==============================================================================
    /// <summary>
    ///   Player death scream: picks the hard-death sound when health is very low in commercial games, otherwise the
    ///   normal one.
    /// </summary>
    class procedure A_PlayerScream(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // P_DoChase
    //
    //==============================================================================
    /// <summary>
    ///   Shared body of A_Chase and A_FastChase: counts down reaction time, turns toward the move direction, handles
    ///   melee and missile attacks and moves, with the faster variant for fast monsters.
    /// </summary>
    class procedure P_DoChase(AActor: Pmobj_t; const AFast: boolean); static;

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
    class procedure A_TurretChase(AActor: Pmobj_t); static;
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
    class procedure A_Chase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Scream
    //
    //==============================================================================
    /// <summary>
    ///   Death scream: plays the death sound of the actor, randomised among the variants for zombies and imps, at full
    ///   volume for bosses.
    /// </summary>
    class procedure A_Scream(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the actor target is within melee range (scaled by factor), alive, visible and reachable without
    ///   a height step that blocks the attack.
    /// </summary>
    class function P_CheckMeleeRange(AActor: Pmobj_t; const AFactor: Integer = 1): boolean; static;

    //==============================================================================
    //
    // P_LookForPlayers
    //
    //==============================================================================
    /// <summary>
    ///   Looks for a visible player to target, starting from the last looked-at one; with allaround false only players
    ///   in front are considered; falls back to monsters when the player died and the continue option is on.
    /// </summary>
    class function P_LookForPlayers(AActor: Pmobj_t; AAllaround: boolean): boolean; static;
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
class procedure TDoomMonsterActions.A_Fall(AActor: Pmobj_t);
begin
  // actor is on ground, it can be walked over
  AActor.flags := AActor.flags and not MF_SOLID;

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
class function TMonsterBaseActions.P_CheckMeleeRange(AActor: Pmobj_t; const AFactor: Integer = 1): boolean;
var
  LMo: Pmobj_t;
  LDist: fixed_t;
  LMrange: integer;
begin
  LMo := AActor.target;
  if not Assigned(LMo) then
  begin
    result := false;
    exit;
  end;

  // Friendly monsters do not attack each other
  if TFriendRoutines.P_BothFriends(LMo, AActor) then
  begin
    result := false;
    exit;
  end;

  LDist := TMapUtilRoutines.P_AproxDistance(LMo.x - AActor.x, LMo.y - AActor.y);

  LMrange := TEnemyBaseRoutines.P_MeleeRange(AActor) * AFactor;

  if LDist >= LMrange - 20 * FRACUNIT + LMo.info.radius then
  begin
    result := false;
    exit;
  end;

  // JVAL: 20210207 - Added MF3_EX_MELEECHECKZ
  if AActor.flags3_ex and MF3_EX_MELEECHECKZ <> 0 then
  begin
    if LMo.z > AActor.z + AActor.height then
    begin // Target is higher than the attacker
      result := false;
      exit;
    end;

    if AActor.z > LMo.z + LMo.height then
    begin // Attacker is higher
      result := false;
      exit;
    end;
  end;

  result := TSightRoutines.P_CheckSight(AActor, AActor.target);
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMonsterLocalActions = class sealed
  public
    class function P_CheckMissileRange(AActor: Pmobj_t): boolean; static;
    class function P_DogFollowPlayerHandler(AActor: Pmobj_t): boolean; static;
    class procedure P_DoChaseVanilla(AActor: Pmobj_t); static;
    class function PIT_VileCheck(AThing: Pmobj_t): boolean; static;
    class procedure A_PainShootSkull(AActor: Pmobj_t; AAngle: angle_t); static;
  end;

//==============================================================================
//
// P_CheckMissileRange
//
//==============================================================================
class function TMonsterLocalActions.P_CheckMissileRange(AActor: Pmobj_t): boolean;
var
  LDist: fixed_t;
begin
  if not TSightRoutines.P_CheckSight(AActor, AActor.target) then
  begin
    result := false;
    exit;
  end;

  if AActor.flags and MF_JUSTHIT <> 0 then
  begin
    // The target just hit the enemy,
    // so fight back!
    AActor.flags := AActor.flags and not MF_JUSTHIT;
    result := true;
    exit;
  end;

  if AActor.reactiontime <> 0 then
  begin
    result := false; // Don't attack yet
    exit;
  end;

  // Friendly monsters do not attack each other
  if TFriendRoutines.P_BothFriends(AActor, AActor.target) then
  begin
    result := false;
    exit;
  end;

  // OPTIMIZE: get this from a global checksight
  LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - AActor.target.x, AActor.y - AActor.target.y) -
            64 * FRACUNIT;

  if AActor.info.meleestate = 0 then
    LDist := LDist - 128 * FRACUNIT;  // no melee attack, so fire more

  LDist := TEngineFixedRoutines.FixedInt(LDist);

  if AActor.flags4_ex and MF4_EX_SHORTMRANGE <> 0 then  // MT_VILE
    if LDist > 14 * 64 then
    begin
      result := false; // too far away
      exit;
    end;

  if AActor.info.meleethreshold > 0 then
    if LDist < AActor.info.meleethreshold then
    begin
      result := false; // close for fist attack
      exit;
    end;

  if AActor.flags4_ex and MF4_EX_LONGMELEERANGE <> 0 then
    if LDist < 196 then
    begin
      result := false; // close for fist attack
      exit;
    end;

  if AActor.flags4_ex and MF4_EX_RANGEHALF <> 0 then
    LDist := TDelphiRoutines._SHR1(LDist);

  if LDist > 200 then
    LDist := 200;

  if (AActor.flags4_ex and MF4_EX_HIGHERMPROB <> 0) and (LDist > 160) then
    LDist := 160;

  if AActor.flags3_ex and MF3_EX_MISSILEMORE <> 0 then
    LDist := LDist div 2;
  if AActor.flags3_ex and MF3_EX_MISSILEEVENMORE <> 0 then
    LDist := LDist div 8;

  if AActor.info.minmissilechance > 0 then
    if AActor.info.minmissilechance < LDist then
      LDist := AActor.info.minmissilechance;

  if TEngineRandomRoutines.P_Random < LDist then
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
class function TMonsterBaseActions.P_LookForPlayers(AActor: Pmobj_t; AAllaround: boolean): boolean;
var
  LC: integer;
  LStop: integer;
  LPlayer: Pplayer_t;
  LAn: angle_t;
  LDist: fixed_t;
  LInitial: boolean;
begin
  if TDoomMonsterActions.continueafterplayerdeath then
    if not TGameSession.NetGame and (TGameSession.Players[0].health <= 0) then
    begin
      result := TFriendRoutines.P_LookForMonsters(AActor);
      exit;
    end;

  LC := 0;
  LStop := (AActor.lastlook - 1) and 3;

  LInitial := true;
  while true do
  begin
    if LInitial then
      LInitial := false
    else
      AActor.lastlook := (AActor.lastlook + 1) and 3;

    if not TGameSession.PlayerInGame[AActor.lastlook] then
      continue;

    if (LC = 2) or (AActor.lastlook = LStop) then
    begin
      // done looking
      result := false;
      exit;
    end;
    inc(LC);

    LPlayer := @TGameSession.Players[AActor.lastlook];

    if LPlayer.health <= 0 then
      continue;   // dead

    if AActor.info.maxtargetrange > 0 then
      if TMapUtilRoutines.P_AproxDistance(AActor.x - LPlayer.mo.x, AActor.y - LPlayer.mo.y) > AActor.info.maxtargetrange * FRACUNIT then
        continue; // JVAL: 20210211 - Out of range

    if not TSightRoutines.P_CheckSight(AActor, LPlayer.mo) then
      continue;   // out of sight

    if not AAllaround then
    begin
      LAn := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, LPlayer.mo.x, LPlayer.mo.y) - AActor.angle;

      if (LAn > ANG90) and (LAn < ANG270) then
      begin
        LDist := TMapUtilRoutines.P_AproxDistance(LPlayer.mo.x - AActor.x, LPlayer.mo.y - AActor.y);
        // if real close, react anyway
        if LDist > MELEERANGE then
          continue; // behind back
      end;
    end;

    AActor.target := LPlayer.mo;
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
class procedure TDoomMonsterActions.A_KeenDie(AMo: Pmobj_t);
var
  LTh: Pthinker_t;
  LMo2: Pmobj_t;
  LJunk: line_t;
begin
  A_Fall(AMo);

  // scan the remaining thinkers
  // to see if all Keens are dead

  LTh := TTickState.ThinkerCap.next;
  while LTh <> @TTickState.ThinkerCap do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo2 := Pmobj_t(LTh);
      if (LMo2 <> AMo) and (LMo2._type = AMo._type) and (LMo2.health > 0) then
        exit; // other Keen not dead
    end;
    LTh := LTh.next;
  end;

  LJunk.tag := 666;
  TDoorRoutines.EV_DoDoor(@LJunk, open);
end;

//==============================================================================
// P_DogFollowPlayerHandler
//
// ACTION ROUTINES
//
//==============================================================================
class function TMonsterLocalActions.P_DogFollowPlayerHandler(AActor: Pmobj_t): boolean;
begin
  // JVAL: 20200512 - Drones follow player 's trace
  if AActor.info.doomednum = 888 then
    if TTickState.LevelTime > AActor.playerfollowtime then
      if AActor.flags2_ex and MF2_EX_FRIEND <> 0 then
      begin
        if TPlayerTraceRoutines.P_FollowPlayer(AActor, TCommonSearchActions.P_NearestPlayer(AActor)) then
        begin
          result := true;
          exit;
        end;
        if TEngineRandomRoutines.P_Random < 24 then
        begin
          AActor.target := nil;
          TCommonMovementActions.A_Wander(AActor);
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
class procedure TDoomMonsterActions.A_Look(AActor: Pmobj_t);
var
  LTarg: Pmobj_t;
  LSeeyou: boolean;
  LSound: integer;
begin
  if TMonsterLocalActions.P_DogFollowPlayerHandler(AActor) then
    exit;

  AActor.threshold := 0; // any shot will wake up
  LTarg := Psubsector_t(AActor.subsector).sector.soundtarget;
  LSeeyou := false;
  if (Assigned(LTarg)) and (LTarg.flags and MF_SHOOTABLE <> 0) then
  begin
    AActor.target := LTarg;

    if AActor.flags and MF_AMBUSH <> 0 then
    begin
      if TSightRoutines.P_CheckSight(AActor, LTarg) then
        LSeeyou := true;
    end
    else
      LSeeyou := true;
  end;

  if not LSeeyou then
  begin
    if not TEnemyBaseRoutines.P_LookForTargets(AActor, AActor.flags_ex and MF_EX_LOOKALLAROUND <> 0) then
      exit;
  end;

  // go into chase state
  if AActor.info.seesound <> 0 then
  begin
    case sfxenum_t(AActor.info.seesound) of
      sfx_posit1,
      sfx_posit2,
      sfx_posit3:
        LSound := Ord(sfx_posit1) + TEngineRandomRoutines.P_Random mod 3;

      sfx_bgsit1,
      sfx_bgsit2:
        LSound := Ord(sfx_bgsit1) + TEngineRandomRoutines.P_Random mod 2;
    else
      LSound := AActor.info.seesound;
    end;

    if AActor.flags_ex and MF_EX_RANDOMSEESOUND <> 0 then
    begin
      if (AActor._type = Ord(MT_SPIDER)) or (AActor._type = Ord(MT_CYBORG)) or (AActor.flags_ex and MF_EX_BOSS <> 0) then
        // full volume
        TCommonSoundActions.P_RandomSound(nil, LSound)
      else
        TCommonSoundActions.P_RandomSound(AActor, LSound)
    end
    else
    begin
      if (AActor._type = Ord(MT_SPIDER)) or (AActor._type = Ord(MT_CYBORG)) or (AActor.flags_ex and MF_EX_BOSS <> 0) then
        // full volume
        TSoundRoutines.S_StartSound(nil, LSound)
      else
        TSoundRoutines.S_StartSound(AActor, LSound);
    end;
  end;

  TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
end;

//==============================================================================
// P_DoChase
//
// A_Chase
// Actor has a melee attack,
// so it tries to close as fast as possible
//
//==============================================================================
class procedure TDoomMonsterActions.P_DoChase(AActor: Pmobj_t; const AFast: boolean);
var
  LDelta: integer;
  LNomissile: boolean;
  LDist: fixed_t;
  LAng: angle_t;
begin
  if AActor.reactiontime <> 0 then
    AActor.reactiontime := AActor.reactiontime - 1;

  if TMonsterLocalActions.P_DogFollowPlayerHandler(AActor) then
    exit;

  // modify target threshold
  if AActor.threshold <> 0 then
  begin
    if (AActor.target = nil) or (AActor.target.health <= 0) then // stile-ok: S14 with Assigned() the compiler emits more code
      AActor.threshold := 0
    else
      AActor.threshold := AActor.threshold - 1;
  end;

  // turn towards movement direction if not there yet
  // killough 9/7/98: keep facing towards target if strafing or backing out
  if AActor.strafecount > 0 then
    TEnemyBaseRoutines.A_FaceTarget(AActor)
  else if AActor.movedir < 8 then
  begin
    AActor.angle := AActor.angle and $E0000000;
    LDelta := AActor.angle - TDelphiRoutines._SHLW(AActor.movedir, 29);

    if LDelta > 0 then
      AActor.angle := AActor.angle - ANG90 div 2
    else if LDelta < 0 then
      AActor.angle := AActor.angle + ANG90 div 2;
  end;

  if (AActor.target = nil) or // stile-ok: S14 with Assigned() the compiler emits more code
     (AActor.target.flags and MF_SHOOTABLE = 0) then
  begin
    // look for a new target
    if TEnemyBaseRoutines.P_LookForTargets(AActor, true) then
      exit; // got a new target

    if AActor.state <> @TInfoRoutines.states[AActor.info.spawnstate] then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.spawnstate));
    exit;
  end;

  // do not attack twice in a row
  if AActor.flags and MF_JUSTATTACKED <> 0 then
  begin
    AActor.flags := AActor.flags and not MF_JUSTATTACKED;
    if (TGameSession.GameSkill <> sk_nightmare) and not TGameSession.FastParm then
      TEnemyBaseRoutines.P_NewChaseDir(AActor);
    exit;
  end;

  // check for melee attack
  if (AActor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TMobjSoundRoutines.A_AttackSound(AActor, AActor);
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.meleestate));
    exit;
  end;

  // check for missile attack
  if AActor.info.missilestate <> 0 then
  begin
    LNomissile := false;
    if (TGameSession.GameSkill < sk_nightmare) and not TGameSession.FastParm and (AActor.movecount <> 0) then
      LNomissile := true
    else if not TMonsterLocalActions.P_CheckMissileRange(AActor) then
      LNomissile := true;
    if not LNomissile then
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.missilestate));
      AActor.flags := AActor.flags or MF_JUSTATTACKED;
      exit;
    end;
  end;

  // possibly choose another target
  if TGameSession.NetGame and
    (AActor.threshold = 0) and
    not TSightRoutines.P_CheckSight(AActor, AActor.target) then
  begin
    if TEnemyBaseRoutines.P_LookForTargets(AActor, true) then
      exit;  // got a new target
  end;

  // chase towards player
  AActor.movecount := AActor.movecount - 1;
  if (AActor.movecount < 0) or not TEnemyBaseRoutines.P_Move(AActor) then
    TEnemyBaseRoutines.P_NewChaseDir(AActor);

  if AFast then
  begin
    if AActor.fastchasetics > 0 then
      dec(AActor.fastchasetics)
    else
    begin
      AActor.fastchasetics := 0;
      AActor.momx := 0;
      AActor.momy := 0;
      LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - AActor.target.x, AActor.y - AActor.target.y);
      if LDist < 64 * 10 * FRACUNIT then
        if TEngineRandomRoutines.P_Random < 100 then
        begin
          LAng := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, AActor.target.x, AActor.target.y);
          if TEngineRandomRoutines.P_Random < 128 then
            LAng := LAng + ANG90
          else
            LAng := LAng - ANG90;
          LAng := LAng shr ANGLETOFINESHIFT;
          AActor.momx := 2 * AActor.info.speed * TEngineTableRoutines.finecosine[LAng];
          AActor.momy := 2 * AActor.info.speed * TEngineTableRoutines.finesine[LAng];
          AActor.fastchasetics := 3;
        end;
    end;
  end;

  if AActor.strafecount > 0 then
    Dec(AActor.strafecount);

  // make active sound
  if (AActor.info.activesound <> 0) and (TEngineRandomRoutines.P_Random < 3) then
    TMobjSoundRoutines.A_ActiveSound(AActor, AActor);
end;

//==============================================================================
//
// P_DoChaseVanilla
//
//==============================================================================
class procedure TMonsterLocalActions.P_DoChaseVanilla(AActor: Pmobj_t);
var
  LDelta: integer;
  LNomissile: boolean;
begin
  if AActor.reactiontime <> 0 then
    AActor.reactiontime := AActor.reactiontime - 1;

  // modify target threshold
  if AActor.threshold <> 0 then
  begin
    if (AActor.target = nil) or (AActor.target.health <= 0) then // stile-ok: S14 with Assigned() the compiler emits more code
      AActor.threshold := 0
    else
      AActor.threshold := AActor.threshold - 1;
  end;

  // turn towards movement direction if not there yet
  if AActor.movedir < 8 then
  begin
    AActor.angle := AActor.angle and $E0000000;
    LDelta := AActor.angle - TDelphiRoutines._SHLW(AActor.movedir, 29);

    if LDelta > 0 then
      AActor.angle := AActor.angle - ANG90 div 2
    else if LDelta < 0 then
      AActor.angle := AActor.angle + ANG90 div 2;
  end;

  if (AActor.target = nil) or (AActor.target.flags and MF_SHOOTABLE = 0) then // stile-ok: S14 with Assigned() the compiler emits more code
  begin
    // look for a new target
    if TMonsterBaseActions.P_LookForPlayers(AActor, True) then
      exit; // got a new target

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.spawnstate));
    exit;
  end;

  // do not attack twice in a row
  if AActor.flags and MF_JUSTATTACKED <> 0 then
  begin
    AActor.flags := AActor.flags and not MF_JUSTATTACKED;
    if (TGameSession.GameSkill <> sk_nightmare) and not TGameSession.FastParm then
      TEnemyBaseRoutines.P_NewChaseDir(AActor);
    exit;
  end;

  // check for melee attack
  if (AActor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    if AActor.info.attacksound <> 0 then
      TSoundRoutines.S_StartSound(AActor, AActor.info.attacksound);

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.meleestate));
    exit;
  end;

  // check for missile attack
  if AActor.info.missilestate <> 0 then
  begin
    if (TGameRoutines.G_PlayingEngineVersion <= VERSION110) or (TGameRoutines.G_PlayingEngineVersion > VERSION205) then
    begin
      if not ((TGameSession.GameSkill < sk_nightmare) and not TGameSession.FastParm and (AActor.movecount <> 0)) then
        if P_CheckMissileRange(AActor) then
        begin
          TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.missilestate));
          AActor.flags := AActor.flags or MF_JUSTATTACKED;
          exit;
        end;
    end
    else
    begin
      LNomissile := False;
      if (TGameSession.GameSkill < sk_nightmare) and not TGameSession.FastParm and (AActor.movecount <> 0) then
        LNomissile := True
      else if not P_CheckMissileRange(AActor) then
        LNomissile := True;
      if not LNomissile then
      begin
        TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.missilestate));
        AActor.flags := AActor.flags or MF_JUSTATTACKED;
        exit;
      end;
    end;
  end;

  // possibly choose another target
  if TGameSession.NetGame and (AActor.threshold = 0) and not TSightRoutines.P_CheckSight(AActor, AActor.target) then
  begin
    if TMonsterBaseActions.P_LookForPlayers(AActor, True) then
      exit;  // got a new target
  end;

  // chase towards player
  AActor.movecount := AActor.movecount - 1;
  if (AActor.movecount < 0) or not TEnemyBaseRoutines.P_Move(AActor) then
    TEnemyBaseRoutines.P_NewChaseDir(AActor);

  // make active sound
  if (AActor.info.activesound <> 0) and (TEngineRandomRoutines.P_Random < 3) then
    TSoundRoutines.S_StartSound(AActor, AActor.info.activesound);
end;

//==============================================================================
//
// A_Chase
//
//==============================================================================
class procedure TMonsterBaseActions.A_Chase(AActor: Pmobj_t);
begin
  if TGameRoutines.G_PlayingEngineVersion <= VERSION110 then // JVAL: 20210103 - Vanilla demo
    TMonsterLocalActions.P_DoChaseVanilla(AActor)
  else
    TDoomMonsterActions.P_DoChase(AActor, false);
end;

//==============================================================================
//
// A_PosAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_PosAttack(AActor: Pmobj_t);
var
  LAngle: angle_t;
  LDamage: integer;
  LSlope: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  LAngle := AActor.angle;
  LSlope := TMapBaseRoutines.P_AimLineAttack(AActor, LAngle, MISSILERANGE);

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_pistol));
  LAngle := LAngle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20);
  LDamage := ((TEngineRandomRoutines.P_Random mod 5) + 1) * 3;
  TMapBaseRoutines.P_LineAttack(AActor, LAngle, MISSILERANGE, LSlope, LDamage);
end;

//==============================================================================
//
// A_SPosAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_SPosAttack(AActor: Pmobj_t);
var
  LI: integer;
  LAngle: angle_t;
  LBangle: angle_t;
  LDamage: integer;
  LSlope: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_shotgn));
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  LBangle := AActor.angle;
  LSlope := TMapBaseRoutines.P_AimLineAttack(AActor, LBangle, MISSILERANGE);

  for LI := 0 to 2 do
  begin
    LAngle := LBangle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20);
    LDamage := ((TEngineRandomRoutines.P_Random mod 5) + 1) * 3;
    TMapBaseRoutines.P_LineAttack(AActor, LAngle, MISSILERANGE, LSlope, LDamage);
  end;
end;

//==============================================================================
//
// A_CPosAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_CPosAttack(AActor: Pmobj_t);
var
  LAngle: angle_t;
  LBangle: angle_t;
  LDamage: integer;
  LSlope: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_shotgn));
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  LBangle := AActor.angle;

  LSlope := TMapBaseRoutines.P_AimLineAttack(AActor, LBangle, MISSILERANGE);

  LAngle := LBangle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20);
  LDamage := ((TEngineRandomRoutines.P_Random mod 5) + 1) * 3;
  TMapBaseRoutines.P_LineAttack(AActor, LAngle, MISSILERANGE, LSlope, LDamage);
end;

//==============================================================================
//
// A_CPosRefire
//
//==============================================================================
class procedure TDoomMonsterActions.A_CPosRefire(AActor: Pmobj_t);
begin
  // keep firing unless target got out of sight
  TEnemyBaseRoutines.A_FaceTarget(AActor);

  if TEngineRandomRoutines.P_Random < 40 then
    exit;

  if (AActor.target = nil) or (AActor.target.health <= 0) or // stile-ok: S14 with Assigned() the compiler emits more code
     not TSightRoutines.P_CheckSight(AActor, AActor.target) then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
end;

//==============================================================================
//
// A_SpidRefire
//
//==============================================================================
class procedure TDoomMonsterActions.A_SpidRefire(AActor: Pmobj_t);
begin
  // keep firing unless target got out of sight
  TEnemyBaseRoutines.A_FaceTarget(AActor);

  if TEngineRandomRoutines.P_Random < 10 then
    exit;

  if (AActor.target = nil) or (AActor.target.health <= 0) or // stile-ok: S14 with Assigned() the compiler emits more code
     not TSightRoutines.P_CheckSight(AActor, AActor.target) then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
end;

//==============================================================================
//
// A_BspiAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_BspiAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);

  // launch a missile
  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_ARACHPLAZ));
end;

//==============================================================================
//
// A_TroopAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_TroopAttack(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_claw));
    LDamage := (TEngineRandomRoutines.P_Random mod 8 + 1) * 3;
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
    exit;
  end;

  // launch a missile
  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_TROOPSHOT));
end;

//==============================================================================
//
// A_SargAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_SargAttack(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    LDamage := ((TEngineRandomRoutines.P_Random mod 10) + 1) * 4;
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
  end;
end;

//==============================================================================
//
// A_HeadAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_HeadAttack(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    LDamage := (TEngineRandomRoutines.P_Random mod 6 + 1) * 10;
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
    exit;
  end;

  // launch a missile
  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_HEADSHOT));
end;

//==============================================================================
//
// A_CyberAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_CyberAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_ROCKET));
end;

//==============================================================================
//
// A_BruisAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_BruisAttack(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_claw));
    LDamage := (TEngineRandomRoutines.P_Random mod 8 + 1) * 10;
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
    exit;
  end;

  // launch a missile
  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_BRUISERSHOT));
end;

//==============================================================================
//
// A_SkelMissile
//
//==============================================================================
class procedure TDoomMonsterActions.A_SkelMissile(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  AActor.z := AActor.z + 16 * FRACUNIT; // so missile spawns higher

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_TRACER));

  AActor.z := AActor.z - 16 * FRACUNIT; // back to normal

  if Assigned(LMo) then
  begin
    LMo.x := LMo.x + LMo.momx;
    LMo.y := LMo.y + LMo.momy;
    LMo.tracer := AActor.target;
  end;
end;

const
  TRACEANGLE = $c000000;

//==============================================================================
//
// A_Tracer
//
//==============================================================================
class procedure TDoomMonsterActions.A_Tracer(AActor: Pmobj_t);
var
  LExact: angle_t;
  LDist: fixed_t;
  LSlope: fixed_t;
  LDest: Pmobj_t;
  LTh: Pmobj_t;
begin
  if (TGameSession.GameTic - TGameSession.DemoStartTic) and 3 <> 0 then // [crispy] fix revenant internal demo bug
    exit;

  // spawn a puff of smoke behind the rocket
  TMobjBaseRoutines.P_SpawnPuff(AActor.x, AActor.y, AActor.z);

  LTh := TMobjBaseRoutines.P_SpawnMobj(AActor.x - AActor.momx,
                    AActor.y - AActor.momy,
                    AActor.z, Ord(MT_SMOKE));

  LTh.momz := FRACUNIT;
  LTh.tics := LTh.tics - TEngineRandomRoutines.P_Random and 3;
  if LTh.tics < 1 then
    LTh.tics := 1;

  // adjust direction
  LDest := AActor.tracer;

  if (LDest = nil) or (LDest.health <= 0) then // stile-ok: S14 with Assigned() the compiler emits more code
    exit;

  // change angle
  LExact := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, LDest.x, LDest.y);

  if LExact <> AActor.angle then
  begin
    if LExact - AActor.angle > ANG180 then
    begin
      AActor.angle := AActor.angle - TRACEANGLE;
      if LExact - AActor.angle < ANG180 then
        AActor.angle := LExact;
    end
    else
    begin
      AActor.angle := AActor.angle + TRACEANGLE;
      if LExact - AActor.angle > ANG180 then
        AActor.angle := LExact;
    end;
  end;

{$IFDEF FPC}
  LExact := TDelphiRoutines._SHRW(AActor.angle, ANGLETOFINESHIFT);
{$ELSE}
  LExact := AActor.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  AActor.momx := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finecosine[LExact]);
  AActor.momy := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finesine[LExact]);

  // change slope
  LDist := TMapUtilRoutines.P_AproxDistance(LDest.x - AActor.x, LDest.y - AActor.y);

  LDist := LDist div AActor.info.speed;

  if LDist < 1 then
    LDist := 1;
  LSlope := (LDest.z + 40 * FRACUNIT - AActor.z) div LDist;

  if LSlope < AActor.momz then
    AActor.momz := AActor.momz - FRACUNIT div 8
  else
    AActor.momz := AActor.momz + FRACUNIT div 8;
end;

//==============================================================================
//
// A_SkelWhoosh
//
//==============================================================================
class procedure TDoomMonsterActions.A_SkelWhoosh(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_skeswg));
end;

//==============================================================================
//
// A_SkelFist
//
//==============================================================================
class procedure TDoomMonsterActions.A_SkelFist(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    LDamage := ((TEngineRandomRoutines.P_Random mod 10) + 1) * 6;
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_skepch));
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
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
class function TMonsterLocalActions.PIT_VileCheck(AThing: Pmobj_t): boolean;
var
  LMaxdist: integer;
  LCheck: boolean;
begin
  if AThing.flags and MF_CORPSE = 0 then
  begin
    result := true; // not a monster
    exit;
  end;

  if AThing.tics <> -1 then
  begin
    result := true; // not lying still yet
    exit;
  end;

  if AThing.info.raisestate = Ord(S_NULL) then
  begin
    result := true; // monster doesn't have a raise state
    exit;
  end;

  LMaxdist := AThing.info.radius + TInfoRoutines.mobjinfo[Ord(MT_VILE)].radius;

  if (abs(AThing.x - TEnemyRulesData.viletryx) > LMaxdist) or
     (abs(AThing.y - TEnemyRulesData.viletryy) > LMaxdist) then
  begin
    result := true; // not actually touching
    exit;
  end;

  TEnemyRulesData.corpsehit := AThing;
  TEnemyRulesData.corpsehit.momx := 0;
  TEnemyRulesData.corpsehit.momy := 0;
  TEnemyRulesData.corpsehit.height := TDelphiRoutines._SHL(TEnemyRulesData.corpsehit.height, 2);
  LCheck := TMapBaseRoutines.P_CheckPosition(TEnemyRulesData.corpsehit, TEnemyRulesData.corpsehit.x, TEnemyRulesData.corpsehit.y);
  TEnemyRulesData.corpsehit.height := TDelphiRoutines._SHR2(TEnemyRulesData.corpsehit.height);

  if not LCheck then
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
class procedure TDoomMonsterActions.A_VileChase(AActor: Pmobj_t);
var
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;

  LBx: integer;
  LBy: integer;

  LInfo: Pmobjinfo_t;
  LTemp: Pmobj_t;
begin
  if AActor.movedir <> Ord(DI_NODIR) then
  begin
    // check for corpses to raise
    TEnemyRulesData.viletryx := AActor.x + AActor.info.speed * xspeed[AActor.movedir];
    TEnemyRulesData.viletryy := AActor.y + AActor.info.speed * yspeed[AActor.movedir];

    if TSetupBaseRoutines.internalblockmapformat then
    begin
      LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(TEnemyRulesData.viletryx) - int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS * 2);
      LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(TEnemyRulesData.viletryx) - int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS * 2);
      LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(TEnemyRulesData.viletryy) - int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS * 2);
      LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(TEnemyRulesData.viletryy) - int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS * 2);
    end
    else
    begin
      LXl := TEngineMapBlockRoutines.MapBlockInt(TEnemyRulesData.viletryx - TSetupBaseRoutines.bmaporgx - MAXRADIUS * 2);
      LXh := TEngineMapBlockRoutines.MapBlockInt(TEnemyRulesData.viletryx - TSetupBaseRoutines.bmaporgx + MAXRADIUS * 2);
      LYl := TEngineMapBlockRoutines.MapBlockInt(TEnemyRulesData.viletryy - TSetupBaseRoutines.bmaporgy - MAXRADIUS * 2);
      LYh := TEngineMapBlockRoutines.MapBlockInt(TEnemyRulesData.viletryy - TSetupBaseRoutines.bmaporgy + MAXRADIUS * 2);
    end;

    for LBx := LXl to LXh do
    begin
      for LBy := LYl to LYh do
      begin
      // Call PIT_VileCheck to check
      // whether object is a corpse
      // that canbe raised.
        if not TMapUtilRoutines.P_BlockThingsIterator(LBx, LBy, TMonsterLocalActions.PIT_VileCheck) then
        begin
        // got one!
          LTemp := AActor.target;
          AActor.target := TEnemyRulesData.corpsehit;
          TEnemyBaseRoutines.A_FaceTarget(AActor);
          AActor.target := LTemp;

          if AActor.info.healstate <> Ord(S_NULL) then
            TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.healstate))
          else
            TMobjBaseRoutines.P_SetMobjState(AActor, S_VILE_HEAL1);

          TSoundRoutines.S_StartSound(TEnemyRulesData.corpsehit, Ord(sfx_slop));
          LInfo := TEnemyRulesData.corpsehit.info;

          TMobjBaseRoutines.P_SetMobjState(TEnemyRulesData.corpsehit, statenum_t(LInfo.raisestate));

          if TGameRoutines.G_PlayingEngineVersion >= VERSION205 then
          begin
            TEnemyRulesData.corpsehit.height := LInfo.height; // fix Ghost bug
            TEnemyRulesData.corpsehit.radius := LInfo.radius; // fix Ghost bug
          end
          else
            TEnemyRulesData.corpsehit.height := TDelphiRoutines._SHL(TEnemyRulesData.corpsehit.height, 2);
          TEnemyRulesData.corpsehit.flags := LInfo.flags;
          TEnemyRulesData.corpsehit.flags_ex := LInfo.flags_ex;
          TEnemyRulesData.corpsehit.flags2_ex := LInfo.flags2_ex;
          // Inherit friend flag
          if AActor.flags2_ex and MF2_EX_FRIEND = 0 then
            TEnemyRulesData.corpsehit.flags2_ex := TEnemyRulesData.corpsehit.flags2_ex and not MF2_EX_FRIEND
          else
            TEnemyRulesData.corpsehit.flags2_ex := TEnemyRulesData.corpsehit.flags2_ex or MF2_EX_FRIEND;
          TEnemyRulesData.corpsehit.flags3_ex := LInfo.flags3_ex;
          TEnemyRulesData.corpsehit.flags4_ex := LInfo.flags4_ex;
          TEnemyRulesData.corpsehit.flags5_ex := LInfo.flags5_ex;
          TEnemyRulesData.corpsehit.flags6_ex := LInfo.flags6_ex;
          TEnemyRulesData.corpsehit.health := LInfo.spawnhealth;
          TEnemyRulesData.corpsehit.target := nil;
          exit;
        end;
      end;
    end;
  end;

  // Return to normal attack.
  TMonsterBaseActions.A_Chase(AActor);
end;

//==============================================================================
//
// A_VileStart
//
//==============================================================================
class procedure TDoomMonsterActions.A_VileStart(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_vilatk));
end;

//==============================================================================
//
// A_Fire
// Keep fire in front of player unless out of sight
//
//==============================================================================
class procedure TDoomMonsterActions.A_Fire(AActor: Pmobj_t);
var
  LDest: Pmobj_t;
  LAn: Cardinal;
begin
  LDest := AActor.tracer;
  if not Assigned(LDest) then
    exit;

  // don't move it if the vile lost sight
  if not TSightRoutines.P_CheckSight(AActor.target, LDest) then
    exit;

{$IFDEF FPC}
  LAn := TDelphiRoutines._SHRW(LDest.angle, ANGLETOFINESHIFT);
{$ELSE}
  LAn := LDest.angle shr ANGLETOFINESHIFT;
{$ENDIF}

  TMapUtilRoutines.P_UnsetThingPosition(AActor);
  AActor.x := LDest.x + TEngineFixedRoutines.FixedMul(24 * FRACUNIT, TEngineTableRoutines.finecosine[LAn]);
  AActor.y := LDest.y + TEngineFixedRoutines.FixedMul(24 * FRACUNIT, TEngineTableRoutines.finesine[LAn]);
  AActor.z := LDest.z;
  TMapUtilRoutines.P_SetThingPosition(AActor);
end;

//==============================================================================
//
// A_StartFire
//
//==============================================================================
class procedure TDoomMonsterActions.A_StartFire(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_flamst));
  A_Fire(AActor);
end;

//==============================================================================
//
// A_FireCrackle
//
//==============================================================================
class procedure TDoomMonsterActions.A_FireCrackle(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_flame));
  A_Fire(AActor);
end;

//==============================================================================
//
// A_VileTarget
// Spawn the hellfire
//
//==============================================================================
class procedure TDoomMonsterActions.A_VileTarget(AActor: Pmobj_t);
var
  LFog: Pmobj_t;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);

  // JVAL: Correct the Arch-Vile fire spawned at the wrong location bug
  //       https://doomwiki.org/wiki/Arch-Vile_fire_spawned_at_the_wrong_location
  if TGameRoutines.G_PlayingEngineVersion <= VERSION203 then
    LFog := TMobjBaseRoutines.P_SpawnMobj(AActor.target.x, AActor.target.x, AActor.target.z, Ord(MT_FIRE))
  else
    LFog := TMobjBaseRoutines.P_SpawnMobj(AActor.target.x, AActor.target.y, AActor.target.z, Ord(MT_FIRE));

  AActor.tracer := LFog;
  LFog.target := AActor;
  LFog.tracer := AActor.target;
  A_Fire(LFog);
end;

//==============================================================================
//
// A_VileAttack
//
//==============================================================================
class procedure TDoomMonsterActions.A_VileAttack(AActor: Pmobj_t);
var
  LFire: Pmobj_t;
  LAn: angle_t;
begin
  if AActor.target = nil then // stile-ok: S14 with Assigned() the compiler allocates other registers
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);

  if not TSightRoutines.P_CheckSight(AActor, AActor.target) then
    exit;

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_barexp));
  TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, 20);
  AActor.target.momz := 1000 * FRACUNIT div AActor.target.mass;

{$IFDEF FPC}
  LAn := TDelphiRoutines._SHRW(AActor.angle, ANGLETOFINESHIFT);
{$ELSE}
  LAn := AActor.angle shr ANGLETOFINESHIFT;
{$ENDIF}

  LFire := AActor.tracer;

  if LFire = nil then // stile-ok: S14 with Assigned() the compiler allocates other registers
    exit;

  // move the fire between the vile and the player
  LFire.x := AActor.target.x - TEngineFixedRoutines.FixedMul(24 * FRACUNIT, TEngineTableRoutines.finecosine[LAn]);
  LFire.y := AActor.target.y - TEngineFixedRoutines.FixedMul(24 * FRACUNIT, TEngineTableRoutines.finesine[LAn]);
  TMapBaseRoutines.P_RadiusAttack(LFire, AActor, 70);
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
class procedure TDoomMonsterActions.A_FatRaise(AActor: Pmobj_t);
begin
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_manatk));
end;

//==============================================================================
//
// A_FatAttack1
//
//==============================================================================
class procedure TDoomMonsterActions.A_FatAttack1(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAn: angle_t;
begin
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  // Change direction  to ...
  AActor.angle := AActor.angle + FATSPREAD;
  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_FATSHOT));

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_FATSHOT));
  if not Assigned(LMo) then // JVAL: Prevent savegame bug
    exit;

  LMo.angle := LMo.angle + FATSPREAD;
{$IFDEF FPC}
  LAn := TDelphiRoutines._SHRW(LMo.angle, ANGLETOFINESHIFT);
{$ELSE}
  LAn := LMo.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  LMo.momx := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finecosine[LAn]);
  LMo.momy := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finesine[LAn]);
end;

//==============================================================================
//
// A_FatAttack2
//
//==============================================================================
class procedure TDoomMonsterActions.A_FatAttack2(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAn: angle_t;
begin
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  // Now here choose opposite deviation.
  AActor.angle := AActor.angle - FATSPREAD;
  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_FATSHOT));

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_FATSHOT));
  if not Assigned(LMo) then  // JVAL: Prevent savegame bug
    exit;

  LMo.angle := LMo.angle - FATSPREAD * 2;
{$IFDEF FPC}
  LAn := TDelphiRoutines._SHRW(LMo.angle, ANGLETOFINESHIFT);
{$ELSE}
  LAn := LMo.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  LMo.momx := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finecosine[LAn]);
  LMo.momy := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finesine[LAn]);
end;

//==============================================================================
//
// A_FatAttack3
//
//==============================================================================
class procedure TDoomMonsterActions.A_FatAttack3(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAn: angle_t;
begin
  TEnemyBaseRoutines.A_FaceTarget(AActor);

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_FATSHOT));
  if not Assigned(LMo) then  // JVAL: Prevent savegame bug
    exit;

  LMo.angle := LMo.angle - FATSPREAD div 2;
{$IFDEF FPC}
  LAn := TDelphiRoutines._SHRW(LMo.angle, ANGLETOFINESHIFT);
{$ELSE}
  LAn := LMo.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  LMo.momx := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finecosine[LAn]);
  LMo.momy := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finesine[LAn]);

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_FATSHOT));
  if not Assigned(LMo) then
    exit;

  LMo.angle := LMo.angle + FATSPREAD div 2;
{$IFDEF FPC}
  LAn := TDelphiRoutines._SHRW(LMo.angle, ANGLETOFINESHIFT);
{$ELSE}
  LAn := LMo.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  LMo.momx := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finecosine[LAn]);
  LMo.momy := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finesine[LAn]);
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
class procedure TDoomMonsterActions.A_SkullAttack(AActor: Pmobj_t);
var
  LDest: Pmobj_t;
  LAn: angle_t;
  LDist: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  LDest := AActor.target;
  AActor.flags := AActor.flags or MF_SKULLFLY;

  TMobjSoundRoutines.A_AttackSound(AActor, AActor);
  TEnemyBaseRoutines.A_FaceTarget(AActor);
{$IFDEF FPC}
  LAn := TDelphiRoutines._SHRW(AActor.angle, ANGLETOFINESHIFT);
{$ELSE}
  LAn := AActor.angle shr ANGLETOFINESHIFT;
{$ENDIF}
  AActor.momx := TEngineFixedRoutines.FixedMul(SKULLSPEED, TEngineTableRoutines.finecosine[LAn]);
  AActor.momy := TEngineFixedRoutines.FixedMul(SKULLSPEED, TEngineTableRoutines.finesine[LAn]);
  LDist := TMapUtilRoutines.P_AproxDistance(LDest.x - AActor.x, LDest.y - AActor.y);
  LDist := LDist div SKULLSPEED;

  if LDist < 1 then
    LDist := 1;
  AActor.momz := (LDest.z + TDelphiRoutines._SHR1(LDest.height) - AActor.z) div LDist;
end;

//==============================================================================
//
// A_PainShootSkull
// Spawn a lost soul and launch it at the target
//
//==============================================================================
class procedure TMonsterLocalActions.A_PainShootSkull(AActor: Pmobj_t; AAngle: angle_t);
var
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;

  LNewmobj: Pmobj_t;
  LAn: angle_t;
  LPrestep: integer;
  LCount: integer;
  LCurrentthinker: Pthinker_t;
begin
  // count total number of skull currently on the level
  LCount := 0;

  LCurrentthinker := TTickState.ThinkerCap.next;
  while LCurrentthinker <> @TTickState.ThinkerCap do
  begin
    if (@LCurrentthinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker) and
       (Pmobj_t(LCurrentthinker)._type = Ord(MT_SKULL)) then
      inc(LCount);
    LCurrentthinker := LCurrentthinker.next;
  end;

  // if there are allready 20 skulls on the level,
  // don't spit another one
  if LCount > 20 then
    exit;

  // okay, there's playe for another one
{$IFDEF FPC}
  LAn := TDelphiRoutines._SHRW(AAngle, ANGLETOFINESHIFT);
{$ELSE}
  LAn := AAngle shr ANGLETOFINESHIFT;
{$ENDIF}

  LPrestep := 4 * FRACUNIT +
             3 * (AActor.info.radius + TInfoRoutines.mobjinfo[Ord(MT_SKULL)].radius) div 2;

  LX := AActor.x + TEngineFixedRoutines.FixedMul(LPrestep, TEngineTableRoutines.finecosine[LAn]);
  LY := AActor.y + TEngineFixedRoutines.FixedMul(LPrestep, TEngineTableRoutines.finesine[LAn]);
  LZ := AActor.z + 8 * FRACUNIT;

  LNewmobj := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_SKULL));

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
// A_PainAttack
// Spawn a lost soul and launch it at the target
//
//==============================================================================
class procedure TDoomMonsterActions.A_PainAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  TMonsterLocalActions.A_PainShootSkull(AActor, AActor.angle);
end;

//==============================================================================
//
// A_PainDie
//
//==============================================================================
class procedure TDoomMonsterActions.A_PainDie(AActor: Pmobj_t);
begin
  A_Fall(AActor);
  TMonsterLocalActions.A_PainShootSkull(AActor, AActor.angle + ANG90);
  TMonsterLocalActions.A_PainShootSkull(AActor, AActor.angle + ANG180);
  TMonsterLocalActions.A_PainShootSkull(AActor, AActor.angle + ANG270);
end;

//==============================================================================
//
// A_Scream
//
//==============================================================================
class procedure TMonsterBaseActions.A_Scream(AActor: Pmobj_t);
var
  LSound: integer;
begin
  case AActor.info.deathsound of
    0: exit;
    Ord(sfx_podth1),
    Ord(sfx_podth2),
    Ord(sfx_podth3):
      LSound := Ord(sfx_podth1) + TEngineRandomRoutines.P_Random mod 3;

    Ord(sfx_bgdth1),
    Ord(sfx_bgdth2):
      LSound := Ord(sfx_bgdth1) + TEngineRandomRoutines.P_Random mod 2;
  else
    LSound := AActor.info.deathsound;
  end;

  // Check for bosses.
  if (AActor._type = Ord(MT_SPIDER)) or
     (AActor._type = Ord(MT_CYBORG)) or
     (AActor.flags_ex and MF_EX_BOSS <> 0) or
     (AActor.flags2_ex and MF2_EX_FULLVOLDEATH <> 0) then
    // full volume
    TSoundRoutines.S_StartSound(nil, LSound)
  else
    TSoundRoutines.S_StartSound(AActor, LSound);
end;

//==============================================================================
//
// A_XScream
//
//==============================================================================
class procedure TDoomMonsterActions.A_XScream(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_slop));
end;

//==============================================================================
//
// A_Pain
//
//==============================================================================
class procedure TDoomMonsterActions.A_Pain(AActor: Pmobj_t);
begin
  TMobjSoundRoutines.A_PainSound1(AActor);
end;

//==============================================================================
//
// A_Explode
//
//==============================================================================
class procedure TDoomMonsterActions.A_Explode(AThingy: Pmobj_t);
begin
  if TGameRoutines.G_PlayingEngineVersion >= VERSION205 then
  begin
    if AThingy.flags_ex and MF_EX_CUSTOMEXPLODE <> 0 then
      TMapBaseRoutines.P_RadiusAttackEx(AThingy, AThingy.target, AThingy.info.explosiondamage, AThingy.info.explosionradius)
    else if Assigned(AThingy.state.params) then
      TMapBaseRoutines.P_RadiusAttackEx(AThingy, AThingy.target, AThingy.state.params.IntVal[0], AThingy.state.params.IntVal[1])
    else
      TMapBaseRoutines.P_RadiusAttack(AThingy, AThingy.target, 128);
    if AThingy.z <= AThingy.floorz then
      TMobjBaseRoutines.P_HitFloor(AThingy);
  end
  else
  begin
    if AThingy.flags_ex and MF_EX_CUSTOMEXPLODE <> 0 then
      TMapBaseRoutines.P_RadiusAttackEx(AThingy, AThingy.target, AThingy.info.explosiondamage, AThingy.info.explosionradius)
    else if Assigned(AThingy.state.params) then
      TMapBaseRoutines.P_RadiusAttackEx(AThingy, AThingy.target, AThingy.state.params.IntVal[0], AThingy.state.params.IntVal[1])
    else
    begin
      TMapBaseRoutines.P_RadiusAttack(AThingy, AThingy.target, 128);
      TMobjBaseRoutines.P_HitFloor(AThingy);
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
class procedure TDoomMonsterActions.A_BossDeath(AMo: Pmobj_t);
var
  LTh: Pthinker_t;
  LMo2: Pmobj_t;
  LJunk: line_t;
  LI: integer;
begin
  // numbossactions == 0 means to use the defaults.
  // numbossactions == -1 means to do nothing.
  // positive values mean to check the list of boss actions and run all that apply.
  if (Assigned(TGameSession.GameMapInfo)) and (TGameSession.GameMapInfo.numbossactions <> 0) then
  begin
    if TGameSession.GameMapInfo.numbossactions < 0 then
      exit;

    // make sure there is a player alive for victory
    LI := 0;
    while LI < MAXPLAYERS do
    begin
      if TGameSession.PlayerInGame[LI] and (TGameSession.Players[LI].health > 0) then
        break;
      Inc(LI);
    end;

    if LI = MAXPLAYERS then
      exit; // no one left alive, so do not end game

    LI := 0;
    while LI < TGameSession.GameMapInfo.numbossactions do
    begin
      if TGameSession.GameMapInfo.bossactions[LI].typ = AMo._type then
        break;
      Inc(LI);
    end;

    if LI >= TGameSession.GameMapInfo.numbossactions then
      exit; // no matches found

    // scan the remaining thinkers to see
    // if all bosses are dead
    LTh := TTickState.ThinkerCap.next;
    while LTh <> @TTickState.ThinkerCap do
    begin
      if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      begin
        LMo2 := Pmobj_t(LTh);
        if (LMo2 <> AMo) and (LMo2._type = AMo._type) and (LMo2.health > 0) then
        begin
          // other boss not dead
          exit;
        end;
      end;
      LTh := LTh.next;
    end;

    for LI := 0 to TGameSession.GameMapInfo.numbossactions - 1 do
      if TGameSession.GameMapInfo.bossactions[LI].typ = AMo._type then
      begin
        LJunk := TSetupBaseRoutines.lines[0];
        LJunk.special := TGameSession.GameMapInfo.bossactions[LI].special;
        LJunk.tag := TGameSession.GameMapInfo.bossactions[LI].tag;
        // use special semantics for line activation to block problem types.
        if not TSwitchRoutines.P_UseSpecialLine(AMo, @LJunk, 0, true) then
          TSpecRoutines.P_CrossSpecialLinePtr(@LJunk, 0, AMo, true);
      end;

    exit;
  end;

  if TGameStatState.gamemode = commercial then
  begin
    if TGameSession.GameMap <> 7 then
      exit;

    if AMo.flags4_ex and MF4_EX_MAP07BOSS = 0 then
      exit;
  end
  else
  begin
    case TGameSession.GameEpisode of
      1:
        begin
          if TGameSession.GameMap <> 8 then
            exit;
          if AMo.flags4_ex and MF4_EX_E1M8BOSS = 0 then
            exit;
        end;
      2:
        begin
          if TGameSession.GameMap <> 8 then
            exit;
          if AMo.flags4_ex and MF4_EX_E2M8BOSS = 0 then
            exit;
        end;
      3:
        begin
          if TGameSession.GameMap <> 8 then
            exit;
          if AMo.flags4_ex and MF4_EX_E3M8BOSS = 0 then
            exit;
        end;
      4:
        begin
          case TGameSession.GameMap of
            6: if AMo.flags4_ex and MF4_EX_E4M6BOSS = 0 then
                 exit;
            8: if AMo.flags4_ex and MF4_EX_E4M8BOSS = 0 then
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
  LI := 0;
  while LI < MAXPLAYERS do
  begin
    if TGameSession.PlayerInGame[LI] and (TGameSession.Players[LI].health > 0) then
      break;
    inc(LI);
  end;

  if LI = MAXPLAYERS then
    exit;  // no one left alive, so do not end game

  // scan the remaining thinkers to see
  // if all bosses are dead
  LTh := TTickState.ThinkerCap.next;
  while LTh <> @TTickState.ThinkerCap do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo2 := Pmobj_t(LTh);
      if (LMo2 <> AMo) and (LMo2._type = AMo._type) and (LMo2.health > 0) then
      begin
        // other boss not dead
        exit;
      end;
    end;
    LTh := LTh.next;
  end;

  // victory!
  if TGameStatState.gamemode = commercial then
  begin
    if TGameSession.GameMap = 7 then
    begin
      if AMo.flags4_ex and MF4_EX_MAP07BOSS1 <> 0 then
      begin
        LJunk.tag := 666;
        TFloorRoutines.EV_DoFloor(@LJunk, lowerFloorToLowest);
        exit;
      end;
      if AMo.flags4_ex and MF4_EX_MAP07BOSS2 <> 0 then
      begin
        LJunk.tag := 667;
        TFloorRoutines.EV_DoFloor(@LJunk, raiseToTexture);
        exit;
      end;
    end;
  end
  else
  begin
    case TGameSession.GameEpisode of
      1:
        begin
          LJunk.tag := 666;
          TFloorRoutines.EV_DoFloor(@LJunk, lowerFloorToLowest);
          exit;
        end;
      4:
        begin
          if TGameSession.GameMap = 6 then
          begin
            LJunk.tag := 666;
            TDoorRoutines.EV_DoDoor(@LJunk, blazeOpen);
            exit;
          end
          else if TGameSession.GameMap = 8 then
          begin
            LJunk.tag := 666;
            TFloorRoutines.EV_DoFloor(@LJunk, lowerFloorToLowest);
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
class procedure TDoomMonsterActions.A_Hoof(AMo: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AMo, Ord(sfx_hoof));
  TMonsterBaseActions.A_Chase(AMo);
end;

//==============================================================================
//
// A_Metal
//
//==============================================================================
class procedure TDoomMonsterActions.A_Metal(AMo: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AMo, Ord(sfx_metal));
  TMonsterBaseActions.A_Chase(AMo);
end;

//==============================================================================
//
// A_BabyMetal
//
//==============================================================================
class procedure TDoomMonsterActions.A_BabyMetal(AMo: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AMo, Ord(sfx_bspwlk));
  TMonsterBaseActions.A_Chase(AMo);
end;

//==============================================================================
//
// A_OpenShotgun2
//
//==============================================================================
class procedure TDoomMonsterActions.A_OpenShotgun2(APlayer: Pplayer_t; APsp: Pplayer_t);
begin
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_dbopn));
end;

//==============================================================================
//
// A_LoadShotgun2
//
//==============================================================================
class procedure TDoomMonsterActions.A_LoadShotgun2(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_dbload));
end;

//==============================================================================
//
// A_CloseShotgun2
//
//==============================================================================
class procedure TDoomMonsterActions.A_CloseShotgun2(APlayer: Pplayer_t; APsp: Ppspdef_t);
begin
  TSoundRoutines.S_StartSound(APlayer.mo, Ord(sfx_dbcls));
  TPspriteRoutines.A_ReFire(APlayer, APsp);
end;

//==============================================================================
//
// A_BrainAwakeVanilla
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainAwakeVanilla(AMo: Pmobj_t);
var
  LThinker: Pthinker_t;
  LM: Pmobj_t;
begin
  // find all the target spots
  TEnemyRulesData.numbraintargets := 0;
  TEnemyRulesData.braintargeton := 0;

  LThinker := TTickState.ThinkerCap.next;
  while Pointer(LThinker) <> Pointer(@TTickState.ThinkerCap) do
  begin
    if @LThinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then // is a mobj
    begin
      LM := Pmobj_t(LThinker);
      if LM._type = Ord(MT_BOSSTARGET) then
      begin
        if TEnemyRulesData.numbraintargets >= MAXBRAINTARGETS then
          I_Error('A_BrainAwakeVanilla(): numbraintargets = %d >= MAXBRAINTARGETS', [TEnemyRulesData.numbraintargets]);
        TEnemyRulesData.braintargets[TEnemyRulesData.numbraintargets] := LM;
        inc(TEnemyRulesData.numbraintargets);
      end;
    end;
    LThinker := LThinker.next;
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
class procedure TDoomMonsterActions.A_BrainAwake(AMo: Pmobj_t);
var
  LThinker: Pthinker_t;
  LM: Pmobj_t;
  LFnumbraintargets: integer;
begin
  if TGameRoutines.G_NeedsCompatibilityMode then
  begin
    A_BrainAwakeVanilla(AMo);
    Exit;
  end;

  // find all the target spots
  LFnumbraintargets := 0;
  TScriptGlobalImports.mapvars.IntVal[S_BRAINTARGETON] := 0;

  LThinker := TTickState.ThinkerCap.next;
  while Pointer(LThinker) <> Pointer(@TTickState.ThinkerCap) do
  begin
    if @LThinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then // is a mobj
    begin
      LM := Pmobj_t(LThinker);
      if LM._type = Ord(MT_BOSSTARGET) then
      begin
        TScriptGlobalImports.mapvars.IntValArray[S_BRAINTARGETS, LFnumbraintargets] := LM.key;
        inc(LFnumbraintargets);
      end;
    end;
    LThinker := LThinker.next;
  end;

  TScriptGlobalImports.mapvars.IntVal[S_NUMBRAINSTARGETS] := LFnumbraintargets;

  TSoundRoutines.S_StartSound(nil, Ord(sfx_bossit));
end;

//==============================================================================
//
// A_BrainPain
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainPain(AMo: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_bospn));
end;

//==============================================================================
//
// A_BrainScream
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainScream(AMo: Pmobj_t);
var
  LX: integer;
  LY: integer;
  LZ: integer;
  LTh: Pmobj_t;
begin
  LX := AMo.x - 196 * FRACUNIT;
  while LX < AMo.x + 320 * FRACUNIT do
  begin
    LY := AMo.y - 320 * FRACUNIT;
    LZ := 128 + TEngineRandomRoutines.P_Random * 2 * FRACUNIT;
    LTh := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_ROCKET));
    LTh.momz := TEngineRandomRoutines.P_Random * 512;

    TMobjBaseRoutines.P_SetMobjState(LTh, S_BRAINEXPLODE1);

    LTh.tics := LTh.tics - (TEngineRandomRoutines.P_Random and 7);
    if LTh.tics < 1 then
      LTh.tics := 1;
    LX := LX + FRACUNIT * 8;
  end;

  TSoundRoutines.S_StartSound(nil, Ord(sfx_bosdth));
end;

//==============================================================================
//
// A_BrainExplode
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainExplode(AMo: Pmobj_t);
var
  LX: integer;
  LY: integer;
  LZ: integer;
  LTh: Pmobj_t;
begin
  LX := AMo.x + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 2048;
  LY := AMo.y;
  LZ := 128 + TEngineRandomRoutines.P_Random * 2 * FRACUNIT;
  LTh := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_ROCKET));
  LTh.momz := TEngineRandomRoutines.P_Random * 512;

  TMobjBaseRoutines.P_SetMobjState(LTh, S_BRAINEXPLODE1);

  LTh.tics := LTh.tics - (TEngineRandomRoutines.P_Random and 7);
  if LTh.tics < 1 then
    LTh.tics := 1;
end;

//==============================================================================
//
// A_BrainDie
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainDie(AMo: Pmobj_t);
begin
  TGameRoutines.G_ExitLevel;
end;

//==============================================================================
//
// A_BrainSpitVanilla
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainSpitVanilla(AMo: Pmobj_t);
var
  LTarg: Pmobj_t;
  LNewmobj: Pmobj_t;
begin
  TEnemyRulesData.easy := TEnemyRulesData.easy xor 1;
  if (TGameSession.GameSkill <= sk_easy) and (TEnemyRulesData.easy = 0) then
    exit;

  if TEnemyRulesData.numbraintargets = 0 then // JVAL
  begin
    A_BrainAwakeVanilla(AMo);
    exit;
  end;

  // shoot a cube at current target
  LTarg := TEnemyRulesData.braintargets[TEnemyRulesData.braintargeton];
  TEnemyRulesData.braintargeton := (TEnemyRulesData.braintargeton + 1) mod TEnemyRulesData.numbraintargets;

  // spawn brain missile
  LNewmobj := TMobjBaseRoutines.P_SpawnMissile(AMo, LTarg, Ord(MT_SPAWNSHOT));
  if not Assigned(LNewmobj) then
    exit;

  LNewmobj.target := LTarg;
  LNewmobj.reactiontime := ((LTarg.y - AMo.y) div LNewmobj.momy) div LNewmobj.state.tics;

  TSoundRoutines.S_StartSound(nil, Ord(sfx_bospit));
end;

//==============================================================================
//
// A_BrainSpit
//
//==============================================================================
class procedure TDoomMonsterActions.A_BrainSpit(AMo: Pmobj_t);
const
  S_EASY = 'user_braineasy';
var
  LTarg: Pmobj_t;
  LNewmobj: Pmobj_t;
  LFbraineasy: integer;
  LFbraintargeton: integer;
  LFnumbraintargets: integer;
begin
  if TGameRoutines.G_NeedsCompatibilityMode then
  begin
    A_BrainSpitVanilla(AMo);
    Exit;
  end;

  LFbraineasy := TScriptGlobalImports.mapvars.IntVal[S_EASY];
  LFbraineasy := LFbraineasy xor 1;
  TScriptGlobalImports.mapvars.IntVal[S_EASY] := LFbraineasy;
  if (TGameSession.GameSkill <= sk_easy) and (LFbraineasy = 0) then
    exit;

  LFnumbraintargets := TScriptGlobalImports.mapvars.IntVal[S_NUMBRAINSTARGETS];

  if LFnumbraintargets = 0 then // JVAL
  begin
    A_BrainAwake(AMo);
    exit;
  end;

  // shoot a cube at current target
  LFbraintargeton := TScriptGlobalImports.mapvars.IntVal[S_BRAINTARGETON];
  LFbraintargeton := TDelphiRoutines.GetIntegerInRange(LFbraintargeton, 0, LFnumbraintargets - 1);
  LTarg := TMobjBaseRoutines.P_FindMobjFromKey(TScriptGlobalImports.mapvars.IntValArray[S_BRAINTARGETS, LFbraintargeton]);
  if not Assigned(LTarg) then
  begin
    A_BrainAwake(AMo);
    exit;
  end;

  LFbraintargeton := (LFbraintargeton + 1) mod LFnumbraintargets;
  TScriptGlobalImports.mapvars.IntVal[S_BRAINTARGETON] := LFbraintargeton;

  // spawn brain missile
  LNewmobj := TMobjBaseRoutines.P_SpawnMissile(AMo, LTarg, Ord(MT_SPAWNSHOT));
  if not Assigned(LNewmobj) then
    exit;

  // killough 7/18/98: brain friendliness is transferred
  if AMo.flags2_ex and MF2_EX_FRIEND = 0 then
    LNewmobj.flags2_ex := LNewmobj.flags2_ex and not MF2_EX_FRIEND
  else
    LNewmobj.flags2_ex := LNewmobj.flags2_ex or MF2_EX_FRIEND;

  LNewmobj.target := LTarg;
  LNewmobj.reactiontime := ((LTarg.y - AMo.y) div LNewmobj.momy) div LNewmobj.state.tics;

  TSoundRoutines.S_StartSound(nil, Ord(sfx_bospit));
end;

//==============================================================================
//
// A_SpawnFly
//
//==============================================================================
class procedure TDoomMonsterActions.A_SpawnFly(AMo: Pmobj_t);
var
  LNewmobj: Pmobj_t;
  LFog: Pmobj_t;
  LTarg: Pmobj_t;
  LR: integer;
  L_type: mobjtype_t;
begin
  AMo.reactiontime := AMo.reactiontime - 1;
  if AMo.reactiontime > 0 then
    exit; // still flying

  LTarg := AMo.target;

  if not Assigned(LTarg) then  // JVAL
  begin
    TMobjBaseRoutines.P_RemoveMobj(AMo);
    exit;
  end;

  // First spawn teleport fog.
  LFog := TMobjBaseRoutines.P_SpawnMobj(LTarg.x, LTarg.y, LTarg.z, Ord(MT_SPAWNFIRE));
  TSoundRoutines.S_StartSound(LFog, Ord(sfx_telept));

  // Randomly select monster to spawn.
  LR := TEngineRandomRoutines.P_Random;

  // Probability distribution (kind of :),
  // decreasing likelihood.
  if LR < 50 then
    L_type := MT_TROOP
  else if LR < 90 then
    L_type := MT_SERGEANT
  else if LR < 120 then
    L_type := MT_SHADOWS
  else if LR < 130 then
    L_type := MT_PAIN
  else if LR < 160 then
    L_type := MT_HEAD
  else if LR < 162 then
    L_type := MT_VILE
  else if LR < 172 then
    L_type := MT_UNDEAD
  else if LR < 192 then
    L_type := MT_BABY
  else if LR < 222 then
    L_type := MT_FATSO
  else if LR < 246 then
    L_type := MT_KNIGHT
  else
    L_type := MT_BRUISER;

  LNewmobj := TMobjBaseRoutines.P_SpawnMobj(LTarg.x, LTarg.y, LTarg.z, Ord(L_type));
  if not Assigned(LNewmobj) then
    exit;

  // killough 7/18/98: brain friendliness is transferred
  if AMo.flags2_ex and MF2_EX_FRIEND = 0 then
    LNewmobj.flags2_ex := LNewmobj.flags2_ex and not MF2_EX_FRIEND
  else
    LNewmobj.flags2_ex := LNewmobj.flags2_ex or MF2_EX_FRIEND;

  if TEnemyBaseRoutines.P_LookForTargets(LNewmobj, true) then
    TMobjBaseRoutines.P_SetMobjState(LNewmobj, statenum_t(LNewmobj.info.seestate));

  // telefrag anything in this spot
  TMapBaseRoutines.P_TeleportMove(LNewmobj, LNewmobj.x, LNewmobj.y);

  // remove self (i.e., cube).
  TMobjBaseRoutines.P_RemoveMobj(AMo);
end;

//==============================================================================
// A_SpawnSound
//
// travelling cube sound
//
//==============================================================================
class procedure TDoomMonsterActions.A_SpawnSound(AMo: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AMo, Ord(sfx_boscub));
  A_SpawnFly(AMo);
end;

//==============================================================================
//
// A_PlayerScream
//
//==============================================================================
class procedure TDoomMonsterActions.A_PlayerScream(AMo: Pmobj_t);
var
  LSound: integer;
begin
  if (TGameStatState.gamemode = commercial) and (AMo.health < -50) then
  begin
    // IF THE PLAYER DIES
    // LESS THAN -50% WITHOUT GIBBING
    LSound := Ord(sfx_pdiehi);
  end
  else
  begin
    // Default death sound.
    LSound := Ord(sfx_pldeth);
  end;

  TSoundRoutines.S_StartSound(AMo, LSound);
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
  LMo: Pmobj_t;
  LThink: Pthinker_t;
begin
  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if ((LMo._type = Ord(MT_SKULL)) or (LMo.flags and MF_COUNTKILL <> 0)) and (LMo.health > 0) then
      begin
        LMo.flags_ex := LMo.flags_ex and not MF_EX_INVULNERABLE;
        LMo.flags := LMo.flags or MF_SHOOTABLE;
        TInteractionRoutines.P_DamageMobj(LMo, nil, nil, 10000);
      end;
    end;
    LThink := LThink.next;
  end;
end;

//==============================================================================
//
// A_TurretChase
//
//==============================================================================
class procedure TDoomMonsterActions.A_TurretChase(AActor: Pmobj_t);
var
  LDelta: integer;
  LNomissile: boolean;
begin
  if AActor.reactiontime <> 0 then
    AActor.reactiontime := AActor.reactiontime - 1;

  // modify target threshold
  if AActor.threshold <> 0 then
  begin
    if (AActor.target = nil) or (AActor.target.health <= 0) then // stile-ok: S14 with Assigned() the compiler emits more code
      AActor.threshold := 0
    else
      AActor.threshold := AActor.threshold - 1;
  end;

  // turn towards movement direction if not there yet
  if AActor.movedir < 8 then
  begin
    AActor.angle := AActor.angle and $E0000000;
    LDelta := AActor.angle - TDelphiRoutines._SHLW(AActor.movedir, 29);

    if LDelta > 0 then
      AActor.angle := AActor.angle - ANG90 div 2
    else if LDelta < 0 then
      AActor.angle := AActor.angle + ANG90 div 2;
  end;

  if TFriendRoutines.P_BothFriends(AActor, AActor.target) then
  begin
    if TEnemyBaseRoutines.P_LookForTargets(AActor, AActor.flags_ex and MF_EX_LOOKALLAROUND <> 0) then
      exit; // got a new target
    if AActor.state <> @TInfoRoutines.states[AActor.info.spawnstate] then
      TMobjBaseRoutines.P_SetMobjStateNF(AActor, statenum_t(AActor.info.spawnstate));
    exit;
  end;

  if (AActor.target = nil) or // stile-ok: S14 with Assigned() the compiler emits more code
     (AActor.target.flags and MF_SHOOTABLE = 0) then
  begin
    // look for a new target
    if TEnemyBaseRoutines.P_LookForTargets(AActor, true) then
      exit; // got a new target

    if AActor.state <> @TInfoRoutines.states[AActor.info.spawnstate] then
      TMobjBaseRoutines.P_SetMobjStateNF(AActor, statenum_t(AActor.info.spawnstate));
    exit;
  end;

  // do not attack twice in a row
  if AActor.flags and MF_JUSTATTACKED <> 0 then
  begin
    AActor.flags := AActor.flags and not MF_JUSTATTACKED;
    exit;
  end;

  // check for melee attack
  if (AActor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TMobjSoundRoutines.A_MeleeSound(AActor, AActor);
    if AActor.state <> @TInfoRoutines.states[AActor.info.meleestate] then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.meleestate));
    exit;
  end;

  LNomissile := false;
  // check for missile attack
  if AActor.info.missilestate <> 0 then
  begin
    if (TGameSession.GameSkill < sk_nightmare) and not TGameSession.FastParm and (AActor.movecount <> 0) then
      LNomissile := true
    else if not TMonsterLocalActions.P_CheckMissileRange(AActor) then
      LNomissile := true;
    if not LNomissile then
    begin
      if AActor.state <> @TInfoRoutines.states[AActor.info.missilestate] then
        TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.missilestate));
      AActor.flags := AActor.flags or MF_JUSTATTACKED;
      exit;
    end;
  end;

  // possibly choose another target
  if TGameSession.NetGame and
    (AActor.threshold = 0) and
    not TSightRoutines.P_CheckSight(AActor, AActor.target) then
  begin
    if TEnemyBaseRoutines.P_LookForTargets(AActor, true) then
      exit;  // got a new target
  end;

  // make active sound
  if (AActor.info.activesound <> 0) and (TEngineRandomRoutines.P_Random < 3) then
    TMobjSoundRoutines.A_ActiveSound(AActor, AActor);
end;

//==============================================================================
//
// TEnemyGameRules.Move
//
//==============================================================================
class function TEnemyGameRules.Move(AActor: Pmobj_t): boolean;
begin
  result := false; // not used: P_Move of p_enemy does the move
end;

//==============================================================================
//
// TEnemyGameRules.BlurAim
//
//==============================================================================
class procedure TEnemyGameRules.BlurAim(AActor: Pmobj_t);
begin
  if AActor.target.flags and MF_SHADOW <> 0 then
    if AActor.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
      AActor.angle := AActor.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 21);
end;

//==============================================================================
//
// TEnemyGameRules.UseSpecialLines
//
//==============================================================================
class function TEnemyGameRules.UseSpecialLines(AActor: Pmobj_t): boolean;
begin
  result := TEnemyMoveSpecials.UseHitLines(AActor);
end;

//==============================================================================
//
// TEnemyGameRules.ClearFloating
//
//==============================================================================
class procedure TEnemyGameRules.ClearFloating(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_INFLOAT;
end;

//==============================================================================
//
// TEnemyGameRules.NoTarget
//
//==============================================================================
class procedure TEnemyGameRules.NoTarget(AActor: Pmobj_t);
begin
  I_Error('P_NewChaseDir(): called with no target');
end;

//==============================================================================
//
// TEnemyGameRules.CanBackAway
//
//==============================================================================
class function TEnemyGameRules.CanBackAway(AActor: Pmobj_t): boolean;
begin
  result := (AActor._type <> Ord(MT_SKULL)) or (TInfoCommonRoutines.Info_GetInheritance(AActor.info) <> Ord(MT_SKULL));
end;

//==============================================================================
//
// TEnemyGameRules.FleesMeleeWeapon
//
//==============================================================================
class function TEnemyGameRules.FleesMeleeWeapon(APlayer: Pplayer_t): boolean;
begin
  result := TItemsState.weaponinfo[Ord(APlayer.readyweapon)].mbf21bits and WPF_FLEEMELEE <> 0;
end;

end.

