{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAI: spawn, activation and its scripts }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.h, AI.cpp, AI_events.cpp (idAI:    }
{  Spawn, Think, SetChatSound, Hide, Show, Activate, UpdateAIScript, Turn,    }
{  GetTalkState, SetAAS, AnimMove, StaticMove, DeadMove, Killed, FlyMove,    }
{  FlyTurn, AdjustFlyHeight, UpdateAnimationControllers for who flies,       }
{  Event_RealKill, the script variables, the enemy in Think, StaticMove and   }
{  AnimMove, the chatter of the combat in SetChatSound). The movement by      }
{  animation, to an entity or a position, around the obstacles, the sight of  }
{  the enemy (AI.Enemy), the melee (AI.Melee, DamageFeedback), the death     }
{  with its ragdoll and the cinematics (PlayCinematic, AI.Cinematic).          }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AI;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Animation.Intf, DelphiDoom.D3Game.AI.Turn,
  DelphiDoom.D3Game.AI.Move.Types, DelphiDoom.D3Game.AI.Movement, DelphiDoom.D3Game.GravityCVar.Intf,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Physics.Monster, DelphiDoom.D3Game.AI.Avoidance,
  DelphiDoom.D3Game.AI.Kick, DelphiDoom.Aas.D3.Avoid.Intf, DelphiDoom.D3Game.AI.Missile,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.AI.Sight.Intf, DelphiDoom.D3Game.AI.Enemy,
  DelphiDoom.D3Game.AI.Melee, DelphiDoom.D3Game.AI.Cinematic, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.D3Game.AI.Particles,
  DelphiDoom.D3Game.AI.Flight;

type
  /// <summary>talkState_t, with the values the scripts give to <c>setTalkState</c></summary>
  TD3TalkState = (Never, Dead, Ok, Busy);

  /// <summary>
  ///   idAI: a monster or a character as a spawned, animated entity. It is hidden or visible and solid as the original
  ///   at the spawn. When visible or hidden it runs the script of its object (a hidden one without the animation
  ///   states), and a visible one walks to the goal of its move with the motion of its animation, around the
  ///   obstacles, and turns toward its ideal yaw. A flying one is moved by its velocity (<c>FlyMove</c>); a sliding
  ///   one walks. It sees its enemy (the scripts
  ///   find it and set it), shoots at it and hits it in melee.
  /// </summary>
  TD3AI = class(TD3Actor)
  strict private
    FNumCinematics: Integer;
    // nil before the spawn
    FCinematic: TD3AICinematic;
    FActivated: Boolean;
    FTalkTarget: TD3EntityPtr;
    FWakeOnFlashlight: Boolean;
    FChatTime: Integer;
    FAllowMovement: Boolean;
    FAllowHiddenMovement: Boolean;
    FAllowJointMod: Boolean;
    FTurning: TD3AITurn;
    FTalkState: TD3TalkState;
    FGravity: ID3GravityCVar;
    FMovement: TD3AIMovement;
    // the class reference is for the calls of the monster, the interface keeps the body alive
    FBody: TD3PhysicsMonster;
    FBodyReference: ID3Physics;
    FDisableGravity: Boolean;
    FIgnoreObstacles: Boolean;
    // nil without the monster physics
    FAvoidance: TD3AIAvoidance;
    FAvoidBody: IAvoidBody;
    FKick: TD3AIKick;
    // nil in a world that is not a game
    FMissile: TD3AIMissile;
    // nil in a world that is not a game
    FEnemy: TD3AIEnemy;
    // nil in a world that is not a game
    FMelee: TD3AIMelee;
    // nil in a world that is not a game
    FParticles: TD3AIParticles;
    FFlight: TD3AIFlight;
    // flyTiltJoint: the joint that leans when the AI flies; without it the whole body does
    FFlyTiltJoint: Integer;
    // missileLaunchOffset: one entry per animation and one for the number 0
    FAttackOffsets: TArray<TIdVec3>;
    FNoShadow: Boolean;
    function MoveToCoverFrom(const AEntity: TD3Entity; const AHideFromPosition: TIdVec3): Boolean;
    procedure SpawnAI;
    procedure CalculateAttackOffsets;
    function IsFoe: TD3FoeFunc;
    function MoveToAttackPositionOf(const AEntity: TD3Entity; const AAnim: Integer): Boolean;
    procedure InstallAvoidance;
    function AvoidObstacles(const AGoal: TIdVec3): TIdVec3;
    procedure StaticMove;
    function InstallMonsterPhysics: Boolean;
    procedure SetAas;
    function CreateMoveBody: TD3MoveBody;
    function GetFloorPosOf(const AEntity: TD3Entity): TIdVec3;
    /// <summary>
    ///   The attack that lasts while the AI moves (attackBegin: the leap of the imp, the charge): near enough to the
    ///   enemy it does its damage and ends, and nothing is kicked
    /// </summary>
    function HitWithAttack: Boolean;
    procedure AnimMove;
    /// <summary>
    ///   idAI::FlyMove: the velocity seeks the point to go to, bobs, goes to the height of the enemy and to the speed
    ///   of the move (a straight move keeps the one it has); what blocks the way for good makes the AI feel it for
    ///   half a second
    /// </summary>
    procedure FlyMove;
    function FlyVelocity: TIdVec3;
    procedure AdjustFlyHeight(var AVelocity: TIdVec3; const AGoal: TIdVec3);
    procedure FlyTurn;
    procedure ReadFlightKeys;
    /// <summary>Who is charged: the origin of the enemy, for a flying AI over its eyes by the fly offset</summary>
    function ChargeDestination(const AEnemy: TD3Entity): TIdVec3;
    function MoveOutOfRangeOf(const AEntity: TD3Entity; const ARange: Single): Boolean;
    /// <summary>idAI::MoveToEnemyHeight</summary>
    function GoToEnemyHeight: Boolean;
    procedure DeadMove;
    function GetMoveDelta(const AOldAxis, AAxis: TIdMat3): TIdVec3;
    procedure ReadTurnAndTalk;
    procedure Turn;
    procedure SetTurnWeights(const AFraction: Single);
    procedure SetBodyContents;
    procedure SetChatSound;
    procedure StartAmbientSound;
    procedure EventActivate(const AActivator: TD3Entity);
    procedure PlayCinematic;
    procedure UpdateCinematicVisuals;
    procedure SetFlag(const AName: AnsiString; const AValue: Boolean);
    function GetFlag(const AName: AnsiString): Boolean;
    procedure UpdateAIScript;
    procedure ClearFrameFlags;
    procedure SpawnDrops;
    function CreateShooter: ID3MissileShooter;
    function CreateMelee: TD3AIMelee;
    function CreateEnemyOwner: TD3EnemyOwner;
    function SightEye: TD3SightEye;
    function HasEnemy: Boolean;
    procedure SetSpecialDamage(const AInflictor: TD3Entity);
  public
    /// <summary>An AI facing yaw 0 that nobody can talk to until it is spawned</summary>
    /// <param name="AGravity">g_gravity; nil for the default value</param>
    /// <param name="ASmokeEmitter">the smoke of the game for the particles; nil without it</param>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const AAnimation: ID3Animation; const AGravity: ID3GravityCVar = nil;
      const ASmokeEmitter: ID3SmokeEmitter = nil);
    /// <summary>Frees the turning state</summary>
    destructor Destroy; override;
    /// <summary>idAI::Spawn (the classes above it have run)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> line of <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>idAI::Think: the scripts, the movement by animation, the blink, animation, presentation</summary>
    procedure Think; override;
    /// <summary>
    ///   idAI::UpdateAnimationControllers: what idActor does, and an AI that flies leans into its turns
    ///   (AdjustFlyingAngles); the focus of the eyes and of the head is not ported
    /// </summary>
    function UpdateAnimationControllers: Boolean; override;
    /// <summary>idAI::GetEnemy: the entity of the enemy, nil without one</summary>
    function EnemyOf: TD3Entity;
    /// <summary>
    ///   idAI::Killed: <c>AI_SPECIAL_DAMAGE</c> from the <c>special_damage</c> of the inflictor; the AI is dead, not
    ///   solid, becomes a ragdoll if it has one, its targets are activated by the attacker and its script goes to
    ///   <c>state_Killed</c>; the drops of <c>def_drops</c> are spawned. Killed again, it only feels it
    ///   (<c>AI_PAIN</c>, <c>AI_DAMAGE</c>). The attacker it attacks on damage alerts the others (AlertAI) and becomes its enemy; a player that kills it,
    ///   not with the soul cube, gets a soul (AddAIKill).
    /// </summary>
    procedure Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer); override;
    /// <summary>
    ///   idAI::Pain: <c>AI_PAIN</c> is the pain of idActor, <c>AI_DAMAGE</c> is set, the eyes blink, and a hit by
    ///   someone else gives <c>AI_SPECIAL_DAMAGE</c> from the inflictor (the enemy it makes is not ported)
    /// </summary>
    function Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer): Boolean; override;
    /// <summary>
    ///   idAI::ApplyImpulse: no impulse for an AI that moves <c>MOVETYPE_STATIC</c> or <c>MOVETYPE_SLIDE</c> (it would
    ///   knock it off its path), the impulse of idActor for the others
    /// </summary>
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3); override;
    /// <summary>idAI::Event_RealKill (<c>kill</c> posts it): no health, the figure at rest, killed by itself</summary>
    procedure RealKill;
    /// <summary>
    ///   idAI::Event_StopThinking: the AI stops thinking (its physics still runs) and the thread of its script stops
    ///   after the event (the original stops the thread that calls it, which is that one in the scripts)
    /// </summary>
    procedure StopThinking;
    /// <summary>idAI::Event_SetHealth: the health, damage taken again, AI_DEAD from the sign of the health</summary>
    procedure SetHealth(const AHealth: Integer);
    /// <summary>idAI::Hide: not solid, no damage, silent</summary>
    procedure Hide; override;
    /// <summary>idAI::Show</summary>
    procedure Show; override;
    /// <summary>idAI::DormantBegin: the particles are off and the AI leaves the enemy list of its enemy</summary>
    procedure DormantBegin; override;
    /// <summary>idAI::DormantEnd: the AI goes back into the enemy list of its enemy and its particles start</summary>
    procedure DormantEnd; override;
    /// <summary>A monster that thinks and has an enemy goes; without one it is safe to ignore</summary>
    function GoesForCinematic: Boolean; override;
    /// <summary>idAI::Event_CanBecomeSolid: nothing that takes damage stands where the body would be</summary>
    function CanBecomeSolid: Boolean;
    /// <summary>idAI::Event_BecomeSolid</summary>
    procedure BecomeSolid;
    /// <summary>idAI::StopMove( MOVE_STATUS_DONE )</summary>
    procedure StopMove;
    /// <summary>idAI::Event_MoveToEntity</summary>
    procedure MoveToEntity(const AEntity: TD3Entity);
    /// <summary>idAI::move.moveStatus</summary>
    function GetMoveStatus: TD3MoveStatus;
    /// <summary>idAI::Event_MoveToPosition</summary>
    procedure MoveToPosition(const APosition: TIdVec3);
    /// <summary>idAI::Event_SetMoveType; a value out of the range is an error of the game</summary>
    procedure SetMoveType(const AMoveType: Integer);
    /// <summary>idAI::Event_RestoreMove</summary>
    procedure RestoreMove;
    /// <summary>idAI::Event_Wander</summary>
    procedure WanderAround;
    /// <summary>idAI::Event_KickObstacles: the entity given, else the one in the way, else what is ahead</summary>
    procedure KickObstacles(const AEntity: TD3Entity; const AForce: Single);
    /// <summary>idAI::kickForce: the force on a moveable that stops the AI while it walks (<c>kick_force</c>)</summary>
    function KickForce: Single;
    /// <summary>The move state and the navigation</summary>
    property Movement: TD3AIMovement read FMovement;
    /// <summary>idAI::TurnToward( pos ): the ideal yaw toward a point of the world</summary>
    procedure TurnTowardPoint(const APoint: TIdVec3);
    /// <summary>idAI::Event_AnimTurn: an angle of 0 ends the animated turn and restores the blend weights</summary>
    procedure AnimTurn(const AAngles: Single);
    /// <summary>idAI::GetTalkState</summary>
    function GetTalkState: TD3TalkState;
    /// <summary>idAI::Event_SetTalkState; a value out of the range is an error of the game</summary>
    procedure SetTalkState(const AState: Integer);
    /// <summary>The current and ideal yaw and the turn rate</summary>
    property Turning: TD3AITurn read FTurning;
    /// <summary>idAI::allowMove</summary>
    property AllowMovement: Boolean read FAllowMovement write FAllowMovement;
    /// <summary>
    ///   allowHiddenMovement: a hidden AI thinks, animates and moves like a visible one (the invisible wraith)
    /// </summary>
    property AllowHiddenMovement: Boolean read FAllowHiddenMovement write FAllowHiddenMovement;
    /// <summary>idAI::allowJointMod</summary>
    property AllowJointMod: Boolean read FAllowJointMod write FAllowJointMod;
    /// <summary>
    ///   The <c>num_cinematics</c> key: an AI with cinematics stays hidden until it is activated, then plays the
    ///   animations <c>anim1</c>, <c>anim2</c>... on the torso one after the other and at the end hides again and
    ///   activates its targets
    /// </summary>
    property NumCinematics: Integer read FNumCinematics;
    /// <summary>idAI::current_cinematic: 0 before the first animation and after the last</summary>
    function CurrentCinematic: Integer;
    /// <summary>
    ///   idAI::Event_SetTalkTarget: the actor (or player) the AI talks to, nil for none; <c>AI_TALK</c> says whether
    ///   there is one
    /// </summary>
    procedure SetTalkTarget(const AEntity: TD3Entity);
    /// <summary>idAI::talkTarget; nil if there is none or it is gone</summary>
    function GetTalkTarget: TD3Entity;
    /// <summary>
    ///   idAI::TalkTo: the player (or an actor) talks to the AI; only with the talk state <c>TALK_OK</c> it becomes
    ///   the talk target (nil clears it) and <c>AI_TALK</c> says whether there is one
    /// </summary>
    procedure TalkTo(const AActor: TD3Entity); override;
    /// <summary>The character of UpdateFocus: itself if it can talk (GetTalkState() &gt;= TALK_OK), else nil</summary>
    function TalkingCharacter: TD3Entity; override;
    /// <summary>idAI::wakeOnFlashlight: the light of a flashlight activates the AI (TouchedByFlashlight)</summary>
    property WakeOnFlashlight: Boolean read FWakeOnFlashlight write FWakeOnFlashlight;
    /// <summary>idAI::TouchedByFlashlight: with wakeOnFlashlight the AI is activated by the owner of the light</summary>
    procedure TouchedByFlashlight(const AOwner: TD3Entity; const ATrace: TCollisionTrace); override;
    /// <summary>idAI::AI_ACTIVATED</summary>
    property Activated: Boolean read FActivated;
    /// <summary>idAI::chat_time: when the next idle sound would be, 0 if the AI has none</summary>
    property ChatTime: Integer read FChatTime;
    /// <summary>The missiles (<c>def_projectile</c>); nil in a world that is not a game</summary>
    property Missile: TD3AIMissile read FMissile;
    /// <summary>The enemy and what the AI knows of it; nil in a world that is not a game</summary>
    property Enemy: TD3AIEnemy read FEnemy;
    /// <summary>
    ///   idAI::Event_CanHitEnemyFromJoint: the enemy is visible and a projectile from that joint reaches its eyes
    ///   (one check per time of the game); an unknown joint is an error of the game
    /// </summary>
    function CanHitEnemyFromJoint(const AJointName: AnsiString): Boolean;
    /// <summary>
    ///   idAI::Event_CanHitEnemy: the enemy is visible and nothing but the enemy, or an AI of another team, is
    ///   between the eyes and the edge of the world past its eyes (one check per time of the game)
    /// </summary>
    function CanHitEnemy: Boolean;
    /// <summary>
    ///   idAI::Event_CanHitEnemyFromAnim: the enemy is visible and the legs have that animation (looking for it draws
    ///   a random number, as GetAnim), and close to the enemy CanHitEnemy, else a projectile from the launch
    ///   position of the animation reaches it
    /// </summary>
    function CanHitEnemyFromAnim(const AAnimName: AnsiString): Boolean;
    /// <summary>idAI::missileLaunchOffset[ anim ]: zero for an animation without <c>launch_missile</c></summary>
    function AttackOffset(const AAnim: Integer): TIdVec3;
    /// <summary>idAI::Event_MoveToEnemy: the move stops, then (with an enemy) idAI::MoveToEnemy</summary>
    procedure MoveToEnemy;
    /// <summary>
    ///   idAI::Event_MoveToAttackPosition: the move stops, the legs must have the animation (looking for it draws a
    ///   random number; an unknown one is an error of the game), then idAI::MoveToAttackPosition: the nearest area
    ///   in the PVS of the entity from which a projectile of that animation reaches it (where the enemy was seen,
    ///   for the enemy)
    /// </summary>
    procedure MoveToAttackPosition(const AEntity: TD3Entity; const AAnimName: AnsiString);
    /// <summary>
    ///   idAI::Event_MoveToCover: the move stops, then (with an enemy) idAI::MoveToCover: the nearest area that is
    ///   not in the PVS of where the enemy was last seen. Without the PVS of the map (a game without it, or a map
    ///   without areas) no area hides from anything: the destination is unreachable
    /// </summary>
    procedure MoveToCover;
    /// <summary>
    ///   idAI::Event_MoveOutOfRange: the move stops, then idAI::MoveOutOfRange: the nearest area as far as the range
    ///   from the entity (for the enemy, from where it was last seen) in the plane, in sight of there
    /// </summary>
    procedure MoveOutOfRange(const AEntity: TD3Entity; const ARange: Single);
    /// <summary>idAI::Event_MoveToEnemyHeight: the move stops, then a flying AI goes to the height of its enemy</summary>
    procedure MoveToEnemyHeight;
    /// <summary>
    ///   idAI::Event_ChargeAttack: the move stops, then (with an enemy) the AI goes straight to it and turns to it; on
    ///   the way, near enough, the attack does its damage once
    /// </summary>
    procedure ChargeAttack(const ADamageDef: AnsiString);
    /// <summary>
    ///   idAI::Event_TestChargeAttack: the distance of the charge if nothing but the enemy stops it within its one
    ///   second; 0 otherwise and without an enemy
    /// </summary>
    function TestChargeAttack: Single;
    /// <summary>idAI::Event_ClearFlyOffset: the offset of the key <c>fly_offset</c></summary>
    procedure ClearFlyOffset;
    /// <summary>How it seeks, bobs and leans when it flies</summary>
    property Flight: TD3AIFlight read FFlight;
    /// <summary>
    ///   idAI::EntityCanSeePos: an actor whose origin is there would see the AI if it stood at the position: they
    ///   are in the same PVS and a trace from its eyes reaches the feet or the top of the box of the AI. As in the
    ///   original the PVS is that of where the two are now, not of the two positions
    /// </summary>
    function EntityCanSeePosition(const AActor: TD3Entity; const AActorOrigin, APosition: TIdVec3): Boolean;
    /// <summary>idAI::Event_EntityInAttackCone: the entity is within the key <c>attack_cone</c> (70 degrees by
    ///   default) around the ideal yaw, at any height; false for nil</summary>
    function EntityInAttackCone(const AEntity: TD3Entity): Boolean;
    /// <summary>renderEntity.noShadow: the body casts no shadow (the key <c>noshadows</c>, then the script)</summary>
    property NoShadow: Boolean read FNoShadow write FNoShadow;
    /// <summary>idAI::Event_CanReachEnemy; false in a world that is not a game</summary>
    function CanReachEnemy: Boolean;
    /// <summary>idAI::Event_LocateEnemy; nothing in a world that is not a game</summary>
    procedure LocateEnemy;
    /// <summary>idAI::TestMelee (Event_TestMeleeAttack); false in a world that is not a game</summary>
    function TestMelee: Boolean;
    /// <summary>idAI::AttackMelee (Event_AttackMelee, the frame command <c>melee</c>); false outside a game</summary>
    function AttackMelee(const AMeleeDefName: AnsiString): Boolean;
    /// <summary>idAI::DirectDamage (Event_DirectDamage); nothing outside a game</summary>
    procedure DirectDamage(const AMeleeDefName: AnsiString; const AEntity: TD3Entity);
    /// <summary>
    ///   idAI::Event_MeleeAttackToJoint: an unknown joint is an error of the game; the trace from the eyes to the
    ///   joint at this time hits an actor, which gets the direct damage
    /// </summary>
    function MeleeAttackToJoint(const AJointName, AMeleeDefName: AnsiString): Boolean;
    /// <summary>
    ///   idAI::DamageFeedback: half of the damage of a projectile on the AI itself (rounded up); a victim that is the
    ///   enemy sets <c>AI_HIT_ENEMY</c>
    /// </summary>
    procedure DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer); override;
    /// <summary>The melee (<c>melee_range</c>); nil in a world that is not a game</summary>
    property Melee: TD3AIMelee read FMelee;
    /// <summary>The particle systems on its joints; nil in a world that is not a game</summary>
    property Particles: TD3AIParticles read FParticles;
    /// <summary>
    ///   idAI::Save (T33): the cinematics, activated, the chat time, the movement and joint flags, the turn, the talk
    ///   state, the move and the saved move, the flight (flyTiltJoint is that of the spawn), the gravity and obstacle flags, the monster physics, the avoidance, the
    ///   missiles (with the projectile made and not launched yet, as an entity pointer: projectile.Save of the
    ///   original), the enemy and the particles. The kick, the melee and the attack offsets are those of the spawn; the cinematics,
    ///   the eye focus and the parts of idAI that are not ported are not written.
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idAI::Restore over the AI the map spawned again; the projectile in the hand is the one the restore spawned
    ///   again (born after the map, it is there before the objects are read)
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.D3Game.AIAlert,
  DelphiDoom.Geometry.Bounds, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.Models.Anim.Types, DelphiDoom.Models.Anim.Blend.Types,
  DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ActorScripts.Intf, DelphiDoom.Aas.D3.Intf, DelphiDoom.MapFile.Aas.Settings, DelphiDoom.D3Game.AI.AvoidBody,
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.AFAttachment, DelphiDoom.D3Game.AF, DelphiDoom.D3Game.ShotWorld,
  DelphiDoom.D3Game.ActorShooter, DelphiDoom.D3Game.AI.SightWorld, DelphiDoom.D3Game.Actor.Eyes,
  DelphiDoom.D3Game.AI.AttackOffsets, DelphiDoom.D3Game.AI.AttackPosition, DelphiDoom.D3Game.AI.MeleeOwner,
  DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.ProjectileHandle, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.Projectile.SoulCube, DelphiDoom.IdLib.Math.Math, DelphiDoom.D3Game.MapPvs.Intf,
  DelphiDoom.D3Game.AI.AttackPosition.Intf, DelphiDoom.D3Game.AI.CoverPosition, DelphiDoom.D3Game.Entity.PlaceEvents,
  DelphiDoom.D3Game.AI.OutOfRangeArea, DelphiDoom.D3Game.AI.PathPredictor,
  DelphiDoom.MathCore.Float.Conversions;

const
  SNoShadowsKey = 'noshadows';
  SAttackConeKey = 'attack_cone';
  // EntityCanSeePos looks a little above the floor
  POSITION_LIFT: Single = 1.0;
  SFlyTiltJointKey = 'bone_flytilt';
  SFlyOffsetKey = 'fly_offset';
  SFlySpeedKey = 'fly_speed';
  SNoFlyTiltJoint = 'Joint ''%s'' not found on ''%s''';
  // idAI::FlyMove: how long the AI feels its way when it is blocked
  BLOCK_MILLISECONDS = 500;
  // idAI::AdjustFlyHeight: how far up it looks from its height for a way over the goal
  FLY_LOOK_UP: Single = 128.0;
  SMissingCinematicAnim = 'missing ''%s'' key on %s';
  SCinematicNoHide = 'cinematic_no_hide';
  SSaveAI = 'idAI::Restore: the AI ''%s'' differs from the save';
  SSaveProjectile = 'idAI::Restore: the projectile of the AI ''%s'' is not in the game';
  SNoHealth = 'entity ''%s'' doesn''t have health set';
  SAmbientKey = 'snd_ambient';
  SActivated = 'AI_ACTIVATED';
  STalk = 'AI_TALK';
  SDead = 'AI_DEAD';
  SPain = 'AI_PAIN';
  SDamage = 'AI_DAMAGE';
  SDeathSound = 'snd_death';
  SSmokeParticles = 'smokeParticleSystem';
  SStateKilled = 'state_Killed';
  SDropsPrefix = 'def_drops';
  SSpecialDamage = 'AI_SPECIAL_DAMAGE';
  SPushed = 'AI_PUSHED';
  SBlocked = 'AI_BLOCKED';
  SOnGround = 'AI_ONGROUND';
  SNoAasFile = 'WARNING: %s has no AAS file';
  SCannotUseAas = '%s cannot use use_aas %s';
  D3_DEFAULT_GRAVITY = 1066.0;
  D3_FLOOR_DISTANCE = 64.0;
  SKickForce = 'kick_force';
  // the default of idAI::Spawn: monster_default and npcs.def have 60
  SDefaultKickForce = '4096';
  SAfPushMoveables = 'af_push_moveables';
  SInvalidTalkState = 'Invalid talk state (%d)';
  SInvalidMoveType = 'Invalid movetype %d';
  SUnknownJoint = 'Unknown joint ''%s'' on %s';
  SUnknownAnim = 'Unknown anim ''%s''';
  SEnemyVisible = 'AI_ENEMY_VISIBLE';
  SHitEnemy = 'AI_HIT_ENEMY';
  MASK_MONSTERSOLID = CONTENTS_SOLID or CONTENTS_MONSTERCLIP or CONTENTS_BODY;
  MILLISECONDS_PER_SECOND = 1000;

class procedure TD3AI.SpawnClass(const AInstance: TD3Class);
begin
  TD3AI(AInstance).SpawnAI;
end;

class procedure TD3AI.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).EventActivate(TD3AI(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

constructor TD3AI.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AAnimation: ID3Animation; const AGravity: ID3GravityCVar; const ASmokeEmitter: ID3SmokeEmitter);
var
  LSelf: TD3AI;
begin
  inherited Create(AWorld, AEventCanceller, AAnimation);
  FGravity := AGravity;
  FTurning := TD3AITurn.Create;
  FFlight := TD3AIFlight.Create;
  FFlyTiltJoint := D3_INVALID_JOINT;
  FMovement := TD3AIMovement.Create(Game, CreateMoveBody);
  if Assigned(Game) then
  begin
    FMissile := TD3AIMissile.Create(TD3GameShotWorld.Create(Game, World), CreateShooter);
    FEnemy := TD3AIEnemy.Create(TD3GameSightWorld.Create(Game, World), FMovement, CreateEnemyOwner);
    FMelee := CreateMelee;
    FParticles := TD3AIParticles.Create(Self, Game, ASmokeEmitter);
    LSelf := Self;
    FMissile.EnemySight :=
      function(out ALastVisiblePos: TIdVec3): TObject
      begin
        Result := LSelf.EnemyOf;
        ALastVisiblePos := LSelf.Enemy.LastVisibleEnemyPos;
      end;
  end;
end;

function TD3AI.EnemyOf: TD3Entity;
var
  LEnemy: TObject;
begin
  Result := nil;
  if not Assigned(FEnemy) then
    Exit;
  LEnemy := FEnemy.GetEnemy;
  if LEnemy is TD3Entity then
    Result := TD3Entity(LEnemy);
end;

function TD3AI.HasEnemy: Boolean;
var
  LEnemy: TD3Entity;
begin
  LEnemy := EnemyOf;
  Result := Assigned(LEnemy);
end;

function TD3AI.SightEye: TD3SightEye;
begin
  Result.Entity := Self;
  Result.Origin := GetPhysics.GetOrigin;
  Result.EyePosition := TD3ActorEyes.EyePosition(Self);
  Result.Forward := ViewAxis.Rows[0];
  Result.GravityNormal := TD3ActorEyes.GravityNormal(Self);
  Result.FovDot := FovDot;
  Result.Team := Team;
  Result.Rank := Rank;
end;

function TD3AI.CreateEnemyOwner: TD3EnemyOwner;
var
  LSelf: TD3AI;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  Result.GetEye :=
    function: TD3SightEye
    begin
      Result := LSelf.SightEye;
    end;
  Result.SetFlag :=
    procedure(AName: AnsiString; AValue: Boolean)
    begin
      LSelf.SetFlag(AName, AValue);
    end;
  Result.GetFlag :=
    function(AName: AnsiString): Boolean
    begin
      Result := LSelf.GetFlag(AName);
    end;
  Result.SetChatSound :=
    procedure
    begin
      LSelf.SetChatSound;
    end;
  Result.TurnToward :=
    procedure(APoint: TIdVec3)
    begin
      LSelf.TurnTowardPoint(APoint);
    end;
  Result.ForceBlink :=
    procedure
    begin
      LSelf.ForceBlink;
    end;
end;

function TD3AI.CanHitEnemyFromJoint(const AJointName: AnsiString): Boolean;
var
  LEnemy: TD3Entity;
  LJoint: Integer;
  LMuzzle: TIdVec3;
  LAxis: TIdMat3;
begin
  LEnemy := EnemyOf;
  if (not GetFlag(SEnemyVisible)) or (not Assigned(LEnemy)) or (not Assigned(FMissile)) then
    Exit(False);
  // don't check twice per frame
  if FMissile.TryLastHitCheck(Result) then
    Exit;
  LJoint := GetJointHandle(AJointName);
  if LJoint = D3_INVALID_JOINT then
    World.Error(AnsiString(Format(SUnknownJoint, [string(AJointName), string(GetEntityDefName)])));
  LMuzzle.Zero;
  LAxis := TIdMat3.Identity;
  GetJointTransform(LJoint, Game.GetTime, LMuzzle, LAxis);
  Result := FMissile.CanHitFromJoint(LMuzzle, ModelOffset, TD3ActorEyes.EyePosition(LEnemy), LEnemy);
end;

function TD3AI.IsFoe: TD3FoeFunc;
var
  LTeam: Integer;
begin
  LTeam := Team;
  Result :=
    function(const AEntity: TObject): Boolean
    begin
      Result := (AEntity is TD3AI) and (TD3AI(AEntity).Team <> LTeam);
    end;
end;

function TD3AI.CanHitEnemy: Boolean;
var
  LEnemy: TD3Entity;
begin
  LEnemy := EnemyOf;
  if (not GetFlag(SEnemyVisible)) or (not Assigned(LEnemy)) or (not Assigned(FMissile)) then
    Exit(False);
  Result := FMissile.CanHitEnemy(TD3ActorEyes.EyePosition(Self), TD3ActorEyes.EyePosition(LEnemy), LEnemy,
    IsFoe());
end;

function TD3AI.CanHitEnemyFromAnim(const AAnimName: AnsiString): Boolean;
var
  LEnemy: TD3Entity;
  LAnim: Integer;
begin
  LEnemy := EnemyOf;
  if (not GetFlag(SEnemyVisible)) or (not Assigned(LEnemy)) or (not Assigned(FMissile)) then
    Exit(False);
  LAnim := Anims.GetAnim(ANIMCHANNEL_LEGS, AAnimName);
  if LAnim = 0 then
    Exit(False);
  Result := FMissile.CanHitFromAnim(AttackOffset(LAnim), FEnemy.LastVisibleEnemyPos, TD3ActorEyes.EyePosition(Self),
    TD3ActorEyes.EyePosition(LEnemy), LEnemy, IsFoe());
end;

function TD3AI.AttackOffset(const AAnim: Integer): TIdVec3;
begin
  if (AAnim >= 0) and (AAnim < Length(FAttackOffsets)) then
    Result := FAttackOffsets[AAnim]
  else
    Result.Zero;
end;

procedure TD3AI.CalculateAttackOffsets;
var
  LSelf: TD3AI;
begin
  LSelf := Self;
  FAttackOffsets := TD3AIAttackOffsets.Calculate(Animator,
    procedure(AText: AnsiString)
    begin
      if Assigned(LSelf.Game) then
        LSelf.Game.Warning(AText);
    end,
    procedure(AText: AnsiString)
    begin
      LSelf.World.Error(AText);
    end);
end;

function TD3AI.CreateShooter: ID3MissileShooter;
var
  LSelf: TD3AI;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  Result := TD3ActorShooter.Create(Self,
    function: Single
    begin
      Result := LSelf.Turning.CurrentYaw;
    end);
end;

destructor TD3AI.Destroy;
begin
  // the inherited destructors run the destroy script, which may still ask for the yaw
  inherited Destroy;
  FreeAndNil(FParticles);
  FreeAndNil(FMelee);
  FreeAndNil(FEnemy);
  FreeAndNil(FMissile);
  FreeAndNil(FKick);
  FreeAndNil(FAvoidance);
  FAvoidBody := nil;
  FreeAndNil(FMovement);
  FreeAndNil(FFlight);
  FreeAndNil(FTurning);
  FreeAndNil(FCinematic);
end;

function TD3AI.CurrentCinematic: Integer;
begin
  Result := 0;
  if Assigned(FCinematic) then
    Result := FCinematic.Current;
end;

procedure TD3AI.SetTalkTarget(const AEntity: TD3Entity);
begin
  // a world that is not a game keeps no reference
  if Assigned(Game) then
    FTalkTarget := TD3EntityPtr.Make(Game, AEntity);
  SetFlag(STalk, Assigned(AEntity));
end;

function TD3AI.GetTalkTarget: TD3Entity;
begin
  Result := nil;
  if Assigned(Game) then
    Result := FTalkTarget.GetEntity(Game);
end;

procedure TD3AI.TalkTo(const AActor: TD3Entity);
begin
  // the state of the field, not GetTalkState, as the original
  if FTalkState <> TD3TalkState.Ok then
    Exit;
  SetTalkTarget(AActor);
end;

function TD3AI.TalkingCharacter: TD3Entity;
begin
  if Ord(GetTalkState) >= Ord(TD3TalkState.Ok) then
    Result := Self
  else
    Result := nil;
end;

procedure TD3AI.TouchedByFlashlight(const AOwner: TD3Entity; const ATrace: TCollisionTrace);
begin
  if FWakeOnFlashlight then
    EventActivate(AOwner);
end;

procedure TD3AI.ReadTurnAndTalk;
var
  LName: AnsiString;
begin
  FTurning.Reset(ViewAxis.Rows[0].ToYaw, SpawnArgs.GetFloat('turn_rate', '360'));
  // the key alone counts, also when it is empty
  if not SpawnArgs.GetString('npc_name', '', LName) then
    FTalkState := TD3TalkState.Never
  else if SpawnArgs.GetBool('talks') then
    FTalkState := TD3TalkState.Ok
  else
    FTalkState := TD3TalkState.Busy;
end;

procedure TD3AI.Turn;
var
  LFlags: TAnimFlags;
  LRotation: TIdMat3;
begin
  if FTurning.Rate = 0 then
    Exit;
  // the animator may have marked the animation as one that does not turn
  if (not Anims.Legs.Disabled) and (not Anims.Legs.AnimDone(0)) then
    LFlags := Anims.Legs.GetAnimFlags
  else
    LFlags := Anims.Torso.GetAnimFlags;
  if LFlags.AiNoTurn then
    Exit;
  if (FTurning.AnimAngles <> 0) and LFlags.AnimTurn and Assigned(Game) then
  begin
    // set the blend between no turn and full turn
    SetTurnWeights(FTurning.AnimFraction);
    // the total rotation from the start of the animation
    Animator.GetDeltaRotation(0, Game.GetTime, LRotation);
    FTurning.FollowAnim(LRotation.Rows[0].ToYaw);
  end
  else
    FTurning.Advance(D3_USERCMD_MSEC);
  SetViewYaw(FTurning.CurrentYaw);
end;

procedure TD3AI.SetTurnWeights(const AFraction: Single);
begin
  Animator.CurrentAnim(ANIMCHANNEL_LEGS).SetSyncedAnimWeight(0, 1 - AFraction);
  Animator.CurrentAnim(ANIMCHANNEL_LEGS).SetSyncedAnimWeight(1, AFraction);
  Animator.CurrentAnim(ANIMCHANNEL_TORSO).SetSyncedAnimWeight(0, 1 - AFraction);
  Animator.CurrentAnim(ANIMCHANNEL_TORSO).SetSyncedAnimWeight(1, AFraction);
end;

procedure TD3AI.TurnTowardPoint(const APoint: TIdVec3);
begin
  FTurning.TurnTowardDirection(APoint - GetPhysics.GetOrigin, HasEnemy);
end;

procedure TD3AI.AnimTurn(const AAngles: Single);
begin
  FTurning.BeginAnimTurn(AAngles);
  if AAngles = 0 then
    SetTurnWeights(0);
end;

function TD3AI.GetTalkState: TD3TalkState;
begin
  if (FTalkState <> TD3TalkState.Never) and GetFlag(SDead) then
    Exit(TD3TalkState.Dead);
  if IsHidden then
    Exit(TD3TalkState.Never);
  Result := FTalkState;
end;

procedure TD3AI.SetTalkState(const AState: Integer);
begin
  if (AState < Ord(Low(TD3TalkState))) or (AState > Ord(High(TD3TalkState))) then
    ScriptError(AnsiString(Format(SInvalidTalkState, [AState])))
  else
    FTalkState := TD3TalkState(AState);
end;

procedure TD3AI.SpawnAI;
var
  LOrigin: TIdVec3;
begin
  SetTeam(SpawnArgs.GetInt('team', '1'));
  SetRank(SpawnArgs.GetInt('rank', '0'));
  FNumCinematics := SpawnArgs.GetInt('num_cinematics', '0');
  FreeAndNil(FCinematic);
  FCinematic := TD3AICinematic.Create(FNumCinematics);
  TakeDamage := not SpawnArgs.GetBool('noDamage');
  Animator.SetRemoveOriginOffset(True);
  FAllowMovement := True;
  FAllowHiddenMovement := False;
  FAllowJointMod := True;
  FNoShadow := SpawnArgs.GetBool(SNoShadowsKey);
  ReadTurnAndTalk;
  ReadFlightKeys;

  if Assigned(FMelee) then
    FMelee.MeleeRange := SpawnArgs.GetFloat('melee_range', '64');
  FDisableGravity := SpawnArgs.GetBool('animate_z');
  if not InstallMonsterPhysics then
  begin
    SetBodyContents;
    // move up to make sure the monster is at least an epsilon above the floor
    LOrigin := GetPhysics.GetOrigin;
    LOrigin.Z := LOrigin.Z + CM_CLIP_EPSILON;
    SetOrigin(LOrigin);
  end;
  SetAas;
  InstallAvoidance;
  // calculate joint positions on attack frames so we can do proper "can hit" tests
  CalculateAttackOffsets;
  // the projectile is spawned once to be measured, then deleted
  if Assigned(FMissile) then
    FMissile.Spawn;
  if Assigned(FParticles) then
    FParticles.Spawn(SSmokeParticles);

  if (FNumCinematics <> 0) or SpawnArgs.GetBool('hide') or SpawnArgs.GetBool('teleport') or
    SpawnArgs.GetBool('trigger_anim') then
  begin
    TakeDamage := False;
    GetPhysics.SetContents(0);
    GetPhysics.UnlinkClip;
    Hide;
  end
  else
    StartAmbientSound;

  if Health <= 0 then
  begin
    if Assigned(Game) then
      Game.Warning(AnsiString(Format(SNoHealth, [string(GetName)])));
    ChangeHealth(1);
  end;

  SetChatSound;
  BecomeActive(D3_TH_THINK);
  // init the move variables
  FMovement.StopMove(TD3MoveStatus.Done);
end;

procedure TD3AI.ReadFlightKeys;
var
  LJointName: AnsiString;
begin
  ClearFlyOffset;
  FMovement.FlySpeed := SpawnArgs.GetFloat(SFlySpeedKey, '100');
  FFlight.ReadKeys(SpawnArgs);
  LJointName := SpawnArgs.GetString(SFlyTiltJointKey);
  if LJointName = '' then
    Exit;
  FFlyTiltJoint := GetJointHandle(LJointName);
  if (FFlyTiltJoint = D3_INVALID_JOINT) and Assigned(Game) then
    Game.Warning(AnsiString(Format(SNoFlyTiltJoint, [string(LJointName), string(GetName)])));
end;

procedure TD3AI.ClearFlyOffset;
begin
  FMovement.FlyOffset := SpawnArgs.GetInt(SFlyOffsetKey, '0');
end;

// the monster physics of idAI::Spawn: false in a game with no clip or for an entity with no clip model
function TD3AI.InstallMonsterPhysics: Boolean;
var
  LModel: TD3ClipModel;
  LOrigin, LGravity: TIdVec3;
  LGravityValue: Single;
begin
  if not (Assigned(Game) and Assigned(Game.GetClip)) or (GetPhysics.GetNumClipModels = 0) then
    Exit(False);
  LOrigin := GetPhysics.GetOrigin;
  LModel := TD3ClipModel.Create(GetPhysics.GetClipModel);
  FBody := TD3PhysicsMonster.Create(CreatePhysicsHost, Game, Game.GetClip, Self);
  FBodyReference := FBody;
  FBody.SetClipModel(LModel);
  FBody.SetMass(SpawnArgs.GetFloat('mass', '100'));
  if SpawnArgs.GetBool('big_monster') then
  begin
    FBody.SetContents(0);
    FBody.SetClipMask(MASK_MONSTERSOLID and not CONTENTS_BODY);
  end
  else
  begin
    if UseCombatBounds then
      FBody.SetContents(CONTENTS_BODY or CONTENTS_SOLID)
    else
      FBody.SetContents(CONTENTS_BODY);
    FBody.SetClipMask(MASK_MONSTERSOLID);
  end;
  // move up to make sure the monster is at least an epsilon above the floor
  LOrigin.Z := LOrigin.Z + CM_CLIP_EPSILON;
  FBody.SetOrigin(LOrigin);
  LGravity.Zero;
  if FNumCinematics = 0 then
  begin
    LGravityValue := D3_DEFAULT_GRAVITY;
    if Assigned(FGravity) then
      LGravityValue := FGravity.GetGravity;
    SpawnArgs.GetVector('gravityDir', '0 0 -1', LGravity);
    LGravity := LGravity * LGravityValue;
  end;
  FBody.SetGravity(LGravity);
  VisualFollowsView := True;
  SetPhysics(FBody);
  UpdateModelTransform;
  Result := True;
end;

procedure TD3AI.InstallAvoidance;
begin
  FIgnoreObstacles := SpawnArgs.GetBool('ignore_obstacles', '0');
  if not Assigned(FBody) then
    Exit;
  FAvoidBody := TD3AvoidBody.Create(Game.GetClip, Self, FBody);
  FAvoidance := TD3AIAvoidance.Create(Game, FMovement, CreateMoveBody.SetFlag, FMovement.Aas);
  FKick := TD3AIKick.Create(Game, Self, FBody);
end;

// idAI::CheckObstacleAvoidance
function TD3AI.AvoidObstacles(const AGoal: TIdVec3): TIdVec3;
begin
  if FIgnoreObstacles or not Assigned(FAvoidance) then
  begin
    FMovement.SetObstacle(nil);
    Exit(AGoal);
  end;
  Result := FAvoidance.Check(FAvoidBody, AGoal);
end;

// idAI::SetAAS
procedure TD3AI.SetAas;
var
  LName: AnsiString;
  LAas: IAasNavigator;
  LBox: TGeoBounds;
  LModel: TD3ClipModel;
begin
  if not (Assigned(Game) and Assigned(FBody)) then
    Exit;
  LName := SpawnArgs.GetString('use_aas');
  LAas := Game.FindAas(LName);
  if not Assigned(LAas) then
  begin
    Game.Printf(AnsiString(Format(SNoAasFile, [string(GetName)])) + #10);
    Exit;
  end;
  // ValidForBounds: an error in the original; here the AI goes without navigation
  LBox := LAas.GetSettings.BoundingBoxes[0];
  LModel := FBody.GetClipModel;
  if (LModel.Bounds.Mins.X < LBox.Mins.X) or (LModel.Bounds.Mins.Y < LBox.Mins.Y) or
    (LModel.Bounds.Mins.Z < LBox.Mins.Z) or (LModel.Bounds.Maxs.X > LBox.Maxs.X) or
    (LModel.Bounds.Maxs.Y > LBox.Maxs.Y) or (LModel.Bounds.Maxs.Z > LBox.Maxs.Z) then
  begin
    Game.Warning(AnsiString(Format(SCannotUseAas, [string(GetName), string(LName)])));
    Exit;
  end;
  FBody.SetMaxStepHeight(LAas.GetSettings.MaxStepHeight);
  FMovement.Aas := LAas;
end;

function TD3AI.CreateMoveBody: TD3MoveBody;
var
  LSelf: TD3AI;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  Result.GetPhysics :=
    function: ID3Physics
    begin
      Result := LSelf.GetPhysics;
    end;
  Result.SetFlag :=
    procedure(AName: AnsiString; AValue: Boolean)
    begin
      LSelf.SetFlag(AName, AValue);
    end;
  Result.GetFloorPos :=
    function(const AEntity: TD3Entity): TIdVec3
    begin
      Result := LSelf.GetFloorPosOf(AEntity);
    end;
  Result.GetEntity :=
    function: TD3Entity
    begin
      Result := LSelf;
    end;
  Result.GetCurrentYaw :=
    function: Single
    begin
      Result := LSelf.Turning.CurrentYaw;
    end;
end;

// idEntity::GetFloorPos( 64 ): the entity itself if it stands, else the floor under it
function TD3AI.GetFloorPosOf(const AEntity: TD3Entity): TIdVec3;
var
  LPhysics: ID3Physics;
  LGround: ID3GroundContacts;
  LModel: TD3ClipModel;
  LTrace: TCollisionTrace;
  LStart, LEnd: TIdVec3;
  LAxis: TIdMat3;
begin
  LPhysics := AEntity.GetPhysics;
  Result := LPhysics.GetOrigin;
  if (Supports(LPhysics, ID3GroundContacts, LGround) and LGround.HasGroundContacts) or
    not (Assigned(Game) and Assigned(Game.GetClip)) then
    Exit;
  LStart := Result;
  LEnd := LStart;
  LEnd.Z := LEnd.Z - D3_FLOOR_DISTANCE;
  LModel := nil;
  if LPhysics.GetNumClipModels > 0 then
    LModel := LPhysics.GetClipModel;
  LAxis := LPhysics.GetAxis;
  Game.GetClip.Translation(LTrace, LStart, LEnd, LModel, LAxis,
    CONTENTS_SOLID, AEntity);
  if LTrace.Fraction < 1.0 then
    Result := LTrace.EndPos;
end;

procedure TD3AI.MoveToEntity(const AEntity: TD3Entity);
begin
  FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
  if Assigned(AEntity) then
    FMovement.MoveToEntity(AEntity);
end;

procedure TD3AI.MoveToEnemy;
var
  LEnemy: TD3Entity;
begin
  FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
  LEnemy := EnemyOf;
  if Assigned(LEnemy) then
    FEnemy.MoveToEnemy;
end;

procedure TD3AI.MoveToAttackPosition(const AEntity: TD3Entity; const AAnimName: AnsiString);
var
  LAnim: Integer;
begin
  FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
  LAnim := Anims.GetAnim(ANIMCHANNEL_LEGS, AAnimName);
  if LAnim = 0 then
    World.Error(AnsiString(Format(SUnknownAnim, [string(AAnimName)])));
  MoveToAttackPositionOf(AEntity, LAnim);
end;

// idAI::MoveToAttackPosition
function TD3AI.MoveToAttackPositionOf(const AEntity: TD3Entity; const AAnim: Integer): Boolean;
var
  LTarget: TIdVec3;
  LBounds: TGeoBounds;
  LFinder: IAasAreaCallback;
  LMissile: TD3AIMissile;
  LEntity: TD3Entity;
  LSelf: TObject;
  LPvs: ID3MapPvs;
  LTargetPvs: ID3AttackPositionPvs;
begin
  // without navigation or entity (or outside a game) the movement stops before it needs the search
  if not (Assigned(FMovement.Aas) and Assigned(AEntity) and Assigned(FEnemy) and Assigned(FMissile)) then
    Exit(FMovement.MoveToAttackPosition(nil, Default(TGeoBounds), AAnim, TIdVec3.Create(0, 0, 0), nil));
  if AEntity = EnemyOf then
    LTarget := FEnemy.LastVisibleEnemyPos
  else
    LTarget := AEntity.GetPhysics.GetOrigin;
  LBounds := TGeoBounds.Make(AEntity.GetPhysics.GetAbsBoundsMin,
    AEntity.GetPhysics.GetAbsBoundsMax);
  LMissile := FMissile;
  LEntity := AEntity;
  LSelf := Self;
  // a game without the PVS of the map: every area is in that of the target
  LTargetPvs := nil;
  if Supports(Game, ID3MapPvs, LPvs) then
    LTargetPvs := LPvs.CreateTarget;
  LFinder := TD3AIAttackPosition.Create(GetPhysics.GetOrigin, FMissile.Shooter.GetGravityAxis, LTarget,
    AttackOffset(AAnim),
    function(const AFromPosition: TIdVec3): Boolean
    var
      LDir: TIdVec3;
    begin
      Result := LMissile.GetAimDir(AFromPosition, LEntity, LSelf, LDir);
    end, LTargetPvs);
  try
    Result := FMovement.MoveToAttackPosition(AEntity, LBounds, AAnim, LTarget, LFinder);
  finally
    // the search goes now, as the idAASFindAttackPosition on the stack of the original
    LFinder := nil;
  end;
end;

procedure TD3AI.MoveToCover;
var
  LEnemy: TD3Entity;
begin
  FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
  LEnemy := EnemyOf;
  if Assigned(LEnemy) then
    MoveToCoverFrom(LEnemy, FEnemy.LastVisibleEnemyPos);
end;

// idAI::MoveToCover
function TD3AI.MoveToCoverFrom(const AEntity: TD3Entity; const AHideFromPosition: TIdVec3): Boolean;
var
  LPvs: ID3MapPvs;
  LFinder: IAasAreaCallback;
  LBounds: TGeoBounds;
begin
  // without navigation, entity or PVS the movement stops before it needs the search
  if not (Assigned(FMovement.Aas) and Assigned(AEntity) and Supports(Game, ID3MapPvs, LPvs)) then
    Exit(FMovement.MoveToCover(nil, Default(TGeoBounds), AHideFromPosition, nil));
  LBounds := TGeoBounds.Make(AEntity.GetPhysics.GetAbsBoundsMin, AEntity.GetPhysics.GetAbsBoundsMax);
  LFinder := TD3AICoverPosition.Create(AHideFromPosition, LPvs.CreateTarget);
  try
    Result := FMovement.MoveToCover(AEntity, LBounds, AHideFromPosition, LFinder);
  finally
    // the search goes now, as the idAASFindCover on the stack of the original
    LFinder := nil;
  end;
end;

procedure TD3AI.MoveOutOfRange(const AEntity: TD3Entity; const ARange: Single);
begin
  FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
  MoveOutOfRangeOf(AEntity, ARange);
end;

// idAI::MoveOutOfRange
function TD3AI.MoveOutOfRangeOf(const AEntity: TD3Entity; const ARange: Single): Boolean;
var
  LTarget: TIdVec3;
  LBounds: TGeoBounds;
  LFinder: IAasAreaCallback;
begin
  if not (Assigned(Game) and Assigned(AEntity)) then
  begin
    LTarget.Zero;
    Exit(FMovement.MoveOutOfRange(nil, Default(TGeoBounds), LTarget, ARange, nil));
  end;
  if AEntity = EnemyOf then
    LTarget := FEnemy.LastVisibleEnemyPos
  else
    LTarget := AEntity.GetPhysics.GetOrigin;
  LBounds := TGeoBounds.Make(AEntity.GetPhysics.GetAbsBoundsMin, AEntity.GetPhysics.GetAbsBoundsMax);
  LFinder := TD3AIOutOfRangeArea.Create(TD3GameSightWorld.Create(Game, World), LTarget, ARange);
  Result := FMovement.MoveOutOfRange(AEntity, LBounds, LTarget, ARange, LFinder);
end;

procedure TD3AI.MoveToEnemyHeight;
begin
  FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
  GoToEnemyHeight;
end;

function TD3AI.GoToEnemyHeight: Boolean;
var
  LEnemy: TD3Entity;
begin
  LEnemy := EnemyOf;
  if Assigned(LEnemy) then
    Result := FMovement.MoveToEnemyHeight(LEnemy, FEnemy.LastVisibleEnemyPos.Z + TD3ActorEyes.EyeOffset(LEnemy).Z)
  else
    Result := FMovement.MoveToEnemyHeight(nil, 0);
end;

function TD3AI.ChargeDestination(const AEnemy: TD3Entity): TIdVec3;
begin
  if FMovement.State.MoveType = TD3MoveType.Fly then
    // position destination so that we're in the enemy's view
    Result := TD3ActorEyes.EyePosition(AEnemy) - TD3ActorEyes.GravityNormal(AEnemy) * FMovement.FlyOffset
  else
    Result := AEnemy.GetPhysics.GetOrigin;
end;

procedure TD3AI.ChargeAttack(const ADamageDef: AnsiString);
var
  LEnemy: TD3Entity;
  LDestination: TIdVec3;
begin
  FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
  LEnemy := EnemyOf;
  if not Assigned(LEnemy) then
    Exit;
  LDestination := ChargeDestination(LEnemy);
  FMissile.BeginAttack(ADamageDef);
  FMovement.DirectMoveToPosition(LDestination);
  TurnTowardPoint(LDestination);
end;

function TD3AI.TestChargeAttack: Single;
var
  LEnemy: TD3Entity;
  LCharge: TIdVec3;
  LStopEvents: Integer;
  LPath: TD3PredictedPath;
begin
  Result := 0;
  LEnemy := EnemyOf;
  if not Assigned(LEnemy) then
    Exit;
  LCharge := ChargeDestination(LEnemy) - GetPhysics.GetOrigin;
  if FMovement.State.MoveType = TD3MoveType.Fly then
    LStopEvents := D3_SE_BLOCKED
  else
    LStopEvents := D3_SE_ENTER_OBSTACLE or D3_SE_BLOCKED or D3_SE_ENTER_LEDGE_AREA;
  FMovement.PredictPath(GetPhysics.GetOrigin, LCharge, LStopEvents, LPath);
  if (LPath.EndEvent = 0) or (LPath.BlockingEntity = LEnemy) then
    Result := LCharge.LengthFast;
end;

function TD3AI.EntityCanSeePosition(const AActor: TD3Entity; const AActorOrigin, APosition: TIdVec3): Boolean;
var
  LPvs: ID3MapPvs;
  LActorAreas, LAreas: TArray<Integer>;
  LActorCount, LCount: Integer;
  LWorld: ID3SightWorld;
  LEye, LPoint: TIdVec3;

  function Reaches: Boolean;
  var
    LTrace: TD3ShotTrace;
  begin
    LTrace := LWorld.TracePoint(LEye, LPoint, CONTENTS_SOLID, AActor);
    Result := (LTrace.Fraction >= 1.0) or (LTrace.Entity = Self);
  end;

begin
  if Supports(Game, ID3MapPvs, LPvs) then
  begin
    LActorCount := AActor.GetPVSAreas(LActorAreas);
    LCount := GetPVSAreas(LAreas);
    if not LPvs.AreasShareView(LActorAreas, LActorCount, LAreas, LCount) then
      Exit(False);
  end;

  LWorld := TD3GameSightWorld.Create(Game, World);
  LEye := AActorOrigin + TD3ActorEyes.EyeOffset(AActor);
  LPoint := APosition;
  LPoint.Z := LPoint.Z + POSITION_LIFT;
  GetPhysics.DisableClip;
  try
    Result := Reaches;
    if not Result then
    begin
      LPoint.Z := LPoint.Z + TD3EntityPlaceEvents.GetSize(Self).Z;
      Result := Reaches;
    end;
  finally
    GetPhysics.EnableClip;
  end;
end;

function TD3AI.EntityInAttackCone(const AEntity: TD3Entity): Boolean;
var
  LDelta, LGravity: TIdVec3;
  LYaw: Single;
begin
  if not Assigned(AEntity) then
    Exit(False);
  LDelta := AEntity.GetPhysics.GetOrigin - TD3ActorEyes.EyePosition(Self);
  // infinite vertical vision, so project it onto our orientation plane
  LGravity := TD3ActorEyes.GravityNormal(Self);
  LDelta := LDelta - LGravity * (LGravity * LDelta);
  LDelta.Normalize;
  LYaw := TIdMath.AngleNormalize180(FTurning.IdealYaw - LDelta.ToYaw);
  Result := Abs(LYaw) < SpawnArgs.GetFloat(SAttackConeKey, '70') * 0.5;
end;

function TD3AI.CanReachEnemy: Boolean;
begin
  Result := Assigned(FEnemy) and FEnemy.CanReachEnemy;
end;

procedure TD3AI.LocateEnemy;
begin
  if Assigned(FEnemy) then
    FEnemy.LocateEnemy;
end;

function TD3AI.CreateMelee: TD3AIMelee;
var
  LSelf: TD3AI;
  LLinks: TD3AIMeleeLinks;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  LLinks.EndAttack :=
    procedure
    begin
      if Assigned(LSelf.FMissile) then
        LSelf.FMissile.EndAttack;
    end;
  LLinks.SetLastAttackTime :=
    procedure(ATime: Integer)
    begin
      if Assigned(LSelf.FMissile) then
        LSelf.FMissile.LastAttackTime := ATime;
    end;
  Result := TD3AIMelee.Create(TD3GameShotWorld.Create(Game, World), TD3AIMeleeOwner.Create(Self, Game, LLinks));
end;

function TD3AI.TestMelee: Boolean;
begin
  Result := Assigned(FMelee) and FMelee.TestMelee(EnemyOf);
end;

function TD3AI.AttackMelee(const AMeleeDefName: AnsiString): Boolean;
begin
  Result := Assigned(FMelee) and FMelee.AttackMelee(EnemyOf, AMeleeDefName);
end;

procedure TD3AI.DirectDamage(const AMeleeDefName: AnsiString; const AEntity: TD3Entity);
begin
  if Assigned(FMelee) then
    FMelee.DirectDamage(AMeleeDefName, AEntity);
end;

function TD3AI.MeleeAttackToJoint(const AJointName, AMeleeDefName: AnsiString): Boolean;
var
  LJoint: Integer;
  LEnd: TIdVec3;
  LAxis: TIdMat3;
begin
  LJoint := GetJointHandle(AJointName);
  if LJoint = D3_INVALID_JOINT then
    World.Error(AnsiString(Format(SUnknownJoint, [string(AJointName), string(GetEntityDefName)])));
  if not Assigned(FMelee) then
    Exit(False);
  // animator.GetJointTransform: the joint in the space of the model, at this time
  LEnd.Zero;
  LAxis := TIdMat3.Identity;
  GetJointTransform(LJoint, Game.GetTime, LEnd, LAxis);
  Result := FMelee.MeleeAttackToJoint(LEnd, ModelOffset, AMeleeDefName);
end;

procedure TD3AI.DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer);
begin
  if TD3AIMelee.DamageFeedback(AVictim = Self, AInflictor is TD3Projectile, Assigned(AVictim) and (AVictim = EnemyOf),
    ADamage) then
    SetFlag(SHitEnemy, True);
end;

procedure TD3AI.ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
var
  LMoveType: TD3MoveType;
begin
  LMoveType := FMovement.State.MoveType;
  if (LMoveType <> TD3MoveType.Static) and (LMoveType <> TD3MoveType.Slide) then
    inherited ApplyImpulse(AId, APoint, AImpulse);
end;

function TD3AI.GetMoveStatus: TD3MoveStatus;
begin
  Result := FMovement.State.Status;
end;

procedure TD3AI.MoveToPosition(const APosition: TIdVec3);
begin
  FMovement.StopMove(TD3MoveStatus.Done);
  FMovement.MoveToPosition(APosition);
end;

procedure TD3AI.SetMoveType(const AMoveType: Integer);
begin
  if (AMoveType < Ord(Low(TD3MoveType))) or (AMoveType > Ord(High(TD3MoveType))) then
    ScriptError(AnsiString(Format(SInvalidMoveType, [AMoveType])))
  else
    FMovement.SetMoveType(TD3MoveType(AMoveType));
end;

procedure TD3AI.WanderAround;
begin
  FMovement.WanderAround;
end;

procedure TD3AI.KickObstacles(const AEntity: TD3Entity; const AForce: Single);
var
  LObstacle: TD3Entity;
  LDirection: TIdVec3;
begin
  if not Assigned(FKick) then
    Exit;
  LObstacle := AEntity;
  if not Assigned(LObstacle) then
    LObstacle := FMovement.State.Obstacle.GetEntity(Game);
  if Assigned(LObstacle) then
  begin
    LDirection := LObstacle.GetPhysics.GetOrigin - FBody.GetOrigin;
    LDirection.Normalize;
  end
  else
    LDirection := ViewAxis.Rows[0];
  FKick.KickObstacles(LDirection, AForce, LObstacle);
end;

procedure TD3AI.RestoreMove;
var
  LGoal: TIdVec3;
  LSaved: TD3MoveState;
begin
  LSaved := FMovement.SavedState;
  // the commands that need the enemy, the attack or the PVS; the others are the movement's
  if LSaved.Command = TD3MoveCommand.ToEnemy then
  begin
    if Assigned(FEnemy) then
      FEnemy.MoveToEnemy;
  end
  else if LSaved.Command = TD3MoveCommand.ToAttackPosition then
  begin
    if Assigned(Game) then
      MoveToAttackPositionOf(LSaved.GoalEntity.GetEntity(Game), LSaved.Anim);
  end
  else if LSaved.Command = TD3MoveCommand.ToCover then
  begin
    if Assigned(Game) and Assigned(FEnemy) then
      MoveToCoverFrom(LSaved.GoalEntity.GetEntity(Game), FEnemy.LastVisibleEnemyPos);
  end
  else if LSaved.Command = TD3MoveCommand.OutOfRange then
  begin
    if Assigned(Game) then
      MoveOutOfRangeOf(LSaved.GoalEntity.GetEntity(Game), LSaved.Range);
  end
  else if LSaved.Command = TD3MoveCommand.ToEnemyHeight then
    GoToEnemyHeight
  else
    FMovement.RestoreMove;
  // so that the script sees at once if the way is blocked
  if FMovement.GetMovePos(LGoal) then
    AvoidObstacles(LGoal);
end;

// idAI::GetMoveDelta: the motion of the animation in this frame, turned as the AI looks
function TD3AI.GetMoveDelta(const AOldAxis, AAxis: TIdMat3): TIdVec3;
var
  LOffset: TIdVec3;
begin
  Animator.GetDelta(Game.GetTime - Game.GetMsec, Game.GetTime, Result);
  Result := Result * AAxis;
  // the pivot of a model that is offset from the box
  LOffset := ModelOffset;
  if (LOffset.X <> 0) or (LOffset.Y <> 0) or (LOffset.Z <> 0) then
    Result := Result + (LOffset * AOldAxis - LOffset * AAxis);
end;

// idAI::StaticMove: it only turns
procedure TD3AI.StaticMove;
var
  LState: TD3MoveState;
begin
  LState := FMovement.State;
  if (LState.Command = TD3MoveCommand.FaceEnemy) and HasEnemy then
    TurnTowardPoint(FEnemy.LastVisibleEnemyPos)
  else if (LState.Command = TD3MoveCommand.FaceEntity) and Assigned(LState.GoalEntity.GetEntity(Game)) then
    TurnTowardPoint(LState.GoalEntity.GetEntity(Game).GetPhysics.GetOrigin)
  else if LState.Command <> TD3MoveCommand.None then
    TurnTowardPoint(LState.Destination);
  Turn;
  if not Assigned(FBody) then
  begin
    RunPhysics;
    Exit;
  end;
  // no gravity
  FBody.ForceDeltaMove(True);
  RunPhysics;
  SetFlag(SOnGround, False);
  HitWithAttack;
  UpdateModelTransform;
end;

function TD3AI.KickForce: Single;
begin
  Result := SpawnArgs.GetFloat(SKickForce, SDefaultKickForce);
end;

function TD3AI.HitWithAttack: Boolean;
begin
  Result := Assigned(FMissile) and (FMissile.Attack <> '') and not SpawnArgs.GetBool(SAfPushMoveables) and TestMelee;
  if Result then
    DirectDamage(FMissile.Attack, EnemyOf);
end;

// idAI::AnimMove
procedure TD3AI.AnimMove;
var
  LBlocking: TD3Entity;
  LOldOrigin, LGoal, LDelta, LOrigin, LGoalDelta: TIdVec3;
  LOldAxis: TIdMat3;
begin
  if not Assigned(FBody) then
  begin
    Turn;
    RunPhysics;
    Exit;
  end;
  LOldOrigin := FBody.GetOrigin;
  LOldAxis := ViewAxis;
  SetFlag(SBlocked, False);
  FMovement.SetObstacle(nil);
  if (FMovement.State.Command = TD3MoveCommand.FaceEnemy) and HasEnemy then
    TurnTowardPoint(FEnemy.LastVisibleEnemyPos)
  else if (FMovement.State.Command = TD3MoveCommand.FaceEntity) and
    Assigned(FMovement.State.GoalEntity.GetEntity(Game)) then
    TurnTowardPoint(FMovement.State.GoalEntity.GetEntity(Game).GetPhysics.GetOrigin)
  else if FMovement.GetMovePos(LGoal) then
  begin
    if FMovement.State.Command = TD3MoveCommand.Wander then
      TurnTowardPoint(LGoal)
    else
      TurnTowardPoint(AvoidObstacles(LGoal));
  end;
  Turn;

  LDelta.Zero;
  // a slide goes on even if the movement is not allowed (the scripts forbid it before they ask for one)
  if FMovement.State.Command = TD3MoveCommand.SlideToPosition then
    LDelta := FMovement.SlideDelta(LOldOrigin)
  else if FAllowMovement then
    LDelta := GetMoveDelta(LOldAxis, ViewAxis);
  // the animation must not take the AI past the position
  if FMovement.State.Command = TD3MoveCommand.ToPosition then
  begin
    LGoalDelta := FMovement.State.Destination - LOldOrigin;
    if LGoalDelta.LengthFast < LDelta.LengthFast then
      LDelta := LGoalDelta;
  end;
  FBody.SetDelta(LDelta);
  FBody.ForceDeltaMove(FDisableGravity);
  RunPhysics;
  if not HitWithAttack then
  begin
    LBlocking := FBody.GetSlideMoveEntity;
    if Assigned(LBlocking) and Assigned(FKick) and TD3AIKick.IsPushable(LBlocking) then
      FKick.KickObstacles(ViewAxis.Rows[0], KickForce, LBlocking);
  end;

  SetFlag(SOnGround, FBody.OnGround);
  LOrigin := FBody.GetOrigin;
  if (LOrigin.X <> LOldOrigin.X) or (LOrigin.Y <> LOldOrigin.Y) or (LOrigin.Z <> LOldOrigin.Z) then
    TouchTriggers;
  UpdateModelTransform;
end;

// idAI::AdjustFlyHeight
procedure TD3AI.AdjustFlyHeight(var AVelocity: TIdVec3; const AGoal: TIdVec3);
var
  LOrigin, LAbove, LEnd: TIdVec3;
  LPath: TD3PredictedPath;
  LTrace: TCollisionTrace;
begin
  LOrigin := FBody.GetOrigin;
  // make sure we're not flying too high to get through doors
  if LOrigin.Z > AGoal.Z then
  begin
    LAbove := AGoal;
    LAbove.Z := LOrigin.Z + FLY_LOOK_UP;
    FMovement.PredictPath(AGoal, LAbove - LOrigin, D3_SE_BLOCKED, LPath);
    if LPath.EndPos.Z < LOrigin.Z then
    begin
      AVelocity.Z := AVelocity.Z + TD3AIFlight.Seek(AVelocity, LOrigin, LPath.EndPos).Z;
      Exit;
    end;
  end;

  // make sure we don't fly too low
  LEnd := LOrigin;
  LEnd.Z := FEnemy.LastVisibleEnemyPos.Z + FEnemy.LastVisibleEnemyEyeOffset.Z + FMovement.FlyOffset;
  Game.GetClip.Translation(LTrace, LOrigin, LEnd, FBody.GetClipModel, TIdMat3.Identity, MASK_MONSTERSOLID, Self);
  AVelocity := AVelocity + TD3AIFlight.Seek(AVelocity, LOrigin, LTrace.EndPos);
end;

// the velocity of idAI::FlyMove for this frame
function TD3AI.FlyVelocity: TIdVec3;
var
  LGoal: TIdVec3;
begin
  Result := FBody.GetLinearVelocity;
  if FMovement.GetMovePos(LGoal) then
    LGoal := AvoidObstacles(LGoal);
  if FMovement.State.Speed <> 0 then
    Result := FFlight.SeekGoal(Result, FBody.GetOrigin, LGoal);
  Result := FFlight.Bob(Result, ViewAxis, Game.GetTime, EntityNumber);
  if HasEnemy and (FMovement.State.Command <> TD3MoveCommand.ToPosition) then
    AdjustFlyHeight(Result, LGoal);
  Result := TD3AIFlight.AdjustSpeed(Result, FMovement.State.Speed);
end;

// idAI::FlyTurn
procedure TD3AI.FlyTurn;
var
  LState: TD3MoveState;
  LVelocity: TIdVec3;
begin
  LState := FMovement.State;
  if LState.Command = TD3MoveCommand.FaceEnemy then
    TurnTowardPoint(FEnemy.LastVisibleEnemyPos)
  else if (LState.Command = TD3MoveCommand.FaceEntity) and Assigned(LState.GoalEntity.GetEntity(Game)) then
    TurnTowardPoint(LState.GoalEntity.GetEntity(Game).GetPhysics.GetOrigin)
  else if LState.Speed > 0 then
  begin
    LVelocity := FBody.GetLinearVelocity;
    if LVelocity.ToVec2.LengthSqr > 0.1 then
      FTurning.TurnToward(LVelocity.ToYaw);
  end;
  Turn;
end;

procedure TD3AI.FlyMove;
var
  LBlocking: TD3Entity;
  LOldOrigin, LOrigin, LNoDelta: TIdVec3;
begin
  if not Assigned(FBody) then
  begin
    Turn;
    RunPhysics;
    Exit;
  end;
  SetFlag(SBlocked, False);
  if (FMovement.State.Command <> TD3MoveCommand.None) and
    FMovement.ReachedPos(FMovement.State.Destination, FMovement.State.Command) then
    FMovement.StopMove(TD3MoveStatus.Done);
  if FMovement.State.Command <> TD3MoveCommand.ToPositionDirect then
    FBody.SetLinearVelocity(FlyVelocity);
  FlyTurn;

  // run the physics for this frame
  LOldOrigin := FBody.GetOrigin;
  FBody.UseFlyMove(True);
  LNoDelta.Zero;
  FBody.SetDelta(LNoDelta);
  FBody.ForceDeltaMove(FDisableGravity);
  RunPhysics;
  if not HitWithAttack then
  begin
    LBlocking := FBody.GetSlideMoveEntity;
    if Assigned(LBlocking) and Assigned(FKick) and TD3AIKick.IsPushable(LBlocking) then
      FKick.KickObstacles(ViewAxis.Rows[0], KickForce, LBlocking)
    else if FBody.GetMoveResult = TD3MonsterMoveResult.Blocked then
    begin
      FMovement.SetBlockTime(Game.GetTime + BLOCK_MILLISECONDS);
      SetFlag(SBlocked, True);
    end;
  end;

  LOrigin := FBody.GetOrigin;
  if (LOrigin.X <> LOldOrigin.X) or (LOrigin.Y <> LOldOrigin.Y) or (LOrigin.Z <> LOldOrigin.Z) then
    TouchTriggers;
  UpdateModelTransform;
end;

function TD3AI.UpdateAnimationControllers: Boolean;
begin
  Result := inherited UpdateAnimationControllers;
  // a dying entity has no movement any more
  if not (Assigned(FMovement) and Assigned(FBody)) or (FMovement.State.MoveType <> TD3MoveType.Fly) or
    GetFlag(SDead) then
    Exit;
  // lean into turns
  FFlight.AdjustAngles(FBody.GetLinearVelocity, ViewAxis, FMovement.FlySpeed);
  if FFlyTiltJoint <> D3_INVALID_JOINT then
    Animator.SetJointAxis(FFlyTiltJoint, jmWorld,
      TIdRotationConversions.AnglesToMat(TIdAngles.Create(FFlight.Pitch, 0, FFlight.Roll)))
  else
    SetViewAngles(TIdAngles.Create(FFlight.Pitch, FTurning.CurrentYaw, FFlight.Roll));
  Result := True;
end;

// idAI::DeadMove
procedure TD3AI.DeadMove;
begin
  if Assigned(FBody) then
  begin
    FBody.SetDelta(GetMoveDelta(ViewAxis, ViewAxis));
    RunPhysics;
    SetFlag(SOnGround, FBody.OnGround);
  end
  else
    RunPhysics;
end;

procedure TD3AI.SetBodyContents;
begin
  if SpawnArgs.GetBool('big_monster') then
    GetPhysics.SetContents(0)
  else if UseCombatBounds then
    GetPhysics.SetContents(CONTENTS_BODY or CONTENTS_SOLID)
  else
    GetPhysics.SetContents(CONTENTS_BODY);
end;

procedure TD3AI.SetChatSound;
var
  LSound: AnsiString;
  LMinimum, LMaximum: Integer;
begin
  // idAI::SetChatSound: only the time of the next sound, which draws a number of the game
  FChatTime := 0;
  if IsHidden or not Assigned(Game) then
    Exit;
  if HasEnemy then
  begin
    if not (SpawnArgs.GetString('snd_chatter_combat', '', LSound) and (Length(LSound) > 0)) then
      Exit;
    LMinimum := Trunc(SpawnArgs.GetFloat('chatter_combat_min', '5') * MILLISECONDS_PER_SECOND);
    LMaximum := Trunc(SpawnArgs.GetFloat('chatter_combat_max', '10') * MILLISECONDS_PER_SECOND);
  end
  else
  begin
    if SpawnArgs.GetBool('no_idle_chatter') then
      Exit;
    if not (SpawnArgs.GetString('snd_chatter', '', LSound) and (Length(LSound) > 0)) then
      Exit;
    LMinimum := Trunc(SpawnArgs.GetFloat('chatter_min', '5') * MILLISECONDS_PER_SECOND);
    LMaximum := Trunc(SpawnArgs.GetFloat('chatter_max', '10') * MILLISECONDS_PER_SECOND);
  end;
  FChatTime := Trunc(Game.GetTime + LMinimum + Game.RandomFloat * (LMaximum - LMinimum));
end;

procedure TD3AI.StartAmbientSound;
var
  LLength: Integer;
begin
  StartSound(SAmbientKey, D3_SND_CHANNEL_AMBIENT, 0, LLength);
end;

procedure TD3AI.EventActivate(const AActivator: TD3Entity);
var
  LPlayer: TD3Entity;
begin
  // ignore it when it is dead
  if GetFlag(SDead) then
    Exit;
  // make sure he's not dormant
  DormantStart := 0;
  // idAI::Activate: a cinematic AI plays its next animation and activates its targets at the end of the last one
  if FNumCinematics <> 0 then
  begin
    PlayCinematic;
    Exit;
  end;
  FActivated := True;
  SetFlag(SActivated, True);
  // the activator if it is a player, else the local player: the same entity in a game of one player
  LPlayer := nil;
  if Assigned(AActivator) and AActivator.IsPlayer then
    LPlayer := AActivator
  else if Assigned(Game) then
    LPlayer := Game.GetLocalPlayer;
  if Assigned(FEnemy) then
    FEnemy.ReactToActivation(LPlayer);
  // in a cinematic the script runs now, so that nothing starts a frame late
  if Cinematic then
  begin
    UpdateAIScript;
    Animator.ForceUpdate;
    UpdateAnimation;
    UpdateVisuals;
    Present;
  end;
end;

// idAI::PlayCinematic
procedure TD3AI.PlayCinematic;
var
  LAnimName: AnsiString;
  LAnim: Integer;
  LHead: TD3AFAttachment;
begin
  if FCinematic.Advance = TD3CinematicStep.Finished then
  begin
    if not SpawnArgs.GetBool(SCinematicNoHide) then
      Hide;
    if Assigned(Game) then
      ActivateTargets(Game.GetLocalPlayer)
    else
      ActivateTargets(nil);
    NeverDormant := False;
    Exit;
  end;

  Show;
  FAllowJointMod := False;
  Anims.AllowEyeFocus := False;

  if not SpawnArgs.GetString(FCinematic.AnimKey, '', LAnimName) then
  begin
    if Assigned(Game) then
      Game.Warning(AnsiString(Format(SMissingCinematicAnim, [string(FCinematic.AnimKey), string(GetName)])));
    Exit;
  end;

  Anims.Head.BlendFrames := 0;
  Anims.Head.LastBlendFrames := 0;
  Anims.Head.BecomeIdle;
  Anims.Legs.BlendFrames := 0;
  Anims.Legs.LastBlendFrames := 0;
  Anims.Legs.BecomeIdle;
  Anims.Torso.BlendFrames := 0;
  Anims.Torso.LastBlendFrames := 0;
  // ProcessEvent( &AI_PlayAnim, ANIMCHANNEL_TORSO, animname ): no script thread waits for the result here
  LAnim := Anims.GetAnim(ANIMCHANNEL_TORSO, LAnimName);
  if LAnim <> 0 then
  begin
    CheckAnimGroup(ANIMCHANNEL_TORSO);
    Anims.Play(ANIMCHANNEL_TORSO, LAnim, False);
  end;

  // make sure our model gets updated, and the anim bounds
  UpdateCinematicVisuals;
  LHead := GetHead;
  if Assigned(LHead) then
  begin
    // since the body anim was updated, we need to run physics to update the position of the head
    RunPhysics;
    LHead.UpdateAtOnce;
  end;
  NeverDormant := True;
end;

procedure TD3AI.UpdateCinematicVisuals;
begin
  Animator.ForceUpdate;
  UpdateAnimation;
  UpdateVisuals;
  Present;
end;

procedure TD3AI.SetFlag(const AName: AnsiString; const AValue: Boolean);
var
  LScripts: ID3ActorScripts;
begin
  // a variable of the script object (idScriptBool): without it there is nothing to write
  if not Assigned(Game) then
    Exit;
  LScripts := Game.GetActorScripts;
  if Assigned(LScripts) then
    LScripts.SetBoolean(EntityNumber, AName, AValue);
end;

function TD3AI.GetFlag(const AName: AnsiString): Boolean;
var
  LScripts: ID3ActorScripts;
begin
  LScripts := nil;
  if Assigned(Game) then
    LScripts := Game.GetActorScripts;
  Result := Assigned(LScripts) and LScripts.GetBoolean(EntityNumber, AName);
end;

procedure TD3AI.UpdateAIScript;
begin
  UpdateScript;
  // update the animstate if we're not hidden
  if FAllowHiddenMovement or not IsHidden then
    UpdateAnimState;
end;

procedure TD3AI.ClearFrameFlags;
var
  LScripts: ID3ActorScripts;
begin
  // so that the next run of the script sees what happens from now on
  if not Assigned(Game) then
    Exit;
  LScripts := Game.GetActorScripts;
  if not Assigned(LScripts) then
    Exit;
  LScripts.SetBoolean(EntityNumber, SPain, False);
  LScripts.SetFloat(EntityNumber, SSpecialDamage, 0);
  LScripts.SetBoolean(EntityNumber, SPushed, False);
end;

procedure TD3AI.Think;
var
  LMoveType: TD3MoveType;
  LPushedYaw: Single;
  LNoDelta: TIdAngles;
begin
  // if we are completely closed off from the player, don't do anything at all
  if CheckDormant then
    Exit;
  if (ThinkFlags and D3_TH_THINK) <> 0 then
  begin
    // clear out the enemy when he dies or is hidden
    if Assigned(FEnemy) then
      FEnemy.CheckEnemyDead;
    // the turn of a rotating pusher (idPush); the original rebuilds viewAxis from current_yaw at every think, the
    // port only when the yaw changes here (the turning of AnimMove sets it otherwise) and for who leans as it flies
    LPushedYaw := DeltaViewAngles.Yaw;
    LNoDelta.Zero;
    DeltaViewAngles := LNoDelta;
    if LPushedYaw <> 0 then
    begin
      FTurning.AddPushedYaw(LPushedYaw);
      SetViewYaw(FTurning.CurrentYaw);
    end
    else if FFlight.IsLeaning then
      SetViewYaw(FTurning.CurrentYaw);
    // a cinematic AI plays its next animation when the one on the torso is done; a hidden AI only runs its script
    if FNumCinematics <> 0 then
    begin
      if not IsHidden and Anims.Torso.AnimDone(0) then
        PlayCinematic;
      RunPhysics;
    end
    else if IsHidden and not FAllowHiddenMovement then
      UpdateAIScript
    else
    begin
      // the type that the script sets counts from the next frame
      LMoveType := FMovement.State.MoveType;
      if (LMoveType <> TD3MoveType.Dead) and Assigned(FEnemy) then
        FEnemy.UpdateEnemyPosition;
      UpdateAIScript;
      if GetFlag(SDead) or (LMoveType = TD3MoveType.Dead) then
        DeadMove
      else
      begin
        if LMoveType = TD3MoveType.Static then
          StaticMove
        else if LMoveType = TD3MoveType.Fly then
          FlyMove
        else
          AnimMove;
        CheckBlink;
      end;
    end;
    ClearFrameFlags;
  end
  else if (ThinkFlags and D3_TH_PHYSICS) <> 0 then
    RunPhysics;
  // UpdateAnimation does not call the frame commands of a hidden entity
  if IsHidden and FAllowHiddenMovement and Assigned(Animator) then
    Animator.ServiceAnims(Game.GetPreviousTime, Game.GetTime);
  UpdateAnimation;
  if Assigned(FParticles) then
    FParticles.Update;
  Present;
end;

function TD3AI.Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
  const ALocation: Integer): Boolean;
var
  LPain: Boolean;
begin
  LPain := inherited Pain(AInflictor, AAttacker, ADamage, ADir, ALocation);
  SetFlag(SPain, LPain);
  SetFlag(SDamage, True);

  // force a blink
  ForceBlink;

  // ignore damage from self
  if AAttacker <> Self then
  begin
    SetSpecialDamage(AInflictor);
    // an actor that hurts the AI and that it attacks on damage alerts the others and becomes its enemy
    if Assigned(FEnemy) then
      FEnemy.ReactToDamage(AAttacker);
  end;

  Result := LPain;
end;

procedure TD3AI.SetSpecialDamage(const AInflictor: TD3Entity);
var
  LSpecialDamage: Integer;
begin
  if not Assigned(Game) or not Assigned(Game.GetActorScripts) then
    Exit;
  if Assigned(AInflictor) then
    LSpecialDamage := AInflictor.SpawnArgs.GetInt('special_damage')
  else
    LSpecialDamage := 0;
  Game.GetActorScripts.SetFloat(EntityNumber, SSpecialDamage, LSpecialDamage);
end;

procedure TD3AI.Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
  const ALocation: Integer);
var
  LHead: TD3AFAttachment;
  LLength: Integer;
  LModelDeath: AnsiString;
  LNoVelocity: TIdVec3;
begin
  // make sure the monster is activated
  if Assigned(FMissile) then
    FMissile.EndAttack;
  SetSpecialDamage(AInflictor);
  if GetFlag(SDead) then
  begin
    SetFlag(SPain, True);
    SetFlag(SDamage, True);
    Exit;
  end;

  // stop all voice sounds
  StopSound(D3_SND_CHANNEL_VOICE);
  LHead := GetHead;
  if Assigned(LHead) then
  begin
    LHead.StopSound(D3_SND_CHANNEL_VOICE);
    LHead.Animator.ClearAllAnims(Game.GetTime, 100);
  end;

  FDisableGravity := False;
  FMovement.SetMoveType(TD3MoveType.Dead);
  if Assigned(FBody) then
  begin
    FBody.UseFlyMove(False);
    FBody.ForceDeltaMove(False);
  end;
  // end our looping ambient sound
  StopSound(D3_SND_CHANNEL_AMBIENT);
  TD3AIAlert.Notify(Game, AAttacker);

  // activate targets
  ActivateTargets(AAttacker);

  RemoveAttachments;
  if Assigned(FMissile) then
    FMissile.RemoveProjectile;
  FMovement.StopMove(TD3MoveStatus.Done);
  if Assigned(FEnemy) then
    FEnemy.ClearEnemy;
  SetFlag(SDead, True);

  // make monster nonsolid
  GetPhysics.SetContents(0);
  GetPhysics.UnlinkClip;
  Unbind;

  if StartRagdoll then
    StartSound(SDeathSound, D3_SND_CHANNEL_VOICE, 0, LLength);

  if SpawnArgs.GetString('model_death', '', LModelDeath) then
  begin
    // lost soul is only case that does not use a ragdoll and has a model_death
    StartSound(SDeathSound, D3_SND_CHANNEL_VOICE, 0, LLength);
    SetShaderParm(D3_SHADERPARM_TIMEOFFSET, -(Game.GetTime * D3_MS2SEC));
    SetModel(LModelDeath);
    // the lost soul stops where it died and impulses (explosions) no longer move it
    if Assigned(FBody) then
    begin
      LNoVelocity.Zero;
      FBody.SetLinearVelocity(LNoVelocity);
      FBody.PutToRest;
      FBody.DisableImpact;
    end;
  end;

  if Assigned(FParticles) then
    FParticles.StopRestarting;

  SetState(SStateKilled);
  Anims.WaitState := '';
  SpawnDrops;

  // a soul for the soul cube of the player, unless the soul cube killed
  if (AAttacker is TD3Player) and Assigned(AInflictor) and not (AInflictor is TD3SoulCubeMissile) then
    TD3Player(AAttacker).AddAIKill;
end;

procedure TD3AI.SpawnDrops;
var
  LIndex: Integer;
  LPair: TIdKeyValue;
  LClassNames: TArray<AnsiString>;
  LClassName: AnsiString;
  LArgs: TIdDict;
  LEntity: TD3Entity;
begin
  if not Assigned(Game) then
    Exit;
  LClassNames := nil;
  LIndex := SpawnArgs.MatchPrefix(SDropsPrefix);
  while LIndex >= 0 do
  begin
    if SpawnArgs.TryGetKeyVal(LIndex, LPair) then
      LClassNames := LClassNames + [LPair.Value];
    LIndex := SpawnArgs.MatchPrefix(SDropsPrefix, LIndex);
  end;
  for LClassName in LClassNames do
  begin
    LArgs := TIdDict.Create;
    try
      LArgs.SetValue('classname', LClassName);
      LArgs.SetValue('origin', GetPhysics.GetOrigin.ToString(2));
      Game.SpawnEntityDef(LArgs, LEntity);
    finally
      LArgs.Free;
    end;
  end;
end;

procedure TD3AI.RealKill;
var
  LRagdoll: TD3AF;
begin
  ChangeHealth(0);
  LRagdoll := Ragdoll;
  if Assigned(LRagdoll) and LRagdoll.IsLoaded then
  begin
    // clear impacts; physics is turned off by calling af.Rest()
    LRagdoll.Rest;
    BecomeActive(D3_TH_PHYSICS);
  end;
  Killed(Self, Self, 0, TIdVec3.Create(0, 0, 0), D3_INVALID_JOINT);
end;

procedure TD3AI.StopThinking;
begin
  BecomeInactive(D3_TH_THINK);
  ScriptDoneProcessing;
end;

procedure TD3AI.SetHealth(const AHealth: Integer);
begin
  ChangeHealth(AHealth);
  TakeDamage := True;
  SetFlag(SDead, AHealth <= 0);
end;

procedure TD3AI.DormantBegin;
begin
  if Assigned(FParticles) then
    FParticles.DormantBegin;
  if Assigned(FEnemy) then
    FEnemy.DormantBegin;
  inherited DormantBegin;
end;

procedure TD3AI.DormantEnd;
begin
  if Assigned(FEnemy) then
    FEnemy.DormantEnd;
  if Assigned(FParticles) then
    FParticles.DormantEnd;
  inherited DormantEnd;
end;

function TD3AI.GoesForCinematic: Boolean;
var
  LEnemy: TObject;
begin
  LEnemy := nil;
  if Assigned(FEnemy) then
    LEnemy := FEnemy.GetEnemy;
  Result := IsActive and Assigned(LEnemy);
end;

procedure TD3AI.Hide;
begin
  inherited Hide;
  TakeDamage := False;
  GetPhysics.SetContents(0);
  GetPhysics.UnlinkClip;
  StopSound(D3_SND_CHANNEL_AMBIENT);
  SetChatSound;
  StopMove;
end;

function TD3AI.CanBecomeSolid: Boolean;
var
  LClip: TD3Clip;
  LBounds: TGeoBounds;
  LModels: TList<TD3ClipModel>;
  LModel: TD3ClipModel;
  LHit: TD3Entity;
begin
  Result := True;
  if not (Assigned(Game) and Assigned(Game.GetClip)) then
    Exit;
  LClip := Game.GetClip;
  LBounds.Mins := GetPhysics.GetAbsBoundsMin;
  LBounds.Maxs := GetPhysics.GetAbsBoundsMax;
  LModels := TList<TD3ClipModel>.Create;
  try
    LClip.ClipModelsTouchingBounds(LBounds, MASK_MONSTERSOLID, LModels, D3_MAX_GENTITIES);
    for LModel in LModels do
    begin
      LHit := TD3Entity(LModel.Entity);
      if (not Assigned(LHit)) or (LHit = Self) or (not LHit.TakeDamage) then
        Continue;
      if GetPhysics.ClipContents(LModel) <> 0 then
        Exit(False);
    end;
  finally
    LModels.Free;
  end;
end;

procedure TD3AI.BecomeSolid;
begin
  GetPhysics.EnableClip;
  SetBodyContents;
end;

procedure TD3AI.StopMove;
begin
  FMovement.StopMove(TD3MoveStatus.Done);
end;

procedure TD3AI.Show;
begin
  inherited Show;
  SetBodyContents;
  GetPhysics.LinkClip;
  TakeDamage := not SpawnArgs.GetBool('noDamage');
  SetChatSound;
  StartAmbientSound;
end;

class procedure TD3AI.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LAI: TD3AI;
  LHeld: TObject;
begin
  LAI := TD3AI(AInstance);
  ASave.WriteInt(LAI.FNumCinematics);
  ASave.WriteBool(LAI.FActivated);
  ASave.WriteInt(LAI.FChatTime);
  ASave.WriteBool(LAI.FAllowMovement);
  ASave.WriteBool(LAI.FAllowHiddenMovement);
  ASave.WriteBool(LAI.FAllowJointMod);
  LAI.FTurning.SaveTo(ASave);
  ASave.WriteInt(Ord(LAI.FTalkState));
  // the cinematics and the talk of idAI::Save: current_cinematic, talkTarget, wakeOnFlashlight
  ASave.WriteInt(LAI.FCinematic.Current);
  ASave.WriteInt(LAI.FTalkTarget.Value);
  ASave.WriteBool(LAI.FWakeOnFlashlight);
  // renderEntity.noShadow of idEntity::Save
  ASave.WriteBool(LAI.FNoShadow);
  LAI.FMovement.SaveTo(ASave);
  LAI.FFlight.SaveTo(ASave);
  ASave.WriteBool(LAI.FDisableGravity);
  ASave.WriteBool(LAI.FIgnoreObstacles);
  // the parts the spawn made or not (a world that is not a game has none of them)
  ASave.WriteBool(Assigned(LAI.FBody));
  if Assigned(LAI.FBody) then
    LAI.FBody.SaveTo(ASave);
  ASave.WriteBool(Assigned(LAI.FAvoidance));
  if Assigned(LAI.FAvoidance) then
    LAI.FAvoidance.SaveTo(ASave);
  ASave.WriteBool(Assigned(LAI.FMissile));
  if Assigned(LAI.FMissile) then
  begin
    LAI.FMissile.SaveTo(ASave);
    // projectile.Save: the projectile of createMissile, born after the map (0 when there is none or it is gone)
    LHeld := nil;
    if Assigned(LAI.FMissile.Projectile) then
      LHeld := LAI.FMissile.Projectile.GetEntity;
    if LHeld is TD3Entity then
      ASave.WriteInt(TD3EntityPtr.Make(LAI.Game, TD3Entity(LHeld)).Value)
    else
      ASave.WriteInt(0);
  end;
  ASave.WriteBool(Assigned(LAI.FEnemy));
  if Assigned(LAI.FEnemy) then
    LAI.FEnemy.SaveTo(ASave);
  ASave.WriteBool(Assigned(LAI.FParticles));
  if Assigned(LAI.FParticles) then
    LAI.FParticles.SaveTo(ASave);
end;

class procedure TD3AI.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LAI: TD3AI;
  LTalkState: Integer;
  LCinematic: Integer;
  LHeld: TD3EntityPtr;
  LEntity: TD3Entity;
  LProjectile: ID3MissileProjectile;
begin
  LAI := TD3AI(AInstance);
  LAI.FNumCinematics := ARestore.ReadInt;
  LAI.FActivated := ARestore.ReadBool;
  LAI.FChatTime := ARestore.ReadInt;
  LAI.FAllowMovement := ARestore.ReadBool;
  LAI.FAllowHiddenMovement := ARestore.ReadBool;
  LAI.FAllowJointMod := ARestore.ReadBool;
  LAI.FTurning.RestoreFrom(ARestore);
  LTalkState := ARestore.ReadInt;
  if (LTalkState < Ord(Low(TD3TalkState))) or (LTalkState > Ord(High(TD3TalkState))) then
    ARestore.Error(AnsiString(Format(SSaveAI, [string(LAI.GetName)])));
  LAI.FTalkState := TD3TalkState(LTalkState);
  LCinematic := ARestore.ReadInt;
  if (LCinematic < 0) or (LCinematic > LAI.FCinematic.Count) then
    ARestore.Error(AnsiString(Format(SSaveAI, [string(LAI.GetName)])));
  LAI.FCinematic.Current := LCinematic;
  LAI.FTalkTarget := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LAI.FWakeOnFlashlight := ARestore.ReadBool;
  LAI.FNoShadow := ARestore.ReadBool;
  LAI.FMovement.RestoreFrom(ARestore);
  LAI.FFlight.RestoreFrom(ARestore);
  LAI.FDisableGravity := ARestore.ReadBool;
  LAI.FIgnoreObstacles := ARestore.ReadBool;
  if ARestore.ReadBool <> Assigned(LAI.FBody) then
    ARestore.Error(AnsiString(Format(SSaveAI, [string(LAI.GetName)])));
  if Assigned(LAI.FBody) then
    LAI.FBody.RestoreFrom(ARestore);
  if ARestore.ReadBool <> Assigned(LAI.FAvoidance) then
    ARestore.Error(AnsiString(Format(SSaveAI, [string(LAI.GetName)])));
  if Assigned(LAI.FAvoidance) then
    LAI.FAvoidance.RestoreFrom(ARestore);
  if ARestore.ReadBool <> Assigned(LAI.FMissile) then
    ARestore.Error(AnsiString(Format(SSaveAI, [string(LAI.GetName)])));
  if Assigned(LAI.FMissile) then
  begin
    LAI.FMissile.RestoreFrom(ARestore);
    LHeld := TD3EntityPtr.FromValue(ARestore.ReadInt);
    LProjectile := nil;
    if LHeld.Value <> 0 then
    begin
      LEntity := LHeld.GetEntity(LAI.Game);
      if not (LEntity is TD3Projectile) then
        ARestore.Error(AnsiString(Format(SSaveProjectile, [string(LAI.GetName)])));
      LProjectile := TD3ProjectileHandle.Create(LAI.Game, TD3Projectile(LEntity));
    end;
    LAI.FMissile.RestoreProjectile(LProjectile);
  end;
  if ARestore.ReadBool <> Assigned(LAI.FEnemy) then
    ARestore.Error(AnsiString(Format(SSaveAI, [string(LAI.GetName)])));
  if Assigned(LAI.FEnemy) then
    LAI.FEnemy.RestoreFrom(ARestore);
  if ARestore.ReadBool <> Assigned(LAI.FParticles) then
    ARestore.Error(AnsiString(Format(SSaveAI, [string(LAI.GetName)])));
  if Assigned(LAI.FParticles) then
    LAI.FParticles.RestoreFrom(ARestore);
end;

end.
