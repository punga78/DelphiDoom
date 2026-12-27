{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - togliere, rinominare, spostare (DUnitX)   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LumpTools;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.IOUtils,
  System.JSON,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.ToolRegistry.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLumpTools = class
  strict private
    FBase: string;
    FRoot: string;
    FReadOnly: string;
    FTools: IMcpToolRegistry;
    function Call(const ATool, AArguments: string): TJSONObject;
    function CallError(const ATool, AArguments: string): string;
    function LumpNames(const APath: string): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeTogliereUnLumpPerIndiceOPerNome;
    [Test]
    procedure DovrebbeRinominareUnLump;
    [Test]
    procedure DovrebbeSpostareUnLump;
    [Test]
    procedure DovrebbeRifiutareUnIndiceFuoriDalWad;
    [Test]
    procedure DovrebbeRifiutareUnNomeCheNonCe;
    [Test]
    procedure DovrebbeVolereIndiceONome;
    [Test]
    procedure DovrebbeTenereIwad;
    [Test]
    procedure DovrebbeNonToccareLaCartellaDiSolaLettura;
  end;

implementation

uses
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Wad.Factory,
  DelphiDoom.Mcp.Factory;

{ TTestMcpLumpTools }

procedure TTestMcpLumpTools.Setup;
var
  LOptions: TMcpOptions;
  LBuilder: IWadBuilder;
begin
  FBase := TPath.Combine(TPath.GetTempPath, 'mcp-lumps-' + TGUID.NewGuid.ToString);
  FRoot := TPath.Combine(FBase, 'work');
  FReadOnly := TPath.Combine(FBase, 'iwad');
  TDirectory.CreateDirectory(FRoot);
  TDirectory.CreateDirectory(FReadOnly);
  LOptions := Default(TMcpOptions);
  LOptions.WorkspaceRoot := FRoot;
  LOptions.ReadOnlyRoots := [FReadOnly];
  FTools := TMcpFactory.CreateTools(TMcpFactory.CreateWorkspace(LOptions), TMcpFactory.CreateWadLibrary);
  LBuilder := TWadFactory.CreateBuilder(TWadKind.PWad);
  LBuilder.AddLump('AAA', TBytes.Create(1));
  LBuilder.AddLump('BBB', TBytes.Create(2, 2));
  LBuilder.AddLump('AAA', TBytes.Create(3, 3, 3));
  LBuilder.AddLump('CCC', nil);
  LBuilder.SaveToFile(TPath.Combine(FRoot, 'l.wad'));
  LBuilder.SaveToFile(TPath.Combine(FReadOnly, 'ro.wad'));
end;

procedure TTestMcpLumpTools.TearDown;
begin
  FTools := nil;
  TDirectory.Delete(FBase, True);
end;

function TTestMcpLumpTools.Call(const ATool, AArguments: string): TJSONObject;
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

function TTestMcpLumpTools.CallError(const ATool, AArguments: string): string;
begin
  Result := '';
  try
    Call(ATool, AArguments).Free;
  except
    on E: Exception do
      Result := E.Message;
  end;
end;

function TTestMcpLumpTools.LumpNames(const APath: string): string;
var
  LSource: IWadSource;
  LIndex: Integer;
begin
  LSource := TWadFactory.OpenBytes(APath, TFile.ReadAllBytes(APath));
  Result := '';
  for LIndex := 0 to LSource.Count - 1 do
    Result := Result + LSource.Entries[LIndex].Name + ' ';
  Result := Trim(Result);
end;

procedure TTestMcpLumpTools.DovrebbeTogliereUnLumpPerIndiceOPerNome;
var
  LResult: TJSONObject;
begin
  LResult := Call('wad_remove_lump', '{"path":"l.wad","name":"aaa"}');
  try
    // senza indice: l'ultimo con quel nome
    Assert.AreEqual(2, LResult.GetValue<Integer>('index'));
    Assert.AreEqual(3, LResult.GetValue<Integer>('lumpCount'));
  finally
    LResult.Free;
  end;
  Assert.AreEqual('AAA BBB CCC', LumpNames(TPath.Combine(FRoot, 'l.wad')));
  Call('wad_remove_lump', '{"path":"l.wad","index":0}').Free;
  Assert.AreEqual('BBB CCC', LumpNames(TPath.Combine(FRoot, 'l.wad')));
end;

procedure TTestMcpLumpTools.DovrebbeRinominareUnLump;
var
  LResult: TJSONObject;
begin
  LResult := Call('wad_rename_lump', '{"path":"l.wad","index":1,"newName":"map02"}');
  try
    Assert.AreEqual('BBB', LResult.GetValue<string>('oldName'));
    Assert.AreEqual('MAP02', LResult.GetValue<string>('name'));
  finally
    LResult.Free;
  end;
  Assert.AreEqual('AAA MAP02 AAA CCC', LumpNames(TPath.Combine(FRoot, 'l.wad')));
  Assert.IsTrue(CallError('wad_rename_lump', '{"path":"l.wad","index":0,"newName":"TROPPOLUNGO"}') <> '');
end;

procedure TTestMcpLumpTools.DovrebbeSpostareUnLump;
begin
  Call('wad_move_lump', '{"path":"l.wad","name":"CCC","to":0}').Free;
  Assert.AreEqual('CCC AAA BBB AAA', LumpNames(TPath.Combine(FRoot, 'l.wad')));
  Call('wad_move_lump', '{"path":"l.wad","index":0,"to":3}').Free;
  Assert.AreEqual('AAA BBB AAA CCC', LumpNames(TPath.Combine(FRoot, 'l.wad')));
end;

procedure TTestMcpLumpTools.DovrebbeRifiutareUnIndiceFuoriDalWad;
begin
  Assert.AreEqual('The WAD has 4 lumps: index must be from 0 to 3',
    CallError('wad_remove_lump', '{"path":"l.wad","index":4}'));
  Assert.AreEqual('The WAD has 4 lumps: "to" must be from 0 to 3',
    CallError('wad_move_lump', '{"path":"l.wad","index":0,"to":4}'));
end;

procedure TTestMcpLumpTools.DovrebbeRifiutareUnNomeCheNonCe;
begin
  Assert.AreEqual('The WAD has no lump "ZZZ"', CallError('wad_remove_lump', '{"path":"l.wad","name":"ZZZ"}'));
end;

procedure TTestMcpLumpTools.DovrebbeVolereIndiceONome;
begin
  Assert.AreEqual('Give "index" or "name" of the lump', CallError('wad_remove_lump', '{"path":"l.wad"}'));
end;

procedure TTestMcpLumpTools.DovrebbeTenereIwad;
var
  LBuilder: IWadBuilder;
  LBytes: TBytes;
begin
  LBuilder := TWadFactory.CreateBuilder(TWadKind.IWad);
  LBuilder.AddLump('AAA', nil);
  LBuilder.AddLump('BBB', nil);
  LBuilder.SaveToFile(TPath.Combine(FRoot, 'i.wad'));
  Call('wad_remove_lump', '{"path":"i.wad","index":0}').Free;
  LBytes := TFile.ReadAllBytes(TPath.Combine(FRoot, 'i.wad'));
  Assert.AreEqual(Ord('I'), Integer(LBytes[0]));
end;

procedure TTestMcpLumpTools.DovrebbeNonToccareLaCartellaDiSolaLettura;
var
  LBefore: TBytes;
begin
  LBefore := TFile.ReadAllBytes(TPath.Combine(FReadOnly, 'ro.wad'));
  Assert.IsTrue(CallError('wad_remove_lump', '{"path":"' + StringReplace(TPath.Combine(FReadOnly, 'ro.wad'), '\',
    '\\', [rfReplaceAll]) + '","index":0}') <> '');
  Assert.AreEqual(Length(LBefore), Length(TFile.ReadAllBytes(TPath.Combine(FReadOnly, 'ro.wad'))));
end;

end.
