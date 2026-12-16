{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the game rules of the engine (DUnitX)             }
{                                                                              }
{  One copy of the rule units of the Doom folder, compiled with the shims of   }
{  Shim\Rules where the unit needs the rest of the engine. Each test builds    }
{  its own records in memory and compares the rule with the text of the old    }
{  free routine (commit 5adaf6fb9 and the ones before it).                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Rules.Hexen;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Tests.Rules.PlayerArtifacts in 'Source\DelphiDoom.Tests.Rules.PlayerArtifacts.pas',
  DelphiDoom.Tests.Hexen.PlayerReborn in 'Source\DelphiDoom.Tests.Hexen.PlayerReborn.pas',
  DelphiDoom.Dehacked.Types in '..\IdTech1\Dehacked\DelphiDoom.Dehacked.Types.pas',
  DelphiDoom.Dehacked.Strings in '..\IdTech1\Dehacked\DelphiDoom.Dehacked.Strings.pas',
  DelphiDoom.Dehacked.Text in '..\IdTech1\Dehacked\DelphiDoom.Dehacked.Text.pas',
  xn_strings in '..\IdTech1\Hexen\xn_strings.pas',
  DelphiDoom.Tests.Dehacked.HexenTextsLegacy in 'Source\DelphiDoom.Tests.Dehacked.HexenTextsLegacy.pas',
  DelphiDoom.Tests.Dehacked.HexenTexts in 'Source\DelphiDoom.Tests.Dehacked.HexenTexts.pas';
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
