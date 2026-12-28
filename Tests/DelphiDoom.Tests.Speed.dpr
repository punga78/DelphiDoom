{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the speed library (DUnitX)                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Speed;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.GameData.Types in '..\IdTech1\GameData\DelphiDoom.GameData.Types.pas',
  DelphiDoom.GameData.Intf in '..\IdTech1\GameData\DelphiDoom.GameData.Intf.pas',
  DelphiDoom.GameData.PatchBuilder in '..\IdTech1\GameData\DelphiDoom.GameData.PatchBuilder.pas',
  DelphiDoom.GameData.WadComposer in '..\IdTech1\GameData\DelphiDoom.GameData.WadComposer.pas',
  DelphiDoom.GameData.Factory in '..\IdTech1\GameData\DelphiDoom.GameData.Factory.pas',
  DelphiDoom.Speed.Types in '..\IdTech1\Speed\DelphiDoom.Speed.Types.pas',
  DelphiDoom.Speed.Intf in '..\IdTech1\Speed\DelphiDoom.Speed.Intf.pas',
  DelphiDoom.Speed.Names in '..\IdTech1\Speed\DelphiDoom.Speed.Names.pas',
  DelphiDoom.Speed.Container in '..\IdTech1\Speed\DelphiDoom.Speed.Container.pas',
  DelphiDoom.Speed.PaletteBuilder in '..\IdTech1\Speed\DelphiDoom.Speed.PaletteBuilder.pas',
  DelphiDoom.Speed.Is2Decoder in '..\IdTech1\Speed\DelphiDoom.Speed.Is2Decoder.pas',
  DelphiDoom.Speed.CircuitReader in '..\IdTech1\Speed\DelphiDoom.Speed.CircuitReader.pas',
  DelphiDoom.Speed.LevelBuilder in '..\IdTech1\Speed\DelphiDoom.Speed.LevelBuilder.pas',
  DelphiDoom.Speed.FontData in '..\IdTech1\Speed\DelphiDoom.Speed.FontData.pas',
  DelphiDoom.Speed.FontBuilder in '..\IdTech1\Speed\DelphiDoom.Speed.FontBuilder.pas',
  DelphiDoom.Speed.RawSound in '..\IdTech1\Speed\DelphiDoom.Speed.RawSound.pas',
  DelphiDoom.Speed.MapBitmapBuilder in '..\IdTech1\Speed\DelphiDoom.Speed.MapBitmapBuilder.pas',
  DelphiDoom.Speed.Translator in '..\IdTech1\Speed\DelphiDoom.Speed.Translator.pas',
  DelphiDoom.Speed.Factory in '..\IdTech1\Speed\DelphiDoom.Speed.Factory.pas',
  DelphiDoom.Tests.GameData.Scenarios in 'Source\DelphiDoom.Tests.GameData.Scenarios.pas',
  DelphiDoom.Tests.Speed.Fakes in 'Source\DelphiDoom.Tests.Speed.Fakes.pas',
  DelphiDoom.Tests.Speed.JclBuilder in 'Source\DelphiDoom.Tests.Speed.JclBuilder.pas',
  DelphiDoom.Tests.Speed.Names in 'Source\DelphiDoom.Tests.Speed.Names.pas',
  DelphiDoom.Tests.Speed.Container in 'Source\DelphiDoom.Tests.Speed.Container.pas',
  DelphiDoom.Tests.Speed.Is2Decoder in 'Source\DelphiDoom.Tests.Speed.Is2Decoder.pas',
  DelphiDoom.Tests.Speed.PaletteBuilder in 'Source\DelphiDoom.Tests.Speed.PaletteBuilder.pas',
  DelphiDoom.Tests.Speed.CircuitReader in 'Source\DelphiDoom.Tests.Speed.CircuitReader.pas',
  DelphiDoom.Tests.Speed.LevelBuilder in 'Source\DelphiDoom.Tests.Speed.LevelBuilder.pas',
  DelphiDoom.Tests.Speed.RawSound in 'Source\DelphiDoom.Tests.Speed.RawSound.pas',
  DelphiDoom.Tests.Speed.MapBitmapBuilder in 'Source\DelphiDoom.Tests.Speed.MapBitmapBuilder.pas',
  DelphiDoom.Tests.Speed.Translator in 'Source\DelphiDoom.Tests.Speed.Translator.pas',
  DelphiDoom.Tests.Speed.I3dModels in 'Source\DelphiDoom.Tests.Speed.I3dModels.pas',
  DelphiDoom.Racing.Types in '..\Games\Racing\DelphiDoom.Racing.Types.pas',
  DelphiDoom.Racing.CarSounds.Intf in '..\Games\Racing\DelphiDoom.Racing.CarSounds.Intf.pas',
  DelphiDoom.Racing.Driver.Intf in '..\Games\Racing\DelphiDoom.Racing.Driver.Intf.pas',
  DelphiDoom.Racing.Effects.Intf in '..\Games\Racing\DelphiDoom.Racing.Effects.Intf.pas',
  DelphiDoom.Racing.GridAssigner.Intf in '..\Games\Racing\DelphiDoom.Racing.GridAssigner.Intf.pas',
  DelphiDoom.Racing.Ground.Intf in '..\Games\Racing\DelphiDoom.Racing.Ground.Intf.pas',
  DelphiDoom.Racing.Particles.Intf in '..\Games\Racing\DelphiDoom.Racing.Particles.Intf.pas',
  DelphiDoom.Racing.Physics.Intf in '..\Games\Racing\DelphiDoom.Racing.Physics.Intf.pas',
  DelphiDoom.Racing.PlayerDriver.Intf in '..\Games\Racing\DelphiDoom.Racing.PlayerDriver.Intf.pas',
  DelphiDoom.Racing.PlayerEvents.Intf in '..\Games\Racing\DelphiDoom.Racing.PlayerEvents.Intf.pas',
  DelphiDoom.Racing.RaceEvents.Intf in '..\Games\Racing\DelphiDoom.Racing.RaceEvents.Intf.pas',
  DelphiDoom.Racing.RaceSettings.Intf in '..\Games\Racing\DelphiDoom.Racing.RaceSettings.Intf.pas',
  DelphiDoom.Racing.RaceState.Intf in '..\Games\Racing\DelphiDoom.Racing.RaceState.Intf.pas',
  DelphiDoom.Racing.ScoreTable.Intf in '..\Games\Racing\DelphiDoom.Racing.ScoreTable.Intf.pas',
  DelphiDoom.Racing.Track.Intf in '..\Games\Racing\DelphiDoom.Racing.Track.Intf.pas',
  DelphiDoom.Racing.Intf in '..\Games\Racing\DelphiDoom.Racing.Intf.pas',
  DelphiDoom.Racing.Math in '..\Games\Racing\DelphiDoom.Racing.Math.pas',
  DelphiDoom.Racing.CarData in '..\Games\Racing\DelphiDoom.Racing.CarData.pas',
  DelphiDoom.Racing.GearBox in '..\Games\Racing\DelphiDoom.Racing.GearBox.pas',
  DelphiDoom.Racing.Ground in '..\Games\Racing\DelphiDoom.Racing.Ground.pas',
  DelphiDoom.Racing.CarSounds in '..\Games\Racing\DelphiDoom.Racing.CarSounds.pas',
  DelphiDoom.Racing.Particles in '..\Games\Racing\DelphiDoom.Racing.Particles.pas',
  DelphiDoom.Racing.Track in '..\Games\Racing\DelphiDoom.Racing.Track.pas',
  DelphiDoom.Racing.Physics in '..\Games\Racing\DelphiDoom.Racing.Physics.pas',
  DelphiDoom.Racing.AiDriver in '..\Games\Racing\DelphiDoom.Racing.AiDriver.pas',
  DelphiDoom.Racing.PlayerDriver in '..\Games\Racing\DelphiDoom.Racing.PlayerDriver.pas',
  DelphiDoom.Racing.ScoreTable in '..\Games\Racing\DelphiDoom.Racing.ScoreTable.pas',
  DelphiDoom.Racing.GridAssigner in '..\Games\Racing\DelphiDoom.Racing.GridAssigner.pas',
  DelphiDoom.Racing.RaceState in '..\Games\Racing\DelphiDoom.Racing.RaceState.pas',
  DelphiDoom.Racing.PathReader in '..\Games\Racing\DelphiDoom.Racing.PathReader.pas',
  DelphiDoom.Racing.Factory in '..\Games\Racing\DelphiDoom.Racing.Factory.pas',
  DelphiDoom.Speed.Sim.Geometry in '..\IdTech1\Speed\DelphiDoom.Speed.Sim.Geometry.pas',
  DelphiDoom.Speed.Sim.Effects in '..\IdTech1\Speed\DelphiDoom.Speed.Sim.Effects.pas',
  DelphiDoom.Speed.Sim.LogSink in '..\IdTech1\Speed\DelphiDoom.Speed.Sim.LogSink.pas',
  DelphiDoom.Speed.RaceSimulation in '..\IdTech1\Speed\DelphiDoom.Speed.RaceSimulation.pas',
  DelphiDoom.Speed.Composition in '..\IdTech1\Speed\DelphiDoom.Speed.Composition.pas',
  DelphiDoom.Tests.Speed.RaceSimulation in 'Source\DelphiDoom.Tests.Speed.RaceSimulation.pas',
  DelphiDoom.Speed.DoomFontAliases in '..\IdTech1\Speed\DelphiDoom.Speed.DoomFontAliases.pas',
  DelphiDoom.Engine.Wad.Converter.Intf in '..\IdTech1\Base\DelphiDoom.Engine.Wad.Converter.Intf.pas',
  DelphiDoom.Engine.Speed.TextureFiles in '..\IdTech1\Base\DelphiDoom.Engine.Speed.TextureFiles.pas',
  DelphiDoom.Engine.Speed.DataConverter in'..\IdTech1\Base\DelphiDoom.Engine.Speed.DataConverter.pas',
  DelphiDoom.Tests.Speed.DoomFontAliases in 'Source\DelphiDoom.Tests.Speed.DoomFontAliases.pas',
  DelphiDoom.Tests.Speed.EngineDataConverter in 'Source\DelphiDoom.Tests.Speed.EngineDataConverter.pas',
  DelphiDoom.Speed.MapInfoReader in '..\IdTech1\Speed\DelphiDoom.Speed.MapInfoReader.pas',
  DelphiDoom.Tests.Speed.MapInfoReader in 'Source\DelphiDoom.Tests.Speed.MapInfoReader.pas',
  DelphiDoom.Speed.TriangleRasterizer in '..\IdTech1\Speed\DelphiDoom.Speed.TriangleRasterizer.pas',
  DelphiDoom.Speed.CarSpriteRenderer in '..\IdTech1\Speed\DelphiDoom.Speed.CarSpriteRenderer.pas',
  DelphiDoom.Tests.Speed.CarSpriteRenderer in 'Source\DelphiDoom.Tests.Speed.CarSpriteRenderer.pas',
  DelphiDoom.Tests.Speed.TriangleRasterizer in 'Source\DelphiDoom.Tests.Speed.TriangleRasterizer.pas',
  DelphiDoom.Speed.ActorDefinitions in '..\IdTech1\Speed\DelphiDoom.Speed.ActorDefinitions.pas',
  DelphiDoom.Speed.DoomPictureAliases in '..\IdTech1\Speed\DelphiDoom.Speed.DoomPictureAliases.pas',
  DelphiDoom.Speed.CarSpriteBuilder in '..\IdTech1\Speed\DelphiDoom.Speed.CarSpriteBuilder.pas',
  DelphiDoom.Tests.Speed.ActorDefinitions in 'Source\DelphiDoom.Tests.Speed.ActorDefinitions.pas',
  DelphiDoom.Speed.SkyTextures in '..\IdTech1\Speed\DelphiDoom.Speed.SkyTextures.pas',
  DelphiDoom.Speed.UmapInfoBuilder in '..\IdTech1\Speed\DelphiDoom.Speed.UmapInfoBuilder.pas',
  DelphiDoom.Tests.Speed.SkyTextures in 'Source\DelphiDoom.Tests.Speed.SkyTextures.pas',
  DelphiDoom.Speed.WorldActors in '..\IdTech1\Speed\DelphiDoom.Speed.WorldActors.pas',
  DelphiDoom.Tests.Speed.WorldActors in 'Source\DelphiDoom.Tests.Speed.WorldActors.pas',
  DelphiDoom.Tests.Speed.FullGame in 'Source\DelphiDoom.Tests.Speed.FullGame.pas',
  DelphiDoom.Speed.FileSource.Intf in '..\IdTech1\Speed\DelphiDoom.Speed.FileSource.Intf.pas',
  DelphiDoom.Speed.ModelAppearances.Intf in '..\IdTech1\Speed\DelphiDoom.Speed.ModelAppearances.Intf.pas',
  DelphiDoom.Speed.ModelDefinitions in '..\IdTech1\Speed\DelphiDoom.Speed.ModelDefinitions.pas',
  DelphiDoom.Tests.Speed.ModelDefinitions in 'Source\DelphiDoom.Tests.Speed.ModelDefinitions.pas',
  DelphiDoom.Speed.CarModelAppearance in '..\IdTech1\Speed\DelphiDoom.Speed.CarModelAppearance.pas',
  DelphiDoom.Tests.Speed.CarModelAppearance in 'Source\DelphiDoom.Tests.Speed.CarModelAppearance.pas',
  DelphiDoom.Speed.MenuFrame in '..\IdTech1\Speed\DelphiDoom.Speed.MenuFrame.pas',
  DelphiDoom.Tests.Speed.MenuFrame in 'Source\DelphiDoom.Tests.Speed.MenuFrame.pas',
  DelphiDoom.Speed.CarPictures.Types in '..\IdTech1\Speed\DelphiDoom.Speed.CarPictures.Types.pas',
  DelphiDoom.Speed.GamePalettes.Intf in '..\IdTech1\Speed\DelphiDoom.Speed.GamePalettes.Intf.pas',
  DelphiDoom.Tests.Speed.FakeFileSource in 'Source\DelphiDoom.Tests.Speed.FakeFileSource.pas',
  DelphiDoom.Tests.Speed.FakeGamePalettes in 'Source\DelphiDoom.Tests.Speed.FakeGamePalettes.pas',
  DelphiDoom.Tests.Speed.FakeTextureSource in 'Source\DelphiDoom.Tests.Speed.FakeTextureSource.pas',
  DelphiDoom.Speed.CarPreview.Intf in '..\IdTech1\Speed\DelphiDoom.Speed.CarPreview.Intf.pas',
  DelphiDoom.Speed.CarPreview in '..\IdTech1\Speed\DelphiDoom.Speed.CarPreview.pas',
  DelphiDoom.Tests.Speed.CarPreview in 'Source\DelphiDoom.Tests.Speed.CarPreview.pas',
  d_delphi in 'Shim\Speed\d_delphi.pas',
  mdl_base in '..\IdTech1\OpenGl\Legacy\mdl_base.pas',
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
  DelphiDoom.OpenGl.Recorder.Hook in '..\Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Hook.pas',
  DelphiDoom.Tests.OpenGl.FakeLineRecorder in 'Source\DelphiDoom.Tests.OpenGl.FakeLineRecorder.pas',
  DelphiDoom.Tests.Speed.FakeGl in 'Source\DelphiDoom.Tests.Speed.FakeGl.pas',
  DelphiDoom.Engine.Models.Renderer in '..\IdTech1\OpenGl\Legacy\DelphiDoom.Engine.Models.Renderer.pas',
  DelphiDoom.Engine.Models.Formats.Intf in '..\IdTech1\Base\DelphiDoom.Engine.Models.Formats.Intf.pas',
  DelphiDoom.Engine.Speed.ModelTextures in '..\IdTech1\Speed\DelphiDoom.Engine.Speed.ModelTextures.pas',
  DelphiDoom.Engine.Speed.ModelTarget in '..\IdTech1\Speed\DelphiDoom.Engine.Speed.ModelTarget.pas',
  DelphiDoom.Engine.Speed.Model in '..\IdTech1\Speed\DelphiDoom.Engine.Speed.Model.pas',
  DelphiDoom.Engine.Speed.ModelFormats in '..\IdTech1\Speed\DelphiDoom.Engine.Speed.ModelFormats.pas',
  DelphiDoom.Engine.Speed.PlayerCarModel in '..\IdTech1\Speed\DelphiDoom.Engine.Speed.PlayerCarModel.pas',
  DelphiDoom.Tests.Speed.EngineModel in 'Source\DelphiDoom.Tests.Speed.EngineModel.pas',
  DelphiDoom.Tests.Speed.EngineModelFormats in 'Source\DelphiDoom.Tests.Speed.EngineModelFormats.pas';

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

