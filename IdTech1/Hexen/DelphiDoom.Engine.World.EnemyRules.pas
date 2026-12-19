{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Hexen for the enemies (p_enemy)           }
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
    class procedure A_Look(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Pain
    //
    //==============================================================================
    /// <summary>Plays the pain sound of the monster (first pain sound variant)</summary>
    class procedure A_Pain(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetReflective
    //
    //==============================================================================
    /// <summary>
    ///   Makes the monster reflect missiles; Centaurs and Centaur leaders also become invulnerable while the shield is
    ///   up
    /// </summary>
    class procedure A_SetReflective(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetReflective
    //
    //==============================================================================
    /// <summary>
    ///   Removes missile reflection from the monster; Centaurs and Centaur leaders also lose their invulnerability
    /// </summary>
    class procedure A_UnSetReflective(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PigLook
    //
    //==============================================================================
    /// <summary>
    ///   Look action of a polymorphed pig: counts down the morph timer and, while it lasts, behaves as A_Look
    /// </summary>
    class procedure A_PigLook(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PigChase
    //
    //==============================================================================
    /// <summary>
    ///   Chase action of a polymorphed pig: counts down the morph timer and, while it lasts, chases as the standard
    ///   A_Chase
    /// </summary>
    class procedure A_PigChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PigAttack
    //
    //==============================================================================
    /// <summary>
    ///   Pig melee attack: bites for 2 to 3 damage within melee range and plays the pig attack sound; also counts down
    ///   the morph timer
    /// </summary>
    class procedure A_PigAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PigPain
    //
    //==============================================================================
    /// <summary>
    ///   Pain action of a pig: plays the pain sound and gives the pig a small upward hop when it is on the floor
    /// </summary>
    class procedure A_PigPain(actor: Pmobj_t); static;

    //==============================================================================
    //
    // FaceMovementDirection
    //
    //==============================================================================
    /// <summary>
    ///   Sets the monster angle to the exact multiple of 45 degrees matching its current movement direction
    /// </summary>
    class procedure FaceMovementDirection(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurFade0
    //
    //==============================================================================
    /// <summary>
    ///   First fade-in step of the summoned Maulotaur: switches from the alt-shadow to the plain shadow translucency
    /// </summary>
    class procedure A_MinotaurFade0(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurFade1
    //
    //==============================================================================
    /// <summary>
    ///   Second fade-in step of the Maulotaur: switches from plain shadow to the lighter alt-shadow translucency
    /// </summary>
    class procedure A_MinotaurFade1(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurFade2
    //
    //==============================================================================
    /// <summary>Last fade-in step of the Maulotaur: clears both shadow flags so it is drawn fully opaque</summary>
    class procedure A_MinotaurFade2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurLook
    //
    //==============================================================================
    /// <summary>
    ///   Picks the target of the summoned Maulotaur: the nearest valid player or monster other than its master, within
    ///   the search distance
    /// </summary>
    class procedure A_MinotaurLook(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurRoam
    //
    //==============================================================================
    /// <summary>
    ///   Roaming action of the Maulotaur: dies when its lifetime expires, may re-target, and wanders in random
    ///   directions facing its movement
    /// </summary>
    class procedure A_MinotaurRoam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurChase
    //
    //==============================================================================
    /// <summary>
    ///   Chase action of the Maulotaur: dies when its lifetime expires, may re-target, then chases and attacks like the
    ///   normal chase action
    /// </summary>
    class procedure A_MinotaurChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk1
    //
    //==============================================================================
    /// <summary>
    ///   Maulotaur melee swing: plays the hammer swing sound and hits for 4d(HITDICE) damage when the target is in
    ///   melee range
    /// </summary>
    class procedure A_MinotaurAtk1(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurDecide
    //
    //==============================================================================
    /// <summary>
    ///   Chooses the next Minotaur attack: a charge at a target of similar height at mid distance, a floor fire at a
    ///   nearby grounded target, otherwise a swing
    /// </summary>
    class procedure A_MinotaurDecide(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurCharge
    //
    //==============================================================================
    /// <summary>
    ///   Charge step of the Minotaur: leaves a puff each tic while the charge lasts, then ends the skull-fly charge and
    ///   returns to its see state
    /// </summary>
    class procedure A_MinotaurCharge(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk2
    //
    //==============================================================================
    /// <summary>
    ///   Minotaur missile attack: melee hit if in range, otherwise a fan of five MNTRFX1 missiles spread around the
    ///   aimed direction
    /// </summary>
    class procedure A_MinotaurAtk2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk3
    //
    //==============================================================================
    /// <summary>
    ///   Minotaur floor fire attack: melee hit that squishes the player view, or a MNTRFX2 ground flame, with a chance
    ///   to repeat the attack
    /// </summary>
    class procedure A_MinotaurAtk3(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MntrFloorFire
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a short-lived floor flame (MNTRFX3) near the actor on the floor at a random offset, owned by the actor
    ///   target
    /// </summary>
    class procedure A_MntrFloorFire(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Explode
    //
    //==============================================================================
    /// <summary>
    ///   Radius explosion of the actor: damage and radius come from the thing definition, the state parameters or the
    ///   Hexen defaults, with its sound
    /// </summary>
    class procedure A_Explode(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkullPop
    //
    //==============================================================================
    /// <summary>
    ///   Pops the head of a dying player: spawns a bloody skull thrown upward, remembers the class and takes control of
    ///   the skull for the camera
    /// </summary>
    class procedure A_SkullPop(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSkullFloor
    //
    //==============================================================================
    /// <summary>
    ///   Switches a flying bloody skull to its landing state, playing the drip sound, once it reaches the floor
    /// </summary>
    class procedure A_CheckSkullFloor(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSkullDone
    //
    //==============================================================================
    /// <summary>Moves the bloody skull to its final state when the done marker (special2 = 666) is set</summary>
    class procedure A_CheckSkullDone(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckBurnGone
    //
    //==============================================================================
    /// <summary>
    ///   Moves a burning player corpse to its last death frame when the done marker (special2 = 666) is set
    /// </summary>
    class procedure A_CheckBurnGone(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FreeTargMobj
    //
    //==============================================================================
    /// <summary>
    ///   Turns the actor into an inert invisible corpse stuck to the ceiling so it can be used as a harmless static
    ///   target
    /// </summary>
    class procedure A_FreeTargMobj(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_QueueCorpse
    //
    //==============================================================================
    /// <summary>
    ///   Adds the actor to the circular queue of corpses, removing the oldest corpse once the queue is full
    /// </summary>
    class procedure A_QueueCorpse(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DeQueueCorpse
    //
    //==============================================================================
    /// <summary>Removes the actor from the corpse queue, clearing its slot, so it is not freed later</summary>
    class procedure A_DeQueueCorpse(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_InitCreatureCorpseQueue
    //
    //==============================================================================
    /// <summary>
    ///   Empties the corpse queue and, when requested, scans the thinkers to queue every existing corpse
    /// </summary>
    class procedure P_InitCreatureCorpseQueue(corpseScan: boolean); static;

    //==============================================================================
    //
    // A_AddPlayerCorpse
    //
    //==============================================================================
    /// <summary>Adds the player corpse to the world list of enemy corpses managed by the world</summary>
    class procedure A_AddPlayerCorpse(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentUnHide
    //
    //==============================================================================
    /// <summary>Makes the Serpent visible again and sinks its legs by 24 units into the floor</summary>
    class procedure A_SerpentUnHide(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentHide
    //
    //==============================================================================
    /// <summary>Hides the Serpent (not drawn) and removes the floor clipping</summary>
    class procedure A_SerpentHide(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentChase
    //
    //==============================================================================
    /// <summary>
    ///   Serpent chase action: counters, nightmare speed-up, turning toward its target, melee, missile and sound
    ///   handling of the standard chase
    /// </summary>
    class procedure A_SerpentChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentRaiseHump
    //
    //==============================================================================
    /// <summary>Raises the Serpent hump by lowering its floor clip 4 units</summary>
    class procedure A_SerpentRaiseHump(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentLowerHump
    //
    //==============================================================================
    /// <summary>Lowers the Serpent hump by raising its floor clip 4 units</summary>
    class procedure A_SerpentLowerHump(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentHumpDecide
    //
    //==============================================================================
    /// <summary>
    ///   Random decision while the Serpent is submerged: when out of melee range it either surfaces to attack (leader
    ///   only) or starts a hump with the active sound
    /// </summary>
    class procedure A_SerpentHumpDecide(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentBirthScream
    //
    //==============================================================================
    /// <summary>Plays the Serpent birth sound</summary>
    class procedure A_SerpentBirthScream(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentDiveSound
    //
    //==============================================================================
    /// <summary>Plays the Serpent active sound when it dives</summary>
    class procedure A_SerpentDiveSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentWalk
    //
    //==============================================================================
    /// <summary>
    ///   Serpent walk action: counters, nightmare speed-up, turning toward the move direction, movement and sound, then
    ///   may decide to attack
    /// </summary>
    class procedure A_SerpentWalk(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentCheckForAttack
    //
    //==============================================================================
    /// <summary>
    ///   Picks the Serpent next state: the leader attacks at range, otherwise it walks or starts a melee attack
    ///   depending on distance and a random roll
    /// </summary>
    class procedure A_SerpentCheckForAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentChooseAttack
    //
    //==============================================================================
    /// <summary>Sends the Serpent leader to its missile state when its target is out of melee range</summary>
    class procedure A_SerpentChooseAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentMeleeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Serpent bite: damages the target within melee range and plays the hit sound, then may re-check whether to keep
    ///   attacking
    /// </summary>
    class procedure A_SerpentMeleeAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentMissileAttack
    //
    //==============================================================================
    /// <summary>Fires the Serpent acid missile (MT_SERPENTFX) at the target</summary>
    class procedure A_SerpentMissileAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentHeadPop
    //
    //==============================================================================
    /// <summary>Spawns the detached Serpent head above the body when it dies</summary>
    class procedure A_SerpentHeadPop(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentSpawnGibs
    //
    //==============================================================================
    /// <summary>
    ///   Spawns several Serpent gib pieces around the corpse with random positions and speeds, partly sunk into the
    ///   floor
    /// </summary>
    class procedure A_SerpentSpawnGibs(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatGib
    //
    //==============================================================================
    /// <summary>Raises the gib by one unit of floor clip so it floats up out of the liquid</summary>
    class procedure A_FloatGib(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SinkGib
    //
    //==============================================================================
    /// <summary>Lowers the gib by one unit of floor clip so it sinks into the floor</summary>
    class procedure A_SinkGib(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DelayGib
    //
    //==============================================================================
    /// <summary>Shortens the current state tics by a random amount so gibs animate out of step</summary>
    class procedure A_DelayGib(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SerpentHeadCheck
    //
    //==============================================================================
    /// <summary>
    ///   Checks if the Serpent head hit the floor: splashes if on liquid and removes it, otherwise goes to its first
    ///   death frame
    /// </summary>
    class procedure A_SerpentHeadCheck(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CentaurAttack
    //
    //==============================================================================
    /// <summary>Centaur sword attack: damages the target for 3 to 9 when it is within melee range</summary>
    class procedure A_CentaurAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CentaurAttack2
    //
    //==============================================================================
    /// <summary>Centaur leader attack: fires a CENTAUR_FX missile at the target and plays its attack sound</summary>
    class procedure A_CentaurAttack2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CentaurDropStuff
    //
    //==============================================================================
    /// <summary>
    ///   Drops the Centaur shield and sword as thrown pieces when it dies, with random momentum, linked to the actor
    /// </summary>
    class procedure A_CentaurDropStuff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CentaurDefend
    //
    //==============================================================================
    /// <summary>
    ///   Centaur defence: faces the target and, when in melee range with a random chance, drops invulnerability and
    ///   goes to the melee state
    /// </summary>
    class procedure A_CentaurDefend(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopAttack
    //
    //==============================================================================
    /// <summary>
    ///   Dark Bishop attack start: plays the attack sound and hits in melee, otherwise prepares 5 to 8 missiles in the
    ///   special1 counter
    /// </summary>
    class procedure A_BishopAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Fires one seeking BISH_FX missile per call while the missile counter lasts, then returns the Bishop to walking
    /// </summary>
    class procedure A_BishopAttack2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopMissileWeave
    //
    //==============================================================================
    /// <summary>Makes the Bishop missile weave sideways and vertically along a bob table every tic</summary>
    class procedure A_BishopMissileWeave(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopMissileSeek
    //
    //==============================================================================
    /// <summary>Steers the Bishop missile toward its target with small turn limits</summary>
    class procedure A_BishopMissileSeek(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopDecide
    //
    //==============================================================================
    /// <summary>With about 14 percent chance sends the Bishop to its blur state</summary>
    class procedure A_BishopDecide(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopDoBlur
    //
    //==============================================================================
    /// <summary>
    ///   Chooses a random number of blurs and thrusts the Bishop sideways or forward, playing the blur sound
    /// </summary>
    class procedure A_BishopDoBlur(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopSpawnBlur
    //
    //==============================================================================
    /// <summary>
    ///   Leaves a blur copy of the Bishop each tic; when the blurs are over it stops and returns to walking or
    ///   attacking
    /// </summary>
    class procedure A_BishopSpawnBlur(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopChase
    //
    //==============================================================================
    /// <summary>Chase action of the Bishop that also bobs it up and down on the float table</summary>
    class procedure A_BishopChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopPuff
    //
    //==============================================================================
    /// <summary>Spawns a rising smoke puff above the Bishop</summary>
    class procedure A_BishopPuff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopPainBlur
    //
    //==============================================================================
    /// <summary>
    ///   On pain, may start the blur state, otherwise spawns a pain blur image at a random offset with the Bishop angle
    /// </summary>
    class procedure A_BishopPainBlur(actor: Pmobj_t); static;

    //==============================================================================
    //
    // DragonSeek
    //
    //==============================================================================
    /// <summary>
    ///   Turns the Dragon toward its current waypoint and adjusts its horizontal and vertical momentum, limited by
    ///   threshold and maximum turn
    /// </summary>
    class procedure DragonSeek(actor: Pmobj_t; thresh: angle_t; turnMax: angle_t); static;

    //==============================================================================
    //
    // A_DragonInitFlight
    //
    //==============================================================================
    /// <summary>
    ///   Finds the first Dragon waypoint with the same TID and removes the Dragon from the TID list; returns to spawn
    ///   state if there is none
    /// </summary>
    class procedure A_DragonInitFlight(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonFlight
    //
    //==============================================================================
    /// <summary>
    ///   Flight action of the Dragon: follows the waypoints, moves toward the target when seen and starts attacks when
    ///   facing it
    /// </summary>
    class procedure A_DragonFlight(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonFlap
    //
    //==============================================================================
    /// <summary>Dragon flight tic that plays the wing flap sound or the active sound at random</summary>
    class procedure A_DragonFlap(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonAttack
    //
    //==============================================================================
    /// <summary>Fires the Dragon missile (DRAGON_FX) at its target</summary>
    class procedure A_DragonAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonFX2
    //
    //==============================================================================
    /// <summary>Spawns a burst of DRAGON_FX2 flames at random positions around the Dragon with staggered tics</summary>
    class procedure A_DragonFX2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonPain
    //
    //==============================================================================
    /// <summary>
    ///   Pain action of the Dragon: plays the pain sound and restarts the flight init if it has no waypoint yet
    /// </summary>
    class procedure A_DragonPain(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DragonCheckCrash
    //
    //==============================================================================
    /// <summary>Moves the dying Dragon to its crash state when it reaches the floor</summary>
    class procedure A_DragonCheckCrash(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DemonAttack1
    //
    //==============================================================================
    /// <summary>Chaos Serpent melee claw: damages the target with 2 hit dice when it is within melee range</summary>
    class procedure A_DemonAttack1(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DemonAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Chaos Serpent ranged attack: fires the fireball of its demon type raised by 30 units and plays the missile
    ///   fire sound
    /// </summary>
    class procedure A_DemonAttack2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DemonDeath
    //
    //==============================================================================
    /// <summary>
    ///   Throws the five chunks of a dying green demon in random directions, then removes the actor body
    /// </summary>
    class procedure A_DemonDeath(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Demon2Death
    //
    //==============================================================================
    /// <summary>
    ///   Throws the five chunks of a dying brown demon (Demon2) in random directions, then removes the actor body
    /// </summary>
    class procedure A_Demon2Death(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithInit
    //
    //==============================================================================
    /// <summary>Raises the Wraith 48 units off the floor and resets its float bob index</summary>
    class procedure A_WraithInit(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithRaiseInit
    //
    //==============================================================================
    /// <summary>
    ///   Starts the Wraith rise from the ground: becomes visible, shootable and solid, with floor clip equal to its
    ///   height
    /// </summary>
    class procedure A_WraithRaiseInit(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithRaise
    //
    //==============================================================================
    /// <summary>
    ///   Raises the Wraith out of the floor each tic and spawns dirt; goes to its chase state when fully risen
    /// </summary>
    class procedure A_WraithRaise(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithMelee
    //
    //==============================================================================
    /// <summary>
    ///   Wraith melee: when in range and a roll allows it, damages the target and heals itself by the same amount
    /// </summary>
    class procedure A_WraithMelee(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithMissile
    //
    //==============================================================================
    /// <summary>Fires the Wraith missile (WRAITHFX1) at the target and plays the fire sound</summary>
    class procedure A_WraithMissile(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithFX2
    //
    //==============================================================================
    /// <summary>Spawns two Wraith spark effects thrown sideways at random angles and speeds</summary>
    class procedure A_WraithFX2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithFX3
    //
    //==============================================================================
    /// <summary>Drops a random number of WRAITHFX3 ember effects at random offsets around the Wraith</summary>
    class procedure A_WraithFX3(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithFX4
    //
    //==============================================================================
    /// <summary>Randomly spawns Wraith trail effects (types 4 and 5) around the Wraith while it moves</summary>
    class procedure A_WraithFX4(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithLook
    //
    //==============================================================================
    /// <summary>Look action of the Wraith, same as A_Look</summary>
    class procedure A_WraithLook(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WraithChase
    //
    //==============================================================================
    /// <summary>
    ///   Chase action of the Wraith: bobs it up and down on the float table, chases and spawns trail effects
    /// </summary>
    class procedure A_WraithChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_EttinAttack
    //
    //==============================================================================
    /// <summary>Ettin melee attack: damages the target with 2 hit dice when it is within melee range</summary>
    class procedure A_EttinAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DropMace
    //
    //==============================================================================
    /// <summary>Ettin drops its mace as a thrown projectile that keeps the actor as its target</summary>
    class procedure A_DropMace(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FiredSpawnRock
    //
    //==============================================================================
    /// <summary>Spawns one of five random rock effects of the Fire Gargoyle at a random offset</summary>
    class procedure A_FiredSpawnRock(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FiredRocks
    //
    //==============================================================================
    /// <summary>Spawns five rock effects of the Fire Gargoyle at once</summary>
    class procedure A_FiredRocks(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FiredAttack
    //
    //==============================================================================
    /// <summary>Fire Gargoyle attack: fires its FIREDEMON_FX6 missile and plays the attack sound</summary>
    class procedure A_FiredAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SmBounce
    //
    //==============================================================================
    /// <summary>
    ///   Gives the small rock a bounce: sets it just above the floor with random upward and sideways momentum
    /// </summary>
    class procedure A_SmBounce(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FiredChase
    //
    //==============================================================================
    /// <summary>
    ///   Chase action of the Fire Gargoyle: bobs up and down in the air, keeps itself above the floor, strafes sideways
    ///   at 90 degrees when close, moves toward the target, and fires its missile or plays the active sound at random.
    /// </summary>
    class procedure A_FiredChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FiredSplotch
    //
    //==============================================================================
    /// <summary>Spawns two splotch effects that fly off in random directions</summary>
    class procedure A_FiredSplotch(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyLook
    //
    //==============================================================================
    /// <summary>Look action of the Ice Guy that also spawns an ice wisp at a random side offset now and then</summary>
    class procedure A_IceGuyLook(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyChase
    //
    //==============================================================================
    /// <summary>Chase action of the Ice Guy that also spawns drifting ice wisps with the actor momentum</summary>
    class procedure A_IceGuyChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyAttack
    //
    //==============================================================================
    /// <summary>Ice Guy attack: fires two ICEGUY_FX missiles from both sides of the body toward the target</summary>
    class procedure A_IceGuyAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyMissilePuff
    //
    //==============================================================================
    /// <summary>Spawns an ice puff just above the missile position</summary>
    class procedure A_IceGuyMissilePuff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FreezeDeathChunks
    //
    //==============================================================================
    /// <summary>
    ///   Shatters a frozen actor into random ice chunks and sound once it has stopped moving; waits if it still moves
    /// </summary>
    class procedure A_FreezeDeathChunks(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyDie
    //
    //==============================================================================
    /// <summary>Stops the dying Ice Guy, enlarges its height for the shatter and calls A_FreezeDeathChunks</summary>
    class procedure A_IceGuyDie(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceGuyMissileExplode
    //
    //==============================================================================
    /// <summary>Explodes the Ice Guy missile into eight ICEGUY_FX2 shards in a ring, aimed slightly down</summary>
    class procedure A_IceGuyMissileExplode(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcSpinBalls
    //
    //==============================================================================
    /// <summary>
    ///   Starts the Heresiarch orbiting balls: resets the defense and speed state and spawns the three spell balls
    ///   around the boss
    /// </summary>
    class procedure A_SorcSpinBalls(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcBallOrbit
    //
    //==============================================================================
    /// <summary>
    ///   Moves an orbiting Heresiarch ball around its parent according to the orbit mode and speed; the ball goes to
    ///   pain when the boss dies
    /// </summary>
    class procedure A_SorcBallOrbit(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpeedBalls
    //
    //==============================================================================
    /// <summary>Makes the Heresiarch balls accelerate toward terminal speed</summary>
    class procedure A_SpeedBalls(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SlowBalls
    //
    //==============================================================================
    /// <summary>Makes the Heresiarch balls decelerate back to the initial speed</summary>
    class procedure A_SlowBalls(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StopBalls
    //
    //==============================================================================
    /// <summary>
    ///   Stops the Heresiarch balls and chooses which ball (yellow, blue or green) will cast the next spell
    /// </summary>
    class procedure A_StopBalls(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AccelBalls
    //
    //==============================================================================
    /// <summary>
    ///   Raises the orbit speed of the Heresiarch balls by one step; stops them when the terminal speed is reached
    /// </summary>
    class procedure A_AccelBalls(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DecelBalls
    //
    //==============================================================================
    /// <summary>Lowers the orbit speed of the Heresiarch balls by one step until the target speed is reached</summary>
    class procedure A_DecelBalls(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcUpdateBallAngle
    //
    //==============================================================================
    /// <summary>
    ///   Advances the base orbit angle of the Heresiarch by the current speed (done by the first ball only)
    /// </summary>
    class procedure A_SorcUpdateBallAngle(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CastSorcererSpell
    //
    //==============================================================================
    /// <summary>
    ///   Casts the spell of the ball type: offense (yellow), defense (blue) or the third spell (green), after the cast
    ///   sound and the boss attack frame
    /// </summary>
    class procedure A_CastSorcererSpell(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcOffense1
    //
    //==============================================================================
    /// <summary>
    ///   Heresiarch offensive spell: fires two bouncing SORCFX1 missiles at plus and minus 70 degrees from the ball
    ///   direction
    /// </summary>
    class procedure A_SorcOffense1(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcOffense2
    //
    //==============================================================================
    /// <summary>
    ///   Heresiarch ball spell that fires a SORCFX4 missile with an angle swinging along a sine table, with rapid fire
    ///   timing
    /// </summary>
    class procedure A_SorcOffense2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcBossAttack
    //
    //==============================================================================
    /// <summary>Starts the Heresiarch ball acceleration at the initial speed for the boss attack</summary>
    class procedure A_SorcBossAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnFizzle
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a small fan of five spark effects (SORCSPARK1) in front of the actor when a Heresiarch missile fizzles
    ///   out
    /// </summary>
    class procedure A_SpawnFizzle(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcFX1Seek
    //
    //==============================================================================
    /// <summary>Bounce check plus homing steering of the bouncing Heresiarch missile SORCFX1</summary>
    class procedure A_SorcFX1Seek(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcFX2Split
    //
    //==============================================================================
    /// <summary>
    ///   Splits the Heresiarch SORCFX2 ball into two orbiting parts, one turning clockwise and one counter-clockwise,
    ///   then removes the original
    /// </summary>
    class procedure A_SorcFX2Split(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcFX2Orbit
    //
    //==============================================================================
    /// <summary>
    ///   Moves a SORCFX2 shield ball around the Heresiarch; it ends when the boss dies or the defence time is over,
    ///   then removes the boss protection flags
    /// </summary>
    class procedure A_SorcFX2Orbit(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnBishop
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a Dark Bishop at the position of the actor (removing it if the spot is blocked) and removes the actor
    /// </summary>
    class procedure A_SpawnBishop(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SmokePuffExit
    //
    //==============================================================================
    /// <summary>Spawns the smoke puff effect at the exit position of the Maulotaur summon</summary>
    class procedure A_SmokePuffExit(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcererBishopEntry
    //
    //==============================================================================
    /// <summary>Spawns the SORCFX3 explosion and plays the see sound as the Heresiarch Dark Bishop enters</summary>
    class procedure A_SorcererBishopEntry(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcFX4Check
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the lifetime of the SORCFX4 missile and sends it to its death state when the time is over
    /// </summary>
    class procedure A_SorcFX4Check(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcBallPop
    //
    //==============================================================================
    /// <summary>
    ///   Makes a Heresiarch ball pop out with random momentum and low gravity, setting its bounce factor and bounce
    ///   time
    /// </summary>
    class procedure A_SorcBallPop(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BounceCheck
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the bounce time of the ball and sends it to its death state at the end, with the big ball
    ///   explosion sound for the big balls
    /// </summary>
    class procedure A_BounceCheck(actor: Pmobj_t); static;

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
    class procedure A_FastChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FighterAttack
    //
    //==============================================================================
    /// <summary>Monster attack of the Fighter class boss: the fighter sword attack when it has a target</summary>
    class procedure A_FighterAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClericAttack
    //
    //==============================================================================
    /// <summary>Monster attack of the Cleric class boss: the holy spirit attack when it has a target</summary>
    class procedure A_ClericAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MageAttack
    //
    //==============================================================================
    /// <summary>Monster attack of the Mage class boss: the staff attack when it has a target</summary>
    class procedure A_MageAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClassBossHealth
    //
    //==============================================================================
    /// <summary>In coop network games multiplies the health of a class boss by 5 the first time it acts</summary>
    class procedure A_ClassBossHealth(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FreezeDeath
    //
    //==============================================================================
    /// <summary>
    ///   Starts the frozen death of an actor: random freeze time, solid and shootable ice body, quadruple height and
    ///   freeze sound; clears the player damage counters
    /// </summary>
    class procedure A_FreezeDeath(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceSetTics
    //
    //==============================================================================
    /// <summary>Sets a random duration for an ice head state: shorter on lava, longer on ice floors</summary>
    class procedure A_IceSetTics(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_IceCheckHeadDone
    //
    //==============================================================================
    /// <summary>Moves the ice head to its last state when the done marker (special2 = 666) is set</summary>
    class procedure A_IceCheckHeadDone(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxChase
    //
    //==============================================================================
    /// <summary>
    ///   Korax chase action: at half health teleports once and starts ACS script 249, then chases, fires, makes sounds
    ///   and teleports at random
    /// </summary>
    class procedure A_KoraxChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxStep
    //
    //==============================================================================
    /// <summary>Korax walking step with the standard chase action</summary>
    class procedure A_KoraxStep(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxStep2
    //
    //==============================================================================
    /// <summary>Korax walking step with the step sound and the standard chase action</summary>
    class procedure A_KoraxStep2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxBonePop
    //
    //==============================================================================
    /// <summary>Korax death effect: spawns six spirits flying out and starts ACS script 255</summary>
    class procedure A_KoraxBonePop(actor: Pmobj_t); static;

    //==============================================================================
    //
    // KSpiritInit
    //
    //==============================================================================
    /// <summary>
    ///   Initializes a Korax spirit: lifetime, parent Korax to swarm around, float bob index, turn values and a trail
    ///   of Holy tail objects
    /// </summary>
    class procedure KSpiritInit(spirit: Pmobj_t; korax: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxDecide
    //
    //==============================================================================
    /// <summary>
    ///   Korax picks his next attack: missile attack with high probability, otherwise the command attack
    /// </summary>
    class procedure A_KoraxDecide(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxMissile
    //
    //==============================================================================
    /// <summary>
    ///   Korax fires six missiles of one random kind (Wraith, Demon, Fire Gargoyle, Centaur or Serpent) from the six
    ///   arm positions
    /// </summary>
    class procedure A_KoraxMissile(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KoraxCommand
    //
    //==============================================================================
    /// <summary>
    ///   Korax command attack: spawns a lightning bolt beside him and starts one of ACS scripts 250 to 254
    /// </summary>
    class procedure A_KoraxCommand(actor: Pmobj_t); static;

    //==============================================================================
    //
    // KoraxFire1
    //
    //==============================================================================
    /// <summary>Fires a Korax missile of the given type from the first arm position (left, short extension)</summary>
    class procedure KoraxFire1(actor: Pmobj_t; _type: integer); static;

    //==============================================================================
    //
    // KoraxFire2
    //
    //==============================================================================
    /// <summary>Fires a Korax missile of the given type from the second arm position (left, long extension)</summary>
    class procedure KoraxFire2(actor: Pmobj_t; _type: integer); static;

    //==============================================================================
    //
    // KoraxFire3
    //
    //==============================================================================
    /// <summary>
    ///   Fires a Korax missile of the given type from the third arm position (left, long extension, other height)
    /// </summary>
    class procedure KoraxFire3(actor: Pmobj_t; _type: integer); static;

    //==============================================================================
    //
    // KoraxFire4
    //
    //==============================================================================
    /// <summary>Fires a Korax missile of the given type from the fourth arm position (right, short extension)</summary>
    class procedure KoraxFire4(actor: Pmobj_t; _type: integer); static;

    //==============================================================================
    //
    // KoraxFire5
    //
    //==============================================================================
    /// <summary>Fires a Korax missile of the given type from the fifth arm position (right, long extension)</summary>
    class procedure KoraxFire5(actor: Pmobj_t; _type: integer); static;

    //==============================================================================
    //
    // KoraxFire6
    //
    //==============================================================================
    /// <summary>
    ///   Fires a Korax missile of the given type from the sixth arm position (right, long extension, other height)
    /// </summary>
    class procedure KoraxFire6(actor: Pmobj_t; _type: integer); static;

    //==============================================================================
    //
    // A_KSpiritWeave
    //
    //==============================================================================
    /// <summary>
    ///   Moves a Korax spirit in a weaving path across its direction and up and down following the float bob table
    /// </summary>
    class procedure A_KSpiritWeave(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KSpiritSeeker
    //
    //==============================================================================
    /// <summary>
    ///   Turns the Korax spirit toward its target limited by threshold and maximum turn, then sets its momentum
    /// </summary>
    class procedure A_KSpiritSeeker(actor: Pmobj_t; thresh: angle_t; turnMax: angle_t); static;

    //==============================================================================
    //
    // A_KSpiritRoam
    //
    //==============================================================================
    /// <summary>
    ///   Roaming of a Korax spirit: dies when its lifetime ends, otherwise seeks its target, weaves and sometimes plays
    ///   the active sound
    /// </summary>
    class procedure A_KSpiritRoam(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KBolt
    //
    //==============================================================================
    /// <summary>Counts down the lifetime of a Korax lightning bolt segment and removes it when over</summary>
    class procedure A_KBolt(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KBoltRaise
    //
    //==============================================================================
    /// <summary>
    ///   Spawns the next Korax bolt segment above the current one while there is room below the ceiling
    /// </summary>
    class procedure A_KBoltRaise(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RaiseMobj
    //
    //==============================================================================
    /// <summary>
    ///   Raises a mobj out of the floor by lowering its floor clip (thrust floors by their speed); returns True when it
    ///   is completely up
    /// </summary>
    class function A_RaiseMobj(actor: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // A_SinkMobj
    //
    //==============================================================================
    /// <summary>
    ///   Sinks a mobj into the floor by raising its floor clip (thrust floors faster); returns True when it is
    ///   completely sunk
    /// </summary>
    class function A_SinkMobj(actor: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_CheckMeleeRange2
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the target is visible, at similar height and between one and two melee ranges away (the Serpent
    ///   lunge range); never for friendly pairs
    /// </summary>
    class function P_CheckMeleeRange2(actor: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_CheckMissileRange
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the monster may fire a missile now: needs sight, no reaction time left, not a friendly pair,
    ///   then a distance based random chance
    /// </summary>
    class function P_CheckMissileRange(actor: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // P_UpdateMorphedMonster
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the morph timer of a polymorphed monster and restores the original type when it expires; returns
    ///   True if the monster changed back
    /// </summary>
    class function P_UpdateMorphedMonster(actor: Pmobj_t; tics: integer): boolean; static;

    //==============================================================================
    //
    // A_BossDeath
    //
    //==============================================================================
    /// <summary>
    ///   On map 7, when a boss with the MAP07 boss flag dies, lowers the floor of tag 666 (first boss) or raises the
    ///   floor of tag 667 (second boss)
    /// </summary>
    class procedure A_BossDeath(actor: Pmobj_t); static;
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
    class procedure A_Chase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Scream
    //
    //==============================================================================
    /// <summary>
    ///   Plays the death scream of the actor (player sounds by class and falling splat), stopping the previous sound
    ///   first
    /// </summary>
    class procedure A_Scream(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the target is within melee range of the actor (scaled by factor) and visible, ignoring friendly
    ///   pairs
    /// </summary>
    class function P_CheckMeleeRange(actor: Pmobj_t; const factor: Integer = 1): boolean; static;

    //==============================================================================
    //
    // P_LookForPlayers
    //
    //==============================================================================
    /// <summary>
    ///   Looks for a player to target, scanning from the last one looked at (visible, alive, in range, in front unless
    ///   allaround); falls back to monsters if the only player is dead
    /// </summary>
    class function P_LookForPlayers(actor: Pmobj_t; allaround: boolean): boolean; static;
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
  mo: Pmobj_t;
  think: Pthinker_t;
begin
  think := TTickState.ThinkerCap.next;
  result := 0;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(think);
      if (mo.flags and MF_COUNTKILL <> 0) and (mo.health > 0) then
      begin
        mo.flags2 := mo.flags2 and not (MF2_NONSHOOTABLE + MF2_INVULNERABLE);
        mo.flags_ex := mo.flags_ex and not MF_EX_INVULNERABLE;
        mo.flags := mo.flags or MF_SHOOTABLE;
        TInteractionRoutines.P_DamageMobj(mo, nil, nil, 10000);
        inc(result);
      end;
    end;
   think := think.next;
  end;
end;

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

  if dist >= mrange then
  begin
    result := false;
    exit;
  end;

  if not TSightRoutines.P_CheckSight(actor, mo) then
  begin
    result := false;
    exit;
  end;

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

  result := true;
end;

//==============================================================================
//
// FUNC P_CheckMeleeRange2
//
//==============================================================================
class function THexenMonsterActions.P_CheckMeleeRange2(actor: Pmobj_t): boolean;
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

  mrange := TEnemyBaseRoutines.P_MeleeRange(actor);

  if (dist >= mrange * 2) or (dist < mrange) then
  begin
    result := false;
    exit;
  end;

  if not TSightRoutines.P_CheckSight(actor, mo) then
  begin
    result := false;
    exit;
  end;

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

  result := true;
end;

//==============================================================================
//
// FUNC P_CheckMissileRange
//
//==============================================================================
class function THexenMonsterActions.P_CheckMissileRange(actor: Pmobj_t): boolean;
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

  dist := TEngineFixedRoutines.FixedInt(TMapUtilRoutines.P_AproxDistance(actor.x - actor.target.x, actor.y - actor.target.y)) - 64;

  if actor.info.meleestate = 0 then // No melee attack, so fire more frequently
    dist := dist - 128;

  if actor.flags4_ex and MF4_EX_SHORTMRANGE <> 0 then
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
class function TMonsterBaseActions.P_LookForPlayers(actor: Pmobj_t; allaround: boolean): boolean;
var
  c: integer;
  stop: integer;
  player: Pplayer_t;
  an: angle_t;
  dist: fixed_t;
  initial: boolean;
begin
  if not TGameSession.NetGame and (TGameSession.Players[0].health <= 0) then
  begin
    result := TFriendRoutines.P_LookForMonsters(actor);
    exit;
  end;

  c := 0;
  stop := (actor.lastlook + MAXPLAYERS - 1) mod MAXPLAYERS;

  initial := true;
  while true do
  begin
    if initial then
      initial := false
    else
      actor.lastlook := (actor.lastlook + 1) mod MAXPLAYERS;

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

    if player.mo.flags and MF_SHADOW <> 0 then
      if actor.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
      begin // Player is invisible
        if (TMapUtilRoutines.P_AproxDistance(player.mo.x - actor.x, player.mo.y - actor.y) > 2 * MELEERANGE) and
           (TMapUtilRoutines.P_AproxDistance(player.mo.momx, player.mo.momy) < 5 * FRACUNIT) then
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

    if actor._type = Ord(MT_MINOTAUR) then
    begin
      if Pplayer_t(actor.special1) = player then
      begin
        continue;      // Don't target master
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
// ACTION ROUTINES
//
//==============================================================================

//==============================================================================
//
// A_Look
// Stay in state until a player is sighted.
//
//==============================================================================
class procedure THexenMonsterActions.A_Look(actor: Pmobj_t);
var
  targ: Pmobj_t;
  seeyou: boolean;
begin
  actor.threshold := 0; // any shot will wake up
  targ := Psubsector_t(actor.subsector).sector.soundtarget;
  seeyou := false;
  if (targ <> nil) and (targ.flags and MF_SHOOTABLE <> 0) then
  begin
    actor.target := targ;
    if  actor.flags and MF_AMBUSH <> 0 then
    begin
      if TSightRoutines.P_CheckSight(actor, targ) then
        seeyou := true;
    end
    else
      seeyou := true;
  end;

  if not seeyou then
    if not TEnemyBaseRoutines.P_LookForTargets(actor, false) then
      exit;

// go into chase state
  TMobjSoundRoutines.A_SeeSound1(actor);
  TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
end;

//==============================================================================
//
// A_Chase
//
// Actor has a melee attack, so it tries to close as fast as possible
//
//==============================================================================
class procedure TMonsterBaseActions.A_Chase(actor: Pmobj_t);
var
  delta: integer;
  nomissile: boolean;
begin
  if actor.reactiontime <> 0 then
    actor.reactiontime := actor.reactiontime - 1;

  // modify target threshold
  if actor.threshold <> 0 then
    actor.threshold := actor.threshold - 1;

  if TGameSession.GameSkill = sk_nightmare then
  begin // Monsters move faster in nightmare mode
    actor.tics := actor.tics - actor.tics div 2;
    if actor.tics < 3 then
      actor.tics := 3;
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
  if (actor.info.meleestate <> 0) and P_CheckMeleeRange(actor) then
  begin
    TMobjSoundRoutines.A_AttackSound1(actor);
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.meleestate));
    exit;
  end;

  // check for missile attack
  if actor.info.missilestate <> 0 then
  begin
    nomissile := false;
    if (TGameSession.GameSkill < sk_nightmare) and not TGameSession.FastParm and (actor.movecount <> 0) then
      nomissile := true
    else if not THexenMonsterActions.P_CheckMissileRange(actor) then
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

//
// make active sound
//
  if (actor.info.activesound <> 0) and (TEngineRandomRoutines.P_Random < 3) then
  begin
    if (actor._type = Ord(MT_BISHOP)) and (TEngineRandomRoutines.P_Random < 128) then
    begin
      TMobjSoundRoutines.A_SeeSound1(actor);
    end
    else if actor._type = Ord(MT_PIG) then
    begin
      TSoundRoutines.S_StartSound(actor, Ord(SFX_PIG_ACTIVE1) + (TEngineRandomRoutines.P_Random and 1));
    end
    else
      TMobjSoundRoutines.A_ActiveSound1(actor);
  end;

  if actor.strafecount > 0 then
    Dec(actor.strafecount);
end;

//==============================================================================
//
// PROC A_Pain
//
//==============================================================================
class procedure THexenMonsterActions.A_Pain(actor: Pmobj_t);
begin
  TMobjSoundRoutines.A_PainSound1(actor);
end;

//==============================================================================
//
// A_SetReflective
//
//==============================================================================
class procedure THexenMonsterActions.A_SetReflective(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex or MF2_EX_REFLECTIVE;

  if (actor._type = Ord(MT_CENTAUR)) or
     (actor._type = Ord(MT_CENTAURLEADER)) then
    TExtraRoutines.A_SetInvulnerable(actor);
end;

//==============================================================================
//
// A_UnSetReflective
//
//==============================================================================
class procedure THexenMonsterActions.A_UnSetReflective(actor: Pmobj_t);
begin
  actor.flags2_ex := actor.flags2_ex and not MF2_EX_REFLECTIVE;

  if (actor._type = Ord(MT_CENTAUR)) or
     (actor._type = Ord(MT_CENTAURLEADER)) then
    TExtraRoutines.A_UnSetInvulnerable(actor);
end;

//==============================================================================
//
// FUNC P_UpdateMorphedMonster
//
// Returns true if the pig morphs.
//
//==============================================================================
class function THexenMonsterActions.P_UpdateMorphedMonster(actor: Pmobj_t; tics: integer): boolean;
var
  fog: Pmobj_t;
  x, y, z: fixed_t;
  moType: mobjtype_t;
  mo: Pmobj_t;
  oldMonster: mobj_t;
begin
  actor.special1 := actor.special1 - tics;
  if actor.special1 > 0 then
  begin
    result := false;
    exit;
  end;

  moType := mobjtype_t(actor.special2);
  case moType of
    MT_WRAITHB,      // These must remain morphed
    MT_SERPENT,
    MT_SERPENTLEADER,
    MT_MINOTAUR:
      begin
        result := false;
        exit;
      end;
  end;
  x := actor.x;
  y := actor.y;
  z := actor.z;
  oldMonster := actor^;      // Save pig vars

  TMobjRoutines.P_RemoveMobjFromTIDList(actor);
  TMobjBaseRoutines.P_SetMobjState(actor, S_FREETARGMOBJ);
  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(moType));

  if not TMapBaseRoutines.P_TestMobjLocation(mo) = false then
  begin // Didn't fit
    TMobjBaseRoutines.P_RemoveMobj(mo);
    mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, oldMonster._type);
    mo.angle := oldMonster.angle;
    mo.flags := oldMonster.flags;
    mo.health := oldMonster.health;
    mo.target := oldMonster.target;
    mo.special := oldMonster.special;
    mo.special1 := 5 * TICRATE; // Next try in 5 seconds
    mo.special2 := Ord(moType);
    mo.tid := oldMonster.tid;
    TDelphiRoutines.memcpy(@mo.args, @oldMonster.args, 5);
    TMobjRoutines.P_InsertMobjIntoTIDList(mo, oldMonster.tid);
    result := false;
    exit;
  end;
  mo.angle := oldMonster.angle;
  mo.target := oldMonster.target;
  mo.tid := oldMonster.tid;
  mo.special := oldMonster.special;
  TDelphiRoutines.memcpy(@mo.args, @oldMonster.args, 5);
  TMobjRoutines.P_InsertMobjIntoTIDList(mo, oldMonster.tid);
  fog := TMobjBaseRoutines.P_SpawnMobj(x, y, z + TELEFOGHEIGHT, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(fog, Ord(SFX_TELEPORT));
  result := true;
end;

//==============================================================================
//
// PROC A_PigLook
//
//==============================================================================
class procedure THexenMonsterActions.A_PigLook(actor: Pmobj_t);
begin
  if P_UpdateMorphedMonster(actor, 10) then
    exit;

  A_Look(actor);
end;

//==============================================================================
//
// PROC A_PigChase
//
//==============================================================================
class procedure THexenMonsterActions.A_PigChase(actor: Pmobj_t);
begin
  if P_UpdateMorphedMonster(actor, 3) then
    exit;

  TMonsterBaseActions.A_Chase(actor);
end;

//==============================================================================
//
// A_PigAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_PigAttack(actor: Pmobj_t);
begin
  if P_UpdateMorphedMonster(actor, 18) then
    exit;

  if actor.target = nil then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, 2 + (TEngineRandomRoutines.P_Random and 1));
    TSoundRoutines.S_StartSound(actor, Ord(SFX_PIG_ATTACK));
  end;
end;

//==============================================================================
//
// A_PigPain
//
//==============================================================================
class procedure THexenMonsterActions.A_PigPain(actor: Pmobj_t);
begin
  A_Pain(actor);
  if actor.z <= actor.floorz then
    actor.momz := 7 * FRACUNIT div 2;
end;

//==============================================================================
//
// FaceMovementDirection
//
//==============================================================================
class procedure THexenMonsterActions.FaceMovementDirection(actor: Pmobj_t);
begin
  case actor.movedir of
    Ord(DI_EAST):
      actor.angle := $0;
    Ord(DI_NORTHEAST):
      actor.angle := $20000000;
    Ord(DI_NORTH):
      actor.angle := $40000000;
    Ord(DI_NORTHWEST):
      actor.angle := $60000000;
    Ord(DI_WEST):
      actor.angle := $80000000;
    Ord(DI_SOUTHWEST):
      actor.angle := $A0000000;
    Ord(DI_SOUTH):
      actor.angle := $C0000000;
    Ord(DI_SOUTHEAST):
      actor.angle := $E0000000;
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
class procedure THexenMonsterActions.A_MinotaurFade0(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_ALTSHADOW;
  actor.flags := actor.flags or MF_SHADOW;
end;

//==============================================================================
//
// A_MinotaurFade1
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurFade1(actor: Pmobj_t);
begin
  // Second level of transparency
  actor.flags := actor.flags and not MF_SHADOW;
  actor.flags := actor.flags or MF_ALTSHADOW;
end;

//==============================================================================
//
// A_MinotaurFade2
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurFade2(actor: Pmobj_t);
begin
  // Make fully visible
  actor.flags := actor.flags and not MF_SHADOW;
  actor.flags := actor.flags and not MF_ALTSHADOW;
end;

const
  MINOTAUR_LOOK_DIST = 16 * 54 * FRACUNIT;

//==============================================================================
//
// A_MinotaurLook
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurLook(actor: Pmobj_t);
var
  mo: Pmobj_t;
  player: Pplayer_t;
  think: Pthinker_t;
  dist: fixed_t;
  i: integer;
  master: Pmobj_t;
begin
  master := Pmobj_t(actor.special1);

  actor.target := nil;
  if TGameSession.DeathMatch <> 0 then // Quick search for players
  begin
    for i := 0 to MAXPLAYERS - 1 do
    begin
      if not TGameSession.PlayerInGame[i] then
        continue;
      player := @TGameSession.Players[i];
      mo := player.mo;
      if mo = master then
        continue;
      if mo.health <= 0 then
        continue;
      dist := TMapUtilRoutines.P_AproxDistance(actor.x - mo.x, actor.y - mo.y);
      if dist > MINOTAUR_LOOK_DIST then
        continue;
      actor.target := mo;
      break;
    end;
  end;

  if actor.target = nil then        // Near player monster search
  begin
    if (master <> nil) and (master.health > 0) and (master.player <> nil) then
      mo := TMapUtilRoutines.P_RoughMonsterSearch(master, 20)
    else
      mo := TMapUtilRoutines.P_RoughMonsterSearch(actor, 20);
    actor.target := mo;
  end;

  if actor.target = nil then        // Normal monster search
  begin
    think := TTickState.ThinkerCap.next;
    while think <> @TTickState.ThinkerCap do
    begin
      if @think._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
      begin
        think := think.next;
        continue;
      end;

      mo := Pmobj_t(think);
      if (mo.flags and MF_COUNTKILL = 0) or
         (mo.flags and MF_SHOOTABLE = 0) or
         (mo.health <= 0) then
      begin
        think := think.next;
        continue;
      end;

      dist := TMapUtilRoutines.P_AproxDistance(actor.x - mo.x, actor.y - mo.y);
      if dist > MINOTAUR_LOOK_DIST then
      begin
        think := think.next;
        continue;
      end;

      if (mo = master) or (mo = actor) then
      begin
        think := think.next;
        continue;
      end;

      if (mo._type = Ord(MT_MINOTAUR)) and
         (mo.special1 = actor.special1) then
      begin
        think := think.next;
        continue;
      end;

      actor.target := mo;
      break;      // Found mobj to attack
    end;
  end;

  if actor.target <> nil then
    TMobjBaseRoutines.P_SetMobjStateNF(actor, S_MNTR_WALK1)
  else
    TMobjBaseRoutines.P_SetMobjStateNF(actor, S_MNTR_ROAM1);
end;

//==============================================================================
//
// A_MinotaurRoam
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurRoam(actor: Pmobj_t);
var
  starttime: PInteger;
begin
  starttime := @actor.args[0];

  actor.flags := actor.flags and not MF_SHADOW;      // In pain caused him to
  actor.flags := actor.flags and not MF_ALTSHADOW;    // skip his fade in.

  if TTickState.LevelTime - starttime^ >= MAULATORTICS then
  begin
    TInteractionRoutines.P_DamageMobj(actor, nil, nil, 10000);
    exit;
  end;

  if TEngineRandomRoutines.P_Random < 30 then
    A_MinotaurLook(actor);    // adjust to closest target

  if TEngineRandomRoutines.P_Random < 6 then
  begin
    //Choose new direction
    actor.movedir := TEngineRandomRoutines.P_Random mod 8;
    FaceMovementDirection(actor);
  end;
  if not TEnemyBaseRoutines.P_Move(actor) then
  begin
    // Turn
    if TEngineRandomRoutines.P_Random and 1 <> 0 then
      actor.movedir := (actor.movedir + 1) mod 8
    else
      actor.movedir := (actor.movedir + 7) mod 8;
    FaceMovementDirection(actor);
  end;
end;

//==============================================================================
//
// A_MinotaurChase
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurChase(actor: Pmobj_t);
var
  starttime: PInteger;
begin
  starttime := @actor.args[0];

  actor.flags := actor.flags and not MF_SHADOW;      // In pain caused him to
  actor.flags := actor.flags and not MF_ALTSHADOW;    // skip his fade in.

  if TTickState.LevelTime - starttime^ >= MAULATORTICS then
  begin
    TInteractionRoutines.P_DamageMobj(actor, nil, nil, 10000);
    exit;
  end;

  if TEngineRandomRoutines.P_Random < 30 then
    A_MinotaurLook(actor);    // adjust to closest target

  if (actor.target = nil) or
     (actor.target.health <= 0) or
     (actor.target.flags and MF_SHOOTABLE = 0) then
  begin // look for a new target
    TMobjBaseRoutines.P_SetMobjState(actor, S_MNTR_LOOK1);
    exit;
  end;

  FaceMovementDirection(actor);
  actor.reactiontime := 0;

  // Melee attack
  if (actor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TMobjSoundRoutines.A_AttackSound1(actor);
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.meleestate));
    exit;
  end;

  // Missile attack
  if (actor.info.missilestate <> 0) and P_CheckMissileRange(actor) then
  begin
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.missilestate));
    exit;
  end;

  // chase towards target
  if not TEnemyBaseRoutines.P_Move(actor) then
    TEnemyBaseRoutines.P_NewChaseDir(actor);

  // Active sound
  if TEngineRandomRoutines.P_Random < 6 then
    TMobjSoundRoutines.A_ActiveSound1(actor);

end;

//==============================================================================
//
// PROC A_MinotaurAtk1
//
// Melee attack.
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurAtk1(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TSoundRoutines.S_StartSound(actor, Ord(SFX_MAULATOR_HAMMER_SWING));
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(4));
end;

const
  MNTR_CHARGE_SPEED = 23 * FRACUNIT;

//==============================================================================
//
// A_MinotaurDecide
// Choose a missile attack.
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurDecide(actor: Pmobj_t);
var
  angle: angle_t;
  target: Pmobj_t;
  dist: integer;
begin
  target := actor.target;
  if target = nil then
    exit;

  dist := TMapUtilRoutines.P_AproxDistance(actor.x - target.x, actor.y - target.y);
  if (target.z + target.height > actor.z) and
     (target.z + target.height < actor.z + actor.height) and
     (dist < 16 * 64 * FRACUNIT) and
     (dist > 1 * 64 * FRACUNIT) and
     (TEngineRandomRoutines.P_Random < 230) then
  begin // Charge attack
    // Don't call the state function right away
    TMobjBaseRoutines.P_SetMobjStateNF(actor, S_MNTR_ATK4_1);
    actor.flags := actor.flags or MF_SKULLFLY;
    TEnemyBaseRoutines.A_FaceTarget(actor);
    angle := actor.angle shr ANGLETOFINESHIFT;
    actor.momx := TEngineFixedRoutines.FixedMul(MNTR_CHARGE_SPEED, TEngineTableRoutines.finecosine[angle]);
    actor.momy := TEngineFixedRoutines.FixedMul(MNTR_CHARGE_SPEED, TEngineTableRoutines.finesine[angle]);
    actor.args[4] := TICRATE div 2; // Charge duration
  end
  else if (target.z = target.floorz) and
          (dist < 9 * 64 * FRACUNIT) and
          (TEngineRandomRoutines.P_Random < 100) then
  begin // Floor fire attack
    TMobjBaseRoutines.P_SetMobjState(actor, S_MNTR_ATK3_1);
    actor.special2 := 0;
  end
  else // Swing attack
    TEnemyBaseRoutines.A_FaceTarget(actor);
    // Don't need to call P_SetMobjState because the current state
    // falls through to the swing attack
end;

//==============================================================================
//
// PROC A_MinotaurCharge
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurCharge(actor: Pmobj_t);
var
  puff: Pmobj_t;
begin
  if actor.target = nil then
    exit;

  if actor.args[4] > 0 then
  begin
    puff := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_PUNCHPUFF));
    puff.momz := 2 * FRACUNIT;
    dec(actor.args[4]);
  end
  else
  begin
    actor.flags := actor.flags and not MF_SKULLFLY;
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
  end;
end;

//==============================================================================
//
// PROC A_MinotaurAtk2
//
// Swing attack.
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurAtk2(actor: Pmobj_t);
var
  mo: Pmobj_t;
  angle: angle_t;
  momz: fixed_t;
begin
  if actor.target = nil then
    exit;

  TSoundRoutines.S_StartSound(actor, Ord(SFX_MAULATOR_HAMMER_SWING));
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(3));
    exit;
  end;
  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_MNTRFX1));
  if mo <> nil then
  begin
    momz := mo.momz;
    angle := mo.angle;
    TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_MNTRFX1), angle - (ANG45 div 8), momz);
    TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_MNTRFX1), angle + (ANG45 div 8), momz);
    TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_MNTRFX1), angle - (ANG45 div 16), momz);
    TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_MNTRFX1), angle + (ANG45 div 16), momz);
  end;
end;

//==============================================================================
//
// PROC A_MinotaurAtk3
//
// Floor fire attack.
//
//==============================================================================
class procedure THexenMonsterActions.A_MinotaurAtk3(actor: Pmobj_t);
var
  mo: Pmobj_t;
  player: Pplayer_t;
begin
  if actor.target = nil then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(3));
    player := actor.target.player;
    if player <> nil then
    begin // Squish the player
      player.deltaviewheight := -16 * FRACUNIT;
    end;
  end
  else
  begin
    mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_MNTRFX2));
    if mo <> nil then
      TSoundRoutines.S_StartSound(mo, Ord(SFX_MAULATOR_HAMMER_HIT));
  end;
  if (TEngineRandomRoutines.P_Random < 192) and (actor.special2 = 0) then
  begin
    TMobjBaseRoutines.P_SetMobjState(actor, S_MNTR_ATK3_4);
    actor.special2 := 1;
  end;
end;

//==============================================================================
//
// PROC A_MntrFloorFire
//
//==============================================================================
class procedure THexenMonsterActions.A_MntrFloorFire(actor: Pmobj_t);
var
  mo: Pmobj_t;
  LX, LY: fixed_t;
begin
  actor.z := actor.floorz;
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := actor.y + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  LX := actor.x + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, ONFLOORZ, Ord(MT_MNTRFX3));
  mo.target := actor.target;
  mo.momx := 1; // Force block checking
  TMobjBaseRoutines.P_CheckMissileSpawn(mo);
end;

//==============================================================================
//
// PROC A_Scream
//
//==============================================================================
class procedure TMonsterBaseActions.A_Scream(actor: Pmobj_t);
var
  sound: integer;
  p: Pplayer_t;
begin
  TSoundRoutines.S_StopSound(actor);
  p := actor.player;
  if p <> nil then
  begin
    if p.morphTics <> 0 then
    begin
      TMobjSoundRoutines.A_DeathSound1(actor);
    end
    else
    begin
      // Handle the different player death screams
      if actor.momz <= -39 * FRACUNIT then
      begin // Falling splat
        sound := Ord(SFX_PLAYER_FALLING_SPLAT);
      end
      else if actor.health > -50 then
      begin // Normal death sound
        case p._class of
          PCLASS_FIGHTER:
            sound := Ord(SFX_PLAYER_FIGHTER_NORMAL_DEATH);
          PCLASS_CLERIC:
            sound := Ord(SFX_PLAYER_CLERIC_NORMAL_DEATH);
          PCLASS_MAGE:
            sound := Ord(SFX_PLAYER_MAGE_NORMAL_DEATH);
        else
          sound := Ord(SFX_NONE);
        end;
      end
      else if actor.health > -100 then
      begin // Crazy death sound
        case p._class of
          PCLASS_FIGHTER:
            sound := Ord(SFX_PLAYER_FIGHTER_CRAZY_DEATH);
          PCLASS_CLERIC:
            sound := Ord(SFX_PLAYER_CLERIC_CRAZY_DEATH);
          PCLASS_MAGE:
            sound := Ord(SFX_PLAYER_MAGE_CRAZY_DEATH);
        else
          sound := Ord(SFX_NONE);
        end;
      end
      else
      begin // Extreme death sound
        case p._class of
          PCLASS_FIGHTER:
            sound := Ord(SFX_PLAYER_FIGHTER_EXTREME1_DEATH);
          PCLASS_CLERIC:
            sound := Ord(SFX_PLAYER_CLERIC_EXTREME1_DEATH);
          PCLASS_MAGE:
            sound := Ord(SFX_PLAYER_MAGE_EXTREME1_DEATH);
        else
          sound := Ord(SFX_NONE);
        end;
        sound := sound + TEngineRandomRoutines.P_Random mod 3; // Three different extreme deaths
      end;
      TSoundRoutines.S_StartSound(actor, sound);
    end;
  end
  else
  begin
    TMobjSoundRoutines.A_DeathSound1(actor);
  end;
end;

//==============================================================================
//
// PROC A_Explode
//
// Handles a bunch of exploding things.
//
//==============================================================================
class procedure THexenMonsterActions.A_Explode(actor: Pmobj_t);
var
  damage: integer;
  distance: integer;
  damageSelf: boolean;
begin
  if actor.flags_ex and MF_EX_CUSTOMEXPLODE <> 0 then
  begin
    damage := actor.info.explosiondamage;
    distance := actor.info.explosionradius;
    TMapBaseRoutines.P_RadiusAttackEx(actor, actor.target, damage, distance);
  end
  else if actor.state.params <> nil then
  begin
    damage := actor.state.params.IntVal[0];
    distance := actor.state.params.IntVal[1];
    TMapBaseRoutines.P_RadiusAttackEx(actor, actor.target, damage, distance);
  end
  else
  begin
    damage := 128;
    distance := 128;
    damageSelf := true;
    case actor._type of
      Ord(MT_FIREBOMB): // Time Bombs
        begin
          actor.z := actor.z + 32 * FRACUNIT;
          actor.flags := actor.flags and not MF_SHADOW;
        end;
      Ord(MT_MNTRFX2): // Minotaur floor fire
        begin
          damage := 24;
        end;
      Ord(MT_BISHOP): // Bishop radius death
        begin
          damage := 25 + (TEngineRandomRoutines.P_Random and 15);
        end;
      Ord(MT_HAMMER_MISSILE): // Fighter Hammer
        begin
          damage := 128;
          damageSelf := false;
        end;
      Ord(MT_FSWORD_MISSILE): // Fighter Runesword
        begin
          damage := 64;
          damageSelf := false;
        end;
      Ord(MT_CIRCLEFLAME): // Cleric Flame secondary flames
        begin
          damage := 20;
          damageSelf := false;
        end;
      Ord(MT_SORCBALL1),   // Sorcerer balls
      Ord(MT_SORCBALL2),
      Ord(MT_SORCBALL3):
        begin
          distance := 255;
          damage := 255;
          actor.args[0] := 1;    // don't play bounce
        end;
      Ord(MT_SORCFX1):   // Sorcerer spell 1
        begin
          damage := 30;
        end;
      Ord(MT_SORCFX4):   // Sorcerer spell 4
        begin
          damage := 20;
        end;
      Ord(MT_TREEDESTRUCTIBLE):
        begin
          damage := 10;
        end;
      Ord(MT_DRAGON_FX2):
        begin
          damage := 80;
          damageSelf := false;
        end;
      Ord(MT_MSTAFF_FX):
        begin
          damage := 64;
          distance := 192;
          damageSelf := false;
        end;
      Ord(MT_MSTAFF_FX2):
        begin
          damage := 80;
          distance := 192;
          damageSelf := false;
        end;
      Ord(MT_POISONCLOUD):
        begin
          damage := 4;
          distance := 40;
        end;
      Ord(MT_ZXMAS_TREE),
      Ord(MT_ZSHRUB2):
        begin
          damage := 30;
          distance := 64;
        end;
    end;
    TMapBaseRoutines.P_RadiusAttack(actor, actor.target, damage, distance, damageSelf);
  end;
  if (actor.z <= actor.floorz + (distance * FRACUNIT)) or
     (actor._type <> Ord(MT_POISONCLOUD)) then
     TMobjBaseRoutines.P_HitFloor(actor);
end;

//==============================================================================
//
// PROC A_SkullPop
//
//==============================================================================
class procedure THexenMonsterActions.A_SkullPop(actor: Pmobj_t);
var
  mo: Pmobj_t;
  player: Pplayer_t;
begin
  if actor.player = nil then
    exit;

  actor.flags := actor.flags and not MF_SOLID;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 48 * FRACUNIT, Ord(MT_BLOODYSKULL));
  //mo.target := actor;
  mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
  mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
  mo.momz := FRACUNIT * 2 + (TEngineRandomRoutines.P_Random * 64);
  // Attach player mobj to bloody skull
  player := actor.player;
  actor.player := nil;
  actor.special1 := Ord(player._class);
  mo.player := player;
  mo.health := actor.health;
  mo.angle := actor.angle;
  player.mo := mo;
  player.lookdir := 0;
  player.damagecount := 32;
end;

//==============================================================================
//
// PROC A_CheckSkullFloor
//
//==============================================================================
class procedure THexenMonsterActions.A_CheckSkullFloor(actor: Pmobj_t);
begin
  if actor.z <= actor.floorz then
  begin
    TMobjBaseRoutines.P_SetMobjState(actor, S_BLOODYSKULLX1);
    TSoundRoutines.S_StartSound(actor, Ord(SFX_DRIP));
  end;
end;

//==============================================================================
//
// PROC A_CheckSkullDone
//
//==============================================================================
class procedure THexenMonsterActions.A_CheckSkullDone(actor: Pmobj_t);
begin
  if actor.special2 = 666 then
    TMobjBaseRoutines.P_SetMobjState(actor, S_BLOODYSKULLX2);
end;

//==============================================================================
//
// PROC A_CheckBurnGone
//
//==============================================================================
class procedure THexenMonsterActions.A_CheckBurnGone(actor: Pmobj_t);
begin
  if actor.special2 = 666 then
    TMobjBaseRoutines.P_SetMobjState(actor, S_PLAY_FDTH20);
end;

//==============================================================================
//
// PROC A_FreeTargMobj
//
//==============================================================================
class procedure THexenMonsterActions.A_FreeTargMobj(mo: Pmobj_t);
begin
  mo.momx := 0;
  mo.momy := 0;
  mo.momz := 0;
  mo.z := mo.ceilingz + 4 * FRACUNIT;
  mo.flags := mo.flags and not (MF_SHOOTABLE or MF_FLOAT or MF_SKULLFLY or MF_SOLID or MF_COUNTKILL);
  mo.flags := mo.flags or MF_CORPSE or MF_DROPOFF or MF_NOGRAVITY;
  mo.flags2 := mo.flags2 and not (MF2_PASSMOBJ or MF2_LOGRAV);
  mo.flags_ex := mo.flags_ex and not MF_EX_LOWGRAVITY;
  mo.flags2_ex := mo.flags2_ex and not MF2_EX_MEDIUMGRAVITY;
  mo.flags2 := mo.flags2 or MF2_DONTDRAW;
  mo.player := nil;
  mo.health := -1000;    // Don't resurrect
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
class procedure THexenMonsterActions.A_QueueCorpse(actor: Pmobj_t);
var
  corpse: Pmobj_t;
begin
  if TEnemyRulesData.corpseQueueSlot >= CORPSEQUEUESIZE then
  begin // Too many corpses - remove an old one
    corpse := TEnemyRulesData.corpseQueue[TEnemyRulesData.corpseQueueSlot mod CORPSEQUEUESIZE];
    if corpse <> nil then
      TMobjBaseRoutines.P_RemoveMobj(corpse);
  end;
  TEnemyRulesData.corpseQueue[TEnemyRulesData.corpseQueueSlot mod CORPSEQUEUESIZE] := actor;
  inc(TEnemyRulesData.corpseQueueSlot);
end;

//==============================================================================
// A_DeQueueCorpse
//
// Remove a mobj from the queue (for resurrection)
//
//==============================================================================
class procedure THexenMonsterActions.A_DeQueueCorpse(actor: Pmobj_t);
var
  slot: integer;
begin
  for slot := 0 to CORPSEQUEUESIZE - 1 do
  begin
    if TEnemyRulesData.corpseQueue[slot] = actor then
    begin
      TEnemyRulesData.corpseQueue[slot] := nil;
      exit;
    end;
  end;
end;

//==============================================================================
//
// P_InitCreatureCorpseQueue
//
//==============================================================================
class procedure THexenMonsterActions.P_InitCreatureCorpseQueue(corpseScan: boolean);
var
  think: Pthinker_t;
  mo: Pmobj_t;
begin
  // Initialize queue
  TEnemyRulesData.corpseQueueSlot := 0;
  TDelphiRoutines.memset(@TEnemyRulesData.corpseQueue, 0, SizeOf(Pmobj_t) * CORPSEQUEUESIZE);

  if not corpseScan then
    exit;

  // Search mobj list for corpses and place them in this queue
  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
    begin
      think := think.next;
      continue;
    end;

    mo := Pmobj_t(think);
    if mo.flags and MF_CORPSE = 0 then
    begin // Must be a corpse
      think := think.next;
      continue;
    end;

    if mo.flags and MF_ICECORPSE <> 0 then
    begin // Not ice corpses
      think := think.next;
      continue;
    end;

    // Only corpses that call A_QueueCorpse from death routine
    case mobjtype_t(mo._type) of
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
        A_QueueCorpse(mo);    // Add corpse to queue
    end;
    think := think.next;
  end;
end;

//==============================================================================
//
// A_AddPlayerCorpse
//
//==============================================================================
class procedure THexenMonsterActions.A_AddPlayerCorpse(actor: Pmobj_t);
begin
  TTickRoutines.P_World.AddEnemyCorpse(actor);
end;

//==============================================================================
//
// A_SerpentUnHide
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentUnHide(actor: Pmobj_t);
begin
  actor.flags2 := actor.flags2 and not MF2_DONTDRAW;
  actor.floorclip := 24 * FRACUNIT;
end;

//==============================================================================
//
// A_SerpentHide
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentHide(actor: Pmobj_t);
begin
  actor.flags2 := actor.flags2 or MF2_DONTDRAW;
  actor.floorclip := 0;
end;

//==============================================================================
//
// A_SerpentChase
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentChase(actor: Pmobj_t);
var
  delta: integer;
  oldX, oldY, oldFloor: integer;
begin
  if actor.reactiontime <> 0 then
    dec(actor.reactiontime);

  // Modify target threshold
  if actor.threshold <> 0 then
    dec(actor.threshold);

  if TGameSession.GameSkill = sk_nightmare then
  begin // Monsters move faster in nightmare mode
    actor.tics := actor.tics - actor.tics div 2;
    if actor.tics < 3 then
      actor.tics := 3;
  end;

//
// turn towards movement direction if not there yet
//
  if actor.movedir < 8 then
  begin
    actor.angle := actor.angle and $E0000000;
    delta := actor.angle - TDelphiRoutines._SHLW(actor.movedir, 29);
    if delta > 0 then
    begin
      actor.angle := actor.angle - ANG45;
    end
    else if delta < 0 then
    begin
      actor.angle := actor.angle + ANG45;
    end;
  end;

  if (actor.target = nil) or (actor.target.flags and MF_SHOOTABLE = 0) then
  begin // look for a new target
    if TEnemyBaseRoutines.P_LookForTargets(actor, true) then
    begin // got a new target
      exit;
    end;
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.spawnstate));
    exit;
  end;

//
// don't attack twice in a row
//
  if actor.flags and MF_JUSTATTACKED <> 0 then
  begin
    actor.flags := actor.flags and not MF_JUSTATTACKED;
    if TGameSession.GameSkill <> sk_nightmare then
      TEnemyBaseRoutines.P_NewChaseDir(actor);
    exit;
  end;

//
// check for melee attack
//
  if (actor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TMobjSoundRoutines.A_AttackSound1(actor);
    TMobjBaseRoutines.P_SetMobjState (actor, statenum_t(actor.info.meleestate));
    exit;
  end;

//
// possibly choose another target
//
  if TGameSession.NetGame and (actor.threshold = 0) and not TSightRoutines.P_CheckSight(actor, actor.target) then
    if TEnemyBaseRoutines.P_LookForTargets(actor,true) then
      exit;         // got a new target

//
// chase towards player
//
  oldX := actor.x;
  oldY := actor.y;
  oldFloor := Psubsector_t(actor.subsector).sector.floorpic;
  dec(actor.movecount);
  if (actor.movecount < 0) or not TEnemyBaseRoutines.P_Move(actor) then
    TEnemyBaseRoutines.P_NewChaseDir (actor);

  if Psubsector_t(actor.subsector).sector.floorpic <> oldFloor then
  begin
    TMapBaseRoutines.P_TryMove(actor, oldX, oldY);
    TEnemyBaseRoutines.P_NewChaseDir(actor);
  end;

//
// make active sound
//
  if TEngineRandomRoutines.P_Random < 3 then
    TMobjSoundRoutines.A_ActiveSound1(actor);
end;

//==============================================================================
//
// A_SerpentRaiseHump
//
// Raises the hump above the surface by raising the floorclip level
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentRaiseHump(actor: Pmobj_t);
begin
  actor.floorclip := actor.floorclip - 4 * FRACUNIT;
end;

//==============================================================================
//
// A_SerpentLowerHump
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentLowerHump(actor: Pmobj_t);
begin
  actor.floorclip := actor.floorclip + 4 * FRACUNIT;
end;

//==============================================================================
//
// A_SerpentHumpDecide
//
//    Decided whether to hump up, or if the mobj is a serpent leader,
//      to missile attack
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentHumpDecide(actor: Pmobj_t);
begin
  if actor._type = Ord(MT_SERPENTLEADER) then
  begin
    if TEngineRandomRoutines.P_Random > 30 then
    begin
      exit;
    end
    else if TEngineRandomRoutines.P_Random < 40 then
    begin // Missile attack
      TMobjBaseRoutines.P_SetMobjState(actor, S_SERPENT_SURFACE1);
      exit;
    end;
  end
  else if TEngineRandomRoutines.P_Random > 3 then
  begin
    exit;
  end;

  if not TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin // The hump shouldn't occur when within melee range
    if (actor._type = Ord(MT_SERPENTLEADER)) and (TEngineRandomRoutines.P_Random < 128) then
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, S_SERPENT_SURFACE1);
    end
    else
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, S_SERPENT_HUMP1);
      TSoundRoutines.S_StartSound(actor, Ord(SFX_SERPENT_ACTIVE));
    end;
  end;
end;

//==============================================================================
//
// A_SerpentBirthScream
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentBirthScream(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(actor, Ord(SFX_SERPENT_BIRTH));
end;

//==============================================================================
//
// A_SerpentDiveSound
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentDiveSound(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(actor, Ord(SFX_SERPENT_ACTIVE));
end;

//==============================================================================
//
// A_SerpentWalk
//
// Similar to A_Chase, only has a hardcoded entering of meleestate
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentWalk(actor: Pmobj_t);
var
  delta: integer;
begin
  if actor.reactiontime <> 0 then
  begin
    dec(actor.reactiontime);
  end;

  // Modify target threshold
  if actor.threshold <> 0 then
  begin
    dec(actor.threshold);
  end;

  if TGameSession.GameSkill = sk_nightmare then
  begin // Monsters move faster in nightmare mode
    actor.tics := actor.tics - actor.tics div 2;
    if actor.tics < 3 then
      actor.tics := 3;
  end;

//
// turn towards movement direction if not there yet
//
  if actor.movedir < 8 then
  begin
    actor.angle := actor.angle and $E0000000;
    delta := actor.angle - TDelphiRoutines._SHLW(actor.movedir, 29);
    if delta > 0 then
      actor.angle := actor.angle - ANG45
    else if delta < 0 then
      actor.angle := actor.angle + ANG45
  end;

  if (actor.target = nil) or (actor.target.flags and MF_SHOOTABLE = 0) then
  begin // look for a new target
    if TEnemyBaseRoutines.P_LookForTargets(actor, true) then
    begin // got a new target
      exit;
    end;
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.spawnstate));
    exit;
  end;

//
// don't attack twice in a row
//
  if actor.flags and MF_JUSTATTACKED <> 0 then
  begin
    actor.flags := actor.flags and not MF_JUSTATTACKED;
    if TGameSession.GameSkill <> sk_nightmare then
      TEnemyBaseRoutines.P_NewChaseDir(actor);
    exit;
  end;

//
// check for melee attack
//
  if (actor.info.meleestate <> 0) and TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TMobjSoundRoutines.A_AttackSound1(actor);
    TMobjBaseRoutines.P_SetMobjState(actor, S_SERPENT_ATK1);
    exit;
  end;
//
// possibly choose another target
//
  if TGameSession.NetGame and (actor.threshold = 0) and not TSightRoutines.P_CheckSight(actor, actor.target) then
    if TEnemyBaseRoutines.P_LookForTargets(actor,true) then
      exit;         // got a new target

//
// chase towards player
//
  dec(actor.movecount);
  if (actor.movecount < 0) or not TEnemyBaseRoutines.P_Move(actor) then
    TEnemyBaseRoutines.P_NewChaseDir(actor);
end;

//==============================================================================
//
// A_SerpentCheckForAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentCheckForAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  if actor._type = Ord(MT_SERPENTLEADER) then
  begin
    if not TMonsterBaseActions.P_CheckMeleeRange(actor) then
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, S_SERPENT_ATK1);
      exit;
    end;
  end;
  if P_CheckMeleeRange2(actor) then
  begin
    TMobjBaseRoutines.P_SetMobjState(actor, S_SERPENT_WALK1);
  end
  else if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    if TEngineRandomRoutines.P_Random < 32 then
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, S_SERPENT_WALK1);
    end
    else
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, S_SERPENT_ATK1);
    end;
  end;
end;

//==============================================================================
//
// A_SerpentChooseAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentChooseAttack(actor: Pmobj_t);
begin
  if (actor.target = nil) or TMonsterBaseActions.P_CheckMeleeRange(actor) then
    exit;

  if actor._type = Ord(MT_SERPENTLEADER) then
    TMobjBaseRoutines.P_SetMobjState(actor, S_SERPENT_MISSILE1);
end;

//==============================================================================
//
// A_SerpentMeleeAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentMeleeAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(5));
    TSoundRoutines.S_StartSound(actor, Ord(SFX_SERPENT_MELEEHIT));
  end;

  if TEngineRandomRoutines.P_Random < 96 then
    A_SerpentCheckForAttack(actor);
end;

//==============================================================================
//
// A_SerpentMissileAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentMissileAttack(actor: Pmobj_t);
begin
  if actor.target <> nil then
    TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_SERPENTFX));
end;

//==============================================================================
//
// A_SerpentHeadPop
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentHeadPop(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_SERPENT_HEAD));
end;

//==============================================================================
//
// A_SerpentSpawnGibs
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentSpawnGibs(actor: Pmobj_t);
var
  mo: Pmobj_t;
  LX, LY: fixed_t;
begin
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := actor.y + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  LX := actor.x + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, actor.floorz + FRACUNIT, Ord(MT_SERPENT_GIB1));
  if mo <> nil then
  begin
    mo.momx := (TEngineRandomRoutines.P_Random - 128) * 64;
    mo.momy := (TEngineRandomRoutines.P_Random - 128) * 64;
    mo.floorclip := 6 * FRACUNIT;
  end;
  LY := actor.y + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  LX := actor.x + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, actor.floorz + FRACUNIT, Ord(MT_SERPENT_GIB2));
  if mo <> nil then
  begin
    mo.momx := (TEngineRandomRoutines.P_Random - 128) * 64;
    mo.momy := (TEngineRandomRoutines.P_Random - 128) * 64;
    mo.floorclip := 6 * FRACUNIT;
  end;
  LY := actor.y + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  LX := actor.x + ((TEngineRandomRoutines.P_Random - 128) * $1000);
  mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, actor.floorz + FRACUNIT, Ord(MT_SERPENT_GIB3));
  if mo <> nil then
  begin
    mo.momx := (TEngineRandomRoutines.P_Random - 128) * 64;
    mo.momy := (TEngineRandomRoutines.P_Random - 128) * 64;
    mo.floorclip := 6 * FRACUNIT;
  end;
end;

//==============================================================================
//
// A_FloatGib
//
//==============================================================================
class procedure THexenMonsterActions.A_FloatGib(actor: Pmobj_t);
begin
  actor.floorclip := actor.floorclip - FRACUNIT;
end;

//==============================================================================
//
// A_SinkGib
//
//==============================================================================
class procedure THexenMonsterActions.A_SinkGib(actor: Pmobj_t);
begin
  actor.floorclip := actor.floorclip + FRACUNIT;
end;

//==============================================================================
//
// A_DelayGib
//
//==============================================================================
class procedure THexenMonsterActions.A_DelayGib(actor: Pmobj_t);
begin
  actor.tics := actor.tics - TEngineRandomRoutines.P_Random div 4;
end;

//==============================================================================
//
// A_SerpentHeadCheck
//
//==============================================================================
class procedure THexenMonsterActions.A_SerpentHeadCheck(actor: Pmobj_t);
begin
  if actor.z <= actor.floorz then
  begin
    if TMobjBaseRoutines.P_GetThingFloorType(actor) >= FLOOR_LIQUID then
    begin
      TMobjBaseRoutines.P_HitFloor(actor);
      TMobjBaseRoutines.P_SetMobjState(actor, S_NULL);
    end
    else
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, S_SERPENT_HEAD_X1);
    end;
  end;
end;

//==============================================================================
//
// A_CentaurAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_CentaurAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineRandomRoutines.P_Random mod 7 + 3);
end;

//==============================================================================
//
// A_CentaurAttack2
//
//==============================================================================
class procedure THexenMonsterActions.A_CentaurAttack2(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_CENTAUR_FX));
  TSoundRoutines.S_StartSound(actor, Ord(SFX_CENTAURLEADER_ATTACK));
end;

//==============================================================================
//
// A_CentaurDropStuff
//
//   Spawn shield/sword sprites when the centaur pulps
//
//==============================================================================
class procedure THexenMonsterActions.A_CentaurDropStuff(actor: Pmobj_t);
var
  mo: Pmobj_t;
  angle: angle_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_CENTAUR_SHIELD));
  if mo <> nil then
  begin
    angle := actor.angle + ANG90;
    mo.momz := FRACUNIT * 8 + (TEngineRandomRoutines.P_Random * 1024);
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random - 128) * 2048 + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random - 128) * 2048 + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_CENTAUR_SWORD));
  if mo <> nil then
  begin
    angle := actor.angle - ANG90;
    mo.momz := FRACUNIT * 8 + (TEngineRandomRoutines.P_Random * 1024);
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random - 128) * 2048 + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random - 128) * 2048 + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
end;

//==============================================================================
//
// A_CentaurDefend
//
//==============================================================================
class procedure THexenMonsterActions.A_CentaurDefend(actor: Pmobj_t);
begin
  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) and (TEngineRandomRoutines.P_Random < 32) then
  begin
    TExtraRoutines.A_UnSetInvulnerable(actor);
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.meleestate));
  end;
end;

//==============================================================================
//
// A_BishopAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TMobjSoundRoutines.A_AttackSound1(actor);

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(4))
  else
    actor.special1 := (TEngineRandomRoutines.P_Random and 3) + 5;
end;

//==============================================================================
//
// A_BishopAttack2
//
//    Spawns one of a string of bishop missiles
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopAttack2(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if (actor.target = nil) or (actor.special1 = 0) then
  begin
    actor.special1 := 0;
    TMobjBaseRoutines.P_SetMobjState(actor, S_BISHOP_WALK1);
    exit;
  end;

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_BISH_FX));
  if mo <> nil then
  begin
    mo.special1 := NativeInt(actor.target);
    mo.special2 := 16; // High word = x/y, Low word = z
  end;
  dec(actor.special1);
end;

//==============================================================================
//
// A_BishopMissileWeave
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopMissileWeave(actor: Pmobj_t);
var
  newX, newY: fixed_t;
  weaveXY, weaveZ: integer;
  angle: angle_t;
begin
  weaveXY := TEngineFixedRoutines.FixedInt(actor.special2);
  weaveZ := actor.special2 and $FFFF;
  angle := (actor.angle + ANG90) shr ANGLETOFINESHIFT;
  newX := actor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], FloatBobOffsets[weaveXY] * 2);
  newY := actor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], FloatBobOffsets[weaveXY] * 2);
  weaveXY := (weaveXY + 2) and 63;
  newX := newX + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], FloatBobOffsets[weaveXY] * 2);
  newY := newY + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], FloatBobOffsets[weaveXY] * 2);
  TMapBaseRoutines.P_TryMove(actor, newX, newY);
  actor.z := actor.z - FloatBobOffsets[weaveZ];
  weaveZ := (weaveZ + 2) and 63;
  actor.z := actor.z + FloatBobOffsets[weaveZ];
  actor.special2 := weaveZ + (weaveXY * FRACUNIT);
end;

//==============================================================================
//
// A_BishopMissileSeek
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopMissileSeek(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SeekerMissile(actor, ANG1 * 2, ANG1 * 3);
end;

//==============================================================================
//
// A_BishopDecide
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopDecide(actor: Pmobj_t);
begin
  if TEngineRandomRoutines.P_Random >= 220 then
    TMobjBaseRoutines.P_SetMobjState(actor, S_BISHOP_BLUR1);
end;

//==============================================================================
//
// A_BishopDoBlur
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopDoBlur(actor: Pmobj_t);
begin
  actor.special1 := (TEngineRandomRoutines.P_Random and 3) + 3; // Random number of blurs
  if TEngineRandomRoutines.P_Random < 120 then
    TCommonMovementActions.P_ThrustMobj(actor, actor.angle + ANG90, 11 * FRACUNIT)
  else if TEngineRandomRoutines.P_Random > 125 then
    TCommonMovementActions.P_ThrustMobj(actor, actor.angle - ANG90, 11 * FRACUNIT)
  else // Thrust forward
    TCommonMovementActions.P_ThrustMobj(actor, actor.angle, 11 * FRACUNIT);
  TSoundRoutines.S_StartSound(actor, Ord(SFX_BISHOP_BLUR));
end;

//==============================================================================
//
// A_BishopSpawnBlur
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopSpawnBlur(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  dec(actor.special1);
  if actor.special1 = 0 then
  begin
    actor.momx := 0;
    actor.momy := 0;
    if TEngineRandomRoutines.P_Random > 96 then
      TMobjBaseRoutines.P_SetMobjState(actor, S_BISHOP_WALK1)
    else
      TMobjBaseRoutines.P_SetMobjState(actor, S_BISHOP_ATK1);
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_BISHOPBLUR));
  if mo <> nil then
    mo.angle := actor.angle;
end;

//==============================================================================
//
// A_BishopChase
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopChase(actor: Pmobj_t);
begin
  actor.z := actor.z - TDelphiRoutines._SHR1(FloatBobOffsets[actor.special2]);
  actor.special2 := (actor.special2 + 4) and 63;
  actor.z := actor.z + TDelphiRoutines._SHR1(FloatBobOffsets[actor.special2]);
end;

//==============================================================================
//
// A_BishopPuff
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopPuff(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 40 * FRACUNIT, Ord(MT_BISHOP_PUFF));
  if mo <> nil then
    mo.momz := FRACUNIT div 2;
end;

//==============================================================================
//
// A_BishopPainBlur
//
//==============================================================================
class procedure THexenMonsterActions.A_BishopPainBlur(actor: Pmobj_t);
var
  mo: Pmobj_t;
  LX, LY, LZ: fixed_t;
begin
  if TEngineRandomRoutines.P_Random < 64 then
  begin
    TMobjBaseRoutines.P_SetMobjState(actor, S_BISHOP_BLUR1);
    exit;
  end;

  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LZ := actor.z + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $800;
  LY := actor.y + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $1000;
  LX := actor.x + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $1000;
  mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_BISHOPPAINBLUR));
  if mo <> nil then
    mo.angle := actor.angle;
end;

//==============================================================================
//
// DragonSeek
//
//==============================================================================
class procedure THexenMonsterActions.DragonSeek(actor: Pmobj_t; thresh: angle_t; turnMax: angle_t);
var
  dir: integer;
  dist: integer;
  delta: angle_t;
  angle: angle_t;
  target: Pmobj_t;
  search: integer;
  i: integer;
  bestArg: integer;
  bestAngle: angle_t;
  angleToSpot, angleToTarget: angle_t;
  mo: Pmobj_t;
  oldTarget: Pmobj_t;
  tangle: angle_t;
begin
  target := Pmobj_t(actor.special1);
  if target = nil then
    exit;

  dir := TCommonMovementActions.P_FaceMobj(actor, target, delta);
  if delta > thresh then
  begin
    delta := TDelphiRoutines._SHR1(delta);
    if delta > turnMax then
      delta := turnMax;
  end;
  if dir <> 0 then
  begin // Turn clockwise
    actor.angle := actor.angle + delta;
  end
  else
  begin // Turn counter clockwise
    actor.angle := actor.angle - delta;
  end;
  angle := actor.angle shr ANGLETOFINESHIFT;
  actor.momx := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finecosine[angle]);
  actor.momy := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finesine[angle]);
  if (actor.z + actor.height < target.z) or
     (target.z + target.height < actor.z) then
  begin
    dist := TMapUtilRoutines.P_AproxDistance(target.x - actor.x, target.y - actor.y);
    dist := dist div actor.info.speed;
    if dist < 1 then
      dist := 1;
    actor.momz := (target.z - actor.z) div dist;
  end
  else
  begin
    dist := TMapUtilRoutines.P_AproxDistance(target.x - actor.x, target.y - actor.y);
    dist := dist div actor.info.speed;
  end;
  if (target.flags and MF_SHOOTABLE <> 0) and (TEngineRandomRoutines.P_Random < 64) then
  begin // attack the destination mobj if it's attackable
    tangle := actor.angle - TRendererMain.R_PointToAngle2(actor.x, actor.y, target.x, target.y);
    if (tangle < ANG45 div 2) or (tangle > ANGLE_MAX - ANG45 div 2) then
    begin
      oldTarget := actor.target;
      actor.target := target;
      if TMonsterBaseActions.P_CheckMeleeRange(actor) then
      begin
        TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(10));
        TSoundRoutines.S_StartSound(actor, Ord(SFX_DRAGON_ATTACK));
      end
      else if (TEngineRandomRoutines.P_Random < 128) and P_CheckMissileRange(actor) then
      begin
        TMobjBaseRoutines.P_SpawnMissile(actor, target, Ord(MT_DRAGON_FX));
        TSoundRoutines.S_StartSound(actor, Ord(SFX_DRAGON_ATTACK));
      end;
      actor.target := oldTarget;
    end;
  end;
  if dist < 4 then
  begin // Hit the target thing
    if (actor.target <> nil) and (TEngineRandomRoutines.P_Random < 200) then
    begin
      bestArg := -1;
      bestAngle := ANGLE_MAX;
      angleToTarget := TRendererMain.R_PointToAngle2(actor.x, actor.y, actor.target.x, actor.target.y);
      for i := 0 to 4 do
      begin
        if target.args[i] = 0 then
          continue;

        search := -1;
        mo := P_FindMobjFromTID(target.args[i], @search);
        angleToSpot := TRendererMain.R_PointToAngle2(actor.x, actor.y, mo.x, mo.y);
        tangle := angleToSpot - angleToTarget;
        if (tangle < bestAngle) or (tangle > ANGLE_MAX - bestAngle) then
        begin
          bestAngle := tangle; // JVAL SOS
          bestArg := i;
        end;
      end;
      if bestArg <> -1 then
      begin
        search := -1;
        actor.special1 := NativeInt(P_FindMobjFromTID(target.args[bestArg], @search));
      end;
    end
    else
    begin
      repeat
        i := TDelphiRoutines._SHR2(TEngineRandomRoutines.P_Random) mod 5;
      until target.args[i] <> 0;
      search := -1;
      actor.special1 := NativeInt(P_FindMobjFromTID(target.args[i], @search));
    end;
  end;
end;

//==============================================================================
//
// A_DragonInitFlight
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonInitFlight(actor: Pmobj_t);
var
  search: integer;
begin
  search := -1;
  repeat  // find the first tid identical to the dragon's tid
    actor.special1 := NativeInt(P_FindMobjFromTID(actor.tid, @search));
    if search = -1 then
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.spawnstate));
      exit;
    end;
  until actor.special1 <> NativeInt(actor);
  TMobjRoutines.P_RemoveMobjFromTIDList(actor);
end;

//==============================================================================
//
// A_DragonFlight
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonFlight(actor: Pmobj_t);
var
  angle: angle_t;
  tangle: angle_t;
  angbool: boolean;
begin
  DragonSeek(actor, 4 * ANG1, 8 * ANG1);
  if actor.target <> nil then
  begin
    if actor.target.flags and MF_SHOOTABLE <> 0 then
    begin // target died
      actor.target := nil;
      exit;
    end;
    angle := TRendererMain.R_PointToAngle2(actor.x, actor.y, actor.target.x, actor.target.y);
    tangle := actor.angle - angle;
    angbool := (tangle < ANG45 div 2) or (tangle > ANGLE_MAX - ANG45 div 2);
    if angbool and TMonsterBaseActions.P_CheckMeleeRange(actor) then
    begin
      TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(8));
      TSoundRoutines.S_StartSound(actor, Ord(SFX_DRAGON_ATTACK));
    end
    else
    begin
      angbool := (tangle <= ANG1 * 20) or (tangle >= ANGLE_MAX - ANG1 * 20);
      if angbool then
      begin
        if TFriendRoutines.P_BothFriends(actor, actor.target) then
        begin
          actor.target := nil;
          exit;
        end;
        TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.missilestate));
        TSoundRoutines.S_StartSound(actor, Ord(SFX_DRAGON_ATTACK));
      end;
    end;
  end
  else
    TEnemyBaseRoutines.P_LookForTargets(actor, true);
end;

//==============================================================================
//
// A_DragonFlap
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonFlap(actor: Pmobj_t);
begin
  A_DragonFlight(actor);
  if TEngineRandomRoutines.P_Random < 240 then
    TSoundRoutines.S_StartSound(actor, Ord(SFX_DRAGON_WINGFLAP))
  else
    TMobjSoundRoutines.A_ActiveSound1(actor)
end;

//==============================================================================
//
// A_DragonAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonAttack(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_DRAGON_FX));
end;

//==============================================================================
//
// A_DragonFX2
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonFX2(actor: Pmobj_t);
var
  mo: Pmobj_t;
  i: integer;
  delay: integer;
  LX, LY, LZ: fixed_t;
begin
  delay := 16 + TDelphiRoutines._SHR3(TEngineRandomRoutines.P_Random);
  for i := 1 + (TEngineRandomRoutines.P_Random and 3) downto 0 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := actor.z + (TEngineRandomRoutines.P_Random - 128) * $1000;
    LY := actor.y + (TEngineRandomRoutines.P_Random - 128) * $4000;
    LX := actor.x + (TEngineRandomRoutines.P_Random - 128) * $4000;
    mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_DRAGON_FX2));
    if mo <> nil then
    begin
      mo.tics := delay + (TEngineRandomRoutines.P_Random and 3) * i * 2;
      mo.target := actor.target;
    end;
  end;
end;

//==============================================================================
//
// A_DragonPain
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonPain(actor: Pmobj_t);
begin
  A_Pain(actor);
  if actor.special1 = 0 then // no destination spot yet
    TMobjBaseRoutines.P_SetMobjState(actor, S_DRAGON_INIT);
end;

//==============================================================================
//
// A_DragonCheckCrash
//
//==============================================================================
class procedure THexenMonsterActions.A_DragonCheckCrash(actor: Pmobj_t);
begin
  if actor.z <= actor.floorz then
    TMobjBaseRoutines.P_SetMobjState(actor, S_DRAGON_CRASH1);
end;

//----------------------------------------------------------------------------
// Demon AI
//----------------------------------------------------------------------------

//==============================================================================
//
// A_DemonAttack1 (melee)
//
//==============================================================================
class procedure THexenMonsterActions.A_DemonAttack1(actor: Pmobj_t);
begin
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(2));
end;

//==============================================================================
//
// A_DemonAttack2 (missile)
//
//==============================================================================
class procedure THexenMonsterActions.A_DemonAttack2(actor: Pmobj_t);
var
  mo: Pmobj_t;
  fireBall: integer;
begin
  if actor._type = Ord(MT_DEMON) then
    fireBall := Ord(MT_DEMONFX1)
  else
    fireBall := Ord(MT_DEMON2FX1);
  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, fireBall);
  if mo <> nil then
  begin
    mo.z := mo.z + 30 * FRACUNIT;
    TSoundRoutines.S_StartSound(actor, Ord(SFX_DEMON_MISSILE_FIRE));
  end;
end;

//==============================================================================
//
// A_DemonDeath
//
//==============================================================================
class procedure THexenMonsterActions.A_DemonDeath(actor: Pmobj_t);
var
  mo: Pmobj_t;
  angle: angle_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_DEMONCHUNK1));
  if mo <> nil then
  begin
    angle := actor.angle + ANG90;
    mo.momz := 8 * FRACUNIT;
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_DEMONCHUNK2));
  if mo <> nil then
  begin
    angle := actor.angle - ANG90;
    mo.momz := 8 * FRACUNIT;
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_DEMONCHUNK3));
  if mo <> nil then
  begin
    angle := actor.angle - ANG90;
    mo.momz := 8 * FRACUNIT;
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_DEMONCHUNK4));
  if mo <> nil then
  begin
    angle := actor.angle - ANG90;
    mo.momz := 8 * FRACUNIT;
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT,
      TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT,
      TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_DEMONCHUNK5));
  if mo <> nil then
  begin
    angle := actor.angle - ANG90;
    mo.momz := 8 * FRACUNIT;
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
end;

//==============================================================================
//
// A_Demon2Death
//
//==============================================================================
class procedure THexenMonsterActions.A_Demon2Death(actor: Pmobj_t);
var
  mo: Pmobj_t;
  angle: angle_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_DEMON2CHUNK1));
  if mo <> nil then
  begin
    angle := actor.angle + ANG90;
    mo.momz := 8 * FRACUNIT;
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_DEMON2CHUNK2));
  if mo <> nil then
  begin
    angle := actor.angle - ANG90;
    mo.momz := 8 * FRACUNIT;
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_DEMON2CHUNK3));
  if mo <> nil then
  begin
    angle := actor.angle - ANG90;
    mo.momz := 8 * FRACUNIT;
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_DEMON2CHUNK4));
  if mo <> nil then
  begin
    angle := actor.angle - ANG90;
    mo.momz := 8 * FRACUNIT;
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 45 * FRACUNIT, Ord(MT_DEMON2CHUNK5));
  if mo <> nil then
  begin
    angle := actor.angle - ANG90;
    mo.momz := 8 * FRACUNIT;
    mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
    mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 1024) + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
    mo.target := actor;
  end;
end;

//==============================================================================
//
// A_SinkMobj
// Sink a mobj incrementally into the floor
//
//==============================================================================
class function THexenMonsterActions.A_SinkMobj(actor: Pmobj_t): boolean;
begin
  if actor.floorclip <  actor.info.height then
  begin
    case actor._type of
      Ord(MT_THRUSTFLOOR_DOWN),
      Ord(MT_THRUSTFLOOR_UP):
        actor.floorclip := actor.floorclip + 6 * FRACUNIT;
    else
      actor.floorclip := actor.floorclip + FRACUNIT;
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
class function THexenMonsterActions.A_RaiseMobj(actor: Pmobj_t): boolean;
begin
  result := true;
  // Raise a mobj from the ground
  if actor.floorclip > 0 then
  begin
    case actor._type of
      Ord(MT_WRAITHB):
        actor.floorclip := actor.floorclip - 2 * FRACUNIT;
      Ord(MT_THRUSTFLOOR_DOWN),
      Ord(MT_THRUSTFLOOR_UP):
        actor.floorclip := actor.floorclip - actor.special2 * FRACUNIT;
    else
      actor.floorclip := actor.floorclip - 2 * FRACUNIT;
    end;
    if actor.floorclip <= 0 then
    begin
      actor.floorclip := 0;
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
class procedure THexenMonsterActions.A_WraithInit(actor: Pmobj_t);
begin
  actor.z := actor.z + 48 * FRACUNIT;
  actor.special1 := 0;      // index into floatbob
end;

//==============================================================================
//
// A_WraithRaiseInit
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithRaiseInit(actor: Pmobj_t);
begin
  actor.flags2 := actor.flags2 and not MF2_DONTDRAW;
  actor.flags2 := actor.flags2 and not MF2_NONSHOOTABLE;
  actor.flags := actor.flags or MF_SHOOTABLE or MF_SOLID;
  actor.floorclip := actor.info.height;
end;

//==============================================================================
//
// A_WraithRaise
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithRaise(actor: Pmobj_t);
begin
  if A_RaiseMobj(actor) then
  begin
    // Reached it's target height
    TMobjBaseRoutines.P_SetMobjState(actor, S_WRAITH_CHASE1);
  end;

  THexenActions.P_SpawnDirt(actor, actor.radius);
end;

//==============================================================================
//
// A_WraithMelee
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithMelee(actor: Pmobj_t);
var
  amount: integer;
begin
  // Steal health from target and give to player
  if TMonsterBaseActions.P_CheckMeleeRange(actor) and (TEngineRandomRoutines.P_Random < 220) then
  begin
    amount := TEngineMapBlockRoutines.HITDICE(2);
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, amount);
    actor.health := actor.health + amount;
  end;
end;

//==============================================================================
//
// A_WraithMissile
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithMissile(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_WRAITHFX1));
  if mo <> nil then
    TSoundRoutines.S_StartSound(actor, Ord(SFX_WRAITH_MISSILE_FIRE));
end;

//==============================================================================
//
// A_WraithFX2 - spawns sparkle tail of missile
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithFX2(actor: Pmobj_t);
var
  mo: Pmobj_t;
  angle: angle_t;
  i: integer;
begin
  for i := 0 to 1 do
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_WRAITHFX2));
    if mo <> nil then
    begin
      if TEngineRandomRoutines.P_Random < 128 then
         angle := actor.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random, 22)
      else
         angle := actor.angle - TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random, 22);
      mo.momz := 0;
      mo.momx := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 128) + FRACUNIT, TEngineTableRoutines.finecosine[angle shr ANGLETOFINESHIFT]);
      mo.momy := TEngineFixedRoutines.FixedMul((TEngineRandomRoutines.P_Random * 128) + FRACUNIT, TEngineTableRoutines.finesine[angle shr ANGLETOFINESHIFT]);
      mo.target := actor;
      mo.floorclip := 10 * FRACUNIT;
    end;
  end;
end;

//==============================================================================
// A_WraithFX3
//
// Spawn an FX3 around the actor during attacks
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithFX3(actor: Pmobj_t);
var
  mo: Pmobj_t;
  numdropped: integer;
  i: integer;
begin
  numdropped := TEngineRandomRoutines.P_Random mod 15;
  for i := 0 to numdropped - 1 do
  begin
      mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_WRAITHFX3));
      if mo <> nil then
      begin
        mo.x := mo.x + (TEngineRandomRoutines.P_Random - 128) * 2048;
        mo.y := mo.y + (TEngineRandomRoutines.P_Random - 128) * 2048;
        mo.z := mo.z + (TEngineRandomRoutines.P_Random * 1024);
        mo.target := actor;
      end;
  end;
end;

//==============================================================================
// A_WraithFX4
//
// Spawn an FX4 during movement
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithFX4(actor: Pmobj_t);
var
  mo: Pmobj_t;
  chance: integer;
  spawn4, spawn5: boolean;
begin
  chance := TEngineRandomRoutines.P_Random;
  if chance < 10 then
  begin
    spawn4 := true;
    spawn5 := false;
  end
  else if chance < 20 then
  begin
    spawn4 := false;
    spawn5 := true;
  end
  else if chance < 25 then
  begin
    spawn4 := true;
    spawn5 := true;
  end
  else
  begin
    spawn4 := false;
    spawn5 := false;
  end;

  if spawn4 then
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_WRAITHFX4));
    if mo <> nil then
    begin
      mo.x := mo.x + (TEngineRandomRoutines.P_Random - 128) * $1000;
      mo.y := mo.y + (TEngineRandomRoutines.P_Random - 128) * $1000;
      mo.z := mo.z + (TEngineRandomRoutines.P_Random * 1024);
      mo.target := actor;
    end;
  end;

  if spawn5 then
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_WRAITHFX5));
    if mo <> nil then
    begin
      mo.x := mo.x + (TEngineRandomRoutines.P_Random - 128) * 2048;
      mo.y := mo.y + (TEngineRandomRoutines.P_Random - 128) * 2048;
      mo.z := mo.z + (TEngineRandomRoutines.P_Random * 1024);
      mo.target := actor;
    end;
  end;
end;

//==============================================================================
//
// A_WraithLook
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithLook(actor: Pmobj_t);
begin
//  A_WraithFX4(actor);    // too expensive
  A_Look(actor);
end;

//==============================================================================
//
// A_WraithChase
//
//==============================================================================
class procedure THexenMonsterActions.A_WraithChase(actor: Pmobj_t);
var
  weaveindex: integer;
begin
  weaveindex := actor.special1;
  actor.z := actor.z + FloatBobOffsets[weaveindex];
  actor.special1 := (weaveindex + 2) and 63;
//  if actor.floorclip > 0 then
//  begin
//    P_SetMobjState(actor, S_WRAITH_RAISE2);
//    exit;
//  end;
  TMonsterBaseActions.A_Chase(actor);
  A_WraithFX4(actor);
end;

//----------------------------------------------------------------------------
// Ettin AI
//----------------------------------------------------------------------------

//==============================================================================
//
// A_EttinAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_EttinAttack(actor: Pmobj_t);
begin
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(2));
end;

//==============================================================================
//
// A_DropMace
//
//==============================================================================
class procedure THexenMonsterActions.A_DropMace(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + TDelphiRoutines._SHR1(actor.height), Ord(MT_ETTIN_MACE));
  if mo <> nil then
  begin
    mo.momx := (TEngineRandomRoutines.P_Random - 128) * 2048;
    mo.momy := (TEngineRandomRoutines.P_Random - 128) * 2048;
    mo.momz := FRACUNIT * 10+(TEngineRandomRoutines.P_Random * 1024);
    mo.target := actor;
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
class procedure THexenMonsterActions.A_FiredSpawnRock(actor: Pmobj_t);
var
  mo: Pmobj_t;
  x, y, z: integer;
  rtype: integer;
begin
  case TEngineRandomRoutines.P_Random mod 5 of
    0: rtype := Ord(MT_FIREDEMON_FX1);
    1: rtype := Ord(MT_FIREDEMON_FX2);
    2: rtype := Ord(MT_FIREDEMON_FX3);
    3: rtype := Ord(MT_FIREDEMON_FX4);
  else
    rtype := Ord(MT_FIREDEMON_FX5);
  end;

  x := actor.x + (TEngineRandomRoutines.P_Random - 128) * $1000;
  y := actor.y + (TEngineRandomRoutines.P_Random - 128) * $1000;
  z := actor.z + (TEngineRandomRoutines.P_Random) * 2048;
  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, rtype);
  if mo <> nil then
  begin
    mo.target := actor;
    mo.momx := (TEngineRandomRoutines.P_Random - 128) * 1024;
    mo.momy := (TEngineRandomRoutines.P_Random - 128) * 1024;
    mo.momz := TEngineRandomRoutines.P_Random * 1024;
    mo.special1 := 2;    // Number bounces
  end;

  // Initialize fire demon
  actor.special2 := 0;
  actor.flags := actor.flags and not MF_JUSTATTACKED;
end;

//==============================================================================
//
// A_FiredRocks
//
//==============================================================================
class procedure THexenMonsterActions.A_FiredRocks(actor: Pmobj_t);
begin
  A_FiredSpawnRock(actor);
  A_FiredSpawnRock(actor);
  A_FiredSpawnRock(actor);
  A_FiredSpawnRock(actor);
  A_FiredSpawnRock(actor);
end;

//==============================================================================
//
// A_FiredAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_FiredAttack(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_FIREDEMON_FX6));
  if mo <> nil then
    TSoundRoutines.S_StartSound(actor, Ord(SFX_FIRED_ATTACK));
end;

//==============================================================================
//
// A_SmBounce
//
//==============================================================================
class procedure THexenMonsterActions.A_SmBounce(actor: Pmobj_t);
begin
  // give some more momentum (x,y,&z)
  actor.z := actor.floorz + FRACUNIT;
  actor.momz := (2 * FRACUNIT) + (TEngineRandomRoutines.P_Random * 1024);
  actor.momx := (TEngineRandomRoutines.P_Random mod 3) * FRACUNIT;
  actor.momy := (TEngineRandomRoutines.P_Random mod 3) * FRACUNIT;
end;

const
  FIREDEMON_ATTACK_RANGE = 64 * 8 * FRACUNIT;

//==============================================================================
//
// A_FiredChase
//
//==============================================================================
class procedure THexenMonsterActions.A_FiredChase(actor: Pmobj_t);
var
  weaveindex: integer;
  target: Pmobj_t;
  ang: angle_t;
  dist: fixed_t;
begin
  weaveindex := actor.special1;
  target := actor.target;

  if actor.reactiontime > 0 then
    dec(actor.reactiontime);
  if actor.threshold > 0 then
    dec(actor.threshold);

  // Float up and down
  actor.z := actor.z + FloatBobOffsets[weaveindex];
  actor.special1 := (weaveindex + 2) and 63;

  // Insure it stays above certain height
  if actor.z < actor.floorz + (64 * FRACUNIT) then
    actor.z := actor.z + 2 * FRACUNIT;

  if (target = nil) or (actor.target.flags and MF_SHOOTABLE = 0) then
  begin  // Invalid target
    TEnemyBaseRoutines.P_LookForTargets(actor, true);
    exit;
  end;

  // Strafe
  if actor.special2 > 0 then
  begin
    dec(actor.special2);
  end
  else
  begin
    actor.special2 := 0;
    actor.momx := 0;
    actor.momy := 0;
    dist := TMapUtilRoutines.P_AproxDistance(actor.x - target.x, actor.y - target.y);
    if dist < FIREDEMON_ATTACK_RANGE then
    begin
      if TEngineRandomRoutines.P_Random < 30 then
      begin
        ang := TRendererMain.R_PointToAngle2(actor.x, actor.y, target.x, target.y);
        if TEngineRandomRoutines.P_Random < 128 then
          ang := ang + ANG90
        else
          ang := ang - ANG90;
        ang := ang shr ANGLETOFINESHIFT;
        actor.momx := TEngineFixedRoutines.FixedMul(8 * FRACUNIT, TEngineTableRoutines.finecosine[ang]);
        actor.momy := TEngineFixedRoutines.FixedMul(8 * FRACUNIT, TEngineTableRoutines.finesine[ang]);
        actor.special2 := 3;    // strafe time
      end;
    end;
  end;

  FaceMovementDirection(actor);

  // Normal movement
  if actor.special2 = 0 then
  begin
    dec(actor.movecount);
    if (actor.movecount < 0) or not TEnemyBaseRoutines.P_Move(actor) then
      TEnemyBaseRoutines.P_NewChaseDir(actor);
  end;

  // Do missile attack
  if actor.flags and MF_JUSTATTACKED = 0 then
  begin
    if P_CheckMissileRange(actor) and (TEngineRandomRoutines.P_Random < 20) then
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.missilestate));
      actor.flags := actor.flags or MF_JUSTATTACKED;
      exit;
    end;
  end
  else
    actor.flags := actor.flags and not MF_JUSTATTACKED;

  // make active sound
  if TEngineRandomRoutines.P_Random < 3 then
    TMobjSoundRoutines.A_ActiveSound1(actor);
end;

//==============================================================================
//
// A_FiredSplotch
//
//==============================================================================
class procedure THexenMonsterActions.A_FiredSplotch(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x,actor.y,actor.z, Ord(MT_FIREDEMON_SPLOTCH1));
  if mo <> nil then
  begin
    mo.momx := (TEngineRandomRoutines.P_Random - 128) * 2048;
    mo.momy := (TEngineRandomRoutines.P_Random - 128) * 2048;
    mo.momz := FRACUNIT * 3 + (TEngineRandomRoutines.P_Random * 1024);
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_FIREDEMON_SPLOTCH2));
  if mo <> nil then
  begin
    mo.momx := (TEngineRandomRoutines.P_Random - 128) * 2048;
    mo.momy := (TEngineRandomRoutines.P_Random - 128) * 2048;
    mo.momz := FRACUNIT * 3 + (TEngineRandomRoutines.P_Random * 1024);
  end;
end;

//==============================================================================
//
// A_IceGuyLook
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyLook(actor: Pmobj_t);
var
  dist: fixed_t;
  an: fixed_t;
begin
  A_Look(actor);
  if TEngineRandomRoutines.P_Random < 64 then
  begin
    dist := TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * actor.radius);
    an := (actor.angle + ANG90) shr ANGLETOFINESHIFT;

    TMobjBaseRoutines.P_SpawnMobj(actor.x + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finecosine[an]),
                actor.y + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finesine[an]),
                actor.z + 60 * FRACUNIT,
                Ord(MT_ICEGUY_WISP1) + (TEngineRandomRoutines.P_Random and 1));
  end;
end;

//==============================================================================
//
// A_IceGuyChase
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyChase(actor: Pmobj_t);
var
  dist: fixed_t;
  an: fixed_t;
  mo: Pmobj_t;
begin
  TMonsterBaseActions.A_Chase(actor);
  if TEngineRandomRoutines.P_Random < 128 then
  begin
    dist := TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * actor.radius);
    an := (actor.angle + ANG90) shr ANGLETOFINESHIFT;

    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finecosine[an]),
                      actor.y + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finesine[an]),
                      actor.z + 60 * FRACUNIT,
                      Ord(MT_ICEGUY_WISP1) + (TEngineRandomRoutines.P_Random and 1));
    if mo <> nil then
    begin
      mo.momx := actor.momx;
      mo.momy := actor.momy;
      mo.momz := actor.momz;
      mo.target := actor;
    end;
  end;
end;

//==============================================================================
//
// A_IceGuyAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyAttack(actor: Pmobj_t);
var
  an: fixed_t;
begin
  if actor.target = nil then
    exit;

  an := (actor.angle + ANG90) shr ANGLETOFINESHIFT;
  TMobjBaseRoutines.P_SpawnMissileXYZ(actor.x + TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(actor.radius), TEngineTableRoutines.finecosine[an]),
                    actor.y + TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(actor.radius), TEngineTableRoutines.finesine[an]),
                    actor.z + 40 * FRACUNIT,
                    actor, actor.target,
                    Ord(MT_ICEGUY_FX));

  an := (actor.angle - ANG90) shr ANGLETOFINESHIFT;
  TMobjBaseRoutines.P_SpawnMissileXYZ(actor.x + TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(actor.radius), TEngineTableRoutines.finecosine[an]),
                    actor.y + TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(actor.radius), TEngineTableRoutines.finesine[an]),
                    actor.z + 40 * FRACUNIT,
                    actor, actor.target,
                    Ord(MT_ICEGUY_FX));

  TMobjSoundRoutines.A_AttackSound1(actor);
end;

//==============================================================================
//
// A_IceGuyMissilePuff
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyMissilePuff(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 2 * FRACUNIT, Ord(MT_ICEFX_PUFF));
end;

//==============================================================================
//
// A_IceGuyDie
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyDie(actor: Pmobj_t);
begin
  actor.momx := 0;
  actor.momy := 0;
  actor.momz := 0;
  actor.height := actor.height * 4;
  A_FreezeDeathChunks(actor);
end;

//==============================================================================
//
// A_IceGuyMissileExplode
//
//==============================================================================
class procedure THexenMonsterActions.A_IceGuyMissileExplode(actor: Pmobj_t);
var
  mo: Pmobj_t;
  i: integer;
begin
  for i := 0 to 7 do
  begin
    mo := TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_ICEGUY_FX2), i * ANG45,  -19661);
    if mo <> nil then
      mo.target := actor.target;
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
class procedure THexenMonsterActions.A_SorcSpinBalls(actor: Pmobj_t);
var
  mo: Pmobj_t;
  z: fixed_t;
begin
  A_SlowBalls(actor);
  actor.args[0] := 0;                  // Currently no defense
  actor.args[3] := SORC_NORMAL;
  actor.args[4] := SORCBALL_INITIAL_SPEED;    // Initial orbit speed
  actor.special1 := ANG1;
  z := actor.z - actor.floorclip + actor.info.height;

  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, z, Ord(MT_SORCBALL1));
  if mo <> nil then
  begin
    mo.target := actor;
    mo.special2 := SORCFX4_RAPIDFIRE_TIME;
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, z, Ord(MT_SORCBALL2));
  if mo <> nil then
    mo.target := actor;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, z, Ord(MT_SORCBALL3));
  if mo <> nil then
    mo.target := actor;
end;

//==============================================================================
//
// A_SorcBallOrbit
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcBallOrbit(actor: Pmobj_t);
var
  x, y: integer;
  angle, baseangle: angle_t;
  mode: integer;
  parent: Pmobj_t;
  dist: integer;
  prevangle: angle_t;
begin
  mode := actor.target.args[3];
  parent := Pmobj_t(actor.target);
  dist := parent.radius - (actor.radius  * 2);
  prevangle := actor.special1;
  if actor.target.health <= 0 then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.painstate));

  baseangle := angle_t(parent.special1);
  case actor._type of
    Ord(MT_SORCBALL1):
      angle := baseangle + BALL1_ANGLEOFFSET;
    Ord(MT_SORCBALL2):
      angle := baseangle + BALL2_ANGLEOFFSET;
    Ord(MT_SORCBALL3):
      angle := baseangle + BALL3_ANGLEOFFSET;
  else
    begin
      I_Error('A_SorcBallOrbit(): corrupted sorcerer');
      angle := 0;
    end;
  end;
  actor.angle := angle;
  angle := angle shr ANGLETOFINESHIFT;

  case mode of
    SORC_NORMAL:        // Balls rotating normally
      A_SorcUpdateBallAngle(actor);
    SORC_DECELERATE:    // Balls decelerating
      begin
        A_DecelBalls(actor);
        A_SorcUpdateBallAngle(actor);
      end;
    SORC_ACCELERATE:    // Balls accelerating
      begin
        A_AccelBalls(actor);
        A_SorcUpdateBallAngle(actor);
      end;
    SORC_STOPPING:      // Balls stopping
      begin
        if (parent.special2 = actor._type) and
           (parent.args[1] > SORCBALL_SPEED_ROTATIONS) and
           (abs(angle - (parent.angle shr ANGLETOFINESHIFT)) < (30 shl 5)) then
        begin
          // Can stop now
          actor.target.args[3] := SORC_FIRESPELL;
          actor.target.args[4] := 0;
          // Set angle so ball angle = sorcerer angle
          case actor._type of
            Ord(MT_SORCBALL1):
              parent.special1 := integer(parent.angle - BALL1_ANGLEOFFSET);
            Ord(MT_SORCBALL2):
              parent.special1 := integer(parent.angle - BALL2_ANGLEOFFSET);
            Ord(MT_SORCBALL3):
              parent.special1 := integer(parent.angle - BALL3_ANGLEOFFSET);
          end;
        end
        else
          A_SorcUpdateBallAngle(actor);
      end;
    SORC_FIRESPELL:      // Casting spell
      begin
        if parent.special2 = actor._type then
        begin
          // Put sorcerer into special throw spell anim
          if parent.health > 0 then
            TMobjBaseRoutines.P_SetMobjStateNF(parent, S_SORC_ATTACK1);

          if (actor._type = Ord(MT_SORCBALL1)) and (TEngineRandomRoutines.P_Random < 200) then
          begin
            TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_SPELLCAST));
            actor.special2 := SORCFX4_RAPIDFIRE_TIME;
            actor.args[4] := 128;
            parent.args[3] := SORC_FIRING_SPELL;
          end
          else
          begin
            A_CastSorcererSpell(actor);
            parent.args[3] := SORC_STOPPED;
          end;
        end;
      end;
    SORC_FIRING_SPELL:
      begin
        if parent.special2 = actor._type then
        begin
          dec(actor.special2);
          if actor.special2 <= 0 then
          begin
            // Done rapid firing
            parent.args[3] := SORC_STOPPED;
            // Back to orbit balls
            if parent.health > 0 then
              TMobjBaseRoutines.P_SetMobjStateNF(parent, S_SORC_ATTACK4);
          end
          else
          begin
            // Do rapid fire spell
            A_SorcOffense2(actor);
          end;
        end;
      end;
  end;

  if (angle < prevangle) and (parent.args[4] = SORCBALL_TERMINAL_SPEED) then
  begin
    inc(parent.args[1]);      // Bump rotation counter
    // Completed full rotation - make woosh sound
    TSoundRoutines.S_StartSound(actor, Ord(SFX_SORCERER_BALLWOOSH));
  end;
  actor.special1 := angle;    // Set previous angle
  x := parent.x + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finecosine[angle]);
  y := parent.y + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finesine[angle]);
  actor.x := x;
  actor.y := y;
  actor.z := parent.z - parent.floorclip + parent.info.height;
end;

//==============================================================================
// A_SpeedBalls
//
// Set balls to speed mode - actor is sorcerer
//
//==============================================================================
class procedure THexenMonsterActions.A_SpeedBalls(actor: Pmobj_t);
begin
  actor.args[3] := SORC_ACCELERATE;        // speed mode
  actor.args[2] := SORCBALL_TERMINAL_SPEED;    // target speed
end;

//==============================================================================
// A_SlowBalls
//
// Set balls to slow mode - actor is sorcerer
//
//==============================================================================
class procedure THexenMonsterActions.A_SlowBalls(actor: Pmobj_t);
begin
  actor.args[3] := SORC_DECELERATE;        // slow mode
  actor.args[2] := SORCBALL_INITIAL_SPEED;    // target speed
end;

//==============================================================================
// A_StopBalls
//
// Instant stop when rotation gets to ball in special2
//    actor is sorcerer
//
//==============================================================================
class procedure THexenMonsterActions.A_StopBalls(actor: Pmobj_t);
var
  chance: integer;
begin
  chance := TEngineRandomRoutines.P_Random;
  actor.args[3] := SORC_STOPPING;        // stopping mode
  actor.args[1] := 0;              // Reset rotation counter

  if (actor.args[0] <= 0) and (chance < 200) then
    actor.special2 := Ord(MT_SORCBALL2)  // Blue
  else if (actor.health < TDelphiRoutines._SHR1(actor.info.spawnhealth)) and (chance < 200) then
    actor.special2 := Ord(MT_SORCBALL3)  // Green
  else
    actor.special2 := Ord(MT_SORCBALL1); // Yellow
end;

//==============================================================================
// A_AccelBalls
//
// Increase ball orbit speed - actor is ball
//
//==============================================================================
class procedure THexenMonsterActions.A_AccelBalls(actor: Pmobj_t);
var
  sorc: Pmobj_t;
begin
  sorc := actor.target;
  if sorc.args[4] < sorc.args[2] then
  begin
    inc(sorc.args[4]);
  end
  else
  begin
    sorc.args[3] := SORC_NORMAL;
    if sorc.args[4] >= SORCBALL_TERMINAL_SPEED then
    begin
      // Reached terminal velocity - stop balls
      A_StopBalls(sorc);
    end;
  end;
end;

//==============================================================================
// A_DecelBalls
//
// Decrease ball orbit speed - actor is ball
//
//==============================================================================
class procedure THexenMonsterActions.A_DecelBalls(actor: Pmobj_t);
var
  sorc: Pmobj_t;
begin
  sorc := actor.target;
  if sorc.args[4] > sorc.args[2] then
  begin
    dec(sorc.args[4]);
  end
  else
  begin
    sorc.args[3] := SORC_NORMAL;
  end;
end;

//==============================================================================
// A_SorcUpdateBallAngle
//
// Update angle if first ball - actor is ball
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcUpdateBallAngle(actor: Pmobj_t);
begin
  if actor._type = Ord(MT_SORCBALL1) then
    actor.target.special1 := actor.target.special1 + ANG1 * actor.target.args[4];
end;

//==============================================================================
// A_CastSorcererSpell
//
// actor is ball
//
//==============================================================================
class procedure THexenMonsterActions.A_CastSorcererSpell(actor: Pmobj_t);
var
  mo: Pmobj_t;
  spell: integer;
  ang_1, ang_2: angle_t;
  z: fixed_t;
  parent: Pmobj_t;
begin
  spell := actor._type;
  parent := actor.target;

  TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_SPELLCAST));

  // Put sorcerer into throw spell animation
  if parent.health > 0 then
    TMobjBaseRoutines.P_SetMobjStateNF(parent, S_SORC_ATTACK4);

  case spell of
    Ord(MT_SORCBALL1):        // Offensive
      A_SorcOffense1(actor);
    Ord(MT_SORCBALL2):        // Defensive
      begin
        z := parent.z - parent.floorclip + SORC_DEFENSE_HEIGHT * FRACUNIT;
        mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, z, Ord(MT_SORCFX2));
        parent.flags2 := parent.flags2 or MF2_INVULNERABLE;
        parent.flags_ex := parent.flags_ex or MF_EX_INVULNERABLE;
        parent.flags2_ex := parent.flags2_ex or MF2_EX_REFLECTIVE;
        parent.args[0] := SORC_DEFENSE_TIME;
        if mo <> nil then
          mo.target := parent;
      end;
    Ord(MT_SORCBALL3):        // Reinforcements
      begin
        ang_1 := actor.angle - ANG45;
        ang_2 := actor.angle + ANG45;
        if actor.health < (actor.info.spawnhealth div 3) then
        begin  // Spawn 2 at a time
          mo := TMobjRoutines.P_SpawnMissileAngle(parent, Ord(MT_SORCFX3), ang_1, 4 * FRACUNIT);
          if mo <> nil then
            mo.target := parent;
          mo := TMobjRoutines.P_SpawnMissileAngle(parent, Ord(MT_SORCFX3), ang_2, 4 * FRACUNIT);
          if mo <> nil then
            mo.target := parent;
        end
        else
        begin
          if TEngineRandomRoutines.P_Random < 128 then
            ang_1 := ang_2;
          mo := TMobjRoutines.P_SpawnMissileAngle(parent, Ord(MT_SORCFX3), ang_1, 4 * FRACUNIT);
          if mo <> nil then
            mo.target := parent;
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
class procedure THexenMonsterActions.A_SorcOffense1(actor: Pmobj_t);
var
  mo: Pmobj_t;
  ang_1, ang_2: angle_t;
  parent: Pmobj_t;
begin
  parent := actor.target;

  ang_1 := actor.angle + ANG1 * 70;
  ang_2 := actor.angle - ANG1 * 70;

  mo := TMobjRoutines.P_SpawnMissileAngle(parent, Ord(MT_SORCFX1), ang_1, 0);
  if mo <> nil then
  begin
    mo.target := parent;
    mo.special1 := NativeInt(parent.target);
    mo.args[4] := BOUNCE_TIME_UNIT;
    mo.args[3] := 15;        // Bounce time in seconds
  end;

  mo := TMobjRoutines.P_SpawnMissileAngle(parent, Ord(MT_SORCFX1), ang_2, 0);
  if mo <> nil then
  begin
    mo.target := parent;
    mo.special1 := NativeInt(parent.target);
    mo.args[4] := BOUNCE_TIME_UNIT;
    mo.args[3] := 15;        // Bounce time in seconds
  end;
end;

//==============================================================================
// A_SorcOffense2
//
// Actor is ball
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcOffense2(actor: Pmobj_t);
var
  ang_1: angle_t;
  mo: Pmobj_t;
  index: integer;
  delta: angle_t;
  parent, dest: Pmobj_t;
  dist: integer;
begin
  parent := actor.target;
  dest := parent.target;

  index := actor.args[4] * 32;
  actor.args[4] := actor.args[4] + 15;
  delta := (TEngineTableRoutines.finesine[index]) * SORCFX4_SPREAD_ANGLE;
  delta := TEngineFixedRoutines.FixedInt(delta) * ANG1;
  ang_1 := actor.angle + delta;
  mo := TMobjRoutines.P_SpawnMissileAngle(parent, Ord(MT_SORCFX4), ang_1, 0);
  if mo <> nil then
  begin
    mo.special2 := TICRATE * 5 div 2;    // 5 seconds  // JVAL 2.5 seconds ????
    dist := TMapUtilRoutines.P_AproxDistance(dest.x - mo.x, dest.y - mo.y);
    dist := dist div mo.info.speed;
    if dist < 1 then
      dist := 1;
    mo.momz := (dest.z - mo.z) div dist;
  end;
end;

//==============================================================================
// A_SorcBossAttack
//
// Resume ball spinning
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcBossAttack(actor: Pmobj_t);
begin
  actor.args[3] := SORC_ACCELERATE;
  actor.args[2] := SORCBALL_INITIAL_SPEED;
end;

//==============================================================================
// A_SpawnFizzle
//
// spell cast magic fizzle
//
//==============================================================================
class procedure THexenMonsterActions.A_SpawnFizzle(actor: Pmobj_t);
var
  x, y, z: fixed_t;
  dist: fixed_t;
  angle: angle_t;
  speed: fixed_t;
  rangle: angle_t;
  mo: Pmobj_t;
  ix: integer;
begin
  dist := 5 * FRACUNIT;
  angle := actor.angle shr ANGLETOFINESHIFT;
  speed := actor.info.speed;

  x := actor.x + TEngineFixedRoutines.FixedMul(dist,TEngineTableRoutines.finecosine[angle]);
  y := actor.y + TEngineFixedRoutines.FixedMul(dist,TEngineTableRoutines.finesine[angle]);
  z := actor.z - actor.floorclip + TDelphiRoutines._SHR1(actor.height);
  for ix := 0 to 4 do
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_SORCSPARK1));
    if mo <> nil then
    begin
      rangle := angle + TDelphiRoutines._SHRW(TEngineRandomRoutines.P_Random mod 5, 1);
      mo.momx := TEngineFixedRoutines.FixedMul(TEngineRandomRoutines.P_Random mod speed, TEngineTableRoutines.finecosine[rangle]);
      mo.momy := TEngineFixedRoutines.FixedMul(TEngineRandomRoutines.P_Random mod speed, TEngineTableRoutines.finesine[rangle]);
      mo.momz := FRACUNIT * 2;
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
class procedure THexenMonsterActions.A_SorcFX1Seek(actor: Pmobj_t);
begin
  A_BounceCheck(actor);
  TMobjBaseRoutines.P_SeekerMissile(actor,ANG1 * 2,ANG1 * 6);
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
class procedure THexenMonsterActions.A_SorcFX2Split(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_SORCFX2));
  if mo <> nil then
  begin
    mo.target := actor.target;
    mo.args[0] := 0;                  // CW
    mo.special1 := actor.angle;       // Set angle
    TMobjBaseRoutines.P_SetMobjStateNF(mo, S_SORCFX2_ORBIT1);
  end;

  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_SORCFX2));
  if mo <> nil then
  begin
    mo.target := actor.target;
    mo.args[0] := 1;                  // CCW
    mo.special1 := actor.angle;       // Set angle
    TMobjBaseRoutines.P_SetMobjStateNF(mo, S_SORCFX2_ORBIT1);
  end;

  TMobjBaseRoutines.P_SetMobjStateNF(actor, S_NULL);
end;

//==============================================================================
// A_SorcFX2Orbit
//
// Orbit FX2 about sorcerer
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcFX2Orbit(actor: Pmobj_t);
var
  angle: angle_t;
  x, y, z: fixed_t;
  parent: Pmobj_t;
  dist: fixed_t;
begin
  parent := actor.target;
  dist := parent.info.radius;

  if (parent.health <= 0) or    // Sorcerer is dead
     (parent.args[0] = 0) then  // Time expired
  begin
    TMobjBaseRoutines.P_SetMobjStateNF(actor, statenum_t(actor.info.deathstate));
    parent.args[0] := 0;
    parent.flags2 := parent.flags2 and not MF2_INVULNERABLE;
    parent.flags_ex := parent.flags_ex and not MF_EX_INVULNERABLE; // JVAL old invulnerability flag
    parent.flags2_ex := parent.flags2_ex and not MF2_EX_REFLECTIVE;
  end;

  if actor.args[0] <> 0 then
  begin
    dec(parent.args[0]);
    if parent.args[0] <= 0 then    // Time expired
    begin
      TMobjBaseRoutines.P_SetMobjStateNF(actor, statenum_t(actor.info.deathstate));
      parent.args[0] := 0;
      parent.flags2_ex := parent.flags2_ex and not MF2_EX_REFLECTIVE;
    end;
  end;

  // Move to new position based on angle
  if actor.args[0] <> 0 then  // Counter clock-wise
  begin
    actor.special1 := actor.special1 + ANG1 * 10;
    angle := angle_t(actor.special1) shr ANGLETOFINESHIFT;
    x := parent.x + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finecosine[angle]);
    y := parent.y + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finesine[angle]);
    z := parent.z - parent.floorclip + SORC_DEFENSE_HEIGHT * FRACUNIT;
    z := z + TEngineFixedRoutines.FixedMul(15 * FRACUNIT, TEngineTableRoutines.finecosine[angle]);
    // Spawn trailer
    TMobjBaseRoutines.P_SpawnMobj(x,y,z, Ord(MT_SORCFX2_T1));
  end
  else              // Clock wise
  begin
    actor.special1 := actor.special1 - ANG1 * 10;
    angle := angle_t(actor.special1) shr ANGLETOFINESHIFT;
    x := parent.x + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finecosine[angle]);
    y := parent.y + TEngineFixedRoutines.FixedMul(dist, TEngineTableRoutines.finesine[angle]);
    z := parent.z - parent.floorclip + SORC_DEFENSE_HEIGHT * FRACUNIT;
    z := z + TEngineFixedRoutines.FixedMul(20 * FRACUNIT,TEngineTableRoutines.finesine[angle]);
    // Spawn trailer
    TMobjBaseRoutines.P_SpawnMobj(x,y,z, Ord(MT_SORCFX2_T1));
  end;

  actor.x := x;
  actor.y := y;
  actor.z := z;
end;

//==============================================================================
// A_SpawnBishop
//
//----------------------------------------------------------------------------
// Green spell - spawn bishops
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenMonsterActions.A_SpawnBishop(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_BISHOP));
  if mo <> nil then
    if not TMapBaseRoutines.P_TestMobjLocation(mo) then
      TMobjBaseRoutines.P_SetMobjState(mo, S_NULL);
  TMobjBaseRoutines.P_SetMobjState(actor, S_NULL);
end;

//==============================================================================
//
// A_SmokePuffExit
//
//==============================================================================
class procedure THexenMonsterActions.A_SmokePuffExit(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_MNTRSMOKEEXIT));
end;

//==============================================================================
//
// A_SorcererBishopEntry
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcererBishopEntry(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_SORCFX3_EXPLOSION));
  TMobjSoundRoutines.A_SeeSound1(actor);
end;

//==============================================================================
// A_SorcFX4Check
//
//----------------------------------------------------------------------------
// FX4 - rapid fire balls
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcFX4Check(actor: Pmobj_t);
begin
  dec(actor.special2);
  if actor.special2 <= 0 then
    TMobjBaseRoutines.P_SetMobjStateNF(actor, statenum_t(actor.info.deathstate));
end;

//==============================================================================
// A_SorcBallPop
//
//----------------------------------------------------------------------------
// Ball death - spawn stuff
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure THexenMonsterActions.A_SorcBallPop(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_BALLPOP));
  TExtraRoutines.A_LowGravity(actor);
  actor.momx := ((TEngineRandomRoutines.P_Random mod 10) - 5) * FRACUNIT;
  actor.momy := ((TEngineRandomRoutines.P_Random mod 10) - 5) * FRACUNIT;
  actor.momz := (2 + (TEngineRandomRoutines.P_Random mod 3)) * FRACUNIT;
  actor.special2 := 4 * FRACUNIT;    // Initial bounce factor
  actor.args[4] := BOUNCE_TIME_UNIT;  // Bounce time unit
  actor.args[3] := 5;          // Bounce time in seconds
end;

//==============================================================================
//
// A_BounceCheck
//
//==============================================================================
class procedure THexenMonsterActions.A_BounceCheck(actor: Pmobj_t);
begin
  dec(actor.args[4]);
  if actor.args[4] <= 0 then
  begin
    dec(actor.args[3]);
    if actor.args[3] <= 0 then
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.deathstate));
      case actor._type of
        Ord(MT_SORCBALL1),
        Ord(MT_SORCBALL2),
        Ord(MT_SORCBALL3):
          TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_BIGBALLEXPLODE));
        Ord(MT_SORCFX1):
          TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_HEADSCREAM));
      end;
    end
    else
      actor.args[4] := BOUNCE_TIME_UNIT;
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
class procedure THexenMonsterActions.A_FastChase(actor: Pmobj_t);
var
  delta: integer;
  dist: fixed_t;
  ang: angle_t;
  target: Pmobj_t;
  nomissile: boolean;
begin

  if actor.reactiontime > 0 then
    dec(actor.reactiontime);

  // Modify target threshold
  if actor.threshold > 0 then
    dec(actor.threshold);

  if TGameSession.GameSkill = sk_nightmare then
  begin // Monsters move faster in nightmare mode
    actor.tics := actor.tics - actor.tics div 2;
    if actor.tics < 3 then
      actor.tics := 3;
  end;

//
// turn towards movement direction if not there yet
//
  if actor.movedir < 8 then
  begin
    actor.angle := actor.angle and $E0000000;
    delta := actor.angle - TDelphiRoutines._SHLW(actor.movedir, 29);
    if delta > 0 then
      actor.angle := actor.angle - ANG45
    else if delta < 0 then
      actor.angle := actor.angle + ANG45;
  end;

  if (actor.target = nil) or (actor.target.flags and MF_SHOOTABLE = 0) then
  begin // look for a new target
    if TEnemyBaseRoutines.P_LookForTargets(actor, true) then
    begin // got a new target
      exit;
    end;
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.spawnstate));
    exit;
  end;

//
// don't attack twice in a row
//
  if actor.flags and MF_JUSTATTACKED <> 0 then
  begin
    actor.flags := actor.flags and not MF_JUSTATTACKED;
    if TGameSession.GameSkill <> sk_nightmare then
      TEnemyBaseRoutines.P_NewChaseDir(actor);
    exit;
  end;

  // Strafe
  if actor.special2 > 0 then
    dec(actor.special2)
  else
  begin
    target := actor.target;
    actor.special2 := 0;
    actor.momx := 0;
    actor.momy := 0;
    dist := TMapUtilRoutines.P_AproxDistance(actor.x - target.x, actor.y - target.y);
    if dist < CLASS_BOSS_STRAFE_RANGE then
    begin
      if TEngineRandomRoutines.P_Random < 100 then
      begin
        ang := TRendererMain.R_PointToAngle2(actor.x, actor.y, target.x, target.y);
        if TEngineRandomRoutines.P_Random < 128 then
          ang := ang + ANG90
        else
          ang := ang - ANG90;
        ang := ang shr ANGLETOFINESHIFT;
        actor.momx := TEngineFixedRoutines.FixedMul(13 * FRACUNIT, TEngineTableRoutines.finecosine[ang]);
        actor.momy := TEngineFixedRoutines.FixedMul(13 * FRACUNIT, TEngineTableRoutines.finesine[ang]);
        actor.special2 := 3;    // strafe time
      end;
    end;
  end;

//
// check for missile attack
//

  if actor.info.missilestate <> 0 then
  begin
    nomissile := false;
    if (TGameSession.GameSkill < sk_nightmare) and (actor.movecount <> 0) then
      nomissile := true;
    if not P_CheckMissileRange(actor) then
      nomissile := true;
    if not nomissile then
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.missilestate));
      actor.flags := actor.flags or MF_JUSTATTACKED;
    end;
  end;

//
// possibly choose another target
//
  if TGameSession.NetGame and (actor.threshold = 0) and not TSightRoutines.P_CheckSight(actor, actor.target) then
    if TEnemyBaseRoutines.P_LookForTargets(actor,true) then
      exit;         // got a new target

//
// chase towards player
//
  if actor.special2 = 0 then
  begin
    dec(actor.movecount);
    if (actor.movecount < 0) or not TEnemyBaseRoutines.P_Move(actor) then
      TEnemyBaseRoutines.P_NewChaseDir(actor);
  end;
end;

//==============================================================================
//
// A_FighterAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_FighterAttack(actor: Pmobj_t);
begin
  if actor.target <> nil then
    THexenWeaponActions.A_FSwordAttack2(actor);
end;

//==============================================================================
//
// A_ClericAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_ClericAttack(actor: Pmobj_t);
begin
  if actor.target <> nil then
    THexenWeaponActions.A_CHolyAttack3(actor);
end;

//==============================================================================
//
// A_MageAttack
//
//==============================================================================
class procedure THexenMonsterActions.A_MageAttack(actor: Pmobj_t);
begin
  if actor.target <> nil then
    THexenWeaponActions.A_MStaffAttack2(actor);
end;

//==============================================================================
//
// A_ClassBossHealth
//
//==============================================================================
class procedure THexenMonsterActions.A_ClassBossHealth(actor: Pmobj_t);
begin
  if TGameSession.NetGame and (TGameSession.DeathMatch <> 0) then   // co-op only
    if actor.special1 = 0 then
    begin
      actor.health := actor.health * 5;
      actor.special1 := 1;  // has been initialized
    end;
end;

//==============================================================================
//
// A_FreezeDeath
//
//==============================================================================
class procedure THexenMonsterActions.A_FreezeDeath(actor: Pmobj_t);
var
  p: Pplayer_t;
begin
  actor.tics := 75 + TEngineRandomRoutines.P_Random + TEngineRandomRoutines.P_Random;
  actor.flags := actor.flags or MF_SOLID or MF_SHOOTABLE or MF_NOBLOOD;
  actor.flags2 := actor.flags2 or MF2_PUSHABLE or MF2_TELESTOMP or MF2_PASSMOBJ or MF2_SLIDE;
  actor.height := actor.height * 4;
  TSoundRoutines.S_StartSound(actor, Ord(SFX_FREEZE_DEATH));

  p := actor.player;
  if p <> nil then
  begin
    p.damagecount := 0;
    p.poisoncount := 0;
    p.bonuscount := 0;
    if p = @TGameSession.Players[TGameSession.ConsolePlayer] then
      TStatusBarRoutines.SB_PaletteFlash(false);
  end
  else if (actor.flags and MF_COUNTKILL <> 0) and (actor.special <> 0) then
  begin // Initiate monster death actions
    P_ExecuteLineSpecial(actor.special, @actor.args, nil, 0, actor);
  end;
end;

//==============================================================================
//
// A_IceSetTics
//
//==============================================================================
class procedure THexenMonsterActions.A_IceSetTics(actor: Pmobj_t);
var
  floor: integer;
begin
  actor.tics := 70 + (TEngineRandomRoutines.P_Random and 63);
  floor := TMobjBaseRoutines.P_GetThingFloorType(actor);
  if floor = FLOOR_LAVA then
    actor.tics := TDelphiRoutines._SHR2(actor.tics)
  else if floor = FLOOR_ICE then
    actor.tics := actor.tics * 2;
end;

//==============================================================================
//
// A_IceCheckHeadDone
//
//==============================================================================
class procedure THexenMonsterActions.A_IceCheckHeadDone(actor: Pmobj_t);
begin
  if actor.special2 = 666 then
    TMobjBaseRoutines.P_SetMobjState(actor, S_ICECHUNK_HEAD2);
end;

//==============================================================================
//
// A_FreezeDeathChunks
//
//==============================================================================
class procedure THexenMonsterActions.A_FreezeDeathChunks(actor: Pmobj_t);
var
  i: integer;
  mo: Pmobj_t;
  LX, LY, LZ: fixed_t;
begin
  if (actor.momx <> 0) or (actor.momy <> 0) or (actor.momz <> 0) then
  begin
    actor.tics := 3 * TICRATE;
    exit;
  end;

  TSoundRoutines.S_StartSound(actor, Ord(SFX_FREEZE_SHATTER));

  for i := 12 + (TEngineRandomRoutines.P_Random and 15) downto 0 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := actor.z + (TEngineRandomRoutines.P_Random * actor.height div 255);
    LY := actor.y + TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * actor.radius);
    LX := actor.x + TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * actor.radius);
    mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_ICECHUNK));
    if mo <> nil then
    begin
      TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(mo.info.spawnstate + (TEngineRandomRoutines.P_Random mod 3)));
      mo.momz := TEngineFixedRoutines.FixedDiv(mo.z-actor.z, actor.height) * 4;
      mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
      mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
      A_IceSetTics(mo); // set a random tic wait
    end;
  end;

  for i := 12 + (TEngineRandomRoutines.P_Random and 15) downto 0 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := actor.z + (TEngineRandomRoutines.P_Random * actor.height div 255);
    LY := actor.y + TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * actor.radius);
    LX := actor.x + TDelphiRoutines._SHR7((TEngineRandomRoutines.P_Random - 128) * actor.radius);
    mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_ICECHUNK));
    if mo <> nil then
    begin
      TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(mo.info.spawnstate + (TEngineRandomRoutines.P_Random mod 3)));
      mo.momz := TEngineFixedRoutines.FixedDiv(mo.z - actor.z, actor.height) * 4;
      mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
      mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
      A_IceSetTics(mo); // set a random tic wait
    end;
  end;

  if actor.player <> nil then
  begin // attach the player's view to a chunk of ice
    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + PVIEWHEIGHT, Ord(MT_ICECHUNK));
    TMobjBaseRoutines.P_SetMobjState(mo, S_ICECHUNK_HEAD);
    mo.momz := TEngineFixedRoutines.FixedDiv(mo.z - actor.z, actor.height) * 4;
    mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    mo.flags2 := mo.flags2 or MF2_ICEDAMAGE; // used to force blue palette
    mo.flags2 := mo.flags2 and not MF2_FLOORCLIP;
    mo.player := actor.player;
    actor.player := nil;
    mo.health := actor.health;
    mo.angle := actor.angle;
    Pplayer_t(mo.player).mo := mo;
    Pplayer_t(mo.player).lookdir := 0;
  end;
  TMobjRoutines.P_RemoveMobjFromTIDList(actor);
  TMobjBaseRoutines.P_SetMobjState(actor, S_FREETARGMOBJ);
  actor.flags2 := actor.flags2 or MF2_DONTDRAW;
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
class procedure THexenMonsterActions.A_KoraxChase(actor: Pmobj_t);
var
  spot: Pmobj_t;
  lastfound: integer;
  args: array[0..2] of byte;
begin
  args[0] := 0;
  args[1] := 0;
  args[2] := 0;

  if (actor.special2 = 0) and
     (actor.health <= (actor.info.spawnhealth div 2)) then
  begin
    lastfound := 0;
    spot := P_FindMobjFromTID(KORAX_FIRST_TELEPORT_TID, @lastfound);
    if spot <> nil then
      TUdmfTeleportRoutines.PH_Teleport(actor, spot.x, spot.y, spot.angle, true, spot.floorz, spot.ceilingz);

    TAcsScriptRoutines.P_StartACS(249, 0, @args, actor, nil, 0);
    actor.special2 := 1;  // Don't run again

    exit;
  end;

  if actor.target = nil then
    exit;

  if TFriendRoutines.P_BothFriends(actor, actor.target) then
  begin
    actor.target := nil;
    exit;
  end;

  if TEngineRandomRoutines.P_Random < 30 then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.missilestate))
  else if TEngineRandomRoutines.P_Random < 30 then
    TSoundRoutines.S_StartSound(nil, Ord(SFX_KORAX_ACTIVE));

  // Teleport away
  if actor.health < (actor.info.spawnhealth div 2) then
  begin
    if TEngineRandomRoutines.P_Random < 10 then
    begin
      lastfound := actor.special1;
      spot := P_FindMobjFromTID(KORAX_TELEPORT_TID, @lastfound);
      actor.special1 := lastfound;
      if spot <> nil then
        TUdmfTeleportRoutines.PH_Teleport(actor, spot.x, spot.y, spot.angle, true, spot.floorz, spot.ceilingz);
    end;
  end;
end;

//==============================================================================
//
// A_KoraxStep
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxStep(actor: Pmobj_t);
begin
  TMonsterBaseActions.A_Chase(actor);
end;

//==============================================================================
//
// A_KoraxStep2
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxStep2(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(SFX_KORAX_STEP));
  TMonsterBaseActions.A_Chase(actor);
end;

//==============================================================================
//
// A_KoraxBonePop
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxBonePop(actor: Pmobj_t);
var
  mo: Pmobj_t;
  args: array[0..4] of byte;
begin
  args[0] := 0;
  args[1] := 0;
  args[2] := 0;
  args[3] := 0;
  args[4] := 0;

  // Spawn 6 spirits equalangularly
  mo := TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_KORAX_SPIRIT1), 0, 5 * FRACUNIT);
  if mo <> nil then
    KSpiritInit(mo, actor);
  mo := TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_KORAX_SPIRIT2), ANG60, 5 * FRACUNIT);
  if mo <> nil then
    KSpiritInit(mo, actor);
  mo := TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_KORAX_SPIRIT3), ANG120, 5 * FRACUNIT);
  if mo <> nil then
    KSpiritInit(mo, actor);
  mo := TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_KORAX_SPIRIT4), ANG180, 5 * FRACUNIT);
  if mo <> nil then
    KSpiritInit(mo, actor);
  mo := TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_KORAX_SPIRIT5), ANG240, 5 * FRACUNIT);
  if mo <> nil then
    KSpiritInit(mo, actor);
  mo := TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_KORAX_SPIRIT6), ANG300, 5 * FRACUNIT);
  if mo <> nil then
    KSpiritInit(mo, actor);

  TAcsScriptRoutines.P_StartACS(255, 0, @args, actor, nil, 0);    // Death script
end;

//==============================================================================
//
// KSpiritInit
//
//==============================================================================
class procedure THexenMonsterActions.KSpiritInit(spirit: Pmobj_t; korax: Pmobj_t);
var
  i: integer;
  tail, next: Pmobj_t;
begin

  spirit.health := KORAX_SPIRIT_LIFETIME;

  spirit.special1 := NativeInt(korax);        // Swarm around korax
  spirit.special2 := 32 + (TEngineRandomRoutines.P_Random and 7); // Float bob index
  spirit.args[0] := 10; // initial turn value
  spirit.args[1] := 0;  // initial look angle

  // Spawn a tail for spirit
  tail := TMobjBaseRoutines.P_SpawnMobj(spirit.x, spirit.y, spirit.z, Ord(MT_HOLY_TAIL));
  tail.special2 := NativeInt(spirit); // parent
  for i := 0 to 1 do
  begin
    next := TMobjBaseRoutines.P_SpawnMobj(spirit.x, spirit.y, spirit.z, Ord(MT_HOLY_TAIL));
    TMobjBaseRoutines.P_SetMobjState(next, statenum_t(next.info.spawnstate + 1));
    tail.special1 := NativeInt(next);
    tail := next;
  end;
  tail.special1 := 0; // last tail bit
end;

//==============================================================================
//
// A_KoraxDecide
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxDecide(actor: Pmobj_t);
begin
  if TEngineRandomRoutines.P_Random < 220 then
    TMobjBaseRoutines.P_SetMobjState(actor, S_KORAX_MISSILE1)
  else
    TMobjBaseRoutines.P_SetMobjState(actor, S_KORAX_COMMAND1);
end;

//==============================================================================
//
// A_KoraxMissile
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxMissile(actor: Pmobj_t);
var
  _type: integer;
  sound: integer;
begin
  _type := TEngineRandomRoutines.P_Random mod 6;

  TSoundRoutines.S_StartSound(actor, Ord(SFX_KORAX_ATTACK));

  case _type of
    0:
      begin
        _type := Ord(MT_WRAITHFX1);
        sound := Ord(SFX_WRAITH_MISSILE_FIRE);
      end;
    1:
      begin
        _type := Ord(MT_DEMONFX1);
        sound := Ord(SFX_DEMON_MISSILE_FIRE);
      end;
    2:
      begin
        _type := Ord(MT_DEMON2FX1);
        sound := Ord(SFX_DEMON_MISSILE_FIRE);
      end;
    3:
      begin
        _type := Ord(MT_FIREDEMON_FX6);
        sound := Ord(SFX_FIRED_ATTACK);
      end;
    4:
      begin
        _type := Ord(MT_CENTAUR_FX);
        sound := Ord(SFX_CENTAURLEADER_ATTACK);
      end;
  else
    begin
      _type := Ord(MT_SERPENTFX);
      sound := Ord(SFX_CENTAURLEADER_ATTACK);
    end;
  end;

  // Fire all 6 missiles at once
  TSoundRoutines.S_StartSound(nil, sound);
  KoraxFire1(actor, _type);
  KoraxFire2(actor, _type);
  KoraxFire3(actor, _type);
  KoraxFire4(actor, _type);
  KoraxFire5(actor, _type);
  KoraxFire6(actor, _type);
end;

//==============================================================================
// A_KoraxCommand
//
// Call action code scripts (250-254)
//
//==============================================================================
class procedure THexenMonsterActions.A_KoraxCommand(actor: Pmobj_t);
var
  args: array[0..4] of byte;
  x, y, z: fixed_t;
  ang: angle_t;
  numcommands: integer;
begin
  TSoundRoutines.S_StartSound(actor, Ord(SFX_KORAX_COMMAND));

  // Shoot stream of lightning to ceiling
  ang := (actor.angle - ANG90) shr ANGLETOFINESHIFT;
  x := actor.x + TEngineFixedRoutines.FixedMul(KORAX_COMMAND_OFFSET, TEngineTableRoutines.finecosine[ang]);
  y := actor.y + TEngineFixedRoutines.FixedMul(KORAX_COMMAND_OFFSET, TEngineTableRoutines.finesine[ang]);
  z := actor.z + KORAX_COMMAND_HEIGHT;
  TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_KORAX_BOLT));

  args[0] := 0;
  args[1] := 0;
  args[2] := 0;
  args[3] := 0;
  args[4] := 0;

  if actor.health <= TDelphiRoutines._SHR1(actor.info.spawnhealth) then
    numcommands := 5
  else
    numcommands := 4;

  case TEngineRandomRoutines.P_Random mod numcommands of
    0: TAcsScriptRoutines.P_StartACS(250, 0, @args, actor, nil, 0);
    1: TAcsScriptRoutines.P_StartACS(251, 0, @args, actor, nil, 0);
    2: TAcsScriptRoutines.P_StartACS(252, 0, @args, actor, nil, 0);
    3: TAcsScriptRoutines.P_StartACS(253, 0, @args, actor, nil, 0);
  else
    TAcsScriptRoutines.P_StartACS(254, 0, @args, actor, nil, 0);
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
class procedure THexenMonsterActions.KoraxFire1(actor: Pmobj_t; _type: integer);
var
  ang: angle_t;
  x, y, z: fixed_t;
begin
  ang := (actor.angle - KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  x := actor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_SHORT, TEngineTableRoutines.finecosine[ang]);
  y := actor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_SHORT, TEngineTableRoutines.finesine[ang]);
  z := actor.z - actor.floorclip + KORAX_ARM1_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(x, y, z,actor, actor.target, _type);
end;

//==============================================================================
// KoraxFire2
//
// Arm 2 projectile
//
//==============================================================================
class procedure THexenMonsterActions.KoraxFire2(actor: Pmobj_t; _type: integer);
var
  ang: angle_t;
  x, y, z: fixed_t;
begin
  ang := (actor.angle - KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  x := actor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finecosine[ang]);
  y := actor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finesine[ang]);
  z := actor.z - actor.floorclip + KORAX_ARM2_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(x, y, z, actor, actor.target, _type);
end;

//==============================================================================
// KoraxFire3
//
// Arm 3 projectile
//
//==============================================================================
class procedure THexenMonsterActions.KoraxFire3(actor: Pmobj_t; _type: integer);
var
  ang: angle_t;
  x, y, z: fixed_t;
begin
  ang := (actor.angle - KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  x := actor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finecosine[ang]);
  y := actor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finesine[ang]);
  z := actor.z - actor.floorclip + KORAX_ARM3_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(x, y, z, actor, actor.target, _type);
end;

//==============================================================================
// KoraxFire4
//
// Arm 4 projectile
//
//==============================================================================
class procedure THexenMonsterActions.KoraxFire4(actor: Pmobj_t; _type: integer);
var
  ang: angle_t;
  x, y, z: fixed_t;
begin
  ang := (actor.angle + KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  x := actor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_SHORT, TEngineTableRoutines.finecosine[ang]);
  y := actor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_SHORT, TEngineTableRoutines.finesine[ang]);
  z := actor.z - actor.floorclip + KORAX_ARM4_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(x, y, z, actor, actor.target, _type);
end;

//==============================================================================
// KoraxFire5
//
// Arm 5 projectile
//
//==============================================================================
class procedure THexenMonsterActions.KoraxFire5(actor: Pmobj_t; _type: integer);
var
  ang: angle_t;
  x, y, z: fixed_t;
begin
  ang := (actor.angle + KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  x := actor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finecosine[ang]);
  y := actor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finesine[ang]);
  z := actor.z - actor.floorclip + KORAX_ARM5_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(x, y, z, actor, actor.target, _type);
end;

//==============================================================================
// KoraxFire6
//
// Arm 6 projectile
//
//==============================================================================
class procedure THexenMonsterActions.KoraxFire6(actor: Pmobj_t; _type: integer);
var
  ang: angle_t;
  x, y, z: fixed_t;
begin
  ang := (actor.angle + KORAX_DELTAANGLE) shr ANGLETOFINESHIFT;
  x := actor.x + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finecosine[ang]);
  y := actor.y + TEngineFixedRoutines.FixedMul(KORAX_ARM_EXTENSION_LONG, TEngineTableRoutines.finesine[ang]);
  z := actor.z - actor.floorclip + KORAX_ARM6_HEIGHT;
  TMobjRoutines.P_SpawnKoraxMissile(x, y, z, actor, actor.target, _type);
end;

//==============================================================================
//
// A_KSpiritWeave
//
//==============================================================================
class procedure THexenMonsterActions.A_KSpiritWeave(actor: Pmobj_t);
var
  newX, newY: fixed_t;
  weaveXY, weaveZ: integer;
  angle: angle_t;
begin
  weaveXY := TEngineFixedRoutines.FixedInt(actor.special2);
  weaveZ := actor.special2 and $FFFF;
  angle := (actor.angle + ANG90) shr ANGLETOFINESHIFT;
  newX := actor.x - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], FloatBobOffsets[weaveXY] * 4);
  newY := actor.y - TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], FloatBobOffsets[weaveXY] * 4);
  weaveXY := (weaveXY + (TEngineRandomRoutines.P_Random mod 5)) and 63;
  newX := newX + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[angle], FloatBobOffsets[weaveXY] * 4);
  newY := newY + TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[angle], FloatBobOffsets[weaveXY] * 4);
  TMapBaseRoutines.P_TryMove(actor, newX, newY);
  actor.z := actor.z - FloatBobOffsets[weaveZ] * 2;
  weaveZ := (weaveZ + (TEngineRandomRoutines.P_Random mod 5)) and 63;
  actor.z := actor.z + FloatBobOffsets[weaveZ] * 2;
  actor.special2 := weaveZ + (weaveXY * FRACUNIT);
end;

//==============================================================================
//
// A_KSpiritSeeker
//
//==============================================================================
class procedure THexenMonsterActions.A_KSpiritSeeker(actor: Pmobj_t; thresh: angle_t; turnMax: angle_t);
var
  dir: integer;
  dist: integer;
  delta: angle_t;
  angle: angle_t;
  target: Pmobj_t;
  newZ: fixed_t;
  deltaZ: fixed_t;
begin
  target := Pmobj_t(actor.special1);
  if target = nil then
    exit;

  dir := TCommonMovementActions.P_FaceMobj(actor, target, delta);
  if delta > thresh then
  begin
    delta := TDelphiRoutines._SHR1(delta);
    if delta > turnMax then
      delta := turnMax;
  end;
  if dir <> 0 then
  begin // Turn clockwise
    actor.angle := actor.angle + delta;
  end
  else
  begin // Turn counter clockwise
    actor.angle := actor.angle - delta;
  end;

  angle := actor.angle shr ANGLETOFINESHIFT;
  actor.momx := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finecosine[angle]);
  actor.momy := TEngineFixedRoutines.FixedMul(actor.info.speed, TEngineTableRoutines.finesine[angle]);

  if (TTickState.LevelTime and 15 = 0) or
     (actor.z > target.z + target.info.height) or
     (actor.z + actor.height < target.z) then
  begin
    newZ := target.z + TDelphiRoutines._SHR8(TEngineRandomRoutines.P_Random * target.info.height);
    deltaZ := newZ - actor.z;
    if deltaZ > 15 * FRACUNIT then
      deltaZ := 15 * FRACUNIT
    else if deltaZ < -15 * FRACUNIT then
      deltaZ := -15 * FRACUNIT;
    dist := TMapUtilRoutines.P_AproxDistance(target.x - actor.x, target.y - actor.y);
    dist := dist div actor.info.speed;
    if dist < 1 then
      dist := 1;
    actor.momz := deltaZ div dist;
  end;
end;

//==============================================================================
//
// A_KSpiritRoam
//
//==============================================================================
class procedure THexenMonsterActions.A_KSpiritRoam(actor: Pmobj_t);
begin
  dec(actor.health);
  if actor.health <= 0 then
  begin
    TSoundRoutines.S_StartSound(actor, Ord(SFX_SPIRIT_DIE));
    TMobjBaseRoutines.P_SetMobjState(actor, S_KSPIRIT_DEATH1);
  end
  else
  begin
    if actor.special1 <> 0 then
      A_KSpiritSeeker(actor, actor.args[0] * ANG1, actor.args[0] * ANG1 * 2);
    A_KSpiritWeave(actor);
    if TEngineRandomRoutines.P_Random < 50 then
      TSoundRoutines.S_StartSound(nil, Ord(SFX_SPIRIT_ACTIVE));
  end;
end;

//==============================================================================
//
// A_KBolt
//
//==============================================================================
class procedure THexenMonsterActions.A_KBolt(actor: Pmobj_t);
begin
  // Countdown lifetime
  dec(actor.special1);
  if actor.special1 <= 0 then
    TMobjBaseRoutines.P_SetMobjState(actor, S_NULL);
end;

const
  KORAX_BOLT_HEIGHT = 48 * FRACUNIT;
  KORAX_BOLT_LIFETIME = 3;

//==============================================================================
//
// A_KBoltRaise
//
//==============================================================================
class procedure THexenMonsterActions.A_KBoltRaise(actor: Pmobj_t);
var
  mo: Pmobj_t;
  z: fixed_t;
begin
  // Spawn a child upward
  z := actor.z + KORAX_BOLT_HEIGHT;

  if (z + KORAX_BOLT_HEIGHT) < actor.ceilingz then
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, z, Ord(MT_KORAX_BOLT));
    if mo <> nil then
      mo.special1 := KORAX_BOLT_LIFETIME;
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
class procedure THexenMonsterActions.A_BossDeath(actor: Pmobj_t);
var
  dummyLine: Pline_t;
  args: array[0..4] of byte;
begin
  if TGameSession.GameMap = 7 then
  begin
    if actor.flags4_ex and MF4_EX_MAP07BOSS1 <> 0 then
    begin
      args[0] := 0;
      args[1] := 8;
      args[2] := 0;
      args[3] := 0;
      args[4] := 0;
      TUdmfFloorRoutines.EVH_DoFloor(@dummyLine, @args, FLEV_LOWERFLOORTOLOWEST, 666);
      exit;
    end;
    if actor.flags4_ex and MF4_EX_MAP07BOSS2 <> 0 then
    begin
      args[0] := 0;
      args[1] := 8;
      args[2] := 0;
      args[3] := 0;
      args[4] := 0;
      TUdmfFloorRoutines.EVH_DoFloor(@dummyLine, @args, FLEV_RAISETOTEXTURE, 667);
      exit;
    end;
  end;
end;

//==============================================================================
//
// TEnemyGameRules.Move
//
//==============================================================================
class function TEnemyGameRules.Move(actor: Pmobj_t): boolean;
var
  tryx: fixed_t;
  tryy: fixed_t;
  ld: Pline_t;
  good: boolean;
begin
  if actor.flags2 and MF2_BLASTED <> 0 then
  begin
    result := true;
    exit;
  end;

  if actor.movedir = Ord(DI_NODIR) then
  begin
    result := false;
    exit;
  end;

  if Ord(actor.movedir) >= 8 then
    I_Error('P_Move(): Weird actor.movedir = %d', [Ord(actor.movedir)]);

  tryx := actor.x + actor.info.speed * xspeed[actor.movedir];
  tryy := actor.y + actor.info.speed * yspeed[actor.movedir];
  if not TMapBaseRoutines.P_TryMove(actor, tryx, tryy) then
  begin // open any specials
    if (actor.flags and MF_FLOAT <> 0) and TMapCheck.FloatOk then
    begin
      // must adjust height
      if actor.z < TMapCheck.FloorZ then
        actor.z := actor.z + TCommonMovementActions.P_FloatSpeed(actor)
      else
        actor.z := actor.z - TCommonMovementActions.P_FloatSpeed(actor);

      actor.flags := actor.flags or MF_INFLOAT;
      result := true;
      exit;
    end;

    if TMapCheck.NumSpecHit = 0 then
    begin
      result := false;
      exit;
    end;

    actor.movedir := Ord(DI_NODIR);
    good := false;
    while TMapCheck.NumSpecHit > 0 do
    begin
      dec(TMapCheck.NumSpecHit);
      ld := TMapCheck.SpecHit[TMapCheck.NumSpecHit];

      if ld.flags and ML_TRIGGERSCRIPTS <> 0 then
        if actor.flags2_ex and MF2_EX_DONTRUNSCRIPTS = 0 then
          TScriptMainRoutines.PS_EventUseLine(actor, TDelphiRoutines.pDiff(ld, TSetupBaseRoutines.lines, SizeOf(line_t)), TMapUtilRoutines.P_PointOnLineSide(actor.x, actor.y, ld));

      // if the special isn't a door that can be opened, return false
      if TSpecRoutines.P_ActivateLine(ld, actor, 0, SPAC_USE) then
        good := true;
    end;
    result := good;
    exit;
  end
  else
    actor.flags := actor.flags and not MF_INFLOAT;

  if actor.flags and MF_FLOAT = 0 then
  begin
    if actor.z > actor.floorz then
      TMobjBaseRoutines.P_HitFloor(actor);
    actor.z := actor.floorz;
  end;

  result := true;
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
  result := false; // not used: Hexen has its own move
end;

//==============================================================================
//
// TEnemyGameRules.ClearFloating
//
//==============================================================================
class procedure TEnemyGameRules.ClearFloating(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_INFLOAT; // not used: Hexen has its own move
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
  result := true;
end;

//==============================================================================
//
// TEnemyGameRules.FleesMeleeWeapon
//
//==============================================================================
class function TEnemyGameRules.FleesMeleeWeapon(player: Pplayer_t): boolean;
begin
  result := TPsprHexenData.weaponinfo[Ord(player.readyweapon), Ord(player._class)].mbf21bits and WPF_FLEEMELEE <> 0;
end;

end.
