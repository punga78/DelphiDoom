{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the cinematic library (DUnitX)                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Cinematic;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.MathCore.TableCrc32 in '..\Framework\Matematica\MathCore\DelphiDoom.MathCore.TableCrc32.pas',
  DelphiDoom.MathCore.Crc32 in '..\Framework\Matematica\MathCore\DelphiDoom.MathCore.Crc32.pas',
  DelphiDoom.IdLib.Math.Math in '..\Framework\Matematica\IdLib\Math\DelphiDoom.IdLib.Math.Math.pas',
  DelphiDoom.Imaging.Types in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.Types.pas',
  DelphiDoom.Cinematic.Types in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Types.pas',
  DelphiDoom.Cinematic.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Intf.pas',
  DelphiDoom.Cinematic.RoqDecoder.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.RoqDecoder.Intf.pas',
  DelphiDoom.Cinematic.RoqPlayer.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.RoqPlayer.Intf.pas',
  DelphiDoom.Cinematic.RoqPlayerImage in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.RoqPlayerImage.pas',
  DelphiDoom.Cinematic.RoqSource.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.RoqSource.Intf.pas',
  DelphiDoom.Cinematic.Jpeg.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Jpeg.Intf.pas',
  DelphiDoom.Cinematic.MemorySource in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.MemorySource.pas',
  DelphiDoom.Cinematic.StreamSource in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.StreamSource.pas',
  DelphiDoom.Cinematic.YuvConverter in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.YuvConverter.pas',
  DelphiDoom.Cinematic.SoundDecoder in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.SoundDecoder.pas',
  DelphiDoom.Cinematic.Codebook in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Codebook.pas',
  DelphiDoom.Cinematic.ModeCodebook in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.ModeCodebook.pas',
  DelphiDoom.Cinematic.QuadMap in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.QuadMap.pas',
  DelphiDoom.Cinematic.FramePainter in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.FramePainter.pas',
  DelphiDoom.Cinematic.Decoder in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Decoder.pas',
  DelphiDoom.Cinematic.Player in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Player.pas',
  DelphiDoom.Cinematic.AudioCollector in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.AudioCollector.pas',
  DelphiDoom.Cinematic.Factory in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Factory.pas',
  DelphiDoom.Jpeg.Intf in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.Intf.pas',
  DelphiDoom.Jpeg.Types in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.Types.pas',
  DelphiDoom.Jpeg.ByteSource in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.ByteSource.pas',
  DelphiDoom.Jpeg.Frame in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.Frame.pas',
  DelphiDoom.Jpeg.MarkerReader in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.MarkerReader.pas',
  DelphiDoom.Jpeg.HuffmanTable in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.HuffmanTable.pas',
  DelphiDoom.Jpeg.BitReader in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.BitReader.pas',
  DelphiDoom.Jpeg.EntropyDecoder in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.EntropyDecoder.pas',
  DelphiDoom.Jpeg.EntropyDecoderBase in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.EntropyDecoderBase.pas',
  DelphiDoom.Jpeg.SequentialDecoder in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.SequentialDecoder.pas',
  DelphiDoom.Jpeg.ProgressiveDecoder in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.ProgressiveDecoder.pas',
  DelphiDoom.Jpeg.InverseDct in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.InverseDct.pas',
  DelphiDoom.Jpeg.SlowInverseDct in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.SlowInverseDct.pas',
  DelphiDoom.Jpeg.FloatInverseDct in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.FloatInverseDct.pas',
  DelphiDoom.Jpeg.ComponentBuffers in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.ComponentBuffers.pas',
  DelphiDoom.Jpeg.RowUpsampler in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.RowUpsampler.pas',
  DelphiDoom.Jpeg.ReplicatingUpsampler in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.ReplicatingUpsampler.pas',
  DelphiDoom.Jpeg.FancyUpsamplerH2V1 in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.FancyUpsamplerH2V1.pas',
  DelphiDoom.Jpeg.FancyUpsamplerH2V2 in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.FancyUpsamplerH2V2.pas',
  DelphiDoom.Jpeg.ColorConverter in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.ColorConverter.pas',
  DelphiDoom.Jpeg.GrayConverter in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.GrayConverter.pas',
  DelphiDoom.Jpeg.RgbConverter in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.RgbConverter.pas',
  DelphiDoom.Jpeg.YccConverter in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.YccConverter.pas',
  DelphiDoom.Jpeg.ColorConverterFactory in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.ColorConverterFactory.pas',
  DelphiDoom.Jpeg.RowRenderer in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.RowRenderer.pas',
  DelphiDoom.Jpeg.BlockSmoother in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.BlockSmoother.pas',
  DelphiDoom.Jpeg.McuTarget in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.McuTarget.pas',
  DelphiDoom.Jpeg.CoefficientTarget in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.CoefficientTarget.pas',
  DelphiDoom.Jpeg.SampleTarget in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.SampleTarget.pas',
  DelphiDoom.Jpeg.Decompressor in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.Decompressor.pas',
  DelphiDoom.Jpeg.Decoder in '..\Framework\Formati\Jpeg\DelphiDoom.Jpeg.Decoder.pas',
  DelphiDoom.Cinematic.Jpeg.Decoder in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Jpeg.Decoder.pas',
  DelphiDoom.Cinematic.Jpeg.Factory in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Jpeg.Factory.pas',
  DelphiDoom.Flic.Types in '..\Framework\Formati\Flic\DelphiDoom.Flic.Types.pas',
  DelphiDoom.Flic.FrameDecoder in '..\Framework\Formati\Flic\DelphiDoom.Flic.FrameDecoder.pas',
  DelphiDoom.Cinematic.Flic.Types in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.Types.pas',
  DelphiDoom.Cinematic.Flic.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.Intf.pas',
  DelphiDoom.Cinematic.FlicDecoder.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.FlicDecoder.Intf.pas',
  DelphiDoom.Cinematic.FlicPlayer.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.FlicPlayer.Intf.pas',
  DelphiDoom.Cinematic.Flic.PixelConverter in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.PixelConverter.pas',
  DelphiDoom.Cinematic.Flic.Decoder in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.Decoder.pas',
  DelphiDoom.Cinematic.Flic.Player in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.Player.pas',
  DelphiDoom.Cinematic.Flic.Factory in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.Factory.pas',
  DelphiDoom.Tests.Cinematic.Support in 'Source\DelphiDoom.Tests.Cinematic.Support.pas',
  DelphiDoom.Tests.Cinematic.Types in 'Source\DelphiDoom.Tests.Cinematic.Types.pas',
  DelphiDoom.Tests.Cinematic.Sources in 'Source\DelphiDoom.Tests.Cinematic.Sources.pas',
  DelphiDoom.Tests.Cinematic.YuvConverter in 'Source\DelphiDoom.Tests.Cinematic.YuvConverter.pas',
  DelphiDoom.Tests.Cinematic.SoundDecoder in 'Source\DelphiDoom.Tests.Cinematic.SoundDecoder.pas',
  DelphiDoom.Tests.Cinematic.Codebook in 'Source\DelphiDoom.Tests.Cinematic.Codebook.pas',
  DelphiDoom.Tests.Cinematic.QuadMap in 'Source\DelphiDoom.Tests.Cinematic.QuadMap.pas',
  DelphiDoom.Tests.Cinematic.FramePainter in 'Source\DelphiDoom.Tests.Cinematic.FramePainter.pas',
  DelphiDoom.Tests.Cinematic.Decoder in 'Source\DelphiDoom.Tests.Cinematic.Decoder.pas',
  DelphiDoom.Tests.Cinematic.Player in 'Source\DelphiDoom.Tests.Cinematic.Player.pas',
  DelphiDoom.Tests.Cinematic.AudioCollector in 'Source\DelphiDoom.Tests.Cinematic.AudioCollector.pas',
  DelphiDoom.Tests.Cinematic.Parity in 'Source\DelphiDoom.Tests.Cinematic.Parity.pas',
  DelphiDoom.Tests.Cinematic.FlicSupport in 'Source\DelphiDoom.Tests.Cinematic.FlicSupport.pas',
  DelphiDoom.Tests.Cinematic.FlicPixelConverter in 'Source\DelphiDoom.Tests.Cinematic.FlicPixelConverter.pas',
  DelphiDoom.Tests.Cinematic.FlicDecoder in 'Source\DelphiDoom.Tests.Cinematic.FlicDecoder.pas',
  DelphiDoom.Tests.Cinematic.FlicPlayer in 'Source\DelphiDoom.Tests.Cinematic.FlicPlayer.pas',
  DelphiDoom.Tests.Cinematic.FlicParity in 'Source\DelphiDoom.Tests.Cinematic.FlicParity.pas',
  DelphiDoom.Tests.Cinematic.ModeCodebook in 'Source\DelphiDoom.Tests.Cinematic.ModeCodebook.pas',
  DelphiDoom.Tests.Cinematic.ModeParity in 'Source\DelphiDoom.Tests.Cinematic.ModeParity.pas',
  DelphiDoom.Tests.Cinematic.JpegDecoder in 'Source\DelphiDoom.Tests.Cinematic.JpegDecoder.pas',
  DelphiDoom.Tests.Cinematic.DecoderJpeg in 'Source\DelphiDoom.Tests.Cinematic.DecoderJpeg.pas',
  DelphiDoom.Cinematic.Flic.Scene.Types in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.Scene.Types.pas',
  DelphiDoom.Cinematic.Flic.Scene.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.Scene.Intf.pas',
  DelphiDoom.Cinematic.FlicSceneAudio.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.FlicSceneAudio.Intf.pas',
  DelphiDoom.Cinematic.FlicSceneMaker.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.FlicSceneMaker.Intf.pas',
  DelphiDoom.Cinematic.FlicSource.Intf in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.FlicSource.Intf.pas',
  DelphiDoom.Cinematic.Flic.Scene in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.Scene.pas',
  DelphiDoom.Cinematic.Flic.FolderSource in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.FolderSource.pas',
  DelphiDoom.Cinematic.Flic.SceneMaker in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.SceneMaker.pas',
  DelphiDoom.Cinematic.Flic.SceneFactory in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.SceneFactory.pas',
  DelphiDoom.Cinematic.Flic.Presenter in '..\Framework\Formati\Cinematic\DelphiDoom.Cinematic.Flic.Presenter.pas',
  DelphiDoom.Tests.Cinematic.FlicScene in 'Source\DelphiDoom.Tests.Cinematic.FlicScene.pas',
  DelphiDoom.Tests.Cinematic.FlicSceneFactory in 'Source\DelphiDoom.Tests.Cinematic.FlicSceneFactory.pas',
  DelphiDoom.Tests.Cinematic.FlicPresenter in 'Source\DelphiDoom.Tests.Cinematic.FlicPresenter.pas';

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
    begin
      System.Writeln(E.ClassName, ': ', E.Message);
      System.ExitCode := 1;
    end;
  end;
end.
