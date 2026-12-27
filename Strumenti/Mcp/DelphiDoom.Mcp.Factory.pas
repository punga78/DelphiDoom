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
  DelphiDoom.Mcp.Server.Intf;

type
  /// <summary>The only place that knows the concrete classes of the server and assembles them</summary>
  TMcpFactory = class
  public
    /// <summary>The workspace of the options (EMcpPathException for a folder that does not exist)</summary>
    class function CreateWorkspace(const AOptions: TMcpOptions): IMcpWorkspace; static;
    /// <summary>The WAD library in the same process</summary>
    class function CreateWadLibrary: IMcpWadLibrary; static;
    /// <summary>The tools of the first slice over a workspace and a WAD library</summary>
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
  DelphiDoom.Mcp.Tools.LevelCheck;

{ TMcpFactory }

class function TMcpFactory.CreateWorkspace(const AOptions: TMcpOptions): IMcpWorkspace;
begin
  Result := TMcpWorkspace.Create(AOptions.WorkspaceRoot, AOptions.ReadOnlyRoots);
end;

class function TMcpFactory.CreateWadLibrary: IMcpWadLibrary;
begin
  Result := TMcpWadLibrary.Create;
end;

class function TMcpFactory.CreateTools(const AWorkspace: IMcpWorkspace;
  const ALibrary: IMcpWadLibrary): IMcpToolRegistry;
begin
  Result := TMcpToolRegistry.Create;
  Result.Add(TMcpWadInfoTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpWadListLumpsTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpWadReadLumpTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpWadCreateTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpWadPutLumpTool.Create(AWorkspace, ALibrary));
  Result.Add(TMcpLevelCheckTool.Create(AWorkspace, ALibrary));
end;

class function TMcpFactory.CreateServer(const ATransport: IMcpTransport;
  const AOptions: TMcpOptions): IMcpServer;
begin
  Result := TMcpServer.Create(ATransport, CreateTools(CreateWorkspace(AOptions), CreateWadLibrary));
end;

end.
