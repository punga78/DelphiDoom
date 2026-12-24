{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Strife for the enemies (p_enemy)          }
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
  sounddata;

type
  /// <summary>
  ///   What Strife does in the enemy code of p_enemy (issue #185, step 2f-4). The routines that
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
  TStrifeMonsterActions = class sealed
  public
    //==============================================================================
    //
    // A_Fall
    //
    //==============================================================================
    /// <summary>
    ///   Corpse action: sets MF_NODIALOG, makes the body non-solid and not shadowed, and lets gravity act on it.
    /// </summary>
    class procedure A_Fall(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Look
    //
    //==============================================================================
    /// <summary>
    ///   Idle look: wakes on a sound target or a visible player, plays the see sound (full volume for Inquisitor and
    ///   bosses) and switches to the see state; allies wander instead.
    /// </summary>
    class procedure A_Look(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Generic Strife single rifle shot (Acolytes, Rebels, Macil): plays the rifle sound, faces the target and fires
    ///   one spread hitscan for 3 to 15 damage.
    /// </summary>
    class procedure A_BulletAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Tracer
    //
    //==============================================================================
    /// <summary>
    ///   Homing missile think: turns the actor toward its tracer by a fixed step, resets momentum to its speed and
    ///   adjusts vertical momentum to climb or sink toward the target.
    /// </summary>
    class procedure A_Tracer(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_XScream
    //
    //==============================================================================
    /// <summary>
    ///   Gibbing scream: monsters without blood play only their death sound, others play the splatter sound.
    /// </summary>
    class procedure A_XScream(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Pain
    //
    //==============================================================================
    /// <summary>
    ///   Pain sound: peasants get a random sound of the four pain variants, other monsters play their painsound.
    /// </summary>
    class procedure A_Pain(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Explode
    //
    //==============================================================================
    /// <summary>
    ///   Radius explosion: uses the custom explosion damage and radius when set, state parameters if present, otherwise
    ///   128 damage, then applies the floor hit effect.
    /// </summary>
    class procedure A_Explode(AThingy: Pmobj_t); static;

    //==============================================================================
    //
    // A_BossDeath
    //
    //==============================================================================
    /// <summary>
    ///   Strife boss death: on map 7 lowers or raises the marked floors, and once the last boss of its type dies grants
    ///   tokens, voice objectives and floor or door effects, or starts the finale.
    /// </summary>
    class procedure A_BossDeath(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerScream
    //
    //==============================================================================
    /// <summary>
    ///   Player death scream: plays the extreme death sound below -50 health, otherwise the normal death sound.
    /// </summary>
    class procedure A_PlayerScream(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_Listen
    //
    //==============================================================================
    /// <summary>
    ///   Listens for a sound target of the opposite allegiance; if it is not ambushing or can see it, targets it, plays
    ///   the see sound and enters the see state.
    /// </summary>
    class procedure A_Listen(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomWalk
    //
    //==============================================================================
    /// <summary>
    ///   Wanders: turns toward the current direction, counts down reaction time and picks a new random direction when
    ///   blocked; standing actors do not move.
    /// </summary>
    class procedure A_RandomWalk(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FriendLook
    //
    //==============================================================================
    /// <summary>
    ///   Idle look of peasants and townsfolk: reacts to a sound target (except on maps 3 and 34) or plays a random idle
    ///   or wander animation.
    /// </summary>
    class procedure A_FriendLook(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PeasantPunch
    //
    //==============================================================================
    /// <summary>
    ///   Peasant retaliation: faces the target and, if in melee range, deals a weak punch of 2 to 10 damage.
    /// </summary>
    class procedure A_PeasantPunch(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ReaverAttack
    //
    //==============================================================================
    /// <summary>
    ///   Reaver gun attack: plays the Reaver sound, faces the target and fires three spread hitscan bullets.
    /// </summary>
    class procedure A_ReaverAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckTargetVisible
    //
    //==============================================================================
    /// <summary>
    ///   Faces the target and, after a random roll, may return to the see state depending on target validity, sight and
    ///   another random check.
    /// </summary>
    class procedure A_CheckTargetVisible(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SentinelAttack
    //
    //==============================================================================
    /// <summary>
    ///   Sentinel laser: fires a facing laser missile and spawns a trail of up to seven right-laser mobjs along its
    ///   flight path.
    /// </summary>
    class procedure A_SentinelAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StalkerThink
    //
    //==============================================================================
    /// <summary>
    ///   Stalker ceiling logic: when on the ceiling and not yet low enough, does nothing, otherwise switches to the
    ///   drop-down or walking state depending on gravity.
    /// </summary>
    class procedure A_StalkerThink(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StalkerSetLook
    //
    //==============================================================================
    /// <summary>
    ///   Switches the Stalker to its ceiling or ground look state according to the no-gravity flag, unless it is
    ///   already heading to it.
    /// </summary>
    class procedure A_StalkerSetLook(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StalkerDrop
    //
    //==============================================================================
    /// <summary>Stalker drop: clears the no-gravity flag so the Stalker falls from the ceiling.</summary>
    class procedure A_StalkerDrop(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StalkerScratch
    //
    //==============================================================================
    /// <summary>
    ///   Stalker melee: drops it from the ceiling first, then faces the target and damages it in melee range for 2 to
    ///   16.
    /// </summary>
    class procedure A_StalkerScratch(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatWeave
    //
    //==============================================================================
    /// <summary>
    ///   Floating actors' vertical bobbing: nudges vertical momentum by one unit toward a height 96 units above the
    ///   floor, limited by the ceiling.
    /// </summary>
    class procedure A_FloatWeave(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RobotMelee
    //
    //==============================================================================
    /// <summary>
    ///   Reaver and Templar melee: faces the target and, in range, plays the blood sound and deals 3 to 24 damage.
    /// </summary>
    class procedure A_RobotMelee(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TemplarMauler
    //
    //==============================================================================
    /// <summary>
    ///   Templar Mauler: plays the Mauler sound and fires nine hitscan pellets with random angle and slope spread.
    /// </summary>
    class procedure A_TemplarMauler(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CrusaderAttack
    //
    //==============================================================================
    /// <summary>
    ///   Crusader attack: at robot range spawns a flamethrower flame, else at missile range fires three missiles in a
    ///   spread, otherwise returns to see state.
    /// </summary>
    class procedure A_CrusaderAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CrusaderLeft
    //
    //==============================================================================
    /// <summary>Crusader flamethrower sweep: turns slightly left and spawns a rising flame facing the target.</summary>
    class procedure A_CrusaderLeft(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CrusaderRight
    //
    //==============================================================================
    /// <summary>
    ///   Crusader flamethrower sweep: turns slightly right and spawns a rising flame facing the target.
    /// </summary>
    class procedure A_CrusaderRight(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckTargetVisible2
    //
    //==============================================================================
    /// <summary>
    ///   Returns to the see state if the target is missing, dead or out of sight; unlike A_CheckTargetVisible it has no
    ///   randomness.
    /// </summary>
    class procedure A_CheckTargetVisible2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqFlyCheck
    //
    //==============================================================================
    /// <summary>
    ///   Inquisitor decision: faces the target, goes to the grenade state when out of robot range and to the take-off
    ///   state when there is room above.
    /// </summary>
    class procedure A_InqFlyCheck(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqGrenade
    //
    //==============================================================================
    /// <summary>
    ///   Inquisitor grenade attack: lobs two grenades with slightly different angles and upward momentum.
    /// </summary>
    class procedure A_InqGrenade(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqTakeOff
    //
    //==============================================================================
    /// <summary>
    ///   Starts an Inquisitor flight: jump sound, lifts it, sets momentum toward the target, sets a 60 tic flight time
    ///   and removes gravity.
    /// </summary>
    class procedure A_InqTakeOff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqFly
    //
    //==============================================================================
    /// <summary>
    ///   Inquisitor in flight: plays the flight sound periodically and lands (see state, gravity back) when time runs
    ///   out, it stops or touches the floor.
    /// </summary>
    class procedure A_InqFly(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireSigilWeapon
    //
    //==============================================================================
    /// <summary>
    ///   Entity attack: picks one of five random Sigil attacks (Programmer, offshoot, Spectre C or D; two cases do
    ///   nothing).
    /// </summary>
    class procedure A_FireSigilWeapon(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ProgrammerAttack
    //
    //==============================================================================
    /// <summary>
    ///   Programmer main attack: spawns a Sigil A ground lightning source under the target, equal to the player's first
    ///   Sigil.
    /// </summary>
    class procedure A_ProgrammerAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sigil_A_Action
    //
    //==============================================================================
    /// <summary>
    ///   Sigil A ground source think: drifts randomly and rains lightning bolts down from the ceiling around itself
    ///   while its threshold lasts.
    /// </summary>
    class procedure A_Sigil_A_Action(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpectreEAttack
    //
    //==============================================================================
    /// <summary>
    ///   Loremaster Spectre attack: fires a Sigil E shot at the target, like the player's final Sigil attack.
    /// </summary>
    class procedure A_SpectreEAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpectreCAttack
    //
    //==============================================================================
    /// <summary>
    ///   Oracle Spectre attack: spawns a ground lightning source and a circle of twenty Sigil C mortar shots around the
    ///   actor.
    /// </summary>
    class procedure A_SpectreCAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AlertSpectreC
    //
    //==============================================================================
    /// <summary>
    ///   Oracle death: finds the Spectre C anywhere in the level and wakes it into its see state with the Oracle's
    ///   target.
    /// </summary>
    class procedure A_AlertSpectreC(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sigil_E_Action
    //
    //==============================================================================
    /// <summary>Sigil E shot action: fires three Sigil E offshoot mortars at 90 degree steps.</summary>
    class procedure A_Sigil_E_Action(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SigilTrail
    //
    //==============================================================================
    /// <summary>Spawns a Sigil trail mobj behind the actor, copying its angle and health.</summary>
    class procedure A_SigilTrail(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpectreDAttack
    //
    //==============================================================================
    /// <summary>Macil Spectre attack: fires a homing Sigil D shot at the target.</summary>
    class procedure A_SpectreDAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireSigilEOffshoot
    //
    //==============================================================================
    /// <summary>Fires a Sigil E offshoot missile at the target, used by the Entity.</summary>
    class procedure A_FireSigilEOffshoot(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ShadowOff
    //
    //==============================================================================
    /// <summary>Makes the actor fully visible by clearing the shadow and invisible flags.</summary>
    class procedure A_ShadowOff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ModifyVisibility
    //
    //==============================================================================
    /// <summary>Makes the actor translucent: sets the shadow flag and clears the invisible flag.</summary>
    class procedure A_ModifyVisibility(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ShadowOn
    //
    //==============================================================================
    /// <summary>Makes the actor translucent and invisible by setting the shadow and invisible flags.</summary>
    class procedure A_ShadowOn(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTLOptions
    //
    //==============================================================================
    /// <summary>Applies the translucent and invisible options of the map thing to the actor flags.</summary>
    class procedure A_SetTLOptions(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BossMeleeAtk
    //
    //==============================================================================
    /// <summary>Boss melee attack: damages the target for 10 times a random value.</summary>
    class procedure A_BossMeleeAtk(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopAttack
    //
    //==============================================================================
    /// <summary>Bishop attack: fires a homing missile at the target and sets it as the missile's tracer.</summary>
    class procedure A_BishopAttack(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireHookShot
    //
    //==============================================================================
    /// <summary>Fires the Loremaster hookshot missile at the target.</summary>
    class procedure A_FireHookShot(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireChainShot
    //
    //==============================================================================
    /// <summary>Hookshot projectile think: plays a sound and spawns three chain shot mobjs along its path.</summary>
    class procedure A_FireChainShot(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MissileSmoke
    //
    //==============================================================================
    /// <summary>Missile smoke: plays a sound, spawns a puff and a rising smoke mobj behind the missile.</summary>
    class procedure A_MissileSmoke(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSparkPuff
    //
    //==============================================================================
    /// <summary>Spawns a spark puff at a random offset around the actor and puts it in its explosion state.</summary>
    class procedure A_SpawnSparkPuff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ProgrammerMelee
    //
    //==============================================================================
    /// <summary>Programmer melee: faces the target and, in range, plays a sound and deals 6 to 60 damage.</summary>
    class procedure A_ProgrammerMelee(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PeasantCrash
    //
    //==============================================================================
    /// <summary>
    ///   Peasant bleed-out: sets no-dialog and with 20 percent chance plays pain and loses one health, killing the
    ///   peasant at zero.
    /// </summary>
    class procedure A_PeasantCrash(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HideZombie
    //
    //==============================================================================
    /// <summary>
    ///   Closes the tagged door (tag 999) used by the Becoming Acolytes and raises a noise alert if the target is a
    ///   player.
    /// </summary>
    class procedure A_HideZombie(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MerchantPain
    //
    //==============================================================================
    /// <summary>
    ///   Merchant pain: closes the shop door (tag 999) and raises a noise alert if the target is a player.
    /// </summary>
    class procedure A_MerchantPain(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ProgrammerDie
    //
    //==============================================================================
    /// <summary>
    ///   Programmer death: spawns the mechanical base mobj and throws it away from the actor in a random direction.
    /// </summary>
    class procedure A_ProgrammerDie(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqTossArm
    //
    //==============================================================================
    /// <summary>
    ///   Inquisitor death: spawns an arm mobj and throws it sideways with random direction and vertical speed.
    /// </summary>
    class procedure A_InqTossArm(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSpectreA
    //
    //==============================================================================
    /// <summary>Spawns the Programmer's Spectre A with random upward momentum; unused by the final game.</summary>
    class procedure A_SpawnSpectreA(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSpectreB
    //
    //==============================================================================
    /// <summary>Spawns the Bishop's Spectre B with random upward momentum.</summary>
    class procedure A_SpawnSpectreB(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSpectreC
    //
    //==============================================================================
    /// <summary>Spawns the Oracle's Spectre C with random upward momentum; unused by the final game.</summary>
    class procedure A_SpawnSpectreC(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSpectreD
    //
    //==============================================================================
    /// <summary>Spawns Macil's Spectre D with random upward momentum.</summary>
    class procedure A_SpawnSpectreD(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSpectreE
    //
    //==============================================================================
    /// <summary>Spawns the Loremaster's Spectre E with random upward momentum.</summary>
    class procedure A_SpawnSpectreE(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnEntity
    //
    //==============================================================================
    /// <summary>
    ///   Spawns the Entity 70 units above the actor, pushes it up and remembers its position for the sub-entities.
    /// </summary>
    class procedure A_SpawnEntity(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_EntityDeath
    //
    //==============================================================================
    /// <summary>
    ///   Entity spectre death: spawns three sub-entities around the remembered Entity position, each pushed in a
    ///   different direction.
    /// </summary>
    class procedure A_EntityDeath(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnZombie
    //
    //==============================================================================
    /// <summary>Spawns a zombie mobj at the actor's position.</summary>
    class procedure A_SpawnZombie(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ZombieInSpecialSector
    //
    //==============================================================================
    /// <summary>
    ///   Zombie in a special sector: kills it in damaging sectors (special up to 15) or pushes it by the force and
    ///   direction encoded in the sector tag for special 18.
    /// </summary>
    class procedure A_ZombieInSpecialSector(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CrystalExplode
    //
    //==============================================================================
    /// <summary>
    ///   Power Crystal explosion: darkens the sector, drops its floor to the lowest neighbor and throws eight rubble
    ///   pieces.
    /// </summary>
    class procedure A_CrystalExplode(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_QuestMsg
    //
    //==============================================================================
    /// <summary>
    ///   Quest item pickup: shows the item's name to all players and sets the quest flag given by the actor's speed.
    /// </summary>
    class procedure A_QuestMsg(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ExtraLightOff
    //
    //==============================================================================
    /// <summary>Turns off the extra light of the player who triggered the crystal explosion.</summary>
    class procedure A_ExtraLightOff(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CrystalRadiusAtk
    //
    //==============================================================================
    /// <summary>
    ///   Power Crystal death: deals 512 radius damage and sets the extra light of the player who killed it to 5.
    /// </summary>
    class procedure A_CrystalRadiusAtk(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DeathExplode1
    //
    //==============================================================================
    /// <summary>Death explosion with 128 radius damage and a noise alert if the killer is a player.</summary>
    class procedure A_DeathExplode1(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DeathExplode2
    //
    //==============================================================================
    /// <summary>Death explosion with 64 radius damage and a noise alert if the killer is a player.</summary>
    class procedure A_DeathExplode2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DeathExplode3
    //
    //==============================================================================
    /// <summary>Death explosion with 32 radius damage and a noise alert if the killer is a player.</summary>
    class procedure A_DeathExplode3(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DeathExplode5
    //
    //==============================================================================
    /// <summary>Death explosion with 192 radius damage and a noise alert if the killer is a player.</summary>
    class procedure A_DeathExplode5(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RaiseAlarm
    //
    //==============================================================================
    /// <summary>Sets off the alarm by raising a noise alert if the target is a player.</summary>
    class procedure A_RaiseAlarm(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MissileTick
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the reaction time of a missile and explodes it at zero, clearing the missile flag.
    /// </summary>
    class procedure A_MissileTick(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnGrenadeFire
    //
    //==============================================================================
    /// <summary>Spawns a fire (MT_PFLAME) mobj at the actor's position when a grenade explodes.</summary>
    class procedure A_SpawnGrenadeFire(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NodeChunk
    //
    //==============================================================================
    /// <summary>Spawns a node chunk with random momentum, thrown out of a spectral entity.</summary>
    class procedure A_NodeChunk(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HeadChunk
    //
    //==============================================================================
    /// <summary>Spawns the eye-like spectre head mobj with random momentum when a spectral entity dies.</summary>
    class procedure A_HeadChunk(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BurnSpread
    //
    //==============================================================================
    /// <summary>
    ///   Burning fire think: falls with random drift and, when it is the parent, spawns a child flame at a random
    ///   offset that has a short life.
    /// </summary>
    class procedure A_BurnSpread(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AcolyteSpecial
    //
    //==============================================================================
    /// <summary>
    ///   Tarnhill Blue Acolyte death: when the last MT_GUARD8 dies, gives quest token 7 to all players and plays the
    ///   matching voice and objective.
    /// </summary>
    class procedure A_AcolyteSpecial(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqChase
    //
    //==============================================================================
    /// <summary>Inquisitor chase: plays the Inquisitor active sound and runs the normal chase.</summary>
    class procedure A_InqChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StalkerChase
    //
    //==============================================================================
    /// <summary>Stalker chase: plays the Stalker walking sound and runs the normal chase.</summary>
    class procedure A_StalkerChase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TeleportBeacon
    //
    //==============================================================================
    /// <summary>
    ///   Teleport beacon activation: spawns an allied Rebel owned by the player with color and target set, adds a
    ///   telefog and consumes a beacon charge.
    /// </summary>
    class procedure A_TeleportBeacon(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BodyParts
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a gib: junk for robots, meat tinted with the blood color for organic actors, thrown in a random
    ///   direction.
    /// </summary>
    class procedure A_BodyParts(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClaxonBlare
    //
    //==============================================================================
    /// <summary>
    ///   Alarm think: counts down, listens for more noise to keep sounding or returns to spawn state, clears the sound
    ///   target when nearly done and plays the claxon.
    /// </summary>
    class procedure A_ClaxonBlare(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ActiveSoundSTRF
    //
    //==============================================================================
    /// <summary>Plays the actor's active sound every eighth tic of level time.</summary>
    class procedure A_ActiveSoundSTRF(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClearSoundTarget
    //
    //==============================================================================
    /// <summary>Clears the sound target of the actor's sector so shopkeepers are not alerted repeatedly.</summary>
    class procedure A_ClearSoundTarget(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DropBurnFlesh
    //
    //==============================================================================
    /// <summary>
    ///   Burning flesh: spawns a burn drop mobj below and does a small 64 radius fire damage as a fireball.
    /// </summary>
    class procedure A_DropBurnFlesh(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FlameDeath
    //
    //==============================================================================
    /// <summary>Flamethrower fireball death: removes gravity and gives it a small random upward momentum.</summary>
    class procedure A_FlameDeath(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClearForceField
    //
    //==============================================================================
    /// <summary>
    ///   Removes the force field: makes the actor non-solid and clears blocking, special 148 and mid textures of the
    ///   two-sided lines of its sector.
    /// </summary>
    class procedure A_ClearForceField(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_DoChase
    //
    //==============================================================================
    /// <summary>
    ///   Shared chase logic of a monster: turns toward its move direction, picks targets, chooses melee or missile
    ///   attacks, moves, and optionally strafes in fast mode.
    /// </summary>
    class procedure P_DoChase(AActor: Pmobj_t; const AFast: boolean); static;

    //==============================================================================
    //
    // P_Massacre
    //
    //==============================================================================
    /// <summary>
    ///   Kills every monster that counts as a kill and is alive, even invulnerable ones, with 10000 damage.
    /// </summary>
    class procedure P_Massacre; static;

    //==============================================================================
    //
    // P_FreePrisoners
    //
    //==============================================================================
    /// <summary>
    ///   Called when the prisoners are freed: shows the message and gives quest token 13 to every player.
    /// </summary>
    class procedure P_FreePrisoners; static;

    //==============================================================================
    //
    // P_DestroyConverter
    //
    //==============================================================================
    /// <summary>
    ///   Called when the Converter is destroyed: shows the message and gives quest 25, stamina and accuracy tokens to
    ///   every player.
    /// </summary>
    class procedure P_DestroyConverter; static;

    //==============================================================================
    //
    // P_DoPunchAlert
    //
    //==============================================================================
    /// <summary>
    ///   Wakes nearby Acolytes along the sector list when a player punches someone, putting the punched monster in pain
    ///   and alerting those that see them.
    /// </summary>
    class procedure P_DoPunchAlert(APuncher: Pmobj_t; APunchee: Pmobj_t); static;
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
    /// <summary>Chase action: runs the shared chase logic without the fast strafing mode.</summary>
    class procedure A_Chase(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Scream
    //
    //==============================================================================
    /// <summary>Death scream: plays the actor's death sound.</summary>
    class procedure A_Scream(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the actor's target is in melee reach and visible, ignoring friends, with the Strife tweaks and
    ///   optional z checks.
    /// </summary>
    class function P_CheckMeleeRange(AActor: Pmobj_t; const AFactor: Integer = 1): boolean; static;

    //==============================================================================
    //
    // P_LookForPlayers
    //
    //==============================================================================
    /// <summary>
    ///   Looks for a target: allies adopt or find enemy targets, others scan players in game for a living visible one
    ///   within range and field of view.
    /// </summary>
    class function P_LookForPlayers(AActor: Pmobj_t; AAllaround: boolean): boolean; static;
  end;


implementation

uses
  p_enemy,
  DelphiDoom.Engine.World.EnemyMoveSpecials,
  d_delphi,
  doomdata,
  deh_main,
  d_items,
  d_think,
  g_game,
  m_fixed,
  tables,
  info_h,
  info,
  f_finale,
  m_rnd,
  p_common,
  p_extra,
  p_floor,
  p_friends,
  p_map,
  p_maputl,
  p_setup,
  p_sight,
  p_tick,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_doors,
  p_spec_h,
  p_spec,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_sounds,
  p_dialog,
  r_defs,
  r_main,
  r_translations;

//==============================================================================
//
// A_Fall
//
// [STRIFE]
// * Set NODIALOG, and clear NOGRAVITY and SHADOW
//
//==============================================================================
class procedure TStrifeMonsterActions.A_Fall(AActor: Pmobj_t);
begin
  // villsa [STRIFE] set NODIALOG flag to stop dialog
  AActor.flags := AActor.flags or MF_NODIALOG;
  // actor is on ground, it can be walked over
  AActor.flags := AActor.flags and not MF_SOLID;
  // So change this if corpse objects
  // are meant to be obstacles.

  // actor is on ground, it can be walked over
  // villsa [STRIFE] remove nogravity/shadow flags as well
  AActor.flags := AActor.flags and not MF_SHADOW;
  TExtraRoutines.A_Gravity(AActor);
end;

//
// ENEMY THINKING
// Enemies are allways spawned
// with targetplayer = -1, threshold = 0
// Most monsters are spawned unaware of all players,
// but some can be made preaware
//

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMonsterLocalActions = class sealed
  public
    class var
      entity_pos_x: fixed_t;
      entity_pos_y: fixed_t;
      entity_pos_z: fixed_t;
  public
    class procedure P_WakeUpThing(APuncher: Pmobj_t; ABystander: Pmobj_t); static;
    class function P_CheckMissileRange(AActor: Pmobj_t): boolean; static;
    class function P_CheckRobotRange(AActor: Pmobj_t): boolean; static;
    class procedure P_NewRandomDir(AActor: Pmobj_t); static;
    class procedure P_DeathExplode(AActor: Pmobj_t; ADamage: integer); static;
  end;

//==============================================================================
//
// P_WakeUpThing
//
// villsa [STRIFE] New function
// Wakes up an mobj.nearby when somebody has been punched.
//
//==============================================================================
class procedure TMonsterLocalActions.P_WakeUpThing(APuncher: Pmobj_t; ABystander: Pmobj_t);
begin
  if ABystander.flags and MF_NODIALOG = 0 then
  begin
    ABystander.target := APuncher;
    if ABystander.info.seesound <> 0 then
      TMobjSoundRoutines.A_SeeSound1(ABystander);
    TMobjBaseRoutines.P_SetMobjState(ABystander, statenum_t(ABystander.info.seestate));
  end;
end;

//==============================================================================
//
// P_DoPunchAlert
//
// villsa [STRIFE] New function (by Quasar ;)
// Wake up buddies nearby when the player thinks he's gotten too clever
// with the punch dagger. Walks sector links.
//
//==============================================================================
class procedure TStrifeMonsterActions.P_DoPunchAlert(APuncher: Pmobj_t; APunchee: Pmobj_t);
var
  LRover: Pmobj_t;
begin
  // don't bother with this crap if we're already on alert
  if Assigned(Psubsector_t(APunchee.subsector).sector.soundtarget) then
    exit;

  // gotta still be alive to call for help
  if APunchee.health <= 0 then
    exit;

  // has to be something you can wake up and kill too
  if (APunchee.flags and MF_COUNTKILL = 0) or (APunchee.flags and MF_NODIALOG <> 0) then
    exit;

  // make the punchee hurt - haleyjd 09/05/10: Fixed to use painstate.
  APunchee.target := APuncher;
  TMobjBaseRoutines.P_SetMobjState(APunchee, statenum_t(APunchee.info.painstate));

  // wake up everybody nearby

  // scan forward on sector list
  LRover := APunchee.snext;
  while Assigned(LRover) do
  begin
    // we only wake up certain thing types (Acolytes and Templars?)
    if (LRover.health > 0) and (LRover._type >= Ord(MT_GUARD1)) and (LRover._type <= Ord(MT_PGUARD)) and
       (TSightRoutines.P_CheckSight(LRover, APuncher) or TSightRoutines.P_CheckSight(LRover, APunchee)) then
    begin
      TMonsterLocalActions.P_WakeUpThing(APuncher, LRover);
      LRover.flags := LRover.flags or MF_NODIALOG;
    end;
    LRover := LRover.snext;
  end;

  // scan backward on sector list
  LRover := APunchee.sprev;
  while Assigned(LRover) do
  begin
    // we only wake up certain thing types (Acolytes and Templars?)
    if (LRover.health > 0) and (LRover._type >= Ord(MT_GUARD1)) and (LRover._type <= Ord(MT_PGUARD)) and
       (TSightRoutines.P_CheckSight(LRover, APuncher) or TSightRoutines.P_CheckSight(LRover, APunchee)) then
    begin
      TMonsterLocalActions.P_WakeUpThing(APuncher, LRover);
      LRover.flags := LRover.flags or MF_NODIALOG;
    end;
    LRover := LRover.sprev;
  end;
end;

//==============================================================================
//
// P_CheckMeleeRange
//
// [STRIFE] Minor change to meleerange.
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

  if AActor.z + 3 * AActor.height div 2 < LMo.z then // villsa [STRIFE]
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

  // JVAL: 20220122 - Added MF3_EX_MELEECHECKZ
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

//==============================================================================
//
// P_CheckMissileRange
//
// [STRIFE]
// Changes to eliminate DOOM-specific code and to allow for
// varying attack ranges for Strife monsters, as well as a general tweak
// to considered distance for all monsters.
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

  // villsa [STRIFE] checks for acolytes
  //  haleyjd 09/05/10: Repaired to match disassembly: Was including
  //  SHADOWGUARD in the wrong case, was missing MT_SENTINEL entirely.
  //  Structure of ASM also indicates this was probably a switch
  //  statement turned into a cascading if/else by the compiler.
  case AActor._type of
    Ord(MT_GUARD1),
    Ord(MT_GUARD2),
    Ord(MT_GUARD3),
    Ord(MT_GUARD4),
    Ord(MT_GUARD5),
    Ord(MT_GUARD6):
      begin
        // oddly, not all Acolytes are included here...
        LDist := LDist div 16;
      end;
  end;

  if AActor.flags4_ex and MF4_EX_RANGEHALF <> 0 then
    LDist := LDist div 2;

  // villsa [STRIFE] changed to 150
  if LDist > 150 then
    LDist := 150;

  // haleyjd 20100910: Hex-Rays was leaving this out completely:
  // JVAL: 20220105 - Added the MF4_EX_HIGHERMPROB to MT_CRUSADER
  //if (actor._type = Ord(MT_CRUSADER)) and (dist > 120) then
  //  dist := 120;

  if (AActor.flags4_ex and MF4_EX_HIGHERMPROB <> 0) and (LDist > 120) then
    LDist := 120;  // JVAL: Changed to 120

  if AActor.flags3_ex and MF3_EX_MISSILEMORE <> 0 then
    LDist := LDist div 2;
  if AActor.flags3_ex and MF3_EX_MISSILEEVENMORE <> 0 then
    LDist := LDist div 8;

  if AActor.info.minmissilechance > 0 then
    if AActor.info.minmissilechance < LDist then
      LDist := AActor.info.minmissilechance;

  // haleyjd 20110224 [STRIFE]: reversed predicate
  result := LDist < TEngineRandomRoutines.P_Random;
end;

//==============================================================================
//
// P_CheckRobotRange
//
// villsa [STRIFE] New function
//
//==============================================================================
class function TMonsterLocalActions.P_CheckRobotRange(AActor: Pmobj_t): boolean;
var
  LDist: fixed_t;
begin
  if not TSightRoutines.P_CheckSight(AActor, AActor.target) then
  begin
    result := false;
    exit;
  end;

  // Friendly monsters do not attack each other
  if TFriendRoutines.P_BothFriends(AActor, AActor.target) then
  begin
    result := false;
    exit;
  end;

  if AActor.reactiontime <> 0 then
  begin
    result := false;    // do not attack yet
    exit;
  end;

  LDist := TMapUtilRoutines.P_AproxDistance(AActor.x - AActor.target.x,
                          AActor.y - AActor.target.y) - 64 * FRACUNIT;

  result := LDist < 200 * FRACUNIT;
end;

//==============================================================================
//
// P_NewRandomDir
//
// villsa [STRIFE] new function
//
// haleyjd: Almost identical to the tail-end of P_NewChaseDir, this function
// finds a purely random direction for an object to walk. Called from
// A_RandomWalk.
//
// Shockingly similar to the RandomWalk pointer in Eternity :)
//
//==============================================================================
class procedure TMonsterLocalActions.P_NewRandomDir(AActor: Pmobj_t);
var
  LDir: integer;
  LOmovedir: integer;
begin
  LOmovedir := Ord(opposite[AActor.movedir]); // haleyjd 20110223: nerfed this...

  // randomly determine direction of search
  if TEngineRandomRoutines.P_Random and 1 <> 0 then
  begin
    // Try all non-reversal directions forward, first
    LDir := 0;
    while LDir < Ord(DI_NODIR) do
    begin
      if LDir <> LOmovedir then
      begin
        AActor.movedir := LDir;
        if TEngineRandomRoutines.P_Random and 1 <> 0 then
        begin
          if TEnemyBaseRoutines.P_TryWalk(AActor) then
            break;
        end;
      end;
      inc(LDir);
    end;

    // haleyjd 20110223: logic missing entirely:
    // failed all non-reversal directions? try reversing
    if LDir > Ord(DI_SOUTHEAST) then
    begin
      if LOmovedir = Ord(DI_NODIR) then
      begin
        AActor.movedir := Ord(DI_NODIR);
        exit;
      end;
      AActor.movedir := LOmovedir;
      if not TEnemyBaseRoutines.P_TryWalk(AActor) then
        AActor.movedir := Ord(DI_NODIR);
      exit;
    end;
  end
  else
  begin
    // Try directions one at a time in backward order
    LDir := Ord(DI_SOUTHEAST);
    while true do
    begin
      // haleyjd 09/05/10: missing random code.
      if LDir <> LOmovedir then
      begin
        AActor.movedir := LDir;

        // villsa 09/06/10: un-inlined code
        if TEnemyBaseRoutines.P_TryWalk(AActor) then
          exit;
      end;
      dec(LDir);
      // Ran out of non-reversal directions to try? Reverse.
      if LDir = -1 then
      begin
        if LOmovedir = Ord(DI_NODIR) then
        begin
          AActor.movedir := Ord(DI_NODIR);
          exit;
        end;
        AActor.movedir := LOmovedir;
        // villsa 09/06/10: un-inlined code
        if not TEnemyBaseRoutines.P_TryWalk(AActor) then
          AActor.movedir := Ord(DI_NODIR);
        exit;
      end;  // end if dir = -1)
    end;    // end while(1)
  end;      // end else
end;

//==============================================================================
//
// P_LookForPlayers
// If allaround is false, only look 180 degrees in front.
// Returns true if a player is targeted.
//
// [STRIFE]
// haleyjd 09/05/10: Modifications to support friendly units.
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
  LMaster: Pmobj_t;
begin
  if AActor.miscdata < MAXPLAYERS then
    LMaster := TGameSession.Players[AActor.miscdata].mo
  else
    LMaster := nil;

  // haleyjd 09/05/10: handle Allies
  if AActor.flags and MF_ALLY <> 0 then
  begin
    // Deathmatch: support team behavior for Rebels.
    if TGameSession.NetGame then
    begin
      // Rebels adopt the allied player's target if it is not of the same
      // allegiance. Other allies do it unconditionally.
      if (Assigned(LMaster)) and (Assigned(LMaster.target)) and
         ((LMaster.target._type <> Ord(MT_REBEL1)) or
          (LMaster.target.miscdata <> AActor.miscdata)) then
        AActor.target := LMaster.target
      else
      begin
        // haleyjd 09/06/10: Note that this sets actor->target in Strife!
        TCommonAttackActions.P_BulletSlope(AActor);
        if Assigned(TMapAim.LineTarget) then
          AActor.target := TMapAim.LineTarget;

        // Clear target if nothing is visible, or if the target is a
        // friendly Rebel or the allied player.
        if (not Assigned(TMapAim.LineTarget)) or
           ((AActor.target._type = Ord(MT_REBEL1)) and
            (AActor.target.miscdata = AActor.miscdata)) or
           (AActor.target = LMaster) then
        begin
          AActor.target := nil;
          result := false;
          exit;
        end;
      end;
    end
    else
    begin
      // Single-player: Adopt any non-allied player target.
      if (Assigned(LMaster)) and (Assigned(LMaster.target)) and (LMaster.target.flags and MF_ALLY = 0) then
      begin
        AActor.target := LMaster.target;
        result := true;
        exit;
      end;

      // haleyjd 09/06/10: Note that this sets actor->target in Strife!
      TCommonAttackActions.P_BulletSlope(AActor);
      if Assigned(TMapAim.LineTarget) then
        AActor.target := TMapAim.LineTarget;

      // Clear target if nothing is visible, or if the target is an ally.
      if (not Assigned(TMapAim.LineTarget)) or (AActor.target.flags and MF_ALLY <> 0) or TFriendRoutines.P_BothFriends(AActor, AActor.target) then
      begin
        AActor.target := nil;
        result := false;
        exit;
      end;
    end;

    result := true;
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
class procedure TStrifeMonsterActions.A_Look(AActor: Pmobj_t);
var
  LTarg: Pmobj_t;
  LSeeyou: boolean;
  LSound: integer;
begin
  AActor.threshold := 0; // any shot will wake up
  LTarg := Psubsector_t(AActor.subsector).sector.soundtarget;
  LSeeyou := false;
  if (Assigned(LTarg)) and (LTarg.flags and MF_SHOOTABLE <> 0) then
  begin
    // [STRIFE] Allies wander when they call this.
    if AActor.flags and MF_ALLY <> 0 then
      A_RandomWalk(AActor)
    else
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
  end;

  if not LSeeyou then
  begin
    // haleyjd 09/05/10: This is bizarre, as Rogue keeps using the GIVEQUEST flag
    // as a parameter to control allaround look behavior. Did they just run out of
    // flags, or what?
    // STRIFE-TODO: Needs serious verification.
    if not TEnemyBaseRoutines.P_LookForTargets(AActor, (AActor.flags_ex and MF_EX_LOOKALLAROUND <> 0) or
                                   (AActor.flags and MF_GIVEQUEST <> 0)) then
      exit;
  end;

  // go into chase state
  if AActor.info.seesound <> 0 then
  begin
    LSound := AActor.info.seesound;

    if AActor.flags_ex and MF_EX_RANDOMSEESOUND <> 0 then
    begin
      if (AActor._type = Ord(MT_INQUISITOR)) or (AActor.flags_ex and MF_EX_BOSS <> 0) then
        // full volume
        TCommonSoundActions.P_RandomSound(nil, LSound)
      else
        TCommonSoundActions.P_RandomSound(AActor, LSound)
    end
    else
    begin
      if (AActor._type = Ord(MT_INQUISITOR)) or (AActor.flags_ex and MF_EX_BOSS <> 0) then
        // full volume
        TSoundRoutines.S_StartSound(nil, LSound)
      else
        TSoundRoutines.S_StartSound(AActor, LSound);
    end;
  end;

  // [STRIFE] Set threshold (kinda odd as it's still set to 0 above...)
  AActor.threshold := 20;

  TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
end;

//==============================================================================
//
// A_RandomWalk
//
// [STRIFE] New function.
// haleyjd 09/05/10: Action routine used to meander about.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_RandomWalk(AActor: Pmobj_t);
var
  LDelta: integer;
begin
  // Standing actors do not wander.
  if AActor.flags and MF_STAND <> 0 then
    exit;

  if AActor.reactiontime <> 0 then
  begin
    dec(AActor.reactiontime); // count down reaction time
    exit;
  end;

  // turn to a new angle
  if AActor.movedir < Ord(DI_NODIR) then
  begin
    AActor.angle := AActor.angle and TDelphiRoutines._SHLW(7, 29);
    LDelta := AActor.angle - TDelphiRoutines._SHLW(AActor.movedir, 29);

    if LDelta < 0 then
      AActor.angle := AActor.angle + ANG90 div 2
    else if LDelta > 0 then
      AActor.angle := AActor.angle - ANG90 div 2;
  end;

  dec(AActor.movecount);
  // try moving
  if (AActor.movecount < 0) or not TEnemyBaseRoutines.P_Move(AActor) then
  begin
    TMonsterLocalActions.P_NewRandomDir(AActor);
    AActor.movecount := AActor.movecount + 5;
  end;
end;

//==============================================================================
//
// A_FriendLook
//
// [STRIFE] New function
// haleyjd 09/05/10: Action function used mostly by mundane characters such as
// peasants.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_FriendLook(AActor: Pmobj_t);
var
  LSoundtarget: Pmobj_t;
begin
  LSoundtarget := Psubsector_t(AActor.subsector).sector.soundtarget;

  AActor.threshold := 0;

  if (Assigned(LSoundtarget)) and (LSoundtarget.flags and MF_SHOOTABLE <> 0) then
  begin
    // Handle allies, except on maps 3 and 34 (Front Base/Movement Base)
    if ((AActor.flags and MF_ALLY) = (LSoundtarget.flags and MF_ALLY)) and
       ((TGameSession.GameMap <> 3) and (TGameSession.GameMap <> 34)) then
    begin
      // STRIFE-TODO: Needs serious verification.
      if TEnemyBaseRoutines.P_LookForTargets(AActor, (AActor.flags_ex and MF_EX_LOOKALLAROUND <> 0) or
                                 (AActor.flags and MF_GIVEQUEST <> 0)) then
      begin
        TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
        AActor.flags := AActor.flags or MF_NODIALOG;
        exit;
      end;
    end
    else
    begin
      AActor.target := LSoundtarget;

      if (AActor.flags and MF_AMBUSH = 0) or TSightRoutines.P_CheckSight(AActor, AActor.target) then
      begin
        AActor.threshold := 10;
        TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
        exit;
      end;
    end;
  end;

  // do some idle animation
  if TEngineRandomRoutines.P_Random < 30 then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t((TEngineRandomRoutines.P_Random and 1) + AActor.info.spawnstate + 1));

  // wander around a bit
  if (AActor.flags and MF_STAND = 0) and (TEngineRandomRoutines.P_Random < 40) then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.spawnstate + 3));
end;

//==============================================================================
//
// A_Listen
//
// [STRIFE] New function
// haleyjd 09/05/10: Action routine used to strictly listen for a target.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_Listen(AActor: Pmobj_t);
var
  LSoundtarget: Pmobj_t;
begin
  AActor.threshold := 0;

  LSoundtarget := Psubsector_t(AActor.subsector).sector.soundtarget;

  if (Assigned(LSoundtarget)) and (LSoundtarget.flags and MF_SHOOTABLE <> 0) then
    if (AActor.flags and MF_ALLY) <> (LSoundtarget.flags and MF_ALLY) then
    begin
      AActor.target := LSoundtarget;

      if (AActor.flags and MF_AMBUSH = 0) or TSightRoutines.P_CheckSight(AActor, AActor.target) then
      begin
        TMobjSoundRoutines.A_SeeSound1(AActor);
        AActor.threshold := 10;
        TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
      end;
    end;
end;

//==============================================================================
// P_DoChase
//
// A_Chase
// Actor has a melee attack,
// so it tries to close as fast as possible
//
// haleyjd 09/05/10: [STRIFE] Various minor changes
//
//==============================================================================
class procedure TStrifeMonsterActions.P_DoChase(AActor: Pmobj_t; const AFast: boolean);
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
    if not Assigned(AActor.target) then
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
    if not TGameSession.FastParm then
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
    if not TGameSession.FastParm and (AActor.movecount <> 0) then
      LNomissile := true
    else if not TMonsterLocalActions.P_CheckMissileRange(AActor) then
      LNomissile := true;
    if not LNomissile then
    begin
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.missilestate));
      AActor.flags := AActor.flags or MF_JUSTATTACKED or MF_NODIALOG;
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

  // [STRIFE] Changes to active sound behavior:
  // * Significantly more frequent
  // * Acolytes have randomized wandering sounds

  // make active sound
  if (AActor.info.activesound <> 0) and (TEngineRandomRoutines.P_Random < 38) then
  begin
    if (AActor.info.activesound >= Ord(sfx_agrac1)) and
       (AActor.info.activesound <= Ord(sfx_agrac4)) then
      TSoundRoutines.S_StartSound(AActor, Ord(sfx_agrac1) + TEngineRandomRoutines.P_Random mod 4)
    else
      TMobjSoundRoutines.A_ActiveSound1(AActor);
  end;

  if AActor.strafecount > 0 then
    Dec(AActor.strafecount);
end;

//==============================================================================
//
// A_Chase
//
//==============================================================================
class procedure TMonsterBaseActions.A_Chase(AActor: Pmobj_t);
begin
  TStrifeMonsterActions.P_DoChase(AActor, false);
end;

//==============================================================================
//
// A_PeasantPunch
//
// [STRIFE] New function
// haleyjd 09/05/10: Attack used by Peasants as a one-time retaliation
// when the player or a monster injures them. Weak doesn't begin to
// describe it :P
//
//==============================================================================
class procedure TStrifeMonsterActions.A_PeasantPunch(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, 2 * (TEngineRandomRoutines.P_Random mod 5) + 2);
end;

//==============================================================================
//
// A_ReaverAttack
//
// [STRIFE] New function
// haleyjd 09/06/10: Action routine used by Reavers to fire bullets.
// Also apparently used by Inquistors, though they don't seem to use
// it too often, as they're content to blow your face off with their
// HE grenades instead.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ReaverAttack(AActor: Pmobj_t);
var
  LI: integer;
  LSlope: fixed_t;
  LT: integer;
  LShootangle: angle_t;
  LDamage: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_reavat));
  TEnemyBaseRoutines.A_FaceTarget(AActor);

  LSlope := TMapBaseRoutines.P_AimLineAttack(AActor, AActor.angle, 2048 * FRACUNIT);

  for LI := 0 to 2 do
  begin
    LT := TEngineRandomRoutines.P_Random;
    LShootangle := AActor.angle + TDelphiRoutines._SHLW(LT - TEngineRandomRoutines.P_Random, 20);
    LDamage := 3 * (TEngineRandomRoutines.P_Random and 7) + 1;

    TMapBaseRoutines.P_LineAttack(AActor, LShootangle, 2048 * FRACUNIT, LSlope, LDamage);
  end;
end;

//==============================================================================
//
// A_BulletAttack
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function for generic bullet attacks. Used by
// a lot of different characters, including Acolytes, Rebels, and Macil.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_BulletAttack(AActor: Pmobj_t);
var
  LT, LDamage: integer;
  LSlope: fixed_t;
  LShootangle: angle_t;
begin
  if not Assigned(AActor.target) then
    exit;

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_rifle));
  TEnemyBaseRoutines.A_FaceTarget(AActor);

  LSlope := TMapBaseRoutines.P_AimLineAttack(AActor, AActor.angle, 2048 * FRACUNIT);
  LT := TEngineRandomRoutines.P_Random;
  LShootangle := AActor.angle + TDelphiRoutines._SHLW(LT - TEngineRandomRoutines.P_Random, 19);
  LDamage := 3 * (TEngineRandomRoutines.P_Random mod 5 + 1);

  TMapBaseRoutines.P_LineAttack(AActor, LShootangle, 2048 * FRACUNIT, LSlope, LDamage);
end;

//==============================================================================
//
// A_CheckTargetVisible
//
// [STRIFE] New function
// haleyjd 09/06/10: Action routine which sets a thing back to its
// seestate at random, or if it cannot see its target, or its target
// is dead. Used by diverse actors.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_CheckTargetVisible(AActor: Pmobj_t);
var
  LTarget: Pmobj_t;
begin
  TEnemyBaseRoutines.A_FaceTarget(AActor);

  if TEngineRandomRoutines.P_Random >= 30 then
  begin
    LTarget := AActor.target;

    if (Assigned(LTarget)) or (LTarget.health <= 0) or not TSightRoutines.P_CheckSight(AActor, LTarget) or (TEngineRandomRoutines.P_Random < 40) then
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
  end;
end;

//==============================================================================
//
// A_SentinelAttack
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function implementing the Sentinel's laser attack
// villsa 09/06/10 implemented
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SentinelAttack(AActor: Pmobj_t);
var
  LMo, LMo2: Pmobj_t;
  LX, LY, LZ: fixed_t;
  LAn: angle_t;
  LI: integer;
begin
  LMo := TMobjRoutines.P_SpawnFacingMissile(AActor, AActor.target, Ord(MT_L_LASER));
  LAn := AActor.angle div ANGLETOFINEUNIT;

  if (LMo.momy <> 0) or (LMo.momx <> 0) then
    for LI := 8 downto 2 do
    begin
      LX := LMo.x + TEngineFixedRoutines.FixedMul(TInfoRoutines.mobjinfo[Ord(MT_L_LASER)].radius * LI, TEngineTableRoutines.finecosine[LAn]);
      LY := LMo.y + TEngineFixedRoutines.FixedMul(TInfoRoutines.mobjinfo[Ord(MT_L_LASER)].radius * LI, TEngineTableRoutines.finesine[LAn]);
      LZ := LMo.z + LI * (LMo.momz div 4);
      LMo2 := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_R_LASER));
      LMo2.target := AActor;
      LMo2.momx := LMo.momx;
      LMo2.momy := LMo.momy;
      LMo2.momz := LMo.momz;
      TMobjBaseRoutines.P_CheckMissileSpawn(LMo2);
    end;

  LMo.z := LMo.z + LMo.momz div 4;
end;

//==============================================================================
//
// A_StalkerThink
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function to drive Stalker logic.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_StalkerThink(AActor: Pmobj_t);
var
  LStatenum: statenum_t;
begin
  if AActor.flags and MF_NOGRAVITY <> 0 then
  begin
    if AActor.ceilingz - AActor.info.height <= AActor.z then
      exit;
    LStatenum := S_SPID_11; // 1020
  end
  else
    LStatenum := S_SPID_18; // 1027

  TMobjBaseRoutines.P_SetMobjState(AActor, LStatenum);
end;

//==============================================================================
//
// A_StalkerSetLook
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function to marshall transitions to the
// Stalker's spawnstate.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_StalkerSetLook(AActor: Pmobj_t);
var
  LStatenum: statenum_t;
begin
  if not Assigned(AActor) then // weird; totally unnecessary.
    exit;

  if AActor.flags and MF_NOGRAVITY <> 0 then
  begin
    if AActor.state.nextstate = S_SPID_01 then // 1010
      exit;
    LStatenum := S_SPID_01; // 1010
  end
  else
  begin
    if AActor.state.nextstate = S_SPID_02 then // 1011
      exit;
    LStatenum := S_SPID_02; // 1011
  end;

  TMobjBaseRoutines.P_SetMobjState(AActor, LStatenum);
end;

//==============================================================================
//
// A_StalkerDrop
//
// [STRIFE] New function
// haleyjd 09/06/10: Dead simple: removes NOGRAVITY status.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_StalkerDrop(AActor: Pmobj_t);
begin
  TExtraRoutines.A_NoGravity(AActor);
end;

//==============================================================================
//
// A_StalkerScratch
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function for Stalker's attack.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_StalkerScratch(AActor: Pmobj_t);
begin
  if AActor.flags and MF_NOGRAVITY <> 0 then
  begin
    // Drop him down before he can attack
    TMobjBaseRoutines.P_SetMobjState(AActor, S_SPID_11); // 1020
    exit;
  end;

  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, 2 * (TEngineRandomRoutines.P_Random mod 8) + 2);
end;

//==============================================================================
//
// A_FloatWeave
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function which is responsible for floating
// actors' constant upward and downward movement. Probably a really bad
// idea in retrospect given how dodgy the 3D clipping implementation is.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_FloatWeave(AActor: Pmobj_t);
var
  LZ, LHeight: fixed_t;
begin
  if AActor.threshold <> 0 then
    exit;

  if AActor.flags and MF_INFLOAT <> 0 then
    exit;

  LHeight := AActor.info.height;         // v2
  LZ := AActor.floorz + 96 * FRACUNIT; // v1

  if LZ > AActor.ceilingz - LHeight - 16 * FRACUNIT then
    LZ := AActor.ceilingz - LHeight - 16 * FRACUNIT;

  if LZ >= AActor.z then
    AActor.momz := AActor.momz + FRACUNIT
  else
    AActor.momz := AActor.momz - FRACUNIT;

  if LZ = AActor.z then
    AActor.threshold := 4
  else
    AActor.threshold := 8;
end;

//==============================================================================
//
// A_RobotMelee
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function for Reaver and Templar melee attacks.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_RobotMelee(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_revbld));
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, 3 * (TEngineRandomRoutines.P_Random mod 8 + 1));
  end;
end;

//==============================================================================
//
// A_TemplarMauler
//
// [STRIFE] New function
// haleyjd 09/06/10: Exactly what it sounds like. Kicks your ass.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_TemplarMauler(AActor: Pmobj_t);
var
  LI, LT: integer;
  LAngle, LBangle: angle_t;
  LDamage: integer;
  LSlope: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_pgrdat));
  TEnemyBaseRoutines.A_FaceTarget(AActor);
  LBangle := AActor.angle;
  LSlope := TMapBaseRoutines.P_AimLineAttack(AActor, LBangle, 2048 * FRACUNIT);

  for LI := 1 to 9 do
  begin
    // haleyjd 09/06/10: Very carefully preserved order of P_Random calls
    LDamage := (TEngineRandomRoutines.P_Random and 4) * 2;
    LT := TEngineRandomRoutines.P_Random;
    LAngle := LBangle + TDelphiRoutines._SHLW(LT - TEngineRandomRoutines.P_Random, 19);
    LT := TEngineRandomRoutines.P_Random;
    LSlope := (LT - TEngineRandomRoutines.P_Random) * 32 + LSlope;
    TMapBaseRoutines.P_LineAttack(AActor, LAngle, 2112 * FRACUNIT, LSlope, LDamage);
  end;
end;

//==============================================================================
//
// A_CrusaderAttack
//
// villsa [STRIFE] new codepointer
// 09/06/10: Action function for the Crusader's Flamethrower.
// Very similar to the player's flamethrower, seeing how it was ripped
// off a Crusader by the Rat People ;)
//
//==============================================================================
class procedure TStrifeMonsterActions.A_CrusaderAttack(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  AActor.z := AActor.z + (8 * FRACUNIT);

  if TMonsterLocalActions.P_CheckRobotRange(AActor) then
  begin
    TEnemyBaseRoutines.A_FaceTarget(AActor);
    AActor.angle := AActor.angle - (ANG90 div 8);
    TMobjRoutines.P_SpawnFacingMissile(AActor, AActor.target, Ord(MT_C_FLAME));
  end
  else if TMonsterLocalActions.P_CheckMissileRange(AActor) then
  begin
    TEnemyBaseRoutines.A_FaceTarget(AActor);
    AActor.z := AActor.z + (16 * FRACUNIT);
    TMobjRoutines.P_SpawnFacingMissile(AActor, AActor.target, Ord(MT_C_MISSILE));

    AActor.angle := AActor.angle - (ANG45 div 32);
    AActor.z := AActor.z - (16 * FRACUNIT);
    TMobjRoutines.P_SpawnFacingMissile(AActor, AActor.target, Ord(MT_C_MISSILE));

    AActor.angle := AActor.angle + (ANG45 div 16);
    TMobjRoutines.P_SpawnFacingMissile(AActor, AActor.target, Ord(MT_C_MISSILE));

    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
    AActor.reactiontime := AActor.reactiontime + 15;
  end
  else
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));

  AActor.z := AActor.z - (8 * FRACUNIT);
end;

//==============================================================================
//
// A_CrusaderLeft
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_CrusaderLeft(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
   AActor.angle := AActor.angle + (ANG90 div 16);
   LMo := TMobjRoutines.P_SpawnFacingMissile(AActor, AActor.target, Ord(MT_C_FLAME));
   LMo.momz := FRACUNIT;
   LMo.z := LMo.z + (16 * FRACUNIT);
end;

//==============================================================================
//
// A_CrusaderRight
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_CrusaderRight(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  AActor.angle := AActor.angle - (ANG90 div 16);
  LMo := TMobjRoutines.P_SpawnFacingMissile(AActor, AActor.target, Ord(MT_C_FLAME));
  LMo.momz := FRACUNIT;
  LMo.z := LMo.z + (16 * FRACUNIT);
end;

//==============================================================================
//
// A_CheckTargetVisible2
//
// [STRIFE] New function
// haleyjd 09/06/10: Mostly the same as CheckTargetVisible, except without
// the randomness.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_CheckTargetVisible2(AActor: Pmobj_t);
begin
  if (not Assigned(AActor.target)) or (AActor.target.health <= 0) or
     not TSightRoutines.P_CheckSight(AActor, AActor.target) then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
end;

//==============================================================================
//
// A_InqFlyCheck
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function to check if an Inquisitor wishes
// to take to flight.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_InqFlyCheck(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);

  // if not in "robot" range, shoot grenades.
  if not TMonsterLocalActions.P_CheckRobotRange(AActor) then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_ROB3_14); // 1061

  if AActor.z <> AActor.target.z then
    // Take off all zig!
    if AActor.z + AActor.height + 54 * FRACUNIT < AActor.ceilingz then
      TMobjBaseRoutines.P_SetMobjState(AActor, S_ROB3_17); // 1064
end;

//==============================================================================
//
// A_InqGrenade
//
// villsa [STRIFE] new codepointer
// 09/06/10: Inquisitor grenade attack action routine.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_InqGrenade(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);

  AActor.z := AActor.z + MAXRADIUS;

  // grenade 1
  AActor.angle := AActor.angle - (ANG45 div 32);
  LMo := TMobjRoutines.P_SpawnFacingMissile(AActor, AActor.target, Ord(MT_INQGRENADE));
  LMo.momz := LMo.momz + (9 * FRACUNIT);

  // grenade 2
  AActor.angle := AActor.angle + (ANG45 div 16);
  LMo := TMobjRoutines.P_SpawnFacingMissile(AActor, AActor.target, Ord(MT_INQGRENADE));
  LMo.momz := LMo.momz + (16 * FRACUNIT);

  AActor.z := AActor.z - MAXRADIUS;
end;

//==============================================================================
//
// A_InqTakeOff
//
// [STRIFE] New function
// haleyjd 09/06/10: Makes an Inquisitor start flying.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_InqTakeOff(AActor: Pmobj_t);
var
  LAn: angle_t;
  LSpeed, LDist: fixed_t;
begin
  if not Assigned(AActor.target) then
    exit;

  LSpeed := AActor.info.speed * (2 * FRACUNIT div 3);

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_inqjmp));

  AActor.z := AActor.z + 64 * FRACUNIT;

  TEnemyBaseRoutines.A_FaceTarget(AActor);

  LAn := AActor.angle div ANGLETOFINEUNIT;

  AActor.momx := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAn], LSpeed);
  AActor.momy := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAn], LSpeed);

  LDist := TMapUtilRoutines.P_AproxDistance(AActor.target.x - AActor.x,
                          AActor.target.y - AActor.y);

  LDist := LDist div LSpeed;
  if LDist < 1 then
    LDist := 1;

  AActor.momz := (AActor.target.z - AActor.z) div LDist;
  AActor.reactiontime := 60;
  TExtraRoutines.A_NoGravity(AActor);
end;

// A_InqFly
//
// [STRIFE] New function
// haleyjd 09/06/10: Handles an Inquisitor in flight.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_InqFly(AActor: Pmobj_t);
begin
  if TTickState.LevelTime and 7 = 0 then
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_inqjmp));

  dec(AActor.reactiontime);
  if (AActor.reactiontime < 0) or (AActor.momx = 0) or (AActor.momy = 0) or
     (AActor.z <= AActor.floorz) then
  begin
    // Come in for a landing.
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
    AActor.reactiontime := 0;
    TExtraRoutines.A_Gravity(AActor);
  end;
end;

//==============================================================================
//
// A_FireSigilWeapon
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function for the Entity's attack.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_FireSigilWeapon(AActor: Pmobj_t);
var
  LChoice: integer;
begin
  LChoice := TEngineRandomRoutines.P_Random mod 5;

  // STRIFE-TODO: Needs verification. This switch is just weird.
  case LChoice of
    0: A_ProgrammerAttack(AActor);
    2: A_FireSigilEOffshoot(AActor);
    3: A_SpectreCAttack(AActor);
    4: A_SpectreDAttack(AActor);
  end;
{    5: // BUG: never used? wtf were they thinking?
        A_SpectreEAttack(actor);}
end;

//==============================================================================
//
// A_ProgrammerAttack
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function for the Programmer's main
// attack; equivalent to the player's first Sigil.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ProgrammerAttack(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if not Assigned(AActor.target) then
    exit;

  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.target.x, AActor.target.y, ONFLOORZ, Ord(MT_SIGIL_A_GROUND));
  LMo.threshold := 25;
  LMo.target := AActor;
  LMo.health := -2;
  LMo.tracer := AActor.target;
end;

//==============================================================================
//
// A_Sigil_A_Action
//
// [STRIFE] New function
// haleyjd 09/06/10: Called by MT_SIGIL_A_GROUND to zot anyone nearby with
// corny looking lightning bolts.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_Sigil_A_Action(AActor: Pmobj_t);
var
  LT, LX, LY, L_type: integer;
  LMo: Pmobj_t;
begin
  if AActor.threshold > 0 then
    dec(AActor.threshold);

  LT := TEngineRandomRoutines.P_Random;
  AActor.momx := AActor.momx + ((LT and 3) - (TEngineRandomRoutines.P_Random and 3)) * FRACUNIT;
  LT := TEngineRandomRoutines.P_Random;
  AActor.momy := AActor.momy + ((LT and 3) - (TEngineRandomRoutines.P_Random and 3)) * FRACUNIT;

  LT := TEngineRandomRoutines.P_Random;
  LX := 50 * FRACUNIT * ((LT and 3) - (TEngineRandomRoutines.P_Random and 3)) + AActor.x;
  LT := TEngineRandomRoutines.P_Random;
  LY := 50 * FRACUNIT * ((LT and 3) - (TEngineRandomRoutines.P_Random and 3)) + AActor.y;

  if AActor.threshold <= 25 then
    L_type := Ord(MT_SIGIL_A_ZAP_LEFT)
  else
    L_type := Ord(MT_SIGIL_A_ZAP_RIGHT);

  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, ONCEILINGZ, L_type);
  LMo.momz := -18 * FRACUNIT;
  LMo.target := AActor.target;
  LMo.health := AActor.health;

  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y,  ONCEILINGZ, Ord(MT_SIGIL_A_ZAP_RIGHT));
  LMo.momz := -18 * FRACUNIT;
  LMo.target := AActor.target;
  LMo.health := AActor.health;
end;

//==============================================================================
//
// A_SpectreEAttack
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function for the Loremaster's Spectre.
// Equivalent to the player's final Sigil attack.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpectreEAttack(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if not Assigned(AActor.target) then
    exit;

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_SIGIL_SE_SHOT));
  LMo.health := -2;
end;

//==============================================================================
//
// A_SpectreCAttack
//
// villsa [STRIFE] new codepointer
// 09/06/10: Action routine for the Oracle's Spectre. Equivalent to the player's
// third Sigil attack.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpectreCAttack(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LI: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + (32 * FRACUNIT), Ord(MT_SIGIL_A_ZAP_RIGHT));
  LMo.momz := -18 * FRACUNIT;
  LMo.target := AActor;
  LMo.health := -2;
  LMo.tracer := AActor.target;

  AActor.angle := AActor.angle - ANG90;
  for LI := 0 to 19 do
  begin
    AActor.angle := AActor.angle + (ANG90 div 10);
    LMo := TMobjRoutines.P_SpawnMortar(AActor, Ord(MT_SIGIL_C_SHOT));
    LMo.health := -2;
    LMo.z := AActor.z + (32 * FRACUNIT);
  end;
  AActor.angle := AActor.angle - ANG90;
end;

//==============================================================================
//
// A_AlertSpectreC
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function called by the Oracle when it is
// killed. Finds an MT_SPECTRE_C anywhere on the map and awakens it.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_AlertSpectreC(AActor: Pmobj_t);
var
  LTh: Pthinker_t;
  LMo: Pmobj_t;
begin
  LTh := TTickState.ThinkerCap.next;
  while LTh <> @TTickState.ThinkerCap do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LTh);
      if LMo._type = Ord(MT_SPECTRE_C) then
      begin
         // haleyjd 20140817: [SVE] Fix ghost spectre bug
        if TGameRoutines.G_NeedsCompatibilityMode or (LMo.health > 0) then
        begin
          TMobjBaseRoutines.P_SetMobjState(LMo, statenum_t(LMo.info.seestate));
          LMo.target := AActor.target;
        end;
        exit;
      end;
    end;
    LTh := LTh.next;
  end;
end;

//==============================================================================
//
// A_Sigil_E_Action
//
// villsa [STRIFE] new codepointer
// 09/06/10: Action routine for Sigil "E" shots. Spawns the room-filling
// lightning bolts that seem to often do almost nothing.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_Sigil_E_Action(AActor: Pmobj_t);
begin
  AActor.angle := AActor.angle + ANG90;
  TMobjRoutines.P_SpawnMortar(AActor, Ord(MT_SIGIL_E_OFFSHOOT));

  AActor.angle := AActor.angle - ANG180;
  TMobjRoutines.P_SpawnMortar(AActor, Ord(MT_SIGIL_E_OFFSHOOT));

  AActor.angle := AActor.angle + ANG90;
  TMobjRoutines.P_SpawnMortar(AActor, Ord(MT_SIGIL_E_OFFSHOOT));
end;

//==============================================================================
//
// A_SigilTrail
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SigilTrail(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x - AActor.momx,
                    AActor.y - AActor.momy,
                    AActor.z, Ord(MT_SIGIL_TRAIL));

  LMo.angle := AActor.angle;
  LMo.health := AActor.health;
end;

//==============================================================================
//
// A_SpectreDAttack
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function for Macil's Spectre.
// Equivalent of the player's fourth Sigil attack.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpectreDAttack(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if not Assigned(AActor.target) then
    exit;

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_SIGIL_SD_SHOT));
  LMo.health := -2;
  LMo.tracer := AActor.target;
end;

//==============================================================================
//
// A_FireSigilEOffshoot
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function to fire part of a Sigil E
// attack. Used at least by the Entity.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_FireSigilEOffshoot(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if not Assigned(AActor.target) then
    exit;

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_SIGIL_E_OFFSHOOT));
  LMo.health := -2;
end;

//==============================================================================
//
// A_ShadowOff
//
// villsa [STRIFE] new codepointer
// 09/06/10: Disables SHADOW and MVIS flags.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ShadowOff(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not (MF_SHADOW or MF_MVIS);
end;

//==============================================================================
//
// A_ModifyVisibility
//
// villsa [STRIFE] new codepointer
// 09/06/10: Turns on SHADOW, and turns off MVIS.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ModifyVisibility(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_SHADOW;
  AActor.flags := AActor.flags and not MF_MVIS;
end;

//==============================================================================
//
// A_ShadowOn
//
// villsa [STRIFE] new codepointer
// 09/06/10: Turns on SHADOW and MVIS.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ShadowOn(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or (MF_SHADOW or MF_MVIS);
end;

//==============================================================================
//
// A_SetTLOptions
//
// villsa [STRIFE] new codepointer
// 09/06/10: Sets SHADOW and/or MVIS based on the thing's spawnpoint options.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SetTLOptions(AActor: Pmobj_t);
begin
  if AActor.spawnpoint.options and MTF_TRANSLUCENT <> 0 then
    AActor.flags := AActor.flags or MF_SHADOW;
  if AActor.spawnpoint.options and MTF_MVIS <> 0 then
    AActor.flags := AActor.flags or MF_MVIS;
end;

//==============================================================================
//
// A_BossMeleeAtk
//
// villsa [STRIFE] new codepointer
// 09/06/10: Gratuitous melee attack used by multiple boss characters,
// just for the sake of having one. It's not like anybody in their right
// mind would get close to any of the maniacs that use this ;)
//
//==============================================================================
class procedure TStrifeMonsterActions.A_BossMeleeAtk(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, 10 * (TEngineRandomRoutines.P_Random and 9));
end;

//==============================================================================
//
// A_BishopAttack
//
// villsa [STRIFE] new codepointer
// 09/06/10: Bishop's homing missile attack.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_BishopAttack(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if not Assigned(AActor.target) then
    exit;

  AActor.z := AActor.z + MAXRADIUS;

  LMo := TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_SEEKMISSILE));
  LMo.tracer := AActor.target;

  AActor.z := AActor.z - MAXRADIUS;
end;

//==============================================================================
//
// A_FireHookShot
//
// villsa [STRIFE] new codepointer
// 09/06/10: Action function for the Loremaster's hookshot attack.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_FireHookShot(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  TMobjBaseRoutines.P_SpawnMissile(AActor, AActor.target, Ord(MT_HOOKSHOT));
end;

//==============================================================================
//
// A_FireChainShot
//
// villsa [STRIFE] new codepointer
// 09/06/10: Action function for the hookshot projectile. Spawns echoes
// to create a chain-like appearance.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_FireChainShot(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_tend));

  TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_CHAINSHOT)); // haleyjd: fixed type

  TMobjBaseRoutines.P_SpawnMobj(AActor.x - (AActor.momx div 2),
              AActor.y - (AActor.momy div 2),
              AActor.z, Ord(MT_CHAINSHOT));

  TMobjBaseRoutines.P_SpawnMobj(AActor.x - AActor.momx,
              AActor.y - AActor.momy,
              AActor.z, Ord(MT_CHAINSHOT));
end;

//==============================================================================
//
// A_MissileSmoke
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_MissileSmoke(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_rflite));
  TMobjBaseRoutines.P_SpawnPuff(AActor.x, AActor.y, AActor.z);
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x - AActor.momx,
                    AActor.y - AActor.momy,
                    AActor.z, Ord(MT_MISSILESMOKE));

  LMo.momz := FRACUNIT;
end;

//==============================================================================
//
// A_SpawnSparkPuff
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnSparkPuff(AActor: Pmobj_t);
var
  LR: integer;
  LMo: Pmobj_t;
  LX, LY: fixed_t;
begin
  LR := TEngineRandomRoutines.P_Random;
  LX := (10 * FRACUNIT) * ((LR and 3) - (TEngineRandomRoutines.P_Random and 3)) + AActor.x;
  LR := TEngineRandomRoutines.P_Random;
  LY := (10 * FRACUNIT) * ((LR and 3) - (TEngineRandomRoutines.P_Random and 3)) + AActor.y;

  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, AActor.z, Ord(MT_SPARKPUFF));
  TMobjBaseRoutines.P_SetMobjState(LMo, S_BNG4_01); // 199
  LMo.momz := FRACUNIT;
end;

//==============================================================================
//
// A_ProgrammerMelee
//
// villsa [STRIFE] new codepointer
// 09/08/10: Melee attack for the Programmer.
// haleyjd - fixed damage formula
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ProgrammerMelee(AActor: Pmobj_t);
var
  LDamage: integer;
begin
  if not Assigned(AActor.target) then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(AActor);
  if TMonsterBaseActions.P_CheckMeleeRange(AActor) then
  begin
    LDamage := 6 * (TEngineRandomRoutines.P_Random mod 10 + 1);

    TSoundRoutines.S_StartSound(AActor, Ord(sfx_mtalht));
    TInteractionRoutines.P_DamageMobj(AActor.target, AActor, AActor, LDamage);
  end;
end;

const
  TRACEANGLE = $E000000;  // villsa [STRIFE] changed from 0xC000000 to 0xE000000

//==============================================================================
//
// A_Tracer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_Tracer(AActor: Pmobj_t);
var
  LExact: angle_t;
  LDist: fixed_t;
  LSlope: fixed_t;
  LDest: Pmobj_t;
begin
  // adjust direction
  LDest := AActor.tracer;

  if (not Assigned(LDest)) or (LDest.health <= 0) then
    exit;

  // change angle
  LExact := TRendererMain.R_PointToAngle2(AActor.x, AActor.y, LDest.x, LDest.y);

  if LExact <> AActor.angle then
  begin
    if LExact - AActor.angle <= ANG180 then
    begin
      AActor.angle := AActor.angle + TRACEANGLE;
      if LExact - AActor.angle > ANG180 then
        AActor.angle := LExact;
    end
    else
    begin
      AActor.angle := AActor.angle - TRACEANGLE;
      if LExact - AActor.angle < ANG180 then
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
// A_Scream
//
//==============================================================================
class procedure TMonsterBaseActions.A_Scream(AActor: Pmobj_t);
begin
  TMobjSoundRoutines.A_DeathSound1(AActor);
end;

//==============================================================================
//
// A_XScream
//
//==============================================================================
class procedure TStrifeMonsterActions.A_XScream(AActor: Pmobj_t);
begin
  if AActor.flags and MF_NOBLOOD <> 0 then
  begin
    if AActor.info.deathsound <> 0 then
      TMobjSoundRoutines.A_DeathSound1(AActor);
    exit;
  end;

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_slop));
end;

//==============================================================================
//
// A_Pain
//
// villsa [STRIFE]
// * Play random peasant sounds; otherwise play painsound directly
//
// JVAL: adjusted for MF_EX_RANDOMPAINSOUND flag
//
//==============================================================================
class procedure TStrifeMonsterActions.A_Pain(AActor: Pmobj_t);
var
  LSound: integer;
begin
  LSound := AActor.info.painsound;

  if (LSound >= Ord(sfx_pespna)) and (LSound <= Ord(sfx_pespnd)) then
  begin
    LSound := Ord(sfx_pespna) + (TEngineRandomRoutines.P_Random mod 4);
    if AActor.flags2_ex and MF2_EX_FULLVOLPAIN <> 0 then
     TSoundRoutines.S_StartSound(nil, LSound)
    else
     TSoundRoutines.S_StartSound(AActor, LSound);
    exit;
  end;

  TMobjSoundRoutines.A_PainSound1(AActor);
end;

//==============================================================================
//
// A_PeasantCrash
//
// villsa [STRIFE] new codepointer
// 09/08/10: Called from Peasant's "crash" state (not to be confused with
// Heretic crash states), which is invoked when the Peasant has taken
// critical but sub-fatal damage. It will "bleed out" the rest of its
// health by calling this function repeatedly.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_PeasantCrash(AActor: Pmobj_t);
begin
  // Set NODIALOG, because you probably wouldn't feel like talking either
  // if somebody just stabbed you in the gut with a punch dagger...
  AActor.flags := AActor.flags or MF_NODIALOG;

  if TEngineRandomRoutines.P_Random mod 5 = 0 then
  begin
    A_Pain(AActor);  // inlined in asm
    dec(AActor.health);
  end;

  if AActor.health <= 0 then
    TInterRoutines.P_KillMobj(AActor.target, AActor);
end;

//==============================================================================
//
// A_HideZombie
//
// villsa [STRIFE] new codepointer
// Used by the "Becoming" Acolytes on the Loremaster's level.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_HideZombie(AActor: Pmobj_t);
var
  LJunk: line_t;
begin
  LJunk.tag := 999;
  TDoorRoutines.EV_DoDoor(@LJunk, vld_blazeClose);

  if Assigned(AActor.target) then
    if Assigned(AActor.target.player) then
      TEnemyBaseRoutines.P_NoiseAlert(AActor.target, AActor); // inlined in asm
end;

//==============================================================================
//
// A_MerchantPain
//
// villsa [STRIFE] new codepointer
// 09/08/10: Pain pointer for merchant characters. They close up shop for
// a while and set off the alarm.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_MerchantPain(AActor: Pmobj_t);
var
  LJunk: line_t;
begin
  LJunk.tag := 999;
  TDoorRoutines.EV_DoDoor(@LJunk, vld_shopClose);

  if Assigned(AActor.target) then
    if Assigned(AActor.target.player) then
      TEnemyBaseRoutines.P_NoiseAlert(AActor.target, AActor); // inlined in asm
end;

//==============================================================================
//
// A_ProgrammerDie
//
// villsa [STRIFE] new codepointer
// 09/08/10: Action routine for the Programmer's grisly death. Spawns the
// separate mechanical base object and sends it flying off in some random
// direction.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ProgrammerDie(AActor: Pmobj_t);
var
  LR: integer;
  LAn: angle_t;
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 24 * FRACUNIT, Ord(MT_PROGRAMMERBASE));

  // haleyjd 20110223: fix add w/ANG180
  LR := TEngineRandomRoutines.P_Random;
  LAn := TDelphiRoutines._SHLW(LR - TEngineRandomRoutines.P_Random, 22) + AActor.angle + ANG180;
  LMo.angle := LAn;

  TCommonMovementActions.P_ThrustMobj(LMo, LAn, LMo.info.speed);  // inlined in asm

  LMo.momz := TEngineRandomRoutines.P_Random * 512;
end;

//==============================================================================
//
// A_InqTossArm
//
// villsa [STRIFE] new codepointer
// 09/08/10: Inquisitor death action. Spawns an arm and tosses it.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_InqTossArm(AActor: Pmobj_t);
var
  LR: integer;
  LAn: angle_t;
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + (24 * FRACUNIT), Ord(MT_INQARM));

  LR := TEngineRandomRoutines.P_Random;
  LAn := TDelphiRoutines._SHLW(LR - TEngineRandomRoutines.P_Random, 22) + AActor.angle - ANG90;
  LMo.angle := LAn;

  TCommonMovementActions.P_ThrustMobj(LMo, LAn, LMo.info.speed);  // inlined in asm

  LMo.momz := TEngineRandomRoutines.P_Random * 1024;
end;

//==============================================================================
//
// A_SpawnSpectreA
//
// villsa [STRIFE] new codepointer (unused)
// 09/08/10: Spawns Spectre A. Or would, if anything actually used this.
// This is evidence that the Programmer's spectre, which appears in the
// Catacombs in the final version, was originally meant to be spawned
// after his death.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnSpectreA(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_SPECTRE_A));
  LMo.momz := TEngineRandomRoutines.P_Random * 512;
end;

//==============================================================================
//
// A_SpawnSpectreB
//
// villsa [STRIFE] new codepointer
// 09/08/10: Action function to spawn the Bishop's spectre.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnSpectreB(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_SPECTRE_B));
  LMo.momz := TEngineRandomRoutines.P_Random * 512;
end;

//==============================================================================
//
// A_SpawnSpectreC
//
// villsa [STRIFE] new codepointer (unused)
// 09/08/10: Action function to spawn the Oracle's spectre. Also
// unused, because the Oracle's spectre is already present on the
// map and is awakened on his death. Also left over from the
// unreleased beta (and demo) versions.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnSpectreC(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_SPECTRE_C));
  LMo.momz := TEngineRandomRoutines.P_Random * 512;
end;

//==============================================================================
//
// A_SpawnSpectreD
//
// villsa [STRIFE] new codepointer
// 09/08/10: Action function to spawn Macil's Spectre.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnSpectreD(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_SPECTRE_D));
  LMo.momz := TEngineRandomRoutines.P_Random * 512;
end;

//==============================================================================
//
// A_SpawnSpectreE
//
// villsa [STRIFE] new codepointer
// 09/08/10: Action function to spawn the Loremaster's Spectre.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnSpectreE(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_SPECTRE_E));
  LMo.momz := TEngineRandomRoutines.P_Random * 512;
end;

// [STRIFE] New statics - Remember the Entity's spawning position.

//==============================================================================
//
// A_SpawnEntity
//
// villsa [STRIFE] new codepointer
// 09/08/10: You will fall on your knees before the True God, the One Light.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnEntity(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 70 * FRACUNIT, Ord(MT_ENTITY));
  LMo.momz := 5 * FRACUNIT;

  TMonsterLocalActions.entity_pos_x := LMo.x;
  TMonsterLocalActions.entity_pos_y := LMo.y;
  TMonsterLocalActions.entity_pos_z := LMo.z;
end;

//==============================================================================
//
// A_EntityDeath
//
// [STRIFE]
// haleyjd 09/08/10: The death of the Entity's spectre brings forth
// three subentities, which are significantly less dangerous on their
// own but threatening together.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_EntityDeath(AActor: Pmobj_t);
var
  LSubentity: Pmobj_t;
  LAn: angle_t;
  LDist: fixed_t;
begin
  LDist := 2 * TInfoRoutines.mobjinfo[Ord(MT_SUBENTITY)].radius;

  // Subentity One
  LAn := AActor.angle div ANGLETOFINEUNIT;
  LSubentity := TMobjBaseRoutines.P_SpawnMobj(TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAn], LDist) + TMonsterLocalActions.entity_pos_x,
                           TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAn], LDist) + TMonsterLocalActions.entity_pos_y,
                           TMonsterLocalActions.entity_pos_z, Ord(MT_SUBENTITY));
  LSubentity.target := AActor.target;
  TEnemyBaseRoutines.A_FaceTarget(LSubentity);
  TCommonMovementActions.P_ThrustMobj(LSubentity, LSubentity.angle, 5120000);

  // Subentity Two
  LAn := (AActor.angle + ANG90) div ANGLETOFINEUNIT;
  LSubentity := TMobjBaseRoutines.P_SpawnMobj(TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAn], LDist) + TMonsterLocalActions.entity_pos_x,
                           TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAn], LDist) + TMonsterLocalActions.entity_pos_y,
                            TMonsterLocalActions.entity_pos_z, Ord(MT_SUBENTITY));
  LSubentity.target := AActor.target;
  TCommonMovementActions.P_ThrustMobj(LSubentity, AActor.angle + ANG90, 4);
  TEnemyBaseRoutines.A_FaceTarget(LSubentity);

  // Subentity Three
  LAn := (AActor.angle - ANG90) div ANGLETOFINEUNIT;
  LSubentity := TMobjBaseRoutines.P_SpawnMobj(TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAn], LDist) + TMonsterLocalActions.entity_pos_x,
                           TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAn], LDist) + TMonsterLocalActions.entity_pos_y,
                           TMonsterLocalActions.entity_pos_z, Ord(MT_SUBENTITY));
  LSubentity.target := AActor.target;
  TCommonMovementActions.P_ThrustMobj(LSubentity, AActor.angle - ANG90, 4);
  TEnemyBaseRoutines.A_FaceTarget(LSubentity);
end;

//==============================================================================
//
// A_SpawnZombie
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnZombie(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_ZOMBIE));
end;

//==============================================================================
//
// A_ZombieInSpecialSector
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ZombieInSpecialSector(AActor: Pmobj_t);
var
  LSector: Psector_t;
  LForce: fixed_t;
  LAngle: angle_t;
  LTagval: integer;
begin
  LSector := Psubsector_t(AActor.subsector).sector;
  if AActor.z <> LSector.floorheight then
    exit;

  if LSector.special <= 15 then
    TInteractionRoutines.P_DamageMobj(AActor, nil, nil, 999)
  else if LSector.special = 18 then
  begin
    LTagval := LSector.tag - 100;
    LForce := (LTagval mod 10) * 4096;
    LAngle := TDelphiRoutines._SHLW(LTagval div 10, 29);
    TCommonMovementActions.P_ThrustMobj(AActor, LAngle, LForce);  // inlined in asm
  end;
end;

//==============================================================================
//
// A_CrystalExplode
//
// villsa [STRIFE] new codepointer
// Throws out debris from the Power Crystal and sets its sector floorheight
// to the lowest surrounding floor (this is maybe the only time a direct
// level-changing action is done by an object in this fashion in any of
// the DOOM engine games... they usually call a line special instead)
//
//==============================================================================
class procedure TStrifeMonsterActions.A_CrystalExplode(AActor: Pmobj_t);
var
  LSector: Psector_t;
  LRubble: Pmobj_t;
  LI, LR: integer;
begin
  LSector := Psubsector_t(AActor.subsector).sector;
  LSector.lightlevel := 0;
  LSector.floorheight := TSpecBaseRoutines.P_FindLowestFloorSurrounding(LSector);

  // spawn rubble
  for LI := 0 to 7 do
  begin
    LRubble := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_RUBBLE1) + LI);
    LR := TEngineRandomRoutines.P_Random;
    LRubble.momx := ((LR and $0f) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
    LR := TEngineRandomRoutines.P_Random;
    LRubble.momy := ((LR and 7) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
    LRubble.momz := ((TEngineRandomRoutines.P_Random and 3) + 7) * FRACUNIT;
  end;
end;

//==============================================================================
//
// P_FreePrisoners
//
// haleyjd 09/08/10: [STRIFE] New function
// * Called when the prisoners get freed, obviously. Gives a
//   message and awards quest token 13.
//
//==============================================================================
class procedure TStrifeMonsterActions.P_FreePrisoners;
var
  LI: integer;
  LMsg: string;
begin
  LMsg := TDehMainRoutines.DEH_GetString('You''ve freed the prisoners!');

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[LI], Ord(SPR_TOKN), MT_TOKEN_QUEST13);
    TGameSession.Players[LI]._message := ShortString(LMsg);
  end;
end;

//==============================================================================
//
// P_DestroyConverter
//
// haleyjd 09/08/10: [STRIFE] New function
// * Called when the converter is shut down in the factory.
//   Gives several items and a message.
//
//==============================================================================
class procedure TStrifeMonsterActions.P_DestroyConverter;
var
  LI: integer;
  LMsg: string;
begin
  LMsg := TDehMainRoutines.DEH_GetString('You''ve destroyed the Converter!');

  for LI := 0 to MAXPLAYERS - 1 do
  begin
    TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[LI], Ord(SPR_TOKN), MT_TOKEN_QUEST25);
    TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[LI], Ord(SPR_TOKN), MT_TOKEN_STAMINA);
    TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[LI], Ord(SPR_TOKN), MT_TOKEN_NEW_ACCURACY);
    TGameSession.Players[LI]._message := ShortString(LMsg);
  end;
end;

//==============================================================================
//
// A_QuestMsg
//
// villsa [STRIFE] new codepointer
// Displays text based on quest item's name
// Quest item is based on actor's speed
//
//==============================================================================
class procedure TStrifeMonsterActions.A_QuestMsg(AActor: Pmobj_t);
var
  LName: string;
  LI: integer;
  LQuest: Cardinal;
begin
  // get name
  LName := TDehMainRoutines.DEH_GetString(TInfoRoutines.mobjinfo[Ord(MT_TOKEN_QUEST1) - 1 + AActor.info.speed].name2);

  // give quest and display message to players
  LQuest := TDelphiRoutines._SHLW(1, AActor.info.speed - 1);
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    TGameSession.Players[LI]._message := ShortString(LName);
    TGameSession.Players[LI].questflags := TGameSession.Players[LI].questflags or LQuest;
  end;
end;

//==============================================================================
//
// A_ExtraLightOff
//
// villsa [STRIFE] new codepointer
// 09/08/10: Called by the Power Crystal to turn off the extended
// flash of light caused by its explosion.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ExtraLightOff(AActor: Pmobj_t);
var
  LP: Pplayer_t;
begin
  if not Assigned(AActor.target) then
    exit;

  LP := AActor.target.player;
  if not Assigned(LP) then
    exit;

  LP.extralight := 0;
end;

//==============================================================================
//
// A_CrystalRadiusAtk
//
// villsa [STRIFE] new codepointer
// 09/08/10: Called by the power crystal when it dies.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_CrystalRadiusAtk(AActor: Pmobj_t);
var
  LP: Pplayer_t;
begin
  TMapBaseRoutines.P_RadiusAttack(AActor, AActor.target, 512);

  if not Assigned(AActor.target) then
    exit;

  LP := AActor.target.player;
  if not Assigned(LP) then
    exit;

  // set extralight to 5 for near full-bright
  LP.extralight := 5;
end;

//==============================================================================
// P_DeathExplode
//
// A_DeathExplode5
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TMonsterLocalActions.P_DeathExplode(AActor: Pmobj_t; ADamage: integer);
begin
  TMapBaseRoutines.P_RadiusAttack(AActor, AActor.target, ADamage);
  if Assigned(AActor.target) then
    if Assigned(AActor.target.player) then
      TEnemyBaseRoutines.P_NoiseAlert(AActor.target, AActor);
end;

//==============================================================================
//
// A_DeathExplode5
//
//==============================================================================
class procedure TStrifeMonsterActions.A_DeathExplode5(AActor: Pmobj_t);
begin
  TMonsterLocalActions.P_DeathExplode(AActor, 192);
end;

//==============================================================================
//
// A_DeathExplode1
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_DeathExplode1(AActor: Pmobj_t);
begin
  TMonsterLocalActions.P_DeathExplode(AActor, 128);
end;

//==============================================================================
//
// A_DeathExplode2
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_DeathExplode2(AActor: Pmobj_t);
begin
  TMonsterLocalActions.P_DeathExplode(AActor, 64);
end;

//==============================================================================
//
// A_DeathExplode3
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_DeathExplode3(AActor: Pmobj_t);
begin
  TMonsterLocalActions.P_DeathExplode(AActor, 32);
end;

//==============================================================================
//
// A_RaiseAlarm
//
// villsa [STRIFE] new codepointer
// 09/08/10: Set off the infamous alarm. This is just a noise alert.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_RaiseAlarm(AActor: Pmobj_t);
begin
  if Assigned(AActor.target) then
    if Assigned(AActor.target.player) then
      TEnemyBaseRoutines.P_NoiseAlert(AActor.target, AActor); // inlined in asm
end;

//==============================================================================
//
// A_MissileTick
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_MissileTick(AActor: Pmobj_t);
begin
  dec(AActor.reactiontime);
  if AActor.reactiontime <= 0 then
  begin
    TMobjBaseRoutines.P_ExplodeMissile(AActor);
    AActor.flags := AActor.flags and not MF_MISSILE;
  end;
end;

//==============================================================================
//
// A_SpawnGrenadeFire
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnGrenadeFire(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_PFLAME));
end;

//==============================================================================
//
// A_NodeChunk
//
// villsa [STRIFE] - new codepointer
// Throw out "nodes" from a spectral entity
//
//==============================================================================
class procedure TStrifeMonsterActions.A_NodeChunk(AActor: Pmobj_t);
var
  LR: integer;
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 10 * FRACUNIT, Ord(MT_NODE));
  LR := TEngineRandomRoutines.P_Random;
  LMo.momx := ((LR and $0f) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
  LR := TEngineRandomRoutines.P_Random;
  LMo.momy := ((LR and 7) - (TEngineRandomRoutines.P_Random and $0f)) * FRACUNIT;
  LMo.momz := (TEngineRandomRoutines.P_Random and $0f) * FRACUNIT;
end;

//==============================================================================
//
// A_HeadChunk
//
// villsa [STRIFE] - new codepointer
// Throw out the little "eye"-like object from a spectral entity when it dies.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_HeadChunk(AActor: Pmobj_t);
var
  LR: integer;
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 10 * FRACUNIT, Ord(MT_SPECTREHEAD));
  LR := TEngineRandomRoutines.P_Random;
  LMo.momx := ((LR and 7) - (TEngineRandomRoutines.P_Random and $0f)) * FRACUNIT;
  LR := TEngineRandomRoutines.P_Random;
  LMo.momy := ((LR and $0f) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
  LMo.momz := (TEngineRandomRoutines.P_Random and 7) * FRACUNIT;
end;

//==============================================================================
//
// A_BurnSpread
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_BurnSpread(AActor: Pmobj_t);
var
  LT: integer;
  LMo: Pmobj_t;
  LX, LY: fixed_t;
begin
  AActor.momz := AActor.momz - (8 * FRACUNIT);

  LT := TEngineRandomRoutines.P_Random;
  AActor.momx := AActor.momx + ((LT and 3) - (TEngineRandomRoutines.P_Random and 3)) * FRACUNIT;
  LT := TEngineRandomRoutines.P_Random;
  AActor.momy := AActor.momy + ((LT and 3) - (TEngineRandomRoutines.P_Random and 3)) * FRACUNIT;

  TSoundRoutines.S_StartSound(AActor, Ord(sfx_lgfire));

  if AActor.flags and MF_DROPPED <> 0 then
    exit; // not the parent

  // haleyjd 20110223: match order of calls in binary
  LY := AActor.y + (((TEngineRandomRoutines.P_Random + 12) and 31) * FRACUNIT);
  LX := AActor.x + (((TEngineRandomRoutines.P_Random + 12) and 31) * FRACUNIT);

  // spawn child
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, AActor.z + (4 * FRACUNIT), Ord(MT_PFLAME));

  LT := TEngineRandomRoutines.P_Random;
  LMo.momx := LMo.momx + ((LT and 7) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
  LT := TEngineRandomRoutines.P_Random;
  LMo.momy := LMo.momy + ((LT and 7) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
  LMo.momz := LMo.momz - FRACUNIT;
  LMo.flags := LMo.flags or MF_DROPPED;
  LMo.reactiontime := (TEngineRandomRoutines.P_Random and 3) + 2;
end;

//==============================================================================
//
// A_Explode
//
//==============================================================================
class procedure TStrifeMonsterActions.A_Explode(AThingy: Pmobj_t);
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

//==============================================================================
//
// A_BossDeath
//
// Possibly trigger special effects
// if on first boss level
//
// haleyjd 09/17/10: [STRIFE]
// * Modified to handle all Strife bosses.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_BossDeath(AActor: Pmobj_t);
var
  LTh: Pthinker_t;
  LMo: Pmobj_t;
  LJunk: line_t;
  LI: integer;
begin
  if TGameSession.GameMap = 7 then
  begin
    if AActor.flags4_ex and MF4_EX_MAP07BOSS1 <> 0 then
    begin
      LJunk.tag := 666;
      TFloorRoutines.EV_DoFloor(@LJunk, lowerFloorToLowest);
    end
    else if AActor.flags4_ex and MF4_EX_MAP07BOSS2 <> 0 then
    begin
      LJunk.tag := 667;
      TFloorRoutines.EV_DoFloor(@LJunk, raiseToTexture);
    end;
  end;

  // only the following types can be a boss:
  if AActor._type <> Ord(MT_CRUSADER) then
    if AActor._type <> Ord(MT_SPECTRE_A) then
      if AActor._type <> Ord(MT_SPECTRE_B) then
        if AActor._type <> Ord(MT_SPECTRE_C) then
          if AActor._type <> Ord(MT_SPECTRE_D) then
            if AActor._type <> Ord(MT_SPECTRE_E) then
              if AActor._type <> Ord(MT_SUBENTITY) then
                if AActor._type <> Ord(MT_PROGRAMMER) then
                  exit;

  // check for a living player
  LI := 0;
  while LI < MAXPLAYERS do
  begin
    if TGameSession.PlayerInGame[LI] and (TGameSession.Players[LI].health > 0) then
      break;
    inc(LI);
  end;

  if LI = MAXPLAYERS then
    exit; // everybody's dead.

  // check for a still living boss
  LTh := TTickState.ThinkerCap.next;
  while LTh <> @TTickState.ThinkerCap do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LTh);
      if (LMo <> AActor) and (LMo._type = AActor._type) and (LMo.health > 0) then
        exit; // one is still alive.
    end;
    LTh := LTh.next;
  end;

  // Victory!
  case AActor._type of
    Ord(MT_CRUSADER):
      begin
        LJunk.tag := 667;
        TFloorRoutines.EV_DoFloor(@LJunk, lowerFloorToLowest);
      end;

    Ord(MT_SPECTRE_A):
      begin
        TDialogRoutines.P_GiveVoiceObjective('VOC95', 'LOG95', 0);
        LJunk.tag := 999;
        TFloorRoutines.EV_DoFloor(@LJunk, lowerFloorToLowest);
      end;

    Ord(MT_SPECTRE_B):
      begin
        TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[0], Ord(SPR_TOKN), MT_TOKEN_BISHOP);
        TDialogRoutines.P_GiveVoiceObjective('VOC74', 'LOG74', 0);
      end;

    Ord(MT_SPECTRE_C):
      begin
        // Look for an MT_ORACLE - this is for in case the player awakened the
        // Oracle's spectre without killing the Oracle, which is possible by
        // looking up to max and firing the Sigil at it. If this were not done,
        // a serious sequence break possibility would arise where one could
        // kill both the Oracle AND Macil, possibly throwing the game out of
        // sorts entirely. Too bad they thought of it ;)  However this also
        // causes a bug sometimes! The Oracle, in its death state, sets the
        // Spectre C back to its seestate. If the Spectre C is already dead,
        // it becomes an undead ghost monster. Then it's a REAL spectre ;)
        LTh := TTickState.ThinkerCap.next;
        while LTh <> @TTickState.ThinkerCap do
        begin
          if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
          begin
            LMo := Pmobj_t(LTh);

            // KILL ALL ORACLES! RAWWR!
            if (LMo <> AActor) and (LMo._type = Ord(MT_ORACLE)) and (LMo.health > 0) then
              TInterRoutines.P_KillMobj(AActor, LMo);
          end;
          LTh := LTh.next;
        end;
        TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[0], Ord(SPR_TOKN), MT_TOKEN_ORACLE);

        // Bishop is dead? - verify.
        if TGameSession.Players[0].questflags and QF_QUEST21 <> 0 then
          TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[0], Ord(SPR_TOKN), MT_TOKEN_QUEST22);

        // Macil is dead?
        if TGameSession.Players[0].questflags and QF_QUEST24 <> 0 then
        begin
          // Loremaster is dead?
          if TGameSession.Players[0].questflags and QF_QUEST26 <> 0 then
          begin
            // We wield the complete sigil, blahblah
            TDialogRoutines.P_GiveVoiceObjective('VOC85', 'LOG85', 0);
          end;
        end
        else
        begin
          // So much for prognostication!
          TDialogRoutines.P_GiveVoiceObjective('VOC87', 'LOG87', 0);
        end;
        LJunk.tag := 222;         // Open the exit door again;
        TDoorRoutines.EV_DoDoor(@LJunk, vld_open); // Note this is NOT the Loremaster door...
      end;

    Ord(MT_SPECTRE_D):
      begin
        TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[0], Ord(SPR_TOKN), MT_TOKEN_MACIL);
        if TGameSession.Players[0].questflags and QF_QUEST25 <> 0 then // Destroyed converter?
          TDialogRoutines.P_GiveVoiceObjective('VOC106', 'LOG106', 0)
        else
          TDialogRoutines.P_GiveVoiceObjective('VOC79', 'LOG79', 0);
      end;

    Ord(MT_SPECTRE_E):
      begin
        TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[0], Ord(SPR_TOKN), MT_TOKEN_LOREMASTER);
        if not TGameSession.NetGame then
        begin
          TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[0], Ord(SPR_TOKN), MT_TOKEN_STAMINA);
          TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[0], Ord(SPR_TOKN), MT_TOKEN_NEW_ACCURACY);
        end;
        if TGameSession.Players[0].sigiltype = 4 then
          TDialogRoutines.P_GiveVoiceObjective('VOC85', 'LOG85', 0)
        else
          TDialogRoutines.P_GiveVoiceObjective('VOC83', 'LOG83', 0);
        LJunk.tag := 666;
        TFloorRoutines.EV_DoFloor(@LJunk, lowerFloorToLowest);
      end;

    Ord(MT_SUBENTITY):
      begin
        TFinaleRoutines.F_StartFinale();
      end;

    Ord(MT_PROGRAMMER):
      begin
        TFinaleRoutines.F_StartFinale();
        TGameRoutines.G_ExitLevel(0);
      end;

  end;
end;

//==============================================================================
//
// A_AcolyteSpecial
//
// villsa [STRIFE] - new codepointer
// Awards quest #7 when all the Blue Acolytes are killed in Tarnhill
//
//==============================================================================
class procedure TStrifeMonsterActions.A_AcolyteSpecial(AActor: Pmobj_t);
var
  LI: integer;
  LTh: Pthinker_t;
  LMo: Pmobj_t;
begin
  if AActor._type <> Ord(MT_GUARD8) then
    exit; // must be MT_GUARD8

  LI := 0;
  while LI < MAXPLAYERS do
  begin
    if TGameSession.PlayerInGame[LI] and (TGameSession.Players[LI].health > 0) then
      break;
    inc(LI);
  end;

  if LI = 8 then
    exit;

  LTh := TTickState.ThinkerCap.next;
  while LTh <> @TTickState.ThinkerCap do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LTh);
      // Found a living MT_GUARD8?
      if (LMo <> AActor) and (LMo._type = AActor._type) and (LMo.health > 0) then
        exit;
    end;
    LTh := LTh.next;
  end;

  // All MT_GUARD8 are dead, give quest token #7 to all players
  for LI := 0 to MAXPLAYERS - 1 do
    TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[LI], Ord(SPR_TOKN), MT_TOKEN_QUEST7);

  // play voice, give objective
  TDialogRoutines.P_GiveVoiceObjective('VOC14', 'LOG14', 0);
end;

//==============================================================================
//
// A_InqChase
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_InqChase(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_inqact));
  TMonsterBaseActions.A_Chase(AActor);
end;

//==============================================================================
//
// A_StalkerChase
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_StalkerChase(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AActor, Ord(sfx_spdwlk));
  TMonsterBaseActions.A_Chase(AActor);
end;

//==============================================================================
//
// A_PlayerScream
//
// [STRIFE]
// * Modified to eliminate gamemode check and to use Strife sound.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_PlayerScream(AMo: Pmobj_t);
var
  LSound: integer;
begin
  // villsa [STRIFE] don't check for gamemode
  if AMo.health < -50 then
  // IF THE PLAYER DIES
  // LESS THAN -50% WITHOUT GIBBING
    LSound := Ord(sfx_plxdth) // villsa [STRIFE] different sound
  else
    LSound := Ord(sfx_pldeth);

  TSoundRoutines.S_StartSound(AMo, LSound);
end;

//==============================================================================
//
// A_TeleportBeacon
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_TeleportBeacon(AActor: Pmobj_t);
var
  LMobj, LFog, LTarg: Pmobj_t;
  LFog_x, LFog_y: fixed_t;
begin
  if AActor.target <> TGameSession.Players[AActor.miscdata].mo then
    AActor.target := TGameSession.Players[AActor.miscdata].mo;

  LMobj := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, ONFLOORZ, Ord(MT_REBEL1));

  // haleyjd 20141024: missing code from disassembly; transfer allegiance
  // originally from master player to the rebel.
  LMobj.miscdata := AActor.miscdata;

  if not TMapBaseRoutines.P_TryMove(LMobj, LMobj.x, LMobj.y) then
  begin
    // Rebel is probably stuck in something.. too bad
    TMobjBaseRoutines.P_RemoveMobj(LMobj);
    exit;
  end;

  // beacon no longer special
  AActor.flags := AActor.flags and not MF_SPECIAL;

  // 20160306: set rebel threshold
  LMobj.threshold := 100;

  // set color and flags
  LMobj.flags := LMobj.flags or ((AActor.miscdata shl MF_TRANSSHIFT) or MF_NODIALOG);  // JVAL SOS maybe change flags to LongWord
  LMobj.target := nil;

  // double Rebel's health in deathmatch mode
  if TGameSession.DeathMatch <> 0 then
    LMobj.health := LMobj.health * 2;

  if Assigned(AActor.target) then
  begin
    LTarg := AActor.target.target;
    if Assigned(LTarg) then
      if (LTarg._type <> Ord(MT_REBEL1)) or (LTarg.miscdata <> LMobj.miscdata) then
        LMobj.target := LTarg;
  end;

  TMobjBaseRoutines.P_SetMobjState(LMobj, statenum_t(LMobj.info.seestate));
  LMobj.angle := AActor.angle;

  LFog_x := LMobj.x + TEngineFixedRoutines.FixedMul(20 * FRACUNIT, TEngineTableRoutines.finecosine[AActor.angle div ANGLETOFINEUNIT]);
  LFog_y := LMobj.y + TEngineFixedRoutines.FixedMul(20 * FRACUNIT, TEngineTableRoutines.finesine[AActor.angle div ANGLETOFINEUNIT]);

  LFog := TMobjBaseRoutines.P_SpawnMobj(LFog_x, LFog_y, LMobj.z, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(LFog, Ord(sfx_telept));

  dec(AActor.health);
  if AActor.health < 0 then
    TMobjBaseRoutines.P_RemoveMobj(AActor);
end;

//==============================================================================
//
// A_BodyParts
//
// villsa [STRIFE] new codepointer
// 09/06/10: Spawns gibs when organic actors get splattered, or junk
// when robots explode.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_BodyParts(AActor: Pmobj_t);
var
  LTyp: integer;
  LMo: Pmobj_t;
  LAn: angle_t;
begin
  if AActor.flags and MF_NOBLOOD <> 0 then // Robots are flagged NOBLOOD
    LTyp := Ord(MT_JUNK)
  else
    LTyp := Ord(MT_MEAT);

  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + (24 * FRACUNIT), LTyp);
  if LTyp = Ord(MT_MEAT) then
    if AActor.bloodcolor <> 0 then
      TRendererTranslations.R_SetMobjBloodTranslation(LMo, AActor.bloodcolor);
  TMobjBaseRoutines.P_SetMobjState(LMo, statenum_t(LMo.info.spawnstate + (TEngineRandomRoutines.P_Random mod 19)));

  LAn := (TEngineRandomRoutines.P_Random * 8192) div 256;
  LMo.angle := LAn * ANGLETOFINEUNIT;

  LMo.momx := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LAn], (TEngineRandomRoutines.P_Random and $0f) * FRACUNIT);
  LMo.momy := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[LAn], (TEngineRandomRoutines.P_Random and $0f) * FRACUNIT);
  LMo.momz := (TEngineRandomRoutines.P_Random and $0f) * FRACUNIT;
end;

//==============================================================================
//
// A_ClaxonBlare
//
// [STRIFE] New function
// haleyjd 09/08/10: The ever-dreadful Strife alarm!
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ClaxonBlare(AActor: Pmobj_t);
begin
  // Timer ran down?
  dec(AActor.reactiontime);
  if AActor.reactiontime < 0 then
  begin
    // reset to initial state
    AActor.target := nil;
    AActor.reactiontime := AActor.info.reactiontime;

    // listen for more noise
    A_Listen(AActor);

    // If we heard something, stay on for a while,
    // otherwise return to spawnstate.
    if Assigned(AActor.target) then
      AActor.reactiontime := 50
    else
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.spawnstate));
  end;

  // When almost ran down, clear the soundtarget so it doesn't
  // retrigger the alarm.
  // Also, play the harsh, grating claxon.
  if AActor.reactiontime = 2 then
    Psubsector_t(AActor.subsector).sector.soundtarget := nil
  else if AActor.reactiontime > 50 then
    TSoundRoutines.S_StartSound(AActor, Ord(sfx_alarm));
end;

//==============================================================================
//
// A_ActiveSound
//
// villsa [STRIFE] new codepointer
// 09/06/10: Plays an object's active sound periodically.
//
// JVAL: Changed to A_ActiveSoundSTRF
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ActiveSoundSTRF(AActor: Pmobj_t);
begin
  if AActor.info.activesound <> 0 then
    if TTickState.LevelTime and 7 = 0 then // haleyjd: added parens
    begin
      if (AActor.flags2_ex and MF2_EX_FULLVOLACTIVE <> 0) then
        TSoundRoutines.S_StartSound(AActor, AActor.info.activesound)
      else
        TSoundRoutines.S_StartSound(AActor, AActor.info.activesound);
    end;
end;

//==============================================================================
//
// A_ClearSoundTarget
//
// villsa [STRIFE] new codepointer
// 09/06/10: Clears the actor's sector soundtarget, so that the actor
// will not be continually alerted/awakened ad infinitum. Used by
// shopkeepers.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ClearSoundTarget(AActor: Pmobj_t);
begin
  Psubsector_t(AActor.subsector).sector.soundtarget := nil;
end;

//==============================================================================
//
// A_DropBurnFlesh
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_DropBurnFlesh(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LTyp: integer;
begin
  LTyp := AActor._type;

  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + (24 * FRACUNIT), Ord(MT_BURNDROP));
  LMo.momz := -FRACUNIT;

  AActor._type := Ord(MT_SFIREBALL);
  TMapBaseRoutines.P_RadiusAttack(AActor, AActor, 64);
  AActor._type := LTyp;
end;

//==============================================================================
//
// A_FlameDeath
//
// villsa [STRIFE] new codepointer
// 09/06/10: Death animation for flamethrower fireballs.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_FlameDeath(AActor: Pmobj_t);
begin
  TExtraRoutines.A_NoGravity(AActor);
  AActor.momz := (TEngineRandomRoutines.P_Random and 3) * FRACUNIT;
end;

//==============================================================================
//
// A_ClearForceField
//
// villsa [STRIFE] new codepointer
// check for all matching lines in the sector
// and disable blocking/midtextures
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ClearForceField(AActor: Pmobj_t);
var
  LI: integer;
  LSec: Psector_t;
  LSecline: Pline_t;
  LSn: integer;
begin
  AActor.flags := AActor.flags and not (MF_SOLID or MF_SPECIAL);
  LSec := Psubsector_t(AActor.subsector).sector;

  for LI := 0 to LSec.linecount - 1 do
  begin
    LSecline := LSec.lines[LI];
    // BUG: will crash if 1S line has TWOSIDED flag!
    if LSecline.flags and ML_TWOSIDED = 0 then
      continue;
    if LSecline.special <> 148 then
      continue;

    LSecline.flags := LSecline.flags and not ML_BLOCKING;
    LSecline.special := 0;
    LSn := LSecline.sidenum[0];
    if LSn >= 0 then
      TSetupBaseRoutines.sides[LSn].midtexture := 0;
    LSn := LSecline.sidenum[1];
    if LSn >= 0 then
      TSetupBaseRoutines.sides[LSn].midtexture := 0;
  end;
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
class procedure TStrifeMonsterActions.P_Massacre;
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
        LMo.flags := LMo.flags or MF_SHOOTABLE;
        TInteractionRoutines.P_DamageMobj(LMo, nil, nil, 10000);
      end;
    end;
   LThink := LThink.next;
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
  if AActor.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
  begin
    if AActor.target.flags and MF_SHADOW <> 0 then
      AActor.angle := AActor.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 22)
    else if AActor.target.flags and MF_MVIS <> 0 then
      AActor.angle := AActor.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 23);
  end;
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
  AActor.flags := AActor.flags and not (MF_INFLOAT or MF_FEETCLIPPED);
  // villsa [STRIFE]
  if TMobjRoutines.P_GetTerrainType(AActor) <> FLOOR_SOLID then
  begin
    AActor.flags := AActor.flags or MF_FEETCLIPPED;
    AActor.floorclip := FOOTCLIPSIZE;
  end
  else
    AActor.floorclip := 0;
end;

//==============================================================================
//
// TEnemyGameRules.NoTarget
//
//==============================================================================
class procedure TEnemyGameRules.NoTarget(AActor: Pmobj_t);
begin
  // villsa [STRIFE] don't bomb out and instead set spawnstate
  TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.spawnstate));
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
  result := TItemsState.weaponinfo[Ord(APlayer.readyweapon)].mbf21bits and WPF_FLEEMELEE <> 0;
end;

end.

