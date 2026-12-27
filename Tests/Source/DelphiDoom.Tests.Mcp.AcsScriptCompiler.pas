{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - compilazione degli script ACS             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.AcsScriptCompiler;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.ScriptCompiler.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpAcsScriptCompiler = class
  strict private
    FCompiler: IMcpScriptCompiler;
    class function Bytes(const AText: AnsiString): TBytes; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareIByteDiAccPerUnoScriptVuoto;
    [Test]
    procedure DovrebbeDareLaRigaDellErrore;
    [Test]
    procedure DovrebbeLeggereIFileInclusi;
    [Test]
    procedure DovrebbeDareErroreSeIlFileInclusoManca;
    [Test]
    procedure DovrebbeNonVolereIlGioco;
  end;

implementation

uses
  DelphiDoom.Acs.Intf,
  DelphiDoom.Acs.Factory,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.ScriptIncludes.Intf,
  DelphiDoom.Mcp.AcsScriptCompiler,
  DelphiDoom.Tests.Mcp.FakeScriptIncludes;

const
  // the object code of Tests\Data\Acs\empty.o (ACC 1.10): the same text gives the same bytes
  EMPTY_OBJECT: array[0..31] of Byte = ($41, $43, $53, $00, $0C, $00, $00, $00, $01, $00, $00, $00, $01, $00, $00,
    $00, $01, $00, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00);

{ TTestMcpAcsScriptCompiler }

class function TTestMcpAcsScriptCompiler.Bytes(const AText: AnsiString): TBytes;
begin
  SetLength(Result, Length(AText));
  if Length(AText) > 0 then
    Move(AText[1], Result[0], Length(AText));
end;

procedure TTestMcpAcsScriptCompiler.Setup;
begin
  FCompiler := TMcpAcsScriptCompiler.Create(
    function(const AProvider: IAcsSourceProvider): IAcsCompiler
    begin
      Result := TAcsFactory.CreateCompiler(AProvider, nil);
    end);
end;

procedure TTestMcpAcsScriptCompiler.TearDown;
begin
  FCompiler := nil;
end;

procedure TTestMcpAcsScriptCompiler.DovrebbeDareIByteDiAccPerUnoScriptVuoto;
var
  LResult: TMcpScriptResult;
begin
  LResult := FCompiler.Compile('empty.acs', Bytes('script 1 (void)'#13#10'{'#13#10'}'#13#10), '', nil);
  Assert.IsTrue(LResult.Compiled);
  Assert.AreEqual(Integer(Length(EMPTY_OBJECT)), Integer(Length(LResult.Code)));
  Assert.IsTrue(CompareMem(@EMPTY_OBJECT[0], @LResult.Code[0], Length(EMPTY_OBJECT)));
  Assert.AreEqual(0, Integer(Length(LResult.Messages)));
end;

procedure TTestMcpAcsScriptCompiler.DovrebbeDareLaRigaDellErrore;
var
  LResult: TMcpScriptResult;
begin
  LResult := FCompiler.Compile('bad.acs',
    Bytes('int m;'#13#10#13#10'script 1 (void)'#13#10'{'#13#10'    m = + ;'#13#10'}'#13#10), '', nil);
  Assert.IsFalse(LResult.Compiled);
  Assert.AreEqual(0, Integer(Length(LResult.Code)));
  Assert.AreEqual(1, Integer(Length(LResult.Messages)));
  Assert.AreEqual(Ord(TMcpScriptMessageKind.Error), Ord(LResult.Messages[0].Kind));
  Assert.AreEqual(5, LResult.Messages[0].Line);
  Assert.AreEqual(0, LResult.Messages[0].Column);
  Assert.AreEqual('bad.acs', LResult.Messages[0].FileName);
  Assert.Contains(LResult.Messages[0].Text, 'Syntax error in expression');
  Assert.IsFalse(LResult.Messages[0].Text.Contains('Line 5'), 'la riga della posizione resta nel testo');
end;

procedure TTestMcpAcsScriptCompiler.DovrebbeLeggereIFileInclusi;
var
  LIncludes: TFakeScriptIncludes;
  LKeep: IMcpScriptIncludes;
  LResult: TMcpScriptResult;
begin
  LIncludes := TFakeScriptIncludes.Create;
  LKeep := LIncludes;
  LIncludes.Add('defs.acs', '#define START 7'#13#10);
  LResult := FCompiler.Compile('main.acs', Bytes('#include "defs.acs"'#13#10'int m;'#13#10 +
    'script START (void) { m = START; }'#13#10), '', LKeep);
  Assert.IsTrue(LResult.Compiled, 'non compila');
  Assert.IsTrue(Length(LResult.Code) > Length(EMPTY_OBJECT));
end;

procedure TTestMcpAcsScriptCompiler.DovrebbeDareErroreSeIlFileInclusoManca;
var
  LResult: TMcpScriptResult;
begin
  LResult := FCompiler.Compile('main.acs', Bytes('#include "missing.acs"'#13#10'script 1 (void) { }'#13#10), '',
    TFakeScriptIncludes.Create);
  Assert.IsFalse(LResult.Compiled);
  Assert.AreEqual(1, Integer(Length(LResult.Messages)));
end;

procedure TTestMcpAcsScriptCompiler.DovrebbeNonVolereIlGioco;
begin
  Assert.AreEqual('acs', FCompiler.Language);
  Assert.AreEqual(0, Integer(Length(FCompiler.GetGames)));
end;

end.
