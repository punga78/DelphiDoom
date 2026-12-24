{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the text routines of d_delphi                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.Words;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework;

type
  /// <summary>Case, trim, split and word routines of TDelphiRoutines</summary>
  [TestFixture]
  [Category('common')]
  TTestCommonWords = class(TObject)
  public
    [Test]
    procedure DovrebbeCambiareMaiuscoleSoloDelleLettereAscii;
    [Test]
    procedure DovrebbeTogliereSpaziECaratteriDiControlloAiBordi;
    [Test]
    [TestCase('due parole', 'uno due,uno,due')]
    [TestCase('senza separatore', 'uno,uno,')]
    [TestCase('separatore in testa', ' due,,due')]
    procedure DovrebbeDividereAlPrimoSeparatore(const AInput, AFirst, ASecond: string);
    [Test]
    procedure DovrebbeDividereAUnInsiemeDiSeparatori;
    [Test]
    procedure DovrebbeDividereAUnCarattere;
    [Test]
    procedure DovrebbeDarePrimaSecondaEUltimaParola;
    [Test]
    procedure DovrebbeLeggereLaPrimaParolaAncheTraVirgolette;
    [Test]
    procedure DovrebbeFareLaListaDelleParole;
    [Test]
    procedure DovrebbeTogliereLeVirgoletteEsterne;
    [Test]
    procedure DovrebbeSistemareUnPercorso;
    [Test]
    procedure DovrebbeDareLaParteDestra;
    [Test]
    procedure DovrebbeRiconoscereCifreEPosizioneDiUnCarattere;
    [Test]
    procedure DovrebbeRendereLeggibiliIByte;
    [Test]
    procedure DovrebbeLeggereLeStringheChiuseDaZero;
    [Test]
    procedure DovrebbeNormalizzareIFineRigaDiUnTestoUnicode;
    [Test]
    procedure DovrebbeNormalizzareIFineRigaDiUnTestoAOttoBit;
    [Test]
    procedure DovrebbeCopiareAlPiuIlNumeroDiCaratteriChiesto;
  end;

implementation

uses
  d_delphi;

procedure TTestCommonWords.DovrebbeCambiareMaiuscoleSoloDelleLettereAscii;
var
  LText: string;
begin
  Assert.AreEqual('ABC1' + #$00E8, TDelphiRoutines.strupper('abc1' + #$00E8));
  Assert.AreEqual('abc1' + #$00C8, TDelphiRoutines.strlower('ABC1' + #$00C8));
  Assert.AreEqual('', TDelphiRoutines.strupper(''));
  Assert.AreEqual('', TDelphiRoutines.strlower(''));
  LText := 'aZ9';
  TDelphiRoutines.strupperproc(LText);
  Assert.AreEqual('AZ9', LText);
  Assert.AreEqual('A', string(TDelphiRoutines.toupper(Char('a'))));
  Assert.AreEqual('1', string(TDelphiRoutines.toupper(Char('1'))));
  Assert.AreEqual('a', string(TDelphiRoutines.tolower(Char('A'))));
  Assert.AreEqual('1', string(TDelphiRoutines.tolower(Char('1'))));
  Assert.IsTrue(TDelphiRoutines.toupper(AnsiChar('b')) = 'B');
  Assert.IsTrue(TDelphiRoutines.toupper(AnsiChar('_')) = '_');
  Assert.IsTrue(TDelphiRoutines.tolower(AnsiChar('B')) = 'b');
  Assert.IsTrue(TDelphiRoutines.tolower(AnsiChar('_')) = '_');
  Assert.AreEqual('abc', TDelphiRoutines.strremovespaces(' a b  c '));
end;

procedure TTestCommonWords.DovrebbeTogliereSpaziECaratteriDiControlloAiBordi;
var
  LText: string;
begin
  Assert.AreEqual('a b', TDelphiRoutines.strtrim(#9'  a b '#13#10));
  Assert.AreEqual('a', TDelphiRoutines.strtrim('a'));
  Assert.AreEqual('', TDelphiRoutines.strtrim('   '));
  LText := '  ciao  ';
  TDelphiRoutines.trimproc(LText);
  Assert.AreEqual('ciao', LText);
  LText := 'ciao  ';
  TDelphiRoutines.trimproc(LText);
  Assert.AreEqual('ciao', LText);
  LText := 'ciao';
  TDelphiRoutines.trimproc(LText);
  Assert.AreEqual('ciao', LText);
  LText := '   ';
  TDelphiRoutines.trimproc(LText);
  Assert.AreEqual('', LText);
  LText := '  ab1 ';
  TDelphiRoutines.trimprocU(LText);
  Assert.AreEqual('AB1', LText);
  LText := 'ab1 ';
  TDelphiRoutines.trimprocU(LText);
  Assert.AreEqual('AB1', LText);
  LText := ' '#9;
  TDelphiRoutines.trimprocU(LText);
  Assert.AreEqual('', LText);
end;

procedure TTestCommonWords.DovrebbeDividereAlPrimoSeparatore(const AInput, AFirst, ASecond: string);
var
  LFirst, LSecond: string;
begin
  TDelphiRoutines.splitstring(AInput, LFirst, LSecond);
  Assert.AreEqual(AFirst, LFirst);
  Assert.AreEqual(ASecond, LSecond);
end;

procedure TTestCommonWords.DovrebbeDividereAUnInsiemeDiSeparatori;
var
  LFirst, LSecond: string;
begin
  TDelphiRoutines.splitstring('chiave = valore', LFirst, LSecond, ['=', ':']);
  Assert.AreEqual('chiave', LFirst);
  Assert.AreEqual('valore', LSecond);
  TDelphiRoutines.splitstring('niente', LFirst, LSecond, ['=']);
  Assert.AreEqual('niente', LFirst);
  Assert.AreEqual('', LSecond);
end;

procedure TTestCommonWords.DovrebbeDividereAUnCarattere;
var
  LFirst, LSecond: string;
begin
  TDelphiRoutines.splitstring_ch(' a , b ', LFirst, LSecond, ',');
  Assert.AreEqual('a', LFirst);
  Assert.AreEqual('b', LSecond);
  TDelphiRoutines.splitstring_ch('ab', LFirst, LSecond, ',');
  Assert.AreEqual('ab', LFirst);
  Assert.AreEqual('', LSecond);
end;

procedure TTestCommonWords.DovrebbeDarePrimaSecondaEUltimaParola;
begin
  Assert.AreEqual('uno', TDelphiRoutines.firstword('uno due tre'));
  Assert.AreEqual('uno', TDelphiRoutines.firstword('uno;due', [';']));
  Assert.AreEqual('uno', TDelphiRoutines.firstword_ch('uno,due', ','));
  Assert.AreEqual('uno', TDelphiRoutines.firstword_ch('uno'));
  Assert.AreEqual('due tre', TDelphiRoutines.secondword('uno due tre'));
  Assert.AreEqual('due', TDelphiRoutines.secondword('uno;due', [';']));
  Assert.AreEqual('tre', TDelphiRoutines.lastword('uno due tre'));
  Assert.AreEqual('tre', TDelphiRoutines.lastword('tre'));
  Assert.AreEqual('due', TDelphiRoutines.lastword('uno;due', [';']));
  Assert.AreEqual('due', TDelphiRoutines.lastword('due', [';']));
end;

procedure TTestCommonWords.DovrebbeLeggereLaPrimaParolaAncheTraVirgolette;
begin
  Assert.AreEqual('due parole', TDelphiRoutines.parsefirstword('  "due parole" resto'));
  Assert.AreEqual('senza chiusura', TDelphiRoutines.parsefirstword('"senza chiusura'));
  Assert.AreEqual('uno', TDelphiRoutines.parsefirstword(' uno due '));
  Assert.AreEqual('', TDelphiRoutines.parsefirstword('   '));
end;

procedure TTestCommonWords.DovrebbeFareLaListaDelleParole;
var
  LList: TDStringList;
begin
  LList := TDelphiRoutines.wordstolist('a, b,,  c', [',']);
  try
    Assert.AreEqual(3, LList.Count);
    Assert.AreEqual('a', LList[0]);
    // le parole sono ripulite quando le chiude un separatore, l'ultima no
    Assert.AreEqual('b', LList[1]);
    Assert.AreEqual('  c', LList[2]);
  finally
    LList.Free;
  end;
end;

procedure TTestCommonWords.DovrebbeTogliereLeVirgoletteEsterne;
begin
  Assert.AreEqual('a b', TDelphiRoutines.RemoveQuotesFromString('"a b"'));
  Assert.AreEqual('a', TDelphiRoutines.RemoveQuotesFromString('a"'));
  Assert.AreEqual('', TDelphiRoutines.RemoveQuotesFromString('"'));
  Assert.AreEqual('', TDelphiRoutines.RemoveQuotesFromString(''));
end;

procedure TTestCommonWords.DovrebbeSistemareUnPercorso;
begin
  Assert.AreEqual('a\b\c', TDelphiRoutines.fixpathname('a//b\\/c'));
  Assert.AreEqual('', TDelphiRoutines.fixpathname(''));
  Assert.AreEqual('c.wad', TDelphiRoutines.fshortname('a\b/c.wad'));
  Assert.AreEqual('c.wad', TDelphiRoutines.fshortname('c.wad'));
end;

procedure TTestCommonWords.DovrebbeDareLaParteDestra;
begin
  Assert.AreEqual('de', TDelphiRoutines.RightStr('abcde', 2));
  Assert.AreEqual('ab', TDelphiRoutines.RightStr('ab', 9));
  Assert.AreEqual('', TDelphiRoutines.RightStr('ab', 0));
end;

procedure TTestCommonWords.DovrebbeRiconoscereCifreEPosizioneDiUnCarattere;
begin
  Assert.IsTrue(TDelphiRoutines.isdigit('0'));
  Assert.IsFalse(TDelphiRoutines.isdigit('a'));
  Assert.AreEqual(2, TDelphiRoutines.CharPos('b', 'abab'));
  Assert.AreEqual(0, TDelphiRoutines.CharPos('z', 'abab'));
end;

procedure TTestCommonWords.DovrebbeRendereLeggibiliIByte;
var
  LText: AnsiString;
begin
  LText := 'a1 ';
  SetLength(LText, 4);
  LText[4] := AnsiChar($E8);
  Assert.AreEqual('A120E8', TDelphiRoutines.readablestring(LText));
end;

procedure TTestCommonWords.DovrebbeLeggereLeStringheChiuseDaZero;
var
  LWide: array[0..3] of Char;
  LNarrow: array[0..3] of AnsiChar;
begin
  LWide[0] := 'a';
  LWide[1] := 'b';
  LWide[2] := #0;
  LNarrow[0] := 'c';
  LNarrow[1] := 'd';
  LNarrow[2] := #0;
  Assert.AreEqual('ab', TDelphiRoutines.StringVal(PChar(@LWide[0])));
  Assert.AreEqual('cd', TDelphiRoutines.StringVal(PAnsiChar(@LNarrow[0])));
  Assert.AreEqual('', TDelphiRoutines.StringVal(PAnsiChar(nil)));
end;

procedure TTestCommonWords.DovrebbeNormalizzareIFineRigaDiUnTestoUnicode;
var
  LText: string;
begin
  LText := 'a'#10'b'#13'c';
  Assert.AreEqual('a'#13#10'bc', TDelphiRoutines.PascalText(PChar(LText)));
  Assert.AreEqual('a'#13#10, TDelphiRoutines.PascalText(PChar(LText), 1));
  // difetto conservato (docs\PENDING_ISSUES.md): un CR LF gia' presente sparisce
  LText := 'a'#13#10'b';
  Assert.AreEqual('ab', TDelphiRoutines.PascalText(PChar(LText)));
  Assert.AreEqual('ab', TDelphiRoutines.PascalText(PChar(LText), 9));
  Assert.AreEqual('', TDelphiRoutines.PascalText(PChar('')));
  Assert.AreEqual('', TDelphiRoutines.PascalText(PChar(''), 5));
end;

procedure TTestCommonWords.DovrebbeNormalizzareIFineRigaDiUnTestoAOttoBit;
var
  LText: AnsiString;
  LEmpty: AnsiString;
begin
  LText := 'a'#10'b'#13'c';
  LEmpty := '';
  Assert.AreEqual('a'#13#10'bc', TDelphiRoutines.PascalText(PAnsiChar(LText)));
  Assert.AreEqual('a'#13#10, TDelphiRoutines.PascalText(PAnsiChar(LText), 1));
  LText := 'a'#13#10'b';
  Assert.AreEqual('ab', TDelphiRoutines.PascalText(PAnsiChar(LText)));
  Assert.AreEqual('ab', TDelphiRoutines.PascalText(PAnsiChar(LText), 9));
  Assert.AreEqual('', TDelphiRoutines.PascalText(PAnsiChar(LEmpty)));
  Assert.AreEqual('', TDelphiRoutines.PascalText(PAnsiChar(LEmpty), 5));
end;

procedure TTestCommonWords.DovrebbeCopiareAlPiuIlNumeroDiCaratteriChiesto;
var
  LBuffer: array[0..7] of Char;
begin
  TDelphiRoutines.StrLCopy(@LBuffer[0], 'abcdef', 3);
  Assert.AreEqual('abc', string(PChar(@LBuffer[0])));
end;

end.
