{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the documentation included in the server           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Docs.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  DelphiDoom.Mcp.Docs.Types;

type
  /// <summary>The topics docs_search looks in</summary>
  IMcpDocsCatalog = interface
    ['{5B0E2C0A-4F5C-4C0E-9C55-6D0C7A7B9E21}']
    /// <summary>Every topic</summary>
    function Topics: TArray<TMcpDocTopic>;
  end;

implementation

end.
