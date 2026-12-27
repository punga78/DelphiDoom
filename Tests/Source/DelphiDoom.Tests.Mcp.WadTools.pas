{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - strumenti sui WAD (DUnitX)                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.WadTools;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.IOUtils,
  System.JSON,
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.ToolRegistry.Intf,
  DelphiDoom.Mcp.Server.Intf,
  DelphiDoom.Tests.Mcp.MapBuilder;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpWadTools = class
  strict private
    FBase: string;
    FRoot: string;
    FReadOnly: string;
    FTools: IMcpToolRegistry;
    function Call(const ATool, AArguments: string): TJSONObject;
    function CallThroughServer(const ATool, AArguments: string; out AIsError: Boolean): string;
    procedure WriteMapWad(const AFullPath: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeOffrireIDiciottoStrumenti;
    [Test]
    procedure DovrebbeCreareUnWadEPoiElencarneILump;
    [Test]
    procedure DovrebbeLeggereUnLumpInTestoHexEBase64;
    [Test]
    procedure DovrebbeLeggereUnPezzoDiUnLump;
    [Test]
    procedure DovrebbeDescrivereUnWadConLeSueMappe;
    [Test]
    procedure DovrebbeRifiutareDiCreareFuoriDallaCartella;
    [Test]
    procedure DovrebbeRifiutareDiSovrascrivereSenzaPermesso;
    [Test]
    procedure DovrebbeSovrascrivereConOverwrite;
    [Test]
    procedure DovrebbeRifiutareUnNomeDiLumpTroppoLungo;
    [Test]
    procedure DovrebbeSostituireUnLumpNelloStessoFile;
    [Test]
    procedure DovrebbeAggiungereEInserireUnLump;
    [Test]
    procedure DovrebbeTenereIwadModificandoUnIwad;
    [Test]
    procedure DovrebbeControllareUnaMappaDelWad;
    [Test]
    procedure DovrebbeLeggereMaNonScrivereNellaCartellaDiSolaLettura;
    [Test]
    procedure DovrebbeElencareAPagine;
  end;

implementation

uses
  DelphiDoom.Wad.Types,
  DelphiDoom.Mcp.Factory,
  DelphiDoom.Mcp.Server,
  DelphiDoom.Tests.Mcp.FakeTransport;

{ TTestMcpWadTools }

procedure TTestMcpWadTools.Setup;
var
  LOptions: TMcpOptions;
begin
  FBase := TPath.Combine(TPath.GetTempPath, 'mcp-tools-' + TGUID.NewGuid.ToString);
  FRoot := TPath.Combine(FBase, 'work');
  FReadOnly := TPath.Combine(FBase, 'iwad');
  TDirectory.CreateDirectory(FRoot);
  TDirectory.CreateDirectory(FReadOnly);
  LOptions := Default(TMcpOptions);
  LOptions.WorkspaceRoot := FRoot;
  LOptions.ReadOnlyRoots := [FReadOnly];
  FTools := TMcpFactory.CreateTools(TMcpFactory.CreateWorkspace(LOptions), TMcpFactory.CreateWadLibrary);
end;

procedure TTestMcpWadTools.TearDown;
begin
  FTools := nil;
  TDirectory.Delete(FBase, True);
end;

function TTestMcpWadTools.Call(const ATool, AArguments: string): TJSONObject;
var
  LArguments: TJSONObject;
begin
  LArguments := TJSONObject.ParseJSONValue(AArguments) as TJSONObject;
  try
    Result := TJSONObject.ParseJSONValue(FTools.Find(ATool).Execute(LArguments)) as TJSONObject;
  finally
    LArguments.Free;
  end;
end;

function TTestMcpWadTools.CallThroughServer(const ATool, AArguments: string; out AIsError: Boolean): string;
var
  LServer: IMcpServer;
  LAnswer: TJSONObject;
begin
  LServer := TMcpServer.Create(TFakeMcpTransport.Create([]), FTools);
  LAnswer := TJSONObject.ParseJSONValue(LServer.HandleMessage(
    '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"' + ATool + '","arguments":' +
    AArguments + '}}')) as TJSONObject;
  try
    AIsError := LAnswer.GetValue<Boolean>('result.isError');
    Result := LAnswer.GetValue<TJSONArray>('result.content').Items[0].GetValue<string>('text');
  finally
    LAnswer.Free;
  end;
end;

procedure TTestMcpWadTools.WriteMapWad(const AFullPath: string);
var
  LMap: TMcpTestMap;
begin
  LMap := TMcpTestMap.Create;
  try
    TFile.WriteAllBytes(AFullPath, LMap.ToBytes('MAP01'));
  finally
    LMap.Free;
  end;
end;

procedure TTestMcpWadTools.DovrebbeOffrireIDiciottoStrumenti;
begin
  Assert.AreEqual(18, FTools.Count);
  Assert.IsNotNull(FTools.Find('wad_info'));
  Assert.IsNotNull(FTools.Find('wad_list_lumps'));
  Assert.IsNotNull(FTools.Find('wad_read_lump'));
  Assert.IsNotNull(FTools.Find('wad_create'));
  Assert.IsNotNull(FTools.Find('wad_put_lump'));
  Assert.IsNotNull(FTools.Find('level_check'));
  Assert.IsNotNull(FTools.Find('wad_remove_lump'));
  Assert.IsNotNull(FTools.Find('wad_rename_lump'));
  Assert.IsNotNull(FTools.Find('wad_move_lump'));
  Assert.IsNotNull(FTools.Find('level_create'));
  Assert.IsNotNull(FTools.Find('level_edit'));
end;

procedure TTestMcpWadTools.DovrebbeCreareUnWadEPoiElencarneILump;
var
  LResult: TJSONObject;
  LLumps: TJSONArray;
begin
  LResult := Call('wad_create', '{"path":"mio/prova.wad","lumps":[{"name":"MAP01"},' +
    '{"name":"mapinfo","text":"map MAP01 \"Prova\""},{"name":"DATI","hex":"00ff10"}]}');
  try
    Assert.AreEqual('mio\prova.wad', LResult.GetValue<string>('path'));
    Assert.AreEqual(3, LResult.GetValue<Integer>('lumpCount'));
    Assert.AreEqual('PWAD', LResult.GetValue<string>('type'));
  finally
    LResult.Free;
  end;
  Assert.IsTrue(TFile.Exists(TPath.Combine(FRoot, 'mio\prova.wad')));

  LResult := Call('wad_list_lumps', '{"path":"mio\\prova.wad"}');
  try
    LLumps := LResult.GetValue<TJSONArray>('lumps');
    Assert.AreEqual(3, LResult.GetValue<Integer>('total'));
    Assert.AreEqual('MAP01', LLumps.Items[0].GetValue<string>('name'));
    Assert.AreEqual(0, LLumps.Items[0].GetValue<Integer>('size'));
    Assert.AreEqual('MAPINFO', LLumps.Items[1].GetValue<string>('name'));
    Assert.AreEqual(3, LLumps.Items[2].GetValue<Integer>('size'));
    Assert.IsFalse(LResult.GetValue<Boolean>('more'));
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpWadTools.DovrebbeLeggereUnLumpInTestoHexEBase64;
var
  LResult: TJSONObject;
begin
  Call('wad_create', '{"path":"a.wad","lumps":[{"name":"TESTO","text":"Ciao\u00e8"},' +
    '{"name":"TESTO","base64":"AAEC/w=="}]}').Free;

  LResult := Call('wad_read_lump', '{"path":"a.wad","index":0,"format":"text"}');
  try
    Assert.AreEqual('Ciao' + #$00E8, LResult.GetValue<string>('data'));
    Assert.AreEqual(5, LResult.GetValue<Integer>('size'));
  finally
    LResult.Free;
  end;
  // per nome vince l'ultimo lump, come nel motore
  LResult := Call('wad_read_lump', '{"path":"a.wad","name":"testo"}');
  try
    Assert.AreEqual(1, LResult.GetValue<Integer>('index'));
    Assert.AreEqual('hex', LResult.GetValue<string>('format'));
    Assert.AreEqual('000102FF', LResult.GetValue<string>('data'));
  finally
    LResult.Free;
  end;
  LResult := Call('wad_read_lump', '{"path":"a.wad","index":1,"format":"base64"}');
  try
    Assert.AreEqual('AAEC/w==', LResult.GetValue<string>('data'));
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpWadTools.DovrebbeLeggereUnPezzoDiUnLump;
var
  LResult: TJSONObject;
begin
  Call('wad_create', '{"path":"a.wad","lumps":[{"name":"X","text":"0123456789"}]}').Free;
  LResult := Call('wad_read_lump', '{"path":"a.wad","name":"X","format":"text","offset":2,"length":3}');
  try
    Assert.AreEqual('234', LResult.GetValue<string>('data'));
    Assert.IsTrue(LResult.GetValue<Boolean>('truncated'));
  finally
    LResult.Free;
  end;
  LResult := Call('wad_read_lump', '{"path":"a.wad","name":"X","format":"text","offset":8,"length":100}');
  try
    Assert.AreEqual('89', LResult.GetValue<string>('data'));
    Assert.IsFalse(LResult.GetValue<Boolean>('truncated'));
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpWadTools.DovrebbeDescrivereUnWadConLeSueMappe;
var
  LResult: TJSONObject;
begin
  WriteMapWad(TPath.Combine(FRoot, 'mappa.wad'));
  LResult := Call('wad_info', '{"path":"mappa.wad"}');
  try
    Assert.AreEqual('wad', LResult.GetValue<string>('container'));
    Assert.AreEqual(9, LResult.GetValue<Integer>('lumpCount'));
    Assert.AreEqual(1, LResult.GetValue<TJSONArray>('maps').Count);
    Assert.AreEqual('MAP01', LResult.GetValue<TJSONArray>('maps').Items[0].Value);
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpWadTools.DovrebbeRifiutareDiCreareFuoriDallaCartella;
var
  LIsError: Boolean;
  LText: string;
begin
  LText := CallThroughServer('wad_create', '{"path":"..\\fuori.wad"}', LIsError);
  Assert.IsTrue(LIsError);
  Assert.Contains(LText, 'outside');
  Assert.IsFalse(TFile.Exists(TPath.Combine(FBase, 'fuori.wad')));
  CallThroughServer('wad_create', '{"path":"' + StringReplace(TPath.Combine(FBase, 'fuori.wad'), '\',
    '\\', [rfReplaceAll]) + '"}', LIsError);
  Assert.IsTrue(LIsError);
  Assert.IsFalse(TFile.Exists(TPath.Combine(FBase, 'fuori.wad')));
end;

procedure TTestMcpWadTools.DovrebbeRifiutareDiSovrascrivereSenzaPermesso;
var
  LIsError: Boolean;
  LText: string;
begin
  TFile.WriteAllText(TPath.Combine(FRoot, 'c.wad'), 'non toccare');
  LText := CallThroughServer('wad_create', '{"path":"c.wad"}', LIsError);
  Assert.IsTrue(LIsError);
  Assert.Contains(LText, 'overwrite');
  Assert.AreEqual('non toccare', TFile.ReadAllText(TPath.Combine(FRoot, 'c.wad')));
end;

procedure TTestMcpWadTools.DovrebbeSovrascrivereConOverwrite;
var
  LResult: TJSONObject;
begin
  TFile.WriteAllText(TPath.Combine(FRoot, 'c.wad'), 'vecchio');
  LResult := Call('wad_create', '{"path":"c.wad","overwrite":true,"type":"IWAD"}');
  try
    Assert.AreEqual('IWAD', LResult.GetValue<string>('type'));
    Assert.AreEqual(Int64(WAD_HEADER_SIZE), TFile.GetSize(TPath.Combine(FRoot, 'c.wad')));
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpWadTools.DovrebbeRifiutareUnNomeDiLumpTroppoLungo;
var
  LIsError: Boolean;
begin
  CallThroughServer('wad_create', '{"path":"d.wad","lumps":[{"name":"NOVECARAT"}]}', LIsError);
  Assert.IsTrue(LIsError);
  Assert.IsFalse(TFile.Exists(TPath.Combine(FRoot, 'd.wad')));
end;

procedure TTestMcpWadTools.DovrebbeSostituireUnLumpNelloStessoFile;
var
  LResult: TJSONObject;
begin
  Call('wad_create', '{"path":"e.wad","lumps":[{"name":"A","text":"uno"},{"name":"B","text":"due"}]}').Free;
  // il WAD viene letto e riscritto nello stesso percorso
  LResult := Call('wad_put_lump', '{"path":"e.wad","name":"a","text":"sostituito"}');
  try
    Assert.AreEqual('replaced', LResult.GetValue<string>('action'));
    Assert.AreEqual(0, LResult.GetValue<Integer>('index'));
    Assert.AreEqual(2, LResult.GetValue<Integer>('lumpCount'));
  finally
    LResult.Free;
  end;
  LResult := Call('wad_read_lump', '{"path":"e.wad","name":"A","format":"text"}');
  try
    Assert.AreEqual('sostituito', LResult.GetValue<string>('data'));
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpWadTools.DovrebbeAggiungereEInserireUnLump;
var
  LResult: TJSONObject;
  LLumps: TJSONArray;
begin
  Call('wad_create', '{"path":"f.wad","lumps":[{"name":"A"}]}').Free;
  Call('wad_put_lump', '{"path":"f.wad","name":"Z","hex":"01"}').Free;
  Call('wad_put_lump', '{"path":"f.wad","name":"M","index":1}').Free;
  LResult := Call('wad_list_lumps', '{"path":"f.wad"}');
  try
    LLumps := LResult.GetValue<TJSONArray>('lumps');
    Assert.AreEqual(3, LLumps.Count);
    Assert.AreEqual('A', LLumps.Items[0].GetValue<string>('name'));
    Assert.AreEqual('M', LLumps.Items[1].GetValue<string>('name'));
    Assert.AreEqual('Z', LLumps.Items[2].GetValue<string>('name'));
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpWadTools.DovrebbeTenereIwadModificandoUnIwad;
var
  LBytes: TBytes;
begin
  Call('wad_create', '{"path":"g.wad","type":"IWAD"}').Free;
  Call('wad_put_lump', '{"path":"g.wad","name":"X","text":"x"}').Free;
  LBytes := TFile.ReadAllBytes(TPath.Combine(FRoot, 'g.wad'));
  Assert.AreEqual(Ord('I'), Integer(LBytes[0]));
end;

procedure TTestMcpWadTools.DovrebbeControllareUnaMappaDelWad;
var
  LResult: TJSONObject;
begin
  WriteMapWad(TPath.Combine(FRoot, 'mappa.wad'));
  LResult := Call('level_check', '{"path":"mappa.wad","map":"map01"}');
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('valid'));
    Assert.AreEqual('doom', LResult.GetValue<string>('format'));
    Assert.AreEqual(4, LResult.GetValue<Integer>('counts.linedefs'));
    Assert.AreEqual(0, LResult.GetValue<TJSONArray>('issues').Count);
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpWadTools.DovrebbeLeggereMaNonScrivereNellaCartellaDiSolaLettura;
var
  LIwad: string;
  LJsonPath: string;
  LResult: TJSONObject;
  LIsError: Boolean;
  LBefore: TBytes;
begin
  LIwad := TPath.Combine(FReadOnly, 'iwad.wad');
  WriteMapWad(LIwad);
  LBefore := TFile.ReadAllBytes(LIwad);
  LJsonPath := StringReplace(LIwad, '\', '\\', [rfReplaceAll]);
  LResult := Call('wad_info', '{"path":"' + LJsonPath + '"}');
  try
    Assert.AreEqual(LIwad, LResult.GetValue<string>('path'));
  finally
    LResult.Free;
  end;
  CallThroughServer('wad_put_lump', '{"path":"' + LJsonPath + '","name":"X"}', LIsError);
  Assert.IsTrue(LIsError);
  CallThroughServer('wad_create', '{"path":"' + LJsonPath + '","overwrite":true}', LIsError);
  Assert.IsTrue(LIsError);
  Assert.AreEqual(Length(LBefore), Length(TFile.ReadAllBytes(LIwad)));
end;

procedure TTestMcpWadTools.DovrebbeElencareAPagine;
var
  LResult: TJSONObject;
begin
  Call('wad_create', '{"path":"h.wad","lumps":[{"name":"A"},{"name":"B"},{"name":"C"}]}').Free;
  LResult := Call('wad_list_lumps', '{"path":"h.wad","offset":1,"limit":1}');
  try
    Assert.AreEqual(1, LResult.GetValue<TJSONArray>('lumps').Count);
    Assert.AreEqual('B', LResult.GetValue<TJSONArray>('lumps').Items[0].GetValue<string>('name'));
    Assert.AreEqual(1, LResult.GetValue<TJSONArray>('lumps').Items[0].GetValue<Integer>('index'));
    Assert.IsTrue(LResult.GetValue<Boolean>('more'));
  finally
    LResult.Free;
  end;
end;

end.
