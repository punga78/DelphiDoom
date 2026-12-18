{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the clock library (DUnitX)                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Clock;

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
  DelphiDoom.Clock.Intf in '..\Framework\Base\Clock\DelphiDoom.Clock.Intf.pas',
  DelphiDoom.Clock.ClockCounters.Intf in '..\Framework\Base\Clock\DelphiDoom.Clock.ClockCounters.Intf.pas',
  DelphiDoom.Clock.ClockSource.Intf in '..\Framework\Base\Clock\DelphiDoom.Clock.ClockSource.Intf.pas',
  DelphiDoom.Clock.TimerResolutionLease.Intf in '..\Framework\Base\Clock\DelphiDoom.Clock.TimerResolutionLease.Intf.pas',
  DelphiDoom.Clock.TimerResolutionSystem.Intf in '..\Framework\Base\Clock\DelphiDoom.Clock.TimerResolutionSystem.Intf.pas',
  DelphiDoom.Clock.Clock in '..\Framework\Base\Clock\DelphiDoom.Clock.Clock.pas',
  DelphiDoom.Clock.PerformanceSource in '..\Framework\Base\Clock\DelphiDoom.Clock.PerformanceSource.pas',
  DelphiDoom.Clock.WindowsCounters in '..\Framework\Base\Clock\DelphiDoom.Clock.WindowsCounters.pas',
  DelphiDoom.Clock.Factory in '..\Framework\Base\Clock\DelphiDoom.Clock.Factory.pas',
  DelphiDoom.Clock.TimerResolution in '..\Framework\Base\Clock\DelphiDoom.Clock.TimerResolution.pas',
  DelphiDoom.Clock.WindowsTimerResolution in '..\Framework\Base\Clock\DelphiDoom.Clock.WindowsTimerResolution.pas',
  DelphiDoom.Clock.ManualClock in '..\Framework\Base\Clock\DelphiDoom.Clock.ManualClock.pas',
  DelphiDoom.Tests.Clock.Clock in 'Source\DelphiDoom.Tests.Clock.Clock.pas',
  DelphiDoom.Tests.Clock.ManualClock in 'Source\DelphiDoom.Tests.Clock.ManualClock.pas',
  DelphiDoom.Tests.Clock.TimerResolution in 'Source\DelphiDoom.Tests.Clock.TimerResolution.pas',
  DelphiDoom.Tests.Clock.PerformanceSource in 'Source\DelphiDoom.Tests.Clock.PerformanceSource.pas';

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
