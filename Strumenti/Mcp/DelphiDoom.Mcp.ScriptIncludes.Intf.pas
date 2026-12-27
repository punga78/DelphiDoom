{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the files a script includes                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.ScriptIncludes.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>The files a script includes, read through the workspace</summary>
  IMcpScriptIncludes = interface
    ['{3E8C17A4-52D9-4B60-A1F3-9C07E4B2D581}']
    /// <summary>The bytes of the included file AName; false when it is not there or not allowed</summary>
    function TryLoad(const AName: string; out AText: TBytes): Boolean;
  end;

implementation

end.
