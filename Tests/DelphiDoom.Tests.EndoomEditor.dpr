{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the EndoomEditor library (DUnitX)                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.EndoomEditor;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Tools.Types in '..\Strumenti\ToolsCore\DelphiDoom.Tools.Types.pas',
  DelphiDoom.Tools.Intf in '..\Strumenti\ToolsCore\DelphiDoom.Tools.Intf.pas',
  DelphiDoom.Tools.PathText in '..\Strumenti\ToolsCore\DelphiDoom.Tools.PathText.pas',
  DelphiDoom.Tools.UndoHistory in '..\Strumenti\ToolsCore\DelphiDoom.Tools.UndoHistory.pas',
  DelphiDoom.Tools.RecentFiles in '..\Strumenti\ToolsCore\DelphiDoom.Tools.RecentFiles.pas',
  DelphiDoom.Tools.SettingsStore in '..\Strumenti\ToolsCore\DelphiDoom.Tools.SettingsStore.pas',
  DelphiDoom.Tools.ProgressReporter in '..\Strumenti\ToolsCore\DelphiDoom.Tools.ProgressReporter.pas',
  DelphiDoom.Tools.FileBackup in '..\Strumenti\ToolsCore\DelphiDoom.Tools.FileBackup.pas',
  DelphiDoom.Tools.Factory in '..\Strumenti\ToolsCore\DelphiDoom.Tools.Factory.pas',
  DelphiDoom.Endoom.Types in '..\IdTech1\Endoom\DelphiDoom.Endoom.Types.pas',
  DelphiDoom.Endoom.Intf in '..\IdTech1\Endoom\DelphiDoom.Endoom.Intf.pas',
  DelphiDoom.Endoom.Renderer in '..\IdTech1\Endoom\DelphiDoom.Endoom.Renderer.pas',
  DelphiDoom.Endoom.Session in '..\IdTech1\Endoom\DelphiDoom.Endoom.Session.pas',
  DelphiDoom.Endoom.DosFont in '..\IdTech1\Endoom\DelphiDoom.Endoom.DosFont.pas',
  DelphiDoom.Endoom.FontSource in '..\IdTech1\Endoom\DelphiDoom.Endoom.FontSource.pas',
  DelphiDoom.Endoom.ColorQuantizer in '..\IdTech1\Endoom\DelphiDoom.Endoom.ColorQuantizer.pas',
  DelphiDoom.Endoom.Screen in '..\IdTech1\Endoom\DelphiDoom.Endoom.Screen.pas',
  DelphiDoom.Endoom.Drawing in '..\IdTech1\Endoom\DelphiDoom.Endoom.Drawing.pas',
  DelphiDoom.Endoom.TextPaste in '..\IdTech1\Endoom\DelphiDoom.Endoom.TextPaste.pas',
  DelphiDoom.Endoom.ScreenImage in '..\IdTech1\Endoom\DelphiDoom.Endoom.ScreenImage.pas',
  DelphiDoom.Endoom.Factory in '..\IdTech1\Endoom\DelphiDoom.Endoom.Factory.pas',
  DelphiDoom.Endoom.EditorFactory in '..\IdTech1\Endoom\DelphiDoom.Endoom.EditorFactory.pas',
  DelphiDoom.Endoom.TextArt.Types in '..\IdTech1\Endoom\DelphiDoom.Endoom.TextArt.Types.pas',
  DelphiDoom.Endoom.TextArt.Intf in '..\IdTech1\Endoom\DelphiDoom.Endoom.TextArt.Intf.pas',
  DelphiDoom.Endoom.TextArt.BackgroundOnly in '..\IdTech1\Endoom\DelphiDoom.Endoom.TextArt.BackgroundOnly.pas',
  DelphiDoom.Endoom.TextArt.BackgroundForeground in '..\IdTech1\Endoom\DelphiDoom.Endoom.TextArt.BackgroundForeground.pas',
  DelphiDoom.Endoom.TextArt.Dither in '..\IdTech1\Endoom\DelphiDoom.Endoom.TextArt.Dither.pas',
  DelphiDoom.Endoom.TextArt.SpecialChars in '..\IdTech1\Endoom\DelphiDoom.Endoom.TextArt.SpecialChars.pas',
  DelphiDoom.Endoom.TextArt.Converter in '..\IdTech1\Endoom\DelphiDoom.Endoom.TextArt.Converter.pas',
  DelphiDoom.Endoom.TextArt.Factory in '..\IdTech1\Endoom\DelphiDoom.Endoom.TextArt.Factory.pas',
  DelphiDoom.Imaging.Types in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.Types.pas',
  DelphiDoom.Imaging.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.Intf.pas',
  DelphiDoom.Imaging.ImagingColorFlatBuilder.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingColorFlatBuilder.Intf.pas',
  DelphiDoom.Imaging.ImagingColorPatchBuilder.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingColorPatchBuilder.Intf.pas',
  DelphiDoom.Imaging.ImagingColumnExpander.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingColumnExpander.Intf.pas',
  DelphiDoom.Imaging.ImagingColumnPainter.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingColumnPainter.Intf.pas',
  DelphiDoom.Imaging.ImagingColumnRebuilder.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingColumnRebuilder.Intf.pas',
  DelphiDoom.Imaging.ImagingFixedColumnBuilder.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingFixedColumnBuilder.Intf.pas',
  DelphiDoom.Imaging.ImagingFlatReader.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingFlatReader.Intf.pas',
  DelphiDoom.Imaging.ImagingFlatShrinker.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingFlatShrinker.Intf.pas',
  DelphiDoom.Imaging.ImagingHiResTableBuilder.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingHiResTableBuilder.Intf.pas',
  DelphiDoom.Imaging.ImagingMeltWipe.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingMeltWipe.Intf.pas',
  DelphiDoom.Imaging.ImagingPatchReader.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingPatchReader.Intf.pas',
  DelphiDoom.Imaging.ImagingPatchWriter.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingPatchWriter.Intf.pas',
  DelphiDoom.Imaging.ImagingRandom.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingRandom.Intf.pas',
  DelphiDoom.Imaging.ImagingResampler.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingResampler.Intf.pas',
  DelphiDoom.Imaging.ImagingSineTable.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingSineTable.Intf.pas',
  DelphiDoom.Imaging.ImagingSpanGrower.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingSpanGrower.Intf.pas',
  DelphiDoom.Imaging.ImagingThumbnailBuilder.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingThumbnailBuilder.Intf.pas',
  DelphiDoom.Imaging.ImagingWallScale.Intf in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ImagingWallScale.Intf.pas',
  DelphiDoom.EndoomEditor.Types in '..\Strumenti\EndoomEditor\DelphiDoom.EndoomEditor.Types.pas',
  DelphiDoom.EndoomEditor.Intf in '..\Strumenti\EndoomEditor\DelphiDoom.EndoomEditor.Intf.pas',
  DelphiDoom.EndoomEditor.Presenter in '..\Strumenti\EndoomEditor\DelphiDoom.EndoomEditor.Presenter.pas',
  DelphiDoom.Tests.ToolsCore.Fakes in 'Source\DelphiDoom.Tests.ToolsCore.Fakes.pas',
  DelphiDoom.Tests.EndoomEditor.Fakes in 'Source\DelphiDoom.Tests.EndoomEditor.Fakes.pas',
  DelphiDoom.Tests.EndoomEditor.Presenter in 'Source\DelphiDoom.Tests.EndoomEditor.Presenter.pas';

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
