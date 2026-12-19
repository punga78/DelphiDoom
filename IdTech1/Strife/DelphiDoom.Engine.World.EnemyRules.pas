{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Strife for the enemies (p_enemy)          }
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
    class procedure A_Fall(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Look
    //
    //==============================================================================
    /// <summary>
    ///   Idle look: wakes on a sound target or a visible player, plays the see sound (full volume for Inquisitor and
    ///   bosses) and switches to the see state; allies wander instead.
    /// </summary>
    class procedure A_Look(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BulletAttack
    //
    //==============================================================================
    /// <summary>
    ///   Generic Strife single rifle shot (Acolytes, Rebels, Macil): plays the rifle sound, faces the target and fires
    ///   one spread hitscan for 3 to 15 damage.
    /// </summary>
    class procedure A_BulletAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Tracer
    //
    //==============================================================================
    /// <summary>
    ///   Homing missile think: turns the actor toward its tracer by a fixed step, resets momentum to its speed and
    ///   adjusts vertical momentum to climb or sink toward the target.
    /// </summary>
    class procedure A_Tracer(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_XScream
    //
    //==============================================================================
    /// <summary>
    ///   Gibbing scream: monsters without blood play only their death sound, others play the splatter sound.
    /// </summary>
    class procedure A_XScream(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Pain
    //
    //==============================================================================
    /// <summary>
    ///   Pain sound: peasants get a random sound of the four pain variants, other monsters play their painsound.
    /// </summary>
    class procedure A_Pain(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Explode
    //
    //==============================================================================
    /// <summary>
    ///   Radius explosion: uses the custom explosion damage and radius when set, state parameters if present, otherwise
    ///   128 damage, then applies the floor hit effect.
    /// </summary>
    class procedure A_Explode(thingy: Pmobj_t); static;

    //==============================================================================
    //
    // A_BossDeath
    //
    //==============================================================================
    /// <summary>
    ///   Strife boss death: on map 7 lowers or raises the marked floors, and once the last boss of its type dies grants
    ///   tokens, voice objectives and floor or door effects, or starts the finale.
    /// </summary>
    class procedure A_BossDeath(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PlayerScream
    //
    //==============================================================================
    /// <summary>
    ///   Player death scream: plays the extreme death sound below -50 health, otherwise the normal death sound.
    /// </summary>
    class procedure A_PlayerScream(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_Listen
    //
    //==============================================================================
    /// <summary>
    ///   Listens for a sound target of the opposite allegiance; if it is not ambushing or can see it, targets it, plays
    ///   the see sound and enters the see state.
    /// </summary>
    class procedure A_Listen(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RandomWalk
    //
    //==============================================================================
    /// <summary>
    ///   Wanders: turns toward the current direction, counts down reaction time and picks a new random direction when
    ///   blocked; standing actors do not move.
    /// </summary>
    class procedure A_RandomWalk(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FriendLook
    //
    //==============================================================================
    /// <summary>
    ///   Idle look of peasants and townsfolk: reacts to a sound target (except on maps 3 and 34) or plays a random idle
    ///   or wander animation.
    /// </summary>
    class procedure A_FriendLook(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PeasantPunch
    //
    //==============================================================================
    /// <summary>
    ///   Peasant retaliation: faces the target and, if in melee range, deals a weak punch of 2 to 10 damage.
    /// </summary>
    class procedure A_PeasantPunch(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ReaverAttack
    //
    //==============================================================================
    /// <summary>
    ///   Reaver gun attack: plays the Reaver sound, faces the target and fires three spread hitscan bullets.
    /// </summary>
    class procedure A_ReaverAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckTargetVisible
    //
    //==============================================================================
    /// <summary>
    ///   Faces the target and, after a random roll, may return to the see state depending on target validity, sight and
    ///   another random check.
    /// </summary>
    class procedure A_CheckTargetVisible(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SentinelAttack
    //
    //==============================================================================
    /// <summary>
    ///   Sentinel laser: fires a facing laser missile and spawns a trail of up to seven right-laser mobjs along its
    ///   flight path.
    /// </summary>
    class procedure A_SentinelAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StalkerThink
    //
    //==============================================================================
    /// <summary>
    ///   Stalker ceiling logic: when on the ceiling and not yet low enough, does nothing, otherwise switches to the
    ///   drop-down or walking state depending on gravity.
    /// </summary>
    class procedure A_StalkerThink(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StalkerSetLook
    //
    //==============================================================================
    /// <summary>
    ///   Switches the Stalker to its ceiling or ground look state according to the no-gravity flag, unless it is
    ///   already heading to it.
    /// </summary>
    class procedure A_StalkerSetLook(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StalkerDrop
    //
    //==============================================================================
    /// <summary>Stalker drop: clears the no-gravity flag so the Stalker falls from the ceiling.</summary>
    class procedure A_StalkerDrop(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StalkerScratch
    //
    //==============================================================================
    /// <summary>
    ///   Stalker melee: drops it from the ceiling first, then faces the target and damages it in melee range for 2 to
    ///   16.
    /// </summary>
    class procedure A_StalkerScratch(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FloatWeave
    //
    //==============================================================================
    /// <summary>
    ///   Floating actors' vertical bobbing: nudges vertical momentum by one unit toward a height 96 units above the
    ///   floor, limited by the ceiling.
    /// </summary>
    class procedure A_FloatWeave(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RobotMelee
    //
    //==============================================================================
    /// <summary>
    ///   Reaver and Templar melee: faces the target and, in range, plays the blood sound and deals 3 to 24 damage.
    /// </summary>
    class procedure A_RobotMelee(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TemplarMauler
    //
    //==============================================================================
    /// <summary>
    ///   Templar Mauler: plays the Mauler sound and fires nine hitscan pellets with random angle and slope spread.
    /// </summary>
    class procedure A_TemplarMauler(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CrusaderAttack
    //
    //==============================================================================
    /// <summary>
    ///   Crusader attack: at robot range spawns a flamethrower flame, else at missile range fires three missiles in a
    ///   spread, otherwise returns to see state.
    /// </summary>
    class procedure A_CrusaderAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CrusaderLeft
    //
    //==============================================================================
    /// <summary>Crusader flamethrower sweep: turns slightly left and spawns a rising flame facing the target.</summary>
    class procedure A_CrusaderLeft(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CrusaderRight
    //
    //==============================================================================
    /// <summary>
    ///   Crusader flamethrower sweep: turns slightly right and spawns a rising flame facing the target.
    /// </summary>
    class procedure A_CrusaderRight(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckTargetVisible2
    //
    //==============================================================================
    /// <summary>
    ///   Returns to the see state if the target is missing, dead or out of sight; unlike A_CheckTargetVisible it has no
    ///   randomness.
    /// </summary>
    class procedure A_CheckTargetVisible2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqFlyCheck
    //
    //==============================================================================
    /// <summary>
    ///   Inquisitor decision: faces the target, goes to the grenade state when out of robot range and to the take-off
    ///   state when there is room above.
    /// </summary>
    class procedure A_InqFlyCheck(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqGrenade
    //
    //==============================================================================
    /// <summary>
    ///   Inquisitor grenade attack: lobs two grenades with slightly different angles and upward momentum.
    /// </summary>
    class procedure A_InqGrenade(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqTakeOff
    //
    //==============================================================================
    /// <summary>
    ///   Starts an Inquisitor flight: jump sound, lifts it, sets momentum toward the target, sets a 60 tic flight time
    ///   and removes gravity.
    /// </summary>
    class procedure A_InqTakeOff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqFly
    //
    //==============================================================================
    /// <summary>
    ///   Inquisitor in flight: plays the flight sound periodically and lands (see state, gravity back) when time runs
    ///   out, it stops or touches the floor.
    /// </summary>
    class procedure A_InqFly(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireSigilWeapon
    //
    //==============================================================================
    /// <summary>
    ///   Entity attack: picks one of five random Sigil attacks (Programmer, offshoot, Spectre C or D; two cases do
    ///   nothing).
    /// </summary>
    class procedure A_FireSigilWeapon(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ProgrammerAttack
    //
    //==============================================================================
    /// <summary>
    ///   Programmer main attack: spawns a Sigil A ground lightning source under the target, equal to the player's first
    ///   Sigil.
    /// </summary>
    class procedure A_ProgrammerAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sigil_A_Action
    //
    //==============================================================================
    /// <summary>
    ///   Sigil A ground source think: drifts randomly and rains lightning bolts down from the ceiling around itself
    ///   while its threshold lasts.
    /// </summary>
    class procedure A_Sigil_A_Action(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpectreEAttack
    //
    //==============================================================================
    /// <summary>
    ///   Loremaster Spectre attack: fires a Sigil E shot at the target, like the player's final Sigil attack.
    /// </summary>
    class procedure A_SpectreEAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpectreCAttack
    //
    //==============================================================================
    /// <summary>
    ///   Oracle Spectre attack: spawns a ground lightning source and a circle of twenty Sigil C mortar shots around the
    ///   actor.
    /// </summary>
    class procedure A_SpectreCAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AlertSpectreC
    //
    //==============================================================================
    /// <summary>
    ///   Oracle death: finds the Spectre C anywhere in the level and wakes it into its see state with the Oracle's
    ///   target.
    /// </summary>
    class procedure A_AlertSpectreC(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Sigil_E_Action
    //
    //==============================================================================
    /// <summary>Sigil E shot action: fires three Sigil E offshoot mortars at 90 degree steps.</summary>
    class procedure A_Sigil_E_Action(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SigilTrail
    //
    //==============================================================================
    /// <summary>Spawns a Sigil trail mobj behind the actor, copying its angle and health.</summary>
    class procedure A_SigilTrail(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpectreDAttack
    //
    //==============================================================================
    /// <summary>Macil Spectre attack: fires a homing Sigil D shot at the target.</summary>
    class procedure A_SpectreDAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireSigilEOffshoot
    //
    //==============================================================================
    /// <summary>Fires a Sigil E offshoot missile at the target, used by the Entity.</summary>
    class procedure A_FireSigilEOffshoot(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ShadowOff
    //
    //==============================================================================
    /// <summary>Makes the actor fully visible by clearing the shadow and invisible flags.</summary>
    class procedure A_ShadowOff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ModifyVisibility
    //
    //==============================================================================
    /// <summary>Makes the actor translucent: sets the shadow flag and clears the invisible flag.</summary>
    class procedure A_ModifyVisibility(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ShadowOn
    //
    //==============================================================================
    /// <summary>Makes the actor translucent and invisible by setting the shadow and invisible flags.</summary>
    class procedure A_ShadowOn(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetTLOptions
    //
    //==============================================================================
    /// <summary>Applies the translucent and invisible options of the map thing to the actor flags.</summary>
    class procedure A_SetTLOptions(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BossMeleeAtk
    //
    //==============================================================================
    /// <summary>Boss melee attack: damages the target for 10 times a random value.</summary>
    class procedure A_BossMeleeAtk(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BishopAttack
    //
    //==============================================================================
    /// <summary>Bishop attack: fires a homing missile at the target and sets it as the missile's tracer.</summary>
    class procedure A_BishopAttack(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireHookShot
    //
    //==============================================================================
    /// <summary>Fires the Loremaster hookshot missile at the target.</summary>
    class procedure A_FireHookShot(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FireChainShot
    //
    //==============================================================================
    /// <summary>Hookshot projectile think: plays a sound and spawns three chain shot mobjs along its path.</summary>
    class procedure A_FireChainShot(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MissileSmoke
    //
    //==============================================================================
    /// <summary>Missile smoke: plays a sound, spawns a puff and a rising smoke mobj behind the missile.</summary>
    class procedure A_MissileSmoke(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSparkPuff
    //
    //==============================================================================
    /// <summary>Spawns a spark puff at a random offset around the actor and puts it in its explosion state.</summary>
    class procedure A_SpawnSparkPuff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ProgrammerMelee
    //
    //==============================================================================
    /// <summary>Programmer melee: faces the target and, in range, plays a sound and deals 6 to 60 damage.</summary>
    class procedure A_ProgrammerMelee(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PeasantCrash
    //
    //==============================================================================
    /// <summary>
    ///   Peasant bleed-out: sets no-dialog and with 20 percent chance plays pain and loses one health, killing the
    ///   peasant at zero.
    /// </summary>
    class procedure A_PeasantCrash(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HideZombie
    //
    //==============================================================================
    /// <summary>
    ///   Closes the tagged door (tag 999) used by the Becoming Acolytes and raises a noise alert if the target is a
    ///   player.
    /// </summary>
    class procedure A_HideZombie(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MerchantPain
    //
    //==============================================================================
    /// <summary>
    ///   Merchant pain: closes the shop door (tag 999) and raises a noise alert if the target is a player.
    /// </summary>
    class procedure A_MerchantPain(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ProgrammerDie
    //
    //==============================================================================
    /// <summary>
    ///   Programmer death: spawns the mechanical base mobj and throws it away from the actor in a random direction.
    /// </summary>
    class procedure A_ProgrammerDie(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqTossArm
    //
    //==============================================================================
    /// <summary>
    ///   Inquisitor death: spawns an arm mobj and throws it sideways with random direction and vertical speed.
    /// </summary>
    class procedure A_InqTossArm(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSpectreA
    //
    //==============================================================================
    /// <summary>Spawns the Programmer's Spectre A with random upward momentum; unused by the final game.</summary>
    class procedure A_SpawnSpectreA(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSpectreB
    //
    //==============================================================================
    /// <summary>Spawns the Bishop's Spectre B with random upward momentum.</summary>
    class procedure A_SpawnSpectreB(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSpectreC
    //
    //==============================================================================
    /// <summary>Spawns the Oracle's Spectre C with random upward momentum; unused by the final game.</summary>
    class procedure A_SpawnSpectreC(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSpectreD
    //
    //==============================================================================
    /// <summary>Spawns Macil's Spectre D with random upward momentum.</summary>
    class procedure A_SpawnSpectreD(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnSpectreE
    //
    //==============================================================================
    /// <summary>Spawns the Loremaster's Spectre E with random upward momentum.</summary>
    class procedure A_SpawnSpectreE(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnEntity
    //
    //==============================================================================
    /// <summary>
    ///   Spawns the Entity 70 units above the actor, pushes it up and remembers its position for the sub-entities.
    /// </summary>
    class procedure A_SpawnEntity(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_EntityDeath
    //
    //==============================================================================
    /// <summary>
    ///   Entity spectre death: spawns three sub-entities around the remembered Entity position, each pushed in a
    ///   different direction.
    /// </summary>
    class procedure A_EntityDeath(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnZombie
    //
    //==============================================================================
    /// <summary>Spawns a zombie mobj at the actor's position.</summary>
    class procedure A_SpawnZombie(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ZombieInSpecialSector
    //
    //==============================================================================
    /// <summary>
    ///   Zombie in a special sector: kills it in damaging sectors (special up to 15) or pushes it by the force and
    ///   direction encoded in the sector tag for special 18.
    /// </summary>
    class procedure A_ZombieInSpecialSector(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CrystalExplode
    //
    //==============================================================================
    /// <summary>
    ///   Power Crystal explosion: darkens the sector, drops its floor to the lowest neighbor and throws eight rubble
    ///   pieces.
    /// </summary>
    class procedure A_CrystalExplode(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_QuestMsg
    //
    //==============================================================================
    /// <summary>
    ///   Quest item pickup: shows the item's name to all players and sets the quest flag given by the actor's speed.
    /// </summary>
    class procedure A_QuestMsg(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ExtraLightOff
    //
    //==============================================================================
    /// <summary>Turns off the extra light of the player who triggered the crystal explosion.</summary>
    class procedure A_ExtraLightOff(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CrystalRadiusAtk
    //
    //==============================================================================
    /// <summary>
    ///   Power Crystal death: deals 512 radius damage and sets the extra light of the player who killed it to 5.
    /// </summary>
    class procedure A_CrystalRadiusAtk(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DeathExplode1
    //
    //==============================================================================
    /// <summary>Death explosion with 128 radius damage and a noise alert if the killer is a player.</summary>
    class procedure A_DeathExplode1(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DeathExplode2
    //
    //==============================================================================
    /// <summary>Death explosion with 64 radius damage and a noise alert if the killer is a player.</summary>
    class procedure A_DeathExplode2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DeathExplode3
    //
    //==============================================================================
    /// <summary>Death explosion with 32 radius damage and a noise alert if the killer is a player.</summary>
    class procedure A_DeathExplode3(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DeathExplode5
    //
    //==============================================================================
    /// <summary>Death explosion with 192 radius damage and a noise alert if the killer is a player.</summary>
    class procedure A_DeathExplode5(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_RaiseAlarm
    //
    //==============================================================================
    /// <summary>Sets off the alarm by raising a noise alert if the target is a player.</summary>
    class procedure A_RaiseAlarm(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_MissileTick
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the reaction time of a missile and explodes it at zero, clearing the missile flag.
    /// </summary>
    class procedure A_MissileTick(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SpawnGrenadeFire
    //
    //==============================================================================
    /// <summary>Spawns a fire (MT_PFLAME) mobj at the actor's position when a grenade explodes.</summary>
    class procedure A_SpawnGrenadeFire(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_NodeChunk
    //
    //==============================================================================
    /// <summary>Spawns a node chunk with random momentum, thrown out of a spectral entity.</summary>
    class procedure A_NodeChunk(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HeadChunk
    //
    //==============================================================================
    /// <summary>Spawns the eye-like spectre head mobj with random momentum when a spectral entity dies.</summary>
    class procedure A_HeadChunk(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BurnSpread
    //
    //==============================================================================
    /// <summary>
    ///   Burning fire think: falls with random drift and, when it is the parent, spawns a child flame at a random
    ///   offset that has a short life.
    /// </summary>
    class procedure A_BurnSpread(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_AcolyteSpecial
    //
    //==============================================================================
    /// <summary>
    ///   Tarnhill Blue Acolyte death: when the last MT_GUARD8 dies, gives quest token 7 to all players and plays the
    ///   matching voice and objective.
    /// </summary>
    class procedure A_AcolyteSpecial(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_InqChase
    //
    //==============================================================================
    /// <summary>Inquisitor chase: plays the Inquisitor active sound and runs the normal chase.</summary>
    class procedure A_InqChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_StalkerChase
    //
    //==============================================================================
    /// <summary>Stalker chase: plays the Stalker walking sound and runs the normal chase.</summary>
    class procedure A_StalkerChase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TeleportBeacon
    //
    //==============================================================================
    /// <summary>
    ///   Teleport beacon activation: spawns an allied Rebel owned by the player with color and target set, adds a
    ///   telefog and consumes a beacon charge.
    /// </summary>
    class procedure A_TeleportBeacon(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BodyParts
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a gib: junk for robots, meat tinted with the blood color for organic actors, thrown in a random
    ///   direction.
    /// </summary>
    class procedure A_BodyParts(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClaxonBlare
    //
    //==============================================================================
    /// <summary>
    ///   Alarm think: counts down, listens for more noise to keep sounding or returns to spawn state, clears the sound
    ///   target when nearly done and plays the claxon.
    /// </summary>
    class procedure A_ClaxonBlare(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ActiveSoundSTRF
    //
    //==============================================================================
    /// <summary>Plays the actor's active sound every eighth tic of level time.</summary>
    class procedure A_ActiveSoundSTRF(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClearSoundTarget
    //
    //==============================================================================
    /// <summary>Clears the sound target of the actor's sector so shopkeepers are not alerted repeatedly.</summary>
    class procedure A_ClearSoundTarget(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_DropBurnFlesh
    //
    //==============================================================================
    /// <summary>
    ///   Burning flesh: spawns a burn drop mobj below and does a small 64 radius fire damage as a fireball.
    /// </summary>
    class procedure A_DropBurnFlesh(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FlameDeath
    //
    //==============================================================================
    /// <summary>Flamethrower fireball death: removes gravity and gives it a small random upward momentum.</summary>
    class procedure A_FlameDeath(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ClearForceField
    //
    //==============================================================================
    /// <summary>
    ///   Removes the force field: makes the actor non-solid and clears blocking, special 148 and mid textures of the
    ///   two-sided lines of its sector.
    /// </summary>
    class procedure A_ClearForceField(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_DoChase
    //
    //==============================================================================
    /// <summary>
    ///   Shared chase logic of a monster: turns toward its move direction, picks targets, chooses melee or missile
    ///   attacks, moves, and optionally strafes in fast mode.
    /// </summary>
    class procedure P_DoChase(actor: Pmobj_t; const fast: boolean); static;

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
    class procedure P_DoPunchAlert(puncher: Pmobj_t; punchee: Pmobj_t); static;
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
    class procedure A_Chase(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_Scream
    //
    //==============================================================================
    /// <summary>Death scream: plays the actor's death sound.</summary>
    class procedure A_Scream(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckMeleeRange
    //
    //==============================================================================
    /// <summary>
    ///   Tells whether the actor's target is in melee reach and visible, ignoring friends, with the Strife tweaks and
    ///   optional z checks.
    /// </summary>
    class function P_CheckMeleeRange(actor: Pmobj_t; const factor: Integer = 1): boolean; static;

    //==============================================================================
    //
    // P_LookForPlayers
    //
    //==============================================================================
    /// <summary>
    ///   Looks for a target: allies adopt or find enemy targets, others scan players in game for a living visible one
    ///   within range and field of view.
    /// </summary>
    class function P_LookForPlayers(actor: Pmobj_t; allaround: boolean): boolean; static;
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
class procedure TStrifeMonsterActions.A_Fall(actor: Pmobj_t);
begin
  // villsa [STRIFE] set NODIALOG flag to stop dialog
  actor.flags := actor.flags or MF_NODIALOG;
  // actor is on ground, it can be walked over
  actor.flags := actor.flags and not MF_SOLID;
  // So change this if corpse objects
  // are meant to be obstacles.

  // actor is on ground, it can be walked over
  // villsa [STRIFE] remove nogravity/shadow flags as well
  actor.flags := actor.flags and not MF_SHADOW;
  TExtraRoutines.A_Gravity(actor);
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
    class procedure P_WakeUpThing(puncher: Pmobj_t; bystander: Pmobj_t); static;
    class function P_CheckMissileRange(actor: Pmobj_t): boolean; static;
    class function P_CheckRobotRange(actor: Pmobj_t): boolean; static;
    class procedure P_NewRandomDir(actor: Pmobj_t); static;
    class procedure P_DeathExplode(actor: Pmobj_t; damage: integer); static;
  end;

//==============================================================================
//
// P_WakeUpThing
//
// villsa [STRIFE] New function
// Wakes up an mobj.nearby when somebody has been punched.
//
//==============================================================================
class procedure TMonsterLocalActions.P_WakeUpThing(puncher: Pmobj_t; bystander: Pmobj_t);
begin
  if bystander.flags and MF_NODIALOG = 0 then
  begin
    bystander.target := puncher;
    if bystander.info.seesound <> 0 then
      TMobjSoundRoutines.A_SeeSound1(bystander);
    TMobjBaseRoutines.P_SetMobjState(bystander, statenum_t(bystander.info.seestate));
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
class procedure TStrifeMonsterActions.P_DoPunchAlert(puncher: Pmobj_t; punchee: Pmobj_t);
var
  rover: Pmobj_t;
begin
  // don't bother with this crap if we're already on alert
  if Psubsector_t(punchee.subsector).sector.soundtarget <> nil then
    exit;

  // gotta still be alive to call for help
  if punchee.health <= 0 then
    exit;

  // has to be something you can wake up and kill too
  if (punchee.flags and MF_COUNTKILL = 0) or (punchee.flags and MF_NODIALOG <> 0) then
    exit;

  // make the punchee hurt - haleyjd 09/05/10: Fixed to use painstate.
  punchee.target := puncher;
  TMobjBaseRoutines.P_SetMobjState(punchee, statenum_t(punchee.info.painstate));

  // wake up everybody nearby

  // scan forward on sector list
  rover := punchee.snext;
  while rover <> nil do
  begin
    // we only wake up certain thing types (Acolytes and Templars?)
    if (rover.health > 0) and (rover._type >= Ord(MT_GUARD1)) and (rover._type <= Ord(MT_PGUARD)) and
       (TSightRoutines.P_CheckSight(rover, puncher) or TSightRoutines.P_CheckSight(rover, punchee)) then
    begin
      TMonsterLocalActions.P_WakeUpThing(puncher, rover);
      rover.flags := rover.flags or MF_NODIALOG;
    end;
    rover := rover.snext;
  end;

  // scan backward on sector list
  rover := punchee.sprev;
  while rover <> nil do
  begin
    // we only wake up certain thing types (Acolytes and Templars?)
    if (rover.health > 0) and (rover._type >= Ord(MT_GUARD1)) and (rover._type <= Ord(MT_PGUARD)) and
       (TSightRoutines.P_CheckSight(rover, puncher) or TSightRoutines.P_CheckSight(rover, punchee)) then
    begin
      TMonsterLocalActions.P_WakeUpThing(puncher, rover);
      rover.flags := rover.flags or MF_NODIALOG;
    end;
    rover := rover.sprev;
  end;
end;

//==============================================================================
//
// P_CheckMeleeRange
//
// [STRIFE] Minor change to meleerange.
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

  if actor.z + 3 * actor.height div 2 < mo.z then // villsa [STRIFE]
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

  // JVAL: 20220122 - Added MF3_EX_MELEECHECKZ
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

  // villsa [STRIFE] checks for acolytes
  //  haleyjd 09/05/10: Repaired to match disassembly: Was including
  //  SHADOWGUARD in the wrong case, was missing MT_SENTINEL entirely.
  //  Structure of ASM also indicates this was probably a switch
  //  statement turned into a cascading if/else by the compiler.
  case actor._type of
    Ord(MT_GUARD1),
    Ord(MT_GUARD2),
    Ord(MT_GUARD3),
    Ord(MT_GUARD4),
    Ord(MT_GUARD5),
    Ord(MT_GUARD6):
      begin
        // oddly, not all Acolytes are included here...
        dist := dist div 16;
      end;
  end;

  if actor.flags4_ex and MF4_EX_RANGEHALF <> 0 then
    dist := dist div 2;

  // villsa [STRIFE] changed to 150
  if dist > 150 then
    dist := 150;

  // haleyjd 20100910: Hex-Rays was leaving this out completely:
  // JVAL: 20220105 - Added the MF4_EX_HIGHERMPROB to MT_CRUSADER
  //if (actor._type = Ord(MT_CRUSADER)) and (dist > 120) then
  //  dist := 120;

  if (actor.flags4_ex and MF4_EX_HIGHERMPROB <> 0) and (dist > 120) then
    dist := 120;  // JVAL: Changed to 120

  if actor.flags3_ex and MF3_EX_MISSILEMORE <> 0 then
    dist := dist div 2;
  if actor.flags3_ex and MF3_EX_MISSILEEVENMORE <> 0 then
    dist := dist div 8;

  if actor.info.minmissilechance > 0 then
    if actor.info.minmissilechance < dist then
      dist := actor.info.minmissilechance;

  // haleyjd 20110224 [STRIFE]: reversed predicate
  result := dist < TEngineRandomRoutines.P_Random;
end;

//==============================================================================
//
// P_CheckRobotRange
//
// villsa [STRIFE] New function
//
//==============================================================================
class function TMonsterLocalActions.P_CheckRobotRange(actor: Pmobj_t): boolean;
var
  dist: fixed_t;
begin
  if not TSightRoutines.P_CheckSight(actor, actor.target) then
  begin
    result := false;
    exit;
  end;

  // Friendly monsters do not attack each other
  if TFriendRoutines.P_BothFriends(actor, actor.target) then
  begin
    result := false;
    exit;
  end;

  if actor.reactiontime <> 0 then
  begin
    result := false;    // do not attack yet
    exit;
  end;

  dist := TMapUtilRoutines.P_AproxDistance(actor.x - actor.target.x,
                          actor.y - actor.target.y) - 64 * FRACUNIT;

  result := dist < 200 * FRACUNIT;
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
class procedure TMonsterLocalActions.P_NewRandomDir(actor: Pmobj_t);
var
  dir: integer;
  omovedir: integer;
begin
  omovedir := Ord(opposite[actor.movedir]); // haleyjd 20110223: nerfed this...

  // randomly determine direction of search
  if TEngineRandomRoutines.P_Random and 1 <> 0 then
  begin
    // Try all non-reversal directions forward, first
    dir := 0;
    while dir < Ord(DI_NODIR) do
    begin
      if dir <> omovedir then
      begin
        actor.movedir := dir;
        if TEngineRandomRoutines.P_Random and 1 <> 0 then
        begin
          if TEnemyBaseRoutines.P_TryWalk(actor) then
            break;
        end;
      end;
      inc(dir);
    end;

    // haleyjd 20110223: logic missing entirely:
    // failed all non-reversal directions? try reversing
    if dir > Ord(DI_SOUTHEAST) then
    begin
      if omovedir = Ord(DI_NODIR) then
      begin
        actor.movedir := Ord(DI_NODIR);
        exit;
      end;
      actor.movedir := omovedir;
      if not TEnemyBaseRoutines.P_TryWalk(actor) then
        actor.movedir := Ord(DI_NODIR);
      exit;
    end;
  end
  else
  begin
    // Try directions one at a time in backward order
    dir := Ord(DI_SOUTHEAST);
    while true do
    begin
      // haleyjd 09/05/10: missing random code.
      if dir <> omovedir then
      begin
        actor.movedir := dir;

        // villsa 09/06/10: un-inlined code
        if TEnemyBaseRoutines.P_TryWalk(actor) then
          exit;
      end;
      dec(dir);
      // Ran out of non-reversal directions to try? Reverse.
      if dir = -1 then
      begin
        if omovedir = Ord(DI_NODIR) then
        begin
          actor.movedir := Ord(DI_NODIR);
          exit;
        end;
        actor.movedir := omovedir;
        // villsa 09/06/10: un-inlined code
        if not TEnemyBaseRoutines.P_TryWalk(actor) then
          actor.movedir := Ord(DI_NODIR);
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
class function TMonsterBaseActions.P_LookForPlayers(actor: Pmobj_t; allaround: boolean): boolean;
var
  c: integer;
  stop: integer;
  player: Pplayer_t;
  an: angle_t;
  dist: fixed_t;
  initial: boolean;
  master: Pmobj_t;
begin
  if actor.miscdata < MAXPLAYERS then
    master := TGameSession.Players[actor.miscdata].mo
  else
    master := nil;

  // haleyjd 09/05/10: handle Allies
  if actor.flags and MF_ALLY <> 0 then
  begin
    // Deathmatch: support team behavior for Rebels.
    if TGameSession.NetGame then
    begin
      // Rebels adopt the allied player's target if it is not of the same
      // allegiance. Other allies do it unconditionally.
      if (master <> nil) and (master.target <> nil) and
         ((master.target._type <> Ord(MT_REBEL1)) or
          (master.target.miscdata <> actor.miscdata)) then
        actor.target := master.target
      else
      begin
        // haleyjd 09/06/10: Note that this sets actor->target in Strife!
        TCommonAttackActions.P_BulletSlope(actor);
        if TMapAim.LineTarget <> nil then
          actor.target := TMapAim.LineTarget;

        // Clear target if nothing is visible, or if the target is a
        // friendly Rebel or the allied player.
        if (TMapAim.LineTarget = nil) or
           ((actor.target._type = Ord(MT_REBEL1)) and
            (actor.target.miscdata = actor.miscdata)) or
           (actor.target = master) then
        begin
          actor.target := nil;
          result := false;
          exit;
        end;
      end;
    end
    else
    begin
      // Single-player: Adopt any non-allied player target.
      if (master <> nil) and (master.target <> nil) and (master.target.flags and MF_ALLY = 0) then
      begin
        actor.target := master.target;
        result := true;
        exit;
      end;

      // haleyjd 09/06/10: Note that this sets actor->target in Strife!
      TCommonAttackActions.P_BulletSlope(actor);
      if TMapAim.LineTarget <> nil then
        actor.target := TMapAim.LineTarget;

      // Clear target if nothing is visible, or if the target is an ally.
      if (TMapAim.LineTarget = nil) or (actor.target.flags and MF_ALLY <> 0) or TFriendRoutines.P_BothFriends(actor, actor.target) then
      begin
        actor.target := nil;
        result := false;
        exit;
      end;
    end;

    result := true;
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
class procedure TStrifeMonsterActions.A_Look(actor: Pmobj_t);
var
  targ: Pmobj_t;
  seeyou: boolean;
  sound: integer;
begin
  actor.threshold := 0; // any shot will wake up
  targ := Psubsector_t(actor.subsector).sector.soundtarget;
  seeyou := false;
  if (targ <> nil) and (targ.flags and MF_SHOOTABLE <> 0) then
  begin
    // [STRIFE] Allies wander when they call this.
    if actor.flags and MF_ALLY <> 0 then
      A_RandomWalk(actor)
    else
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
  end;

  if not seeyou then
  begin
    // haleyjd 09/05/10: This is bizarre, as Rogue keeps using the GIVEQUEST flag
    // as a parameter to control allaround look behavior. Did they just run out of
    // flags, or what?
    // STRIFE-TODO: Needs serious verification.
    if not TEnemyBaseRoutines.P_LookForTargets(actor, (actor.flags_ex and MF_EX_LOOKALLAROUND <> 0) or
                                   (actor.flags and MF_GIVEQUEST <> 0)) then
      exit;
  end;

  // go into chase state
  if actor.info.seesound <> 0 then
  begin
    sound := actor.info.seesound;

    if actor.flags_ex and MF_EX_RANDOMSEESOUND <> 0 then
    begin
      if (actor._type = Ord(MT_INQUISITOR)) or (actor.flags_ex and MF_EX_BOSS <> 0) then
        // full volume
        TCommonSoundActions.P_RandomSound(nil, sound)
      else
        TCommonSoundActions.P_RandomSound(actor, sound)
    end
    else
    begin
      if (actor._type = Ord(MT_INQUISITOR)) or (actor.flags_ex and MF_EX_BOSS <> 0) then
        // full volume
        TSoundRoutines.S_StartSound(nil, sound)
      else
        TSoundRoutines.S_StartSound(actor, sound);
    end;
  end;

  // [STRIFE] Set threshold (kinda odd as it's still set to 0 above...)
  actor.threshold := 20;

  TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
end;

//==============================================================================
//
// A_RandomWalk
//
// [STRIFE] New function.
// haleyjd 09/05/10: Action routine used to meander about.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_RandomWalk(actor: Pmobj_t);
var
  delta: integer;
begin
  // Standing actors do not wander.
  if actor.flags and MF_STAND <> 0 then
    exit;

  if actor.reactiontime <> 0 then
  begin
    dec(actor.reactiontime); // count down reaction time
    exit;
  end;

  // turn to a new angle
  if actor.movedir < Ord(DI_NODIR) then
  begin
    actor.angle := actor.angle and TDelphiRoutines._SHLW(7, 29);
    delta := actor.angle - TDelphiRoutines._SHLW(actor.movedir, 29);

    if delta < 0 then
      actor.angle := actor.angle + ANG90 div 2
    else if delta > 0 then
      actor.angle := actor.angle - ANG90 div 2;
  end;

  dec(actor.movecount);
  // try moving
  if (actor.movecount < 0) or not TEnemyBaseRoutines.P_Move(actor) then
  begin
    TMonsterLocalActions.P_NewRandomDir(actor);
    actor.movecount := actor.movecount + 5;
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
class procedure TStrifeMonsterActions.A_FriendLook(actor: Pmobj_t);
var
  soundtarget: Pmobj_t;
begin
  soundtarget := Psubsector_t(actor.subsector).sector.soundtarget;

  actor.threshold := 0;

  if (soundtarget <> nil) and (soundtarget.flags and MF_SHOOTABLE <> 0) then
  begin
    // Handle allies, except on maps 3 and 34 (Front Base/Movement Base)
    if ((actor.flags and MF_ALLY) = (soundtarget.flags and MF_ALLY)) and
       ((TGameSession.GameMap <> 3) and (TGameSession.GameMap <> 34)) then
    begin
      // STRIFE-TODO: Needs serious verification.
      if TEnemyBaseRoutines.P_LookForTargets(actor, (actor.flags_ex and MF_EX_LOOKALLAROUND <> 0) or
                                 (actor.flags and MF_GIVEQUEST <> 0)) then
      begin
        TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
        actor.flags := actor.flags or MF_NODIALOG;
        exit;
      end;
    end
    else
    begin
      actor.target := soundtarget;

      if (actor.flags and MF_AMBUSH = 0) or TSightRoutines.P_CheckSight(actor, actor.target) then
      begin
        actor.threshold := 10;
        TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
        exit;
      end;
    end;
  end;

  // do some idle animation
  if TEngineRandomRoutines.P_Random < 30 then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t((TEngineRandomRoutines.P_Random and 1) + actor.info.spawnstate + 1));

  // wander around a bit
  if (actor.flags and MF_STAND = 0) and (TEngineRandomRoutines.P_Random < 40) then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.spawnstate + 3));
end;

//==============================================================================
//
// A_Listen
//
// [STRIFE] New function
// haleyjd 09/05/10: Action routine used to strictly listen for a target.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_Listen(actor: Pmobj_t);
var
  soundtarget: Pmobj_t;
begin
  actor.threshold := 0;

  soundtarget := Psubsector_t(actor.subsector).sector.soundtarget;

  if (soundtarget <> nil) and (soundtarget.flags and MF_SHOOTABLE <> 0) then
    if (actor.flags and MF_ALLY) <> (soundtarget.flags and MF_ALLY) then
    begin
      actor.target := soundtarget;

      if (actor.flags and MF_AMBUSH = 0) or TSightRoutines.P_CheckSight(actor, actor.target) then
      begin
        TMobjSoundRoutines.A_SeeSound1(actor);
        actor.threshold := 10;
        TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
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
class procedure TStrifeMonsterActions.P_DoChase(actor: Pmobj_t; const fast: boolean);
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
    if actor.target = nil then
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
    if not TGameSession.FastParm then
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
    if not TGameSession.FastParm and (actor.movecount <> 0) then
      nomissile := true
    else if not TMonsterLocalActions.P_CheckMissileRange(actor) then
      nomissile := true;
    if not nomissile then
    begin
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.missilestate));
      actor.flags := actor.flags or MF_JUSTATTACKED or MF_NODIALOG;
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

  // [STRIFE] Changes to active sound behavior:
  // * Significantly more frequent
  // * Acolytes have randomized wandering sounds

  // make active sound
  if (actor.info.activesound <> 0) and (TEngineRandomRoutines.P_Random < 38) then
  begin
    if (actor.info.activesound >= Ord(sfx_agrac1)) and
       (actor.info.activesound <= Ord(sfx_agrac4)) then
      TSoundRoutines.S_StartSound(actor, Ord(sfx_agrac1) + TEngineRandomRoutines.P_Random mod 4)
    else
      TMobjSoundRoutines.A_ActiveSound1(actor);
  end;

  if actor.strafecount > 0 then
    Dec(actor.strafecount);
end;

//==============================================================================
//
// A_Chase
//
//==============================================================================
class procedure TMonsterBaseActions.A_Chase(actor: Pmobj_t);
begin
  TStrifeMonsterActions.P_DoChase(actor, false);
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
class procedure TStrifeMonsterActions.A_PeasantPunch(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, 2 * (TEngineRandomRoutines.P_Random mod 5) + 2);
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
class procedure TStrifeMonsterActions.A_ReaverAttack(actor: Pmobj_t);
var
  i: integer;
  slope: fixed_t;
  t: integer;
  shootangle: angle_t;
  damage: integer;
begin
  if actor.target = nil then
    exit;

  TSoundRoutines.S_StartSound(actor, Ord(sfx_reavat));
  TEnemyBaseRoutines.A_FaceTarget(actor);

  slope := TMapBaseRoutines.P_AimLineAttack(actor, actor.angle, 2048 * FRACUNIT);

  for i := 0 to 2 do
  begin
    t := TEngineRandomRoutines.P_Random;
    shootangle := actor.angle + TDelphiRoutines._SHLW(t - TEngineRandomRoutines.P_Random, 20);
    damage := 3 * (TEngineRandomRoutines.P_Random and 7) + 1;

    TMapBaseRoutines.P_LineAttack(actor, shootangle, 2048 * FRACUNIT, slope, damage);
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
class procedure TStrifeMonsterActions.A_BulletAttack(actor: Pmobj_t);
var
  t, damage: integer;
  slope: fixed_t;
  shootangle: angle_t;
begin
  if actor.target = nil then
    exit;

  TSoundRoutines.S_StartSound(actor, Ord(sfx_rifle));
  TEnemyBaseRoutines.A_FaceTarget(actor);

  slope := TMapBaseRoutines.P_AimLineAttack(actor, actor.angle, 2048 * FRACUNIT);
  t := TEngineRandomRoutines.P_Random;
  shootangle := actor.angle + TDelphiRoutines._SHLW(t - TEngineRandomRoutines.P_Random, 19);
  damage := 3 * (TEngineRandomRoutines.P_Random mod 5 + 1);

  TMapBaseRoutines.P_LineAttack(actor, shootangle, 2048 * FRACUNIT, slope, damage);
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
class procedure TStrifeMonsterActions.A_CheckTargetVisible(actor: Pmobj_t);
var
  target: Pmobj_t;
begin
  TEnemyBaseRoutines.A_FaceTarget(actor);

  if TEngineRandomRoutines.P_Random >= 30 then
  begin
    target := actor.target;

    if (target <> nil) or (target.health <= 0) or not TSightRoutines.P_CheckSight(actor, target) or (TEngineRandomRoutines.P_Random < 40) then
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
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
class procedure TStrifeMonsterActions.A_SentinelAttack(actor: Pmobj_t);
var
  mo, mo2: Pmobj_t;
  x, y, z: fixed_t;
  an: angle_t;
  i: integer;
begin
  mo := TMobjRoutines.P_SpawnFacingMissile(actor, actor.target, Ord(MT_L_LASER));
  an := actor.angle div ANGLETOFINEUNIT;

  if (mo.momy <> 0) or (mo.momx <> 0) then
    for i := 8 downto 2 do
    begin
      x := mo.x + TEngineFixedRoutines.FixedMul(TInfoRoutines.mobjinfo[Ord(MT_L_LASER)].radius * i, TEngineTableRoutines.finecosine[an]);
      y := mo.y + TEngineFixedRoutines.FixedMul(TInfoRoutines.mobjinfo[Ord(MT_L_LASER)].radius * i, TEngineTableRoutines.finesine[an]);
      z := mo.z + i * (mo.momz div 4);
      mo2 := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_R_LASER));
      mo2.target := actor;
      mo2.momx := mo.momx;
      mo2.momy := mo.momy;
      mo2.momz := mo.momz;
      TMobjBaseRoutines.P_CheckMissileSpawn(mo2);
    end;

  mo.z := mo.z + mo.momz div 4;
end;

//==============================================================================
//
// A_StalkerThink
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function to drive Stalker logic.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_StalkerThink(actor: Pmobj_t);
var
  statenum: statenum_t;
begin
  if actor.flags and MF_NOGRAVITY <> 0 then
  begin
    if actor.ceilingz - actor.info.height <= actor.z then
      exit;
    statenum := S_SPID_11; // 1020
  end
  else
    statenum := S_SPID_18; // 1027

  TMobjBaseRoutines.P_SetMobjState(actor, statenum);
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
class procedure TStrifeMonsterActions.A_StalkerSetLook(actor: Pmobj_t);
var
  statenum: statenum_t;
begin
  if actor = nil then // weird; totally unnecessary.
    exit;

  if actor.flags and MF_NOGRAVITY <> 0 then
  begin
    if actor.state.nextstate = S_SPID_01 then // 1010
      exit;
    statenum := S_SPID_01; // 1010
  end
  else
  begin
    if actor.state.nextstate = S_SPID_02 then // 1011
      exit;
    statenum := S_SPID_02; // 1011
  end;

  TMobjBaseRoutines.P_SetMobjState(actor, statenum);
end;

//==============================================================================
//
// A_StalkerDrop
//
// [STRIFE] New function
// haleyjd 09/06/10: Dead simple: removes NOGRAVITY status.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_StalkerDrop(actor: Pmobj_t);
begin
  TExtraRoutines.A_NoGravity(actor);
end;

//==============================================================================
//
// A_StalkerScratch
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function for Stalker's attack.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_StalkerScratch(actor: Pmobj_t);
begin
  if actor.flags and MF_NOGRAVITY <> 0 then
  begin
    // Drop him down before he can attack
    TMobjBaseRoutines.P_SetMobjState(actor, S_SPID_11); // 1020
    exit;
  end;

  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, 2 * (TEngineRandomRoutines.P_Random mod 8) + 2);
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
class procedure TStrifeMonsterActions.A_FloatWeave(actor: Pmobj_t);
var
  z, height: fixed_t;
begin
  if actor.threshold <> 0 then
    exit;

  if actor.flags and MF_INFLOAT <> 0 then
    exit;

  height := actor.info.height;         // v2
  z := actor.floorz + 96 * FRACUNIT; // v1

  if z > actor.ceilingz - height - 16 * FRACUNIT then
    z := actor.ceilingz - height - 16 * FRACUNIT;

  if z >= actor.z then
    actor.momz := actor.momz + FRACUNIT
  else
    actor.momz := actor.momz - FRACUNIT;

  if z = actor.z then
    actor.threshold := 4
  else
    actor.threshold := 8;
end;

//==============================================================================
//
// A_RobotMelee
//
// [STRIFE] New function
// haleyjd 09/06/10: Action function for Reaver and Templar melee attacks.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_RobotMelee(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    TSoundRoutines.S_StartSound(actor, Ord(sfx_revbld));
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, 3 * (TEngineRandomRoutines.P_Random mod 8 + 1));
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
class procedure TStrifeMonsterActions.A_TemplarMauler(actor: Pmobj_t);
var
  i, t: integer;
  angle, bangle: angle_t;
  damage: integer;
  slope: integer;
begin
  if actor.target = nil then
    exit;

  TSoundRoutines.S_StartSound(actor, Ord(sfx_pgrdat));
  TEnemyBaseRoutines.A_FaceTarget(actor);
  bangle := actor.angle;
  slope := TMapBaseRoutines.P_AimLineAttack(actor, bangle, 2048 * FRACUNIT);

  for i := 1 to 9 do
  begin
    // haleyjd 09/06/10: Very carefully preserved order of P_Random calls
    damage := (TEngineRandomRoutines.P_Random and 4) * 2;
    t := TEngineRandomRoutines.P_Random;
    angle := bangle + TDelphiRoutines._SHLW(t - TEngineRandomRoutines.P_Random, 19);
    t := TEngineRandomRoutines.P_Random;
    slope := (t - TEngineRandomRoutines.P_Random) * 32 + slope;
    TMapBaseRoutines.P_LineAttack(actor, angle, 2112 * FRACUNIT, slope, damage);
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
class procedure TStrifeMonsterActions.A_CrusaderAttack(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  actor.z := actor.z + (8 * FRACUNIT);

  if TMonsterLocalActions.P_CheckRobotRange(actor) then
  begin
    TEnemyBaseRoutines.A_FaceTarget(actor);
    actor.angle := actor.angle - (ANG90 div 8);
    TMobjRoutines.P_SpawnFacingMissile(actor, actor.target, Ord(MT_C_FLAME));
  end
  else if TMonsterLocalActions.P_CheckMissileRange(actor) then
  begin
    TEnemyBaseRoutines.A_FaceTarget(actor);
    actor.z := actor.z + (16 * FRACUNIT);
    TMobjRoutines.P_SpawnFacingMissile(actor, actor.target, Ord(MT_C_MISSILE));

    actor.angle := actor.angle - (ANG45 div 32);
    actor.z := actor.z - (16 * FRACUNIT);
    TMobjRoutines.P_SpawnFacingMissile(actor, actor.target, Ord(MT_C_MISSILE));

    actor.angle := actor.angle + (ANG45 div 16);
    TMobjRoutines.P_SpawnFacingMissile(actor, actor.target, Ord(MT_C_MISSILE));

    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
    actor.reactiontime := actor.reactiontime + 15;
  end
  else
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));

  actor.z := actor.z - (8 * FRACUNIT);
end;

//==============================================================================
//
// A_CrusaderLeft
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_CrusaderLeft(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
   actor.angle := actor.angle + (ANG90 div 16);
   mo := TMobjRoutines.P_SpawnFacingMissile(actor, actor.target, Ord(MT_C_FLAME));
   mo.momz := FRACUNIT;
   mo.z := mo.z + (16 * FRACUNIT);
end;

//==============================================================================
//
// A_CrusaderRight
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_CrusaderRight(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  actor.angle := actor.angle - (ANG90 div 16);
  mo := TMobjRoutines.P_SpawnFacingMissile(actor, actor.target, Ord(MT_C_FLAME));
  mo.momz := FRACUNIT;
  mo.z := mo.z + (16 * FRACUNIT);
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
class procedure TStrifeMonsterActions.A_CheckTargetVisible2(actor: Pmobj_t);
begin
  if (actor.target = nil) or (actor.target.health <= 0) or
     not TSightRoutines.P_CheckSight(actor, actor.target) then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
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
class procedure TStrifeMonsterActions.A_InqFlyCheck(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);

  // if not in "robot" range, shoot grenades.
  if not TMonsterLocalActions.P_CheckRobotRange(actor) then
    TMobjBaseRoutines.P_SetMobjState(actor, S_ROB3_14); // 1061

  if actor.z <> actor.target.z then
    // Take off all zig!
    if actor.z + actor.height + 54 * FRACUNIT < actor.ceilingz then
      TMobjBaseRoutines.P_SetMobjState(actor, S_ROB3_17); // 1064
end;

//==============================================================================
//
// A_InqGrenade
//
// villsa [STRIFE] new codepointer
// 09/06/10: Inquisitor grenade attack action routine.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_InqGrenade(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);

  actor.z := actor.z + MAXRADIUS;

  // grenade 1
  actor.angle := actor.angle - (ANG45 div 32);
  mo := TMobjRoutines.P_SpawnFacingMissile(actor, actor.target, Ord(MT_INQGRENADE));
  mo.momz := mo.momz + (9 * FRACUNIT);

  // grenade 2
  actor.angle := actor.angle + (ANG45 div 16);
  mo := TMobjRoutines.P_SpawnFacingMissile(actor, actor.target, Ord(MT_INQGRENADE));
  mo.momz := mo.momz + (16 * FRACUNIT);

  actor.z := actor.z - MAXRADIUS;
end;

//==============================================================================
//
// A_InqTakeOff
//
// [STRIFE] New function
// haleyjd 09/06/10: Makes an Inquisitor start flying.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_InqTakeOff(actor: Pmobj_t);
var
  an: angle_t;
  speed, dist: fixed_t;
begin
  if actor.target = nil then
    exit;

  speed := actor.info.speed * (2 * FRACUNIT div 3);

  TSoundRoutines.S_StartSound(actor, Ord(sfx_inqjmp));

  actor.z := actor.z + 64 * FRACUNIT;

  TEnemyBaseRoutines.A_FaceTarget(actor);

  an := actor.angle div ANGLETOFINEUNIT;

  actor.momx := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[an], speed);
  actor.momy := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[an], speed);

  dist := TMapUtilRoutines.P_AproxDistance(actor.target.x - actor.x,
                          actor.target.y - actor.y);

  dist := dist div speed;
  if dist < 1 then
    dist := 1;

  actor.momz := (actor.target.z - actor.z) div dist;
  actor.reactiontime := 60;
  TExtraRoutines.A_NoGravity(actor);
end;

// A_InqFly
//
// [STRIFE] New function
// haleyjd 09/06/10: Handles an Inquisitor in flight.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_InqFly(actor: Pmobj_t);
begin
  if TTickState.LevelTime and 7 = 0 then
    TSoundRoutines.S_StartSound(actor, Ord(sfx_inqjmp));

  dec(actor.reactiontime);
  if (actor.reactiontime < 0) or (actor.momx = 0) or (actor.momy = 0) or
     (actor.z <= actor.floorz) then
  begin
    // Come in for a landing.
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.seestate));
    actor.reactiontime := 0;
    TExtraRoutines.A_Gravity(actor);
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
class procedure TStrifeMonsterActions.A_FireSigilWeapon(actor: Pmobj_t);
var
  choice: integer;
begin
  choice := TEngineRandomRoutines.P_Random mod 5;

  // STRIFE-TODO: Needs verification. This switch is just weird.
  case choice of
    0: A_ProgrammerAttack(actor);
    2: A_FireSigilEOffshoot(actor);
    3: A_SpectreCAttack(actor);
    4: A_SpectreDAttack(actor);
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
class procedure TStrifeMonsterActions.A_ProgrammerAttack(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if actor.target = nil then
    exit;

  mo := TMobjBaseRoutines.P_SpawnMobj(actor.target.x, actor.target.y, ONFLOORZ, Ord(MT_SIGIL_A_GROUND));
  mo.threshold := 25;
  mo.target := actor;
  mo.health := -2;
  mo.tracer := actor.target;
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
class procedure TStrifeMonsterActions.A_Sigil_A_Action(actor: Pmobj_t);
var
  t, x, y, _type: integer;
  mo: Pmobj_t;
begin
  if actor.threshold > 0 then
    dec(actor.threshold);

  t := TEngineRandomRoutines.P_Random;
  actor.momx := actor.momx + ((t and 3) - (TEngineRandomRoutines.P_Random and 3)) * FRACUNIT;
  t := TEngineRandomRoutines.P_Random;
  actor.momy := actor.momy + ((t and 3) - (TEngineRandomRoutines.P_Random and 3)) * FRACUNIT;

  t := TEngineRandomRoutines.P_Random;
  x := 50 * FRACUNIT * ((t and 3) - (TEngineRandomRoutines.P_Random and 3)) + actor.x;
  t := TEngineRandomRoutines.P_Random;
  y := 50 * FRACUNIT * ((t and 3) - (TEngineRandomRoutines.P_Random and 3)) + actor.y;

  if actor.threshold <= 25 then
    _type := Ord(MT_SIGIL_A_ZAP_LEFT)
  else
    _type := Ord(MT_SIGIL_A_ZAP_RIGHT);

  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, ONCEILINGZ, _type);
  mo.momz := -18 * FRACUNIT;
  mo.target := actor.target;
  mo.health := actor.health;

  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y,  ONCEILINGZ, Ord(MT_SIGIL_A_ZAP_RIGHT));
  mo.momz := -18 * FRACUNIT;
  mo.target := actor.target;
  mo.health := actor.health;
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
class procedure TStrifeMonsterActions.A_SpectreEAttack(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if actor.target = nil then
    exit;

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_SIGIL_SE_SHOT));
  mo.health := -2;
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
class procedure TStrifeMonsterActions.A_SpectreCAttack(actor: Pmobj_t);
var
  mo: Pmobj_t;
  i: integer;
begin
  if actor.target = nil then
    exit;

  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + (32 * FRACUNIT), Ord(MT_SIGIL_A_ZAP_RIGHT));
  mo.momz := -18 * FRACUNIT;
  mo.target := actor;
  mo.health := -2;
  mo.tracer := actor.target;

  actor.angle := actor.angle - ANG90;
  for i := 0 to 19 do
  begin
    actor.angle := actor.angle + (ANG90 div 10);
    mo := TMobjRoutines.P_SpawnMortar(actor, Ord(MT_SIGIL_C_SHOT));
    mo.health := -2;
    mo.z := actor.z + (32 * FRACUNIT);
  end;
  actor.angle := actor.angle - ANG90;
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
class procedure TStrifeMonsterActions.A_AlertSpectreC(actor: Pmobj_t);
var
  th: Pthinker_t;
  mo: Pmobj_t;
begin
  th := TTickState.ThinkerCap.next;
  while th <> @TTickState.ThinkerCap do
  begin
    if @th._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(th);
      if mo._type = Ord(MT_SPECTRE_C) then
      begin
         // haleyjd 20140817: [SVE] Fix ghost spectre bug
        if TGameRoutines.G_NeedsCompatibilityMode or (mo.health > 0) then
        begin
          TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(mo.info.seestate));
          mo.target := actor.target;
        end;
        exit;
      end;
    end;
    th := th.next;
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
class procedure TStrifeMonsterActions.A_Sigil_E_Action(actor: Pmobj_t);
begin
  actor.angle := actor.angle + ANG90;
  TMobjRoutines.P_SpawnMortar(actor, Ord(MT_SIGIL_E_OFFSHOOT));

  actor.angle := actor.angle - ANG180;
  TMobjRoutines.P_SpawnMortar(actor, Ord(MT_SIGIL_E_OFFSHOOT));

  actor.angle := actor.angle + ANG90;
  TMobjRoutines.P_SpawnMortar(actor, Ord(MT_SIGIL_E_OFFSHOOT));
end;

//==============================================================================
//
// A_SigilTrail
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SigilTrail(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x - actor.momx,
                    actor.y - actor.momy,
                    actor.z, Ord(MT_SIGIL_TRAIL));

  mo.angle := actor.angle;
  mo.health := actor.health;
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
class procedure TStrifeMonsterActions.A_SpectreDAttack(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if actor.target = nil then
    exit;

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_SIGIL_SD_SHOT));
  mo.health := -2;
  mo.tracer := actor.target;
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
class procedure TStrifeMonsterActions.A_FireSigilEOffshoot(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if actor.target = nil then
    exit;

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_SIGIL_E_OFFSHOOT));
  mo.health := -2;
end;

//==============================================================================
//
// A_ShadowOff
//
// villsa [STRIFE] new codepointer
// 09/06/10: Disables SHADOW and MVIS flags.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ShadowOff(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not (MF_SHADOW or MF_MVIS);
end;

//==============================================================================
//
// A_ModifyVisibility
//
// villsa [STRIFE] new codepointer
// 09/06/10: Turns on SHADOW, and turns off MVIS.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ModifyVisibility(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_SHADOW;
  actor.flags := actor.flags and not MF_MVIS;
end;

//==============================================================================
//
// A_ShadowOn
//
// villsa [STRIFE] new codepointer
// 09/06/10: Turns on SHADOW and MVIS.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ShadowOn(actor: Pmobj_t);
begin
  actor.flags := actor.flags or (MF_SHADOW or MF_MVIS);
end;

//==============================================================================
//
// A_SetTLOptions
//
// villsa [STRIFE] new codepointer
// 09/06/10: Sets SHADOW and/or MVIS based on the thing's spawnpoint options.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SetTLOptions(actor: Pmobj_t);
begin
  if actor.spawnpoint.options and MTF_TRANSLUCENT <> 0 then
    actor.flags := actor.flags or MF_SHADOW;
  if actor.spawnpoint.options and MTF_MVIS <> 0 then
    actor.flags := actor.flags or MF_MVIS;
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
class procedure TStrifeMonsterActions.A_BossMeleeAtk(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, 10 * (TEngineRandomRoutines.P_Random and 9));
end;

//==============================================================================
//
// A_BishopAttack
//
// villsa [STRIFE] new codepointer
// 09/06/10: Bishop's homing missile attack.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_BishopAttack(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  if actor.target = nil then
    exit;

  actor.z := actor.z + MAXRADIUS;

  mo := TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_SEEKMISSILE));
  mo.tracer := actor.target;

  actor.z := actor.z - MAXRADIUS;
end;

//==============================================================================
//
// A_FireHookShot
//
// villsa [STRIFE] new codepointer
// 09/06/10: Action function for the Loremaster's hookshot attack.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_FireHookShot(actor: Pmobj_t);
begin
  if actor.target = nil then
    exit;

  TMobjBaseRoutines.P_SpawnMissile(actor, actor.target, Ord(MT_HOOKSHOT));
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
class procedure TStrifeMonsterActions.A_FireChainShot(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(actor, Ord(sfx_tend));

  TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_CHAINSHOT)); // haleyjd: fixed type

  TMobjBaseRoutines.P_SpawnMobj(actor.x - (actor.momx div 2),
              actor.y - (actor.momy div 2),
              actor.z, Ord(MT_CHAINSHOT));

  TMobjBaseRoutines.P_SpawnMobj(actor.x - actor.momx,
              actor.y - actor.momy,
              actor.z, Ord(MT_CHAINSHOT));
end;

//==============================================================================
//
// A_MissileSmoke
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_MissileSmoke(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  TSoundRoutines.S_StartSound(actor, Ord(sfx_rflite));
  TMobjBaseRoutines.P_SpawnPuff(actor.x, actor.y, actor.z);
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x - actor.momx,
                    actor.y - actor.momy,
                    actor.z, Ord(MT_MISSILESMOKE));

  mo.momz := FRACUNIT;
end;

//==============================================================================
//
// A_SpawnSparkPuff
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnSparkPuff(actor: Pmobj_t);
var
  r: integer;
  mo: Pmobj_t;
  x, y: fixed_t;
begin
  r := TEngineRandomRoutines.P_Random;
  x := (10 * FRACUNIT) * ((r and 3) - (TEngineRandomRoutines.P_Random and 3)) + actor.x;
  r := TEngineRandomRoutines.P_Random;
  y := (10 * FRACUNIT) * ((r and 3) - (TEngineRandomRoutines.P_Random and 3)) + actor.y;

  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, actor.z, Ord(MT_SPARKPUFF));
  TMobjBaseRoutines.P_SetMobjState(mo, S_BNG4_01); // 199
  mo.momz := FRACUNIT;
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
class procedure TStrifeMonsterActions.A_ProgrammerMelee(actor: Pmobj_t);
var
  damage: integer;
begin
  if actor.target = nil then
    exit;

  TEnemyBaseRoutines.A_FaceTarget(actor);
  if TMonsterBaseActions.P_CheckMeleeRange(actor) then
  begin
    damage := 6 * (TEngineRandomRoutines.P_Random mod 10 + 1);

    TSoundRoutines.S_StartSound(actor, Ord(sfx_mtalht));
    TInteractionRoutines.P_DamageMobj(actor.target, actor, actor, damage);
  end;
end;

const
  TRACEANGLE = $E000000;  // villsa [STRIFE] changed from 0xC000000 to 0xE000000

//==============================================================================
//
// A_Tracer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_Tracer(actor: Pmobj_t);
var
  exact: angle_t;
  dist: fixed_t;
  slope: fixed_t;
  dest: Pmobj_t;
begin
  // adjust direction
  dest := actor.tracer;

  if (dest = nil) or (dest.health <= 0) then
    exit;

  // change angle
  exact := TRendererMain.R_PointToAngle2(actor.x, actor.y, dest.x, dest.y);

  if exact <> actor.angle then
  begin
    if exact - actor.angle <= ANG180 then
    begin
      actor.angle := actor.angle + TRACEANGLE;
      if exact - actor.angle > ANG180 then
        actor.angle := exact;
    end
    else
    begin
      actor.angle := actor.angle - TRACEANGLE;
      if exact - actor.angle < ANG180 then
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
// A_Scream
//
//==============================================================================
class procedure TMonsterBaseActions.A_Scream(actor: Pmobj_t);
begin
  TMobjSoundRoutines.A_DeathSound1(actor);
end;

//==============================================================================
//
// A_XScream
//
//==============================================================================
class procedure TStrifeMonsterActions.A_XScream(actor: Pmobj_t);
begin
  if actor.flags and MF_NOBLOOD <> 0 then
  begin
    if actor.info.deathsound <> 0 then
      TMobjSoundRoutines.A_DeathSound1(actor);
    exit;
  end;

  TSoundRoutines.S_StartSound(actor, Ord(sfx_slop));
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
class procedure TStrifeMonsterActions.A_Pain(actor: Pmobj_t);
var
  sound: integer;
begin
  sound := actor.info.painsound;

  if (sound >= Ord(sfx_pespna)) and (sound <= Ord(sfx_pespnd)) then
  begin
    sound := Ord(sfx_pespna) + (TEngineRandomRoutines.P_Random mod 4);
    if actor.flags2_ex and MF2_EX_FULLVOLPAIN <> 0 then
     TSoundRoutines.S_StartSound(nil, sound)
    else
     TSoundRoutines.S_StartSound(actor, sound);
    exit;
  end;

  TMobjSoundRoutines.A_PainSound1(actor);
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
class procedure TStrifeMonsterActions.A_PeasantCrash(actor: Pmobj_t);
begin
  // Set NODIALOG, because you probably wouldn't feel like talking either
  // if somebody just stabbed you in the gut with a punch dagger...
  actor.flags := actor.flags or MF_NODIALOG;

  if TEngineRandomRoutines.P_Random mod 5 = 0 then
  begin
    A_Pain(actor);  // inlined in asm
    dec(actor.health);
  end;

  if actor.health <= 0 then
    TInterRoutines.P_KillMobj(actor.target, actor);
end;

//==============================================================================
//
// A_HideZombie
//
// villsa [STRIFE] new codepointer
// Used by the "Becoming" Acolytes on the Loremaster's level.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_HideZombie(actor: Pmobj_t);
var
  junk: line_t;
begin
  junk.tag := 999;
  TDoorRoutines.EV_DoDoor(@junk, vld_blazeClose);

  if actor.target <> nil then
    if actor.target.player <> nil then
      TEnemyBaseRoutines.P_NoiseAlert(actor.target, actor); // inlined in asm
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
class procedure TStrifeMonsterActions.A_MerchantPain(actor: Pmobj_t);
var
  junk: line_t;
begin
  junk.tag := 999;
  TDoorRoutines.EV_DoDoor(@junk, vld_shopClose);

  if actor.target <> nil then
    if actor.target.player <> nil then
      TEnemyBaseRoutines.P_NoiseAlert(actor.target, actor); // inlined in asm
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
class procedure TStrifeMonsterActions.A_ProgrammerDie(actor: Pmobj_t);
var
  r: integer;
  an: angle_t;
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 24 * FRACUNIT, Ord(MT_PROGRAMMERBASE));

  // haleyjd 20110223: fix add w/ANG180
  r := TEngineRandomRoutines.P_Random;
  an := TDelphiRoutines._SHLW(r - TEngineRandomRoutines.P_Random, 22) + actor.angle + ANG180;
  mo.angle := an;

  TCommonMovementActions.P_ThrustMobj(mo, an, mo.info.speed);  // inlined in asm

  mo.momz := TEngineRandomRoutines.P_Random * 512;
end;

//==============================================================================
//
// A_InqTossArm
//
// villsa [STRIFE] new codepointer
// 09/08/10: Inquisitor death action. Spawns an arm and tosses it.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_InqTossArm(actor: Pmobj_t);
var
  r: integer;
  an: angle_t;
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + (24 * FRACUNIT), Ord(MT_INQARM));

  r := TEngineRandomRoutines.P_Random;
  an := TDelphiRoutines._SHLW(r - TEngineRandomRoutines.P_Random, 22) + actor.angle - ANG90;
  mo.angle := an;

  TCommonMovementActions.P_ThrustMobj(mo, an, mo.info.speed);  // inlined in asm

  mo.momz := TEngineRandomRoutines.P_Random * 1024;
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
class procedure TStrifeMonsterActions.A_SpawnSpectreA(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_SPECTRE_A));
  mo.momz := TEngineRandomRoutines.P_Random * 512;
end;

//==============================================================================
//
// A_SpawnSpectreB
//
// villsa [STRIFE] new codepointer
// 09/08/10: Action function to spawn the Bishop's spectre.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnSpectreB(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_SPECTRE_B));
  mo.momz := TEngineRandomRoutines.P_Random * 512;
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
class procedure TStrifeMonsterActions.A_SpawnSpectreC(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_SPECTRE_C));
  mo.momz := TEngineRandomRoutines.P_Random * 512;
end;

//==============================================================================
//
// A_SpawnSpectreD
//
// villsa [STRIFE] new codepointer
// 09/08/10: Action function to spawn Macil's Spectre.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnSpectreD(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_SPECTRE_D));
  mo.momz := TEngineRandomRoutines.P_Random * 512;
end;

//==============================================================================
//
// A_SpawnSpectreE
//
// villsa [STRIFE] new codepointer
// 09/08/10: Action function to spawn the Loremaster's Spectre.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnSpectreE(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_SPECTRE_E));
  mo.momz := TEngineRandomRoutines.P_Random * 512;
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
class procedure TStrifeMonsterActions.A_SpawnEntity(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 70 * FRACUNIT, Ord(MT_ENTITY));
  mo.momz := 5 * FRACUNIT;

  TMonsterLocalActions.entity_pos_x := mo.x;
  TMonsterLocalActions.entity_pos_y := mo.y;
  TMonsterLocalActions.entity_pos_z := mo.z;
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
class procedure TStrifeMonsterActions.A_EntityDeath(actor: Pmobj_t);
var
  subentity: Pmobj_t;
  an: angle_t;
  dist: fixed_t;
begin
  dist := 2 * TInfoRoutines.mobjinfo[Ord(MT_SUBENTITY)].radius;

  // Subentity One
  an := actor.angle div ANGLETOFINEUNIT;
  subentity := TMobjBaseRoutines.P_SpawnMobj(TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[an], dist) + TMonsterLocalActions.entity_pos_x,
                           TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[an], dist) + TMonsterLocalActions.entity_pos_y,
                           TMonsterLocalActions.entity_pos_z, Ord(MT_SUBENTITY));
  subentity.target := actor.target;
  TEnemyBaseRoutines.A_FaceTarget(subentity);
  TCommonMovementActions.P_ThrustMobj(subentity, subentity.angle, 5120000);

  // Subentity Two
  an := (actor.angle + ANG90) div ANGLETOFINEUNIT;
  subentity := TMobjBaseRoutines.P_SpawnMobj(TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[an], dist) + TMonsterLocalActions.entity_pos_x,
                           TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[an], dist) + TMonsterLocalActions.entity_pos_y,
                            TMonsterLocalActions.entity_pos_z, Ord(MT_SUBENTITY));
  subentity.target := actor.target;
  TCommonMovementActions.P_ThrustMobj(subentity, actor.angle + ANG90, 4);
  TEnemyBaseRoutines.A_FaceTarget(subentity);

  // Subentity Three
  an := (actor.angle - ANG90) div ANGLETOFINEUNIT;
  subentity := TMobjBaseRoutines.P_SpawnMobj(TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[an], dist) + TMonsterLocalActions.entity_pos_x,
                           TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[an], dist) + TMonsterLocalActions.entity_pos_y,
                           TMonsterLocalActions.entity_pos_z, Ord(MT_SUBENTITY));
  subentity.target := actor.target;
  TCommonMovementActions.P_ThrustMobj(subentity, actor.angle - ANG90, 4);
  TEnemyBaseRoutines.A_FaceTarget(subentity);
end;

//==============================================================================
//
// A_SpawnZombie
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnZombie(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_ZOMBIE));
end;

//==============================================================================
//
// A_ZombieInSpecialSector
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ZombieInSpecialSector(actor: Pmobj_t);
var
  sector: Psector_t;
  force: fixed_t;
  angle: angle_t;
  tagval: integer;
begin
  sector := Psubsector_t(actor.subsector).sector;
  if actor.z <> sector.floorheight then
    exit;

  if sector.special <= 15 then
    TInteractionRoutines.P_DamageMobj(actor, nil, nil, 999)
  else if sector.special = 18 then
  begin
    tagval := sector.tag - 100;
    force := (tagval mod 10) * 4096;
    angle := TDelphiRoutines._SHLW(tagval div 10, 29);
    TCommonMovementActions.P_ThrustMobj(actor, angle, force);  // inlined in asm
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
class procedure TStrifeMonsterActions.A_CrystalExplode(actor: Pmobj_t);
var
  sector: Psector_t;
  rubble: Pmobj_t;
  i, r: integer;
begin
  sector := Psubsector_t(actor.subsector).sector;
  sector.lightlevel := 0;
  sector.floorheight := TSpecBaseRoutines.P_FindLowestFloorSurrounding(sector);

  // spawn rubble
  for i := 0 to 7 do
  begin
    rubble := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_RUBBLE1) + i);
    r := TEngineRandomRoutines.P_Random;
    rubble.momx := ((r and $0f) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
    r := TEngineRandomRoutines.P_Random;
    rubble.momy := ((r and 7) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
    rubble.momz := ((TEngineRandomRoutines.P_Random and 3) + 7) * FRACUNIT;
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
  i: integer;
  msg: string;
begin
  msg := TDehMainRoutines.DEH_GetString('You''ve freed the prisoners!');

  for i := 0 to MAXPLAYERS - 1 do
  begin
    TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[i], Ord(SPR_TOKN), MT_TOKEN_QUEST13);
    TGameSession.Players[i]._message := ShortString(msg);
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
  i: integer;
  msg: string;
begin
  msg := TDehMainRoutines.DEH_GetString('You''ve destroyed the Converter!');

  for i := 0 to MAXPLAYERS - 1 do
  begin
    TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[i], Ord(SPR_TOKN), MT_TOKEN_QUEST25);
    TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[i], Ord(SPR_TOKN), MT_TOKEN_STAMINA);
    TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[i], Ord(SPR_TOKN), MT_TOKEN_NEW_ACCURACY);
    TGameSession.Players[i]._message := ShortString(msg);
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
class procedure TStrifeMonsterActions.A_QuestMsg(actor: Pmobj_t);
var
  name: string;
  i: integer;
  quest: Cardinal;
begin
  // get name
  name := TDehMainRoutines.DEH_GetString(TInfoRoutines.mobjinfo[Ord(MT_TOKEN_QUEST1) - 1 + actor.info.speed].name2);

  // give quest and display message to players
  quest := TDelphiRoutines._SHLW(1, actor.info.speed - 1);
  for i := 0 to MAXPLAYERS - 1 do
  begin
    TGameSession.Players[i]._message := ShortString(name);
    TGameSession.Players[i].questflags := TGameSession.Players[i].questflags or quest;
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
class procedure TStrifeMonsterActions.A_ExtraLightOff(actor: Pmobj_t);
var
  p: Pplayer_t;
begin
  if actor.target = nil then
    exit;

  p := actor.target.player;
  if p = nil then
    exit;

  p.extralight := 0;
end;

//==============================================================================
//
// A_CrystalRadiusAtk
//
// villsa [STRIFE] new codepointer
// 09/08/10: Called by the power crystal when it dies.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_CrystalRadiusAtk(actor: Pmobj_t);
var
  p: Pplayer_t;
begin
  TMapBaseRoutines.P_RadiusAttack(actor, actor.target, 512);

  if actor.target = nil then
    exit;

  p := actor.target.player;
  if p = nil then
    exit;

  // set extralight to 5 for near full-bright
  p.extralight := 5;
end;

//==============================================================================
// P_DeathExplode
//
// A_DeathExplode5
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TMonsterLocalActions.P_DeathExplode(actor: Pmobj_t; damage: integer);
begin
  TMapBaseRoutines.P_RadiusAttack(actor, actor.target, damage);
  if actor.target <> nil then
    if actor.target.player <> nil then
      TEnemyBaseRoutines.P_NoiseAlert(actor.target, actor);
end;

//==============================================================================
//
// A_DeathExplode5
//
//==============================================================================
class procedure TStrifeMonsterActions.A_DeathExplode5(actor: Pmobj_t);
begin
  TMonsterLocalActions.P_DeathExplode(actor, 192);
end;

//==============================================================================
//
// A_DeathExplode1
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_DeathExplode1(actor: Pmobj_t);
begin
  TMonsterLocalActions.P_DeathExplode(actor, 128);
end;

//==============================================================================
//
// A_DeathExplode2
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_DeathExplode2(actor: Pmobj_t);
begin
  TMonsterLocalActions.P_DeathExplode(actor, 64);
end;

//==============================================================================
//
// A_DeathExplode3
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_DeathExplode3(actor: Pmobj_t);
begin
  TMonsterLocalActions.P_DeathExplode(actor, 32);
end;

//==============================================================================
//
// A_RaiseAlarm
//
// villsa [STRIFE] new codepointer
// 09/08/10: Set off the infamous alarm. This is just a noise alert.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_RaiseAlarm(actor: Pmobj_t);
begin
  if actor.target <> nil then
    if actor.target.player <> nil then
      TEnemyBaseRoutines.P_NoiseAlert(actor.target, actor); // inlined in asm
end;

//==============================================================================
//
// A_MissileTick
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_MissileTick(actor: Pmobj_t);
begin
  dec(actor.reactiontime);
  if actor.reactiontime <= 0 then
  begin
    TMobjBaseRoutines.P_ExplodeMissile(actor);
    actor.flags := actor.flags and not MF_MISSILE;
  end;
end;

//==============================================================================
//
// A_SpawnGrenadeFire
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_SpawnGrenadeFire(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_PFLAME));
end;

//==============================================================================
//
// A_NodeChunk
//
// villsa [STRIFE] - new codepointer
// Throw out "nodes" from a spectral entity
//
//==============================================================================
class procedure TStrifeMonsterActions.A_NodeChunk(actor: Pmobj_t);
var
  r: integer;
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 10 * FRACUNIT, Ord(MT_NODE));
  r := TEngineRandomRoutines.P_Random;
  mo.momx := ((r and $0f) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
  r := TEngineRandomRoutines.P_Random;
  mo.momy := ((r and 7) - (TEngineRandomRoutines.P_Random and $0f)) * FRACUNIT;
  mo.momz := (TEngineRandomRoutines.P_Random and $0f) * FRACUNIT;
end;

//==============================================================================
//
// A_HeadChunk
//
// villsa [STRIFE] - new codepointer
// Throw out the little "eye"-like object from a spectral entity when it dies.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_HeadChunk(actor: Pmobj_t);
var
  r: integer;
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 10 * FRACUNIT, Ord(MT_SPECTREHEAD));
  r := TEngineRandomRoutines.P_Random;
  mo.momx := ((r and 7) - (TEngineRandomRoutines.P_Random and $0f)) * FRACUNIT;
  r := TEngineRandomRoutines.P_Random;
  mo.momy := ((r and $0f) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
  mo.momz := (TEngineRandomRoutines.P_Random and 7) * FRACUNIT;
end;

//==============================================================================
//
// A_BurnSpread
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_BurnSpread(actor: Pmobj_t);
var
  t: integer;
  mo: Pmobj_t;
  x, y: fixed_t;
begin
  actor.momz := actor.momz - (8 * FRACUNIT);

  t := TEngineRandomRoutines.P_Random;
  actor.momx := actor.momx + ((t and 3) - (TEngineRandomRoutines.P_Random and 3)) * FRACUNIT;
  t := TEngineRandomRoutines.P_Random;
  actor.momy := actor.momy + ((t and 3) - (TEngineRandomRoutines.P_Random and 3)) * FRACUNIT;

  TSoundRoutines.S_StartSound(actor, Ord(sfx_lgfire));

  if actor.flags and MF_DROPPED <> 0 then
    exit; // not the parent

  // haleyjd 20110223: match order of calls in binary
  y := actor.y + (((TEngineRandomRoutines.P_Random + 12) and 31) * FRACUNIT);
  x := actor.x + (((TEngineRandomRoutines.P_Random + 12) and 31) * FRACUNIT);

  // spawn child
  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, actor.z + (4 * FRACUNIT), Ord(MT_PFLAME));

  t := TEngineRandomRoutines.P_Random;
  mo.momx := mo.momx + ((t and 7) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
  t := TEngineRandomRoutines.P_Random;
  mo.momy := mo.momy + ((t and 7) - (TEngineRandomRoutines.P_Random and 7)) * FRACUNIT;
  mo.momz := mo.momz - FRACUNIT;
  mo.flags := mo.flags or MF_DROPPED;
  mo.reactiontime := (TEngineRandomRoutines.P_Random and 3) + 2;
end;

//==============================================================================
//
// A_Explode
//
//==============================================================================
class procedure TStrifeMonsterActions.A_Explode(thingy: Pmobj_t);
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
class procedure TStrifeMonsterActions.A_BossDeath(actor: Pmobj_t);
var
  th: Pthinker_t;
  mo: Pmobj_t;
  junk: line_t;
  i: integer;
begin
  if TGameSession.GameMap = 7 then
  begin
    if actor.flags4_ex and MF4_EX_MAP07BOSS1 <> 0 then
    begin
      junk.tag := 666;
      TFloorRoutines.EV_DoFloor(@junk, lowerFloorToLowest);
    end
    else if actor.flags4_ex and MF4_EX_MAP07BOSS2 <> 0 then
    begin
      junk.tag := 667;
      TFloorRoutines.EV_DoFloor(@junk, raiseToTexture);
    end;
  end;

  // only the following types can be a boss:
  if actor._type <> Ord(MT_CRUSADER) then
    if actor._type <> Ord(MT_SPECTRE_A) then
      if actor._type <> Ord(MT_SPECTRE_B) then
        if actor._type <> Ord(MT_SPECTRE_C) then
          if actor._type <> Ord(MT_SPECTRE_D) then
            if actor._type <> Ord(MT_SPECTRE_E) then
              if actor._type <> Ord(MT_SUBENTITY) then
                if actor._type <> Ord(MT_PROGRAMMER) then
                  exit;

  // check for a living player
  i := 0;
  while i < MAXPLAYERS do
  begin
    if TGameSession.PlayerInGame[i] and (TGameSession.Players[i].health > 0) then
      break;
    inc(i);
  end;

  if i = MAXPLAYERS then
    exit; // everybody's dead.

  // check for a still living boss
  th := TTickState.ThinkerCap.next;
  while th <> @TTickState.ThinkerCap do
  begin
    if @th._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(th);
      if (mo <> actor) and (mo._type = actor._type) and (mo.health > 0) then
        exit; // one is still alive.
    end;
    th := th.next;
  end;

  // Victory!
  case actor._type of
    Ord(MT_CRUSADER):
      begin
        junk.tag := 667;
        TFloorRoutines.EV_DoFloor(@junk, lowerFloorToLowest);
      end;

    Ord(MT_SPECTRE_A):
      begin
        TDialogRoutines.P_GiveVoiceObjective('VOC95', 'LOG95', 0);
        junk.tag := 999;
        TFloorRoutines.EV_DoFloor(@junk, lowerFloorToLowest);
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
        th := TTickState.ThinkerCap.next;
        while th <> @TTickState.ThinkerCap do
        begin
          if @th._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
          begin
            mo := Pmobj_t(th);

            // KILL ALL ORACLES! RAWWR!
            if (mo <> actor) and (mo._type = Ord(MT_ORACLE)) and (mo.health > 0) then
              TInterRoutines.P_KillMobj(actor, mo);
          end;
          th := th.next;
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
        junk.tag := 222;         // Open the exit door again;
        TDoorRoutines.EV_DoDoor(@junk, vld_open); // Note this is NOT the Loremaster door...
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
        junk.tag := 666;
        TFloorRoutines.EV_DoFloor(@junk, lowerFloorToLowest);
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
class procedure TStrifeMonsterActions.A_AcolyteSpecial(actor: Pmobj_t);
var
  i: integer;
  th: Pthinker_t;
  mo: Pmobj_t;
begin
  if actor._type <> Ord(MT_GUARD8) then
    exit; // must be MT_GUARD8

  i := 0;
  while i < MAXPLAYERS do
  begin
    if TGameSession.PlayerInGame[i] and (TGameSession.Players[i].health > 0) then
      break;
    inc(i);
  end;

  if i = 8 then
    exit;

  th := TTickState.ThinkerCap.next;
  while th <> @TTickState.ThinkerCap do
  begin
    if @th._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      mo := Pmobj_t(th);
      // Found a living MT_GUARD8?
      if (mo <> actor) and (mo._type = actor._type) and (mo.health > 0) then
        exit;
    end;
    th := th.next;
  end;

  // All MT_GUARD8 are dead, give quest token #7 to all players
  for i := 0 to MAXPLAYERS - 1 do
    TDialogRoutines.P_GiveItemToPlayer(@TGameSession.Players[i], Ord(SPR_TOKN), MT_TOKEN_QUEST7);

  // play voice, give objective
  TDialogRoutines.P_GiveVoiceObjective('VOC14', 'LOG14', 0);
end;

//==============================================================================
//
// A_InqChase
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_InqChase(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(actor, Ord(sfx_inqact));
  TMonsterBaseActions.A_Chase(actor);
end;

//==============================================================================
//
// A_StalkerChase
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_StalkerChase(actor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(actor, Ord(sfx_spdwlk));
  TMonsterBaseActions.A_Chase(actor);
end;

//==============================================================================
//
// A_PlayerScream
//
// [STRIFE]
// * Modified to eliminate gamemode check and to use Strife sound.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_PlayerScream(mo: Pmobj_t);
var
  sound: integer;
begin
  // villsa [STRIFE] don't check for gamemode
  if mo.health < -50 then
  // IF THE PLAYER DIES
  // LESS THAN -50% WITHOUT GIBBING
    sound := Ord(sfx_plxdth) // villsa [STRIFE] different sound
  else
    sound := Ord(sfx_pldeth);

  TSoundRoutines.S_StartSound(mo, sound);
end;

//==============================================================================
//
// A_TeleportBeacon
//
// villsa [STRIFE] - new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_TeleportBeacon(actor: Pmobj_t);
var
  mobj, fog, targ: Pmobj_t;
  fog_x, fog_y: fixed_t;
begin
  if actor.target <> TGameSession.Players[actor.miscdata].mo then
    actor.target := TGameSession.Players[actor.miscdata].mo;

  mobj := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, ONFLOORZ, Ord(MT_REBEL1));

  // haleyjd 20141024: missing code from disassembly; transfer allegiance
  // originally from master player to the rebel.
  mobj.miscdata := actor.miscdata;

  if not TMapBaseRoutines.P_TryMove(mobj, mobj.x, mobj.y) then
  begin
    // Rebel is probably stuck in something.. too bad
    TMobjBaseRoutines.P_RemoveMobj(mobj);
    exit;
  end;

  // beacon no longer special
  actor.flags := actor.flags and not MF_SPECIAL;

  // 20160306: set rebel threshold
  mobj.threshold := 100;

  // set color and flags
  mobj.flags := mobj.flags or ((actor.miscdata shl MF_TRANSSHIFT) or MF_NODIALOG);  // JVAL SOS maybe change flags to LongWord
  mobj.target := nil;

  // double Rebel's health in deathmatch mode
  if TGameSession.DeathMatch <> 0 then
    mobj.health := mobj.health * 2;

  if actor.target <> nil then
  begin
    targ := actor.target.target;
    if targ <> nil then
      if (targ._type <> Ord(MT_REBEL1)) or (targ.miscdata <> mobj.miscdata) then
        mobj.target := targ;
  end;

  TMobjBaseRoutines.P_SetMobjState(mobj, statenum_t(mobj.info.seestate));
  mobj.angle := actor.angle;

  fog_x := mobj.x + TEngineFixedRoutines.FixedMul(20 * FRACUNIT, TEngineTableRoutines.finecosine[actor.angle div ANGLETOFINEUNIT]);
  fog_y := mobj.y + TEngineFixedRoutines.FixedMul(20 * FRACUNIT, TEngineTableRoutines.finesine[actor.angle div ANGLETOFINEUNIT]);

  fog := TMobjBaseRoutines.P_SpawnMobj(fog_x, fog_y, mobj.z, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(fog, Ord(sfx_telept));

  dec(actor.health);
  if actor.health < 0 then
    TMobjBaseRoutines.P_RemoveMobj(actor);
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
class procedure TStrifeMonsterActions.A_BodyParts(actor: Pmobj_t);
var
  typ: integer;
  mo: Pmobj_t;
  an: angle_t;
begin
  if actor.flags and MF_NOBLOOD <> 0 then // Robots are flagged NOBLOOD
    typ := Ord(MT_JUNK)
  else
    typ := Ord(MT_MEAT);

  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + (24 * FRACUNIT), typ);
  if typ = Ord(MT_MEAT) then
    if actor.bloodcolor <> 0 then
      TRendererTranslations.R_SetMobjBloodTranslation(mo, actor.bloodcolor);
  TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(mo.info.spawnstate + (TEngineRandomRoutines.P_Random mod 19)));

  an := (TEngineRandomRoutines.P_Random * 8192) div 256;
  mo.angle := an * ANGLETOFINEUNIT;

  mo.momx := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[an], (TEngineRandomRoutines.P_Random and $0f) * FRACUNIT);
  mo.momy := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finesine[an], (TEngineRandomRoutines.P_Random and $0f) * FRACUNIT);
  mo.momz := (TEngineRandomRoutines.P_Random and $0f) * FRACUNIT;
end;

//==============================================================================
//
// A_ClaxonBlare
//
// [STRIFE] New function
// haleyjd 09/08/10: The ever-dreadful Strife alarm!
//
//==============================================================================
class procedure TStrifeMonsterActions.A_ClaxonBlare(actor: Pmobj_t);
begin
  // Timer ran down?
  dec(actor.reactiontime);
  if actor.reactiontime < 0 then
  begin
    // reset to initial state
    actor.target := nil;
    actor.reactiontime := actor.info.reactiontime;

    // listen for more noise
    A_Listen(actor);

    // If we heard something, stay on for a while,
    // otherwise return to spawnstate.
    if actor.target <> nil then
      actor.reactiontime := 50
    else
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.spawnstate));
  end;

  // When almost ran down, clear the soundtarget so it doesn't
  // retrigger the alarm.
  // Also, play the harsh, grating claxon.
  if actor.reactiontime = 2 then
    Psubsector_t(actor.subsector).sector.soundtarget := nil
  else if actor.reactiontime > 50 then
    TSoundRoutines.S_StartSound(actor, Ord(sfx_alarm));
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
class procedure TStrifeMonsterActions.A_ActiveSoundSTRF(actor: Pmobj_t);
begin
  if actor.info.activesound <> 0 then
    if TTickState.LevelTime and 7 = 0 then // haleyjd: added parens
    begin
      if (actor.flags2_ex and MF2_EX_FULLVOLACTIVE <> 0) then
        TSoundRoutines.S_StartSound(actor, actor.info.activesound)
      else
        TSoundRoutines.S_StartSound(actor, actor.info.activesound);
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
class procedure TStrifeMonsterActions.A_ClearSoundTarget(actor: Pmobj_t);
begin
  Psubsector_t(actor.subsector).sector.soundtarget := nil;
end;

//==============================================================================
//
// A_DropBurnFlesh
//
// villsa [STRIFE] new codepointer
//
//==============================================================================
class procedure TStrifeMonsterActions.A_DropBurnFlesh(actor: Pmobj_t);
var
  mo: Pmobj_t;
  typ: integer;
begin
  typ := actor._type;

  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + (24 * FRACUNIT), Ord(MT_BURNDROP));
  mo.momz := -FRACUNIT;

  actor._type := Ord(MT_SFIREBALL);
  TMapBaseRoutines.P_RadiusAttack(actor, actor, 64);
  actor._type := typ;
end;

//==============================================================================
//
// A_FlameDeath
//
// villsa [STRIFE] new codepointer
// 09/06/10: Death animation for flamethrower fireballs.
//
//==============================================================================
class procedure TStrifeMonsterActions.A_FlameDeath(actor: Pmobj_t);
begin
  TExtraRoutines.A_NoGravity(actor);
  actor.momz := (TEngineRandomRoutines.P_Random and 3) * FRACUNIT;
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
class procedure TStrifeMonsterActions.A_ClearForceField(actor: Pmobj_t);
var
  i: integer;
  sec: Psector_t;
  secline: Pline_t;
  sn: integer;
begin
  actor.flags := actor.flags and not (MF_SOLID or MF_SPECIAL);
  sec := Psubsector_t(actor.subsector).sector;

  for i := 0 to sec.linecount - 1 do
  begin
    secline := sec.lines[i];
    // BUG: will crash if 1S line has TWOSIDED flag!
    if secline.flags and ML_TWOSIDED = 0 then
      continue;
    if secline.special <> 148 then
      continue;

    secline.flags := secline.flags and not ML_BLOCKING;
    secline.special := 0;
    sn := secline.sidenum[0];
    if sn >= 0 then
      TSetupBaseRoutines.sides[sn].midtexture := 0;
    sn := secline.sidenum[1];
    if sn >= 0 then
      TSetupBaseRoutines.sides[sn].midtexture := 0;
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
        mo.flags := mo.flags or MF_SHOOTABLE;
        TInteractionRoutines.P_DamageMobj(mo, nil, nil, 10000);
      end;
    end;
   think := think.next;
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
  if actor.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
  begin
    if actor.target.flags and MF_SHADOW <> 0 then
      actor.angle := actor.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 22)
    else if actor.target.flags and MF_MVIS <> 0 then
      actor.angle := actor.angle + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 23);
  end;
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
  actor.flags := actor.flags and not (MF_INFLOAT or MF_FEETCLIPPED);
  // villsa [STRIFE]
  if TMobjRoutines.P_GetTerrainType(actor) <> FLOOR_SOLID then
  begin
    actor.flags := actor.flags or MF_FEETCLIPPED;
    actor.floorclip := FOOTCLIPSIZE;
  end
  else
    actor.floorclip := 0;
end;

//==============================================================================
//
// TEnemyGameRules.NoTarget
//
//==============================================================================
class procedure TEnemyGameRules.NoTarget(actor: Pmobj_t);
begin
  // villsa [STRIFE] don't bomb out and instead set spawnstate
  TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.spawnstate));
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
  result := TItemsState.weaponinfo[Ord(player.readyweapon)].mbf21bits and WPF_FLEEMELEE <> 0;
end;

end.

