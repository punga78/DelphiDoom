{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the geometry and collision libraries (DUnitX)     }
{                                                                              }
{  The libraries derive from Doom 3 GPL Source Code (GPL v3 with additional    }
{  terms): this test program is GPL v3 as well                                 }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Collision;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Logging.Types in '..\Framework\Base\Logging\DelphiDoom.Logging.Types.pas',
  DelphiDoom.Logging.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.Intf.pas',
  DelphiDoom.Logging.LogSink.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.LogSink.Intf.pas',
  DelphiDoom.Logging.Log in '..\Framework\Base\Logging\DelphiDoom.Logging.Log.pas',
  DelphiDoom.Logging.Recorder in '..\Framework\Base\Logging\DelphiDoom.Logging.Recorder.pas',
  DelphiDoom.Logging.Factory in '..\Framework\Base\Logging\DelphiDoom.Logging.Factory.pas',
  DelphiDoom.Geometry.Types in '..\Framework\Matematica\Geometry\DelphiDoom.Geometry.Types.pas',
  DelphiDoom.Geometry.FloatMath in '..\Framework\Matematica\Geometry\DelphiDoom.Geometry.FloatMath.pas',
  DelphiDoom.Geometry.Vec3 in '..\Framework\Matematica\Geometry\DelphiDoom.Geometry.Vec3.pas',
  DelphiDoom.Geometry.Mat3 in '..\Framework\Matematica\Geometry\DelphiDoom.Geometry.Mat3.pas',
  DelphiDoom.Geometry.Plane in '..\Framework\Matematica\Geometry\DelphiDoom.Geometry.Plane.pas',
  DelphiDoom.Geometry.Sphere in '..\Framework\Matematica\Geometry\DelphiDoom.Geometry.Sphere.pas',
  DelphiDoom.Geometry.Bounds in '..\Framework\Matematica\Geometry\DelphiDoom.Geometry.Bounds.pas',
  DelphiDoom.Geometry.Pluecker in '..\Framework\Matematica\Geometry\DelphiDoom.Geometry.Pluecker.pas',
  DelphiDoom.Geometry.Winding in '..\Framework\Matematica\Geometry\DelphiDoom.Geometry.Winding.pas',
  DelphiDoom.Geometry.TraceModel in '..\Framework\Matematica\Geometry\DelphiDoom.Geometry.TraceModel.pas',
  DelphiDoom.Collision.Types in '..\IdTech4\Collision\DelphiDoom.Collision.Types.pas',
  DelphiDoom.Collision.Model.Types in '..\IdTech4\Collision\DelphiDoom.Collision.Model.Types.pas',
  DelphiDoom.Collision.Model.Polygon in '..\IdTech4\Collision\DelphiDoom.Collision.Model.Polygon.pas',
  DelphiDoom.Collision.Model.Brush in '..\IdTech4\Collision\DelphiDoom.Collision.Model.Brush.pas',
  DelphiDoom.Collision.Model.Node in '..\IdTech4\Collision\DelphiDoom.Collision.Model.Node.pas',
  DelphiDoom.Collision.Model in '..\IdTech4\Collision\DelphiDoom.Collision.Model.pas',
  DelphiDoom.Collision.Intf in '..\IdTech4\Collision\DelphiDoom.Collision.Intf.pas',
  DelphiDoom.Collision.HashIndex in '..\IdTech4\Collision\DelphiDoom.Collision.HashIndex.pas',
  DelphiDoom.Collision.CheckCounter in '..\IdTech4\Collision\DelphiDoom.Collision.CheckCounter.pas',
  DelphiDoom.Collision.Sidedness in '..\IdTech4\Collision\DelphiDoom.Collision.Sidedness.pas',
  DelphiDoom.Collision.Builder.Table in '..\IdTech4\Collision\DelphiDoom.Collision.Builder.Table.pas',
  DelphiDoom.Collision.Builder.Bsp in '..\IdTech4\Collision\DelphiDoom.Collision.Builder.Bsp.pas',
  DelphiDoom.Collision.Builder.EdgeNormals in '..\IdTech4\Collision\DelphiDoom.Collision.Builder.EdgeNormals.pas',
  DelphiDoom.Collision.Builder.Optimizer in '..\IdTech4\Collision\DelphiDoom.Collision.Builder.Optimizer.pas',
  DelphiDoom.Collision.Builder.Merger in '..\IdTech4\Collision\DelphiDoom.Collision.Builder.Merger.pas',
  DelphiDoom.Collision.Builder.InternalEdges in '..\IdTech4\Collision\DelphiDoom.Collision.Builder.InternalEdges.pas',
  DelphiDoom.Collision.Builder.Chopper in '..\IdTech4\Collision\DelphiDoom.Collision.Builder.Chopper.pas',
  DelphiDoom.Collision.Builder in '..\IdTech4\Collision\DelphiDoom.Collision.Builder.pas',
  DelphiDoom.Collision.TraceWork in '..\IdTech4\Collision\DelphiDoom.Collision.TraceWork.pas',
  DelphiDoom.Collision.Translator in '..\IdTech4\Collision\DelphiDoom.Collision.Translator.pas',
  DelphiDoom.Collision.ContentsTester in '..\IdTech4\Collision\DelphiDoom.Collision.ContentsTester.pas',
  DelphiDoom.Collision.Tracer in '..\IdTech4\Collision\DelphiDoom.Collision.Tracer.pas',
  DelphiDoom.Collision.ContentsRunner in '..\IdTech4\Collision\DelphiDoom.Collision.ContentsRunner.pas',
  DelphiDoom.Collision.TranslationRunner in '..\IdTech4\Collision\DelphiDoom.Collision.TranslationRunner.pas',
  DelphiDoom.Collision.RotationMath in '..\IdTech4\Collision\DelphiDoom.Collision.RotationMath.pas',
  DelphiDoom.Collision.Rotator in '..\IdTech4\Collision\DelphiDoom.Collision.Rotator.pas',
  DelphiDoom.Collision.RotationRunner in '..\IdTech4\Collision\DelphiDoom.Collision.RotationRunner.pas',
  DelphiDoom.Collision.Motion in '..\IdTech4\Collision\DelphiDoom.Collision.Motion.pas',
  DelphiDoom.Collision.TrmModel in '..\IdTech4\Collision\DelphiDoom.Collision.TrmModel.pas',
  DelphiDoom.Collision.TrmExtractor in '..\IdTech4\Collision\DelphiDoom.Collision.TrmExtractor.pas',
  DelphiDoom.Collision.ContentsNames in '..\IdTech4\Collision\DelphiDoom.Collision.ContentsNames.pas',
  DelphiDoom.Collision.CmFile.Tokenizer in '..\IdTech4\Collision\DelphiDoom.Collision.CmFile.Tokenizer.pas',
  DelphiDoom.Collision.CmFile.Writer in '..\IdTech4\Collision\DelphiDoom.Collision.CmFile.Writer.pas',
  DelphiDoom.Collision.CmFile.Reader in '..\IdTech4\Collision\DelphiDoom.Collision.CmFile.Reader.pas',
  DelphiDoom.Collision.Manager in '..\IdTech4\Collision\DelphiDoom.Collision.Manager.pas',
  DelphiDoom.Collision.Factory in '..\IdTech4\Collision\DelphiDoom.Collision.Factory.pas',
  DelphiDoom.Collision.Q3.Types in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.Types.pas',
  DelphiDoom.Collision.Q3.Intf in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.Intf.pas',
  DelphiDoom.Collision.Q3.Math in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.Math.pas',
  DelphiDoom.Collision.Q3.VectorMath in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.VectorMath.pas',
  DelphiDoom.Collision.Q3.Winding in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.Winding.pas',
  DelphiDoom.Collision.Q3.PatchGrid in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.PatchGrid.pas',
  DelphiDoom.Collision.Q3.PatchCollide in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.PatchCollide.pas',
  DelphiDoom.Collision.Q3.PatchCollideBuilder in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.PatchCollideBuilder.pas',
  DelphiDoom.Collision.Q3.ClipMap in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.ClipMap.pas',
  DelphiDoom.Collision.Q3.BoxHull in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.BoxHull.pas',
  DelphiDoom.Collision.Q3.AreaFlood in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.AreaFlood.pas',
  DelphiDoom.Collision.Q3.Loader in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.Loader.pas',
  DelphiDoom.Collision.Q3.LeafLister in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.LeafLister.pas',
  DelphiDoom.Collision.Q3.PointLocator in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.PointLocator.pas',
  DelphiDoom.Collision.Q3.PositionTester in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.PositionTester.pas',
  DelphiDoom.Collision.Q3.Tracer in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.Tracer.pas',
  DelphiDoom.Collision.Q3.Model in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.Model.pas',
  DelphiDoom.Collision.Q3.Factory in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.Factory.pas',
  DelphiDoom.Tests.Collision.Q3Support in 'Source\DelphiDoom.Tests.Collision.Q3Support.pas',
  DelphiDoom.Tests.Collision.Q3Model in 'Source\DelphiDoom.Tests.Collision.Q3Model.pas',
  DelphiDoom.Tests.Collision.Q3Parity in 'Source\DelphiDoom.Tests.Collision.Q3Parity.pas',
  DelphiDoom.Tests.Collision.Support in 'Source\DelphiDoom.Tests.Collision.Support.pas',
  DelphiDoom.Tests.Geometry.Math in 'Source\DelphiDoom.Tests.Geometry.Math.pas',
  DelphiDoom.Tests.Geometry.Winding in 'Source\DelphiDoom.Tests.Geometry.Winding.pas',
  DelphiDoom.Tests.Collision.Builder in 'Source\DelphiDoom.Tests.Collision.Builder.pas',
  DelphiDoom.Tests.Collision.RenderModel in 'Source\DelphiDoom.Tests.Collision.RenderModel.pas',
  DelphiDoom.Tests.Collision.Translation in 'Source\DelphiDoom.Tests.Collision.Translation.pas',
  DelphiDoom.Tests.Collision.CmFile in 'Source\DelphiDoom.Tests.Collision.CmFile.pas',
  DelphiDoom.Tests.Collision.Doom3Parity in 'Source\DelphiDoom.Tests.Collision.Doom3Parity.pas',
  DelphiDoom.Tests.Collision.Doom3Builder in 'Source\DelphiDoom.Tests.Collision.Doom3Builder.pas',
  DelphiDoom.Tests.Collision.Fuzz in 'Source\DelphiDoom.Tests.Collision.Fuzz.pas',
  DelphiDoom.Tests.Collision.Q3OpenArena in 'Source\DelphiDoom.Tests.Collision.Q3OpenArena.pas',
  DelphiDoom.Tests.Collision.Extras in 'Source\DelphiDoom.Tests.Collision.Extras.pas';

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
