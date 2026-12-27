{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - a tool whose result has pictures                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.ContentTool.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.JSON,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Tool.Intf;

type
  /// <summary>
  ///   A tool whose result can carry pictures as well as text. The server asks a tool for this
  ///   interface and, when it has it, calls ExecuteContent instead of Execute; the other tools are
  ///   left as they are
  /// </summary>
  IMcpContentTool = interface(IMcpTool)
    ['{3E9C17A4-58D2-4B60-A1F7-6D02B8E4C935}']
    /// <summary>Runs the tool: an exception is an error of the tool (isError), as for Execute</summary>
    function ExecuteContent(const AArguments: TJSONObject): TMcpToolContent;
  end;

implementation

end.
