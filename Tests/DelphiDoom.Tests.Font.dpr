{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Font library (DUnitX)                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Font;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Font.Types in '..\Strumenti\Font\DelphiDoom.Font.Types.pas',
  DelphiDoom.Font.Settings in '..\Strumenti\Font\DelphiDoom.Font.Settings.pas',
  DelphiDoom.Font.SettingsFormat in '..\Strumenti\Font\DelphiDoom.Font.SettingsFormat.pas',
  DelphiDoom.Font.Intf in '..\Strumenti\Font\DelphiDoom.Font.Intf.pas',
  DelphiDoom.Font.GlyphCropper in '..\Strumenti\Font\DelphiDoom.Font.GlyphCropper.pas',
  DelphiDoom.Font.TextComposer in '..\Strumenti\Font\DelphiDoom.Font.TextComposer.pas',
  DelphiDoom.Font.GridComposer in '..\Strumenti\Font\DelphiDoom.Font.GridComposer.pas',
  DelphiDoom.Font.PerlinNoise in '..\Strumenti\Font\DelphiDoom.Font.PerlinNoise.pas',
  DelphiDoom.MathCore.SoftExtended in '..\Framework\Matematica\MathCore\DelphiDoom.MathCore.SoftExtended.pas',
  DelphiDoom.Font.Colorizer in '..\Strumenti\Font\DelphiDoom.Font.Colorizer.pas',
  DelphiDoom.Font.Exporter in '..\Strumenti\Font\DelphiDoom.Font.Exporter.pas',
  DelphiDoom.Font.LumpNames in '..\Strumenti\Font\DelphiDoom.Font.LumpNames.pas',
  DelphiDoom.Font.WadGenerator in '..\Strumenti\Font\DelphiDoom.Font.WadGenerator.pas',
  DelphiDoom.Font.Factory in '..\Strumenti\Font\DelphiDoom.Font.Factory.pas',
  DelphiDoom.Wad.Factory in '..\Framework\Formati\Wad\DelphiDoom.Wad.Factory.pas',
  DelphiDoom.Palette.GamePalettes in '..\Framework\Formati\Palette\DelphiDoom.Palette.GamePalettes.pas',
  DelphiDoom.Palette.ColorMatcher in '..\Framework\Formati\Palette\DelphiDoom.Palette.ColorMatcher.pas',
  DelphiDoom.Palette.NearestColor in '..\Framework\Formati\Palette\DelphiDoom.Palette.NearestColor.pas',
  DelphiDoom.Imaging.PatchWriter in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.PatchWriter.pas',
  DelphiDoom.Imaging.Factory in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.Factory.pas',
  DelphiDoom.Imaging.ColorPatchBuilder in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ColorPatchBuilder.pas',
  DelphiDoom.Imaging.ColorFlatBuilder in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ColorFlatBuilder.pas',
  DelphiDoom.Palette.Types in '..\Framework\Formati\Palette\DelphiDoom.Palette.Types.pas',
  DelphiDoom.Palette.Intf in '..\Framework\Formati\Palette\DelphiDoom.Palette.Intf.pas',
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
  DelphiDoom.Wad.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.Intf.pas',
  DelphiDoom.Wad.Types in '..\Framework\Formati\Wad\DelphiDoom.Wad.Types.pas',
  DelphiDoom.Wad.Pak.Intf in '..\Framework\Formati\Wad\Pak\DelphiDoom.Wad.Pak.Intf.pas',
  DelphiDoom.Wad.PakPathResolver.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.PakPathResolver.Intf.pas',
  DelphiDoom.Wad.Directory in '..\Framework\Formati\Wad\DelphiDoom.Wad.Directory.pas',
  DelphiDoom.Wad.LumpCache in '..\Framework\Formati\Wad\DelphiDoom.Wad.LumpCache.pas',
  DelphiDoom.Wad.Builder in '..\Framework\Formati\Wad\DelphiDoom.Wad.Builder.pas',
  DelphiDoom.Wad.Source.Wad in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Wad.pas',
  DelphiDoom.Wad.Source.Wad2 in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Wad2.pas',
  DelphiDoom.Wad.Source.Pak in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Pak.pas',
  DelphiDoom.Wad.Zip.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.Zip.Intf.pas',
  DelphiDoom.Wad.Source.Zip in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Zip.pas',
  DelphiDoom.Wad.Source.Folder in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Folder.pas',
  DelphiDoom.Wad.Source.SingleFile in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.SingleFile.pas',
  DelphiDoom.Wad.Pak.Index in '..\Framework\Formati\Wad\Pak\DelphiDoom.Wad.Pak.Index.pas',
  DelphiDoom.Wad.Pak.PathResolver in '..\Framework\Formati\Wad\Pak\DelphiDoom.Wad.Pak.PathResolver.pas',
  DelphiDoom.Palette.GamePaletteData in '..\Framework\Formati\Palette\DelphiDoom.Palette.GamePaletteData.pas',
  DelphiDoom.Imaging.Types in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.Types.pas',
  DelphiDoom.Imaging.ColumnPainter in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ColumnPainter.pas',
  DelphiDoom.Imaging.ColumnRebuilder in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ColumnRebuilder.pas',
  DelphiDoom.Imaging.FixedColumn in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.FixedColumn.pas',
  DelphiDoom.Imaging.PatchReader in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.PatchReader.pas',
  DelphiDoom.Imaging.FlatReader in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.FlatReader.pas',
  DelphiDoom.Imaging.FlatShrinker in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.FlatShrinker.pas',
  DelphiDoom.Imaging.SpanGrower in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.SpanGrower.pas',
  DelphiDoom.Imaging.ColumnExpander in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ColumnExpander.pas',
  DelphiDoom.Imaging.HiResTables in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.HiResTables.pas',
  DelphiDoom.Imaging.MeltWipe in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.MeltWipe.pas',
  DelphiDoom.Imaging.SineTable in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.SineTable.pas',
  DelphiDoom.Imaging.WallScale in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.WallScale.pas',
  DelphiDoom.Imaging.ThumbnailBuilder in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ThumbnailBuilder.pas',
  DelphiDoom.Wad.Pak.Types in '..\Framework\Formati\Wad\Pak\DelphiDoom.Wad.Pak.Types.pas',
  DelphiDoom.Wad.Name in '..\Framework\Formati\Wad\DelphiDoom.Wad.Name.pas',
  DelphiDoom.Wad.Indicators in '..\Framework\Formati\Wad\DelphiDoom.Wad.Indicators.pas',
  DelphiDoom.Wad.Source.Base in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Base.pas',
  DelphiDoom.Wad.Pak.Names in '..\Framework\Formati\Wad\Pak\DelphiDoom.Wad.Pak.Names.pas',
  DelphiDoom.Imaging.ColorMath in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.ColorMath.pas',
  DelphiDoom.Tests.Sound.Digest in 'Source\DelphiDoom.Tests.Sound.Digest.pas',
  DelphiDoom.Tests.Font.SyntheticGlyphs in 'Source\DelphiDoom.Tests.Font.SyntheticGlyphs.pas',
  DelphiDoom.Tests.Font.Scenarios in 'Source\DelphiDoom.Tests.Font.Scenarios.pas',
  DelphiDoom.Tests.Font.Golden in 'Source\DelphiDoom.Tests.Font.Golden.pas',
  DelphiDoom.Tests.Font.Fakes in 'Source\DelphiDoom.Tests.Font.Fakes.pas',
  DelphiDoom.Tests.Font.Settings in 'Source\DelphiDoom.Tests.Font.Settings.pas',
  DelphiDoom.Tests.Font.PerlinNoise in 'Source\DelphiDoom.Tests.Font.PerlinNoise.pas',
  DelphiDoom.Tests.Font.Colorizer in 'Source\DelphiDoom.Tests.Font.Colorizer.pas',
  DelphiDoom.Tests.Font.GlyphCropper in 'Source\DelphiDoom.Tests.Font.GlyphCropper.pas',
  DelphiDoom.Tests.Font.TextComposer in 'Source\DelphiDoom.Tests.Font.TextComposer.pas',
  DelphiDoom.Tests.Font.Exporter in 'Source\DelphiDoom.Tests.Font.Exporter.pas',
  DelphiDoom.Tests.Font.LumpNames in 'Source\DelphiDoom.Tests.Font.LumpNames.pas',
  DelphiDoom.Tests.Font.WadGenerator in 'Source\DelphiDoom.Tests.Font.WadGenerator.pas';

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
