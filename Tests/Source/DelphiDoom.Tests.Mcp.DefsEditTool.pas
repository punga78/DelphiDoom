{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - strumento defs_edit (DUnitX)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.DefsEditTool;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  System.IOUtils,
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.ToolRegistry.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpDefsEditTool = class
  strict private
    FBase: string;
    FRoot: string;
    FTools: IMcpToolRegistry;
    function Call(const AArguments: string): TJSONObject;
    function CallError(const AArguments: string): string;
    function LumpText(const AName: string): string;
    class function Quoted(const AText: string): string; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeScrivereUnaPatchGiustaInUnWadNuovo;
    [Test]
    procedure DovrebbeNonScrivereUnTestoConAvvisi;
    [Test]
    procedure DovrebbeScrivereConForceAncheConAvvisi;
    [Test]
    procedure DovrebbeAggiungereInFondoAlLumpEControllareTutto;
    [Test]
    procedure DovrebbeContareLeMusicheDellIwad;
    [Test]
    procedure DovrebbeRifiutareUnGiocoCheIlLumpNonHa;
    [Test]
    procedure DovrebbeEssereElencatoTraGliStrumenti;
  end;

implementation

uses
  DelphiDoom.Wad.Intf,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Factory,
  DelphiDoom.Mcp.Factory;

const
  GOOD_PATCH = 'Patch File for DeHackEd'#13#10'Doom version = 21'#13#10'Patch format = 6'#13#10#13#10 +
    'Thing 1 (Player)'#13#10'Hit points = 200'#13#10;
  SECOND_PATCH = 'Thing 2 (Trooper)'#13#10'Hit points = 30'#13#10;

{ TTestMcpDefsEditTool }

procedure TTestMcpDefsEditTool.Setup;
var
  LOptions: TMcpOptions;
  LBuilder: IWadBuilder;
begin
  FBase := TPath.Combine(TPath.GetTempPath, 'mcp-defs-' + TGUID.NewGuid.ToString);
  FRoot := TPath.Combine(FBase, 'work');
  TDirectory.CreateDirectory(FRoot);
  LOptions := Default(TMcpOptions);
  LOptions.WorkspaceRoot := FRoot;
  FTools := TMcpFactory.CreateTools(TMcpFactory.CreateWorkspace(LOptions), TMcpFactory.CreateWadLibrary);
  // an IWAD of the test with one music
  LBuilder := TWadFactory.CreateBuilder(TWadKind.IWad);
  LBuilder.AddLump('D_RUNNIN', TBytes.Create(1));
  LBuilder.SaveToFile(TPath.Combine(FRoot, 'iwad.wad'));
end;

procedure TTestMcpDefsEditTool.TearDown;
begin
  FTools := nil;
  TDirectory.Delete(FBase, True);
end;

class function TTestMcpDefsEditTool.Quoted(const AText: string): string;
var
  LValue: TJSONString;
begin
  LValue := TJSONString.Create(AText);
  try
    Result := LValue.ToJSON;
  finally
    LValue.Free;
  end;
end;

function TTestMcpDefsEditTool.Call(const AArguments: string): TJSONObject;
var
  LArguments: TJSONObject;
begin
  LArguments := TJSONObject.ParseJSONValue(AArguments) as TJSONObject;
  try
    Result := TJSONObject.ParseJSONValue(FTools.Find('defs_edit').Execute(LArguments)) as TJSONObject;
  finally
    LArguments.Free;
  end;
end;

function TTestMcpDefsEditTool.CallError(const AArguments: string): string;
begin
  Result := '';
  try
    Call(AArguments).Free;
  except
    on E: EMcpToolException do
      Result := E.Message;
  end;
  Assert.AreNotEqual('', Result, 'nessun errore');
end;

function TTestMcpDefsEditTool.LumpText(const AName: string): string;
var
  LSource: IWadSource;
  LIndex: Integer;
begin
  Result := '';
  LSource := TWadFactory.OpenPath(TPath.Combine(FRoot, 'mod.wad'));
  for LIndex := 0 to LSource.Count - 1 do
    if LSource.Entries[LIndex].Name = AName then
      Result := TEncoding.ANSI.GetString(LSource.ReadEntry(LIndex));
end;

procedure TTestMcpDefsEditTool.DovrebbeScrivereUnaPatchGiustaInUnWadNuovo;
var
  LResult: TJSONObject;
begin
  LResult := Call('{"path":"mod.wad","kind":"dehacked","text":' + Quoted(GOOD_PATCH) + '}');
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('valid'));
    Assert.IsTrue(LResult.GetValue<Boolean>('written'));
    Assert.AreEqual('DEHACKED', LResult.GetValue<string>('wad.name'));
  finally
    LResult.Free;
  end;
  Assert.AreEqual(GOOD_PATCH, LumpText('DEHACKED'));
end;

procedure TTestMcpDefsEditTool.DovrebbeNonScrivereUnTestoConAvvisi;
var
  LResult: TJSONObject;
begin
  LResult := Call('{"path":"mod.wad","kind":"decorate","text":"ACTOR Uno {"}');
  try
    Assert.IsFalse(LResult.GetValue<Boolean>('valid'));
    Assert.IsFalse(LResult.GetValue<Boolean>('written'));
    Assert.AreEqual(1, LResult.GetValue<Integer>('warningCount'));
  finally
    LResult.Free;
  end;
  Assert.IsFalse(TFile.Exists(TPath.Combine(FRoot, 'mod.wad')));
end;

procedure TTestMcpDefsEditTool.DovrebbeScrivereConForceAncheConAvvisi;
var
  LResult: TJSONObject;
begin
  LResult := Call('{"path":"mod.wad","kind":"actordef","text":"ACTOR Uno {","force":true}');
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('written'));
  finally
    LResult.Free;
  end;
  Assert.AreEqual('ACTOR Uno {', LumpText('ACTORDEF'));
end;

procedure TTestMcpDefsEditTool.DovrebbeAggiungereInFondoAlLumpEControllareTutto;
var
  LResult: TJSONObject;
begin
  Call('{"path":"mod.wad","kind":"dehacked","text":' + Quoted(GOOD_PATCH) + '}').Free;
  LResult := Call('{"path":"mod.wad","kind":"dehacked","mode":"append","text":' + Quoted(SECOND_PATCH) + '}');
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('written'));
    Assert.AreEqual('replaced', LResult.GetValue<string>('wad.action'));
  finally
    LResult.Free;
  end;
  Assert.AreEqual(GOOD_PATCH.TrimRight + #13#10 + SECOND_PATCH, LumpText('DEHACKED'));
end;

procedure TTestMcpDefsEditTool.DovrebbeContareLeMusicheDellIwad;
var
  LText: string;
  LResult: TJSONObject;
begin
  LText := Quoted('MAP MAP01'#13#10'{'#13#10'  music = "D_RUNNIN"'#13#10'}'#13#10);
  LResult := Call('{"path":"mod.wad","kind":"umapinfo","text":' + LText + '}');
  try
    Assert.IsFalse(LResult.GetValue<Boolean>('written'), 'la musica non e'' nel WAD');
  finally
    LResult.Free;
  end;
  LResult := Call('{"path":"mod.wad","kind":"umapinfo","iwad":"iwad.wad","text":' + LText + '}');
  try
    Assert.IsTrue(LResult.GetValue<Boolean>('written'), LResult.ToJSON);
  finally
    LResult.Free;
  end;
end;

procedure TTestMcpDefsEditTool.DovrebbeRifiutareUnGiocoCheIlLumpNonHa;
begin
  Assert.Contains(CallError('{"path":"mod.wad","kind":"umapinfo","game":"hexen","text":"MAP MAP01 {}"}'),
    'hexen');
  CallError('{"path":"mod.wad","kind":"mapinfo2","text":"x"}');
  CallError('{"path":"mod.wad","kind":"dehacked","mode":"insert","text":"x"}');
end;

procedure TTestMcpDefsEditTool.DovrebbeEssereElencatoTraGliStrumenti;
begin
  Assert.AreEqual(20, FTools.Count);
  Assert.IsNotNull(FTools.Find('defs_edit'));
end;

end.
