{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the MCP server (DUnitX)                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Mcp;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Wad.Types in '..\Framework\Formati\Wad\DelphiDoom.Wad.Types.pas',
  DelphiDoom.Wad.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.Intf.pas',
  DelphiDoom.Wad.Level.Types in '..\Framework\Formati\Wad\DelphiDoom.Wad.Level.Types.pas',
  DelphiDoom.Wad.Factory in '..\Framework\Formati\Wad\DelphiDoom.Wad.Factory.pas',
  DelphiDoom.Mcp.Types in '..\Strumenti\Mcp\DelphiDoom.Mcp.Types.pas',
  DelphiDoom.Mcp.Transport.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.Transport.Intf.pas',
  DelphiDoom.Mcp.StreamTransport in '..\Strumenti\Mcp\DelphiDoom.Mcp.StreamTransport.pas',
  DelphiDoom.Mcp.Tool.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tool.Intf.pas',
  DelphiDoom.Mcp.ToolRegistry.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.ToolRegistry.Intf.pas',
  DelphiDoom.Mcp.ToolRegistry in '..\Strumenti\Mcp\DelphiDoom.Mcp.ToolRegistry.pas',
  DelphiDoom.Mcp.Server.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.Server.Intf.pas',
  DelphiDoom.Mcp.Server in '..\Strumenti\Mcp\DelphiDoom.Mcp.Server.pas',
  DelphiDoom.Mcp.Workspace.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.Workspace.Intf.pas',
  DelphiDoom.Mcp.Workspace in '..\Strumenti\Mcp\DelphiDoom.Mcp.Workspace.pas',
  DelphiDoom.Mcp.WadLibrary.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.WadLibrary.Intf.pas',
  DelphiDoom.Mcp.WadLibrary in '..\Strumenti\Mcp\DelphiDoom.Mcp.WadLibrary.pas',
  DelphiDoom.Mcp.Arguments in '..\Strumenti\Mcp\DelphiDoom.Mcp.Arguments.pas',
  DelphiDoom.Mcp.LumpData in '..\Strumenti\Mcp\DelphiDoom.Mcp.LumpData.pas',
  DelphiDoom.Mcp.LevelCheck.Types in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelCheck.Types.pas',
  DelphiDoom.Mcp.LevelChecker in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelChecker.pas',
  DelphiDoom.Mcp.Tools.WadToolBase in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadToolBase.pas',
  DelphiDoom.Mcp.Tools.WadInfo in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadInfo.pas',
  DelphiDoom.Mcp.Tools.WadListLumps in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadListLumps.pas',
  DelphiDoom.Mcp.Tools.WadReadLump in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadReadLump.pas',
  DelphiDoom.Mcp.Tools.WadCreate in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadCreate.pas',
  DelphiDoom.Mcp.Tools.WadPutLump in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadPutLump.pas',
  DelphiDoom.Mcp.Tools.LevelCheck in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.LevelCheck.pas',
  DelphiDoom.Mcp.Factory in '..\Strumenti\Mcp\DelphiDoom.Mcp.Factory.pas',
  DelphiDoom.Mcp.CommandLine in '..\Strumenti\Mcp\DelphiDoom.Mcp.CommandLine.pas',
  DelphiDoom.Mcp.Launcher in '..\Strumenti\Mcp\DelphiDoom.Mcp.Launcher.pas',
  DelphiDoom.Tests.Mcp.FakeTransport in 'Source\DelphiDoom.Tests.Mcp.FakeTransport.pas',
  DelphiDoom.Tests.Mcp.FakeTool in 'Source\DelphiDoom.Tests.Mcp.FakeTool.pas',
  DelphiDoom.Tests.Mcp.MapBuilder in 'Source\DelphiDoom.Tests.Mcp.MapBuilder.pas',
  DelphiDoom.Tests.Mcp.TrickleStream in 'Source\DelphiDoom.Tests.Mcp.TrickleStream.pas',
  DelphiDoom.Tests.Mcp.Server in 'Source\DelphiDoom.Tests.Mcp.Server.pas',
  DelphiDoom.Tests.Mcp.StreamTransport in 'Source\DelphiDoom.Tests.Mcp.StreamTransport.pas',
  DelphiDoom.Tests.Mcp.Workspace in 'Source\DelphiDoom.Tests.Mcp.Workspace.pas',
  DelphiDoom.Tests.Mcp.LumpData in 'Source\DelphiDoom.Tests.Mcp.LumpData.pas',
  DelphiDoom.Tests.Mcp.Arguments in 'Source\DelphiDoom.Tests.Mcp.Arguments.pas',
  DelphiDoom.Tests.Mcp.LevelChecker in 'Source\DelphiDoom.Tests.Mcp.LevelChecker.pas',
  DelphiDoom.Tests.Mcp.WadTools in 'Source\DelphiDoom.Tests.Mcp.WadTools.pas',
  DelphiDoom.Tests.Mcp.CommandLine in 'Source\DelphiDoom.Tests.Mcp.CommandLine.pas',
  DelphiDoom.Tests.Mcp.Launcher in 'Source\DelphiDoom.Tests.Mcp.Launcher.pas';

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
