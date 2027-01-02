{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the declaration of the entities of        }
{  Misc.cpp, Target.cpp and AI.cpp that mc_underground spawns                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Misc.Classes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.D3Game.Fracture.Services;

type
  /// <summary>
  ///   The declaration of <c>idSpawnableEntity</c>, <c>idFuncPortal</c>, <c>idFuncAASObstacle</c>, <c>idShaking</c>,
  ///   <c>idFuncSmoke</c>, <c>idTarget_LockDoor</c>, <c>idTarget_EnableLevelWeapons</c>, <c>idCombatNode</c> and
  ///   <c>idItemPowerup</c> (#255, the classes that warned on mc_underground), then <c>idTarget_SetKeyVal</c>,
  ///   <c>idExplodable</c>, <c>idBrittleFracture</c>, <c>idEarthQuake</c>, <c>idPhantomObjects</c>,
  ///   <c>idDamagable</c>, <c>idTarget_RemoveWeapons</c>, <c>idTarget_LevelTrigger</c>,
  ///   <c>idTarget_EnableStamina</c> and <c>idActivator</c>
  /// </summary>
  TD3MiscClasses = class sealed
  public
    /// <summary>
    ///   Declares the classes. They are declared after the others, so that the numbers of the types of the golden
    ///   files stay: call it last, before <c>TD3ClassSystem.Init</c> (<c>idTarget</c> must be declared).
    ///   <c>ASmokeEmitter</c> and the services of the panes may be nil.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal;
      const ASmokeEmitter: ID3SmokeEmitter; const AFractureServices: TD3FractureServices); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.FuncPortal,
  DelphiDoom.D3Game.FuncAasObstacle, DelphiDoom.D3Game.Shaking,
  DelphiDoom.D3Game.FuncSmoke, DelphiDoom.D3Game.Target.LockDoor, DelphiDoom.D3Game.Target.EnableLevelWeapons,
  DelphiDoom.D3Game.CombatNode, DelphiDoom.D3Game.Item.Powerup, DelphiDoom.D3Game.Target.SetKeyVal,
  DelphiDoom.D3Game.Explodable, DelphiDoom.D3Game.BrittleFracture, DelphiDoom.D3Game.EarthQuake,
  DelphiDoom.D3Game.PhantomObjects, DelphiDoom.D3Game.Damagable, DelphiDoom.D3Game.Target.RemoveWeapons,
  DelphiDoom.D3Game.Target.LevelTrigger, DelphiDoom.D3Game.Target.EnableStamina, DelphiDoom.D3Game.Activator;

const
  SSpawnableEntityClass = 'idSpawnableEntity';
  STargetClass = 'idTarget';

class procedure TD3MiscClasses.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const ASmokeEmitter: ID3SmokeEmitter;
  const AFractureServices: TD3FractureServices);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  // a simple entity with a model and nothing of its own (it just holds dict information)
  AClasses.Declare(SSpawnableEntityClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Entity.Create(LGame, LGame);
    end, TD3Entity.SpawnClass);
  TD3FuncPortal.Declare(AClasses, AEvents, AGame);
  TD3FuncAasObstacle.Declare(AClasses, AEvents, AGame);
  TD3Shaking.Declare(AClasses, AEvents, AGame);
  TD3FuncSmoke.Declare(AClasses, AEvents, AGame, ASmokeEmitter);
  TD3TargetLockDoor.DeclareEvents(AClasses.Declare('idTarget_LockDoor', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetLockDoor.Create(LGame, LGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetEnableLevelWeapons.Declare(AClasses, AEvents, ARegistry, AGame);
  TD3CombatNode.Declare(AClasses, AEvents, ARegistry, AGame);
  TD3ItemPowerup.Declare(AClasses, ARegistry, AGame);
  // last, so that the numbers of the types above stay
  TD3TargetSetKeyVal.DeclareEvents(AClasses.Declare('idTarget_SetKeyVal', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetSetKeyVal.Create(LGame, LGame);
    end, TD3Entity.SpawnClass), AEvents);
  // after them, for the same reason (#299: func_explosion of mars_city2)
  TD3Explodable.Declare(AClasses, AEvents, AGame);
  TD3BrittleFracture.Declare(AClasses, AEvents, AGame, AFractureServices);
  // and after those (#299: func_earthquake and func_phantom_objects of alphalabs1)
  TD3EarthQuake.Declare(AClasses, AEvents, AGame);
  TD3PhantomObjects.Declare(AClasses, AEvents, AGame);
  // #299: the breakable floor of alphalabs2
  TD3Damagable.Declare(AClasses, AEvents, ARegistry, AGame);
  // #299: the lift of enpro opens its hatches with one
  TD3Activator.Declare(AClasses, AEvents, AGame);
  // #299: the targets of comm1, delta4, delta5, hell1 and hellhole
  TD3TargetRemoveWeapons.DeclareEvents(AClasses.Declare('idTarget_RemoveWeapons', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetRemoveWeapons.Create(LGame, LGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetLevelTrigger.DeclareEvents(AClasses.Declare('idTarget_LevelTrigger', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetLevelTrigger.Create(LGame, LGame);
    end, TD3Entity.SpawnClass), AEvents);
  TD3TargetEnableStamina.DeclareEvents(AClasses.Declare('idTarget_EnableStamina', STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetEnableStamina.Create(LGame, LGame);
    end, TD3Entity.SpawnClass), AEvents);
end;

end.
