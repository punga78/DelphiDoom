{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of sprintf (TTextFormatter)                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.TextFormatter;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes,
  System.SysUtils,
  DUnitX.TestFramework;

type
  /// <summary>
  ///   The text that sprintf makes of a corpus of formats and arguments is the same as the text of the old code
  ///   (golden file made with TDelphiRoutines.sprintf before it was moved): flags, width, precision, the
  ///   specifiers of Delphi, the ones of C that Delphi does not have (they raise), missing arguments, long texts
  /// </summary>
  [TestFixture]
  [Category('common')]
  TTestTextFormatter = class(TObject)
  strict private
    FSavedSettings: TFormatSettings;
    FLines: TStringList;
    procedure Run(const AId, AFormat: string; const AArguments: array of const);
    procedure FillCorpus;
    procedure ApplyWin64Lines(const ALines: TStringList);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareLoStessoTestoDelVecchioCodiceSulCorpus;
    [Test]
    procedure DovrebbeDareLoStessoRisultatoDiFormatESprintf;
    [Test]
    procedure DovrebbeDareStringaVuotaConFormatoVuoto;
    [Test]
    procedure DovrebbeLasciareInvariatoUnFormatoSenzaSpecificatori;
    [Test]
    procedure DovrebbeSollevareEConvertErrorSeMancaUnArgomento;
    [Test]
    procedure DovrebbeSollevareEConvertErrorPerISpecificatoriDiCCheDelphiNonHa;
    [Test]
    procedure DovrebbeDareLeCifreEsadecimaliSempreMaiuscole;
    [Test]
    procedure DovrebbeUsareLeImpostazioniGlobaliPerIlSeparatoreDecimale;
    [Test]
    procedure DovrebbeFormattareUnPuntatoreConLaLarghezzaDellaPiattaforma;
    [Test]
    procedure DovrebbeConvertireUnaAnsiStringConLaPaginaDiCodiciDelSistema;
    [Test]
    procedure DovrebbeFormattareUnaStringaLunga;
  end;

implementation

uses
  System.Math,
  d_delphi,
  DelphiDoom.Text.Formatter,
  DelphiDoom.Tests.Shared.Files;

const
  GOLDEN_AREA = 'Common';
  GOLDEN_FILE = 'TextFormatter.golden.txt';
  GOLDEN_FILE_WIN64 = 'TextFormatter.golden.win64.txt';

procedure TTestTextFormatter.Setup;
begin
  FSavedSettings := FormatSettings;
  // the old code reads the global format settings: the corpus fixes them (kept defect, see the unit)
  FormatSettings.DecimalSeparator := '.';
  FormatSettings.ThousandSeparator := ',';
  FormatSettings.CurrencyString := '$';
  FormatSettings.CurrencyFormat := 0;
  FormatSettings.NegCurrFormat := 0;
  FormatSettings.CurrencyDecimals := 2;
  FLines := TStringList.Create;
end;

procedure TTestTextFormatter.TearDown;
begin
  FreeAndNil(FLines);
  FormatSettings := FSavedSettings;
end;

// The golden is a text file: what is not printable ASCII is written as \xHHHH
function EscapeText(const AText: string): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 1 to Length(AText) do
    if (Ord(AText[LIndex]) < 32) or (Ord(AText[LIndex]) > 126) or (AText[LIndex] = '\') then
      Result := Result + '\x' + IntToHex(Ord(AText[LIndex]), 4)
    else
      Result := Result + AText[LIndex];
end;

procedure TTestTextFormatter.Run(const AId, AFormat: string; const AArguments: array of const);
var
  LText: string;
begin
  try
    TTextFormatter.Sprintf(LText, AFormat, AArguments);
    FLines.Add(AId + ' [' + EscapeText(LText) + ']');
  except
    on LError: Exception do
      FLines.Add(AId + ' !' + LError.ClassName + ': ' + EscapeText(LError.Message));
  end;
end;

procedure TTestTextFormatter.FillCorpus;
var
  LLong: string;
begin
  // integers: flags, width, precision
  Run('d01', '%d', [42]);
  Run('d02', '%d', [-42]);
  Run('d03', '%5d', [42]);
  Run('d04', '%-5d|', [42]);
  Run('d05', '%05d', [42]);
  Run('d06', '%05d', [-42]);
  Run('d07', '%.5d', [42]);
  Run('d08', '%8.5d', [-42]);
  Run('d09', '%+d', [42]);
  Run('d10', '% d', [42]);
  Run('d11', '%d', [High(Integer)]);
  Run('d12', '%d', [Low(Integer)]);
  Run('d13', '%d', [Int64(9223372036854775807)]);
  Run('d14', '%d', [Int64(-9223372036854775807) - 1]);
  Run('d15', '%u', [Cardinal($FFFFFFFF)]);
  Run('d16', '%u', [-1]);
  Run('d17', '%u', [Int64(-1)]);
  Run('d18', '%d', [Cardinal($FFFFFFFF)]);
  Run('d19', '%d', [Byte(200)]);
  Run('d20', '%d', [ShortInt(-100)]);
  Run('d21', '%d', [Word(65535)]);
  Run('d22', '%d', [SmallInt(-32768)]);
  Run('d23', '%d', [0]);
  Run('d24', '%.0d', [0]);
  Run('d25', '%*d', [6, 42]);
  Run('d26', '%-*d|', [6, 42]);
  Run('d27', '%*.*d', [8, 4, 42]);
  Run('d28', '%.*d', [4, 7]);
  Run('d29', '%d', [True]);
  Run('d30', '%d', [3.5]);
  Run('d31', '%d', ['text']);
  Run('d32', '%d%%', [50]);
  Run('d33', '%dx%d', [320, 200]);
  Run('d34', '%d %d %d', [1, 2, 3]);
  Run('d35', '%d', [1, 2, 3]);
  Run('d36', '%2:d %1:d %0:d', [1, 2, 3]);
  Run('d37', '%1:d %1:d', [1, 2]);
  Run('d38', '%3:d', [1, 2]);
  Run('d39', '%-1:d', [1, 2]);

  // unsigned, hexadecimal
  Run('x01', '%x', [255]);
  Run('x02', '%X', [255]);
  Run('x03', '%8x', [255]);
  Run('x04', '%.8x', [255]);
  Run('x05', '%-8x|', [255]);
  Run('x06', '%08x', [255]);
  Run('x07', '%x', [-1]);
  Run('x08', '%x', [Int64(-1)]);
  Run('x09', '%x', [Cardinal($DEADBEEF)]);
  Run('x10', '%X', [Int64($123456789ABCDEF)]);
  Run('x11', '%x', [0]);
  Run('x12', '%.0x', [0]);
  Run('x13', '%2x', [$12345]);
  Run('x14', '%x', ['text']);
  Run('x15', '%x', [1.5]);
  Run('x16', '%#x', [255]);
  Run('x17', '0x%x', [255]);
  Run('x18', '$%x', [255]);

  // strings
  Run('s01', '%s', ['text']);
  Run('s02', '%10s|', ['text']);
  Run('s03', '%-10s|', ['text']);
  Run('s04', '%.2s', ['text']);
  Run('s05', '%10.2s|', ['text']);
  Run('s06', '%-10.2s|', ['text']);
  Run('s07', '%s', ['']);
  Run('s08', '%5s|', ['']);
  Run('s09', '%.0s|', ['text']);
  Run('s10', '%*s|', [8, 'ab']);
  Run('s11', '%-*s|', [8, 'ab']);
  Run('s12', '%.*s', [3, 'abcdef']);
  Run('s13', '%s', [AnsiString('ansi')]);
  Run('s14', '%s', [PAnsiChar('pansi')]);
  Run('s15', '%s', [PChar('pwide')]);
  Run('s16', '%s', [WideString('widestring')]);
  Run('s17', '%s', [UnicodeString('unicode')]);
  Run('s18', '%s', [ShortString('short')]);
  Run('s19', '%s', ['a' + #$00E8 + 'b']);
  Run('s20', '%s', [#$20AC + 'uro']);
  Run('s21', '%5s|', [#$00E8]);
  Run('s22', '%s', ['a%sb']);
  Run('s23', '%s%s', ['a', 'b']);
  Run('s24', '%s-%s', ['a']);
  Run('s25', '%s', [42]);
  Run('s26', '%s', [3.25]);
  Run('s27', '%s', [True]);
  Run('s28', '%s', ['x', 'y']);
  Run('s29', '%s', [nil]);
  Run('s30', '%s', [Pointer(nil)]);
  Run('s31', '%s', [TObject(nil)]);
  Run('s32', '%s', [TClass(nil)]);
  Run('s33', '%s', [Currency(12.5)]);
  Run('s34', '%s', [WideChar('w')]);
  Run('s35', '%s', [AnsiChar('a')]);
  Run('s36', '%s', [Char('c')]);
  Run('s37', '%s', ['tab' + #9 + 'cr' + #13 + #10 + 'end']);
  Run('s38', '%s', [#0]);
  Run('s39', '[%s]', ['a' + #0 + 'b']);
  Run('s40', '%2:s%1:s%0:s', ['a', 'b', 'c']);
  Run('s41', '%0:s%0:s', ['dup']);
  Run('s42', '%s', [PChar(nil)]);
  Run('s43', '%s', [PAnsiChar(nil)]);

  // characters and the specifiers of C that Delphi has not: they raise
  Run('c01', '%c', ['a']);
  Run('c02', '%c', [65]);
  Run('c03', '%i', [42]);
  Run('c04', '%o', [8]);
  Run('c05', '%b', [5]);
  Run('c06', '%ld', [42]);
  Run('c07', '%lu', [42]);
  Run('c08', '%hd', [42]);
  Run('c09', '%lld', [Int64(42)]);
  Run('c10', '%a', [1.0]);
  Run('c11', '%y', [1]);
  Run('c12', '%', [1]);
  Run('c13', 'abc%', []);
  Run('c14', '%5', [1]);
  Run('c15', '%-', [1]);
  Run('c16', '%.', [1]);
  Run('c17', '%*', [1]);
  Run('c18', '%$d', [1]);
  Run('c19', '%1:', [1, 2]);
  Run('c20', '%z', []);
  Run('c21', '%5.d', [7]);
  Run('c22', '%-+5d|', [7]);
  Run('c23', '%+5d', [7]);
  Run('c24', '%#d', [7]);
  Run('c25', '%0d', [7]);
  Run('c26', '%00d', [7]);
  Run('c27', '%d%', [7]);
  Run('c28', '%%', []);
  Run('c29', '%%%%', []);
  Run('c30', '%%d', [5]);
  Run('c31', '100%%', []);
  Run('c32', '%5%', []);
  Run('c33', '%-5%|', []);
  Run('c34', '%.2%', []);

  // floating point
  Run('f01', '%f', [1.5]);
  Run('f02', '%.2f', [1.005]);
  Run('f03', '%.2f', [2.675]);
  Run('f04', '%.0f', [0.5]);
  Run('f05', '%.0f', [1.5]);
  Run('f06', '%.0f', [2.5]);
  Run('f07', '%8.3f', [3.14159]);
  Run('f08', '%-8.3f|', [3.14159]);
  Run('f09', '%08.3f', [3.14159]);
  Run('f10', '%+.1f', [3.14159]);
  Run('f11', '%f', [-0.0]);
  Run('f12', '%f', [0.0]);
  Run('f13', '%.3f', [-0.0004]);
  Run('f14', '%f', [123456789.123456789]);
  Run('f15', '%.10f', [1.0 / 3.0]);
  Run('f16', '%.20f', [0.1]);
  Run('f17', '%f', [1.0e300]);
  Run('f18', '%f', [1.0e-300]);
  Run('f19', '%.15f', [1.0e-5]);
  Run('f20', '%f', [Single(0.1)]);
  Run('f21', '%.7f', [Single(0.1)]);
  Run('f22', '%f', [Extended(0.1)]);
  Run('f23', '%f', [Currency(12.3456)]);
  Run('f24', '%f', [42]);
  Run('f25', '%f', ['1.5']);
  Run('f26', '%e', [12345.6789]);
  Run('f27', '%.2e', [12345.6789]);
  Run('f28', '%E', [0.000123]);
  Run('f29', '%12.4e|', [12345.6789]);
  Run('f30', '%-12.4e|', [12345.6789]);
  Run('f31', '%e', [0.0]);
  Run('f32', '%e', [-1.0]);
  Run('f33', '%.0e', [5.5]);
  Run('f34', '%g', [0.0001]);
  Run('f35', '%g', [123456789.0]);
  Run('f36', '%.3g', [1234.5678]);
  Run('f37', '%.10g', [1234.5678]);
  Run('f38', '%g', [100000.0]);
  Run('f39', '%g', [1.0e15]);
  Run('f40', '%g', [1.0e16]);
  Run('f41', '%g', [0.5]);
  Run('f42', '%G', [1.0e-10]);
  Run('f43', '%g', [0.0]);
  Run('f44', '%10g|', [3.5]);
  Run('f45', '%-10g|', [3.5]);
  Run('f46', '%n', [1234567.891]);
  Run('f47', '%.1n', [1234567.891]);
  Run('f48', '%.0n', [1234567.891]);
  Run('f49', '%12n|', [1234.5]);
  Run('f50', '%n', [-1234.5]);
  Run('f51', '%n', [12]);
  Run('f52', '%m', [1234.5]);
  Run('f53', '%m', [-1234.5]);
  Run('f54', '%.0m', [1234.5]);
  Run('f55', '%12m|', [1234.5]);
  Run('f56', '%m', [Currency(99.99)]);
  Run('f57', '%f%%', [99.5]);
  Run('f58', '%.2f %.2f', [1.0, 2.0]);
  Run('f59', '%.3f', [Extended(NaN)]);
  Run('f60', '%f', [Double(Infinity)]);
  Run('f61', '%f', [Double(NegInfinity)]);
  Run('f62', '%e', [Double(Infinity)]);
  Run('f63', '%g', [Double(NaN)]);
  Run('f64', '%d', [Round(2.5)]);
  Run('f65', '%.1f', [0.05]);
  Run('f66', '%.1f', [0.15]);
  Run('f67', '%.1f', [0.25]);
  Run('f68', '%.1f', [0.35]);
  Run('f69', '%.2f', [-1.005]);
  Run('f70', '%7.2f|', [-1.5]);

  // the usual engine formats
  Run('e01', 'Internal Error No %d (%s at %s)'#13#10, [3, 'EAccessViolation', 'p_map.pas']);
  Run('e02', 'M_%d%s', [1, 'A']);
  Run('e03', '%s%.2d', ['MAP', 7]);
  Run('e04', 'E%dM%d', [1, 9]);
  Run('e05', 'STCFN%.3d', [33]);
  Run('e06', 'WIMAP%d', [2]);
  Run('e07', '%dx%d', [640, 400]);
  Run('e08', '%d:%.2d', [3, 5]);
  Run('e09', '~%scdata/map%d.wad', ['DEVMAPS\', 3]);
  Run('e10', '%s: %d/%d', ['Kills', 10, 20]);
  Run('e11', '%.4d', [-3]);
  Run('e12', '%5.1f%%', [99.04]);
  Run('e13', 'savegame%.2d.dsg', [5]);
  Run('e14', '%s'#13#10, ['line']);
  Run('e15', '%s'#10, ['line']);
  Run('e16', '%3d%%', [7]);
  Run('e17', '%-20s%s', ['name', 'value']);
  Run('e18', '%d.%d', [1, 2]);
  Run('e19', '%.3d.%.3d', [1, 2]);
  Run('e20', 'x=%d y=%d z=%d angle=%d', [1, -2, 3, 359]);

  // long texts
  LLong := StringOfChar('x', 5000);
  Run('l01', '%s', [LLong]);
  Run('l02', '%.4999s', [LLong]);
  Run('l03', '%5100s', [LLong]);
  Run('l04', '%-5100s|', [LLong]);
  Run('l05', '%s%s', [LLong, LLong]);
  Run('l06', '[%s]', [LLong]);
  Run('l07', '%10000d', [1]);
  Run('l08', '%-10000d|', [1]);
  Run('l09', '%.9999d', [1]);
  Run('l10', StringOfChar('a', 300) + '%d' + StringOfChar('b', 300), [5]);
  Run('l11', StringOfChar('%', 100), []);
  Run('l12', StringOfChar('%', 101), []);
  Run('l13', '', []);
  Run('l14', '', [1, 2, 3]);
  Run('l15', ' ', []);
  Run('l16', 'no specifier', []);
  Run('l17', 'no specifier', [1]);
  Run('l18', #0, []);
  Run('l19', 'a' + #0 + '%d', [1]);
end;

procedure TTestTextFormatter.ApplyWin64Lines(const ALines: TStringList);
var
  LOverrides: TStringList;
  LOverride: Integer;
  LIndex: Integer;
  LId: string;
begin
  LOverrides := TTestFiles.Lines(TTestFiles.DataFile(GOLDEN_AREA, GOLDEN_FILE_WIN64), TEncoding.ASCII);
  try
    for LOverride := 0 to LOverrides.Count - 1 do
    begin
      // the id and the space after it
      LId := Copy(LOverrides[LOverride], 1, Pos(' ', LOverrides[LOverride]));
      for LIndex := 0 to ALines.Count - 1 do
        if Copy(ALines[LIndex], 1, Length(LId)) = LId then
          ALines[LIndex] := LOverrides[LOverride];
    end;
  finally
    LOverrides.Free;
  end;
end;

procedure TTestTextFormatter.DovrebbeDareLoStessoTestoDelVecchioCodiceSulCorpus;
var
  LGolden: TStringList;
  LIndex: Integer;
begin
  FillCorpus;
  LGolden := TTestFiles.Lines(TTestFiles.DataFile(GOLDEN_AREA, GOLDEN_FILE), TEncoding.ASCII);
  try
    // Extended is 10 bytes at 32 bit and the same as Double at 64 bit: a few roundings differ (the old code too)
    if SizeOf(Pointer) = 8 then
      ApplyWin64Lines(LGolden);
    // the golden is the output of the old code; the first line of the corpus that changed is shown
    Assert.AreEqual(LGolden.Count, FLines.Count, 'number of lines');
    for LIndex := 0 to LGolden.Count - 1 do
      Assert.AreEqual(LGolden[LIndex], FLines[LIndex]);
  finally
    LGolden.Free;
  end;
end;

procedure TTestTextFormatter.DovrebbeDareLoStessoRisultatoDiFormatESprintf;
var
  LText: string;
begin
  TTextFormatter.Sprintf(LText, '%s=%.2f', ['pi', 3.14159]);
  Assert.AreEqual(LText, TTextFormatter.Format('%s=%.2f', ['pi', 3.14159]));
  Assert.AreEqual('pi=3.14', LText);
end;

procedure TTestTextFormatter.DovrebbeDareStringaVuotaConFormatoVuoto;
var
  LText: string;
begin
  LText := 'previous';
  TTextFormatter.Sprintf(LText, '', [1, 2]);
  Assert.AreEqual('', LText);
end;

procedure TTestTextFormatter.DovrebbeLasciareInvariatoUnFormatoSenzaSpecificatori;
var
  LText: string;
begin
  TTextFormatter.Sprintf(LText, 'plain text 100', []);
  Assert.AreEqual('plain text 100', LText);
end;

procedure TTestTextFormatter.DovrebbeSollevareEConvertErrorSeMancaUnArgomento;
begin
  Assert.WillRaise(
    procedure
    var
      LText: string;
    begin
      TTextFormatter.Sprintf(LText, '%d %d', [1]);
    end,
    EConvertError);
end;

procedure TTestTextFormatter.DovrebbeSollevareEConvertErrorPerISpecificatoriDiCCheDelphiNonHa;
var
  LText: string;
begin
  // kept defect: %i, %c and %lu are specifiers of C; a caller that wrote them would raise
  Assert.WillRaise(
    procedure
    begin
      TTextFormatter.Sprintf(LText, '%i', [1]);
    end,
    EConvertError);
  Assert.WillRaise(
    procedure
    begin
      TTextFormatter.Sprintf(LText, '%c', ['a']);
    end,
    EConvertError);
end;

procedure TTestTextFormatter.DovrebbeDareLeCifreEsadecimaliSempreMaiuscole;
var
  LText: string;
begin
  // kept defect: %x is %X in Delphi
  TTextFormatter.Sprintf(LText, '%x', [$abcdef]);
  Assert.AreEqual('ABCDEF', LText);
end;

procedure TTestTextFormatter.DovrebbeUsareLeImpostazioniGlobaliPerIlSeparatoreDecimale;
var
  LText: string;
begin
  // kept defect: the global format settings are read (ftoa of d_delphi changes them for the whole program)
  FormatSettings.DecimalSeparator := ',';
  TTextFormatter.Sprintf(LText, '%.1f', [1.5]);
  Assert.AreEqual('1,5', LText);
end;

procedure TTestTextFormatter.DovrebbeFormattareUnPuntatoreConLaLarghezzaDellaPiattaforma;
var
  LText: string;
begin
  // %p is not in the golden: it has 8 digits at 32 bit and 16 at 64 bit
  TTextFormatter.Sprintf(LText, '%p', [Pointer(nil)]);
  Assert.AreEqual(SizeOf(Pointer) * 2, Length(LText));
end;

procedure TTestTextFormatter.DovrebbeConvertireUnaAnsiStringConLaPaginaDiCodiciDelSistema;
var
  LAnsi: AnsiString;
  LText: string;
begin
  // the bytes of an AnsiString become characters with the system code page: the expected text is made the same way
  LAnsi := AnsiString(#$C3#$A8);
  TTextFormatter.Sprintf(LText, '%s', [LAnsi]);
  Assert.AreEqual(string(LAnsi), LText);
end;

procedure TTestTextFormatter.DovrebbeFormattareUnaStringaLunga;
var
  LLong: string;
  LText: string;
begin
  LLong := StringOfChar('y', 100000);
  TTextFormatter.Sprintf(LText, '<%s>', [LLong]);
  Assert.AreEqual(100002, Length(LText));
end;

end.
