{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the ddc compiler (DUnitX)                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Ddc;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.ScriptHost.Compiled in '..\Framework\Scripting\ScriptHost\DelphiDoom.ScriptHost.Compiled.pas',
  DelphiDoom.Ddc.LibraryApi.Intf in '..\Framework\Scripting\Ddc\DelphiDoom.Ddc.LibraryApi.Intf.pas',
  DelphiDoom.Ddc.LibraryApi.Windows in '..\Framework\Scripting\Ddc\DelphiDoom.Ddc.LibraryApi.Windows.pas',
  ddc_base in '..\Framework\Scripting\Ddc\ddc_base.pas',
  DelphiDoom.Ddc.Console.Intf in '..\Framework\Scripting\Ddc\DelphiDoom.Ddc.Console.Intf.pas',
  DelphiDoom.Ddc.Console.Windows in '..\Framework\Scripting\Ddc\DelphiDoom.Ddc.Console.Windows.pas',
  DelphiDoom.Ddc.ScriptCompiler.Intf in '..\Framework\Scripting\Ddc\DelphiDoom.Ddc.ScriptCompiler.Intf.pas',
  DelphiDoom.Ddc.ScriptCompiler.Dll in '..\Framework\Scripting\Ddc\DelphiDoom.Ddc.ScriptCompiler.Dll.pas',
  DelphiDoom.Ddc.CommandLine in '..\Framework\Scripting\Ddc\DelphiDoom.Ddc.CommandLine.pas',
  cmdline_compiler in '..\Framework\Scripting\Ddc\cmdline_compiler.pas',
  DelphiDoom.Tests.Ddc.FakeLibraryApi in 'Source\DelphiDoom.Tests.Ddc.FakeLibraryApi.pas',
  DelphiDoom.Tests.Ddc.FakeConsole in 'Source\DelphiDoom.Tests.Ddc.FakeConsole.pas',
  DelphiDoom.Tests.Ddc.FakeCompiler in 'Source\DelphiDoom.Tests.Ddc.FakeCompiler.pas',
  DelphiDoom.Tests.Ddc.Routines in 'Source\DelphiDoom.Tests.Ddc.Routines.pas',
  DelphiDoom.Tests.Ddc.CommandLine in 'Source\DelphiDoom.Tests.Ddc.CommandLine.pas',
  DelphiDoom.Tests.Ddc.Windows in 'Source\DelphiDoom.Tests.Ddc.Windows.pas';

var
  Runner: ITestRunner;
  Results: IRunResults;
  Logger: ITestLogger;
  NUnitLogger: ITestLogger;

begin
  ReportMemoryLeaksOnShutdown := True;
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
