{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Heretic for the enemies (p_enemy)         }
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
  m_fixed,
  p_mobj_h,
  d_player,
  tables;

type
  /// <summary>
  ///   What Heretic does in the enemy code of p_enemy (issue #185, step 2f-4). The routines that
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
  THereticMonsterActions = class sealed
  public
    //==============================================================================
    //
    // A_NoBlocking
    //
    //==============================================================================
    /// <summary>
    ///   Makes the corpse non-solid and drops ammo or artifact pickups for mummies, knights, wizards, Ironliches,
    ///   beasts, gargoyles, snakes and Maulotaurs.
    /// </summary>
    class procedure A_NoBlocking(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Fall
    //
    //==============================================================================
    /// <summary>Death frame action that clears MF_SOLID so the corpse can be walked over.</summary>
    class procedure A_Fall(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Look
    //
    //==============================================================================
    /// <summary>
    ///   Idle look action: wakes on the sector sound target or a visible player, plays the see sound and switches to
    ///   the see state.
    /// </summary>
    class procedure A_Look(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Pain
    //
    //==============================================================================
    /// <summary>Plays the actor's pain sound through the common pain sound helper.</summary>
    class procedure A_Pain(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DripBlood
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a blood drop at a randomly offset position near the actor with small random horizontal momentum.
    /// </summary>
    class procedure A_DripBlood(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KnightAttack
    //
    //==============================================================================
    /// <summary>
    ///   Undead warrior attack: melee damage (3d8-style HITDICE(3)) when in range, otherwise throws its axe or fireball
    ///   missile.
    /// </summary>
    class procedure A_KnightAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpExplode
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle crash explosion: spawns impact chunk things with random horizontal momentum and upward speed 9 units.
    /// </summary>
    class procedure A_ImpExplode(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BeastPuff
    //
    //==============================================================================
    /// <summary>
    ///   With a random chance, spawns a small smoke puff at a randomly offset position around the actor (Weredragon
    ///   fireball trail).
    /// </summary>
    class procedure A_BeastPuff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpMeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle melee attack: plays the attack sound and does 5 plus 0-7 damage if the target is in melee range.
    /// </summary>
    class procedure A_ImpMeAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpMsAttack
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle flying charge: sets MF_SKULLFLY and launches the actor toward its target at 12 units per tic, or
    ///   returns to the see state.
    /// </summary>
    class procedure A_ImpMsAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpMsAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Fire-gargoyle attack: melee damage of 5 plus 0-7 when in range, otherwise fires a missile at the target.
    /// </summary>
    class procedure A_ImpMsAttack2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpDeath
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle death: makes it non-solid, enables foot clipping and switches to the crash state if it is already on
    ///   the floor.
    /// </summary>
    class procedure A_ImpDeath(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpXDeath1
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle explosive death, first step: removes solidity, disables gravity, enables foot clipping and flags the
    ///   crash routine with special1 = 666.
    /// </summary>
    class procedure A_ImpXDeath1(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpXDeath2
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle explosive death, second step: restores gravity and enters the crash state once the actor touches the
    ///   floor.
    /// </summary>
    class procedure A_ImpXDeath2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChicAttack
    //
    //==============================================================================
    /// <summary>
    ///   Chicken-form attack: skips if the chicken timer expires, otherwise bites the target for a small random damage
    ///   when in melee range.
    /// </summary>
    class procedure A_ChicAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChicLook
    //
    //==============================================================================
    /// <summary>Look action for a morphed chicken: updates the chicken timer and then runs the normal A_Look.</summary>
    class procedure A_ChicLook(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChicChase
    //
    //==============================================================================
    /// <summary>Chase action for a morphed chicken: updates the chicken timer and then runs the normal chase.</summary>
    class procedure A_ChicChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChicPain
    //
    //==============================================================================
    /// <summary>Pain action for a morphed chicken: updates the chicken timer and then plays the pain sound.</summary>
    class procedure A_ChicPain(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Feathers
    //
    //==============================================================================
    /// <summary>
    ///   Spawns feather particles from a chicken: 1-2 when hurt, 5-8 when dead, each with random momentum and animation
    ///   frame.
    /// </summary>
    class procedure A_Feathers(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MummyAttack
    //
    //==============================================================================
    /// <summary>
    ///   Mummy melee attack: plays the attack sound and does HITDICE(2) damage in range, otherwise nothing more.
    /// </summary>
    class procedure A_MummyAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MummyAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Mummy leader attack: melee damage HITDICE(2) when in range, otherwise fires a seeking skull missile and
    ///   attaches it to the target.
    /// </summary>
    class procedure A_MummyAttack2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MummyFX1Seek
    //
    //==============================================================================
    /// <summary>
    ///   Steers the mummy skull missile toward its target with a seeker missile turn limit of 10 to 20 degrees.
    /// </summary>
    class procedure A_MummyFX1Seek(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MummySoul
    //
    //==============================================================================
    /// <summary>Spawns the rising soul above a dying mummy and gives it a slow upward momentum.</summary>
    class procedure A_MummySoul(AMummy: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sor1Pain
    //
    //==============================================================================
    /// <summary>D'Sparil's first form pain: sets 20 fast-walk steps in special1 and plays the pain sound.</summary>
    class procedure A_Sor1Pain(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sor1Chase
    //
    //==============================================================================
    /// <summary>
    ///   D'Sparil's first form chase: while special1 is positive it consumes a step and shortens the frame time by 3
    ///   tics to walk faster, then chases.
    /// </summary>
    class procedure A_Sor1Chase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Srcr1Attack
    //
    //==============================================================================
    /// <summary>
    ///   D'Sparil on the serpent: melee damage HITDICE(8) in range, otherwise fires fireballs toward the target.
    /// </summary>
    class procedure A_Srcr1Attack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcererRise
    //
    //==============================================================================
    /// <summary>
    ///   Turns the dead first-form D'Sparil into the second form: spawns MT_SORCERER2 in its rise state with the same
    ///   angle and target.
    /// </summary>
    class procedure A_SorcererRise(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Srcr2Decide
    //
    //==============================================================================
    /// <summary>
    ///   Second-form D'Sparil: teleports to a boss spot with a chance that grows as health drops, using
    ///   Srcr2DecideChance.
    /// </summary>
    class procedure A_Srcr2Decide(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Srcr2Attack
    //
    //==============================================================================
    /// <summary>
    ///   Second-form D'Sparil attack: melee damage HITDICE(20) in range, otherwise a ball or wizard attack depending on
    ///   a random roll and health.
    /// </summary>
    class procedure A_Srcr2Attack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BlueSpark
    //
    //==============================================================================
    /// <summary>Spawns two blue spark particles with random horizontal momentum and upward speed.</summary>
    class procedure A_BlueSpark(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GenWizard
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a Disciple of D'Sparil above the actor; if it does not fit the new monster is removed, otherwise it
    ///   becomes a ghost-fade effect and the actor is taken out.
    /// </summary>
    class procedure A_GenWizard(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sor2DthInit
    //
    //==============================================================================
    /// <summary>
    ///   Starts D'Sparil's second-form death: sets a loop counter of 7 and kills all other monsters with P_Massacre.
    /// </summary>
    class procedure A_Sor2DthInit(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sor2DthLoop
    //
    //==============================================================================
    /// <summary>Decrements the death animation counter and repeats the death frames while it is not zero.</summary>
    class procedure A_Sor2DthLoop(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorZap
    //
    //==============================================================================
    /// <summary>Plays D'Sparil's zap sound at full volume (no source).</summary>
    class procedure A_SorZap(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorRise
    //
    //==============================================================================
    /// <summary>Plays D'Sparil's rise sound at full volume (no source).</summary>
    class procedure A_SorRise(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorDSph
    //
    //==============================================================================
    /// <summary>Plays the D'Sparil death sphere sound at full volume (no source).</summary>
    class procedure A_SorDSph(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorDExp
    //
    //==============================================================================
    /// <summary>Plays the D'Sparil death explosion sound at full volume (no source).</summary>
    class procedure A_SorDExp(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorDBon
    //
    //==============================================================================
    /// <summary>Plays the D'Sparil death bones sound at full volume (no source).</summary>
    class procedure A_SorDBon(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorSightSnd
    //
    //==============================================================================
    /// <summary>Plays D'Sparil's sight sound at full volume (no source).</summary>
    class procedure A_SorSightSnd(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk1
    //
    //==============================================================================
    /// <summary>
    ///   Maulotaur melee attack: plays the staff sound and does HITDICE(4) damage when the target is in melee range.
    /// </summary>
    class procedure A_MinotaurAtk1(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurDecide
    //
    //==============================================================================
    /// <summary>
    ///   Maulotaur attack chooser: charges if the target is within range at a similar height, else uses the floor fire
    ///   attack, otherwise melee or the normal chase.
    /// </summary>
    class procedure A_MinotaurDecide(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurCharge
    //
    //==============================================================================
    /// <summary>
    ///   Charge step of the Maulotaur: spawns a phoenix puff each tic while the charge lasts and ends the charge when
    ///   it runs out.
    /// </summary>
    class procedure A_MinotaurCharge(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk2
    //
    //==============================================================================
    /// <summary>
    ///   Maulotaur missile attack: melee damage HITDICE(5) in range, otherwise fires a three-fireball spread.
    /// </summary>
    class procedure A_MinotaurAtk2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk3
    //
    //==============================================================================
    /// <summary>
    ///   Maulotaur floor fire attack: melee damage in range, squishing a player target, otherwise spawns a floor fire
    ///   missile.
    /// </summary>
    class procedure A_MinotaurAtk3(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MntrFloorFire
    //
    //==============================================================================
    /// <summary>
    ///   Floor flame of the Maulotaur: snaps to the floor and spawns a floor fire missile at a random nearby offset
    ///   with the same target.
    /// </summary>
    class procedure A_MntrFloorFire(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BeastAttack
    //
    //==============================================================================
    /// <summary>
    ///   Weredragon attack: melee damage HITDICE(3) when in range, otherwise fires its fireball at the target.
    /// </summary>
    class procedure A_BeastAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HeadAttack
    //
    //==============================================================================
    /// <summary>
    ///   Ironlich attack: melee damage HITDICE(6) in range, otherwise picks an ice ball, fire column or whirlwind by
    ///   distance and random roll.
    /// </summary>
    class procedure A_HeadAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WhirlwindSeek
    //
    //==============================================================================
    /// <summary>
    ///   Ironlich whirlwind: loses 3 health per tic and dies at zero, plays a periodic sound and homes in on its
    ///   target.
    /// </summary>
    class procedure A_WhirlwindSeek(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HeadIceImpact
    //
    //==============================================================================
    /// <summary>Ironlich ice ball impact: spawns eight ice shards around the ice ball at 45 degree steps.</summary>
    class procedure A_HeadIceImpact(AIce: Pmobj_t); static;

    //==============================================================================
    //
    // A_HeadFireGrow
    //
    //==============================================================================
    /// <summary>
    ///   Ironlich fire column growth: raises the column by 9 units each tic and switches frame when its health counter
    ///   reaches zero.
    /// </summary>
    class procedure A_HeadFireGrow(AFire: Pmobj_t); static;

    //==============================================================================
    //
    // A_SnakeAttack
    //
    //==============================================================================
    /// <summary>Snake (Ophidian) attack: faces the target and fires the weaker snake missile (MT_SNAKEPRO_A).</summary>
    class procedure A_SnakeAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SnakeAttack2
    //
    //==============================================================================
    /// <summary>Snake attack variant: faces the target and fires the stronger snake missile (MT_SNAKEPRO_B).</summary>
    class procedure A_SnakeAttack2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClinkAttack
    //
    //==============================================================================
    /// <summary>
    ///   Sabreclaw melee attack: plays the attack sound and does 3 to 9 damage when the target is in range.
    /// </summary>
    class procedure A_ClinkAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WizAtk1
    //
    //==============================================================================
    /// <summary>
    ///   Disciple attack, first frame: faces the target and makes the wizard visible by clearing MF_SHADOW.
    /// </summary>
    class procedure A_WizAtk1(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WizAtk2
    //
    //==============================================================================
    /// <summary>
    ///   Disciple attack, second frame: faces the target and makes the wizard fade out by setting MF_SHADOW.
    /// </summary>
    class procedure A_WizAtk2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WizAtk3
    //
    //==============================================================================
    /// <summary>
    ///   Disciple attack, final frame: clears MF_SHADOW and attacks with melee damage in range or fires a spread of
    ///   three missiles.
    /// </summary>
    class procedure A_WizAtk3(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Explode
    //
    //==============================================================================
    /// <summary>
    ///   Radius explosion for the actor: uses custom explosion damage and radius from the actor info or state
    ///   parameters, else the default Heretic damage.
    /// </summary>
    class procedure A_Explode(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PodPain
    //
    //==============================================================================
    /// <summary>
    ///   Pod pain: with a random chance spawns one or two goo particles above the pod with random momentum.
    /// </summary>
    class procedure A_PodPain(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemovePod
    //
    //==============================================================================
    /// <summary>Called when a pod dies: decrements the generated pod counter of its generator, if linked.</summary>
    class procedure A_RemovePod(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MakePod
    //
    //==============================================================================
    /// <summary>
    ///   Pod generator action: spawns a pod on the floor if the generator has not reached its limit and the position is
    ///   free, then launches it and links it.
    /// </summary>
    class procedure A_MakePod(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BossDeath
    //
    //==============================================================================
    /// <summary>
    ///   Boss death trigger: runs the map boss actions or, in the default rules, ends the level when the last boss of
    ///   the episode dies.
    /// </summary>
    class procedure A_BossDeath(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ESound
    //
    //==============================================================================
    /// <summary>Ambient sound thing: starts the waterfall or wind sound at the thing, depending on its type.</summary>
    class procedure A_ESound(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnTeleGlitter
    //
    //==============================================================================
    /// <summary>Spawns the teleport glitter particle of the first kind at a random point near the actor.</summary>
    class procedure A_SpawnTeleGlitter(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnTeleGlitter2
    //
    //==============================================================================
    /// <summary>Spawns the teleport glitter particle of the second kind at a random point near the actor.</summary>
    class procedure A_SpawnTeleGlitter2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AccTeleGlitter
    //
    //==============================================================================
    /// <summary>
    ///   Accelerates a teleport glitter: after 35 tics of its counter, it increases its upward speed by half each tic.
    /// </summary>
    class procedure A_AccTeleGlitter(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InitKeyGizmo
    //
    //==============================================================================
    /// <summary>
    ///   Sets the starting float state of a key gizmo according to its key color (blue, green or yellow).
    /// </summary>
    class procedure A_InitKeyGizmo(AGizmo: Pmobj_t); static;

    //==============================================================================
    //
    // A_VolcanoSet
    //
    //==============================================================================
    /// <summary>
    ///   Schedules the next volcano eruption by setting the frame time to 105 plus a random 0-127 tics.
    /// </summary>
    class procedure A_VolcanoSet(AVolcano: Pmobj_t); static;

    //==============================================================================
    //
    // A_VolcanoBlast
    //
    //==============================================================================
    /// <summary>
    ///   Volcano eruption: spawns 1 to 3 volcano balls above the volcano, owned by it, with random direction and speed.
    /// </summary>
    class procedure A_VolcanoBlast(AVolcano: Pmobj_t); static;

    //==============================================================================
    //
    // A_VolcBallImpact
    //
    //==============================================================================
    /// <summary>
    ///   Volcano ball impact: if on the floor, removes gravity and lifts the ball 28 units, then spawns blast
    ///   fragments.
    /// </summary>
    class procedure A_VolcBallImpact(ABall: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkullPop
    //
    //==============================================================================
    /// <summary>
    ///   Player death skull: clears solidity and spawns a bloody skull flying off with random momentum.
    /// </summary>
    class procedure A_SkullPop(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSkullFloor
    //
    //==============================================================================
    /// <summary>Switches the bloody skull to its crash state once it reaches the floor.</summary>
    class procedure A_CheckSkullFloor(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSkullDone
    //
    //==============================================================================
    /// <summary>
    ///   Switches the bloody skull to its final state when special2 equals 666, marking the crash as done.
    /// </summary>
    class procedure A_CheckSkullDone(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckBurnGone
    //
    //==============================================================================
    /// <summary>Switches a burning player corpse to its final frame when special2 equals 666.</summary>
    class procedure A_CheckBurnGone(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FreeTargMobj
    //
    //==============================================================================
    /// <summary>
    ///   Frees a target thing: zeroes momentum, puts it near the ceiling and strips shootable, float, skull-fly and
    ///   solid flags.
    /// </summary>
    class procedure A_FreeTargMobj(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddPlayerCorpse
    //
    //==============================================================================
    /// <summary>Registers the actor in the world's enemy corpse list so old corpses can be recycled.</summary>
    class procedure A_AddPlayerCorpse(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FlameSnd
    //
    //==============================================================================
    /// <summary>Plays the burn sound for the actor.</summary>
    class procedure A_FlameSnd(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HideThing
    //
    //==============================================================================
    /// <summary>Hides the thing by setting MF2_DONTDRAW.</summary>
    class procedure A_HideThing(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnHideThing
    //
    //==============================================================================
    /// <summary>Shows the thing again by clearing MF2_DONTDRAW.</summary>
    class procedure A_UnHideThing(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ContMobjSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays the continuous looping sound of a missile type (knight axe or mummy fireball) at the actor.
    /// </summary>
    class procedure A_ContMobjSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_DSparilTeleport
    //
    //==============================================================================
    /// <summary>
    ///   Teleports D'Sparil to a random boss spot at least 128 units away, spawning teleport fog, entering the teleport
    ///   state and facing the spot angle.
    /// </summary>
    class procedure P_DSparilTeleport(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_DoChase
    //
    //==============================================================================
    /// <summary>
    ///   Heretic chase logic shared by A_Chase: turns toward the target, tries melee, missile and move, and handles
    ///   threshold, reaction time and look-around.
    /// </summary>
    class procedure P_DoChase(AActor: Pmobj_t; const AFast: boolean); static;

    //==============================================================================
    //
    // P_Massacre
    //
    //==============================================================================
    /// <summary>
    ///   Kills every living monster in the level that counts as a kill by applying lethal damage to it.
    /// </summary>
    class procedure P_Massacre; static;

    //==============================================================================
    //
    // P_InitMonsters
    //
    //==============================================================================
    /// <summary>Resets the boss spot count when a level starts so spots can be registered again.</summary>
    class procedure P_InitMonsters; static;

    //==============================================================================
    //
    // P_AddBossSpot
    //
    //==============================================================================
    /// <summary>
    ///   Registers a boss teleport spot (position and angle); raises an error when MAX_BOSS_SPOTS is exceeded.
    /// </summary>
    class procedure P_AddBossSpot(AX, AY: fixed_t; AAngle: angle_t); static;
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
    /// <summary>Standard chase action: runs the Heretic chase in normal (non-fast) mode.</summary>
    class procedure A_Chase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Scream
    //
    //==============================================================================
    /// <summary>
    ///   Death scream: boss death sounds at full volume, player screams by health, the actor's own death sound
    ///   otherwise.
    /// </summary>
    class procedure A_Scream(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Checks whether the target is in melee range (scaled by factor), visible and not a friend of the actor.
    /// </summary>
    class function P_CheckMeleeRange(AActor: Pmobj_t; const AFactor: Integer = 1): boolean; static;

    //==============================================================================
    //
    // P_LookForPlayers
    //
    //==============================================================================
    /// <summary>
    ///   Looks for a player (or friendly monsters if the player is dead) within sight and field of view, and sets it as
    ///   the actor's target.
    /// </summary>
    class function P_LookForPlayers(AActor: Pmobj_t; AAllaround: boolean): boolean; static;
  end;


implementation

uses
  p_enemy,
  DelphiDoom.Engine.World.EnemyMoveSpecials,
  d_delphi,
  s_sound,
  sounddata,
  d_think,
  doomdef,
  g_game,
  i_system,
  info_h,
  info,
  m_rnd,
  p_common,
  p_floor,
  p_friends,
  p_map,
  p_maputl,
  p_setup,
  p_local,
  p_sight,
  DelphiDoom.Engine.World.SwitchRules,
  p_tick,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_pspr_h,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_inter,
  p_sounds,
  r_defs,
  r_main;

const
  MAX_BOSS_SPOTS = 8;

type
  BossSpot_t = record
    x, y: fixed_t;
    angle: angle_t;
  end;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TEnemyRulesData = class sealed
  public
    class var
      BossSpotCount: integer;
      BossSpots: array[0..MAX_BOSS_SPOTS - 1] of BossSpot_t;
  end;

//==============================================================================
//
// PROC P_InitMonsters
//
// Called at level load.
//
//==============================================================================
class procedure THereticMonsterActions.P_InitMonsters;
begin
  TEnemyRulesData.BossSpotCount := 0;
end;

//==============================================================================
//
// PROC P_AddBossSpot
//
//==============================================================================
class procedure THereticMonsterActions.P_AddBossSpot(AX, AY: fixed_t; AAngle: angle_t);
begin
  if TEnemyRulesData.BossSpotCount = MAX_BOSS_SPOTS then
    I_Error('P_AddBossSpot(): Too many boss spots.');

  TEnemyRulesData.BossSpots[TEnemyRulesData.BossSpotCount].x := AX;
  TEnemyRulesData.BossSpots[TEnemyRulesData.BossSpotCount].y := AY;
  TEnemyRulesData.BossSpots[TEnemyRulesData.BossSpotCount].angle := AAngle;
  inc(TEnemyRulesData.BossSpotCount);
end;

//==============================================================================
//
// A_Fall
//
//==============================================================================
class procedure THereticMonsterActions.A_Fall(AActor: Pmobj_t);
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

  if LDist >= LMrange then
  begin
    result := false;
    exit;
  end;

  if not TSightRoutines.P_CheckSight(AActor, AActor.target) then
  begin
    result := false;
    exit;
  end;

  if LMo.z > AActor.z + AActor.height then
  begin // Target is higher than the attacker
    result := false;
    exit;
  end
  else if AActor.z > LMo.z + LMo.height then
  begin // Attacker is higher
    result := false;
    exit;
  end;

  result := true;

end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMonsterLocalActions = class sealed
  public
    class function P_CheckMissileRange(AActor: Pmobj_t): boolean; static;
    class function P_UpdateChicken(AActor: Pmobj_t; ATics: integer): boolean; static;
    class procedure P_SnakeAttack(AActor: Pmobj_t; AMissiletype: integer); static;
    class procedure P_DropItem(ASource: Pmobj_t; A_type: integer; ASpecial: integer; AChance: integer); static;
    class procedure P_SpawnTeleGlitter(AActor: Pmobj_t; A_type: integer); static;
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

//
// P_Move
// Move in the current direction,
// returns false if the move is blocked.
//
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
// A_Look
// Stay in state until a player is sighted.
//
//==============================================================================
class procedure THereticMonsterActions.A_Look(AActor: Pmobj_t);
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

  TMobjSoundRoutines.A_SeeSound1(AActor);
  // go into chase state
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
class procedure THereticMonsterActions.P_DoChase(AActor: Pmobj_t; const AFast: boolean);
var
  LDelta: integer;
  LNomissile: boolean;
  LDist: fixed_t;
  LAng: angle_t;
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
  if TEngineRandomRoutines.P_Random < 3 then
    TMobjSoundRoutines.A_ActiveSound1(AActor);
end;

//==============================================================================
//
// A_Chase
//
//==============================================================================
class procedure TMonsterBaseActions.A_Chase(AActor: Pmobj_t);
begin
  THereticMonsterActions.P_DoChase(AActor, false);
end;

//==============================================================================
//
// A_Pain
//
//==============================================================================
class procedure THereticMonsterActions.A_Pain(AActor: Pmobj_t);
begin
  TMobjSoundRoutines.A_PainSound1(AActor);
end;

//==============================================================================
//
// PROC A_DripBlood
//
//==============================================================================
class procedure THereticMonsterActions.A_DripBlood(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LX, LY: fixed_t;
begin
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := AActor.y + ((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) shl 11);
  LX := AActor.x + ((TEngineRandomRoutines.P_Random-TEngineRandomRoutines.P_Random) shl 11);
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, AActor.z, Ord(MT_BLOOD));
  LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) shl 10;
  LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) shl 10;
  LMo.flags2 := LMo.flags2 or MF2_LOGRAV;
end;

//==============================================================================
//
// PROC A_KnightAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_KnightAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(3));
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_kgtat2));
    exit;
  end;
  TMobjSoundRoutines.A_AttackSound1(AActor);
  // Throw axe
  if (AActor._type = Ord(MT_KNIGHTGHOST)) or (TEngineRandomRoutines.P_Random < 40) then
  begin // Red axe
    TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_REDAXE));
    exit;
  end;
  // Green axe
  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_KNIGHTAXE));
end;

//==============================================================================
//
// PROC A_ImpExplode
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpExplode(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_IMPCHUNK1));
  LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random ) shl 10;
  LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random ) shl 10;
  LMo.momz := 9 * FRACUNIT;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_IMPCHUNK2));
  LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random ) shl 10;
  LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random ) shl 10;
  LMo.momz := 9 * FRACUNIT;
  if AActor.special1 = 666 then
  begin // Extreme death crash
    TMobjBaseRoutines.P_SetMobjState(AActor, S_IMP_XCRASH1);
  end;
end;

//==============================================================================
//
// PROC A_BeastPuff
//
//==============================================================================
class procedure THereticMonsterActions.A_BeastPuff(AActor: Pmobj_t);
var
  LX, LY, LZ: fixed_t;
begin
  if TEngineRandomRoutines.P_Random > 64 then
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := AActor.z + ((TEngineRandomRoutines.P_Random-TEngineRandomRoutines.P_Random) shl 10);
    LY := AActor.y + ((TEngineRandomRoutines.P_Random-TEngineRandomRoutines.P_Random) shl 10);
    LX := AActor.x + ((TEngineRandomRoutines.P_Random-TEngineRandomRoutines.P_Random) shl 10);
    TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PUFFY));
  end;
end;

//==============================================================================
//
// PROC A_ImpMeAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpMeAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TMobjSoundRoutines.A_AttackSound1(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, 5 + (TEngineRandomRoutines.P_Random and 7));
end;

//==============================================================================
//
// PROC A_ImpMsAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpMsAttack(AActor: Pmobj_t);
var
  LDest: Pmobj_t;
  LAn: angle_t;
  LDist: integer;
begin
  if (AActor.target = nil) or (TEngineRandomRoutines.P_Random > 64) then // stile-ok: S14 with Assigned() the compiler emits more code
  begin
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
    exit;
  end;

  LDest := AActor.target;
  AActor.flags := AActor.flags or MF_SKULLFLY;
  TMobjSoundRoutines.A_AttackSound1(AActor);
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  LAn := AActor.angle  shr ANGLETOFINESHIFT;
  AActor.momx := TEngineFixedRoutines.FixedMul(12 * FRACUNIT, TEngineTableRoutines.finecosine[LAn]);
  AActor.momy := TEngineFixedRoutines.FixedMul(12 * FRACUNIT, TEngineTableRoutines.finesine[LAn]);
  LDist := TMapUtilRoutines.P_AproxDistance(LDest.x - AActor.x, LDest.y - AActor.y);
  LDist := LDist div (12 * FRACUNIT);
  if LDist < 1 then
    LDist := 1;
  AActor.momz := (LDest.z + (LDest.height shr 1) - AActor.z) div LDist;
end;

//==============================================================================
//
// PROC A_ImpMsAttack2
//
// Fireball attack of the imp leader.
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpMsAttack2(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TMobjSoundRoutines.A_AttackSound1(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, 5 + (TEngineRandomRoutines.P_Random and 7));
    exit;
  end;

  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_IMPBALL));
end;

//==============================================================================
//
// PROC A_ImpDeath
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpDeath(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_SOLID;
  AActor.flags2 := AActor.flags2 or MF2_FOOTCLIP;
  if AActor.z <= AActor.floorz then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_IMP_CRASH1);
end;

//==============================================================================
//
// PROC A_ImpXDeath1
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpXDeath1(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_SOLID;
  AActor.flags := AActor.flags or MF_NOGRAVITY;
  AActor.flags2 := AActor.flags2 or MF2_FOOTCLIP;
  AActor.special1 := 666; // Flag the crash routine
end;

//==============================================================================
//
// PROC A_ImpXDeath2
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpXDeath2(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_NOGRAVITY;
  if AActor.z <= AActor.floorz then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_IMP_CRASH1);
end;

//==============================================================================
//
// FUNC P_UpdateChicken
//
// Returns true if the chicken morphs.
//
//==============================================================================
class function TMonsterLocalActions.P_UpdateChicken(AActor: Pmobj_t; ATics: integer): boolean;
var
  LFog: Pmobj_t;
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LMoType: integer;
  LMo: Pmobj_t;
  LOldChicken: mobj_t;
begin
  AActor.special1 := AActor.special1 - ATics;
  if AActor.special1 > 0 then
  begin
    result := false;
    exit;
  end;

  LMoType := AActor.special2;
  LX := AActor.x;
  LY := AActor.y;
  LZ := AActor.z;
  LOldChicken := AActor^;
  TMobjBaseRoutines.P_SetMobjState(AActor, S_FREETARGMOBJ);
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LMoType);
  if not TMapBaseRoutines.P_TestMobjLocation(LMo) then
  begin // Didn't fit
    TMobjBaseRoutines.P_RemoveMobj(LMo);
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_CHICKEN));
    LMo.angle := LOldChicken.angle;
    LMo.flags := LOldChicken.flags;
    LMo.health := LOldChicken.health;
    LMo.target := LOldChicken.target;
    LMo.special1 := 5 * TICRATE; // Next try in 5 seconds
    LMo.special2 := LMoType;
    result := false;
    exit;
  end;

  LMo.angle := LOldChicken.angle;
  LMo.target := LOldChicken.target;
  LFog := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ + TELEFOGHEIGHT, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(LFog, Ord(sfx_telept));
  result := true;
end;

//==============================================================================
//
// PROC A_ChicAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_ChicAttack(AActor: Pmobj_t);
begin
  if TMonsterLocalActions.P_UpdateChicken(AActor, 18) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, 1 + (TEngineRandomRoutines.P_Random and 1));

end;

//==============================================================================
//
// PROC A_ChicLook
//
//==============================================================================
class procedure THereticMonsterActions.A_ChicLook(AActor: Pmobj_t);
begin
  if TMonsterLocalActions.P_UpdateChicken(AActor, 10) then
    exit;

  A_Look(AActor);
end;

//==============================================================================
//
// PROC A_ChicChase
//
//==============================================================================
class procedure THereticMonsterActions.A_ChicChase(AActor: Pmobj_t);
begin
  if TMonsterLocalActions.P_UpdateChicken(AActor, 3) then
    exit;

  TMonsterBaseActions.A_Chase(AActor);
end;

//==============================================================================
//
// PROC A_ChicPain
//
//==============================================================================
class procedure THereticMonsterActions.A_ChicPain(AActor: Pmobj_t);
begin
  if TMonsterLocalActions.P_UpdateChicken(AActor, 10) then
    exit;

  A_Pain(AActor);
end;

//==============================================================================
//
// PROC A_Feathers
//
//==============================================================================
class procedure THereticMonsterActions.A_Feathers(AActor: Pmobj_t);
var
  LI: integer;
  LCount: integer;
  LMo: Pmobj_t;
begin
  if AActor.health > 0 then
  begin // Pain
    if TEngineRandomRoutines.P_Random < 32 then
      LCount := 2
    else
      LCount := 1;
  end
  else
  begin // Death
    LCount := 5 + (TEngineRandomRoutines.P_Random and 3);
  end;

  for LI := 0 to LCount - 1 do
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z+20 * FRACUNIT, Ord(MT_FEATHER));
    LMo.target := AActor;
    LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
    LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
    LMo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 512);
    TMobjBaseRoutines.P_SetMobjState(LMo, statenum_t(Ord(S_FEATHER1) + (TEngineRandomRoutines.P_Random and 7)));
  end;
end;

//==============================================================================
//
// PROC A_MummyAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_MummyAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TMobjSoundRoutines.A_AttackSound1(AActor);

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(2));
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_mumat2));
    exit;
  end;
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_mumat1));
end;

//==============================================================================
//
// PROC A_MummyAttack2
//
// Mummy leader missile attack.
//
//==============================================================================
class procedure THereticMonsterActions.A_MummyAttack2(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if not Assigned(AActor.target) then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(2));
    exit;
  end;

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_MUMMYFX1));
  //mo = P_SpawnMissile(actor, actor.target, MT_EGGFX);
  if Assigned(LMo) then
    LMo.special1 := NativeInt(AActor.target);
end;

//==============================================================================
//
// PROC A_MummyFX1Seek
//
//==============================================================================
class procedure THereticMonsterActions.A_MummyFX1Seek(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SeekerMissile(AActor, ANG1 * 10, ANG1 * 20);
end;

//==============================================================================
//
// PROC A_MummySoul
//
//==============================================================================
class procedure THereticMonsterActions.A_MummySoul(AMummy: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AMummy.x, AMummy.y, AMummy.z + 10 * FRACUNIT, Ord(MT_MUMMYSOUL));
  LMo.momz := FRACUNIT;
end;

//==============================================================================
//
// PROC A_Sor1Pain
//
//==============================================================================
class procedure THereticMonsterActions.A_Sor1Pain(AActor: Pmobj_t);
begin
  AActor.special1 := 20; // Number of steps to walk fast
  A_Pain(AActor);
end;

//==============================================================================
//
// PROC A_Sor1Chase
//
//==============================================================================
class procedure THereticMonsterActions.A_Sor1Chase(AActor: Pmobj_t);
begin
  if AActor.special1 <> 0 then
  begin
    dec(AActor.special1);
    AActor.tics := AActor.tics - 3;
  end;
  TMonsterBaseActions.A_Chase(AActor);
end;

//==============================================================================
//
// PROC A_Srcr1Attack
//
// Sorcerer demon attack.
//
//==============================================================================
class procedure THereticMonsterActions.A_Srcr1Attack(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LMomz: fixed_t;
  LAngle: angle_t;
begin
  if not Assigned(AActor.target) then
    exit;

  TMobjSoundRoutines.A_AttackSound1(AActor);

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(8));
    exit;
  end;

  if AActor.health > (AActor.info.spawnhealth div 3) * 2 then
  begin // Spit one fireball
    TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_SRCRFX1));
  end
  else // Spit three fireballs
  begin
    LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_SRCRFX1));
    if Assigned(LMo) then
    begin
      LMomz := LMo.momz;
      LAngle := LMo.angle;
      TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_SRCRFX1), LAngle - ANG1 * 3, LMomz);
      TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_SRCRFX1), LAngle + ANG1 * 3, LMomz);
    end;
    if AActor.health < AActor.info.spawnhealth div 3 then
    begin // Maybe attack again
      if AActor.special1 <> 0 then
      begin // Just attacked, so don't attack again
        AActor.special1 := 0;
      end
      else
      begin // Set state to attack again
        AActor.special1 := 1;
        TMobjBaseRoutines.P_SetMobjState(AActor, S_SRCR1_ATK4);
      end;
    end;
  end;
end;

//==============================================================================
//
// PROC A_SorcererRise
//
//==============================================================================
class procedure THereticMonsterActions.A_SorcererRise(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  AActor.flags := AActor.flags and not MF_SOLID;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_SORCERER2));
  TMobjBaseRoutines.P_SetMobjState(LMo, S_SOR2_RISE1);
  LMo.angle := AActor.angle;
  LMo.target := AActor.target;
end;

//==============================================================================
//
// PROC P_DSparilTeleport
//
//==============================================================================
class procedure THereticMonsterActions.P_DSparilTeleport(AActor: Pmobj_t);
var
  LI: integer;
  LX: fixed_t;
  LY: fixed_t;
  LPrevX: fixed_t;
  LPrevY: fixed_t;
  LPrevZ: fixed_t;
  LMo: Pmobj_t;
begin
  if TEnemyRulesData.BossSpotCount = 0 then
  begin // No spots
    exit;
  end;

  LI := TEngineRandomRoutines.P_Random;
  repeat
    inc(LI);
    LX := TEnemyRulesData.BossSpots[LI mod TEnemyRulesData.BossSpotCount].x;
    LY := TEnemyRulesData.BossSpots[LI mod TEnemyRulesData.BossSpotCount].y;
  until TMapUtilRoutines.P_AproxDistance(AActor.x - LX, AActor.y - LY) >= 128 * FRACUNIT;

  LPrevX := AActor.x;
  LPrevY := AActor.y;
  LPrevZ := AActor.z;
  if TMapBaseRoutines.P_TeleportMove(AActor, LX, LY) then
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(LPrevX, LPrevY, LPrevZ, Ord(MT_SOR2TELEFADE));
    TSoundRoutines.S_StartSound(LMo, Ord(sfx_telept));
    TMobjBaseRoutines.P_SetMobjState(AActor, S_SOR2_TELE1);
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_telept));
    AActor.z := AActor.floorz;
    AActor.angle := TEnemyRulesData.BossSpots[LI mod TEnemyRulesData.BossSpotCount].angle;
    AActor.momx := 0;
    AActor.momy := 0;
    AActor.momz := 0;
  end;
end;

const
  Srcr2DecideChance: array[0..8] of integer = (
    192, 120, 120, 120, 64, 64, 32, 16, 0
  );

//==============================================================================
//
// A_Srcr2Decide
//
//==============================================================================
class procedure THereticMonsterActions.A_Srcr2Decide(AActor: Pmobj_t);
begin
  if TEnemyRulesData.BossSpotCount = 0 then
  begin // No spots
    exit;
  end;

  if TEngineRandomRoutines.P_Random < Srcr2DecideChance[AActor.health div (AActor.info.spawnhealth div 8)] then
    P_DSparilTeleport(AActor);
end;

//==============================================================================
//
// PROC A_Srcr2Attack
//
//==============================================================================
class procedure THereticMonsterActions.A_Srcr2Attack(AActor: Pmobj_t);
var
  LChance: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TMobjSoundRoutines.A_AttackSound1(AActor);

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(20));
    exit;
  end;

  if AActor.health < AActor.info.spawnhealth div 2 then
    LChance := 96
  else
    LChance := 48;
  if TEngineRandomRoutines.P_Random < LChance then
  begin // Wizard spawners
    TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_SOR2FX2), AActor.angle - ANG45, FRACUNIT div 2);
    TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_SOR2FX2), AActor.angle + ANG45, FRACUNIT div 2);
  end
  else
  begin // Blue bolt
    TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_SOR2FX1));
  end;
end;

//==============================================================================
//
// PROC A_BlueSpark
//
//==============================================================================
class procedure THereticMonsterActions.A_BlueSpark(AActor: Pmobj_t);
var
  LI: integer;
  LMo: Pmobj_t;
begin
  for LI := 0 to 1 do
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_SOR2FXSPARK));
    LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    LMo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 256);
  end;
end;

//==============================================================================
//
// PROC A_GenWizard
//
//==============================================================================
class procedure THereticMonsterActions.A_GenWizard(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LFog: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z - TInfoRoutines.mobjinfo[Ord(MT_WIZARD)].height div 2, Ord(MT_WIZARD));
  if not TMapBaseRoutines.P_TestMobjLocation(LMo) then
  begin // Didn't fit
    TMobjBaseRoutines.P_RemoveMobj(LMo);
    exit;
  end;
  AActor.momx := 0;
  AActor.momy := 0;
  AActor.momz := 0;
  TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(TInfoRoutines.mobjinfo[AActor._type].deathstate));
  AActor.flags := AActor.flags and not MF_MISSILE;
  LFog := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(LFog, Ord(sfx_telept));
end;

//==============================================================================
//
// PROC A_Sor2DthInit
//
//==============================================================================
class procedure THereticMonsterActions.A_Sor2DthInit(AActor: Pmobj_t);
begin
  AActor.special1 := 7; // Animation loop counter
  P_Massacre; // Kill monsters early
end;

//==============================================================================
//
// PROC A_Sor2DthLoop
//
//==============================================================================
class procedure THereticMonsterActions.A_Sor2DthLoop(AActor: Pmobj_t);
begin
  dec(AActor.special1);
  if AActor.special1 <> 0 then // JVAL check!
    TMobjBaseRoutines.P_SetMobjState(AActor, S_SOR2_DIE4);
end;

//==============================================================================
//
// A_SorZap
//
// D'Sparil Sound Routines
//
//==============================================================================
class procedure THereticMonsterActions.A_SorZap(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_sorzap));
end;

//==============================================================================
//
// A_SorRise
//
//==============================================================================
class procedure THereticMonsterActions.A_SorRise(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_sorrise));
end;

//==============================================================================
//
// A_SorDSph
//
//==============================================================================
class procedure THereticMonsterActions.A_SorDSph(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_sordsph));
end;

//==============================================================================
//
// A_SorDExp
//
//==============================================================================
class procedure THereticMonsterActions.A_SorDExp(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_sordexp));
end;

//==============================================================================
//
// A_SorDBon
//
//==============================================================================
class procedure THereticMonsterActions.A_SorDBon(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_sordbon));
end;

//==============================================================================
//
// A_SorSightSnd
//
//==============================================================================
class procedure THereticMonsterActions.A_SorSightSnd(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_sorsit));
end;

//==============================================================================
//
// PROC A_MinotaurAtk1
//
// Melee attack.
//
//==============================================================================
class procedure THereticMonsterActions.A_MinotaurAtk1(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_stfpow));
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(4));
    if Assigned(AActor.target.player) then // Squish the player
      Pplayer_t(AActor.target.player).deltaviewheight := -16 * FRACUNIT;
  end;
end;

const
  MNTR_CHARGE_SPEED = 13 * FRACUNIT;

//==============================================================================
//
// A_MinotaurDecide
// Choose a missile attack.
//
//==============================================================================
class procedure THereticMonsterActions.A_MinotaurDecide(AActor: Pmobj_t);
var
  LAngle: angle_t;
  LTarget: Pmobj_t;
  LDist: integer;
begin
  LTarget := AActor.target;
  if not Assigned(LTarget) then
    exit;

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_minsit));
  LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - LTarget.x, AActor.y - LTarget.y);
  if (LTarget.z + LTarget.height > AActor.z) and
     (LTarget.z + LTarget.height < AActor.z + AActor.height) and
     (LDist < 8 * 64 * FRACUNIT) and
     (LDist > 1 * 64 * FRACUNIT) and
     (TEngineRandomRoutines.P_Random < 150) then
  begin // Charge attack
    // Don't call the state function right away
    TMobjBaseRoutines.P_SetMobjStateNF(AActor, S_MNTR_ATK4_1);
    AActor.flags := AActor.flags or MF_SKULLFLY;
    TEnemyBaseRoutines.A_FaceTarget(AActor);
    LAngle := AActor.angle shr ANGLETOFINESHIFT;
    AActor.momx := TEngineFixedRoutines.FixedMul(MNTR_CHARGE_SPEED, TEngineTableRoutines.finecosine[LAngle]);
    AActor.momy := TEngineFixedRoutines.FixedMul(MNTR_CHARGE_SPEED, TEngineTableRoutines.finesine[LAngle]);
    AActor.special1 := 17; // Charge duration
  end
  else if (LTarget.z = LTarget.floorz) and
          (LDist < 9 * 64 * FRACUNIT) and
          (TEngineRandomRoutines.P_Random < 220) then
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
class procedure THereticMonsterActions.A_MinotaurCharge(AActor: Pmobj_t);
var
  LPuff: Pmobj_t;
begin
  if AActor.special1 <> 0 then // JVAL: maybe > 0, not <> 0
  begin
    LPuff := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_PHOENIXPUFF));
    LPuff.momz := 2 * FRACUNIT;
    dec(AActor.special1);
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
class procedure THereticMonsterActions.A_MinotaurAtk2(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAngle: angle_t;
  LMomz: fixed_t;
begin
  if not Assigned(AActor.target) then
    exit;

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_minat2));
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(5));
    exit;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_MNTRFX1));
  if Assigned(LMo) then
  begin
    TSoundRoutines.S_StartSound(LMo, Ord(sfx_minat2));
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
class procedure THereticMonsterActions.A_MinotaurAtk3(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if not Assigned(AActor.target) then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(5));
    if Assigned(AActor.target.player) then // Squish the player
      Pplayer_t(AActor.target.player).deltaviewheight := -16 * FRACUNIT;
  end
  else
  begin
    LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_MNTRFX2));
    if Assigned(LMo) then
      TSoundRoutines.S_StartSound(LMo, Ord(sfx_minat1));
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
class procedure THereticMonsterActions.A_MntrFloorFire(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LX, LY: fixed_t;
begin
  AActor.z := AActor.floorz;
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := AActor.y + ((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024);
  LX := AActor.x + ((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024);
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, ONFLOORZ, Ord(MT_MNTRFX3));
  LMo.target := AActor.target;
  LMo.momx := 1; // Force block checking
  TMobjBaseRoutines.P_CheckMissileSpawn(LMo);
end;

//==============================================================================
//
// PROC A_BeastAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_BeastAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TMobjSoundRoutines.A_AttackSound1(AActor);

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(3))
  else
    TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_BEASTBALL));
end;

const
  atkResolve1: array[0..1] of integer = (50, 150);
  atkResolve2: array[0..1] of integer = (150, 200);

//==============================================================================
//
// A_HeadAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_HeadAttack(AActor: Pmobj_t);
var
  LI: integer;
  LFire: Pmobj_t;
  LBaseFire: Pmobj_t;
  LMo: Pmobj_t;
  LTarget: Pmobj_t;
  LRandAttack: integer;
  LDist: integer;
begin
  // Ice ball    (close 20% : far 60%)
  // Fire column  (close 40% : far 20%)
  // Whirlwind  (close 40% : far 20%)
  // Distance threshold = 8 cells

  LTarget := AActor.target;
  if not Assigned(LTarget) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(LTarget, AActor, AActor, TEngineMapBlockRoutines.HITDICE(6));
    exit;
  end;

  LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - LTarget.x, AActor.y - LTarget.y);
  if LDist > 8 * 64 * FRACUNIT then
    LDist := 1
  else
    LDist := 0;
  LRandAttack := TEngineRandomRoutines.P_Random;
  if LRandAttack < atkResolve1[LDist] then
  begin // Ice ball
    TMobjBaseRoutines.P_SpawnMissile(AActor, LTarget, Ord(MT_HEADFX1));
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_hedat2));
  end
  else if LRandAttack < atkResolve2[LDist] then
  begin // Fire column
    LBaseFire := TMobjBaseRoutines.P_SpawnMissile(AActor, LTarget, Ord(MT_HEADFX3));
    if Assigned(LBaseFire) then
    begin
      TMobjBaseRoutines.P_SetMobjState(LBaseFire, S_HEADFX3_4); // Don't grow
      for LI := 0 to 4 do
      begin
        LFire := TMobjBaseRoutines.P_SpawnMobj(LBaseFire.x, LBaseFire.y, LBaseFire.z, Ord(MT_HEADFX3));
        if LI = 0 then
          TSoundRoutines.S_StartSound(AActor, Ord(sfx_hedat1));
        LFire.target := LBaseFire.target;
        LFire.angle := LBaseFire.angle;
        LFire.momx := LBaseFire.momx;
        LFire.momy := LBaseFire.momy;
        LFire.momz := LBaseFire.momz;
        LFire.damage := 0;
        LFire.health := (LI + 1) * 2;
        TMobjBaseRoutines.P_CheckMissileSpawn(LFire);
      end;
    end;
  end
  else
  begin // Whirlwind
    LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, LTarget, Ord(MT_WHIRLWIND));
    if Assigned(LMo) then
    begin
      LMo.z := LMo.z - 32 * FRACUNIT;
      LMo.special1 := NativeInt(LTarget);
      LMo.special2 := 50; // Timer for active sound
      LMo.health := 20 * TICRATE; // Duration
      TSoundRoutines.S_StartSound(AActor, Ord(sfx_hedat3));
    end;
  end;
end;

//==============================================================================
//
// PROC A_WhirlwindSeek
//
//==============================================================================
class procedure THereticMonsterActions.A_WhirlwindSeek(AActor: Pmobj_t);
begin
  AActor.health := AActor.health - 3;
  if AActor.health < 0 then
  begin
    AActor.momx := 0;
    AActor.momy := 0;
    AActor.momz := 0;
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(TInfoRoutines.mobjinfo[AActor._type].deathstate));
    AActor.flags := AActor.flags and not MF_MISSILE;
    exit;
  end;

  AActor.special2 := AActor.special2 - 3;
  if AActor.special2 < 0 then
  begin
    AActor.special2 := 58 + (TEngineRandomRoutines.P_Random and 31);
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_hedat3));
  end;

  if (AActor.special1 <> 0) and
     (Pmobj_t(AActor.special1).flags and MF_SHADOW <> 0) then
    if AActor.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
      exit;

  TMobjBaseRoutines.P_SeekerMissile(AActor, ANG1 * 10, ANG1 * 30);
end;

//==============================================================================
//
// PROC A_HeadIceImpact
//
//==============================================================================
class procedure THereticMonsterActions.A_HeadIceImpact(AIce: Pmobj_t);
var
  LI: integer;
  LAngle: angle_t;
  LShard: Pmobj_t;
begin
  for LI := 0 to 7 do
  begin
    LShard := TMobjBaseRoutines.P_SpawnMobj(AIce.x, AIce.y, AIce.z, Ord(MT_HEADFX2));
    LAngle := LI * ANG45;
    LShard.target := AIce.target;
    LShard.angle := LAngle;
    LAngle := LAngle shr ANGLETOFINESHIFT;
    LShard.momx := TEngineFixedRoutines.FixedMul(LShard.info.speed, TEngineTableRoutines.finecosine[LAngle]);
    LShard.momy := TEngineFixedRoutines.FixedMul(LShard.info.speed, TEngineTableRoutines.finesine[LAngle]);
    LShard.momz := -39321;
    TMobjBaseRoutines.P_CheckMissileSpawn(LShard);
  end;
end;

//==============================================================================
//
// PROC A_HeadFireGrow
//
//==============================================================================
class procedure THereticMonsterActions.A_HeadFireGrow(AFire: Pmobj_t);
begin
  AFire.z := AFire.z + 9 * FRACUNIT;
  dec(AFire.health);
  if AFire.health = 0 then
  begin
    AFire.damage := AFire.info.damage;
    TMobjBaseRoutines.P_SetMobjState(AFire, S_HEADFX3_4);
  end;
end;

//==============================================================================
//
// PROC A_SnakeAttack
//
//==============================================================================
class procedure TMonsterLocalActions.P_SnakeAttack(AActor: Pmobj_t; AMissiletype: integer);
begin
  if not Assigned(AActor.target) then
  begin
    TMobjBaseRoutines.P_SetMobjState(AActor, S_SNAKE_WALK1);
    exit;
  end;

  TMobjSoundRoutines.A_AttackSound1(AActor);

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, AMissiletype);
end;

//==============================================================================
//
// A_SnakeAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_SnakeAttack(AActor: Pmobj_t);
begin
  TMonsterLocalActions.P_SnakeAttack(AActor, Ord(MT_SNAKEPRO_A));
end;

//==============================================================================
//
// PROC A_SnakeAttack2
//
//==============================================================================
class procedure THereticMonsterActions.A_SnakeAttack2(AActor: Pmobj_t);
begin
  TMonsterLocalActions.P_SnakeAttack(AActor, Ord(MT_SNAKEPRO_B));
end;

//==============================================================================
//
// PROC A_ClinkAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_ClinkAttack(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TMobjSoundRoutines.A_AttackSound1(AActor);

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    LDamage := (TEngineRandomRoutines.P_Random mod 7) + 3;
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
  end;
end;

//==============================================================================
//
// PROC A_WizAtk1
//
//==============================================================================
class procedure THereticMonsterActions.A_WizAtk1(AActor: Pmobj_t);
begin
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  AActor.flags := AActor.flags and not MF_SHADOW;
end;

//==============================================================================
//
// PROC A_WizAtk2
//
//==============================================================================
class procedure THereticMonsterActions.A_WizAtk2(AActor: Pmobj_t);
begin
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  AActor.flags := AActor.flags or MF_SHADOW;
end;

//==============================================================================
//
// PROC A_WizAtk3
//
//==============================================================================
class procedure THereticMonsterActions.A_WizAtk3(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LAngle: angle_t;
  LMomz: fixed_t;
begin
  AActor.flags := AActor.flags and not MF_SHADOW;

  if not Assigned(AActor.target) then
    exit;

  TMobjSoundRoutines.A_AttackSound1(AActor);

  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, TEngineMapBlockRoutines.HITDICE(4));
    exit;
  end;

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_WIZFX1));
  if Assigned(LMo) then
  begin
    LMomz := LMo.momz;
    LAngle := LMo.angle;
    TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_WIZFX1), LAngle - (ANG45 div 8), LMomz);
    TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_WIZFX1), LAngle + (ANG45 div 8), LMomz);
  end;
end;

//==============================================================================
//
// PROC A_Scream
//
//==============================================================================
class procedure TMonsterBaseActions.A_Scream(AActor: Pmobj_t);
begin
  case AActor._type of
    Ord(MT_CHICPLAYER),
    Ord(MT_SORCERER1),
    Ord(MT_MINOTAUR):
      begin
        // Make boss death sounds full volume
        TMobjSoundRoutines.A_DeathSound(AActor, nil);
      end;
    Ord(MT_PLAYER):
      begin
        // Handle the different player death screams
        if AActor.special1 < 10 then
        begin // Wimpy death sound
          TSoundRoutines.S_StartSound(AActor, Ord(sfx_plrwdth));
        end
        else if AActor.health > -50 then
        begin // Normal death sound
          TMobjSoundRoutines.A_DeathSound(AActor, nil);
        end
        else if AActor.health > -100 then
        begin // Crazy death sound
          TSoundRoutines.S_StartSound(AActor, Ord(sfx_plrcdth));
        end
        else
        begin // Extreme death sound
          TSoundRoutines.S_StartSound(AActor, Ord(sfx_gibdth));
        end
      end;
    else if AActor.info.deathsound <> 0 then
      TMobjSoundRoutines.A_DeathSound(AActor, nil);
  end
end;

//==============================================================================
//
// PROC P_DropItem
//
//==============================================================================
class procedure TMonsterLocalActions.P_DropItem(ASource: Pmobj_t; A_type: integer; ASpecial: integer; AChance: integer);
var
  LMo: Pmobj_t;
begin
  if TEngineRandomRoutines.P_Random > AChance then
    exit;

  LMo := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, ASource.z + (ASource.height div 2), A_type);
  LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
  LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
  LMo.momz := FRACUNIT * 5 + (TEngineRandomRoutines.P_Random * 1024);
  LMo.flags := LMo.flags or MF_DROPPED;
  LMo.health := ASpecial;
end;

//==============================================================================
//
// PROC A_NoBlocking
//
//==============================================================================
class procedure THereticMonsterActions.A_NoBlocking(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_SOLID;
  // Check for monsters dropping things
  case AActor._type of
    Ord(MT_MUMMY),
    Ord(MT_MUMMYLEADER),
    Ord(MT_MUMMYGHOST),
    Ord(MT_MUMMYLEADERGHOST):
      TMonsterLocalActions.P_DropItem(AActor, Ord(MT_AMGWNDWIMPY), 3, 84);
    Ord(MT_KNIGHT),
    Ord(MT_KNIGHTGHOST):
      TMonsterLocalActions.P_DropItem(AActor, Ord(MT_AMCBOWWIMPY), 5, 84);
    Ord(MT_WIZARD):
      begin
        TMonsterLocalActions.P_DropItem(AActor, Ord(MT_AMBLSRWIMPY), 10, 84);
        TMonsterLocalActions.P_DropItem(AActor, Ord(MT_ARTITOMEOFPOWER), 0, 4);
      end;
    Ord(MT_HEAD):
      begin
        TMonsterLocalActions.P_DropItem(AActor, Ord(MT_AMBLSRWIMPY), 10, 84);
        TMonsterLocalActions.P_DropItem(AActor, Ord(MT_ARTIEGG), 0, 51);
      end;
    Ord(MT_BEAST):
      TMonsterLocalActions.P_DropItem(AActor, Ord(MT_AMCBOWWIMPY), 10, 84);
    Ord(MT_CLINK):
      TMonsterLocalActions.P_DropItem(AActor, Ord(MT_AMSKRDWIMPY), 20, 84);
    Ord(MT_SNAKE):
      TMonsterLocalActions.P_DropItem(AActor, Ord(MT_AMPHRDWIMPY), 5, 84);
    Ord(MT_MINOTAUR):
      begin
        TMonsterLocalActions.P_DropItem(AActor, Ord(MT_ARTISUPERHEAL), 0, 51);
        TMonsterLocalActions.P_DropItem(AActor, Ord(MT_AMPHRDWIMPY), 10, 84);
      end;
  end;
end;

//==============================================================================
//
// PROC A_Explode
//
// Handles a bunch of exploding things.
//
//==============================================================================
class procedure THereticMonsterActions.A_Explode(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if AActor.flags_ex and MF_EX_CUSTOMEXPLODE <> 0 then
    TMapBaseRoutines.P_RadiusAttackEx(AActor, AActor.target, AActor.info.explosiondamage, AActor.info.explosionradius)
  else if Assigned(AActor.state.params) then
    TMapBaseRoutines.P_RadiusAttackEx(AActor, AActor.target, AActor.state.params.IntVal[0], AActor.state.params.IntVal[1])
  else
  begin
    LDamage := 128;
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
      Ord(MT_SOR2FX1): // D'Sparil missile
        begin
          LDamage := 80 + (TEngineRandomRoutines.P_Random and 31);
        end;
    end;
    TMapBaseRoutines.P_RadiusAttack(AActor, AActor.target, LDamage);
    TMobjBaseRoutines.P_HitFloor(AActor);
  end;
end;

//==============================================================================
//
// PROC A_PodPain
//
//==============================================================================
class procedure THereticMonsterActions.A_PodPain(AActor: Pmobj_t);
var
  LI: integer;
  LCount: integer;
  LChance: integer;
  LGoo: Pmobj_t;
begin
  LChance := TEngineRandomRoutines.P_Random;
  if LChance < 128 then
    exit;

  if LChance > 240 then
    LCount := 2
  else
    LCount := 1;

  for LI := 0 to LCount - 1 do
  begin
    LGoo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 48 * FRACUNIT, Ord(MT_PODGOO));
    LGoo.target := AActor;
    LGoo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    LGoo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    LGoo.momz := FRACUNIT div 2 + (TEngineRandomRoutines.P_Random * 512);
  end;
end;

//==============================================================================
//
// PROC A_RemovePod
//
//==============================================================================
class procedure THereticMonsterActions.A_RemovePod(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if AActor.special2 <> 0 then
  begin
    LMo := Pmobj_t(AActor.special2);
    if LMo.special1 > 0 then
      dec(LMo.special1);
  end;
end;

const
  MAX_GEN_PODS = 16;

//==============================================================================
//
// A_MakePod
//
//==============================================================================
class procedure THereticMonsterActions.A_MakePod(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LX: fixed_t;
  LY: fixed_t;
begin
  if AActor.special1 >= MAX_GEN_PODS then
  begin // Too many generated pods
    exit;
  end;

  LX := AActor.x;
  LY := AActor.y;
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, ONFLOORZ, Ord(MT_POD));
  if not TMapBaseRoutines.P_CheckPosition(LMo, LX, LY) then
  begin // Didn't fit
    TMobjBaseRoutines.P_RemoveMobj(LMo);
    exit;
  end;

  TMobjBaseRoutines.P_SetMobjState(LMo, S_POD_GROW1);
  TCommonMovementActions.P_ThrustMobj(LMo, Cardinal(TEngineRandomRoutines.P_Random) * $1000000, $48000);
  TSoundRoutines.S_StartSound(LMo, Ord(sfx_newpod));
  inc(AActor.special1); // Increment generated pod count
  LMo.special2 := NativeInt(AActor); // Link the generator to the pod
end;

//==============================================================================
//
// PROC P_Massacre
//
// Kills all monsters.
//
//==============================================================================
class procedure THereticMonsterActions.P_Massacre;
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
      if (LMo.flags and MF_COUNTKILL <> 0) and (LMo.health > 0) then
      begin
        LMo.flags_ex := LMo.flags_ex and not MF_EX_INVULNERABLE;
        TInteractionRoutines.P_DamageMobj(LMo, nil, nil, 10000);
      end;
    end;
   LThink := LThink.next;
  end;
end;

const
  bossType: array[0..5] of integer = (
    Ord(MT_HEAD),
    Ord(MT_MINOTAUR),
    Ord(MT_SORCERER2),
    Ord(MT_HEAD),
    Ord(MT_MINOTAUR),
    -1
  );

//==============================================================================
//
// A_BossDeath
// Trigger special effects if all bosses are dead.
//
//==============================================================================
class procedure THereticMonsterActions.A_BossDeath(AActor: Pmobj_t);
var
  LMo, LMo2: Pmobj_t;
  LThink: Pthinker_t;
  LDummyLine: line_t;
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
      if TGameSession.GameMapInfo.bossactions[LI].typ = AActor._type then
        break;
      Inc(LI);
    end;

    if LI >= TGameSession.GameMapInfo.numbossactions then
      exit; // no matches found

    // scan the remaining thinkers to see
    // if all bosses are dead
    LThink := TTickState.ThinkerCap.next;
    while LThink <> @TTickState.ThinkerCap do
    begin
      if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      begin
        LMo2 := Pmobj_t(LThink);
        if (LMo2 <> AActor) and (LMo2._type = AActor._type) and (LMo2.health > 0) then
        begin
          // other boss not dead
          exit;
        end;
      end;
      LThink := LThink.next;
    end;

    for LI := 0 to TGameSession.GameMapInfo.numbossactions - 1 do
      if TGameSession.GameMapInfo.bossactions[LI].typ = AActor._type then
      begin
        LDummyLine := TSetupBaseRoutines.lines[0];
        LDummyLine.special := TGameSession.GameMapInfo.bossactions[LI].special;
        LDummyLine.tag := TGameSession.GameMapInfo.bossactions[LI].tag;
        // use special semantics for line activation to block problem types.
        if not TSwitchRoutines.P_UseSpecialLine(AActor, @LDummyLine, 0, true) then
          TSpecRoutines.P_CrossSpecialLinePtr(@LDummyLine, 0, AActor);
      end;

    exit;
  end;

  if TGameSession.GameMap = 7 then
  begin
    if AActor.flags4_ex and MF4_EX_MAP07BOSS = 0 then
      exit;
    if AActor.flags4_ex and MF4_EX_MAP07BOSS1 <> 0 then
    begin
      LDummyLine.tag := 666;
      TFloorRoutines.EV_DoFloor(@LDummyLine, lowerFloorToLowest);
    end
    else if AActor.flags4_ex and MF4_EX_MAP07BOSS2 <> 0 then
    begin
      LDummyLine.tag := 667;
      TFloorRoutines.EV_DoFloor(@LDummyLine, raiseToTexture);
    end;
    exit;
  end;

  if TGameSession.GameMap <> 8 then  // Not a boss level
    exit;

  if AActor._type <> bossType[TGameSession.GameEpisode - 1] then // Not considered a boss in this episode
    exit;

  // Make sure all bosses are dead
  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if (LMo <> AActor) and (LMo._type = AActor._type) and (LMo.health > 0) then // Found a living boss
        exit;
    end;
    LThink := LThink.next;
  end;

  if TGameSession.GameEpisode > 1 then // Kill any remaining monsters
    P_Massacre;

  LDummyLine.tag := 666;
  TFloorRoutines.EV_DoFloor(@LDummyLine, lowerFloor);
end;

//==============================================================================
//
// PROC A_ESound
//
//==============================================================================
class procedure THereticMonsterActions.A_ESound(AMo: Pmobj_t);
var
  LSound: integer;
begin
  case AMo._type of
    Ord(MT_SOUNDWATERFALL):
      LSound := Ord(sfx_waterfl);
    ord(MT_SOUNDWIND):
      LSound := Ord(sfx_wind);
  else
    exit;
  end;
  TSoundRoutines.S_StartSound(AMo, LSound);
end;

//==============================================================================
//
// PROC A_SpawnTeleGlitter
//
//==============================================================================
class procedure TMonsterLocalActions.P_SpawnTeleGlitter(AActor: Pmobj_t; A_type: integer);
var
  LMo: Pmobj_t;
  LX, LY: fixed_t;
begin
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := AActor.y + ((TEngineRandomRoutines.P_Random and 31) - 16) * FRACUNIT;
  LX := AActor.x + ((TEngineRandomRoutines.P_Random and 31) - 16) * FRACUNIT;
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, Psubsector_t(AActor.subsector).sector.floorheight, A_type);
  if Assigned(LMo) then // JVAL: should never happen
    LMo.momz := FRACUNIT div 4;
end;

//==============================================================================
//
// A_SpawnTeleGlitter
//
//==============================================================================
class procedure THereticMonsterActions.A_SpawnTeleGlitter(AActor: Pmobj_t);
begin
  TMonsterLocalActions.P_SpawnTeleGlitter(AActor, Ord(MT_TELEGLITTER));
end;

//==============================================================================
//
// PROC A_SpawnTeleGlitter2
//
//==============================================================================
class procedure THereticMonsterActions.A_SpawnTeleGlitter2(AActor: Pmobj_t);
begin
  TMonsterLocalActions.P_SpawnTeleGlitter(AActor, Ord(MT_TELEGLITTER2));
end;

//==============================================================================
//
// PROC A_AccTeleGlitter
//
//==============================================================================
class procedure THereticMonsterActions.A_AccTeleGlitter(AActor: Pmobj_t);
begin
  inc(AActor.health);

  if AActor.health > 35 then
    AActor.momz := AActor.momz + AActor.momz div 2;
end;

//==============================================================================
//
// PROC A_InitKeyGizmo
//
//==============================================================================
class procedure THereticMonsterActions.A_InitKeyGizmo(AGizmo: Pmobj_t);
var
  LMo: Pmobj_t;
  LState: statenum_t;
begin
  case AGizmo._type of
    Ord(MT_KEYGIZMOBLUE):
      LState := S_KGZ_BLUEFLOAT1;
    Ord(MT_KEYGIZMOGREEN):
      LState := S_KGZ_GREENFLOAT1;
    ord(MT_KEYGIZMOYELLOW):
      LState := S_KGZ_YELLOWFLOAT1;
  else
    exit;
  end;

  LMo := TMobjBaseRoutines.P_SpawnMobj(AGizmo.x, AGizmo.y, AGizmo.z + 60 * FRACUNIT, Ord(MT_KEYGIZMOFLOAT));
  TMobjBaseRoutines.P_SetMobjState(LMo, LState);
end;

//==============================================================================
//
// PROC A_VolcanoSet
//
//==============================================================================
class procedure THereticMonsterActions.A_VolcanoSet(AVolcano: Pmobj_t);
begin
  AVolcano.tics := 105 + (TEngineRandomRoutines.P_Random and 127);
end;

//==============================================================================
//
// PROC A_VolcanoBlast
//
//==============================================================================
class procedure THereticMonsterActions.A_VolcanoBlast(AVolcano: Pmobj_t);
var
  LI: integer;
  LCount: integer;
  LBlast: Pmobj_t;
  LAngle: angle_t;
begin
  LCount := 1 + (TEngineRandomRoutines.P_Random mod 3);
  for LI := 0 to LCount - 1 do
  begin
    LBlast := TMobjBaseRoutines.P_SpawnMobj(AVolcano.x, AVolcano.y, AVolcano.z + 44 * FRACUNIT, Ord(MT_VOLCANOBLAST)); // MT_VOLCANOBLAST
    if Assigned(LBlast) then // JVAL: should never happen
    begin
      LBlast.target := AVolcano;
      LAngle := Cardinal(TEngineRandomRoutines.P_Random) * $1000000;
      LBlast.angle := LAngle;
      LAngle := LAngle shr ANGLETOFINESHIFT;
      LBlast.momx := TEngineFixedRoutines.FixedMul(FRACUNIT, TEngineTableRoutines.finecosine[LAngle]);
      LBlast.momy := TEngineFixedRoutines.FixedMul(FRACUNIT, TEngineTableRoutines.finesine[LAngle]);
      LBlast.momz := $28000 + (TEngineRandomRoutines.P_Random * 1024);
      TSoundRoutines.S_StartSound(LBlast, Ord(sfx_volsht));
      TMobjBaseRoutines.P_CheckMissileSpawn(LBlast);
    end;
  end;
end;

//==============================================================================
//
// PROC A_VolcBallImpact
//
//==============================================================================
class procedure THereticMonsterActions.A_VolcBallImpact(ABall: Pmobj_t);
var
  LI: integer;
  LTiny: Pmobj_t;
  LAngle: angle_t;
begin
  if ABall.z <= ABall.floorz then
  begin
    ABall.flags := ABall.flags or MF_NOGRAVITY;
    ABall.flags2 := ABall.flags2 and not MF2_LOGRAV;
    ABall.z := ABall.z + 28 * FRACUNIT;
    //ball.momz = 3*FRACUNIT;
  end;
  TMapBaseRoutines.P_RadiusAttack(ABall, ABall.target, 25);
  for LI := 0 to 3 do
  begin
    LTiny := TMobjBaseRoutines.P_SpawnMobj(ABall.x, ABall.y, ABall.z, Ord(MT_VOLCANOTBLAST));
    if Assigned(LTiny) then // JVAL: Should never happen
    begin
      LTiny.target := ABall;
      LAngle := LI * ANG90;
      LTiny.angle := LAngle;
      LAngle := LAngle shr ANGLETOFINESHIFT;
      LTiny.momx := TEngineFixedRoutines.FixedMul(45875, TEngineTableRoutines.finecosine[LAngle]);
      LTiny.momy := TEngineFixedRoutines.FixedMul(45875, TEngineTableRoutines.finesine[LAngle]);
      LTiny.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 512);
      TMobjBaseRoutines.P_CheckMissileSpawn(LTiny);
    end;
  end;
end;

//==============================================================================
//
// PROC A_SkullPop
//
//==============================================================================
class procedure THereticMonsterActions.A_SkullPop(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LPlayer: Pplayer_t;
begin
  AActor.flags := AActor.flags and not MF_SOLID;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 48 * FRACUNIT, Ord(MT_BLOODYSKULL));
  if Assigned(LMo) then
  begin
    //mo.target = actor;
    LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    LMo.momz := FRACUNIT * 2 + (TEngineRandomRoutines.P_Random * 64);
    // Attach player mobj to bloody skull
    LPlayer := AActor.player;
    AActor.player := nil;
    LMo.player := LPlayer;
    LMo.health := AActor.health;
    LMo.angle := AActor.angle;
    if Assigned(LPlayer) then
    begin
      LPlayer.mo := LMo;
      LPlayer.lookdir := 0;
      LPlayer.damagecount := 32;
    end;
  end;
end;

//==============================================================================
//
// PROC A_CheckSkullFloor
//
//==============================================================================
class procedure THereticMonsterActions.A_CheckSkullFloor(AActor: Pmobj_t);
begin
  if AActor.z <= AActor.floorz then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_BLOODYSKULLX1);
end;

//==============================================================================
//
// PROC A_CheckSkullDone
//
//==============================================================================
class procedure THereticMonsterActions.A_CheckSkullDone(AActor: Pmobj_t);
begin
  if AActor.special2 = 666 then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_BLOODYSKULLX2);
end;

//==============================================================================
//
// PROC A_CheckBurnGone
//
//==============================================================================
class procedure THereticMonsterActions.A_CheckBurnGone(AActor: Pmobj_t);
begin
  if AActor.special2 = 666 then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_PLAY_FDTH20);
end;

//==============================================================================
//
// PROC A_FreeTargMobj
//
//==============================================================================
class procedure THereticMonsterActions.A_FreeTargMobj(AMo: Pmobj_t);
begin
  AMo.momx := 0;
  AMo.momy := 0;
  AMo.momz := 0;
  AMo.z := AMo.ceilingz + 4 * FRACUNIT;
  AMo.flags := AMo.flags and not (MF_SHOOTABLE or MF_FLOAT or MF_SKULLFLY or MF_SOLID);
  AMo.flags := AMo.flags or MF_CORPSE or MF_DROPOFF or MF_NOGRAVITY;
  AMo.flags2 := AMo.flags2 and not (MF2_PASSMOBJ or MF2_LOGRAV);
  AMo.player := nil;
end;

//==============================================================================
//
// A_AddPlayerCorpse
//
//==============================================================================
class procedure THereticMonsterActions.A_AddPlayerCorpse(AActor: Pmobj_t);
begin
  TTickRoutines.P_World.AddEnemyCorpse(AActor);
end;

//==============================================================================
//
// PROC A_FlameSnd
//
//==============================================================================
class procedure THereticMonsterActions.A_FlameSnd(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_hedat1)); // Burn sound
end;

//==============================================================================
//
// PROC A_HideThing
//
//==============================================================================
class procedure THereticMonsterActions.A_HideThing(AActor: Pmobj_t);
begin
  //P_UnsetThingPosition(actor);
  AActor.flags2 := AActor.flags2 or MF2_DONTDRAW;
end;

//==============================================================================
//
// PROC A_UnHideThing
//
//==============================================================================
class procedure THereticMonsterActions.A_UnHideThing(AActor: Pmobj_t);
begin
  //P_SetThingPosition(actor);
  AActor.flags2 := AActor.flags2 and not MF2_DONTDRAW;
end;

//==============================================================================
//
// PROC A_ContMobjSound
//
//==============================================================================
class procedure THereticMonsterActions.A_ContMobjSound(AActor: Pmobj_t);
begin
  case AActor._type of
    Ord(MT_KNIGHTAXE):
      TSoundRoutines.S_StartSound(AActor, Ord(sfx_kgtatk));
    Ord(MT_MUMMYFX1):
      TSoundRoutines.S_StartSound(AActor, Ord(sfx_mumhed));
  end;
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
  result := true;
end;

//==============================================================================
//
// TEnemyGameRules.FleesMeleeWeapon
//
//==============================================================================
class function TEnemyGameRules.FleesMeleeWeapon(APlayer: Pplayer_t): boolean;
begin
  if APlayer.powers[Ord(pw_weaponlevel2)] <> 0 then
    result := TPspriteHState.wpnlev2info[Ord(APlayer.readyweapon)].mbf21bits and WPF_FLEEMELEE <> 0
  else
    result := TPspriteHState.wpnlev1info[Ord(APlayer.readyweapon)].mbf21bits and WPF_FLEEMELEE <> 0;
end;

end.

