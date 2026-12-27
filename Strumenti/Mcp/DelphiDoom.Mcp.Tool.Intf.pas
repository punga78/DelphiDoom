{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - a tool the client can call                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tool.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.JSON;

type
  /// <summary>
  ///   One tool of tools/list and tools/call. The server owns the JSON: a tool reads its arguments
  ///   and gives back the text of its result; an exception is an error of the tool (isError)
  /// </summary>
  IMcpTool = interface
    ['{A7D3F20B-6C48-4E91-B5A2-0F9E63C1D874}']
    /// <summary>Unique name of the tool (snake_case, as in issue #47)</summary>
    function GetName: string;
    /// <summary>What the tool does, for the model that calls it</summary>
    function GetDescription: string;
    /// <summary>The JSON Schema of the arguments, as JSON text</summary>
    function GetInputSchema: string;
    /// <summary>
    ///   Runs the tool. AArguments may be nil (no arguments); the result is the text given to the
    ///   client (JSON for every tool of the first slice)
    /// </summary>
    function Execute(const AArguments: TJSONObject): string;
  end;

implementation

end.
