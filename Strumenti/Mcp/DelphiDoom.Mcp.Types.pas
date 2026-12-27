{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - shared types, limits and exceptions                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Types;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils;

const
  /// <summary>Name the server gives of itself in the answer to initialize</summary>
  MCP_SERVER_NAME = 'delphidoom-mcp';
  /// <summary>Version of the server (not of the protocol)</summary>
  MCP_SERVER_VERSION = '0.3.0';
  /// <summary>Protocol revision answered when the client asks for one the server does not know</summary>
  MCP_LATEST_PROTOCOL_VERSION = '2025-06-18';

  // JSON-RPC 2.0 error codes
  JSONRPC_PARSE_ERROR = -32700;
  JSONRPC_INVALID_REQUEST = -32600;
  JSONRPC_METHOD_NOT_FOUND = -32601;
  JSONRPC_INVALID_PARAMS = -32602;
  JSONRPC_INTERNAL_ERROR = -32603;

  /// <summary>Longest message (one line of UTF-8) the stream transport accepts: 16 MiB</summary>
  MCP_MAX_MESSAGE_BYTES = 16 * 1024 * 1024;
  /// <summary>Most bytes wad_read_lump gives back in one call: 1 MiB</summary>
  MCP_MAX_READ_BYTES = 1024 * 1024;
  /// <summary>Bytes wad_read_lump gives back when the call does not say</summary>
  MCP_DEFAULT_READ_BYTES = 4096;
  /// <summary>Most bytes of lump data a wad_create or wad_put_lump call may carry: 64 MiB</summary>
  MCP_MAX_WRITE_BYTES = 64 * 1024 * 1024;
  /// <summary>Most lumps wad_list_lumps lists in one call</summary>
  MCP_MAX_LIST_LUMPS = 5000;
  /// <summary>Lumps wad_list_lumps lists when the call does not say</summary>
  MCP_DEFAULT_LIST_LUMPS = 500;
  /// <summary>Most problems level_check reports one by one (the total is always given)</summary>
  MCP_MAX_LEVEL_ISSUES = 200;

type
  /// <summary>Base of the exceptions of the MCP server</summary>
  EMcpException = class(Exception);

  /// <summary>A path outside the folders the server may use, or one Windows would read differently</summary>
  EMcpPathException = class(EMcpException);

  /// <summary>Bad arguments of a tool: reported to the client as a tool error, not a protocol error</summary>
  EMcpToolException = class(EMcpException);

  /// <summary>A message longer than the transport accepts; the transport skipped it</summary>
  EMcpMessageTooLargeException = class(EMcpException);

  /// <summary>A message that is not valid UTF-8; the transport skipped it</summary>
  EMcpInvalidEncodingException = class(EMcpException);

  /// <summary>A JSON-RPC error with its code, answered as an error response</summary>
  EMcpProtocolException = class(EMcpException)
  strict private
    FCode: Integer;
  public
    /// <summary>Creates the exception with a JSON-RPC error code</summary>
    constructor Create(ACode: Integer; const AMessage: string);
    /// <summary>The JSON-RPC error code</summary>
    property Code: Integer read FCode;
  end;

  /// <summary>What the command line of the program asks for</summary>
  TMcpOptions = record
    /// <summary>The only folder the server writes to (and reads from)</summary>
    WorkspaceRoot: string;
    /// <summary>More folders the server may read but never write (the IWADs)</summary>
    ReadOnlyRoots: TArray<string>;
    /// <summary>True when the program has to print its usage and stop</summary>
    ShowHelp: Boolean;
  end;

implementation

{ EMcpProtocolException }

constructor EMcpProtocolException.Create(ACode: Integer; const AMessage: string);
begin
  inherited Create(AMessage);
  FCode := ACode;
end;

end.
