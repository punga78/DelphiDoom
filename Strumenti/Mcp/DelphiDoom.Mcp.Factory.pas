{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - composition root                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Factory;

{$I DelphiDoom.Mcp.inc}

interface

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Transport.Intf,
  DelphiDoom.Mcp.ToolRegistry.Intf,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf,
  DelphiDoom.Mcp.NodeBuilder.Intf,
  DelphiDoom.Mcp.ImageConverter.Intf,
  DelphiDoom.Mcp.SoundConverter.Intf,
  DelphiDoom.Mcp.MusicConverter.Intf,
  DelphiDoom.Mcp.ScriptCompiler.Intf,
  DelphiDoom.Mcp.ProcessRunner.Intf,
  DelphiDoom.Mcp.FrameConverter.Intf,
  DelphiDoom.Mcp.DefinitionChecker.Intf,
  DelphiDoom.Mcp.Server.Intf;

const
  /// <summary>
  ///   The TIME of the GL marker of the maps the server builds: fixed, so that the same
  ///   description gives the same bytes
  /// </summary>
  MCP_NODES_TIME_TEXT = 'DDMcp';

type
  /// <summary>The only place that knows the concrete classes of the server and assembles them</summary>
  TMcpFactory = class
  public
    /// <summary>The workspace of the options (EMcpPathException for a folder that does not exist)</summary>
    class function CreateWorkspace(const AOptions: TMcpOptions): IMcpWorkspace; static;
    /// <summary>The WAD library in the same process</summary>
    class function CreateWadLibrary: IMcpWadLibrary; static;
    /// <summary>The node builder (glBSP in the same process) over a WAD library</summary>
    class function CreateNodeBuilder(const ALibrary: IMcpWadLibrary): IMcpNodeBuilder; static;
    /// <summary>The image converter over the PNG and imaging libraries in the same process</summary>
    class function CreateImageConverter: IMcpImageConverter; static;
    /// <summary>The sound converter over the sound reader in the same process</summary>
    class function CreateSoundConverter: IMcpSoundConverter; static;
    /// <summary>The music converter over M2m and Xmi in the same process</summary>
    class function CreateMusicConverter: IMcpMusicConverter; static;
    /// <summary>The script compilers: ACS in the same process, DDScript with the ddc_*.dll of the games</summary>
    class function CreateScriptCompilers: TArray<IMcpScriptCompiler>; static;
    /// <summary>The checkers of defs_edit: DEHACKED, UMAPINFO, ACTORDEF, DECORATE</summary>
    class function CreateDefinitionCheckers: TArray<IMcpDefinitionChecker>; static;
    /// <summary>The runner of the programs started by game_run (CreateProcess)</summary>
    class function CreateProcessRunner: IMcpProcessRunner; static;
    /// <summary>The converter of the frames of the game to PNG</summary>
    class function CreateFrameConverter: IMcpFrameConverter; static;
    /// <summary>
    ///   The tools over a workspace and a WAD library; AGames are the executables game_run may
    ///   start, ARunner starts them (nil: the real runner)
    /// </summary>
    class function CreateTools(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const AGames: TArray<TMcpGameExecutable> = nil; const ARunner: IMcpProcessRunner = nil): IMcpToolRegistry; static;
    /// <summary>The server with every tool, over ATransport</summary>
    class function CreateServer(const ATransport: IMcpTransport; const AOptions: TMcpOptions): IMcpServer; static;
  end;

implementation

uses
  DelphiDoom.Mcp.Workspace,
  DelphiDoom.Mcp.WadLibrary,
  DelphiDoom.Mcp.ToolRegistry,
  DelphiDoom.Mcp.Server,
  DelphiDoom.Mcp.Tools.WadInfo,
  DelphiDoom.Mcp.Tools.WadListLumps,
  DelphiDoom.Mcp.Tools.WadReadLump,
  DelphiDoom.Mcp.Tools.WadCreate,
  DelphiDoom.Mcp.Tools.WadPutLump,
  DelphiDoom.Mcp.Tools.LevelCheck,
  DelphiDoom.Mcp.Tools.WadRemoveLump,
  DelphiDoom.Mcp.Tools.WadRenameLump,
  DelphiDoom.Mcp.Tools.WadMoveLump,
  DelphiDoom.Mcp.Tools.LevelCreate,
  DelphiDoom.Mcp.Tools.LevelEdit,
  DelphiDoom.Mcp.GlbspNodeBuilder,
  DelphiDoom.Mcp.ImageConverter,
  DelphiDoom.Mcp.SoundConverter,
  DelphiDoom.Mcp.MusicConverter,
  DelphiDoom.Mcp.AcsScriptCompiler,
  DelphiDoom.Mcp.DdcScriptCompiler,
  DelphiDoom.Mcp.Tools.ImageImport,
  DelphiDoom.Mcp.Tools.ImageExport,
  DelphiDoom.Mcp.Tools.PaletteCreate,
  DelphiDoom.Mcp.Tools.SoundImport,
  DelphiDoom.Mcp.Tools.SoundExport,
  DelphiDoom.Mcp.Tools.MusicImport,
  DelphiDoom.Mcp.Tools.ScriptCompile,
  DelphiDoom.Mcp.WindowsProcessRunner,
  DelphiDoom.Mcp.FrameConverter,
  DelphiDoom.Mcp.Tools.GameRun,
  DelphiDoom.Mcp.Tools.DemoRecord,
  DelphiDoom.Mcp.Tools.DemoPlay,
  DelphiDoom.Mcp.DocsCatalog,
  DelphiDoom.Mcp.Tools.DocsSearch,
  DelphiDoom.Mcp.DehackedChecker,
  DelphiDoom.Mcp.MapInfoChecker,
  DelphiDoom.Mcp.ActorDefChecker,
  DelphiDoom.Mcp.Tools.DefsEdit,
  DelphiDoom.Blockmap.Intf,
  DelphiDoom.Blockmap.Factory,
  DelphiDoom.Zlib.Provider,
  DelphiDoom.Png.Engine,
  DelphiDoom.Png.PaletteEncoder,
  DelphiDoom.Imaging.Factory,
  DelphiDoom.Imaging.PatchWriter,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Palette.Profiles,
  DelphiDoom.Palette.Factory,
  DelphiDoom.Sound.Factory,
  DelphiDoom.M2m.Engine,
  DelphiDoom.Xmi.Engine,
  DelphiDoom.Acs.Intf,
  DelphiDoom.Acs.Factory,
  DelphiDoom.Ddc.ScriptCompiler.Dll;

{ TMcpFactory }

class function TMcpFactory.CreateWorkspace(const AOptions: TMcpOptions): IMcpWorkspace;
begin
  Result := TMcpWorkspace.Create(AOptions.WorkspaceRoot, AOptions.ReadOnlyRoots);
end;

class function TMcpFactory.CreateWadLibrary: IMcpWadLibrary;
begin
  Result := TMcpWadLibrary.Create;
end;

class function TMcpFactory.CreateNodeBuilder(const ALibrary: IMcpWadLibrary): IMcpNodeBuilder;
begin
  Result := TMcpGlbspNodeBuilder.Create(ALibrary, MCP_NODES_TIME_TEXT);
end;

class function TMcpFactory.CreateImageConverter: IMcpImageConverter;
begin
  // the palette encoder does not own its zlib client: the one of the provider lives as long as the program
  Result := TMcpImageConverter.Create(TPngEngine.Create(TZlibProvider.Zlib),
    TPngPaletteEncoder.Create(TZlibProvider.Client), TImagingFactory.CreatePatchReader, TImagingPatchWriter.Create);
end;

class function TMcpFactory.CreateSoundConverter: IMcpSoundConverter;
begin
  Result := TMcpSoundConverter.Create(TSoundFactory.CreateEngine);
end;

class function TMcpFactory.CreateMusicConverter: IMcpMusicConverter;
begin
  Result := TMcpMusicConverter.Create(TM2mEngine.Create, TXmiEngine.Create);
end;

class function TMcpFactory.CreateScriptCompilers: TArray<IMcpScriptCompiler>;
begin
  Result := [
    TMcpAcsScriptCompiler.Create(
      function(const AProvider: IAcsSourceProvider): IAcsCompiler
      begin
        Result := TAcsFactory.CreateCompiler(AProvider, nil);
      end),
    TMcpDdcScriptCompiler.Create(TDdcLibraryScriptCompiler.Create)];
end;

class function TMcpFactory.CreateDefinitionCheckers: TArray<IMcpDefinitionChecker>;
begin
  Result := [TMcpDehackedChecker.Create, TMcpMapInfoChecker.Create,
    TMcpActorDefChecker.Create('actordef', 'ACTORDEF'), TMcpActorDefChecker.Create('decorate', 'DECORATE')];
end;

class function TMcpFactory.CreateProcessRunner: IMcpProcessRunner;
begin
  Result := TMcpWindowsProcessRunner.Create;
end;

class function TMcpFactory.CreateFrameConverter: IMcpFrameConverter;
begin
  Result := TMcpFrameConverter.Create(TPngEngine.Create(TZlibProvider.Zlib));
end;

class function TMcpFactory.CreateTools(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const AGames: TArray<TMcpGameExecutable>; const ARunner: IMcpProcessRunner): IMcpToolRegistry;
var
  LRunner: IMcpProcessRunner;
  LNodeBuilder: IMcpNodeBuilder;
  LBlockmapBuilder: IBlockmapBuilder;
  LBlockmapReader: IBlockmapLumpReader;
  LImages: IMcpImageConverter;
  LSounds: IMcpSoundConverter;
  LMatcher: IColorMatcher;
  LFrames: IMcpFrameConverter;
begin
  LNodeBuilder := CreateNodeBuilder(ALibrary);
  LImages := CreateImageConverter;
  LSounds := CreateSoundConverter;
  LMatcher := TPaletteFactory.CreateColorMatcher;
  LBlockmapBuilder := TBlockmapFactory.CreateBuilder;
  LBlockmapReader := TBlockmapFactory.CreateLumpReader;
  Result := TMcpToolRegistry.Create;
  Result.Add(TMcpWadInfoTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpWadListLumpsTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpWadReadLumpTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpWadCreateTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpWadPutLumpTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpWadRemoveLumpTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpWadRenameLumpTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpWadMoveLumpTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpLevelCheckTool.Create(AWorkspace, ALibrary, LBlockmapBuilder, LBlockmapReader));
  Result.Add(TMcpLevelCreateTool.Create(AWorkspace, ALibrary, LNodeBuilder, LBlockmapBuilder, LBlockmapReader));
  Result.Add(TMcpLevelEditTool.Create(AWorkspace, ALibrary, LNodeBuilder, LBlockmapBuilder, LBlockmapReader));
  Result.Add(TMcpImageImportTool.Create(AWorkspace, ALibrary, LImages));
  Result.Add(TMcpImageExportTool.Create(AWorkspace, ALibrary, LImages));
  Result.Add(TMcpPaletteCreateTool.Create(AWorkspace, ALibrary, LImages,
    TPaletteFactory.CreatePaletteBuilder(LMatcher, TPaletteProfiles.Doom),
    TPaletteFactory.CreatePaletteBuilder(LMatcher, TPaletteProfiles.Hexen)));
  Result.Add(TMcpSoundImportTool.Create(AWorkspace, ALibrary, LSounds));
  Result.Add(TMcpSoundExportTool.Create(AWorkspace, ALibrary, LSounds));
  Result.Add(TMcpMusicImportTool.Create(AWorkspace, ALibrary, CreateMusicConverter));
  Result.Add(TMcpScriptCompileTool.Create(AWorkspace, ALibrary, CreateScriptCompilers));
  Result.Add(TMcpDefsEditTool.Create(AWorkspace, ALibrary, CreateDefinitionCheckers));
  LRunner := ARunner;
  if not Assigned(LRunner) then
    LRunner := CreateProcessRunner;
  LFrames := CreateFrameConverter;
  Result.Add(TMcpGameRunTool.Create(AWorkspace, ALibrary, LRunner, LFrames, AGames));
  Result.Add(TMcpDemoRecordTool.Create(AWorkspace, ALibrary, LRunner, LFrames, AGames));
  Result.Add(TMcpDemoPlayTool.Create(AWorkspace, ALibrary, LRunner, LFrames, AGames));
  Result.Add(TMcpDocsSearchTool.Create(TMcpDocsCatalog.Create));
end;

class function TMcpFactory.CreateServer(const ATransport: IMcpTransport;
  const AOptions: TMcpOptions): IMcpServer;
begin
  Result := TMcpServer.Create(ATransport, CreateTools(CreateWorkspace(AOptions), CreateWadLibrary,
    AOptions.Games));
end;

end.
