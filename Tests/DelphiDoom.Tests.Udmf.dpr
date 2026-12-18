{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the UDMF library (DUnitX)                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Udmf;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Logging.Types in '..\Framework\Base\Logging\DelphiDoom.Logging.Types.pas',
  DelphiDoom.Logging.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.Intf.pas',
  DelphiDoom.Logging.LogSink.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.LogSink.Intf.pas',
  DelphiDoom.Logging.Recorder in '..\Framework\Base\Logging\DelphiDoom.Logging.Recorder.pas',
  DelphiDoom.Logging.Log in '..\Framework\Base\Logging\DelphiDoom.Logging.Log.pas',
  DelphiDoom.Logging.Factory in '..\Framework\Base\Logging\DelphiDoom.Logging.Factory.pas',
  DelphiDoom.Udmf.Types in '..\IdTech1\Udmf\DelphiDoom.Udmf.Types.pas',
  DelphiDoom.Udmf.BinaryWriter in '..\IdTech1\Udmf\DelphiDoom.Udmf.BinaryWriter.pas',
  DelphiDoom.Udmf.Intf in '..\IdTech1\Udmf\DelphiDoom.Udmf.Intf.pas',
  DelphiDoom.Scanner.Strings in '..\Framework\Base\Scanner\DelphiDoom.Scanner.Strings.pas',
  DelphiDoom.Scanner.Scanner in '..\Framework\Base\Scanner\DelphiDoom.Scanner.Scanner.pas',
  DelphiDoom.Udmf.Text in '..\IdTech1\Udmf\DelphiDoom.Udmf.Text.pas',
  DelphiDoom.Udmf.Preprocessor in '..\IdTech1\Udmf\DelphiDoom.Udmf.Preprocessor.pas',
  DelphiDoom.Udmf.ValueReader in '..\IdTech1\Udmf\DelphiDoom.Udmf.ValueReader.pas',
  DelphiDoom.Udmf.ThingFormat.Base in '..\IdTech1\Udmf\DelphiDoom.Udmf.ThingFormat.Base.pas',
  DelphiDoom.Udmf.ThingFormat.Vanilla in '..\IdTech1\Udmf\DelphiDoom.Udmf.ThingFormat.Vanilla.pas',
  DelphiDoom.Udmf.ThingFormat.Hexen in '..\IdTech1\Udmf\DelphiDoom.Udmf.ThingFormat.Hexen.pas',
  DelphiDoom.Udmf.LineFormat.Base in '..\IdTech1\Udmf\DelphiDoom.Udmf.LineFormat.Base.pas',
  DelphiDoom.Udmf.LineFormat.Vanilla in '..\IdTech1\Udmf\DelphiDoom.Udmf.LineFormat.Vanilla.pas',
  DelphiDoom.Udmf.LineFormat.Hexen in '..\IdTech1\Udmf\DelphiDoom.Udmf.LineFormat.Hexen.pas',
  DelphiDoom.Udmf.SideFormat in '..\IdTech1\Udmf\DelphiDoom.Udmf.SideFormat.pas',
  DelphiDoom.Udmf.VertexFormat in '..\IdTech1\Udmf\DelphiDoom.Udmf.VertexFormat.pas',
  DelphiDoom.Udmf.SectorFormat in '..\IdTech1\Udmf\DelphiDoom.Udmf.SectorFormat.pas',
  DelphiDoom.Udmf.Profile in '..\IdTech1\Udmf\DelphiDoom.Udmf.Profile.pas',
  DelphiDoom.Udmf.Games in '..\IdTech1\Udmf\DelphiDoom.Udmf.Games.pas',
  DelphiDoom.Udmf.Namespaces in '..\IdTech1\Udmf\DelphiDoom.Udmf.Namespaces.pas',
  DelphiDoom.Udmf.Map in '..\IdTech1\Udmf\DelphiDoom.Udmf.Map.pas',
  DelphiDoom.Udmf.Parser in '..\IdTech1\Udmf\DelphiDoom.Udmf.Parser.pas',
  DelphiDoom.Udmf.ConvertedMap in '..\IdTech1\Udmf\DelphiDoom.Udmf.ConvertedMap.pas',
  DelphiDoom.Udmf.Converter in '..\IdTech1\Udmf\DelphiDoom.Udmf.Converter.pas',
  DelphiDoom.Udmf.Factory in '..\IdTech1\Udmf\DelphiDoom.Udmf.Factory.pas',
  DelphiDoom.Udmf.Apply.Types in '..\IdTech1\Udmf\DelphiDoom.Udmf.Apply.Types.pas',
  DelphiDoom.Udmf.Apply.Intf in '..\IdTech1\Udmf\DelphiDoom.Udmf.Apply.Intf.pas',
  DelphiDoom.Udmf.Apply.PlaneMath in '..\IdTech1\Udmf\DelphiDoom.Udmf.Apply.PlaneMath.pas',
  DelphiDoom.Udmf.Apply.TriangleFinder in '..\IdTech1\Udmf\DelphiDoom.Udmf.Apply.TriangleFinder.pas',
  DelphiDoom.Udmf.Apply.TriangleSlopes in '..\IdTech1\Udmf\DelphiDoom.Udmf.Apply.TriangleSlopes.pas',
  DelphiDoom.Udmf.Apply.SectorInterpreter in '..\IdTech1\Udmf\DelphiDoom.Udmf.Apply.SectorInterpreter.pas',
  DelphiDoom.Udmf.Apply.LineSpecialTranslator in '..\IdTech1\Udmf\DelphiDoom.Udmf.Apply.LineSpecialTranslator.pas',
  DelphiDoom.Udmf.Apply.FakeContrast in '..\IdTech1\Udmf\DelphiDoom.Udmf.Apply.FakeContrast.pas',
  DelphiDoom.Udmf.Apply.Factory in '..\IdTech1\Udmf\DelphiDoom.Udmf.Apply.Factory.pas',
  DelphiDoom.Tests.Udmf.Sounds in 'Source\DelphiDoom.Tests.Udmf.Sounds.pas',
  DelphiDoom.Tests.Udmf.Namespaces in 'Source\DelphiDoom.Tests.Udmf.Namespaces.pas',
  DelphiDoom.Tests.Udmf.Parity in 'Source\DelphiDoom.Tests.Udmf.Parity.pas',
  DelphiDoom.Tests.Udmf.Behavior in 'Source\DelphiDoom.Tests.Udmf.Behavior.pas',
  DelphiDoom.Tests.Udmf.SectorInterpreter in 'Source\DelphiDoom.Tests.Udmf.SectorInterpreter.pas',
  DelphiDoom.Tests.Udmf.PlaneMath in 'Source\DelphiDoom.Tests.Udmf.PlaneMath.pas',
  DelphiDoom.Tests.Udmf.TriangleFinder in 'Source\DelphiDoom.Tests.Udmf.TriangleFinder.pas',
  DelphiDoom.Tests.Udmf.TriangleSlopes in 'Source\DelphiDoom.Tests.Udmf.TriangleSlopes.pas',
  DelphiDoom.Tests.Udmf.LineSpecialTranslator in 'Source\DelphiDoom.Tests.Udmf.LineSpecialTranslator.pas',
  DelphiDoom.Tests.Udmf.FakeContrast in 'Source\DelphiDoom.Tests.Udmf.FakeContrast.pas';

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
