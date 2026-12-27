{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the folders the tools may use                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Workspace.Intf;

{$I DelphiDoom.Mcp.inc}

interface

type
  /// <summary>
  ///   Turns the paths given by the client into full paths, and refuses those outside the
  ///   folders of the server. Every tool passes its paths through here
  /// </summary>
  IMcpWorkspace = interface
    ['{8F2A61C4-3D7B-4E05-9B18-C6E04D7A2F93}']
    /// <summary>The workspace folder, full path with a final separator</summary>
    function GetRoot: string;
    /// <summary>
    ///   Full path of a file to read: inside the workspace or a read-only folder. Raises
    ///   EMcpPathException otherwise
    /// </summary>
    function ResolveForRead(const APath: string): string;
    /// <summary>
    ///   Full path of a file to write: strictly inside the workspace. Raises EMcpPathException
    ///   otherwise
    /// </summary>
    function ResolveForWrite(const APath: string): string;
    /// <summary>The path as the client should see it: relative to the workspace when inside it</summary>
    function DisplayPath(const AFullPath: string): string;
    /// <summary>The workspace folder</summary>
    property Root: string read GetRoot;
  end;

implementation

end.
