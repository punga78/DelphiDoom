{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the conversions and small maths of d_delphi             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.Conversions;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework;

type
  /// <summary>itoa, atoi, atof and the range and bit routines of TDelphiRoutines</summary>
  [TestFixture]
  [Category('common')]
  TTestCommonConversions = class(TObject)
  strict private
    FSettings: TFormatSettings;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeScrivereGliInteriConESenzaSegno;
    [Test]
    procedure DovrebbeScrivereINumeriConIlPunto;
    [Test]
    procedure DovrebbeFormattareConSfmt;
    [Test]
    [TestCase('decimale', '123,123')]
    [TestCase('negativo', '-5,-5')]
    [TestCase('esadecimale', '0x1F,31')]
    [TestCase('esadecimale negativo', '-0x10,-16')]
    [TestCase('cancelletto', '#10,10')]
    [TestCase('non numero', 'abc,0')]
    [TestCase('esadecimale errato', '0xZZ,0')]
    [TestCase('cancelletto errato', '#zz,0')]
    procedure DovrebbeLeggereUnIntero(const AText: string; const AExpected: Integer);
    [Test]
    [TestCase('decimale', '123,123')]
    [TestCase('cancelletto', '#10,10')]
    [TestCase('non numero', 'abc,77')]
    [TestCase('esadecimale errato', '0xZZ,77')]
    [TestCase('meno esadecimale errato', '-0xZZ,77')]
    [TestCase('cancelletto errato', '#zz,77')]
    procedure DovrebbeUsareIlPredefinitoSeNonEUnIntero(const AText: string; const AExpected: Integer);
    [Test]
    procedure DovrebbeLeggereGliInteriSenzaSegno;
    [Test]
    procedure DovrebbeLeggereINumeriConPuntoOVirgola;
    [Test]
    procedure DovrebbeUsareIlPredefinitoSeNonEUnNumero;
    [Test]
    procedure DovrebbeRiconoscereGliInteri;
    [Test]
    procedure DovrebbeRiconoscereINumeriConVirgola;
    [Test]
    procedure DovrebbeRiempireDiZeriASinistra;
    [Test]
    procedure DovrebbeScegliereConDecide;
    [Test]
    procedure DovrebbeDireSeUnValoreStaTraIDueEstremiInQualsiasiOrdine;
    [Test]
    procedure DovrebbeLimitareUnValoreAgliEstremi;
    [Test]
    procedure DovrebbeTrovareMinimoEMassimo;
    [Test]
    procedure DovrebbeSpostareIBitConESenzaSegno;
    [Test]
    procedure DovrebbeCalcolareTangenteEValoreAssoluto;
    [Test]
    procedure DovrebbeFormattareUnaData;
  end;

implementation

uses
  d_delphi;

procedure TTestCommonConversions.Setup;
begin
  // ftoa e atof cambiano le impostazioni globali: vanno ripristinate
  FSettings := FormatSettings;
end;

procedure TTestCommonConversions.TearDown;
begin
  FormatSettings := FSettings;
end;

procedure TTestCommonConversions.DovrebbeScrivereGliInteriConESenzaSegno;
begin
  Assert.AreEqual('-42', TDelphiRoutines.itoa(-42));
  Assert.AreEqual('4294967295', TDelphiRoutines.uitoa($FFFFFFFF));
end;

procedure TTestCommonConversions.DovrebbeScrivereINumeriConIlPunto;
begin
  FormatSettings.DecimalSeparator := ',';
  Assert.AreEqual('1.5', TDelphiRoutines.ftoa(1.5));
end;

procedure TTestCommonConversions.DovrebbeFormattareConSfmt;
begin
  Assert.AreEqual('a=3 b', TDelphiRoutines.sfmt('a=%d %s', [3, 'b']));
end;

procedure TTestCommonConversions.DovrebbeLeggereUnIntero(const AText: string; const AExpected: Integer);
begin
  Assert.AreEqual(AExpected, TDelphiRoutines.atoi(AText));
end;

procedure TTestCommonConversions.DovrebbeUsareIlPredefinitoSeNonEUnIntero(const AText: string; const AExpected: Integer);
begin
  Assert.AreEqual(AExpected, TDelphiRoutines.atoi(AText, 77));
end;

procedure TTestCommonConversions.DovrebbeLeggereGliInteriSenzaSegno;
begin
  Assert.AreEqual(Int64(12), Int64(TDelphiRoutines.atoui('12')));
  Assert.AreEqual(Int64(12), Int64(TDelphiRoutines.atoui('12', 5)));
  Assert.AreEqual(Int64(255), Int64(TDelphiRoutines.atoui('0xFF')));
  Assert.AreEqual(Int64(9), Int64(TDelphiRoutines.atoui('#9')));
  Assert.AreEqual(Int64(9), Int64(TDelphiRoutines.atoui('#9', 5)));
  Assert.AreEqual(Int64(0), Int64(TDelphiRoutines.atoui('x')));
  Assert.AreEqual(Int64(0), Int64(TDelphiRoutines.atoui('#x')));
  Assert.AreEqual(Int64(5), Int64(TDelphiRoutines.atoui('x', 5)));
  Assert.AreEqual(Int64(5), Int64(TDelphiRoutines.atoui('0xZZ', 5)));
end;

procedure TTestCommonConversions.DovrebbeLeggereINumeriConPuntoOVirgola;
begin
  Assert.AreEqual(1.5, Double(TDelphiRoutines.atof('1.5')), 0.0001);
  Assert.AreEqual(1.5, Double(TDelphiRoutines.atof('1,5')), 0.0001);
  Assert.AreEqual(2.25, Double(TDelphiRoutines.atof('2,25', 9)), 0.0001);
  Assert.AreEqual(2.25, Double(TDelphiRoutines.atof('2.25', 9)), 0.0001);
end;

procedure TTestCommonConversions.DovrebbeUsareIlPredefinitoSeNonEUnNumero;
begin
  Assert.AreEqual(0.0, Double(TDelphiRoutines.atof('abc')), 0.0001);
  Assert.AreEqual(2.5, Double(TDelphiRoutines.atof('abc', 2.5)), 0.0001);
end;

procedure TTestCommonConversions.DovrebbeRiconoscereGliInteri;
begin
  Assert.IsTrue(TDelphiRoutines.StrIsInteger('123'));
  Assert.IsTrue(TDelphiRoutines.StrIsInteger('-123'));
  Assert.IsTrue(TDelphiRoutines.StrIsLongWord('0'));
  Assert.IsFalse(TDelphiRoutines.StrIsInteger(''));
  Assert.IsFalse(TDelphiRoutines.StrIsInteger('-'));
  Assert.IsFalse(TDelphiRoutines.StrIsLongWord('-1'));
  Assert.IsFalse(TDelphiRoutines.StrIsLongWord('12a'));
end;

procedure TTestCommonConversions.DovrebbeRiconoscereINumeriConVirgola;
begin
  Assert.IsTrue(TDelphiRoutines.StrIsFloat('-1.5'));
  Assert.IsTrue(TDelphiRoutines.StrIsFloat('1,5'));
  Assert.IsTrue(TDelphiRoutines.StrIsFloat('7'));
  Assert.IsFalse(TDelphiRoutines.StrIsFloat(''));
  Assert.IsFalse(TDelphiRoutines.StrIsFloat('1.2.3'));
  Assert.IsFalse(TDelphiRoutines.StrIsFloat('1e5'));
end;

procedure TTestCommonConversions.DovrebbeRiempireDiZeriASinistra;
begin
  Assert.AreEqual('007', TDelphiRoutines.IntToStrZfill(3, 7));
  Assert.AreEqual('1234', TDelphiRoutines.IntToStrZfill(3, 1234));
end;

procedure TTestCommonConversions.DovrebbeScegliereConDecide;
var
  LFirst, LSecond: Integer;
begin
  Assert.AreEqual(1, TDelphiRoutines.intval(True));
  Assert.AreEqual(0, TDelphiRoutines.intval(False));
  Assert.AreEqual(1, TDelphiRoutines.decide(True, 1, 2));
  Assert.AreEqual(2, TDelphiRoutines.decide(False, 1, 2));
  Assert.IsTrue(TDelphiRoutines.decide(True, True, False));
  Assert.IsFalse(TDelphiRoutines.decide(False, True, False));
  Assert.AreEqual('a', TDelphiRoutines.decide(True, 'a', 'b'));
  Assert.AreEqual('b', TDelphiRoutines.decide(False, 'a', 'b'));
  Assert.IsTrue(TDelphiRoutines.decide(True, Pointer(@LFirst), Pointer(@LSecond)) = @LFirst);
  Assert.IsTrue(TDelphiRoutines.decide(False, Pointer(@LFirst), Pointer(@LSecond)) = @LSecond);
  Assert.AreEqual(1, TDelphiRoutines.decide(5, 1, 2));
  Assert.AreEqual(2, TDelphiRoutines.decide(0, 1, 2));
  Assert.IsTrue(TDelphiRoutines.decide(5, True, False));
  Assert.IsFalse(TDelphiRoutines.decide(0, True, False));
  Assert.AreEqual('a', TDelphiRoutines.decide(5, 'a', 'b'));
  Assert.AreEqual('b', TDelphiRoutines.decide(0, 'a', 'b'));
  Assert.IsTrue(TDelphiRoutines.decide(5, Pointer(@LFirst), Pointer(@LSecond)) = @LFirst);
  Assert.IsTrue(TDelphiRoutines.decide(0, Pointer(@LFirst), Pointer(@LSecond)) = @LSecond);
end;

procedure TTestCommonConversions.DovrebbeDireSeUnValoreStaTraIDueEstremiInQualsiasiOrdine;
begin
  Assert.IsTrue(TDelphiRoutines.IsIntegerInRange(5, 1, 10));
  Assert.IsTrue(TDelphiRoutines.IsIntegerInRange(5, 10, 1));
  Assert.IsFalse(TDelphiRoutines.IsIntegerInRange(11, 10, 1));
  Assert.IsTrue(TDelphiRoutines.IsLongWordInRange(5, 1, 10));
  Assert.IsTrue(TDelphiRoutines.IsLongWordInRange(10, 10, 1));
  Assert.IsFalse(TDelphiRoutines.IsLongWordInRange(0, 1, 10));
  Assert.IsTrue(TDelphiRoutines.IsFloatInRange(0.5, 0, 1));
  Assert.IsTrue(TDelphiRoutines.IsFloatInRange(0.5, 1, 0));
  Assert.IsFalse(TDelphiRoutines.IsFloatInRange(2, 0, 1));
  Assert.IsTrue(TDelphiRoutines.IsDoubleInRange(0.5, 0, 1));
  Assert.IsTrue(TDelphiRoutines.IsDoubleInRange(0.5, 1, 0));
  Assert.IsFalse(TDelphiRoutines.IsDoubleInRange(-1, 0, 1));
  Assert.IsTrue(TDelphiRoutines.IsExtendedInRange(0.5, 0, 1));
  Assert.IsTrue(TDelphiRoutines.IsExtendedInRange(1, 1, 0));
  Assert.IsFalse(TDelphiRoutines.IsExtendedInRange(1.5, 1, 0));
end;

procedure TTestCommonConversions.DovrebbeLimitareUnValoreAgliEstremi;
begin
  Assert.AreEqual(1, TDelphiRoutines.GetIntegerInRange(-3, 1, 10));
  Assert.AreEqual(10, TDelphiRoutines.GetIntegerInRange(30, 1, 10));
  Assert.AreEqual(4, TDelphiRoutines.GetIntegerInRange(4, 1, 10));
  Assert.AreEqual(1, TDelphiRoutines.GetInt64InRange(-3, 1, 10));
  Assert.AreEqual(10, TDelphiRoutines.GetInt64InRange(Int64($100000000), 1, 10));
  Assert.AreEqual(4, TDelphiRoutines.GetInt64InRange(4, 1, 10));
  Assert.AreEqual(1, TDelphiRoutines.ibetween(0, 1, 10));
  Assert.AreEqual(10, TDelphiRoutines.ibetween(11, 1, 10));
  Assert.AreEqual(5, TDelphiRoutines.ibetween(5, 1, 10));
end;

procedure TTestCommonConversions.DovrebbeTrovareMinimoEMassimo;
begin
  Assert.AreEqual(2, TDelphiRoutines.MinI(2, 3));
  Assert.AreEqual(2, TDelphiRoutines.MinI(3, 2));
  Assert.AreEqual(3, TDelphiRoutines.MaxI(2, 3));
  Assert.AreEqual(3, TDelphiRoutines.MaxI(3, 2));
  Assert.AreEqual(9, TDelphiRoutines.Max3I(9, 2, 3));
  Assert.AreEqual(9, TDelphiRoutines.Max3I(1, 9, 3));
  Assert.AreEqual(9, TDelphiRoutines.Max3I(1, 2, 9));
end;

procedure TTestCommonConversions.DovrebbeSpostareIBitConESenzaSegno;
begin
  Assert.AreEqual(8, TDelphiRoutines._SHL(1, 3));
  Assert.AreEqual(Int64(8), Int64(TDelphiRoutines._SHLW(1, 3)));
  // lo spostamento a destra conserva il segno, quello "W" no
  Assert.AreEqual(-4, TDelphiRoutines._SHR(-8, 1));
  Assert.AreEqual(-4, TDelphiRoutines._SHR1(-8));
  Assert.AreEqual(-2, TDelphiRoutines._SHR2(-8));
  Assert.AreEqual(-1, TDelphiRoutines._SHR3(-8));
  Assert.AreEqual(-1, TDelphiRoutines._SHR4(-8));
  Assert.AreEqual(-2, TDelphiRoutines._SHR7(-256));
  Assert.AreEqual(-1, TDelphiRoutines._SHR8(-256));
  Assert.AreEqual(-1, TDelphiRoutines._SHR14(-16384));
  Assert.AreEqual(Int64($7FFFFFFF), Int64(TDelphiRoutines._SHRW($FFFFFFFF, 1)));
end;

procedure TTestCommonConversions.DovrebbeCalcolareTangenteEValoreAssoluto;
begin
  Assert.AreEqual(1.0, Double(TDelphiRoutines.tan(Pi / 4)), 0.00001);
  Assert.AreEqual(0.0, Double(d_delphi.tan(0)), 0.00001);
  Assert.AreEqual(2.0, Double(TDelphiRoutines.fabs(-2)), 0.00001);
  Assert.AreEqual(2.0, Double(TDelphiRoutines.fabs(2)), 0.00001);
end;

procedure TTestCommonConversions.DovrebbeFormattareUnaData;
begin
  Assert.AreEqual('2026-03-05', TDelphiRoutines.formatDateTimeAsString('yyyy"-"mm"-"dd', EncodeDate(2026, 3, 5)));
  Assert.IsTrue(TDelphiRoutines.NowTime > EncodeDate(2000, 1, 1));
end;

end.
