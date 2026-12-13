{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Doom 3 host library (idCommon and the event   }
{  loop, DUnitX)                                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.D3Host;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.D3Host.Types in '..\IdTech4\D3Host\DelphiDoom.D3Host.Types.pas',
  DelphiDoom.D3Host.Intf in '..\IdTech4\D3Host\DelphiDoom.D3Host.Intf.pas',
  DelphiDoom.D3Host.Input.Types in '..\IdTech4\D3Host\DelphiDoom.D3Host.Input.Types.pas',
  DelphiDoom.D3Host.Input.Intf in '..\IdTech4\D3Host\DelphiDoom.D3Host.Input.Intf.pas',
  DelphiDoom.D3Host.Lifecycle.Intf in '..\IdTech4\D3Host\DelphiDoom.D3Host.Lifecycle.Intf.pas',
  DelphiDoom.D3Host.KeyNames in '..\IdTech4\D3Host\DelphiDoom.D3Host.KeyNames.pas',
  DelphiDoom.D3Host.KeyInput in '..\IdTech4\D3Host\DelphiDoom.D3Host.KeyInput.pas',
  DelphiDoom.D3Host.EditField in '..\IdTech4\D3Host\DelphiDoom.D3Host.EditField.pas',
  DelphiDoom.D3Host.UsercmdGen in '..\IdTech4\D3Host\DelphiDoom.D3Host.UsercmdGen.pas',
  DelphiDoom.D3Host.Console in '..\IdTech4\D3Host\DelphiDoom.D3Host.Console.pas',
  DelphiDoom.D3Host.Lifecycle in '..\IdTech4\D3Host\DelphiDoom.D3Host.Lifecycle.pas',
  DelphiDoom.D3Host.Session.Intf in '..\IdTech4\D3Host\DelphiDoom.D3Host.Session.Intf.pas',
  DelphiDoom.D3Host.Session in '..\IdTech4\D3Host\DelphiDoom.D3Host.Session.pas',
  DelphiDoom.D3Host.SessionCommand in '..\IdTech4\D3Host\DelphiDoom.D3Host.SessionCommand.pas',
  DelphiDoom.D3Host.Printer in '..\IdTech4\D3Host\DelphiDoom.D3Host.Printer.pas',
  DelphiDoom.D3Host.Diagnostics in '..\IdTech4\D3Host\DelphiDoom.D3Host.Diagnostics.pas',
  DelphiDoom.D3Host.ErrorHandler in '..\IdTech4\D3Host\DelphiDoom.D3Host.ErrorHandler.pas',
  DelphiDoom.D3Host.CommandLine in '..\IdTech4\D3Host\DelphiDoom.D3Host.CommandLine.pas',
  DelphiDoom.D3Host.EventLoop in '..\IdTech4\D3Host\DelphiDoom.D3Host.EventLoop.pas',
  DelphiDoom.D3Host.Common in '..\IdTech4\D3Host\DelphiDoom.D3Host.Common.pas',
  DelphiDoom.D3Host.Factory in '..\IdTech4\D3Host\DelphiDoom.D3Host.Factory.pas',
  DelphiDoom.Tests.Shared.Files in 'Source\DelphiDoom.Tests.Shared.Files.pas',
  DelphiDoom.Tests.Shared.Golden in 'Source\DelphiDoom.Tests.Shared.Golden.pas',
  DelphiDoom.Tests.D3Host.World in 'Source\DelphiDoom.Tests.D3Host.World.pas',
  DelphiDoom.Tests.D3Host.Scenario in 'Source\DelphiDoom.Tests.D3Host.Scenario.pas',
  DelphiDoom.Tests.D3Host.Parity in 'Source\DelphiDoom.Tests.D3Host.Parity.pas',
  DelphiDoom.Tests.D3Host.HostWorld in 'Source\DelphiDoom.Tests.D3Host.HostWorld.pas',
  DelphiDoom.Tests.D3Host.HostScenario in 'Source\DelphiDoom.Tests.D3Host.HostScenario.pas',
  DelphiDoom.Tests.IdLib.Fakes in 'Source\DelphiDoom.Tests.IdLib.Fakes.pas',
  DelphiDoom.Tests.DoomScript.Fakes in 'Source\DelphiDoom.Tests.DoomScript.Fakes.pas',
  DelphiDoom.Tests.DoomScript.Rig in 'Source\DelphiDoom.Tests.DoomScript.Rig.pas',
  DelphiDoom.Tests.D3Host.Proof in 'Source\DelphiDoom.Tests.D3Host.Proof.pas',
  DelphiDoom.Tests.D3Host.WorldProof in 'Source\DelphiDoom.Tests.D3Host.WorldProof.pas',
  DelphiDoom.Tests.D3Host.HostParity in 'Source\DelphiDoom.Tests.D3Host.HostParity.pas',
  DelphiDoom.Tests.D3Host.Classes in 'Source\DelphiDoom.Tests.D3Host.Classes.pas',
  DelphiDoom.D3Game.MapCollision.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.MapCollision.Intf.pas',
  DelphiDoom.D3Game.MapScript.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.MapScript.Intf.pas',
  DelphiDoom.D3Game.ScriptClock.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.ScriptClock.Intf.pas',
  DelphiDoom.D3Game.MapCollision in '..\IdTech4\D3Game\DelphiDoom.D3Game.MapCollision.pas',
  DelphiDoom.D3Game.MapScript in '..\IdTech4\D3Game\DelphiDoom.D3Game.MapScript.pas',
  DelphiDoom.D3Game.MapRunner in '..\IdTech4\D3Game\DelphiDoom.D3Game.MapRunner.pas',
  DelphiDoom.Tests.Collision.Support in 'Source\DelphiDoom.Tests.Collision.Support.pas',
  DelphiDoom.Tests.D3Game.FakeScriptClock in 'Source\DelphiDoom.Tests.D3Game.FakeScriptClock.pas',
  DelphiDoom.Tests.D3Game.MapRig in 'Source\DelphiDoom.Tests.D3Game.MapRig.pas',
  DelphiDoom.Tests.D3Game.MapRunner in 'Source\DelphiDoom.Tests.D3Game.MapRunner.pas',
  DelphiDoom.Tests.D3Game.MapCollision in 'Source\DelphiDoom.Tests.D3Game.MapCollision.pas',
  DelphiDoom.Tests.D3Game.ClipModelKeys in 'Source\DelphiDoom.Tests.D3Game.ClipModelKeys.pas',
  DelphiDoom.Tests.D3Game.StaticEntity in 'Source\DelphiDoom.Tests.D3Game.StaticEntity.pas',
  DelphiDoom.D3Game.StaticEntity in '..\IdTech4\D3Game\DelphiDoom.D3Game.StaticEntity.pas',
  DelphiDoom.Tests.D3Game.ShaderParms in 'Source\DelphiDoom.Tests.D3Game.ShaderParms.pas',
  DelphiDoom.Tests.D3Game.Targets in 'Source\DelphiDoom.Tests.D3Game.Targets.pas',
  DelphiDoom.D3Game.Target in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.pas',
  DelphiDoom.D3Game.Target.Remove in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.Remove.pas',
  DelphiDoom.D3Game.Target.Show in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.Show.pas',
  DelphiDoom.D3Game.Target.Damage in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.Damage.pas',
  DelphiDoom.D3Game.Target.SetShaderParm in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.SetShaderParm.pas',
  DelphiDoom.D3Game.Target.SetShaderTime in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.SetShaderTime.pas',
  DelphiDoom.D3Game.Target.FadeEntity in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.FadeEntity.pas',
  DelphiDoom.D3Game.Target.Classes in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.Classes.pas',
  DelphiDoom.D3Game.Target.SessionCommand in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.SessionCommand.pas',
  DelphiDoom.D3Game.Target.EndLevel in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.EndLevel.pas',
  DelphiDoom.D3Game.Target.LightFadeIn in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.LightFadeIn.pas',
  DelphiDoom.D3Game.Target.LightFadeOut in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.LightFadeOut.pas',
  DelphiDoom.D3Game.Light in '..\IdTech4\D3Game\DelphiDoom.D3Game.Light.pas',
  DelphiDoom.D3Game.RenderLight in '..\IdTech4\D3Game\DelphiDoom.D3Game.RenderLight.pas',
  DelphiDoom.Tests.D3Game.Light in 'Source\DelphiDoom.Tests.D3Game.Light.pas',
  DelphiDoom.D3Game.Plat in '..\IdTech4\D3Game\DelphiDoom.D3Game.Plat.pas',
  DelphiDoom.Tests.D3Game.Plat in 'Source\DelphiDoom.Tests.D3Game.Plat.pas',
  DelphiDoom.D3Game.Elevator in '..\IdTech4\D3Game\DelphiDoom.D3Game.Elevator.pas',
  DelphiDoom.Tests.D3Game.Elevator in 'Source\DelphiDoom.Tests.D3Game.Elevator.pas',
  DelphiDoom.D3Game.Item in '..\IdTech4\D3Game\DelphiDoom.D3Game.Item.pas',
  DelphiDoom.Tests.D3Game.Item in 'Source\DelphiDoom.Tests.D3Game.Item.pas',
  DelphiDoom.Geometry.TraceModel.Mass in '..\Framework\Geometry\DelphiDoom.Geometry.TraceModel.Mass.pas',
  DelphiDoom.D3Game.Physics.Impact.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.Physics.Impact.Intf.pas',
  DelphiDoom.D3Game.PhysicsRigidBody in '..\IdTech4\D3Game\DelphiDoom.D3Game.PhysicsRigidBody.pas',
  DelphiDoom.D3Game.CollisionModels.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.CollisionModels.Intf.pas',
  DelphiDoom.D3Game.CollisionModels in '..\IdTech4\D3Game\DelphiDoom.D3Game.CollisionModels.pas',
  DelphiDoom.D3Game.RenderModelCollision.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.RenderModelCollision.Intf.pas',
  DelphiDoom.D3Game.RenderModelCollision in '..\IdTech4\D3Game\DelphiDoom.D3Game.RenderModelCollision.pas',
  DelphiDoom.D3Game.ModelPathResolver in '..\IdTech4\D3Game\DelphiDoom.D3Game.ModelPathResolver.pas',
  DelphiDoom.D3Game.StaticMaterialInfo in '..\IdTech4\D3Game\DelphiDoom.D3Game.StaticMaterialInfo.pas',
  DelphiDoom.Tests.D3Game.AseCube in 'Source\DelphiDoom.Tests.D3Game.AseCube.pas',
  DelphiDoom.Tests.D3Game.StaticMaterialInfo in 'Source\DelphiDoom.Tests.D3Game.StaticMaterialInfo.pas',
  DelphiDoom.Tests.D3Game.RenderModelCollision in 'Source\DelphiDoom.Tests.D3Game.RenderModelCollision.pas',
  DelphiDoom.D3Game.Moveable in '..\IdTech4\D3Game\DelphiDoom.D3Game.Moveable.pas',
  DelphiDoom.Tests.D3Game.Moveable in 'Source\DelphiDoom.Tests.D3Game.Moveable.pas',
  DelphiDoom.D3Game.PathCorner in '..\IdTech4\D3Game\DelphiDoom.D3Game.PathCorner.pas',
  DelphiDoom.D3Game.LocationEntity in '..\IdTech4\D3Game\DelphiDoom.D3Game.LocationEntity.pas',
  DelphiDoom.D3Game.PlayerJournal in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerJournal.pas',
  DelphiDoom.D3Game.PlayerJournal.Types in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerJournal.Types.pas',
  DelphiDoom.D3Game.LocationSeparator in '..\IdTech4\D3Game\DelphiDoom.D3Game.LocationSeparator.pas',
  DelphiDoom.D3Game.SplinePath in '..\IdTech4\D3Game\DelphiDoom.D3Game.SplinePath.pas',
  DelphiDoom.D3Game.Target.Tip in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.Tip.pas',
  DelphiDoom.D3Game.Target.GiveEmail in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.GiveEmail.pas',
  DelphiDoom.D3Game.Target.SetPrimaryObjective in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.SetPrimaryObjective.pas',
  DelphiDoom.D3Game.Target.CallObjectFunction in '..\IdTech4\D3Game\DelphiDoom.D3Game.Target.CallObjectFunction.pas',
  DelphiDoom.D3Game.Item.Pda in '..\IdTech4\D3Game\DelphiDoom.D3Game.Item.Pda.pas',
  DelphiDoom.D3Game.Item.VideoCd in '..\IdTech4\D3Game\DelphiDoom.D3Game.Item.VideoCd.pas',
  DelphiDoom.D3Game.ItemRemover in '..\IdTech4\D3Game\DelphiDoom.D3Game.ItemRemover.pas',
  DelphiDoom.D3Game.ObjectiveComplete in '..\IdTech4\D3Game\DelphiDoom.D3Game.ObjectiveComplete.pas',
  DelphiDoom.D3Game.Objective in '..\IdTech4\D3Game\DelphiDoom.D3Game.Objective.pas',
  DelphiDoom.D3Game.Item.Classes in '..\IdTech4\D3Game\DelphiDoom.D3Game.Item.Classes.pas',
  DelphiDoom.D3Game.Sound in '..\IdTech4\D3Game\DelphiDoom.D3Game.Sound.pas',
  DelphiDoom.D3Game.SoundEmitter in '..\IdTech4\D3Game\DelphiDoom.D3Game.SoundEmitter.pas',
  DelphiDoom.D3Game.RefSound in '..\IdTech4\D3Game\DelphiDoom.D3Game.RefSound.pas',
  DelphiDoom.D3Game.SoundShaders.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.SoundShaders.Intf.pas',
  DelphiDoom.D3Game.DeclSoundShaders in '..\IdTech4\D3Game\DelphiDoom.D3Game.DeclSoundShaders.pas',
  DelphiDoom.D3Game.SysGameEvents in '..\IdTech4\D3Game\DelphiDoom.D3Game.SysGameEvents.pas',
  DelphiDoom.Tests.D3Game.PathCorner in 'Source\DelphiDoom.Tests.D3Game.PathCorner.pas',
  DelphiDoom.Tests.D3Game.LocationEntity in 'Source\DelphiDoom.Tests.D3Game.LocationEntity.pas',
  DelphiDoom.Tests.D3Game.StoryClasses in 'Source\DelphiDoom.Tests.D3Game.StoryClasses.pas',
  DelphiDoom.Tests.D3Game.SysGameEvents in 'Source\DelphiDoom.Tests.D3Game.SysGameEvents.pas',
  DelphiDoom.Tests.D3Game.Sound in 'Source\DelphiDoom.Tests.D3Game.Sound.pas',
  DelphiDoom.Tests.D3Game.SoundEmitter in 'Source\DelphiDoom.Tests.D3Game.SoundEmitter.pas',
  DelphiDoom.D3Game.FuncEmitter in '..\IdTech4\D3Game\DelphiDoom.D3Game.FuncEmitter.pas',
  DelphiDoom.D3Game.FuncSplat in '..\IdTech4\D3Game\DelphiDoom.D3Game.FuncSplat.pas',
  DelphiDoom.Tests.D3Game.FuncEmitter in 'Source\DelphiDoom.Tests.D3Game.FuncEmitter.pas',
  DelphiDoom.Tests.D3Game.FuncSplat in 'Source\DelphiDoom.Tests.D3Game.FuncSplat.pas',
  DelphiDoom.Tests.D3Game.EntitySounds in 'Source\DelphiDoom.Tests.D3Game.EntitySounds.pas',
  DelphiDoom.Tests.D3Game.MoverPeriodic in 'Source\DelphiDoom.Tests.D3Game.MoverPeriodic.pas',
  DelphiDoom.D3Game.Mover.Periodic.Classes in '..\IdTech4\D3Game\DelphiDoom.D3Game.Mover.Periodic.Classes.pas',
  DelphiDoom.D3Game.Mover.Riser in '..\IdTech4\D3Game\DelphiDoom.D3Game.Mover.Riser.pas',
  DelphiDoom.D3Game.Mover.Pendulum in '..\IdTech4\D3Game\DelphiDoom.D3Game.Mover.Pendulum.pas',
  DelphiDoom.D3Game.Mover.Bobber in '..\IdTech4\D3Game\DelphiDoom.D3Game.Mover.Bobber.pas',
  DelphiDoom.D3Game.Mover.Rotater in '..\IdTech4\D3Game\DelphiDoom.D3Game.Mover.Rotater.pas',
  DelphiDoom.D3Game.Mover.Periodic in '..\IdTech4\D3Game\DelphiDoom.D3Game.Mover.Periodic.pas',
  DelphiDoom.D3Game.GravityCVar.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.GravityCVar.Intf.pas',
  DelphiDoom.D3Game.NightmareCVar.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.NightmareCVar.Intf.pas',
  DelphiDoom.Tests.D3Game.FakeNightmareCVar in 'Source\DelphiDoom.Tests.D3Game.FakeNightmareCVar.pas',
  DelphiDoom.Tests.D3Game.SessionCommands in 'Source\DelphiDoom.Tests.D3Game.SessionCommands.pas',
  DelphiDoom.D3Game.PlayerMapLoader in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerMapLoader.pas',
  DelphiDoom.D3Game.ClassBase in '..\IdTech4\D3Game\DelphiDoom.D3Game.ClassBase.pas',
  DelphiDoom.D3Game.ClassSystem in '..\IdTech4\D3Game\DelphiDoom.D3Game.ClassSystem.pas',
  DelphiDoom.D3Game.Clip in '..\IdTech4\D3Game\DelphiDoom.D3Game.Clip.pas',
  DelphiDoom.D3Game.ClipConvert in '..\IdTech4\D3Game\DelphiDoom.D3Game.ClipConvert.pas',
  DelphiDoom.D3Game.ClipModel in '..\IdTech4\D3Game\DelphiDoom.D3Game.ClipModel.pas',
  DelphiDoom.D3Game.Composition in '..\IdTech4\D3Game\DelphiDoom.D3Game.Composition.pas',
  DelphiDoom.D3Game.CVars in '..\IdTech4\D3Game\DelphiDoom.D3Game.CVars.pas',
  DelphiDoom.D3Game.DeclEntityDefs in '..\IdTech4\D3Game\DelphiDoom.D3Game.DeclEntityDefs.pas',
  DelphiDoom.D3Game.Door in '..\IdTech4\D3Game\DelphiDoom.D3Game.Door.pas',
  DelphiDoom.D3Game.Entity in '..\IdTech4\D3Game\DelphiDoom.D3Game.Entity.pas',
  DelphiDoom.D3Game.Inventory in '..\IdTech4\D3Game\DelphiDoom.D3Game.Inventory.pas',
  DelphiDoom.D3Game.EntityEvents in '..\IdTech4\D3Game\DelphiDoom.D3Game.EntityEvents.pas',
  DelphiDoom.D3Game.Errors in '..\IdTech4\D3Game\DelphiDoom.D3Game.Errors.pas',
  DelphiDoom.D3Game.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.Intf.pas',
  DelphiDoom.D3Game.LevelScripts in '..\IdTech4\D3Game\DelphiDoom.D3Game.LevelScripts.pas',
  DelphiDoom.D3Game.Local in '..\IdTech4\D3Game\DelphiDoom.D3Game.Local.pas',
  DelphiDoom.D3Game.LogPrinter in '..\IdTech4\D3Game\DelphiDoom.D3Game.LogPrinter.pas',
  DelphiDoom.D3Game.MapFileSource in '..\IdTech4\D3Game\DelphiDoom.D3Game.MapFileSource.pas',
  DelphiDoom.D3Game.MapSteps.Skill in '..\IdTech4\D3Game\DelphiDoom.D3Game.MapSteps.Skill.pas',
  DelphiDoom.D3Game.MaterialCatalog in '..\IdTech4\D3Game\DelphiDoom.D3Game.MaterialCatalog.pas',
  DelphiDoom.D3Game.Mover in '..\IdTech4\D3Game\DelphiDoom.D3Game.Mover.pas',
  DelphiDoom.D3Game.MoverBinary in '..\IdTech4\D3Game\DelphiDoom.D3Game.MoverBinary.pas',
  DelphiDoom.D3Game.Physics.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.Physics.Intf.pas',
  DelphiDoom.D3Game.PhysicsClip in '..\IdTech4\D3Game\DelphiDoom.D3Game.PhysicsClip.pas',
  DelphiDoom.D3Game.PhysicsParametric in '..\IdTech4\D3Game\DelphiDoom.D3Game.PhysicsParametric.pas',
  DelphiDoom.D3Game.PhysicsStatic in '..\IdTech4\D3Game\DelphiDoom.D3Game.PhysicsStatic.pas',
  DelphiDoom.D3Game.PhysicsTime in '..\IdTech4\D3Game\DelphiDoom.D3Game.PhysicsTime.pas',
  DelphiDoom.D3Game.Player in '..\IdTech4\D3Game\DelphiDoom.D3Game.Player.pas',
  DelphiDoom.D3Game.ScriptBridge in '..\IdTech4\D3Game\DelphiDoom.D3Game.ScriptBridge.pas',
  DelphiDoom.D3Game.ScriptCVars.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.ScriptCVars.Intf.pas',
  DelphiDoom.D3Game.ScriptHost in '..\IdTech4\D3Game\DelphiDoom.D3Game.ScriptHost.pas',
  DelphiDoom.D3Game.ScriptWorld in '..\IdTech4\D3Game\DelphiDoom.D3Game.ScriptWorld.pas',
  DelphiDoom.D3Game.EventCatalog in '..\IdTech4\D3Game\DelphiDoom.D3Game.EventCatalog.pas',
  DelphiDoom.D3Game.SysWorldEvents in '..\IdTech4\D3Game\DelphiDoom.D3Game.SysWorldEvents.pas',
  DelphiDoom.D3Game.Settings in '..\IdTech4\D3Game\DelphiDoom.D3Game.Settings.pas',
  DelphiDoom.D3Game.SkillCVar.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.SkillCVar.Intf.pas',
  DelphiDoom.D3Game.Trigger.Count in '..\IdTech4\D3Game\DelphiDoom.D3Game.Trigger.Count.pas',
  DelphiDoom.D3Game.Trigger.EntityName in '..\IdTech4\D3Game\DelphiDoom.D3Game.Trigger.EntityName.pas',
  DelphiDoom.D3Game.Trigger.Fade in '..\IdTech4\D3Game\DelphiDoom.D3Game.Trigger.Fade.pas',
  DelphiDoom.D3Game.Trigger.Hurt in '..\IdTech4\D3Game\DelphiDoom.D3Game.Trigger.Hurt.pas',
  DelphiDoom.D3Game.Trigger.Multi in '..\IdTech4\D3Game\DelphiDoom.D3Game.Trigger.Multi.pas',
  DelphiDoom.D3Game.Trigger in '..\IdTech4\D3Game\DelphiDoom.D3Game.Trigger.pas',
  DelphiDoom.D3Game.Trigger.Timer in '..\IdTech4\D3Game\DelphiDoom.D3Game.Trigger.Timer.pas',
  DelphiDoom.D3Game.Types in '..\IdTech4\D3Game\DelphiDoom.D3Game.Types.pas',
  DelphiDoom.D3Game.WorldClasses in '..\IdTech4\D3Game\DelphiDoom.D3Game.WorldClasses.pas',
  DelphiDoom.D3Game.Worldspawn in '..\IdTech4\D3Game\DelphiDoom.D3Game.Worldspawn.pas',
  DelphiDoom.Doom3.Application in '..\IdTech4\Doom3\DelphiDoom.Doom3.Application.pas',
  DelphiDoom.Doom3.ConsoleSubsystem in '..\IdTech4\Doom3\DelphiDoom.Doom3.ConsoleSubsystem.pas',
  DelphiDoom.Doom3.CVars in '..\IdTech4\Doom3\DelphiDoom.Doom3.CVars.pas',
  DelphiDoom.Doom3.DeclSubsystem in '..\IdTech4\Doom3\DelphiDoom.Doom3.DeclSubsystem.pas',
  DelphiDoom.Doom3.Engine in '..\IdTech4\Doom3\DelphiDoom.Doom3.Engine.pas',
  DelphiDoom.Doom3.EngineFile in '..\IdTech4\Doom3\DelphiDoom.Doom3.EngineFile.pas',
  DelphiDoom.Doom3.EngineLinks in '..\IdTech4\Doom3\DelphiDoom.Doom3.EngineLinks.pas',
  DelphiDoom.Doom3.EngineLog in '..\IdTech4\Doom3\DelphiDoom.Doom3.EngineLog.pas',
  DelphiDoom.Doom3.EngineSteps in '..\IdTech4\Doom3\DelphiDoom.Doom3.EngineSteps.pas',
  DelphiDoom.Doom3.Files in '..\IdTech4\Doom3\DelphiDoom.Doom3.Files.pas',
  DelphiDoom.Doom3.HeadlessStubs in '..\IdTech4\Doom3\DelphiDoom.Doom3.HeadlessStubs.pas',
  DelphiDoom.Doom3.HostControls in '..\IdTech4\Doom3\DelphiDoom.Doom3.HostControls.pas',
  DelphiDoom.Doom3.ProcessSystem in '..\IdTech4\Doom3\DelphiDoom.Doom3.ProcessSystem.pas',
  DelphiDoom.Doom3.Types in '..\IdTech4\Doom3\DelphiDoom.Doom3.Types.pas',
  DelphiDoom.Tests.Wad.MemoryDisk in 'Source\DelphiDoom.Tests.Wad.MemoryDisk.pas',
  DelphiDoom.Tests.Wad.MemoryWriteDisk in 'Source\DelphiDoom.Tests.Wad.MemoryWriteDisk.pas',
  DelphiDoom.Tests.D3Game.SyntheticData in 'Source\DelphiDoom.Tests.D3Game.SyntheticData.pas',
  DelphiDoom.Tests.D3Game.Composition in 'Source\DelphiDoom.Tests.D3Game.Composition.pas',
  DelphiDoom.Tests.D3Game.EventCatalog in 'Source\DelphiDoom.Tests.D3Game.EventCatalog.pas',
  DelphiDoom.Tests.D3Game.SysWorldEvents in 'Source\DelphiDoom.Tests.D3Game.SysWorldEvents.pas',
  DelphiDoom.Tests.Doom3.Application in 'Source\DelphiDoom.Tests.Doom3.Application.pas',
  DelphiDoom.Tests.Doom3.CVars in 'Source\DelphiDoom.Tests.Doom3.CVars.pas',
  DelphiDoom.Tests.D3Game.PlayerMapLoader in 'Source\DelphiDoom.Tests.D3Game.PlayerMapLoader.pas';

var
  Runner: ITestRunner;
  Results: IRunResults;
  Logger: ITestLogger;
  NUnitLogger: ITestLogger;

begin
  try
    TDUnitX.CheckCommandLine;
    Runner := TDUnitX.CreateRunner;
    Runner.UseRTTI := True;
    Runner.FailsOnNoAsserts := False;

    Logger := TDUnitXConsoleLogger.Create(True);
    Runner.AddLogger(Logger);
    NUnitLogger := TDUnitXXMLNUnitFileLogger.Create(TDUnitX.Options.XMLOutputFile);
    Runner.AddLogger(NUnitLogger);

    Results := Runner.Execute;
    if not Results.AllPassed then
      System.ExitCode := EXIT_ERRORS;

{$IFNDEF CI}
    if TDUnitX.Options.ExitBehavior = TDUnitXExitBehavior.Pause then
    begin
      System.Write('Done.. press <Enter> key to quit.');
      System.Readln;
    end;
{$ENDIF}
  except
    on E: Exception do
      System.Writeln(E.ClassName, ': ', E.Message);
  end;
end.
