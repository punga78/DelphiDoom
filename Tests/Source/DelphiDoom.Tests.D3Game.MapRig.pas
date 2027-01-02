{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a game that loads maps       }
{                                                                              }
{  What a composition root builds once, on fakes (host, files and log of the   }
{  script rig, a catalog of materials, entityDefs in memory), with the map     }
{  runner of the library on it. No game data.                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MapRig;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.Decl.Intf, DelphiDoom.Collision.Intf, DelphiDoom.D3Host.Session.Intf,
  DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.ScriptBridge,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.MapRunner,
  DelphiDoom.Tests.DoomScript.Rig, DelphiDoom.D3Game.NightmareCVar.Intf, DelphiDoom.Tests.D3Game.FakeNightmareCVar,
  DelphiDoom.D3Game.RenderModelCollision.Intf, DelphiDoom.D3Game.ScriptClock.Intf, DelphiDoom.D3Sound.Intf,
  DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.DormancyCVar.Intf, DelphiDoom.D3Game.FxRenderModels.Intf,
  DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.Tests.D3Game.FakeSmokeEmitter;

type
  /// <summary>
  ///   A game with a script machine, a clip and a map runner. The maps and their scripts are files in memory
  ///   (<c>AddMap</c>); <c>doom_main</c> of the default script prints "default function ran".
  /// </summary>
  TD3MapRig = class
  strict private
    FScripts: TDoomScriptTestRig;
    FManager: IDeclManager;
    FCatalog: ICollisionMaterialCatalog;
    FCollision: ICollisionModelManager;
    FRenderModels: ID3RenderModelCollision;
    FEvents: TD3EntityEvents;
    FBridge: TD3ScriptBridge;
    FClasses: TD3ClassSystem;
    FClip: TD3Clip;
    FGame: TD3GameLocal;
    FRunner: TD3MapRunner;
    FLoader: ID3MapLoader;
    FFrames: ID3GameRunner;
    FNightmare: TD3FakeNightmareCVar;
    FNightmareRef: ID3NightmareCVar;
    FRenderWorld: ID3RenderWorld;
    FSmoke: TD3FakeSmokeEmitter;
    FSmokeRef: ID3SmokeEmitter;
  public
    /// <summary>
    ///   Everything but a map; the entities play their sounds in the sound world if there is one; with
    ///   <c>AWithRenderWorld</c> the game has a render world over the files; the effects present their model actions
    ///   to <c>AFxRenderModels</c> (nil: none)
    /// </summary>
    constructor Create(const ASoundWorld: ID3SoundWorld = nil; const AWithRenderWorld: Boolean = False;
      const ADormancyCVar: ID3DormancyCVar = nil; const AFxRenderModels: ID3FxRenderModels = nil);
    destructor Destroy; override;
    /// <summary>Puts <c>maps/name.map</c> (a floor, a door and the given script) in the files</summary>
    procedure AddMap(const AName, AScript: AnsiString; const AWithPlayerStart: Boolean = False);
    /// <summary>The text of the map of <c>AddMap</c></summary>
    class function MapText(const AWithPlayerStart: Boolean): AnsiString; static;
    /// <summary>A script whose main prints, opens the door, waits for it and prints again</summary>
    class function DoorScript(const ATag: AnsiString): AnsiString; static;
    /// <summary>Runs frames</summary>
    procedure Frames(const ACount: Integer);
    /// <summary>The script rig: files, log, machine</summary>
    property Scripts: TDoomScriptTestRig read FScripts;
    /// <summary>The collision manager of the clip</summary>
    property Collision: ICollisionModelManager read FCollision;
    /// <summary>The converter of the render models that have no .cm</summary>
    property RenderModels: ID3RenderModelCollision read FRenderModels;
    /// <summary>The materials of the maps</summary>
    property Catalog: ICollisionMaterialCatalog read FCatalog;
    /// <summary>The game</summary>
    property Game: TD3GameLocal read FGame;
    /// <summary>The classes of the game</summary>
    property Classes: TD3ClassSystem read FClasses;
    /// <summary>The runner under test</summary>
    property Runner: TD3MapRunner read FRunner;
    /// <summary>The cvar of the nightmare mode</summary>
    property Nightmare: TD3FakeNightmareCVar read FNightmare;
    /// <summary>The render world of the game, nil without</summary>
    property RenderWorld: ID3RenderWorld read FRenderWorld;
    /// <summary>The smoke of the moveable items</summary>
    property Smoke: TD3FakeSmokeEmitter read FSmoke;
    /// <summary>The manager of the declarations of the game</summary>
    property Declarations: IDeclManager read FManager;
  end;

implementation

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.D3Game.Fracture.Services,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Types, DelphiDoom.Decl.Source.Memory, DelphiDoom.Decl.Factory,
  DelphiDoom.MapFile.Factory, DelphiDoom.MapFile.Proc.Factory, DelphiDoom.Collision.Factory,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.DeclEntityDefs, DelphiDoom.D3Game.Settings,
  DelphiDoom.D3Game.LogPrinter, DelphiDoom.D3Game.WorldClasses, DelphiDoom.D3Game.LevelScripts,
  DelphiDoom.D3Game.StaticEntity, DelphiDoom.D3Game.Target.Classes, DelphiDoom.D3Game.Light,
  DelphiDoom.D3Game.MapCollision, DelphiDoom.D3Game.MapScript, DelphiDoom.Tests.Collision.Support,
  DelphiDoom.D3Game.Plat, DelphiDoom.D3Game.Elevator, DelphiDoom.D3Game.Item,
  DelphiDoom.D3Game.Mover.Periodic.Classes, DelphiDoom.D3Game.PathCorner, DelphiDoom.D3Game.LocationEntity,
  DelphiDoom.D3Game.LocationSeparator, DelphiDoom.D3Game.VacuumSeparator, DelphiDoom.D3Game.VacuumEntity,
  DelphiDoom.D3Game.PVS, DelphiDoom.D3Game.Dormancy, DelphiDoom.D3Game.SplinePath, DelphiDoom.D3Game.Beam,
  DelphiDoom.D3Game.Item.Classes,
  DelphiDoom.D3Game.EntityFx, DelphiDoom.D3Game.Teleporter, DelphiDoom.D3Game.DeclFxDecls,
  DelphiDoom.D3Game.Sound, DelphiDoom.D3Game.FuncEmitter, DelphiDoom.D3Game.FuncSplat,
  DelphiDoom.D3Game.DeclSoundShaders,
  DelphiDoom.D3Game.Moveable, DelphiDoom.D3Game.Item.Moveable, DelphiDoom.D3Game.Item.MoveablePda,
  DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.DamageEffects, DelphiDoom.D3Game.DamageStats,
  DelphiDoom.D3Game.RadiusDamage,
  DelphiDoom.D3Game.CollisionModels, DelphiDoom.D3Game.RenderModelCollision,
  DelphiDoom.D3Game.StaticMaterialInfo, DelphiDoom.D3Game.Camera.Classes,
  DelphiDoom.Tests.D3Game.FakeScriptClock, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Render.Factory, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Target.SetInfluence,
  DelphiDoom.D3Game.FuncRadioChatter, DelphiDoom.D3Game.Player.TeleportEvents, DelphiDoom.D3Game.PlayerStart,
  DelphiDoom.D3Game.Misc.Classes, DelphiDoom.D3Game.ForceField, DelphiDoom.D3Game.Debris, DelphiDoom.D3Game.Barrel,
  DelphiDoom.D3Game.ExplodingBarrel, DelphiDoom.D3Game.Entity.GuiEvents, DelphiDoom.D3Game.Entity.FxEvents,
  DelphiDoom.D3Game.Trigger.Touch, DelphiDoom.D3Game.SecurityCamera;

const
  SDefaultScriptName = 'script/doom_main.script';
  SDefaultScript = 'void doom_main() { sys.println( "default function ran" ); }'#10;
  SSoundShaders = 'rig_loop { looping sound/loop.wav }'#10 + 'rig_shot { sound/shot.wav }'#10 +
    'rig_hum { looping altSound rig_loop sound/hum.wav }'#10;
  SEffects = 'fx rig_random { { random 0.1, 0.2 duration 1 decal textures/a } }'#10 +
    'fx rig_shot_fx { { delay 0.5 duration 1 sound rig_shot } }'#10 +
    'fx rig_model { { duration 1 model rig.prt } }'#10 +
    'fx rig_fade { { duration 1 fadeOut 0.5 trackorigin 1 offset 0, 0, 8 particle rig.prt } }'#10 +
    'fx rig_no_model { { duration 1 model missing.prt } }'#10;
  SDecls = 'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef func_static { "spawnclass" "idStaticEntity" }'#10 +
    'entityDef func_mover { "spawnclass" "idMover" }'#10 +
    'entityDef func_emitter { "spawnclass" "idFuncEmitter" }'#10 +
    'entityDef func_splat { "spawnclass" "idFuncSplat" }'#10 +
    'entityDef trigger_once { "spawnclass" "idTrigger_Multi" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlainStart" }'#10 +
    'entityDef target_remove { "spawnclass" "idTarget_Remove" }'#10 +
    'entityDef target_show { "spawnclass" "idTarget_Show" }'#10 +
    'entityDef target_damage { "spawnclass" "idTarget_Damage" }'#10 +
    'entityDef target_setshaderparm { "spawnclass" "idTarget_SetShaderParm" }'#10 +
    'entityDef target_setshadertime { "spawnclass" "idTarget_SetShaderTime" }'#10 +
    'entityDef target_fadeentity { "spawnclass" "idTarget_FadeEntity" }'#10 +
    'entityDef target_sessioncommand { "spawnclass" "idTarget_SessionCommand" }'#10 +
    'entityDef target_endlevel { "spawnclass" "idTarget_EndLevel" }'#10 +
    'entityDef target_lightfadein { "spawnclass" "idTarget_LightFadeIn" }'#10 +
    'entityDef target_lightfadeout { "spawnclass" "idTarget_LightFadeOut" }'#10 +
    'entityDef light { "spawnclass" "idLight" }'#10 +
    'entityDef target_null { "spawnclass" "idTarget" }'#10 +
    'entityDef damage_generic { "damage" "10" }'#10 +
    'entityDef damage_noair { "damage" "7" "delay" "2" "noarmor" "1" }'#10 +
    'entityDef damage_splash_test { "damage" "30" "radius" "100" "push" "0" }'#10 +
    'entityDef func_plat { "spawnclass" "idPlat" }'#10 +
    'entityDef path_corner { "spawnclass" "idPathCorner" }'#10 +
    'entityDef speaker { "spawnclass" "idSound" }'#10 +
    'entityDef info_location { "spawnclass" "idLocationEntity" }'#10 +
    'entityDef func_elevator { "spawnclass" "idElevator" }'#10 +
    'entityDef func_rotating { "spawnclass" "idRotater" }'#10 +
    'entityDef func_bobbing { "spawnclass" "idBobber" }'#10 +
    'entityDef func_pendulum { "spawnclass" "idPendulum" }'#10 +
    'entityDef func_riser { "spawnclass" "idRiser" }'#10 +
    'entityDef damage_moverCrush { "damage" "10" }'#10 +
    'entityDef item_pickup { "spawnclass" "idItem" }'#10 +
    'entityDef moveable_box { "spawnclass" "idMoveable" }'#10 +
    'entityDef projectile_test { "spawnclass" "idProjectile" "size" "2 2 2" "mass" "1" }'#10 +
    'entityDef target_tip { "spawnclass" "idTarget_Tip" }'#10 +
    'entityDef target_giveemail { "spawnclass" "idTarget_GiveEmail" }'#10 +
    'entityDef target_primaryobjective { "spawnclass" "idTarget_SetPrimaryObjective" }'#10 +
    'entityDef target_callfunction { "spawnclass" "idTarget_CallObjectFunction" }'#10 +
    'entityDef item_pda { "spawnclass" "idPDAItem" }'#10 +
    'entityDef item_moveable { "spawnclass" "idMoveableItem" }'#10 +
    'entityDef item_moveable_pda { "spawnclass" "idMoveablePDAItem" }'#10 +
    'entityDef item_videocd { "spawnclass" "idVideoCDItem" }'#10 +
    'entityDef item_objective { "spawnclass" "idObjective" }'#10 +
    'entityDef item_objectivecomplete { "spawnclass" "idObjectiveComplete" }'#10 +
    'entityDef item_remover { "spawnclass" "idItemRemover" }'#10 +
    'entityDef info_locationseparator { "spawnclass" "idLocationSeparatorEntity" }'#10 +
    'entityDef func_vacuumSeparator { "spawnclass" "idVacuumSeparatorEntity" }'#10 +
    'entityDef info_vacuum { "spawnclass" "idVacuumEntity" }'#10 +    'entityDef func_splinemover { "spawnclass" "idSplinePath" }'#10 +
    'entityDef func_fx { "spawnclass" "idEntityFx" }'#10 +
    'entityDef func_teleporter { "spawnclass" "idTeleporter" }'#10 +
    'entityDef func_beam { "spawnclass" "idBeam" }'#10 +
    'entityDef func_cameraview { "spawnclass" "idCameraView" }'#10 +
    'entityDef func_cameraanim { "spawnclass" "idCameraAnim" }'#10 +
    'entityDef func_portal { "spawnclass" "idFuncPortal" }'#10 +
    'entityDef func_aas_obstacle { "spawnclass" "idFuncAASObstacle" }'#10 +
    'entityDef func_shaking { "spawnclass" "idShaking" }'#10 +
    'entityDef func_smoke { "spawnclass" "idFuncSmoke" }'#10 +
    'entityDef target_lock { "spawnclass" "idTarget_LockDoor" }'#10 +
    'entityDef target_setkeyval { "spawnclass" "idTarget_SetKeyVal" }'#10 +
    'entityDef func_explosion { "spawnclass" "idExplodable" "def_damage" "damage_splash_test" }'#10 +
    'entityDef func_fracture { "spawnclass" "idBrittleFracture" }'#10 +
    'entityDef func_earthquake { "spawnclass" "idEarthQuake" }'#10 +
    'entityDef func_phantom_objects { "spawnclass" "idPhantomObjects" }'#10 +
    'entityDef func_damagable { "spawnclass" "idDamagable" }'#10 +
    'entityDef func_securitycamera { "spawnclass" "idSecurityCamera" }'#10 +
    'entityDef func_activator { "spawnclass" "idActivator" }'#10 +
    'entityDef target_enableweapons { "spawnclass" "idTarget_EnableLevelWeapons" }'#10 +
    'entityDef target_removeweapons { "spawnclass" "idTarget_RemoveWeapons" }'#10 +
    'entityDef target_enablestamina { "spawnclass" "idTarget_EnableStamina" }'#10 +
    'entityDef target_leveltrigger { "spawnclass" "idTarget_LevelTrigger" }'#10 +
    'entityDef ai_attackcone { "spawnclass" "idCombatNode" }'#10 +
    'entityDef ai_lostcombat { "spawnclass" "idSpawnableEntity" }'#10 +
    'entityDef powerup_adrenaline { "spawnclass" "idItemPowerup" "type" "3" "time" "8" }'#10 +
    'entityDef func_forcefield { "spawnclass" "idForceField" }'#10 +
    'entityDef moveable_barrel { "spawnclass" "idBarrel" }'#10 +
    'entityDef moveable_explodingbarrel { "spawnclass" "idExplodingBarrel" }'#10 +
    'entityDef debris_test { "spawnclass" "idDebris" "mins" "-3 -3 -3" "maxs" "3 3 3" "mass" "40" ' +
    '"velocity" "0 0 300" "fuse" "1" "detonate_on_fuse" "1" "contact_friction" "0.9" "bounce" "0.1" ' +
    '"gravity" "1066" "linear_friction" "0.8" "angular_friction" "1.1" "smoke_fly" "trail.prt" }'#10 +
    'entityDef trigger_touch { "spawnclass" "idTrigger_Touch" }'#10 +
    'entityDef debris_wrong { "spawnclass" "idStaticEntity" }'#10 +
    'entityDef damage_barrel_splash { "damage" "300" "radius" "140" "push" "0" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" }'#10;
  SPlayerStart = '// entity 2'#10 +
    '{'#10 +
    '"classname" "info_player_start"'#10 +
    '"origin" "100 0 20"'#10 +
    '}'#10;
  SMap = 'Version 2'#10 +
    '// entity 0'#10 +
    '{'#10 +
    '"classname" "worldspawn"'#10 +
    '// primitive 0'#10 +
    '{'#10 +
    'brushDef3'#10 +
    '{'#10 +
    '( 1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( -1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 -1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 1 0 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 -1 -16 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '}'#10 +
    '}'#10 +
    '}'#10 +
    '// entity 1'#10 +
    '{'#10 +
    '"classname" "func_door"'#10 +
    '"name" "door1"'#10 +
    '"size" "8 64 128"'#10 +
    '"angle" "-1"'#10 +
    '"wait" "-1"'#10 +
    '}'#10;

constructor TD3MapRig.Create(const ASoundWorld: ID3SoundWorld; const AWithRenderWorld: Boolean;
  const ADormancyCVar: ID3DormancyCVar; const AFxRenderModels: ID3FxRenderModels);
var
  LFiles: IIdLibFileSystem;
  LLog: IIdLibLog;
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
  LPrinter: ID3GamePrinter;
  LServices: TD3GameServices;
  LGame: TD3GameLocal;
  LClock: ID3ScriptClock;
  LTeleportStage: TDoomScriptEventDef;
  LExitTeleporter: TDoomScriptEventDef;
  LFractureServices: TD3FractureServices;
begin
  inherited Create;
  FScripts := TDoomScriptTestRig.Create;
  LFiles := FScripts.Files;
  LLog := FScripts.Log;

  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', SDecls);
  LSource.Add('sound/rig.sndshd', SSoundShaders);
  LSource.Add('fx/rig.fx', SEffects);
  FManager := TDeclFactory.CreateStandardManager(LSource, LLog, True);
  FManager.GetRegistry.RegisterDeclFolder('def', '.def', DECL_ENTITYDEF);
  FManager.GetRegistry.RegisterDeclFolder('fx', '.fx', DECL_FX);

  FCatalog := CreateDoom3Catalog;
  FCollision := TCollisionFactory.CreateManager(FCatalog, nil);

  // idGameLocal::Init: the events of the entity classes, the classes, then the startup of the program
  FEvents := TD3EntityEvents.Create(FScripts.Machine.Events);

  FBridge := TD3ScriptBridge.Create(FScripts.Machine);
  LPrinter := TD3GameLogPrinter.Create(LLog);
  FClip := TD3Clip.Create(FCollision, nil, LPrinter);
  FRenderModels := TD3RenderModelCollision.Create(LFiles, FCatalog, TD3StaticMaterialInfo.Create(FManager), LLog);
  FClip.CollisionModels := TD3CollisionModels.Create(FCollision, LFiles, FRenderModels);
  LServices := Default(TD3GameServices);
  LServices.Printer := LPrinter;
  LServices.EntityDefs := TD3DeclEntityDefs.Create(FManager);
  LServices.SpawnFunctions := FBridge;
  LServices.ScriptNames := FBridge;
  LServices.Settings := TD3GameSettings.Create;
  LServices.MapSteps := FBridge;
  LServices.EventCanceller := FBridge;
  LServices.EntityObserver := FBridge;
  LServices.Events := FEvents;
  LServices.EventQueue := FBridge;
  LServices.ScriptFunctions := FBridge;
  LServices.ScriptThreads := FBridge;
  LServices.Clip := FClip;
  LServices.LevelScripts := TD3LevelScripts.Create(LFiles, FScripts.Machine.ScriptProgram);
  FNightmare := TD3FakeNightmareCVar.Create;
  FNightmareRef := FNightmare;
  LServices.NightmareCVar := FNightmareRef;
  LServices.SoundShaders := TD3DeclSoundShaders.Create(FManager);
  LServices.SoundWorld := ASoundWorld;
  LClock := TD3FakeScriptClock.Create(FScripts.Host);
  LServices.Clock := LClock;
  if AWithRenderWorld then
  begin
    FRenderWorld := TD3RenderFactory.CreateWorld(LFiles, LLog);
    LServices.RenderWorld := FRenderWorld;
    LServices.Dormancy := TD3GameDormancy.Create(TD3PVS.Create(FRenderWorld, LPrinter), ADormancyCVar);
  end;
  FClasses := TD3ClassSystem.Create(LPrinter, FScripts.Machine.Events, FBridge);
  FGame := TD3GameLocal.Create(LServices, FClasses);
  FBridge.Attach(FGame);
  TD3WorldClasses.Declare(FClasses, FEvents, FGame);
  TD3StaticEntity.Declare(FClasses, FEvents, FGame);
  TD3FuncEmitter.Declare(FClasses, FEvents, FGame);
  TD3FuncSplat.Declare(FClasses, FScripts.Machine.Events, FGame);
  TD3TargetClasses.Declare(FClasses, FEvents, FGame);
  TD3Light.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame);
  TD3Plat.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame);
  TD3Elevator.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame);
  TD3Item.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame);
  TD3ItemClasses.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame);
  TD3Moveable.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame, nil, FClip.CollisionModels);
  FSmoke := TD3FakeSmokeEmitter.Create;
  FSmokeRef := FSmoke;
  TD3MoveableItem.Declare(FClasses, FScripts.Machine.Events, FGame, nil, FClip.CollisionModels, FSmokeRef);
  TD3MoveablePdaItem.Declare(FClasses, FScripts.Machine.Events, FGame, nil, FClip.CollisionModels, FSmokeRef);
  TD3Projectile.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame, nil);
  FGame.DamageEffects := TD3DamageEffects.Create(FGame);
  FGame.DamageStats := TD3DamageStats.Create;
  FGame.RadiusDamage := TD3RadiusDamage.Create(FGame, FGame);
  TD3MoverPeriodicClasses.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame, nil);
  TD3PathCorner.Declare(FClasses, FScripts.Machine.Events, FGame);
  TD3LocationEntity.Declare(FClasses, FGame);
  TD3LocationSeparator.Declare(FClasses, FGame);
  TD3VacuumSeparator.Declare(FClasses, FEvents, FGame);
  TD3VacuumEntity.Declare(FClasses, FGame);
  TD3SplinePath.Declare(FClasses, FGame);
  TD3Beam.Declare(FClasses, FEvents, FGame);
  TD3EntityFx.Declare(FClasses, FEvents, FGame, TD3DeclFxDecls.Create(FManager), AFxRenderModels);
  TD3Sound.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame);
  TD3CameraClasses.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame, LFiles);
  // idEntity is abstract: a concrete class for the point where the player starts
  LGame := FGame;
  FClasses.Declare('idPlainStart', 'idEntity',
    function: TD3Class
    begin
      Result := TD3Entity.Create(LGame, LGame);
    end, TD3Entity.SpawnClass);
  // the influences, the radio chatter and the teleports of the player (#255), after the classes above so that their
  // numbers stay
  TD3TargetSetInfluence.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame);
  TD3FuncRadioChatter.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame);
  TD3PlayerTeleportEvents.Declare(FClasses.GetClass('idPlayer'), FScripts.Machine.Events);
  LTeleportStage := FScripts.Machine.Events.Define('<TeleportStage>', 'e');
  LExitTeleporter := FScripts.Machine.Events.FindEvent('exitTeleporter');
  TD3PlayerStart.DeclareEvents(FClasses.Declare('idPlayerStart', 'idEntity',
    function: TD3Class
    begin
      Result := TD3PlayerStart.Create(LGame, LGame, LTeleportStage, LExitTeleporter);
    end, TD3PlayerStart.SpawnClass), FEvents, LTeleportStage);
  // the classes that warned on mc_underground (#255), last; no smoke of the game in the rig
  LFractureServices := Default(TD3FractureServices);
  LFractureServices.RenderModels := AFxRenderModels;
  LFractureServices.Materials := FCatalog;
  TD3MiscClasses.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame, nil, LFractureServices);
  TD3ForceField.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame);
  // the barrels and their debris (#255), last; the collision models of the clip
  TD3Debris.Declare(FClasses, FScripts.Machine.Events, FGame, nil, FClip.CollisionModels, nil);
  TD3Barrel.Declare(FClasses, FScripts.Machine.Events, FGame, nil, FClip.CollisionModels);
  TD3ExplodingBarrel.Declare(FClasses, FEvents, FScripts.Machine.Events, FGame, nil, FClip.CollisionModels,
    FRenderWorld);
  // the trigger that looks for what is in it (#299), last
  TD3TriggerTouch.Declare(FClasses, FEvents, FGame);
  TD3SecurityCamera.Declare(FClasses, FScripts.Machine.Events, FGame, nil, FClip.CollisionModels);
  TD3Teleporter.Declare(FClasses, FEvents, FGame, TD3DeclFxDecls.Create(FManager), AFxRenderModels);
  TD3EntityGuiEvents.Declare(FClasses.GetClass('idEntity'), FScripts.Machine.Events, FGame);
  TD3EntityFxEvents.Declare(FClasses.GetClass('idEntity'), FScripts.Machine.Events, FGame);
  FClasses.Init;
  FBridge.BindClasses(FClasses);
  FScripts.Files.SetFile(SDefaultScriptName, SDefaultScript);
  FScripts.Machine.ScriptProgram.Startup(SDefaultScriptName);

  FRunner := TD3MapRunner.Create(FGame, TMapFileFactory.CreateReader(LFiles, LLog),
    TD3MapCollision.Create(FCollision, FCatalog, LFiles, TProcFileFactory.CreateReader(LFiles, LLog), nil),
    TD3MapScript.Create(FScripts.Machine), LClock);
  FLoader := FRunner;
  FFrames := FRunner;
end;

destructor TD3MapRig.Destroy;
begin
  if Assigned(FLoader) then
    FLoader.UnloadMap;
  // the runner goes before the game
  FFrames := nil;
  FLoader := nil;
  FRunner := nil;
  // as TD3GameComposition.Destroy: the handlers capture the game and the bridge (not counted) and the machine of the
  // scripts, freed last, holds them too
  if Assigned(FBridge) then
    FBridge.UnbindClasses;
  if Assigned(FClasses) then
    FClasses.ReleaseHandlers;
  FGame.Free;
  FClasses.Free;
  FBridge.Free;
  FEvents.Free;
  FClip.Free;
  // the models point to the materials of the catalog: the manager goes first
  FCollision := nil;
  FRenderWorld := nil;
  FScripts.Free;
  inherited Destroy;
end;

procedure TD3MapRig.AddMap(const AName, AScript: AnsiString; const AWithPlayerStart: Boolean);
begin
  FScripts.Files.SetFile('maps/' + AName + '.map', MapText(AWithPlayerStart));
  FScripts.Files.SetFile('maps/' + AName + '.script', AScript);
end;

class function TD3MapRig.MapText(const AWithPlayerStart: Boolean): AnsiString;
begin
  Result := SMap;
  if AWithPlayerStart then
    Result := Result + SPlayerStart;
end;

class function TD3MapRig.DoorScript(const ATag: AnsiString): AnsiString;
begin
  Result := 'scriptEvent void open();'#10 +
    'void main() {'#10 +
    '  sys.println( "main ' + ATag + '" );'#10 +
    '  $door1.open();'#10 +
    '  sys.waitFor( $door1 );'#10 +
    '  sys.println( "door ' + ATag + ' open" );'#10 +
    '}'#10;
end;

procedure TD3MapRig.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FFrames.RunFrame(LIndex);
end;

end.
