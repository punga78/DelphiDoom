{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server (issue #47) - JSON-RPC 2.0 over stdin/stdout          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DDMcp;

{$APPTYPE CONSOLE}

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  DelphiDoom.Mcp.Types in 'DelphiDoom.Mcp.Types.pas',
  DelphiDoom.Mcp.Transport.Intf in 'DelphiDoom.Mcp.Transport.Intf.pas',
  DelphiDoom.Mcp.StreamTransport in 'DelphiDoom.Mcp.StreamTransport.pas',
  DelphiDoom.Mcp.Tool.Intf in 'DelphiDoom.Mcp.Tool.Intf.pas',
  DelphiDoom.Mcp.ToolRegistry.Intf in 'DelphiDoom.Mcp.ToolRegistry.Intf.pas',
  DelphiDoom.Mcp.ToolRegistry in 'DelphiDoom.Mcp.ToolRegistry.pas',
  DelphiDoom.Mcp.Server.Intf in 'DelphiDoom.Mcp.Server.Intf.pas',
  DelphiDoom.Mcp.Server in 'DelphiDoom.Mcp.Server.pas',
  DelphiDoom.Mcp.Workspace.Intf in 'DelphiDoom.Mcp.Workspace.Intf.pas',
  DelphiDoom.Mcp.Workspace in 'DelphiDoom.Mcp.Workspace.pas',
  DelphiDoom.Mcp.WadLibrary.Intf in 'DelphiDoom.Mcp.WadLibrary.Intf.pas',
  DelphiDoom.Mcp.WadLibrary in 'DelphiDoom.Mcp.WadLibrary.pas',
  DelphiDoom.Mcp.Arguments in 'DelphiDoom.Mcp.Arguments.pas',
  DelphiDoom.Mcp.LumpData in 'DelphiDoom.Mcp.LumpData.pas',
  DelphiDoom.Mcp.LevelCheck.Types in 'DelphiDoom.Mcp.LevelCheck.Types.pas',
  DelphiDoom.Mcp.LevelMap.Types in 'DelphiDoom.Mcp.LevelMap.Types.pas',
  DelphiDoom.Mcp.GameProfile.Types in 'DelphiDoom.Mcp.GameProfile.Types.pas',
  DelphiDoom.Mcp.GameProfiles in 'DelphiDoom.Mcp.GameProfiles.pas',
  DelphiDoom.Mcp.LevelLumps in 'DelphiDoom.Mcp.LevelLumps.pas',
  DelphiDoom.Mcp.SectorLocator in 'DelphiDoom.Mcp.SectorLocator.pas',
  DelphiDoom.Mcp.LevelReachability in 'DelphiDoom.Mcp.LevelReachability.pas',
  DelphiDoom.Mcp.LevelAnalyzer in 'DelphiDoom.Mcp.LevelAnalyzer.pas',
  DelphiDoom.Mcp.LevelChecker in 'DelphiDoom.Mcp.LevelChecker.pas',
  DelphiDoom.Mcp.LevelReportJson in 'DelphiDoom.Mcp.LevelReportJson.pas',
  DelphiDoom.Mcp.LevelDescription.Types in 'DelphiDoom.Mcp.LevelDescription.Types.pas',
  DelphiDoom.Mcp.LevelDescriptionReader in 'DelphiDoom.Mcp.LevelDescriptionReader.pas',
  DelphiDoom.Mcp.LevelCompiler in 'DelphiDoom.Mcp.LevelCompiler.pas',
  DelphiDoom.Mcp.LevelEditor in 'DelphiDoom.Mcp.LevelEditor.pas',
  DelphiDoom.Mcp.NodeBuilder.Intf in 'DelphiDoom.Mcp.NodeBuilder.Intf.pas',
  DelphiDoom.Mcp.GlbspNodeBuilder in 'DelphiDoom.Mcp.GlbspNodeBuilder.pas',
  DelphiDoom.Mcp.Tools.WadToolBase in 'DelphiDoom.Mcp.Tools.WadToolBase.pas',
  DelphiDoom.Mcp.Tools.WadInfo in 'DelphiDoom.Mcp.Tools.WadInfo.pas',
  DelphiDoom.Mcp.Tools.WadListLumps in 'DelphiDoom.Mcp.Tools.WadListLumps.pas',
  DelphiDoom.Mcp.Tools.WadReadLump in 'DelphiDoom.Mcp.Tools.WadReadLump.pas',
  DelphiDoom.Mcp.Tools.WadCreate in 'DelphiDoom.Mcp.Tools.WadCreate.pas',
  DelphiDoom.Mcp.Tools.WadPutLump in 'DelphiDoom.Mcp.Tools.WadPutLump.pas',
  DelphiDoom.Mcp.Tools.WadRemoveLump in 'DelphiDoom.Mcp.Tools.WadRemoveLump.pas',
  DelphiDoom.Mcp.Tools.WadRenameLump in 'DelphiDoom.Mcp.Tools.WadRenameLump.pas',
  DelphiDoom.Mcp.Tools.WadMoveLump in 'DelphiDoom.Mcp.Tools.WadMoveLump.pas',
  DelphiDoom.Mcp.Tools.LevelCheck in 'DelphiDoom.Mcp.Tools.LevelCheck.pas',
  DelphiDoom.Mcp.Tools.LevelToolBase in 'DelphiDoom.Mcp.Tools.LevelToolBase.pas',
  DelphiDoom.Mcp.Tools.LevelCreate in 'DelphiDoom.Mcp.Tools.LevelCreate.pas',
  DelphiDoom.Mcp.Tools.LevelEdit in 'DelphiDoom.Mcp.Tools.LevelEdit.pas',
  DelphiDoom.Audio.WavBuilder in '..\..\IdTech1\Base\DelphiDoom.Audio.WavBuilder.pas',
  DelphiDoom.Mcp.Resource.Types in 'DelphiDoom.Mcp.Resource.Types.pas',
  DelphiDoom.Mcp.PaletteColors in 'DelphiDoom.Mcp.PaletteColors.pas',
  DelphiDoom.Mcp.ImageConverter.Intf in 'DelphiDoom.Mcp.ImageConverter.Intf.pas',
  DelphiDoom.Mcp.ImageConverter in 'DelphiDoom.Mcp.ImageConverter.pas',
  DelphiDoom.Mcp.DmxSound in 'DelphiDoom.Mcp.DmxSound.pas',
  DelphiDoom.Mcp.SoundConverter.Intf in 'DelphiDoom.Mcp.SoundConverter.Intf.pas',
  DelphiDoom.Mcp.SoundConverter in 'DelphiDoom.Mcp.SoundConverter.pas',
  DelphiDoom.Mcp.MusicConverter.Intf in 'DelphiDoom.Mcp.MusicConverter.Intf.pas',
  DelphiDoom.Mcp.MusicConverter in 'DelphiDoom.Mcp.MusicConverter.pas',
  DelphiDoom.Mcp.ScriptIncludes.Intf in 'DelphiDoom.Mcp.ScriptIncludes.Intf.pas',
  DelphiDoom.Mcp.ScriptCompiler.Intf in 'DelphiDoom.Mcp.ScriptCompiler.Intf.pas',
  DelphiDoom.Mcp.AcsScriptCompiler in 'DelphiDoom.Mcp.AcsScriptCompiler.pas',
  DelphiDoom.Mcp.PascalScriptMessages in 'DelphiDoom.Mcp.PascalScriptMessages.pas',
  DelphiDoom.Mcp.DdcScriptCompiler in 'DelphiDoom.Mcp.DdcScriptCompiler.pas',
  DelphiDoom.Mcp.WorkspaceIncludes in 'DelphiDoom.Mcp.WorkspaceIncludes.pas',
  DelphiDoom.Mcp.LumpNames in 'DelphiDoom.Mcp.LumpNames.pas',
  DelphiDoom.Mcp.LumpPlacer in 'DelphiDoom.Mcp.LumpPlacer.pas',
  DelphiDoom.Mcp.LevelLumpNames in 'DelphiDoom.Mcp.LevelLumpNames.pas',
  DelphiDoom.Mcp.Tools.ResourceToolBase in 'DelphiDoom.Mcp.Tools.ResourceToolBase.pas',
  DelphiDoom.Mcp.Tools.ImageImport in 'DelphiDoom.Mcp.Tools.ImageImport.pas',
  DelphiDoom.Mcp.Tools.ImageExport in 'DelphiDoom.Mcp.Tools.ImageExport.pas',
  DelphiDoom.Mcp.Tools.PaletteCreate in 'DelphiDoom.Mcp.Tools.PaletteCreate.pas',
  DelphiDoom.Mcp.Tools.SoundImport in 'DelphiDoom.Mcp.Tools.SoundImport.pas',
  DelphiDoom.Mcp.Tools.SoundExport in 'DelphiDoom.Mcp.Tools.SoundExport.pas',
  DelphiDoom.Mcp.Tools.MusicImport in 'DelphiDoom.Mcp.Tools.MusicImport.pas',
  DelphiDoom.Mcp.Tools.ScriptCompile in 'DelphiDoom.Mcp.Tools.ScriptCompile.pas',
  DelphiDoom.Mcp.ContentTool.Intf in 'DelphiDoom.Mcp.ContentTool.Intf.pas',
  DelphiDoom.Mcp.ProcessRunner.Intf in 'DelphiDoom.Mcp.ProcessRunner.Intf.pas',
  DelphiDoom.Mcp.ProcessLaunch in 'DelphiDoom.Mcp.ProcessLaunch.pas',
  DelphiDoom.Mcp.WindowsProcessRunner in 'DelphiDoom.Mcp.WindowsProcessRunner.pas',
  DelphiDoom.Mcp.FrameConverter.Intf in 'DelphiDoom.Mcp.FrameConverter.Intf.pas',
  DelphiDoom.Mcp.FrameConverter in 'DelphiDoom.Mcp.FrameConverter.pas',
  DelphiDoom.Mcp.GameRun.Types in 'DelphiDoom.Mcp.GameRun.Types.pas',
  DelphiDoom.Mcp.GameLogReader in 'DelphiDoom.Mcp.GameLogReader.pas',
  DelphiDoom.Mcp.StateHashReader in 'DelphiDoom.Mcp.StateHashReader.pas',
  DelphiDoom.Mcp.GameRunArguments in 'DelphiDoom.Mcp.GameRunArguments.pas',
  DelphiDoom.Mcp.PilotScript in 'DelphiDoom.Mcp.PilotScript.pas',
  DelphiDoom.Mcp.PilotReportReader in 'DelphiDoom.Mcp.PilotReportReader.pas',
  DelphiDoom.Mcp.Tools.GameToolBase in 'DelphiDoom.Mcp.Tools.GameToolBase.pas',
  DelphiDoom.Mcp.Tools.GameRun in 'DelphiDoom.Mcp.Tools.GameRun.pas',
  DelphiDoom.Mcp.Tools.DemoRecord in 'DelphiDoom.Mcp.Tools.DemoRecord.pas',
  DelphiDoom.Mcp.Tools.DemoPlay in 'DelphiDoom.Mcp.Tools.DemoPlay.pas',
  DelphiDoom.Mcp.Docs.Types in 'DelphiDoom.Mcp.Docs.Types.pas',
  DelphiDoom.Mcp.Docs.Intf in 'DelphiDoom.Mcp.Docs.Intf.pas',
  DelphiDoom.Mcp.DocsCatalog in 'DelphiDoom.Mcp.DocsCatalog.pas',
  DelphiDoom.Mcp.DocsSearcher in 'DelphiDoom.Mcp.DocsSearcher.pas',
  DelphiDoom.Mcp.Tools.DocsSearch in 'DelphiDoom.Mcp.Tools.DocsSearch.pas',
  DelphiDoom.Mcp.LogMessages in 'DelphiDoom.Mcp.LogMessages.pas',
  DelphiDoom.Mcp.DefinitionChecker.Intf in 'DelphiDoom.Mcp.DefinitionChecker.Intf.pas',
  DelphiDoom.Mcp.DehackedChecker in 'DelphiDoom.Mcp.DehackedChecker.pas',
  DelphiDoom.Mcp.MapInfoGameServices in 'DelphiDoom.Mcp.MapInfoGameServices.pas',
  DelphiDoom.Mcp.MapInfoChecker in 'DelphiDoom.Mcp.MapInfoChecker.pas',
  DelphiDoom.Mcp.ActorDefChecker in 'DelphiDoom.Mcp.ActorDefChecker.pas',
  DelphiDoom.Mcp.Tools.DefsEdit in 'DelphiDoom.Mcp.Tools.DefsEdit.pas',
  DelphiDoom.Mcp.Factory in 'DelphiDoom.Mcp.Factory.pas',
  DelphiDoom.Mcp.CommandLine in 'DelphiDoom.Mcp.CommandLine.pas',
  DelphiDoom.Mcp.Launcher in 'DelphiDoom.Mcp.Launcher.pas';

var
  LArguments: TArray<string>;
  LIndex: Integer;
  LInput: THandleStream;
  LOutput: THandleStream;
  LErrors: THandleStream;

begin
  SetLength(LArguments, ParamCount);
  for LIndex := 1 to ParamCount do
    LArguments[LIndex - 1] := ParamStr(LIndex);
  // the raw handles: the bytes of the protocol are UTF-8 and must not pass through the console code page
  LInput := THandleStream.Create(GetStdHandle(STD_INPUT_HANDLE));
  LOutput := THandleStream.Create(GetStdHandle(STD_OUTPUT_HANDLE));
  LErrors := THandleStream.Create(GetStdHandle(STD_ERROR_HANDLE));
  try
    ExitCode := TMcpLauncher.Run(LArguments, LInput, LOutput, LErrors);
  finally
    LErrors.Free;
    LOutput.Free;
    LInput.Free;
  end;
end.
