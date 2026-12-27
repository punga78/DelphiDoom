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
  MCP_SERVER_VERSION = '0.5.0';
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
  /// <summary>Seconds game_run waits for the game when the call does not say</summary>
  MCP_DEFAULT_RUN_SECONDS = 60;
  /// <summary>Most seconds game_run waits for the game before it ends the process</summary>
  MCP_MAX_RUN_SECONDS = 600;
  /// <summary>Tics game_run plays when the call does not say (10 seconds of game)</summary>
  MCP_DEFAULT_RUN_TICS = 350;
  /// <summary>Most tics game_run plays (10 minutes of game)</summary>
  MCP_MAX_RUN_TICS = 21000;
  /// <summary>Most errors and warnings of the game game_run reports one by one (the totals are always given)</summary>
  MCP_MAX_RUN_MESSAGES = 100;
  /// <summary>Most steps of the script of the pilot a request gives</summary>
  MCP_MAX_SCRIPT_LINES = 1000;
  /// <summary>Most pictures of the steps "shot" given back in a result</summary>
  MCP_MAX_SHOT_IMAGES = 4;
  /// <summary>Most topics docs_search gives back when the call does not say</summary>
  MCP_DEFAULT_DOC_RESULTS = 3;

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

  /// <summary>A picture of the result of a tool: the bytes of the file and their MIME type</summary>
  TMcpImageContent = record
    /// <summary>image/png</summary>
    MimeType: string;
    /// <summary>The bytes of the file (the server sends them in base64)</summary>
    Data: TBytes;
  end;

  /// <summary>The result of a tool with pictures (IMcpContentTool): the text first, then the pictures</summary>
  TMcpToolContent = record
    /// <summary>The text of the result (JSON for the tools of the server)</summary>
    Text: string;
    /// <summary>The pictures after the text; none is allowed</summary>
    Images: TArray<TMcpImageContent>;
  end;

  /// <summary>An executable of a game that game_run may start, given by the command line of the server</summary>
  TMcpGameExecutable = record
    /// <summary>doom, heretic, hexen or strife</summary>
    Game: string;
    /// <summary>Full path of the executable (Doom32.exe, ...)</summary>
    Path: string;
  end;

  /// <summary>What the command line of the program asks for</summary>
  TMcpOptions = record
    /// <summary>The only folder the server writes to (and reads from)</summary>
    WorkspaceRoot: string;
    /// <summary>More folders the server may read but never write (the IWADs)</summary>
    ReadOnlyRoots: TArray<string>;
    /// <summary>The executables game_run may start, at most one for each game</summary>
    Games: TArray<TMcpGameExecutable>;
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
