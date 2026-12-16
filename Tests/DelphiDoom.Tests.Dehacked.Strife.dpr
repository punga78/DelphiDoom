{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the texts of Strife changed by DEHACKED (DUnitX)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Dehacked.Strife;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Dehacked.Strings in '..\IdTech1\Dehacked\DelphiDoom.Dehacked.Strings.pas',
  DelphiDoom.Dehacked.Text in '..\IdTech1\Dehacked\DelphiDoom.Dehacked.Text.pas',
  // the d_englsh of Strife: Doom has a unit with the same name (DelphiDoom.Tests.Dehacked), so it needs its own program
  d_englsh in '..\IdTech1\Strife\d_englsh.pas',
  DelphiDoom.Tests.Dehacked.StrifeTextsLegacy in 'Source\DelphiDoom.Tests.Dehacked.StrifeTextsLegacy.pas',
  DelphiDoom.Tests.Dehacked.StrifeTexts in 'Source\DelphiDoom.Tests.Dehacked.StrifeTexts.pas';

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
