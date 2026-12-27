{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - JSON-RPC e metodi MCP (DUnitX)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.Server;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Transport.Intf,
  DelphiDoom.Mcp.ToolRegistry.Intf,
  DelphiDoom.Mcp.ToolRegistry,
  DelphiDoom.Mcp.Server.Intf,
  DelphiDoom.Mcp.Server,
  DelphiDoom.Tests.Mcp.FakeTransport,
  DelphiDoom.Tests.Mcp.FakeTool,
  DelphiDoom.Tests.Mcp.FakeContentTool;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpServer = class
  strict private
    FTools: IMcpToolRegistry;
    FEcho: TFakeMcpTool;
    FEchoRef: IInterface;
    function Server(const ATransport: IMcpTransport): IMcpServer;
    function Answer(const AMessage: string): TJSONObject;
    procedure AssertError(const AMessage: string; ACode: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRispondereAInitializeConLaVersioneChiesta;
    [Test]
    procedure DovrebbeRispondereConLUltimaVersioneSeQuellaChiestaESconosciuta;
    [Test]
    procedure DovrebbeDichiarareGliStrumentiEIlNome;
    [Test]
    procedure DovrebbeNonRispondereAUnaNotifica;
    [Test]
    procedure DovrebbeRispondereAPingConUnOggettoVuoto;
    [Test]
    procedure DovrebbeRestituireLIdStringaComEra;
    [Test]
    procedure DovrebbeElencareGliStrumentiConLoSchema;
    [Test]
    procedure DovrebbeChiamareLoStrumentoConGliArgomenti;
    [Test]
    procedure DovrebbeMandareLImmagineDiUnoStrumentoConContenuti;
    [Test]
    procedure DovrebbeDareIsErrorSeLoStrumentoFallisce;
    [Test]
    procedure DovrebbeDareErroreDiParametriPerUnoStrumentoSconosciuto;
    [Test]
    procedure DovrebbeDareErroreDiParametriSenzaNome;
    [Test]
    procedure DovrebbeDareErroreDiParametriSeArgumentsNonEUnOggetto;
    [Test]
    procedure DovrebbeDareParseErrorConIdNullo;
    [Test]
    procedure DovrebbeDareMetodoSconosciuto;
    [Test]
    procedure DovrebbeRifiutareUnBatch;
    [Test]
    procedure DovrebbeRifiutareUnaRichiestaSenzaJsonRpc;
    [Test]
    procedure DovrebbeRifiutareUnIdOggetto;
    [Test]
    procedure DovrebbeRispondereAOgniRichiestaFinoAllaFineDellInput;
    [Test]
    procedure DovrebbeContinuareDopoUnMessaggioTroppoLungo;
  end;

implementation

{ TTestMcpServer }

procedure TTestMcpServer.Setup;
begin
  FEcho := TFakeMcpTool.Create('echo', '{"ok":true}');
  FEchoRef := FEcho;
  FTools := TMcpToolRegistry.Create;
  FTools.Add(FEcho);
  FTools.Add(TFakeMcpTool.Create('broken', 'qualcosa e'' andato storto', True));
  FTools.Add(TFakeMcpContentTool.Create('picture', '{"frame":1}'));
end;

procedure TTestMcpServer.TearDown;
begin
  FTools := nil;
  FEchoRef := nil;
end;

function TTestMcpServer.Server(const ATransport: IMcpTransport): IMcpServer;
begin
  Result := TMcpServer.Create(ATransport, FTools);
end;

function TTestMcpServer.Answer(const AMessage: string): TJSONObject;
var
  LText: string;
begin
  LText := Server(TFakeMcpTransport.Create([])).HandleMessage(AMessage);
  Assert.AreNotEqual('', LText, 'nessuna risposta');
  Result := TJSONObject.ParseJSONValue(LText) as TJSONObject;
  Assert.IsNotNull(Result, LText);
end;

procedure TTestMcpServer.AssertError(const AMessage: string; ACode: Integer);
var
  LAnswer: TJSONObject;
begin
  LAnswer := Answer(AMessage);
  try
    Assert.IsNull(LAnswer.GetValue('result'));
    Assert.AreEqual(ACode, LAnswer.GetValue<Integer>('error.code'));
    Assert.AreEqual('2.0', LAnswer.GetValue<string>('jsonrpc'));
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpServer.DovrebbeRispondereAInitializeConLaVersioneChiesta;
var
  LAnswer: TJSONObject;
begin
  LAnswer := Answer('{"jsonrpc":"2.0","id":1,"method":"initialize","params":' +
    '{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"t","version":"1"}}}');
  try
    Assert.AreEqual(1, LAnswer.GetValue<Integer>('id'));
    Assert.AreEqual('2025-03-26', LAnswer.GetValue<string>('result.protocolVersion'));
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpServer.DovrebbeRispondereConLUltimaVersioneSeQuellaChiestaESconosciuta;
var
  LAnswer: TJSONObject;
begin
  LAnswer := Answer('{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"1999-01-01"}}');
  try
    Assert.AreEqual(MCP_LATEST_PROTOCOL_VERSION, LAnswer.GetValue<string>('result.protocolVersion'));
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpServer.DovrebbeDichiarareGliStrumentiEIlNome;
var
  LAnswer: TJSONObject;
begin
  LAnswer := Answer('{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}');
  try
    Assert.IsFalse(LAnswer.GetValue<Boolean>('result.capabilities.tools.listChanged'));
    Assert.AreEqual(MCP_SERVER_NAME, LAnswer.GetValue<string>('result.serverInfo.name'));
    Assert.AreEqual(MCP_SERVER_VERSION, LAnswer.GetValue<string>('result.serverInfo.version'));
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpServer.DovrebbeNonRispondereAUnaNotifica;
var
  LServer: IMcpServer;
begin
  LServer := Server(TFakeMcpTransport.Create([]));
  Assert.AreEqual('', LServer.HandleMessage('{"jsonrpc":"2.0","method":"notifications/initialized"}'));
  Assert.AreEqual('', LServer.HandleMessage('{"jsonrpc":"2.0","method":"metodo/che/non/esiste"}'));
  Assert.AreEqual('', LServer.HandleMessage('{"jsonrpc":"2.0","method":"notifications/cancelled","params":{"requestId":3}}'));
end;

procedure TTestMcpServer.DovrebbeRispondereAPingConUnOggettoVuoto;
var
  LAnswer: TJSONObject;
begin
  LAnswer := Answer('{"jsonrpc":"2.0","id":7,"method":"ping"}');
  try
    Assert.AreEqual(0, (LAnswer.GetValue('result') as TJSONObject).Count);
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpServer.DovrebbeRestituireLIdStringaComEra;
var
  LAnswer: TJSONObject;
begin
  LAnswer := Answer('{"jsonrpc":"2.0","id":"abc-1","method":"ping"}');
  try
    Assert.IsTrue(LAnswer.GetValue('id') is TJSONString);
    Assert.AreEqual('abc-1', LAnswer.GetValue<string>('id'));
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpServer.DovrebbeElencareGliStrumentiConLoSchema;
var
  LAnswer: TJSONObject;
  LTools: TJSONArray;
begin
  LAnswer := Answer('{"jsonrpc":"2.0","id":2,"method":"tools/list"}');
  try
    LTools := LAnswer.GetValue<TJSONArray>('result.tools');
    Assert.AreEqual(3, LTools.Count);
    Assert.AreEqual('echo', LTools.Items[0].GetValue<string>('name'));
    Assert.AreEqual('object', LTools.Items[0].GetValue<string>('inputSchema.type'));
    Assert.AreEqual('broken', LTools.Items[1].GetValue<string>('name'));
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpServer.DovrebbeChiamareLoStrumentoConGliArgomenti;
var
  LAnswer: TJSONObject;
  LContent: TJSONArray;
begin
  LAnswer := Answer('{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"echo","arguments":{"a":5}}}');
  try
    Assert.IsFalse(LAnswer.GetValue<Boolean>('result.isError'));
    LContent := LAnswer.GetValue<TJSONArray>('result.content');
    Assert.AreEqual(1, LContent.Count);
    Assert.AreEqual('text', LContent.Items[0].GetValue<string>('type'));
    Assert.AreEqual('{"ok":true}', LContent.Items[0].GetValue<string>('text'));
    Assert.AreEqual(1, FEcho.Calls);
    Assert.AreEqual('{"a":5}', FEcho.LastArguments);
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpServer.DovrebbeMandareLImmagineDiUnoStrumentoConContenuti;
var
  LAnswer: TJSONObject;
  LContent: TJSONArray;
begin
  LAnswer := Answer('{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"picture"}}');
  try
    Assert.IsFalse(LAnswer.GetValue<Boolean>('result.isError'));
    LContent := LAnswer.GetValue<TJSONArray>('result.content');
    Assert.AreEqual(2, LContent.Count);
    Assert.AreEqual('text', LContent.Items[0].GetValue<string>('type'));
    Assert.AreEqual('{"frame":1}', LContent.Items[0].GetValue<string>('text'));
    Assert.AreEqual('image', LContent.Items[1].GetValue<string>('type'));
    Assert.AreEqual('image/png', LContent.Items[1].GetValue<string>('mimeType'));
    // the bytes 1, 2, 3 in base64, without line breaks
    Assert.AreEqual('AQID', LContent.Items[1].GetValue<string>('data'));
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpServer.DovrebbeDareIsErrorSeLoStrumentoFallisce;
var
  LAnswer: TJSONObject;
begin
  LAnswer := Answer('{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"broken"}}');
  try
    Assert.IsNull(LAnswer.GetValue('error'));
    Assert.IsTrue(LAnswer.GetValue<Boolean>('result.isError'));
    Assert.AreEqual('qualcosa e'' andato storto',
      LAnswer.GetValue<TJSONArray>('result.content').Items[0].GetValue<string>('text'));
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpServer.DovrebbeDareErroreDiParametriPerUnoStrumentoSconosciuto;
begin
  AssertError('{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"manca"}}',
    JSONRPC_INVALID_PARAMS);
end;

procedure TTestMcpServer.DovrebbeDareErroreDiParametriSenzaNome;
begin
  AssertError('{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{}}', JSONRPC_INVALID_PARAMS);
  AssertError('{"jsonrpc":"2.0","id":5,"method":"tools/call"}', JSONRPC_INVALID_PARAMS);
  AssertError('{"jsonrpc":"2.0","id":5,"method":"tools/call","params":[1]}', JSONRPC_INVALID_PARAMS);
end;

procedure TTestMcpServer.DovrebbeDareErroreDiParametriSeArgumentsNonEUnOggetto;
begin
  AssertError('{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"echo","arguments":[1]}}',
    JSONRPC_INVALID_PARAMS);
  Assert.AreEqual(0, FEcho.Calls);
end;

procedure TTestMcpServer.DovrebbeDareParseErrorConIdNullo;
var
  LAnswer: TJSONObject;
begin
  LAnswer := Answer('{"jsonrpc":"2.0","id":1,"method":');
  try
    Assert.AreEqual(JSONRPC_PARSE_ERROR, LAnswer.GetValue<Integer>('error.code'));
    Assert.IsTrue(LAnswer.GetValue('id') is TJSONNull);
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpServer.DovrebbeDareMetodoSconosciuto;
begin
  AssertError('{"jsonrpc":"2.0","id":9,"method":"resources/list"}', JSONRPC_METHOD_NOT_FOUND);
end;

procedure TTestMcpServer.DovrebbeRifiutareUnBatch;
begin
  AssertError('[{"jsonrpc":"2.0","id":1,"method":"ping"}]', JSONRPC_INVALID_REQUEST);
end;

procedure TTestMcpServer.DovrebbeRifiutareUnaRichiestaSenzaJsonRpc;
begin
  AssertError('{"id":1,"method":"ping"}', JSONRPC_INVALID_REQUEST);
  AssertError('{"jsonrpc":"1.0","id":1,"method":"ping"}', JSONRPC_INVALID_REQUEST);
  AssertError('{"jsonrpc":"2.0","id":1}', JSONRPC_INVALID_REQUEST);
end;

procedure TTestMcpServer.DovrebbeRifiutareUnIdOggetto;
begin
  AssertError('{"jsonrpc":"2.0","id":{"a":1},"method":"ping"}', JSONRPC_INVALID_REQUEST);
  AssertError('{"jsonrpc":"2.0","id":null,"method":"ping"}', JSONRPC_INVALID_REQUEST);
end;

procedure TTestMcpServer.DovrebbeRispondereAOgniRichiestaFinoAllaFineDellInput;
var
  LTransport: TFakeMcpTransport;
  LTransportRef: IMcpTransport;
begin
  LTransport := TFakeMcpTransport.Create([
    '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}',
    '{"jsonrpc":"2.0","method":"notifications/initialized"}',
    '',
    '{"jsonrpc":"2.0","id":2,"method":"tools/list"}',
    '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"echo"}}']);
  LTransportRef := LTransport;
  Server(LTransportRef).Run;
  Assert.AreEqual(3, LTransport.Output.Count);
  Assert.Contains(LTransport.Output[0], '"id":1');
  Assert.Contains(LTransport.Output[1], '"id":2');
  Assert.Contains(LTransport.Output[2], '"id":3');
end;

procedure TTestMcpServer.DovrebbeContinuareDopoUnMessaggioTroppoLungo;
var
  LTransport: TFakeMcpTransport;
  LTransportRef: IMcpTransport;
begin
  LTransport := TFakeMcpTransport.Create([TFakeMcpTransport.TOO_LARGE,
    '{"jsonrpc":"2.0","id":2,"method":"ping"}']);
  LTransportRef := LTransport;
  Server(LTransportRef).Run;
  Assert.AreEqual(2, LTransport.Output.Count);
  Assert.Contains(LTransport.Output[0], IntToStr(JSONRPC_INVALID_REQUEST));
  Assert.Contains(LTransport.Output[1], '"id":2');
end;

end.
