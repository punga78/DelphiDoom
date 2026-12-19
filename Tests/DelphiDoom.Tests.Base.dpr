{******************************************************************************}
{                                                                              }
{  DelphiDoom: characterization tests of the possible defects of IdTech1\Base   }
{  (issue #283, DUnitX)                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Base;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Tests.Base.ChangeSpriteFlip in 'Source\DelphiDoom.Tests.Base.ChangeSpriteFlip.pas',
  DelphiDoom.Tests.Base.WeaponSound in 'Source\DelphiDoom.Tests.Base.WeaponSound.pas',
  DelphiDoom.Tests.Base.ZColumnCache in 'Source\DelphiDoom.Tests.Base.ZColumnCache.pas',
  DelphiDoom.Tests.Base.WadRuntimeList in 'Source\DelphiDoom.Tests.Base.WadRuntimeList.pas';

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
