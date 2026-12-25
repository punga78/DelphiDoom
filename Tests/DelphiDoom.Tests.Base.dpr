{******************************************************************************}
{                                                                              }
{  DelphiDoom: characterization tests of the possible defects of IdTech1\Base   }
{  (issue #283, DUnitX)                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Base;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Tests.Base.ChangeSpriteFlip in 'Source\DelphiDoom.Tests.Base.ChangeSpriteFlip.pas',
  DelphiDoom.Tests.Base.ZColumnCache in 'Source\DelphiDoom.Tests.Base.ZColumnCache.pas',
  DelphiDoom.Tests.Base.WadRuntimeList in 'Source\DelphiDoom.Tests.Base.WadRuntimeList.pas',
  i_system in 'Shim\Wad\i_system.pas',
  z_zone in 'Shim\Wad\z_zone.pas',
  w_pak in 'Shim\Wad\w_pak.pas',
  d_delphi in '..\IdTech1\Common\d_delphi.pas',
  w_wad in '..\IdTech1\Base\w_wad.pas',
  DelphiDoom.Engine.Wad.Intf in '..\IdTech1\Base\DelphiDoom.Engine.Wad.Intf.pas',
  DelphiDoom.Engine.Wad.Converter.Intf in '..\IdTech1\Base\DelphiDoom.Engine.Wad.Converter.Intf.pas',
  DelphiDoom.Engine.Wad.Aliases.Intf in '..\IdTech1\Base\DelphiDoom.Engine.Wad.Aliases.Intf.pas',
  DelphiDoom.Engine.Renderer.WadFiles.Intf in '..\IdTech1\Base\DelphiDoom.Engine.Renderer.WadFiles.Intf.pas',
  DelphiDoom.Engine.Wad.Services in '..\IdTech1\Base\DelphiDoom.Engine.Wad.Services.pas',
  DelphiDoom.Wad.DStreamAdapter in '..\IdTech1\Base\DelphiDoom.Wad.DStreamAdapter.pas',
  DelphiDoom.Wad.ReloadableSource in '..\IdTech1\Base\DelphiDoom.Wad.ReloadableSource.pas';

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
