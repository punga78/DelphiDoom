{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the classes of the world that a save     }
{  game can hold                                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.WorldSaveClasses;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.SaveClassTable;

type
  /// <summary>
  ///   The Save and Restore of the classes of the world that are ported so far (T16, slices 2a and 2b): idEntity,
  ///   idWorldspawn, idStaticEntity, the periodic movers (idMover_Periodic, idRotater, idBobber, idPendulum), idPlayer,
  ///   idPlayerStart, the empty weapon of the player (idWeapon, idAnimatedEntity with no model), and the most frequent
  ///   classes of mars_city1 that have little state: idLight, idSound, idTrigger,
  ///   idTrigger_Multi, idFuncEmitter, idPathCorner, the location entities and the targets. Every other class of the
  ///   game is not registered: a save of a map that has one of them is an error that names it.
  /// </summary>
  TD3WorldSaveClasses = class sealed
  public
    /// <summary>
    ///   Registers the classes in the table; a class that is not declared in its class system is skipped (a game may
    ///   leave a family of classes out)
    /// </summary>
    class procedure RegisterClasses(const ATable: TD3SaveClassTable); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.StaticEntity,
  DelphiDoom.D3Game.Mover.Periodic, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.PlayerStart, DelphiDoom.D3Game.Light,
  DelphiDoom.D3Game.Sound, DelphiDoom.D3Game.Trigger.Multi, DelphiDoom.D3Game.FuncEmitter,
  DelphiDoom.D3Game.Target.FadeEntity, DelphiDoom.D3Game.Target.Tip, DelphiDoom.D3Game.Target.SetInfluence,
  DelphiDoom.D3Game.FuncRadioChatter, DelphiDoom.D3Game.Weapon,
  DelphiDoom.D3Game.Mover, DelphiDoom.D3Game.MoverBinary, DelphiDoom.D3Game.Door, DelphiDoom.D3Game.Trigger.Hurt,
  DelphiDoom.D3Game.Trigger.Count, DelphiDoom.D3Game.Item, DelphiDoom.D3Game.Objective,
  DelphiDoom.D3Game.ObjectiveComplete, DelphiDoom.D3Game.Camera.View, DelphiDoom.D3Game.Camera.Anim,
  DelphiDoom.D3Game.EntityFx, DelphiDoom.D3Game.AnimatedEntity, DelphiDoom.D3Game.AFAttachment,
  DelphiDoom.D3Game.AFEntity.Base, DelphiDoom.D3Game.AFEntity.Gibbable, DelphiDoom.D3Game.Animated,
  DelphiDoom.D3Game.Item.Moveable, DelphiDoom.D3Game.Moveable, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.Elevator, DelphiDoom.D3Game.FuncPortal, DelphiDoom.D3Game.FuncAasObstacle,
  DelphiDoom.D3Game.BrittleFracture, DelphiDoom.D3Game.EarthQuake, DelphiDoom.D3Game.PhantomObjects,
  DelphiDoom.D3Game.Shaking, DelphiDoom.D3Game.FuncSmoke,
  DelphiDoom.D3Game.CombatNode, DelphiDoom.D3Game.Item.Powerup,
  DelphiDoom.D3Game.AFEntity.WithAttachedHead, DelphiDoom.D3Game.ForceField, DelphiDoom.D3Game.Barrel,
  DelphiDoom.D3Game.ExplodingBarrel, DelphiDoom.D3Game.Debris, DelphiDoom.D3Game.Projectile,
  DelphiDoom.D3Game.Projectile.Guided, DelphiDoom.D3Game.Projectile.SoulCube, DelphiDoom.D3Game.Projectile.Bfg,
  DelphiDoom.D3Game.Beam, DelphiDoom.D3Game.Trigger.EntityName, DelphiDoom.D3Game.Trigger.Timer,
  DelphiDoom.D3Game.Plat, DelphiDoom.D3Game.VacuumSeparator, DelphiDoom.D3Game.Damagable,
  DelphiDoom.D3Game.SecurityCamera, DelphiDoom.D3Game.Activator;

class procedure TD3WorldSaveClasses.RegisterClasses(const ATable: TD3SaveClassTable);

  procedure RegisterIfDeclared(const AClassName: AnsiString; const ASave: TD3SaveProc;
    const ARestore: TD3RestoreProc);
  begin
    if ATable.IsDeclared(AClassName) then
      ATable.RegisterClass(AClassName, ASave, ARestore);
  end;

begin
  RegisterIfDeclared('idEntity', TD3Entity.SaveClass, TD3Entity.RestoreClass);
  RegisterIfDeclared('idWorldspawn', nil, nil);
  RegisterIfDeclared('idStaticEntity', TD3StaticEntity.SaveClass, TD3StaticEntity.RestoreClass);
  RegisterIfDeclared('idMover_Periodic', TD3MoverPeriodic.SaveClass, TD3MoverPeriodic.RestoreClass);
  // the curves of these three are in the physics of idMover_Periodic: nothing of their own
  RegisterIfDeclared('idRotater', nil, nil);
  RegisterIfDeclared('idBobber', nil, nil);
  RegisterIfDeclared('idPendulum', nil, nil);
  // the player and where it starts (T23, slice 2b)
  RegisterIfDeclared('idPlayer', TD3Player.SaveClass, TD3Player.RestoreClass);
  RegisterIfDeclared('idPlayerStart', TD3PlayerStart.SaveClass, TD3PlayerStart.RestoreClass);
  // the weapon entity of the player and its world model: since T33 also a weapon in the hands (its def, joints and
  // fire) and the animator of the model (idAnimator::Save, TD3AnimatorSave)
  RegisterIfDeclared('idAnimatedEntity', TD3AnimatedEntity.SaveClass, TD3AnimatedEntity.RestoreClass);
  RegisterIfDeclared('idWeapon', TD3Weapon.SaveClass, TD3Weapon.RestoreClass);
  // the most frequent classes of mars_city1 (T23)
  RegisterIfDeclared('idLight', TD3Light.SaveClass, TD3Light.RestoreClass);
  RegisterIfDeclared('idSound', TD3Sound.SaveClass, TD3Sound.RestoreClass);
  // the enabled flag and the contents are of the clip model of the physics (TD3PhysicsClip.SaveTo)
  RegisterIfDeclared('idTrigger', nil, nil);
  RegisterIfDeclared('idTrigger_Multi', TD3TriggerMulti.SaveClass, TD3TriggerMulti.RestoreClass);
  RegisterIfDeclared('idFuncEmitter', TD3FuncEmitter.SaveClass, TD3FuncEmitter.RestoreClass);
  // no member that changes after the spawn (none in the Save of the original either)
  RegisterIfDeclared('idPathCorner', nil, nil);
  RegisterIfDeclared('idLocationEntity', nil, nil);
  RegisterIfDeclared('idLocationSeparatorEntity', nil, nil);
  RegisterIfDeclared('idTarget', nil, nil);
  RegisterIfDeclared('idTarget_Remove', nil, nil);
  RegisterIfDeclared('idTarget_Show', nil, nil);
  RegisterIfDeclared('idTarget_Damage', nil, nil);
  RegisterIfDeclared('idTarget_SetShaderParm', nil, nil);
  RegisterIfDeclared('idTarget_SetShaderTime', nil, nil);
  RegisterIfDeclared('idTarget_SessionCommand', nil, nil);
  RegisterIfDeclared('idTarget_EndLevel', nil, nil);
  RegisterIfDeclared('idTarget_LightFadeIn', nil, nil);
  RegisterIfDeclared('idTarget_LightFadeOut', nil, nil);
  RegisterIfDeclared('idTarget_GiveEmail', nil, nil);
  RegisterIfDeclared('idTarget_GiveSecurity', nil, nil);
  RegisterIfDeclared('idTarget_SetPrimaryObjective', nil, nil);
  RegisterIfDeclared('idTarget_CallObjectFunction', nil, nil);
  RegisterIfDeclared('idTarget_FadeEntity', TD3TargetFadeEntity.SaveClass, TD3TargetFadeEntity.RestoreClass);
  RegisterIfDeclared('idTarget_Tip', TD3TargetTip.SaveClass, TD3TargetTip.RestoreClass);
  RegisterIfDeclared('idTarget_SetInfluence', TD3TargetSetInfluence.SaveClass, TD3TargetSetInfluence.RestoreClass);
  RegisterIfDeclared('idFuncRadioChatter', TD3FuncRadioChatter.SaveClass, TD3FuncRadioChatter.RestoreClass);
  // no members: the fades are of the sound world, not saved (nor by the original)
  RegisterIfDeclared('idTarget_FadeSoundClass', nil, nil);
  // the classes that still blocked mars_city1 (T33), in the order of their dependencies
  RegisterIfDeclared('idMover', TD3Mover.SaveClass, TD3Mover.RestoreClass);
  RegisterIfDeclared('idMover_Binary', TD3MoverBinary.SaveClass, TD3MoverBinary.RestoreClass);
  RegisterIfDeclared('idDoor', TD3Door.SaveClass, TD3Door.RestoreClass);
  // no member that changes after the spawn
  RegisterIfDeclared('idTrigger_Fade', nil, nil);
  RegisterIfDeclared('idTrigger_Hurt', TD3TriggerHurt.SaveClass, TD3TriggerHurt.RestoreClass);
  RegisterIfDeclared('idTrigger_Count', TD3TriggerCount.SaveClass, TD3TriggerCount.RestoreClass);
  // mars_city2 and admin (#299): the trigger that fires for one entity only
  RegisterIfDeclared('idTrigger_EntityName', TD3TriggerEntityName.SaveClass, TD3TriggerEntityName.RestoreClass);
  RegisterIfDeclared('idSplinePath', nil, nil);
  RegisterIfDeclared('idItem', TD3Item.SaveClass, TD3Item.RestoreClass);
  RegisterIfDeclared('idPDAItem', nil, nil);
  RegisterIfDeclared('idVideoCDItem', nil, nil);
  RegisterIfDeclared('idObjective', TD3Objective.SaveClass, TD3Objective.RestoreClass);
  RegisterIfDeclared('idItemRemover', nil, nil);
  RegisterIfDeclared('idObjectiveComplete', TD3ObjectiveComplete.SaveClass, TD3ObjectiveComplete.RestoreClass);
  RegisterIfDeclared('idCamera', nil, nil);
  RegisterIfDeclared('idCameraView', TD3CameraView.SaveClass, TD3CameraView.RestoreClass);
  RegisterIfDeclared('idCameraAnim', TD3CameraAnim.SaveClass, TD3CameraAnim.RestoreClass);
  RegisterIfDeclared('idEntityFx', TD3EntityFx.SaveClass, TD3EntityFx.RestoreClass);
  RegisterIfDeclared('idAFAttachment', TD3AFAttachment.SaveClass, TD3AFAttachment.RestoreClass);
  // the articulated figures: idAF and idPhysics_AF in idAFEntity_Base
  RegisterIfDeclared('idAFEntity_Base', TD3AFEntityBase.SaveClass, TD3AFEntityBase.RestoreClass);
  RegisterIfDeclared('idAFEntity_Gibbable', TD3AFEntityGibbable.SaveClass, TD3AFEntityGibbable.RestoreClass);
  RegisterIfDeclared('idAFEntity_Generic', nil, nil);
  RegisterIfDeclared('idAnimated', TD3Animated.SaveClass, TD3Animated.RestoreClass);
  // the rigid bodies (idPhysics_RigidBody), last but the AI
  RegisterIfDeclared('idMoveableItem', TD3MoveableItem.SaveClass, TD3MoveableItem.RestoreClass);
  RegisterIfDeclared('idMoveablePDAItem', nil, nil);
  RegisterIfDeclared('idMoveable', TD3Moveable.SaveClass, TD3Moveable.RestoreClass);
  // the actors and the AI, last
  RegisterIfDeclared('idActor', TD3Actor.SaveClass, TD3Actor.RestoreClass);
  RegisterIfDeclared('idAI', TD3AI.SaveClass, TD3AI.RestoreClass);
  // mc_underground (#255): the area of the vacuum is in the state of the game (idGameLocal::SaveGame)
  RegisterIfDeclared('idVacuumEntity', nil, nil);
  RegisterIfDeclared('idElevator', TD3Elevator.SaveClass, TD3Elevator.RestoreClass);
  // the classes that warned on mc_underground (TD3MiscClasses)
  RegisterIfDeclared('idSpawnableEntity', nil, nil);
  RegisterIfDeclared('idFuncPortal', TD3FuncPortal.SaveClass, TD3FuncPortal.RestoreClass);
  RegisterIfDeclared('idFuncAASObstacle', TD3FuncAasObstacle.SaveClass, TD3FuncAasObstacle.RestoreClass);
  RegisterIfDeclared('idShaking', TD3Shaking.SaveClass, TD3Shaking.RestoreClass);
  RegisterIfDeclared('idFuncSmoke', TD3FuncSmoke.SaveClass, TD3FuncSmoke.RestoreClass);
  RegisterIfDeclared('idTarget_LockDoor', nil, nil);
  RegisterIfDeclared('idTarget_SetKeyVal', nil, nil);
  RegisterIfDeclared('idExplodable', nil, nil);
  RegisterIfDeclared('idBrittleFracture', TD3BrittleFracture.SaveClass, TD3BrittleFracture.RestoreClass);
  RegisterIfDeclared('idEarthQuake', TD3EarthQuake.SaveClass, TD3EarthQuake.RestoreClass);
  RegisterIfDeclared('idPhantomObjects', TD3PhantomObjects.SaveClass, TD3PhantomObjects.RestoreClass);
  // alphalabs2 (#299)
  RegisterIfDeclared('idDamagable', TD3Damagable.SaveClass, TD3Damagable.RestoreClass);
  RegisterIfDeclared('idSecurityCamera', TD3SecurityCamera.SaveClass, TD3SecurityCamera.RestoreClass);
  // enpro (#299)
  RegisterIfDeclared('idActivator', TD3Activator.SaveClass, TD3Activator.RestoreClass);
  RegisterIfDeclared('idTarget_EnableLevelWeapons', nil, nil);
  RegisterIfDeclared('idCombatNode', TD3CombatNode.SaveClass, TD3CombatNode.RestoreClass);
  RegisterIfDeclared('idItemPowerup', TD3ItemPowerup.SaveClass, TD3ItemPowerup.RestoreClass);
  RegisterIfDeclared('idAFEntity_WithAttachedHead', TD3AFEntityWithAttachedHead.SaveClass,
    TD3AFEntityWithAttachedHead.RestoreClass);
  RegisterIfDeclared('idForceField', TD3ForceField.SaveClass, TD3ForceField.RestoreClass);
  // the barrels of mc_underground and their debris (a debris is born after the map: the restore spawns it again)
  RegisterIfDeclared('idBarrel', TD3Barrel.SaveClass, TD3Barrel.RestoreClass);
  RegisterIfDeclared('idExplodingBarrel', TD3ExplodingBarrel.SaveClass, TD3ExplodingBarrel.RestoreClass);
  RegisterIfDeclared('idDebris', TD3Debris.SaveClass, TD3Debris.RestoreClass);
  // the projectiles in the air and the grenade in the hand, born after the map too; the guidance, the soul cube and
  // the beams of the bfg
  RegisterIfDeclared('idProjectile', TD3Projectile.SaveClass, TD3Projectile.RestoreClass);
  RegisterIfDeclared('idGuidedProjectile', TD3GuidedProjectile.SaveClass, TD3GuidedProjectile.RestoreClass);
  RegisterIfDeclared('idSoulCubeMissile', TD3SoulCubeMissile.SaveClass, TD3SoulCubeMissile.RestoreClass);
  RegisterIfDeclared('idBFGProjectile', TD3BFGProjectile.SaveClass, TD3BFGProjectile.RestoreClass);
  // func_beam (#296): its target and master
  RegisterIfDeclared('idBeam', TD3Beam.SaveClass, TD3Beam.RestoreClass);
  // the last declared classes that refused the save (#299)
  RegisterIfDeclared('idPlat', TD3Plat.SaveClass, TD3Plat.RestoreClass);
  RegisterIfDeclared('idTrigger_Timer', TD3TriggerTimer.SaveClass, TD3TriggerTimer.RestoreClass);
  RegisterIfDeclared('idVacuumSeparatorEntity', TD3VacuumSeparator.SaveClass, TD3VacuumSeparator.RestoreClass);
  // nothing of their own in the original: the rise is in the physics of idMover_Periodic, the splat in the events
  RegisterIfDeclared('idRiser', nil, nil);
  RegisterIfDeclared('idFuncSplat', nil, nil);
  // alphalabs3 (#299): the crane, whose fingers are constraints of the figure of idAFEntity_Base, and the trigger of
  // the barrels, whose clip model is the one of the spawn
  RegisterIfDeclared('idAFEntity_ClawFourFingers', nil, nil);
  RegisterIfDeclared('idTrigger_Touch', nil, nil);
  // alphalabs4 (#299): an idAI with two more events, no member of its own
  RegisterIfDeclared('idAI_Vagary', nil, nil);
  // comm1, delta4, delta5, hell1 and hellhole (#299): no member of their own; the triggers of the levels are of the
  // player, the actions of the teleporter of idEntityFx
  RegisterIfDeclared('idTarget_RemoveWeapons', nil, nil);
  RegisterIfDeclared('idTarget_LevelTrigger', nil, nil);
  RegisterIfDeclared('idTarget_EnableStamina', nil, nil);
  RegisterIfDeclared('idTeleporter', nil, nil);
end;

end.
