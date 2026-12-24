{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library (DUnitX)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later: see           }
{  Games\Xcom\Formats\README.md)                                                  }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.XcomBattle;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Tests.XcomMod.DiskModFiles in 'Source\DelphiDoom.Tests.XcomMod.DiskModFiles.pas',
  DelphiDoom.Tests.XcomMod.RealData in 'Source\DelphiDoom.Tests.XcomMod.RealData.pas',
  DelphiDoom.Tests.XcomBattle.Model in 'Source\DelphiDoom.Tests.XcomBattle.Model.pas',
  DelphiDoom.Tests.XcomBattle.OverlapItemsParity in 'Source\DelphiDoom.Tests.XcomBattle.OverlapItemsParity.pas',
  DelphiDoom.Tests.XcomBattle.PlayerAreasParity in 'Source\DelphiDoom.Tests.XcomBattle.PlayerAreasParity.pas',
  DelphiDoom.Tests.XcomBattle.RealTileEngine in 'Source\DelphiDoom.Tests.XcomBattle.RealTileEngine.pas',
  DelphiDoom.Tests.XcomBattle.GameData in 'Source\DelphiDoom.Tests.XcomBattle.GameData.pas',
  DelphiDoom.Tests.XcomBattle.RealPathfinding in 'Source\DelphiDoom.Tests.XcomBattle.RealPathfinding.pas',
  DelphiDoom.Tests.XcomBattle.RealBattle in 'Source\DelphiDoom.Tests.XcomBattle.RealBattle.pas',
  DelphiDoom.Tests.XcomBattle.RealGenerator in 'Source\DelphiDoom.Tests.XcomBattle.RealGenerator.pas',
  DelphiDoom.Tests.XcomBattle.RealSaveLink in 'Source\DelphiDoom.Tests.XcomBattle.RealSaveLink.pas',
  DelphiDoom.Tests.XcomBattle.RealProjectile in 'Source\DelphiDoom.Tests.XcomBattle.RealProjectile.pas',
  DelphiDoom.Tests.XcomBattle.Trajectory in 'Source\DelphiDoom.Tests.XcomBattle.Trajectory.pas',
  DelphiDoom.Tests.XcomBattle.StepUndo in 'Source\DelphiDoom.Tests.XcomBattle.StepUndo.pas',
  DelphiDoom.Tests.XcomBattle.UnmovedUnits in 'Source\DelphiDoom.Tests.XcomBattle.UnmovedUnits.pas',
  DelphiDoom.Tests.XcomBattle.CrosshairAccuracy in 'Source\DelphiDoom.Tests.XcomBattle.CrosshairAccuracy.pas',
  DelphiDoom.Tests.XcomBattle.RealAI in'Source\DelphiDoom.Tests.XcomBattle.RealAI.pas',
  DelphiDoom.Tests.XcomBattle.RealBattlescape in 'Source\DelphiDoom.Tests.XcomBattle.RealBattlescape.pas',
  DelphiDoom.Tests.XcomBattle.Scene in 'Source\DelphiDoom.Tests.XcomBattle.Scene.pas',
  DelphiDoom.Tests.XcomBattle.BattleUnit in 'Source\DelphiDoom.Tests.XcomBattle.BattleUnit.pas',
  DelphiDoom.Tests.XcomBattle.BattlescapeGame in 'Source\DelphiDoom.Tests.XcomBattle.BattlescapeGame.pas',
  DelphiDoom.Tests.XcomBattle.ProjectileFlyState in 'Source\DelphiDoom.Tests.XcomBattle.ProjectileFlyState.pas',
  DelphiDoom.Tests.XcomBattle.PathfindingPreview in 'Source\DelphiDoom.Tests.XcomBattle.PathfindingPreview.pas',
  DelphiDoom.Tests.XcomBattle.UnitWalkState in 'Source\DelphiDoom.Tests.XcomBattle.UnitWalkState.pas',
  DelphiDoom.Tests.XcomBattle.ExplosionState in 'Source\DelphiDoom.Tests.XcomBattle.ExplosionState.pas',
  DelphiDoom.Tests.XcomBattle.SavedBattle in 'Source\DelphiDoom.Tests.XcomBattle.SavedBattle.pas',
  DelphiDoom.Tests.XcomBattle.TileYaml in 'Source\DelphiDoom.Tests.XcomBattle.TileYaml.pas',
  DelphiDoom.Tests.XcomBattle.ItemScavenger in 'Source\DelphiDoom.Tests.XcomBattle.ItemScavenger.pas',
  DelphiDoom.Tests.XcomBattle.UnitFallState in 'Source\DelphiDoom.Tests.XcomBattle.UnitFallState.pas',
  DelphiDoom.Tests.XcomBattlescape.Particle in 'Source\DelphiDoom.Tests.XcomBattlescape.Particle.pas',
  DelphiDoom.Tests.XcomBattlescape.WalkSmoother in 'Source\DelphiDoom.Tests.XcomBattlescape.WalkSmoother.pas',
  DelphiDoom.Tests.XcomBattlescape.SpritePhase in 'Source\DelphiDoom.Tests.XcomBattlescape.SpritePhase.pas',
  DelphiDoom.Tests.XcomBattlescape.CameraGlide in 'Source\DelphiDoom.Tests.XcomBattlescape.CameraGlide.pas',
  DelphiDoom.Tests.XcomBattlescape.Camera in 'Source\DelphiDoom.Tests.XcomBattlescape.Camera.pas',
  DelphiDoom.Tests.XcomBattlescape.ModSprites in 'Source\DelphiDoom.Tests.XcomBattlescape.ModSprites.pas',
  DelphiDoom.Tests.XcomBattlescape.MapDraw in 'Source\DelphiDoom.Tests.XcomBattlescape.MapDraw.pas',
  DelphiDoom.Tests.XcomBattlescape.LightGeometry in 'Source\DelphiDoom.Tests.XcomBattlescape.LightGeometry.pas',
  DelphiDoom.Tests.XcomBattlescape.TileLight in 'Source\DelphiDoom.Tests.XcomBattlescape.TileLight.pas',
  DelphiDoom.Tests.XcomBattlescape.LightPainter in 'Source\DelphiDoom.Tests.XcomBattlescape.LightPainter.pas',
  DelphiDoom.Tests.XcomBattlescape.LightReference in 'Source\DelphiDoom.Tests.XcomBattlescape.LightReference.pas',
  DelphiDoom.Tests.XcomBattlescape.LightParity in 'Source\DelphiDoom.Tests.XcomBattlescape.LightParity.pas',
  DelphiDoom.Tests.XcomBattlescape.LightPaintCache in 'Source\DelphiDoom.Tests.XcomBattlescape.LightPaintCache.pas',
  DelphiDoom.Tests.XcomBattlescape.GlowLayer in 'Source\DelphiDoom.Tests.XcomBattlescape.GlowLayer.pas',
  DelphiDoom.Tests.XcomBattlescape.TransparencyTable in 'Source\DelphiDoom.Tests.XcomBattlescape.TransparencyTable.pas',
  DelphiDoom.Tests.XcomBattlescape.TransparencyTableParity in 'Source\DelphiDoom.Tests.XcomBattlescape.TransparencyTableParity.pas',
  DelphiDoom.Tests.XcomBattlescape.GlowLayerParity in 'Source\DelphiDoom.Tests.XcomBattlescape.GlowLayerParity.pas',
  DelphiDoom.Tests.XcomBattlescape.UnitSprite in 'Source\DelphiDoom.Tests.XcomBattlescape.UnitSprite.pas',
  DelphiDoom.Tests.XcomBattle.KillStatistics in 'Source\DelphiDoom.Tests.XcomBattle.KillStatistics.pas',
  DelphiDoom.Tests.XcomBattle.ShotRanges in 'Source\DelphiDoom.Tests.XcomBattle.ShotRanges.pas';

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