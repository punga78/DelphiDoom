{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the whole number arithmetic of the SVG            }
{  rasterizer (issue 217): roots, sines, arc tangents, rounding                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.SvgFixed;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.SvgFixed;

type
  [TestFixture]
  [Category('XcomSvg')]
  TTestXcomSvgFixed = class
  public
    [Test]
    procedure LaRadiceIntereDovrebbeEssereEsattaSuiQuadrati;
    [Test]
    procedure LaRadiceDiUnNumeroFissoDovrebbeAvereSediciBitDiFrazione;
    [Test]
    procedure IlSenoDovrebbeEssereGiustoNeiPuntiNoti;
    [Test]
    procedure LArcotangenteDovrebbeDareIQuadranti;
    [Test]
    procedure LeDivisioniDovrebberoArrotondareVersoIlBassoEVersoLAlto;
    [Test]
    procedure IGradiDovrebberoDiventareRadianti;
  end;

implementation

const
  ONE = TXcomSvgFixed.ONE;

procedure TTestXcomSvgFixed.LaRadiceIntereDovrebbeEssereEsattaSuiQuadrati;
begin
  Assert.AreEqual(Int64(0), TXcomSvgFixed.SqrtInt(0));
  Assert.AreEqual(Int64(1), TXcomSvgFixed.SqrtInt(3));
  Assert.AreEqual(Int64(12345), TXcomSvgFixed.SqrtInt(Int64(12345) * 12345));
  Assert.AreEqual(Int64(12344), TXcomSvgFixed.SqrtInt(Int64(12345) * 12345 - 1));
  Assert.AreEqual(Int64(3037000499), TXcomSvgFixed.SqrtInt(High(Int64)));
end;

procedure TTestXcomSvgFixed.LaRadiceDiUnNumeroFissoDovrebbeAvereSediciBitDiFrazione;
begin
  Assert.AreEqual(2 * ONE, TXcomSvgFixed.Sqrt(4 * ONE));
  Assert.AreEqual(ONE div 2, TXcomSvgFixed.Sqrt(ONE div 4));
  // the 3-4-5 triangle
  Assert.AreEqual(5 * ONE, TXcomSvgFixed.Length(3 * ONE, -4 * ONE));
end;

procedure TTestXcomSvgFixed.IlSenoDovrebbeEssereGiustoNeiPuntiNoti;
begin
  Assert.AreEqual(Int64(0), TXcomSvgFixed.Sin(0));
  Assert.IsTrue(Abs(TXcomSvgFixed.Sin(TXcomSvgFixed.HALF_PI) - ONE) <= 1);
  Assert.IsTrue(Abs(TXcomSvgFixed.Cos(0) - ONE) <= 1);
  // sin 30 = 1/2, sin -30 = -1/2, sin 210 = -1/2
  Assert.IsTrue(Abs(TXcomSvgFixed.Sin(TXcomSvgFixed.Radians(30 * ONE)) - ONE div 2) <= 2);
  Assert.IsTrue(Abs(TXcomSvgFixed.Sin(TXcomSvgFixed.Radians(-30 * ONE)) + ONE div 2) <= 2);
  Assert.IsTrue(Abs(TXcomSvgFixed.Sin(TXcomSvgFixed.Radians(210 * ONE)) + ONE div 2) <= 2);
  Assert.IsTrue(Abs(TXcomSvgFixed.Cos(TXcomSvgFixed.PI) + ONE) <= 1);
end;

procedure TTestXcomSvgFixed.LArcotangenteDovrebbeDareIQuadranti;
begin
  Assert.AreEqual(Int64(0), TXcomSvgFixed.ArcTan2(0, ONE));
  Assert.IsTrue(Abs(TXcomSvgFixed.ArcTan2(ONE, ONE) - TXcomSvgFixed.PI div 4) <= 1);
  Assert.IsTrue(Abs(TXcomSvgFixed.ArcTan2(ONE, 0) - TXcomSvgFixed.HALF_PI) <= 1);
  Assert.IsTrue(Abs(TXcomSvgFixed.ArcTan2(ONE, -ONE) - 3 * TXcomSvgFixed.PI div 4) <= 1);
  Assert.IsTrue(Abs(TXcomSvgFixed.ArcTan2(-ONE, -ONE) + 3 * TXcomSvgFixed.PI div 4) <= 1);
  Assert.IsTrue(Abs(TXcomSvgFixed.ArcTan2(0, -ONE) - TXcomSvgFixed.PI) <= 1);
  // a small angle, where the series is used without the reduction: atan(0.1) = 0.0996687
  Assert.IsTrue(Abs(TXcomSvgFixed.ArcTan2(ONE div 10, ONE) - 6532) <= 2);
end;

procedure TTestXcomSvgFixed.LeDivisioniDovrebberoArrotondareVersoIlBassoEVersoLAlto;
begin
  Assert.AreEqual(Int64(-2), TXcomSvgFixed.FloorDiv(-3, 2));
  Assert.AreEqual(Int64(1), TXcomSvgFixed.FloorDiv(3, 2));
  Assert.AreEqual(Int64(-1), TXcomSvgFixed.CeilDiv(-3, 2));
  Assert.AreEqual(Int64(2), TXcomSvgFixed.CeilDiv(3, 2));
  Assert.AreEqual(2, TXcomSvgFixed.Round(ONE * 3 div 2));
  Assert.AreEqual(-2, TXcomSvgFixed.Round(-ONE * 3 div 2));
end;

procedure TTestXcomSvgFixed.IGradiDovrebberoDiventareRadianti;
begin
  Assert.IsTrue(Abs(TXcomSvgFixed.Radians(180 * ONE) - TXcomSvgFixed.PI) <= 1);
  Assert.IsTrue(Abs(TXcomSvgFixed.Radians(90 * ONE) - TXcomSvgFixed.HALF_PI) <= 1);
end;

end.
