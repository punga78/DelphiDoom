{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Doom 3 render world (DUnitX)                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.D3Render;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Tests.IdLib.Fakes in 'Source\DelphiDoom.Tests.IdLib.Fakes.pas',
  DelphiDoom.Tests.D3Render.Sample in 'Source\DelphiDoom.Tests.D3Render.Sample.pas',
  DelphiDoom.Tests.D3Render.Parts in 'Source\DelphiDoom.Tests.D3Render.Parts.pas',
  DelphiDoom.Tests.D3Render.World in 'Source\DelphiDoom.Tests.D3Render.World.pas',
  DelphiDoom.Tests.D3Render.View in 'Source\DelphiDoom.Tests.D3Render.View.pas',
  DelphiDoom.Tests.D3Render.MarsCity in 'Source\DelphiDoom.Tests.D3Render.MarsCity.pas',
  DelphiDoom.Tests.D3Render.FakeMaterials in 'Source\DelphiDoom.Tests.D3Render.FakeMaterials.pas',
  DelphiDoom.Tests.D3Render.Frontend in 'Source\DelphiDoom.Tests.D3Render.Frontend.pas',
  DelphiDoom.Tests.D3Render.ShadowPlaneBits in 'Source\DelphiDoom.Tests.D3Render.ShadowPlaneBits.pas',
  DelphiDoom.Tests.D3Render.ShadowScenarioWriter in 'Source\DelphiDoom.Tests.D3Render.ShadowScenarioWriter.pas',
  DelphiDoom.Tests.D3Render.MarsCityFrontend in 'Source\DelphiDoom.Tests.D3Render.MarsCityFrontend.pas',
  DelphiDoom.Tests.D3Render.MarsCityBackend in 'Source\DelphiDoom.Tests.D3Render.MarsCityBackend.pas',
  DelphiDoom.Tests.D3Render.ShadowParity in 'Source\DelphiDoom.Tests.D3Render.ShadowParity.pas',
  DelphiDoom.Tests.D3Render.LightParity in 'Source\DelphiDoom.Tests.D3Render.LightParity.pas',
  DelphiDoom.Tests.D3Render.LightVolumes in 'Source\DelphiDoom.Tests.D3Render.LightVolumes.pas',
  DelphiDoom.Tests.D3Render.LightFlowParity in 'Source\DelphiDoom.Tests.D3Render.LightFlowParity.pas',
  DelphiDoom.Tests.D3Render.DrawViewPlan in 'Source\DelphiDoom.Tests.D3Render.DrawViewPlan.pas',
  DelphiDoom.Tests.D3Render.SkinRemap in 'Source\DelphiDoom.Tests.D3Render.SkinRemap.pas',
  DelphiDoom.Tests.D3Render.SurfaceRegisters in 'Source\DelphiDoom.Tests.D3Render.SurfaceRegisters.pas',
  DelphiDoom.Tests.D3Render.DecalParity in 'Source\DelphiDoom.Tests.D3Render.DecalParity.pas',
  DelphiDoom.Tests.D3Render.Decals in 'Source\DelphiDoom.Tests.D3Render.Decals.pas',
  DelphiDoom.Tests.D3Render.Subviews in 'Source\DelphiDoom.Tests.D3Render.Subviews.pas',
  DelphiDoom.Tests.D3Render.ParticleModels in 'Source\DelphiDoom.Tests.D3Render.ParticleModels.pas',
  DelphiDoom.Tests.Shared.Files in 'Source\DelphiDoom.Tests.Shared.Files.pas',
  DelphiDoom.Tests.D3Render.FakeModelFiles in 'Source\DelphiDoom.Tests.D3Render.FakeModelFiles.pas',
  DelphiDoom.Tests.D3Render.StaticFileModels in 'Source\DelphiDoom.Tests.D3Render.StaticFileModels.pas',
  DelphiDoom.Tests.D3Render.ParticleParity in 'Source\DelphiDoom.Tests.D3Render.ParticleParity.pas',
  DelphiDoom.D3Game.DecalWinding in '..\IdTech4\D3Game\DelphiDoom.D3Game.DecalWinding.pas',
  DelphiDoom.Tests.D3Render.RenderCrops in 'Source\DelphiDoom.Tests.D3Render.RenderCrops.pas',
  DelphiDoom.Tests.D3Render.GuiFakes in 'Source\DelphiDoom.Tests.D3Render.GuiFakes.pas',
  DelphiDoom.Tests.D3Render.GuiModel in 'Source\DelphiDoom.Tests.D3Render.GuiModel.pas',
  DelphiDoom.Tests.D3Render.GuiModelParity in 'Source\DelphiDoom.Tests.D3Render.GuiModelParity.pas',
  DelphiDoom.Tests.D3Render.DrawVertTriSurface in 'Source\DelphiDoom.Tests.D3Render.DrawVertTriSurface.pas',
  DelphiDoom.Tests.D3Render.ProcAreaModelDrawVerts in 'Source\DelphiDoom.Tests.D3Render.ProcAreaModelDrawVerts.pas',
  DelphiDoom.Tests.D3Render.GuiTrace in 'Source\DelphiDoom.Tests.D3Render.GuiTrace.pas',
  DelphiDoom.Tests.D3Render.BeamModel in 'Source\DelphiDoom.Tests.D3Render.BeamModel.pas';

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
