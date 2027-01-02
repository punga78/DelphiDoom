{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - composition root of the game              }
{                                                                              }
{  Port of Doom 3 (id Software): the part of game\Game_local.cpp (Init,        }
{  Shutdown) that this game has, in its order: the decl folders of the game,   }
{  the script events, the classes of the entities, the default script.         }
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
unit DelphiDoom.D3Game.Composition;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Logging.Intf, DelphiDoom.Console.CVar.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Collision.Intf, DelphiDoom.Models.Static.MaterialInfo.Intf, DelphiDoom.DoomScript.Intf,
  DelphiDoom.DoomScript.Machine,
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Clip,
  DelphiDoom.D3Game.ScriptBridge, DelphiDoom.D3Game.ScriptHost, DelphiDoom.D3Game.ScriptWorld,
  DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.StaminaCVar.Intf, DelphiDoom.D3Game.AirCVar.Intf,
  DelphiDoom.D3Game.Aas.Intf,
  DelphiDoom.D3Game.CollisionModels.Intf, DelphiDoom.D3Game.FxDecls.Intf, DelphiDoom.D3Game.Animation,
  DelphiDoom.D3Game.Figures.Intf, DelphiDoom.D3Sound.Intf, DelphiDoom.D3Render.SurfaceCleanup.Intf,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Game.RenderModels.Intf, DelphiDoom.D3Game.RenderPresentation.Intf,
  DelphiDoom.D3Game.ProjectileStats.Intf, DelphiDoom.D3Game.FxRenderModels.Intf,
  DelphiDoom.D3Game.FxRenderModelStats.Intf, DelphiDoom.D3Game.TestUsercmds, DelphiDoom.D3Game.Usercmds.Intf, DelphiDoom.D3Game.DamageStats.Intf,
  DelphiDoom.D3Game.SmokeParticles, DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.D3Game.SmokeRunner,
  DelphiDoom.D3Game.GameSaveGame;

type
  /// <summary>
  ///   The only place of the game library that knows the concrete classes: builds, once, the machine of the scripts,
  ///   the clip, the classes of the entities, the game and the map runner, with the production adapters over the four
  ///   services of the engine it receives (files, log, declarations, cvars). One object serves one map after another.
  ///   <para>The declaration manager must be as <c>idDeclManagerLocal::Init</c> leaves it (standard types and the
  ///   folders of materials, skins and sounds); the types and folders of the game are registered here. Free this object
  ///   before the declarations and the cvar system are shut down: the destructor unloads the map.</para>
  /// </summary>
  TD3GameComposition = class
  strict private
    FCatalog: ICollisionMaterialCatalog;
    FMaterialInfo: IStaticMaterialInfo;
    FCollision: ICollisionModelManager;
    // the class references are for Attach, the interfaces keep the objects alive
    FScriptHost: TD3ScriptHost;
    FScriptHostRef: IDoomScriptHost;
    FScriptWorld: TD3ScriptWorld;
    FScriptWorldRef: IDoomScriptWorld;
    FMachine: TDoomScriptMachine;
    FEvents: TD3EntityEvents;
    FBridge: TD3ScriptBridge;
    FClip: TD3Clip;
    FClasses: TD3ClassSystem;
    FGravity: ID3GravityCVar;
    FStamina: ID3StaminaCVar;
    FAir: ID3AirCVar;
    FProjectileStats: ID3ProjectileStats;
    FDamageStats: ID3DamageStats;
    FCollisionModels: ID3CollisionModels;
    FFxDecls: ID3FxDecls;
    FFigures: ID3ArticulatedFigures;
    FGame: TD3GameLocal;
    // the class reference is for Attach and Detach, the interface keeps the object alive
    FAnimation: TD3Animation;
    FAnimationRef: IInterface;
    FRunner: ID3GameRunner;
    FCommands: ID3SessionCommandSource;
    FLoader: ID3MapLoader;
    FSoundWorld: ID3SoundWorld;
    FSurfaceCleanup: ID3SurfaceCleanup;
    FRenderMaterials: ID3RenderMaterials;
    FRenderModels: ID3RenderModels;
    FPresenter: ID3RenderPresentation;
    FFxRenderStats: ID3FxRenderModelStats;
    // the class reference is for the console command, the interface keeps the object alive
    FTestUsercmds: TD3TestUsercmds;
    FTestUsercmdsRef: ID3UsercmdSource;
    // the usercmds of the session (nil: the synthetic ones)
    FUsercmds: ID3UsercmdSource;
    // gameLocal.smokeParticles: only with the presentation (nil otherwise); freed after the game and the classes
    FSmoke: TD3SmokeParticles;
    FSmokeEmitter: ID3SmokeEmitter;
    FSmokeRunner: TD3SmokeRunner;
    procedure RegisterDecls(const ARegistry: IDeclRegistry);
    function CreateAasMaps(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog;
      const AEntityDefs: ID3EntityDefs): ID3AasMaps;
    procedure BuildGame(const AFiles: IIdLibFileSystem; const APrinter: ID3GamePrinter;
      const ALog: IIdLibLog; const AManager: IDeclManager; const ACVars: ICVarSystem);
    procedure DeclareClasses(const AFiles: IIdLibFileSystem);
    procedure CreateSmoke(const APrinter: ID3GamePrinter; const AManager: IDeclManager);
    procedure BuildRunner(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog; const ACollisionLog: ILog);
  public
    /// <summary>
    ///   <c>idGameLocal::Init</c>. The files are the ones of the game (maps, scripts), the log receives what the game
    ///   prints, <c>ACollisionLog</c> may be nil. Raises if the default script does not compile. With a sound world
    ///   (<c>gameSoundWorld</c>) the entities play in it and the listener is placed after every frame; without one
    ///   (nil) the entities keep only the state of their sounds. The render world finds its materials in the
    ///   declarations; with a cleanup of the surfaces (<c>TD3RenderModelFactory.CreateSurfaceCleanup</c>, given by
    ///   the engine) the surfaces of the .proc have their triangles and the frontend makes the light triangles and the
    ///   shadow volumes; without one (nil) it decides without geometry. With the render models of the MD5 meshes
    ///   (<c>ARenderModels</c>) the entities are presented to the render world after every frame (lights, models of
    ///   the .proc, posed MD5 meshes: <c>TD3RenderPresenter</c>); without (nil) the render world has only the map.
    ///   With a source of usercmds (<c>AUsercmds</c>: the usercmd generator of the session) the local player reads
    ///   it in every frame; without one (nil) he reads the synthetic usercmds of <c>TestUsercmds</c>.
    /// </summary>
    constructor Create(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog; const AManager: IDeclManager;
      const ACVars: ICVarSystem; const ACollisionLog: ILog = nil; const ASoundWorld: ID3SoundWorld = nil;
      const ASurfaceCleanup: ID3SurfaceCleanup = nil; const ARenderModels: ID3RenderModels = nil;
      const AUsercmds: ID3UsercmdSource = nil);
    destructor Destroy; override;
    /// <summary>The game</summary>
    property Game: TD3GameLocal read FGame;
    /// <summary>The machine of the scripts</summary>
    property Machine: TDoomScriptMachine read FMachine;
    /// <summary>
    ///   A save of the game (owned by the caller): the Save and Restore of the classes that are ported
    ///   (<c>TD3WorldSaveClasses</c>) over the classes of the entities, the machine of the scripts, the materials of
    ///   the collision by name
    /// </summary>
    function CreateSaveGame: TD3GameSaveGame;
    /// <summary>Loads a map (<c>maps/name</c>) and spawns the player of client 0; unloads it</summary>
    property Loader: ID3MapLoader read FLoader;
    /// <summary>Runs a frame of the game</summary>
    property Runner: ID3GameRunner read FRunner;
    /// <summary>What the game asks of the session after a frame</summary>
    property SessionCommands: ID3SessionCommandSource read FCommands;
    /// <summary>The materials of the frontend of the render world (on the declarations)</summary>
    property RenderMaterials: ID3RenderMaterials read FRenderMaterials;
    /// <summary>The presentation of the entities to the render world; nil without render models</summary>
    property Presenter: ID3RenderPresentation read FPresenter;
    /// <summary>The projectiles launched, exploded and fizzled since the creation</summary>
    property ProjectileStats: ID3ProjectileStats read FProjectileStats;
    /// <summary>
    ///   What the model and particle actions of the effects did to the render world; nil without render models
    /// </summary>
    property FxRenderStats: ID3FxRenderModelStats read FFxRenderStats;
    /// <summary>
    ///   The usercmd of the local player in every frame: a synthetic one, set by the command <c>testUsercmd</c> (the
    ///   usercmd generator of the session is not connected to the game); empty unless told otherwise
    /// </summary>
    property TestUsercmds: TD3TestUsercmds read FTestUsercmds;
    /// <summary>The hits, the health taken, the kills and the splash damages since the creation</summary>
    property DamageStats: ID3DamageStats read FDamageStats;
    /// <summary>gameLocal.smokeParticles; nil without render models</summary>
    property Smoke: TD3SmokeParticles read FSmoke;
    /// <summary>The runner of the smoke (its render entity and model); nil without render models</summary>
    property SmokeRunner: TD3SmokeRunner read FSmokeRunner;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Types, DelphiDoom.Decl.Base, DelphiDoom.MapFile.Factory, DelphiDoom.MapFile.Proc.Factory,
  DelphiDoom.D3Game.Fracture.Services,
  DelphiDoom.Collision.Factory, DelphiDoom.DoomScript.Factory, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.ScriptCVars.Intf, DelphiDoom.D3Game.SkillCVar.Intf,
  DelphiDoom.D3Game.NightmareCVar.Intf, DelphiDoom.D3Game.UserInfoCVars, DelphiDoom.D3Game.PlayerAnimations,
  DelphiDoom.D3Game.PlayerDamageCVars,
  DelphiDoom.D3Game.PlayerAnimation.Events,
  DelphiDoom.D3Game.ScriptClock.Intf, DelphiDoom.D3Game.CVars, DelphiDoom.D3Game.LogPrinter,
  DelphiDoom.D3Game.DeclEntityDefs, DelphiDoom.D3Game.MaterialCatalog, DelphiDoom.D3Game.LevelScripts,
  DelphiDoom.D3Game.MapSteps.Skill, DelphiDoom.D3Game.WorldClasses, DelphiDoom.D3Game.MapCollision,
  DelphiDoom.D3Game.MapScript, DelphiDoom.D3Game.MapRunner, DelphiDoom.D3Game.PlayerMapLoader,
  DelphiDoom.D3Game.EventCatalog, DelphiDoom.D3Game.SysWorldEvents, DelphiDoom.D3Game.StaticEntity,
  DelphiDoom.D3Game.Plat, DelphiDoom.D3Game.Elevator, DelphiDoom.D3Game.Item,
  DelphiDoom.D3Game.Mover.Periodic.Classes,
  DelphiDoom.D3Game.Target.Classes, DelphiDoom.D3Game.Light,
  DelphiDoom.D3Game.PathCorner, DelphiDoom.D3Game.LocationEntity, DelphiDoom.D3Game.Sound,
  DelphiDoom.D3Game.LocationSeparator, DelphiDoom.D3Game.VacuumSeparator, DelphiDoom.D3Game.VacuumEntity,
  DelphiDoom.D3Game.SplinePath, DelphiDoom.D3Game.Beam, DelphiDoom.D3Game.Item.Classes,
  DelphiDoom.D3Game.EntityFx, DelphiDoom.D3Game.Teleporter, DelphiDoom.D3Game.DeclFxDecls, DelphiDoom.D3Game.DeclFigures,
  DelphiDoom.D3Game.SysTraceEvents, DelphiDoom.D3Game.AFEntity.ClawFourFingers, DelphiDoom.D3Game.Trigger.Touch,
  DelphiDoom.D3Game.SysGameEvents, DelphiDoom.D3Game.DeclSoundShaders, DelphiDoom.D3Game.ScriptActors,
  DelphiDoom.D3Game.Target.SetInfluence, DelphiDoom.D3Game.FuncRadioChatter,
  DelphiDoom.D3Game.Target.FadeSoundClass, DelphiDoom.D3Game.Misc.Classes, DelphiDoom.D3Game.AFEntity.WithAttachedHead,
  DelphiDoom.D3Game.ForceField, DelphiDoom.D3Game.Debris, DelphiDoom.D3Game.Barrel, DelphiDoom.D3Game.ExplodingBarrel,
  DelphiDoom.D3Game.Entity.GuiEvents, DelphiDoom.D3Game.Entity.ThreadEvents, DelphiDoom.D3Game.Entity.KeyEvents,
  DelphiDoom.D3Game.Entity.PlaceEvents,
  DelphiDoom.D3Game.Entity.DormancyEvents, DelphiDoom.D3Game.Entity.FxEvents,
  DelphiDoom.D3Game.PVS, DelphiDoom.D3Game.PVS.Intf, DelphiDoom.D3Game.Dormancy,
  DelphiDoom.D3Game.DormancyCVar.Intf, DelphiDoom.D3Game.MapPvs,
  DelphiDoom.D3Game.FuncEmitter, DelphiDoom.D3Game.FuncSplat,
  DelphiDoom.D3Game.Moveable, DelphiDoom.D3Game.Item.Moveable, DelphiDoom.D3Game.Item.MoveablePda,
  DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.DamageEffects, DelphiDoom.D3Game.ProjectileStats, DelphiDoom.D3Game.Projectile.Classes,
  DelphiDoom.D3Game.DamageZoneStats, DelphiDoom.D3Game.RadiusDamage, DelphiDoom.D3Game.RenderModelTrace,
  DelphiDoom.D3Render.GuiTrace, DelphiDoom.D3Game.CombatLinkRunner,
  DelphiDoom.D3Game.CollisionModels, DelphiDoom.D3Game.RenderModelCollision,
  DelphiDoom.D3Game.StaticMaterialInfo, DelphiDoom.D3Game.Camera.Classes,
  DelphiDoom.D3Game.ModelDefParsers.Intf, DelphiDoom.D3Game.DeclModelDef, DelphiDoom.D3Game.Animated.Classes,
  DelphiDoom.D3Game.AI.Classes, DelphiDoom.D3Game.AasMaps, DelphiDoom.D3Game.DeveloperLog,
  DelphiDoom.MapFile.Aas.Intf, DelphiDoom.MapFile.Aas.Factory, DelphiDoom.Aas.D3.Intf, DelphiDoom.Aas.D3.Factory,
  DelphiDoom.D3Game.SoundListenerRunner, DelphiDoom.D3Game.RenderPresentRunner, DelphiDoom.D3Game.RenderPresenter,
  DelphiDoom.D3Render.Factory, DelphiDoom.D3Game.FxRenderModels, DelphiDoom.D3Game.Weapon.Classes,
  DelphiDoom.D3Game.UsercmdRunner, DelphiDoom.Decl.Particle.Generator, DelphiDoom.D3Game.SmokeEmitter,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.PlayerStart, DelphiDoom.D3Game.Player.TeleportEvents,
  DelphiDoom.D3Game.MapChange, DelphiDoom.D3Game.HudCVars, DelphiDoom.D3Game.PlayerHudRunner,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.SaveClassTable,
  DelphiDoom.D3Game.WorldSaveClasses, DelphiDoom.D3Game.Player.PdaEvents, DelphiDoom.D3Game.PlayerPdaServices,
  DelphiDoom.D3Game.SecurityCamera;

const
  // SCRIPT_DEFAULT of Game_local.h
  SDefaultScript = 'script/doom_main.script';
  SPlayerStartClass = 'idPlayerStart';
  // EV_TeleportStage of Misc.cpp (defined by TD3EventCatalog)
  STeleportStageEvent = '<TeleportStage>';
  // EV_Player_ExitTeleporter of Player.cpp (defined by TD3PlayerTeleportEvents)
  SExitTeleporterEvent = 'exitTeleporter';
  SPlayerClass = 'idPlayer';
  SEntityClass = 'idEntity';

constructor TD3GameComposition.Create(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog;
  const AManager: IDeclManager; const ACVars: ICVarSystem; const ACollisionLog: ILog;
  const ASoundWorld: ID3SoundWorld; const ASurfaceCleanup: ID3SurfaceCleanup; const ARenderModels: ID3RenderModels;
  const AUsercmds: ID3UsercmdSource);
var
  LPrinter: ID3GamePrinter;
begin
  inherited Create;
  FUsercmds := AUsercmds;
  FSoundWorld := ASoundWorld;
  FSurfaceCleanup := ASurfaceCleanup;
  FRenderModels := ARenderModels;
  // the declarations of the models are made when the folders are read: their reader comes first
  FAnimation := TD3Animation.Create(AManager, AFiles, ALog);
  FAnimationRef := FAnimation as IInterface;
  RegisterDecls(AManager.GetRegistry);
  LPrinter := TD3GameLogPrinter.Create(ALog);

  // the manager of the collision asks the catalog for _tracemodel at once
  FCatalog := TD3MaterialCatalog.Create(AManager);
  FCollision := TCollisionFactory.CreateManager(FCatalog, ACollisionLog);

  FMaterialInfo := TD3StaticMaterialInfo.Create(AManager);
  FCollisionModels := TD3CollisionModels.Create(FCollision, AFiles,
    TD3RenderModelCollision.Create(AFiles, FCatalog, FMaterialInfo, ALog, ACollisionLog));
  BuildGame(AFiles, LPrinter, ALog, AManager, ACVars);
  DeclareClasses(AFiles);
  // what the program has now is what a restart after a map goes back to
  FMachine.ScriptProgram.Startup(SDefaultScript);
  BuildRunner(AFiles, ALog, ACollisionLog);
end;

destructor TD3GameComposition.Destroy;
begin
  if Assigned(FLoader) then
    FLoader.UnloadMap;
  // the runner goes before the game
  FLoader := nil;
  FRunner := nil;
  FCommands := nil;
  // the presenter has given its definitions back in UnloadMap; the runner held it too, the last reference goes here,
  // before the game it reads
  FPresenter := nil;
  FRenderModels := nil;
  // the counters of the effects are the adapter that holds the render world of the game; the factory of idEntityFx
  // keeps the other reference until the classes go
  FFxRenderStats := nil;
  // the trace of the combat models holds the render world and the catalog
  if Assigned(FClip) then
    FClip.RenderModels := nil;
  // the host and the world keep a bare pointer to the game
  if Assigned(FScriptHost) then
    FScriptHost.Attach(nil);
  if Assigned(FScriptWorld) then
    FScriptWorld.Attach(nil);
  FSmokeRunner := nil;
  FSmokeEmitter := nil;
  // the handlers of the events and the factories of the classes capture interfaces of the game and of the bridge,
  // which are not reference counted, and the machine (freed last) holds the handlers too: all of them go here, while
  // the game and the bridge are alive
  if Assigned(FBridge) then
    FBridge.UnbindClasses;
  if Assigned(FClasses) then
    FClasses.ReleaseHandlers;
  FGame.Free;
  FClasses.Free;
  // the projectiles and their factories held the emitter, which reads the smoke
  FreeAndNil(FSmoke);
  FBridge.Free;
  FEvents.Free;
  // the declaration manager keeps the object: what it holds is released here
  if Assigned(FAnimation) then
    FAnimation.Detach;
  FClip.Free;
  // the models point to the materials of the catalog: the manager goes first (the loader of the models holds it too)
  FCollisionModels := nil;
  FCollision := nil;
  FMaterialInfo := nil;
  FCatalog := nil;
  FMachine.Free;
  FScriptWorldRef := nil;
  FScriptHostRef := nil;
  inherited Destroy;
end;

function TD3GameComposition.CreateSaveGame: TD3GameSaveGame;
var
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
  LCatalog: ICollisionMaterialCatalog;
begin
  LTable := TD3SaveClassTable.Create(FClasses);
  LClasses := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  LCatalog := FCatalog;
  Result := TD3GameSaveGame.Create(FGame, LClasses, FMachine,
    function(const AName: AnsiString): TCollisionMaterial
    begin
      Result := LCatalog.FindMaterial(string(AName));
    end);
end;

procedure TD3GameComposition.RegisterDecls(const ARegistry: IDeclRegistry);
var
  LParsers: ID3ModelDefParsers;
begin
  // idGameLocal::Init: the types before the folders, the folders are read at once; the export declarations are
  // skipped by the reader of the files
  LParsers := FAnimation;
  ARegistry.RegisterDeclType('model', DECL_MODELDEF,
    function: IDecl
    begin
      Result := TD3DeclModelDef.Create(LParsers);
    end);
  ARegistry.RegisterDeclType('export', DECL_MODELEXPORT,
    function: IDecl
    begin
      Result := TDecl.Create;
    end);
  ARegistry.RegisterDeclFolder('def', '.def', DECL_ENTITYDEF);
  ARegistry.RegisterDeclFolder('fx', '.fx', DECL_FX);
  ARegistry.RegisterDeclFolder('particles', '.prt', DECL_PARTICLE);
  ARegistry.RegisterDeclFolder('af', '.af', DECL_AF);
  ARegistry.RegisterDeclFolder('newpdas', '.pda', DECL_PDA);
end;

function TD3GameComposition.CreateAasMaps(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog;
  const AEntityDefs: ID3EntityDefs): ID3AasMaps;
var
  LReader: IAasFileReader;
  LLog: IIdLibLog;
begin
  LReader := TAasFileFactory.CreateReader(AFiles, ALog);
  LLog := TD3DeveloperLog.Create(ALog);
  Result := TD3AasMaps.Create(AEntityDefs,
    function: IAasMapNavigator
    begin
      Result := TAasNavigationFactory.CreateNavigator(LReader, LLog);
    end);
end;

procedure TD3GameComposition.BuildGame(const AFiles: IIdLibFileSystem; const APrinter: ID3GamePrinter;
  const ALog: IIdLibLog; const AManager: IDeclManager; const ACVars: ICVarSystem);
var
  LCVars: TD3GameCVars;
  LPvs: ID3PVS;
  LSettings: ID3GameSettings;
  LScriptCVars: ID3ScriptCVars;
  LWorldCVars: ID3WorldCVars;
  LSkillCVar: ID3SkillCVar;
  LServices: TD3GameServices;
begin
  LCVars := TD3GameCVars.Create(ACVars);
  LSettings := LCVars;
  LScriptCVars := LCVars;
  LWorldCVars := LCVars;
  LSkillCVar := LCVars;
  FGravity := LCVars;
  FStamina := LCVars;
  FAir := LCVars;

  // the machine is built before the game
  FScriptHost := TD3ScriptHost.Create(LScriptCVars, APrinter);
  FScriptHostRef := FScriptHost;
  FScriptWorld := TD3ScriptWorld.Create(APrinter);
  FScriptWorldRef := FScriptWorld;
  FMachine := TDoomScriptFactory.CreateMachine(FScriptHostRef, FScriptWorldRef, ALog, AFiles);

  FEvents := TD3EntityEvents.Create(FMachine.Events);
  // the events of the classes that are not ported too, before the class system sizes its tables
  TD3EventCatalog.Define(FMachine.Events);
  FBridge := TD3ScriptBridge.Create(FMachine);
  FClip := TD3Clip.Create(FCollision, nil, APrinter);
  FClip.CollisionModels := FCollisionModels;
  FAnimation.Attach(FMachine);

  LServices := Default(TD3GameServices);
  LServices.Printer := APrinter;
  LServices.EntityDefs := TD3DeclEntityDefs.Create(AManager);
  LServices.SpawnFunctions := FBridge;
  LServices.ScriptNames := FBridge;
  LServices.Settings := LSettings;
  LServices.MapSteps := TD3SkillMapSteps.Create(FBridge, LSkillCVar);
  LServices.EventCanceller := FBridge;
  LServices.EntityObserver := FBridge;
  LServices.Events := FEvents;
  LServices.EventQueue := FBridge;
  LServices.ScriptFunctions := FBridge;
  LServices.ScriptThreads := FBridge;
  LServices.ScriptObjects := FBridge;
  LServices.ActorScripts := TD3ScriptActors.Create(FMachine);
  LServices.Clip := FClip;
  LServices.LevelScripts := TD3LevelScripts.Create(AFiles, FMachine.ScriptProgram);
  LServices.WorldCVars := LWorldCVars;
  LServices.NightmareCVar := LCVars;
  LServices.SoundShaders := TD3DeclSoundShaders.Create(AManager);
  LServices.SoundWorld := FSoundWorld;
  LServices.Clock := FScriptHost;
  LServices.AasMaps := CreateAasMaps(AFiles, ALog, LServices.EntityDefs);
  // gameRenderWorld: areas and portals of the map, the frontend on the materials of the declarations, no drawing
  // (renderSystem->AllocRenderWorld)
  FRenderMaterials := TD3RenderFactory.CreateDeclMaterials(AManager);
  LServices.RenderWorld := TD3RenderFactory.CreateWorld(AFiles, ALog, FRenderMaterials, FSurfaceCleanup);
  // gameLocal.pvs: made when a map is loaded, one for the dormancy and for the questions of the AIs
  LPvs := TD3PVS.Create(LServices.RenderWorld, APrinter);
  LServices.Dormancy := TD3GameDormancy.Create(LPvs, LCVars);
  LServices.MapPvs := TD3MapPvs.Create(LPvs);
  // gameLocal.userInfo[ 0 ]: the cvars CVAR_USERINFO of the single player
  LServices.UserInfo := TD3UserInfoCVars.Create(ACVars);
  FFxDecls := TD3DeclFxDecls.Create(AManager);
  FFigures := TD3DeclArticulatedFigures.Create(AManager);

  FClasses := TD3ClassSystem.Create(APrinter, FMachine.Events, FBridge);
  FGame := TD3GameLocal.Create(LServices, FClasses);
  FBridge.Attach(FGame);
  FScriptHost.Attach(FGame);
  FScriptWorld.Attach(FGame);
  // the animator and the script of the player, with g_playerScript (of this port) on
  FGame.PlayerAnimations := TD3PlayerAnimations.Create(ACVars, FAnimation, FGame);
  FGame.PlayerDamageCVars := TD3PlayerDamageCVars.Create(ACVars);
  // g_showHud and g_showProjectilePct; the guis of the hud are the engine's (TD3GameLocal.HudGuis)
  FGame.HudCVars := TD3HudCVars.Create(ACVars);
  // the PDA of the player: its declarations and ui_name
  FGame.PdaServices := TD3PlayerPdaServices.Create(AManager, ACVars);
  CreateSmoke(APrinter, AManager);
  // the handlers that act on the game first: the neutral ones go to what is left
  TD3SysGameEvents.Declare(FMachine, FGame);
  TD3SysTraceEvents.Declare(FMachine, FGame);
  TD3SysWorldEvents.Declare(FMachine);
end;

procedure TD3GameComposition.CreateSmoke(const APrinter: ID3GamePrinter; const AManager: IDeclManager);
var
  LGame: TD3GameLocal;
  LPrinter: ID3GamePrinter;
begin
  // only with the presentation: tests, rigs and golden without it do not look up the particles of the smoke
  if not Assigned(FRenderModels) or not Assigned(FGame.RenderWorld) then
    Exit;
  LGame := FGame;
  LPrinter := APrinter;
  FSmoke := TD3SmokeParticles.Create(TParticleGenerator.Create,
    function: Integer
    begin
      Result := LGame.GetTime;
    end,
    procedure(AText: AnsiString)
    begin
      LPrinter.Printf(AText);
    end);
  FSmokeEmitter := TD3SmokeEmitter.Create(AManager, FSmoke);
end;

procedure TD3GameComposition.DeclareClasses(const AFiles: IIdLibFileSystem);
var
  LGame: TD3GameLocal;
  LFxRenderModels: ID3FxRenderModels;
  LFractureServices: TD3FractureServices;
  LTeleportStage: TDoomScriptEventDef;
  LExitTeleporter: TDoomScriptEventDef;
begin
  TD3WorldClasses.Declare(FClasses, FEvents, FGame, FGravity, FStamina, FAir);
  TD3StaticEntity.Declare(FClasses, FEvents, FGame);
  TD3FuncEmitter.Declare(FClasses, FEvents, FGame);
  TD3FuncSplat.Declare(FClasses, FMachine.Events, FGame);
  TD3TargetClasses.Declare(FClasses, FEvents, FGame);
  TD3Light.Declare(FClasses, FEvents, FMachine.Events, FGame);
  TD3Plat.Declare(FClasses, FEvents, FMachine.Events, FGame);
  TD3Elevator.Declare(FClasses, FEvents, FMachine.Events, FGame);
  TD3Item.Declare(FClasses, FEvents, FMachine.Events, FGame);
  TD3ItemClasses.Declare(FClasses, FEvents, FMachine.Events, FGame);
  TD3Moveable.Declare(FClasses, FEvents, FMachine.Events, FGame, FGravity, FCollisionModels);
  TD3MoveableItem.Declare(FClasses, FMachine.Events, FGame, FGravity, FCollisionModels, FSmokeEmitter);
  TD3MoveablePdaItem.Declare(FClasses, FMachine.Events, FGame, FGravity, FCollisionModels, FSmokeEmitter);
  FProjectileStats := TD3ProjectileStats.Create;
  TD3Projectile.Declare(FClasses, FEvents, FMachine.Events, FGame, FGravity, FProjectileStats, FSmokeEmitter);
  TD3ProjectileClasses.Declare(FClasses, FMachine.Events, FGame, FGravity, FProjectileStats, FSmokeEmitter,
    FGame.RenderWorld);
  // the damage effects of the projectiles and the hits, over the game
  FGame.DamageEffects := TD3DamageEffects.Create(FGame);
  // with the counts of the heads and of the damage zones (ID3HeadStats, ID3DamageZoneStats on the same object)
  FDamageStats := TD3DamageZoneStats.Create;
  FGame.DamageStats := FDamageStats;
  // the splash damage; no idRenderWorld::FastWorldTrace is ported: nothing blocks its push
  FGame.RadiusDamage := TD3RadiusDamage.Create(FGame, FGame);
  TD3MoverPeriodicClasses.Declare(FClasses, FEvents, FMachine.Events, FGame, FGravity);
  TD3PathCorner.Declare(FClasses, FMachine.Events, FGame);
  TD3LocationEntity.Declare(FClasses, FGame);
  TD3LocationSeparator.Declare(FClasses, FGame);
  TD3VacuumSeparator.Declare(FClasses, FEvents, FGame);
  TD3VacuumEntity.Declare(FClasses, FGame);
  TD3SplinePath.Declare(FClasses, FGame);
  TD3Beam.Declare(FClasses, FEvents, FGame);
  // the model and particle actions of the effects are entity definitions of the render world, when the entities are
  // presented to it
  LFxRenderModels := nil;
  if Assigned(FRenderModels) and Assigned(FGame.RenderWorld) then
  begin
    LFxRenderModels := TD3FxRenderModels.Create(FGame.RenderWorld);
    FFxRenderStats := LFxRenderModels as ID3FxRenderModelStats;
  end;
  TD3EntityFx.Declare(FClasses, FEvents, FGame, FFxDecls, LFxRenderModels);
  TD3Sound.Declare(FClasses, FEvents, FMachine.Events, FGame);
  TD3CameraClasses.Declare(FClasses, FEvents, FMachine.Events, FGame, AFiles);
  TD3AnimatedClasses.Declare(FClasses, FEvents, FMachine.Events, FGame, FAnimation, FFigures, FGravity);
  TD3AIClasses.Declare(FClasses, FEvents, FGame, FMachine.Events, FAnimation, FGravity, FFigures,
    FSmokeEmitter);
  // idWeapon, under idAnimatedEntity, and the weapon events of idPlayer
  TD3WeaponClasses.Declare(FClasses, FMachine.Events, FGame, FAnimation, FSmokeEmitter);
  // the animation events of idActor that the script of the player calls on itself
  TD3PlayerAnimationEvents.Declare(FClasses.GetClass(SPlayerClass), FMachine.Events, FGame);
  // exitTeleporter of idPlayer
  TD3PlayerTeleportEvents.Declare(FClasses.GetClass(SPlayerClass), FMachine.Events);
  // openPDA and inPDA of idPlayer
  TD3PlayerPdaEvents.Declare(FClasses.GetClass(SPlayerClass), FMachine.Events, FGame);
  // idPlayerStart: where the player starts, and where it is teleported when it is activated (declared here, after
  // the classes of WorldClasses, so that the numbers of the types of the golden files stay)
  LGame := FGame;
  LTeleportStage := FMachine.Events.FindEvent(STeleportStageEvent);
  LExitTeleporter := FMachine.Events.FindEvent(SExitTeleporterEvent);
  TD3PlayerStart.DeclareEvents(FClasses.Declare(SPlayerStartClass, SEntityClass,
    function: TD3Class
    begin
      Result := TD3PlayerStart.Create(LGame, LGame, LTeleportStage, LExitTeleporter);
    end, TD3PlayerStart.SpawnClass), FEvents, LTeleportStage);
  // the influences and the radio chatter (#255), declared last so that the numbers of the types above stay
  TD3TargetSetInfluence.Declare(FClasses, FEvents, FMachine.Events, FGame);
  TD3FuncRadioChatter.Declare(FClasses, FEvents, FMachine.Events, FGame);
  // the fade of the sound classes (#255), last for the same reason
  TD3TargetFadeSoundClass.Declare(FClasses, FEvents, FMachine.Events, FGame);
  // the classes that warned on mc_underground (#255), last for the same reason
  LFractureServices.Gravity := FGravity;
  LFractureServices.RenderModels := LFxRenderModels;
  LFractureServices.Materials := FCatalog;
  LFractureServices.MaterialInfo := FMaterialInfo;
  TD3MiscClasses.Declare(FClasses, FEvents, FMachine.Events, FGame, FSmokeEmitter, LFractureServices);
  TD3AFEntityWithAttachedHead.Declare(FClasses, FEvents, FGame, FAnimation, FFigures, FGravity);
  TD3ForceField.Declare(FClasses, FEvents, FMachine.Events, FGame);
  // the barrels of mc_underground and their debris (#255), last for the same reason
  TD3Debris.Declare(FClasses, FMachine.Events, FGame, FGravity, FCollisionModels, FSmokeEmitter);
  TD3Barrel.Declare(FClasses, FMachine.Events, FGame, FGravity, FCollisionModels);
  TD3ExplodingBarrel.Declare(FClasses, FEvents, FMachine.Events, FGame, FGravity, FCollisionModels, FGame.RenderWorld);
  // the crane of alphalabs3 and the trigger of its barrels (#299), last for the same reason
  TD3AFEntityClawFourFingers.Declare(FClasses, FMachine.Events, FGame, FAnimation, FFigures, FGravity);
  TD3TriggerTouch.Declare(FClasses, FEvents, FGame);
  // the cameras of alphalabs2 (#299), last for the same reason
  TD3SecurityCamera.Declare(FClasses, FMachine.Events, FGame, FGravity, FCollisionModels);
  // the teleporter of hell1 (#299), last for the same reason
  TD3Teleporter.Declare(FClasses, FEvents, FGame, FFxDecls, LFxRenderModels);
  // the thread events of idEntity, which every class of the entities inherits
  TD3EntityThreadEvents.Declare(FClasses.GetClass(SEntityClass), FMachine);
  TD3EntityKeyEvents.Declare(FClasses.GetClass(SEntityClass), FMachine.Events, FGame);
  TD3EntityPlaceEvents.Declare(FClasses.GetClass(SEntityClass), FMachine.Events, FGame);
  TD3EntityDormancyEvents.Declare(FClasses.GetClass(SEntityClass), FMachine.Events);
  TD3EntityGuiEvents.Declare(FClasses.GetClass(SEntityClass), FMachine.Events, FGame);
  TD3EntityFxEvents.Declare(FClasses.GetClass(SEntityClass), FMachine.Events, FGame);
  FClasses.Init;
  FBridge.BindClasses(FClasses);
end;

procedure TD3GameComposition.BuildRunner(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog;
  const ACollisionLog: ILog);
var
  LRunner: TD3MapRunner;
  LRunnerLoader: ID3MapLoader;
  LClock: ID3ScriptClock;
  LPresent: TD3RenderPresentRunner;
  LPresenter: TD3RenderPresenter;
  LMapChange: TD3MapChange;
begin
  LClock := FScriptHost;
  LRunner := TD3MapRunner.Create(FGame, TMapFileFactory.CreateReader(AFiles, ALog),
    TD3MapCollision.Create(FCollision, FCatalog, AFiles, TProcFileFactory.CreateReader(AFiles, ALog),
      ACollisionLog),
    TD3MapScript.Create(FMachine), LClock);
  // gameLocal.usercmds of each frame
  FTestUsercmds := TD3TestUsercmds.Create;
  FTestUsercmdsRef := FTestUsercmds;
  if Assigned(FUsercmds) then
    FRunner := TD3UsercmdRunner.Create(LRunner, FUsercmds, FGame)
  else
    FRunner := TD3UsercmdRunner.Create(LRunner, FTestUsercmdsRef, FGame);
  // idPlayerView places the listener after the frame: the sounds that end are found out there
  if Assigned(FSoundWorld) then
    FRunner := TD3SoundListenerRunner.Create(FRunner, FSoundWorld, FGame);
  LRunnerLoader := LRunner;
  // the persistent info of the player from a map to the next one, around the spawn of the player
  LMapChange := TD3MapChange.Create(LRunner, TD3PlayerMapLoader.Create(LRunnerLoader, FGame), FGame);
  FCommands := LMapChange;
  FLoader := LMapChange;
  // idEntity::Present at the end of the think of the entities: after the frame, before the next one
  if Assigned(FRenderModels) then
  begin
    LPresenter := TD3RenderPresenter.Create(FGame, FRenderModels, FRenderMaterials);
    FPresenter := LPresenter;
    // the modelDefHandle of the entities, for idEntity::ProjectOverlay
    FGame.EntityRenderModels := LPresenter;
    LPresent := TD3RenderPresentRunner.Create(FRunner, FLoader, LPresenter);
    FRunner := LPresent;
    FLoader := LPresent;
    // the combat models of the actors: linked at the entity definitions just presented, traced by the clip with
    // idRenderWorld::ModelTrace (the projectiles hit the triangles of the actors)
    FClip.RenderModels := TD3RenderModelTrace.Create(FGame.RenderWorld, FRenderMaterials, FCatalog);
    // idRenderWorld::GuiTrace on the same definitions: the focus of the player on the guis of the entities
    FGame.RenderGuiTrace := TD3RenderGuiTrace.Create(FGame.RenderWorld.Defs, FRenderMaterials, ALog);
    FRunner := TD3CombatLinkRunner.Create(FRunner, FGame, LPresenter, FGame.RenderWorld);
    // gameLocal.smokeParticles: FreeSmokes before the frame, Init and Shutdown with the map
    if Assigned(FSmoke) then
    begin
      FSmokeRunner := TD3SmokeRunner.Create(FRunner, FLoader, FSmoke, FGame.RenderWorld);
      FRunner := FSmokeRunner;
      FLoader := FSmokeRunner;
    end;
  end;
  // idGameLocal::Draw after the frame: the hud of the local player (nothing without the guis of the hud)
  FRunner := TD3PlayerHudRunner.Create(FRunner, FGame);
end;

end.
