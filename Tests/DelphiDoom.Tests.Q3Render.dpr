{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Quake III renderer library without OpenGL     }
{  (phase R0: images, shaders, models, world, host adapter; DUnitX)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Q3Render;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Q3Render.Types in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Types.pas',
  DelphiDoom.Q3Render.Scene.Types in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Scene.Types.pas',
  DelphiDoom.Q3Render.Intf in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Intf.pas',
  DelphiDoom.Q3Render.View.Setup in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.View.Setup.pas',
  DelphiDoom.Q3Render.View.Culler in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.View.Culler.pas',
  DelphiDoom.Q3Render.View.Portal in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.View.Portal.pas',
  DelphiDoom.Q3Render.Draw.Sorter in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Draw.Sorter.pas',
  DelphiDoom.Q3Render.Draw.List in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Draw.List.pas',
  DelphiDoom.Q3Render.Shader.Table in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Shader.Table.pas',
  DelphiDoom.Q3Render.World.Surfaces in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.World.Surfaces.pas',
  DelphiDoom.Q3Render.Scene.Buffers in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Scene.Buffers.pas',
  DelphiDoom.Q3Render.Scene.FrontEnd in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Scene.FrontEnd.pas',
  DelphiDoom.Q3Render.Scene.EntityLighting in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Scene.EntityLighting.pas',
  DelphiDoom.Q3Render.Frame.Commands in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Frame.Commands.pas',
  DelphiDoom.Q3Render.Backend.Gl in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.pas',
  DelphiDoom.Q3Render.Backend.State in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.State.pas',
  DelphiDoom.Q3Render.Backend.Gl.Api in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.Api.pas',
  DelphiDoom.Q3Render.Backend.Gl.DispatchSink in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.DispatchSink.pas',
  DelphiDoom.Q3Render.Backend.Gl.DefaultState in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.DefaultState.pas',
  dglOpenGL in '..\Framework\Sistema\OpenGlBinding\dglOpenGL.pas',
  DelphiDoom.Q3Render.Backend.Gl.OpenGlApi in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.OpenGlApi.pas',
  DelphiDoom.Q3Render.Backend.Surfaces in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Surfaces.pas',
  DelphiDoom.Q3Render.Backend.Passes in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Passes.pas',
  DelphiDoom.Q3Render.Backend.Sky in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Sky.pas',
  DelphiDoom.Q3Render.Backend.Shadows in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Shadows.pas',
  DelphiDoom.Q3Render.Backend.Flares in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Flares.pas',
  DelphiDoom.Q3Render.Backend.Executor in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Executor.pas',
  DelphiDoom.Q3Render.Scene.Reader in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Scene.Reader.pas',
  DelphiDoom.Q3Render.Frame.GlCallCounter in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Frame.GlCallCounter.pas',
  DelphiDoom.Q3Render.Frame.Renderer in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Frame.Renderer.pas',
  DelphiDoom.Q3Render.Files.GameFs in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Files.GameFs.pas',
  DelphiDoom.Q3Render.Image.TgaReader in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Image.TgaReader.pas',
  DelphiDoom.Q3Render.Image.JpegReader in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Image.JpegReader.pas',
  DelphiDoom.Q3Render.Image.Loader in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Image.Loader.pas',
  DelphiDoom.Q3Render.Image.Catalog in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Image.Catalog.pas',
  DelphiDoom.Q3Render.Shader.Registry in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Shader.Registry.pas',
  DelphiDoom.Q3Render.Model.Registry in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Model.Registry.pas',
  DelphiDoom.Q3Render.World.Data in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.World.Data.pas',
  DelphiDoom.Q3Render.World.Loader in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.World.Loader.pas',
  DelphiDoom.Q3Render.System in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.System.pas',
  DelphiDoom.Q3Render.Files.TextSource in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Files.TextSource.pas',
  DelphiDoom.Q3Render.Host.Adapter in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Host.Adapter.pas',
  DelphiDoom.Q3Render.Factory in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Factory.pas',
  DelphiDoom.Q3Render.Context.Intf in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Context.Intf.pas',
  DelphiDoom.Q3Render.Context.Platform.Intf in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Context.Platform.Intf.pas',
  DelphiDoom.Q3Render.Context.Wgl in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Context.Wgl.pas',
  DelphiDoom.Q3Render.Context.WglPlatform in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Context.WglPlatform.pas',
  DelphiDoom.Q3Render.Context.Factory in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Context.Factory.pas',
  DelphiDoom.Q3Render.Context.PresentingFrames in'..\IdTech4\Q3Render\DelphiDoom.Q3Render.Context.PresentingFrames.pas',
  DelphiDoom.Q3Render.Backend.Gl.CountingSink in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.CountingSink.pas',
  DelphiDoom.Q3Render.Texture.Types in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Texture.Types.pas',
  DelphiDoom.Q3Render.Texture.Intf in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Texture.Intf.pas',
  DelphiDoom.Q3Render.Texture.Processor in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Texture.Processor.pas',
  DelphiDoom.Q3Render.Texture.Builtins in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Texture.Builtins.pas',
  DelphiDoom.Q3Render.Texture.Store in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Texture.Store.pas',
  DelphiDoom.Q3Render.Texture.ColorMappings in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Texture.ColorMappings.pas',
  DelphiDoom.Q3Render.Host.Tables in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Host.Tables.pas',
  DelphiDoom.Q3Render.Mark.Types in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Mark.Types.pas',
  DelphiDoom.Q3Render.Mark.Fragments in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Mark.Fragments.pas',
  DelphiDoom.Q3Render.Shader.Catalog in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Shader.Catalog.pas',
  DelphiDoom.Q3Render.Font.Assets in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Font.Assets.pas',
  DelphiDoom.Q3Render.Font.Registrar in '..\IdTech4\Q3Render\DelphiDoom.Q3Render.Font.Registrar.pas',
  DelphiDoom.Tests.Q3Render.Textures in 'Source\DelphiDoom.Tests.Q3Render.Textures.pas',
  DelphiDoom.Tests.Q3Render.Support in 'Source\DelphiDoom.Tests.Q3Render.Support.pas',
  DelphiDoom.Tests.Q3Render.GlApiFake in 'Source\DelphiDoom.Tests.Q3Render.GlApiFake.pas',
  DelphiDoom.Tests.Q3Render.GlContextFake in 'Source\DelphiDoom.Tests.Q3Render.GlContextFake.pas',
  DelphiDoom.Tests.Q3Render.WglPlatformFake in 'Source\DelphiDoom.Tests.Q3Render.WglPlatformFake.pas',
  DelphiDoom.Tests.Q3Render.WglContext in 'Source\DelphiDoom.Tests.Q3Render.WglContext.pas',
  DelphiDoom.Tests.Q3Render.FramesFake in 'Source\DelphiDoom.Tests.Q3Render.FramesFake.pas',
  DelphiDoom.Tests.Q3Render.PresentingFrames in 'Source\DelphiDoom.Tests.Q3Render.PresentingFrames.pas',
  DelphiDoom.Tests.Q3Render.CountingSink in 'Source\DelphiDoom.Tests.Q3Render.CountingSink.pas',
  DelphiDoom.Tests.Q3Render.GlDispatch in 'Source\DelphiDoom.Tests.Q3Render.GlDispatch.pas',
  DelphiDoom.Tests.Q3Render.Image in 'Source\DelphiDoom.Tests.Q3Render.Image.pas',
  DelphiDoom.Tests.Q3Render.Shader in 'Source\DelphiDoom.Tests.Q3Render.Shader.pas',
  DelphiDoom.Tests.Q3Render.Model in 'Source\DelphiDoom.Tests.Q3Render.Model.pas',
  DelphiDoom.Tests.Q3Render.Md4 in 'Source\DelphiDoom.Tests.Q3Render.Md4.pas',
  DelphiDoom.Tests.Q3Render.MdrSamples in 'Source\DelphiDoom.Tests.Q3Render.MdrSamples.pas',
  DelphiDoom.Tests.Q3Render.Mdr in 'Source\DelphiDoom.Tests.Q3Render.Mdr.pas',
  DelphiDoom.Tests.Q3Render.World in 'Source\DelphiDoom.Tests.Q3Render.World.pas',
  DelphiDoom.Tests.Q3Render.Adapter in 'Source\DelphiDoom.Tests.Q3Render.Adapter.pas',
  DelphiDoom.Tests.Q3Render.Front in 'Source\DelphiDoom.Tests.Q3Render.Front.pas',
  DelphiDoom.Tests.Q3Render.FrontPieces in 'Source\DelphiDoom.Tests.Q3Render.FrontPieces.pas',
  DelphiDoom.Tests.Q3Render.Backend in 'Source\DelphiDoom.Tests.Q3Render.Backend.pas',
  DelphiDoom.Tests.Q3Render.GlStateBits in 'Source\DelphiDoom.Tests.Q3Render.GlStateBits.pas',
  DelphiDoom.Tests.Q3Render.TextureStoreEdges in 'Source\DelphiDoom.Tests.Q3Render.TextureStoreEdges.pas',
  DelphiDoom.Tests.Q3Render.AdapterEdges in 'Source\DelphiDoom.Tests.Q3Render.AdapterEdges.pas',
  DelphiDoom.Tests.Q3Render.Entities in 'Source\DelphiDoom.Tests.Q3Render.Entities.pas',
  DelphiDoom.Tests.Q3Render.StretchRaw in 'Source\DelphiDoom.Tests.Q3Render.StretchRaw.pas',
  DelphiDoom.Tests.Q3Render.Surfaces in 'Source\DelphiDoom.Tests.Q3Render.Surfaces.pas',
  DelphiDoom.Tests.Q3Render.GlCallCounter in 'Source\DelphiDoom.Tests.Q3Render.GlCallCounter.pas',
  DelphiDoom.Tests.Q3Render.Reach in 'Source\DelphiDoom.Tests.Q3Render.Reach.pas',
  DelphiDoom.Tests.Q3Render.Skins in 'Source\DelphiDoom.Tests.Q3Render.Skins.pas',
  DelphiDoom.Tests.Q3Render.EntityLighting in 'Source\DelphiDoom.Tests.Q3Render.EntityLighting.pas',
  DelphiDoom.Tests.Wad.MemoryDisk in 'Source\DelphiDoom.Tests.Wad.MemoryDisk.pas',
  DelphiDoom.Tests.Q3Render.ColorMappings in 'Source\DelphiDoom.Tests.Q3Render.ColorMappings.pas',
  DelphiDoom.Tests.Q3Render.Restart in 'Source\DelphiDoom.Tests.Q3Render.Restart.pas',
  DelphiDoom.Tests.Q3Render.Marks in 'Source\DelphiDoom.Tests.Q3Render.Marks.pas',
  DelphiDoom.Tests.Q3Render.AdapterMarks in 'Source\DelphiDoom.Tests.Q3Render.AdapterMarks.pas',
  DelphiDoom.Tests.Q3Render.PortalParity in 'Source\DelphiDoom.Tests.Q3Render.PortalParity.pas',
  DelphiDoom.Tests.Q3Render.Portal in 'Source\DelphiDoom.Tests.Q3Render.Portal.pas',
  DelphiDoom.Tests.Q3Render.ShadowCases in 'Source\DelphiDoom.Tests.Q3Render.ShadowCases.pas',
  DelphiDoom.Tests.Q3Render.Shadows in 'Source\DelphiDoom.Tests.Q3Render.Shadows.pas',
  DelphiDoom.Tests.Q3Render.ShadowParity in 'Source\DelphiDoom.Tests.Q3Render.ShadowParity.pas',
  DelphiDoom.Tests.Q3Render.BackendShadows in 'Source\DelphiDoom.Tests.Q3Render.BackendShadows.pas',
  DelphiDoom.Tests.Q3Render.ShaderSort in 'Source\DelphiDoom.Tests.Q3Render.ShaderSort.pas',
  DelphiDoom.Tests.Q3Render.RemapShader in 'Source\DelphiDoom.Tests.Q3Render.RemapShader.pas',
  DelphiDoom.Tests.Q3Render.LightForPoint in 'Source\DelphiDoom.Tests.Q3Render.LightForPoint.pas',
  DelphiDoom.Tests.Q3Render.FontRegistrar in 'Source\DelphiDoom.Tests.Q3Render.FontRegistrar.pas',
  DelphiDoom.Tests.Q3Render.Flares in 'Source\DelphiDoom.Tests.Q3Render.Flares.pas';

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
