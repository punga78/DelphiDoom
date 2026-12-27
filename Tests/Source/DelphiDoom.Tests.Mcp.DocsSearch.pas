{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - strumento docs_search (DUnitX)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.DocsSearch;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.JSON,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpDocsSearch = class
  strict private
    function Names(const AArguments: string): string;
  public
    [Test]
    procedure DovrebbeElencareGliArgomentiSenzaDomanda;
    [Test]
    procedure DovrebbeMettereIlTitoloPrimaDelTesto;
    [Test]
    procedure DovrebbeDareNienteSeLeParoleNonCiSono;
    [Test]
    procedure DovrebbeRifiutareUnArgomentoSconosciuto;
    [Test]
    procedure DovrebbeAvereArgomentiVeriCheTrovanoPorteEPilota;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Tool.Intf,
  DelphiDoom.Mcp.Docs.Intf,
  DelphiDoom.Mcp.DocsCatalog,
  DelphiDoom.Mcp.DocsSearcher,
  DelphiDoom.Mcp.Tools.DocsSearch,
  DelphiDoom.Tests.Mcp.FakeDocsCatalog;

{ TTestMcpDocsSearch }

function TTestMcpDocsSearch.Names(const AArguments: string): string;
var
  LTool: IMcpTool;
  LArguments: TJSONObject;
  LResult: TJSONObject;
  LValue: TJSONValue;
begin
  Result := '';
  LTool := TMcpDocsSearchTool.Create(TFakeMcpDocsCatalog.Create);
  LArguments := TJSONObject.ParseJSONValue(AArguments) as TJSONObject;
  try
    LResult := TJSONObject.ParseJSONValue(LTool.Execute(LArguments)) as TJSONObject;
    try
      for LValue in LResult.GetValue<TJSONArray>('topics') do
        Result := Result + LValue.GetValue<string>('topic') + ' ';
    finally
      LResult.Free;
    end;
  finally
    LArguments.Free;
  end;
  Result := Trim(Result);
end;

procedure TTestMcpDocsSearch.DovrebbeElencareGliArgomentiSenzaDomanda;
begin
  Assert.AreEqual('alpha beta gamma', Names('{}'));
end;

procedure TTestMcpDocsSearch.DovrebbeMettereIlTitoloPrimaDelTesto;
begin
  Assert.AreEqual('beta alpha', Names('{"query":"KEY"}'));
  Assert.AreEqual('beta', Names('{"query":"key","max":1}'));
end;

procedure TTestMcpDocsSearch.DovrebbeDareNienteSeLeParoleNonCiSono;
begin
  Assert.AreEqual('', Names('{"query":"zzz"}'));
end;

procedure TTestMcpDocsSearch.DovrebbeRifiutareUnArgomentoSconosciuto;
begin
  Assert.WillRaise(
    procedure
    begin
      Names('{"topic":"delta"}');
    end, EMcpToolException);
  Assert.AreEqual('gamma', Names('{"topic":"GAMMA"}'));
end;

procedure TTestMcpDocsSearch.DovrebbeAvereArgomentiVeriCheTrovanoPorteEPilota;
var
  LCatalog: IMcpDocsCatalog;
begin
  LCatalog := TMcpDocsCatalog.Create;
  Assert.AreEqual('doors', TMcpDocsSearcher.Search(LCatalog.Topics, 'red door special', 1)[0].Name);
  Assert.AreEqual('pilot', TMcpDocsSearcher.Search(LCatalog.Topics, 'pilot script steps', 1)[0].Name);
end;

end.
