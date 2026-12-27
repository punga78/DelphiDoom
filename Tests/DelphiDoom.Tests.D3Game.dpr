{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Doom 3 game library (idClass, the entity      }
{  table, spawning, DUnitX)                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.D3Game;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.D3Game.Types in '..\IdTech4\D3Game\DelphiDoom.D3Game.Types.pas',
  DelphiDoom.D3Game.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.Intf.pas',
  DelphiDoom.D3Game.Errors in '..\IdTech4\D3Game\DelphiDoom.D3Game.Errors.pas',
  DelphiDoom.D3Game.ClassBase in '..\IdTech4\D3Game\DelphiDoom.D3Game.ClassBase.pas',
  DelphiDoom.D3Game.ClassSystem in '..\IdTech4\D3Game\DelphiDoom.D3Game.ClassSystem.pas',
  DelphiDoom.D3Game.Entity in '..\IdTech4\D3Game\DelphiDoom.D3Game.Entity.pas',
  DelphiDoom.D3Game.Inventory in '..\IdTech4\D3Game\DelphiDoom.D3Game.Inventory.pas',
  DelphiDoom.D3Game.HudGui.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.HudGui.Intf.pas',
  DelphiDoom.D3Game.HudCVars.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.HudCVars.Intf.pas',
  DelphiDoom.D3Game.HudGuis.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.HudGuis.Intf.pas',
  DelphiDoom.D3Game.HudCVars in '..\IdTech4\D3Game\DelphiDoom.D3Game.HudCVars.pas',
  DelphiDoom.D3Game.PlayerHud.Types in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerHud.Types.pas',
  DelphiDoom.D3Game.PlayerHud in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerHud.pas',
  DelphiDoom.D3Game.PlayerHudRunner in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerHudRunner.pas',
  DelphiDoom.D3Host.Input.Types in '..\IdTech4\D3Host\DelphiDoom.D3Host.Input.Types.pas',
  DelphiDoom.D3Game.PlayerJournal in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerJournal.pas',
  DelphiDoom.D3Game.PlayerItems in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerItems.pas',
  DelphiDoom.D3Game.PlayerPda in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerPda.pas',
  DelphiDoom.D3Game.PlayerPda.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerPda.Intf.pas',
  DelphiDoom.D3Game.PlayerPdaServices in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerPdaServices.pas',
  DelphiDoom.D3Game.Player.PdaEvents in '..\IdTech4\D3Game\DelphiDoom.D3Game.Player.PdaEvents.pas',
  DelphiDoom.D3Game.PlayerJournal.Types in '..\IdTech4\D3Game\DelphiDoom.D3Game.PlayerJournal.Types.pas',
  DelphiDoom.D3Game.Local in '..\IdTech4\D3Game\DelphiDoom.D3Game.Local.pas',
  DelphiDoom.D3Game.ActorScripts.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.ActorScripts.Intf.pas',
  DelphiDoom.D3Game.Camera in '..\IdTech4\D3Game\DelphiDoom.D3Game.Camera.pas',
  DelphiDoom.D3Game.Camera.Types in '..\IdTech4\D3Game\DelphiDoom.D3Game.Camera.Types.pas',
  DelphiDoom.D3Game.ViewFov in '..\IdTech4\D3Game\DelphiDoom.D3Game.ViewFov.pas',
  DelphiDoom.Tests.Shared.Files in 'Source\DelphiDoom.Tests.Shared.Files.pas',
  DelphiDoom.Tests.Shared.Golden in 'Source\DelphiDoom.Tests.Shared.Golden.pas',
  DelphiDoom.Tests.D3Game.World in 'Source\DelphiDoom.Tests.D3Game.World.pas',
  DelphiDoom.Tests.D3Game.Classes in 'Source\DelphiDoom.Tests.D3Game.Classes.pas',
  DelphiDoom.Tests.D3Game.Rig in 'Source\DelphiDoom.Tests.D3Game.Rig.pas',
  DelphiDoom.Tests.D3Game.Scenario in 'Source\DelphiDoom.Tests.D3Game.Scenario.pas',
  DelphiDoom.Tests.D3Game.Parity in 'Source\DelphiDoom.Tests.D3Game.Parity.pas',
  DelphiDoom.Tests.D3Game.DamageEffectsParity in 'Source\DelphiDoom.Tests.D3Game.DamageEffectsParity.pas',
  DelphiDoom.Tests.D3Game.SmokeParity in 'Source\DelphiDoom.Tests.D3Game.SmokeParity.pas',
  DelphiDoom.Tests.D3Game.MissileScenario in 'Source\DelphiDoom.Tests.D3Game.MissileScenario.pas',
  DelphiDoom.Tests.D3Game.MissileParity in 'Source\DelphiDoom.Tests.D3Game.MissileParity.pas',
  DelphiDoom.Tests.D3Game.AIMoveScenario in 'Source\DelphiDoom.Tests.D3Game.AIMoveScenario.pas',
  DelphiDoom.Tests.D3Game.AIMoveParity in 'Source\DelphiDoom.Tests.D3Game.AIMoveParity.pas',
  DelphiDoom.Tests.D3Game.EnemyLists in 'Source\DelphiDoom.Tests.D3Game.EnemyLists.pas',
  DelphiDoom.Tests.D3Game.PushScenario in 'Source\DelphiDoom.Tests.D3Game.PushScenario.pas',
  DelphiDoom.Tests.D3Game.PushParity in 'Source\DelphiDoom.Tests.D3Game.PushParity.pas',
  DelphiDoom.Tests.D3Game.SightNavigator in 'Source\DelphiDoom.Tests.D3Game.SightNavigator.pas',
  DelphiDoom.Tests.D3Game.SightScenario in 'Source\DelphiDoom.Tests.D3Game.SightScenario.pas',
  DelphiDoom.Tests.D3Game.SightParity in 'Source\DelphiDoom.Tests.D3Game.SightParity.pas',
  DelphiDoom.Tests.D3Game.WeaponScenario in 'Source\DelphiDoom.Tests.D3Game.WeaponScenario.pas',
  DelphiDoom.Tests.D3Game.WeaponParity in 'Source\DelphiDoom.Tests.D3Game.WeaponParity.pas',
  DelphiDoom.Tests.D3Game.WeaponHeldProjectile in 'Source\DelphiDoom.Tests.D3Game.WeaponHeldProjectile.pas',
  DelphiDoom.Tests.D3Game.ViewScenario in 'Source\DelphiDoom.Tests.D3Game.ViewScenario.pas',
  DelphiDoom.Tests.D3Game.ViewParity in 'Source\DelphiDoom.Tests.D3Game.ViewParity.pas',
  DelphiDoom.Tests.D3Game.FakePlaneWorld in 'Source\DelphiDoom.Tests.D3Game.FakePlaneWorld.pas',
  DelphiDoom.Tests.D3Game.FakePlayerPhysicsOwner in 'Source\DelphiDoom.Tests.D3Game.FakePlayerPhysicsOwner.pas',
  DelphiDoom.Tests.D3Game.PhysPlayerScenario in 'Source\DelphiDoom.Tests.D3Game.PhysPlayerScenario.pas',
  DelphiDoom.Tests.D3Game.PhysPlayerParity in 'Source\DelphiDoom.Tests.D3Game.PhysPlayerParity.pas',
  DelphiDoom.Tests.D3Game.PhysicsPlayerMass in 'Source\DelphiDoom.Tests.D3Game.PhysicsPlayerMass.pas',
  DelphiDoom.Tests.D3Game.TestUsercmds in 'Source\DelphiDoom.Tests.D3Game.TestUsercmds.pas',
  DelphiDoom.D3Host.Session.Intf in '..\IdTech4\D3Host\DelphiDoom.D3Host.Session.Intf.pas',
  DelphiDoom.D3Game.MapChange in '..\IdTech4\D3Game\DelphiDoom.D3Game.MapChange.pas',
  DelphiDoom.Tests.D3Game.MapChange in 'Source\DelphiDoom.Tests.D3Game.MapChange.pas',
  DelphiDoom.Tests.D3Game.FakeLightDefs in 'Source\DelphiDoom.Tests.D3Game.FakeLightDefs.pas',
  DelphiDoom.Tests.D3Game.FakeFlashTrace in 'Source\DelphiDoom.Tests.D3Game.FakeFlashTrace.pas',
  DelphiDoom.Tests.D3Game.WeaponFlashLight in 'Source\DelphiDoom.Tests.D3Game.WeaponFlashLight.pas',
  DelphiDoom.Tests.D3Game.Units in 'Source\DelphiDoom.Tests.D3Game.Units.pas',
  DelphiDoom.Tests.D3Game.WorldRig in 'Source\DelphiDoom.Tests.D3Game.WorldRig.pas',
  DelphiDoom.Tests.D3Game.Triggers in 'Source\DelphiDoom.Tests.D3Game.Triggers.pas',
  DelphiDoom.Tests.D3Game.Movers in 'Source\DelphiDoom.Tests.D3Game.Movers.pas',
  DelphiDoom.Tests.D3Game.WorldScenario in 'Source\DelphiDoom.Tests.D3Game.WorldScenario.pas',
  DelphiDoom.Tests.D3Game.WorldParity in 'Source\DelphiDoom.Tests.D3Game.WorldParity.pas',
  DelphiDoom.Tests.D3Game.ClipRig in 'Source\DelphiDoom.Tests.D3Game.ClipRig.pas',
  DelphiDoom.Tests.D3Game.ClipScenario in 'Source\DelphiDoom.Tests.D3Game.ClipScenario.pas',
  DelphiDoom.Tests.D3Game.ClipParity in 'Source\DelphiDoom.Tests.D3Game.ClipParity.pas',
  DelphiDoom.Tests.D3Game.ClipShutdown in 'Source\DelphiDoom.Tests.D3Game.ClipShutdown.pas',
  DelphiDoom.Tests.D3Game.PlayerHealthPool in 'Source\DelphiDoom.Tests.D3Game.PlayerHealthPool.pas',
  DelphiDoom.Tests.D3Game.PlayerHits in 'Source\DelphiDoom.Tests.D3Game.PlayerHits.pas',
  DelphiDoom.Tests.D3Game.Player in 'Source\DelphiDoom.Tests.D3Game.Player.pas',
  DelphiDoom.Tests.D3Game.Inventory in 'Source\DelphiDoom.Tests.D3Game.Inventory.pas',
  DelphiDoom.Tests.D3Game.FakeHudGuis in 'Source\DelphiDoom.Tests.D3Game.FakeHudGuis.pas',
  DelphiDoom.Tests.D3Game.PlayerHud in 'Source\DelphiDoom.Tests.D3Game.PlayerHud.pas',
  DelphiDoom.Tests.D3Game.PlayerHudScenario in 'Source\DelphiDoom.Tests.D3Game.PlayerHudScenario.pas',
  DelphiDoom.Tests.D3Game.PlayerHudParity in 'Source\DelphiDoom.Tests.D3Game.PlayerHudParity.pas',
  DelphiDoom.Tests.D3Game.PlayerWeapons in 'Source\DelphiDoom.Tests.D3Game.PlayerWeapons.pas',
  DelphiDoom.Tests.D3Game.PlayerPowerUps in 'Source\DelphiDoom.Tests.D3Game.PlayerPowerUps.pas',
  DelphiDoom.D3Game.EntityGuiSet in '..\IdTech4\D3Game\DelphiDoom.D3Game.EntityGuiSet.pas',
  DelphiDoom.D3Game.GuiSave in '..\IdTech4\D3Game\DelphiDoom.D3Game.GuiSave.pas',
  DelphiDoom.Tests.D3Game.EntityGuiSet in 'Source\DelphiDoom.Tests.D3Game.EntityGuiSet.pas',
  DelphiDoom.Tests.D3Game.FakeWeaponScripts in 'Source\DelphiDoom.Tests.D3Game.FakeWeaponScripts.pas',
  DelphiDoom.Tests.D3Game.WeaponScript in 'Source\DelphiDoom.Tests.D3Game.WeaponScript.pas',
  DelphiDoom.Tests.D3Game.FakeLevelScripts in 'Source\DelphiDoom.Tests.D3Game.FakeLevelScripts.pas',
  DelphiDoom.Tests.D3Game.FakeWorldCVars in 'Source\DelphiDoom.Tests.D3Game.FakeWorldCVars.pas',
  DelphiDoom.Tests.D3Game.Worldspawn in 'Source\DelphiDoom.Tests.D3Game.Worldspawn.pas',
  DelphiDoom.D3Game.ScriptCVars.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.ScriptCVars.Intf.pas',
  DelphiDoom.D3Game.SkillCVar.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.SkillCVar.Intf.pas',
  DelphiDoom.D3Game.NightmareCVar.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.NightmareCVar.Intf.pas',
  DelphiDoom.D3Game.CVars in '..\IdTech4\D3Game\DelphiDoom.D3Game.CVars.pas',
  DelphiDoom.D3Game.MaterialCatalog in '..\IdTech4\D3Game\DelphiDoom.D3Game.MaterialCatalog.pas',
  DelphiDoom.D3Game.ScriptHost in '..\IdTech4\D3Game\DelphiDoom.D3Game.ScriptHost.pas',
  DelphiDoom.D3Game.ScriptWorld in '..\IdTech4\D3Game\DelphiDoom.D3Game.ScriptWorld.pas',
  DelphiDoom.D3Game.MapSteps.Skill in '..\IdTech4\D3Game\DelphiDoom.D3Game.MapSteps.Skill.pas',
  DelphiDoom.Tests.IdLib.Fakes in 'Source\DelphiDoom.Tests.IdLib.Fakes.pas',
  DelphiDoom.Tests.DoomScript.Fakes in 'Source\DelphiDoom.Tests.DoomScript.Fakes.pas',
  DelphiDoom.Tests.DoomScript.Rig in 'Source\DelphiDoom.Tests.DoomScript.Rig.pas',
  DelphiDoom.Tests.D3Game.CVars in 'Source\DelphiDoom.Tests.D3Game.CVars.pas',
  DelphiDoom.Tests.D3Game.MaterialCatalog in 'Source\DelphiDoom.Tests.D3Game.MaterialCatalog.pas',
  DelphiDoom.Tests.D3Game.SurfaceTypes in 'Source\DelphiDoom.Tests.D3Game.SurfaceTypes.pas',
  DelphiDoom.Tests.D3Game.ScriptWorld in 'Source\DelphiDoom.Tests.D3Game.ScriptWorld.pas',
  DelphiDoom.Tests.D3Game.ScriptHost in 'Source\DelphiDoom.Tests.D3Game.ScriptHost.pas',
  DelphiDoom.Tests.D3Game.ViewFov in 'Source\DelphiDoom.Tests.D3Game.ViewFov.pas',
  DelphiDoom.Tests.D3Game.PlayerJournal in 'Source\DelphiDoom.Tests.D3Game.PlayerJournal.pas',
  DelphiDoom.Tests.D3Game.PlayerItems in 'Source\DelphiDoom.Tests.D3Game.PlayerItems.pas',
  DelphiDoom.Tests.D3Game.PlayerPda in 'Source\DelphiDoom.Tests.D3Game.PlayerPda.pas',
  DelphiDoom.Tests.D3Game.SkillMapSteps in 'Source\DelphiDoom.Tests.D3Game.SkillMapSteps.pas',
  DelphiDoom.Tests.D3Game.PlayerBodyAngles in 'Source\DelphiDoom.Tests.D3Game.PlayerBodyAngles.pas',
  DelphiDoom.Tests.D3Game.PlayerConditionRules in 'Source\DelphiDoom.Tests.D3Game.PlayerConditionRules.pas',
  DelphiDoom.Tests.D3Game.BodyScenario in 'Source\DelphiDoom.Tests.D3Game.BodyScenario.pas',
  DelphiDoom.Tests.D3Game.BodyParity in 'Source\DelphiDoom.Tests.D3Game.BodyParity.pas',
  DelphiDoom.Tests.D3Game.PlayerDamageScenario in 'Source\DelphiDoom.Tests.D3Game.PlayerDamageScenario.pas',
  DelphiDoom.Tests.D3Game.PlayerDamageParity in 'Source\DelphiDoom.Tests.D3Game.PlayerDamageParity.pas',
  DelphiDoom.Tests.D3Game.AIAlert in 'Source\DelphiDoom.Tests.D3Game.AIAlert.pas',
  DelphiDoom.D3Game.SaveGame.Intf in '..\IdTech4\D3Game\DelphiDoom.D3Game.SaveGame.Intf.pas',
  DelphiDoom.D3Game.SaveGame in '..\IdTech4\D3Game\DelphiDoom.D3Game.SaveGame.pas',
  DelphiDoom.D3Game.RestoreGame in '..\IdTech4\D3Game\DelphiDoom.D3Game.RestoreGame.pas',
  DelphiDoom.D3Game.SaveClassTable in '..\IdTech4\D3Game\DelphiDoom.D3Game.SaveClassTable.pas',
  DelphiDoom.Tests.D3Game.SaveClasses in 'Source\DelphiDoom.Tests.D3Game.SaveClasses.pas',
  DelphiDoom.Tests.D3Game.SaveGameParity in 'Source\DelphiDoom.Tests.D3Game.SaveGameParity.pas',
  DelphiDoom.Tests.D3Game.SaveClassTable in 'Source\DelphiDoom.Tests.D3Game.SaveClassTable.pas',
  DelphiDoom.Tests.D3Game.FakeSaveClasses in 'Source\DelphiDoom.Tests.D3Game.FakeSaveClasses.pas',
  DelphiDoom.Tests.D3Game.PlayerViewFade in 'Source\DelphiDoom.Tests.D3Game.PlayerViewFade.pas',
  DelphiDoom.Tests.D3Game.FakeWeaponMeleeHost in 'Source\DelphiDoom.Tests.D3Game.FakeWeaponMeleeHost.pas',
  DelphiDoom.Tests.D3Game.WeaponMelee in 'Source\DelphiDoom.Tests.D3Game.WeaponMelee.pas';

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
