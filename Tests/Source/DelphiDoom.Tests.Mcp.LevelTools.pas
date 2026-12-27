{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - level_create e level_edit (DUnitX)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LevelTools;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.IOUtils,
  System.JSON,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.ToolRegistry.Intf,
  DelphiDoom.Mcp.Workspace.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLevelTools = class
  strict private
    FBase: string;
    FRoot: string;
    FWorkspace: IMcpWorkspace;
    FTools: IMcpToolRegistry;
    function Call(const ATool, AArguments: string): TJSONObject;
    function CallError(const ATool, AArguments: string): string;
    function CreateArguments(const APath, AMap, ADescription: string; const AExtra: string = ''): string;
    class function Fnv1a(const ABytes: TBytes): Cardinal; static;
    class function Codes(const AResult: TJSONObject): string; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCreareUnaStanzaCheIlControlloPassa;
    [Test]
    procedure DovrebbeCreareTreStanzeConPortaEUscitaRaggiungibili;
    [Test]
    procedure DovrebbeCreareUnaMappaHexenCheIlControlloPassa;
    [Test]
    procedure DovrebbeDareGliStessiByteDueVolte;
    [Test]
    procedure DovrebbeDareIByteDelGolden;
    [Test]
    procedure DovrebbeRifiutareUnFileEsistenteSenzaUpdate;
    [Test]
    procedure DovrebbeAggiungereESostituireUnaMappaConUpdate;
    [Test]
    procedure DovrebbeScrivereSenzaNodiGlSeNonChiesti;
    [Test]
    procedure DovrebbeRifiutareDiCreareFuoriDallaCartella;
    [Test]
    procedure DovrebbeRifiutareUnNomeDiMappaSbagliato;
    [Test]
    procedure DovrebbeModificareUnaMappaERifareINodi;
    [Test]
    procedure DovrebbeSpostareUnVerticeConLevelEdit;
    [Test]
    procedure DovrebbeRifiutareLevelEditSenzaLaMappa;
    [Test]
    procedure DovrebbeInstallareILumpDelCostruttoreFinto;
    [Test]
    procedure DovrebbeNonScrivereNullaSeINodiFalliscono;
  end;

implementation

uses
  DelphiDoom.Wad.Intf,
  DelphiDoom.Wad.Factory,
  DelphiDoom.Blockmap.Factory,
  DelphiDoom.Mcp.Factory,
  DelphiDoom.Mcp.WadLibrary,
  DelphiDoom.Mcp.Tool.Intf,
  DelphiDoom.Mcp.NodeBuilder.Intf,
  DelphiDoom.Mcp.Tools.LevelCreate,
  DelphiDoom.Tests.Mcp.Levels,
  DelphiDoom.Tests.Mcp.FakeNodeBuilder;

const
  HEXEN_ROOM = '{"game":"hexen","defaults":{"wall":"FOREST01","floorTexture":"F_010","ceilingTexture":"F_011"},' +
    '"sectors":[{"points":[[0,0],[0,256],[256,256],[256,0]]}],' +
    '"lines":[{"from":[0,0],"to":[0,256],"special":74,"args":[2],"activation":"cross"}],' +
    '"things":[{"type":1,"x":128,"y":128}]}';
  // l'impronta FNV-1a del WAD di TEST_THREE_ROOMS come lo scrive questa versione (glBSP 2.24, TIME "DDMcp")
  THREE_ROOMS_GOLDEN = Cardinal($BD88445E);

{ TTestMcpLevelTools }

procedure TTestMcpLevelTools.Setup;
var
  LOptions: TMcpOptions;
begin
  FBase := TPath.Combine(TPath.GetTempPath, 'mcp-levels-' + TGUID.NewGuid.ToString);
  FRoot := TPath.Combine(FBase, 'work');
  TDirectory.CreateDirectory(FRoot);
  LOptions := Default(TMcpOptions);
  LOptions.WorkspaceRoot := FRoot;
  FWorkspace := TMcpFactory.CreateWorkspace(LOptions);
  FTools := TMcpFactory.CreateTools(FWorkspace, TMcpFactory.CreateWadLibrary);
end;

procedure TTestMcpLevelTools.TearDown;
begin
  FTools := nil;
  FWorkspace := nil;
  TDirectory.Delete(FBase, True);
end;

function TTestMcpLevelTools.Call(const ATool, AArguments: string): TJSONObject;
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

function TTestMcpLevelTools.CallError(const ATool, AArguments: string): string;
begin
  Result := '';
  try
    Call(ATool, AArguments).Free;
  except
    on E: Exception do
      Result := E.Message;
  end;
end;

function TTestMcpLevelTools.CreateArguments(const APath, AMap, ADescription, AExtra: string): string;
begin
  // la descrizione e' un oggetto: si aggiungono path, map e gli argomenti in piu' davanti
  Result := '{"path":"' + APath + '","map":"' + AMap + '",' + AExtra + Copy(ADescription, 2, MaxInt);
end;

class function TTestMcpLevelTools.Fnv1a(const ABytes: TBytes): Cardinal;
var
  LByte: Byte;
begin
  // il prodotto in 64 bit e poi i 32 bassi: lo stesso avvolgimento del FNV-1a senza {$Q-}
  Result := 2166136261;
  for LByte in ABytes do
    Result := Cardinal((UInt64(Result xor LByte) * 16777619) and $FFFFFFFF);
end;

class function TTestMcpLevelTools.Codes(const AResult: TJSONObject): string;
var
  LIssue: TJSONValue;
begin
  Result := '';
  for LIssue in AResult.GetValue<TJSONArray>('check.issues') do
    Result := Result + LIssue.GetValue<string>('code') + ': ' + LIssue.GetValue<string>('message') + '; ';
end;

procedure TTestMcpLevelTools.DovrebbeCreareUnaStanzaCheIlControlloPassa;
var
  LResult: TJSONObject;
begin
  LResult := Call('level_create', CreateArguments('stanza.wad', 'MAP01', TEST_ROOM));
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('check.valid'), Codes(LResult));
    Assert.AreEqual(0, LResult.GetValue<Integer>('check.warnings'), Codes(LResult));
    Assert.IsTrue(LResult.GetValue<Boolean>('check.hasNodes'));
    Assert.AreEqual(1, LResult.GetValue<Integer>('check.reachableSectors'));
    Assert.AreEqual('doom', LResult.GetValue<string>('format'));
    Assert.IsFalse(LResult.GetValue<Boolean>('replaced'));
    Assert.IsTrue(TFile.Exists(TPath.Combine(FRoot, 'stanza.wad')));
  finally
    LResult.Free;
  end;
  // level_check sullo stesso file da' lo stesso esito
  LResult := Call('level_check', '{"path":"stanza.wad","map":"map01"}');
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('valid'));
    Assert.AreEqual(0, LResult.GetValue<Integer>('warnings'));
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpLevelTools.DovrebbeCreareTreStanzeConPortaEUscitaRaggiungibili;
var
  LResult: TJSONObject;
begin
  LResult := Call('level_create', CreateArguments('tre.wad', 'E1M1', TEST_THREE_ROOMS));
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('check.valid'), Codes(LResult));
    Assert.AreEqual(0, LResult.GetValue<Integer>('check.warnings'), Codes(LResult));
    Assert.AreEqual(3, LResult.GetValue<Integer>('check.reachableSectors'));
    Assert.AreEqual(3, LResult.GetValue<Integer>('check.counts.sectors'));
    Assert.AreEqual(2, LResult.GetValue<Integer>('check.counts.things'));
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpLevelTools.DovrebbeCreareUnaMappaHexenCheIlControlloPassa;
var
  LResult: TJSONObject;
begin
  LResult := Call('level_create', CreateArguments('hexen.wad', 'MAP01', HEXEN_ROOM));
  try
    Assert.AreEqual('hexen', LResult.GetValue<string>('format'));
    Assert.AreEqual('hexen', LResult.GetValue<string>('check.format'));
    Assert.IsTrue(LResult.GetValue<Boolean>('check.valid'), Codes(LResult));
    Assert.AreEqual(0, LResult.GetValue<Integer>('check.warnings'), Codes(LResult));
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpLevelTools.DovrebbeDareGliStessiByteDueVolte;
begin
  Call('level_create', CreateArguments('uno.wad', 'MAP01', TEST_THREE_ROOMS)).Free;
  Call('level_create', CreateArguments('due.wad', 'MAP01', TEST_THREE_ROOMS)).Free;
  Assert.AreEqual(Fnv1a(TFile.ReadAllBytes(TPath.Combine(FRoot, 'uno.wad'))),
    Fnv1a(TFile.ReadAllBytes(TPath.Combine(FRoot, 'due.wad'))));
end;

procedure TTestMcpLevelTools.DovrebbeDareIByteDelGolden;
begin
  Call('level_create', CreateArguments('golden.wad', 'MAP01', TEST_THREE_ROOMS)).Free;
  Assert.AreEqual(IntToHex(THREE_ROOMS_GOLDEN, 8), IntToHex(Fnv1a(TFile.ReadAllBytes(TPath.Combine(FRoot,
    'golden.wad'))), 8));
end;

procedure TTestMcpLevelTools.DovrebbeRifiutareUnFileEsistenteSenzaUpdate;
begin
  Call('level_create', CreateArguments('x.wad', 'MAP01', TEST_ROOM)).Free;
  Assert.IsTrue(Pos('exists', CallError('level_create', CreateArguments('x.wad', 'MAP02', TEST_ROOM))) > 0);
  // overwrite rifa il file con la sola mappa nuova
  Call('level_create', CreateArguments('x.wad', 'MAP02', TEST_ROOM, '"overwrite":true,')).Free;
  Assert.IsTrue(Pos('no map "MAP01"', CallError('level_check', '{"path":"x.wad","map":"MAP01"}')) > 0);
end;

procedure TTestMcpLevelTools.DovrebbeAggiungereESostituireUnaMappaConUpdate;
var
  LResult: TJSONObject;
  LCount: Integer;
  LSource: IWadSource;
begin
  Call('level_create', CreateArguments('ep.wad', 'MAP01', TEST_ROOM)).Free;
  Call('level_create', CreateArguments('ep.wad', 'MAP02', TEST_THREE_ROOMS, '"update":true,')).Free;
  LResult := Call('level_create', CreateArguments('ep.wad', 'MAP01', TEST_THREE_ROOMS, '"update":true,'));
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('replaced'));
    LCount := LResult.GetValue<Integer>('lumpCount');
  finally
    LResult.Free;
  end;
  // due mappe uguali con i loro nodi GL: niente lump vecchi rimasti
  LSource := TWadFactory.OpenBytes('ep.wad', TFile.ReadAllBytes(TPath.Combine(FRoot, 'ep.wad')));
  Assert.AreEqual(LCount, LSource.Count);
  Assert.AreEqual('MAP01', LSource.Entries[0].Name);
  Assert.AreEqual(0, LCount mod 2);
  Assert.AreEqual('MAP02', LSource.Entries[LCount div 2].Name);
end;

procedure TTestMcpLevelTools.DovrebbeScrivereSenzaNodiGlSeNonChiesti;
var
  LResult: TJSONObject;
  LSource: IWadSource;
  LIndex: Integer;
begin
  LResult := Call('level_create', CreateArguments('nogl.wad', 'MAP01', TEST_ROOM, '"glNodes":false,'));
  try
    Assert.IsFalse(LResult.GetValue<Boolean>('glNodes'));
  finally
    LResult.Free;
  end;
  LSource := TWadFactory.OpenBytes('nogl.wad', TFile.ReadAllBytes(TPath.Combine(FRoot, 'nogl.wad')));
  for LIndex := 0 to LSource.Count - 1 do
    Assert.AreNotEqual('GL_', Copy(LSource.Entries[LIndex].Name, 1, 3));
  Assert.AreEqual(11, LSource.Count);
end;

procedure TTestMcpLevelTools.DovrebbeRifiutareDiCreareFuoriDallaCartella;
begin
  Assert.IsTrue(CallError('level_create', CreateArguments('..\\fuori.wad', 'MAP01', TEST_ROOM)) <> '');
  Assert.IsFalse(TFile.Exists(TPath.Combine(FBase, 'fuori.wad')));
end;

procedure TTestMcpLevelTools.DovrebbeRifiutareUnNomeDiMappaSbagliato;
begin
  Assert.IsTrue(Pos('not valid', CallError('level_create', CreateArguments('m.wad', 'MAPPA LUNGA', TEST_ROOM))) > 0);
  Assert.IsTrue(Pos('level lump', CallError('level_create', CreateArguments('m.wad', 'THINGS', TEST_ROOM))) > 0);
end;

procedure TTestMcpLevelTools.DovrebbeModificareUnaMappaERifareINodi;
var
  LResult: TJSONObject;
  LFirst: TBytes;
begin
  Call('level_create', CreateArguments('edit.wad', 'MAP01', TEST_THREE_ROOMS)).Free;
  LFirst := TFile.ReadAllBytes(TPath.Combine(FRoot, 'edit.wad'));
  LResult := Call('level_edit', '{"path":"edit.wad","map":"MAP01","operations":[' +
    '{"op":"add_thing","type":2011,"x":100,"y":100},{"op":"set_sector","index":2,"light":200}]}');
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('check.valid'), Codes(LResult));
    Assert.AreEqual(0, LResult.GetValue<Integer>('check.warnings'), Codes(LResult));
    Assert.AreEqual(3, LResult.GetValue<Integer>('check.counts.things'));
    Assert.IsFalse(LResult.GetValue<Boolean>('verticesMoved'));
  finally
    LResult.Free;
  end;
  Assert.AreNotEqual(Fnv1a(LFirst), Fnv1a(TFile.ReadAllBytes(TPath.Combine(FRoot, 'edit.wad'))));
end;

procedure TTestMcpLevelTools.DovrebbeSpostareUnVerticeConLevelEdit;
var
  LResult: TJSONObject;
begin
  Call('level_create', CreateArguments('move.wad', 'MAP01', TEST_ROOM)).Free;
  // il vertice 2 e' (256,256): la stanza diventa un trapezio, i nodi si rifanno
  LResult := Call('level_edit', '{"path":"move.wad","map":"MAP01","operations":[' +
    '{"op":"move_vertex","index":2,"x":320,"y":256}]}');
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('verticesMoved'));
    Assert.IsTrue(LResult.GetValue<Boolean>('check.valid'), Codes(LResult));
    Assert.AreEqual(0, LResult.GetValue<Integer>('check.warnings'), Codes(LResult));
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpLevelTools.DovrebbeRifiutareLevelEditSenzaLaMappa;
begin
  Call('level_create', CreateArguments('e.wad', 'MAP01', TEST_ROOM)).Free;
  Assert.IsTrue(Pos('no map "MAP02"', CallError('level_edit', '{"path":"e.wad","map":"MAP02","operations":[]}')) > 0);
end;

procedure TTestMcpLevelTools.DovrebbeInstallareILumpDelCostruttoreFinto;
var
  LFake: TFakeMcpNodeBuilder;
  LNodes: IMcpNodeBuilder;
  LTool: IMcpTool;
  LArguments: TJSONObject;
  LSource: IWadSource;
begin
  // il finto vive finche' c'e' LNodes: l'oggetto si legge solo per guardare le chiamate
  LFake := TFakeMcpNodeBuilder.Create;
  LNodes := LFake;
  LTool := TMcpLevelCreateTool.Create(FWorkspace, TMcpWadLibrary.Create, LNodes, TBlockmapFactory.CreateBuilder,
    TBlockmapFactory.CreateLumpReader);
  LArguments := TJSONObject.ParseJSONValue(CreateArguments('finto.wad', 'MAP07', TEST_ROOM)) as TJSONObject;
  try
    LTool.Execute(LArguments);
  finally
    LArguments.Free;
  end;
  Assert.AreEqual(1, LFake.Calls);
  Assert.AreEqual('MAP07', LFake.LastMapName);
  Assert.IsTrue(LFake.LastGlNodes);
  Assert.AreEqual('THINGS', LFake.LastLumps[0].Name);
  LSource := TWadFactory.OpenBytes('finto.wad', TFile.ReadAllBytes(TPath.Combine(FRoot, 'finto.wad')));
  // marcatore, 5 lump della mappa, 3 nodi finti, il marcatore GL e GL_VERT
  Assert.AreEqual(11, LSource.Count);
  Assert.AreEqual('MAP07', LSource.Entries[0].Name);
  Assert.AreEqual('GL_MAP07', LSource.Entries[9].Name);
end;

procedure TTestMcpLevelTools.DovrebbeNonScrivereNullaSeINodiFalliscono;
var
  LFake: TFakeMcpNodeBuilder;
  LNodes: IMcpNodeBuilder;
  LTool: IMcpTool;
  LArguments: TJSONObject;
begin
  LFake := TFakeMcpNodeBuilder.Create;
  LNodes := LFake;
  LFake.FailWith := 'nodi impossibili';
  LTool := TMcpLevelCreateTool.Create(FWorkspace, TMcpWadLibrary.Create, LNodes, TBlockmapFactory.CreateBuilder,
    TBlockmapFactory.CreateLumpReader);
  LArguments := TJSONObject.ParseJSONValue(CreateArguments('mai.wad', 'MAP01', TEST_ROOM)) as TJSONObject;
  try
    Assert.WillRaiseWithMessage(
      procedure
      begin
        LTool.Execute(LArguments);
      end, EMcpToolException, 'nodi impossibili');
  finally
    LArguments.Free;
  end;
  Assert.IsFalse(TFile.Exists(TPath.Combine(FRoot, 'mai.wad')));
end;

end.
