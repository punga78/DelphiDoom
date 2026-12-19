{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Doom 3 backend (the GL state machine and the  }
{  GL devices, DUnitX)                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.D3Backend;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  dglOpenGL in '..\Framework\Sistema\OpenGlBinding\dglOpenGL.pas',
  DelphiDoom.OpenGl.Recorder.Types in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Types.pas',
  DelphiDoom.OpenGl.Recorder.Intf in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Intf.pas',
  DelphiDoom.OpenGl.Recorder.Fnv in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Fnv.pas',
  DelphiDoom.OpenGl.Recorder.PixelFormats in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.PixelFormats.pas',
  DelphiDoom.OpenGl.Recorder.ClientArrays in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.ClientArrays.pas',
  DelphiDoom.OpenGl.Recorder.Encoder in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Encoder.pas',
  DelphiDoom.OpenGl.Recorder.CallRecorder in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.CallRecorder.pas',
  DelphiDoom.OpenGl.Recorder.HookTable in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.HookTable.pas',
  DelphiDoom.OpenGl.Recorder.Installer in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Installer.pas',
  DelphiDoom.OpenGl.Recorder.Session in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Session.pas',
  DelphiDoom.OpenGl.Recorder.Thunks in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Thunks.pas',
  DelphiDoom.Logging.Types in '..\Framework\Base\Logging\DelphiDoom.Logging.Types.pas',
  DelphiDoom.Logging.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.Intf.pas',
  DelphiDoom.IdLib.Core.Exceptions in '..\Framework\Matematica\IdLib\Core\DelphiDoom.IdLib.Core.Exceptions.pas',
  DelphiDoom.Decl.Material.Types in '..\IdTech4\Decl\DelphiDoom.Decl.Material.Types.pas',
  DelphiDoom.D3Backend.Types in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Types.pas',
  DelphiDoom.D3Backend.GlDevice.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.GlDevice.Intf.pas',
  DelphiDoom.D3Backend.GlDevice in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.GlDevice.pas',
  DelphiDoom.D3Backend.RecordingGlDevice in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.RecordingGlDevice.pas',
  DelphiDoom.D3Backend.Settings.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Settings.Intf.pas',
  DelphiDoom.D3Backend.Settings in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Settings.pas',
  DelphiDoom.D3Backend.GlState.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.GlState.Intf.pas',
  DelphiDoom.D3Backend.GlState in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.GlState.pas',
  DelphiDoom.Tests.Shared.Files in 'Source\DelphiDoom.Tests.Shared.Files.pas',
  DelphiDoom.Tests.Shared.Golden in 'Source\DelphiDoom.Tests.Shared.Golden.pas',
  DelphiDoom.Tests.D3Backend.FakeRecorder in 'Source\DelphiDoom.Tests.D3Backend.FakeRecorder.pas',
  DelphiDoom.Tests.D3Backend.FakeLog in 'Source\DelphiDoom.Tests.D3Backend.FakeLog.pas',
  DelphiDoom.Tests.D3Backend.GlStateScenario in 'Source\DelphiDoom.Tests.D3Backend.GlStateScenario.pas',
  DelphiDoom.Tests.D3Backend.GlStateParity in 'Source\DelphiDoom.Tests.D3Backend.GlStateParity.pas',
  DelphiDoom.Tests.D3Backend.GlState in 'Source\DelphiDoom.Tests.D3Backend.GlState.pas',
  DelphiDoom.Tests.D3Backend.RecordingGlDevice in 'Source\DelphiDoom.Tests.D3Backend.RecordingGlDevice.pas',
  DelphiDoom.Tests.D3Backend.GlDevice in 'Source\DelphiDoom.Tests.D3Backend.GlDevice.pas',
  DelphiDoom.Tests.D3Backend.Settings in 'Source\DelphiDoom.Tests.D3Backend.Settings.pas';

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
