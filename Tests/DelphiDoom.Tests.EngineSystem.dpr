{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the engine system library (DUnitX)                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.EngineSystem;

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
  DelphiDoom.EngineSystem.Types in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.Types.pas',
  DelphiDoom.EngineSystem.Intf in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.Intf.pas',
  DelphiDoom.EngineSystem.NetCommandLineReader in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.NetCommandLineReader.pas',
  DelphiDoom.EngineSystem.MidiPlayerSelection in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.MidiPlayerSelection.pas',
  DelphiDoom.EngineSystem.MidiPlaylist in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.MidiPlaylist.pas',
  DelphiDoom.EngineSystem.LegacyMidiPlayer in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.LegacyMidiPlayer.pas',
  DelphiDoom.EngineSystem.WindowsMciSequencer in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.WindowsMciSequencer.pas',
  DelphiDoom.EngineSystem.WindowsMidiNotifyWindow in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.WindowsMidiNotifyWindow.pas',
  DelphiDoom.EngineSystem.ModuleMusicPlayer in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.ModuleMusicPlayer.pas',
  DelphiDoom.EngineSystem.MikModProviderSource in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.MikModProviderSource.pas',
  DelphiDoom.EngineSystem.StdoutBuffer in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.StdoutBuffer.pas',
  DelphiDoom.EngineSystem.LogFileNames in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.LogFileNames.pas',
  DelphiDoom.EngineSystem.MachineProfileBuilder in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.MachineProfileBuilder.pas',
  DelphiDoom.EngineSystem.ShutdownSequence in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.ShutdownSequence.pas',
  DelphiDoom.EngineSystem.FatalErrorHandler in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.FatalErrorHandler.pas',
  DelphiDoom.EngineSystem.CrashReportWriter in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.CrashReportWriter.pas',
  DelphiDoom.EngineSystem.CrashReportWriter64 in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.CrashReportWriter64.pas',
  DelphiDoom.EngineSystem.WindowsCrashMemory in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.WindowsCrashMemory.pas',
  DelphiDoom.EngineSystem.WindowsCrashMemory64 in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.WindowsCrashMemory64.pas',
  DelphiDoom.EngineSystem.FileCrashSink in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.FileCrashSink.pas',
  DelphiDoom.EngineSystem.WindowsCrashLogger in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.WindowsCrashLogger.pas',
  DelphiDoom.EngineSystem.Factory in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.Factory.pas',
  DelphiDoom.Tests.EngineSystem.Fakes in 'Source\DelphiDoom.Tests.EngineSystem.Fakes.pas',
  DelphiDoom.Tests.EngineSystem.Legacy in 'Source\DelphiDoom.Tests.EngineSystem.Legacy.pas',
  DelphiDoom.Tests.EngineSystem.LegacyCrash in 'Source\DelphiDoom.Tests.EngineSystem.LegacyCrash.pas',
  DelphiDoom.Tests.EngineSystem.NetCommandLineReader in 'Source\DelphiDoom.Tests.EngineSystem.NetCommandLineReader.pas',
  DelphiDoom.EngineSystem.MainExceptionReport in '..\IdTech1\EngineSystem\DelphiDoom.EngineSystem.MainExceptionReport.pas',
  DelphiDoom.Tests.EngineSystem.MainExceptionReport in 'Source\DelphiDoom.Tests.EngineSystem.MainExceptionReport.pas',
  DelphiDoom.Tests.EngineSystem.Midi in 'Source\DelphiDoom.Tests.EngineSystem.Midi.pas',
  DelphiDoom.Tests.EngineSystem.ModuleMusicPlayer in 'Source\DelphiDoom.Tests.EngineSystem.ModuleMusicPlayer.pas',
  DelphiDoom.Tests.EngineSystem.Io in 'Source\DelphiDoom.Tests.EngineSystem.Io.pas',
  DelphiDoom.Tests.EngineSystem.Lifecycle in 'Source\DelphiDoom.Tests.EngineSystem.Lifecycle.pas',
  DelphiDoom.Tests.EngineSystem.Crash in 'Source\DelphiDoom.Tests.EngineSystem.Crash.pas',
  DelphiDoom.Tests.EngineSystem.Windows in 'Source\DelphiDoom.Tests.EngineSystem.Windows.pas';

var
  Runner: ITestRunner;
  Results: IRunResults;
  Logger: ITestLogger;
  NUnitLogger: ITestLogger;

begin
  RunCrashProbeIfRequested;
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
