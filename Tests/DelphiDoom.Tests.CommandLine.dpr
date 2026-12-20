{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the command line library (DUnitX)                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.CommandLine;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.CommandLine.Types in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.Types.pas',
  DelphiDoom.CommandLine.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.Intf.pas',
  DelphiDoom.CommandLine.CommandLineBuilder.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.CommandLineBuilder.Intf.pas',
  DelphiDoom.CommandLine.CommandLineCursor.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.CommandLineCursor.Intf.pas',
  DelphiDoom.CommandLine.CommandLineStartup.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.CommandLineStartup.Intf.pas',
  DelphiDoom.CommandLine.ProgramEnvironment.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.ProgramEnvironment.Intf.pas',
  DelphiDoom.CommandLine.QueriedCommandLine.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.QueriedCommandLine.Intf.pas',
  DelphiDoom.CommandLine.ResponseFileExpander.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.ResponseFileExpander.Intf.pas',
  DelphiDoom.CommandLine.ResponseFileSource.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.ResponseFileSource.Intf.pas',
  DelphiDoom.CommandLine.SaveFileNames.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.SaveFileNames.Intf.pas',
  DelphiDoom.CommandLine.Arguments in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.Arguments.pas',
  DelphiDoom.CommandLine.DefaultFile in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.DefaultFile.pas',
  DelphiDoom.CommandLine.Builder in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.Builder.pas',
  DelphiDoom.CommandLine.Queried in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.Queried.pas',
  DelphiDoom.CommandLine.SaveFileNames in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.SaveFileNames.pas',
  DelphiDoom.CommandLine.Factory in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.Factory.pas',
  DelphiDoom.CommandLine.Startup in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.Startup.pas',
  DelphiDoom.CommandLine.ResponseFile in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.ResponseFile.pas',
  DelphiDoom.CommandLine.FileList in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.FileList.pas',
  DelphiDoom.CommandLine.Verbatim in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.Verbatim.pas',
  DelphiDoom.CommandLine.Cursor in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.Cursor.pas',
  DelphiDoom.CommandLine.ProgramFactory in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.ProgramFactory.pas',
  DelphiDoom.Logging.Types in '..\Framework\Base\Logging\DelphiDoom.Logging.Types.pas',
  DelphiDoom.Logging.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.Intf.pas',
  DelphiDoom.Logging.LogSink.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.LogSink.Intf.pas',
  DelphiDoom.Tests.CommandLine.Arguments in 'Source\DelphiDoom.Tests.CommandLine.Arguments.pas',
  DelphiDoom.Tests.CommandLine.DefaultFile in 'Source\DelphiDoom.Tests.CommandLine.DefaultFile.pas',
  DelphiDoom.Tests.CommandLine.Builder in 'Source\DelphiDoom.Tests.CommandLine.Builder.pas',
  DelphiDoom.Tests.CommandLine.ResponseFile in 'Source\DelphiDoom.Tests.CommandLine.ResponseFile.pas',
  DelphiDoom.Tests.CommandLine.FileList in 'Source\DelphiDoom.Tests.CommandLine.FileList.pas',
  DelphiDoom.Tests.CommandLine.Queried in 'Source\DelphiDoom.Tests.CommandLine.Queried.pas',
  DelphiDoom.Tests.CommandLine.SaveFileNames in 'Source\DelphiDoom.Tests.CommandLine.SaveFileNames.pas',
  DelphiDoom.Tests.CommandLine.Verbatim in 'Source\DelphiDoom.Tests.CommandLine.Verbatim.pas',
  DelphiDoom.Tests.CommandLine.Cursor in 'Source\DelphiDoom.Tests.CommandLine.Cursor.pas',
  DelphiDoom.Tests.CommandLine.Startup in 'Source\DelphiDoom.Tests.CommandLine.Startup.pas';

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
