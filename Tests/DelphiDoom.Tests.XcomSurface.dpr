{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom surface library (DUnitX)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later: see           }
{  Games\Xcom\Formats\README.md)                                                  }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.XcomSurface;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Xcom.Types in '..\Games\Xcom\Formats\DelphiDoom.Xcom.Types.pas',
  DelphiDoom.Xcom.Palette in '..\Games\Xcom\Formats\DelphiDoom.Xcom.Palette.pas',
  DelphiDoom.Xcom.Image in '..\Games\Xcom\Formats\DelphiDoom.Xcom.Image.pas',
  DelphiDoom.XcomSurface.Types in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Types.pas',
  DelphiDoom.XcomSurface.Sdl in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Sdl.pas',
  DelphiDoom.XcomSurface.Surface in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Surface.pas',
  DelphiDoom.XcomSurface.GfxFont in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.GfxFont.pas',
  DelphiDoom.XcomSurface.Gfx in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Gfx.pas',
  DelphiDoom.XcomSurface.ShadeFunction.Intf in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.ShadeFunction.Intf.pas',
  DelphiDoom.XcomSurface.Intf in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Intf.pas',
  DelphiDoom.XcomSurface.Shade in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Shade.pas',
  DelphiDoom.XcomSurface.Font in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Font.pas',
  DelphiDoom.XcomSurface.Factory in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Factory.pas',
  DelphiDoom.XcomSurface.Glyph.Types in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Glyph.Types.pas',
  DelphiDoom.XcomSurface.GlyphRasterizerFactory.Intf in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.GlyphRasterizerFactory.Intf.pas',
  DelphiDoom.XcomSurface.GlyphRasterizer.Intf in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.GlyphRasterizer.Intf.pas',
  DelphiDoom.XcomSurface.GlyphLevels in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.GlyphLevels.pas',
  DelphiDoom.XcomSurface.FontOverlay.Intf in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.FontOverlay.Intf.pas',
  DelphiDoom.XcomSurface.FontOverlayBuilder in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.FontOverlayBuilder.pas',
  DelphiDoom.XcomSurface.TtfFamilyName in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.TtfFamilyName.pas',
  DelphiDoom.Tests.XcomSurface.FakeRasterizer in 'Source\DelphiDoom.Tests.XcomSurface.FakeRasterizer.pas',
  DelphiDoom.Tests.XcomSurface.GlyphLevels in 'Source\DelphiDoom.Tests.XcomSurface.GlyphLevels.pas',
  DelphiDoom.Tests.XcomSurface.FontOverlayBuilder in 'Source\DelphiDoom.Tests.XcomSurface.FontOverlayBuilder.pas',
  DelphiDoom.Tests.XcomSurface.FontRestore in 'Source\DelphiDoom.Tests.XcomSurface.FontRestore.pas',
  DelphiDoom.Tests.XcomSurface.TtfFamilyName in 'Source\DelphiDoom.Tests.XcomSurface.TtfFamilyName.pas',
  DelphiDoom.Tests.XcomSurface.Script in 'Source\DelphiDoom.Tests.XcomSurface.Script.pas',
  DelphiDoom.Tests.XcomSurface.Golden in 'Source\DelphiDoom.Tests.XcomSurface.Golden.pas',
  DelphiDoom.Tests.XcomSurface.Gfx in 'Source\DelphiDoom.Tests.XcomSurface.Gfx.pas',
  DelphiDoom.Tests.XcomSurface.Surface in 'Source\DelphiDoom.Tests.XcomSurface.Surface.pas',
  DelphiDoom.XcomSurface.SurfaceSet in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SurfaceSet.pas',
  DelphiDoom.XcomSurface.Enlarger in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Enlarger.pas',
  DelphiDoom.Tests.XcomSurface.Enlarger in 'Source\DelphiDoom.Tests.XcomSurface.Enlarger.pas',
  DelphiDoom.XcomSurface.Stroke in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Stroke.pas',
  DelphiDoom.Tests.XcomSurface.Stroke in 'Source\DelphiDoom.Tests.XcomSurface.Stroke.pas',
  DelphiDoom.XcomSurface.BlendOverlay in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.BlendOverlay.pas',
  DelphiDoom.Tests.XcomSurface.BlendOverlay in 'Source\DelphiDoom.Tests.XcomSurface.BlendOverlay.pas',
  DelphiDoom.XcomSurface.Ink.Types in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Ink.Types.pas',
  DelphiDoom.XcomSurface.XcomFontDetail.Intf in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.XcomFontDetail.Intf.pas',
  DelphiDoom.XcomSurface.FontDetail.Intf in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.FontDetail.Intf.pas',
  DelphiDoom.XcomSurface.DetailGlyphBuilder in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.DetailGlyphBuilder.pas',
  DelphiDoom.XcomSurface.InkPainter in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.InkPainter.pas',
  DelphiDoom.Tests.XcomSurface.DetailGlyphBuilder in 'Source\DelphiDoom.Tests.XcomSurface.DetailGlyphBuilder.pas',
  DelphiDoom.Tests.XcomSurface.InkPainter in 'Source\DelphiDoom.Tests.XcomSurface.InkPainter.pas',
  DelphiDoom.XcomSurface.EdgeScaler in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.EdgeScaler.pas',
  DelphiDoom.Tests.XcomSurface.EdgeScaler in 'Source\DelphiDoom.Tests.XcomSurface.EdgeScaler.pas',
  DelphiDoom.Tests.XcomSurface.FindColorParity in 'Source\DelphiDoom.Tests.XcomSurface.FindColorParity.pas',
  DelphiDoom.Tests.XcomSurface.OverlayParity in 'Source\DelphiDoom.Tests.XcomSurface.OverlayParity.pas',
  DelphiDoom.XcomSurface.HdImage in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.HdImage.pas',
  DelphiDoom.XcomSurface.Hd.Intf in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.Hd.Intf.pas',
  DelphiDoom.XcomSurface.HdDiskFiles in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.HdDiskFiles.pas',
  DelphiDoom.XcomSurface.HdResampler in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.HdResampler.pas',
  DelphiDoom.XcomSurface.HdCatalog in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.HdCatalog.pas',
  DelphiDoom.XcomSurface.HdSpriteIndex in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.HdSpriteIndex.pas',
  DelphiDoom.XcomSurface.HdSpritePainter in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.HdSpritePainter.pas',
  DelphiDoom.Tests.XcomSurface.HdFakes in 'Source\DelphiDoom.Tests.XcomSurface.HdFakes.pas',
  DelphiDoom.Tests.XcomSurface.HdCatalog in 'Source\DelphiDoom.Tests.XcomSurface.HdCatalog.pas',
  DelphiDoom.Tests.XcomSurface.HdResampler in 'Source\DelphiDoom.Tests.XcomSurface.HdResampler.pas',
  DelphiDoom.Tests.XcomSurface.HdDiskFiles in 'Source\DelphiDoom.Tests.XcomSurface.HdDiskFiles.pas',
  DelphiDoom.Tests.XcomSurface.HdSpriteIndex in 'Source\DelphiDoom.Tests.XcomSurface.HdSpriteIndex.pas',
  DelphiDoom.Tests.XcomSurface.HdSpritePainter in 'Source\DelphiDoom.Tests.XcomSurface.HdSpritePainter.pas',
  DelphiDoom.Tests.XcomSurface.HdImage in 'Source\DelphiDoom.Tests.XcomSurface.HdImage.pas',
  DelphiDoom.Tests.XcomSurface.HdPainterReference in 'Source\DelphiDoom.Tests.XcomSurface.HdPainterReference.pas',
  DelphiDoom.XcomSurface.HdUpscaler in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.HdUpscaler.pas',
  DelphiDoom.Tests.XcomSurface.HdUpscaler in 'Source\DelphiDoom.Tests.XcomSurface.HdUpscaler.pas',
  DelphiDoom.XcomSurface.SvgFixed in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgFixed.pas',
  DelphiDoom.XcomSurface.SvgTypes in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgTypes.pas',
  DelphiDoom.XcomSurface.SvgElement in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgElement.pas',
  DelphiDoom.XcomSurface.SvgXmlReader in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgXmlReader.pas',
  DelphiDoom.XcomSurface.SvgNumberReader in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgNumberReader.pas',
  DelphiDoom.XcomSurface.SvgColorReader in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgColorReader.pas',
  DelphiDoom.XcomSurface.SvgPathBuilder in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgPathBuilder.pas',
  DelphiDoom.XcomSurface.SvgPathParser in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgPathParser.pas',
  DelphiDoom.XcomSurface.SvgStroker in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgStroker.pas',
  DelphiDoom.XcomSurface.SvgCoverage in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgCoverage.pas',
  DelphiDoom.XcomSurface.SvgGradientPaint in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgGradientPaint.pas',
  DelphiDoom.XcomSurface.SvgCanvas in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgCanvas.pas',
  DelphiDoom.XcomSurface.SvgRenderer in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgRenderer.pas',
  DelphiDoom.XcomSurface.SvgDecoder in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgDecoder.pas',
  DelphiDoom.XcomSurface.SvgUnsupported in '..\Games\Xcom\Surface\DelphiDoom.XcomSurface.SvgUnsupported.pas',
  DelphiDoom.Tests.XcomSurface.SvgFixed in 'Source\DelphiDoom.Tests.XcomSurface.SvgFixed.pas',
  DelphiDoom.Tests.XcomSurface.SvgNumberReader in 'Source\DelphiDoom.Tests.XcomSurface.SvgNumberReader.pas',
  DelphiDoom.Tests.XcomSurface.SvgXmlReader in 'Source\DelphiDoom.Tests.XcomSurface.SvgXmlReader.pas',
  DelphiDoom.Tests.XcomSurface.SvgRenderer in 'Source\DelphiDoom.Tests.XcomSurface.SvgRenderer.pas',
  DelphiDoom.Tests.XcomSurface.SvgDecoder in 'Source\DelphiDoom.Tests.XcomSurface.SvgDecoder.pas';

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
