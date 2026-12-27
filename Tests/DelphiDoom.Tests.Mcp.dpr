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
  DelphiDoom.Audio.WavBuilder in '..\IdTech1\Base\DelphiDoom.Audio.WavBuilder.pas',
  DelphiDoom.Mcp.Resource.Types in '..\Strumenti\Mcp\DelphiDoom.Mcp.Resource.Types.pas',
  DelphiDoom.Mcp.PaletteColors in '..\Strumenti\Mcp\DelphiDoom.Mcp.PaletteColors.pas',
  DelphiDoom.Mcp.ImageConverter.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.ImageConverter.Intf.pas',
  DelphiDoom.Mcp.ImageConverter in '..\Strumenti\Mcp\DelphiDoom.Mcp.ImageConverter.pas',
  DelphiDoom.Mcp.DmxSound in '..\Strumenti\Mcp\DelphiDoom.Mcp.DmxSound.pas',
  DelphiDoom.Mcp.SoundConverter.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.SoundConverter.Intf.pas',
  DelphiDoom.Mcp.SoundConverter in '..\Strumenti\Mcp\DelphiDoom.Mcp.SoundConverter.pas',
  DelphiDoom.Mcp.MusicConverter.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.MusicConverter.Intf.pas',
  DelphiDoom.Mcp.MusicConverter in '..\Strumenti\Mcp\DelphiDoom.Mcp.MusicConverter.pas',
  DelphiDoom.Mcp.ScriptIncludes.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.ScriptIncludes.Intf.pas',
  DelphiDoom.Mcp.ScriptCompiler.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.ScriptCompiler.Intf.pas',
  DelphiDoom.Mcp.AcsScriptCompiler in '..\Strumenti\Mcp\DelphiDoom.Mcp.AcsScriptCompiler.pas',
  DelphiDoom.Mcp.PascalScriptMessages in '..\Strumenti\Mcp\DelphiDoom.Mcp.PascalScriptMessages.pas',
  DelphiDoom.Mcp.DdcScriptCompiler in '..\Strumenti\Mcp\DelphiDoom.Mcp.DdcScriptCompiler.pas',
  DelphiDoom.Mcp.WorkspaceIncludes in '..\Strumenti\Mcp\DelphiDoom.Mcp.WorkspaceIncludes.pas',
  DelphiDoom.Mcp.LumpNames in '..\Strumenti\Mcp\DelphiDoom.Mcp.LumpNames.pas',
  DelphiDoom.Mcp.LumpPlacer in '..\Strumenti\Mcp\DelphiDoom.Mcp.LumpPlacer.pas',
  DelphiDoom.Mcp.LevelLumpNames in '..\Strumenti\Mcp\DelphiDoom.Mcp.LevelLumpNames.pas',
  DelphiDoom.Mcp.Tools.ResourceToolBase in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.ResourceToolBase.pas',
  DelphiDoom.Mcp.Tools.ImageImport in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.ImageImport.pas',
  DelphiDoom.Mcp.Tools.ImageExport in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.ImageExport.pas',
  DelphiDoom.Mcp.Tools.PaletteCreate in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.PaletteCreate.pas',
  DelphiDoom.Mcp.Tools.SoundImport in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.SoundImport.pas',
  DelphiDoom.Mcp.Tools.SoundExport in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.SoundExport.pas',
  DelphiDoom.Mcp.Tools.MusicImport in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.MusicImport.pas',
  DelphiDoom.Mcp.Tools.ScriptCompile in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.ScriptCompile.pas',
  DelphiDoom.Mcp.ContentTool.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.ContentTool.Intf.pas',
  DelphiDoom.Mcp.ProcessRunner.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.ProcessRunner.Intf.pas',
  DelphiDoom.Mcp.ProcessLaunch in '..\Strumenti\Mcp\DelphiDoom.Mcp.ProcessLaunch.pas',
  DelphiDoom.Mcp.WindowsProcessRunner in '..\Strumenti\Mcp\DelphiDoom.Mcp.WindowsProcessRunner.pas',
  DelphiDoom.Mcp.FrameConverter.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.FrameConverter.Intf.pas',
  DelphiDoom.Mcp.FrameConverter in '..\Strumenti\Mcp\DelphiDoom.Mcp.FrameConverter.pas',
  DelphiDoom.Mcp.GameRun.Types in '..\Strumenti\Mcp\DelphiDoom.Mcp.GameRun.Types.pas',
  DelphiDoom.Mcp.GameLogReader in '..\Strumenti\Mcp\DelphiDoom.Mcp.GameLogReader.pas',
  DelphiDoom.Mcp.StateHashReader in '..\Strumenti\Mcp\DelphiDoom.Mcp.StateHashReader.pas',
  DelphiDoom.Mcp.GameRunArguments in '..\Strumenti\Mcp\DelphiDoom.Mcp.GameRunArguments.pas',
  DelphiDoom.Mcp.PilotScript in '..\Strumenti\Mcp\DelphiDoom.Mcp.PilotScript.pas',
  DelphiDoom.Mcp.PilotReportReader in '..\Strumenti\Mcp\DelphiDoom.Mcp.PilotReportReader.pas',
  DelphiDoom.Mcp.Tools.GameToolBase in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.GameToolBase.pas',
  DelphiDoom.Mcp.Tools.GameRun in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.GameRun.pas',
  DelphiDoom.Mcp.Tools.DemoRecord in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.DemoRecord.pas',
  DelphiDoom.Mcp.Tools.DemoPlay in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.DemoPlay.pas',
  DelphiDoom.Mcp.Docs.Types in '..\Strumenti\Mcp\DelphiDoom.Mcp.Docs.Types.pas',
  DelphiDoom.Mcp.Docs.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.Docs.Intf.pas',
  DelphiDoom.Mcp.DocsCatalog in '..\Strumenti\Mcp\DelphiDoom.Mcp.DocsCatalog.pas',
  DelphiDoom.Mcp.DocsSearcher in '..\Strumenti\Mcp\DelphiDoom.Mcp.DocsSearcher.pas',
  DelphiDoom.Mcp.Tools.DocsSearch in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.DocsSearch.pas',
  DelphiDoom.Mcp.LogMessages in '..\Strumenti\Mcp\DelphiDoom.Mcp.LogMessages.pas',
  DelphiDoom.Mcp.DefinitionChecker.Intf in '..\Strumenti\Mcp\DelphiDoom.Mcp.DefinitionChecker.Intf.pas',
  DelphiDoom.Mcp.DehackedChecker in '..\Strumenti\Mcp\DelphiDoom.Mcp.DehackedChecker.pas',
  DelphiDoom.Mcp.MapInfoGameServices in '..\Strumenti\Mcp\DelphiDoom.Mcp.MapInfoGameServices.pas',
  DelphiDoom.Mcp.MapInfoChecker in '..\Strumenti\Mcp\DelphiDoom.Mcp.MapInfoChecker.pas',
  DelphiDoom.Mcp.ActorDefChecker in '..\Strumenti\Mcp\DelphiDoom.Mcp.ActorDefChecker.pas',
  DelphiDoom.Mcp.Tools.DefsEdit in '..\Strumenti\Mcp\DelphiDoom.Mcp.Tools.DefsEdit.pas',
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
  DelphiDoom.Tests.Mcp.LumpTools in 'Source\DelphiDoom.Tests.Mcp.LumpTools.pas',
  DelphiDoom.Tests.Mcp.ResourceData in 'Source\DelphiDoom.Tests.Mcp.ResourceData.pas',
  DelphiDoom.Tests.Mcp.FakeDdcScriptCompiler in 'Source\DelphiDoom.Tests.Mcp.FakeDdcScriptCompiler.pas',
  DelphiDoom.Tests.Mcp.FakeScriptIncludes in 'Source\DelphiDoom.Tests.Mcp.FakeScriptIncludes.pas',
  DelphiDoom.Tests.Mcp.PaletteColors in 'Source\DelphiDoom.Tests.Mcp.PaletteColors.pas',
  DelphiDoom.Tests.Mcp.ImageConverter in 'Source\DelphiDoom.Tests.Mcp.ImageConverter.pas',
  DelphiDoom.Tests.Mcp.DmxSound in 'Source\DelphiDoom.Tests.Mcp.DmxSound.pas',
  DelphiDoom.Tests.Mcp.SoundConverter in 'Source\DelphiDoom.Tests.Mcp.SoundConverter.pas',
  DelphiDoom.Tests.Mcp.MusicConverter in 'Source\DelphiDoom.Tests.Mcp.MusicConverter.pas',
  DelphiDoom.Tests.Mcp.AcsScriptCompiler in 'Source\DelphiDoom.Tests.Mcp.AcsScriptCompiler.pas',
  DelphiDoom.Tests.Mcp.PascalScriptMessages in 'Source\DelphiDoom.Tests.Mcp.PascalScriptMessages.pas',
  DelphiDoom.Tests.Mcp.DdcScriptCompiler in 'Source\DelphiDoom.Tests.Mcp.DdcScriptCompiler.pas',
  DelphiDoom.Tests.Mcp.LumpNames in 'Source\DelphiDoom.Tests.Mcp.LumpNames.pas',
  DelphiDoom.Tests.Mcp.LumpPlacer in 'Source\DelphiDoom.Tests.Mcp.LumpPlacer.pas',
  DelphiDoom.Tests.Mcp.WorkspaceIncludes in 'Source\DelphiDoom.Tests.Mcp.WorkspaceIncludes.pas',
  DelphiDoom.Tests.Mcp.ResourceTools in 'Source\DelphiDoom.Tests.Mcp.ResourceTools.pas',
  DelphiDoom.Tests.Mcp.FakeContentTool in 'Source\DelphiDoom.Tests.Mcp.FakeContentTool.pas',
  DelphiDoom.Tests.Mcp.FakeProcessRunner in 'Source\DelphiDoom.Tests.Mcp.FakeProcessRunner.pas',
  DelphiDoom.Tests.Mcp.ProcessLaunch in 'Source\DelphiDoom.Tests.Mcp.ProcessLaunch.pas',
  DelphiDoom.Tests.Mcp.WindowsProcessRunner in 'Source\DelphiDoom.Tests.Mcp.WindowsProcessRunner.pas',
  DelphiDoom.Tests.Mcp.FrameConverter in 'Source\DelphiDoom.Tests.Mcp.FrameConverter.pas',
  DelphiDoom.Tests.Mcp.GameLogReader in 'Source\DelphiDoom.Tests.Mcp.GameLogReader.pas',
  DelphiDoom.Tests.Mcp.StateHashReader in 'Source\DelphiDoom.Tests.Mcp.StateHashReader.pas',
  DelphiDoom.Tests.Mcp.GameRunArguments in 'Source\DelphiDoom.Tests.Mcp.GameRunArguments.pas',
  DelphiDoom.Tests.Mcp.GameRunTool in 'Source\DelphiDoom.Tests.Mcp.GameRunTool.pas',
  DelphiDoom.Tests.Mcp.DehackedChecker in 'Source\DelphiDoom.Tests.Mcp.DehackedChecker.pas',
  DelphiDoom.Tests.Mcp.MapInfoChecker in 'Source\DelphiDoom.Tests.Mcp.MapInfoChecker.pas',
  DelphiDoom.Tests.Mcp.ActorDefChecker in 'Source\DelphiDoom.Tests.Mcp.ActorDefChecker.pas',
  DelphiDoom.Tests.Mcp.DefsEditTool in 'Source\DelphiDoom.Tests.Mcp.DefsEditTool.pas',
  DelphiDoom.Tests.Mcp.PilotScript in 'Source\DelphiDoom.Tests.Mcp.PilotScript.pas',
  DelphiDoom.Tests.Mcp.PilotReportReader in 'Source\DelphiDoom.Tests.Mcp.PilotReportReader.pas',
  DelphiDoom.Tests.Mcp.DemoTools in 'Source\DelphiDoom.Tests.Mcp.DemoTools.pas',
  DelphiDoom.Tests.Mcp.FakeDocsCatalog in 'Source\DelphiDoom.Tests.Mcp.FakeDocsCatalog.pas',
  DelphiDoom.Tests.Mcp.DocsSearch in 'Source\DelphiDoom.Tests.Mcp.DocsSearch.pas';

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
