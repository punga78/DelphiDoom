{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the server                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Server.Intf;

{$I DelphiDoom.Mcp.inc}

interface

type
  /// <summary>Answers the JSON-RPC messages of an MCP client</summary>
  IMcpServer = interface
    ['{E2B64A17-9D05-4C83-A1F6-7B3C0E58D912}']
    /// <summary>
    ///   The answer to one message, as JSON text; empty for a notification (no answer is sent)
    /// </summary>
    function HandleMessage(const AMessage: string): string;
    /// <summary>Reads and answers messages from the transport until the client closes it</summary>
    procedure Run;
  end;

implementation

end.
