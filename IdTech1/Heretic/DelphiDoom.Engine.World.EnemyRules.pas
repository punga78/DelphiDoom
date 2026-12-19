{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Heretic for the enemies (p_enemy)         }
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
    class procedure A_NoBlocking(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Fall
    //
    //==============================================================================
    /// <summary>Death frame action that clears MF_SOLID so the corpse can be walked over.</summary>
    class procedure A_Fall(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Look
    //
    //==============================================================================
    /// <summary>
    ///   Idle look action: wakes on the sector sound target or a visible player, plays the see sound and switches to
    ///   the see state.
    /// </summary>
    class procedure A_Look(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Pain
    //
    //==============================================================================
    /// <summary>Plays the actor's pain sound through the common pain sound helper.</summary>
    class procedure A_Pain(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DripBlood
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a blood drop at a randomly offset position near the actor with small random horizontal momentum.
    /// </summary>
    class procedure A_DripBlood(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_KnightAttack
    //
    //==============================================================================
    /// <summary>
    ///   Undead warrior attack: melee damage (3d8-style HITDICE(3)) when in range, otherwise throws its axe or fireball
    ///   missile.
    /// </summary>
    class procedure A_KnightAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpExplode
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle crash explosion: spawns impact chunk things with random horizontal momentum and upward speed 9 units.
    /// </summary>
    class procedure A_ImpExplode(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BeastPuff
    //
    //==============================================================================
    /// <summary>
    ///   With a random chance, spawns a small smoke puff at a randomly offset position around the actor (Weredragon
    ///   fireball trail).
    /// </summary>
    class procedure A_BeastPuff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpMeAttack
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle melee attack: plays the attack sound and does 5 plus 0-7 damage if the target is in melee range.
    /// </summary>
    class procedure A_ImpMeAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpMsAttack
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle flying charge: sets MF_SKULLFLY and launches the actor toward its target at 12 units per tic, or
    ///   returns to the see state.
    /// </summary>
    class procedure A_ImpMsAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpMsAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Fire-gargoyle attack: melee damage of 5 plus 0-7 when in range, otherwise fires a missile at the target.
    /// </summary>
    class procedure A_ImpMsAttack2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpDeath
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle death: makes it non-solid, enables foot clipping and switches to the crash state if it is already on
    ///   the floor.
    /// </summary>
    class procedure A_ImpDeath(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpXDeath1
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle explosive death, first step: removes solidity, disables gravity, enables foot clipping and flags the
    ///   crash routine with special1 = 666.
    /// </summary>
    class procedure A_ImpXDeath1(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ImpXDeath2
    //
    //==============================================================================
    /// <summary>
    ///   Gargoyle explosive death, second step: restores gravity and enters the crash state once the actor touches the
    ///   floor.
    /// </summary>
    class procedure A_ImpXDeath2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChicAttack
    //
    //==============================================================================
    /// <summary>
    ///   Chicken-form attack: skips if the chicken timer expires, otherwise bites the target for a small random damage
    ///   when in melee range.
    /// </summary>
    class procedure A_ChicAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChicLook
    //
    //==============================================================================
    /// <summary>Look action for a morphed chicken: updates the chicken timer and then runs the normal A_Look.</summary>
    class procedure A_ChicLook(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChicChase
    //
    //==============================================================================
    /// <summary>Chase action for a morphed chicken: updates the chicken timer and then runs the normal chase.</summary>
    class procedure A_ChicChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ChicPain
    //
    //==============================================================================
    /// <summary>Pain action for a morphed chicken: updates the chicken timer and then plays the pain sound.</summary>
    class procedure A_ChicPain(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Feathers
    //
    //==============================================================================
    /// <summary>
    ///   Spawns feather particles from a chicken: 1-2 when hurt, 5-8 when dead, each with random momentum and animation
    ///   frame.
    /// </summary>
    class procedure A_Feathers(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MummyAttack
    //
    //==============================================================================
    /// <summary>
    ///   Mummy melee attack: plays the attack sound and does HITDICE(2) damage in range, otherwise nothing more.
    /// </summary>
    class procedure A_MummyAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MummyAttack2
    //
    //==============================================================================
    /// <summary>
    ///   Mummy leader attack: melee damage HITDICE(2) when in range, otherwise fires a seeking skull missile and
    ///   attaches it to the target.
    /// </summary>
    class procedure A_MummyAttack2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MummyFX1Seek
    //
    //==============================================================================
    /// <summary>
    ///   Steers the mummy skull missile toward its target with a seeker missile turn limit of 10 to 20 degrees.
    /// </summary>
    class procedure A_MummyFX1Seek(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MummySoul
    //
    //==============================================================================
    /// <summary>Spawns the rising soul above a dying mummy and gives it a slow upward momentum.</summary>
    class procedure A_MummySoul(mummy: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sor1Pain
    //
    //==============================================================================
    /// <summary>D'Sparil's first form pain: sets 20 fast-walk steps in special1 and plays the pain sound.</summary>
    class procedure A_Sor1Pain(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sor1Chase
    //
    //==============================================================================
    /// <summary>
    ///   D'Sparil's first form chase: while special1 is positive it consumes a step and shortens the frame time by 3
    ///   tics to walk faster, then chases.
    /// </summary>
    class procedure A_Sor1Chase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Srcr1Attack
    //
    //==============================================================================
    /// <summary>
    ///   D'Sparil on the serpent: melee damage HITDICE(8) in range, otherwise fires fireballs toward the target.
    /// </summary>
    class procedure A_Srcr1Attack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorcererRise
    //
    //==============================================================================
    /// <summary>
    ///   Turns the dead first-form D'Sparil into the second form: spawns MT_SORCERER2 in its rise state with the same
    ///   angle and target.
    /// </summary>
    class procedure A_SorcererRise(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Srcr2Decide
    //
    //==============================================================================
    /// <summary>
    ///   Second-form D'Sparil: teleports to a boss spot with a chance that grows as health drops, using
    ///   Srcr2DecideChance.
    /// </summary>
    class procedure A_Srcr2Decide(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Srcr2Attack
    //
    //==============================================================================
    /// <summary>
    ///   Second-form D'Sparil attack: melee damage HITDICE(20) in range, otherwise a ball or wizard attack depending on
    ///   a random roll and health.
    /// </summary>
    class procedure A_Srcr2Attack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BlueSpark
    //
    //==============================================================================
    /// <summary>Spawns two blue spark particles with random horizontal momentum and upward speed.</summary>
    class procedure A_BlueSpark(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_GenWizard
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a Disciple of D'Sparil above the actor; if it does not fit the new monster is removed, otherwise it
    ///   becomes a ghost-fade effect and the actor is taken out.
    /// </summary>
    class procedure A_GenWizard(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sor2DthInit
    //
    //==============================================================================
    /// <summary>
    ///   Starts D'Sparil's second-form death: sets a loop counter of 7 and kills all other monsters with P_Massacre.
    /// </summary>
    class procedure A_Sor2DthInit(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sor2DthLoop
    //
    //==============================================================================
    /// <summary>Decrements the death animation counter and repeats the death frames while it is not zero.</summary>
    class procedure A_Sor2DthLoop(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorZap
    //
    //==============================================================================
    /// <summary>Plays D'Sparil's zap sound at full volume (no source).</summary>
    class procedure A_SorZap(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorRise
    //
    //==============================================================================
    /// <summary>Plays D'Sparil's rise sound at full volume (no source).</summary>
    class procedure A_SorRise(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorDSph
    //
    //==============================================================================
    /// <summary>Plays the D'Sparil death sphere sound at full volume (no source).</summary>
    class procedure A_SorDSph(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorDExp
    //
    //==============================================================================
    /// <summary>Plays the D'Sparil death explosion sound at full volume (no source).</summary>
    class procedure A_SorDExp(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorDBon
    //
    //==============================================================================
    /// <summary>Plays the D'Sparil death bones sound at full volume (no source).</summary>
    class procedure A_SorDBon(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SorSightSnd
    //
    //==============================================================================
    /// <summary>Plays D'Sparil's sight sound at full volume (no source).</summary>
    class procedure A_SorSightSnd(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk1
    //
    //==============================================================================
    /// <summary>
    ///   Maulotaur melee attack: plays the staff sound and does HITDICE(4) damage when the target is in melee range.
    /// </summary>
    class procedure A_MinotaurAtk1(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurDecide
    //
    //==============================================================================
    /// <summary>
    ///   Maulotaur attack chooser: charges if the target is within range at a similar height, else uses the floor fire
    ///   attack, otherwise melee or the normal chase.
    /// </summary>
    class procedure A_MinotaurDecide(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurCharge
    //
    //==============================================================================
    /// <summary>
    ///   Charge step of the Maulotaur: spawns a phoenix puff each tic while the charge lasts and ends the charge when
    ///   it runs out.
    /// </summary>
    class procedure A_MinotaurCharge(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk2
    //
    //==============================================================================
    /// <summary>
    ///   Maulotaur missile attack: melee damage HITDICE(5) in range, otherwise fires a three-fireball spread.
    /// </summary>
    class procedure A_MinotaurAtk2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MinotaurAtk3
    //
    //==============================================================================
    /// <summary>
    ///   Maulotaur floor fire attack: melee damage in range, squishing a player target, otherwise spawns a floor fire
    ///   missile.
    /// </summary>
    class procedure A_MinotaurAtk3(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MntrFloorFire
    //
    //==============================================================================
    /// <summary>
    ///   Floor flame of the Maulotaur: snaps to the floor and spawns a floor fire missile at a random nearby offset
    ///   with the same target.
    /// </summary>
    class procedure A_MntrFloorFire(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BeastAttack
    //
    //==============================================================================
    /// <summary>
    ///   Weredragon attack: melee damage HITDICE(3) when in range, otherwise fires its fireball at the target.
    /// </summary>
    class procedure A_BeastAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HeadAttack
    //
    //==============================================================================
    /// <summary>
    ///   Ironlich attack: melee damage HITDICE(6) in range, otherwise picks an ice ball, fire column or whirlwind by
    ///   distance and random roll.
    /// </summary>
    class procedure A_HeadAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WhirlwindSeek
    //
    //==============================================================================
    /// <summary>
    ///   Ironlich whirlwind: loses 3 health per tic and dies at zero, plays a periodic sound and homes in on its
    ///   target.
    /// </summary>
    class procedure A_WhirlwindSeek(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HeadIceImpact
    //
    //==============================================================================
    /// <summary>Ironlich ice ball impact: spawns eight ice shards around the ice ball at 45 degree steps.</summary>
    class procedure A_HeadIceImpact(ice: Pmobj_t); static;

    //==============================================================================
    //
    // A_HeadFireGrow
    //
    //==============================================================================
    /// <summary>
    ///   Ironlich fire column growth: raises the column by 9 units each tic and switches frame when its health counter
    ///   reaches zero.
    /// </summary>
    class procedure A_HeadFireGrow(fire: Pmobj_t); static;

    //==============================================================================
    //
    // A_SnakeAttack
    //
    //==============================================================================
    /// <summary>Snake (Ophidian) attack: faces the target and fires the weaker snake missile (MT_SNAKEPRO_A).</summary>
    class procedure A_SnakeAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SnakeAttack2
    //
    //==============================================================================
    /// <summary>Snake attack variant: faces the target and fires the stronger snake missile (MT_SNAKEPRO_B).</summary>
    class procedure A_SnakeAttack2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClinkAttack
    //
    //==============================================================================
    /// <summary>
    ///   Sabreclaw melee attack: plays the attack sound and does 3 to 9 damage when the target is in range.
    /// </summary>
    class procedure A_ClinkAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WizAtk1
    //
    //==============================================================================
    /// <summary>
    ///   Disciple attack, first frame: faces the target and makes the wizard visible by clearing MF_SHADOW.
    /// </summary>
    class procedure A_WizAtk1(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WizAtk2
    //
    //==============================================================================
    /// <summary>
    ///   Disciple attack, second frame: faces the target and makes the wizard fade out by setting MF_SHADOW.
    /// </summary>
    class procedure A_WizAtk2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_WizAtk3
    //
    //==============================================================================
    /// <summary>
    ///   Disciple attack, final frame: clears MF_SHADOW and attacks with melee damage in range or fires a spread of
    ///   three missiles.
    /// </summary>
    class procedure A_WizAtk3(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Explode
    //
    //==============================================================================
    /// <summary>
    ///   Radius explosion for the actor: uses custom explosion damage and radius from the actor info or state
    ///   parameters, else the default Heretic damage.
    /// </summary>
    class procedure A_Explode(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PodPain
    //
    //==============================================================================
    /// <summary>
    ///   Pod pain: with a random chance spawns one or two goo particles above the pod with random momentum.
    /// </summary>
    class procedure A_PodPain(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RemovePod
    //
    //==============================================================================
    /// <summary>Called when a pod dies: decrements the generated pod counter of its generator, if linked.</summary>
    class procedure A_RemovePod(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MakePod
    //
    //==============================================================================
    /// <summary>
    ///   Pod generator action: spawns a pod on the floor if the generator has not reached its limit and the position is
    ///   free, then launches it and links it.
    /// </summary>
    class procedure A_MakePod(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BossDeath
    //
    //==============================================================================
    /// <summary>
    ///   Boss death trigger: runs the map boss actions or, in the default rules, ends the level when the last boss of
    ///   the episode dies.
    /// </summary>
    class procedure A_BossDeath(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ESound
    //
    //==============================================================================
    /// <summary>Ambient sound thing: starts the waterfall or wind sound at the thing, depending on its type.</summary>
    class procedure A_ESound(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnTeleGlitter
    //
    //==============================================================================
    /// <summary>Spawns the teleport glitter particle of the first kind at a random point near the actor.</summary>
    class procedure A_SpawnTeleGlitter(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnTeleGlitter2
    //
    //==============================================================================
    /// <summary>Spawns the teleport glitter particle of the second kind at a random point near the actor.</summary>
    class procedure A_SpawnTeleGlitter2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AccTeleGlitter
    //
    //==============================================================================
    /// <summary>
    ///   Accelerates a teleport glitter: after 35 tics of its counter, it increases its upward speed by half each tic.
    /// </summary>
    class procedure A_AccTeleGlitter(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InitKeyGizmo
    //
    //==============================================================================
    /// <summary>
    ///   Sets the starting float state of a key gizmo according to its key color (blue, green or yellow).
    /// </summary>
    class procedure A_InitKeyGizmo(gizmo: Pmobj_t); static;

    //==============================================================================
    //
    // A_VolcanoSet
    //
    //==============================================================================
    /// <summary>
    ///   Schedules the next volcano eruption by setting the frame time to 105 plus a random 0-127 tics.
    /// </summary>
    class procedure A_VolcanoSet(volcano: Pmobj_t); static;

    //==============================================================================
    //
    // A_VolcanoBlast
    //
    //==============================================================================
    /// <summary>
    ///   Volcano eruption: spawns 1 to 3 volcano balls above the volcano, owned by it, with random direction and speed.
    /// </summary>
    class procedure A_VolcanoBlast(volcano: Pmobj_t); static;

    //==============================================================================
    //
    // A_VolcBallImpact
    //
    //==============================================================================
    /// <summary>
    ///   Volcano ball impact: if on the floor, removes gravity and lifts the ball 28 units, then spawns blast
    ///   fragments.
    /// </summary>
    class procedure A_VolcBallImpact(ball: Pmobj_t); static;

    //==============================================================================
    //
    // A_SkullPop
    //
    //==============================================================================
    /// <summary>
    ///   Player death skull: clears solidity and spawns a bloody skull flying off with random momentum.
    /// </summary>
    class procedure A_SkullPop(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSkullFloor
    //
    //==============================================================================
    /// <summary>Switches the bloody skull to its crash state once it reaches the floor.</summary>
    class procedure A_CheckSkullFloor(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckSkullDone
    //
    //==============================================================================
    /// <summary>
    ///   Switches the bloody skull to its final state when special2 equals 666, marking the crash as done.
    /// </summary>
    class procedure A_CheckSkullDone(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckBurnGone
    //
    //==============================================================================
    /// <summary>Switches a burning player corpse to its final frame when special2 equals 666.</summary>
    class procedure A_CheckBurnGone(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FreeTargMobj
    //
    //==============================================================================
    /// <summary>
    ///   Frees a target thing: zeroes momentum, puts it near the ceiling and strips shootable, float, skull-fly and
    ///   solid flags.
    /// </summary>
    class procedure A_FreeTargMobj(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_AddPlayerCorpse
    //
    //==============================================================================
    /// <summary>Registers the actor in the world's enemy corpse list so old corpses can be recycled.</summary>
    class procedure A_AddPlayerCorpse(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FlameSnd
    //
    //==============================================================================
    /// <summary>Plays the burn sound for the actor.</summary>
    class procedure A_FlameSnd(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HideThing
    //
    //==============================================================================
    /// <summary>Hides the thing by setting MF2_DONTDRAW.</summary>
    class procedure A_HideThing(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnHideThing
    //
    //==============================================================================
    /// <summary>Shows the thing again by clearing MF2_DONTDRAW.</summary>
    class procedure A_UnHideThing(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ContMobjSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays the continuous looping sound of a missile type (knight axe or mummy fireball) at the actor.
    /// </summary>
    class procedure A_ContMobjSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_DSparilTeleport
    //
    //==============================================================================
    /// <summary>
    ///   Teleports D'Sparil to a random boss spot at least 128 units away, spawning teleport fog, entering the teleport
    ///   state and facing the spot angle.
    /// </summary>
    class procedure P_DSparilTeleport(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_DoChase
    //
    //==============================================================================
    /// <summary>
    ///   Heretic chase logic shared by A_Chase: turns toward the target, tries melee, missile and move, and handles
    ///   threshold, reaction time and look-around.
    /// </summary>
    class procedure P_DoChase(actor: Pmobj_t; const fast: boolean); static;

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
    class procedure P_AddBossSpot(x, y: fixed_t; angle: angle_t); static;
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
    class procedure A_Chase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Scream
    //
    //==============================================================================
    /// <summary>
    ///   Death scream: boss death sounds at full volume, player screams by health, the actor's own death sound
    ///   otherwise.
    /// </summary>
    class procedure A_Scream(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Checks whether the target is in melee range (scaled by factor), visible and not a friend of the actor.
    /// </summary>
    class function P_CheckMeleeRange(actor: Pmobj_t; const factor: Integer = 1): boolean; static;

    //==============================================================================
    //
    // P_LookForPlayers
    //
    //==============================================================================
    /// <summary>
    ///   Looks for a player (or friendly monsters if the player is dead) within sight and field of view, and sets it as
    ///   the actor's target.
    /// </summary>
    class function P_LookForPlayers(actor: Pmobj_t; allaround: boolean): boolean; static;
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
class procedure THereticMonsterActions.P_AddBossSpot(x, y: fixed_t; angle: angle_t);
begin
  if TEnemyRulesData.BossSpotCount = MAX_BOSS_SPOTS then
    I_Error('P_AddBossSpot(): Too many boss spots.');

  TEnemyRulesData.BossSpots[TEnemyRulesData.BossSpotCount].x := x;
  TEnemyRulesData.BossSpots[TEnemyRulesData.BossSpotCount].y := y;
  TEnemyRulesData.BossSpots[TEnemyRulesData.BossSpotCount].angle := angle;
  inc(TEnemyRulesData.BossSpotCount);
end;

//==============================================================================
//
// A_Fall
//
//==============================================================================
class procedure THereticMonsterActions.A_Fall(actor: Pmobj_t);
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

  if dist >= mrange then
  begin
    result := false;
    exit;
  end;

  if not TSightRoutines.P_CheckSight(actor, actor.target) then
  begin
    result := false;
    exit;
  end;

  if mo.z > actor.z + actor.height then
  begin // Target is higher than the attacker
    result := false;
    exit;
  end
  else if actor.z > mo.z + mo.height then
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
    class function P_CheckMissileRange(actor: Pmobj_t): boolean; static;
    class function P_UpdateChicken(actor: Pmobj_t; tics: integer): boolean; static;
    class procedure P_SnakeAttack(actor: Pmobj_t; missiletype: integer); static;
    class procedure P_DropItem(source: Pmobj_t; _type: integer; special: integer; chance: integer); static;
    class procedure P_SpawnTeleGlitter(actor: Pmobj_t; _type: integer); static;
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
// A_Look
// Stay in state until a player is sighted.
//
//==============================================================================
class procedure THereticMonsterActions.A_Look(actor: Pmobj_t);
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

  TMobjSoundRoutines.A_SeeSound1(actor);
  // go into chase state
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
class procedure THereticMonsterActions.P_DoChase(actor: Pmobj_t; const fast: boolean);
var
  delta: integer;
  nomissile: boolean;
  dist: fixed_t;
  ang: angle_t;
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
  if TEngineRandomRoutines.P_Random < 3 then
    TMobjSoundRoutines.A_ActiveSound1(actor);
end;

//==============================================================================
//
// A_Chase
//
//==============================================================================
class procedure TMonsterBaseActions.A_Chase(actor: Pmobj_t);
begin
  THereticMonsterActions.P_DoChase(actor, false);
end;

//==============================================================================
//
// A_Pain
//
//==============================================================================
class procedure THereticMonsterActions.A_Pain(actor: Pmobj_t);
begin
  TMobjSoundRoutines.A_PainSound1(actor);
end;

//==============================================================================
//
// PROC A_DripBlood
//
//==============================================================================
class procedure THereticMonsterActions.A_DripBlood(actor: Pmobj_t);
var
  mo: Pmobj_t;
  LX, LY: fixed_t;
begin
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := actor.y + ((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) shl 11);
  LX := actor.x + ((TEngineRandomRoutines.P_Random-TEngineRandomRoutines.P_Random) shl 11);
  mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, actor.z, Ord(MT_BLOOD));
  mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) shl 10;
  mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) shl 10;
  mo.flags2 := mo.flags2 or MF2_LOGRAV;
end;

//==============================================================================
//
// PROC A_KnightAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_KnightAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(3));
    TSoundRoutines.S_StartSound(actor, Ord(sfx_kgtat2));
    exit;
  end;
  TMobjSoundRoutines.A_AttackSound1(actor);
  // Throw axe
  if (actor._type = Ord(MT_KNIGHTGHOST)) or (TEngineRandomRoutines.P_Random < 40) then
  begin // Red axe
    TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_REDAXE));
    exit;
  end;
  // Green axe
  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_KNIGHTAXE));
end;

//==============================================================================
//
// PROC A_ImpExplode
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpExplode(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_IMPCHUNK1));
  mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random ) shl 10;
  mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random ) shl 10;
  mo.momz := 9 * FRACUNIT;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_IMPCHUNK2));
  mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random ) shl 10;
  mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random ) shl 10;
  mo.momz := 9 * FRACUNIT;
  if actor.special1 = 666 then
  begin // Extreme death crash
    TMobjBaseRoutines.P_SetMobjState(actor, S_IMP_XCRASH1);
  end;
end;

//==============================================================================
//
// PROC A_BeastPuff
//
//==============================================================================
class procedure THereticMonsterActions.A_BeastPuff(actor: Pmobj_t);
var
  LX, LY, LZ: fixed_t;
begin
  if TEngineRandomRoutines.P_Random > 64 then
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := actor.z + ((TEngineRandomRoutines.P_Random-TEngineRandomRoutines.P_Random) shl 10);
    LY := actor.y + ((TEngineRandomRoutines.P_Random-TEngineRandomRoutines.P_Random) shl 10);
    LX := actor.x + ((TEngineRandomRoutines.P_Random-TEngineRandomRoutines.P_Random) shl 10);
    TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PUFFY));
  end;
end;

//==============================================================================
//
// PROC A_ImpMeAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpMeAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TMobjSoundRoutines.A_AttackSound1(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, 5 + (TEngineRandomRoutines.P_Random and 7));
end;

//==============================================================================
//
// PROC A_ImpMsAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpMsAttack(actor: Pmobj_t);
var
  dest: Pmobj_t;
  an: angle_t;
  dist: integer;
begin
  if (actor.target = nil) or (TEngineRandomRoutines.P_Random > 64) then
  begin
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
    exit;
  end;

  dest := actor.target;
  actor.flags := actor.flags or MF_SKULLFLY;
  TMobjSoundRoutines.A_AttackSound1(actor);
  TEnemyBaseRoutines.A_FaceTarget(actor);
  an := actor.angle  shr ANGLETOFINESHIFT;
  actor.momx := TEngineFixedRoutines.FixedMul(12 * FRACUNIT, TEngineTableRoutines.finecosine[an]);
  actor.momy := TEngineFixedRoutines.FixedMul(12 * FRACUNIT, TEngineTableRoutines.finesine[an]);
  dist := TMapUtilRoutines.P_AproxDistance(dest.x - actor.x, dest.y - actor.y);
  dist := dist div (12 * FRACUNIT);
  if dist < 1 then
    dist := 1;
  actor.momz := (dest.z + (dest.height shr 1) - actor.z) div dist;
end;

//==============================================================================
//
// PROC A_ImpMsAttack2
//
// Fireball attack of the imp leader.
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpMsAttack2(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TMobjSoundRoutines.A_AttackSound1(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, 5 + (TEngineRandomRoutines.P_Random and 7));
    exit;
  end;

  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_IMPBALL));
end;

//==============================================================================
//
// PROC A_ImpDeath
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpDeath(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_SOLID;
  actor.flags2 := actor.flags2 or MF2_FOOTCLIP;
  if actor.z <= actor.floorz then
    TMobjBaseRoutines.P_SetMobjState(actor, S_IMP_CRASH1);
end;

//==============================================================================
//
// PROC A_ImpXDeath1
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpXDeath1(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_SOLID;
  actor.flags := actor.flags or MF_NOGRAVITY;
  actor.flags2 := actor.flags2 or MF2_FOOTCLIP;
  actor.special1 := 666; // Flag the crash routine
end;

//==============================================================================
//
// PROC A_ImpXDeath2
//
//==============================================================================
class procedure THereticMonsterActions.A_ImpXDeath2(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_NOGRAVITY;
  if actor.z <= actor.floorz then
    TMobjBaseRoutines.P_SetMobjState(actor, S_IMP_CRASH1);
end;

//==============================================================================
//
// FUNC P_UpdateChicken
//
// Returns true if the chicken morphs.
//
//==============================================================================
class function TMonsterLocalActions.P_UpdateChicken(actor: Pmobj_t; tics: integer): boolean;
var
  fog: Pmobj_t;
  x: fixed_t;
  y: fixed_t;
  z: fixed_t;
  moType: integer;
  mo: Pmobj_t;
  oldChicken: mobj_t;
begin
  actor.special1 := actor.special1 - tics;
  if actor.special1 > 0 then
  begin
    result := false;
    exit;
  end;

  moType := actor.special2;
  x := actor.x;
  y := actor.y;
  z := actor.z;
  oldChicken := actor^;
  TMobjBaseRoutines.P_SetMobjState(actor, S_FREETARGMOBJ);
  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, moType);
  if not TMapBaseRoutines.P_TestMobjLocation(mo) then
  begin // Didn't fit
    TMobjBaseRoutines.P_RemoveMobj(mo);
    mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_CHICKEN));
    mo.angle := oldChicken.angle;
    mo.flags := oldChicken.flags;
    mo.health := oldChicken.health;
    mo.target := oldChicken.target;
    mo.special1 := 5 * TICRATE; // Next try in 5 seconds
    mo.special2 := moType;
    result := false;
    exit;
  end;

  mo.angle := oldChicken.angle;
  mo.target := oldChicken.target;
  fog := TMobjBaseRoutines.P_SpawnMobj(x, y, z + TELEFOGHEIGHT, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(fog, Ord(sfx_telept));
  result := true;
end;

//==============================================================================
//
// PROC A_ChicAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_ChicAttack(actor: Pmobj_t);
begin
  if TMonsterLocalActions.P_UpdateChicken(actor, 18) then
    exit;

  if actor.target = nil then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, 1 + (TEngineRandomRoutines.P_Random and 1));

end;

//==============================================================================
//
// PROC A_ChicLook
//
//==============================================================================
class procedure THereticMonsterActions.A_ChicLook(actor: Pmobj_t);
begin
  if TMonsterLocalActions.P_UpdateChicken(actor, 10) then
    exit;

  A_Look(actor);
end;

//==============================================================================
//
// PROC A_ChicChase
//
//==============================================================================
class procedure THereticMonsterActions.A_ChicChase(actor: Pmobj_t);
begin
  if TMonsterLocalActions.P_UpdateChicken(actor, 3) then
    exit;

  TMonsterBaseActions.A_Chase(actor);
end;

//==============================================================================
//
// PROC A_ChicPain
//
//==============================================================================
class procedure THereticMonsterActions.A_ChicPain(actor: Pmobj_t);
begin
  if TMonsterLocalActions.P_UpdateChicken(actor, 10) then
    exit;

  A_Pain(actor);
end;

//==============================================================================
//
// PROC A_Feathers
//
//==============================================================================
class procedure THereticMonsterActions.A_Feathers(actor: Pmobj_t);
var
  i: integer;
  count: integer;
  mo: Pmobj_t;
begin
  if actor.health > 0 then
  begin // Pain
    if TEngineRandomRoutines.P_Random < 32 then
      count := 2
    else
      count := 1;
  end
  else
  begin // Death
    count := 5 + (TEngineRandomRoutines.P_Random and 3);
  end;

  for i := 0 to count - 1 do
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z+20 * FRACUNIT, Ord(MT_FEATHER));
    mo.target := actor;
    mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
    mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
    mo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 512);
    TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(Ord(S_FEATHER1) + (TEngineRandomRoutines.P_Random and 7)));
  end;
end;

//==============================================================================
//
// PROC A_MummyAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_MummyAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TMobjSoundRoutines.A_AttackSound1(actor);

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(2));
    TSoundRoutines.S_StartSound(actor, Ord(sfx_mumat2));
    exit;
  end;
  TSoundRoutines.S_StartSound(actor, Ord(sfx_mumat1));
end;

//==============================================================================
//
// PROC A_MummyAttack2
//
// Mummy leader missile attack.
//
//==============================================================================
class procedure THereticMonsterActions.A_MummyAttack2(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if actor.target = nil then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(2));
    exit;
  end;

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_MUMMYFX1));
  //mo = P_SpawnMissile(actor, actor.target, MT_EGGFX);
  if mo <> nil then
    mo.special1 := NativeInt(actor.target);
end;

//==============================================================================
//
// PROC A_MummyFX1Seek
//
//==============================================================================
class procedure THereticMonsterActions.A_MummyFX1Seek(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SeekerMissile(actor, ANG1 * 10, ANG1 * 20);
end;

//==============================================================================
//
// PROC A_MummySoul
//
//==============================================================================
class procedure THereticMonsterActions.A_MummySoul(mummy: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(mummy.x, mummy.y, mummy.z + 10 * FRACUNIT, Ord(MT_MUMMYSOUL));
  mo.momz := FRACUNIT;
end;

//==============================================================================
//
// PROC A_Sor1Pain
//
//==============================================================================
class procedure THereticMonsterActions.A_Sor1Pain(actor: Pmobj_t);
begin
  actor.special1 := 20; // Number of steps to walk fast
  A_Pain(actor);
end;

//==============================================================================
//
// PROC A_Sor1Chase
//
//==============================================================================
class procedure THereticMonsterActions.A_Sor1Chase(actor: Pmobj_t);
begin
  if actor.special1 <> 0 then
  begin
    dec(actor.special1);
    actor.tics := actor.tics - 3;
  end;
  TMonsterBaseActions.A_Chase(actor);
end;

//==============================================================================
//
// PROC A_Srcr1Attack
//
// Sorcerer demon attack.
//
//==============================================================================
class procedure THereticMonsterActions.A_Srcr1Attack(actor: Pmobj_t);
var
  mo: Pmobj_t;
  momz: fixed_t;
  angle: angle_t;
begin
  if actor.target = nil then
    exit;

  TMobjSoundRoutines.A_AttackSound1(actor);

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(8));
    exit;
  end;

  if actor.health > (actor.info.spawnhealth div 3) * 2 then
  begin // Spit one fireball
    TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_SRCRFX1));
  end
  else // Spit three fireballs
  begin
    mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_SRCRFX1));
    if mo <> nil then
    begin
      momz := mo.momz;
      angle := mo.angle;
      TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_SRCRFX1), angle - ANG1 * 3, momz);
      TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_SRCRFX1), angle + ANG1 * 3, momz);
    end;
    if actor.health < actor.info.spawnhealth div 3 then
    begin // Maybe attack again
      if actor.special1 <> 0 then
      begin // Just attacked, so don't attack again
        actor.special1 := 0;
      end
      else
      begin // Set state to attack again
        actor.special1 := 1;
        TMobjBaseRoutines.P_SetMobjState(actor, S_SRCR1_ATK4);
      end;
    end;
  end;
end;

//==============================================================================
//
// PROC A_SorcererRise
//
//==============================================================================
class procedure THereticMonsterActions.A_SorcererRise(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  actor.flags := actor.flags and not MF_SOLID;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_SORCERER2));
  TMobjBaseRoutines.P_SetMobjState(mo, S_SOR2_RISE1);
  mo.angle := actor.angle;
  mo.target := actor.target;
end;

//==============================================================================
//
// PROC P_DSparilTeleport
//
//==============================================================================
class procedure THereticMonsterActions.P_DSparilTeleport(actor: Pmobj_t);
var
  i: integer;
  x: fixed_t;
  y: fixed_t;
  prevX: fixed_t;
  prevY: fixed_t;
  prevZ: fixed_t;
  mo: Pmobj_t;
begin
  if TEnemyRulesData.BossSpotCount = 0 then
  begin // No spots
    exit;
  end;

  i := TEngineRandomRoutines.P_Random;
  repeat
    inc(i);
    x := TEnemyRulesData.BossSpots[i mod TEnemyRulesData.BossSpotCount].x;
    y := TEnemyRulesData.BossSpots[i mod TEnemyRulesData.BossSpotCount].y;
  until TMapUtilRoutines.P_AproxDistance(actor.x - x, actor.y - y) >= 128 * FRACUNIT;

  prevX := actor.x;
  prevY := actor.y;
  prevZ := actor.z;
  if TMapBaseRoutines.P_TeleportMove(actor, x, y) then
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(prevX, prevY, prevZ, Ord(MT_SOR2TELEFADE));
    TSoundRoutines.S_StartSound(mo, Ord(sfx_telept));
    TMobjBaseRoutines.P_SetMobjState(actor, S_SOR2_TELE1);
    TSoundRoutines.S_StartSound(actor, Ord(sfx_telept));
    actor.z := actor.floorz;
    actor.angle := TEnemyRulesData.BossSpots[i mod TEnemyRulesData.BossSpotCount].angle;
    actor.momx := 0;
    actor.momy := 0;
    actor.momz := 0;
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
class procedure THereticMonsterActions.A_Srcr2Decide(actor: Pmobj_t);
begin
  if TEnemyRulesData.BossSpotCount = 0 then
  begin // No spots
    exit;
  end;

  if TEngineRandomRoutines.P_Random < Srcr2DecideChance[actor.health div (actor.info.spawnhealth div 8)] then
    P_DSparilTeleport(actor);
end;

//==============================================================================
//
// PROC A_Srcr2Attack
//
//==============================================================================
class procedure THereticMonsterActions.A_Srcr2Attack(actor: Pmobj_t);
var
  chance: integer;
begin
  if actor.target = nil then
    exit;

  TMobjSoundRoutines.A_AttackSound1(actor);

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(20));
    exit;
  end;

  if actor.health < actor.info.spawnhealth div 2 then
    chance := 96
  else
    chance := 48;
  if TEngineRandomRoutines.P_Random < chance then
  begin // Wizard spawners
    TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_SOR2FX2), actor.angle - ANG45, FRACUNIT div 2);
    TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_SOR2FX2), actor.angle + ANG45, FRACUNIT div 2);
  end
  else
  begin // Blue bolt
    TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_SOR2FX1));
  end;
end;

//==============================================================================
//
// PROC A_BlueSpark
//
//==============================================================================
class procedure THereticMonsterActions.A_BlueSpark(actor: Pmobj_t);
var
  i: integer;
  mo: Pmobj_t;
begin
  for i := 0 to 1 do
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_SOR2FXSPARK));
    mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    mo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 256);
  end;
end;

//==============================================================================
//
// PROC A_GenWizard
//
//==============================================================================
class procedure THereticMonsterActions.A_GenWizard(actor: Pmobj_t);
var
  mo: Pmobj_t;
  fog: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z - TInfoRoutines.mobjinfo[Ord(MT_WIZARD)].height div 2, Ord(MT_WIZARD));
  if not TMapBaseRoutines.P_TestMobjLocation(mo) then
  begin // Didn't fit
    TMobjBaseRoutines.P_RemoveMobj(mo);
    exit;
  end;
  actor.momx := 0;
  actor.momy := 0;
  actor.momz := 0;
  TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(TInfoRoutines.mobjinfo[actor._type].deathstate));
  actor.flags := actor.flags and not MF_MISSILE;
  fog := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(fog, Ord(sfx_telept));
end;

//==============================================================================
//
// PROC A_Sor2DthInit
//
//==============================================================================
class procedure THereticMonsterActions.A_Sor2DthInit(actor: Pmobj_t);
begin
  actor.special1 := 7; // Animation loop counter
  P_Massacre; // Kill monsters early
end;

//==============================================================================
//
// PROC A_Sor2DthLoop
//
//==============================================================================
class procedure THereticMonsterActions.A_Sor2DthLoop(actor: Pmobj_t);
begin
  dec(actor.special1);
  if actor.special1 <> 0 then // JVAL check!
    TMobjBaseRoutines.P_SetMobjState(actor, S_SOR2_DIE4);
end;

//==============================================================================
//
// A_SorZap
//
// D'Sparil Sound Routines
//
//==============================================================================
class procedure THereticMonsterActions.A_SorZap(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_sorzap));
end;

//==============================================================================
//
// A_SorRise
//
//==============================================================================
class procedure THereticMonsterActions.A_SorRise(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_sorrise));
end;

//==============================================================================
//
// A_SorDSph
//
//==============================================================================
class procedure THereticMonsterActions.A_SorDSph(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_sordsph));
end;

//==============================================================================
//
// A_SorDExp
//
//==============================================================================
class procedure THereticMonsterActions.A_SorDExp(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_sordexp));
end;

//==============================================================================
//
// A_SorDBon
//
//==============================================================================
class procedure THereticMonsterActions.A_SorDBon(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(nil, Ord(sfx_sordbon));
end;

//==============================================================================
//
// A_SorSightSnd
//
//==============================================================================
class procedure THereticMonsterActions.A_SorSightSnd(actor: Pmobj_t);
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
class procedure THereticMonsterActions.A_MinotaurAtk1(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TSoundRoutines.S_StartSound(actor, Ord(sfx_stfpow));
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(4));
    if actor.target.player <> nil then // Squish the player
      Pplayer_t(actor.target.player).deltaviewheight := -16 * FRACUNIT;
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
class procedure THereticMonsterActions.A_MinotaurDecide(actor: Pmobj_t);
var
  angle: angle_t;
  target: Pmobj_t;
  dist: integer;
begin
  target := actor.target;
  if target = nil then
    exit;

  TSoundRoutines.S_StartSound(actor, Ord(sfx_minsit));
  dist := TMapUtilRoutines.P_AproxDistance(actor.x - target.x, actor.y - target.y);
  if (target.z + target.height > actor.z) and
     (target.z + target.height < actor.z + actor.height) and
     (dist < 8 * 64 * FRACUNIT) and
     (dist > 1 * 64 * FRACUNIT) and
     (TEngineRandomRoutines.P_Random < 150) then
  begin // Charge attack
    // Don't call the state function right away
    TMobjBaseRoutines.P_SetMobjStateNF(actor, S_MNTR_ATK4_1);
    actor.flags := actor.flags or MF_SKULLFLY;
    TEnemyBaseRoutines.A_FaceTarget(actor);
    angle := actor.angle shr ANGLETOFINESHIFT;
    actor.momx := TEngineFixedRoutines.FixedMul(MNTR_CHARGE_SPEED, TEngineTableRoutines.finecosine[angle]);
    actor.momy := TEngineFixedRoutines.FixedMul(MNTR_CHARGE_SPEED, TEngineTableRoutines.finesine[angle]);
    actor.special1 := 17; // Charge duration
  end
  else if (target.z = target.floorz) and
          (dist < 9 * 64 * FRACUNIT) and
          (TEngineRandomRoutines.P_Random < 220) then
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
class procedure THereticMonsterActions.A_MinotaurCharge(actor: Pmobj_t);
var
  puff: Pmobj_t;
begin
  if actor.special1 <> 0 then // JVAL: maybe > 0, not <> 0
  begin
    puff := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_PHOENIXPUFF));
    puff.momz := 2 * FRACUNIT;
    dec(actor.special1);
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
class procedure THereticMonsterActions.A_MinotaurAtk2(actor: Pmobj_t);
var
  mo: Pmobj_t;
  angle: angle_t;
  momz: fixed_t;
begin
  if actor.target = nil then
    exit;

  TSoundRoutines.S_StartSound(actor, Ord(sfx_minat2));
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(5));
    exit;
  end;
  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_MNTRFX1));
  if mo <> nil then
  begin
    TSoundRoutines.S_StartSound(mo, Ord(sfx_minat2));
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
class procedure THereticMonsterActions.A_MinotaurAtk3(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if actor.target = nil then
    exit;

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(5));
    if actor.target.player <> nil then // Squish the player
      Pplayer_t(actor.target.player).deltaviewheight := -16 * FRACUNIT;
  end
  else
  begin
    mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_MNTRFX2));
    if mo <> nil then
      TSoundRoutines.S_StartSound(mo, Ord(sfx_minat1));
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
class procedure THereticMonsterActions.A_MntrFloorFire(actor: Pmobj_t);
var
  mo: Pmobj_t;
  LX, LY: fixed_t;
begin
  actor.z := actor.floorz;
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := actor.y + ((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024);
  LX := actor.x + ((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024);
  mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, ONFLOORZ, Ord(MT_MNTRFX3));
  mo.target := actor.target;
  mo.momx := 1; // Force block checking
  TMobjBaseRoutines.P_CheckMissileSpawn(mo);
end;

//==============================================================================
//
// PROC A_BeastAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_BeastAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TMobjSoundRoutines.A_AttackSound1(actor);

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(3))
  else
    TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_BEASTBALL));
end;

const
  atkResolve1: array[0..1] of integer = (50, 150);
  atkResolve2: array[0..1] of integer = (150, 200);

//==============================================================================
//
// A_HeadAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_HeadAttack(actor: Pmobj_t);
var
  i: integer;
  fire: Pmobj_t;
  baseFire: Pmobj_t;
  mo: Pmobj_t;
  target: Pmobj_t;
  randAttack: integer;
  dist: integer;
begin
  // Ice ball    (close 20% : far 60%)
  // Fire column  (close 40% : far 20%)
  // Whirlwind  (close 40% : far 20%)
  // Distance threshold = 8 cells

  target := actor.target;
  if target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(target, actor, actor, TEngineMapBlockRoutines.HITDICE(6));
    exit;
  end;

  dist := TMapUtilRoutines.P_AproxDistance(actor.x - target.x, actor.y - target.y);
  if dist > 8 * 64 * FRACUNIT then
    dist := 1
  else
    dist := 0;
  randAttack := TEngineRandomRoutines.P_Random;
  if randAttack < atkResolve1[dist] then
  begin // Ice ball
    TMobjBaseRoutines.P_SpawnMissile(actor, target, Ord(MT_HEADFX1));
    TSoundRoutines.S_StartSound(actor, Ord(sfx_hedat2));
  end
  else if randAttack < atkResolve2[dist] then
  begin // Fire column
    baseFire := TMobjBaseRoutines.P_SpawnMissile(actor, target, Ord(MT_HEADFX3));
    if baseFire <> nil then
    begin
      TMobjBaseRoutines.P_SetMobjState(baseFire, S_HEADFX3_4); // Don't grow
      for i := 0 to 4 do
      begin
        fire := TMobjBaseRoutines.P_SpawnMobj(baseFire.x, baseFire.y, baseFire.z, Ord(MT_HEADFX3));
        if i = 0 then
          TSoundRoutines.S_StartSound(actor, Ord(sfx_hedat1));
        fire.target := baseFire.target;
        fire.angle := baseFire.angle;
        fire.momx := baseFire.momx;
        fire.momy := baseFire.momy;
        fire.momz := baseFire.momz;
        fire.damage := 0;
        fire.health := (i + 1) * 2;
        TMobjBaseRoutines.P_CheckMissileSpawn(fire);
      end;
    end;
  end
  else
  begin // Whirlwind
    mo := TMobjBaseRoutines.P_SpawnMissile(actor, target, Ord(MT_WHIRLWIND));
    if mo <> nil then
    begin
      mo.z := mo.z - 32 * FRACUNIT;
      mo.special1 := NativeInt(target);
      mo.special2 := 50; // Timer for active sound
      mo.health := 20 * TICRATE; // Duration
      TSoundRoutines.S_StartSound(actor, Ord(sfx_hedat3));
    end;
  end;
end;

//==============================================================================
//
// PROC A_WhirlwindSeek
//
//==============================================================================
class procedure THereticMonsterActions.A_WhirlwindSeek(actor: Pmobj_t);
begin
  actor.health := actor.health - 3;
  if actor.health < 0 then
  begin
    actor.momx := 0;
    actor.momy := 0;
    actor.momz := 0;
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(TInfoRoutines.mobjinfo[actor._type].deathstate));
    actor.flags := actor.flags and not MF_MISSILE;
    exit;
  end;

  actor.special2 := actor.special2 - 3;
  if actor.special2 < 0 then
  begin
    actor.special2 := 58 + (TEngineRandomRoutines.P_Random and 31);
    TSoundRoutines.S_StartSound(actor, Ord(sfx_hedat3));
  end;

  if (actor.special1 <> 0) and
     (Pmobj_t(actor.special1).flags and MF_SHADOW <> 0) then
    if actor.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
      exit;

  TMobjBaseRoutines.P_SeekerMissile(actor, ANG1 * 10, ANG1 * 30);
end;

//==============================================================================
//
// PROC A_HeadIceImpact
//
//==============================================================================
class procedure THereticMonsterActions.A_HeadIceImpact(ice: Pmobj_t);
var
  i: integer;
  angle: angle_t;
  shard: Pmobj_t;
begin
  for i := 0 to 7 do
  begin
    shard := TMobjBaseRoutines.P_SpawnMobj(ice.x, ice.y, ice.z, Ord(MT_HEADFX2));
    angle := i * ANG45;
    shard.target := ice.target;
    shard.angle := angle;
    angle := angle shr ANGLETOFINESHIFT;
    shard.momx := TEngineFixedRoutines.FixedMul(shard.info.speed, TEngineTableRoutines.finecosine[angle]);
    shard.momy := TEngineFixedRoutines.FixedMul(shard.info.speed, TEngineTableRoutines.finesine[angle]);
    shard.momz := -39321;
    TMobjBaseRoutines.P_CheckMissileSpawn(shard);
  end;
end;

//==============================================================================
//
// PROC A_HeadFireGrow
//
//==============================================================================
class procedure THereticMonsterActions.A_HeadFireGrow(fire: Pmobj_t);
begin
  fire.z := fire.z + 9 * FRACUNIT;
  dec(fire.health);
  if fire.health = 0 then
  begin
    fire.damage := fire.info.damage;
    TMobjBaseRoutines.P_SetMobjState(fire, S_HEADFX3_4);
  end;
end;

//==============================================================================
//
// PROC A_SnakeAttack
//
//==============================================================================
class procedure TMonsterLocalActions.P_SnakeAttack(actor: Pmobj_t; missiletype: integer);
begin
  if actor.target = nil then
  begin
    TMobjBaseRoutines.P_SetMobjState(actor, S_SNAKE_WALK1);
    exit;
  end;

  TMobjSoundRoutines.A_AttackSound1(actor);

  TEnemyBaseRoutines.A_FaceTarget(actor);
  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, missiletype);
end;

//==============================================================================
//
// A_SnakeAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_SnakeAttack(actor: Pmobj_t);
begin
  TMonsterLocalActions.P_SnakeAttack(actor, Ord(MT_SNAKEPRO_A));
end;

//==============================================================================
//
// PROC A_SnakeAttack2
//
//==============================================================================
class procedure THereticMonsterActions.A_SnakeAttack2(actor: Pmobj_t);
begin
  TMonsterLocalActions.P_SnakeAttack(actor, Ord(MT_SNAKEPRO_B));
end;

//==============================================================================
//
// PROC A_ClinkAttack
//
//==============================================================================
class procedure THereticMonsterActions.A_ClinkAttack(actor: Pmobj_t);
var
  damage: integer;
begin
  if actor.target = nil then
    exit;

  TMobjSoundRoutines.A_AttackSound1(actor);

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    damage := (TEngineRandomRoutines.P_Random mod 7) + 3;
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
  end;
end;

//==============================================================================
//
// PROC A_WizAtk1
//
//==============================================================================
class procedure THereticMonsterActions.A_WizAtk1(actor: Pmobj_t);
begin
  TEnemyBaseRoutines.A_FaceTarget(actor);
  actor.flags := actor.flags and not MF_SHADOW;
end;

//==============================================================================
//
// PROC A_WizAtk2
//
//==============================================================================
class procedure THereticMonsterActions.A_WizAtk2(actor: Pmobj_t);
begin
  TEnemyBaseRoutines.A_FaceTarget(actor);
  actor.flags := actor.flags or MF_SHADOW;
end;

//==============================================================================
//
// PROC A_WizAtk3
//
//==============================================================================
class procedure THereticMonsterActions.A_WizAtk3(actor: Pmobj_t);
var
  mo: Pmobj_t;
  angle: angle_t;
  momz: fixed_t;
begin
  actor.flags := actor.flags and not MF_SHADOW;

  if actor.target = nil then
    exit;

  TMobjSoundRoutines.A_AttackSound1(actor);

  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, TEngineMapBlockRoutines.HITDICE(4));
    exit;
  end;

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_WIZFX1));
  if mo <> nil then
  begin
    momz := mo.momz;
    angle := mo.angle;
    TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_WIZFX1), angle - (ANG45 div 8), momz);
    TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_WIZFX1), angle + (ANG45 div 8), momz);
  end;
end;

//==============================================================================
//
// PROC A_Scream
//
//==============================================================================
class procedure TMonsterBaseActions.A_Scream(actor: Pmobj_t);
begin
  case actor._type of
    Ord(MT_CHICPLAYER),
    Ord(MT_SORCERER1),
    Ord(MT_MINOTAUR):
      begin
        // Make boss death sounds full volume
        TMobjSoundRoutines.A_DeathSound(actor, nil);
      end;
    Ord(MT_PLAYER):
      begin
        // Handle the different player death screams
        if actor.special1 < 10 then
        begin // Wimpy death sound
          TSoundRoutines.S_StartSound(actor, Ord(sfx_plrwdth));
        end
        else if actor.health > -50 then
        begin // Normal death sound
          TMobjSoundRoutines.A_DeathSound(actor, nil);
        end
        else if actor.health > -100 then
        begin // Crazy death sound
          TSoundRoutines.S_StartSound(actor, Ord(sfx_plrcdth));
        end
        else
        begin // Extreme death sound
          TSoundRoutines.S_StartSound(actor, Ord(sfx_gibdth));
        end
      end;
    else if actor.info.deathsound <> 0 then
      TMobjSoundRoutines.A_DeathSound(actor, nil);
  end
end;

//==============================================================================
//
// PROC P_DropItem
//
//==============================================================================
class procedure TMonsterLocalActions.P_DropItem(source: Pmobj_t; _type: integer; special: integer; chance: integer);
var
  mo: Pmobj_t;
begin
  if TEngineRandomRoutines.P_Random > chance then
    exit;

  mo := TMobjBaseRoutines.P_SpawnMobj(source.x, source.y, source.z + (source.height div 2), _type);
  mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
  mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
  mo.momz := FRACUNIT * 5 + (TEngineRandomRoutines.P_Random * 1024);
  mo.flags := mo.flags or MF_DROPPED;
  mo.health := special;
end;

//==============================================================================
//
// PROC A_NoBlocking
//
//==============================================================================
class procedure THereticMonsterActions.A_NoBlocking(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_SOLID;
  // Check for monsters dropping things
  case actor._type of
    Ord(MT_MUMMY),
    Ord(MT_MUMMYLEADER),
    Ord(MT_MUMMYGHOST),
    Ord(MT_MUMMYLEADERGHOST):
      TMonsterLocalActions.P_DropItem(actor, Ord(MT_AMGWNDWIMPY), 3, 84);
    Ord(MT_KNIGHT),
    Ord(MT_KNIGHTGHOST):
      TMonsterLocalActions.P_DropItem(actor, Ord(MT_AMCBOWWIMPY), 5, 84);
    Ord(MT_WIZARD):
      begin
        TMonsterLocalActions.P_DropItem(actor, Ord(MT_AMBLSRWIMPY), 10, 84);
        TMonsterLocalActions.P_DropItem(actor, Ord(MT_ARTITOMEOFPOWER), 0, 4);
      end;
    Ord(MT_HEAD):
      begin
        TMonsterLocalActions.P_DropItem(actor, Ord(MT_AMBLSRWIMPY), 10, 84);
        TMonsterLocalActions.P_DropItem(actor, Ord(MT_ARTIEGG), 0, 51);
      end;
    Ord(MT_BEAST):
      TMonsterLocalActions.P_DropItem(actor, Ord(MT_AMCBOWWIMPY), 10, 84);
    Ord(MT_CLINK):
      TMonsterLocalActions.P_DropItem(actor, Ord(MT_AMSKRDWIMPY), 20, 84);
    Ord(MT_SNAKE):
      TMonsterLocalActions.P_DropItem(actor, Ord(MT_AMPHRDWIMPY), 5, 84);
    Ord(MT_MINOTAUR):
      begin
        TMonsterLocalActions.P_DropItem(actor, Ord(MT_ARTISUPERHEAL), 0, 51);
        TMonsterLocalActions.P_DropItem(actor, Ord(MT_AMPHRDWIMPY), 10, 84);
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
class procedure THereticMonsterActions.A_Explode(actor: Pmobj_t);
var
  damage: integer;
begin
  if actor.flags_ex and MF_EX_CUSTOMEXPLODE <> 0 then
    TMapBaseRoutines.P_RadiusAttackEx(actor, actor.target, actor.info.explosiondamage, actor.info.explosionradius)
  else if actor.state.params <> nil then
    TMapBaseRoutines.P_RadiusAttackEx(actor, actor.target, actor.state.params.IntVal[0], actor.state.params.IntVal[1])
  else
  begin
    damage := 128;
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
      Ord(MT_SOR2FX1): // D'Sparil missile
        begin
          damage := 80 + (TEngineRandomRoutines.P_Random and 31);
        end;
    end;
    TMapBaseRoutines.P_RadiusAttack(actor, actor.target, damage);
    TMobjBaseRoutines.P_HitFloor(actor);
  end;
end;

//==============================================================================
//
// PROC A_PodPain
//
//==============================================================================
class procedure THereticMonsterActions.A_PodPain(actor: Pmobj_t);
var
  i: integer;
  count: integer;
  chance: integer;
  goo: Pmobj_t;
begin
  chance := TEngineRandomRoutines.P_Random;
  if chance < 128 then
    exit;

  if chance > 240 then
    count := 2
  else
    count := 1;

  for i := 0 to count - 1 do
  begin
    goo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 48 * FRACUNIT, Ord(MT_PODGOO));
    goo.target := actor;
    goo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    goo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    goo.momz := FRACUNIT div 2 + (TEngineRandomRoutines.P_Random * 512);
  end;
end;

//==============================================================================
//
// PROC A_RemovePod
//
//==============================================================================
class procedure THereticMonsterActions.A_RemovePod(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if actor.special2 <> 0 then
  begin
    mo := Pmobj_t(actor.special2);
    if mo.special1 > 0 then
      dec(mo.special1);
  end;
end;

const
  MAX_GEN_PODS = 16;

//==============================================================================
//
// A_MakePod
//
//==============================================================================
class procedure THereticMonsterActions.A_MakePod(actor: Pmobj_t);
var
  mo: Pmobj_t;
  x: fixed_t;
  y: fixed_t;
begin
  if actor.special1 >= MAX_GEN_PODS then
  begin // Too many generated pods
    exit;
  end;

  x := actor.x;
  y := actor.y;
  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, ONFLOORZ, Ord(MT_POD));
  if not TMapBaseRoutines.P_CheckPosition(mo, x, y) then
  begin // Didn't fit
    TMobjBaseRoutines.P_RemoveMobj(mo);
    exit;
  end;

  TMobjBaseRoutines.P_SetMobjState(mo, S_POD_GROW1);
  TCommonMovementActions.P_ThrustMobj(mo, Cardinal(TEngineRandomRoutines.P_Random) * $1000000, $48000);
  TSoundRoutines.S_StartSound(mo, Ord(sfx_newpod));
  inc(actor.special1); // Increment generated pod count
  mo.special2 := NativeInt(actor); // Link the generator to the pod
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
  mo: Pmobj_t;
  think: Pthinker_t;
begin
  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(think);
      if (mo.flags and MF_COUNTKILL <> 0) and (mo.health > 0) then
      begin
        mo.flags_ex := mo.flags_ex and not MF_EX_INVULNERABLE;
        TInteractionRoutines.P_DamageMobj(mo, nil, nil, 10000);
      end;
    end;
   think := think.next;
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
class procedure THereticMonsterActions.A_BossDeath(actor: Pmobj_t);
var
  mo, mo2: Pmobj_t;
  think: Pthinker_t;
  dummyLine: line_t;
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
      if TGameSession.GameMapInfo.bossactions[i].typ = actor._type then
        break;
      Inc(i);
    end;

    if i >= TGameSession.GameMapInfo.numbossactions then
      exit; // no matches found

    // scan the remaining thinkers to see
    // if all bosses are dead
    think := TTickState.ThinkerCap.next;
    while think <> @TTickState.ThinkerCap do
    begin
      if @think._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      begin
        mo2 := Pmobj_t(think);
        if (mo2 <> actor) and (mo2._type = actor._type) and (mo2.health > 0) then
        begin
          // other boss not dead
          exit;
        end;
      end;
      think := think.next;
    end;

    for i := 0 to TGameSession.GameMapInfo.numbossactions - 1 do
      if TGameSession.GameMapInfo.bossactions[i].typ = actor._type then
      begin
        dummyLine := TSetupBaseRoutines.lines[0];
        dummyLine.special := TGameSession.GameMapInfo.bossactions[i].special;
        dummyLine.tag := TGameSession.GameMapInfo.bossactions[i].tag;
        // use special semantics for line activation to block problem types.
        if not TSwitchRoutines.P_UseSpecialLine(actor, @dummyLine, 0, true) then
          TSpecRoutines.P_CrossSpecialLinePtr(@dummyLine, 0, actor);
      end;

    exit;
  end;

  if TGameSession.GameMap = 7 then
  begin
    if actor.flags4_ex and MF4_EX_MAP07BOSS = 0 then
      exit;
    if actor.flags4_ex and MF4_EX_MAP07BOSS1 <> 0 then
    begin
      dummyLine.tag := 666;
      TFloorRoutines.EV_DoFloor(@dummyLine, lowerFloorToLowest);
    end
    else if actor.flags4_ex and MF4_EX_MAP07BOSS2 <> 0 then
    begin
      dummyLine.tag := 667;
      TFloorRoutines.EV_DoFloor(@dummyLine, raiseToTexture);
    end;
    exit;
  end;

  if TGameSession.GameMap <> 8 then  // Not a boss level
    exit;

  if actor._type <> bossType[TGameSession.GameEpisode - 1] then // Not considered a boss in this episode
    exit;

  // Make sure all bosses are dead
  think := TTickState.ThinkerCap.next;
  while think <> @TTickState.ThinkerCap do
  begin
    if @think._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(think);
      if (mo <> actor) and (mo._type = actor._type) and (mo.health > 0) then // Found a living boss
        exit;
    end;
    think := think.next;
  end;

  if TGameSession.GameEpisode > 1 then // Kill any remaining monsters
    P_Massacre;

  dummyLine.tag := 666;
  TFloorRoutines.EV_DoFloor(@dummyLine, lowerFloor);
end;

//==============================================================================
//
// PROC A_ESound
//
//==============================================================================
class procedure THereticMonsterActions.A_ESound(mo: Pmobj_t);
var
  sound: integer;
begin
  case mo._type of
    Ord(MT_SOUNDWATERFALL):
      sound := Ord(sfx_waterfl);
    ord(MT_SOUNDWIND):
      sound := Ord(sfx_wind);
  else
    exit;
  end;
  TSoundRoutines.S_StartSound(mo, sound);
end;

//==============================================================================
//
// PROC A_SpawnTeleGlitter
//
//==============================================================================
class procedure TMonsterLocalActions.P_SpawnTeleGlitter(actor: Pmobj_t; _type: integer);
var
  mo: Pmobj_t;
  LX, LY: fixed_t;
begin
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := actor.y + ((TEngineRandomRoutines.P_Random and 31) - 16) * FRACUNIT;
  LX := actor.x + ((TEngineRandomRoutines.P_Random and 31) - 16) * FRACUNIT;
  mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, Psubsector_t(actor.subsector).sector.floorheight, _type);
  if mo <> nil then // JVAL: should never happen
    mo.momz := FRACUNIT div 4;
end;

//==============================================================================
//
// A_SpawnTeleGlitter
//
//==============================================================================
class procedure THereticMonsterActions.A_SpawnTeleGlitter(actor: Pmobj_t);
begin
  TMonsterLocalActions.P_SpawnTeleGlitter(actor, Ord(MT_TELEGLITTER));
end;

//==============================================================================
//
// PROC A_SpawnTeleGlitter2
//
//==============================================================================
class procedure THereticMonsterActions.A_SpawnTeleGlitter2(actor: Pmobj_t);
begin
  TMonsterLocalActions.P_SpawnTeleGlitter(actor, Ord(MT_TELEGLITTER2));
end;

//==============================================================================
//
// PROC A_AccTeleGlitter
//
//==============================================================================
class procedure THereticMonsterActions.A_AccTeleGlitter(actor: Pmobj_t);
begin
  inc(actor.health);

  if actor.health > 35 then
    actor.momz := actor.momz + actor.momz div 2;
end;

//==============================================================================
//
// PROC A_InitKeyGizmo
//
//==============================================================================
class procedure THereticMonsterActions.A_InitKeyGizmo(gizmo: Pmobj_t);
var
  mo: Pmobj_t;
  state: statenum_t;
begin
  case gizmo._type of
    Ord(MT_KEYGIZMOBLUE):
      state := S_KGZ_BLUEFLOAT1;
    Ord(MT_KEYGIZMOGREEN):
      state := S_KGZ_GREENFLOAT1;
    ord(MT_KEYGIZMOYELLOW):
      state := S_KGZ_YELLOWFLOAT1;
  else
    exit;
  end;

  mo := TMobjBaseRoutines.P_SpawnMobj(gizmo.x, gizmo.y, gizmo.z + 60 * FRACUNIT, Ord(MT_KEYGIZMOFLOAT));
  TMobjBaseRoutines.P_SetMobjState(mo, state);
end;

//==============================================================================
//
// PROC A_VolcanoSet
//
//==============================================================================
class procedure THereticMonsterActions.A_VolcanoSet(volcano: Pmobj_t);
begin
  volcano.tics := 105 + (TEngineRandomRoutines.P_Random and 127);
end;

//==============================================================================
//
// PROC A_VolcanoBlast
//
//==============================================================================
class procedure THereticMonsterActions.A_VolcanoBlast(volcano: Pmobj_t);
var
  i: integer;
  count: integer;
  blast: Pmobj_t;
  angle: angle_t;
begin
  count := 1 + (TEngineRandomRoutines.P_Random mod 3);
  for i := 0 to count - 1 do
  begin
    blast := TMobjBaseRoutines.P_SpawnMobj(volcano.x, volcano.y, volcano.z + 44 * FRACUNIT, Ord(MT_VOLCANOBLAST)); // MT_VOLCANOBLAST
    if blast <> nil then // JVAL: should never happen
    begin
      blast.target := volcano;
      angle := Cardinal(TEngineRandomRoutines.P_Random) * $1000000;
      blast.angle := angle;
      angle := angle shr ANGLETOFINESHIFT;
      blast.momx := TEngineFixedRoutines.FixedMul(FRACUNIT, TEngineTableRoutines.finecosine[angle]);
      blast.momy := TEngineFixedRoutines.FixedMul(FRACUNIT, TEngineTableRoutines.finesine[angle]);
      blast.momz := $28000 + (TEngineRandomRoutines.P_Random * 1024);
      TSoundRoutines.S_StartSound(blast, Ord(sfx_volsht));
      TMobjBaseRoutines.P_CheckMissileSpawn(blast);
    end;
  end;
end;

//==============================================================================
//
// PROC A_VolcBallImpact
//
//==============================================================================
class procedure THereticMonsterActions.A_VolcBallImpact(ball: Pmobj_t);
var
  i: integer;
  tiny: Pmobj_t;
  angle: angle_t;
begin
  if ball.z <= ball.floorz then
  begin
    ball.flags := ball.flags or MF_NOGRAVITY;
    ball.flags2 := ball.flags2 and not MF2_LOGRAV;
    ball.z := ball.z + 28 * FRACUNIT;
    //ball.momz = 3*FRACUNIT;
  end;
  TMapBaseRoutines.P_RadiusAttack(ball, ball.target, 25);
  for i := 0 to 3 do
  begin
    tiny := TMobjBaseRoutines.P_SpawnMobj(ball.x, ball.y, ball.z, Ord(MT_VOLCANOTBLAST));
    if tiny <> nil then // JVAL: Should never happen
    begin
      tiny.target := ball;
      angle := i * ANG90;
      tiny.angle := angle;
      angle := angle shr ANGLETOFINESHIFT;
      tiny.momx := TEngineFixedRoutines.FixedMul(45875, TEngineTableRoutines.finecosine[angle]);
      tiny.momy := TEngineFixedRoutines.FixedMul(45875, TEngineTableRoutines.finesine[angle]);
      tiny.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 512);
      TMobjBaseRoutines.P_CheckMissileSpawn(tiny);
    end;
  end;
end;

//==============================================================================
//
// PROC A_SkullPop
//
//==============================================================================
class procedure THereticMonsterActions.A_SkullPop(actor: Pmobj_t);
var
  mo: Pmobj_t;
  player: Pplayer_t;
begin
  actor.flags := actor.flags and not MF_SOLID;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 48 * FRACUNIT, Ord(MT_BLOODYSKULL));
  if mo <> nil then
  begin
    //mo.target = actor;
    mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
    mo.momz := FRACUNIT * 2 + (TEngineRandomRoutines.P_Random * 64);
    // Attach player mobj to bloody skull
    player := actor.player;
    actor.player := nil;
    mo.player := player;
    mo.health := actor.health;
    mo.angle := actor.angle;
    if player <> nil then
    begin
      player.mo := mo;
      player.lookdir := 0;
      player.damagecount := 32;
    end;
  end;
end;

//==============================================================================
//
// PROC A_CheckSkullFloor
//
//==============================================================================
class procedure THereticMonsterActions.A_CheckSkullFloor(actor: Pmobj_t);
begin
  if actor.z <= actor.floorz then
    TMobjBaseRoutines.P_SetMobjState(actor, S_BLOODYSKULLX1);
end;

//==============================================================================
//
// PROC A_CheckSkullDone
//
//==============================================================================
class procedure THereticMonsterActions.A_CheckSkullDone(actor: Pmobj_t);
begin
  if actor.special2 = 666 then
    TMobjBaseRoutines.P_SetMobjState(actor, S_BLOODYSKULLX2);
end;

//==============================================================================
//
// PROC A_CheckBurnGone
//
//==============================================================================
class procedure THereticMonsterActions.A_CheckBurnGone(actor: Pmobj_t);
begin
  if actor.special2 = 666 then
    TMobjBaseRoutines.P_SetMobjState(actor, S_PLAY_FDTH20);
end;

//==============================================================================
//
// PROC A_FreeTargMobj
//
//==============================================================================
class procedure THereticMonsterActions.A_FreeTargMobj(mo: Pmobj_t);
begin
  mo.momx := 0;
  mo.momy := 0;
  mo.momz := 0;
  mo.z := mo.ceilingz + 4 * FRACUNIT;
  mo.flags := mo.flags and not (MF_SHOOTABLE or MF_FLOAT or MF_SKULLFLY or MF_SOLID);
  mo.flags := mo.flags or MF_CORPSE or MF_DROPOFF or MF_NOGRAVITY;
  mo.flags2 := mo.flags2 and not (MF2_PASSMOBJ or MF2_LOGRAV);
  mo.player := nil;
end;

//==============================================================================
//
// A_AddPlayerCorpse
//
//==============================================================================
class procedure THereticMonsterActions.A_AddPlayerCorpse(actor: Pmobj_t);
begin
  TTickRoutines.P_World.AddEnemyCorpse(actor);
end;

//==============================================================================
//
// PROC A_FlameSnd
//
//==============================================================================
class procedure THereticMonsterActions.A_FlameSnd(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(actor, Ord(sfx_hedat1)); // Burn sound
end;

//==============================================================================
//
// PROC A_HideThing
//
//==============================================================================
class procedure THereticMonsterActions.A_HideThing(actor: Pmobj_t);
begin
  //P_UnsetThingPosition(actor);
  actor.flags2 := actor.flags2 or MF2_DONTDRAW;
end;

//==============================================================================
//
// PROC A_UnHideThing
//
//==============================================================================
class procedure THereticMonsterActions.A_UnHideThing(actor: Pmobj_t);
begin
  //P_SetThingPosition(actor);
  actor.flags2 := actor.flags2 and not MF2_DONTDRAW;
end;

//==============================================================================
//
// PROC A_ContMobjSound
//
//==============================================================================
class procedure THereticMonsterActions.A_ContMobjSound(actor: Pmobj_t);
begin
  case actor._type of
    Ord(MT_KNIGHTAXE):
      TSoundRoutines.S_StartSound(actor, Ord(sfx_kgtatk));
    Ord(MT_MUMMYFX1):
      TSoundRoutines.S_StartSound(actor, Ord(sfx_mumhed));
  end;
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
  result := true;
end;

//==============================================================================
//
// TEnemyGameRules.FleesMeleeWeapon
//
//==============================================================================
class function TEnemyGameRules.FleesMeleeWeapon(player: Pplayer_t): boolean;
begin
  if player.powers[Ord(pw_weaponlevel2)] <> 0 then
    result := TPspriteHState.wpnlev2info[Ord(player.readyweapon)].mbf21bits and WPF_FLEEMELEE <> 0
  else
    result := TPspriteHState.wpnlev1info[Ord(player.readyweapon)].mbf21bits and WPF_FLEEMELEE <> 0;
end;

end.

