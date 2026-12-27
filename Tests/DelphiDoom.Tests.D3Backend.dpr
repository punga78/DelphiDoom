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
  DelphiDoom.D3Backend.DrawSettings.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.DrawSettings.Intf.pas',
  DelphiDoom.D3Backend.DrawSettings in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.DrawSettings.pas',
  DelphiDoom.D3Backend.Image.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Image.Intf.pas',
  DelphiDoom.D3Backend.Images.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Images.Intf.pas',
  DelphiDoom.D3Backend.Image in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Image.pas',
  DelphiDoom.D3Backend.Images in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Images.pas',
  DelphiDoom.D3Backend.Material.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Material.Intf.pas',
  DelphiDoom.D3Backend.View.Types in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.View.Types.pas',
  DelphiDoom.D3Backend.VertexCache.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.VertexCache.Intf.pas',
  DelphiDoom.D3Backend.VertexCache in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.VertexCache.pas',
  DelphiDoom.D3Backend.ViewPasses.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ViewPasses.Intf.pas',
  DelphiDoom.D3Backend.Window.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Window.Intf.pas',
  DelphiDoom.D3Backend.ViewState in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ViewState.pas',
  DelphiDoom.D3Backend.ElementsDrawer in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ElementsDrawer.pas',
  DelphiDoom.D3Backend.SurfaceListRenderer in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.SurfaceListRenderer.pas',
  DelphiDoom.D3Backend.StageTexturing in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.StageTexturing.pas',
  DelphiDoom.D3Backend.LightScale in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.LightScale.pas',
  DelphiDoom.D3Backend.DepthPass in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.DepthPass.pas',
  DelphiDoom.D3Backend.Backend in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Backend.pas',
  DelphiDoom.D3Backend.Shadow.Types in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Shadow.Types.pas',
  DelphiDoom.D3Backend.ShadowCache.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ShadowCache.Intf.pas',
  DelphiDoom.D3Backend.ShadowCache in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ShadowCache.pas',
  DelphiDoom.D3Backend.LightPassSettings.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.LightPassSettings.Intf.pas',
  DelphiDoom.D3Backend.LightPassSettings in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.LightPassSettings.pas',
  DelphiDoom.D3Backend.DepthHack in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.DepthHack.pas',
  DelphiDoom.D3Backend.SurfaceChain.Types in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.SurfaceChain.Types.pas',
  DelphiDoom.D3Backend.SurfaceChainRenderer in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.SurfaceChainRenderer.pas',
  DelphiDoom.D3Backend.StencilShadowPass in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.StencilShadowPass.pas',
  DelphiDoom.D3Backend.InteractionDrawer.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.InteractionDrawer.Intf.pas',
  DelphiDoom.D3Backend.LightInteractionPass in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.LightInteractionPass.pas',
  DelphiDoom.D3Backend.Factory in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Factory.pas',
  DelphiDoom.D3Backend.FloatMask in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.FloatMask.pas',
  DelphiDoom.D3Backend.ShaderPassSettings.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ShaderPassSettings.Intf.pas',
  DelphiDoom.D3Backend.ShaderPassSettings in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ShaderPassSettings.pas',
  DelphiDoom.D3Backend.ShaderMaterial.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ShaderMaterial.Intf.pas',
  DelphiDoom.D3Backend.ProgramNumbers.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ProgramNumbers.Intf.pas',
  DelphiDoom.D3Backend.ShaderPassImages.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ShaderPassImages.Intf.pas',
  DelphiDoom.D3Backend.ShaderPass in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ShaderPass.pas',
  DelphiDoom.D3Backend.FogLightPass in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.FogLightPass.pas',
  DelphiDoom.D3Backend.LightScalePass in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.LightScalePass.pas',
  DelphiDoom.D3Backend.ViewPasses in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ViewPasses.pas',
  DelphiDoom.D3Backend.SkyTexGen in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.SkyTexGen.pas',
  DelphiDoom.Tests.Shared.Files in 'Source\DelphiDoom.Tests.Shared.Files.pas',
  DelphiDoom.Tests.Shared.Golden in 'Source\DelphiDoom.Tests.Shared.Golden.pas',
  DelphiDoom.Tests.D3Backend.FakeRecorder in 'Source\DelphiDoom.Tests.D3Backend.FakeRecorder.pas',
  DelphiDoom.Tests.D3Backend.FakeLog in 'Source\DelphiDoom.Tests.D3Backend.FakeLog.pas',
  DelphiDoom.Tests.D3Backend.GlStateScenario in 'Source\DelphiDoom.Tests.D3Backend.GlStateScenario.pas',
  DelphiDoom.Tests.D3Backend.GlStateParity in 'Source\DelphiDoom.Tests.D3Backend.GlStateParity.pas',
  DelphiDoom.Tests.D3Backend.GlState in 'Source\DelphiDoom.Tests.D3Backend.GlState.pas',
  DelphiDoom.Tests.D3Backend.RecordingGlDevice in 'Source\DelphiDoom.Tests.D3Backend.RecordingGlDevice.pas',
  DelphiDoom.Tests.D3Backend.GlDevice in 'Source\DelphiDoom.Tests.D3Backend.GlDevice.pas',
  DelphiDoom.D3Backend.TgaFile in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.TgaFile.pas',
  DelphiDoom.Tests.D3Backend.TgaFile in 'Source\DelphiDoom.Tests.D3Backend.TgaFile.pas',
  DelphiDoom.Tests.D3Backend.Settings in 'Source\DelphiDoom.Tests.D3Backend.Settings.pas',
  DelphiDoom.Tests.D3Backend.LineLog in 'Source\DelphiDoom.Tests.D3Backend.LineLog.pas',
  DelphiDoom.Tests.D3Backend.FakeMaterial in 'Source\DelphiDoom.Tests.D3Backend.FakeMaterial.pas',
  DelphiDoom.Tests.D3Backend.FakeViewPasses in 'Source\DelphiDoom.Tests.D3Backend.FakeViewPasses.pas',
  DelphiDoom.Tests.D3Backend.FakeWindow in 'Source\DelphiDoom.Tests.D3Backend.FakeWindow.pas',
  DelphiDoom.Tests.D3Backend.BackendScenario in 'Source\DelphiDoom.Tests.D3Backend.BackendScenario.pas',
  DelphiDoom.Tests.D3Backend.BackendParity in 'Source\DelphiDoom.Tests.D3Backend.BackendParity.pas',
  DelphiDoom.Tests.D3Backend.ViewTypes in 'Source\DelphiDoom.Tests.D3Backend.ViewTypes.pas',
  DelphiDoom.Tests.D3Backend.VertexCache in 'Source\DelphiDoom.Tests.D3Backend.VertexCache.pas',
  DelphiDoom.Tests.D3Backend.LightScale in 'Source\DelphiDoom.Tests.D3Backend.LightScale.pas',
  DelphiDoom.Tests.D3Backend.StageTexturing in 'Source\DelphiDoom.Tests.D3Backend.StageTexturing.pas',
  DelphiDoom.Tests.D3Backend.GlStateImages in 'Source\DelphiDoom.Tests.D3Backend.GlStateImages.pas',
  DelphiDoom.Tests.D3Backend.Backend in 'Source\DelphiDoom.Tests.D3Backend.Backend.pas',
  DelphiDoom.Tests.D3Backend.DrawSettings in 'Source\DelphiDoom.Tests.D3Backend.DrawSettings.pas',
  DelphiDoom.Tests.D3Backend.MarsCity in 'Source\DelphiDoom.Tests.D3Backend.MarsCity.pas',
  DelphiDoom.Tests.D3Backend.FakeInteractionDrawer in 'Source\DelphiDoom.Tests.D3Backend.FakeInteractionDrawer.pas',
  DelphiDoom.Tests.D3Backend.ShadowScenario in 'Source\DelphiDoom.Tests.D3Backend.ShadowScenario.pas',
  DelphiDoom.Tests.D3Backend.ShadowParity in 'Source\DelphiDoom.Tests.D3Backend.ShadowParity.pas',
  DelphiDoom.Tests.D3Backend.ShadowCache in 'Source\DelphiDoom.Tests.D3Backend.ShadowCache.pas',
  DelphiDoom.Tests.D3Backend.LightInteractionPass in 'Source\DelphiDoom.Tests.D3Backend.LightInteractionPass.pas',
  DelphiDoom.Tests.D3Backend.MarsCityShadows in 'Source\DelphiDoom.Tests.D3Backend.MarsCityShadows.pas',
  DelphiDoom.D3Backend.GlDriverAnswers.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.GlDriverAnswers.Intf.pas',
  DelphiDoom.D3Backend.GlDriverAnswers in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.GlDriverAnswers.pas',
  DelphiDoom.D3Backend.Programs.Types in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Programs.Types.pas',
  DelphiDoom.D3Backend.ProgramSource.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ProgramSource.Intf.pas',
  DelphiDoom.D3Backend.ConsolePrinter in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ConsolePrinter.pas',
  DelphiDoom.D3Backend.ArbPrograms.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ArbPrograms.Intf.pas',
  DelphiDoom.D3Backend.ArbPrograms in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ArbPrograms.pas',
  DelphiDoom.Tests.D3Backend.FakeProgramSource in 'Source\DelphiDoom.Tests.D3Backend.FakeProgramSource.pas',
  DelphiDoom.Tests.D3Backend.FolderProgramSource in 'Source\DelphiDoom.Tests.D3Backend.FolderProgramSource.pas',
  DelphiDoom.Tests.D3Backend.ProgramsLog in 'Source\DelphiDoom.Tests.D3Backend.ProgramsLog.pas',
  DelphiDoom.Tests.D3Backend.ProgramsScenario in 'Source\DelphiDoom.Tests.D3Backend.ProgramsScenario.pas',
  DelphiDoom.Tests.D3Backend.ProgramsParity in 'Source\DelphiDoom.Tests.D3Backend.ProgramsParity.pas',
  DelphiDoom.Tests.D3Backend.ArbPrograms in 'Source\DelphiDoom.Tests.D3Backend.ArbPrograms.pas',
  DelphiDoom.Tests.D3Backend.ConsolePrinter in 'Source\DelphiDoom.Tests.D3Backend.ConsolePrinter.pas',
  DelphiDoom.Tests.D3Backend.GlDriverAnswers in 'Source\DelphiDoom.Tests.D3Backend.GlDriverAnswers.pas',
  DelphiDoom.Tests.D3Backend.GlDeviceResources in 'Source\DelphiDoom.Tests.D3Backend.GlDeviceResources.pas',
  DelphiDoom.D3Backend.Image.Types in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Image.Types.pas',
  DelphiDoom.D3Backend.ImageSettings.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ImageSettings.Intf.pas',
  DelphiDoom.D3Backend.ImageSettings in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ImageSettings.pas',
  DelphiDoom.D3Backend.ImageFormatSelector in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ImageFormatSelector.pas',
  DelphiDoom.D3Backend.GeneratedImage.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.GeneratedImage.Intf.pas',
  DelphiDoom.D3Backend.GlErrorCheck in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.GlErrorCheck.pas',
  DelphiDoom.D3Backend.GlImage in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.GlImage.pas',
  DelphiDoom.D3Backend.ImageGenerators in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ImageGenerators.pas',
  DelphiDoom.Imaging.Types in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.Types.pas',
  DelphiDoom.Imaging.Rgba.Image in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.Rgba.Image.pas',
  DelphiDoom.Imaging.Rgba.Sampler in '..\Framework\Formati\Imaging\DelphiDoom.Imaging.Rgba.Sampler.pas',
  DelphiDoom.Tests.D3Backend.ImagesScenario in 'Source\DelphiDoom.Tests.D3Backend.ImagesScenario.pas',
  DelphiDoom.Tests.D3Backend.ImagesParity in 'Source\DelphiDoom.Tests.D3Backend.ImagesParity.pas',
  DelphiDoom.Tests.D3Backend.FakeGeneratedImage in 'Source\DelphiDoom.Tests.D3Backend.FakeGeneratedImage.pas',
  DelphiDoom.Tests.D3Backend.GlImage in 'Source\DelphiDoom.Tests.D3Backend.GlImage.pas',
  DelphiDoom.Tests.D3Backend.ImageGenerators in 'Source\DelphiDoom.Tests.D3Backend.ImageGenerators.pas',
  DelphiDoom.Tests.D3Backend.ImageFormatSelector in 'Source\DelphiDoom.Tests.D3Backend.ImageFormatSelector.pas',
  DelphiDoom.Tests.D3Backend.GlErrorCheck in 'Source\DelphiDoom.Tests.D3Backend.GlErrorCheck.pas',
  DelphiDoom.Tests.D3Backend.ImageSettings in 'Source\DelphiDoom.Tests.D3Backend.ImageSettings.pas',
  DelphiDoom.Tests.D3Backend.FakeShaderPassImages in 'Source\DelphiDoom.Tests.D3Backend.FakeShaderPassImages.pas',
  DelphiDoom.Tests.D3Backend.FakeProgramNumbers in 'Source\DelphiDoom.Tests.D3Backend.FakeProgramNumbers.pas',
  DelphiDoom.Tests.D3Backend.ShaderPassParity in 'Source\DelphiDoom.Tests.D3Backend.ShaderPassParity.pas',
  DelphiDoom.Tests.D3Backend.ShaderPass in 'Source\DelphiDoom.Tests.D3Backend.ShaderPass.pas',
  DelphiDoom.Tests.D3Backend.SkyTexGen in 'Source\DelphiDoom.Tests.D3Backend.SkyTexGen.pas',
  DelphiDoom.Tests.D3Backend.ShaderPassSettings in 'Source\DelphiDoom.Tests.D3Backend.ShaderPassSettings.pas',
  DelphiDoom.D3Backend.CopyImage.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.CopyImage.Intf.pas',
  DelphiDoom.D3Backend.DynamicImageSettings.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.DynamicImageSettings.Intf.pas',
  DelphiDoom.D3Backend.DynamicImageSettings in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.DynamicImageSettings.pas',
  DelphiDoom.D3Backend.Cinematic.Types in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Cinematic.Types.pas',
  DelphiDoom.D3Backend.Cinematic.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Cinematic.Intf.pas',
  DelphiDoom.D3Backend.Cinematics.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Cinematics.Intf.pas',
  DelphiDoom.D3Backend.DynamicStageImages.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.DynamicStageImages.Intf.pas',
  DelphiDoom.D3Backend.DynamicStageImages in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.DynamicStageImages.pas',
  DelphiDoom.D3Backend.VariableStageImages.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.VariableStageImages.Intf.pas',
  DelphiDoom.D3Backend.VariableStageImages in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.VariableStageImages.pas',
  DelphiDoom.D3Backend.ShaderPassImages in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ShaderPassImages.pas',
  DelphiDoom.Tests.D3Backend.FakeCinematics in 'Source\DelphiDoom.Tests.D3Backend.FakeCinematics.pas',
  DelphiDoom.Tests.D3Backend.SubviewParity in 'Source\DelphiDoom.Tests.D3Backend.SubviewParity.pas',
  DelphiDoom.Tests.D3Backend.FakeCopyImage in 'Source\DelphiDoom.Tests.D3Backend.FakeCopyImage.pas',
  DelphiDoom.Tests.D3Backend.DynamicStageImages in 'Source\DelphiDoom.Tests.D3Backend.DynamicStageImages.pas',
  DelphiDoom.Tests.D3Backend.VariableStageImages in 'Source\DelphiDoom.Tests.D3Backend.VariableStageImages.pas',
  DelphiDoom.Tests.D3Backend.ShaderPassImages in 'Source\DelphiDoom.Tests.D3Backend.ShaderPassImages.pas',
  DelphiDoom.Tests.D3Backend.DynamicImageSettings in 'Source\DelphiDoom.Tests.D3Backend.DynamicImageSettings.pas',
  DelphiDoom.D3Backend.ShadowCacheAllocator.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.ShadowCacheAllocator.Intf.pas',
  DelphiDoom.D3Backend.InteractionSettings.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.InteractionSettings.Intf.pas',
  DelphiDoom.D3Backend.InteractionSettings in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.InteractionSettings.pas',
  DelphiDoom.D3Backend.InteractionImages.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.InteractionImages.Intf.pas',
  DelphiDoom.D3Backend.Interaction.Types in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.Interaction.Types.pas',
  DelphiDoom.D3Backend.SingleInteractions in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.SingleInteractions.pas',
  DelphiDoom.D3Backend.InteractionPass in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.InteractionPass.pas',
  DelphiDoom.Tests.D3Backend.InteractionPass in 'Source\DelphiDoom.Tests.D3Backend.InteractionPass.pas',
  DelphiDoom.Tests.D3Backend.FakeInteractionImages in 'Source\DelphiDoom.Tests.D3Backend.FakeInteractionImages.pas',
  DelphiDoom.Tests.D3Backend.InteractionScenario in 'Source\DelphiDoom.Tests.D3Backend.InteractionScenario.pas',
  DelphiDoom.Tests.D3Backend.InteractionParity in 'Source\DelphiDoom.Tests.D3Backend.InteractionParity.pas',
  DelphiDoom.Tests.D3Backend.FakeImageFileLoader in 'Source\DelphiDoom.Tests.D3Backend.FakeImageFileLoader.pas',
  DelphiDoom.Tests.D3Backend.ImageManager in 'Source\DelphiDoom.Tests.D3Backend.ImageManager.pas',
  DelphiDoom.Tests.D3Backend.FakeProgramImages in 'Source\DelphiDoom.Tests.D3Backend.FakeProgramImages.pas',
  DelphiDoom.Tests.D3Backend.ImageFileLoader in 'Source\DelphiDoom.Tests.D3Backend.ImageFileLoader.pas',
  DelphiDoom.Tests.D3Backend.FakeArbPrograms in 'Source\DelphiDoom.Tests.D3Backend.FakeArbPrograms.pas',
  DelphiDoom.Tests.D3Backend.ArbProgramNumbers in 'Source\DelphiDoom.Tests.D3Backend.ArbProgramNumbers.pas',
  DelphiDoom.Tests.D3Backend.StageCinematics in 'Source\DelphiDoom.Tests.D3Backend.StageCinematics.pas',
  DelphiDoom.Tests.D3Backend.FakeRoqPlayer in 'Source\DelphiDoom.Tests.D3Backend.FakeRoqPlayer.pas',
  DelphiDoom.Tests.D3Backend.RoqCinematic in 'Source\DelphiDoom.Tests.D3Backend.RoqCinematic.pas',
  DelphiDoom.Tests.D3Backend.GlDriverConfig in 'Source\DelphiDoom.Tests.D3Backend.GlDriverConfig.pas',
  DelphiDoom.D3Backend.MegaTexture.Types in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTexture.Types.pas',
  DelphiDoom.D3Backend.MegaTextureFile.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureFile.Intf.pas',
  DelphiDoom.D3Backend.MegaTextureFiles.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureFiles.Intf.pas',
  DelphiDoom.D3Backend.MegaTextureLoader.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureLoader.Intf.pas',
  DelphiDoom.D3Backend.MegaTextureMemoryFile in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureMemoryFile.pas',
  DelphiDoom.D3Backend.MegaTextureSettings.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureSettings.Intf.pas',
  DelphiDoom.D3Backend.MegaTextureSettings in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureSettings.pas',
  DelphiDoom.D3Backend.MegaTextureGl.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureGl.Intf.pas',
  DelphiDoom.D3Backend.MegaTextureGl in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureGl.pas',
  DelphiDoom.D3Backend.MegaTextureImages.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureImages.Intf.pas',
  DelphiDoom.D3Backend.MegaTextureLevel in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureLevel.pas',
  DelphiDoom.D3Backend.MegaTexture.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTexture.Intf.pas',
  DelphiDoom.D3Backend.MegaTexture in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTexture.pas',
  DelphiDoom.D3Backend.MegaTextureLoader in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureLoader.pas',
  DelphiDoom.D3Backend.MegaTextureMaterial.Intf in '..\IdTech4\D3Backend\DelphiDoom.D3Backend.MegaTextureMaterial.Intf.pas',
  DelphiDoom.Tests.D3Backend.FakeMegaTextureGl in 'Source\DelphiDoom.Tests.D3Backend.FakeMegaTextureGl.pas',
  DelphiDoom.Tests.D3Backend.FakeMegaTextureImages in 'Source\DelphiDoom.Tests.D3Backend.FakeMegaTextureImages.pas',
  DelphiDoom.Tests.D3Backend.FakeMegaTextureFiles in 'Source\DelphiDoom.Tests.D3Backend.FakeMegaTextureFiles.pas',
  DelphiDoom.Tests.D3Backend.MegaTextureScenario in 'Source\DelphiDoom.Tests.D3Backend.MegaTextureScenario.pas',
  DelphiDoom.Tests.D3Backend.MegaTextureParity in 'Source\DelphiDoom.Tests.D3Backend.MegaTextureParity.pas',
  DelphiDoom.Tests.D3Backend.MegaTexture in 'Source\DelphiDoom.Tests.D3Backend.MegaTexture.pas',
  DelphiDoom.Tests.D3Backend.MegaTextureGl in 'Source\DelphiDoom.Tests.D3Backend.MegaTextureGl.pas',
  DelphiDoom.Tests.D3Backend.MegaTextureShaderPass in 'Source\DelphiDoom.Tests.D3Backend.MegaTextureShaderPass.pas';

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
