{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Mikmod library (DUnitX)                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Mikmod;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Mikmod.Intf in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Mikmod.Intf.pas',
  DelphiDoom.Mikmod.Client in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Mikmod.Client.pas',
  DelphiDoom.Mikmod.Loader in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Mikmod.Loader.pas',
  DelphiDoom.Mikmod.Provider in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Mikmod.Provider.pas',
  DelphiDoom.Tracker.Types in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Types.pas',
  DelphiDoom.Bytes.Types in '..\Framework\Base\Bytes\DelphiDoom.Bytes.Types.pas',
  DelphiDoom.Bytes.Reader in '..\Framework\Base\Bytes\DelphiDoom.Bytes.Reader.pas',
  DelphiDoom.Tracker.ByteReader in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.ByteReader.pas',
  DelphiDoom.Tracker.Loader.ProTracker in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Loader.ProTracker.pas',
  DelphiDoom.Tracker.Loader.S3m in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Loader.S3m.pas',
  DelphiDoom.Tests.Tracker.Loader.ProTracker in 'Source\DelphiDoom.Tests.Tracker.Loader.ProTracker.pas',
  DelphiDoom.Tests.Tracker.Loader.S3m in 'Source\DelphiDoom.Tests.Tracker.Loader.S3m.pas',
  DelphiDoom.Tracker.Decompressor.It in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Decompressor.It.pas',
  DelphiDoom.Tracker.Loader.Xm in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Loader.Xm.pas',
  DelphiDoom.Tracker.Loader.It in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Loader.It.pas',
  DelphiDoom.Tests.Tracker.Decompressor.It in 'Source\DelphiDoom.Tests.Tracker.Decompressor.It.pas',
  DelphiDoom.Tests.Tracker.Loader.Xm in 'Source\DelphiDoom.Tests.Tracker.Loader.Xm.pas',
  DelphiDoom.Tests.Tracker.Loader.It in 'Source\DelphiDoom.Tests.Tracker.Loader.It.pas',
  DelphiDoom.Tracker.Voice in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Voice.pas',
  DelphiDoom.Tracker.Mixer in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Mixer.pas',
  DelphiDoom.Tracker.Player in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Player.pas',
  DelphiDoom.Tests.Tracker.ModuleBuilder in 'Source\DelphiDoom.Tests.Tracker.ModuleBuilder.pas',
  DelphiDoom.Tests.Tracker.Mixer in 'Source\DelphiDoom.Tests.Tracker.Mixer.pas',
  DelphiDoom.Tests.Tracker.Player in 'Source\DelphiDoom.Tests.Tracker.Player.pas',
  DelphiDoom.Tracker.Effects in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Effects.pas',
  DelphiDoom.Tracker.EnvelopeCursor in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.EnvelopeCursor.pas',
  DelphiDoom.Tests.Tracker.EnvelopeCursor in 'Source\DelphiDoom.Tests.Tracker.EnvelopeCursor.pas',
  DelphiDoom.Tracker.NoteEnvelopes in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.NoteEnvelopes.pas',
  DelphiDoom.Tracker.Ghost in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Ghost.pas',
  DelphiDoom.Tracker.GhostPool in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.GhostPool.pas',
  DelphiDoom.Tests.Tracker.NoteEnvelopes in 'Source\DelphiDoom.Tests.Tracker.NoteEnvelopes.pas',
  DelphiDoom.Tests.Tracker.GhostPool in 'Source\DelphiDoom.Tests.Tracker.GhostPool.pas',
  DelphiDoom.Tracker.Channel in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Channel.pas',
  DelphiDoom.Tests.Tracker.Effects in 'Source\DelphiDoom.Tests.Tracker.Effects.pas',
  DelphiDoom.Tests.Tracker.Channel in 'Source\DelphiDoom.Tests.Tracker.Channel.pas',
  DelphiDoom.Tracker.Output.Intf in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Output.Intf.pas',
  DelphiDoom.Tracker.Playback in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.Playback.pas',
  DelphiDoom.Tracker.WaveOut in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.WaveOut.pas',
  DelphiDoom.Tracker.ThreadWorker in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.ThreadWorker.pas',
  DelphiDoom.Tracker.WindowsOutput in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Tracker.WindowsOutput.pas',
  DelphiDoom.Tests.Tracker.FakeOutput in 'Source\DelphiDoom.Tests.Tracker.FakeOutput.pas',
  DelphiDoom.Tests.Tracker.Playback in 'Source\DelphiDoom.Tests.Tracker.Playback.pas',
  DelphiDoom.Tests.Tracker.ThreadWorker in 'Source\DelphiDoom.Tests.Tracker.ThreadWorker.pas',
  DelphiDoom.Tests.Tracker.WindowsOutput in 'Source\DelphiDoom.Tests.Tracker.WindowsOutput.pas',
  DelphiDoom.Mikmod.TrackerPlayer in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Mikmod.TrackerPlayer.pas',
  DelphiDoom.Mikmod.TrackerEngine in '..\Framework\Audio\Formati\Mikmod\DelphiDoom.Mikmod.TrackerEngine.pas',
  DelphiDoom.Tests.Mikmod.TrackerEngine in 'Source\DelphiDoom.Tests.Mikmod.TrackerEngine.pas',
  DelphiDoom.Audio.ModuleDetector in '..\IdTech1\Base\DelphiDoom.Audio.ModuleDetector.pas',
  DelphiDoom.Tests.Audio.ModuleDetector in 'Source\DelphiDoom.Tests.Audio.ModuleDetector.pas',
  DelphiDoom.Tests.Mikmod.Client in 'Source\DelphiDoom.Tests.Mikmod.Client.pas',
  DelphiDoom.Tests.Mikmod.Loader in 'Source\DelphiDoom.Tests.Mikmod.Loader.pas',
  DelphiDoom.Tests.Mikmod.Provider in 'Source\DelphiDoom.Tests.Mikmod.Provider.pas',
  DelphiDoom.Tests.Mikmod.TrackerPlayer in 'Source\DelphiDoom.Tests.Mikmod.TrackerPlayer.pas',
  DelphiDoom.Tests.Mikmod.Intf in 'Source\DelphiDoom.Tests.Mikmod.Intf.pas';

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

