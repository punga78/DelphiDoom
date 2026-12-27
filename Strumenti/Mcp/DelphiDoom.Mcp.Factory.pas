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
    /// <summary>The tools over a workspace and a WAD library</summary>
    class function CreateTools(const AWorkspace: IMcpWorkspace;
      const ALibrary: IMcpWadLibrary): IMcpToolRegistry; static;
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
  DelphiDoom.Blockmap.Intf,
  DelphiDoom.Blockmap.Factory;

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

class function TMcpFactory.CreateTools(const AWorkspace: IMcpWorkspace;
  const ALibrary: IMcpWadLibrary): IMcpToolRegistry;
var
  LNodeBuilder: IMcpNodeBuilder;
  LBlockmapBuilder: IBlockmapBuilder;
  LBlockmapReader: IBlockmapLumpReader;
begin
  LNodeBuilder := CreateNodeBuilder(ALibrary);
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
end;

class function TMcpFactory.CreateServer(const ATransport: IMcpTransport;
  const AOptions: TMcpOptions): IMcpServer;
begin
  Result := TMcpServer.Create(ATransport, CreateTools(CreateWorkspace(AOptions), CreateWadLibrary));
end;

end.
