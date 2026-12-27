{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the transport of the messages                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Transport.Intf;

{$I DelphiDoom.Mcp.inc}

interface

type
  /// <summary>
  ///   Carries the JSON-RPC messages, one JSON text per message (stdio of MCP: one line each).
  ///   The server knows only this: the stream transport in the program, a fake in the tests
  /// </summary>
  IMcpTransport = interface
    ['{5E0C7A44-2B19-4F6D-9C3E-81A6D2F4B7E0}']
    /// <summary>
    ///   The next message; False when the other side has closed. Raises
    ///   EMcpMessageTooLargeException for a message over the limit and
    ///   EMcpInvalidEncodingException for one that is not UTF-8; both are skipped
    /// </summary>
    function ReadMessage(out AMessage: string): Boolean;
    /// <summary>Sends a message; it must not contain a line feed</summary>
    procedure WriteMessage(const AMessage: string);
  end;

implementation

end.
