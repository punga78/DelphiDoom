{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Hexen for the enemies (p_enemy)           }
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
  p_mobj_h,
  d_player,
  tables;

type
  /// <summary>
  ///   What Hexen does in the enemy code of p_enemy (issue #185, step 2f-4). The routines that
  ///   are the same in the games are in IdTech1\Base\p_enemy.pas; the actions of the monsters stay here
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TEnemyGameRules = class sealed
  public
    const
      /// <summary>P_Move is a method of the rules (Hexen: the blasted monsters and the way the specials are tried)</summary>
      OwnsMove = True;
      /// <summary>The message of the error of P_Move for a movedir that is not a direction</summary>
      WeirdMoveDirMessage = 'P_Move(): Weird actor.movedir = %d';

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
  THexenMonsterActions = class sealed
  public
    //==============================================================================
    //
    // P_Massacre
    //
    //==============================================================================
    /// <summary>
    ///   Kills every living monster of the level (cheat and Death Wyvern effects): strips invulnerability, makes it
    ///   shootable, deals 10000 damage and returns the kill count
    /// </summary>
    class function P_Massacre: integer; static;

    //==============================================================================
    //
    // A_Look
    //
    //==============================================================================
    /// <summary>
    ///   Standing monster state: wakes up when it sees a player or hears a sound target, plays its see sound and
    ///   switches to its chase state
    /// </summary>
    class procedure A_Look(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Pain
    //
    //==============================================================================
    /// <summary>Plays the pain sound of the monster (first pain sound variant)</summary>
    class procedure A_Pain(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetReflective
    //
    //==============================================================================
    /// <summary>
    ///   Makes the monster reflect missiles; Centaurs and Centaur leaders also become invulnerable while the shield is
    ///   up
    /// </summary>
    class procedure A_SetReflective(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetReflective
    //
    //==============================================================================
    /// <summary>
    ///   Removes missile reflection from the monster; Centaurs and Centaur leaders also lose their invulnerability
    /// </summary>
    class procedure A_UnSetReflective(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PigLook
    //
    //==============================================================================
    /// <summary>
    ///   Look action of a polymorphed pig: counts down the morph timer and, while it lasts, behaves as A_Look
    /// </summary>
    class procedure A_PigLook(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PigChase
    //
    //==============================================================================
    /// <summary>
    ///   Chase action of a polymorphed pig: counts down the morph timer and, while it lasts, chases as the standard
    ///   A_Chase
    /// </summary>
    class procedure A_PigChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PigAttack
    //
    //==============================================================================
    /// <summary>
    ///   Pig melee attack: bites for 2 to 3 damage within melee range and plays the pig attack sound; also counts down
    ///   the morph timer
    /// </summary>
    class procedure A_PigAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PigPain
    //
    //==============================================================================
    /// <summary>
    ///   Pain action of a pig: plays the pain sound and gives the pig a small upward hop when it is on the floor
    /// </summary>
    class procedure A_PigPain(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // FaceMovementDirection
    //
    //==============================================================================
    /// <summary>
    ///   Sets the monster angle to the exact multiple of 45 degrees matching its current movement direction
    /// </summary>
    class procedure FaceMovementDirection(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurFade0
    //
    //==============================================================================
    /// <summary>
    ///   First fade-in step of the summoned Maulotaur: switches from the alt-shadow to the plain shadow translucency
    /// </summary>
    class procedure A_MinotaurFade0(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurFade1
    //
    //==============================================================================
    /// <summary>
    ///   Second fade-in step of the Maulotaur: switches from plain shadow to the lighter alt-shadow translucency
    /// </summary>
    class procedure A_MinotaurFade1(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurFade2
    //
    //==============================================================================
    /// <summary>Last fade-in step of the Maulotaur: clears both shadow flags so it is drawn fully opaque</summary>
    class procedure A_MinotaurFade2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurLook
    //
    //==============================================================================
    /// <summary>
    ///   Picks the target of the summoned Maulotaur: the nearest valid player or monster other than its master, within
    ///   the search distance
    /// </summary>
    class procedure A_MinotaurLook(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurRoam
    //
    //==============================================================================
    /// <summary>
    ///   Roaming action of the Maulotaur: dies when its lifetime expires, may re-target, and wanders in random
    ///   directions facing its movement
    /// </summary>
    class procedure A_MinotaurRoam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurChase
    //
    //==============================================================================
    /// <summary>
    ///   Chase action of the Maulotaur: dies when its lifetime expires, may re-target, then chases and attacks like the
    ///   normal chase action
    /// </summary>
    class procedure A_MinotaurChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk1
    //
    //==============================================================================
    /// <summary>
    ///   Maulotaur melee swing: plays the hammer swing sound and hits for 4d(HITDICE) damage when the target is in
    ///   melee range
    /// </summary>
    class procedure A_MinotaurAtk1(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurDecide
    //
    //==============================================================================
    /// <summary>
    ///   Chooses the next Minotaur attack: a charge at a target of similar height at mid distance, a floor fire at a
    ///   nearby grounded target, otherwise a swing
    /// </summary>
    class procedure A_MinotaurDecide(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurCharge
    //
    //==============================================================================
    /// <summary>
    ///   Charge step of the Minotaur: leaves a puff each tic while the charge lasts, then ends the skull-fly charge and
    ///   returns to its see state
    /// </summary>
    class procedure A_MinotaurCharge(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk2
    //
    //==============================================================================
    /// <summary>
    ///   Minotaur missile attack: melee hit if in range, otherwise a fan of five MNTRFX1 missiles spread around the
    ///   aimed direction
    /// </summary>
    class procedure A_MinotaurAtk2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk3
    //
    //==============================================================================
    /// <summary>
    ///   Minotaur floor fire attack: melee hit that squishes the player view, or a MNTRFX2 ground flame, with a chance
    ///   to repeat the attack
    /// </summary>
    class procedure A_MinotaurAtk3(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MntrFloorFire
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a short-lived floor flame (MNTRFX3) near the actor on the floor at a random offset, owned by the actor
    ///   target
    /// </summary>
    class procedure A_MntrFloorFire(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Explode
    //
    //==============================================================================
    /// <summary>
    ///   Radius explosion of the actor: damage and radius come from the thing definition, the state parameters or the
    ///   Hexen defaults, with its sound
    /// </summary>
    class procedure A_Explode(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkullPop
    //
    //==============================================================================
    /// <summary>
    ///   Pops the head of a dying player: spawns a bloody skull thrown upward, remembers the class and takes control of
    ///   the skull for the camera
    /// </summary>
    class procedure A_SkullPop(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSkullFloor
    //
    //==============================================================================
    /// <summary>
    ///   Switches a flying bloody skull to its landing state, playing the drip sound, once it reaches the floor
    /// </summary>
    class procedure A_CheckSkullFloor(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSkullDone
    //
    //==============================================================================
    /// <summary>Moves the bloody skull to its final state when the done marker (special2 = 666) is set</summary>
    class procedure A_CheckSkullDone(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckBurnGone
    //
    //==============================================================================
    /// <summary>
    ///   Moves a burning player corpse to its last death frame when the done marker (special2 = 666) is set
    /// </summary>
    class procedure A_CheckBurnGone(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FreeTargMobj
    //
    //==============================================================================
    /// <summary>
    ///   Turns the actor into an inert invisible corpse stuck to the ceiling so it can be used as a harmless static
    ///   target
    /// </summary>
    class procedure A_FreeTargMobj(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_QueueCorpse
    //
    //==============================================================================
    /// <summary>
    ///   Adds the actor to the circular queue of corpses, removing the oldest corpse once the queue is full
    /// </summary>
    class procedure A_QueueCorpse(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DeQueueCorpse
    //
    //==============================================================================
    /// <summary>Removes the actor from the corpse queue, clearing its slot, so it is not freed later</summary>
    class procedure A_DeQueueCorpse(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_InitCreatureCorpseQueue
    //
    //==============================================================================
    /// <summary>
    ///   Empties the corpse queue and, when requested, scans the thinkers to queue every existing corpse
    /// </summary>
    class procedure P_InitCreatureCorpseQueue(ACorpseScan: boolean); static;

    //==============================================================================
    //
    // A_AddPlayerCorpse
    //
    //==============================================================================
    /// <summary>Adds the player corpse to the world list of enemy corpses managed by the world</summary>
    class procedure A_AddPlayerCorpse(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentUnHide
    //
    //==============================================================================
    /// <summary>Makes the Serpent visible again and sinks its legs by 24 units into the floor</summary>
    class procedure A_SerpentUnHide(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentHide
    //
    //==============================================================================
    /// <summary>Hides the Serpent (not drawn) and removes the floor clipping</summary>
    class procedure A_SerpentHide(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentChase
    //
    //==============================================================================
    /// <summary>
    ///   Serpent chase action: counters, nightmare speed-up, turning toward its target, melee, missile and sound
    ///   handling of the standard chase
    /// </summary>
    class procedure A_SerpentChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentRaiseHump
    //
    //==============================================================================
    /// <summary>Raises the Serpent hump by lowering its floor clip 4 units</summary>
    class procedure A_SerpentRaiseHump(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentLowerHump
    //
    //==============================================================================
    /// <summary>Lowers the Serpent hump by raising its floor clip 4 units</summary>
    class procedure A_SerpentLowerHump(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentHumpDecide
    //
    //==============================================================================
    /// <summary>
    ///   Random decision while the Serpent is submerged: when out of melee range it either surfaces to attack (leader
    ///   only) or starts a hump with the active sound
    /// </summary>
    class procedure A_SerpentHumpDecide(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentBirthScream
    //
    //==============================================================================
    /// <summary>Plays the Serpent birth sound</summary>
    class procedure A_SerpentBirthScream(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentDiveSound
    //
    //==============================================================================
    /// <summary>Plays the Serpent active sound when it dives</summary>
    class procedure A_SerpentDiveSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentWalk
    //
    //==============================================================================
    /// <summary>
    ///   Serpent walk action: counters, nightmare speed-up, turning toward the move direction, movement and sound, then
    ///   may decide to attack
    /// </summary>
    class procedure A_SerpentWalk(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentCheckForAttack
    //
    //==============================================================================
    /// <summary>
    ///   Picks the Serpent next state: the leader attacks at range, otherwise it walks or starts a melee attack
    ///   depending on distance and a random roll
    /// </summary>
    class procedure A_SerpentCheckForAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentChooseAttack
    //
    //==============================================================================
    /// <summary>Sends the Serpent leader to its missile state when its target is out of melee range</summary>
    class procedure A_SerpentChooseAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentMeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Serpent bite: damages the target within melee range and plays the hit sound, then may re-check whether to keep
    ///   attacking
    /// </summary>
    class procedure A_SerpentMeleeAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentMissileAttack
    //
    //==============================================================================
    /// <summary>Fires the Serpent acid missile (MT_SERPENTFX) at the target</summary>
    class procedure A_SerpentMissileAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentHeadPop
    //
    //==============================================================================
    /// <summary>Spawns the detached Serpent head above the body when it dies</summary>
    class procedure A_SerpentHeadPop(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentSpawnGibs
    //
    //==============================================================================
    /// <summary>
    ///   Spawns several Serpent gib pieces around the corpse with random positions and speeds, partly sunk into the
    ///   floor
    /// </summary>
    class procedure A_SerpentSpawnGibs(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatGib
    //
    //==============================================================================
    /// <summary>Raises the gib by one unit of floor clip so it floats up out of the liquid</summary>
    class procedure A_FloatGib(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SinkGib
    //
    //==============================================================================
    /// <summary>Lowers the gib by one unit of floor clip so it sinks into the floor</summary>
    class procedure A_SinkGib(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DelayGib
    //
    //==============================================================================
    /// <summary>Shortens the current state tics by a random amount so gibs animate out of step</summary>
    class procedure A_DelayGib(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentHeadCheck
    //
    //==============================================================================
    /// <summary>
    ///   Checks if the Serpent head hit the floor: splashes if on liquid and removes it, otherwise goes to its first
    ///   death frame
    /// </summary>
    class procedure A_SerpentHeadCheck(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CentaurAttack
    //
    //==============================================================================
    /// <summary>Centaur sword attack: damages the target for 3 to 9 when it is within melee range</summary>
    class procedure A_CentaurAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CentaurAttack2
    //
    //==============================================================================
    /// <summary>Centaur leader attack: fires a CENTAUR_FX missile at the target and plays its attack sound</summary>
    class procedure A_CentaurAttack2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CentaurDropStuff
    //
    //==============================================================================
    /// <summary>
    ///   Drops the Centaur shield and sword as thrown pieces when it dies, with random momentum, linked to the actor
    /// </summary>
    class procedure A_CentaurDropStuff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CentaurDefend
    //
    //==============================================================================
    /// <summary>
    ///   Centaur defence: faces the target and, when in melee range with a random chance, drops invulnerability and
    ///   goes to the melee state
    /// </summary>
    class procedure A_CentaurDefend(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopAttack
    //
    //==============================================================================
    /// <summary>
    ///   Dark Bishop attack start: plays the attack sound and hits in melee, otherwise prepares 5 to 8 missiles in the
    ///   special1 counter
    /// </summary>
    class procedure A_BishopAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Fires one seeking BISH_FX missile per call while the missile counter lasts, then returns the Bishop to walking
    /// </summary>
    class procedure A_BishopAttack2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopMissileWeave
    //
    //==============================================================================
    /// <summary>Makes the Bishop missile weave sideways and vertically along a bob table every tic</summary>
    class procedure A_BishopMissileWeave(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopMissileSeek
    //
    //==============================================================================
    /// <summary>Steers the Bishop missile toward its target with small turn limits</summary>
    class procedure A_BishopMissileSeek(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopDecide
    //
    //==============================================================================
    /// <summary>With about 14 percent chance sends the Bishop to its blur state</summary>
    class procedure A_BishopDecide(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopDoBlur
    //
    //==============================================================================
    /// <summary>
    ///   Chooses a random number of blurs and thrusts the Bishop sideways or forward, playing the blur sound
    /// </summary>
    class procedure A_BishopDoBlur(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopSpawnBlur
    //
    //==============================================================================
    /// <summary>
    ///   Leaves a blur copy of the Bishop each tic; when the blurs are over it stops and returns to walking or
    ///   attacking
    /// </summary>
    class procedure A_BishopSpawnBlur(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopChase
    //
    //==============================================================================
    /// <summary>Chase action of the Bishop that also bobs it up and down on the float table</summary>
    class procedure A_BishopChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopPuff
    //
    //==============================================================================
    /// <summary>Spawns a rising smoke puff above the Bishop</summary>
    class procedure A_BishopPuff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopPainBlur
    //
    //==============================================================================
    /// <summary>
    ///   On pain, may start the blur state, otherwise spawns a pain blur image at a random offset with the Bishop angle
    /// </summary>
    class procedure A_BishopPainBlur(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // DragonSeek
    //
    //==============================================================================
    /// <summary>
    ///   Turns the Dragon toward its current waypoint and adjusts its horizontal and vertical momentum, limited by
    ///   threshold and maximum turn
    /// </summary>
    class procedure DragonSeek(AActor: Pmobj_t; AThresh: angle_t; ATurnMax: angle_t); static;

    //==============================================================================
    //
    // A_DragonInitFlight
    //
    //==============================================================================
    /// <summary>
    ///   Finds the first Dragon waypoint with the same TID and removes the Dragon from the TID list; returns to spawn
    ///   state if there is none
    /// </summary>
    class procedure A_DragonInitFlight(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonFlight
    //
    //==============================================================================
    /// <summary>
    ///   Flight action of the Dragon: follows the waypoints, moves toward the target when seen and starts attacks when
    ///   facing it
    /// </summary>
    class procedure A_DragonFlight(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonFlap
    //
    //==============================================================================
    /// <summary>Dragon flight tic that plays the wing flap sound or the active sound at random</summary>
    class procedure A_DragonFlap(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonAttack
    //
    //==============================================================================
    /// <summary>Fires the Dragon missile (DRAGON_FX) at its target</summary>
    class procedure A_DragonAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonFX2
    //
    //==============================================================================
    /// <summary>Spawns a burst of DRAGON_FX2 flames at random positions around the Dragon with staggered tics</summary>
    class procedure A_DragonFX2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonPain
    //
    //==============================================================================
    /// <summary>
    ///   Pain action of the Dragon: plays the pain sound and restarts the flight init if it has no waypoint yet
    /// </summary>
    class procedure A_DragonPain(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonCheckCrash
    //
    //==============================================================================
    /// <summary>Moves the dying Dragon to its crash state when it reaches the floor</summary>
    class procedure A_DragonCheckCrash(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DemonAttack1
    //
    //==============================================================================
    /// <summary>Chaos Serpent melee claw: damages the target with 2 hit dice when it is within melee range</summary>
    class procedure A_DemonAttack1(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DemonAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Chaos Serpent ranged attack: fires the fireball of its demon type raised by 30 units and plays the missile
    ///   fire sound
    /// </summary>
    class procedure A_DemonAttack2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DemonDeath
    //
    //==============================================================================
    /// <summary>
    ///   Throws the five chunks of a dying green demon in random directions, then removes the actor body
    /// </summary>
    class procedure A_DemonDeath(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Demon2Death
    //
    //==============================================================================
    /// <summary>
    ///   Throws the five chunks of a dying brown demon (Demon2) in random directions, then removes the actor body
    /// </summary>
    class procedure A_Demon2Death(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithInit
    //
    //==============================================================================
    /// <summary>Raises the Wraith 48 units off the floor and resets its float bob index</summary>
    class procedure A_WraithInit(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithRaiseInit
    //
    //==============================================================================
    /// <summary>
    ///   Starts the Wraith rise from the ground: becomes visible, shootable and solid, with floor clip equal to its
    ///   height
    /// </summary>
    class procedure A_WraithRaiseInit(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithRaise
    //
    //==============================================================================
    /// <summary>
    ///   Raises the Wraith out of the floor each tic and spawns dirt; goes to its chase state when fully risen
    /// </summary>
    class procedure A_WraithRaise(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithMelee
    //
    //==============================================================================
    /// <summary>
    ///   Wraith melee: when in range and a roll allows it, damages the target and heals itself by the same amount
    /// </summary>
    class procedure A_WraithMelee(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithMissile
    //
    //==============================================================================
    /// <summary>Fires the Wraith missile (WRAITHFX1) at the target and plays the fire sound</summary>
    class procedure A_WraithMissile(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithFX2
    //
    //==============================================================================
    /// <summary>Spawns two Wraith spark effects thrown sideways at random angles and speeds</summary>
    class procedure A_WraithFX2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithFX3
    //
    //==============================================================================
    /// <summary>Drops a random number of WRAITHFX3 ember effects at random offsets around the Wraith</summary>
    class procedure A_WraithFX3(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithFX4
    //
    //==============================================================================
    /// <summary>Randomly spawns Wraith trail effects (types 4 and 5) around the Wraith while it moves</summary>
    class procedure A_WraithFX4(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithLook
    //
    //==============================================================================
    /// <summary>Look action of the Wraith, same as A_Look</summary>
    class procedure A_WraithLook(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithChase
    //
    //==============================================================================
    /// <summary>
    ///   Chase action of the Wraith: bobs it up and down on the float table, chases and spawns trail effects
    /// </summary>
    class procedure A_WraithChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_EttinAttack
    //
    //==============================================================================
    /// <summary>Ettin melee attack: damages the target with 2 hit dice when it is within melee range</summary>
    class procedure A_EttinAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DropMace
    //
    //==============================================================================
    /// <summary>Ettin drops its mace as a thrown projectile that keeps the actor as its target</summary>
    class procedure A_DropMace(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FiredSpawnRock
    //
    //==============================================================================
    /// <summary>Spawns one of five random rock effects of the Fire Gargoyle at a random offset</summary>
    class procedure A_FiredSpawnRock(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FiredRocks
    //
    //==============================================================================
    /// <summary>Spawns five rock effects of the Fire Gargoyle at once</summary>
    class procedure A_FiredRocks(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FiredAttack
    //
    //==============================================================================
    /// <summary>Fire Gargoyle attack: fires its FIREDEMON_FX6 missile and plays the attack sound</summary>
    class procedure A_FiredAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SmBounce
    //
    //==============================================================================
    /// <summary>
    ///   Gives the small rock a bounce: sets it just above the floor with random upward and sideways momentum
    /// </summary>
    class procedure A_SmBounce(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FiredChase
    //
    //==============================================================================
    /// <summary>
    ///   Chase action of the Fire Gargoyle: bobs up and down in the air, keeps itself above the floor, strafes sideways
    ///   at 90 degrees when close, moves toward the target, and fires its missile or plays the active sound at random.
    /// </summary>
    class procedure A_FiredChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FiredSplotch
    //
    //==============================================================================
    /// <summary>Spawns two splotch effects that fly off in random directions</summary>
    class procedure A_FiredSplotch(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyLook
    //
    //==============================================================================
    /// <summary>Look action of the Ice Guy that also spawns an ice wisp at a random side offset now and then</summary>
    class procedure A_IceGuyLook(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyChase
    //
    //==============================================================================
    /// <summary>Chase action of the Ice Guy that also spawns drifting ice wisps with the actor momentum</summary>
    class procedure A_IceGuyChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyAttack
    //
    //==============================================================================
    /// <summary>Ice Guy attack: fires two ICEGUY_FX missiles from both sides of the body toward the target</summary>
    class procedure A_IceGuyAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyMissilePuff
    //
    //==============================================================================
    /// <summary>Spawns an ice puff just above the missile position</summary>
    class procedure A_IceGuyMissilePuff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FreezeDeathChunks
    //
    //==============================================================================
    /// <summary>
    ///   Shatters a frozen actor into random ice chunks and sound once it has stopped moving; waits if it still moves
    /// </summary>
    class procedure A_FreezeDeathChunks(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyDie
    //
    //==============================================================================
    /// <summary>Stops the dying Ice Guy, enlarges its height for the shatter and calls A_FreezeDeathChunks</summary>
    class procedure A_IceGuyDie(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyMissileExplode
    //
    //==============================================================================
    /// <summary>Explodes the Ice Guy missile into eight ICEGUY_FX2 shards in a ring, aimed slightly down</summary>
    class procedure A_IceGuyMissileExplode(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcSpinBalls
    //
    //==============================================================================
    /// <summary>
    ///   Starts the Heresiarch orbiting balls: resets the defense and speed state and spawns the three spell balls
    ///   around the boss
    /// </summary>
    class procedure A_SorcSpinBalls(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcBallOrbit
    //
    //==============================================================================
    /// <summary>
    ///   Moves an orbiting Heresiarch ball around its parent according to the orbit mode and speed; the ball goes to
    ///   pain when the boss dies
    /// </summary>
    class procedure A_SorcBallOrbit(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpeedBalls
    //
    //==============================================================================
    /// <summary>Makes the Heresiarch balls accelerate toward terminal speed</summary>
    class procedure A_SpeedBalls(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SlowBalls
    //
    //==============================================================================
    /// <summary>Makes the Heresiarch balls decelerate back to the initial speed</summary>
    class procedure A_SlowBalls(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StopBalls
    //
    //==============================================================================
    /// <summary>
    ///   Stops the Heresiarch balls and chooses which ball (yellow, blue or green) will cast the next spell
    /// </summary>
    class procedure A_StopBalls(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AccelBalls
    //
    //==============================================================================
    /// <summary>
    ///   Raises the orbit speed of the Heresiarch balls by one step; stops them when the terminal speed is reached
    /// </summary>
    class procedure A_AccelBalls(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DecelBalls
    //
    //==============================================================================
    /// <summary>Lowers the orbit speed of the Heresiarch balls by one step until the target speed is reached</summary>
    class procedure A_DecelBalls(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcUpdateBallAngle
    //
    //==============================================================================
    /// <summary>
    ///   Advances the base orbit angle of the Heresiarch by the current speed (done by the first ball only)
    /// </summary>
    class procedure A_SorcUpdateBallAngle(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CastSorcererSpell
    //
    //==============================================================================
    /// <summary>
    ///   Casts the spell of the ball type: offense (yellow), defense (blue) or the third spell (green), after the cast
    ///   sound and the boss attack frame
    /// </summary>
    class procedure A_CastSorcererSpell(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcOffense1
    //
    //==============================================================================
    /// <summary>
    ///   Heresiarch offensive spell: fires two bouncing SORCFX1 missiles at plus and minus 70 degrees from the ball
    ///   direction
    /// </summary>
    class procedure A_SorcOffense1(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcOffense2
    //
    //==============================================================================
    /// <summary>
    ///   Heresiarch ball spell that fires a SORCFX4 missile with an angle swinging along a sine table, with rapid fire
    ///   timing
    /// </summary>
    class procedure A_SorcOffense2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcBossAttack
    //
    //==============================================================================
    /// <summary>Starts the Heresiarch ball acceleration at the initial speed for the boss attack</summary>
    class procedure A_SorcBossAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnFizzle
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a small fan of five spark effects (SORCSPARK1) in front of the actor when a Heresiarch missile fizzles
    ///   out
    /// </summary>
    class procedure A_SpawnFizzle(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcFX1Seek
    //
    //==============================================================================
    /// <summary>Bounce check plus homing steering of the bouncing Heresiarch missile SORCFX1</summary>
    class procedure A_SorcFX1Seek(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcFX2Split
    //
    //==============================================================================
    /// <summary>
    ///   Splits the Heresiarch SORCFX2 ball into two orbiting parts, one turning clockwise and one counter-clockwise,
    ///   then removes the original
    /// </summary>
    class procedure A_SorcFX2Split(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcFX2Orbit
    //
    //==============================================================================
    /// <summary>
    ///   Moves a SORCFX2 shield ball around the Heresiarch; it ends when the boss dies or the defence time is over,
    ///   then removes the boss protection flags
    /// </summary>
    class procedure A_SorcFX2Orbit(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnBishop
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a Dark Bishop at the position of the actor (removing it if the spot is blocked) and removes the actor
    /// </summary>
    class procedure A_SpawnBishop(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SmokePuffExit
    //
    //==============================================================================
    /// <summary>Spawns the smoke puff effect at the exit position of the Maulotaur summon</summary>
    class procedure A_SmokePuffExit(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcererBishopEntry
    //
    //==============================================================================
    /// <summary>Spawns the SORCFX3 explosion and plays the see sound as the Heresiarch Dark Bishop enters</summary>
    class procedure A_SorcererBishopEntry(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcFX4Check
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the lifetime of the SORCFX4 missile and sends it to its death state when the time is over
    /// </summary>
    class procedure A_SorcFX4Check(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcBallPop
    //
    //==============================================================================
    /// <summary>
    ///   Makes a Heresiarch ball pop out with random momentum and low gravity, setting its bounce factor and bounce
    ///   time
    /// </summary>
    class procedure A_SorcBallPop(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BounceCheck
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the bounce time of the ball and sends it to its death state at the end, with the big ball
    ///   explosion sound for the big balls
    /// </summary>
    class procedure A_BounceCheck(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FastChase
    //
    //==============================================================================
    /// <summary>
    ///   Fast chase of the Hexen class bosses: counts down reaction time and threshold, speeds up in nightmare, looks
    ///   for a target, occasionally strafes sideways at 90 degrees for a few tics when close, fires its missile attack
    ///   and otherwise moves toward the target.
    /// </summary>
    class procedure A_FastChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FighterAttack
    //
    //==============================================================================
    /// <summary>Monster attack of the Fighter class boss: the fighter sword attack when it has a target</summary>
    class procedure A_FighterAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClericAttack
    //
    //==============================================================================
    /// <summary>Monster attack of the Cleric class boss: the holy spirit attack when it has a target</summary>
    class procedure A_ClericAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MageAttack
    //
    //==============================================================================
    /// <summary>Monster attack of the Mage class boss: the staff attack when it has a target</summary>
    class procedure A_MageAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClassBossHealth
    //
    //==============================================================================
    /// <summary>In coop network games multiplies the health of a class boss by 5 the first time it acts</summary>
    class procedure A_ClassBossHealth(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FreezeDeath
    //
    //==============================================================================
    /// <summary>
    ///   Starts the frozen death of an actor: random freeze time, solid and shootable ice body, quadruple height and
    ///   freeze sound; clears the player damage counters
    /// </summary>
    class procedure A_FreezeDeath(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceSetTics
    //
    //==============================================================================
    /// <summary>Sets a random duration for an ice head state: shorter on lava, longer on ice floors</summary>
    class procedure A_IceSetTics(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceCheckHeadDone
    //
    //==============================================================================
    /// <summary>Moves the ice head to its last state when the done marker (special2 = 666) is set</summary>
    class procedure A_IceCheckHeadDone(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxChase
    //
    //==============================================================================
    /// <summary>
    ///   Korax chase action: at half health teleports once and starts ACS script 249, then chases, fires, makes sounds
    ///   and teleports at random
    /// </summary>
    class procedure A_KoraxChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxStep
    //
    //==============================================================================
    /// <summary>Korax walking step with the standard chase action</summary>
    class procedure A_KoraxStep(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxStep2
    //
    //==============================================================================
    /// <summary>Korax walking step with the step sound and the standard chase action</summary>
    class procedure A_KoraxStep2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxBonePop
    //
    //==============================================================================
    /// <summary>Korax death effect: spawns six spirits flying out and starts ACS script 255</summary>
    class procedure A_KoraxBonePop(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // KSpiritInit
    //
    //==============================================================================
    /// <summary>
    ///   Initializes a Korax spirit: lifetime, parent Korax to swarm around, float bob index, turn values and a trail
    ///   of Holy tail objects
    /// </summary>
    class procedure KSpiritInit(ASpirit: Pmobj_t; AKorax: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxDecide
    //
    //==============================================================================
    /// <summary>
    ///   Korax picks his next attack: missile attack with high probability, otherwise the command attack
    /// </summary>
    class procedure A_KoraxDecide(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxMissile
    //
    //==============================================================================
    /// <summary>
    ///   Korax fires six missiles of one random kind (Wraith, Demon, Fire Gargoyle, Centaur or Serpent) from the six
    ///   arm positions
    /// </summary>
    class procedure A_KoraxMissile(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxCommand
    //
    //==============================================================================
    /// <summary>
    ///   Korax command attack: spawns a lightning bolt beside him and starts one of ACS scripts 250 to 254
    /// </summary>
    class procedure A_KoraxCommand(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // KoraxFire1
    //
    //==============================================================================
    /// <summary>Fires a Korax missile of the given type from the first arm position (left, short extension)</summary>
    class procedure KoraxFire1(AActor: Pmobj_t; A_type: integer); static;

    //==============================================================================
    //
    // KoraxFire2
    //
    //==============================================================================
    /// <summary>Fires a Korax missile of the given type from the second arm position (left, long extension)</summary>
    class procedure KoraxFire2(AActor: Pmobj_t; A_type: integer); static;

    //==============================================================================
    //
    // KoraxFire3
    //
    //==============================================================================
    /// <summary>
    ///   Fires a Korax missile of the given type from the third arm position (left, long extension, other height)
    /// </summary>
    class procedure KoraxFire3(AActor: Pmobj_t; A_type: integer); static;

    //==============================================================================
    //
    // KoraxFire4
    //
    //==============================================================================
    /// <summary>Fires a Korax missile of the given type from the fourth arm position (right, short extension)</summary>
    class procedure KoraxFire4(AActor: Pmobj_t; A_type: integer); static;

    //==============================================================================
    //
    // KoraxFire5
    //
    //==============================================================================
    /// <summary>Fires a Korax missile of the given type from the fifth arm position (right, long extension)</summary>
    class procedure KoraxFire5(AActor: Pmobj_t; A_type: integer); static;

    //==============================================================================
    //
    // KoraxFire6
    //
    //==============================================================================
    /// <summary>
    ///   Fires a Korax missile of the given type from the sixth arm position (right, long extension, other height)
    /// </summary>
    class procedure KoraxFire6(AActor: Pmobj_t; A_type: integer); static;

    //==============================================================================
    //
    // A_KSpiritWeave
    //
    //==============================================================================
    /// <summary>
    ///   Moves a Korax spirit in a weaving path across its direction and up and down following the float bob table
    /// </summary>
    class procedure A_KSpiritWeave(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KSpiritSeeker
    //
    //==============================================================================
    /// <summary>
    ///   Turns the Korax spirit toward its target limited by threshold and maximum turn, then sets its momentum
    /// </summary>
    class procedure A_KSpiritSeeker(AActor: Pmobj_t; AThresh: angle_t; ATurnMax: angle_t); static;

    //==============================================================================
    //
    // A_KSpiritRoam
    //
    //==============================================================================
    /// <summary>
    ///   Roaming of a Korax spirit: dies when its lifetime ends, otherwise seeks its target, weaves and sometimes plays
    ///   the active sound
    /// </summary>
    class procedure A_KSpiritRoam(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KBolt
    //
    //==============================================================================
    /// <summary>Counts down the lifetime of a Korax lightning bolt segment and removes it when over</summary>
    class procedure A_KBolt(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KBoltRaise
    //
    //==============================================================================
    /// <summary>
    ///   Spawns the next Korax bolt segment above the current one while there is room below the ceiling
    /// </summary>
    class procedure A_KBoltRaise(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RaiseMobj
    //
    //==============================================================================
    /// <summary>
    ///   Raises a mobj out of the floor by lowering its floor clip (thrust floors by their speed); returns True when it
    ///   is completely up
    /// </summary>
    class function A_RaiseMobj(AActor: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // A_SinkMobj
    //
    //==============================================================================
    /// <summary>
    ///   Sinks a mobj into the floor by raising its floor clip (thrust floors faster); returns True when it is
    ///   completely sunk
    /// </summary>
    class function A_SinkMobj(AActor: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_CheckMeleeRange2
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the target is visible, at similar height and between one and two melee ranges away (the Serpent
    ///   lunge range); never for friendly pairs
    /// </summary>
    class function P_CheckMeleeRange2(AActor: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_CheckMissileRange
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the monster may fire a missile now: needs sight, no reaction time left, not a friendly pair,
    ///   then a distance based random chance
    /// </summary>
    class function P_CheckMissileRange(AActor: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_UpdateMorphedMonster
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the morph timer of a polymorphed monster and restores the original type when it expires; returns
    ///   True if the monster changed back
    /// </summary>
    class function P_UpdateMorphedMonster(AActor: Pmobj_t; ATics: integer): boolean; static;

    //==============================================================================
    //
    // A_BossDeath
    //
    //==============================================================================
    /// <summary>
    ///   On map 7, when a boss with the MAP07 boss flag dies, lowers the floor of tag 666 (first boss) or raises the
    ///   floor of tag 667 (second boss)
    /// </summary>
    class procedure A_BossDeath(AActor: Pmobj_t); static;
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
    ///   Main chase action of the Hexen monsters: nightmare speed-up, turning, target checks, melee, missile, move and
    ///   active sound
    /// </summary>
    class procedure A_Chase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Scream
    //
    //==============================================================================
    /// <summary>
    ///   Plays the death scream of the actor (player sounds by class and falling splat), stopping the previous sound
    ///   first
    /// </summary>
    class procedure A_Scream(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the target is within melee range of the actor (scaled by factor) and visible, ignoring friendly
    ///   pairs
    /// </summary>
    class function P_CheckMeleeRange(AActor: Pmobj_t; const AFactor: Integer = 1): boolean; static;

    //==============================================================================
    //
    // P_LookForPlayers
    //
    //==============================================================================
    /// <summary>
    ///   Looks for a player to target, scanning from the last one looked at (visible, alive, in range, in front unless
    ///   allaround); falls back to monsters if the only player is dead
    /// </summary>
    class function P_LookForPlayers(AActor: Pmobj_t; AAllaround: boolean): boolean; static;
  end;


implementation

uses
  p_enemy,
  d_delphi,
  doomdata,
  d_think,
  doomdef,
  g_game,
  i_system,
  info_h,
  info,
  m_fixed,
  m_rnd,
  a_action,
  p_common,
  p_extra,
  udmf_floor,
  p_friends,
  p_tick,
  p_map,
  p_maputl,
  p_setup,
  p_local,
  p_sight,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_inter,
  DelphiDoom.Engine.World.PspriteRules,
  p_pspr_h,
  p_sounds,
  udmf_telept,
  p_acs,
  ps_main,
  r_defs,
  r_main,
  s_sound,
  sounddata,
  sb_bar;

//==============================================================================
//
// PROC P_Massacre
//
// Kills all monsters.
//
//==============================================================================
class function THexenMonsterActions.P_Massacre: integer;
var
  LMo: Pmobj_t;
  LThink: Pthinker_t;
begin
  LThink := TTickState.ThinkerCap.next;
  result := 0;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if (LMo.flags and MF_COUNTKILL <> 0) and (LMo.health > 0) then
      begin
        LMo.flags2 := LMo.flags2 and not (MF2_NONSHOOTABLE + MF2_INVULNERABLE);
        LMo.flags_ex := LMo.flags_ex and not MF_EX_INVULNERABLE;
        LMo.flags := LMo.flags or MF_SHOOTABLE;
        TInteractionRoutines.P_DamageMobj(LMo, nil, nil, 10000);
        inc(result);
      end;
    end;
   LThink := LThink.next;
  end;
end;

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

  if LDist >= LMrange then
  begin
    result := false;
    exit;
  end;

  if not TSightRoutines.P_CheckSight(AActor, LMo) then
  begin
    result := false;
    exit;
  end;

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

  result := true;
end;

//==============================================================================
//
// FUNC P_CheckMeleeRange2
//
//==============================================================================
class function THexenMonsterActions.P_CheckMeleeRange2(AActor: Pmobj_t): boolean;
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

  LMrange := TEnemyBaseRoutines.P_MeleeRange(AActor);

  if (LDist >= LMrange * 2) or (LDist < LMrange) then
  begin
    result := false;
    exit;
  end;

  if not TSightRoutines.P_CheckSight(AActor, LMo) then
  begin
    result := false;
    exit;
  end;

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

  result := true;
end;

//==============================================================================
//
// FUNC P_CheckMissileRange
//
//==============================================================================
class function THexenMonsterActions.P_CheckMissileRange(AActor: Pmobj_t): boolean;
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

  LDist := TEngineFixedRoutines.FixedInt(TMapUtilRoutines.P_AproxDistance(AActor.x - AActor.target.x, AActor.y - AActor.target.y)) - 64;

  if AActor.info.meleestate = 0 then // No melee attack, so fire more frequently
    LDist := LDist - 128;

  if AActor.flags4_ex and MF4_EX_SHORTMRANGE <> 0 then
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

//*
//================
//=
//= P_Move
//=
//= Move in the current direction
//= returns false if the move is blocked
//================
//*

const
  MAXSPECIALCROSS = 8;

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
  if not TGameSession.NetGame and (TGameSession.Players[0].health <= 0) then
  begin
    result := TFriendRoutines.P_LookForMonsters(AActor);
    exit;
  end;

  LC := 0;
  LStop := (AActor.lastlook + MAXPLAYERS - 1) mod MAXPLAYERS;

  LInitial := true;
  while true do
  begin
    if LInitial then
      LInitial := false
    else
      AActor.lastlook := (AActor.lastlook + 1) mod MAXPLAYERS;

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

    if LPlayer.mo.flags and MF_SHADOW <> 0 then
      if AActor.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
      begin // Player is invisible
        if (TMapUtilRoutines.P_AproxDistance(LPlayer.mo.x - AActor.x, LPlayer.mo.y - AActor.y) > 2 * MELEERANGE) and
           (TMapUtilRoutines.P_AproxDistance(LPlayer.mo.momx, LPlayer.mo.momy) < 5 * FRACUNIT) then
        begin // Player is sneaking - can't detect
          result := false;
          exit;
        end;

        if TEngineRandomRoutines.P_Random < 225 then
        begin // Player isn't sneaking, but still didn't detect
          result := false;
          exit;
        end;
      end;

    if AActor._type = Ord(MT_MINOTAUR) then
    begin
      if Pplayer_t(AActor.special1) = LPlayer then
      begin
        continue;      // Don't target master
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
// ACTION ROUTINES
//
//==============================================================================

//==============================================================================
//
// A_Look
// Stay in state until a player is sighted.
//
//==============================================================================
class procedure THexenMonsterActions.A_Look(AActor: Pmobj_t);
var
  LTarg: Pmobj_t;
  LSeeyou: boolean;
begin
  AActor.threshold := 0; // any shot will wake up
  LTarg := Psubsector_t(AActor.subsector).sector.soundtarget;
  LSeeyou := false;
  if (Assigned(LTarg)) and (LTarg.flags and MF_SHOOTABLE <> 0) then
  begin
    AActor.target := LTarg;
    if  AActor.flags and MF_AMBUSH <> 0 then
    begin
      if TSightRoutines.P_CheckSight(AActor, LTarg) then
        LSeeyou := true;
    end
    else
      LSeeyou := true;
  end;

  if not LSeeyou then
    if not TEnemyBaseRoutines.P_LookForTargets(AActor, false) then
      exit;

// go into chase state
  TMobjSoundRoutines.A_SeeSound1(AActor);
  TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
end;

//==============================================================================
//
// A_Chase
//
// Actor has a melee attack, so it tries to close as fast as possible
//
//==============================================================================
class procedure TMonsterBaseActions.A_Chase(AActor: Pmobj_t);
var
  LDelta: integer;
  LNomissile: boolean;
begin
  if AActor.reactiontime <> 0 then
    AActor.reactiontime := AActor.reactiontime - 1;

  // modify target threshold
  if AActor.threshold <> 0 then
    AActor.threshold := AActor.threshold - 1;

  if TGameSession.GameSkill = sk_nightmare then
  begin // Monsters move faster in nightmare mode
    AActor.tics := AActor.tics - AActor.tics div 2;
    if AActor.tics < 3 then
      AActor.tics := 3;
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

  if (not Assigned(AActor.target)) or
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
  if (AActor.info.meleestate <> 0) and P_CheckMeleeRange(AActor) then
  begin
    TMobjSoundRoutines.A_AttackSound1(AActor);
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.meleestate));
    exit;
  end;

  // check for missile attack
  if AActor.info.missilestate <> 0 then
  begin
    LNomissile := false;
    if (TGameSession.GameSkill < sk_nightmare) and not TGameSession.FastParm and (AActor.movecount <> 0) then
      LNomissile := true
    else if not THexenMonsterActions.P_CheckMissileRange(AActor) then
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

//
// make active sound
//
  if (AActor.info.activesound <> 0) and (TEngineRandomRoutines.P_Random < 3) then
  begin
    if (AActor._type = Ord(MT_BISHOP)) and (TEngineRandomRoutines.P_Random < 128) then
    begin
      TMobjSoundRoutines.A_SeeSound1(AActor);
    end
    else if AActor._type = Ord(MT_PIG) then
    begin
      TSoundRoutines.S_StartSound(AActor, Ord(SFX_PIG_ACTIVE1) + (TEngineRandomRoutines.P_Random and 1));
    end
    else
      TMobjSoundRoutines.A_ActiveSound1(AActor);
  end;

  if AActor.strafecount > 0 then
    Dec(AActor.strafecount);
end;

//==============================================================================
//
// PROC A_Pain
//
//==============================================================================
class procedure THexenMonsterActions.A_Pain(AActor: Pmobj_t);
begin
  TMobjSoundRoutines.A_PainSound1(AActor);
end;

//==============================================================================
//
// A_SetReflective
//
//==============================================================================
class procedure THexenMonsterActions.A_SetReflective(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex or MF2_EX_REFLECTIVE;

  if (AActor._type = Ord(MT_CENTAUR)) or
     (AActor._type = Ord(MT_CENTAURLEADER)) then
    TExtraRoutines.A_SetInvulnerable(AActor);
end;

//==============================================================================
//
// A_UnSetReflective
//
//==============================================================================
class procedure THexenMonsterActions.A_UnSetReflective(AActor: Pmobj_t);
begin
  AActor.flags2_ex := AActor.flags2_ex and not MF2_EX_REFLECTIVE;

  if (AActor._type = Ord(MT_CENTAUR)) or
     (AActor._type = Ord(MT_CENTAURLEADER)) then
    TExtraRoutines.A_UnSetInvulnerable(AActor);
end;

//==============================================================================
//
// FUNC P_UpdateMorphedMonster
//
// Returns true if the pig morphs.
//
//==============================================================================
class function THexenMonsterActions.P_UpdateMorphedMonster(AActor: Pmobj_t; ATics: integer): boolean;
var
  LFog: Pmobj_t;
  LX, LY, LZ: fixed_t;
  LMoType: mobjtype_t;
  LMo: Pmobj_t;
  LOldMonster: mobj_t;
begin
  AActor.special1 := AActor.special1 - ATics;
  if AActor.special1 > 0 then
  begin
    result := false;
    exit;
  end;

  LMoType := mobjtype_t(AActor.special2);
  case LMoType of
    MT_WRAITHB,      // These must remain morphed
    MT_SERPENT,
    MT_SERPENTLEADER,
    MT_MINOTAUR:
      begin
        result := false;
        exit;
      end;
  end;
  LX := AActor.x;
  LY := AActor.y;
  LZ := AActor.z;
  LOldMonster := AActor^;      // Save pig vars

  TMobjRoutines.P_RemoveMobjFromTIDList(AActor);
  TMobjBaseRoutines.P_SetMobjState(AActor, S_FREETARGMOBJ);
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(LMoType));

  if not TMapBaseRoutines.P_TestMobjLocation(LMo) = false then
  begin // Didn't fit
    TMobjBaseRoutines.P_RemoveMobj(LMo);
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LOldMonster._type);
    LMo.angle := LOldMonster.angle;
    LMo.flags := LOldMonster.flags;
    LMo.health := LOldMonster.health;
    LMo.target := LOldMonster.target;
    LMo.special := LOldMonster.special;
    LMo.special1 := 5 * TICRATE; // Next try in 5 seconds
    LMo.special2 := Ord(LMoType);
    LMo.tid := LOldMonster.tid;
    TDelphiRoutines.memcpy(@LMo.args, @LOldMonster.args, 5);
    TMobjRoutines.P_InsertMobjIntoTIDList(LMo, LOldMonster.tid);
    result := false;
    exit;
  end;
  LMo.angle := LOldMonster.angle;
  LMo.target := LOldMonster.target;
  LMo.tid := LOldMonster.tid;
  LMo.special := LOldMonster.special;
  TDelphiRoutines.memcpy(@LMo.args, @LOldMonster.args, 5);
  TMobjRoutines.P_InsertMobjIntoTIDList(LMo, LOldMonster.tid);
  LFog := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ + TELEFOGHEIGHT, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(LFog, Ord(SFX_TELEPORT));
  result := true;
end;

//==============================================================================
//
// PROC A_PigLook
//
//==============================================================================
class procedure THexenMonsterActions.A_PigLook(AActor: Pmobj_t);
begin
  if P_UpdateMorphedMonster(AActor, 10) then
    exit;

  A_Look(AActor);
end;

//==============================================================================
//
// PROC A_PigChase
//
//==============================================================================
class procedure THexenMonsterActions.A_PigChase(AActor: Pmobj_t);
begin
  if P_UpdateMorphedMonster(AActor, 3) then
    exit;

  TMonsterBaseActions.A_Chase(AActor);
end;

//==============================================================================
//
// A_PigAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_PigAttack(AActor: Pmobj_t);
begin
  if P_UpdateMorphedMonster(AActor, 18) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, 2 + (TEngineRandomRoutines.P_Random and 1));
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_PIG_ATTACK));
  end;
end;

//==============================================================================
//
// A_PigPain
//
//==============================================================================
class procedure THexenMonsterActions.A_PigPain(AActor: Pmobj_t);
begin
  A_Pain(AActor);
  if AActor.z <= AActor.floorz then
    AActor.momz := 7 * FRACUNIT div 2;
end;

//==============================================================================
//
// FaceMovementDirection
//
//==============================================================================
class procedure THexenMonsterActions.FaceMovementDirection(AActor: Pmobj_t);
begin
  case AActor.movedir of
    Ord(DI_EAST):
      AActor.angle := $0;
    Ord(DI_NORTHEAST):
      AActor.angle := $20000000;
    Ord(DI_NORTH):
      AActor.angle := $40000000;
    Ord(DI_NORTHWEST):
      AActor.angle := $60000000;
    Ord(DI_WEST):
      AActor.angle := $80000000;
    Ord(DI_SOUTHWEST):
      AActor.angle := $A0000000;
    Ord(DI_SOUTH):
      AActor.angle := $C0000000;
    Ord(DI_SOUTHEAST):
      AActor.angle := $E0000000;
  end;
end;

//==============================================================================
// A_MinotaurFade0
//
//----------------------------------------------------------------------------
//
// Minotaur variables
//
//  special1    pointer to player that spawned it (mobj_t)
//  special2    internal to minotaur AI
//  args[0]      args[0]-args[3] together make up minotaur start time
//  args[1]      |
//  args[2]      |
//  args[3]      V
//  args[4]      charge duration countdown
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurFade0(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_ALTSHADOW;
  AActor.flags := AActor.flags or MF_SHADOW;
end;

//==============================================================================
//
// A_MinotaurFade1
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurFade1(AActor: Pmobj_t);
begin
  // Second level of transparency
  AActor.flags := AActor.flags and not MF_SHADOW;
  AActor.flags := AActor.flags or MF_ALTSHADOW;
end;

//==============================================================================
//
// A_MinotaurFade2
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurFade2(AActor: Pmobj_t);
begin
  // Make fully visible
  AActor.flags := AActor.flags and not MF_SHADOW;
  AActor.flags := AActor.flags and not MF_ALTSHADOW;
end;

const
  MINOTAUR_LOOK_DIST = 16 * 54 * FRACUNIT;

//==============================================================================
//
// A_MinotaurLook
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurLook(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LPlayer: Pplayer_t;
  LThink: Pthinker_t;
  LDist: fixed_t;
  LI: integer;
  LMaster: Pmobj_t;
begin
  LMaster := Pmobj_t(AActor.special1);

  AActor.target := nil;
  if TGameSession.DeathMatch <> 0 then // Quick search for players
  begin
    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if not TGameSession.PlayerInGame[LI] then
        continue;
      LPlayer := @TGameSession.Players[LI];
      LMo := LPlayer.mo;
      if LMo = LMaster then
        continue;
      if LMo.health <= 0 then
        continue;
      LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - LMo.x, AActor.y - LMo.y);
      if LDist > MINOTAUR_LOOK_DIST then
        continue;
      AActor.target := LMo;
      break;
    end;
  end;

  if not Assigned(AActor.target) then        // Near player monster search
  begin
    if (Assigned(LMaster)) and (LMaster.health > 0) and (Assigned(LMaster.player)) then
      LMo := TMapUtilRoutines.P_RoughMonsterSearch(LMaster, 20)
    else
      LMo := TMapUtilRoutines.P_RoughMonsterSearch(AActor, 20);
    AActor.target := LMo;
  end;

  if not Assigned(AActor.target) then        // Normal monster search
  begin
    LThink := TTickState.ThinkerCap.next;
    while LThink <> @TTickState.ThinkerCap do
    begin
      if @LThink._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
      begin
        LThink := LThink.next;
        continue;
      end;

      LMo := Pmobj_t(LThink);
      if (LMo.flags and MF_COUNTKILL = 0) or
         (LMo.flags and MF_SHOOTABLE = 0) or
         (LMo.health <= 0) then
      begin
        LThink := LThink.next;
        continue;
      end;

      LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - LMo.x, AActor.y - LMo.y);
      if LDist > MINOTAUR_LOOK_DIST then
      begin
        LThink := LThink.next;
        continue;
      end;

      if (LMo = LMaster) or (LMo = AActor) then
      begin
        LThink := LThink.next;
        continue;
      end;

      if (LMo._type = Ord(MT_MINOTAUR)) and
         (LMo.special1 = AActor.special1) then
      begin
        LThink := LThink.next;
        continue;
      end;

      AActor.target := LMo;
      break;      // Found mobj to attack
    end;
  end;

  if Assigned(AActor.target) then
    TMobjBaseRoutines.P_SetMobjStateNF(AActor, S_MNTR_WALK1)
  else
    TMobjBaseRoutines.P_SetMobjStateNF(AActor, S_MNTR_ROAM1);
end;

//==============================================================================
//
// A_MinotaurRoam
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurRoam(AActor: Pmobj_t);
var
  LStarttime: PInteger;
begin
  LStarttime := @AActor.args[0];

  AActor.flags := AActor.flags and not MF_SHADOW;      // In pain caused him to
  AActor.flags := AActor.flags and not MF_ALTSHADOW;    // skip his fade in.

  if TTickState.LevelTime - LStarttime^ >= MAULATORTICS then
  begin
    TInteractionRoutines.P_DamageMobj(AActor, nil, nil, 10000);
    exit;
  end;

  if TEngineRandomRoutines.P_Random < 30 then
    A_MinotaurLook(AActor);    // adjust to closest target

  if TEngineRandomRoutines.P_Random < 6 then
  begin
    //Choose new direction
    AActor.movedir := TEngineRandomRoutines.P_Random mod 8;
    FaceMovementDirection(AActor);
  end;
  if not TEnemyBaseRoutines.P_Move(AActor) then
  begin
    // Turn
    if TEngineRandomRoutines.P_Random and 1 <> 0 then
      AActor.movedir := (AActor.movedir + 1) mod 8
    else
      AActor.movedir := (AActor.movedir + 7) mod 8;
    FaceMovementDirection(AActor);
  end;
end;

//==============================================================================
//
// A_MinotaurChase
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurChase(AActor: Pmobj_t);
var
  LStarttime: PInteger;
begin
  LStarttime := @AActor.args[0];

  AActor.flags := AActor.flags and not MF_SHADOW;      // In pain caused him to
  AActor.flags := AActor.flags and not MF_ALTSHADOW;    // skip his fade in.

  if TTickState.LevelTime - LStarttime^ >= MAULATORTICS then
  begin
    TInteractionRoutines.P_DamageMobj(AActor, nil, nil, 10000);
    exit;
  end;

  if TEngineRandomRoutines.P_Random < 30 then
    A_MinotaurLook(AActor);    // adjust to closest target

  if (not Assigned(AActor.target)) or
     (AActor.target.health <= 0) or
     (AActor.target.flags and MF_SHOOTABLE = 0) then
  begin // look for a new target
    TMobjBaseRoutines.P_SetMobjState(AActor, S_MNTR_LOOK1);
    exit;
  end;

  FaceMovementDirection(AActor);
  AActor.reactiontime := 0;

  // Melee attack
  if (AActor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TMobjSoundRoutines.A_AttackSound1(AActor);
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.meleestate));
    exit;
  end;

  // Missile attack
  if (AActor.info.missilestate <> 0) and P_CheckMissileRange(AActor) then
  begin
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.missilestate));
    exit;
  end;

  // chase towards target
  if not TEnemyBaseRoutines.P_Move(AActor) then
    TEnemyBaseRoutines.P_NewChaseDir(AActor);

  // Active sound
  if TEngineRandomRoutines.P_Random < 6 then
    TMobjSoundRoutines.A_ActiveSound1(AActor);

end;

//==============================================================================
//
// PROC A_MinotaurAtk1
//
// Melee attack.
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurAtk1(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TSoundRoutines.S_StartSound(AActor, Ord(SFX_MAULATOR_HAMMER_SWING));
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(4));
end;

const
  MNTR_CHARGE_SPEED = 23 * FRACUNIT;

//==============================================================================
//
// A_MinotaurDecide
// Choose a missile attack.
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurDecide(AActor: Pmobj_t);
var
  LAngle: angle_t;
  LTarget: Pmobj_t;
  LDist: integer;
begin
  LTarget := AActor.target;
  if not Assigned(LTarget) then
    exit;

  LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - LTarget.x, AActor.y - LTarget.y);
  if (LTarget.z + LTarget.height > AActor.z) and
     (LTarget.z + LTarget.height < AActor.z + AActor.height) and
     (LDist < 16 * 64 * FRACUNIT) and
     (LDist > 1 * 64 * FRACUNIT) and
     (TEngineRandomRoutines.P_Random < 230) then
  begin // Charge attack
    // Don't call the state function right away
    TMobjBaseRoutines.P_SetMobjStateNF(AActor, S_MNTR_ATK4_1);
    AActor.flags := AActor.flags or MF_SKULLFLY;
    TEnemyBaseRoutines.A_FaceTarget(AActor);
    LAngle := AActor.angle shr ANGLETOFINESHIFT;
    AActor.momx := TEngineFixedRoutines.FixedMul(MNTR_CHARGE_SPEED, TEngineTableRoutines.finecosine[LAngle]);
    AActor.momy := TEngineFixedRoutines.FixedMul(MNTR_CHARGE_SPEED, TEngineTableRoutines.finesine[LAngle]);
    AActor.args[4] := TICRATE div 2; // Charge duration
  end
  else if (LTarget.z = LTarget.floorz) and
          (LDist < 9 * 64 * FRACUNIT) and
          (TEngineRandomRoutines.P_Random < 100) then
  begin // Floor fire attack
    TMobjBaseRoutines.P_SetMobjState(AActor, S_MNTR_ATK3_1);
    AActor.special2 := 0;
  end
  else // Swing attack
    TEnemyBaseRoutines.A_FaceTarget(AActor);
    // Don't need to call P_SetMobjState because the current state
    // falls through to the swing attack
end;

//==============================================================================
//
// PROC A_MinotaurCharge
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurCharge(AActor: Pmobj_t);
var
  LPuff: Pmobj_t;
begin
  if not Assigned(AActor.target) then
    exit;

  if AActor.args[4] > 0 then
  begin
    LPuff := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_PUNCHPUFF));
    LPuff.momz := 2 * FRACUNIT;
    dec(AActor.args[4]);
  end
  else
  begin
    AActor.flags := AActor.flags and not MF_SKULLFLY;
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
  end;
end;

//==============================================================================
//
// PROC A_MinotaurAtk2
//
// Swing attack.
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurAtk2(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAngle: angle_t;
  LMomz: fixed_t;
begin
  if not Assigned(AActor.target) then
    exit;

  TSoundRoutines.S_StartSound(AActor, Ord(SFX_MAULATOR_HAMMER_SWING));
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(3));
    exit;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_MNTRFX1));
  if Assigned(LMo) then
  begin
    LMomz := LMo.momz;
    LAngle := LMo.angle;
    TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_MNTRFX1), LAngle - (ANG45 div 8), LMomz);
    TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_MNTRFX1), LAngle + (ANG45 div 8), LMomz);
    TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_MNTRFX1), LAngle - (ANG45 div 16), LMomz);
    TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_MNTRFX1), LAngle + (ANG45 div 16), LMomz);
  end;
end;

//==============================================================================
//
// PROC A_MinotaurAtk3
//
// Floor fire attack.
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurAtk3(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LPlayer: Pplayer_t;
begin
  if not Assigned(AActor.target) then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(3));
    LPlayer := AActor.target.player;
    if Assigned(LPlayer) then
    begin // Squish the player
      LPlayer.deltaviewheight := -16 * FRACUNIT;
    end;
  end
  else
  begin
    LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_MNTRFX2));
    if Assigned(LMo) then
      TSoundRoutines.S_StartSound(LMo, Ord(SFX_MAULATOR_HAMMER_HIT));
  end;
  if (TEngineRandomRoutines.P_Random < 192) and (AActor.special2 = 0) then
  begin
    TMobjBaseRoutines.P_SetMobjState(AActor, S_MNTR_ATK3_4);
    AActor.special2 := 1;
  end;
end;

//==============================================================================
//
// PROC A_MntrFloorFire
//
//==============================================================================
class procedure THexenMonsterActions.A_MntrFloorFire(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LX, LY: fixed_t;
begin
  AActor.z := AActor.floorz;
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := AActor.y + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  LX := AActor.x + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, ONFLOORZ, Ord(MT_MNTRFX3));
  LMo.target := AActor.target;
  LMo.momx := 1; // Force block checking
  TMobjBaseRoutines.P_CheckMissileSpawn(LMo);
end;

//==============================================================================
//
// PROC A_Scream
//
//==============================================================================
class procedure TMonsterBaseActions.A_Scream(AActor: Pmobj_t);
var
  LSound: integer;
  LP: Pplayer_t;
begin
  TSoundRoutines.S_StopSound(AActor);
  LP := AActor.player;
  if Assigned(LP) then
  begin
    if LP.morphTics <> 0 then
    begin
      TMobjSoundRoutines.A_DeathSound1(AActor);
    end
    else
    begin
      // Handle the different player death screams
      if AActor.momz <= -39 * FRACUNIT then
      begin // Falling splat
        LSound := Ord(SFX_PLAYER_FALLING_SPLAT);
      end
      else if AActor.health > -50 then
      begin // Normal death sound
        case LP._class of
          PCLASS_FIGHTER:
            LSound := Ord(SFX_PLAYER_FIGHTER_NORMAL_DEATH);
          PCLASS_CLERIC:
            LSound := Ord(SFX_PLAYER_CLERIC_NORMAL_DEATH);
          PCLASS_MAGE:
            LSound := Ord(SFX_PLAYER_MAGE_NORMAL_DEATH);
        else
          LSound := Ord(SFX_NONE);
        end;
      end
      else if AActor.health > -100 then
      begin // Crazy death sound
        case LP._class of
          PCLASS_FIGHTER:
            LSound := Ord(SFX_PLAYER_FIGHTER_CRAZY_DEATH);
          PCLASS_CLERIC:
            LSound := Ord(SFX_PLAYER_CLERIC_CRAZY_DEATH);
          PCLASS_MAGE:
            LSound := Ord(SFX_PLAYER_MAGE_CRAZY_DEATH);
        else
          LSound := Ord(SFX_NONE);
        end;
      end
      else
      begin // Extreme death sound
        case LP._class of
          PCLASS_FIGHTER:
            LSound := Ord(SFX_PLAYER_FIGHTER_EXTREME1_DEATH);
          PCLASS_CLERIC:
            LSound := Ord(SFX_PLAYER_CLERIC_EXTREME1_DEATH);
          PCLASS_MAGE:
            LSound := Ord(SFX_PLAYER_MAGE_EXTREME1_DEATH);
        else
          LSound := Ord(SFX_NONE);
        end;
        LSound := LSound + TEngineRandomRoutines.P_Random mod 3; // Three different extreme deaths
      end;
      TSoundRoutines.S_StartSound(AActor, LSound);
    end;
  end
  else
  begin
    TMobjSoundRoutines.A_DeathSound1(AActor);
  end;
end;

//==============================================================================
//
// PROC A_Explode
//
// Handles a bunch of exploding things.
//
//==============================================================================
class procedure THexenMonsterActions.A_Explode(AActor: Pmobj_t);
var
  LDamage: integer;
  LDistance: integer;
  LDamageSelf: boolean;
begin
  if AActor.flags_ex and MF_EX_CUSTOMEXPLODE <> 0 then
  begin
    LDamage := AActor.info.explosiondamage;
    LDistance := AActor.info.explosionradius;
    TMapBaseRoutines.P_RadiusAttackEx(AActor, AActor.target, LDamage, LDistance);
  end
  else if Assigned(AActor.state.params) then
  begin
    LDamage := AActor.state.params.IntVal[0];
    LDistance := AActor.state.params.IntVal[1];
    TMapBaseRoutines.P_RadiusAttackEx(AActor, AActor.target, LDamage, LDistance);
  end
  else
  begin
    LDamage := 128;
    LDistance := 128;
    LDamageSelf := true;
    case AActor._type of
      Ord(MT_FIREBOMB): // Time Bombs
        begin
          AActor.z := AActor.z + 32 * FRACUNIT;
          AActor.flags := AActor.flags and not MF_SHADOW;
        end;
      Ord(MT_MNTRFX2): // Minotaur floor fire
        begin
          LDamage := 24;
        end;
      Ord(MT_BISHOP): // Bishop radius death
        begin
          LDamage := 25 + (TEngineRandomRoutines.P_Random and 15);
        end;
      Ord(MT_HAMMER_MISSILE): // Fighter Hammer
        begin
          LDamage := 128;
          LDamageSelf := false;
        end;
      Ord(MT_FSWORD_MISSILE): // Fighter Runesword
        begin
          LDamage := 64;
          LDamageSelf := false;
        end;
      Ord(MT_CIRCLEFLAME): // Cleric Flame secondary flames
        begin
          LDamage := 20;
          LDamageSelf := false;
        end;
      Ord(MT_SORCBALL1),   // Sorcerer balls
      Ord(MT_SORCBALL2),
      Ord(MT_SORCBALL3):
        begin
          LDistance := 255;
          LDamage := 255;
          AActor.args[0] := 1;    // don't play bounce
        end;
      Ord(MT_SORCFX1):   // Sorcerer spell 1
        begin
          LDamage := 30;
        end;
      Ord(MT_SORCFX4):   // Sorcerer spell 4
        begin
          LDamage := 20;
        end;
      Ord(MT_TREEDESTRUCTIBLE):
        begin
          LDamage := 10;
        end;
      Ord(MT_DRAGON_FX2):
        begin
          LDamage := 80;
          LDamageSelf := false;
        end;
      Ord(MT_MSTAFF_FX):
        begin
          LDamage := 64;
          LDistance := 192;
          LDamageSelf := false;
        end;
      Ord(MT_MSTAFF_FX2):
        begin
          LDamage := 80;
          LDistance := 192;
          LDamageSelf := false;
        end;
      Ord(MT_POISONCLOUD):
        begin
          LDamage := 4;
          LDistance := 40;
        end;
      Ord(MT_ZXMAS_TREE),
      Ord(MT_ZSHRUB2):
        begin
          LDamage := 30;
          LDistance := 64;
        end;
    end;
    TMapBaseRoutines.P_RadiusAttack(AActor, AActor.target, LDamage, LDistance, LDamageSelf);
  end;
  if (AActor.z <= AActor.floorz + (LDistance * FRACUNIT)) or
     (AActor._type <> Ord(MT_POISONCLOUD)) then
     TMobjBaseRoutines.P_HitFloor(AActor);
end;

//==============================================================================
//
// PROC A_SkullPop
//
//==============================================================================
class procedure THexenMonsterActions.A_SkullPop(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LPlayer: Pplayer_t;
begin
  if not Assigned(AActor.player) then
    exit;

  AActor.flags := AActor.flags and not MF_SOLID;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 48 * FRACUNIT, Ord(MT_BLOODYSKULL));
  //mo.target := actor;
  LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
  LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
  LMo.momz := FRACUNIT * 2 + (TEngineRandomRoutines.P_Random * 64);
  // Attach player mobj to bloody skull
  LPlayer := AActor.player;
  AActor.player := nil;
  AActor.special1 := Ord(LPlayer._class);
  LMo.player := LPlayer;
  LMo.health := AActor.health;
  LMo.angle := AActor.angle;
  LPlayer.mo := LMo;
  LPlayer.lookdir := 0;
  LPlayer.damagecount := 32;
end;

//==============================================================================
//
// PROC A_CheckSkullFloor
//
//==============================================================================
class procedure THexenMonsterActions.A_CheckSkullFloor(AActor: Pmobj_t);
begin
  if AActor.z <= AActor.floorz then
  begin
    TMobjBaseRoutines.P_SetMobjState(AActor, S_BLOODYSKULLX1);
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_DRIP));
  end;
end;

//==============================================================================
//
// PROC A_CheckSkullDone
//
//==============================================================================
class procedure THexenMonsterActions.A_CheckSkullDone(AActor: Pmobj_t);
begin
  if AActor.special2 = 666 then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_BLOODYSKULLX2);
end;

//==============================================================================
//
// PROC A_CheckBurnGone
//
//==============================================================================
class procedure THexenMonsterActions.A_CheckBurnGone(AActor: Pmobj_t);
begin
  if AActor.special2 = 666 then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_PLAY_FDTH20);
end;

//==============================================================================
//
// PROC A_FreeTargMobj
//
//==============================================================================
class procedure THexenMonsterActions.A_FreeTargMobj(AMo: Pmobj_t);
begin
  AMo.momx := 0;
  AMo.momy := 0;
  AMo.momz := 0;
  AMo.z := AMo.ceilingz + 4 * FRACUNIT;
  AMo.flags := AMo.flags and not (MF_SHOOTABLE or MF_FLOAT or MF_SKULLFLY or MF_SOLID or MF_COUNTKILL);
  AMo.flags := AMo.flags or MF_CORPSE or MF_DROPOFF or MF_NOGRAVITY;
  AMo.flags2 := AMo.flags2 and not (MF2_PASSMOBJ or MF2_LOGRAV);
  AMo.flags_ex := AMo.flags_ex and not MF_EX_LOWGRAVITY;
  AMo.flags2_ex := AMo.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
  AMo.flags2 := AMo.flags2 or MF2_DONTDRAW;
  AMo.player := nil;
  AMo.health := -1000;    // Don't resurrect
end;

//----------------------------------------------------------------------------
//
// CorpseQueue Routines
//
//----------------------------------------------------------------------------

// Corpse queue for monsters - this should be saved out
const
  CORPSEQUEUESIZE = 64;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TEnemyRulesData = class sealed
  public
    class var
      corpseQueue: array[0..CORPSEQUEUESIZE - 1] of Pmobj_t;
      corpseQueueSlot: integer;
  end;

//==============================================================================
// A_QueueCorpse
//
// throw another corpse on the queue
//
//==============================================================================
class procedure THexenMonsterActions.A_QueueCorpse(AActor: Pmobj_t);
var
  LCorpse: Pmobj_t;
begin
  if TEnemyRulesData.corpseQueueSlot >= CORPSEQUEUESIZE then
  begin // Too many corpses - remove an old one
    LCorpse := TEnemyRulesData.corpseQueue[TEnemyRulesData.corpseQueueSlot mod CORPSEQUEUESIZE];
    if Assigned(LCorpse) then
      TMobjBaseRoutines.P_RemoveMobj(LCorpse);
  end;
  TEnemyRulesData.corpseQueue[TEnemyRulesData.corpseQueueSlot mod CORPSEQUEUESIZE] := AActor;
  inc(TEnemyRulesData.corpseQueueSlot);
end;

//==============================================================================
// A_DeQueueCorpse
//
// Remove a mobj from the queue (for resurrection)
//
//==============================================================================
class procedure THexenMonsterActions.A_DeQueueCorpse(AActor: Pmobj_t);
var
  LSlot: integer;
begin
  for LSlot := 0 to CORPSEQUEUESIZE - 1 do
  begin
    if TEnemyRulesData.corpseQueue[LSlot] = AActor then
    begin
      TEnemyRulesData.corpseQueue[LSlot] := nil;
      exit;
    end;
  end;
end;

//==============================================================================
//
// P_InitCreatureCorpseQueue
//
//==============================================================================
class procedure THexenMonsterActions.P_InitCreatureCorpseQueue(ACorpseScan: boolean);
var
  LThink: Pthinker_t;
  LMo: Pmobj_t;
begin
  // Initialize queue
  TEnemyRulesData.corpseQueueSlot := 0;
  TDelphiRoutines.memset(@TEnemyRulesData.corpseQueue, 0, SizeOf(Pmobj_t) * CORPSEQUEUESIZE);

  if not ACorpseScan then
    exit;

  // Search mobj list for corpses and place them in this queue
  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
    begin
      LThink := LThink.next;
      continue;
    end;

    LMo := Pmobj_t(LThink);
    if LMo.flags and MF_CORPSE = 0 then
    begin // Must be a corpse
      LThink := LThink.next;
      continue;
    end;

    if LMo.flags and MF_ICECORPSE <> 0 then
    begin // Not ice corpses
      LThink := LThink.next;
      continue;
    end;

    // Only corpses that call A_QueueCorpse from death routine
    case mobjtype_t(LMo._type) of
      MT_CENTAUR,
      MT_CENTAURLEADER,
      MT_DEMON,
      MT_DEMON2,
      MT_WRAITH,
      MT_WRAITHB,
      MT_BISHOP,
      MT_ETTIN,
      MT_PIG,
      MT_CENTAUR_SHIELD,
      MT_CENTAUR_SWORD,
      MT_DEMONCHUNK1,
      MT_DEMONCHUNK2,
      MT_DEMONCHUNK3,
      MT_DEMONCHUNK4,
      MT_DEMONCHUNK5,
      MT_DEMON2CHUNK1,
      MT_DEMON2CHUNK2,
      MT_DEMON2CHUNK3,
      MT_DEMON2CHUNK4,
      MT_DEMON2CHUNK5,
      MT_FIREDEMON_SPLOTCH1,
      MT_FIREDEMON_SPLOTCH2:
        A_QueueCorpse(LMo);    // Add corpse to queue
    end;
    LThink := LThink.next;
  end;
end;

//==============================================================================
//
// A_AddPlayerCorpse
//
//==============================================================================
class procedure THexenMonsterActions.A_AddPlayerCorpse(AActor: Pmobj_t);
begin
  TTickRoutines.P_World.AddEnemyCorpse(AActor);
end;

//==============================================================================
//
// A_SerpentUnHide
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentUnHide(AActor: Pmobj_t);
begin
  AActor.flags2 := AActor.flags2 and not MF2_DONTDRAW;
  AActor.floorclip := 24 * FRACUNIT;
end;

//==============================================================================
//
// A_SerpentHide
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentHide(AActor: Pmobj_t);
begin
  AActor.flags2 := AActor.flags2 or MF2_DONTDRAW;
  AActor.floorclip := 0;
end;

//==============================================================================
//
// A_SerpentChase
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentChase(AActor: Pmobj_t);
var
  LDelta: integer;
  LOldX, LOldY, LOldFloor: integer;
begin
  if AActor.reactiontime <> 0 then
    dec(AActor.reactiontime);

  // Modify target threshold
  if AActor.threshold <> 0 then
    dec(AActor.threshold);

  if TGameSession.GameSkill = sk_nightmare then
  begin // Monsters move faster in nightmare mode
    AActor.tics := AActor.tics - AActor.tics div 2;
    if AActor.tics < 3 then
      AActor.tics := 3;
  end;

//
// turn towards movement direction if not there yet
//
  if AActor.movedir < 8 then
  begin
    AActor.angle := AActor.angle and $E0000000;
    LDelta := AActor.angle - TDelphiRoutines._SHLW(AActor.movedir, 29);
    if LDelta > 0 then
    begin
      AActor.angle := AActor.angle - ANG45;
    end
    else if LDelta < 0 then
    begin
      AActor.angle := AActor.angle + ANG45;
    end;
  end;

  if (not Assigned(AActor.target)) or (AActor.target.flags and MF_SHOOTABLE = 0) then
  begin // look for a new target
    if TEnemyBaseRoutines.P_LookForTargets(AActor, true) then
    begin // got a new target
      exit;
    end;
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.spawnstate));
    exit;
  end;

//
// don't attack twice in a row
//
  if AActor.flags and MF_JUSTATTACKED <> 0 then
  begin
    AActor.flags := AActor.flags and not MF_JUSTATTACKED;
    if TGameSession.GameSkill <> sk_nightmare then
      TEnemyBaseRoutines.P_NewChaseDir(AActor);
    exit;
  end;

//
// check for melee attack
//
  if (AActor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TMobjSoundRoutines.A_AttackSound1(AActor);
    TMobjBaseRoutines.P_SetMobjState (AActor, statenum_t(AActor.info.meleestate));
    exit;
  end;

//
// possibly choose another target
//
  if TGameSession.NetGame and (AActor.threshold = 0) and not TSightRoutines.P_CheckSight(AActor, AActor.target) then
    if TEnemyBaseRoutines.P_LookForTargets(AActor,true) then
      exit;         // got a new target

//
// chase towards player
//
  LOldX := AActor.x;
  LOldY := AActor.y;
  LOldFloor := Psubsector_t(AActor.subsector).sector.floorpic;
  dec(AActor.movecount);
  if (AActor.movecount < 0) or not TEnemyBaseRoutines.P_Move(AActor) then
    TEnemyBaseRoutines.P_NewChaseDir (AActor);

  if Psubsector_t(AActor.subsector).sector.floorpic <> LOldFloor then
  begin
    TMapBaseRoutines.P_TryMove(AActor, LOldX, LOldY);
    TEnemyBaseRoutines.P_NewChaseDir(AActor);
  end;

//
// make active sound
//
  if TEngineRandomRoutines.P_Random < 3 then
    TMobjSoundRoutines.A_ActiveSound1(AActor);
end;

//==============================================================================
//
// A_SerpentRaiseHump
//
// Raises the hump above the surface by raising the floorclip level
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentRaiseHump(AActor: Pmobj_t);
begin
  AActor.floorclip := AActor.floorclip - 4 * FRACUNIT;
end;

//==============================================================================
//
// A_SerpentLowerHump
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentLowerHump(AActor: Pmobj_t);
begin
  AActor.floorclip := AActor.floorclip + 4 * FRACUNIT;
end;

//==============================================================================
//
// A_SerpentHumpDecide
//
//    Decided whether to hump up, or if the mobj is a serpent leader,
//      to missile attack
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentHumpDecide(AActor: Pmobj_t);
begin
  if AActor._type = Ord(MT_SERPENTLEADER) then
  begin
    if TEngineRandomRoutines.P_Random > 30 then
    begin
      exit;
    end
    else if TEngineRandomRoutines.P_Random < 40 then
    begin // Missile attack
      TMobjBaseRoutines.P_SetMobjState(AActor, S_SERPENT_SURFACE1);
      exit;
    end;
  end
  else if TEngineRandomRoutines.P_Random > 3 then
  begin
    exit;
  end;

  if not TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin // The hump shouldn't occur when within melee range
    if (AActor._type = Ord(MT_SERPENTLEADER)) and (TEngineRandomRoutines.P_Random < 128) then
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, S_SERPENT_SURFACE1);
    end
    else
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, S_SERPENT_HUMP1);
      TSoundRoutines.S_StartSound(AActor, Ord(SFX_SERPENT_ACTIVE));
    end;
  end;
end;

//==============================================================================
//
// A_SerpentBirthScream
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentBirthScream(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AActor, Ord(SFX_SERPENT_BIRTH));
end;

//==============================================================================
//
// A_SerpentDiveSound
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentDiveSound(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AActor, Ord(SFX_SERPENT_ACTIVE));
end;

//==============================================================================
//
// A_SerpentWalk
//
// Similar to A_Chase, only has a hardcoded entering of meleestate
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentWalk(AActor: Pmobj_t);
var
  LDelta: integer;
begin
  if AActor.reactiontime <> 0 then
  begin
    dec(AActor.reactiontime);
  end;

  // Modify target threshold
  if AActor.threshold <> 0 then
  begin
    dec(AActor.threshold);
  end;

  if TGameSession.GameSkill = sk_nightmare then
  begin // Monsters move faster in nightmare mode
    AActor.tics := AActor.tics - AActor.tics div 2;
    if AActor.tics < 3 then
      AActor.tics := 3;
  end;

//
// turn towards movement direction if not there yet
//
  if AActor.movedir < 8 then
  begin
    AActor.angle := AActor.angle and $E0000000;
    LDelta := AActor.angle - TDelphiRoutines._SHLW(AActor.movedir, 29);
    if LDelta > 0 then
      AActor.angle := AActor.angle - ANG45
    else if LDelta < 0 then
      AActor.angle := AActor.angle + ANG45
  end;

  if (not Assigned(AActor.target)) or (AActor.target.flags and MF_SHOOTABLE = 0) then
  begin // look for a new target
    if TEnemyBaseRoutines.P_LookForTargets(AActor, true) then
    begin // got a new target
      exit;
    end;
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.spawnstate));
    exit;
  end;

//
// don't attack twice in a row
//
  if AActor.flags and MF_JUSTATTACKED <> 0 then
  begin
    AActor.flags := AActor.flags and not MF_JUSTATTACKED;
    if TGameSession.GameSkill <> sk_nightmare then
      TEnemyBaseRoutines.P_NewChaseDir(AActor);
    exit;
  end;

//
// check for melee attack
//
  if (AActor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TMobjSoundRoutines.A_AttackSound1(AActor);
    TMobjBaseRoutines.P_SetMobjState(AActor, S_SERPENT_ATK1);
    exit;
  end;
//
// possibly choose another target
//
  if TGameSession.NetGame and (AActor.threshold = 0) and not TSightRoutines.P_CheckSight(AActor, AActor.target) then
    if TEnemyBaseRoutines.P_LookForTargets(AActor,true) then
      exit;         // got a new target

//
// chase towards player
//
  dec(AActor.movecount);
  if (AActor.movecount < 0) or not TEnemyBaseRoutines.P_Move(AActor) then
    TEnemyBaseRoutines.P_NewChaseDir(AActor);
end;

//==============================================================================
//
// A_SerpentCheckForAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentCheckForAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  if AActor._type = Ord(MT_SERPENTLEADER) then
  begin
    if not TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, S_SERPENT_ATK1);
      exit;
    end;
  end;
  if P_CheckMeleeRange2(AActor) then
  begin
    TMobjBaseRoutines.P_SetMobjState(AActor, S_SERPENT_WALK1);
  end
  else if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    if TEngineRandomRoutines.P_Random < 32 then
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, S_SERPENT_WALK1);
    end
    else
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, S_SERPENT_ATK1);
    end;
  end;
end;

//==============================================================================
//
// A_SerpentChooseAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentChooseAttack(AActor: Pmobj_t);
begin
  if (not Assigned(AActor.target)) or TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    exit;

  if AActor._type = Ord(MT_SERPENTLEADER) then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_SERPENT_MISSILE1);
end;

//==============================================================================
//
// A_SerpentMeleeAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentMeleeAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(5));
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_SERPENT_MELEEHIT));
  end;

  if TEngineRandomRoutines.P_Random < 96 then
    A_SerpentCheckForAttack(AActor);
end;

//==============================================================================
//
// A_SerpentMissileAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentMissileAttack(AActor: Pmobj_t);
begin
  if Assigned(AActor.target) then
    TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_SERPENTFX));
end;

//==============================================================================
//
// A_SerpentHeadPop
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentHeadPop(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_SERPENT_HEAD));
end;

//==============================================================================
//
// A_SerpentSpawnGibs
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentSpawnGibs(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LX, LY: fixed_t;
begin
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := AActor.y + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  LX := AActor.x + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, AActor.floorz + FRACUNIT, Ord(MT_SERPENT_GIB1));
  if Assigned(LMo) then
  begin
    LMo.momx := (TEngineRandomRoutines.P_Random - 128) * 64;
    LMo.momy := (TEngineRandomRoutines.P_Random - 128) * 64;
    LMo.floorclip := 6 * FRACUNIT;
  end;
  LY := AActor.y + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  LX := AActor.x + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, AActor.floorz + FRACUNIT, Ord(MT_SERPENT_GIB2));
  if Assigned(LMo) then
  begin
    LMo.momx := (TEngineRandomRoutines.P_Random - 128) * 64;
    LMo.momy := (TEngineRandomRoutines.P_Random - 128) * 64;
    LMo.floorclip := 6 * FRACUNIT;
  end;
  LY := AActor.y + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  LX := AActor.x + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, AActor.floorz + FRACUNIT, Ord(MT_SERPENT_GIB3));
  if Assigned(LMo) then
  begin
    LMo.momx := (TEngineRandomRoutines.P_Random - 128) * 64;
    LMo.momy := (TEngineRandomRoutines.P_Random - 128) * 64;
    LMo.floorclip := 6 * FRACUNIT;
  end;
end;

//==============================================================================
//
// A_FloatGib
//
//==============================================================================
class procedure THexenMonsterActions.A_FloatGib(AActor: Pmobj_t);
begin
  AActor.floorclip := AActor.floorclip - FRACUNIT;
end;

//==============================================================================
//
// A_SinkGib
//
//==============================================================================
class procedure THexenMonsterActions.A_SinkGib(AActor: Pmobj_t);
begin
  AActor.floorclip := AActor.floorclip + FRACUNIT;
end;

//==============================================================================
//
// A_DelayGib
//
//==============================================================================
class procedure THexenMonsterActions.A_DelayGib(AActor: Pmobj_t);
begin
  AActor.tics := AActor.tics - TEngineRandomRoutines.P_Random div 4;
end;

//==============================================================================
//
// A_SerpentHeadCheck
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentHeadCheck(AActor: Pmobj_t);
begin
  if AActor.z <= AActor.floorz then
  begin
    if TMobjBaseRoutines.P_GetThingFloorType(AActor) >= FLOOR_LIQUID then
    begin
      TMobjBaseRoutines.P_HitFloor(AActor);
      TMobjBaseRoutines.P_SetMobjState(AActor, S_NULL);
    end
    else
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, S_SERPENT_HEAD_X1);
    end;
  end;
end;

//==============================================================================
//
// A_CentaurAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_CentaurAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineRandomRoutines.P_Random mod 7 + 3);
end;

//==============================================================================
//
// A_CentaurAttack2
//
//==============================================================================
class procedure THexenMonsterActions.A_CentaurAttack2(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_CENTAUR_FX));
  TSoundRoutines.S_StartSound(AActor, Ord(SFX_CENTAURLEADER_ATTACK));
end;

//==============================================================================
//
// A_CentaurDropStuff
//
//   Spawn shield/sword sprites when the centaur pulps
//
//==============================================================================
class procedure THexenMonsterActions.A_CentaurDropStuff(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAngle: angle_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_CENTAUR_SHIELD));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle + ANG90;
    LMo.momz := FRACUNIT * 8 + (TEngineRandomRoutines.P_Random * 1024);
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random - 128) * 2048 + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random - 128) * 2048 + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_CENTAUR_SWORD));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle - ANG90;
    LMo.momz := FRACUNIT * 8 + (TEngineRandomRoutines.P_Random * 1024);
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random - 128) * 2048 + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random - 128) * 2048 + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
end;

//==============================================================================
//
// A_CentaurDefend
//
//==============================================================================
class procedure THexenMonsterActions.A_CentaurDefend(AActor: Pmobj_t);
begin
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) and (TEngineRandomRoutines.P_Random < 32) then
  begin
    TExtraRoutines.A_UnSetInvulnerable(AActor);
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.meleestate));
  end;
end;

//==============================================================================
//
// A_BishopAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TMobjSoundRoutines.A_AttackSound1(AActor);

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(4))
  else
    AActor.special1 := (TEngineRandomRoutines.P_Random and 3) + 5;
end;

//==============================================================================
//
// A_BishopAttack2
//
//    Spawns one of a string of bishop missiles
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopAttack2(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if (not Assigned(AActor.target)) or (AActor.special1 = 0) then
  begin
    AActor.special1 := 0;
    TMobjBaseRoutines.P_SetMobjState(AActor, S_BISHOP_WALK1);
    exit;
  end;

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_BISH_FX));
  if Assigned(LMo) then
  begin
    LMo.special1 := NativeInt(AActor.target);
    LMo.special2 := 16; // High word = x/y, Low word = z
  end;
  dec(AActor.special1);
end;

//==============================================================================
//
// A_BishopMissileWeave
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopMissileWeave(AActor: Pmobj_t);
var
  LNewX, LNewY: fixed_t;
  LWeaveXY, LWeaveZ: integer;
  LAngle: angle_t;
begin
  LWeaveXY := TEngineFixedRoutines.FixedInt(AActor.special2);
  LWeaveZ := AActor.special2 and $FFFF;
  LAngle := (AActor.angle + ANG90) shr ANGLETOFINESHIFT;
  LNewX := AActor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], FloatBobOffsets[LWeaveXY] * 2);
  LNewY := AActor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], FloatBobOffsets[LWeaveXY] * 2);
  LWeaveXY := (LWeaveXY + 2) and 63;
  LNewX := LNewX + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], FloatBobOffsets[LWeaveXY] * 2);
  LNewY := LNewY + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], FloatBobOffsets[LWeaveXY] * 2);
  TMapBaseRoutines.P_TryMove(AActor, LNewX, LNewY);
  AActor.z := AActor.z - FloatBobOffsets[LWeaveZ];
  LWeaveZ := (LWeaveZ + 2) and 63;
  AActor.z := AActor.z + FloatBobOffsets[LWeaveZ];
  AActor.special2 := LWeaveZ + (LWeaveXY * FRACUNIT);
end;

//==============================================================================
//
// A_BishopMissileSeek
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopMissileSeek(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SeekerMissile(AActor, ANG1 * 2, ANG1 * 3);
end;

//==============================================================================
//
// A_BishopDecide
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopDecide(AActor: Pmobj_t);
begin
  if TEngineRandomRoutines.P_Random >= 220 then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_BISHOP_BLUR1);
end;

//==============================================================================
//
// A_BishopDoBlur
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopDoBlur(AActor: Pmobj_t);
begin
  AActor.special1 := (TEngineRandomRoutines.P_Random and 3) + 3; // Random number of blurs
  if TEngineRandomRoutines.P_Random < 120 then
    TCommonMovementActions.P_ThrustMobj(AActor, AActor.angle + ANG90, 11 * FRACUNIT)
  else if TEngineRandomRoutines.P_Random > 125 then
    TCommonMovementActions.P_ThrustMobj(AActor, AActor.angle - ANG90, 11 * FRACUNIT)
  else // Thrust forward
    TCommonMovementActions.P_ThrustMobj(AActor, AActor.angle, 11 * FRACUNIT);
  TSoundRoutines.S_StartSound(AActor, Ord(SFX_BISHOP_BLUR));
end;

//==============================================================================
//
// A_BishopSpawnBlur
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopSpawnBlur(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  dec(AActor.special1);
  if AActor.special1 = 0 then
  begin
    AActor.momx := 0;
    AActor.momy := 0;
    if TEngineRandomRoutines.P_Random > 96 then
      TMobjBaseRoutines.P_SetMobjState(AActor, S_BISHOP_WALK1)
    else
      TMobjBaseRoutines.P_SetMobjState(AActor, S_BISHOP_ATK1);
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_BISHOPBLUR));
  if Assigned(LMo) then
    LMo.angle := AActor.angle;
end;

//==============================================================================
//
// A_BishopChase
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopChase(AActor: Pmobj_t);
begin
  AActor.z := AActor.z - TDelphiRoutines._SHR1(FloatBobOffsets[AActor.special2]);
  AActor.special2 := (AActor.special2 + 4) and 63;
  AActor.z := AActor.z + TDelphiRoutines._SHR1(FloatBobOffsets[AActor.special2]);
end;

//==============================================================================
//
// A_BishopPuff
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopPuff(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 40 * FRACUNIT, Ord(MT_BISHOP_PUFF));
  if Assigned(LMo) then
    LMo.momz := FRACUNIT div 2;
end;

//==============================================================================
//
// A_BishopPainBlur
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopPainBlur(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LX, LY, LZ: fixed_t;
begin
  if TEngineRandomRoutines.P_Random < 64 then
  begin
    TMobjBaseRoutines.P_SetMobjState(AActor, S_BISHOP_BLUR1);
    exit;
  end;

  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LZ := AActor.z + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $800;
  LY := AActor.y + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $1000;
  LX := AActor.x + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $1000;
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_BISHOPPAINBLUR));
  if Assigned(LMo) then
    LMo.angle := AActor.angle;
end;

//==============================================================================
//
// DragonSeek
//
//==============================================================================
class procedure THexenMonsterActions.DragonSeek(AActor: Pmobj_t; AThresh: angle_t; ATurnMax: angle_t);
var
  LDir: integer;
  LDist: integer;
  LDelta: angle_t;
  LAngle: angle_t;
  LTarget: Pmobj_t;
  LSearch: integer;
  LI: integer;
  LBestArg: integer;
  LBestAngle: angle_t;
  LAngleToSpot, LAngleToTarget: angle_t;
  LMo: Pmobj_t;
  LOldTarget: Pmobj_t;
  LTangle: angle_t;
begin
  LTarget := Pmobj_t(AActor.special1);
  if not Assigned(LTarget) then
    exit;

  LDir := TCommonMovementActions.P_FaceMobj(AActor, LTarget, LDelta);
  if LDelta > AThresh then
  begin
    LDelta := TDelphiRoutines._SHR1(LDelta);
    if LDelta > ATurnMax then
      LDelta := ATurnMax;
  end;
  if LDir <> 0 then
  begin // Turn clockwise
    AActor.angle := AActor.angle + LDelta;
  end
  else
  begin // Turn counter clockwise
    AActor.angle := AActor.angle - LDelta;
  end;
  LAngle := AActor.angle shr ANGLETOFINESHIFT;
  AActor.momx := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finecosine[LAngle]);
  AActor.momy := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finesine[LAngle]);
  if (AActor.z + AActor.height < LTarget.z) or
     (LTarget.z + LTarget.height < AActor.z) then
  begin
    LDist := TMapUtilRoutines.P_AproxDistance(LTarget.x - AActor.x, LTarget.y - AActor.y);
    LDist := LDist div AActor.info.speed;
    if LDist < 1 then
      LDist := 1;
    AActor.momz := (LTarget.z - AActor.z) div LDist;
  end
  else
  begin
    LDist := TMapUtilRoutines.P_AproxDistance(LTarget.x - AActor.x, LTarget.y - AActor.y);
    LDist := LDist div AActor.info.speed;
  end;
  if (LTarget.flags and MF_SHOOTABLE <> 0) and (TEngineRandomRoutines.P_Random < 64) then
  begin // attack the destination mobj if it's attackable
    LTangle := AActor.angle - TRendererMain.R_PointToAngle2(AActor.x, AActor.y, LTarget.x, LTarget.y);
    if (LTangle < ANG45 div 2) or (LTangle > ANGLE_MAX - ANG45 div 2) then
    begin
      LOldTarget := AActor.target;
      AActor.target := LTarget;
      if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
      begin
        TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(10));
        TSoundRoutines.S_StartSound(AActor, Ord(SFX_DRAGON_ATTACK));
      end
      else if (TEngineRandomRoutines.P_Random < 128) and P_CheckMissileRange(AActor) then
      begin
        TMobjBaseRoutines.P_SpawnMissile(AActor, LTarget, Ord(MT_DRAGON_FX));
        TSoundRoutines.S_StartSound(AActor, Ord(SFX_DRAGON_ATTACK));
      end;
      AActor.target := LOldTarget;
    end;
  end;
  if LDist < 4 then
  begin // Hit the target thing
    if (Assigned(AActor.target)) and (TEngineRandomRoutines.P_Random < 200) then
    begin
      LBestArg := -1;
      LBestAngle := ANGLE_MAX;
      LAngleToTarget := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, AActor.target.x, AActor.target.y);
      for LI := 0 to 4 do
      begin
        if LTarget.args[LI] = 0 then
          continue;

        LSearch := -1;
        LMo := P_FindMobjFromTID(LTarget.args[LI], @LSearch);
        LAngleToSpot := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, LMo.x, LMo.y);
        LTangle := LAngleToSpot - LAngleToTarget;
        if (LTangle < LBestAngle) or (LTangle > ANGLE_MAX - LBestAngle) then
        begin
          LBestAngle := LTangle; // JVAL SOS
          LBestArg := LI;
        end;
      end;
      if LBestArg <> -1 then
      begin
        LSearch := -1;
        AActor.special1 := NativeInt(P_FindMobjFromTID(LTarget.args[LBestArg], @LSearch));
      end;
    end
    else
    begin
      repeat
        LI := TDelphiRoutines._SHR2(TEngineRandomRoutines.P_Random) mod 5;
      until LTarget.args[LI] <> 0;
      LSearch := -1;
      AActor.special1 := NativeInt(P_FindMobjFromTID(LTarget.args[LI], @LSearch));
    end;
  end;
end;

//==============================================================================
//
// A_DragonInitFlight
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonInitFlight(AActor: Pmobj_t);
var
  LSearch: integer;
begin
  LSearch := -1;
  repeat  // find the first tid identical to the dragon's tid
    AActor.special1 := NativeInt(P_FindMobjFromTID(AActor.tid, @LSearch));
    if LSearch = -1 then
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.spawnstate));
      exit;
    end;
  until AActor.special1 <> NativeInt(AActor);
  TMobjRoutines.P_RemoveMobjFromTIDList(AActor);
end;

//==============================================================================
//
// A_DragonFlight
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonFlight(AActor: Pmobj_t);
var
  LAngle: angle_t;
  LTangle: angle_t;
  LAngbool: boolean;
begin
  DragonSeek(AActor, 4 * ANG1, 8 * ANG1);
  if Assigned(AActor.target) then
  begin
    if AActor.target.flags and MF_SHOOTABLE <> 0 then
    begin // target died
      AActor.target := nil;
      exit;
    end;
    LAngle := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, AActor.target.x, AActor.target.y);
    LTangle := AActor.angle - LAngle;
    LAngbool := (LTangle < ANG45 div 2) or (LTangle > ANGLE_MAX - ANG45 div 2);
    if LAngbool and TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    begin
      TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(8));
      TSoundRoutines.S_StartSound(AActor, Ord(SFX_DRAGON_ATTACK));
    end
    else
    begin
      LAngbool := (LTangle <= ANG1 * 20) or (LTangle >= ANGLE_MAX - ANG1 * 20);
      if LAngbool then
      begin
        if TFriendRoutines.P_BothFriends(AActor, AActor.target) then
        begin
          AActor.target := nil;
          exit;
        end;
        TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.missilestate));
        TSoundRoutines.S_StartSound(AActor, Ord(SFX_DRAGON_ATTACK));
      end;
    end;
  end
  else
    TEnemyBaseRoutines.P_LookForTargets(AActor, true);
end;

//==============================================================================
//
// A_DragonFlap
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonFlap(AActor: Pmobj_t);
begin
  A_DragonFlight(AActor);
  if TEngineRandomRoutines.P_Random < 240 then
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_DRAGON_WINGFLAP))
  else
    TMobjSoundRoutines.A_ActiveSound1(AActor)
end;

//==============================================================================
//
// A_DragonAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonAttack(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_DRAGON_FX));
end;

//==============================================================================
//
// A_DragonFX2
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonFX2(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LI: integer;
  LDelay: integer;
  LX, LY, LZ: fixed_t;
begin
  LDelay := 16 + TDelphiRoutines._SHR3(TEngineRandomRoutines.P_Random);
  for LI := 1 + (TEngineRandomRoutines.P_Random and 3) downto 0 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := AActor.z + (TEngineRandomRoutines.P_Random - 128) * $1000;
    LY := AActor.y + (TEngineRandomRoutines.P_Random - 128) * $4000;
    LX := AActor.x + (TEngineRandomRoutines.P_Random - 128) * $4000;
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_DRAGON_FX2));
    if Assigned(LMo) then
    begin
      LMo.tics := LDelay + (TEngineRandomRoutines.P_Random and 3) * LI * 2;
      LMo.target := AActor.target;
    end;
  end;
end;

//==============================================================================
//
// A_DragonPain
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonPain(AActor: Pmobj_t);
begin
  A_Pain(AActor);
  if AActor.special1 = 0 then // no destination spot yet
    TMobjBaseRoutines.P_SetMobjState(AActor, S_DRAGON_INIT);
end;

//==============================================================================
//
// A_DragonCheckCrash
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonCheckCrash(AActor: Pmobj_t);
begin
  if AActor.z <= AActor.floorz then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_DRAGON_CRASH1);
end;

//----------------------------------------------------------------------------
// Demon AI
//----------------------------------------------------------------------------

//==============================================================================
//
// A_DemonAttack1 (melee)
//
//==============================================================================
class procedure THexenMonsterActions.A_DemonAttack1(AActor: Pmobj_t);
begin
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(2));
end;

//==============================================================================
//
// A_DemonAttack2 (missile)
//
//==============================================================================
class procedure THexenMonsterActions.A_DemonAttack2(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LFireBall: integer;
begin
  if AActor._type = Ord(MT_DEMON) then
    LFireBall := Ord(MT_DEMONFX1)
  else
    LFireBall := Ord(MT_DEMON2FX1);
  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, LFireBall);
  if Assigned(LMo) then
  begin
    LMo.z := LMo.z + 30 * FRACUNIT;
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_DEMON_MISSILE_FIRE));
  end;
end;

//==============================================================================
//
// A_DemonDeath
//
//==============================================================================
class procedure THexenMonsterActions.A_DemonDeath(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAngle: angle_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_DEMONCHUNK1));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle + ANG90;
    LMo.momz := 8 * FRACUNIT;
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_DEMONCHUNK2));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle - ANG90;
    LMo.momz := 8 * FRACUNIT;
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_DEMONCHUNK3));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle - ANG90;
    LMo.momz := 8 * FRACUNIT;
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_DEMONCHUNK4));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle - ANG90;
    LMo.momz := 8 * FRACUNIT;
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT,
      TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT,
      TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_DEMONCHUNK5));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle - ANG90;
    LMo.momz := 8 * FRACUNIT;
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
end;

//==============================================================================
//
// A_Demon2Death
//
//==============================================================================
class procedure THexenMonsterActions.A_Demon2Death(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAngle: angle_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_DEMON2CHUNK1));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle + ANG90;
    LMo.momz := 8 * FRACUNIT;
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_DEMON2CHUNK2));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle - ANG90;
    LMo.momz := 8 * FRACUNIT;
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_DEMON2CHUNK3));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle - ANG90;
    LMo.momz := 8 * FRACUNIT;
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_DEMON2CHUNK4));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle - ANG90;
    LMo.momz := 8 * FRACUNIT;
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 45 * FRACUNIT, Ord(MT_DEMON2CHUNK5));
  if Assigned(LMo) then
  begin
    LAngle := AActor.angle - ANG90;
    LMo.momz := 8 * FRACUNIT;
    LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
    LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
    LMo.target := AActor;
  end;
end;

//==============================================================================
//
// A_SinkMobj
// Sink a mobj incrementally into the floor
//
//==============================================================================
class function THexenMonsterActions.A_SinkMobj(AActor: Pmobj_t): boolean;
begin
  if AActor.floorclip <  AActor.info.height then
  begin
    case AActor._type of
      Ord(MT_THRUSTFLOOR_DOWN),
      Ord(MT_THRUSTFLOOR_UP):
        AActor.floorclip := AActor.floorclip + 6 * FRACUNIT;
    else
      AActor.floorclip := AActor.floorclip + FRACUNIT;
    end;
    result := false;
    exit;
  end;

  result := true;
end;

//==============================================================================
//
// A_RaiseMobj
// Raise a mobj incrementally from the floor to
//
//==============================================================================
class function THexenMonsterActions.A_RaiseMobj(AActor: Pmobj_t): boolean;
begin
  result := true;
  // Raise a mobj from the ground
  if AActor.floorclip > 0 then
  begin
    case AActor._type of
      Ord(MT_WRAITHB):
        AActor.floorclip := AActor.floorclip - 2 * FRACUNIT;
      Ord(MT_THRUSTFLOOR_DOWN),
      Ord(MT_THRUSTFLOOR_UP):
        AActor.floorclip := AActor.floorclip - AActor.special2 * FRACUNIT;
    else
      AActor.floorclip := AActor.floorclip - 2 * FRACUNIT;
    end;
    if AActor.floorclip <= 0 then
    begin
      AActor.floorclip := 0;
    end
    else
    begin
      result := false;
    end;
  end;
end;

//----------------------------------------------------------------------------
// Wraith Variables
//
//  special1        Internal index into floatbob
//  special2
//----------------------------------------------------------------------------

//==============================================================================
//
// A_WraithInit
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithInit(AActor: Pmobj_t);
begin
  AActor.z := AActor.z + 48 * FRACUNIT;
  AActor.special1 := 0;      // index into floatbob
end;

//==============================================================================
//
// A_WraithRaiseInit
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithRaiseInit(AActor: Pmobj_t);
begin
  AActor.flags2 := AActor.flags2 and not MF2_DONTDRAW;
  AActor.flags2 := AActor.flags2 and not MF2_NONSHOOTABLE;
  AActor.flags := AActor.flags or MF_SHOOTABLE or MF_SOLID;
  AActor.floorclip := AActor.info.height;
end;

//==============================================================================
//
// A_WraithRaise
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithRaise(AActor: Pmobj_t);
begin
  if A_RaiseMobj(AActor) then
  begin
    // Reached it's target height
    TMobjBaseRoutines.P_SetMobjState(AActor, S_WRAITH_CHASE1);
  end;

  THexenActions.P_SpawnDirt(AActor, AActor.radius);
end;

//==============================================================================
//
// A_WraithMelee
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithMelee(AActor: Pmobj_t);
var
  LAmount: integer;
begin
  // Steal health from target and give to player
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) and (TEngineRandomRoutines.P_Random < 220) then
  begin
    LAmount := TEngineMapBlockRoutines.HITDICE(2);
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LAmount);
    AActor.health := AActor.health + LAmount;
  end;
end;

//==============================================================================
//
// A_WraithMissile
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithMissile(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_WRAITHFX1));
  if Assigned(LMo) then
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_WRAITH_MISSILE_FIRE));
end;

//==============================================================================
//
// A_WraithFX2 - spawns sparkle tail of missile
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithFX2(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAngle: angle_t;
  LI: integer;
begin
  for LI := 0 to 1 do
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_WRAITHFX2));
    if Assigned(LMo) then
    begin
      if TEngineRandomRoutines.P_Random < 128 then
         LAngle := AActor.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random, 22)
      else
         LAngle := AActor.angle - TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random, 22);
      LMo.momz := 0;
      LMo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 128) + FRACUNIT, TEngineTableRoutines.finecosine[LAngle shr ANGLETOFINESHIFT]);
      LMo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 128) + FRACUNIT, TEngineTableRoutines.finesine[LAngle shr ANGLETOFINESHIFT]);
      LMo.target := AActor;
      LMo.floorclip := 10 * FRACUNIT;
    end;
  end;
end;

//==============================================================================
// A_WraithFX3
//
// Spawn an FX3 around the actor during attacks
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithFX3(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LNumdropped: integer;
  LI: integer;
begin
  LNumdropped := TEngineRandomRoutines.P_Random mod 15;
  for LI := 0 to LNumdropped - 1 do
  begin
      LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_WRAITHFX3));
      if Assigned(LMo) then
      begin
        LMo.x := LMo.x + (TEngineRandomRoutines.P_Random - 128) * 2048;
        LMo.y := LMo.y + (TEngineRandomRoutines.P_Random - 128) * 2048;
        LMo.z := LMo.z + (TEngineRandomRoutines.P_Random * 1024);
        LMo.target := AActor;
      end;
  end;
end;

//==============================================================================
// A_WraithFX4
//
// Spawn an FX4 during movement
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithFX4(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LChance: integer;
  LSpawn4, LSpawn5: boolean;
begin
  LChance := TEngineRandomRoutines.P_Random;
  if LChance < 10 then
  begin
    LSpawn4 := true;
    LSpawn5 := false;
  end
  else if LChance < 20 then
  begin
    LSpawn4 := false;
    LSpawn5 := true;
  end
  else if LChance < 25 then
  begin
    LSpawn4 := true;
    LSpawn5 := true;
  end
  else
  begin
    LSpawn4 := false;
    LSpawn5 := false;
  end;

  if LSpawn4 then
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_WRAITHFX4));
    if Assigned(LMo) then
    begin
      LMo.x := LMo.x + (TEngineRandomRoutines.P_Random - 128) * $1000;
      LMo.y := LMo.y + (TEngineRandomRoutines.P_Random - 128) * $1000;
      LMo.z := LMo.z + (TEngineRandomRoutines.P_Random * 1024);
      LMo.target := AActor;
    end;
  end;

  if LSpawn5 then
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_WRAITHFX5));
    if Assigned(LMo) then
    begin
      LMo.x := LMo.x + (TEngineRandomRoutines.P_Random - 128) * 2048;
      LMo.y := LMo.y + (TEngineRandomRoutines.P_Random - 128) * 2048;
      LMo.z := LMo.z + (TEngineRandomRoutines.P_Random * 1024);
      LMo.target := AActor;
    end;
  end;
end;

//==============================================================================
//
// A_WraithLook
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithLook(AActor: Pmobj_t);
begin
//  A_WraithFX4(actor);    // too expensive
  A_Look(AActor);
end;

//==============================================================================
//
// A_WraithChase
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithChase(AActor: Pmobj_t);
var
  LWeaveindex: integer;
begin
  LWeaveindex := AActor.special1;
  AActor.z := AActor.z + FloatBobOffsets[LWeaveindex];
  AActor.special1 := (LWeaveindex + 2) and 63;
//  if actor.floorclip > 0 then
//  begin
//    P_SetMobjState(actor, S_WRAITH_RAISE2);
//    exit;
//  end;
  TMonsterBaseActions.A_Chase(AActor);
  A_WraithFX4(AActor);
end;

//----------------------------------------------------------------------------
// Ettin AI
//----------------------------------------------------------------------------

//==============================================================================
//
// A_EttinAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_EttinAttack(AActor: Pmobj_t);
begin
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(2));
end;

//==============================================================================
//
// A_DropMace
//
//==============================================================================
class procedure THexenMonsterActions.A_DropMace(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + TDelphiRoutines._SHR1(AActor.height), Ord(MT_ETTIN_MACE));
  if Assigned(LMo) then
  begin
    LMo.momx := (TEngineRandomRoutines.P_Random - 128) * 2048;
    LMo.momy := (TEngineRandomRoutines.P_Random - 128) * 2048;
    LMo.momz := FRACUNIT * 10+(TEngineRandomRoutines.P_Random * 1024);
    LMo.target := AActor;
  end;
end;

//==============================================================================
// A_FiredSpawnRock
//
//----------------------------------------------------------------------------
// Fire Demon AI
//
// special1      index into floatbob
// special2      whether strafing or not
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenMonsterActions.A_FiredSpawnRock(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LX, LY, LZ: integer;
  LRtype: integer;
begin
  case TEngineRandomRoutines.P_Random mod 5 of
    0: LRtype := Ord(MT_FIREDEMON_FX1);
    1: LRtype := Ord(MT_FIREDEMON_FX2);
    2: LRtype := Ord(MT_FIREDEMON_FX3);
    3: LRtype := Ord(MT_FIREDEMON_FX4);
  else
    LRtype := Ord(MT_FIREDEMON_FX5);
  end;

  LX := AActor.x + (TEngineRandomRoutines.P_Random - 128) * $1000;
  LY := AActor.y + (TEngineRandomRoutines.P_Random - 128) * $1000;
  LZ := AActor.z + (TEngineRandomRoutines.P_Random) * 2048;
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LRtype);
  if Assigned(LMo) then
  begin
    LMo.target := AActor;
    LMo.momx := (TEngineRandomRoutines.P_Random - 128) * 1024;
    LMo.momy := (TEngineRandomRoutines.P_Random - 128) * 1024;
    LMo.momz := TEngineRandomRoutines.P_Random * 1024;
    LMo.special1 := 2;    // Number bounces
  end;

  // Initialize fire demon
  AActor.special2 := 0;
  AActor.flags := AActor.flags and not MF_JUSTATTACKED;
end;

//==============================================================================
//
// A_FiredRocks
//
//==============================================================================
class procedure THexenMonsterActions.A_FiredRocks(AActor: Pmobj_t);
begin
  A_FiredSpawnRock(AActor);
  A_FiredSpawnRock(AActor);
  A_FiredSpawnRock(AActor);
  A_FiredSpawnRock(AActor);
  A_FiredSpawnRock(AActor);
end;

//==============================================================================
//
// A_FiredAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_FiredAttack(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_FIREDEMON_FX6));
  if Assigned(LMo) then
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_FIRED_ATTACK));
end;

//==============================================================================
//
// A_SmBounce
//
//==============================================================================
class procedure THexenMonsterActions.A_SmBounce(AActor: Pmobj_t);
begin
  // give some more momentum (x,y,&z)
  AActor.z := AActor.floorz + FRACUNIT;
  AActor.momz := (2 * FRACUNIT) + (TEngineRandomRoutines.P_Random * 1024);
  AActor.momx := (TEngineRandomRoutines.P_Random mod 3) * FRACUNIT;
  AActor.momy := (TEngineRandomRoutines.P_Random mod 3) * FRACUNIT;
end;

const
  FIREDEMON_ATTACK_RANGE = 64 * 8 * FRACUNIT;

//==============================================================================
//
// A_FiredChase
//
//==============================================================================
class procedure THexenMonsterActions.A_FiredChase(AActor: Pmobj_t);
var
  LWeaveindex: integer;
  LTarget: Pmobj_t;
  LAng: angle_t;
  LDist: fixed_t;
begin
  LWeaveindex := AActor.special1;
  LTarget := AActor.target;

  if AActor.reactiontime > 0 then
    dec(AActor.reactiontime);
  if AActor.threshold > 0 then
    dec(AActor.threshold);

  // Float up and down
  AActor.z := AActor.z + FloatBobOffsets[LWeaveindex];
  AActor.special1 := (LWeaveindex + 2) and 63;

  // Insure it stays above certain height
  if AActor.z < AActor.floorz + (64 * FRACUNIT) then
    AActor.z := AActor.z + 2 * FRACUNIT;

  if (not Assigned(LTarget)) or (AActor.target.flags and MF_SHOOTABLE = 0) then
  begin  // Invalid target
    TEnemyBaseRoutines.P_LookForTargets(AActor, true);
    exit;
  end;

  // Strafe
  if AActor.special2 > 0 then
  begin
    dec(AActor.special2);
  end
  else
  begin
    AActor.special2 := 0;
    AActor.momx := 0;
    AActor.momy := 0;
    LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - LTarget.x, AActor.y - LTarget.y);
    if LDist < FIREDEMON_ATTACK_RANGE then
    begin
      if TEngineRandomRoutines.P_Random < 30 then
      begin
        LAng := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, LTarget.x, LTarget.y);
        if TEngineRandomRoutines.P_Random < 128 then
          LAng := LAng + ANG90
        else
          LAng := LAng - ANG90;
        LAng := LAng shr ANGLETOFINESHIFT;
        AActor.momx := TEngineFixedRoutines.FixedMul(8 * FRACUNIT, TEngineTableRoutines.finecosine[LAng]);
        AActor.momy := TEngineFixedRoutines.FixedMul(8 * FRACUNIT, TEngineTableRoutines.finesine[LAng]);
        AActor.special2 := 3;    // strafe time
      end;
    end;
  end;

  FaceMovementDirection(AActor);

  // Normal movement
  if AActor.special2 = 0 then
  begin
    dec(AActor.movecount);
    if (AActor.movecount < 0) or not TEnemyBaseRoutines.P_Move(AActor) then
      TEnemyBaseRoutines.P_NewChaseDir(AActor);
  end;

  // Do missile attack
  if AActor.flags and MF_JUSTATTACKED = 0 then
  begin
    if P_CheckMissileRange(AActor) and (TEngineRandomRoutines.P_Random < 20) then
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.missilestate));
      AActor.flags := AActor.flags or MF_JUSTATTACKED;
      exit;
    end;
  end
  else
    AActor.flags := AActor.flags and not MF_JUSTATTACKED;

  // make active sound
  if TEngineRandomRoutines.P_Random < 3 then
    TMobjSoundRoutines.A_ActiveSound1(AActor);
end;

//==============================================================================
//
// A_FiredSplotch
//
//==============================================================================
class procedure THexenMonsterActions.A_FiredSplotch(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x,AActor.y,AActor.z, Ord(MT_FIREDEMON_SPLOTCH1));
  if Assigned(LMo) then
  begin
    LMo.momx := (TEngineRandomRoutines.P_Random - 128) * 2048;
    LMo.momy := (TEngineRandomRoutines.P_Random - 128) * 2048;
    LMo.momz := FRACUNIT * 3 + (TEngineRandomRoutines.P_Random * 1024);
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_FIREDEMON_SPLOTCH2));
  if Assigned(LMo) then
  begin
    LMo.momx := (TEngineRandomRoutines.P_Random - 128) * 2048;
    LMo.momy := (TEngineRandomRoutines.P_Random - 128) * 2048;
    LMo.momz := FRACUNIT * 3 + (TEngineRandomRoutines.P_Random * 1024);
  end;
end;

//==============================================================================
//
// A_IceGuyLook
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyLook(AActor: Pmobj_t);
var
  LDist: fixed_t;
  LAn: fixed_t;
begin
  A_Look(AActor);
  if TEngineRandomRoutines.P_Random < 64 then
  begin
    LDist := TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * AActor.radius);
    LAn := (AActor.angle + ANG90) shr ANGLETOFINESHIFT;

    TMobjBaseRoutines.P_SpawnMobj(AActor.x + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finecosine[LAn]),
                AActor.y + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finesine[LAn]),
                AActor.z + 60 * FRACUNIT,
                Ord(MT_ICEGUY_WISP1) + (TEngineRandomRoutines.P_Random and 1));
  end;
end;

//==============================================================================
//
// A_IceGuyChase
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyChase(AActor: Pmobj_t);
var
  LDist: fixed_t;
  LAn: fixed_t;
  LMo: Pmobj_t;
begin
  TMonsterBaseActions.A_Chase(AActor);
  if TEngineRandomRoutines.P_Random < 128 then
  begin
    LDist := TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * AActor.radius);
    LAn := (AActor.angle + ANG90) shr ANGLETOFINESHIFT;

    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finecosine[LAn]),
                      AActor.y + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finesine[LAn]),
                      AActor.z + 60 * FRACUNIT,
                      Ord(MT_ICEGUY_WISP1) + (TEngineRandomRoutines.P_Random and 1));
    if Assigned(LMo) then
    begin
      LMo.momx := AActor.momx;
      LMo.momy := AActor.momy;
      LMo.momz := AActor.momz;
      LMo.target := AActor;
    end;
  end;
end;

//==============================================================================
//
// A_IceGuyAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyAttack(AActor: Pmobj_t);
var
  LAn: fixed_t;
begin
  if not Assigned(AActor.target) then
    exit;

  LAn := (AActor.angle + ANG90) shr ANGLETOFINESHIFT;
  TMobjBaseRoutines.P_SpawnMissileXYZ(AActor.x + TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(AActor.radius), TEngineTableRoutines.finecosine[LAn]),
                    AActor.y + TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(AActor.radius), TEngineTableRoutines.finesine[LAn]),
                    AActor.z + 40 * FRACUNIT,
                    AActor, AActor.target,
                    Ord(MT_ICEGUY_FX));

  LAn := (AActor.angle - ANG90) shr ANGLETOFINESHIFT;
  TMobjBaseRoutines.P_SpawnMissileXYZ(AActor.x + TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(AActor.radius), TEngineTableRoutines.finecosine[LAn]),
                    AActor.y + TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(AActor.radius), TEngineTableRoutines.finesine[LAn]),
                    AActor.z + 40 * FRACUNIT,
                    AActor, AActor.target,
                    Ord(MT_ICEGUY_FX));

  TMobjSoundRoutines.A_AttackSound1(AActor);
end;

//==============================================================================
//
// A_IceGuyMissilePuff
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyMissilePuff(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 2 * FRACUNIT, Ord(MT_ICEFX_PUFF));
end;

//==============================================================================
//
// A_IceGuyDie
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyDie(AActor: Pmobj_t);
begin
  AActor.momx := 0;
  AActor.momy := 0;
  AActor.momz := 0;
  AActor.height := AActor.height * 4;
  A_FreezeDeathChunks(AActor);
end;

//==============================================================================
//
// A_IceGuyMissileExplode
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyMissileExplode(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LI: integer;
begin
  for LI := 0 to 7 do
  begin
    LMo := TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_ICEGUY_FX2), LI * ANG45,  -19661);
    if Assigned(LMo) then
      LMo.target := AActor.target;
  end;
end;

//----------------------------------------------------------------------------
//
//  Sorcerer stuff
//
// Sorcerer Variables
//    special1    Angle of ball 1 (all others relative to that)
//    special2    which ball to stop at in stop mode (MT_???)
//    args[0]      Denfense time
//    args[1]      Number of full rotations since stopping mode
//    args[2]      Target orbit speed for acceleration/deceleration
//    args[3]      Movement mode (see SORC_ macros)
//    args[4]      Current ball orbit speed
//  Sorcerer Ball Variables
//    special1    Previous angle of ball (for woosh)
//    special2    Countdown of rapid fire (FX4)
//    args[0]      If set, don't play the bounce sound when bouncing
//----------------------------------------------------------------------------

const
  SORCBALL_INITIAL_SPEED = 7;
  SORCBALL_TERMINAL_SPEED = 25;
  SORCBALL_SPEED_ROTATIONS = 5;
  SORC_DEFENSE_TIME = 255;
  SORC_DEFENSE_HEIGHT = 45;
  BOUNCE_TIME_UNIT = (TICRATE div 2);
  SORCFX4_RAPIDFIRE_TIME = (6 * 3);    // 3 seconds
  SORCFX4_SPREAD_ANGLE = 20;

  SORC_DECELERATE = 0;
  SORC_ACCELERATE = 1;
  SORC_STOPPING = 2;
  SORC_FIRESPELL = 3;
  SORC_STOPPED = 4;
  SORC_NORMAL = 5;
  SORC_FIRING_SPELL = 6;

  BALL1_ANGLEOFFSET = 0;
  BALL2_ANGLEOFFSET = $55555555;
  BALL3_ANGLEOFFSET = $AAAAAAAA;

//procedure A_SorcBallOrbit(actor: Pmobj_t);
//procedure A_SorcSpinBalls(actor: Pmobj_t);
//procedure A_SpeedBalls(actor: Pmobj_t);
//procedure A_SlowBalls(actor: Pmobj_t);
//procedure A_StopBalls(actor: Pmobj_t);
//procedure A_AccelBalls(actor: Pmobj_t);
//procedure A_DecelBalls(actor: Pmobj_t);
//procedure A_SorcBossAttack(actor: Pmobj_t);
//procedure A_SpawnFizzle(actor: Pmobj_t);
//procedure A_CastSorcererSpell(actor: Pmobj_t);
//procedure A_SorcUpdateBallAngle(actor: Pmobj_t);
//procedure A_BounceCheck(actor: Pmobj_t);
//procedure A_SorcFX1Seek(actor: Pmobj_t);
//procedure A_SorcOffense1(actor: Pmobj_t);
//procedure A_SorcOffense2(actor: Pmobj_t);
// Spawn spinning balls above head - actor is sorcerer
//
//==============================================================================

//==============================================================================
//
// A_SorcSpinBalls
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcSpinBalls(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LZ: fixed_t;
begin
  A_SlowBalls(AActor);
  AActor.args[0] := 0;                  // Currently no defense
  AActor.args[3] := SORC_NORMAL;
  AActor.args[4] := SORCBALL_INITIAL_SPEED;    // Initial orbit speed
  AActor.special1 := ANG1;
  LZ := AActor.z - AActor.floorclip + AActor.info.height;

  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, LZ, Ord(MT_SORCBALL1));
  if Assigned(LMo) then
  begin
    LMo.target := AActor;
    LMo.special2 := SORCFX4_RAPIDFIRE_TIME;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, LZ, Ord(MT_SORCBALL2));
  if Assigned(LMo) then
    LMo.target := AActor;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, LZ, Ord(MT_SORCBALL3));
  if Assigned(LMo) then
    LMo.target := AActor;
end;

//==============================================================================
//
// A_SorcBallOrbit
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcBallOrbit(AActor: Pmobj_t);
var
  LX, LY: integer;
  LAngle, LBaseangle: angle_t;
  LMode: integer;
  LParent: Pmobj_t;
  LDist: integer;
  LPrevangle: angle_t;
begin
  LMode := AActor.target.args[3];
  LParent := Pmobj_t(AActor.target);
  LDist := LParent.radius - (AActor.radius  * 2);
  LPrevangle := AActor.special1;
  if AActor.target.health <= 0 then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.painstate));

  LBaseangle := angle_t(LParent.special1);
  case AActor._type of
    Ord(MT_SORCBALL1):
      LAngle := LBaseangle + BALL1_ANGLEOFFSET;
    Ord(MT_SORCBALL2):
      LAngle := LBaseangle + BALL2_ANGLEOFFSET;
    Ord(MT_SORCBALL3):
      LAngle := LBaseangle + BALL3_ANGLEOFFSET;
  else
    begin
      I_Error('A_SorcBallOrbit(): corrupted sorcerer');
      LAngle := 0;
    end;
  end;
  AActor.angle := LAngle;
  LAngle := LAngle shr ANGLETOFINESHIFT;

  case LMode of
    SORC_NORMAL:        // Balls rotating normally
      A_SorcUpdateBallAngle(AActor);
    SORC_DECELERATE:    // Balls decelerating
      begin
        A_DecelBalls(AActor);
        A_SorcUpdateBallAngle(AActor);
      end;
    SORC_ACCELERATE:    // Balls accelerating
      begin
        A_AccelBalls(AActor);
        A_SorcUpdateBallAngle(AActor);
      end;
    SORC_STOPPING:      // Balls stopping
      begin
        if (LParent.special2 = AActor._type) and
           (LParent.args[1] > SORCBALL_SPEED_ROTATIONS) and
           (abs(LAngle - (LParent.angle shr ANGLETOFINESHIFT)) < (30 shl 5)) then
        begin
          // Can stop now
          AActor.target.args[3] := SORC_FIRESPELL;
          AActor.target.args[4] := 0;
          // Set angle so ball angle = sorcerer angle
          case AActor._type of
            Ord(MT_SORCBALL1):
              LParent.special1 := integer(LParent.angle - BALL1_ANGLEOFFSET);
            Ord(MT_SORCBALL2):
              LParent.special1 := integer(LParent.angle - BALL2_ANGLEOFFSET);
            Ord(MT_SORCBALL3):
              LParent.special1 := integer(LParent.angle - BALL3_ANGLEOFFSET);
          end;
        end
        else
          A_SorcUpdateBallAngle(AActor);
      end;
    SORC_FIRESPELL:      // Casting spell
      begin
        if LParent.special2 = AActor._type then
        begin
          // Put sorcerer into special throw spell anim
          if LParent.health > 0 then
            TMobjBaseRoutines.P_SetMobjStateNF(LParent, S_SORC_ATTACK1);

          if (AActor._type = Ord(MT_SORCBALL1)) and (TEngineRandomRoutines.P_Random < 200) then
          begin
            TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_SPELLCAST));
            AActor.special2 := SORCFX4_RAPIDFIRE_TIME;
            AActor.args[4] := 128;
            LParent.args[3] := SORC_FIRING_SPELL;
          end
          else
          begin
            A_CastSorcererSpell(AActor);
            LParent.args[3] := SORC_STOPPED;
          end;
        end;
      end;
    SORC_FIRING_SPELL:
      begin
        if LParent.special2 = AActor._type then
        begin
          dec(AActor.special2);
          if AActor.special2 <= 0 then
          begin
            // Done rapid firing
            LParent.args[3] := SORC_STOPPED;
            // Back to orbit balls
            if LParent.health > 0 then
              TMobjBaseRoutines.P_SetMobjStateNF(LParent, S_SORC_ATTACK4);
          end
          else
          begin
            // Do rapid fire spell
            A_SorcOffense2(AActor);
          end;
        end;
      end;
  end;

  if (LAngle < LPrevangle) and (LParent.args[4] = SORCBALL_TERMINAL_SPEED) then
  begin
    inc(LParent.args[1]);      // Bump rotation counter
    // Completed full rotation - make woosh sound
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_SORCERER_BALLWOOSH));
  end;
  AActor.special1 := LAngle;    // Set previous angle
  LX := LParent.x + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finecosine[LAngle]);
  LY := LParent.y + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finesine[LAngle]);
  AActor.x := LX;
  AActor.y := LY;
  AActor.z := LParent.z - LParent.floorclip + LParent.info.height;
end;

//==============================================================================
// A_SpeedBalls
//
// Set balls to speed mode - actor is sorcerer
//
//==============================================================================
class procedure THexenMonsterActions.A_SpeedBalls(AActor: Pmobj_t);
begin
  AActor.args[3] := SORC_ACCELERATE;        // speed mode
  AActor.args[2] := SORCBALL_TERMINAL_SPEED;    // target speed
end;

//==============================================================================
// A_SlowBalls
//
// Set balls to slow mode - actor is sorcerer
//
//==============================================================================
class procedure THexenMonsterActions.A_SlowBalls(AActor: Pmobj_t);
begin
  AActor.args[3] := SORC_DECELERATE;        // slow mode
  AActor.args[2] := SORCBALL_INITIAL_SPEED;    // target speed
end;

//==============================================================================
// A_StopBalls
//
// Instant stop when rotation gets to ball in special2
//    actor is sorcerer
//
//==============================================================================
class procedure THexenMonsterActions.A_StopBalls(AActor: Pmobj_t);
var
  LChance: integer;
begin
  LChance := TEngineRandomRoutines.P_Random;
  AActor.args[3] := SORC_STOPPING;        // stopping mode
  AActor.args[1] := 0;              // Reset rotation counter

  if (AActor.args[0] <= 0) and (LChance < 200) then
    AActor.special2 := Ord(MT_SORCBALL2)  // Blue
  else if (AActor.health < TDelphiRoutines._SHR1(AActor.info.spawnhealth)) and (LChance < 200) then
    AActor.special2 := Ord(MT_SORCBALL3)  // Green
  else
    AActor.special2 := Ord(MT_SORCBALL1); // Yellow
end;

//==============================================================================
// A_AccelBalls
//
// Increase ball orbit speed - actor is ball
//
//==============================================================================
class procedure THexenMonsterActions.A_AccelBalls(AActor: Pmobj_t);
var
  LSorc: Pmobj_t;
begin
  LSorc := AActor.target;
  if LSorc.args[4] < LSorc.args[2] then
  begin
    inc(LSorc.args[4]);
  end
  else
  begin
    LSorc.args[3] := SORC_NORMAL;
    if LSorc.args[4] >= SORCBALL_TERMINAL_SPEED then
    begin
      // Reached terminal velocity - stop balls
      A_StopBalls(LSorc);
    end;
  end;
end;

//==============================================================================
// A_DecelBalls
//
// Decrease ball orbit speed - actor is ball
//
//==============================================================================
class procedure THexenMonsterActions.A_DecelBalls(AActor: Pmobj_t);
var
  LSorc: Pmobj_t;
begin
  LSorc := AActor.target;
  if LSorc.args[4] > LSorc.args[2] then
  begin
    dec(LSorc.args[4]);
  end
  else
  begin
    LSorc.args[3] := SORC_NORMAL;
  end;
end;

//==============================================================================
// A_SorcUpdateBallAngle
//
// Update angle if first ball - actor is ball
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcUpdateBallAngle(AActor: Pmobj_t);
begin
  if AActor._type = Ord(MT_SORCBALL1) then
    AActor.target.special1 := AActor.target.special1 + ANG1 * AActor.target.args[4];
end;

//==============================================================================
// A_CastSorcererSpell
//
// actor is ball
//
//==============================================================================
class procedure THexenMonsterActions.A_CastSorcererSpell(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LSpell: integer;
  LAng_1, LAng_2: angle_t;
  LZ: fixed_t;
  LParent: Pmobj_t;
begin
  LSpell := AActor._type;
  LParent := AActor.target;

  TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_SPELLCAST));

  // Put sorcerer into throw spell animation
  if LParent.health > 0 then
    TMobjBaseRoutines.P_SetMobjStateNF(LParent, S_SORC_ATTACK4);

  case LSpell of
    Ord(MT_SORCBALL1):        // Offensive
      A_SorcOffense1(AActor);
    Ord(MT_SORCBALL2):        // Defensive
      begin
        LZ := LParent.z - LParent.floorclip + SORC_DEFENSE_HEIGHT * FRACUNIT;
        LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, LZ, Ord(MT_SORCFX2));
        LParent.flags2 := LParent.flags2 or MF2_INVULNERABLE;
        LParent.flags_ex := LParent.flags_ex or MF_EX_INVULNERABLE;
        LParent.flags2_ex := LParent.flags2_ex or MF2_EX_REFLECTIVE;
        LParent.args[0] := SORC_DEFENSE_TIME;
        if Assigned(LMo) then
          LMo.target := LParent;
      end;
    Ord(MT_SORCBALL3):        // Reinforcements
      begin
        LAng_1 := AActor.angle - ANG45;
        LAng_2 := AActor.angle + ANG45;
        if AActor.health < (AActor.info.spawnhealth div 3) then
        begin  // Spawn 2 at a time
          LMo := TMobjRoutines.P_SpawnMissileAngle(LParent, Ord(MT_SORCFX3), LAng_1, 4 * FRACUNIT);
          if Assigned(LMo) then
            LMo.target := LParent;
          LMo := TMobjRoutines.P_SpawnMissileAngle(LParent, Ord(MT_SORCFX3), LAng_2, 4 * FRACUNIT);
          if Assigned(LMo) then
            LMo.target := LParent;
        end
        else
        begin
          if TEngineRandomRoutines.P_Random < 128 then
            LAng_1 := LAng_2;
          LMo := TMobjRoutines.P_SpawnMissileAngle(LParent, Ord(MT_SORCFX3), LAng_1, 4 * FRACUNIT);
          if Assigned(LMo) then
            LMo.target := LParent;
        end;
      end;
  end;
end;

//==============================================================================
// A_SorcOffense1
//
// actor is ball
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcOffense1(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAng_1, LAng_2: angle_t;
  LParent: Pmobj_t;
begin
  LParent := AActor.target;

  LAng_1 := AActor.angle + ANG1 * 70;
  LAng_2 := AActor.angle - ANG1 * 70;

  LMo := TMobjRoutines.P_SpawnMissileAngle(LParent, Ord(MT_SORCFX1), LAng_1, 0);
  if Assigned(LMo) then
  begin
    LMo.target := LParent;
    LMo.special1 := NativeInt(LParent.target);
    LMo.args[4] := BOUNCE_TIME_UNIT;
    LMo.args[3] := 15;        // Bounce time in seconds
  end;

  LMo := TMobjRoutines.P_SpawnMissileAngle(LParent, Ord(MT_SORCFX1), LAng_2, 0);
  if Assigned(LMo) then
  begin
    LMo.target := LParent;
    LMo.special1 := NativeInt(LParent.target);
    LMo.args[4] := BOUNCE_TIME_UNIT;
    LMo.args[3] := 15;        // Bounce time in seconds
  end;
end;

//==============================================================================
// A_SorcOffense2
//
// Actor is ball
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcOffense2(AActor: Pmobj_t);
var
  LAng_1: angle_t;
  LMo: Pmobj_t;
  LIndex: integer;
  LDelta: angle_t;
  LParent, LDest: Pmobj_t;
  LDist: integer;
begin
  LParent := AActor.target;
  LDest := LParent.target;

  LIndex := AActor.args[4] * 32;
  AActor.args[4] := AActor.args[4] + 15;
  LDelta := (TEngineTableRoutines.finesine[LIndex]) * SORCFX4_SPREAD_ANGLE;
  LDelta := TEngineFixedRoutines.FixedInt(LDelta) * ANG1;
  LAng_1 := AActor.angle + LDelta;
  LMo := TMobjRoutines.P_SpawnMissileAngle(LParent, Ord(MT_SORCFX4), LAng_1, 0);
  if Assigned(LMo) then
  begin
    LMo.special2 := TICRATE * 5 div 2;    // 5 seconds  // JVAL 2.5 seconds ????
    LDist := TMapUtilRoutines.P_AproxDistance(LDest.x - LMo.x, LDest.y - LMo.y);
    LDist := LDist div LMo.info.speed;
    if LDist < 1 then
      LDist := 1;
    LMo.momz := (LDest.z - LMo.z) div LDist;
  end;
end;

//==============================================================================
// A_SorcBossAttack
//
// Resume ball spinning
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcBossAttack(AActor: Pmobj_t);
begin
  AActor.args[3] := SORC_ACCELERATE;
  AActor.args[2] := SORCBALL_INITIAL_SPEED;
end;

//==============================================================================
// A_SpawnFizzle
//
// spell cast magic fizzle
//
//==============================================================================
class procedure THexenMonsterActions.A_SpawnFizzle(AActor: Pmobj_t);
var
  LX, LY, LZ: fixed_t;
  LDist: fixed_t;
  LAngle: angle_t;
  LSpeed: fixed_t;
  LRangle: angle_t;
  LMo: Pmobj_t;
  LIx: integer;
begin
  LDist := 5 * FRACUNIT;
  LAngle := AActor.angle shr ANGLETOFINESHIFT;
  LSpeed := AActor.info.speed;

  LX := AActor.x + TEngineFixedRoutines.FixedMul(LDist,TEngineTableRoutines.finecosine[LAngle]);
  LY := AActor.y + TEngineFixedRoutines.FixedMul(LDist,TEngineTableRoutines.finesine[LAngle]);
  LZ := AActor.z - AActor.floorclip + TDelphiRoutines._SHR1(AActor.height);
  for LIx := 0 to 4 do
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_SORCSPARK1));
    if Assigned(LMo) then
    begin
      LRangle := LAngle + TDelphiRoutines._SHRW(TEngineRandomRoutines.P_Random mod 5, 1);
      LMo.momx := TEngineFixedRoutines.FixedMul(TEngineRandomRoutines.P_Random mod LSpeed, TEngineTableRoutines.finecosine[LRangle]);
      LMo.momy := TEngineFixedRoutines.FixedMul(TEngineRandomRoutines.P_Random mod LSpeed, TEngineTableRoutines.finesine[LRangle]);
      LMo.momz := FRACUNIT * 2;
    end;
  end;
end;

//==============================================================================
// A_SorcFX1Seek
//
//----------------------------------------------------------------------------
// Yellow spell - offense
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcFX1Seek(AActor: Pmobj_t);
begin
  A_BounceCheck(AActor);
  TMobjBaseRoutines.P_SeekerMissile(AActor,ANG1 * 2,ANG1 * 6);
end;

//==============================================================================
// A_SorcFX2Split
//
//----------------------------------------------------------------------------
// Blue spell - defense
//----------------------------------------------------------------------------
//
// FX2 Variables
//    special1    current angle
//    special2
//    args[0]    0 := CW,  1 := CCW
//    args[1]
//----------------------------------------------------------------------------
// Split ball in two
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcFX2Split(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_SORCFX2));
  if Assigned(LMo) then
  begin
    LMo.target := AActor.target;
    LMo.args[0] := 0;                  // CW
    LMo.special1 := AActor.angle;       // Set angle
    TMobjBaseRoutines.P_SetMobjStateNF(LMo, S_SORCFX2_ORBIT1);
  end;

  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_SORCFX2));
  if Assigned(LMo) then
  begin
    LMo.target := AActor.target;
    LMo.args[0] := 1;                  // CCW
    LMo.special1 := AActor.angle;       // Set angle
    TMobjBaseRoutines.P_SetMobjStateNF(LMo, S_SORCFX2_ORBIT1);
  end;

  TMobjBaseRoutines.P_SetMobjStateNF(AActor, S_NULL);
end;

//==============================================================================
// A_SorcFX2Orbit
//
// Orbit FX2 about sorcerer
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcFX2Orbit(AActor: Pmobj_t);
var
  LAngle: angle_t;
  LX, LY, LZ: fixed_t;
  LParent: Pmobj_t;
  LDist: fixed_t;
begin
  LParent := AActor.target;
  LDist := LParent.info.radius;

  if (LParent.health <= 0) or    // Sorcerer is dead
     (LParent.args[0] = 0) then  // Time expired
  begin
    TMobjBaseRoutines.P_SetMobjStateNF(AActor, statenum_t(AActor.info.deathstate));
    LParent.args[0] := 0;
    LParent.flags2 := LParent.flags2 and not MF2_INVULNERABLE;
    LParent.flags_ex := LParent.flags_ex and not MF_EX_INVULNERABLE; // JVAL old invulnerability flag
    LParent.flags2_ex := LParent.flags2_ex and not MF2_EX_REFLECTIVE;
  end;

  if AActor.args[0] <> 0 then
  begin
    dec(LParent.args[0]);
    if LParent.args[0] <= 0 then    // Time expired
    begin
      TMobjBaseRoutines.P_SetMobjStateNF(AActor, statenum_t(AActor.info.deathstate));
      LParent.args[0] := 0;
      LParent.flags2_ex := LParent.flags2_ex and not MF2_EX_REFLECTIVE;
    end;
  end;

  // Move to new position based on angle
  if AActor.args[0] <> 0 then  // Counter clock-wise
  begin
    AActor.special1 := AActor.special1 + ANG1 * 10;
    LAngle := angle_t(AActor.special1) shr ANGLETOFINESHIFT;
    LX := LParent.x + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finecosine[LAngle]);
    LY := LParent.y + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finesine[LAngle]);
    LZ := LParent.z - LParent.floorclip + SORC_DEFENSE_HEIGHT * FRACUNIT;
    LZ := LZ + TEngineFixedRoutines.FixedMul(15 * FRACUNIT, TEngineTableRoutines.finecosine[LAngle]);
    // Spawn trailer
    TMobjBaseRoutines.P_SpawnMobj(LX,LY,LZ, Ord(MT_SORCFX2_T1));
  end
  else              // Clock wise
  begin
    AActor.special1 := AActor.special1 - ANG1 * 10;
    LAngle := angle_t(AActor.special1) shr ANGLETOFINESHIFT;
    LX := LParent.x + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finecosine[LAngle]);
    LY := LParent.y + TEngineFixedRoutines.FixedMul(LDist, TEngineTableRoutines.finesine[LAngle]);
    LZ := LParent.z - LParent.floorclip + SORC_DEFENSE_HEIGHT * FRACUNIT;
    LZ := LZ + TEngineFixedRoutines.FixedMul(20 * FRACUNIT,TEngineTableRoutines.finesine[LAngle]);
    // Spawn trailer
    TMobjBaseRoutines.P_SpawnMobj(LX,LY,LZ, Ord(MT_SORCFX2_T1));
  end;

  AActor.x := LX;
  AActor.y := LY;
  AActor.z := LZ;
end;

//==============================================================================
// A_SpawnBishop
//
//----------------------------------------------------------------------------
// Green spell - spawn bishops
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenMonsterActions.A_SpawnBishop(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_BISHOP));
  if Assigned(LMo) then
    if not TMapBaseRoutines.P_TestMobjLocation(LMo) then
      TMobjBaseRoutines.P_SetMobjState(LMo, S_NULL);
  TMobjBaseRoutines.P_SetMobjState(AActor, S_NULL);
end;

//==============================================================================
//
// A_SmokePuffExit
//
//==============================================================================
class procedure THexenMonsterActions.A_SmokePuffExit(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_MNTRSMOKEEXIT));
end;

//==============================================================================
//
// A_SorcererBishopEntry
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcererBishopEntry(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_SORCFX3_EXPLOSION));
  TMobjSoundRoutines.A_SeeSound1(AActor);
end;

//==============================================================================
// A_SorcFX4Check
//
//----------------------------------------------------------------------------
// FX4 - rapid fire balls
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcFX4Check(AActor: Pmobj_t);
begin
  dec(AActor.special2);
  if AActor.special2 <= 0 then
    TMobjBaseRoutines.P_SetMobjStateNF(AActor, statenum_t(AActor.info.deathstate));
end;

//==============================================================================
// A_SorcBallPop
//
//----------------------------------------------------------------------------
// Ball death - spawn stuff
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcBallPop(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_BALLPOP));
  TExtraRoutines.A_LowGravity(AActor);
  AActor.momx := ((TEngineRandomRoutines.P_Random mod 10) - 5) * FRACUNIT;
  AActor.momy := ((TEngineRandomRoutines.P_Random mod 10) - 5) * FRACUNIT;
  AActor.momz := (2 + (TEngineRandomRoutines.P_Random mod 3)) * FRACUNIT;
  AActor.special2 := 4 * FRACUNIT;    // Initial bounce factor
  AActor.args[4] := BOUNCE_TIME_UNIT;  // Bounce time unit
  AActor.args[3] := 5;          // Bounce time in seconds
end;

//==============================================================================
//
// A_BounceCheck
//
//==============================================================================
class procedure THexenMonsterActions.A_BounceCheck(AActor: Pmobj_t);
begin
  dec(AActor.args[4]);
  if AActor.args[4] <= 0 then
  begin
    dec(AActor.args[3]);
    if AActor.args[3] <= 0 then
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.deathstate));
      case AActor._type of
        Ord(MT_SORCBALL1),
        Ord(MT_SORCBALL2),
        Ord(MT_SORCBALL3):
          TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_BIGBALLEXPLODE));
        Ord(MT_SORCFX1):
          TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_HEADSCREAM));
      end;
    end
    else
      AActor.args[4] := BOUNCE_TIME_UNIT;
  end;
end;

//----------------------------------------------------------------------------
// Class Bosses
//----------------------------------------------------------------------------
const
  CLASS_BOSS_STRAFE_RANGE = 64 * 10 * FRACUNIT;

//==============================================================================
//
// A_FastChase
//
//==============================================================================
class procedure THexenMonsterActions.A_FastChase(AActor: Pmobj_t);
var
  LDelta: integer;
  LDist: fixed_t;
  LAng: angle_t;
  LTarget: Pmobj_t;
  LNomissile: boolean;
begin

  if AActor.reactiontime > 0 then
    dec(AActor.reactiontime);

  // Modify target threshold
  if AActor.threshold > 0 then
    dec(AActor.threshold);

  if TGameSession.GameSkill = sk_nightmare then
  begin // Monsters move faster in nightmare mode
    AActor.tics := AActor.tics - AActor.tics div 2;
    if AActor.tics < 3 then
      AActor.tics := 3;
  end;

//
// turn towards movement direction if not there yet
//
  if AActor.movedir < 8 then
  begin
    AActor.angle := AActor.angle and $E0000000;
    LDelta := AActor.angle - TDelphiRoutines._SHLW(AActor.movedir, 29);
    if LDelta > 0 then
      AActor.angle := AActor.angle - ANG45
    else if LDelta < 0 then
      AActor.angle := AActor.angle + ANG45;
  end;

  if (not Assigned(AActor.target)) or (AActor.target.flags and MF_SHOOTABLE = 0) then
  begin // look for a new target
    if TEnemyBaseRoutines.P_LookForTargets(AActor, true) then
    begin // got a new target
      exit;
    end;
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.spawnstate));
    exit;
  end;

//
// don't attack twice in a row
//
  if AActor.flags and MF_JUSTATTACKED <> 0 then
  begin
    AActor.flags := AActor.flags and not MF_JUSTATTACKED;
    if TGameSession.GameSkill <> sk_nightmare then
      TEnemyBaseRoutines.P_NewChaseDir(AActor);
    exit;
  end;

  // Strafe
  if AActor.special2 > 0 then
    dec(AActor.special2)
  else
  begin
    LTarget := AActor.target;
    AActor.special2 := 0;
    AActor.momx := 0;
    AActor.momy := 0;
    LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - LTarget.x, AActor.y - LTarget.y);
    if LDist < CLASS_BOSS_STRAFE_RANGE then
    begin
      if TEngineRandomRoutines.P_Random < 100 then
      begin
        LAng := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, LTarget.x, LTarget.y);
        if TEngineRandomRoutines.P_Random < 128 then
          LAng := LAng + ANG90
        else
          LAng := LAng - ANG90;
        LAng := LAng shr ANGLETOFINESHIFT;
        AActor.momx := TEngineFixedRoutines.FixedMul(13 * FRACUNIT, TEngineTableRoutines.finecosine[LAng]);
        AActor.momy := TEngineFixedRoutines.FixedMul(13 * FRACUNIT, TEngineTableRoutines.finesine[LAng]);
        AActor.special2 := 3;    // strafe time
      end;
    end;
  end;

//
// check for missile attack
//

  if AActor.info.missilestate <> 0 then
  begin
    LNomissile := false;
    if (TGameSession.GameSkill < sk_nightmare) and (AActor.movecount <> 0) then
      LNomissile := true;
    if not P_CheckMissileRange(AActor) then
      LNomissile := true;
    if not LNomissile then
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.missilestate));
      AActor.flags := AActor.flags or MF_JUSTATTACKED;
    end;
  end;

//
// possibly choose another target
//
  if TGameSession.NetGame and (AActor.threshold = 0) and not TSightRoutines.P_CheckSight(AActor, AActor.target) then
    if TEnemyBaseRoutines.P_LookForTargets(AActor,true) then
      exit;         // got a new target

//
// chase towards player
//
  if AActor.special2 = 0 then
  begin
    dec(AActor.movecount);
    if (AActor.movecount < 0) or not TEnemyBaseRoutines.P_Move(AActor) then
      TEnemyBaseRoutines.P_NewChaseDir(AActor);
  end;
end;

//==============================================================================
//
// A_FighterAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_FighterAttack(AActor: Pmobj_t);
begin
  if Assigned(AActor.target) then
    THexenWeaponActions.A_FSwordAttack2(AActor);
end;

//==============================================================================
//
// A_ClericAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_ClericAttack(AActor: Pmobj_t);
begin
  if Assigned(AActor.target) then
    THexenWeaponActions.A_CHolyAttack3(AActor);
end;

//==============================================================================
//
// A_MageAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_MageAttack(AActor: Pmobj_t);
begin
  if Assigned(AActor.target) then
    THexenWeaponActions.A_MStaffAttack2(AActor);
end;

//==============================================================================
//
// A_ClassBossHealth
//
//==============================================================================
class procedure THexenMonsterActions.A_ClassBossHealth(AActor: Pmobj_t);
begin
  if TGameSession.NetGame and (TGameSession.DeathMatch <> 0) then   // co-op only
    if AActor.special1 = 0 then
    begin
      AActor.health := AActor.health * 5;
      AActor.special1 := 1;  // has been initialized
    end;
end;

//==============================================================================
//
// A_FreezeDeath
//
//==============================================================================
class procedure THexenMonsterActions.A_FreezeDeath(AActor: Pmobj_t);
var
  LP: Pplayer_t;
begin
  AActor.tics := 75 + TEngineRandomRoutines.P_Random + TEngineRandomRoutines.P_Random;
  AActor.flags := AActor.flags or MF_SOLID or MF_SHOOTABLE or MF_NOBLOOD;
  AActor.flags2 := AActor.flags2 or MF2_PUSHABLE or MF2_TELESTOMP or MF2_PASSMOBJ or MF2_SLIDE;
  AActor.height := AActor.height * 4;
  TSoundRoutines.S_StartSound(AActor, Ord(SFX_FREEZE_DEATH));

  LP := AActor.player;
  if Assigned(LP) then
  begin
    LP.damagecount := 0;
    LP.poisoncount := 0;
    LP.bonuscount := 0;
    if LP = @TGameSession.Players[TGameSession.ConsolePlayer] then
      TStatusBarRoutines.SB_PaletteFlash(false);
  end
  else if (AActor.flags and MF_COUNTKILL <> 0) and (AActor.special <> 0) then
  begin // Initiate monster death actions
    P_ExecuteLineSpecial(AActor.special, @AActor.args, nil, 0, AActor);
  end;
end;

//==============================================================================
//
// A_IceSetTics
//
//==============================================================================
class procedure THexenMonsterActions.A_IceSetTics(AActor: Pmobj_t);
var
  LFloor: integer;
begin
  AActor.tics := 70 + (TEngineRandomRoutines.P_Random and 63);
  LFloor := TMobjBaseRoutines.P_GetThingFloorType(AActor);
  if LFloor = FLOOR_LAVA then
    AActor.tics := TDelphiRoutines._SHR2(AActor.tics)
  else if LFloor = FLOOR_ICE then
    AActor.tics := AActor.tics * 2;
end;

//==============================================================================
//
// A_IceCheckHeadDone
//
//==============================================================================
class procedure THexenMonsterActions.A_IceCheckHeadDone(AActor: Pmobj_t);
begin
  if AActor.special2 = 666 then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_ICECHUNK_HEAD2);
end;

//==============================================================================
//
// A_FreezeDeathChunks
//
//==============================================================================
class procedure THexenMonsterActions.A_FreezeDeathChunks(AActor: Pmobj_t);
var
  LI: integer;
  LMo: Pmobj_t;
  LX, LY, LZ: fixed_t;
begin
  if (AActor.momx <> 0) or (AActor.momy <> 0) or (AActor.momz <> 0) then
  begin
    AActor.tics := 3 * TICRATE;
    exit;
  end;

  TSoundRoutines.S_StartSound(AActor, Ord(SFX_FREEZE_SHATTER));

  for LI := 12 + (TEngineRandomRoutines.P_Random and 15) downto 0 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := AActor.z + (TEngineRandomRoutines.P_Random * AActor.height div 255);
    LY := AActor.y + TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * AActor.radius);
    LX := AActor.x + TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * AActor.radius);
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_ICECHUNK));
    if Assigned(LMo) then
    begin
      TMobjBaseRoutines.P_SetMobjState(LMo, statenum_t(LMo.info.spawnstate + (TEngineRandomRoutines.P_Random mod 3)));
      LMo.momz := TEngineFixedRoutines.FixedDiv(LMo.z-AActor.z, AActor.height) * 4;
      LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
      LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
      A_IceSetTics(LMo); // set a random tic wait
    end;
  end;

  for LI := 12 + (TEngineRandomRoutines.P_Random and 15) downto 0 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := AActor.z + (TEngineRandomRoutines.P_Random * AActor.height div 255);
    LY := AActor.y + TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * AActor.radius);
    LX := AActor.x + TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * AActor.radius);
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_ICECHUNK));
    if Assigned(LMo) then
    begin
      TMobjBaseRoutines.P_SetMobjState(LMo, statenum_t(LMo.info.spawnstate + (TEngineRandomRoutines.P_Random mod 3)));
      LMo.momz := TEngineFixedRoutines.FixedDiv(LMo.z - AActor.z, AActor.height) * 4;
      LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
      LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
      A_IceSetTics(LMo); // set a random tic wait
    end;
  end;

  if Assigned(AActor.player) then
  begin // attach the player's view to a chunk of ice
    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + PVIEWHEIGHT, Ord(MT_ICECHUNK));
    TMobjBaseRoutines.P_SetMobjState(LMo, S_ICECHUNK_HEAD);
    LMo.momz := TEngineFixedRoutines.FixedDiv(LMo.z - AActor.z, AActor.height) * 4;
    LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    LMo.flags2 := LMo.flags2 or MF2_ICEDAMAGE; // used to force blue palette
    LMo.flags2 := LMo.flags2 and not MF2_FLOORCLIP;
    LMo.player := AActor.player;
    AActor.player := nil;
    LMo.health := AActor.health;
    LMo.angle := AActor.angle;
    Pplayer_t(LMo.player).mo := LMo;
    Pplayer_t(LMo.player).lookdir := 0;
  end;
  TMobjRoutines.P_RemoveMobjFromTIDList(AActor);
  TMobjBaseRoutines.P_SetMobjState(AActor, S_FREETARGMOBJ);
  AActor.flags2 := AActor.flags2 or MF2_DONTDRAW;
end;

//----------------------------------------------------------------------------
// Korax Variables
//  special1  last teleport destination
//  special2  set if "below half" script not yet run
//
// Korax Scripts (reserved)
//  249    Tell scripts that we are below half health
//  250-254  Control scripts
//  255    Death script
//
// Korax TIDs (reserved)
//  245    Reserved for Korax himself
//  248    Initial teleport destination
//  249    Teleport destination
//  250-254  For use in respective control scripts
//  255    For use in death script (spawn spots)
//----------------------------------------------------------------------------
const
  KORAX_SPIRIT_LIFETIME = 5 * (TICRATE div 5);  // 5 seconds
  KORAX_COMMAND_HEIGHT = 120 * FRACUNIT;
  KORAX_COMMAND_OFFSET = 27 * FRACUNIT;

const
  KORAX_TID = 245;
  KORAX_FIRST_TELEPORT_TID = 248;
  KORAX_TELEPORT_TID = 249;

//==============================================================================
//
// A_KoraxChase
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxChase(AActor: Pmobj_t);
var
  LSpot: Pmobj_t;
  LLastfound: integer;
  LArgs: array[0..2] of byte;
begin
  LArgs[0] := 0;
  LArgs[1] := 0;
  LArgs[2] := 0;

  if (AActor.special2 = 0) and
     (AActor.health <= (AActor.info.spawnhealth div 2)) then
  begin
    LLastfound := 0;
    LSpot := P_FindMobjFromTID(KORAX_FIRST_TELEPORT_TID, @LLastfound);
    if Assigned(LSpot) then
      TUdmfTeleportRoutines.PH_Teleport(AActor, LSpot.x, LSpot.y, LSpot.angle, true, LSpot.floorz, LSpot.ceilingz);

    TAcsScriptRoutines.P_StartACS(249, 0, @LArgs, AActor, nil, 0);
    AActor.special2 := 1;  // Don't run again

    exit;
  end;

  if not Assigned(AActor.target) then
    exit;

  if TFriendRoutines.P_BothFriends(AActor, AActor.target) then
  begin
    AActor.target := nil;
    exit;
  end;

  if TEngineRandomRoutines.P_Random < 30 then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.missilestate))
  else if TEngineRandomRoutines.P_Random < 30 then
    TSoundRoutines.S_StartSound(nil, Ord(SFX_KORAX_ACTIVE));

  // Teleport away
  if AActor.health < (AActor.info.spawnhealth div 2) then
  begin
    if TEngineRandomRoutines.P_Random < 10 then
    begin
      LLastfound := AActor.special1;
      LSpot := P_FindMobjFromTID(KORAX_TELEPORT_TID, @LLastfound);
      AActor.special1 := LLastfound;
      if Assigned(LSpot) then
        TUdmfTeleportRoutines.PH_Teleport(AActor, LSpot.x, LSpot.y, LSpot.angle, true, LSpot.floorz, LSpot.ceilingz);
    end;
  end;
end;

//==============================================================================
//
// A_KoraxStep
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxStep(AActor: Pmobj_t);
begin
  TMonsterBaseActions.A_Chase(AActor);
end;

//==============================================================================
//
// A_KoraxStep2
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxStep2(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(SFX_KORAX_STEP));
  TMonsterBaseActions.A_Chase(AActor);
end;

//==============================================================================
//
// A_KoraxBonePop
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxBonePop(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LArgs: array[0..4] of byte;
begin
  LArgs[0] := 0;
  LArgs[1] := 0;
  LArgs[2] := 0;
  LArgs[3] := 0;
  LArgs[4] := 0;

  // Spawn 6 spirits equalangularly
  LMo := TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_KORAX_SPIRIT1), 0, 5 * FRACUNIT);
  if Assigned(LMo) then
    KSpiritInit(LMo, AActor);
  LMo := TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_KORAX_SPIRIT2), ANG60, 5 * FRACUNIT);
  if Assigned(LMo) then
    KSpiritInit(LMo, AActor);
  LMo := TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_KORAX_SPIRIT3), ANG120, 5 * FRACUNIT);
  if Assigned(LMo) then
    KSpiritInit(LMo, AActor);
  LMo := TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_KORAX_SPIRIT4), ANG180, 5 * FRACUNIT);
  if Assigned(LMo) then
    KSpiritInit(LMo, AActor);
  LMo := TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_KORAX_SPIRIT5), ANG240, 5 * FRACUNIT);
  if Assigned(LMo) then
    KSpiritInit(LMo, AActor);
  LMo := TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_KORAX_SPIRIT6), ANG300, 5 * FRACUNIT);
  if Assigned(LMo) then
    KSpiritInit(LMo, AActor);

  TAcsScriptRoutines.P_StartACS(255, 0, @LArgs, AActor, nil, 0);    // Death script
end;

//==============================================================================
//
// KSpiritInit
//
//==============================================================================
class procedure THexenMonsterActions.KSpiritInit(ASpirit: Pmobj_t; AKorax: Pmobj_t);
var
  LI: integer;
  LTail, LNext: Pmobj_t;
begin

  ASpirit.health := KORAX_SPIRIT_LIFETIME;

  ASpirit.special1 := NativeInt(AKorax);        // Swarm around korax
  ASpirit.special2 := 32 + (TEngineRandomRoutines.P_Random and 7); // Float bob index
  ASpirit.args[0] := 10; // initial turn value
  ASpirit.args[1] := 0;  // initial look angle

  // Spawn a tail for spirit
  LTail := TMobjBaseRoutines.P_SpawnMobj(ASpirit.x, ASpirit.y, ASpirit.z, Ord(MT_HOLY_TAIL));
  LTail.special2 := NativeInt(ASpirit); // parent
  for LI := 0 to 1 do
  begin
    LNext := TMobjBaseRoutines.P_SpawnMobj(ASpirit.x, ASpirit.y, ASpirit.z, Ord(MT_HOLY_TAIL));
    TMobjBaseRoutines.P_SetMobjState(LNext, statenum_t(LNext.info.spawnstate + 1));
    LTail.special1 := NativeInt(LNext);
    LTail := LNext;
  end;
  LTail.special1 := 0; // last tail bit
end;

//==============================================================================
//
// A_KoraxDecide
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxDecide(AActor: Pmobj_t);
begin
  if TEngineRandomRoutines.P_Random < 220 then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_KORAX_MISSILE1)
  else
    TMobjBaseRoutines.P_SetMobjState(AActor, S_KORAX_COMMAND1);
end;

//==============================================================================
//
// A_KoraxMissile
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxMissile(AActor: Pmobj_t);
var
  L_type: integer;
  LSound: integer;
begin
  L_type := TEngineRandomRoutines.P_Random mod 6;

  TSoundRoutines.S_StartSound(AActor, Ord(SFX_KORAX_ATTACK));

  case L_type of
    0:
      begin
        L_type := Ord(MT_WRAITHFX1);
        LSound := Ord(SFX_WRAITH_MISSILE_FIRE);
      end;
    1:
      begin
        L_type := Ord(MT_DEMONFX1);
        LSound := Ord(SFX_DEMON_MISSILE_FIRE);
      end;
    2:
      begin
        L_type := Ord(MT_DEMON2FX1);
        LSound := Ord(SFX_DEMON_MISSILE_FIRE);
      end;
    3:
      begin
        L_type := Ord(MT_FIREDEMON_FX6);
        LSound := Ord(SFX_FIRED_ATTACK);
      end;
    4:
      begin
        L_type := Ord(MT_CENTAUR_FX);
        LSound := Ord(SFX_CENTAURLEADER_ATTACK);
      end;
  else
    begin
      L_type := Ord(MT_SERPENTFX);
      LSound := Ord(SFX_CENTAURLEADER_ATTACK);
    end;
  end;

  // Fire all 6 missiles at once
  TSoundRoutines.S_StartSound(nil, LSound);
  KoraxFire1(AActor, L_type);
  KoraxFire2(AActor, L_type);
  KoraxFire3(AActor, L_type);
  KoraxFire4(AActor, L_type);
  KoraxFire5(AActor, L_type);
  KoraxFire6(AActor, L_type);
end;

//==============================================================================
// A_KoraxCommand
//
// Call action code scripts (250-254)
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxCommand(AActor: Pmobj_t);
var
  LArgs: array[0..4] of byte;
  LX, LY, LZ: fixed_t;
  LAng: angle_t;
  LNumcommands: integer;
begin
  TSoundRoutines.S_StartSound(AActor, Ord(SFX_KORAX_COMMAND));

  // Shoot stream of lightning to ceiling
  LAng := (AActor.angle - ANG90) shr ANGLETOFINESHIFT;
  LX := AActor.x + TEngineFixedRoutines.FixedMul(KORAX_COMMAND_OFFSET, TEngineTableRoutines.finecosine[LAng]);
  LY := AActor.y + TEngineFixedRoutines.FixedMul(KORAX_COMMAND_OFFSET, TEngineTableRoutines.finesine[LAng]);
  LZ := AActor.z + KORAX_COMMAND_HEIGHT;
  TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_KORAX_BOLT));

  LArgs[0] := 0;
  LArgs[1] := 0;
  LArgs[2] := 0;
  LArgs[3] := 0;
  LArgs[4] := 0;

  if AActor.health <= TDelphiRoutines._SHR1(AActor.info.spawnhealth) then
    LNumcommands := 5
  else
    LNumcommands := 4;

  case TEngineRandomRoutines.P_Random mod LNumcommands of
    0: TAcsScriptRoutines.P_StartACS(250, 0, @LArgs, AActor, nil, 0);
    1: TAcsScriptRoutines.P_StartACS(251, 0, @LArgs, AActor, nil, 0);
    2: TAcsScriptRoutines.P_StartACS(252, 0, @LArgs, AActor, nil, 0);
    3: TAcsScriptRoutines.P_StartACS(253, 0, @LArgs, AActor, nil, 0);
  else
    TAcsScriptRoutines.P_StartACS(254, 0, @LArgs, AActor, nil, 0);
  end;
end;

const
  KORAX_DELTAANGLE = 85 * ANG1;
  KORAX_ARM_EXTENSION_SHORT = 40 * FRACUNIT;
  KORAX_ARM_EXTENSION_LONG = 55 * FRACUNIT;

const
  KORAX_ARM1_HEIGHT = 108 * FRACUNIT;
  KORAX_ARM2_HEIGHT = 82 * FRACUNIT;
  KORAX_ARM3_HEIGHT = 54 * FRACUNIT;
  KORAX_ARM4_HEIGHT = 104 * FRACUNIT;
  KORAX_ARM5_HEIGHT = 86 * FRACUNIT;
  KORAX_ARM6_HEIGHT = 53 * FRACUNIT;

//==============================================================================
// KoraxFire1
//
// Arm projectiles
//    arm positions numbered:
//      1  top left
//      2  middle left
//      3  lower left
//      4  top right
//      5  middle right
//      6  lower right
// Arm 1 projectile
//
//==============================================================================
class procedure THexenMonsterActions.KoraxFire1(AActor: Pmobj_t; A_type: integer);
var
  LAng: angle_t;
  LX, LY, LZ: fixed_t;
begin
  LAng := (AActor.angle - KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  LX := AActor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_SHORT, TEngineTableRoutines.finecosine[LAng]);
  LY := AActor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_SHORT, TEngineTableRoutines.finesine[LAng]);
  LZ := AActor.z - AActor.floorclip + KORAX_ARM1_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(LX, LY, LZ,AActor, AActor.target, A_type);
end;

//==============================================================================
// KoraxFire2
//
// Arm 2 projectile
//
//==============================================================================
class procedure THexenMonsterActions.KoraxFire2(AActor: Pmobj_t; A_type: integer);
var
  LAng: angle_t;
  LX, LY, LZ: fixed_t;
begin
  LAng := (AActor.angle - KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  LX := AActor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finecosine[LAng]);
  LY := AActor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finesine[LAng]);
  LZ := AActor.z - AActor.floorclip + KORAX_ARM2_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(LX, LY, LZ, AActor, AActor.target, A_type);
end;

//==============================================================================
// KoraxFire3
//
// Arm 3 projectile
//
//==============================================================================
class procedure THexenMonsterActions.KoraxFire3(AActor: Pmobj_t; A_type: integer);
var
  LAng: angle_t;
  LX, LY, LZ: fixed_t;
begin
  LAng := (AActor.angle - KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  LX := AActor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finecosine[LAng]);
  LY := AActor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finesine[LAng]);
  LZ := AActor.z - AActor.floorclip + KORAX_ARM3_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(LX, LY, LZ, AActor, AActor.target, A_type);
end;

//==============================================================================
// KoraxFire4
//
// Arm 4 projectile
//
//==============================================================================
class procedure THexenMonsterActions.KoraxFire4(AActor: Pmobj_t; A_type: integer);
var
  LAng: angle_t;
  LX, LY, LZ: fixed_t;
begin
  LAng := (AActor.angle + KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  LX := AActor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_SHORT, TEngineTableRoutines.finecosine[LAng]);
  LY := AActor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_SHORT, TEngineTableRoutines.finesine[LAng]);
  LZ := AActor.z - AActor.floorclip + KORAX_ARM4_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(LX, LY, LZ, AActor, AActor.target, A_type);
end;

//==============================================================================
// KoraxFire5
//
// Arm 5 projectile
//
//==============================================================================
class procedure THexenMonsterActions.KoraxFire5(AActor: Pmobj_t; A_type: integer);
var
  LAng: angle_t;
  LX, LY, LZ: fixed_t;
begin
  LAng := (AActor.angle + KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  LX := AActor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finecosine[LAng]);
  LY := AActor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finesine[LAng]);
  LZ := AActor.z - AActor.floorclip + KORAX_ARM5_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(LX, LY, LZ, AActor, AActor.target, A_type);
end;

//==============================================================================
// KoraxFire6
//
// Arm 6 projectile
//
//==============================================================================
class procedure THexenMonsterActions.KoraxFire6(AActor: Pmobj_t; A_type: integer);
var
  LAng: angle_t;
  LX, LY, LZ: fixed_t;
begin
  LAng := (AActor.angle + KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  LX := AActor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finecosine[LAng]);
  LY := AActor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finesine[LAng]);
  LZ := AActor.z - AActor.floorclip + KORAX_ARM6_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(LX, LY, LZ, AActor, AActor.target, A_type);
end;

//==============================================================================
//
// A_KSpiritWeave
//
//==============================================================================
class procedure THexenMonsterActions.A_KSpiritWeave(AActor: Pmobj_t);
var
  LNewX, LNewY: fixed_t;
  LWeaveXY, LWeaveZ: integer;
  LAngle: angle_t;
begin
  LWeaveXY := TEngineFixedRoutines.FixedInt(AActor.special2);
  LWeaveZ := AActor.special2 and $FFFF;
  LAngle := (AActor.angle + ANG90) shr ANGLETOFINESHIFT;
  LNewX := AActor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  LNewY := AActor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  LWeaveXY := (LWeaveXY + (TEngineRandomRoutines.P_Random mod 5)) and 63;
  LNewX := LNewX + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  LNewY := LNewY + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAngle], FloatBobOffsets[LWeaveXY] * 4);
  TMapBaseRoutines.P_TryMove(AActor, LNewX, LNewY);
  AActor.z := AActor.z - FloatBobOffsets[LWeaveZ] * 2;
  LWeaveZ := (LWeaveZ + (TEngineRandomRoutines.P_Random mod 5)) and 63;
  AActor.z := AActor.z + FloatBobOffsets[LWeaveZ] * 2;
  AActor.special2 := LWeaveZ + (LWeaveXY * FRACUNIT);
end;

//==============================================================================
//
// A_KSpiritSeeker
//
//==============================================================================
class procedure THexenMonsterActions.A_KSpiritSeeker(AActor: Pmobj_t; AThresh: angle_t; ATurnMax: angle_t);
var
  LDir: integer;
  LDist: integer;
  LDelta: angle_t;
  LAngle: angle_t;
  LTarget: Pmobj_t;
  LNewZ: fixed_t;
  LDeltaZ: fixed_t;
begin
  LTarget := Pmobj_t(AActor.special1);
  if not Assigned(LTarget) then
    exit;

  LDir := TCommonMovementActions.P_FaceMobj(AActor, LTarget, LDelta);
  if LDelta > AThresh then
  begin
    LDelta := TDelphiRoutines._SHR1(LDelta);
    if LDelta > ATurnMax then
      LDelta := ATurnMax;
  end;
  if LDir <> 0 then
  begin // Turn clockwise
    AActor.angle := AActor.angle + LDelta;
  end
  else
  begin // Turn counter clockwise
    AActor.angle := AActor.angle - LDelta;
  end;

  LAngle := AActor.angle shr ANGLETOFINESHIFT;
  AActor.momx := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finecosine[LAngle]);
  AActor.momy := TEngineFixedRoutines.FixedMul(AActor.info.speed, TEngineTableRoutines.finesine[LAngle]);

  if (TTickState.LevelTime and 15 = 0) or
     (AActor.z > LTarget.z + LTarget.info.height) or
     (AActor.z + AActor.height < LTarget.z) then
  begin
    LNewZ := LTarget.z + TDelphiRoutines._SHR8(TEngineRandomRoutines.P_Random * LTarget.info.height);
    LDeltaZ := LNewZ - AActor.z;
    if LDeltaZ > 15 * FRACUNIT then
      LDeltaZ := 15 * FRACUNIT
    else if LDeltaZ < -15 * FRACUNIT then
      LDeltaZ := -15 * FRACUNIT;
    LDist := TMapUtilRoutines.P_AproxDistance(LTarget.x - AActor.x, LTarget.y - AActor.y);
    LDist := LDist div AActor.info.speed;
    if LDist < 1 then
      LDist := 1;
    AActor.momz := LDeltaZ div LDist;
  end;
end;

//==============================================================================
//
// A_KSpiritRoam
//
//==============================================================================
class procedure THexenMonsterActions.A_KSpiritRoam(AActor: Pmobj_t);
begin
  dec(AActor.health);
  if AActor.health <= 0 then
  begin
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_SPIRIT_DIE));
    TMobjBaseRoutines.P_SetMobjState(AActor, S_KSPIRIT_DEATH1);
  end
  else
  begin
    if AActor.special1 <> 0 then
      A_KSpiritSeeker(AActor, AActor.args[0] * ANG1, AActor.args[0] * ANG1 * 2);
    A_KSpiritWeave(AActor);
    if TEngineRandomRoutines.P_Random < 50 then
      TSoundRoutines.S_StartSound(nil, Ord(SFX_SPIRIT_ACTIVE));
  end;
end;

//==============================================================================
//
// A_KBolt
//
//==============================================================================
class procedure THexenMonsterActions.A_KBolt(AActor: Pmobj_t);
begin
  // Countdown lifetime
  dec(AActor.special1);
  if AActor.special1 <= 0 then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_NULL);
end;

const
  KORAX_BOLT_HEIGHT = 48 * FRACUNIT;
  KORAX_BOLT_LIFETIME = 3;

//==============================================================================
//
// A_KBoltRaise
//
//==============================================================================
class procedure THexenMonsterActions.A_KBoltRaise(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LZ: fixed_t;
begin
  // Spawn a child upward
  LZ := AActor.z + KORAX_BOLT_HEIGHT;

  if (LZ + KORAX_BOLT_HEIGHT) < AActor.ceilingz then
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, LZ, Ord(MT_KORAX_BOLT));
    if Assigned(LMo) then
      LMo.special1 := KORAX_BOLT_LIFETIME;
  end
  else
  begin
    // Maybe cap it off here
  end;
end;

//==============================================================================
//
// A_BossDeath
//
//==============================================================================
class procedure THexenMonsterActions.A_BossDeath(AActor: Pmobj_t);
var
  LDummyLine: Pline_t;
  LArgs: array[0..4] of byte;
begin
  if TGameSession.GameMap = 7 then
  begin
    if AActor.flags4_ex and MF4_EX_MAP07BOSS1 <> 0 then
    begin
      LArgs[0] := 0;
      LArgs[1] := 8;
      LArgs[2] := 0;
      LArgs[3] := 0;
      LArgs[4] := 0;
      TUdmfFloorRoutines.EVH_DoFloor(@LDummyLine, @LArgs, FLEV_LOWERFLOORTOLOWEST, 666);
      exit;
    end;
    if AActor.flags4_ex and MF4_EX_MAP07BOSS2 <> 0 then
    begin
      LArgs[0] := 0;
      LArgs[1] := 8;
      LArgs[2] := 0;
      LArgs[3] := 0;
      LArgs[4] := 0;
      TUdmfFloorRoutines.EVH_DoFloor(@LDummyLine, @LArgs, FLEV_RAISETOTEXTURE, 667);
      exit;
    end;
  end;
end;

//==============================================================================
//
// TEnemyGameRules.Move
//
//==============================================================================
class function TEnemyGameRules.Move(AActor: Pmobj_t): boolean;
var
  LTryx: fixed_t;
  LTryy: fixed_t;
  LLd: Pline_t;
  LGood: boolean;
begin
  if AActor.flags2 and MF2_BLASTED <> 0 then
  begin
    result := true;
    exit;
  end;

  if AActor.movedir = Ord(DI_NODIR) then
  begin
    result := false;
    exit;
  end;

  if Ord(AActor.movedir) >= 8 then
    I_Error('P_Move(): Weird actor.movedir = %d', [Ord(AActor.movedir)]);

  LTryx := AActor.x + AActor.info.speed * xspeed[AActor.movedir];
  LTryy := AActor.y + AActor.info.speed * yspeed[AActor.movedir];
  if not TMapBaseRoutines.P_TryMove(AActor, LTryx, LTryy) then
  begin // open any specials
    if (AActor.flags and MF_FLOAT <> 0) and TMapCheck.FloatOk then
    begin
      // must adjust height
      if AActor.z < TMapCheck.FloorZ then
        AActor.z := AActor.z + TCommonMovementActions.P_FloatSpeed(AActor)
      else
        AActor.z := AActor.z - TCommonMovementActions.P_FloatSpeed(AActor);

      AActor.flags := AActor.flags or MF_INFLOAT;
      result := true;
      exit;
    end;

    if TMapCheck.NumSpecHit = 0 then
    begin
      result := false;
      exit;
    end;

    AActor.movedir := Ord(DI_NODIR);
    LGood := false;
    while TMapCheck.NumSpecHit > 0 do
    begin
      dec(TMapCheck.NumSpecHit);
      LLd := TMapCheck.SpecHit[TMapCheck.NumSpecHit];

      if LLd.flags and ML_TRIGGERSCRIPTS <> 0 then
        if AActor.flags2_ex and MF2_EX_DONTRUNSCRIPTS = 0 then
          TScriptMainRoutines.PS_EventUseLine(AActor, TDelphiRoutines.pDiff(LLd, TSetupBaseRoutines.lines, SizeOf(line_t)), TMapUtilRoutines.P_PointOnLineSide(AActor.x, AActor.y, LLd));

      // if the special isn't a door that can be opened, return false
      if TSpecRoutines.P_ActivateLine(LLd, AActor, 0, SPAC_USE) then
        LGood := true;
    end;
    result := LGood;
    exit;
  end
  else
    AActor.flags := AActor.flags and not MF_INFLOAT;

  if AActor.flags and MF_FLOAT = 0 then
  begin
    if AActor.z > AActor.floorz then
      TMobjBaseRoutines.P_HitFloor(AActor);
    AActor.z := AActor.floorz;
  end;

  result := true;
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
  result := false; // not used: Hexen has its own move
end;

//==============================================================================
//
// TEnemyGameRules.ClearFloating
//
//==============================================================================
class procedure TEnemyGameRules.ClearFloating(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_INFLOAT; // not used: Hexen has its own move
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
  result := true;
end;

//==============================================================================
//
// TEnemyGameRules.FleesMeleeWeapon
//
//==============================================================================
class function TEnemyGameRules.FleesMeleeWeapon(APlayer: Pplayer_t): boolean;
begin
  result := TPsprHexenData.weaponinfo[Ord(APlayer.readyweapon), Ord(APlayer._class)].mbf21bits and WPF_FLEEMELEE <> 0;
end;

end.
