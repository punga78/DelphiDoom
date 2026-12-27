{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - compilazione DDScript con un finto        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.DdcScriptCompiler;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpDdcScriptCompiler = class
  strict private
    class function Bytes(const AText: AnsiString): TBytes; static;
  public
    [Test]
    procedure DovrebbeDareIlCodiceUnByteACarattere;
    [Test]
    procedure DovrebbePassareIlGiocoInMinuscolo;
    [TestCase('percorso', '..\x')]
    [TestCase('altro gioco', 'quake')]
    [TestCase('vuoto', '')]
    procedure DovrebbeRifiutareUnGiocoFuoriDallElenco(const AGame: string);
    [TestCase('I', '{$I lib.inc}')]
    [TestCase('INCLUDE', '{$include ''lib.inc''}')]
    [TestCase('parentesi', '(*$I lib.inc*)')]
    [TestCase('minuscole', '{$i lib.inc}')]
    [TestCase('senza nome', '{$I}')]
    procedure DovrebbeRifiutareLeDirettiveDiInclusione(const ADirective: string);
    [Test]
    procedure DovrebbeAccettareIfdefEIoCheck;
    [Test]
    procedure DovrebbeDareIMessaggiConRigaEColonna;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.ScriptCompiler.Intf,
  DelphiDoom.Mcp.DdcScriptCompiler,
  DelphiDoom.Tests.Mcp.FakeDdcScriptCompiler;

{ TTestMcpDdcScriptCompiler }

class function TTestMcpDdcScriptCompiler.Bytes(const AText: AnsiString): TBytes;
begin
  SetLength(Result, Length(AText));
  if Length(AText) > 0 then
    Move(AText[1], Result[0], Length(AText));
end;

procedure TTestMcpDdcScriptCompiler.DovrebbeDareIlCodiceUnByteACarattere;
var
  LCompiler: IMcpScriptCompiler;
  LResult: TMcpScriptResult;
begin
  LCompiler := TMcpDdcScriptCompiler.Create(TFakeDdcScriptCompiler.Create(True, 'DD'#$FF#0#$1FF, ''));
  LResult := LCompiler.Compile('s', Bytes('begin end.'), 'doom', nil);
  Assert.IsTrue(LResult.Compiled);
  Assert.AreEqual(5, Integer(Length(LResult.Code)));
  Assert.AreEqual($FF, Integer(LResult.Code[2]));
  Assert.AreEqual(0, Integer(LResult.Code[3]));
  Assert.AreEqual($FF, Integer(LResult.Code[4]));
end;

procedure TTestMcpDdcScriptCompiler.DovrebbePassareIlGiocoInMinuscolo;
var
  LFake: TFakeDdcScriptCompiler;
  LCompiler: IMcpScriptCompiler;
begin
  LFake := TFakeDdcScriptCompiler.Create(True, 'x', '');
  LCompiler := TMcpDdcScriptCompiler.Create(LFake);
  LCompiler.Compile('s', Bytes('uses all;'), 'HeReTiC', nil);
  Assert.AreEqual('heretic', LFake.LastGame);
  Assert.AreEqual('uses all;', LFake.LastCode);
end;

procedure TTestMcpDdcScriptCompiler.DovrebbeRifiutareUnGiocoFuoriDallElenco(const AGame: string);
var
  LFake: TFakeDdcScriptCompiler;
  LCompiler: IMcpScriptCompiler;
begin
  LFake := TFakeDdcScriptCompiler.Create(True, 'x', '');
  LCompiler := TMcpDdcScriptCompiler.Create(LFake);
  Assert.WillRaise(
    procedure
    begin
      LCompiler.Compile('s', Bytes('begin end.'), AGame, nil);
    end, EMcpToolException);
  // the DLL of a game out of the list is never asked for
  Assert.AreEqual(0, LFake.Calls);
end;

procedure TTestMcpDdcScriptCompiler.DovrebbeRifiutareLeDirettiveDiInclusione(const ADirective: string);
var
  LFake: TFakeDdcScriptCompiler;
  LCompiler: IMcpScriptCompiler;
begin
  LFake := TFakeDdcScriptCompiler.Create(True, 'x', '');
  LCompiler := TMcpDdcScriptCompiler.Create(LFake);
  Assert.WillRaise(
    procedure
    begin
      LCompiler.Compile('s', Bytes(AnsiString('uses all;'#13#10 + ADirective + #13#10'begin end.')), 'doom', nil);
    end, EMcpToolException);
  Assert.AreEqual(0, LFake.Calls);
end;

procedure TTestMcpDdcScriptCompiler.DovrebbeAccettareIfdefEIoCheck;
var
  LFake: TFakeDdcScriptCompiler;
  LCompiler: IMcpScriptCompiler;
begin
  LFake := TFakeDdcScriptCompiler.Create(True, 'x', '');
  LCompiler := TMcpDdcScriptCompiler.Create(LFake);
  Assert.IsTrue(LCompiler.Compile('s', Bytes('{$IFDEF DOOM}{$I+}{$ENDIF} begin end.'), 'doom', nil).Compiled);
  Assert.AreEqual(1, LFake.Calls);
end;

procedure TTestMcpDdcScriptCompiler.DovrebbeDareIMessaggiConRigaEColonna;
var
  LCompiler: IMcpScriptCompiler;
  LResult: TMcpScriptResult;
begin
  LCompiler := TMcpDdcScriptCompiler.Create(TFakeDdcScriptCompiler.Create(False, '',
    '[Error] (3:9): Unknown identifier ''Foo''' + #13#10 + '[Hint] (1:1): x'));
  LResult := LCompiler.Compile('s', Bytes('begin Foo; end.'), 'strife', nil);
  Assert.IsFalse(LResult.Compiled);
  Assert.AreEqual(0, Integer(Length(LResult.Code)));
  Assert.AreEqual(2, Integer(Length(LResult.Messages)));
  Assert.AreEqual(3, LResult.Messages[0].Line);
  Assert.AreEqual(9, LResult.Messages[0].Column);
end;

end.
