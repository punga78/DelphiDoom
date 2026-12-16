{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the numbers of SVG read as fixed point numbers    }
{  (issue 217)                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.SvgNumberReader;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.SvgFixed, DelphiDoom.XcomSurface.SvgNumberReader;

type
  [TestFixture]
  [Category('XcomSvg')]
  TTestXcomSvgNumberReader = class
  public
    [Test]
    [TestCase('intero', '10,655360')]
    [TestCase('meta', '.5,32768')]
    [TestCase('negativo', '-1.5,-98304')]
    [TestCase('esponente', '1.5e2,9830400')]
    [TestCase('esponente negativo', '25e-1,163840')]
    [TestCase('arrotondato', '0.00001,1')]
    procedure DovrebbeLeggereIlNumero(const AText: string; AExpected: Int64);
    [Test]
    procedure INumeriAttaccatiDovrebberoEssereSeparati;
    [Test]
    procedure UnaPercentualeDovrebbeEssereDivisaPerCento;
    [Test]
    procedure LeBandiereDiUnArcoDovrebberoLeggersiSenzaSeparatori;
    [Test]
    procedure UnaListaDovrebbeSaltareLeUnita;
    [Test]
    procedure SenzaNumeroDovrebbeDareIlPredefinito;
  end;

implementation

procedure TTestXcomSvgNumberReader.DovrebbeLeggereIlNumero(const AText: string; AExpected: Int64);
var
  LReader: TXcomSvgNumberReader;
  LValue: Int64;
begin
  LReader := TXcomSvgNumberReader.Create(AText);
  Assert.IsTrue(LReader.TryReadNumber(LValue));
  Assert.AreEqual(AExpected, LValue);
end;

procedure TTestXcomSvgNumberReader.INumeriAttaccatiDovrebberoEssereSeparati;
var
  LValues: TArray<Int64>;
begin
  // '1-2' are two numbers, '0.5.5' too
  LValues := TXcomSvgNumberReader.NumbersOf('1-2 0.5.5,3');
  Assert.AreEqual(5, Integer(Length(LValues)));
  Assert.AreEqual(TXcomSvgFixed.ONE, LValues[0]);
  Assert.AreEqual(-2 * TXcomSvgFixed.ONE, LValues[1]);
  Assert.AreEqual(TXcomSvgFixed.ONE div 2, LValues[2]);
  Assert.AreEqual(TXcomSvgFixed.ONE div 2, LValues[3]);
  Assert.AreEqual(3 * TXcomSvgFixed.ONE, LValues[4]);
end;

procedure TTestXcomSvgNumberReader.UnaPercentualeDovrebbeEssereDivisaPerCento;
var
  LReader: TXcomSvgNumberReader;
  LValue: Int64;
  LPercent: Boolean;
begin
  LReader := TXcomSvgNumberReader.Create('50%');
  Assert.IsTrue(LReader.TryReadLength(LValue, LPercent));
  Assert.IsTrue(LPercent);
  Assert.AreEqual(TXcomSvgFixed.ONE div 2, LValue);
end;

procedure TTestXcomSvgNumberReader.LeBandiereDiUnArcoDovrebberoLeggersiSenzaSeparatori;
var
  LReader: TXcomSvgNumberReader;
  LFlag: Boolean;
  LValue: Int64;
begin
  LReader := TXcomSvgNumberReader.Create('011.5');
  Assert.IsTrue(LReader.TryReadFlag(LFlag));
  Assert.IsFalse(LFlag);
  Assert.IsTrue(LReader.TryReadFlag(LFlag));
  Assert.IsTrue(LFlag);
  Assert.IsTrue(LReader.TryReadNumber(LValue));
  Assert.AreEqual(TXcomSvgFixed.ONE * 3 div 2, LValue);
end;

procedure TTestXcomSvgNumberReader.UnaListaDovrebbeSaltareLeUnita;
var
  LValues: TArray<Int64>;
begin
  LValues := TXcomSvgNumberReader.NumbersOf('0 0 32px 40px');
  Assert.AreEqual(4, Integer(Length(LValues)));
  Assert.AreEqual(40 * TXcomSvgFixed.ONE, LValues[3]);
end;

procedure TTestXcomSvgNumberReader.SenzaNumeroDovrebbeDareIlPredefinito;
begin
  Assert.AreEqual(Int64(7), TXcomSvgNumberReader.NumberOf('auto', 7));
  Assert.AreEqual(Int64(7), TXcomSvgNumberReader.NumberOf('', 7));
end;

end.
