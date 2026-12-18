{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the video library (DUnitX)                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Video;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Palette.Types in '..\Framework\Formati\Palette\DelphiDoom.Palette.Types.pas',
  DelphiDoom.Palette.Intf in '..\Framework\Formati\Palette\DelphiDoom.Palette.Intf.pas',
  DelphiDoom.Video.Types in '..\Framework\Sistema\Video\DelphiDoom.Video.Types.pas',
  DelphiDoom.Video.Intf in '..\Framework\Sistema\Video\DelphiDoom.Video.Intf.pas',
  DelphiDoom.Palette.Converter in '..\Framework\Formati\Palette\DelphiDoom.Palette.Converter.pas',
  DelphiDoom.Palette.ScreenPalette in '..\Framework\Formati\Palette\DelphiDoom.Palette.ScreenPalette.pas',
  DelphiDoom.Video.PreserveTables in '..\Framework\Sistema\Video\DelphiDoom.Video.PreserveTables.pas',
  DelphiDoom.Video.ScreenLayout in '..\Framework\Sistema\Video\DelphiDoom.Video.ScreenLayout.pas',
  DelphiDoom.Video.TileGrid in '..\Framework\Sistema\Video\DelphiDoom.Video.TileGrid.pas',
  DelphiDoom.Video.PageDrawer.Intf in '..\Framework\Sistema\Video\DelphiDoom.Video.PageDrawer.Intf.pas',
  DelphiDoom.Video.PageDrawer in '..\Framework\Sistema\Video\DelphiDoom.Video.PageDrawer.pas',
  DelphiDoom.Video.TileScreen in '..\Framework\Sistema\Video\DelphiDoom.Video.TileScreen.pas',
  DelphiDoom.Video.PageLayout in '..\Framework\Sistema\Video\DelphiDoom.Video.PageLayout.pas',
  DelphiDoom.Video.BlitSlices in '..\Framework\Sistema\Video\DelphiDoom.Video.BlitSlices.pas',
  DelphiDoom.Video.Stretch in '..\Framework\Sistema\Video\DelphiDoom.Video.Stretch.pas',
  DelphiDoom.Video.ScreenOps in '..\Framework\Sistema\Video\DelphiDoom.Video.ScreenOps.pas',
  DelphiDoom.Video.PatchPainter in '..\Framework\Sistema\Video\DelphiDoom.Video.PatchPainter.pas',
  DelphiDoom.Video.PatchPainter32 in '..\Framework\Sistema\Video\DelphiDoom.Video.PatchPainter32.pas',
  DelphiDoom.Video.PatchZoomer in '..\Framework\Sistema\Video\DelphiDoom.Video.PatchZoomer.pas',
  DelphiDoom.Video.RectCopy in '..\Framework\Sistema\Video\DelphiDoom.Video.RectCopy.pas',
  DelphiDoom.Video.SizeLimiter in '..\Framework\Sistema\Video\DelphiDoom.Video.SizeLimiter.pas',
  DelphiDoom.Video.MemoryStallHack in '..\Framework\Sistema\Video\DelphiDoom.Video.MemoryStallHack.pas',
  DelphiDoom.Video.WindowsDisplayMetrics in '..\Framework\Sistema\Video\DelphiDoom.Video.WindowsDisplayMetrics.pas',
  DelphiDoom.Video.DisplayModeCatalog in '..\Framework\Sistema\Video\DelphiDoom.Video.DisplayModeCatalog.pas',
  DelphiDoom.Video.WindowsDisplayModeSource in '..\Framework\Sistema\Video\DelphiDoom.Video.WindowsDisplayModeSource.pas',
  DelphiDoom.Video.Services in '..\Framework\Sistema\Video\DelphiDoom.Video.Services.pas',
  DelphiDoom.Video.DeferredNotifications in '..\Framework\Sistema\Video\DelphiDoom.Video.DeferredNotifications.pas',
  DelphiDoom.Video.ModeChanger.Intf in '..\Framework\Sistema\Video\DelphiDoom.Video.ModeChanger.Intf.pas',
  DelphiDoom.Video.ModeChanger in '..\Framework\Sistema\Video\DelphiDoom.Video.ModeChanger.pas',
  DelphiDoom.Video.StandardResolutions in '..\Framework\Sistema\Video\DelphiDoom.Video.StandardResolutions.pas',
  DelphiDoom.Video.DisplayModeClamp in '..\Framework\Sistema\Video\DelphiDoom.Video.DisplayModeClamp.pas',
  DelphiDoom.Video.WindowHost.Intf in '..\Framework\Sistema\Video\DelphiDoom.Video.WindowHost.Intf.pas',
  DelphiDoom.Video.WindowMessages.Intf in '..\Framework\Sistema\Video\DelphiDoom.Video.WindowMessages.Intf.pas',
  DelphiDoom.Video.WindowMessages in '..\Framework\Sistema\Video\DelphiDoom.Video.WindowMessages.pas',
  DelphiDoom.Video.Factory in '..\Framework\Sistema\Video\DelphiDoom.Video.Factory.pas',
  DelphiDoom.CommandLine.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.Intf.pas',
  DelphiDoom.CommandLine.CommandLineBuilder.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.CommandLineBuilder.Intf.pas',
  DelphiDoom.CommandLine.CommandLineCursor.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.CommandLineCursor.Intf.pas',
  DelphiDoom.CommandLine.CommandLineStartup.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.CommandLineStartup.Intf.pas',
  DelphiDoom.CommandLine.ProgramEnvironment.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.ProgramEnvironment.Intf.pas',
  DelphiDoom.CommandLine.QueriedCommandLine.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.QueriedCommandLine.Intf.pas',
  DelphiDoom.CommandLine.ResponseFileExpander.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.ResponseFileExpander.Intf.pas',
  DelphiDoom.CommandLine.ResponseFileSource.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.ResponseFileSource.Intf.pas',
  DelphiDoom.CommandLine.SaveFileNames.Intf in '..\Framework\Base\CommandLine\DelphiDoom.CommandLine.SaveFileNames.Intf.pas',
  DelphiDoom.Video.ScreenSizeResolver in '..\Framework\Sistema\Video\DelphiDoom.Video.ScreenSizeResolver.pas',
  DelphiDoom.Tests.Video.PreserveTables in 'Source\DelphiDoom.Tests.Video.PreserveTables.pas',
  DelphiDoom.Tests.Video.TileGrid in 'Source\DelphiDoom.Tests.Video.TileGrid.pas',
  DelphiDoom.Tests.Video.PageLayout in 'Source\DelphiDoom.Tests.Video.PageLayout.pas',
  DelphiDoom.Tests.Video.PageDrawer in 'Source\DelphiDoom.Tests.Video.PageDrawer.pas',
  DelphiDoom.Tests.Video.TileScreen in 'Source\DelphiDoom.Tests.Video.TileScreen.pas',
  DelphiDoom.Tests.Video.BlitSlices in 'Source\DelphiDoom.Tests.Video.BlitSlices.pas',
  DelphiDoom.Tests.Video.ModeChanger in 'Source\DelphiDoom.Tests.Video.ModeChanger.pas',
  DelphiDoom.Tests.Video.StandardResolutions in 'Source\DelphiDoom.Tests.Video.StandardResolutions.pas',
  DelphiDoom.Tests.Video.DisplayModeClamp in 'Source\DelphiDoom.Tests.Video.DisplayModeClamp.pas',
  DelphiDoom.Tests.Video.WindowMessages in 'Source\DelphiDoom.Tests.Video.WindowMessages.pas',
  DelphiDoom.Tests.Video.Stretch in 'Source\DelphiDoom.Tests.Video.Stretch.pas',
  DelphiDoom.Tests.Video.ScreenOps in 'Source\DelphiDoom.Tests.Video.ScreenOps.pas',
  DelphiDoom.Tests.Video.PatchPainter in 'Source\DelphiDoom.Tests.Video.PatchPainter.pas',
  DelphiDoom.Tests.Video.PatchKernels in 'Source\DelphiDoom.Tests.Video.PatchKernels.pas',
  DelphiDoom.Tests.Video.RectCopy in 'Source\DelphiDoom.Tests.Video.RectCopy.pas',
  DelphiDoom.Tests.Video.ScreenSizeResolver in 'Source\DelphiDoom.Tests.Video.ScreenSizeResolver.pas',
  DelphiDoom.Tests.Video.Services in 'Source\DelphiDoom.Tests.Video.Services.pas',
  DelphiDoom.Tests.Video.DisplayModeCatalog in 'Source\DelphiDoom.Tests.Video.DisplayModeCatalog.pas',
  DelphiDoom.Tests.Video.WindowsDisplayModeSource in 'Source\DelphiDoom.Tests.Video.WindowsDisplayModeSource.pas',
  DelphiDoom.Tests.Video.DeferredNotifications in 'Source\DelphiDoom.Tests.Video.DeferredNotifications.pas';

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
