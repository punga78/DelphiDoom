{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - messaggi del compilatore Pascal Script    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.PascalScriptMessages;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpPascalScriptMessages = class
  public
    [Test]
    procedure DovrebbeLeggereRigaEColonnaDiUnErrore;
    [Test]
    procedure DovrebbeLeggereLaRigaComeLaScriveLaDll;
    [Test]
    procedure DovrebbeLeggereIlModuloDiUnAvviso;
    [Test]
    procedure DovrebbeTenereComeInformazioneUnaRigaDiversa;
    [Test]
    procedure DovrebbeSaltareLeRigheVuote;
    [Test]
    procedure DovrebbeRifiutareUnaPosizioneNonNumerica;
  end;

implementation

uses
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.PascalScriptMessages;

{ TTestMcpPascalScriptMessages }

procedure TTestMcpPascalScriptMessages.DovrebbeLeggereRigaEColonnaDiUnErrore;
var
  LMessage: TMcpScriptMessage;
begin
  Assert.IsTrue(TMcpPascalScriptMessages.TryParseLine('[Error] (12:5): Unknown identifier ''Foo''', LMessage));
  Assert.AreEqual(Ord(TMcpScriptMessageKind.Error), Ord(LMessage.Kind));
  Assert.AreEqual(12, LMessage.Line);
  Assert.AreEqual(5, LMessage.Column);
  Assert.AreEqual('', LMessage.FileName);
  Assert.AreEqual('Unknown identifier ''Foo''', LMessage.Text);
end;

procedure TTestMcpPascalScriptMessages.DovrebbeLeggereLaRigaComeLaScriveLaDll;
var
  LMessages: TArray<TMcpScriptMessage>;
begin
  // the text that ddc_doom.dll gave in the test by hand of DDMcp (2026-12-27)
  LMessages := TMcpPascalScriptMessages.Parse('Pos: 000044 Compiler: [Error] (5:3): Unknown identifier ''y''');
  Assert.AreEqual(1, Integer(Length(LMessages)));
  Assert.AreEqual(Ord(TMcpScriptMessageKind.Error), Ord(LMessages[0].Kind));
  Assert.AreEqual(5, LMessages[0].Line);
  Assert.AreEqual(3, LMessages[0].Column);
  Assert.AreEqual('Unknown identifier ''y''', LMessages[0].Text);
end;

procedure TTestMcpPascalScriptMessages.DovrebbeLeggereIlModuloDiUnAvviso;
var
  LMessages: TArray<TMcpScriptMessage>;
begin
  LMessages := TMcpPascalScriptMessages.Parse('[Hint] MAP01(3:1): Variable ''I'' never used'#13#10 +
    '[Warning] lib(40:17): Function result might be undefined');
  Assert.AreEqual(2, Integer(Length(LMessages)));
  Assert.AreEqual(Ord(TMcpScriptMessageKind.Hint), Ord(LMessages[0].Kind));
  Assert.AreEqual('MAP01', LMessages[0].FileName);
  Assert.AreEqual(Ord(TMcpScriptMessageKind.Warning), Ord(LMessages[1].Kind));
  Assert.AreEqual(40, LMessages[1].Line);
  Assert.AreEqual(17, LMessages[1].Column);
end;

procedure TTestMcpPascalScriptMessages.DovrebbeTenereComeInformazioneUnaRigaDiversa;
var
  LMessages: TArray<TMcpScriptMessage>;
begin
  LMessages := TMcpPascalScriptMessages.Parse('ERROR: ddc_doom.dll not found.');
  Assert.AreEqual(1, Integer(Length(LMessages)));
  Assert.AreEqual(Ord(TMcpScriptMessageKind.Information), Ord(LMessages[0].Kind));
  Assert.AreEqual(0, LMessages[0].Line);
  Assert.AreEqual('ERROR: ddc_doom.dll not found.', LMessages[0].Text);
end;

procedure TTestMcpPascalScriptMessages.DovrebbeSaltareLeRigheVuote;
begin
  Assert.AreEqual(1, Integer(Length(TMcpPascalScriptMessages.Parse(#13#10'   '#13#10'[Error] (1:1): x'#13#10#13#10))));
end;

procedure TTestMcpPascalScriptMessages.DovrebbeRifiutareUnaPosizioneNonNumerica;
var
  LMessage: TMcpScriptMessage;
begin
  Assert.IsFalse(TMcpPascalScriptMessages.TryParseLine('[Error] (a:5): x', LMessage));
  Assert.IsFalse(TMcpPascalScriptMessages.TryParseLine('[Strange] (1:5): x', LMessage));
  Assert.IsFalse(TMcpPascalScriptMessages.TryParseLine('[Error] no position', LMessage));
end;

end.
