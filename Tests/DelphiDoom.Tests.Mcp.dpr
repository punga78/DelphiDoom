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
  DelphiDoom.Mcp.LevelMap.Types in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelMap.Types.pas',
  DelphiDoom.Mcp.GameProfile.Types in '..\Strumenti\Mcp\DelphiDoom.Mcp.GameProfile.Types.pas',
  DelphiDoom.Mcp.GameProfiles in '..\Strumenti\Mcp\DelphiDoom.Mcp.GameProfiles.pas',
  DelphiDoom.Mcp.LevelLumps in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelLumps.pas',
  DelphiDoom.Mcp.SectorLocator in '..\Strumenti\Mcp\DelphiDoom.Mcp.SectorLocator.pas',
  DelphiDoom.Mcp.LevelReachability in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelReachability.pas',
  DelphiDoom.Mcp.LevelAnalyzer in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelAnalyzer.pas',
  DelphiDoom.Mcp.LevelChecker in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelChecker.pas',
  DelphiDoom.Mcp.LevelReportJson in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelReportJson.pas',
  DelphiDoom.Mcp.LevelDescription.Types in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelDescription.Types.pas',
  DelphiDoom.Mcp.LevelDescriptionReader in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelDescriptionReader.pas',
  DelphiDoom.Mcp.LevelCompiler in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelCompiler.pas',
  DelphiDoom.Mcp.LevelEditor in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelEditor.pas',
  DelphiDoom.Mcp.NodeBuilder.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.NodeBuilder.Intf.pas',
  DelphiDoom.Mcp.GlbspNodeBuilder in '..\Strumenti\Mcp\DelphiDoom.Mcp.GlbspNodeBuilder.pas',
  DelphiDoom.Mcp.Tools.WadToolBase in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadToolBase.pas',
  DelphiDoom.Mcp.Tools.WadInfo in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadInfo.pas',
  DelphiDoom.Mcp.Tools.WadListLumps in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadListLumps.pas',
  DelphiDoom.Mcp.Tools.WadReadLump in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadReadLump.pas',
  DelphiDoom.Mcp.Tools.WadCreate in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadCreate.pas',
  DelphiDoom.Mcp.Tools.WadPutLump in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadPutLump.pas',
  DelphiDoom.Mcp.Tools.WadRemoveLump in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadRemoveLump.pas',
  DelphiDoom.Mcp.Tools.WadRenameLump in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadRenameLump.pas',
  DelphiDoom.Mcp.Tools.WadMoveLump in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.WadMoveLump.pas',
  DelphiDoom.Mcp.Tools.LevelCheck in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.LevelCheck.pas',
  DelphiDoom.Mcp.Tools.LevelToolBase in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.LevelToolBase.pas',
  DelphiDoom.Mcp.Tools.LevelCreate in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.LevelCreate.pas',
  DelphiDoom.Mcp.Tools.LevelEdit in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.LevelEdit.pas',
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
  DelphiDoom.Tests.Mcp.Launcher in 'Source\DelphiDoom.Tests.Mcp.Launcher.pas',
  DelphiDoom.Tests.Mcp.Levels in 'Source\DelphiDoom.Tests.Mcp.Levels.pas',
  DelphiDoom.Tests.Mcp.FakeNodeBuilder in 'Source\DelphiDoom.Tests.Mcp.FakeNodeBuilder.pas',
  DelphiDoom.Tests.Mcp.LevelLumps in 'Source\DelphiDoom.Tests.Mcp.LevelLumps.pas',
  DelphiDoom.Tests.Mcp.LevelDescriptionReader in 'Source\DelphiDoom.Tests.Mcp.LevelDescriptionReader.pas',
  DelphiDoom.Tests.Mcp.LevelCompiler in 'Source\DelphiDoom.Tests.Mcp.LevelCompiler.pas',
  DelphiDoom.Tests.Mcp.LevelAnalyzer in 'Source\DelphiDoom.Tests.Mcp.LevelAnalyzer.pas',
  DelphiDoom.Tests.Mcp.LevelReachability in 'Source\DelphiDoom.Tests.Mcp.LevelReachability.pas',
  DelphiDoom.Tests.Mcp.LevelEditor in 'Source\DelphiDoom.Tests.Mcp.LevelEditor.pas',
  DelphiDoom.Tests.Mcp.GlbspNodeBuilder in 'Source\DelphiDoom.Tests.Mcp.GlbspNodeBuilder.pas',
  DelphiDoom.Tests.Mcp.LevelTools in 'Source\DelphiDoom.Tests.Mcp.LevelTools.pas',
  DelphiDoom.Tests.Mcp.LumpTools in 'Source\DelphiDoom.Tests.Mcp.LumpTools.pas';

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
