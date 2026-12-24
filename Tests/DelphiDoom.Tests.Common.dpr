{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the common units (DUnitX)                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Common;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.Types in '..\Framework\Matematica\GameMath\DelphiDoom.MathCore.Types.pas',
  DelphiDoom.MathCore.FixedMath in '..\Framework\Matematica\GameMath\DelphiDoom.MathCore.FixedMath.pas',
  DelphiDoom.MathCore.MemoryFill in '..\Framework\Matematica\MathCore\DelphiDoom.MathCore.MemoryFill.pas',
{$ENDIF}
  d_delphi in '..\IdTech1\Common\d_delphi.pas',
  DelphiDoom.Text.Formatter in '..\IdTech1\Common\DelphiDoom.Text.Formatter.pas',
  DelphiDoom.Text.ConsolePrinter in '..\IdTech1\Common\DelphiDoom.Text.ConsolePrinter.pas',
  DelphiDoom.Text.FileWriter in '..\IdTech1\Common\DelphiDoom.Text.FileWriter.pas',
  DelphiDoom.Engine.Dehacked.TokenLists in '..\IdTech1\Base\DelphiDoom.Engine.Dehacked.TokenLists.pas',
  DelphiDoom.Tests.Common.Pos1 in 'Source\DelphiDoom.Tests.Common.Pos1.pas',
  DelphiDoom.Tests.Common.ReadableString in 'Source\DelphiDoom.Tests.Common.ReadableString.pas',
  DelphiDoom.Engine.Startup.TurboScale in '..\IdTech1\Base\DelphiDoom.Engine.Startup.TurboScale.pas',
  DelphiDoom.Engine.Startup.DemoFileName in '..\IdTech1\Base\DelphiDoom.Engine.Startup.DemoFileName.pas',
  DelphiDoom.Engine.Startup.ZoneSize in '..\IdTech1\Base\DelphiDoom.Engine.Startup.ZoneSize.pas',
  DelphiDoom.Engine.Configuration.Defs.Types in '..\IdTech1\Base\DelphiDoom.Engine.Configuration.Defs.Types.pas',
  DelphiDoom.Engine.Configuration.Locations.Types in '..\IdTech1\Base\DelphiDoom.Engine.Configuration.Locations.Types.pas',
  DelphiDoom.Engine.Configuration.Locations.Intf in '..\IdTech1\Base\DelphiDoom.Engine.Configuration.Locations.Intf.pas',
  DelphiDoom.Engine.Configuration.Locations in '..\IdTech1\Base\DelphiDoom.Engine.Configuration.Locations.pas',
  DelphiDoom.Tests.Common.DehackedTokenLists in 'Source\DelphiDoom.Tests.Common.DehackedTokenLists.pas',
  DelphiDoom.Tests.Common.StartupTurboScale in 'Source\DelphiDoom.Tests.Common.StartupTurboScale.pas',
  DelphiDoom.Tests.Common.StartupDemoFileName in 'Source\DelphiDoom.Tests.Common.StartupDemoFileName.pas',
  DelphiDoom.Tests.Common.StartupZoneSize in 'Source\DelphiDoom.Tests.Common.StartupZoneSize.pas',
  DelphiDoom.Tests.Common.ConfigurationLocations in 'Source\DelphiDoom.Tests.Common.ConfigurationLocations.pas',
  DelphiDoom.Tests.Common.TextFormatter in 'Source\DelphiDoom.Tests.Common.TextFormatter.pas',
  DelphiDoom.Tests.Common.ConsolePrinter in 'Source\DelphiDoom.Tests.Common.ConsolePrinter.pas',
  DelphiDoom.Tests.Common.TextFileWriter in 'Source\DelphiDoom.Tests.Common.TextFileWriter.pas',
  DelphiDoom.Tests.Common.Conversions in 'Source\DelphiDoom.Tests.Common.Conversions.pas',
  DelphiDoom.Tests.Common.Words in 'Source\DelphiDoom.Tests.Common.Words.pas',
  DelphiDoom.Tests.Common.Memory in 'Source\DelphiDoom.Tests.Common.Memory.pas',
  DelphiDoom.Tests.Common.Lists in 'Source\DelphiDoom.Tests.Common.Lists.pas',
  DelphiDoom.Tests.Common.FakeStrings in 'Source\DelphiDoom.Tests.Common.FakeStrings.pas',
  DelphiDoom.Tests.Common.Strings in 'Source\DelphiDoom.Tests.Common.Strings.pas',
  DelphiDoom.Tests.Common.Streams in 'Source\DelphiDoom.Tests.Common.Streams.pas',
  DelphiDoom.Tests.Common.Files in 'Source\DelphiDoom.Tests.Common.Files.pas';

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
