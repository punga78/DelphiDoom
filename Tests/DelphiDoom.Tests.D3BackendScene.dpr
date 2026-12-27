{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the scene adapter of the Doom 3 backend (from the }
{  frontend of IdTech4\D3Render to the view of IdTech4\D3Backend, DUnitX)      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.D3BackendScene;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Tests.Shared.Files in 'Source\DelphiDoom.Tests.Shared.Files.pas',
  DelphiDoom.Tests.D3Backend.FakeRecorder in 'Source\DelphiDoom.Tests.D3Backend.FakeRecorder.pas',
  DelphiDoom.Tests.D3Backend.LineLog in 'Source\DelphiDoom.Tests.D3Backend.LineLog.pas',
  DelphiDoom.Tests.D3Backend.FakeMaterial in 'Source\DelphiDoom.Tests.D3Backend.FakeMaterial.pas',
  DelphiDoom.Tests.D3Backend.FakeViewPasses in 'Source\DelphiDoom.Tests.D3Backend.FakeViewPasses.pas',
  DelphiDoom.Tests.D3Backend.FakeWindow in 'Source\DelphiDoom.Tests.D3Backend.FakeWindow.pas',
  DelphiDoom.Tests.D3Backend.BackendScenario in 'Source\DelphiDoom.Tests.D3Backend.BackendScenario.pas',
  DelphiDoom.Tests.D3Backend.FakeRenderDefs in 'Source\DelphiDoom.Tests.D3Backend.FakeRenderDefs.pas',
  DelphiDoom.Tests.D3Backend.FakeMaterials in 'Source\DelphiDoom.Tests.D3Backend.FakeMaterials.pas',
  DelphiDoom.Tests.D3Backend.FakeShadowAdapter in 'Source\DelphiDoom.Tests.D3Backend.FakeShadowAdapter.pas',
  DelphiDoom.Tests.D3Backend.FakeImageNumbers in 'Source\DelphiDoom.Tests.D3Backend.FakeImageNumbers.pas',
  DelphiDoom.Tests.D3Backend.FakeNamingResolver in 'Source\DelphiDoom.Tests.D3Backend.FakeNamingResolver.pas',
  DelphiDoom.Tests.D3Backend.DrawVertConverter in 'Source\DelphiDoom.Tests.D3Backend.DrawVertConverter.pas',
  DelphiDoom.Tests.D3Backend.DeclMaterial in 'Source\DelphiDoom.Tests.D3Backend.DeclMaterial.pas',
  DelphiDoom.Tests.D3Backend.SceneAdapter in 'Source\DelphiDoom.Tests.D3Backend.SceneAdapter.pas',
  DelphiDoom.Tests.D3Backend.ScenarioWriter in 'Source\DelphiDoom.Tests.D3Backend.ScenarioWriter.pas',
  DelphiDoom.Tests.D3Backend.SceneMarsCity in 'Source\DelphiDoom.Tests.D3Backend.SceneMarsCity.pas',
  DelphiDoom.Tests.D3Backend.FolderProgramSource in 'Source\DelphiDoom.Tests.D3Backend.FolderProgramSource.pas',
  DelphiDoom.Tests.D3Backend.GameFsProgramSource in 'Source\DelphiDoom.Tests.D3Backend.GameFsProgramSource.pas',
  DelphiDoom.Tests.D3Backend.ProgramsLog in 'Source\DelphiDoom.Tests.D3Backend.ProgramsLog.pas',
  DelphiDoom.Tests.D3Backend.ProgramsScenario in 'Source\DelphiDoom.Tests.D3Backend.ProgramsScenario.pas',
  DelphiDoom.Tests.D3Backend.ArbProgramsRealData in 'Source\DelphiDoom.Tests.D3Backend.ArbProgramsRealData.pas',
  DelphiDoom.Tests.D3Backend.FakeCinematics in 'Source\DelphiDoom.Tests.D3Backend.FakeCinematics.pas',
  DelphiDoom.Tests.D3Backend.SceneMarsCitySubviews in 'Source\DelphiDoom.Tests.D3Backend.SceneMarsCitySubviews.pas',
  DelphiDoom.Tests.D3Backend.FakeInteractionDrawer in 'Source\DelphiDoom.Tests.D3Backend.FakeInteractionDrawer.pas',
  DelphiDoom.Tests.D3Backend.SceneShadows in 'Source\DelphiDoom.Tests.D3Backend.SceneShadows.pas',
  DelphiDoom.Tests.D3Backend.FakeInteractionImages in 'Source\DelphiDoom.Tests.D3Backend.FakeInteractionImages.pas',
  DelphiDoom.Tests.D3Backend.InteractionScenario in 'Source\DelphiDoom.Tests.D3Backend.InteractionScenario.pas',
  DelphiDoom.Tests.D3Backend.InteractionImageNames in 'Source\DelphiDoom.Tests.D3Backend.InteractionImageNames.pas',
  DelphiDoom.Tests.D3Backend.InteractionScenarioWriter in 'Source\DelphiDoom.Tests.D3Backend.InteractionScenarioWriter.pas',
  DelphiDoom.Tests.D3Backend.InteractionMarsCity in 'Source\DelphiDoom.Tests.D3Backend.InteractionMarsCity.pas',
  DelphiDoom.Tests.D3Backend.FakeImageFileLoader in 'Source\DelphiDoom.Tests.D3Backend.FakeImageFileLoader.pas',
  DelphiDoom.Tests.D3Backend.FakeProgramSource in 'Source\DelphiDoom.Tests.D3Backend.FakeProgramSource.pas',
  DelphiDoom.Tests.D3Backend.FakeDeclFinder in 'Source\DelphiDoom.Tests.D3Backend.FakeDeclFinder.pas',
  DelphiDoom.Tests.D3Backend.Renderer in 'Source\DelphiDoom.Tests.D3Backend.Renderer.pas',
  DelphiDoom.Tests.D3Backend.MaskWindow in 'Source\DelphiDoom.Tests.D3Backend.MaskWindow.pas',
  DelphiDoom.Tests.Doom3.FrameCallCounter in 'Source\DelphiDoom.Tests.Doom3.FrameCallCounter.pas',
  DelphiDoom.Tests.Doom3.RenderCommandLine in 'Source\DelphiDoom.Tests.Doom3.RenderCommandLine.pas',
  DelphiDoom.Tests.Doom3.RecordMarsCity in 'Source\DelphiDoom.Tests.Doom3.RecordMarsCity.pas',
  DelphiDoom.Tests.Shared.Fnv in 'Source\DelphiDoom.Tests.Shared.Fnv.pas',
  DelphiDoom.Tests.D3Backend.RecordingResolver in 'Source\DelphiDoom.Tests.D3Backend.RecordingResolver.pas',
  DelphiDoom.Tests.D3Backend.KeepingImageSource in 'Source\DelphiDoom.Tests.D3Backend.KeepingImageSource.pas',
  DelphiDoom.Tests.D3Backend.ImageFilesMarsCity in 'Source\DelphiDoom.Tests.D3Backend.ImageFilesMarsCity.pas',
  DelphiDoom.Tests.Doom3.RealRoq in 'Source\DelphiDoom.Tests.Doom3.RealRoq.pas',
  DelphiDoom.Tests.Wad.MemoryWriteDisk in 'Source\DelphiDoom.Tests.Wad.MemoryWriteDisk.pas',
  DelphiDoom.Tests.Doom3.SyntheticGame in 'Source\DelphiDoom.Tests.Doom3.SyntheticGame.pas',
  DelphiDoom.Tests.Doom3.MapBackend in 'Source\DelphiDoom.Tests.Doom3.MapBackend.pas',
  DelphiDoom.Tests.Doom3.MapScreenshot in 'Source\DelphiDoom.Tests.Doom3.MapScreenshot.pas',
  DelphiDoom.Tests.Doom3.RecordApplication in 'Source\DelphiDoom.Tests.Doom3.RecordApplication.pas',
  DelphiDoom.Tests.Doom3.FakeGlContext in 'Source\DelphiDoom.Tests.Doom3.FakeGlContext.pas',
  DelphiDoom.Tests.Doom3.GlWindowApplication in 'Source\DelphiDoom.Tests.Doom3.GlWindowApplication.pas';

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
