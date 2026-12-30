{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the menus of the renderers (DUnitX)               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.RendererMenu;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  d_main in 'Shim\RendererMenu\d_main.pas',
  gl_defs in 'Shim\RendererMenu\gl_defs.pas',
  gl_lightmaps in 'Shim\RendererMenu\gl_lightmaps.pas',
  gl_main in 'Shim\RendererMenu\gl_main.pas',
  gl_models in 'Shim\RendererMenu\gl_models.pas',
  gl_shadows in 'Shim\RendererMenu\gl_shadows.pas',
  gl_tex in 'Shim\RendererMenu\gl_tex.pas',
  gl_voxels in 'Shim\RendererMenu\gl_voxels.pas',
  i_video in 'Shim\RendererMenu\i_video.pas',
  p_setup in 'Shim\RendererMenu\p_setup.pas',
  r_batchcolumn in 'Shim\RendererMenu\r_batchcolumn.pas',
  r_fake3d in 'Shim\RendererMenu\r_fake3d.pas',
  r_hires in 'Shim\RendererMenu\r_hires.pas',
  r_main in 'Shim\RendererMenu\r_main.pas',
  r_scale in 'Shim\RendererMenu\r_scale.pas',
  r_segs in 'Shim\RendererMenu\r_segs.pas',
  r_slopes in 'Shim\RendererMenu\r_slopes.pas',
  r_softlights in 'Shim\RendererMenu\r_softlights.pas',
  r_voxels in 'Shim\RendererMenu\r_voxels.pas',
  DelphiDoom.Tests.Shared.Files in 'Source\DelphiDoom.Tests.Shared.Files.pas',
  DelphiDoom.Engine.Menu.Types in '..\IdTech1\Base\DelphiDoom.Engine.Menu.Types.pas',
  DelphiDoom.Engine.Renderer.MenuPages.Types in '..\IdTech1\Base\DelphiDoom.Engine.Renderer.MenuPages.Types.pas',
  DelphiDoom.Engine.Renderer.MenuPages.Intf in '..\IdTech1\Base\DelphiDoom.Engine.Renderer.MenuPages.Intf.pas',
  DelphiDoom.Engine.Renderer.MenuProfiles in '..\IdTech1\Base\DelphiDoom.Engine.Renderer.MenuProfiles.pas',
  DelphiDoom.Engine.Renderer.MenuTables.Types in '..\IdTech1\Base\DelphiDoom.Engine.Renderer.MenuTables.Types.pas',
  DelphiDoom.Engine.Renderer.MenuTables.Intf in '..\IdTech1\Base\DelphiDoom.Engine.Renderer.MenuTables.Intf.pas',
  DelphiDoom.Engine.Renderer.MenuTables in '..\IdTech1\Base\DelphiDoom.Engine.Renderer.MenuTables.pas',
  DelphiDoom.Engine.Renderer.MenuPages in '..\IdTech1\Base\DelphiDoom.Engine.Renderer.MenuPages.pas',
  DelphiDoom.Engine.GlRendererMenuPages in '..\IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlRendererMenuPages.pas',
  DelphiDoom.Tests.RendererMenu.FakeMenu in 'Source\DelphiDoom.Tests.RendererMenu.FakeMenu.pas',
  DelphiDoom.Tests.RendererMenu.FakePages in 'Source\DelphiDoom.Tests.RendererMenu.FakePages.pas',
  DelphiDoom.Tests.RendererMenu.Golden in 'Source\DelphiDoom.Tests.RendererMenu.Golden.pas',
  DelphiDoom.Tests.RendererMenu.Tables in 'Source\DelphiDoom.Tests.RendererMenu.Tables.pas',
  DelphiDoom.Tests.RendererMenu.Pages in 'Source\DelphiDoom.Tests.RendererMenu.Pages.pas',
  DelphiDoom.Tests.RendererMenu.GlPages in 'Source\DelphiDoom.Tests.RendererMenu.GlPages.pas';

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
