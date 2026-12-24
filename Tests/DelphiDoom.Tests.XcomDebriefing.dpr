{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom debriefing library (DUnitX)               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later: see           }
{  Games\Xcom\Formats\README.md)                                                  }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.XcomDebriefing;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Tests.XcomMod.DiskModFiles in 'Source\DelphiDoom.Tests.XcomMod.DiskModFiles.pas',
  DelphiDoom.Tests.XcomMod.RealData in 'Source\DelphiDoom.Tests.XcomMod.RealData.pas',
  DelphiDoom.Tests.XcomBattle.RealBattle in 'Source\DelphiDoom.Tests.XcomBattle.RealBattle.pas',
  DelphiDoom.Tests.XcomEngine.World in 'Source\DelphiDoom.Tests.XcomEngine.World.pas',
  DelphiDoom.XcomBasescape.SoldierMemorialState in '..\Games\Xcom\Basescape\DelphiDoom.XcomBasescape.SoldierMemorialState.pas',
  DelphiDoom.XcomDebriefing.Debriefer in'..\Games\Xcom\Debriefing\DelphiDoom.XcomDebriefing.Debriefer.pas',
  DelphiDoom.Tests.XcomDebriefing.States in 'Source\DelphiDoom.Tests.XcomDebriefing.States.pas',
  DelphiDoom.Tests.XcomDebriefing.Statistics in 'Source\DelphiDoom.Tests.XcomDebriefing.Statistics.pas',
  DelphiDoom.Tests.XcomDebriefing.Real in 'Source\DelphiDoom.Tests.XcomDebriefing.Real.pas',
  DelphiDoom.Tests.XcomDebriefing.Debriefer in 'Source\DelphiDoom.Tests.XcomDebriefing.Debriefer.pas',
  DelphiDoom.Tests.XcomDebriefing.Pixels in 'Source\DelphiDoom.Tests.XcomDebriefing.Pixels.pas',
  DelphiDoom.Tests.XcomDebriefing.FollowUp in 'Source\DelphiDoom.Tests.XcomDebriefing.FollowUp.pas',
  DelphiDoom.Tests.XcomDebriefing.InterfaceColorsParity in 'Source\DelphiDoom.Tests.XcomDebriefing.InterfaceColorsParity.pas',
  DelphiDoom.Tests.XcomDebriefing.BaseFacilityRemover in 'Source\DelphiDoom.Tests.XcomDebriefing.BaseFacilityRemover.pas',
  DelphiDoom.Tests.XcomDebriefing.Promotions in 'Source\DelphiDoom.Tests.XcomDebriefing.Promotions.pas';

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
