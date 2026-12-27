{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - JSON-RPC 2.0 dispatcher of the MCP methods         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Server;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Transport.Intf,
  DelphiDoom.Mcp.Tool.Intf,
  DelphiDoom.Mcp.ContentTool.Intf,
  DelphiDoom.Mcp.ToolRegistry.Intf,
  DelphiDoom.Mcp.Server.Intf;

type
  /// <summary>
  ///   The MCP server: initialize, ping, tools/list and tools/call over JSON-RPC 2.0. It knows
  ///   only the transport and the tools it receives; an error of a tool is a result with
  ///   isError, never an error response, and no answer goes to a notification
  /// </summary>
  TMcpServer = class(TInterfacedObject, IMcpServer)
  strict private
    FTransport: IMcpTransport;
    FTools: IMcpToolRegistry;
    function ReadNext(out AMessage: string): Boolean;
    function DispatchMethod(const AMethod: string; AParams: TJSONValue): TJSONObject;
    function Initialize(AParams: TJSONObject): TJSONObject;
    function ListTools: TJSONObject;
    function CallTool(AParams: TJSONObject): TJSONObject;
    class function ParamsObject(AParams: TJSONValue): TJSONObject; static;
    class function ToolResult(const AText: string; AIsError: Boolean): TJSONObject; static;
    class function ContentResult(const AContent: TMcpToolContent): TJSONObject; static;
    class function SuccessResponse(AId: TJSONValue; AResult: TJSONObject): string; static;
    class function ErrorResponse(AId: TJSONValue; ACode: Integer; const AMessage: string): string; static;
  public
    /// <summary>ATransport carries the messages, ATools are the tools offered</summary>
    constructor Create(const ATransport: IMcpTransport; const ATools: IMcpToolRegistry);
    /// <summary>The answer to one message; empty for a notification</summary>
    function HandleMessage(const AMessage: string): string;
    /// <summary>Answers until the transport says the input has ended</summary>
    procedure Run;
  end;

implementation

uses
  DelphiDoom.Mcp.LumpData;

const
  JSONRPC_VERSION = '2.0';
  LUMP_DATA_BASE64 = 'base64';
  // the protocol revisions the server answers with as they are; any other gets the latest
  SUPPORTED_PROTOCOL_VERSIONS: array[0..2] of string = ('2025-06-18', '2025-03-26', '2024-11-05');

resourcestring
  SNoTransport = 'The server needs a transport and a list of tools';
  SParseError = 'Parse error: the message is not JSON';
  SInvalidRequest = 'Invalid request: a JSON-RPC 2.0 request object is expected';
  SInvalidId = 'Invalid request: the id must be a string or a number';
  SMethodNotFound = 'Method not found: %s';
  SParamsNotObject = 'Invalid params: params must be an object';
  SToolNameMissing = 'Invalid params: the name of the tool is missing';
  SArgumentsNotObject = 'Invalid params: arguments must be an object';
  SUnknownTool = 'Unknown tool: %s';
  SInternalError = 'Internal error: %s';
  SInstructions = 'Tools over the WAD library of DelphiDoom. Every path is relative to the ' +
    'workspace folder given to the server; files are written only there. Read-only folders ' +
    '(IWADs) may be read with an absolute path.';

{ TMcpServer }

constructor TMcpServer.Create(const ATransport: IMcpTransport; const ATools: IMcpToolRegistry);
begin
  inherited Create;
  if not Assigned(ATransport) or not Assigned(ATools) then
    raise EMcpException.Create(SNoTransport);
  FTransport := ATransport;
  FTools := ATools;
end;

class function TMcpServer.ParamsObject(AParams: TJSONValue): TJSONObject;
begin
  if not Assigned(AParams) or (AParams is TJSONNull) then
    Exit(nil);
  if not (AParams is TJSONObject) then
    raise EMcpProtocolException.Create(JSONRPC_INVALID_PARAMS, SParamsNotObject);
  Result := TJSONObject(AParams);
end;

class function TMcpServer.ToolResult(const AText: string; AIsError: Boolean): TJSONObject;
var
  LContent: TJSONArray;
  LItem: TJSONObject;
begin
  Result := TJSONObject.Create;
  LContent := TJSONArray.Create;
  Result.AddPair('content', LContent);
  LItem := TJSONObject.Create;
  LContent.AddElement(LItem);
  LItem.AddPair('type', 'text');
  LItem.AddPair('text', AText);
  Result.AddPair('isError', TJSONBool.Create(AIsError));
end;

class function TMcpServer.ContentResult(const AContent: TMcpToolContent): TJSONObject;
var
  LContent: TJSONArray;
  LItem: TJSONObject;
  LImage: TMcpImageContent;
begin
  Result := ToolResult(AContent.Text, False);
  LContent := Result.GetValue<TJSONArray>('content');
  for LImage in AContent.Images do
  begin
    LItem := TJSONObject.Create;
    LContent.AddElement(LItem);
    LItem.AddPair('type', 'image');
    LItem.AddPair('data', TMcpLumpData.Encode(LImage.Data, LUMP_DATA_BASE64));
    LItem.AddPair('mimeType', LImage.MimeType);
  end;
end;

class function TMcpServer.SuccessResponse(AId: TJSONValue; AResult: TJSONObject): string;
var
  LResponse: TJSONObject;
begin
  LResponse := TJSONObject.Create;
  try
    LResponse.AddPair('jsonrpc', JSONRPC_VERSION);
    LResponse.AddPair('id', TJSONValue(AId.Clone));
    LResponse.AddPair('result', AResult);
    Result := LResponse.ToJSON;
  finally
    LResponse.Free;
  end;
end;

class function TMcpServer.ErrorResponse(AId: TJSONValue; ACode: Integer; const AMessage: string): string;
var
  LResponse: TJSONObject;
  LError: TJSONObject;
begin
  LResponse := TJSONObject.Create;
  try
    LResponse.AddPair('jsonrpc', JSONRPC_VERSION);
    if Assigned(AId) then
      LResponse.AddPair('id', TJSONValue(AId.Clone))
    else
      LResponse.AddPair('id', TJSONNull.Create);
    LError := TJSONObject.Create;
    LResponse.AddPair('error', LError);
    LError.AddPair('code', TJSONNumber.Create(ACode));
    LError.AddPair('message', AMessage);
    Result := LResponse.ToJSON;
  finally
    LResponse.Free;
  end;
end;

function TMcpServer.Initialize(AParams: TJSONObject): TJSONObject;
var
  LRequested: string;
  LVersion: string;
  LCandidate: string;
  LCapabilities: TJSONObject;
  LToolsCapability: TJSONObject;
  LInfo: TJSONObject;
begin
  LVersion := MCP_LATEST_PROTOCOL_VERSION;
  if Assigned(AParams) and AParams.TryGetValue<string>('protocolVersion', LRequested) then
    for LCandidate in SUPPORTED_PROTOCOL_VERSIONS do
      if LCandidate = LRequested then
        LVersion := LRequested;

  Result := TJSONObject.Create;
  Result.AddPair('protocolVersion', LVersion);
  LCapabilities := TJSONObject.Create;
  Result.AddPair('capabilities', LCapabilities);
  LToolsCapability := TJSONObject.Create;
  LCapabilities.AddPair('tools', LToolsCapability);
  LToolsCapability.AddPair('listChanged', TJSONBool.Create(False));
  LInfo := TJSONObject.Create;
  Result.AddPair('serverInfo', LInfo);
  LInfo.AddPair('name', MCP_SERVER_NAME);
  LInfo.AddPair('version', MCP_SERVER_VERSION);
  Result.AddPair('instructions', SInstructions);
end;

function TMcpServer.ListTools: TJSONObject;
var
  LTools: TJSONArray;
  LTool: IMcpTool;
  LItem: TJSONObject;
  LSchema: TJSONValue;
  LIndex: Integer;
begin
  Result := TJSONObject.Create;
  try
    LTools := TJSONArray.Create;
    Result.AddPair('tools', LTools);
    for LIndex := 0 to FTools.Count - 1 do
    begin
      LTool := FTools.Tools[LIndex];
      LItem := TJSONObject.Create;
      LTools.AddElement(LItem);
      LItem.AddPair('name', LTool.GetName);
      LItem.AddPair('description', LTool.GetDescription);
      LSchema := TJSONObject.ParseJSONValue(LTool.GetInputSchema);
      if not Assigned(LSchema) then
        raise EMcpProtocolException.Create(JSONRPC_INTERNAL_ERROR,
          Format(SInternalError, [LTool.GetName]));
      LItem.AddPair('inputSchema', LSchema);
    end;
  except
    Result.Free;
    raise;
  end;
end;

function TMcpServer.CallTool(AParams: TJSONObject): TJSONObject;
var
  LName: string;
  LTool: IMcpTool;
  LContentTool: IMcpContentTool;
  LArgumentsValue: TJSONValue;
  LArguments: TJSONObject;
begin
  if not Assigned(AParams) or not AParams.TryGetValue<string>('name', LName) then
    raise EMcpProtocolException.Create(JSONRPC_INVALID_PARAMS, SToolNameMissing);
  LTool := FTools.Find(LName);
  if not Assigned(LTool) then
    raise EMcpProtocolException.Create(JSONRPC_INVALID_PARAMS, Format(SUnknownTool, [LName]));
  LArguments := nil;
  LArgumentsValue := AParams.GetValue('arguments');
  if Assigned(LArgumentsValue) and not (LArgumentsValue is TJSONNull) then
  begin
    if not (LArgumentsValue is TJSONObject) then
      raise EMcpProtocolException.Create(JSONRPC_INVALID_PARAMS, SArgumentsNotObject);
    LArguments := TJSONObject(LArgumentsValue);
  end;
  try
    // a tool with pictures answers with them; the others with their text only
    if Supports(LTool, IMcpContentTool, LContentTool) then
      Result := ContentResult(LContentTool.ExecuteContent(LArguments))
    else
      Result := ToolResult(LTool.Execute(LArguments), False);
  except
    // every failure of a tool goes back to the model, which can correct the call
    on E: Exception do
      Result := ToolResult(E.Message, True);
  end;
end;

function TMcpServer.DispatchMethod(const AMethod: string; AParams: TJSONValue): TJSONObject;
begin
  if AMethod = 'initialize' then
    Result := Initialize(ParamsObject(AParams))
  else if AMethod = 'ping' then
    Result := TJSONObject.Create
  else if AMethod = 'tools/list' then
    Result := ListTools
  else if AMethod = 'tools/call' then
    Result := CallTool(ParamsObject(AParams))
  else
    raise EMcpProtocolException.Create(JSONRPC_METHOD_NOT_FOUND, Format(SMethodNotFound, [AMethod]));
end;

function TMcpServer.HandleMessage(const AMessage: string): string;
var
  LValue: TJSONValue;
  LRequest: TJSONObject;
  LId: TJSONValue;
  LMethod: string;
  LVersion: string;
  LResult: TJSONObject;
begin
  LValue := TJSONObject.ParseJSONValue(AMessage);
  if not Assigned(LValue) then
    Exit(ErrorResponse(nil, JSONRPC_PARSE_ERROR, SParseError));
  try
    // batches (arrays) are not part of MCP since the revision 2025-06-18
    if not (LValue is TJSONObject) then
      Exit(ErrorResponse(nil, JSONRPC_INVALID_REQUEST, SInvalidRequest));
    LRequest := TJSONObject(LValue);
    LId := LRequest.GetValue('id');
    if not Assigned(LId) then
      // a notification (or an answer to a request the server never sends): no answer
      Exit('');
    if not (LId is TJSONString) and not (LId is TJSONNumber) then
      Exit(ErrorResponse(nil, JSONRPC_INVALID_REQUEST, SInvalidId));
    if not LRequest.TryGetValue<string>('jsonrpc', LVersion) or (LVersion <> JSONRPC_VERSION) or
       not LRequest.TryGetValue<string>('method', LMethod) then
      Exit(ErrorResponse(LId, JSONRPC_INVALID_REQUEST, SInvalidRequest));
    try
      LResult := DispatchMethod(LMethod, LRequest.GetValue('params'));
    except
      on E: EMcpProtocolException do
        Exit(ErrorResponse(LId, E.Code, E.Message));
      // the server keeps running: the client gets the error of this request only
      on E: Exception do
        Exit(ErrorResponse(LId, JSONRPC_INTERNAL_ERROR, Format(SInternalError, [E.Message])));
    end;
    Result := SuccessResponse(LId, LResult);
  finally
    LValue.Free;
  end;
end;

function TMcpServer.ReadNext(out AMessage: string): Boolean;
begin
  try
    Result := FTransport.ReadMessage(AMessage);
  except
    on E: EMcpMessageTooLargeException do
    begin
      // the transport has skipped the message: the client hears of it, the server goes on
      FTransport.WriteMessage(ErrorResponse(nil, JSONRPC_INVALID_REQUEST, E.Message));
      AMessage := '';
      Result := True;
    end;
    on E: EMcpInvalidEncodingException do
    begin
      FTransport.WriteMessage(ErrorResponse(nil, JSONRPC_PARSE_ERROR, E.Message));
      AMessage := '';
      Result := True;
    end;
  end;
end;

procedure TMcpServer.Run;
var
  LMessage: string;
  LAnswer: string;
begin
  while ReadNext(LMessage) do
  begin
    if Trim(LMessage) = '' then
      Continue;
    LAnswer := HandleMessage(LMessage);
    if LAnswer <> '' then
      FTransport.WriteMessage(LAnswer);
  end;
end;

end.
