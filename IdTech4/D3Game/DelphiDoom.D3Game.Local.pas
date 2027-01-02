{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idGameLocal (the entity table and the     }
{  spawning of the entities of a map)                                          }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.h, Game_local.cpp             }
{  (RegisterEntity, UnregisterEntity, SpawnEntityType, SpawnEntityDef,         }
{  FindEntityDef, InhibitEntitySpawn, SpawnMapEntities, MapPopulate, the       }
{  MapClear, the names hash, the think loop of RunFrame). Clients, physics,    }
{  render and sound worlds, saving and the network are not ported yet.         }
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
unit DelphiDoom.D3Game.Local;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Containers.HashIndex,
  DelphiDoom.IdLib.Containers.LinkList, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Types, DelphiDoom.Geometry.Bounds,
  DelphiDoom.IdLib.Math.Random, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Clip,
  DelphiDoom.D3Game.NightmareCVar.Intf, DelphiDoom.D3Game.SoundShaders.Intf, DelphiDoom.D3Game.ScriptClock.Intf,
  DelphiDoom.D3Game.Camera, DelphiDoom.D3Game.ActorScripts.Intf, DelphiDoom.D3Game.Aas.Intf,
  DelphiDoom.Aas.D3.Intf, DelphiDoom.D3Sound.Intf, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Portals.Intf,
  DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.Dormancy.Intf, DelphiDoom.D3Game.DormancyControl.Intf,
  DelphiDoom.D3Game.EntityRenderModels.Intf, DelphiDoom.D3Game.DamageEffect.Intf,
  DelphiDoom.D3Game.DamageStats.Intf, DelphiDoom.D3Game.RadiusDamage.Intf, DelphiDoom.D3Game.UserInfo.Intf,
  DelphiDoom.D3Game.PlayerGame.Intf, DelphiDoom.D3Game.PlayerAnimations.Intf,
  DelphiDoom.D3Game.PersistentPlayerInfo.Intf,
  DelphiDoom.D3Game.PlayerDamageCVars.Intf, DelphiDoom.D3Game.AIAlert.Intf, DelphiDoom.D3Game.AIAlert,
  DelphiDoom.D3Game.EnemyList.Intf, DelphiDoom.D3Game.GamePush.Intf, DelphiDoom.D3Game.HudGuis.Intf,
  DelphiDoom.D3Game.HudCVars.Intf, DelphiDoom.D3Game.SaveGame.Types, DelphiDoom.D3Game.GibTime.Intf,
  DelphiDoom.D3Game.EntityGuis.Intf, DelphiDoom.D3Render.GuiTrace.Intf, DelphiDoom.D3Game.EntityGuiTrace.Intf,
  DelphiDoom.D3Game.ViewScreen.Intf, DelphiDoom.D3Game.ViewScreenSource.Intf, DelphiDoom.D3Game.PlayerPda.Intf,
  DelphiDoom.D3Game.MapPvs.Intf;

type
  /// <summary>The services a game needs (every one is an interface; none is owned by the game)</summary>
  TD3GameServices = record
    Printer: ID3GamePrinter;
    EntityDefs: ID3EntityDefs;
    SpawnFunctions: ID3SpawnFunctions;
    ScriptNames: ID3ScriptNames;
    Settings: ID3GameSettings;
    MapSteps: ID3MapSteps;
    /// <summary>idEvent::CancelEvents for the destructors; may be nil</summary>
    EventCanceller: ID3EventCanceller;
    /// <summary>Told when an entity enters or leaves the table; may be nil</summary>
    EntityObserver: ID3EntityObserver;
    /// <summary>The event definitions of the entity classes (not owned); may be nil for a game with no such classes</summary>
    Events: TD3EntityEvents;
    /// <summary>Where the entities post events; may be nil</summary>
    EventQueue: ID3EventQueue;
    /// <summary>The script functions the triggers call; may be nil</summary>
    ScriptFunctions: ID3ScriptFunctions;
    /// <summary>The thread that runs an event handler (return values, <c>waitFor</c>); may be nil</summary>
    ScriptThreads: ID3ScriptThreads;
    /// <summary>The script objects of the entities; may be nil (no entity then has one)</summary>
    ScriptObjects: ID3ScriptObjects;
    /// <summary>The script threads of the actors; may be nil (their scripts then do not run)</summary>
    ActorScripts: ID3ActorScripts;
    /// <summary>
    ///   gameLocal.clip (not owned; built on the collision manager by the composition root and initialised with the
    ///   world by the caller); nil for a game with no clipping. The game becomes its <c>ID3ClipEntities</c>.
    /// </summary>
    Clip: TD3Clip;
    /// <summary>The compiler of the script of the level; may be nil (the world then compiles none)</summary>
    LevelScripts: ID3LevelScripts;
    /// <summary>The cvars the world writes (gravity, stamina); may be nil</summary>
    WorldCVars: ID3WorldCVars;
    /// <summary>g_nightmare, written at the end of the game; may be nil</summary>
    NightmareCVar: ID3NightmareCVar;
    /// <summary>declManager->FindSound; may be nil (the shaders then have no flags)</summary>
    SoundShaders: ID3SoundShaders;
    /// <summary>
    ///   gameSoundWorld: the world the emitters of the entities play in; may be nil (no sound: the entities keep only
    ///   the state of their sounds, as before the world existed)
    /// </summary>
    SoundWorld: ID3SoundWorld;
    /// <summary>
    ///   The time the machine of the scripts reads: <c>RunFrame</c> sets it before each frame it runs (more than one
    ///   while a cinematic is skipped); may be nil
    /// </summary>
    Clock: ID3ScriptClock;
    /// <summary>The navigation of the map (<c>aasList</c>); may be nil (the AIs then do not find paths)</summary>
    AasMaps: ID3AasMaps;
    /// <summary>
    ///   gameRenderWorld: the areas and portals of the map (the runner loads the .proc); may be nil (no portal is
    ///   found and doors close nothing)
    /// </summary>
    RenderWorld: ID3RenderWorld;
    /// <summary>
    ///   The PVS of the players and the dormancy of the entities (<c>gameLocal.pvs</c>); may be nil (nothing goes
    ///   dormant)
    /// </summary>
    Dormancy: ID3DormancyControl;
    /// <summary>
    ///   gameLocal.pvs as the AIs ask it (their cover), over the PVS that <c>Dormancy</c> makes; may be nil (nothing
    ///   hides from anything)
    /// </summary>
    MapPvs: ID3MapPvs;
    /// <summary>gameLocal.userInfo of the clients; may be nil (the defaults of the cvars)</summary>
    UserInfo: ID3UserInfo;
  end;

  /// <summary>
  ///   idGameLocal, the part that holds the entities: the table of the entities by number (the first
  ///   <c>D3_MAX_CLIENTS</c> numbers are for the clients), the spawn ids, the names hash, the list of all the spawned
  ///   entities and the list of the ones that think. It spawns entities from an entityDef (<c>SpawnEntityDef</c>: the
  ///   <c>spawnclass</c> or <c>spawnfunc</c> of the declaration) or from a class (<c>SpawnEntityType</c>), spawns the
  ///   entities of a map file (<c>SpawnMapEntities</c>, <c>MapPopulate</c>) and runs the think loop of a frame
  ///   (<c>RunFrameThink</c>: the loop of <c>RunFrame</c> that makes the active entities think and takes out the ones
  ///   that stopped).
  ///   <para>The game owns every object it makes (<c>SpawnEntityDef</c>, <c>SpawnEntityType</c>): the original leaves
  ///   them to its own deletion; here they are freed with the game (or by <c>RemoveEntity</c>). The game implements
  ///   <c>ID3EntityWorld</c> without reference counting: it is owned by whoever created it and the entities hold it
  ///   as an interface only to ask.</para>
  /// </summary>
  TD3GameLocal = class(TObject, ID3EntityWorld, ID3EventCanceller, ID3EntityGame, ID3ClipEntities, // stile-ok: S05 record dei parametri
    ID3GamePortals, ID3GameDormancy, ID3DamageEffectGame, ID3PlayerGame, ID3PlayerAnimationSource,
    ID3PersistentPlayerInfo, ID3PlayerDamageSource, ID3AIAlerts, ID3EnemyLists, ID3GamePush, ID3PlayerHudSource,
    ID3GibTime, ID3EntityGuiSource, ID3EntityGuiTrace, ID3ViewScreenSource, ID3PlayerPdaSource, ID3MapPvs)
  strict private
    // idGameLocal::nextGibTime
    FNextGibTime: Integer;
    FRandom: TIdRandom;
    FStartup: Boolean;
    FServices: TD3GameServices;
    FClasses: TD3ClassSystem;
    FMapSource: ID3MapSource;
    FMapName: AnsiString;
    FSessionCommand: AnsiString;
    // persistentPlayerInfo: made when first asked for
    FPersistentPlayerInfo: array[0..D3_MAX_CLIENTS - 1] of TIdDict;
    FEntities: array[0..D3_MAX_GENTITIES - 1] of TD3Entity;
    FSpawnIds: array[0..D3_MAX_GENTITIES - 1] of Integer;
    FNumEntities: Integer;
    FEntityHash: TIdHashIndex;
    FSpawnArgs: TIdDict;
    FSpawnedEntities: TIdLinkList<TD3Entity>;
    // locationEntities: the location entity of every area, after SpreadLocations
    FLocationEntities: TArray<TD3Entity>;
    FActiveEntities: TIdLinkList<TD3Entity>;
    FNumEntitiesToDeactivate: Integer;
    FSortPushers: Boolean;
    // gameLocal.vacuumAreaNum: the area of the idVacuumEntity, -1 if there is none
    FVacuumAreaNum: Integer;
    FSortTeamMasters: Boolean;
    FWorldEntity: TD3Entity;
    FFirstFreeIndex: Integer;
    FSpawnCount: Integer;
    FMapSpawnCount: Integer;
    FRestorableSpawnCount: Integer;
    FInCinematic: Boolean;
    FSkipCinematic: Boolean;
    FCamera: TD3Camera;
    FCinematicSkipTime: Integer;
    FCinematicStopTime: Integer;
    FCinematicMaxSkipTime: Integer;
    FCinematicMaxSkipSeconds: Single;
    FAspectRatio: Integer;
    FTime: Integer;
    FPreviousTime: Integer;
    FMsec: Integer;
    FFrameNum: Integer;
    FObjects: TObjectList<TD3Class>;
    FDisposing: Boolean;
    FClearing: Boolean;
    FEntityRenderModels: ID3EntityRenderModels;
    FProjectedDecals: Integer;
    FProjectedOverlays: Integer;
    FDamageEffects: ID3DamageEffects;
    FDamageStats: ID3DamageStats;
    FRadiusDamage: ID3RadiusDamage;
    FPlayerAnimations: ID3PlayerAnimations;
    FPlayerDamageCVars: ID3PlayerDamageCVars;
    FHudGuis: ID3HudGuis;
    FEntityGuis: ID3HudGuis;
    FViewScreen: ID3ViewScreen;
    FRenderGuiTrace: ID3RenderGuiTrace;
    FHudCVars: ID3HudCVars;
    FPdaServices: ID3PlayerPdaServices;
    FAIAlert: TD3AIAlert;
    FEnemyLists: ID3EnemyLists;
    FGamePush: ID3GamePush;
    procedure SetupPlayerPVS;
    procedure FreePlayerPVS;
    function GetEntity(const ANumber: Integer): TD3Entity;
    function GetSpawnId(const ANumber: Integer): Integer;
    procedure Warning(const AText: AnsiString);
    procedure Printf(const AText: AnsiString);
    procedure RemoveForCinematic;
    procedure RunSingleFrame;
  protected
    { ID3EntityWorld, without reference counting }
    function QueryInterface(const AIID: TGUID; out AObj): HResult; stdcall;
    function _AddRef: Integer; stdcall;
    function _Release: Integer; stdcall;
  public
    /// <summary>A game over the services, with the classes of the class system</summary>
    constructor Create(const AServices: TD3GameServices; const AClasses: TD3ClassSystem);
    destructor Destroy; override;
    /// <summary>
    ///   The entity part of <c>idGameLocal::InitFromNewMap</c>: an empty table with the first numbers left to the
    ///   clients, the spawn count back at its start, empty lists, time zero. The objects of the old map stay allocated
    ///   (as in the original, whose map shutdown deletes them first): free them with <c>RemoveEntity</c> before.
    /// </summary>
    procedure NewMap;
    /// <summary>
    ///   <c>idGameLocal::MapClear( true )</c>, the entity part of <c>MapShutdown</c>: deletes the entities of every
    ///   number (clients included), forgets their spawn ids and empties the names hash. Call it before the clip is
    ///   shut down.
    /// </summary>
    procedure MapClear;
    /// <summary>
    ///   <c>type->CreateInstance()</c> of a game that owns what it makes: the object is freed with the game, or when
    ///   it is destroyed before (its destructor reports to <c>CancelEvents</c>, which lets it go). Nil for a class
    ///   whose factory gives none; an abstract class is an error.
    /// </summary>
    function CreateObject(const AType: TD3TypeInfo): TD3Class;
    /// <summary>
    ///   The hook that the objects of this game call from their destructor (<c>idClass::~idClass</c>): the game stops
    ///   owning the object, and the cancel of the events is passed to the service of the game
    /// </summary>
    procedure CancelEvents(const AObject: TObject);
    /// <summary>idGameLocal::RegisterEntity: gives the entity its number, spawn id and place in the spawned list</summary>
    procedure RegisterEntity(const AEntity: TD3Entity);
    /// <summary>idGameLocal::UnregisterEntity: leaves the table and the spawned list; the number is free again</summary>
    procedure UnregisterEntity(const AEntity: TD3Entity);
    /// <summary>
    ///   idGameLocal::SpawnEntityType: an object of the class (which must be an entity class) spawned with the
    ///   arguments (nil: none). Raises <c>ED3GameException</c> for a class that is not an entity class or abstract.
    ///   The spawn arguments are cleared at the end (and not if an error was raised, as in the original).
    /// </summary>
    function SpawnEntityType(const AClassDef: TD3TypeInfo; const AArgs: TIdDict = nil): TD3Entity;
    /// <summary>
    ///   idGameLocal::SpawnEntityDef: finds the entityDef of <c>classname</c>, adds its defaults to the arguments and
    ///   spawns what it says: the class of <c>spawnclass</c> or a thread on the script function of <c>spawnfunc</c>.
    ///   False (with a warning) if there is nothing to spawn; the entity comes back if the class is an entity class.
    /// </summary>
    function SpawnEntityDef(const AArgs: TIdDict; out AEntity: TD3Entity): Boolean;
    /// <summary>idGameLocal::FindEntityDef: the <c>_mp</c> variant first in multiplayer</summary>
    function FindEntityDef(const AName: AnsiString): ID3EntityDef;
    /// <summary>idGameLocal::FindEntityDefDict: the defaults of the entityDef, nil if there is none</summary>
    function FindEntityDefDict(const AName: AnsiString): TIdDict;
    /// <summary>
    ///   idGameLocal::InhibitEntitySpawn: whether the skill (or multiplayer) says that a map entity is not spawned
    ///   (<c>not_easy</c>, <c>not_medium</c>, <c>not_hard</c>, <c>not_multiplayer</c>, the medkits of the hardest skill,
    ///   the BFG and the soul cube of multiplayer)
    /// </summary>
    function InhibitEntitySpawn(const ASpawnArgs: TIdDict): Boolean;
    /// <summary>
    ///   idGameLocal::SpawnMapEntities: the worldspawn first (in the world entity number), then the other entities of
    ///   the map file that the skill lets in. Errors if there are no entities or the world cannot be spawned.
    /// </summary>
    procedure SpawnMapEntities;
    /// <summary>
    ///   idGameLocal::MapPopulate: spawns the map entities, spreads the locations, prepares the initial spawn spots,
    ///   notes how many entities the map has and serves the pending events (the main script of the map)
    /// </summary>
    procedure MapPopulate;
    /// <summary>
    ///   idGameLocal::SpreadLocations: the location entity of the area of each <c>idLocationEntity</c> and of every
    ///   area connected to it through the portals open for the locations; nothing with no render world
    /// </summary>
    procedure SpreadLocations;
    /// <summary>idGameLocal::LocationForPoint: the location entity of the area of the point, nil if none</summary>
    function LocationForPoint(const APoint: TIdVec3): TD3Entity;
    /// <summary>idGameLocal::AddEntityToHash</summary>
    procedure AddEntityToHash(const AName: AnsiString; const AEntity: TD3Entity);
    /// <summary>idGameLocal::RemoveEntityFromHash</summary>
    function RemoveEntityFromHash(const AName: AnsiString; const AEntity: TD3Entity): Boolean;
    /// <summary>
    ///   idGameLocal::FindEntity: the entity of that name (the comparison ignores case, the hash does not: a name that
    ///   differs in case is only found if it falls in the same bucket); nil if none
    /// </summary>
    function FindEntity(const AName: AnsiString): TD3Entity;
    /// <summary>idGameLocal::FindEntityUsingDef: the next entity after the given one (nil: from the first) made from that entityDef</summary>
    function FindEntityUsingDef(const AFrom: TD3Entity; const AMatch: AnsiString): TD3Entity;
    /// <summary>
    ///   The loop of <c>idGameLocal::RunFrame</c> that makes the entities think: the time moves on by <c>Msec</c>, every
    ///   active entity thinks (in a cinematic only the ones that are in it; the others follow the time), then the
    ///   entities that stopped thinking leave the active list. The <c>g_timeentities</c> timing is not ported.
    /// </summary>
    procedure RunFrameThink;
    /// <summary>
    ///   The part of <c>idGameLocal::RunFrame</c> that this game has: <c>RunFrameThink</c> and then
    ///   <c>idEvent::ServiceEvents()</c> (the events due at the new time: a door's <c>&lt;returntopos1&gt;</c>, a timer).
    ///   While a cinematic is skipped it runs frames until the cinematic ends, the session is asked something or the
    ///   longest skip is over.
    /// </summary>
    procedure RunFrame;
    /// <summary>
    ///   Deletes an entity of the table and frees the object (the <c>delete ent</c> of the original); false if the
    ///   number has no entity
    /// </summary>
    function RemoveEntity(const ANumber: Integer): Boolean;
    { the save games (TD3GameSaveGame) }
    /// <summary>The members of the game that idGameLocal::SaveGame writes besides the objects</summary>
    function GetSaveState: TD3GameSaveState;
    /// <summary>
    ///   The members of the game that InitFromSaveGame reads back besides the objects (the random generator takes the
    ///   seed of the save)
    /// </summary>
    procedure RestoreSaveState(const AState: TD3GameSaveState);
    /// <summary>
    ///   The active list of a save: the entities of these numbers, in this order (the entities that are not in the
    ///   list leave it); a number with no entity is an error
    /// </summary>
    procedure RestoreActiveEntities(const ANumbers: TArray<Integer>);
    /// <summary>
    ///   An entity born after the map, spawned again for a restore: SpawnEntityDef of the arguments of the save with
    ///   <c>spawn_entnum</c> at its number and the spawn count at its spawn id (an entity it spawns in turn takes the
    ///   ids that follow, as in the game that was saved). The number taken by another entity, an entityDef that does
    ///   not spawn or an entity that does not land at its number and spawn id are errors of the game. Arguments with
    ///   no <c>classname</c> are those of an entity spawned by its type (the effect of <c>startFx</c>): AClassName
    /// </summary>
    function RespawnForRestore(const AArgs: TIdDict; const AClassName: AnsiString; const ANumber,
      ASpawnId: Integer): TD3Entity;
    { ID3EntityGame }
    /// <summary>gameLocal.time</summary>
    function GetTime: Integer;
    /// <summary>gameLocal.previousTime</summary>
    function GetPreviousTime: Integer;
    /// <summary>The event definitions of the entity classes</summary>
    function GetEvents: TD3EntityEvents;
    /// <summary>The map's entities are being spawned</summary>
    function IsStartup: Boolean;
    /// <summary>gameLocal.random.RandomFloat (<c>sys.random</c> draws from the generator of the entities)</summary>
    function RandomFloat: Single;
    /// <summary>gameLocal.random.CRandomFloat</summary>
    function CRandomFloat: Single;
    /// <summary>gameLocal.random.RandomInt( max )</summary>
    function RandomInt(const AMax: Integer): Integer;
    /// <summary>idDict::RandomPrefix with gameLocal.random</summary>
    function RandomPrefix(const ASpawnArgs: TIdDict; const APrefix: AnsiString): AnsiString;
    /// <summary>gameLocal.entities[ number ]</summary>
    function GetEntityByNumber(const ANumber: Integer): TD3Entity;
    /// <summary>idGameLocal::SpawnEntityType of the class of that name; nil if the class is not declared</summary>
    function SpawnEntityClass(const AClassName: AnsiString; const AArgs: TIdDict): TD3Entity;
    /// <summary>gameLocal.spawnedEntities</summary>
    function GetSpawnedEntities: TIdLinkList<TD3Entity>;
    /// <summary>Where the entities post events; may be nil</summary>
    function GetEventQueue: ID3EventQueue;
    /// <summary>gameLocal.program.FindFunction; may be nil</summary>
    function GetScriptFunctions: ID3ScriptFunctions;
    /// <summary>The threads on script functions; may be nil</summary>
    function GetSpawnFunctions: ID3SpawnFunctions;
    /// <summary>The thread that runs an event handler; may be nil</summary>
    function GetScriptThreads: ID3ScriptThreads;
    /// <summary>The script objects of the entities; may be nil</summary>
    function GetScriptObjects: ID3ScriptObjects;
    /// <summary>The script threads of the actors; may be nil</summary>
    function GetActorScripts: ID3ActorScripts;
    /// <summary>idGameLocal::GetAAS( name ); nil with no navigation</summary>
    function FindAas(const AName: AnsiString): IAasNavigator;
    /// <summary>idGameLocal::SetAASAreaState; nothing with no navigation</summary>
    procedure SetAasAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer; const AClosed: Boolean);
    /// <summary>
    ///   idGameLocal::ProjectDecal (g_decals is on): the angle (a random one if 0, drawn even with no render world),
    ///   then the square of TD3DecalWinding projected on the world at the time of the game
    /// </summary>
    procedure ProjectDecal(const AOrigin, ADir: TIdVec3; const ADepth: Single; const AParallel: Boolean;
      const ASize: Single; const AMaterial: AnsiString; const AAngle: Single);
    /// <summary>
    ///   idEntity::ProjectOverlay through the presentation (<c>EntityRenderModels</c>): nothing without it, without an
    ///   entity definition for the entity or with a model that is not made per change; otherwise a random angle and
    ///   the planes of TD3DecalWinding. The UpdateVisuals of the original is the presentation's comparison
    /// </summary>
    procedure ProjectOverlay(const AEntity: TD3Entity; const AOrigin, ADir: TIdVec3; const ASize: Single;
      const AMaterial: AnsiString);
    /// <summary>The damage effects of the game; nil until the composition root sets them (no effect then)</summary>
    function GetDamageEffects: ID3DamageEffects;
    /// <summary>The counts of the damage; nil until the composition root sets them</summary>
    function GetDamageStats: ID3DamageStats;
    /// <summary>The splash damage; nil until the composition root sets it</summary>
    function GetRadiusDamage: ID3RadiusDamage;
    /// <inheritdoc/>
    function GetPlayerAnimations: ID3PlayerAnimations;
    /// <inheritdoc/>
    function GetPlayerDamageCVars: ID3PlayerDamageCVars;
    /// <inheritdoc/>
    function GetHudGuis: ID3HudGuis;
    /// <inheritdoc/>
    function GetHudCVars: ID3HudCVars;
    /// <inheritdoc/>
    function GetPdaServices: ID3PlayerPdaServices;
    /// <inheritdoc/>
    function GetEntityGuis: ID3HudGuis;
    /// <inheritdoc/>
    function GetViewScreen: ID3ViewScreen;
    /// <inheritdoc/>
    function GuiTrace(const AEntityNumber: Integer; const AStart, AEnd: TIdVec3): TD3GuiPoint;
    /// <summary>idGameLocal::AlertAI (ID3AIAlerts)</summary>
    procedure AlertAI(const AEntity: TD3Entity);
    /// <summary>idGameLocal::GetAlertEntity (ID3AIAlerts)</summary>
    function GetAlertEntity: TD3Entity;
    /// <summary>The enemy lists of the actors (idActor::enemyList), emptied with the map</summary>
    property EnemyLists: ID3EnemyLists read FEnemyLists implements ID3EnemyLists;
    /// <summary>gameLocal.push (idPush) on the entities of the game</summary>
    property GamePush: ID3GamePush read FGamePush implements ID3GamePush;
    /// <summary>gameLocal.pvs as the AIs ask it: that of the services; nil (the interface is not given) without</summary>
    property MapPvs: ID3MapPvs read FServices.MapPvs implements ID3MapPvs;
    { ID3GibTime }
    /// <summary>idGameLocal::GetGibTime</summary>
    function GetGibTime: Integer;
    /// <summary>idGameLocal::SetGibTime</summary>
    procedure SetGibTime(const ATime: Integer);
    { ID3DamageEffectGame }
    /// <summary>gameLocal.FindEntityDef( name, false )->dict: <c>FindEntityDefDict</c></summary>
    function FindDamageDef(const AName: AnsiString): TIdDict;
    /// <summary>
    ///   The trace of idGameLocal::BloodSplat: a square polygon of half side <c>AHalfSize</c> in the plane x = 0 moved
    ///   against CONTENTS_SOLID; the end itself with no clip
    /// </summary>
    function TraceSplat(const AStart, AEnd: TIdVec3; const AHalfSize: Single): TIdVec3;
    /// <summary>gameLocal.aasList; may be nil</summary>
    function GetAasMaps: ID3AasMaps;
    /// <summary>A render world is there</summary>
    function HasPortals: Boolean;
    /// <summary>gameRenderWorld->FindPortal; 0 with no render world</summary>
    function FindPortal(const AMins, AMaxs: TIdVec3): Integer;
    /// <summary>idGameLocal::SetPortalState (the message to the clients is not ported); nothing with no render world</summary>
    procedure SetPortalState(const AHandle, ABlockingBits: Integer);
    /// <summary>gameRenderWorld->GetPortalState; 0 with no render world</summary>
    function GetPortalState(const AHandle: Integer): Integer;
    /// <summary>gameRenderWorld->PointInArea: -1 with no render world or in solid</summary>
    function PointInArea(const APoint: TIdVec3): Integer;
    /// <summary>gameRenderWorld->AreasAreConnected; false with no render world</summary>
    function AreasAreConnected(const AArea1, AArea2, AConnection: Integer): Boolean;
    /// <summary>gameLocal.vacuumAreaNum</summary>
    function GetVacuumAreaNum: Integer;
    /// <summary>Sets gameLocal.vacuumAreaNum</summary>
    procedure SetVacuumAreaNum(const AAreaNum: Integer);
    /// <summary>
    ///   The entities can go dormant: <c>g_dormancy</c> is on and the PVS of the map has been made (false without
    ///   <c>Dormancy</c> in the services)
    /// </summary>
    function IsDormancyEnabled: Boolean;
    /// <summary>The PVS of the map has been made (false without <c>Dormancy</c> in the services)</summary>
    function HasPVS: Boolean;
    /// <summary>gameLocal.pvs.GetPVSAreas</summary>
    function GetPVSAreas(const AMins, AMaxs: TIdVec3; var AAreas: TArray<Integer>; const AMaxAreas: Integer): Integer;
    /// <summary>idGameLocal::InPlayerPVS</summary>
    function InPlayerPVS(const AAreas: TArray<Integer>; const ACount: Integer): Boolean;
    /// <summary>idGameLocal::InPlayerConnectedArea</summary>
    function InPlayerConnectedArea(const AAreas: TArray<Integer>; const ACount: Integer): Boolean;
    /// <summary>idPVS::Init after the render world of the map is loaded (nothing without <c>Dormancy</c>)</summary>
    procedure InitDormancy;
    /// <summary>The map is being cleared or the game freed</summary>
    function IsShuttingDown: Boolean;
    /// <summary>declManager->FindSound; may be nil</summary>
    function GetSoundShaders: ID3SoundShaders;
    /// <summary>gameSoundWorld; may be nil</summary>
    function GetSoundWorld: ID3SoundWorld;
    /// <summary>gameLocal.isMultiplayer</summary>
    function IsMultiplayer: Boolean;
    /// <summary>gameLocal.clip; may be nil</summary>
    function GetClip: TD3Clip;
    /// <summary>idGameLocal::GetLocalPlayer</summary>
    function GetLocalPlayer: TD3Entity;
    /// <summary>idGameLocal::GetMapName</summary>
    function GetMapName: AnsiString;
    /// <summary>The compiler of the level scripts; may be nil</summary>
    function GetLevelScripts: ID3LevelScripts;
    /// <summary>The cvars the world writes; may be nil</summary>
    function GetWorldCVars: ID3WorldCVars;
    /// <summary>Sets gameLocal.sessionCommand</summary>
    procedure SetSessionCommand(const ACommand: AnsiString);
    /// <summary>Sets <c>g_nightmare</c></summary>
    procedure AllowNightmare;
    /// <summary>
    ///   idGameLocal::SetCamera: nothing if the player is dead. A camera (an error otherwise) starts the cinematic:
    ///   the player hides and, unless the camera has <c>ignore_enemies</c>, the awake monsters with an enemy, the
    ///   projectiles and the entities marked <c>cinematic_remove</c> go away; nil ends it. A camera with <c>disconnect</c> met while skipping asks the session to disconnect. <c>r_znear</c> is not ported.
    /// </summary>
    procedure SetCamera(const ACamera: TD3Entity);
    /// <summary>idGameLocal::GetCamera: nil for the view of the player</summary>
    function GetCamera: TD3Entity;
    /// <summary>gameLocal.inCinematic</summary>
    function IsInCinematic: Boolean;
    /// <summary>gameLocal.skipCinematic</summary>
    function IsSkippingCinematic: Boolean;
    /// <summary>gameLocal.msec</summary>
    function GetMsec: Integer;
    /// <summary>gameLocal.framenum (ID3PlayerGame)</summary>
    function GetFrameNum: Integer;
    /// <summary>g_skill of the settings, 1 without them (ID3PlayerGame)</summary>
    function GetPlayerSkill: Integer;
    /// <summary>The user info of the services, the default without them (ID3PlayerGame)</summary>
    function GetUserInfoBool(const AClientNum: Integer; const AKey: AnsiString; const ADefault: Boolean): Boolean;
    /// <summary>The render world of the services (ID3PlayerGame)</summary>
    function GetRenderWorld: ID3RenderWorld;
    /// <summary>idGameLocal::CalcFov with <c>AspectRatio</c>; an error if the result is not positive</summary>
    procedure CalcViewFov(const ABaseFov: Single; out AFovX, AFovY: Single);
    /// <summary>
    ///   idGameLocal::SkipCinematic: the next <c>RunFrame</c> runs to the end of the cinematic (a camera with
    ///   <c>instantSkip</c> is stopped at once, one with <c>disconnect</c> ends the game). True if frames are going to
    ///   be skipped. The sound is not muted (there is none).
    /// </summary>
    function SkipCinematic: Boolean;
    /// <summary>
    ///   idGameLocal::SpawnPlayer: spawns the entity <c>player_doommarine</c> as <c>player&lt;n+1&gt;</c> in the entity
    ///   number of the client (the class must be a <c>TD3Player</c>) and puts it at the first <c>info_player_start</c>
    ///   (idPlayer::SelectInitialSpawnPoint: 5 units above it, the angles of its axis; the targets of the spot are
    ///   activated with the player). An error if the player cannot be spawned or there is no start.
    /// </summary>
    function SpawnPlayer(const AClientNum: Integer): TD3Entity;
    /// <summary>
    ///   idGameLocal::GetPersistentPlayerInfo: what the player of the client keeps for the next map
    ///   (idPlayer::SavePersistantInfo); empty without a player. The dictionary belongs to the game.
    /// </summary>
    function GetPersistentPlayerInfo(const AClientNum: Integer): TIdDict;
    /// <summary>
    ///   idGameLocal::SetPersistentPlayerInfo: a copy of what the next SpawnPlayer of the client gives to the player
    ///   (its keys are put over the ones of the entityDef, as idPlayer::RestorePersistantInfo copies them)
    /// </summary>
    procedure SetPersistentPlayerInfo(const AClientNum: Integer; const AInfo: TIdDict);
    { ID3ClipEntities }
    /// <summary>The entity number of an entity, for the clip</summary>
    function GetEntityNumber(const AEntity: TObject): Integer;
    /// <summary>The name of an entity, for the clip</summary>
    function GetEntityName(const AEntity: TObject): AnsiString;
    /// <summary>The owner that a trace of the entity passes through</summary>
    function GetPassOwner(const AEntity: TObject): TObject;
    /// <summary>gamestate = GAMESTATE_ACTIVE: entities spawned from now on find their targets at once</summary>
    procedure EndStartup;
    /// <summary>gamestate = GAMESTATE_STARTUP</summary>
    procedure BeginStartup;
    /// <summary>gameLocal.random.SetSeed (the game starts a map with seed 0)</summary>
    procedure SetRandomSeed(const ASeed: Integer);
    { ID3EntityWorld }
    /// <summary>The entityDef of that index, nil if none</summary>
    function FindEntityDefByIndex(const AIndex: Integer): ID3EntityDef;
    /// <summary>gameLocal.program.SetEntity</summary>
    procedure SetScriptEntity(const AName: AnsiString; const AEntityNumber: Integer);
    /// <summary>idGameLocal::Error: reports and raises ED3GameException</summary>
    procedure Error(const AText: AnsiString);
    /// <summary>The list of the entities that think</summary>
    function GetActiveEntities: TIdLinkList<TD3Entity>;
    /// <summary>gameLocal.numEntitiesToDeactivate</summary>
    function GetNumEntitiesToDeactivate: Integer;
    /// <summary>Sets gameLocal.numEntitiesToDeactivate</summary>
    procedure SetNumEntitiesToDeactivate(const AValue: Integer);
    /// <summary>gameLocal.sortTeamMasters</summary>
    procedure SetSortTeamMasters(const AValue: Boolean);
    /// <summary>gameLocal.sortPushers</summary>
    procedure SetSortPushers(const AValue: Boolean);
    /// <summary>gameLocal.world</summary>
    function GetWorldEntity: TD3Entity;
    /// <summary>Sets gameLocal.world</summary>
    procedure SetWorldEntity(const AEntity: TD3Entity);
    /// <summary>
    ///   idGameLocal::SortActiveEntityList: the physics team masters and then the entities that move a team with a
    ///   parametric body (the pushers) go to the front of the list of the entities that think, so that they move before
    ///   what they carry
    /// </summary>
    procedure SortActiveEntityList;
    /// <summary>gameLocal.entities: the entity of that number, nil if none</summary>
    property Entities[const ANumber: Integer]: TD3Entity read GetEntity;
    /// <summary>gameLocal.spawnIds: the serial number of the entity of that number; -1 if none was ever spawned there</summary>
    property SpawnIds[const ANumber: Integer]: Integer read GetSpawnId;
    /// <summary>gameLocal.num_entities</summary>
    property NumEntities: Integer read FNumEntities;
    /// <summary>gameLocal.firstFreeIndex</summary>
    property FirstFreeIndex: Integer read FFirstFreeIndex;
    /// <summary>gameLocal.spawnCount</summary>
    property SpawnCount: Integer read FSpawnCount write FSpawnCount;
    /// <summary>gameLocal.mapSpawnCount</summary>
    property MapSpawnCount: Integer read FMapSpawnCount;
    /// <summary>
    ///   The spawn count when the map was populated (its events served) and the player spawned: an entity with a
    ///   spawn id from this on was born later and is not in the map that a restore populates again (not in the
    ///   original, whose restore makes every object of the save)
    /// </summary>
    property RestorableSpawnCount: Integer read FRestorableSpawnCount;
    /// <summary>gameLocal.spawnedEntities</summary>
    property SpawnedEntities: TIdLinkList<TD3Entity> read FSpawnedEntities;
    /// <summary>gameLocal.activeEntities</summary>
    property ActiveEntities: TIdLinkList<TD3Entity> read FActiveEntities;
    /// <summary>The entities that stop thinking at the end of the frame</summary>
    property NumEntitiesToDeactivate: Integer read FNumEntitiesToDeactivate;
    /// <summary>gameLocal.inCinematic</summary>
    property InCinematic: Boolean read FInCinematic write FInCinematic;
    /// <summary>gameLocal.cinematicSkipTime: the player cannot skip before it</summary>
    property CinematicSkipTime: Integer read FCinematicSkipTime;
    /// <summary>gameLocal.cinematicStopTime: when the last cinematic ended (plus a frame)</summary>
    property CinematicStopTime: Integer read FCinematicStopTime;
    /// <summary>g_cinematicMaxSkipTime (600): the longest skip, in seconds</summary>
    property CinematicMaxSkipSeconds: Single read FCinematicMaxSkipSeconds write FCinematicMaxSkipSeconds;
    /// <summary>r_aspectRatio: 0 4:3 (the default), 1 16:9, 2 16:10</summary>
    property AspectRatio: Integer read FAspectRatio write FAspectRatio;
    /// <summary>gameLocal.sessionCommand: empty until something of the map asks the session for something</summary>
    property SessionCommand: AnsiString read FSessionCommand;
    /// <summary>gameLocal.time</summary>
    property Time: Integer read FTime;
    /// <summary>gameLocal.previousTime</summary>
    property PreviousTime: Integer read FPreviousTime;
    /// <summary>gameLocal.msec: the length of a frame in milliseconds (16)</summary>
    property Msec: Integer read FMsec write FMsec;
    /// <summary>gameLocal.framenum</summary>
    property FrameNum: Integer read FFrameNum;
    /// <summary>The map file that <c>SpawnMapEntities</c> reads; nil for none</summary>
    property MapSource: ID3MapSource read FMapSource write FMapSource;
    /// <summary>
    ///   gameLocal.mapFileName: the name of the map without extension (<c>maps/game/mars_city1</c>); the world
    ///   compiles <c>&lt;name&gt;.script</c>. Set it before the map is populated.
    /// </summary>
    property MapName: AnsiString read FMapName write FMapName;
    /// <summary>gameLocal.aasList; may be nil</summary>
    property AasMaps: ID3AasMaps read GetAasMaps;
    /// <summary>gameRenderWorld; may be nil</summary>
    property RenderWorld: ID3RenderWorld read FServices.RenderWorld;
    /// <summary>
    ///   The entity definitions the presentation made (the modelDefHandle of the entities); nil until the composition
    ///   root sets it (no overlay is then projected). Not owned
    /// </summary>
    property EntityRenderModels: ID3EntityRenderModels read FEntityRenderModels write FEntityRenderModels;
    /// <summary>The calls of ProjectDecal since the game was made (g_decals is on: all of them)</summary>
    property ProjectedDecals: Integer read FProjectedDecals;
    /// <summary>The overlays given to the render world since the game was made</summary>
    property ProjectedOverlays: Integer read FProjectedOverlays;
    /// <summary>
    ///   The damage effects (sounds, wounds, splats and decals of the impacts), made by the composition root over this
    ///   game as its <c>ID3DamageEffectGame</c>; nil: projectiles and hits leave no effect. Freed with the game
    /// </summary>
    property DamageEffects: ID3DamageEffects read FDamageEffects write FDamageEffects;
    /// <summary>The counts of the damage (hits, health, kills, splash); nil: nothing counts. Freed with the game</summary>
    property DamageStats: ID3DamageStats read FDamageStats write FDamageStats;
    /// <summary>
    ///   idGameLocal::RadiusDamage, made by the composition root over this game; nil: an explosion damages nobody
    ///   around it (only what it hit). Freed with the game
    /// </summary>
    property RadiusDamage: ID3RadiusDamage read FRadiusDamage write FRadiusDamage;
    /// <summary>The animations and the script of the player; nil (the default) leaves the player without them</summary>
    property PlayerAnimations: ID3PlayerAnimations read FPlayerAnimations write FPlayerAnimations;
    /// <summary>The cvars of the damage of the player; nil (the default): the defaults kept by the player</summary>
    property PlayerDamageCVars: ID3PlayerDamageCVars read FPlayerDamageCVars write FPlayerDamageCVars;
    /// <summary>
    ///   The guis of the hud of the local player (uiManager); nil (the default): the player has no hud. Set before
    ///   the player spawns; the engine owns them and they must outlive the game
    /// </summary>
    property HudGuis: ID3HudGuis read FHudGuis write FHudGuis;
    /// <summary>The cvars of the hud; nil (the default): g_showHud on, the other ones 0</summary>
    property HudCVars: ID3HudCVars read FHudCVars write FHudCVars;
    /// <summary>The declarations and the name of the player for the PDA; nil (the default): no PDA is found</summary>
    property PdaServices: ID3PlayerPdaServices read FPdaServices write FPdaServices;
    /// <summary>
    ///   The uiManager of the guis of the entities (renderEntity.gui); nil (the default): no entity has a gui and
    ///   setGuiParm does nothing. Set before the map spawns; the engine owns it and it must outlive the game
    /// </summary>
    property EntityGuis: ID3HudGuis read FEntityGuis write FEntityGuis;
    /// <summary>
    ///   The screen the view of the player draws over (the renderSystem of idPlayerView: the BFG vision); nil (the
    ///   default): nothing is drawn over the view. The engine owns it
    /// </summary>
    property ViewScreen: ID3ViewScreen read FViewScreen write FViewScreen;
    /// <summary>
    ///   idRenderWorld::GuiTrace of the render world, made by the composition root with the presentation; nil (the
    ///   default): the player never focuses a gui. Freed with the game
    /// </summary>
    property RenderGuiTrace: ID3RenderGuiTrace read FRenderGuiTrace write FRenderGuiTrace;
  end;

implementation

uses
  DelphiDoom.IdLib.Text.Strings, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Decal.Types,
  DelphiDoom.D3Render.Decals.Intf, DelphiDoom.IdLib.Math.Math, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.ViewFov,
  DelphiDoom.D3Game.DecalWinding, DelphiDoom.Geometry.TraceModel,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.EnemyLists, DelphiDoom.D3Game.GamePush;

const
  SSpawnCountOverflow = 'idGameLocal::RegisterEntity: spawn count overflow';
  SNoFreeEntities = 'no free entities';
  SSaveNoActiveEntity = 'idGameLocal::InitFromSaveGame: no entity %d for the active list';
  SNonEntityClass = 'Attempted to spawn non-entity class ''%s''';
  SUnknownClassname = 'Unknown classname ''%s''%s.';
  SClassNotFound = 'Could not spawn ''%s''.  Class ''%s'' not found%s.';
  SNoInstance = 'Could not spawn ''%s''. Instance could not be created%s.';
  SFunctionNotFound = 'Could not spawn ''%s''.  Script function ''%s'' not found%s.';
  SNothingToSpawn = '%s doesn''t include a spawnfunc or spawnclass%s.';
  SSpawningEntities = 'Spawning entities'#10;
  SNoMapFile = 'No mapfile present'#10;
  SNoEntities = '...no entities';
  SWorldProblem = 'Problem spawning world entity';
  SEntitiesSpawned = '...%d entities spawned, %d inhibited'#10#10;
  SProcessingEvents = '==== Processing events ===='#10;
  SLocationEntityClass = 'idLocationEntity';
  SLocationNotInArea = 'SpreadLocations: location ''%s'' is not in a valid area'#10;
  SLocationOverlaps = 'location entity ''%s'' overlaps ''%s''';
  SSpreadAreaOutOfRange = 'idGameLocal::SpreadLocations: areaNum >= gameRenderWorld->NumAreas()';
  SLocationAreaOutOfRange = 'idGameLocal::LocationForPoint: areaNum >= gameRenderWorld->NumAreas()';
  SMultipleEntities = 'Multiple entities named ''%s''';
  SBadEntityNumber = 'idGameLocal::RegisterEntity: bad spawn_entnum %d';
  SClassnameKey = 'classname';
  SRespawnBadNumber = 'idGameLocal::InitFromSaveGame: entity %d with spawn id %d cannot be spawned again';
  SRespawnTaken = 'idGameLocal::InitFromSaveGame: entity %d is born after the map and its number is taken';
  SRespawnFailed = 'idGameLocal::InitFromSaveGame: entity %d (spawn id %d) did not spawn again where it was saved';
  SNotACamera = 'Entity is not a camera';
  SBadFov = 'idGameLocal::CalcFov: bad result';
  SSkipTooLong = 'Exceeded maximum cinematic skip length.  Cinematic may be looping infinitely.';
  // Game_local.h: SEC2MS( 2.0f )
  D3_CINEMATIC_SKIP_DELAY = 2000;
  // the default of g_cinematicMaxSkipTime
  D3_CINEMATIC_MAX_SKIP_SECONDS = 600.0;

constructor TD3GameLocal.Create(const AServices: TD3GameServices; const AClasses: TD3ClassSystem);
begin
  inherited Create;
  FServices := AServices;
  FClasses := AClasses;
  if Assigned(FServices.Clip) then
    FServices.Clip.Entities := Self;
  FEntityHash := TIdHashIndex.Create;
  FSpawnArgs := TIdDict.Create;
  FSpawnedEntities := TIdLinkList<TD3Entity>.Create;
  FActiveEntities := TIdLinkList<TD3Entity>.Create;
  FObjects := TObjectList<TD3Class>.Create(True);
  FAIAlert := TD3AIAlert.Create;
  FEnemyLists := TD3EnemyLists.Create;
  FGamePush := TD3GamePush.Create(Self, Self);
  FMsec := 16;
  FCinematicMaxSkipSeconds := D3_CINEMATIC_MAX_SKIP_SECONDS;
  // idGameLocal::Clear
  FillChar(FSpawnIds, SizeOf(FSpawnIds), $FF);
  FEntityHash.Clear(1024, D3_MAX_GENTITIES);
  FSpawnCount := D3_INITIAL_SPAWN_COUNT;
  FRestorableSpawnCount := D3_INITIAL_SPAWN_COUNT;
end;

destructor TD3GameLocal.Destroy;
var
  LIndex: Integer;
begin
  // the entities take themselves out of the table as they are freed: nobody is listening any more
  FDisposing := True;
  FObjects.Free;
  // the push holds this game by its interfaces (not counted): it goes here, with the entities gone, not in the
  // finalization of the fields; the enemy lists go with it
  FGamePush := nil;
  FEnemyLists := nil;
  FDamageEffects := nil;
  FRadiusDamage := nil;
  FPlayerAnimations := nil;
  FPlayerDamageCVars := nil;
  FHudGuis := nil;
  FEntityGuis := nil;
  FViewScreen := nil;
  FRenderGuiTrace := nil;
  FHudCVars := nil;
  FPdaServices := nil;
  FDamageStats := nil;
  // the clip (not owned: it may outlive the game) must not keep an interface to a game that is gone
  if Assigned(FServices.Clip) then
    FServices.Clip.Entities := nil;
  FActiveEntities.Free;
  FSpawnedEntities.Free;
  FSpawnArgs.Free;
  FAIAlert.Free;
  FEntityHash.Free;
  for LIndex := Low(FPersistentPlayerInfo) to High(FPersistentPlayerInfo) do
    FPersistentPlayerInfo[LIndex].Free;
  inherited Destroy;
end;

function TD3GameLocal.QueryInterface(const AIID: TGUID; out AObj): HResult;
begin
  if GetInterface(AIID, AObj) then
    Result := 0
  else
    Result := E_NOINTERFACE;
end;

function TD3GameLocal._AddRef: Integer;
begin
  Result := -1;
end;

function TD3GameLocal._Release: Integer;
begin
  Result := -1;
end;

function TD3GameLocal.GetEntity(const ANumber: Integer): TD3Entity;
begin
  if (ANumber >= 0) and (ANumber < D3_MAX_GENTITIES) then
    Result := FEntities[ANumber]
  else
    Result := nil;
end;

function TD3GameLocal.GetSpawnId(const ANumber: Integer): Integer;
begin
  if (ANumber >= 0) and (ANumber < D3_MAX_GENTITIES) then
    Result := FSpawnIds[ANumber]
  else
    Result := -1;
end;

function TD3GameLocal.CreateObject(const AType: TD3TypeInfo): TD3Class;
begin
  Result := AType.CreateInstance;
  if Assigned(Result) then
    FObjects.Add(Result);
end;

procedure TD3GameLocal.CancelEvents(const AObject: TObject);
begin
  if not FDisposing then
    FObjects.Extract(TD3Class(AObject));
  if Assigned(FServices.EventCanceller) then
    FServices.EventCanceller.CancelEvents(AObject);
end;

procedure TD3GameLocal.Printf(const AText: AnsiString);
begin
  FServices.Printer.Printf(AText);
end;

procedure TD3GameLocal.Warning(const AText: AnsiString);
begin
  FServices.Printer.Warning(AText);
end;

procedure TD3GameLocal.Error(const AText: AnsiString);
begin
  FServices.Printer.Error(AText);
  raise ED3GameException.Create(string(AText));
end;

function TD3GameLocal.GetTime: Integer;
begin
  Result := FTime;
end;

function TD3GameLocal.GetPreviousTime: Integer;
begin
  Result := FPreviousTime;
end;

function TD3GameLocal.GetMapName: AnsiString;
begin
  Result := FMapName;
end;

function TD3GameLocal.GetLevelScripts: ID3LevelScripts;
begin
  Result := FServices.LevelScripts;
end;

procedure TD3GameLocal.SetSessionCommand(const ACommand: AnsiString);
begin
  FSessionCommand := ACommand;
end;

procedure TD3GameLocal.AllowNightmare;
begin
  if Assigned(FServices.NightmareCVar) then
    FServices.NightmareCVar.SetNightmare(True);
end;

function TD3GameLocal.GetWorldCVars: ID3WorldCVars;
begin
  Result := FServices.WorldCVars;
end;

function TD3GameLocal.GetEvents: TD3EntityEvents;
begin
  Result := FServices.Events;
end;

function TD3GameLocal.IsStartup: Boolean;
begin
  Result := FStartup;
end;

function TD3GameLocal.RandomFloat: Single;
begin
  Result := FRandom.RandomFloat;
end;

function TD3GameLocal.CRandomFloat: Single;
begin
  Result := FRandom.CRandomFloat;
end;

function ToGeoVector(const AVector: TIdVec3): TIdVec3;
begin
  Result := TIdVec3.Create(AVector.X, AVector.Y, AVector.Z);
end;

procedure TD3GameLocal.ProjectDecal(const AOrigin, ADir: TIdVec3; const ADepth: Single; const AParallel: Boolean;
  const ASize: Single; const AMaterial: AnsiString; const AAngle: Single);
var
  LAngle: Single;
  LDecals: ID3RenderDecals;
  LProjection: TD3DecalProjection;
begin
  // randomly rotate the decal winding (g_decals is on: the number is drawn with or without a render world)
  if AAngle <> 0 then
    LAngle := AAngle
  else
    LAngle := RandomFloat * ID_TWO_PI;
  Inc(FProjectedDecals);
  if not Supports(FServices.RenderWorld, ID3RenderDecals, LDecals) then
    Exit;
  LProjection := TD3DecalWinding.Decal(ToGeoVector(AOrigin), ToGeoVector(ADir), ADepth, AParallel, ASize, LAngle);
  LDecals.ProjectDecalOntoWorld(LProjection.Winding, LProjection.ProjectionOrigin, AParallel, LProjection.FadeDepth,
    AMaterial, FTime);
end;

procedure TD3GameLocal.ProjectOverlay(const AEntity: TD3Entity; const AOrigin, ADir: TIdVec3; const ASize: Single;
  const AMaterial: AnsiString);
var
  LModel: TD3EntityRenderModel;
  LDecals: ID3RenderDecals;
  LAxes: TD3OverlayAxes;
begin
  // make sure the entity has a valid model handle, and only do this on dynamic md5 models
  if not Assigned(AEntity) or not Assigned(FEntityRenderModels) or
    not FEntityRenderModels.FindEntityModel(AEntity.EntityNumber, LModel) or not LModel.Cached then
    Exit;
  LAxes := TD3DecalWinding.OverlayAxes(ToGeoVector(AOrigin), ToGeoVector(ADir), ASize, RandomFloat * ID_TWO_PI,
    LModel.Origin, LModel.Axis);
  if not Supports(FServices.RenderWorld, ID3RenderDecals, LDecals) then
    Exit;
  // project an overlay onto the model
  LDecals.ProjectOverlay(LModel.Handle, LAxes, AMaterial);
  Inc(FProjectedOverlays);
end;

function TD3GameLocal.GetDamageEffects: ID3DamageEffects;
begin
  Result := FDamageEffects;
end;

function TD3GameLocal.GetDamageStats: ID3DamageStats;
begin
  Result := FDamageStats;
end;

function TD3GameLocal.GetRadiusDamage: ID3RadiusDamage;
begin
  Result := FRadiusDamage;
end;

function TD3GameLocal.GetPlayerAnimations: ID3PlayerAnimations;
begin
  Result := FPlayerAnimations;
end;

function TD3GameLocal.GetPlayerDamageCVars: ID3PlayerDamageCVars;
begin
  Result := FPlayerDamageCVars;
end;

function TD3GameLocal.GetHudGuis: ID3HudGuis;
begin
  Result := FHudGuis;
end;

function TD3GameLocal.GetEntityGuis: ID3HudGuis;
begin
  Result := FEntityGuis;
end;

function TD3GameLocal.GetViewScreen: ID3ViewScreen;
begin
  Result := FViewScreen;
end;

function TD3GameLocal.GuiTrace(const AEntityNumber: Integer; const AStart, AEnd: TIdVec3): TD3GuiPoint;
var
  LModel: TD3EntityRenderModel;
  LHandle: Integer;
begin
  if not Assigned(FRenderGuiTrace) then
    Exit(TD3GuiPoint.Miss);
  // ent->GetModelDefHandle(): -1 for an entity the presentation gave no definition (the render world prints it)
  LHandle := -1;
  if Assigned(FEntityRenderModels) and FEntityRenderModels.FindEntityModel(AEntityNumber, LModel) then
    LHandle := LModel.Handle;
  Result := FRenderGuiTrace.GuiTrace(LHandle, ToGeoVector(AStart), ToGeoVector(AEnd));
end;

function TD3GameLocal.GetHudCVars: ID3HudCVars;
begin
  Result := FHudCVars;
end;

function TD3GameLocal.GetPdaServices: ID3PlayerPdaServices;
begin
  Result := FPdaServices;
end;

procedure TD3GameLocal.AlertAI(const AEntity: TD3Entity);
begin
  FAIAlert.Alert(Self, AEntity);
end;

function TD3GameLocal.GetAlertEntity: TD3Entity;
begin
  Result := FAIAlert.AlertEntity(Self);
end;

function TD3GameLocal.FindDamageDef(const AName: AnsiString): TIdDict;
begin
  Result := FindEntityDefDict(AName);
end;

function TD3GameLocal.TraceSplat(const AStart, AEnd: TIdVec3; const AHalfSize: Single): TIdVec3;
var
  LTraceModel: TTraceModel;
  LModel: TD3ClipModel;
  LResults: TCollisionTrace;
begin
  Result := AEnd;
  if not Assigned(FServices.Clip) then
    Exit;
  LTraceModel := TTraceModel.Create;
  try
    LTraceModel.SetupPolygon([TIdVec3.Create(0, AHalfSize, AHalfSize), TIdVec3.Create(0, AHalfSize, -AHalfSize),
      TIdVec3.Create(0, -AHalfSize, -AHalfSize), TIdVec3.Create(0, -AHalfSize, AHalfSize)]);
    LModel := TD3ClipModel.Create(FServices.Clip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
  try
    LResults := Default(TCollisionTrace);
    FServices.Clip.Translation(LResults, AStart, AEnd, LModel,
      TIdMat3.Identity, CONTENTS_SOLID, nil);
    Result := LResults.EndPos;
  finally
    LModel.Free;
  end;
end;

function TD3GameLocal.RandomInt(const AMax: Integer): Integer;
begin
  Result := FRandom.RandomInt(AMax);
end;

function TD3GameLocal.RandomPrefix(const ASpawnArgs: TIdDict; const APrefix: AnsiString): AnsiString;
begin
  Result := ASpawnArgs.RandomPrefix(APrefix, FRandom);
end;

procedure TD3GameLocal.BeginStartup;
begin
  FStartup := True;
end;

procedure TD3GameLocal.EndStartup;
begin
  FStartup := False;
end;

procedure TD3GameLocal.SetRandomSeed(const ASeed: Integer);
begin
  FRandom.SetSeed(ASeed);
end;

function TD3GameLocal.GetEntityByNumber(const ANumber: Integer): TD3Entity;
begin
  // while the game is being freed the entities stay in the table after they are gone
  if FDisposing then
    Result := nil
  else
    Result := GetEntity(ANumber);
end;

function TD3GameLocal.SpawnEntityClass(const AClassName: AnsiString; const AArgs: TIdDict): TD3Entity;
var
  LClass: TD3TypeInfo;
begin
  LClass := FClasses.GetClass(AClassName);
  if Assigned(LClass) then
    Result := SpawnEntityType(LClass, AArgs)
  else
    Result := nil;
end;

function TD3GameLocal.GetSpawnedEntities: TIdLinkList<TD3Entity>;
begin
  Result := FSpawnedEntities;
end;

function TD3GameLocal.GetEventQueue: ID3EventQueue;
begin
  Result := FServices.EventQueue;
end;

function TD3GameLocal.GetScriptFunctions: ID3ScriptFunctions;
begin
  Result := FServices.ScriptFunctions;
end;

function TD3GameLocal.GetSpawnFunctions: ID3SpawnFunctions;
begin
  Result := FServices.SpawnFunctions;
end;

function TD3GameLocal.GetSoundShaders: ID3SoundShaders;
begin
  Result := FServices.SoundShaders;
end;

function TD3GameLocal.GetSoundWorld: ID3SoundWorld;
begin
  Result := FServices.SoundWorld;
end;

function TD3GameLocal.IsMultiplayer: Boolean;
begin
  Result := Assigned(FServices.Settings) and FServices.Settings.GetIsMultiplayer;
end;

function TD3GameLocal.GetActorScripts: ID3ActorScripts;
begin
  Result := FServices.ActorScripts;
end;

function TD3GameLocal.FindAas(const AName: AnsiString): IAasNavigator;
begin
  if Assigned(FServices.AasMaps) then
    Result := FServices.AasMaps.Find(AName)
  else
    Result := nil;
end;

procedure TD3GameLocal.SetAasAreaState(const ABounds: TGeoBounds; const AAreaContents: Integer;
  const AClosed: Boolean);
begin
  if Assigned(FServices.AasMaps) then
    FServices.AasMaps.SetAreaState(ABounds, AAreaContents, AClosed);
end;

function TD3GameLocal.GetAasMaps: ID3AasMaps;
begin
  Result := FServices.AasMaps;
end;

function TD3GameLocal.HasPortals: Boolean;
begin
  Result := Assigned(FServices.RenderWorld);
end;

function TD3GameLocal.FindPortal(const AMins, AMaxs: TIdVec3): Integer;
begin
  if not Assigned(FServices.RenderWorld) then
    Exit(0);
  Result := FServices.RenderWorld.Portals.FindPortal(TGeoBounds.Make(TIdVec3.Create(AMins.X, AMins.Y, AMins.Z),
    TIdVec3.Create(AMaxs.X, AMaxs.Y, AMaxs.Z)));
end;

procedure TD3GameLocal.SetPortalState(const AHandle, ABlockingBits: Integer);
begin
  if Assigned(FServices.RenderWorld) then
    FServices.RenderWorld.Portals.SetPortalState(AHandle, ABlockingBits);
end;

function TD3GameLocal.GetPortalState(const AHandle: Integer): Integer;
begin
  if not Assigned(FServices.RenderWorld) then
    Exit(0);
  Result := FServices.RenderWorld.Portals.GetPortalState(AHandle);
end;

function TD3GameLocal.AreasAreConnected(const AArea1, AArea2, AConnection: Integer): Boolean;
begin
  Result := Assigned(FServices.RenderWorld) and
    FServices.RenderWorld.Portals.AreasAreConnected(AArea1, AArea2, AConnection);
end;

function TD3GameLocal.IsDormancyEnabled: Boolean;
begin
  Result := Assigned(FServices.Dormancy) and FServices.Dormancy.IsDormancyEnabled;
end;

function TD3GameLocal.HasPVS: Boolean;
begin
  Result := Assigned(FServices.Dormancy) and FServices.Dormancy.HasPVS;
end;

function TD3GameLocal.GetPVSAreas(const AMins, AMaxs: TIdVec3; var AAreas: TArray<Integer>;
  const AMaxAreas: Integer): Integer;
begin
  if not Assigned(FServices.Dormancy) then
    Exit(0);
  Result := FServices.Dormancy.GetPVSAreas(AMins, AMaxs, AAreas, AMaxAreas);
end;

function TD3GameLocal.InPlayerPVS(const AAreas: TArray<Integer>; const ACount: Integer): Boolean;
begin
  Result := Assigned(FServices.Dormancy) and FServices.Dormancy.InPlayerPVS(AAreas, ACount);
end;

function TD3GameLocal.InPlayerConnectedArea(const AAreas: TArray<Integer>; const ACount: Integer): Boolean;
begin
  Result := Assigned(FServices.Dormancy) and FServices.Dormancy.InPlayerConnectedArea(AAreas, ACount);
end;

procedure TD3GameLocal.InitDormancy;
begin
  if Assigned(FServices.Dormancy) then
    FServices.Dormancy.InitMap;
end;

procedure TD3GameLocal.SetupPlayerPVS;
var
  LNumber: Integer;
  LSource: TD3Entity;
  LAreas: TArray<TArray<Integer>>;
  LCount: Integer;
begin
  if not HasPVS then
    Exit;
  // idGameLocal::GetClientPVS: the areas of the camera of the cinematic, or of the player
  for LNumber := 0 to D3_MAX_CLIENTS - 1 do
  begin
    if not Assigned(FEntities[LNumber]) or not FEntities[LNumber].IsPlayer then
      Continue;
    LSource := FEntities[LNumber];
    if Assigned(FCamera) then
      LSource := FCamera;
    SetLength(LAreas, Length(LAreas) + 1);
    LCount := LSource.GetPVSAreas(LAreas[High(LAreas)]);
    SetLength(LAreas[High(LAreas)], LCount);
  end;
  FServices.Dormancy.SetupPlayerPVS(LAreas);
end;

procedure TD3GameLocal.FreePlayerPVS;
begin
  if Assigned(FServices.Dormancy) then
    FServices.Dormancy.FreePlayerPVS;
end;

function TD3GameLocal.PointInArea(const APoint: TIdVec3): Integer;
begin
  if not Assigned(FServices.RenderWorld) then
    Exit(-1);
  Result := FServices.RenderWorld.Areas.PointInArea(TIdVec3.Create(APoint.X, APoint.Y, APoint.Z));
end;

function TD3GameLocal.GetVacuumAreaNum: Integer;
begin
  Result := FVacuumAreaNum;
end;

procedure TD3GameLocal.SetVacuumAreaNum(const AAreaNum: Integer);
begin
  FVacuumAreaNum := AAreaNum;
end;

function TD3GameLocal.IsShuttingDown: Boolean;
begin
  Result := FDisposing or FClearing;
end;

function TD3GameLocal.GetScriptObjects: ID3ScriptObjects;
begin
  Result := FServices.ScriptObjects;
end;

function TD3GameLocal.GetScriptThreads: ID3ScriptThreads;
begin
  Result := FServices.ScriptThreads;
end;

function TD3GameLocal.GetLocalPlayer: TD3Entity;
begin
  Result := FEntities[0];
  if Assigned(Result) and (not Result.IsPlayer) then
    Result := nil;
end;

function TD3GameLocal.SpawnPlayer(const AClientNum: Integer): TD3Entity;
var
  LArgs: TIdDict;
  LSpot: TD3Entity;
  LOrigin: TIdVec3;
begin
  Printf(AnsiString(Format('SpawnPlayer: %d', [AClientNum])) + #10);
  LArgs := TIdDict.Create;
  try
    LArgs.SetInt('spawn_entnum', AClientNum);
    LArgs.SetValue('name', AnsiString(Format('player%d', [AClientNum + 1])));
    LArgs.SetValue('classname', 'player_doommarine');
    // idPlayer::RestorePersistantInfo copies the info over the spawn args in Init: here it is put in before the
    // keys of the entityDef, which do not replace them
    if Assigned(FPersistentPlayerInfo[AClientNum]) then
      LArgs.Copy(FPersistentPlayerInfo[AClientNum]);
    Result := nil;
    if (not SpawnEntityDef(LArgs, Result)) or (not Assigned(FEntities[AClientNum])) then
      Error(AnsiString(Format('Failed to spawn player as ''%s''', [string(LArgs.GetString('classname'))])));
    if not Result.IsPlayer then
      Error(AnsiString(Format('''%s'' spawned the player as a ''%s''.  Player spawnclass must be a subclass of idPlayer.',
        [string(LArgs.GetString('classname')), string(Result.GetClassname)])));
  finally
    LArgs.Free;
  end;

  // idPlayer::SelectInitialSpawnPoint
  LSpot := FindEntityUsingDef(nil, 'info_player_start');
  if not Assigned(LSpot) then
    Error('No info_player_start on map.' + #10);
  LSpot.PostEventMS(GetEvents.ActivateTargets, 0, [TD3Entity.EntityArg(Result)]);
  LOrigin := LSpot.GetPhysics.GetOrigin;
  // move up to make sure the player is at least an epsilon above the floor
  LOrigin.Z := LOrigin.Z + 4.0 + D3_CM_BOX_EPSILON;
  TD3Player(Result).SpawnToPoint(LOrigin, TIdRotationConversions.MatToAngles(LSpot.GetPhysics.GetAxis));
  FRestorableSpawnCount := FSpawnCount;
end;

function TD3GameLocal.GetPersistentPlayerInfo(const AClientNum: Integer): TIdDict;
var
  LEntity: TD3Entity;
begin
  if not Assigned(FPersistentPlayerInfo[AClientNum]) then
    FPersistentPlayerInfo[AClientNum] := TIdDict.Create;
  Result := FPersistentPlayerInfo[AClientNum];
  Result.Clear;
  LEntity := FEntities[AClientNum];
  if LEntity is TD3Player then
    TD3Player(LEntity).SavePersistantInfo(Result);
end;

procedure TD3GameLocal.SetPersistentPlayerInfo(const AClientNum: Integer; const AInfo: TIdDict);
begin
  if not Assigned(FPersistentPlayerInfo[AClientNum]) then
    FPersistentPlayerInfo[AClientNum] := TIdDict.Create;
  FPersistentPlayerInfo[AClientNum].Assign(AInfo);
end;

function TD3GameLocal.GetClip: TD3Clip;
begin
  Result := FServices.Clip;
end;

function TD3GameLocal.GetEntityNumber(const AEntity: TObject): Integer;
begin
  Result := TD3Entity(AEntity).EntityNumber;
end;

function TD3GameLocal.GetEntityName(const AEntity: TObject): AnsiString;
begin
  Result := TD3Entity(AEntity).GetName;
end;

function TD3GameLocal.GetPassOwner(const AEntity: TObject): TObject;
begin
  // the owner of the first clip model of the physics of the pass entity (nil if it has none)
  Result := nil;
  if TD3Entity(AEntity).GetPhysics.GetNumClipModels > 0 then
    Result := TD3Entity(AEntity).GetPhysics.GetClipModel.Owner;
end;

procedure TD3GameLocal.NewMap;
begin
  FStartup := True;
  FRandom.SetSeed(0);
  FAIAlert.Clear;
  FEnemyLists.Clear;
  FillChar(FEntities, SizeOf(FEntities), 0);
  FillChar(FSpawnIds, SizeOf(FSpawnIds), $FF);
  FSpawnCount := D3_INITIAL_SPAWN_COUNT;
  FRestorableSpawnCount := D3_INITIAL_SPAWN_COUNT;

  FSpawnedEntities.Clear;
  FActiveEntities.Clear;
  FNumEntitiesToDeactivate := 0;
  FSortTeamMasters := False;
  FSortPushers := False;
  FWorldEntity := nil;
  // if an info_vacuum is spawned, it will set this
  FVacuumAreaNum := -1;

  // always leave room for the max number of clients,
  // even if they aren't all used, so numbers inside that
  // range are NEVER anything but clients
  FNumEntities := D3_MAX_CLIENTS;
  FFirstFreeIndex := D3_MAX_CLIENTS;

  FPreviousTime := 0;
  FTime := 0;
  FFrameNum := 0;
  FNextGibTime := 0;
  FSessionCommand := '';

  FSpawnArgs.Clear;
  FInCinematic := False;
  FSkipCinematic := False;
  FCamera := nil;
  FCinematicSkipTime := 0;
  FCinematicStopTime := 0;
  FCinematicMaxSkipTime := 0;
  FEntityHash.Clear(1024, D3_MAX_GENTITIES);
end;

function TD3GameLocal.GetGibTime: Integer;
begin
  Result := FNextGibTime;
end;

procedure TD3GameLocal.SetGibTime(const ATime: Integer);
begin
  FNextGibTime := ATime;
end;

procedure TD3GameLocal.MapClear;
var
  LNumber: Integer;
begin
  // no script destructor runs when the map goes
  FClearing := True;
  FAIAlert.Clear;
  FEnemyLists.Clear;
  FLocationEntities := nil;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    // ~idEntity takes the entity out of the table and cancels its events
    RemoveEntity(LNumber);
    FSpawnIds[LNumber] := -1;
  end;
  FEntityHash.Clear(1024, D3_MAX_GENTITIES);
  FClearing := False;
  // idPVS::Shutdown (MapShutdown)
  if Assigned(FServices.Dormancy) then
    FServices.Dormancy.Shutdown;
  // clear the sound system (idGameLocal::LoadMap and MapShutdown)
  if Assigned(FServices.SoundWorld) then
    FServices.SoundWorld.ClearAllSoundEmitters;
end;

procedure TD3GameLocal.RegisterEntity(const AEntity: TD3Entity);
var
  LSpawnEntNum: Integer;
begin
  if FSpawnCount >= (1 shl (32 - D3_GENTITYNUM_BITS)) then
    Error(SSpawnCountOverflow);

  if not FSpawnArgs.GetInt('spawn_entnum', '0', LSpawnEntNum) then
  begin
    while Assigned(FEntities[FFirstFreeIndex]) and (FFirstFreeIndex < D3_ENTITYNUM_MAX_NORMAL) do
      Inc(FFirstFreeIndex);
    if FFirstFreeIndex >= D3_ENTITYNUM_MAX_NORMAL then
      Error(SNoFreeEntities);
    LSpawnEntNum := FFirstFreeIndex;
    Inc(FFirstFreeIndex);
  end;
  // the original writes outside its table for a number that is not one (a map is input)
  if (LSpawnEntNum < 0) or (LSpawnEntNum >= D3_MAX_GENTITIES) then
    Error(AnsiString(Format(SBadEntityNumber, [LSpawnEntNum])));

  FEntities[LSpawnEntNum] := AEntity;
  FSpawnIds[LSpawnEntNum] := FSpawnCount;
  Inc(FSpawnCount);
  AEntity.EntityNumber := LSpawnEntNum;
  AEntity.SpawnNode.AddToEnd(FSpawnedEntities);
  AEntity.SpawnArgs.TransferKeyValues(FSpawnArgs);

  if LSpawnEntNum >= FNumEntities then
    Inc(FNumEntities);

  if Assigned(FServices.EntityObserver) then
    FServices.EntityObserver.EntityRegistered(AEntity, LSpawnEntNum);
end;

procedure TD3GameLocal.UnregisterEntity(const AEntity: TD3Entity);
begin
  if FDisposing then
    Exit;
  // the original keeps a dangling pointer to a camera that is deleted while it is the view
  if AEntity = FCamera then
  begin
    FCamera := nil;
    FInCinematic := False;
  end;
  if (AEntity.EntityNumber <> D3_ENTITYNUM_NONE) and (FEntities[AEntity.EntityNumber] = AEntity) then
  begin
    if Assigned(FServices.EntityObserver) then
      FServices.EntityObserver.EntityUnregistered(AEntity.EntityNumber);
    AEntity.SpawnNode.Remove;
    FEntities[AEntity.EntityNumber] := nil;
    FSpawnIds[AEntity.EntityNumber] := -1;
    if (AEntity.EntityNumber >= D3_MAX_CLIENTS) and (AEntity.EntityNumber < FFirstFreeIndex) then
      FFirstFreeIndex := AEntity.EntityNumber;
    AEntity.EntityNumber := D3_ENTITYNUM_NONE;
  end;
end;

function TD3GameLocal.SpawnEntityType(const AClassDef: TD3TypeInfo; const AArgs: TIdDict): TD3Entity;
var
  LObject: TD3Class;
  LEntityType: TD3TypeInfo;
begin
  LEntityType := FClasses.GetClass(D3_ENTITY_CLASS_NAME);
  if (not Assigned(LEntityType)) or (not AClassDef.IsType(LEntityType)) then
    Error(AnsiString(Format(SNonEntityClass, [string(AClassDef.Name)])));

  if Assigned(AArgs) then
    FSpawnArgs.Assign(AArgs)
  else
    FSpawnArgs.Clear;
  LObject := CreateObject(AClassDef);
  if Assigned(LObject) then
    LObject.CallSpawn;
  FSpawnArgs.Clear;

  Result := TD3Entity(LObject);
end;

function TD3GameLocal.SpawnEntityDef(const AArgs: TIdDict; out AEntity: TD3Entity): Boolean;
var
  LClassname: AnsiString;
  LSpawn: AnsiString;
  LName: AnsiString;
  LError: AnsiString;
  LDef: ID3EntityDef;
  LClass: TD3TypeInfo;
  LObject: TD3Class;
  LEntityType: TD3TypeInfo;
begin
  AEntity := nil;
  Result := False;

  FSpawnArgs.Assign(AArgs);

  LError := '';
  if FSpawnArgs.GetString('name', '', LName) then
    LError := AnsiString(Format(' on ''%s''', [string(LName)]));

  FSpawnArgs.GetString('classname', '', LClassname);

  LDef := FindEntityDef(LClassname);
  if not Assigned(LDef) then
  begin
    Warning(AnsiString(Format(SUnknownClassname, [string(LClassname), string(LError)])));
    Exit;
  end;

  FSpawnArgs.SetDefaults(LDef.GetDict);

  // check if we should spawn a class object
  if FSpawnArgs.GetString('spawnclass', '', LSpawn) then
  begin
    LClass := FClasses.GetClass(LSpawn);
    if not Assigned(LClass) then
    begin
      Warning(AnsiString(Format(SClassNotFound, [string(LClassname), string(LSpawn), string(LError)])));
      Exit;
    end;

    LObject := CreateObject(LClass);
    if not Assigned(LObject) then
    begin
      Warning(AnsiString(Format(SNoInstance, [string(LClassname), string(LError)])));
      Exit;
    end;

    LObject.CallSpawn;

    LEntityType := FClasses.GetClass(D3_ENTITY_CLASS_NAME);
    if Assigned(LEntityType) and LObject.IsType(LEntityType) then
      AEntity := TD3Entity(LObject);

    Exit(True);
  end;

  // check if we should call a script function to spawn
  if FSpawnArgs.GetString('spawnfunc', '', LSpawn) then
  begin
    if not FServices.SpawnFunctions.StartSpawnFunction(LSpawn) then
    begin
      Warning(AnsiString(Format(SFunctionNotFound, [string(LClassname), string(LSpawn), string(LError)])));
      Exit;
    end;
    Exit(True);
  end;

  Warning(AnsiString(Format(SNothingToSpawn, [string(LClassname), string(LError)])));
end;

function TD3GameLocal.FindEntityDef(const AName: AnsiString): ID3EntityDef;
begin
  Result := nil;
  if FServices.Settings.GetIsMultiplayer then
    Result := FServices.EntityDefs.FindEntityDef(AName + '_mp');
  if not Assigned(Result) then
    Result := FServices.EntityDefs.FindEntityDef(AName);
end;

function TD3GameLocal.FindEntityDefDict(const AName: AnsiString): TIdDict;
var
  LDef: ID3EntityDef;
begin
  LDef := FindEntityDef(AName);
  if Assigned(LDef) then
    Result := LDef.GetDict
  else
    Result := nil;
end;

function TD3GameLocal.InhibitEntitySpawn(const ASpawnArgs: TIdDict): Boolean;
var
  LName: AnsiString;
  LSkill: Integer;
begin
  Result := False;
  LSkill := FServices.Settings.GetSkill;

  if FServices.Settings.GetIsMultiplayer then
    ASpawnArgs.GetBool('not_multiplayer', '0', Result)
  else if LSkill = 0 then
    ASpawnArgs.GetBool('not_easy', '0', Result)
  else if LSkill = 1 then
    ASpawnArgs.GetBool('not_medium', '0', Result)
  else
    ASpawnArgs.GetBool('not_hard', '0', Result);

  if LSkill = 3 then
  begin
    LName := ASpawnArgs.GetString('classname');
    if (TIdStrings.Icmp(LName, 'item_medkit') = 0) or (TIdStrings.Icmp(LName, 'item_medkit_small') = 0) then
      Result := True;
  end;

  if FServices.Settings.GetIsMultiplayer then
  begin
    LName := ASpawnArgs.GetString('classname');
    if (TIdStrings.Icmp(LName, 'weapon_bfg') = 0) or (TIdStrings.Icmp(LName, 'weapon_soulcube') = 0) then
      Result := True;
  end;
end;

procedure TD3GameLocal.SpawnMapEntities;
var
  LIndex: Integer;
  LNum: Integer;
  LInhibit: Integer;
  LNumEntities: Integer;
  LArgs: TIdDict;
  LEntity: TD3Entity;
  LWorld: TD3Entity;
begin
  Printf(SSpawningEntities);

  if not Assigned(FMapSource) then
  begin
    Printf(SNoMapFile);
    Exit;
  end;

  FServices.MapSteps.SetSkill(FServices.Settings.GetSkill);

  LNumEntities := FMapSource.GetNumEntities;
  if LNumEntities = 0 then
    Error(SNoEntities);

  LArgs := TIdDict.Create;
  try
    // the worldspawn is a special that performs any global setup needed by a level
    LArgs.Assign(FMapSource.GetEntityEpairs(0));
    LArgs.SetInt('spawn_entnum', D3_ENTITYNUM_WORLD);
    LWorld := nil;
    if SpawnEntityDef(LArgs, LEntity) then
      LWorld := FEntities[D3_ENTITYNUM_WORLD];
    if (not Assigned(LWorld)) or (not LWorld.IsType(FClasses.GetClass(D3_WORLDSPAWN_CLASS_NAME))) then
      Error(SWorldProblem);

    LNum := 1;
    LInhibit := 0;
    for LIndex := 1 to LNumEntities - 1 do
    begin
      LArgs.Assign(FMapSource.GetEntityEpairs(LIndex));
      if not InhibitEntitySpawn(LArgs) then
      begin
        // precache any media specified in the map entity
        FServices.MapSteps.CacheDictionaryMedia(LArgs);
        SpawnEntityDef(LArgs, LEntity);
        Inc(LNum);
      end
      else
        Inc(LInhibit);
    end;
  finally
    LArgs.Free;
  end;

  Printf(AnsiString(Format(SEntitiesSpawned, [LNum, LInhibit])));
end;

procedure TD3GameLocal.SpreadLocations;
var
  LNumAreas, LAreaNum, LIndex: Integer;
  LEntity: TD3Entity;
  LLocationType: TD3TypeInfo;
  LOrigin: TIdVec3;
begin
  FLocationEntities := nil;
  if not Assigned(FServices.RenderWorld) then
    Exit;
  LLocationType := FClasses.GetClass(SLocationEntityClass);
  if not Assigned(LLocationType) then
    Exit;
  // allocate the area table
  LNumAreas := FServices.RenderWorld.Areas.NumAreas;
  SetLength(FLocationEntities, LNumAreas);

  // for each location entity, make pointers from every area it touches
  LEntity := FSpawnedEntities.Next;
  while Assigned(LEntity) do
  begin
    if LEntity.IsType(LLocationType) then
    begin
      LOrigin := LEntity.SpawnArgs.GetVector('origin');
      LAreaNum := FServices.RenderWorld.Areas.PointInArea(TIdVec3.Create(LOrigin.X, LOrigin.Y, LOrigin.Z));
      if LAreaNum < 0 then
        Printf(AnsiString(Format(SLocationNotInArea, [string(LEntity.SpawnArgs.GetString('name'))])))
      else
      begin
        if LAreaNum >= LNumAreas then
          Error(SSpreadAreaOutOfRange);
        if Assigned(FLocationEntities[LAreaNum]) then
          Warning(AnsiString(Format(SLocationOverlaps, [string(LEntity.SpawnArgs.GetString('name')),
            string(FLocationEntities[LAreaNum].SpawnArgs.GetString('name'))])))
        else
        begin
          FLocationEntities[LAreaNum] := LEntity;
          // spread to all other connected areas
          for LIndex := 0 to LNumAreas - 1 do
            if (LIndex <> LAreaNum) and
              FServices.RenderWorld.Portals.AreasAreConnected(LAreaNum, LIndex, D3_PS_BLOCK_LOCATION) then
              FLocationEntities[LIndex] := LEntity;
        end;
      end;
    end;
    LEntity := LEntity.SpawnNode.Next;
  end;
end;

function TD3GameLocal.LocationForPoint(const APoint: TIdVec3): TD3Entity;
var
  LAreaNum: Integer;
begin
  // before SpreadLocations() has been called
  if Length(FLocationEntities) = 0 then
    Exit(nil);
  LAreaNum := FServices.RenderWorld.Areas.PointInArea(TIdVec3.Create(APoint.X, APoint.Y, APoint.Z));
  if LAreaNum < 0 then
    Exit(nil);
  if LAreaNum >= Length(FLocationEntities) then
    Error(SLocationAreaOutOfRange);
  Result := FLocationEntities[LAreaNum];
end;

procedure TD3GameLocal.MapPopulate;
begin
  if FServices.Settings.GetIsMultiplayer then
    FServices.MapSteps.SetSkipSpecular(False);
  // parse the key/value pairs and spawn entities
  SpawnMapEntities;

  // mark location entities in all connected areas
  FServices.MapSteps.SpreadLocations;
  SpreadLocations;

  // prepare the list of randomized initial spawn spots
  FServices.MapSteps.RandomizeInitialSpawns;

  // spawnCount - 1 is the number of entities spawned into the map, their indexes started at MAX_CLIENTS (included)
  // mapSpawnCount is used as the max index of map entities, it's the first index of non-map entities
  FMapSpawnCount := D3_MAX_CLIENTS + FSpawnCount - 1;

  // execute pending events before the very first game frame
  // this makes sure the map script main() function is called
  // before the physics are run so entities can bind correctly
  Printf(SProcessingEvents);
  FServices.MapSteps.ServiceEvents;
  // the entities that a restore over this map finds again (SpawnPlayer adds the player and what it spawns)
  FRestorableSpawnCount := FSpawnCount;
  // InitFromNewMap: the map is up, gamestate = GAMESTATE_ACTIVE
  FStartup := False;
end;

procedure TD3GameLocal.AddEntityToHash(const AName: AnsiString; const AEntity: TD3Entity);
begin
  if Assigned(FindEntity(AName)) then
    Error(AnsiString(Format(SMultipleEntities, [string(AName)])));
  FEntityHash.Add(FEntityHash.GenerateKey(AName, True), AEntity.EntityNumber);
end;

function TD3GameLocal.RemoveEntityFromHash(const AName: AnsiString; const AEntity: TD3Entity): Boolean;
var
  LHash: Integer;
  LIndex: Integer;
begin
  if FDisposing then
    Exit(False);
  LHash := FEntityHash.GenerateKey(AName, True);
  LIndex := FEntityHash.First(LHash);
  while LIndex <> -1 do
  begin
    if Assigned(FEntities[LIndex]) and (FEntities[LIndex] = AEntity) and
      (TIdStrings.Icmp(FEntities[LIndex].GetName, AName) = 0) then
    begin
      FEntityHash.Remove(LHash, LIndex);
      Exit(True);
    end;
    LIndex := FEntityHash.Next(LIndex);
  end;
  Result := False;
end;

function TD3GameLocal.FindEntity(const AName: AnsiString): TD3Entity;
var
  LHash: Integer;
  LIndex: Integer;
begin
  LHash := FEntityHash.GenerateKey(AName, True);
  LIndex := FEntityHash.First(LHash);
  while LIndex <> -1 do
  begin
    if Assigned(FEntities[LIndex]) and (TIdStrings.Icmp(FEntities[LIndex].GetName, AName) = 0) then
      Exit(FEntities[LIndex]);
    LIndex := FEntityHash.Next(LIndex);
  end;
  Result := nil;
end;

function TD3GameLocal.FindEntityUsingDef(const AFrom: TD3Entity; const AMatch: AnsiString): TD3Entity;
var
  LEntity: TD3Entity;
begin
  if not Assigned(AFrom) then
    LEntity := FSpawnedEntities.Next
  else
    LEntity := AFrom.SpawnNode.Next;

  while Assigned(LEntity) do
  begin
    if TIdStrings.Icmp(LEntity.GetEntityDefName, AMatch) = 0 then
      Exit(LEntity);
    LEntity := LEntity.SpawnNode.Next;
  end;
  Result := nil;
end;

procedure TD3GameLocal.RunFrameThink;
var
  LEntity: TD3Entity;
  LNext: TD3Entity;
begin
  // update the game time
  Inc(FFrameNum);
  FPreviousTime := FTime;
  Inc(FTime, FMsec);

  // create a merged pvs for all players
  SetupPlayerPVS;

  // sort the active entity list
  SortActiveEntityList;

  // let entities think
  if FInCinematic then
  begin
    LEntity := FActiveEntities.Next;
    while Assigned(LEntity) do
    begin
      if FServices.Settings.GetCinematicEnabled and not LEntity.Cinematic then
        LEntity.UpdatePhysicsTime(FTime)
      else
        LEntity.Think;
      LEntity := LEntity.ActiveNode.Next;
    end;
  end
  else
  begin
    LEntity := FActiveEntities.Next;
    while Assigned(LEntity) do
    begin
      LEntity.Think;
      LEntity := LEntity.ActiveNode.Next;
    end;
  end;

  // remove any entities that have stopped thinking
  if FNumEntitiesToDeactivate <> 0 then
  begin
    LEntity := FActiveEntities.Next;
    while Assigned(LEntity) do
    begin
      LNext := LEntity.ActiveNode.Next;
      if LEntity.ThinkFlags = 0 then
        LEntity.ActiveNode.Remove;
      LEntity := LNext;
    end;
    FNumEntitiesToDeactivate := 0;
  end;
end;

procedure TD3GameLocal.RunSingleFrame;
begin
  if Assigned(FServices.Clock) then
    FServices.Clock.SetTime(FTime + FMsec);
  try
    RunFrameThink;
    FServices.MapSteps.ServiceEvents;
  finally
    // free the player pvs
    FreePlayerPVS;
  end;
end;

procedure TD3GameLocal.RunFrame;
begin
  repeat
    RunSingleFrame;
    // a target_sessionCommand has forced a change of level
    if FSessionCommand <> '' then
      Break;
    // make sure we don't loop forever when skipping a cinematic
    if FSkipCinematic and (FTime > FCinematicMaxSkipTime) then
    begin
      Warning(SSkipTooLong);
      Break;
    end;
  until not ((FInCinematic or (FTime < FCinematicStopTime)) and FSkipCinematic);
  FSkipCinematic := False;
end;

procedure TD3GameLocal.RemoveForCinematic;
var
  LEntity: TD3Entity;
begin
  if not Assigned(FServices.Events) then
    Exit;
  LEntity := FSpawnedEntities.Next;
  while Assigned(LEntity) do
  begin
    // only the entities that aren't needed for cinematics and aren't dormant
    if not LEntity.Cinematic and not LEntity.IsDormant and LEntity.GoesForCinematic then
      LEntity.PostEventMS(FServices.Events.Remove, 0);
    LEntity := LEntity.SpawnNode.Next;
  end;
end;

procedure TD3GameLocal.SetCamera(const ACamera: TD3Entity);
var
  LPlayer: TD3Entity;
begin
  // the player may be gone while the game is being freed
  if FDisposing then
    Exit;
  if Assigned(ACamera) and not (ACamera is TD3Camera) then
    Error(SNotACamera);

  // this should fix going into a cinematic when dead (the original dereferences a missing player)
  LPlayer := GetLocalPlayer;
  if Assigned(LPlayer) and (LPlayer.Health <= 0) then
    Exit;

  FCamera := TD3Camera(ACamera);
  if Assigned(FCamera) then
  begin
    FInCinematic := True;

    if FSkipCinematic and FCamera.SpawnArgs.GetBool('disconnect') then
    begin
      FCamera.SpawnArgs.SetBool('disconnect', False);
      // the original queues the console command
      FSessionCommand := 'disconnect';
      FSkipCinematic := False;
      Exit;
    end;

    if FTime > FCinematicStopTime then
      FCinematicSkipTime := FTime + D3_CINEMATIC_SKIP_DELAY;

    // hide the player model
    if Assigned(LPlayer) then
      TD3Player(LPlayer).EnterCinematic;

    if not FCamera.SpawnArgs.GetBool('ignore_enemies') then
      RemoveForCinematic;
  end
  else
  begin
    FInCinematic := False;
    FCinematicStopTime := FTime + FMsec;

    if Assigned(LPlayer) then
      TD3Player(LPlayer).ExitCinematic;
  end;
end;

function TD3GameLocal.GetCamera: TD3Entity;
begin
  Result := FCamera;
end;

function TD3GameLocal.IsInCinematic: Boolean;
begin
  Result := FInCinematic;
end;

function TD3GameLocal.IsSkippingCinematic: Boolean;
begin
  Result := FSkipCinematic;
end;

function TD3GameLocal.GetFrameNum: Integer;
begin
  Result := FFrameNum;
end;

function TD3GameLocal.GetPlayerSkill: Integer;
begin
  Result := 1;
  if Assigned(FServices.Settings) then
    Result := FServices.Settings.GetSkill;
end;

function TD3GameLocal.GetUserInfoBool(const AClientNum: Integer; const AKey: AnsiString;
  const ADefault: Boolean): Boolean;
begin
  Result := ADefault;
  if Assigned(FServices.UserInfo) then
    Result := FServices.UserInfo.GetUserInfoBool(AClientNum, AKey);
end;

function TD3GameLocal.GetRenderWorld: ID3RenderWorld;
begin
  Result := FServices.RenderWorld;
end;

function TD3GameLocal.GetMsec: Integer;
begin
  Result := FMsec;
end;

procedure TD3GameLocal.CalcViewFov(const ABaseFov: Single; out AFovX, AFovY: Single);
begin
  if not TD3ViewFov.Calc(ABaseFov, FAspectRatio, AFovX, AFovY) then
    Error(SBadFov);
end;

function TD3GameLocal.SkipCinematic: Boolean;
var
  LMilliseconds: Single;
begin
  if Assigned(FCamera) then
  begin
    if FCamera.SpawnArgs.GetBool('disconnect') then
    begin
      FCamera.SpawnArgs.SetBool('disconnect', False);
      FSessionCommand := 'disconnect';
      FSkipCinematic := False;
      Exit(False);
    end;
    if FCamera.SpawnArgs.GetBool('instantSkip') then
    begin
      FCamera.Stop;
      Exit(False);
    end;
  end;

  if not FSkipCinematic then
  begin
    FSkipCinematic := True;
    // SEC2MS: idMath::FtoiFast rounds to the nearest
    LMilliseconds := FCinematicMaxSkipSeconds * D3_SEC2MS;
    FCinematicMaxSkipTime := FTime + Round(LMilliseconds);
  end;
  Result := True;
end;

function TD3GameLocal.RemoveEntity(const ANumber: Integer): Boolean;
var
  LEntity: TD3Entity;
begin
  LEntity := GetEntity(ANumber);
  Result := Assigned(LEntity);
  if Result then
    FObjects.Remove(LEntity);
end;

function TD3GameLocal.GetSaveState: TD3GameSaveState;
begin
  Result := Default(TD3GameSaveState);
  Result.FirstFreeIndex := FFirstFreeIndex;
  Result.NumEntities := FNumEntities;
  Result.NumEntitiesToDeactivate := FNumEntitiesToDeactivate;
  Result.SortPushers := FSortPushers;
  Result.SortTeamMasters := FSortTeamMasters;
  Result.RandomSeed := FRandom.GetSeed;
  Result.SessionCommand := FSessionCommand;
  Result.CinematicSkipTime := FCinematicSkipTime;
  Result.CinematicStopTime := FCinematicStopTime;
  Result.CinematicMaxSkipTime := FCinematicMaxSkipTime;
  Result.InCinematic := FInCinematic;
  Result.SkipCinematic := FSkipCinematic;
  Result.FrameNum := FFrameNum;
  Result.PreviousTime := FPreviousTime;
  Result.Time := FTime;
  Result.VacuumAreaNum := FVacuumAreaNum;
  Result.SpawnCount := FSpawnCount;
  Result.Camera := FCamera;
  Result.NextGibTime := FNextGibTime;
end;

procedure TD3GameLocal.RestoreSaveState(const AState: TD3GameSaveState);
begin
  FFirstFreeIndex := AState.FirstFreeIndex;
  FNumEntities := AState.NumEntities;
  FNumEntitiesToDeactivate := AState.NumEntitiesToDeactivate;
  FSortPushers := AState.SortPushers;
  FSortTeamMasters := AState.SortTeamMasters;
  FRandom.SetSeed(AState.RandomSeed);
  FSessionCommand := AState.SessionCommand;
  FCinematicSkipTime := AState.CinematicSkipTime;
  FCinematicStopTime := AState.CinematicStopTime;
  FCinematicMaxSkipTime := AState.CinematicMaxSkipTime;
  FInCinematic := AState.InCinematic;
  FSkipCinematic := AState.SkipCinematic;
  FFrameNum := AState.FrameNum;
  FPreviousTime := AState.PreviousTime;
  FTime := AState.Time;
  // the clock of the machine as after the frame of the save (TD3MapRunner.RunFrame sets it before the next one): an
  // event posted before that frame (a command of the console, a launch) starts from the time of the game, not from
  // the time of the map loaded again
  if Assigned(FServices.Clock) then
    FServices.Clock.SetTime(FTime);
  FVacuumAreaNum := AState.VacuumAreaNum;
  FSpawnCount := AState.SpawnCount;
  // the camera as the save has it: what SetCamera does to the player and the cinematic is in the save already
  if Assigned(AState.Camera) and not (AState.Camera is TD3Camera) then
    Error(SNotACamera);
  FCamera := TD3Camera(AState.Camera);
  FNextGibTime := AState.NextGibTime;
end;

function TD3GameLocal.RespawnForRestore(const AArgs: TIdDict; const AClassName: AnsiString; const ANumber,
  ASpawnId: Integer): TD3Entity;
var
  LArgs: TIdDict;
  LDefName: AnsiString;
begin
  if not Assigned(AArgs) then
    raise EArgumentNilException.Create('AArgs');
  // the numbers of the table and the spawn ids that RegisterEntity accepts
  if (ANumber < D3_MAX_CLIENTS) or (ANumber >= D3_ENTITYNUM_MAX_NORMAL) or (ASpawnId < D3_INITIAL_SPAWN_COUNT) or
    (ASpawnId >= (1 shl (32 - D3_GENTITYNUM_BITS))) then
    Error(AnsiString(Format(SRespawnBadNumber, [ANumber, ASpawnId])));
  if Assigned(FEntities[ANumber]) then
    Error(AnsiString(Format(SRespawnTaken, [ANumber])));
  LArgs := TIdDict.Create;
  try
    LArgs.Assign(AArgs);
    LArgs.SetInt('spawn_entnum', ANumber);
    FSpawnCount := ASpawnId;
    if not LArgs.GetString(SClassnameKey, '', LDefName) then
      Result := SpawnEntityClass(AClassName, LArgs)
    else if not SpawnEntityDef(LArgs, Result) then
      Result := nil;
  finally
    LArgs.Free;
  end;
  if (not Assigned(Result)) or (Result.EntityNumber <> ANumber) or (FSpawnIds[ANumber] <> ASpawnId) then
    Error(AnsiString(Format(SRespawnFailed, [ANumber, ASpawnId])));
end;

procedure TD3GameLocal.RestoreActiveEntities(const ANumbers: TArray<Integer>);
var
  LEntity: TD3Entity;
  LNumber: Integer;
begin
  while not FActiveEntities.IsListEmpty do
    FActiveEntities.Next.ActiveNode.Remove;
  for LNumber in ANumbers do
  begin
    LEntity := GetEntity(LNumber);
    if not Assigned(LEntity) then
      Error(AnsiString(Format(SSaveNoActiveEntity, [LNumber])));
    LEntity.ActiveNode.AddToEnd(FActiveEntities);
  end;
end;

function TD3GameLocal.FindEntityDefByIndex(const AIndex: Integer): ID3EntityDef;
begin
  Result := FServices.EntityDefs.FindEntityDefByIndex(AIndex);
end;

procedure TD3GameLocal.SetScriptEntity(const AName: AnsiString; const AEntityNumber: Integer);
begin
  FServices.ScriptNames.SetEntity(AName, AEntityNumber);
end;

function TD3GameLocal.GetActiveEntities: TIdLinkList<TD3Entity>;
begin
  Result := FActiveEntities;
end;

function TD3GameLocal.GetNumEntitiesToDeactivate: Integer;
begin
  Result := FNumEntitiesToDeactivate;
end;

procedure TD3GameLocal.SetNumEntitiesToDeactivate(const AValue: Integer);
begin
  FNumEntitiesToDeactivate := AValue;
end;

procedure TD3GameLocal.SetSortTeamMasters(const AValue: Boolean);
begin
  FSortTeamMasters := AValue;
end;

procedure TD3GameLocal.SetSortPushers(const AValue: Boolean);
begin
  FSortPushers := AValue;
end;

function TD3GameLocal.GetWorldEntity: TD3Entity;
begin
  Result := FWorldEntity;
end;

procedure TD3GameLocal.SetWorldEntity(const AEntity: TD3Entity);
begin
  FWorldEntity := AEntity;
end;

procedure TD3GameLocal.SortActiveEntityList;
var
  LEntity: TD3Entity;
  LNext: TD3Entity;
  LMaster: TD3Entity;
  LPart: TD3Entity;
begin
  // if the active entity list needs to be reordered to place physics team masters at the front
  if FSortTeamMasters then
  begin
    LEntity := FActiveEntities.Next;
    while Assigned(LEntity) do
    begin
      LNext := LEntity.ActiveNode.Next;
      LMaster := LEntity.GetTeamMaster;
      if Assigned(LMaster) and (LMaster = LEntity) then
      begin
        LEntity.ActiveNode.Remove;
        LEntity.ActiveNode.AddToFront(FActiveEntities);
      end;
      LEntity := LNext;
    end;
  end;

  // if the active entity list needs to be reordered to place pushers at the front (no body is an actor here: only the
  // second pass of the original)
  if FSortPushers then
  begin
    LEntity := FActiveEntities.Next;
    while Assigned(LEntity) do
    begin
      LNext := LEntity.ActiveNode.Next;
      LMaster := LEntity.GetTeamMaster;
      if (not Assigned(LMaster)) or (LMaster = LEntity) then
      begin
        // check if there is an entity on the team using parametric physics
        LPart := LEntity;
        while Assigned(LPart) do
        begin
          if LPart.GetPhysics.IsParametric then
            Break;
          LPart := LPart.GetNextTeamEntity;
        end;
        // if there is an entity on the team using parametric physics
        if Assigned(LPart) then
        begin
          LEntity.ActiveNode.Remove;
          LEntity.ActiveNode.AddToFront(FActiveEntities);
        end;
      end;
      LEntity := LNext;
    end;
  end;

  FSortTeamMasters := False;
  FSortPushers := False;
end;

end.
