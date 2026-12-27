{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Quake III program (the dedicated server:      }
{  command line, loop, console, composition, DUnitX)                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Quake3;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Logging.Types in '..\Framework\Base\Logging\DelphiDoom.Logging.Types.pas',
  DelphiDoom.Logging.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.Intf.pas',
  DelphiDoom.Logging.LogSink.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.LogSink.Intf.pas',
  DelphiDoom.BotAi.Import.Intf in '..\IdTech4\BotAi\DelphiDoom.BotAi.Import.Intf.pas',
  DelphiDoom.Models.Q3Player.TokenReader in '..\Framework\Formati\Models\Q3Player\DelphiDoom.Models.Q3Player.TokenReader.pas',
  DelphiDoom.Decl.Q3Shader.Calc.FloatMask in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.FloatMask.pas',
  DelphiDoom.Wad.Types in '..\Framework\Formati\Wad\DelphiDoom.Wad.Types.pas',
  DelphiDoom.Wad.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.Intf.pas',
  DelphiDoom.Wad.Zip.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.Zip.Intf.pas',
  DelphiDoom.Wad.Name in '..\Framework\Formati\Wad\DelphiDoom.Wad.Name.pas',
  DelphiDoom.Wad.Source.Zip in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Zip.pas',
  DelphiDoom.Tests.Shared.Files in 'Source\DelphiDoom.Tests.Shared.Files.pas',
  DelphiDoom.Tests.Shared.Skip in 'Source\DelphiDoom.Tests.Shared.Skip.pas',
  DelphiDoom.Tests.Quake3.CommandLine in 'Source\DelphiDoom.Tests.Quake3.CommandLine.pas',
  DelphiDoom.Tests.Quake3.WriteFolder in 'Source\DelphiDoom.Tests.Quake3.WriteFolder.pas',
  DelphiDoom.Tests.Quake3.DedicatedLoop in 'Source\DelphiDoom.Tests.Quake3.DedicatedLoop.pas',
  DelphiDoom.Tests.Quake3.FramePacing in 'Source\DelphiDoom.Tests.Quake3.FramePacing.pas',
  DelphiDoom.Tests.Quake3.Application in 'Source\DelphiDoom.Tests.Quake3.Application.pas',
  DelphiDoom.Tests.Quake3.Reach in 'Source\DelphiDoom.Tests.Quake3.Reach.pas',
  DelphiDoom.Tests.Quake3.ClientGameDriver in 'Source\DelphiDoom.Tests.Quake3.ClientGameDriver.pas',
  DelphiDoom.Tests.Quake3.ClientUiFake in 'Source\DelphiDoom.Tests.Quake3.ClientUiFake.pas',
  DelphiDoom.Tests.Quake3.MenuInput in 'Source\DelphiDoom.Tests.Quake3.MenuInput.pas',
  DelphiDoom.Tests.Quake3.MenuConnection in 'Source\DelphiDoom.Tests.Quake3.MenuConnection.pas',
  DelphiDoom.Tests.Quake3.MenuReach in 'Source\DelphiDoom.Tests.Quake3.MenuReach.pas',
  DelphiDoom.Tests.Quake3.LocalGame in 'Source\DelphiDoom.Tests.Quake3.LocalGame.pas',
  DelphiDoom.Tests.Quake3.CvarMirror in 'Source\DelphiDoom.Tests.Quake3.CvarMirror.pas',
  DelphiDoom.Tests.Quake3.ConsoleOutput in 'Source\DelphiDoom.Tests.Quake3.ConsoleOutput.pas',
  DelphiDoom.Tests.Quake3.ConsoleLogSink in 'Source\DelphiDoom.Tests.Quake3.ConsoleLogSink.pas',
  DelphiDoom.Tests.Quake3.ClientRenderer in 'Source\DelphiDoom.Tests.Quake3.ClientRenderer.pas',
  DelphiDoom.Tests.Q3Render.GlApiFake in 'Source\DelphiDoom.Tests.Q3Render.GlApiFake.pas',
  DelphiDoom.Tests.Q3Render.GlContextFake in 'Source\DelphiDoom.Tests.Q3Render.GlContextFake.pas',
  DelphiDoom.Tests.Quake3.ScreenFake in 'Source\DelphiDoom.Tests.Quake3.ScreenFake.pas',
  DelphiDoom.Tests.Quake3.ModeScreenFake in 'Source\DelphiDoom.Tests.Quake3.ModeScreenFake.pas',
  DelphiDoom.Tests.Quake3.VideoMode in 'Source\DelphiDoom.Tests.Quake3.VideoMode.pas',
  DelphiDoom.Tests.Quake3.GammaControl in 'Source\DelphiDoom.Tests.Quake3.GammaControl.pas',
  DelphiDoom.Tests.Quake3.VideoOutput in 'Source\DelphiDoom.Tests.Quake3.VideoOutput.pas',
  DelphiDoom.Tests.Quake3.VideoModeWindow in 'Source\DelphiDoom.Tests.Quake3.VideoModeWindow.pas',
  DelphiDoom.Tests.Quake3.GlWindow in 'Source\DelphiDoom.Tests.Quake3.GlWindow.pas',
  DelphiDoom.Tests.Quake3.InputState in 'Source\DelphiDoom.Tests.Quake3.InputState.pas',
  DelphiDoom.Tests.Quake3.MouseLook in 'Source\DelphiDoom.Tests.Quake3.MouseLook.pas',
  DelphiDoom.Tests.Quake3.JoystickFake in 'Source\DelphiDoom.Tests.Quake3.JoystickFake.pas',
  DelphiDoom.Tests.Quake3.KeyEventsFake in 'Source\DelphiDoom.Tests.Quake3.KeyEventsFake.pas',
  DelphiDoom.Tests.Quake3.JoystickInput in 'Source\DelphiDoom.Tests.Quake3.JoystickInput.pas',
  DelphiDoom.Tests.Quake3.BallMouse in 'Source\DelphiDoom.Tests.Quake3.BallMouse.pas',
  DelphiDoom.Tests.Quake3.JoystickWindow in 'Source\DelphiDoom.Tests.Quake3.JoystickWindow.pas',
  DelphiDoom.Tests.Quake3.UserCmdBuilder in 'Source\DelphiDoom.Tests.Quake3.UserCmdBuilder.pas',
  DelphiDoom.Tests.Quake3.InputCvars in 'Source\DelphiDoom.Tests.Quake3.InputCvars.pas',
  DelphiDoom.Tests.Quake3.RendererCvars in 'Source\DelphiDoom.Tests.Quake3.RendererCvars.pas',
  DelphiDoom.Tests.Quake3.ConfigWriter in 'Source\DelphiDoom.Tests.Quake3.ConfigWriter.pas',
  DelphiDoom.Tests.Quake3.InputRig in 'Source\DelphiDoom.Tests.Quake3.InputRig.pas',
  DelphiDoom.Tests.Quake3.KeyBindings in 'Source\DelphiDoom.Tests.Quake3.KeyBindings.pas',
  DelphiDoom.Tests.Quake3.BindCommands in 'Source\DelphiDoom.Tests.Quake3.BindCommands.pas',
  DelphiDoom.Tests.Quake3.ButtonSet in 'Source\DelphiDoom.Tests.Quake3.ButtonSet.pas',
  DelphiDoom.Tests.Quake3.StartupConfig in 'Source\DelphiDoom.Tests.Quake3.StartupConfig.pas',
  DelphiDoom.Tests.Quake3.CommandForwarder in 'Source\DelphiDoom.Tests.Quake3.CommandForwarder.pas',
  DelphiDoom.Tests.Quake3.Calendar in 'Source\DelphiDoom.Tests.Quake3.Calendar.pas',
  DelphiDoom.Tests.Quake3.ConsoleField in 'Source\DelphiDoom.Tests.Quake3.ConsoleField.pas',
  DelphiDoom.Tests.Quake3.ConsoleInput in 'Source\DelphiDoom.Tests.Quake3.ConsoleInput.pas',
  DelphiDoom.Tests.Quake3.ChatInput in 'Source\DelphiDoom.Tests.Quake3.ChatInput.pas',
  DelphiDoom.Tests.Quake3.ConsoleDrawer in 'Source\DelphiDoom.Tests.Quake3.ConsoleDrawer.pas',
  DelphiDoom.Tests.Quake3.ConsoleScrollBuffer in 'Source\DelphiDoom.Tests.Quake3.ConsoleScrollBuffer.pas',
  DelphiDoom.Tests.Quake3.ConsoleHostCanvas in 'Source\DelphiDoom.Tests.Quake3.ConsoleHostCanvas.pas',
  DelphiDoom.Tests.Quake3.ConsoleHistory in 'Source\DelphiDoom.Tests.Quake3.ConsoleHistory.pas',
  DelphiDoom.Tests.Quake3.ConsoleCompleter in 'Source\DelphiDoom.Tests.Quake3.ConsoleCompleter.pas',
  DelphiDoom.Tests.Quake3.DeferredFiles in 'Source\DelphiDoom.Tests.Quake3.DeferredFiles.pas',
  DelphiDoom.Tests.Quake3.PcmOutputFake in 'Source\DelphiDoom.Tests.Quake3.PcmOutputFake.pas',
  DelphiDoom.Tests.Quake3.SoundDevice in 'Source\DelphiDoom.Tests.Quake3.SoundDevice.pas',
  DelphiDoom.Tests.Quake3.UdpFake in 'Source\DelphiDoom.Tests.Quake3.UdpFake.pas',
  DelphiDoom.Tests.Q3Host.HttpFake in 'Source\DelphiDoom.Tests.Q3Host.HttpFake.pas',
  DelphiDoom.Tests.Quake3.NetLinks in 'Source\DelphiDoom.Tests.Quake3.NetLinks.pas',
  DelphiDoom.Tests.Quake3.MasterResolver in 'Source\DelphiDoom.Tests.Quake3.MasterResolver.pas',
  DelphiDoom.Tests.Quake3.Operator in 'Source\DelphiDoom.Tests.Quake3.Operator.pas',
  DelphiDoom.Tests.Quake3.CgameInput in 'Source\DelphiDoom.Tests.Quake3.CgameInput.pas',
  DelphiDoom.Tests.Quake3.NetPlay in 'Source\DelphiDoom.Tests.Quake3.NetPlay.pas',
  DelphiDoom.Tests.Quake3.Udp6Fake in 'Source\DelphiDoom.Tests.Quake3.Udp6Fake.pas',
  DelphiDoom.Tests.Quake3.NetIpv6 in 'Source\DelphiDoom.Tests.Quake3.NetIpv6.pas',
  DelphiDoom.Tests.Quake3.Udp6Recording in 'Source\DelphiDoom.Tests.Quake3.Udp6Recording.pas',
  DelphiDoom.Tests.Quake3.NetWinsock in 'Source\DelphiDoom.Tests.Quake3.NetWinsock.pas',
  DelphiDoom.Tests.Quake3.NetListener in 'Source\DelphiDoom.Tests.Quake3.NetListener.pas',
  DelphiDoom.Tests.Quake3.GameRestart in 'Source\DelphiDoom.Tests.Quake3.GameRestart.pas',
  DelphiDoom.Tests.Quake3.MasterResolverWinsock in 'Source\DelphiDoom.Tests.Quake3.MasterResolverWinsock.pas',
  DelphiDoom.Tests.Quake3.NameUdpFake in 'Source\DelphiDoom.Tests.Quake3.NameUdpFake.pas',
  DelphiDoom.Tests.Quake3.ServerNameResolver in 'Source\DelphiDoom.Tests.Quake3.ServerNameResolver.pas',
  DelphiDoom.Tests.Quake3.LoopbackMaster in 'Source\DelphiDoom.Tests.Quake3.LoopbackMaster.pas',
  DelphiDoom.Tests.Quake3.NetMaster in 'Source\DelphiDoom.Tests.Quake3.NetMaster.pas',
  DelphiDoom.Tests.Quake3.WindowSound in 'Source\DelphiDoom.Tests.Quake3.WindowSound.pas',
  DelphiDoom.Tests.Quake3.CinematicSession in 'Source\DelphiDoom.Tests.Quake3.CinematicSession.pas',
  DelphiDoom.Tests.Quake3.CinematicDriver in 'Source\DelphiDoom.Tests.Quake3.CinematicDriver.pas',
  DelphiDoom.Tests.Quake3.VideoRestart in 'Source\DelphiDoom.Tests.Quake3.VideoRestart.pas',
  DelphiDoom.Tests.Quake3.RestartFakes in 'Source\DelphiDoom.Tests.Quake3.RestartFakes.pas',
  DelphiDoom.Tests.Quake3.RestartRegistry in 'Source\DelphiDoom.Tests.Quake3.RestartRegistry.pas',
  DelphiDoom.Tests.Quake3.FileSystemCondition in 'Source\DelphiDoom.Tests.Quake3.FileSystemCondition.pas',
  DelphiDoom.Tests.Quake3.NetRestart in 'Source\DelphiDoom.Tests.Quake3.NetRestart.pas',
  DelphiDoom.Tests.Quake3.GameFolderFake in 'Source\DelphiDoom.Tests.Quake3.GameFolderFake.pas',
  DelphiDoom.Tests.Quake3.GameFolderRestart in 'Source\DelphiDoom.Tests.Quake3.GameFolderRestart.pas',
  DelphiDoom.Tests.Quake3.NetGameFolder in 'Source\DelphiDoom.Tests.Quake3.NetGameFolder.pas',
  DelphiDoom.Tests.Quake3.MarkReach in 'Source\DelphiDoom.Tests.Quake3.MarkReach.pas',
  DelphiDoom.Tests.Quake3.NetMarks in 'Source\DelphiDoom.Tests.Quake3.NetMarks.pas',
  DelphiDoom.Tests.Quake3.NetPortal in 'Source\DelphiDoom.Tests.Quake3.NetPortal.pas',
  DelphiDoom.Tests.Q3Render.ShadowCases in 'Source\DelphiDoom.Tests.Q3Render.ShadowCases.pas',
  DelphiDoom.Tests.Quake3.NetShadow in 'Source\DelphiDoom.Tests.Quake3.NetShadow.pas';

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
