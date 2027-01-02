{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idEntity (the base of the entities)       }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.h, Entity.cpp (the entity as the  }
{  game table sees it: number, name, spawn arguments, think flags, the lists   }
{  that it is in). Physics, rendering, sound, binding, scripts objects,        }
{  targets and the network are not ported yet.                                 }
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
unit DelphiDoom.D3Game.Entity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Containers.LinkList, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.RefSound, DelphiDoom.D3Game.SoundEmitter, DelphiDoom.D3Game.SoundShaders.Intf,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.Physics.Impact.Intf, DelphiDoom.D3Game.Physics.Force.Intf, DelphiDoom.D3Game.Clip,
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Types, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.Push.Intf, DelphiDoom.IdLib.Text.Lexer,
  DelphiDoom.IdLib.Math.Vec4, DelphiDoom.D3Game.ActorScripts.Intf, DelphiDoom.Aas.D3.Intf, DelphiDoom.D3Sound.Intf,
  DelphiDoom.D3Game.DamageEffect.Intf, DelphiDoom.D3Game.DamageStats.Intf, DelphiDoom.D3Game.RadiusDamage.Intf,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Game.EntityGuiSet,
  DelphiDoom.D3Game.HudGuis.Intf, DelphiDoom.D3Game.EntitySignals;

type
  TD3Entity = class;

  /// <summary>
  ///   What the entity classes (triggers, movers) ask of the game beyond the table (<c>ID3EntityWorld</c>): the time,
  ///   the random numbers, the entities by name and number, the events and the scripts. The game implements it; an
  ///   entity whose world does not (the fake of the first tests) simply cannot post events or read the time.
  /// </summary>
  ID3EntityGame = interface
    ['{2D8A4F17-B3C6-4E09-9A51-7F0E6C28D3B4}']
    /// <summary>gameLocal.time</summary>
    function GetTime: Integer;
    /// <summary>gameLocal.previousTime</summary>
    function GetPreviousTime: Integer;
    /// <summary>The event definitions of the entity classes</summary>
    function GetEvents: TD3EntityEvents;
    /// <summary>gameLocal.GameState() == GAMESTATE_STARTUP: the map's entities are being spawned</summary>
    function IsStartup: Boolean;
    /// <summary>gameLocal.random.CRandomFloat()</summary>
    function CRandomFloat: Single;
    /// <summary>gameLocal.random.RandomInt( max ): from 0 to max - 1</summary>
    function RandomInt(const AMax: Integer): Integer;
    /// <summary>idDict::RandomPrefix with gameLocal.random: draws a number only if a key matches</summary>
    function RandomPrefix(const ASpawnArgs: TIdDict; const APrefix: AnsiString): AnsiString;
    /// <summary>gameLocal.random.RandomFloat: from 0 to 1</summary>
    function RandomFloat: Single;
    /// <summary>gameLocal.isMultiplayer</summary>
    function IsMultiplayer: Boolean;
    /// <summary>The sound shaders; nil for a game with no declarations of sounds</summary>
    function GetSoundShaders: ID3SoundShaders;
    /// <summary>gameSoundWorld; nil for a game without sound (the entities then keep only the state of their sounds)</summary>
    function GetSoundWorld: ID3SoundWorld;
    /// <summary>gameLocal.FindEntity: the entity of that name, nil if none</summary>
    function FindEntity(const AName: AnsiString): TD3Entity;
    /// <summary>gameLocal.entities[ number ]</summary>
    function GetEntityByNumber(const ANumber: Integer): TD3Entity;
    /// <summary>gameLocal.spawnIds[ number ]</summary>
    function GetSpawnId(const ANumber: Integer): Integer;
    /// <summary>gameLocal.Warning</summary>
    procedure Warning(const AText: AnsiString);
    /// <summary>gameLocal.Printf (the text ends in a line feed where the original's does)</summary>
    procedure Printf(const AText: AnsiString);
    /// <summary>gameLocal.spawnedEntities</summary>
    function GetSpawnedEntities: TIdLinkList<TD3Entity>;
    /// <summary>The services of the scripts; each may be nil (the game has no script machine)</summary>
    function GetEventQueue: ID3EventQueue;
    /// <summary>gameLocal.program.FindFunction; may be nil</summary>
    function GetScriptFunctions: ID3ScriptFunctions;
    /// <summary>The threads on script functions; may be nil</summary>
    function GetSpawnFunctions: ID3SpawnFunctions;
    /// <summary>The thread that runs an event handler; may be nil</summary>
    function GetScriptThreads: ID3ScriptThreads;
    /// <summary>The script objects of the entities; may be nil</summary>
    function GetScriptObjects: ID3ScriptObjects;
    /// <summary>gameLocal.clip; nil for a game with no clipping (the entities then have no clip models)</summary>
    function GetClip: TD3Clip;
    /// <summary>idGameLocal::GetLocalPlayer: the player of the entity number 0 (nil before it is spawned)</summary>
    function GetLocalPlayer: TD3Entity;
    /// <summary>idGameLocal::GetMapName: the name of the map file, without extension</summary>
    function GetMapName: AnsiString;
    /// <summary>The scripts of the levels; nil for a game that compiles none</summary>
    function GetLevelScripts: ID3LevelScripts;
    /// <summary>The cvars the world writes; nil for a game that has none</summary>
    function GetWorldCVars: ID3WorldCVars;
    /// <summary>gameLocal.sessionCommand: what the session is asked to do after this frame</summary>
    procedure SetSessionCommand(const ACommand: AnsiString);
    /// <summary>Sets <c>g_nightmare</c> (nothing for a game with no cvar for it)</summary>
    procedure AllowNightmare;
    /// <summary>idGameLocal::SetCamera: the camera of the view; nil gives it back to the player</summary>
    procedure SetCamera(const ACamera: TD3Entity);
    /// <summary>idGameLocal::GetCamera</summary>
    function GetCamera: TD3Entity;
    /// <summary>gameLocal.inCinematic</summary>
    function IsInCinematic: Boolean;
    /// <summary>gameLocal.skipCinematic</summary>
    function IsSkippingCinematic: Boolean;
    /// <summary>gameLocal.msec</summary>
    function GetMsec: Integer;
    /// <summary>idGameLocal::CalcFov with the aspect ratio of the game</summary>
    procedure CalcViewFov(const ABaseFov: Single; out AFovX, AFovY: Single);
    /// <summary>idGameLocal::SpawnEntityDef</summary>
    function SpawnEntityDef(const AArgs: TIdDict; out AEntity: TD3Entity): Boolean;
    /// <summary>idGameLocal::SpawnEntityType of the class of that name; nil if the class is not declared</summary>
    function SpawnEntityClass(const AClassName: AnsiString; const AArgs: TIdDict): TD3Entity;
    /// <summary>The script objects and threads of the actors; nil for a game with no script machine</summary>
    function GetActorScripts: ID3ActorScripts;
    /// <summary>Whether the map is being cleared or the game freed: no script destructor runs then</summary>
    function IsShuttingDown: Boolean;
    /// <summary>idGameLocal::GetAAS( name ): nil if the map has no navigation of that type</summary>
    function FindAas(const AName: AnsiString): IAasNavigator;
    /// <summary>
    ///   idGameLocal::SetAASAreaState: the areas with any of <c>AAreaContents</c> that touch the bounds are switched
    ///   off (<c>AClosed</c>) or on again for the routing of every type of navigation
    /// </summary>
    procedure SetAasAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer; const AClosed: Boolean);
    /// <summary>
    ///   idGameLocal::ProjectDecal: a decal on the static models around a point (g_decals on); an angle of 0 draws a
    ///   random one, even with no render world
    /// </summary>
    procedure ProjectDecal(const AOrigin, ADir: TIdVec3; const ADepth: Single; const AParallel: Boolean;
      const ASize: Single; const AMaterial: AnsiString; const AAngle: Single);
    /// <summary>
    ///   idEntity::ProjectOverlay: an overlay on the animated model of an entity; nothing (and no random number) if
    ///   the entity has no entity definition or its model is not made per change
    /// </summary>
    procedure ProjectOverlay(const AEntity: TD3Entity; const AOrigin, ADir: TIdVec3; const ASize: Single;
      const AMaterial: AnsiString);
    /// <summary>The damage effects of the game (sounds, wounds, blood splats and decals of the impacts)</summary>
    function GetDamageEffects: ID3DamageEffects;
    /// <summary>The counts of the damage; nil for a game that does not count it</summary>
    function GetDamageStats: ID3DamageStats;
    /// <summary>idGameLocal::RadiusDamage; nil for a game with no splash damage</summary>
    function GetRadiusDamage: ID3RadiusDamage;
  end;

  /// <summary>
  ///   idEntityPtr&lt;idEntity&gt;: a reference to an entity that goes null when the entity is deleted (its spawn id
  ///   says which entity of that number it was). The value is encoded as the original does
  ///   (<c>spawnId shl GENTITYNUM_BITS or number</c>), and 0 is no entity.
  /// </summary>
  // stile-ok: S05 l'entita', il suo puntatore e le due viste del mondo si riferiscono l'un l'altro
  TD3EntityPtr = record
  strict private
    FValue: Integer;
  public
    /// <summary>The reference to an entity of that game (nil: no entity)</summary>
    class function Make(const AGame: ID3EntityGame; const AEntity: TD3Entity): TD3EntityPtr; static;
    /// <summary>The entity, or nil if it is gone or was never set</summary>
    function GetEntity(const AGame: ID3EntityGame): TD3Entity;
    /// <summary>
    ///   idEntityPtr::Restore: the encoded value of a save (the spawn ids of the restored game are those of the save, so
    ///   the value names the same entity, or none if it is gone)
    /// </summary>
    class function FromValue(const AValue: Integer): TD3EntityPtr; static;
    /// <summary>The encoded spawn id and number; 0 is no entity</summary>
    property Value: Integer read FValue;
  end;

  /// <summary>
  ///   What an entity asks of the game (the parts of <c>gameLocal</c> that <c>idEntity</c> reaches): the entity table,
  ///   the names hash, the entityDefs, the script names and the list of the entities that think
  /// </summary>
  ID3EntityWorld = interface
    ['{C6E21A47-5D93-4B08-A1F7-30B9D8E4C562}']
    /// <summary>idGameLocal::RegisterEntity</summary>
    procedure RegisterEntity(const AEntity: TD3Entity);
    /// <summary>idGameLocal::UnregisterEntity</summary>
    procedure UnregisterEntity(const AEntity: TD3Entity);
    /// <summary>idGameLocal::AddEntityToHash: an error if the name is taken</summary>
    procedure AddEntityToHash(const AName: AnsiString; const AEntity: TD3Entity);
    /// <summary>idGameLocal::RemoveEntityFromHash</summary>
    function RemoveEntityFromHash(const AName: AnsiString; const AEntity: TD3Entity): Boolean;
    /// <summary>idGameLocal::FindEntityDef( name, false )</summary>
    function FindEntityDef(const AName: AnsiString): ID3EntityDef;
    /// <summary>declManager->DeclByIndex( DECL_ENTITYDEF, index )</summary>
    function FindEntityDefByIndex(const AIndex: Integer): ID3EntityDef;
    /// <summary>gameLocal.program.SetEntity( name, ent ): -1 takes the name away</summary>
    procedure SetScriptEntity(const AName: AnsiString; const AEntityNumber: Integer);
    /// <summary>idGameLocal::Error: prints and raises ED3GameException</summary>
    procedure Error(const AText: AnsiString);
    /// <summary>gameLocal.activeEntities: the head of the list of the entities that think</summary>
    function GetActiveEntities: TIdLinkList<TD3Entity>;
    /// <summary>gameLocal.numEntitiesToDeactivate</summary>
    function GetNumEntitiesToDeactivate: Integer;
    /// <summary>Sets gameLocal.numEntitiesToDeactivate</summary>
    procedure SetNumEntitiesToDeactivate(const AValue: Integer);
    /// <summary>gameLocal.sortTeamMasters: the active list needs the physics team masters at the front</summary>
    procedure SetSortTeamMasters(const AValue: Boolean);
    /// <summary>gameLocal.sortPushers: the active list needs the parametric bodies at the front</summary>
    procedure SetSortPushers(const AValue: Boolean);
    /// <summary>gameLocal.world: the world entity (nil until an idWorldspawn is spawned)</summary>
    function GetWorldEntity: TD3Entity;
    /// <summary>Sets gameLocal.world</summary>
    procedure SetWorldEntity(const AEntity: TD3Entity);
  end;

  /// <summary>
  ///   idEntity: the base class of what is in a map. It has a number in the game table, a name that is unique in the
  ///   map, the arguments it was spawned with and the flags that say what it does each frame. An entity that thinks
  ///   (its flags are not zero) is in the list of the active entities; the game calls <c>Think</c> on each one every
  ///   frame. <c>Spawn</c> registers the entity and names it; the destructor takes it out of the table, the names and
  ///   the lists, in the order of the original.
  /// </summary>
  TD3Entity = class(TD3Class)
  strict private
    FWorld: ID3EntityWorld;
    FEntityNumber: Integer;
    FEntityDefNumber: Integer;
    FThinkFlags: Integer;
    FCinematic: Boolean;
    FNeverDormant: Boolean;
    FHasAwakened: Boolean;
    FIsDormant: Boolean;
    FDormantStart: Integer;
    FHealth: Integer;
    FTakeDamage: Boolean;
    FNoTarget: Boolean;
    FCustomSkin: AnsiString;
    FRenderModel: AnsiString;
    FName: AnsiString;
    FSpawnArgs: TIdDict;
    FSpawnNode: TIdLinkList<TD3Entity>;
    FActiveNode: TIdLinkList<TD3Entity>;
    FGame: ID3EntityGame;
    FHidden: Boolean;
    FTargets: TList<TD3EntityPtr>;
    FPhysics: ID3Physics;
    FDefaultPhysics: ID3Physics;
    FTouchTrace: TCollisionTrace;
    FBindMaster: TD3Entity;
    FBindBody: Integer;
    FBindJoint: Integer;
    FBindOrientated: Boolean;
    FTeamMaster: TD3Entity;
    FTeamChain: TD3Entity;
    FSolidForTeam: Boolean;
    FForcePhysicsUpdate: Boolean;
    FRenderOrigin: TIdVec3;
    FRenderAxis: TIdMat3;
    FShaderParms: array[0..D3_MAX_SHADER_PARMS - 1] of Single;
    FRefSound: TD3RefSound;
    FSoundEmitter: TD3SoundEmitter;
    FWorldSound: ID3SoundEmitter;
    // renderEntity.gui: nil for an entity with no gui key or a game with no guis
    FGuis: TD3EntityGuiSet;
    // nil until a script asks for a signal (onSignal)
    FSignals: TD3EntitySignals;
    procedure ReadShaderParms;
    procedure SpawnGuis;
    function FindEntityGuis: ID3HudGuis;
    procedure FixupLocalizedStrings;
    procedure EventCacheSoundShader(const ASoundName: AnsiString);
    procedure EventStartSoundShader(const ASoundName: AnsiString; const AChannel: Integer);
    procedure EventStartSound(const AKey: AnsiString; const AChannel: Integer);
    procedure ReturnSoundLength(const ALength: Integer);
    class procedure DeclareSoundEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    procedure SpawnEntity;
    procedure RestoreSignals(const ARestore: ID3RestoreGame);
    function DoDormantTests: Boolean;
    procedure InitDefaultPhysics(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    function ReadSpawnBounds(out AMins, AMaxs: TIdVec3): Boolean;
    function CreateNamedClipModel(const AClip: TD3Clip; const AKey: AnsiString): TD3ClipModel;
    function CreateBoundsClipModel(const AClip: TD3Clip; const AMins, AMaxs: TIdVec3): TD3ClipModel;
    function InitBind(const AMaster: TD3Entity): Boolean;
    procedure FinishBind;
    procedure BindMasterJoint(const AMaster: TD3Entity; const AJoint: Integer; const AOrientated: Boolean);
    function GetBoundJointPosition(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
    procedure SpawnBindToJoint(const AParent: TD3Entity; const AJointName: AnsiString; const AOrientated: Boolean);
    procedure EventSpawnBind;
    procedure EventGetShaderParm(const AIndex: Integer);
    procedure EventGetColor;
    procedure EventSetShaderParms(const ARed, AGreen, ABlue, AAlpha: Single);
    class procedure DeclareShaderEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  protected
    /// <summary>cinematic = true: the entity thinks in a cinematic from now on</summary>
    procedure MakeCinematic;
    /// <summary>health = value: for the classes that give health (the damage goes through <c>Damage</c>)</summary>
    procedure ChangeHealth(const AValue: Integer);
    /// <summary>
    ///   thinkFlags as idEntity::Restore read them, for a class whose restore made its physics again after them (the
    ///   Activate of SetPhysics wakes the entity up); the active list and the counters of the game are not touched
    /// </summary>
    procedure RestoreThinkFlags(const AFlags: Integer);
    property World: ID3EntityWorld read FWorld;
    /// <summary>The game services of the entity classes; nil if the world is not a game</summary>
    property Game: ID3EntityGame read FGame;
    /// <summary>
    ///   What the physics objects of this entity ask of it: the time, the think flags and the position of the master
    ///   (<c>self->GetMasterPosition</c>)
    /// </summary>
    function CreatePhysicsHost: TD3PhysicsHost;
    function CreateMasterPositionFunc: TD3MasterPositionFunc;
    // gameLocal.push.ClipPush with this entity as the pusher; nil in a game without ID3GamePush
    function CreateClipPushFunc: TD3ClipPushFunc;
    // gameLocal.push.ClipTranslationalPush with this entity as the pusher; nil in a game without ID3GamePush
    function CreateClipTranslationalPushFunc: TD3ClipTranslationalPushFunc;
    /// <summary>
    ///   idEntity::GetPhysicsToVisualTransform: the model relative to the physics; false (the default) draws it at
    ///   the position and axis of the physics
    /// </summary>
    function GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean; virtual;
    /// <summary>idEntity::UpdateAnimationControllers: false (the default) when no controller changed the pose</summary>
    function UpdateAnimationControllers: Boolean; virtual;
    /// <summary>idEntity::PreBind (empty): a class that keeps positions in the master's space converts them here</summary>
    procedure PreBind; virtual;
    /// <summary>idEntity::PostBind (empty)</summary>
    procedure PostBind; virtual;
    /// <summary>
    ///   The steps of <c>Event_SpawnBind</c> for a bind relative to an animation of this entity: the joints take the
    ///   first frame of it. False (nothing changes) if the entity has no such animation.
    /// </summary>
    function BeginBindPose(const AAnimName: AnsiString): Boolean; virtual;
    /// <summary>After the bind made between <c>BeginBindPose</c> and here: the joints are computed again</summary>
    procedure EndBindPose; virtual;
    procedure PreUnbind; virtual;
    procedure PostUnbind; virtual;
    /// <summary>idEntity::StartSound where the caller does not ask for the length</summary>
    procedure EmitSound(const AKey: AnsiString; const AChannel: Integer);
    /// <summary>refSound.parms.soundShaderFlags |= flags</summary>
    procedure AddSoundFlags(const AFlags: Integer);
    /// <summary>
    ///   gameEdit->ParseSpawnArgsToRefSound( &amp;spawnArgs, &amp;refSound ), then refSound.shader = the shader of that
    ///   name (idSound::SetSound)
    /// </summary>
    procedure ParseRefSound(const AShader: AnsiString); overload;
    /// <summary>gameEdit->ParseSpawnArgsToRefSound( args, &amp;refSound ): the shader of the arguments</summary>
    procedure ParseRefSound(const AArgs: TIdDict); overload;
    /// <summary>
    ///   The sound straight on the emitter (made if missing), with no random draw: the length in milliseconds that
    ///   the emitter of the sound world gives (0 without a sound world)
    /// </summary>
    function StartOnEmitter(const AShader: AnsiString; const AChannel, AFlags: Integer;
      const ADiversity: Single = 0): Integer;
    /// <summary>
    ///   idEntity::UpdateSound: the emitter of the sound world takes the origin of the physics, the listener id and
    ///   the parms of the entity (nothing without one)
    /// </summary>
    procedure UpdateSound;
    /// <summary>
    ///   The entity as the damage effects see it: its spawn arguments, its render position, its sound on
    ///   SND_CHANNEL_BODY and its (virtual) <c>ProjectOverlay</c>; no joints. A class with joints adds them
    /// </summary>
    function DamageEffectTarget: TD3DamageEffectTarget; virtual;
    /// <summary>
    ///   The damage of a hit for the counts of the game (nothing for a damage of zero or less); <c>AKilled</c>: the
    ///   hit took the health from above zero to zero or below (a hit on a dead entity is not a kill)
    /// </summary>
    procedure NoteDamage(const ADamage: Integer; const AKilled: Boolean);
  public
    /// <summary>An entity of the world; the canceller is told when it is destroyed</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller = nil);
    /// <summary>
    ///   idEntity::~idEntity (the part ported): stops thinking, leaves the active list, the names hash and the entity
    ///   table
    /// </summary>
    destructor Destroy; override;
    /// <summary>
    ///   idEntity::Spawn, reduced to what the table needs and in the order of the original: registers the entity,
    ///   finds its entityDef, reads <c>cinematic</c>, names it (<c>name</c> or classname_entityDef_number) and reads
    ///   its health. A class that has its own spawn function calls this one first (<c>CallSpawn</c> does).
    /// </summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   The part of idEntity::Save that changes while the map runs: the spawn arguments, the think flags, the
    ///   dormancy, the health, hidden, the targets, the bind and the team (as entity numbers and spawn ids), the render
    ///   position, the shader parameters and the default physics. What the spawn function sets once (name, entityDef,
    ///   clip model, sound) is not written: the restore of this port goes to a map populated again.
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>The restore of <c>SaveClass</c> into the entity of the same number of the populated map</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   What of this entity the Save of its classes cannot hold yet (empty: nothing). A save of a game with such an
    ///   entity is refused before anything is written, with this text after the class name.
    /// </summary>
    function UnsavedState: AnsiString; virtual;
    /// <summary>
    ///   Whether an entity of this class born after the map (an item given, a debris) can be saved: the restore spawns
    ///   it again from its spawn arguments at its number and spawn id, then its classes read the rest. False here: a
    ///   class says true only when its Restore holds what the code that made it did after the spawn
    /// </summary>
    function RespawnsForRestore: Boolean; virtual;
    /// <summary>idEntity::Think: nothing here (the original runs the physics and presents the entity)</summary>
    procedure Think; virtual;
    /// <summary>
    ///   idEntity::SetModel and Event_SetModel: the render model, that the presenter sees at the next present
    ///   (idAnimatedEntity overrides)
    /// </summary>
    procedure SetModel(const AModelName: AnsiString); virtual;
    /// <summary>
    ///   idEntity::Collide: the physics of the entity hit something; true puts the body to rest. Nothing here
    /// </summary>
    function Collide(const ACollision: TCollisionTrace; const AVelocity: TIdVec3): Boolean; virtual;
    /// <summary>idEntity::GetImpactInfo: all zeros for a physics that takes no impacts</summary>
    function GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
    /// <summary>idEntity::ApplyImpulse: nothing for a physics that takes no impacts (virtual, as in the original)</summary>
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3); virtual;
    /// <summary>idEntity::AddForce: nothing for a physics that takes no forces</summary>
    procedure AddForce(const AId: Integer; const APoint, AForce: TIdVec3); virtual;
    /// <summary>idEntity::ActivatePhysics</summary>
    procedure ActivatePhysics;
    /// <summary>
    ///   idEntity::CheckDormant: an entity that is cut off from the player (the areas it is in are not connected to
    ///   one that a player sees, for 3 seconds) skips all its work; true when it is dormant. Always false while the
    ///   game has no dormancy (<c>g_dormancy</c> off), and for an entity with <c>neverDormant</c>
    /// </summary>
    function CheckDormant: Boolean;
    /// <summary>idEntity::DormantBegin: called when the entity becomes dormant; nothing here</summary>
    procedure DormantBegin; virtual;
    /// <summary>idEntity::DormantEnd: called when the entity wakes from being dormant; nothing here</summary>
    procedure DormantEnd; virtual;
    /// <summary>
    ///   idEntity::UpdatePVSAreas: the areas the entity is in, at most <c>D3_MAX_PVS_AREAS</c>, in <c>AAreas</c>;
    ///   returns how many. Unlike the original they come from the absolute bounds of the physics (there is no render
    ///   entity) and are looked up at every call
    /// </summary>
    function GetPVSAreas(var AAreas: TArray<Integer>): Integer;
    /// <summary>
    ///   Whether the start of a cinematic removes the entity (idGameLocal::SetCamera, for those that are not needed
    ///   by it and not dormant): here the ones marked <c>cinematic_remove</c>
    /// </summary>
    function GoesForCinematic: Boolean; virtual;
    /// <summary>idEntity::Event_SetNeverDormant</summary>
    procedure SetNeverDormant(const AEnable: Boolean);
    /// <summary>idEntity::AddContactEntity: the physics remembers who rests on it</summary>
    procedure AddContactEntity(const AEntity: TD3Entity);
    /// <summary>idEntity::RemoveContactEntity</summary>
    procedure RemoveContactEntity(const AEntity: TD3Entity);
    /// <summary>
    ///   <c>GetPhysics()->UpdateTime( time )</c> of a frame in a cinematic: the entities that are not in it only follow
    ///   the time. Nothing here (no physics yet).
    /// </summary>
    procedure UpdatePhysicsTime(const ATime: Integer); virtual;
    /// <summary>idEntity::GetEntityDefName: "*unknown*" for an entity with no entityDef</summary>
    function GetEntityDefName: AnsiString;
    /// <summary>
    ///   idEntity::SetName: takes the old name out of the hash and the script, and puts the new one in; "NULL" and
    ///   "null_entity" are reserved. The name is set before the hash is asked, so a name that is taken stays on the
    ///   entity when the error is raised (as in the original).
    /// </summary>
    procedure SetName(const ANewName: AnsiString);
    /// <summary>idEntity::GetName</summary>
    function GetName: AnsiString;
    /// <summary>idEntity::IsActive: in the list of the entities that think</summary>
    function IsActive: Boolean;
    /// <summary>idEntity::BecomeActive: adds the flags; joins the active list if it was not in it</summary>
    procedure BecomeActive(const AFlags: Integer);
    /// <summary>
    ///   idEntity::BecomeInactive: takes the flags away; an entity with no flags left is counted to be taken out of
    ///   the list at the end of the frame. The physics team rules of the original are not ported (no teams yet).
    /// </summary>
    procedure BecomeInactive(const AFlags: Integer);
    /// <summary>
    ///   The events the base entity answers (idEntity's <c>EVENT</c> lines that this phase ports: <c>&lt;findTargets&gt;</c>,
    ///   <c>activateTargets</c>, <c>hide</c>, <c>show</c>, <c>getName</c>, <c>setName</c>, <c>numTargets</c>,
    ///   <c>getTarget</c>, <c>isHidden</c>, <c>getShaderParm</c>, <c>setShaderParm</c>,
    ///   <c>setShaderParms</c>, <c>setColor</c>, <c>getColor</c>): call it on the declaration of the class
    /// </summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>An event argument for an entity (its number, -1 for none)</summary>
    class function EntityArg(const AEntity: TD3Entity): TDoomScriptEventArg; static;
    /// <summary>The entity of an event argument (nil for none or for an entity that is gone)</summary>
    function EntityFromArg(const AArg: TDoomScriptEventArg): TD3Entity;
    /// <summary>idClass::ProcessEvent( ev, entity ): an event with one entity argument</summary>
    function ProcessEntityEvent(const AEvent: TDoomScriptEventDef; const AEntity: TD3Entity): Boolean;
    /// <summary>idClass::PostEventMS</summary>
    procedure PostEventMS(const AEvent: TDoomScriptEventDef; const ATime: Integer); overload;
    /// <summary>idClass::PostEventMS of this entity</summary>
    procedure PostEventMS(const AEvent: TDoomScriptEventDef; const ATime: Integer;
      const AArgs: array of TDoomScriptEventArg); overload;
    /// <summary>idClass::PostEventSec</summary>
    procedure PostEventSec(const AEvent: TDoomScriptEventDef; const ASeconds: Single); overload;
    /// <summary>idClass::PostEventSec of this entity</summary>
    procedure PostEventSec(const AEvent: TDoomScriptEventDef; const ASeconds: Single;
      const AArgs: array of TDoomScriptEventArg); overload;
    /// <summary>idClass::CancelEvents( ev )</summary>
    procedure CancelEvent(const AEvent: TDoomScriptEventDef);
    /// <summary>idEntity::IsHidden</summary>
    function IsHidden: Boolean;
    /// <summary>
    ///   idEntity::StartSound: the sound of the key <c>snd_*</c> of the spawn arguments; false if there is none
    /// </summary>
    function StartSound(const AKey: AnsiString; const AChannel, AFlags: Integer; out ALength: Integer): Boolean;
    /// <summary>
    ///   idEntity::StartSoundShader: draws a random number unless the entity has a <c>s_diversity</c>, then starts
    ///   the sound on the emitter. False for an empty name. The length is 0: no sample is read.
    /// </summary>
    function StartSoundShader(const AShader: AnsiString; const AChannel, AFlags: Integer;
      out ALength: Integer): Boolean;
    /// <summary>idEntity::FreeSoundEmitter( true ): the sounds stop and the emitter goes away</summary>
    procedure FreeSoundEmitter;
    /// <summary>
    ///   refSound.referenceSound->CurrentlyPlaying: the emitter of the sound world if there is one (a sound that does
    ///   not loop ends after its length), the state of the game otherwise
    /// </summary>
    function SoundCurrentlyPlaying: Boolean;
    /// <summary>The emitter of the sound world; nil until the first sound starts or without a sound world</summary>
    property WorldSoundEmitter: ID3SoundEmitter read FWorldSound;
    /// <summary>idEntity::StopSound; channel 0 stops them all</summary>
    procedure StopSound(const AChannel: Integer);
    /// <summary>idEntity::FadeSound</summary>
    procedure FadeSound(const AChannel: Integer; const ATo, AOverSeconds: Single);
    /// <summary>refSound: the sound keys of the spawn arguments</summary>
    property RefSound: TD3RefSound read FRefSound;
    /// <summary>refSound.referenceSound: nil until the first sound starts</summary>
    property SoundEmitter: TD3SoundEmitter read FSoundEmitter;
    /// <summary>
    ///   idEntity::SetShaderParm: warns and does nothing for an index out of range. The visuals are not updated
    ///   (no renderer).
    /// </summary>
    procedure SetShaderParm(const AIndex: Integer; const AValue: Single);
    /// <summary>renderEntity.shaderParms[ index ]; the index must be in range</summary>
    function GetShaderParm(const AIndex: Integer): Single;
    /// <summary>idEntity::SetColor( idVec4 ): the first four shader parameters</summary>
    procedure SetColor(const AColor: TIdVec4); overload; virtual;
    /// <summary>idEntity::SetColor( red, green, blue ): the alpha stays</summary>
    procedure SetColor(const ARed, AGreen, ABlue: Single); overload; virtual;
    /// <summary>idEntity::GetColor( idVec4 )</summary>
    function GetColor: TIdVec4; virtual;
    /// <summary>idEntity::Hide: nothing to free or update without a renderer</summary>
    procedure Hide; virtual;
    /// <summary>idEntity::Show</summary>
    procedure Show; virtual;
    /// <summary>
    ///   idEntity::Damage from the world (no inflictor nor attacker), with no direction and no location
    /// </summary>
    procedure Damage(const ADamageDefName: AnsiString; const AScale: Single); overload;
    /// <summary>
    ///   idEntity::Damage: an entity that takes damage loses the <c>damage</c> of the def (the scale is for the
    ///   subclasses); at zero health or below it is killed, otherwise it feels pain. A missing inflictor or attacker
    ///   is the world; the attacker is told first (<c>DamageFeedback</c>). A missing def is an error of the game.
    /// </summary>
    procedure Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const AScale: Single; const ALocation: Integer); overload; virtual;
    /// <summary>
    ///   idEntity::DamageFeedback: the entity hurt a victim with that inflictor and may change the damage; nothing
    ///   in the base (the player and the AI have their own)
    /// </summary>
    procedure DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer); virtual;
    /// <summary>
    ///   idPlayer::AddProjectileHits for the owner of a projectile that is a player (<c>IsPlayer</c>); nothing in the
    ///   base
    /// </summary>
    procedure AddProjectileHits(const ACount: Integer); virtual;
    /// <summary>idPlayer::SetLastHitTime for the owner of a projectile that is a player; nothing in the base</summary>
    procedure SetLastHitTime(const ATime: Integer); virtual;
    /// <summary>
    ///   idPlayer::PowerUpModifier (a <c>D3_POWERUP_MODIFIER_*</c> type) for the owner of a projectile that is a
    ///   player; 1 in the base
    /// </summary>
    function PowerUpModifier(const AType: Integer): Single; virtual;
    /// <summary>
    ///   idEntity::AddDamageEffect: what a projectile or a melee hit leaves on an entity that bleeds (an impact sound
    ///   and a wound overlay of the surface type of the collision); nothing for an entity with no game
    /// </summary>
    procedure AddDamageEffect(const ACollision: TCollisionTrace; const AVelocity: TIdVec3;
      const ADamageDefName: AnsiString); virtual;
    /// <summary>
    ///   idEntity::ProjectOverlay: an overlay on the model of the entity (<c>ID3EntityGame.ProjectOverlay</c>); an
    ///   actor puts it on what is bound to it as well
    /// </summary>
    procedure ProjectOverlay(const AOrigin, ADir: TIdVec3; const ASize: Single; const AMaterial: AnsiString); virtual;
    /// <summary>
    ///   idGameLocal::RequirementMet: an entity that requires an item is met by a player that has it in its inventory
    ///   (the item is taken away if <c>ARemoveItem</c> is not zero); an activator that is not a player always meets it
    ///   (the original dereferences a null activator: here it is met)
    /// </summary>
    function RequirementMet(const AActivator: TD3Entity; const ARequires: AnsiString;
      const ARemoveItem: Integer): Boolean;
    /// <summary><c>IsType( idPlayer::Type )</c>: false; <c>TD3Player</c> says true</summary>
    function IsPlayer: Boolean; virtual;
    /// <summary><c>IsType( idActor::Type )</c>: false; <c>TD3Actor</c> and <c>TD3Player</c> say true</summary>
    function IsActor: Boolean; virtual;
    /// <summary>
    ///   <c>IsType( idAFEntity_Base::Type ) &amp;&amp; IsActiveAF()</c>: false; <c>TD3AFEntityBase</c> says whether its
    ///   figure is started
    /// </summary>
    function IsActiveAF: Boolean; virtual;
    /// <summary>idEntity::GetAnimator answers something: the entity has the joints of a skeletal model</summary>
    function HasSkeleton: Boolean; virtual;
    /// <summary>idPlayer::FindInventoryItem: the item with that name is in the inventory (an entity has none)</summary>
    function FindInventoryItem(const AName: AnsiString): Boolean; virtual;
    /// <summary>idPlayer::RemoveInventoryItem</summary>
    procedure RemoveInventoryItem(const AName: AnsiString); virtual;
    /// <summary>idEntity::HasSignal: a script thread waits for the signal (<c>onSignal</c> of the scripts)</summary>
    function HasSignal(const ASignal: Integer): Boolean; virtual;
    /// <summary>
    ///   idEntity::SetSignal: the thread runs the function when the entity gets the signal (<c>D3_SIG_*</c>); an error
    ///   of the game for more than <c>D3_MAX_SIGNAL_THREADS</c> threads
    /// </summary>
    procedure SetSignal(const ASignal, AThreadNum: Integer; const AFunctionName: AnsiString);
    /// <summary>idEntity::ClearSignalThread: the thread does not wait for the signal any more</summary>
    procedure ClearSignalThread(const ASignal, AThreadNum: Integer);
    /// <summary>
    ///   idEntity::Signal: the threads that wait for the signal leave what they do and run their function at once;
    ///   they wait for it no more
    /// </summary>
    procedure Signal(const ASignal: Integer); virtual;
    /// <summary>
    ///   What idWeapon::AlertMonsters does to the entity that the trace of a flashlight hits: nothing; an idAI wakes
    ///   (<c>idAI::TouchedByFlashlight</c>), an idTrigger is touched by <c>AOwner</c> (<c>TouchedBy</c>)
    /// </summary>
    procedure TouchedByFlashlight(const AOwner: TD3Entity; const ATrace: TCollisionTrace); virtual;
    /// <summary>
    ///   The character of idPlayer::UpdateFocus that this entity stands for: nil; an idAI that can talk
    ///   (<c>GetTalkState() &gt;= TALK_OK</c>) is itself, the head of an idAI (idAFAttachment) is its body
    /// </summary>
    function TalkingCharacter: TD3Entity; virtual;
    /// <summary>idAI::TalkTo: nothing for an entity that is not an idAI</summary>
    procedure TalkTo(const AActor: TD3Entity); virtual;
    /// <summary>
    ///   <c>Signal( SIG_TOUCH )</c> and <c>ProcessEvent( &amp;EV_Touch, AOther, &amp;ATrace )</c>: the touch of a
    ///   trigger by an entity that is not moving into it (the trace of a flashlight)
    /// </summary>
    procedure TouchedBy(const AOther: TD3Entity; const ATrace: TCollisionTrace);
    /// <summary>idEntity::FindTargets: the entities named by the <c>target</c> keys (an entity that targets itself is an error)</summary>
    procedure FindTargets;
    /// <summary>idEntity::RemoveNullTargets</summary>
    procedure RemoveNullTargets;
    /// <summary>
    ///   idEntity::ActivateTargets: sends <c>activate</c> to the targets that answer it and triggers the guis of
    ///   every target
    /// </summary>
    procedure ActivateTargets(const AActivator: TD3Entity);
    /// <summary>idEntity::TriggerGuis: idUserInterface::Trigger of the guis of the entity at the game time</summary>
    procedure TriggerGuis;
    /// <summary>
    ///   idEntity::UpdateChangeableSpawnArgs: the guis of the entity take the <c>gui_parm</c> keys of ASource (nil:
    ///   the spawn arguments). The update of the camera target (EV_UpdateCameraTarget) is not ported
    /// </summary>
    procedure UpdateChangeableSpawnArgs(const ASource: TIdDict); virtual;
    /// <summary>
    ///   idEntity::HandleSingleGuiCommand: a command of a gui of AEntityGui that this class knows, read from ALexer;
    ///   the base knows none (false, nothing read)
    /// </summary>
    function HandleSingleGuiCommand(const AEntityGui: TD3Entity; const ALexer: TIdLexer): Boolean; virtual;
    /// <summary>The number of targets of the entity</summary>
    function NumTargets: Integer;
    /// <summary>The target of that place, nil for none or for an entity that is gone</summary>
    function GetTarget(const AIndex: Integer): TD3Entity;
    /// <summary>
    ///   idEntity::RunPhysics: the team master runs the physics of the whole team (the clip of the parts that are not
    ///   <c>solidForTeam</c> is off meanwhile), then posts <c>&lt;reachedpos&gt;</c> and <c>&lt;reachedang&gt;</c> at the
    ///   end of a motion. A part that pushes and is blocked (gameLocal.push, <c>ID3GamePush</c> of the game) stops the
    ///   team: the parts before it go back, the pushed entities go back, and the team gets <c>&lt;teamblocked&gt;</c>
    ///   and the part <c>&lt;partblocked&gt;</c>, after <c>SIG_BLOCKED</c>. The pushed entities are told
    ///   (<c>SetPushed</c>).
    /// </summary>
    function RunPhysics: Boolean;
    /// <summary>idEntity::GetPhysics</summary>
    function GetPhysics: ID3Physics;
    /// <summary>idEntity::SetPhysics: nil gives the entity its default (static) physics back</summary>
    procedure SetPhysics(const APhysics: ID3Physics);
    /// <summary>
    ///   idEntity::RestorePhysics: the physics the entity runs, after a restore. Only the pointer: no activation, no
    ///   time and no master, which the save of that physics has.
    /// </summary>
    procedure RestorePhysics(const APhysics: ID3Physics);
    /// <summary>idEntity::SetOrigin</summary>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <summary>idEntity::SetAxis</summary>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <summary>idEntity::SetAngles</summary>
    procedure SetAngles(const AAngles: TIdAngles);
    /// <summary>
    ///   idEntity::Teleport: the physics goes to the point with those angles. The actors and the player have their
    ///   own. <c>ADestination</c> (may be nil) is only for the player.
    /// </summary>
    procedure Teleport(const AOrigin: TIdVec3; const AAngles: TIdAngles; const ADestination: TD3Entity); virtual;
    /// <summary>
    ///   idActor::GetDeltaViewAngles as idPush asks it of any entity: zero for an entity that is not an actor
    /// </summary>
    function GetDeltaViewAngles: TIdAngles; virtual;
    /// <summary>idActor::SetDeltaViewAngles: ignored by an entity that is not an actor</summary>
    procedure SetDeltaViewAngles(const AAngles: TIdAngles); virtual;
    /// <summary>idEntity::IsAtRest</summary>
    function IsAtRest: Boolean;
    /// <summary>
    ///   idEntity::UpdateModelTransform: the position of the render entity is the one of the physics. The render entity
    ///   is the position a bound entity takes from its master (<c>GetMasterPosition</c>).
    /// </summary>
    procedure UpdateModelTransform;
    /// <summary>
    ///   idEntity::UpdateFromPhysics (the TH_UPDATEVISUALS flag is not ported; an entity that needs it, idBeam, sets
    ///   it in its override)
    /// </summary>
    procedure UpdateFromPhysics(const AMoveBack: Boolean); virtual;
    /// <summary>idEntity::GetMasterPosition: false for an entity that is not bound</summary>
    function GetMasterPosition(out AMasterOrigin: TIdVec3; out AMasterAxis: TIdMat3): Boolean;
    /// <summary>idEntity::GetLocalVector (a world vector in the master's space)</summary>
    function GetLocalVector(const AVector: TIdVec3): TIdVec3;
    /// <summary>idEntity::GetLocalCoordinates (a world position in the master's space)</summary>
    function GetLocalCoordinates(const AVector: TIdVec3): TIdVec3;
    /// <summary>idEntity::GetWorldVector</summary>
    function GetWorldVector(const AVector: TIdVec3): TIdVec3;
    /// <summary>idEntity::GetWorldCoordinates</summary>
    function GetWorldCoordinates(const AVector: TIdVec3): TIdVec3;
    /// <summary>
    ///   idEntity::Bind: the entity follows the master; the master's position is that of its render entity. A nil
    ///   master, the entity itself or the world (<c>gameLocal.world</c>) just unbinds; an error for binding the world or
    ///   the entity to itself.
    /// </summary>
    procedure Bind(const AMaster: TD3Entity; const AOrientated: Boolean);
    /// <summary>
    ///   idEntity::BindToJoint by name: a master with no skeleton is a warning and nothing is bound (after unbinding);
    ///   a joint that is not there is a warning and the entity follows the render position of the master
    /// </summary>
    procedure BindToJoint(const AMaster: TD3Entity; const AJointName: AnsiString; const AOrientated: Boolean); overload;
    /// <summary>idEntity::BindToJoint by joint number (<c>D3_INVALID_JOINT</c>: the render position)</summary>
    procedure BindToJoint(const AMaster: TD3Entity; const AJoint: Integer; const AOrientated: Boolean); overload;
    /// <summary>The joint of the master the entity is bound to, <c>D3_INVALID_JOINT</c> if none</summary>
    property BindJoint: Integer read FBindJoint;
    /// <summary>The number of the joint of that name; <c>D3_INVALID_JOINT</c> for an entity with no such joint</summary>
    function GetJointHandle(const AName: AnsiString): Integer; virtual;
    /// <summary>
    ///   idAnimator::GetJointTransform: the joint in model space at a time; false (outputs untouched) for an entity
    ///   with no such joint
    /// </summary>
    function GetJointTransform(const AJoint, ATime: Integer; var AOrigin: TIdVec3; var AAxis: TIdMat3): Boolean; virtual;
    /// <summary>idEntity::BindToBody: a body of the physics of the master (all have one here: the id is ignored)</summary>
    procedure BindToBody(const AMaster: TD3Entity; const ABodyId: Integer; const AOrientated: Boolean);
    /// <summary>idEntity::Unbind</summary>
    procedure Unbind;
    /// <summary>idEntity::RemoveBinds: unbinds and removes (<c>&lt;immediateremove&gt;</c> posted) every entity bound to this one</summary>
    procedure RemoveBinds;
    /// <summary>idEntity::IsBound: the entity has a master</summary>
    function IsBound: Boolean;
    /// <summary>idEntity::IsBoundTo</summary>
    function IsBoundTo(const AMaster: TD3Entity): Boolean;
    /// <summary>idEntity::GetBindMaster</summary>
    function GetBindMaster: TD3Entity;
    /// <summary>idEntity::JoinTeam: the entity joins the physics team of the other one</summary>
    procedure JoinTeam(const ATeamMember: TD3Entity);
    /// <summary>idEntity::QuitTeam</summary>
    procedure QuitTeam;
    /// <summary>idEntity::GetTeamMaster</summary>
    function GetTeamMaster: TD3Entity;
    /// <summary>idEntity::GetNextTeamEntity</summary>
    function GetNextTeamEntity: TD3Entity;
    /// <summary>The body of the master the entity is bound to</summary>
    property BindBody: Integer read FBindBody;
    /// <summary>Whether the entity turns with its master</summary>
    property BindOrientated: Boolean read FBindOrientated;
    /// <summary>fl.solidForTeam (idDoor::Spawn sets it: every piece of a door is solid when its team mates push)</summary>
    property SolidForTeam: Boolean read FSolidForTeam write FSolidForTeam;
    /// <summary>renderEntity.origin</summary>
    property RenderOrigin: TIdVec3 read FRenderOrigin;
    /// <summary>renderEntity.axis</summary>
    property RenderAxis: TIdMat3 read FRenderAxis;
    /// <summary>
    ///   idEntity::TouchTriggers: sends <c>&lt;touch&gt;</c> to every trigger (an entity whose clip model has the
    ///   contents <c>CONTENTS_TRIGGER</c>) that the clip model of this entity is in, at its current position. The
    ///   game calls it from the think function of the entities that walk (<c>idPlayer</c>, <c>idAI</c>): nothing in
    ///   the original calls it for a mover. True if some trigger was touched.
    /// </summary>
    function TouchTriggers: Boolean;
    /// <summary>
    ///   The trace the entity is being touched with: valid while a <c>&lt;touch&gt;</c> event is processed (the
    ///   second argument of <c>Event_Touch( idEntity *other, trace_t *trace )</c>)
    /// </summary>
    property TouchTrace: TCollisionTrace read FTouchTrace;
    /// <summary>entityNumber: the index in the entity table</summary>
    property EntityNumber: Integer read FEntityNumber write FEntityNumber;
    /// <summary>entityDefNumber: the index of the entityDef</summary>
    property EntityDefNumber: Integer read FEntityDefNumber;
    /// <summary>The think flags that are set</summary>
    property ThinkFlags: Integer read FThinkFlags;
    /// <summary>The entity thinks in a cinematic</summary>
    property Cinematic: Boolean read FCinematic;
    /// <summary>fl.neverDormant: false until a class or the key <c>neverDormant</c> says so</summary>
    property NeverDormant: Boolean read FNeverDormant write FNeverDormant;
    /// <summary>fl.isDormant</summary>
    property IsDormant: Boolean read FIsDormant;
    /// <summary>dormantStart: the time the entity was first closed off from the player; 0 if it is not</summary>
    property DormantStart: Integer read FDormantStart write FDormantStart;
    /// <summary>The health of the entity</summary>
    property Health: Integer read FHealth;
    /// <summary>fl.takedamage: an entity that does not take damage ignores <c>Damage</c> (false until a class sets it)</summary>
    property TakeDamage: Boolean read FTakeDamage write FTakeDamage;
    /// <summary>fl.notarget: the monsters never attack this entity on sight (the cheat <c>notarget</c>)</summary>
    property NoTarget: Boolean read FNoTarget write FNoTarget;
    /// <summary>
    ///   renderEntity.customSkin, by name ('' for none): the key <c>skin</c> at the spawn (the default skin of a model
    ///   def is not ported), then <c>SetSkin</c>
    /// </summary>
    property CustomSkin: AnsiString read FCustomSkin;
    /// <summary>
    ///   renderEntity.hModel, by name, of the last <c>SetModel</c> of the entity (the key <c>model</c> at the spawn);
    ///   '' if it has had none. The model def of an idAnimatedEntity is the one of its animator
    /// </summary>
    property RenderModel: AnsiString read FRenderModel;
    /// <summary>
    ///   idEntity::SetSkin and Event_SetSkin: the skin of the render entity ('' for none); the presenter sees it at the
    ///   next present, as the UpdateVisuals of the original
    /// </summary>
    procedure SetSkin(const ASkinName: AnsiString);
    /// <summary>idEntity::Pain: the entity took damage and is alive; false (it has no pain animation)</summary>
    function Pain(const ADamage: Integer): Boolean; overload; virtual;
    /// <summary>
    ///   idEntity::Pain with who hurt the entity, the direction and the location; the base calls
    ///   <c>Pain( damage )</c>
    /// </summary>
    function Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer): Boolean; overload; virtual;
    /// <summary>idEntity::Killed: the entity's health went to zero or below; nothing in the base</summary>
    procedure Killed(const ADamage: Integer); overload; virtual;
    /// <summary>
    ///   idEntity::Killed with who killed the entity, the direction and the location; the base calls
    ///   <c>Killed( damage )</c>
    /// </summary>
    procedure Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer); overload; virtual;
    /// <summary>The keys and values the entity was spawned with</summary>
    property SpawnArgs: TIdDict read FSpawnArgs;
    /// <summary>renderEntity.gui: the guis of the keys gui, gui2, gui3; nil for none (or a game with no guis)</summary>
    property Guis: TD3EntityGuiSet read FGuis;
    /// <summary>The node of the list of all the spawned entities (<c>gameLocal.spawnedEntities</c>)</summary>
    property SpawnNode: TIdLinkList<TD3Entity> read FSpawnNode;
    /// <summary>The node of the list of the entities that think (<c>gameLocal.activeEntities</c>)</summary>
    property ActiveNode: TIdLinkList<TD3Entity> read FActiveNode;
  end;

implementation

uses
  DelphiDoom.IdLib.Text.Strings, DelphiDoom.MathCore.Float.Conversions, DelphiDoom.Geometry.TraceModel, DelphiDoom.D3Game.PhysicsStatic,
  DelphiDoom.D3Game.Dormancy.Intf, DelphiDoom.Decl.Material.Types, DelphiDoom.D3Game.Push,
  DelphiDoom.D3Game.GamePush.Intf, DelphiDoom.D3Game.EntityGuis.Intf, DelphiDoom.D3Game.SignalThreads.Intf;

const
  // STRTABLE_ID
  SStringTableId = '#str_';
  SSelfTarget = 'Entity ''%s'' is targeting itself';
  SNoSkeletalModels = 'idEntity::BindToJoint: entity ''%s'' cannot support skeletal models.';
  SJointNotFound = 'idEntity::BindToJoint: joint ''%s'' not found on entity ''%s''.';
  SBindAnimNotFound = 'Anim ''%s'' not found for bind on ''%s''';
  SInvalidBounds = 'Invalid bounds ''%s''-''%s'' on entity ''%s''';
  SInvalidSize = 'Invalid size ''%s'' on entity ''%s''';
  SReservedName = 'Cannot name entity ''%s''.  ''%s'' is reserved for script.';
  SUnknownDef = '*unknown*';
  SUnknownDamageDef = 'Unknown damageDef ''%s''' + #10;
  SShaderParmRange = 'shader parm index (%d) out of range';
  SSaveTargetCount = 'idEntity::Restore: invalid number of targets (%d)';
  SSavePhysics = 'idEntity::Restore: the physics of ''%s'' differ from the save';
  SSaveSignalFunction = 'idEntity::Restore: Function ''%s'' not found';
  STooManySignals: AnsiString = 'Exceeded maximum number of signals per object';
  SRestorePhysicsNil = 'idEntity::RestorePhysics: no physics';

constructor TD3Entity.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller);
begin
  inherited Create(AEventCanceller);
  FWorld := AWorld;
  FEntityNumber := D3_ENTITYNUM_NONE;
  FEntityDefNumber := -1;
  FSpawnArgs := TIdDict.Create;
  FSpawnNode := TIdLinkList<TD3Entity>.Create;
  FSpawnNode.SetOwner(Self);
  FActiveNode := TIdLinkList<TD3Entity>.Create;
  FActiveNode.SetOwner(Self);
  FTargets := TList<TD3EntityPtr>.Create;
  if not Supports(AWorld, ID3EntityGame, FGame) then
    FGame := nil;
  FBindBody := -1;
  FBindJoint := D3_INVALID_JOINT;
  // most entities never go dormant (Spawn reads the key)
  FNeverDormant := True;
  FRenderOrigin.Zero;
  FRenderAxis := TIdMat3.Identity;
  FDefaultPhysics := TD3PhysicsStatic.Create(TIdVec3.Create(0, 0, 0), TIdVec3.Create(0, 0, 0), TIdVec3.Create(0, 0, 0),
    nil, nil, CreateMasterPositionFunc());
  FPhysics := FDefaultPhysics;
end;

destructor TD3Entity.Destroy;
begin
  if FThinkFlags <> 0 then
    BecomeInactive(FThinkFlags);
  FActiveNode.Remove;
  Signal(D3_SIG_REMOVED);
  // we have to set back the default physics object before unbinding because the entity specific physics object might
  // be an entity variable and as such could already be destroyed
  SetPhysics(nil);
  // remove any entities that are bound to me
  RemoveBinds;
  // unbind from master
  Unbind;
  QuitTeam;
  if FWorld.GetWorldEntity = Self then
    FWorld.SetWorldEntity(nil);
  FWorld.RemoveEntityFromHash(FName, Self);
  FWorld.UnregisterEntity(Self);
  FPhysics := nil;
  FDefaultPhysics := nil;
  FTargets.Free;
  // FreeSoundEmitter( false ): the sounds that are on play to the end
  if Assigned(FWorldSound) then
    FWorldSound.FreeEmitter(False);
  FWorldSound := nil;
  FSoundEmitter.Free;
  FGuis.Free;
  FSignals.Free;
  FActiveNode.Free;
  FSpawnNode.Free;
  FSpawnArgs.Free;
  inherited Destroy;
end;

class procedure TD3Entity.SpawnClass(const AInstance: TD3Class);
begin
  TD3Entity(AInstance).SpawnEntity;
end;

class procedure TD3Entity.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);

  function NumberOf(const AEntity: TD3Entity): Integer;
  begin
    if Assigned(AEntity) then
      Result := AEntity.FEntityNumber
    else
      Result := -1;
  end;

var
  LEntity: TD3Entity;
  LIndex: Integer;
  LPhysics: TObject;
begin
  LEntity := TD3Entity(AInstance);
  ASave.WriteDict(LEntity.FSpawnArgs);
  ASave.WriteInt(LEntity.FThinkFlags);
  ASave.WriteBool(LEntity.FCinematic);
  ASave.WriteBool(LEntity.FNeverDormant);
  ASave.WriteBool(LEntity.FHasAwakened);
  ASave.WriteBool(LEntity.FIsDormant);
  ASave.WriteInt(LEntity.FDormantStart);
  ASave.WriteInt(LEntity.FHealth);
  ASave.WriteBool(LEntity.FTakeDamage);
  ASave.WriteBool(LEntity.FNoTarget);
  ASave.WriteString(LEntity.FCustomSkin);
  ASave.WriteString(LEntity.FRenderModel);
  ASave.WriteBool(LEntity.FHidden);
  ASave.WriteInt(LEntity.FTargets.Count);
  for LIndex := 0 to LEntity.FTargets.Count - 1 do
    ASave.WriteInt(LEntity.FTargets[LIndex].Value);
  ASave.WriteInt(NumberOf(LEntity.FBindMaster));
  ASave.WriteInt(LEntity.FBindBody);
  ASave.WriteJoint(LEntity.FBindJoint);
  ASave.WriteBool(LEntity.FBindOrientated);
  ASave.WriteInt(NumberOf(LEntity.FTeamMaster));
  ASave.WriteInt(NumberOf(LEntity.FTeamChain));
  ASave.WriteBool(LEntity.FSolidForTeam);
  ASave.WriteBool(LEntity.FForcePhysicsUpdate);
  ASave.WriteVec3(LEntity.FRenderOrigin);
  ASave.WriteMat3(LEntity.FRenderAxis);
  for LIndex := 0 to D3_MAX_SHADER_PARMS - 1 do
    ASave.WriteFloat(LEntity.FShaderParms[LIndex]);
  // the default physics, and whether it is the current one (a subclass saves its own)
  ASave.WriteBool(LEntity.FPhysics = LEntity.FDefaultPhysics);
  LPhysics := nil;
  if Assigned(LEntity.FDefaultPhysics) then
    LPhysics := LEntity.FDefaultPhysics as TObject;
  ASave.WriteBool(LPhysics is TD3PhysicsStatic);
  if LPhysics is TD3PhysicsStatic then
    TD3PhysicsStatic(LPhysics).SaveTo(ASave);
  // the guis of WriteRenderEntity: the states the scripts wrote
  ASave.WriteBool(Assigned(LEntity.FGuis));
  if Assigned(LEntity.FGuis) then
    LEntity.FGuis.SaveTo(ASave);
  ASave.WriteBool(Assigned(LEntity.FSignals));
  if Assigned(LEntity.FSignals) then
    LEntity.FSignals.SaveTo(ASave);
end;

class procedure TD3Entity.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LEntity: TD3Entity;

  function EntityOf(const ANumber: Integer): TD3Entity;
  begin
    Result := nil;
    if (ANumber >= 0) and Assigned(LEntity.FGame) then
      Result := LEntity.FGame.GetEntityByNumber(ANumber);
  end;

  function PointerOf(const AValue: Integer): TD3EntityPtr;
  var
    LNumber: Integer;
    LTarget: TD3Entity;
  begin
    // spawnId shl GENTITYNUM_BITS or number: an entity that is gone (another spawn id) is no entity
    LNumber := AValue and (D3_MAX_GENTITIES - 1);
    LTarget := nil;
    if (AValue <> 0) and Assigned(LEntity.FGame) and
      (LEntity.FGame.GetSpawnId(LNumber) = (AValue shr D3_GENTITYNUM_BITS)) then
      LTarget := LEntity.FGame.GetEntityByNumber(LNumber);
    Result := TD3EntityPtr.Make(LEntity.FGame, LTarget);
  end;

var
  LIndex: Integer;
  LCount: Integer;
  LCurrentDefault: Boolean;
  LPhysics: TObject;
  LGameTime: Integer;
begin
  LEntity := TD3Entity(AInstance);
  LGameTime := 0;
  if Assigned(LEntity.FGame) then
    LGameTime := LEntity.FGame.GetTime;
  ARestore.ReadDict(LEntity.FSpawnArgs);
  LEntity.FThinkFlags := ARestore.ReadInt;
  LEntity.FCinematic := ARestore.ReadBool;
  LEntity.FNeverDormant := ARestore.ReadBool;
  LEntity.FHasAwakened := ARestore.ReadBool;
  LEntity.FIsDormant := ARestore.ReadBool;
  LEntity.FDormantStart := ARestore.ReadInt;
  LEntity.FHealth := ARestore.ReadInt;
  LEntity.FTakeDamage := ARestore.ReadBool;
  LEntity.FNoTarget := ARestore.ReadBool;
  LEntity.FCustomSkin := ARestore.ReadString;
  LEntity.FRenderModel := ARestore.ReadString;
  // idEntity::Restore reads fl as it is: Hide and Show of a subclass would give takedamage, the contents and the
  // chat time again and draw numbers of the game after its seed was restored (what they change is in the save)
  LEntity.FHidden := ARestore.ReadBool;
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > D3_MAX_GENTITIES) then
    ARestore.Error(AnsiString(Format(SSaveTargetCount, [LCount])));
  LEntity.FTargets.Clear;
  for LIndex := 1 to LCount do
    LEntity.FTargets.Add(PointerOf(ARestore.ReadInt));
  LEntity.FBindMaster := EntityOf(ARestore.ReadInt);
  LEntity.FBindBody := ARestore.ReadInt;
  LEntity.FBindJoint := ARestore.ReadJoint;
  LEntity.FBindOrientated := ARestore.ReadBool;
  LEntity.FTeamMaster := EntityOf(ARestore.ReadInt);
  LEntity.FTeamChain := EntityOf(ARestore.ReadInt);
  LEntity.FSolidForTeam := ARestore.ReadBool;
  LEntity.FForcePhysicsUpdate := ARestore.ReadBool;
  LEntity.FRenderOrigin := ARestore.ReadVec3;
  LEntity.FRenderAxis := ARestore.ReadMat3;
  for LIndex := 0 to D3_MAX_SHADER_PARMS - 1 do
    LEntity.FShaderParms[LIndex] := ARestore.ReadFloat;
  LCurrentDefault := ARestore.ReadBool;
  // an entity born after the map, spawned again for the restore, whose class makes its physics after the spawn (the
  // Launch of a debris): the SetPhysics of that class took the clip model of the default physics away
  if (not LCurrentDefault) and Assigned(LEntity.FDefaultPhysics) and (LEntity.FPhysics = LEntity.FDefaultPhysics) and
    LEntity.RespawnsForRestore then
    LEntity.FDefaultPhysics.SetClipModel(nil);
  LPhysics := nil;
  if Assigned(LEntity.FDefaultPhysics) then
    LPhysics := LEntity.FDefaultPhysics as TObject;
  if ARestore.ReadBool then
  begin
    if not (LPhysics is TD3PhysicsStatic) then
      ARestore.Error(AnsiString(Format(SSavePhysics, [string(LEntity.FName)])));
    TD3PhysicsStatic(LPhysics).RestoreFrom(ARestore);
  end;
  if LCurrentDefault and (LEntity.FPhysics <> LEntity.FDefaultPhysics) then
    ARestore.Error(AnsiString(Format(SSavePhysics, [string(LEntity.FName)])));
  if ARestore.ReadBool then
    TD3EntityGuiSet.RestoreFrom(LEntity.FGuis, ARestore, LGameTime);
  LEntity.RestoreSignals(ARestore);
end;

procedure TD3Entity.RestoreSignals(const ARestore: ID3RestoreGame);
var
  LThreads: ID3SignalThreads;
  LFunctionName: AnsiString;
begin
  FreeAndNil(FSignals);
  if not ARestore.ReadBool then
    Exit;
  FSignals := TD3EntitySignals.Create;
  FSignals.RestoreFrom(ARestore);
  if not Assigned(FGame) or not Supports(FGame.GetScriptThreads, ID3SignalThreads, LThreads) then
    Exit;
  for LFunctionName in FSignals.FunctionNames do
    if not LThreads.HasSignalFunction(LFunctionName) then
      ARestore.Error(AnsiString(Format(SSaveSignalFunction, [string(LFunctionName)])));
end;

function TD3Entity.UnsavedState: AnsiString;
begin
  Result := '';
end;

function TD3Entity.RespawnsForRestore: Boolean;
begin
  Result := False;
end;

procedure TD3Entity.RestoreThinkFlags(const AFlags: Integer);
begin
  FThinkFlags := AFlags;
end;

function TD3Entity.FindEntityGuis: ID3HudGuis;
var
  LSource: ID3EntityGuiSource;
begin
  Result := nil;
  if Assigned(FGame) and Supports(FGame, ID3EntityGuiSource, LSource) then
    Result := LSource.GetEntityGuis;
end;

// idEntity::FixupLocalizedStrings: the values that are ids of the language become their text (the names of the items,
// the parameters of the guis, the scripts they start). A game without guis has no language: the ids stay
procedure TD3Entity.FixupLocalizedStrings;
var
  LLanguage: ID3HudGuis;
  LKeyValue: TIdKeyValue;
  LIndex: Integer;
begin
  LLanguage := FindEntityGuis;
  if not Assigned(LLanguage) then
    Exit;
  for LIndex := 0 to FSpawnArgs.GetNumKeyVals - 1 do
    if FSpawnArgs.TryGetKeyVal(LIndex, LKeyValue) and
      (Copy(LKeyValue.Value, 1, Length(SStringTableId)) = SStringTableId) then
      FSpawnArgs.SetValue(LKeyValue.Key, LLanguage.GetLanguageString(LKeyValue.Value));
end;

procedure TD3Entity.SpawnGuis;
var
  LGuis: ID3HudGuis;
begin
  FreeAndNil(FGuis);
  LGuis := FindEntityGuis;
  if Assigned(LGuis) then
    FGuis := TD3EntityGuiSet.CreateFromSpawnArgs(LGuis, FSpawnArgs, FGame.GetTime);
end;

procedure TD3Entity.SpawnEntity;
var
  LClassname: AnsiString;
  LDef: ID3EntityDef;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LAngle: Single;
  LSoundLength: Integer;
begin
  FWorld.RegisterEntity(Self);

  FSpawnArgs.GetString('classname', '', LClassname);
  LDef := FWorld.FindEntityDef(LClassname);
  if Assigned(LDef) then
    FEntityDefNumber := LDef.GetIndex;

  FixupLocalizedStrings;

  // idGameEdit::ParseSpawnArgsToRenderEntity: the origin and the axis ("rotation", or the "angle" of the yaw)
  FSpawnArgs.GetVector('origin', '0 0 0', LOrigin);
  if not FSpawnArgs.GetMatrix('rotation', '1 0 0 0 1 0 0 0 1', LAxis) then
  begin
    LAngle := FSpawnArgs.GetFloat('angle');
    if LAngle <> 0 then
      LAxis := TIdRotationConversions.AnglesToMat(TIdAngles.Create(0, LAngle, 0))
    else
      LAxis := TIdMat3.Identity;
  end;

  // go dormant within 5 frames so that when the map starts most monsters are dormant
  if Assigned(FGame) then
    FDormantStart := FGame.GetTime - D3_DELAY_DORMANT_TIME + FGame.GetMsec * 5;

  ReadShaderParms;
  // the skin of ParseSpawnArgsToRenderEntity (the default skin of a model def is not ported)
  FCustomSkin := FSpawnArgs.GetString('skin');
  FRefSound := TD3RefSound.Parse(FSpawnArgs);
  // the original looks the shader up while it reads the keys
  if Length(FRefSound.Shader) > 0 then
    EventCacheSoundShader(FRefSound.Shader);
  // the guis of ParseSpawnArgsToRenderEntity and the second UpdateGuiParms of idEntity::Spawn
  SpawnGuis;

  FSolidForTeam := FSpawnArgs.GetBool('solidForTeam', '0');
  FNeverDormant := FSpawnArgs.GetBool('neverDormant', '0');

  FHidden := FSpawnArgs.GetBool('hide', '0');
  if FHidden and Assigned(FGame) and Assigned(FGame.GetEvents) then
    // make sure we're hidden, since a spawn function might not set it up right
    PostEventMS(FGame.GetEvents.Hide, 0);

  FCinematic := FSpawnArgs.GetBool('cinematic', '0');

  // every object will have a unique name
  SetName(FSpawnArgs.GetString('name', AnsiString(Format('%s_%s_%d', [string(GetClassname),
    string(FSpawnArgs.GetString('classname')), FEntityNumber]))));

  // if we have targets, wait until all entities are spawned to get them
  if Assigned(FGame) and Assigned(FGame.GetEvents) and
    ((FSpawnArgs.MatchPrefix('target') >= 0) or (FSpawnArgs.MatchPrefix('guiTarget') >= 0)) then
  begin
    if FGame.IsStartup then
      PostEventMS(FGame.GetEvents.FindTargets, 0)
    else
      // not during spawn, so it's ok to get the targets
      FindTargets;
  end;

  FHealth := FSpawnArgs.GetInt('health');

  InitDefaultPhysics(LOrigin, LAxis);

  SetOrigin(LOrigin);
  SetAxis(LAxis);

  if FSpawnArgs.GetString('model', '', LClassname) and (Length(LClassname) > 0) then
    SetModel(LClassname);

  if FSpawnArgs.GetString('bind', '', LClassname) and Assigned(FGame) and Assigned(FGame.GetEvents) then
    PostEventMS(FGame.GetEvents.SpawnBind, 0);

  // auto-start a sound on the entity
  if (Length(FRefSound.Shader) > 0) and (not FRefSound.WaitForTrigger) then
    StartSoundShader(FRefSound.Shader, D3_SND_CHANNEL_ANY, 0, LSoundLength);
end;

procedure TD3Entity.ReadShaderParms;
var
  LColor: TIdVec3;
  LIndex: Integer;
  LDefault: AnsiString;
begin
  // the shader parameters of idGameEdit::ParseSpawnArgsToRenderEntity
  FSpawnArgs.GetVector('_color', '1 1 1', LColor);
  FShaderParms[D3_SHADERPARM_RED] := LColor.X;
  FShaderParms[D3_SHADERPARM_GREEN] := LColor.Y;
  FShaderParms[D3_SHADERPARM_BLUE] := LColor.Z;
  for LIndex := D3_SHADERPARM_ALPHA to D3_MAX_SHADER_PARMS - 1 do
  begin
    // only the alpha is 1 by default
    if LIndex = D3_SHADERPARM_ALPHA then
      LDefault := '1'
    else
      LDefault := '0';
    FShaderParms[LIndex] := FSpawnArgs.GetFloat(AnsiString('shaderParm' + IntToStr(LIndex)), LDefault);
  end;
end;

procedure TD3Entity.SetShaderParm(const AIndex: Integer; const AValue: Single);
begin
  if (AIndex < 0) or (AIndex >= D3_MAX_SHADER_PARMS) then
  begin
    if Assigned(FGame) then
      FGame.Warning(AnsiString(Format(SShaderParmRange, [AIndex])));
    Exit;
  end;
  FShaderParms[AIndex] := AValue;
end;

function TD3Entity.GetShaderParm(const AIndex: Integer): Single;
begin
  Result := FShaderParms[AIndex];
end;

procedure TD3Entity.SetSkin(const ASkinName: AnsiString);
begin
  FCustomSkin := ASkinName;
end;

procedure TD3Entity.SetColor(const AColor: TIdVec4);
begin
  FShaderParms[D3_SHADERPARM_RED] := AColor.X;
  FShaderParms[D3_SHADERPARM_GREEN] := AColor.Y;
  FShaderParms[D3_SHADERPARM_BLUE] := AColor.Z;
  FShaderParms[D3_SHADERPARM_ALPHA] := AColor.W;
end;

// idEntity::Event_SetShaderParms writes the parameters, it is not a SetColor that a class overrides
procedure TD3Entity.EventSetShaderParms(const ARed, AGreen, ABlue, AAlpha: Single);
begin
  FShaderParms[D3_SHADERPARM_RED] := ARed;
  FShaderParms[D3_SHADERPARM_GREEN] := AGreen;
  FShaderParms[D3_SHADERPARM_BLUE] := ABlue;
  FShaderParms[D3_SHADERPARM_ALPHA] := AAlpha;
end;

procedure TD3Entity.SetColor(const ARed, AGreen, ABlue: Single);
begin
  FShaderParms[D3_SHADERPARM_RED] := ARed;
  FShaderParms[D3_SHADERPARM_GREEN] := AGreen;
  FShaderParms[D3_SHADERPARM_BLUE] := ABlue;
end;

function TD3Entity.GetColor: TIdVec4;
begin
  Result := TIdVec4.Create(FShaderParms[D3_SHADERPARM_RED], FShaderParms[D3_SHADERPARM_GREEN],
    FShaderParms[D3_SHADERPARM_BLUE], FShaderParms[D3_SHADERPARM_ALPHA]);
end;

procedure TD3Entity.MakeCinematic;
begin
  FCinematic := True;
end;

procedure TD3Entity.EventGetShaderParm(const AIndex: Integer);
var
  LThreads: ID3ScriptThreads;
begin
  if (AIndex < 0) or (AIndex >= D3_MAX_SHADER_PARMS) then
  begin
    FWorld.Error(AnsiString(Format(SShaderParmRange, [AIndex])));
    Exit;
  end;
  if not Assigned(FGame) then
    Exit;
  LThreads := FGame.GetScriptThreads;
  if Assigned(LThreads) then
    LThreads.ReturnFloat(FShaderParms[AIndex]);
end;

procedure TD3Entity.EventGetColor;
var
  LThreads: ID3ScriptThreads;
  LColor: TIdVec4;
begin
  if not Assigned(FGame) then
    Exit;
  LThreads := FGame.GetScriptThreads;
  if not Assigned(LThreads) then
    Exit;
  // through GetColor: a light answers with the colour of its light
  LColor := GetColor;
  LThreads.ReturnVector(TIdVec3.Create(LColor.X, LColor.Y, LColor.Z));
end;

class procedure TD3Entity.DeclareShaderEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.GetShaderParm,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).EventGetShaderParm(AArgs[0].IntValue);
    end);
  AType.AddEvent(AEvents.SetShaderParm,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).SetShaderParm(AArgs[0].IntValue, AArgs[1].FloatValue);
    end);
  AType.AddEvent(AEvents.SetShaderParms,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).EventSetShaderParms(AArgs[0].FloatValue, AArgs[1].FloatValue, AArgs[2].FloatValue,
        AArgs[3].FloatValue);
    end);
  AType.AddEvent(AEvents.SetColor,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).SetColor(AArgs[0].FloatValue, AArgs[1].FloatValue, AArgs[2].FloatValue);
    end);
  AType.AddEvent(AEvents.GetColor,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).EventGetColor;
    end);
  AType.AddEvent(AEvents.SetSkin,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).SetSkin(AArgs[0].StringValue);
    end);
  AType.AddEvent(AEvents.SetModel,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).SetModel(AArgs[0].StringValue);
    end);
end;

function TD3Entity.ReadSpawnBounds(out AMins, AMaxs: TIdVec3): Boolean;
var
  LSize: TIdVec3;
begin
  Result := False;
  if FSpawnArgs.GetVector('mins', '', AMins) and FSpawnArgs.GetVector('maxs', '', AMaxs) then
  begin
    if (AMins.X > AMaxs.X) or (AMins.Y > AMaxs.Y) or (AMins.Z > AMaxs.Z) then
      FWorld.Error(AnsiString(Format(SInvalidBounds, [string(AMins.ToString), string(AMaxs.ToString),
        string(FName)])));
    Result := True;
  end
  else if FSpawnArgs.GetVector('size', '', LSize) then
  begin
    if (LSize.X < 0) or (LSize.Y < 0) or (LSize.Z < 0) then
      FWorld.Error(AnsiString(Format(SInvalidSize, [string(LSize.ToString), string(FName)])));
    AMins.SetValues(LSize.X * -0.5, LSize.Y * -0.5, 0);
    AMaxs.SetValues(LSize.X * 0.5, LSize.Y * 0.5, LSize.Z);
    Result := True;
  end
  else
  begin
    AMins.Zero;
    AMaxs.Zero;
  end;
end;

function TD3Entity.CreateNamedClipModel(const AClip: TD3Clip; const AKey: AnsiString): TD3ClipModel;
var
  LName: string;
begin
  Result := nil;
  if not Assigned(AClip) then
    Exit;
  LName := string(FSpawnArgs.GetString(AKey));
  // idClipModel::CheckModel loads the model: the .cm file, else the render model converted
  if Assigned(AClip.CollisionModels) then
    AClip.CollisionModels.LoadModel(AnsiString(LName));
  if TD3ClipModel.CheckModel(AClip.Manager, LName) then
    Result := TD3ClipModel.Create(AClip.Manager, LName);
end;

function TD3Entity.CreateBoundsClipModel(const AClip: TD3Clip; const AMins, AMaxs: TIdVec3): TD3ClipModel;
var
  LNumSides: Integer;
  LTraceModel: TTraceModel;
  LBounds: TGeoBounds;
begin
  LBounds := TGeoBounds.Make(AMins, AMaxs);
  LTraceModel := TTraceModel.Create;
  try
    LNumSides := FSpawnArgs.GetInt('cylinder', '0');
    if LNumSides > 0 then
    begin
      if LNumSides < 3 then
        LNumSides := 3;
      LTraceModel.SetupCylinder(LBounds, LNumSides);
    end
    else
    begin
      LNumSides := FSpawnArgs.GetInt('cone', '0');
      if LNumSides > 0 then
      begin
        if LNumSides < 3 then
          LNumSides := 3;
        LTraceModel.SetupCone(LBounds, LNumSides);
      end
      else
        LTraceModel.SetupBox(LBounds);
    end;
    Result := TD3ClipModel.Create(AClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
end;

procedure TD3Entity.InitDefaultPhysics(const AOrigin: TIdVec3; const AAxis: TIdMat3);
var
  LMins: TIdVec3;
  LMaxs: TIdVec3;
  LHasBounds: Boolean;
  LClip: TD3Clip;
  LClipModel: TD3ClipModel;
begin
  LClip := nil;
  if Assigned(FGame) then
    LClip := FGame.GetClip;
  LMins.Zero;
  LMaxs.Zero;

  // check if a clipmodel key/value pair is set (even with noclipmodel, as the original)
  LClipModel := CreateNamedClipModel(LClip, 'clipmodel');

  if not FSpawnArgs.GetBool('noclipmodel', '0') then
  begin
    // check if mins/maxs or size key/value pairs are set
    if not Assigned(LClipModel) then
    begin
      LHasBounds := ReadSpawnBounds(LMins, LMaxs);
      if LHasBounds and Assigned(LClip) then
        LClipModel := CreateBoundsClipModel(LClip, LMins, LMaxs);
    end;

    // check if the visual model can be used as collision model
    if not Assigned(LClipModel) then
      LClipModel := CreateNamedClipModel(LClip, 'model');
  end;

  FDefaultPhysics := TD3PhysicsStatic.Create(AOrigin, LMins, LMaxs, LClip, Self, CreateMasterPositionFunc());
  FPhysics := FDefaultPhysics;
  FDefaultPhysics.SetOrigin(AOrigin);
  FDefaultPhysics.SetAxis(AAxis);
  if Assigned(LClipModel) then
    FPhysics.SetClipModel(LClipModel);
end;

function TD3Entity.TouchTriggers: Boolean;
var
  LClip: TD3Clip;
  LModels: TList<TD3ClipModel>;
  LModel: TD3ClipModel;
  LEntity: TD3Entity;
  LTrace: TCollisionTrace;
  LBounds: TGeoBounds;
  LIndex: Integer;
  LNumEntities: Integer;
begin
  Result := False;
  if not Assigned(FGame) then
    Exit;
  LClip := FGame.GetClip;
  if not Assigned(LClip) then
    Exit;

  LTrace := Default(TCollisionTrace);
  LTrace.EndPos := GetPhysics.GetOrigin;
  LTrace.EndAxis := GetPhysics.GetAxis;

  LBounds.Mins := GetPhysics.GetAbsBoundsMin;
  LBounds.Maxs := GetPhysics.GetAbsBoundsMax;

  LNumEntities := 0;
  LModels := TList<TD3ClipModel>.Create;
  try
    LClip.ClipModelsTouchingBounds(LBounds, CONTENTS_TRIGGER, LModels, D3_MAX_GENTITIES);
    for LIndex := 0 to LModels.Count - 1 do
    begin
      LModel := LModels[LIndex];

      // don't touch it if we're the owner
      if LModel.Owner = Self then
        Continue;

      LEntity := TD3Entity(LModel.Entity);

      if not (LEntity.RespondsTo(FGame.GetEvents.Touch) or LEntity.HasSignal(D3_SIG_TOUCH)) then
        Continue;

      if GetPhysics.ClipContents(LModel) = 0 then
        Continue;

      Inc(LNumEntities);

      LTrace.C.Contents := LModel.Contents;
      LTrace.C.EntityNum := LEntity.EntityNumber;
      LTrace.C.Id := LModel.Id;

      LEntity.Signal(D3_SIG_TOUCH);
      LEntity.FTouchTrace := LTrace;
      LEntity.ProcessEntityEvent(FGame.GetEvents.Touch, Self);

      if not Assigned(FGame.GetEntityByNumber(FEntityNumber)) then
      begin
        FGame.Printf('entity was removed while touching triggers' + #10);
        Result := True;
        Exit;
      end;
    end;
  finally
    LModels.Free;
  end;
  Result := LNumEntities <> 0;
end;

class function TD3EntityPtr.Make(const AGame: ID3EntityGame; const AEntity: TD3Entity): TD3EntityPtr;
begin
  if Assigned(AEntity) then
    Result.FValue := (AGame.GetSpawnId(AEntity.EntityNumber) shl D3_GENTITYNUM_BITS) or AEntity.EntityNumber
  else
    Result.FValue := 0;
end;

function TD3EntityPtr.GetEntity(const AGame: ID3EntityGame): TD3Entity;
var
  LNumber: Integer;
begin
  LNumber := FValue and (D3_MAX_GENTITIES - 1);
  if ((AGame.GetSpawnId(LNumber) shl D3_GENTITYNUM_BITS) or LNumber) = FValue then
    Result := AGame.GetEntityByNumber(LNumber)
  else
    Result := nil;
end;

class function TD3EntityPtr.FromValue(const AValue: Integer): TD3EntityPtr;
begin
  Result.FValue := AValue;
end;

procedure TD3Entity.Think;
begin
  RunPhysics;
end;

function TD3Entity.GetPVSAreas(var AAreas: TArray<Integer>): Integer;
const
  // the length of the local array of idEntity::UpdatePVSAreas
  LOCAL_PVS_AREAS = 32;
  EXPAND_CENTER = 64;
var
  LDormancy: ID3GameDormancy;
  LPhysics: ID3Physics;
  LMins, LMaxs, LCenter: TIdVec3;
begin
  Result := 0;
  SetLength(AAreas, LOCAL_PVS_AREAS);
  if not Assigned(FGame) or not Supports(FGame, ID3GameDormancy, LDormancy) then
    Exit;
  LPhysics := GetPhysics;
  LMins := LPhysics.GetAbsBoundsMin;
  LMaxs := LPhysics.GetAbsBoundsMax;
  Result := LDormancy.GetPVSAreas(LMins, LMaxs, AAreas, LOCAL_PVS_AREAS);
  // FIXME of the original: some particle systems may have huge bounds and end up in many PVS areas
  if Result > D3_MAX_PVS_AREAS then
  begin
    LCenter := (LMins + LMaxs) * 0.5;
    LMins.SetValues(LCenter.X - EXPAND_CENTER, LCenter.Y - EXPAND_CENTER, LCenter.Z - EXPAND_CENTER);
    LMaxs.SetValues(LCenter.X + EXPAND_CENTER, LCenter.Y + EXPAND_CENTER, LCenter.Z + EXPAND_CENTER);
    Result := LDormancy.GetPVSAreas(LMins, LMaxs, AAreas, LOCAL_PVS_AREAS);
  end;
  if Result > D3_MAX_PVS_AREAS then
    Result := D3_MAX_PVS_AREAS;
end;

function TD3Entity.DoDormantTests: Boolean;
var
  LDormancy: ID3GameDormancy;
  LAreas: TArray<Integer>;
  LCount: Integer;
begin
  Result := False;
  if FNeverDormant then
    Exit;
  // a game that has no PVS (or has it off) never makes an entity dormant
  if not Assigned(FGame) or not Supports(FGame, ID3GameDormancy, LDormancy) or not LDormancy.IsDormancyEnabled then
    Exit;
  LCount := GetPVSAreas(LAreas);
  // if the monster area is not topologically connected to a player
  if not LDormancy.InPlayerConnectedArea(LAreas, LCount) then
  begin
    if FDormantStart = 0 then
      FDormantStart := FGame.GetTime;
    // just got closed off, don't go dormant yet
    Exit(FGame.GetTime - FDormantStart >= D3_DELAY_DORMANT_TIME);
  end;
  // the monster area is topologically connected to a player, but if the monster hasn't been woken up before, do
  // the more precise PVS check
  if not FHasAwakened and not LDormancy.InPlayerPVS(LAreas, LCount) then
    // stay dormant
    Exit(True);
  // wake up
  FDormantStart := 0;
  // only go dormant when area closed off now, not just out of PVS
  FHasAwakened := True;
end;

function TD3Entity.CheckDormant: Boolean;
begin
  Result := DoDormantTests;
  if Result and not FIsDormant then
  begin
    FIsDormant := True;
    DormantBegin;
  end
  else if not Result and FIsDormant then
  begin
    FIsDormant := False;
    DormantEnd;
  end;
end;

procedure TD3Entity.DormantBegin;
begin
end;

procedure TD3Entity.DormantEnd;
begin
end;

function TD3Entity.GoesForCinematic: Boolean;
begin
  Result := FSpawnArgs.GetBool('cinematic_remove');
end;

procedure TD3Entity.SetNeverDormant(const AEnable: Boolean);
begin
  FNeverDormant := AEnable;
  FDormantStart := 0;
end;

procedure TD3Entity.SetModel(const AModelName: AnsiString);
begin
  FRenderModel := AModelName;
end;

function TD3Entity.Collide(const ACollision: TCollisionTrace; const AVelocity: TIdVec3): Boolean;
begin
  Result := False;
end;

function TD3Entity.GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
var
  LImpact: ID3ImpactPhysics;
begin
  if Supports(FPhysics, ID3ImpactPhysics, LImpact) then
    Result := LImpact.GetImpactInfo(AId, APoint)
  else
    Result := Default(TD3ImpactInfo);
end;

procedure TD3Entity.ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
var
  LImpact: ID3ImpactPhysics;
begin
  if Supports(FPhysics, ID3ImpactPhysics, LImpact) then
    LImpact.ApplyImpulse(AId, APoint, AImpulse);
end;

procedure TD3Entity.AddForce(const AId: Integer; const APoint, AForce: TIdVec3);
var
  LForced: ID3ForcePhysics;
begin
  if Supports(FPhysics, ID3ForcePhysics, LForced) then
    LForced.AddForce(AId, APoint, AForce);
end;

procedure TD3Entity.ActivatePhysics;
begin
  FPhysics.Activate;
end;

procedure TD3Entity.AddContactEntity(const AEntity: TD3Entity);
var
  LImpact: ID3ImpactPhysics;
begin
  if Supports(FPhysics, ID3ImpactPhysics, LImpact) then
    LImpact.AddContactEntity(AEntity);
end;

procedure TD3Entity.RemoveContactEntity(const AEntity: TD3Entity);
var
  LImpact: ID3ImpactPhysics;
begin
  if Supports(FPhysics, ID3ImpactPhysics, LImpact) then
    LImpact.RemoveContactEntity(AEntity);
end;

function TD3Entity.GetPhysics: ID3Physics;
begin
  Result := FPhysics;
end;

procedure TD3Entity.SetPhysics(const APhysics: ID3Physics);
begin
  // set new physics object or set the default physics if nil
  if Assigned(APhysics) then
  begin
    FDefaultPhysics.SetClipModel(nil);
    FPhysics := APhysics;
    FPhysics.Activate;
  end
  else
    FPhysics := FDefaultPhysics;
  if Assigned(FGame) then
    FPhysics.UpdateTime(FGame.GetTime);
  FPhysics.SetMaster(Assigned(FBindMaster), FBindOrientated);
end;

procedure TD3Entity.RestorePhysics(const APhysics: ID3Physics);
begin
  if not Assigned(APhysics) then
    raise EArgumentNilException.Create(SRestorePhysicsNil);
  FPhysics := APhysics;
end;

procedure TD3Entity.SetOrigin(const AOrigin: TIdVec3);
begin
  FPhysics.SetOrigin(AOrigin);
  UpdateModelTransform;
end;

procedure TD3Entity.SetAxis(const AAxis: TIdMat3);
begin
  FPhysics.SetAxis(AAxis);
  UpdateModelTransform;
end;

procedure TD3Entity.SetAngles(const AAngles: TIdAngles);
begin
  SetAxis(TIdRotationConversions.AnglesToMat(AAngles));
end;

procedure TD3Entity.Teleport(const AOrigin: TIdVec3; const AAngles: TIdAngles; const ADestination: TD3Entity);
begin
  FPhysics.SetOrigin(AOrigin);
  FPhysics.SetAxis(TIdRotationConversions.AnglesToMat(AAngles));
  UpdateModelTransform;
end;

function TD3Entity.GetDeltaViewAngles: TIdAngles;
begin
  Result.Zero;
end;

procedure TD3Entity.SetDeltaViewAngles(const AAngles: TIdAngles);
begin
  // only the actors keep the turn of a rotating pusher
end;

function TD3Entity.IsAtRest: Boolean;
begin
  Result := GetPhysics.IsAtRest;
end;

procedure TD3Entity.UpdateModelTransform;
var
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  if GetPhysicsToVisualTransform(LOrigin, LAxis) then
  begin
    FRenderAxis := LAxis * GetPhysics.GetAxis;
    FRenderOrigin := GetPhysics.GetOrigin + LOrigin * FRenderAxis;
  end
  else
  begin
    FRenderAxis := GetPhysics.GetAxis;
    FRenderOrigin := GetPhysics.GetOrigin;
  end;
end;

function TD3Entity.UpdateAnimationControllers: Boolean;
begin
  Result := False;
end;

function TD3Entity.GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
begin
  AOrigin.Zero;
  AAxis := TIdMat3.Identity;
  Result := False;
end;

procedure TD3Entity.UpdateFromPhysics(const AMoveBack: Boolean);
begin
  // UpdateVisuals: the model and the sound follow the physics
  UpdateModelTransform;
  UpdateSound;
end;

function TD3Entity.CreatePhysicsHost: TD3PhysicsHost;
var
  LSelf: TD3Entity;
  LHost: TD3PhysicsHost;
begin
  LSelf := Self;
  LHost.GetTime :=
    function: Integer
    begin
      Result := LSelf.Game.GetTime;
    end;
  LHost.BecomeActive :=
    procedure(AFlags: Integer)
    begin
      LSelf.BecomeActive(AFlags);
    end;
  LHost.BecomeInactive :=
    procedure(AFlags: Integer)
    begin
      LSelf.BecomeInactive(AFlags);
    end;
  LHost.GetMasterPosition := CreateMasterPositionFunc();
  LHost.ClipPush := CreateClipPushFunc();
  LHost.ClipTranslationalPush := CreateClipTranslationalPushFunc();
  Result := LHost;
end;

function TD3Entity.CreateClipTranslationalPushFunc: TD3ClipTranslationalPushFunc;
var
  LSelf: TD3Entity;
  LPush: ID3GamePush;
begin
  Result := nil;
  if not (Assigned(FGame) and Supports(FGame, ID3GamePush, LPush)) then
    Exit;
  LSelf := Self;
  Result :=
    function(var AResults: TCollisionTrace; const AFlags: Integer; const ANewOrigin, ATranslation: TIdVec3): Single
    var
      LGamePush: ID3GamePush;
    begin
      if Supports(LSelf.Game, ID3GamePush, LGamePush) then
        Result := LGamePush.ClipTranslationalPush(LSelf, AResults, AFlags, ANewOrigin, ATranslation)
      else
        Result := 0.0;
    end;
end;

function TD3Entity.CreateClipPushFunc: TD3ClipPushFunc;
var
  LSelf: TD3Entity;
  LPush: ID3GamePush;
begin
  // a game without gameLocal.push (the rigs of the tests): nothing is pushed
  Result := nil;
  if not (Assigned(FGame) and Supports(FGame, ID3GamePush, LPush)) then
    Exit;
  LSelf := Self;
  Result :=
    function(var AResults: TCollisionTrace; const AFlags: Integer; const AOldOrigin: TIdVec3;
      const AOldAxis: TIdMat3; var ANewOrigin: TIdVec3; var ANewAxis: TIdMat3): Single
    var
      LGamePush: ID3GamePush;
    begin
      // asked again at the call: the closure does not keep the game
      if Supports(LSelf.Game, ID3GamePush, LGamePush) then
        Result := LGamePush.ClipPush(LSelf, AResults, AFlags, AOldOrigin, AOldAxis, ANewOrigin, ANewAxis)
      else
      begin
        AResults := Default(TCollisionTrace);
        AResults.Fraction := 1.0;
        Result := 0.0;
      end;
    end;
end;

function TD3Entity.CreateMasterPositionFunc: TD3MasterPositionFunc;
var
  LSelf: TD3Entity;
begin
  LSelf := Self;
  Result :=
    function(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean
    begin
      Result := LSelf.GetMasterPosition(AOrigin, AAxis);
    end;
end;

function TD3Entity.RunPhysics: Boolean;
var
  LStartTime: Integer;
  LEndTime: Integer;
  LReachedTime: Integer;
  LPart: TD3Entity;
  LMoved: Boolean;
  LGamePush: ID3GamePush;
  LPush: TD3Push;
  LState: ID3PhysicsState;
  LBlocking: ID3PushBlocking;
  LBlockedPart: TD3Entity;
  LBlockingEntity: TD3Entity;
  LIndex: Integer;
  LArgs: TDoomScriptEventArgs;
begin
  // don't run physics if not enabled; however do update any animation controllers
  if not Assigned(FGame) then
    Exit(False);
  if (FThinkFlags and D3_TH_PHYSICS) = 0 then
  begin
    if UpdateAnimationControllers then
      BecomeActive(D3_TH_ANIMATE);
    Exit(False);
  end;

  // if this entity is a team slave don't do anything because the team master will handle everything
  if Assigned(FTeamMaster) and (FTeamMaster <> Self) then
    Exit(False);

  LStartTime := FGame.GetPreviousTime;
  LEndTime := FGame.GetTime;

  LPush := nil;
  if Supports(FGame, ID3GamePush, LGamePush) then
    LPush := LGamePush.GetPush;
  if Assigned(LPush) then
    LPush.InitSavingPushedEntityPositions;
  LBlockedPart := nil;
  LBlockingEntity := nil;

  // save the physics state of the whole team and disable the team for collision detection (a physics without
  // ID3PhysicsState does not save its state)
  LPart := Self;
  while Assigned(LPart) do
  begin
    if not LPart.FSolidForTeam then
      LPart.FPhysics.DisableClip;
    if Supports(LPart.FPhysics, ID3PhysicsState, LState) then
      LState.SaveState;
    LPart := LPart.FTeamChain;
  end;

  // move the whole team
  LPart := Self;
  while Assigned(LPart) do
  begin
    // run physics
    LMoved := LPart.FPhysics.Evaluate(LEndTime - LStartTime, LEndTime);
    // check if the object is blocked
    if Supports(LPart.FPhysics, ID3PushBlocking, LBlocking) and (LBlocking.GetBlockingEntityNumber >= 0) then
    begin
      LBlockingEntity := FGame.GetEntityByNumber(LBlocking.GetBlockingEntityNumber);
      if Assigned(LBlockingEntity) then
      begin
        LBlockedPart := LPart;
        Break;
      end;
    end;
    // if moved or forced to update the visual position and orientation from the physics
    if LMoved or LPart.FForcePhysicsUpdate then
      LPart.UpdateFromPhysics(False);
    // update any animation controllers here so an entity bound to a joint of this entity gets the right position
    if LPart.UpdateAnimationControllers then
      LPart.BecomeActive(D3_TH_ANIMATE);
    LPart := LPart.FTeamChain;
  end;

  // enable the whole team for collision detection
  LPart := Self;
  while Assigned(LPart) do
  begin
    if not LPart.FSolidForTeam then
      LPart.FPhysics.EnableClip;
    LPart := LPart.FTeamChain;
  end;

  // if one of the team entities is a pusher and blocked
  if Assigned(LBlockedPart) then
  begin
    // move the parts back to the previous position
    LPart := Self;
    while Assigned(LPart) and (LPart <> LBlockedPart) do
    begin
      if Supports(LPart.FPhysics, ID3PhysicsState, LState) then
        LState.RestoreState;
      LPart.UpdateFromPhysics(True);
      LPart := LPart.FTeamChain;
    end;
    // update the physics time without moving
    LPart := Self;
    while Assigned(LPart) do
    begin
      LPart.FPhysics.UpdateTime(LEndTime);
      LPart := LPart.FTeamChain;
    end;
    // restore the positions of any pushed entities
    if Assigned(LPush) then
      LPush.RestorePushedEntityPositions;
    // if the master pusher has a "blocked" function, call it
    Signal(D3_SIG_BLOCKED);
    LArgs := Default(TDoomScriptEventArgs);
    LArgs[0] := EntityArg(LBlockedPart);
    LArgs[1] := EntityArg(LBlockingEntity);
    ProcessEvent(FGame.GetEvents.TeamBlocked, LArgs);
    // call the blocked function on the blocked part
    LArgs := Default(TDoomScriptEventArgs);
    LArgs[0] := EntityArg(LBlockingEntity);
    LBlockedPart.ProcessEvent(FGame.GetEvents.PartBlocked, LArgs);
    Exit(False);
  end;

  // set pushed
  if Assigned(LPush) then
    for LIndex := 0 to LPush.GetNumPushedEntities - 1 do
      LGamePush.GetBody(LPush.GetPushedEntity(LIndex)).SetPushed(LEndTime - LStartTime);

  // post reached event if the current time is at or past the end point of the motion
  LPart := Self;
  while Assigned(LPart) do
  begin
    LReachedTime := LPart.FPhysics.GetLinearEndTime;
    if (LStartTime < LReachedTime) and (LEndTime >= LReachedTime) then
      LPart.ProcessEvent(FGame.GetEvents.ReachedPos);
    LReachedTime := LPart.FPhysics.GetAngularEndTime;
    if (LStartTime < LReachedTime) and (LEndTime >= LReachedTime) then
      LPart.ProcessEvent(FGame.GetEvents.ReachedAng);
    LPart := LPart.FTeamChain;
  end;
  Result := True;
end;

procedure TD3Entity.PreBind;
begin
end;

procedure TD3Entity.PostBind;
begin
end;

procedure TD3Entity.PreUnbind;
begin
end;

procedure TD3Entity.PostUnbind;
begin
end;

function TD3Entity.IsBound: Boolean;
begin
  Result := Assigned(FBindMaster);
end;

function TD3Entity.IsBoundTo(const AMaster: TD3Entity): Boolean;
var
  LEntity: TD3Entity;
begin
  Result := False;
  if not Assigned(FBindMaster) then
    Exit;
  LEntity := FBindMaster;
  while Assigned(LEntity) do
  begin
    if LEntity = AMaster then
      Exit(True);
    LEntity := LEntity.FBindMaster;
  end;
end;

function TD3Entity.GetBindMaster: TD3Entity;
begin
  Result := FBindMaster;
end;

function TD3Entity.GetTeamMaster: TD3Entity;
begin
  Result := FTeamMaster;
end;

function TD3Entity.GetNextTeamEntity: TD3Entity;
begin
  Result := FTeamChain;
end;

function TD3Entity.GetMasterPosition(out AMasterOrigin: TIdVec3; out AMasterAxis: TIdMat3): Boolean;
begin
  if Assigned(FBindMaster) then
  begin
    // bound to a joint of an animated model, to a body or to the visual position of the master
    if FBindJoint <> D3_INVALID_JOINT then
      Exit(GetBoundJointPosition(AMasterOrigin, AMasterAxis))
    else if (FBindBody >= 0) and Assigned(FBindMaster.FPhysics) then
    begin
      AMasterOrigin := FBindMaster.GetPhysics.GetOrigin;
      AMasterAxis := FBindMaster.GetPhysics.GetAxis;
    end
    else
    begin
      AMasterOrigin := FBindMaster.FRenderOrigin;
      AMasterAxis := FBindMaster.FRenderAxis;
    end;
    Result := True;
  end
  else
  begin
    AMasterOrigin.Zero;
    AMasterAxis := TIdMat3.Identity;
    Result := False;
  end;
end;

function TD3Entity.GetBoundJointPosition(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
var
  LTime: Integer;
begin
  AOrigin.Zero;
  AAxis := TIdMat3.Identity;
  if not FBindMaster.HasSkeleton then
    Exit(False);
  LTime := 0;
  if Assigned(FGame) then
    LTime := FGame.GetTime;
  if FBindMaster.GetJointTransform(FBindJoint, LTime, AOrigin, AAxis) then
  begin
    AAxis := AAxis * FBindMaster.FRenderAxis;
    AOrigin := FBindMaster.FRenderOrigin + AOrigin * FBindMaster.FRenderAxis;
  end
  else
  begin
    // the model of the master changed after the bind: the original leaves the outputs as they were
    AOrigin := FBindMaster.FRenderOrigin;
    AAxis := FBindMaster.FRenderAxis;
  end;
  Result := True;
end;

function TD3Entity.GetJointHandle(const AName: AnsiString): Integer;
begin
  Result := D3_INVALID_JOINT;
end;

function TD3Entity.GetJointTransform(const AJoint, ATime: Integer; var AOrigin: TIdVec3; var AAxis: TIdMat3): Boolean;
begin
  Result := False;
end;

function TD3Entity.BeginBindPose(const AAnimName: AnsiString): Boolean;
begin
  Result := False;
end;

procedure TD3Entity.EndBindPose;
begin
end;

function TD3Entity.GetLocalVector(const AVector: TIdVec3): TIdVec3;
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  if not Assigned(FBindMaster) then
    Exit(AVector);
  GetMasterPosition(LMasterOrigin, LMasterAxis);
  LMasterAxis.ProjectVector(AVector, Result);
end;

function TD3Entity.GetLocalCoordinates(const AVector: TIdVec3): TIdVec3;
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  if not Assigned(FBindMaster) then
    Exit(AVector);
  GetMasterPosition(LMasterOrigin, LMasterAxis);
  LMasterAxis.ProjectVector(AVector - LMasterOrigin, Result);
end;

function TD3Entity.GetWorldVector(const AVector: TIdVec3): TIdVec3;
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  if not Assigned(FBindMaster) then
    Exit(AVector);
  GetMasterPosition(LMasterOrigin, LMasterAxis);
  LMasterAxis.UnprojectVector(AVector, Result);
end;

function TD3Entity.GetWorldCoordinates(const AVector: TIdVec3): TIdVec3;
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  if not Assigned(FBindMaster) then
    Exit(AVector);
  GetMasterPosition(LMasterOrigin, LMasterAxis);
  LMasterAxis.UnprojectVector(AVector, Result);
  Result := Result + LMasterOrigin;
end;

function TD3Entity.InitBind(const AMaster: TD3Entity): Boolean;
begin
  if AMaster = Self then
  begin
    FWorld.Error('Tried to bind an object to itself.');
    Exit(False);
  end;
  if Self = FWorld.GetWorldEntity then
  begin
    FWorld.Error('Tried to bind world to another entity');
    Exit(False);
  end;

  // unbind myself from my master
  Unbind;

  // this can happen in scripts, so safely exit out
  Result := Assigned(AMaster) and (AMaster <> FWorld.GetWorldEntity);
end;

procedure TD3Entity.FinishBind;
begin
  // set the master on the physics object
  FPhysics.SetMaster(Assigned(FBindMaster), FBindOrientated);

  // we are now separated from our previous team and are either an individual, or have a team of our own: now we can
  // join the new bindMaster's team (the bindMaster must be set before, or we are placed in the wrong position)
  JoinTeam(FBindMaster);

  // if our bindMaster is enabled during a cinematic, we must be, too
  FCinematic := FBindMaster.FCinematic;

  // make sure the team master is active so that physics get run
  FTeamMaster.BecomeActive(D3_TH_PHYSICS);
end;

procedure TD3Entity.Bind(const AMaster: TD3Entity; const AOrientated: Boolean);
begin
  if not InitBind(AMaster) then
    Exit;
  PreBind;
  FBindJoint := D3_INVALID_JOINT;
  FBindBody := -1;
  FBindMaster := AMaster;
  FBindOrientated := AOrientated;
  FinishBind;
  PostBind;
end;

procedure TD3Entity.BindToJoint(const AMaster: TD3Entity; const AJointName: AnsiString; const AOrientated: Boolean);
var
  LJoint: Integer;
begin
  if not InitBind(AMaster) then
    Exit;
  if not AMaster.HasSkeleton then
  begin
    if Assigned(FGame) then
      FGame.Warning(AnsiString(Format(SNoSkeletalModels, [string(AMaster.GetName)])));
    Exit;
  end;
  LJoint := AMaster.GetJointHandle(AJointName);
  if (LJoint = D3_INVALID_JOINT) and Assigned(FGame) then
    FGame.Warning(AnsiString(Format(SJointNotFound, [string(AJointName), string(AMaster.GetName)])));
  BindMasterJoint(AMaster, LJoint, AOrientated);
end;

procedure TD3Entity.BindToJoint(const AMaster: TD3Entity; const AJoint: Integer; const AOrientated: Boolean);
begin
  if InitBind(AMaster) then
    BindMasterJoint(AMaster, AJoint, AOrientated);
end;

procedure TD3Entity.BindMasterJoint(const AMaster: TD3Entity; const AJoint: Integer; const AOrientated: Boolean);
begin
  PreBind;
  FBindJoint := AJoint;
  FBindBody := -1;
  FBindMaster := AMaster;
  FBindOrientated := AOrientated;
  FinishBind;
  PostBind;
end;

procedure TD3Entity.BindToBody(const AMaster: TD3Entity; const ABodyId: Integer; const AOrientated: Boolean);
begin
  if not InitBind(AMaster) then
    Exit;
  if ABodyId < 0 then
    if Assigned(FGame) then
      FGame.Warning(AnsiString(Format('idEntity::BindToBody: body ''%d'' not found.', [ABodyId])));
  PreBind;
  FBindJoint := D3_INVALID_JOINT;
  FBindBody := ABodyId;
  FBindMaster := AMaster;
  FBindOrientated := AOrientated;
  FinishBind;
  PostBind;
end;

procedure TD3Entity.Unbind;
var
  LPrevious: TD3Entity;
  LNext: TD3Entity;
  LLast: TD3Entity;
  LEntity: TD3Entity;
begin
  if not Assigned(FBindMaster) then
    Exit;

  if not Assigned(FTeamMaster) then
  begin
    // teammaster already has been freed
    FBindMaster := nil;
    Exit;
  end;

  PreUnbind;

  if Assigned(FPhysics) then
    FPhysics.SetMaster(False, FBindOrientated);

  // we're still part of a team, so that means I have to extricate myself and any entities that are bound to me from
  // the old team: find the node previous to me in the team
  LPrevious := FTeamMaster;
  LEntity := FTeamMaster.FTeamChain;
  while Assigned(LEntity) and (LEntity <> Self) do
  begin
    LPrevious := LEntity;
    LEntity := LEntity.FTeamChain;
  end;

  // find the last node in my team that is bound to me, and the first node not bound to me, if one exists
  LLast := Self;
  LNext := FTeamChain;
  while Assigned(LNext) do
  begin
    if not LNext.IsBoundTo(Self) then
      Break;
    // tell them I'm now the teamMaster
    LNext.FTeamMaster := Self;
    LLast := LNext;
    LNext := LNext.FTeamChain;
  end;

  // disconnect the last member of our team from the old team
  LLast.FTeamChain := nil;

  // connect up the previous member of the old team to the node that follow the last node bound to me (if one exists)
  if FTeamMaster <> Self then
  begin
    LPrevious.FTeamChain := LNext;
    if (not Assigned(LNext)) and (FTeamMaster = LPrevious) then
      LPrevious.FTeamMaster := nil;
  end
  else if Assigned(LNext) then
  begin
    // if we were the teamMaster, then the nodes that were not bound to me are now a disconnected chain: make them
    // into their own team
    LEntity := LNext;
    while Assigned(LEntity.FTeamChain) do
    begin
      LEntity.FTeamMaster := LNext;
      LEntity := LEntity.FTeamChain;
    end;
    LNext.FTeamMaster := LNext;
  end;

  // if we don't have anyone on our team, then clear the team variables
  if Assigned(FTeamChain) then
    // make myself my own team
    FTeamMaster := Self
  else
    // no longer a team
    FTeamMaster := nil;

  FBindJoint := D3_INVALID_JOINT;
  FBindBody := -1;
  FBindMaster := nil;

  PostUnbind;
end;

procedure TD3Entity.RemoveBinds;
var
  LEntity: TD3Entity;
  LNext: TD3Entity;
begin
  LEntity := FTeamChain;
  while Assigned(LEntity) do
  begin
    LNext := LEntity.FTeamChain;
    if LEntity.FBindMaster = Self then
    begin
      LEntity.Unbind;
      if Assigned(FGame) and Assigned(FGame.GetEvents) then
        LEntity.PostEventMS(FGame.GetEvents.Remove, 0);
      LNext := FTeamChain;
    end;
    LEntity := LNext;
  end;
end;

procedure TD3Entity.JoinTeam(const ATeamMember: TD3Entity);
var
  LEntity: TD3Entity;
  LMaster: TD3Entity;
  LPrevious: TD3Entity;
  LNext: TD3Entity;
begin
  // if we're already on a team, quit it so we can join this one
  if Assigned(FTeamMaster) and (FTeamMaster <> Self) then
    QuitTeam;

  if ATeamMember = Self then
  begin
    FTeamMaster := Self;
    Exit;
  end;

  // check if our new team mate is already on a team
  LMaster := ATeamMember.FTeamMaster;
  if not Assigned(LMaster) then
  begin
    // he's not on a team, so he's the new teamMaster
    LMaster := ATeamMember;
    ATeamMember.FTeamMaster := ATeamMember;
    ATeamMember.FTeamChain := Self;

    // make anyone who's bound to me part of the new team
    LEntity := FTeamChain;
    while Assigned(LEntity) do
    begin
      LEntity.FTeamMaster := LMaster;
      LEntity := LEntity.FTeamChain;
    end;
  end
  else
  begin
    // skip past the chain members bound to the entity we're teaming up with
    LPrevious := ATeamMember;
    LNext := ATeamMember.FTeamChain;
    if Assigned(FBindMaster) then
    begin
      // if we have a bindMaster, join after any entities bound to the entity we're joining
      while Assigned(LNext) and LNext.IsBoundTo(ATeamMember) do
      begin
        LPrevious := LNext;
        LNext := LNext.FTeamChain;
      end;
    end
    else
    begin
      // if we're not bound to someone, then put us at the end of the team
      while Assigned(LNext) do
      begin
        LPrevious := LNext;
        LNext := LNext.FTeamChain;
      end;
    end;

    // make anyone who's bound to me part of the new team and also find the last member of my team
    LEntity := Self;
    while Assigned(LEntity.FTeamChain) do
    begin
      LEntity.FTeamChain.FTeamMaster := LMaster;
      LEntity := LEntity.FTeamChain;
    end;

    LPrevious.FTeamChain := Self;
    LEntity.FTeamChain := LNext;
  end;

  FTeamMaster := LMaster;

  // reorder the active entity list
  FWorld.SetSortTeamMasters(True);
end;

procedure TD3Entity.QuitTeam;
var
  LEntity: TD3Entity;
begin
  if not Assigned(FTeamMaster) then
    Exit;

  // check if I'm the teamMaster
  if FTeamMaster = Self then
  begin
    // do we have more than one teammate?
    if not Assigned(FTeamChain.FTeamChain) then
      // no, break up the team
      FTeamChain.FTeamMaster := nil
    else
    begin
      // yes, so make the first teammate the teamMaster
      LEntity := FTeamChain;
      while Assigned(LEntity) do
      begin
        LEntity.FTeamMaster := FTeamChain;
        LEntity := LEntity.FTeamChain;
      end;
    end;
  end
  else
  begin
    // find the previous member of the teamChain
    LEntity := FTeamMaster;
    while LEntity.FTeamChain <> Self do
      LEntity := LEntity.FTeamChain;

    // remove this from the teamChain
    LEntity.FTeamChain := FTeamChain;

    // if no one is left on the team, break it up
    if not Assigned(FTeamMaster.FTeamChain) then
      FTeamMaster.FTeamMaster := nil;
  end;

  FTeamMaster := nil;
  FTeamChain := nil;
end;

procedure TD3Entity.EventSpawnBind;
var
  LBind: AnsiString;
  LJoint: AnsiString;
  LParent: TD3Entity;
  LOrientated: Boolean;
  LBodyId: Integer;
begin
  if not FSpawnArgs.GetString('bind', '', LBind) then
    Exit;
  if TIdStrings.Icmp(LBind, 'worldspawn') = 0 then
    LParent := FWorld.GetWorldEntity
  else
    LParent := FGame.FindEntity(LBind);
  LOrientated := FSpawnArgs.GetBool('bindOrientated', '1');
  if not Assigned(LParent) then
    Exit;
  // bind to a joint of the skeletal model of the parent
  if FSpawnArgs.GetString('bindToJoint', '', LJoint) and (Length(LJoint) > 0) then
  begin
    if not LParent.HasSkeleton then
      FWorld.Error(AnsiString(Format('Cannot bind to joint ''%s'' on ''%s''.  Entity does not support skeletal models.',
        [string(LJoint), string(FName)])));
    SpawnBindToJoint(LParent, LJoint, LOrientated);
  end
  // bind to a body of the physics object of the parent
  else if FSpawnArgs.GetInt('bindToBody', '0', LBodyId) then
    BindToBody(LParent, LBodyId, LOrientated)
  // bind to the parent
  else
    Bind(LParent, LOrientated);
end;

procedure TD3Entity.SpawnBindToJoint(const AParent: TD3Entity; const AJointName: AnsiString;
  const AOrientated: Boolean);
var
  LAnim: AnsiString;
begin
  // a joint that is not there is an error in the original; here it is the warning of BindToJoint, because the model
  // of the parent may be one that this port cannot load
  if not AParent.SpawnArgs.GetString('bindanim', '', LAnim) then
    AParent.SpawnArgs.GetString('anim', '', LAnim);
  if (Length(LAnim) = 0) or (AParent.GetJointHandle(AJointName) = D3_INVALID_JOINT) then
  begin
    BindToJoint(AParent, AJointName, AOrientated);
    Exit;
  end;
  // bind it relative to a specific anim
  if not AParent.BeginBindPose(LAnim) then
  begin
    FGame.Warning(AnsiString(Format(SBindAnimNotFound, [string(LAnim), string(FName)])));
    BindToJoint(AParent, AJointName, AOrientated);
    Exit;
  end;
  BindToJoint(AParent, AJointName, AOrientated);
  AParent.EndBindPose;
end;

class function TD3Entity.EntityArg(const AEntity: TD3Entity): TDoomScriptEventArg;
begin
  Result := Default(TDoomScriptEventArg);
  Result.Kind := DS_EVENT_ENTITY;
  if Assigned(AEntity) then
    Result.IntValue := AEntity.EntityNumber
  else
    Result.IntValue := -1;
end;

function TD3Entity.EntityFromArg(const AArg: TDoomScriptEventArg): TD3Entity;
begin
  if (AArg.IntValue < 0) or (not Assigned(FGame)) then
    Result := nil
  else
    Result := FGame.GetEntityByNumber(AArg.IntValue);
end;

function TD3Entity.ProcessEntityEvent(const AEvent: TDoomScriptEventDef; const AEntity: TD3Entity): Boolean;
var
  LArgs: TDoomScriptEventArgs;
begin
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := EntityArg(AEntity);
  Result := ProcessEvent(AEvent, LArgs);
end;

procedure TD3Entity.PostEventMS(const AEvent: TDoomScriptEventDef; const ATime: Integer);
begin
  PostEventMS(AEvent, ATime, []);
end;

procedure TD3Entity.PostEventMS(const AEvent: TDoomScriptEventDef; const ATime: Integer;
  const AArgs: array of TDoomScriptEventArg);
begin
  if Assigned(FGame) and Assigned(FGame.GetEventQueue) then
    FGame.GetEventQueue.PostEventMS(Self, AEvent, ATime, AArgs);
end;

procedure TD3Entity.PostEventSec(const AEvent: TDoomScriptEventDef; const ASeconds: Single);
begin
  PostEventSec(AEvent, ASeconds, []);
end;

procedure TD3Entity.PostEventSec(const AEvent: TDoomScriptEventDef; const ASeconds: Single;
  const AArgs: array of TDoomScriptEventArg);
begin
  if Assigned(FGame) and Assigned(FGame.GetEventQueue) then
    FGame.GetEventQueue.PostEventSec(Self, AEvent, ASeconds, AArgs);
end;

procedure TD3Entity.CancelEvent(const AEvent: TDoomScriptEventDef);
begin
  if Assigned(FGame) and Assigned(FGame.GetEventQueue) then
    FGame.GetEventQueue.CancelEvent(Self, AEvent);
end;

procedure TD3Entity.ChangeHealth(const AValue: Integer);
begin
  FHealth := AValue;
end;

function TD3Entity.IsHidden: Boolean;
begin
  Result := FHidden;
end;

procedure TD3Entity.Hide;
begin
  if not IsHidden then
    FHidden := True;
end;

procedure TD3Entity.Show;
begin
  if IsHidden then
    FHidden := False;
end;

procedure TD3Entity.Damage(const ADamageDefName: AnsiString; const AScale: Single);
begin
  Damage(nil, nil, TIdVec3.Create(0, 0, 0), ADamageDefName, AScale, D3_INVALID_JOINT);
end;

procedure TD3Entity.Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer);
var
  LInflictor, LAttacker: TD3Entity;
  LDef: ID3EntityDef;
  LDamage: Integer;
  LWasAlive: Boolean;
begin
  if not FTakeDamage then
    Exit;

  LInflictor := AInflictor;
  if not Assigned(LInflictor) then
    LInflictor := FWorld.GetWorldEntity;
  LAttacker := AAttacker;
  if not Assigned(LAttacker) then
    LAttacker := FWorld.GetWorldEntity;

  LDef := FWorld.FindEntityDef(ADamageDefName);
  if not Assigned(LDef) then
    FWorld.Error(AnsiString(Format(SUnknownDamageDef, [string(ADamageDefName)])));

  LDamage := LDef.GetDict.GetInt('damage');

  // inform the attacker that they hit someone (the world is missing in a game without worldspawn)
  if Assigned(LAttacker) then
    LAttacker.DamageFeedback(Self, LInflictor, LDamage);
  if LDamage <> 0 then
  begin
    // do the damage
    LWasAlive := FHealth > 0;
    Dec(FHealth, LDamage);
    if FHealth <= 0 then
    begin
      if FHealth < -999 then
        FHealth := -999;
      NoteDamage(LDamage, LWasAlive);
      Killed(LInflictor, LAttacker, LDamage, ADir, ALocation);
    end
    else
    begin
      NoteDamage(LDamage, False);
      Pain(LInflictor, LAttacker, LDamage, ADir, ALocation);
    end;
  end;
end;

procedure TD3Entity.DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer);
begin
end;

procedure TD3Entity.AddProjectileHits(const ACount: Integer);
begin
end;

procedure TD3Entity.SetLastHitTime(const ATime: Integer);
begin
end;

function TD3Entity.PowerUpModifier(const AType: Integer): Single;
begin
  Result := 1.0;
end;

procedure TD3Entity.NoteDamage(const ADamage: Integer; const AKilled: Boolean);
var
  LStats: ID3DamageStats;
begin
  if (ADamage <= 0) or not Assigned(FGame) then
    Exit;
  LStats := FGame.GetDamageStats;
  if not Assigned(LStats) then
    Exit;
  LStats.NoteDamage(ADamage);
  if AKilled then
    LStats.NoteKilled;
end;

procedure TD3Entity.AddDamageEffect(const ACollision: TCollisionTrace; const AVelocity: TIdVec3;
  const ADamageDefName: AnsiString);
var
  LEffects: ID3DamageEffects;
begin
  if not Assigned(FGame) then
    Exit;
  LEffects := FGame.GetDamageEffects;
  if Assigned(LEffects) then
    LEffects.EntityEffect(DamageEffectTarget, ACollision, AVelocity, ADamageDefName);
end;

procedure TD3Entity.ProjectOverlay(const AOrigin, ADir: TIdVec3; const ASize: Single; const AMaterial: AnsiString);
begin
  if Assigned(FGame) then
    FGame.ProjectOverlay(Self, AOrigin, ADir, ASize, AMaterial);
end;

function TD3Entity.DamageEffectTarget: TD3DamageEffectTarget;
var
  LSelf: TD3Entity;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  Result := Default(TD3DamageEffectTarget);
  Result.SpawnArgs := FSpawnArgs;
  Result.IsPlayer := IsPlayer;
  Result.DefaultSurfaceType := SURFTYPE_METAL;
  Result.RenderOrigin := FRenderOrigin;
  Result.RenderAxis := FRenderAxis;
  Result.StartSound :=
    procedure(const AShader: AnsiString)
    var
      LLength: Integer;
    begin
      LSelf.StartSoundShader(AShader, D3_SND_CHANNEL_BODY, 0, LLength);
    end;
  Result.ProjectOverlay :=
    procedure(const AOrigin, ADir: TIdVec3; const ASize: Single; const AMaterial: AnsiString)
    begin
      LSelf.ProjectOverlay(AOrigin, ADir, ASize, AMaterial);
    end;
end;

function TD3Entity.Pain(const ADamage: Integer): Boolean;
begin
  Result := False;
end;

function TD3Entity.Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
  const ALocation: Integer): Boolean;
begin
  Result := Pain(ADamage);
end;

procedure TD3Entity.Killed(const ADamage: Integer);
begin
end;

procedure TD3Entity.Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
  const ALocation: Integer);
begin
  Killed(ADamage);
end;

function TD3Entity.RequirementMet(const AActivator: TD3Entity; const ARequires: AnsiString;
  const ARemoveItem: Integer): Boolean;
begin
  Result := True;
  if (Length(ARequires) > 0) and Assigned(AActivator) and AActivator.IsPlayer then
  begin
    Result := AActivator.FindInventoryItem(ARequires);
    if Result and (ARemoveItem <> 0) then
      AActivator.RemoveInventoryItem(ARequires);
  end;
end;

function TD3Entity.IsPlayer: Boolean;
begin
  Result := False;
end;

function TD3Entity.IsActor: Boolean;
begin
  Result := False;
end;

function TD3Entity.IsActiveAF: Boolean;
begin
  Result := False;
end;

function TD3Entity.HasSkeleton: Boolean;
begin
  Result := False;
end;

function TD3Entity.FindInventoryItem(const AName: AnsiString): Boolean;
begin
  Result := False;
end;

procedure TD3Entity.RemoveInventoryItem(const AName: AnsiString);
begin
end;

function TD3Entity.HasSignal(const ASignal: Integer): Boolean;
begin
  Result := Assigned(FSignals) and FSignals.Has(ASignal);
end;

procedure TD3Entity.SetSignal(const ASignal, AThreadNum: Integer; const AFunctionName: AnsiString);
begin
  if not Assigned(FSignals) then
    FSignals := TD3EntitySignals.Create;
  if not FSignals.Add(ASignal, AThreadNum, AFunctionName) then
    FWorld.Error(STooManySignals);
end;

procedure TD3Entity.ClearSignalThread(const ASignal, AThreadNum: Integer);
begin
  if Assigned(FSignals) then
    FSignals.RemoveThread(ASignal, AThreadNum);
end;

procedure TD3Entity.Signal(const ASignal: Integer);
var
  LThreads: ID3SignalThreads;
  LHandler: TD3SignalHandler;
  LNumber: Integer;
begin
  if not HasSignal(ASignal) then
    Exit;
  if not Assigned(FGame) or not Supports(FGame.GetScriptThreads, ID3SignalThreads, LThreads) then
    Exit;
  // a function may remove this entity, and with it the signals: nothing of it is read in the loop
  LNumber := FEntityNumber;
  for LHandler in FSignals.Take(ASignal) do
    LThreads.RunSignal(LHandler.ThreadNum, LNumber, LHandler.FunctionName);
end;

procedure TD3Entity.TouchedByFlashlight(const AOwner: TD3Entity; const ATrace: TCollisionTrace);
begin
end;

function TD3Entity.TalkingCharacter: TD3Entity;
begin
  Result := nil;
end;

procedure TD3Entity.TalkTo(const AActor: TD3Entity);
begin
end;

procedure TD3Entity.TouchedBy(const AOther: TD3Entity; const ATrace: TCollisionTrace);
begin
  Signal(D3_SIG_TOUCH);
  if not Assigned(FGame) then
    Exit;
  FTouchTrace := ATrace;
  ProcessEntityEvent(FGame.GetEvents.Touch, AOther);
end;

procedure TD3Entity.FindTargets;
var
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
  LEntity: TD3Entity;
begin
  // targets can be a list of multiple names (gameLocal.GetTargets)
  FTargets.Clear;
  LIndex := FSpawnArgs.MatchPrefix('target');
  while LIndex >= 0 do
  begin
    if FSpawnArgs.TryGetKeyVal(LIndex, LKeyValue) then
    begin
      LEntity := FGame.FindEntity(LKeyValue.Value);
      if Assigned(LEntity) then
        FTargets.Add(TD3EntityPtr.Make(FGame, LEntity));
    end;
    LIndex := FSpawnArgs.MatchPrefix('target', LIndex);
  end;

  // ensure that we don't target ourselves since that could cause an infinite loop when activating entities
  for LIndex := 0 to FTargets.Count - 1 do
    if FTargets[LIndex].GetEntity(FGame) = Self then
      FWorld.Error(AnsiString(Format(SSelfTarget, [string(FName)])));
end;

procedure TD3Entity.RemoveNullTargets;
var
  LIndex: Integer;
begin
  for LIndex := FTargets.Count - 1 downto 0 do
    if not Assigned(FTargets[LIndex].GetEntity(FGame)) then
      FTargets.Delete(LIndex);
end;

procedure TD3Entity.ActivateTargets(const AActivator: TD3Entity);
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  for LIndex := 0 to FTargets.Count - 1 do
  begin
    LEntity := FTargets[LIndex].GetEntity(FGame);
    if not Assigned(LEntity) then
      Continue;
    if LEntity.RespondsTo(FGame.GetEvents.Activate) or LEntity.HasSignal(D3_SIG_TRIGGER) then
    begin
      LEntity.Signal(D3_SIG_TRIGGER);
      LEntity.ProcessEntityEvent(FGame.GetEvents.Activate, AActivator);
      // the activation may have removed the target: the original reads the freed entity
      LEntity := FTargets[LIndex].GetEntity(FGame);
    end;
    if Assigned(LEntity) then
      LEntity.TriggerGuis;
  end;
end;

procedure TD3Entity.TriggerGuis;
begin
  if Assigned(FGuis) and Assigned(FGame) then
    FGuis.Trigger(FGame.GetTime);
end;

procedure TD3Entity.UpdateChangeableSpawnArgs(const ASource: TIdDict);
var
  LSource: TIdDict;
begin
  LSource := ASource;
  if not Assigned(LSource) then
    LSource := FSpawnArgs;
  // cameraTarget: EV_UpdateCameraTarget is not ported (the presenter reads the key at every frame)
  if Assigned(FGuis) and Assigned(FGame) then
    FGuis.UpdateFromArgs(LSource, FGame.GetTime);
end;

function TD3Entity.HandleSingleGuiCommand(const AEntityGui: TD3Entity; const ALexer: TIdLexer): Boolean;
begin
  Result := False;
end;

function TD3Entity.NumTargets: Integer;
begin
  Result := FTargets.Count;
end;

function TD3Entity.GetTarget(const AIndex: Integer): TD3Entity;
begin
  if (AIndex < 0) or (AIndex >= FTargets.Count) then
    Result := nil
  else
    Result := FTargets[AIndex].GetEntity(FGame);
end;

class procedure TD3Entity.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  DeclareShaderEvents(AType, AEvents);
  DeclareSoundEvents(AType, AEvents);
  AType.AddEvent(AEvents.RemoveBinds,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).RemoveBinds;
    end);
  AType.AddEvent(AEvents.Bind,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).Bind(TD3Entity(ATarget).EntityFromArg(AArgs[0]), True);
    end);
  AType.AddEvent(AEvents.BindPosition,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).Bind(TD3Entity(ATarget).EntityFromArg(AArgs[0]), False);
    end);
  AType.AddEvent(AEvents.BindToJoint,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).BindToJoint(TD3Entity(ATarget).EntityFromArg(AArgs[0]), AArgs[1].StringValue,
        AArgs[2].FloatValue <> 0);
    end);
  AType.AddEvent(AEvents.Unbind,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).Unbind;
    end);
  AType.AddEvent(AEvents.SpawnBind,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).EventSpawnBind;
    end);
  AType.AddEvent(AEvents.FindTargets,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).FindTargets;
    end);
  AType.AddEvent(AEvents.ActivateTargets,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).ActivateTargets(TD3Entity(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.Hide,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).Hide;
    end);
  AType.AddEvent(AEvents.Show,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).Show;
    end);
  AType.AddEvent(AEvents.SetName,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).SetName(AArgs[0].StringValue);
    end);
  AType.AddEvent(AEvents.GetName,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := TD3Entity(ATarget).Game.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnString(TD3Entity(ATarget).GetName);
    end);
  AType.AddEvent(AEvents.IsHidden,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := TD3Entity(ATarget).Game.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnInteger(Ord(TD3Entity(ATarget).IsHidden));
    end);
  AType.AddEvent(AEvents.NumTargets,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := TD3Entity(ATarget).Game.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(TD3Entity(ATarget).NumTargets);
    end);
  AType.AddEvent(AEvents.GetTarget,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEntity: TD3Entity;
    begin
      LThreads := TD3Entity(ATarget).Game.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LEntity := TD3Entity(ATarget).GetTarget(Trunc(AArgs[0].FloatValue));
      if Assigned(LEntity) then
        LThreads.ReturnEntity(LEntity.EntityNumber)
      else
        LThreads.ReturnEntity(-1);
    end);
end;

function TD3Entity.StartSound(const AKey: AnsiString; const AChannel, AFlags: Integer; out ALength: Integer): Boolean;
var
  LSound: AnsiString;
begin
  ALength := 0;
  if (not FSpawnArgs.GetString(AKey, '', LSound)) or (Length(LSound) = 0) then
    Exit(False);
  Result := StartSoundShader(LSound, AChannel, AFlags, ALength);
end;

function TD3Entity.StartSoundShader(const AShader: AnsiString; const AChannel, AFlags: Integer;
  out ALength: Integer): Boolean;
var
  LDiversity: Single;
begin
  ALength := 0;
  if Length(AShader) = 0 then
    Exit(False);

  // set a random value for diversity unless one was parsed from the entity: the draw is part of the sequence of the
  // game even without a sound world
  LDiversity := FRefSound.Diversity;
  if (FRefSound.Diversity < 0) and Assigned(FGame) then
    LDiversity := FGame.RandomFloat;

  ALength := StartOnEmitter(AShader, AChannel, AFlags, LDiversity);
  Result := True;
end;

procedure TD3Entity.EmitSound(const AKey: AnsiString; const AChannel: Integer);
var
  LLength: Integer;
begin
  StartSound(AKey, AChannel, 0, LLength);
end;

procedure TD3Entity.AddSoundFlags(const AFlags: Integer);
begin
  FRefSound.Flags := FRefSound.Flags or AFlags;
end;

procedure TD3Entity.ParseRefSound(const AShader: AnsiString);
begin
  // ParseSpawnArgsToRefSound reads the parms again from the keys: the flags added by AddSoundFlags go, as in the
  // original
  FRefSound := TD3RefSound.Parse(FSpawnArgs);
  FRefSound.Shader := AShader;
end;

procedure TD3Entity.ParseRefSound(const AArgs: TIdDict);
begin
  if not Assigned(AArgs) then
    raise EArgumentNilException.Create('AArgs');
  FRefSound := TD3RefSound.Parse(AArgs);
end;

procedure TD3Entity.FreeSoundEmitter;
begin
  FreeAndNil(FSoundEmitter);
  if Assigned(FWorldSound) then
    FWorldSound.FreeEmitter(True);
  FWorldSound := nil;
end;

function TD3Entity.SoundCurrentlyPlaying: Boolean;
begin
  if Assigned(FWorldSound) then
    Result := FWorldSound.CurrentlyPlaying
  else
    Result := Assigned(FSoundEmitter) and FSoundEmitter.CurrentlyPlaying;
end;

procedure TD3Entity.UpdateSound;
begin
  if Assigned(FWorldSound) then
    FWorldSound.UpdateEmitter(GetPhysics.GetOrigin, FEntityNumber + 1, FRefSound.ShaderParms);
end;

function TD3Entity.StartOnEmitter(const AShader: AnsiString; const AChannel, AFlags: Integer;
  const ADiversity: Single): Integer;
var
  LInfo: TD3SoundShaderInfo;
  LShaders: ID3SoundShaders;
  LSoundWorld: ID3SoundWorld;
begin
  Result := 0;
  LInfo := Default(TD3SoundShaderInfo);
  LInfo.HasSounds := True;
  LShaders := nil;
  LSoundWorld := nil;
  if Assigned(FGame) then
  begin
    LShaders := FGame.GetSoundShaders;
    LSoundWorld := FGame.GetSoundWorld;
  end;
  if Assigned(LShaders) then
    LInfo := LShaders.FindShader(AShader);

  if not Assigned(FSoundEmitter) then
    FSoundEmitter := TD3SoundEmitter.Create;
  if LInfo.HasSounds then
    FSoundEmitter.StartSound(AShader, AChannel, LInfo.Flags or FRefSound.Flags or AFlags);

  // the emitter of the sound world: made at the first sound, placed, then the sound with its length
  if not Assigned(LSoundWorld) then
    Exit;
  if not Assigned(FWorldSound) then
    FWorldSound := LSoundWorld.AllocSoundEmitter;
  UpdateSound;
  Result := FWorldSound.StartSound(AShader, AChannel, ADiversity, AFlags);
end;

procedure TD3Entity.StopSound(const AChannel: Integer);
begin
  if Assigned(FSoundEmitter) then
    FSoundEmitter.StopSound(AChannel);
  if Assigned(FWorldSound) then
    FWorldSound.StopSound(AChannel);
end;

procedure TD3Entity.FadeSound(const AChannel: Integer; const ATo, AOverSeconds: Single);
begin
  if Assigned(FSoundEmitter) then
    FSoundEmitter.FadeSound(AChannel, ATo, AOverSeconds);
  if Assigned(FWorldSound) then
    FWorldSound.FadeSound(AChannel, ATo, AOverSeconds);
end;

procedure TD3Entity.ReturnSoundLength(const ALength: Integer);
var
  LThreads: ID3ScriptThreads;
begin
  if not Assigned(FGame) then
    Exit;
  LThreads := FGame.GetScriptThreads;
  if Assigned(LThreads) then
    LThreads.ReturnFloat(ALength * D3_MS2SEC);
end;

procedure TD3Entity.EventCacheSoundShader(const ASoundName: AnsiString);
var
  LShaders: ID3SoundShaders;
begin
  if not Assigned(FGame) then
    Exit;
  LShaders := FGame.GetSoundShaders;
  if Assigned(LShaders) then
    LShaders.FindShader(ASoundName);
end;

procedure TD3Entity.EventStartSoundShader(const ASoundName: AnsiString; const AChannel: Integer);
var
  LLength: Integer;
begin
  StartSoundShader(ASoundName, AChannel, 0, LLength);
  ReturnSoundLength(LLength);
end;

procedure TD3Entity.EventStartSound(const AKey: AnsiString; const AChannel: Integer);
var
  LLength: Integer;
begin
  StartSound(AKey, AChannel, 0, LLength);
  ReturnSoundLength(LLength);
end;

class procedure TD3Entity.DeclareSoundEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.CacheSoundShader,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).EventCacheSoundShader(AArgs[0].StringValue);
    end);
  AType.AddEvent(AEvents.StartSoundShader,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).EventStartSoundShader(AArgs[0].StringValue, AArgs[1].IntValue);
    end);
  AType.AddEvent(AEvents.StartSound,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      // the third argument (netSync) has no network to sync
      TD3Entity(ATarget).EventStartSound(AArgs[0].StringValue, AArgs[1].IntValue);
    end);
  AType.AddEvent(AEvents.StopSound,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).StopSound(AArgs[0].IntValue);
    end);
  AType.AddEvent(AEvents.FadeSound,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).FadeSound(AArgs[0].IntValue, AArgs[1].FloatValue, AArgs[2].FloatValue);
    end);
end;

procedure TD3Entity.UpdatePhysicsTime(const ATime: Integer);
begin
  FPhysics.UpdateTime(ATime);
end;

function TD3Entity.GetEntityDefName: AnsiString;
begin
  if FEntityDefNumber < 0 then
    Exit(SUnknownDef);
  Result := FWorld.FindEntityDefByIndex(FEntityDefNumber).GetName;
end;

procedure TD3Entity.SetName(const ANewName: AnsiString);
begin
  if Length(FName) > 0 then
  begin
    FWorld.RemoveEntityFromHash(FName, Self);
    FWorld.SetScriptEntity(FName, -1);
  end;

  FName := ANewName;
  if Length(FName) > 0 then
  begin
    if (FName = 'NULL') or (FName = 'null_entity') then
      FWorld.Error(AnsiString(Format(SReservedName, [string(FName), string(FName)])));
    FWorld.AddEntityToHash(FName, Self);
    FWorld.SetScriptEntity(FName, FEntityNumber);
  end;
end;

function TD3Entity.GetName: AnsiString;
begin
  Result := FName;
end;

function TD3Entity.IsActive: Boolean;
begin
  Result := FActiveNode.InList;
end;

procedure TD3Entity.BecomeActive(const AFlags: Integer);
var
  LOldFlags: Integer;
begin
  if (AFlags and D3_TH_PHYSICS) <> 0 then
  begin
    // enable the team master if this entity is part of a physics team
    if Assigned(FTeamMaster) and (FTeamMaster <> Self) then
      FTeamMaster.BecomeActive(D3_TH_PHYSICS)
    else if (FThinkFlags and D3_TH_PHYSICS) = 0 then
      // if this is a pusher
      if FPhysics.IsParametric then
        FWorld.SetSortPushers(True);
  end;

  LOldFlags := FThinkFlags;
  FThinkFlags := FThinkFlags or AFlags;
  if FThinkFlags <> 0 then
  begin
    if not IsActive then
      FActiveNode.AddToEnd(FWorld.GetActiveEntities)
    else if LOldFlags = 0 then
      // we became inactive this frame, so we have to decrease the count of entities to deactivate
      FWorld.SetNumEntitiesToDeactivate(FWorld.GetNumEntitiesToDeactivate - 1);
  end;
end;

procedure TD3Entity.BecomeInactive(const AFlags: Integer);
var
  LFlags: Integer;
  LEntity: TD3Entity;
begin
  LFlags := AFlags;
  if (LFlags and D3_TH_PHYSICS) <> 0 then
    // may only disable physics on a team master if no team members are running physics (or are bound to a joint:
    // none is here)
    if FTeamMaster = Self then
    begin
      LEntity := FTeamMaster.FTeamChain;
      while Assigned(LEntity) do
      begin
        if (LEntity.FThinkFlags and D3_TH_PHYSICS) <> 0 then
        begin
          LFlags := LFlags and not D3_TH_PHYSICS;
          Break;
        end;
        LEntity := LEntity.FTeamChain;
      end;
    end;

  if FThinkFlags <> 0 then
  begin
    FThinkFlags := FThinkFlags and not LFlags;
    if (FThinkFlags = 0) and IsActive then
      FWorld.SetNumEntitiesToDeactivate(FWorld.GetNumEntitiesToDeactivate + 1);
  end;

  if (LFlags and D3_TH_PHYSICS) <> 0 then
    // if this entity has a team master
    if Assigned(FTeamMaster) and (FTeamMaster <> Self) then
      // if the team master is at rest
      if FTeamMaster.IsAtRest then
        FTeamMaster.BecomeInactive(D3_TH_PHYSICS);
end;

end.
