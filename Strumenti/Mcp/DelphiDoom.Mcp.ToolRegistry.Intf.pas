{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the tools the server offers                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.ToolRegistry.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  DelphiDoom.Mcp.Tool.Intf;

type
  /// <summary>The tools of the server, in the order of tools/list</summary>
  IMcpToolRegistry = interface
    ['{3C81E5D9-0A7F-4B26-8E14-D59B2A6F0C37}']
    /// <summary>Getter of Count</summary>
    function GetCount: Integer;
    /// <summary>Getter of Tools; EMcpException for an index that does not exist</summary>
    function GetTool(AIndex: Integer): IMcpTool;
    /// <summary>Adds a tool; EMcpException when a tool with that name is already there</summary>
    procedure Add(const ATool: IMcpTool);
    /// <summary>The tool with that name (the case counts), nil when there is none</summary>
    function Find(const AName: string): IMcpTool;
    /// <summary>Number of tools</summary>
    property Count: Integer read GetCount;
    /// <summary>The tool at a zero-based index</summary>
    property Tools[AIndex: Integer]: IMcpTool read GetTool;
  end;

implementation

end.
