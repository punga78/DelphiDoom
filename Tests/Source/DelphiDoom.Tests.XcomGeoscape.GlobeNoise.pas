{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the noise of the clouds (issue 212): the same     }
{  value every time, in the range, smooth                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.GlobeNoise;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomGeoscape.GlobeNoise;

type
  [TestFixture]
  [Category('XcomGeoscape')]
  TTestXcomGlobeNoise = class
  public
    [Test]
    procedure LoStessoPuntoDovrebbeDareLoStessoValore;
    [Test]
    procedure IlValoreDovrebbeStareTraZeroEUno;
    [Test]
    procedure IlRumoreDovrebbeVariareDaUnPuntoAUnAltro;
    [Test]
    procedure DuePuntiVicinissimiDovrebberoDareValoriVicini;
    [Test]
    procedure IlFrattaleDovrebbeStareTraZeroEUno;
    [Test]
    procedure ZeroOttaveDovrebbeDareZero;
    [Test]
    procedure IPuntiNegativiDovrebberoEssereValidi;
  end;

implementation

procedure TTestXcomGlobeNoise.LoStessoPuntoDovrebbeDareLoStessoValore;
begin
  Assert.AreEqual(TXcomGlobeNoise.Value(1.37, -2.5, 8.11), TXcomGlobeNoise.Value(1.37, -2.5, 8.11), 0);
  Assert.AreEqual(TXcomGlobeNoise.Fractal(1.37, -2.5, 8.11, 4), TXcomGlobeNoise.Fractal(1.37, -2.5, 8.11, 4), 0);
end;

procedure TTestXcomGlobeNoise.IlValoreDovrebbeStareTraZeroEUno;
var
  LIndex: Integer;
  LValue: Double;
begin
  for LIndex := 0 to 999 do
  begin
    LValue := TXcomGlobeNoise.Value(LIndex * 0.37, LIndex * 0.11 - 50, LIndex * 0.53 + 3);
    Assert.IsTrue((LValue >= 0) and (LValue <= 1), Format('valore %f', [LValue]));
  end;
end;

procedure TTestXcomGlobeNoise.IlRumoreDovrebbeVariareDaUnPuntoAUnAltro;
var
  LIndex: Integer;
  LLow: Double;
  LHigh: Double;
  LValue: Double;
begin
  LLow := 1;
  LHigh := 0;
  for LIndex := 0 to 999 do
  begin
    LValue := TXcomGlobeNoise.Value(LIndex * 0.9, LIndex * 0.7, LIndex * 0.3);
    if LValue < LLow then
      LLow := LValue;
    if LValue > LHigh then
      LHigh := LValue;
  end;
  Assert.IsTrue(LHigh - LLow > 0.5, 'il rumore e'' quasi costante');
end;

procedure TTestXcomGlobeNoise.DuePuntiVicinissimiDovrebberoDareValoriVicini;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 199 do
    Assert.IsTrue(Abs(TXcomGlobeNoise.Value(LIndex * 0.41, 2.2, 5.3) - TXcomGlobeNoise.Value(LIndex * 0.41 + 0.001,
      2.2, 5.3)) < 0.02);
end;

procedure TTestXcomGlobeNoise.IlFrattaleDovrebbeStareTraZeroEUno;
var
  LIndex: Integer;
  LValue: Double;
begin
  for LIndex := 0 to 499 do
  begin
    LValue := TXcomGlobeNoise.Fractal(LIndex * 0.29, LIndex * 0.13, -LIndex * 0.07, 4);
    Assert.IsTrue((LValue >= 0) and (LValue <= 1), Format('valore %f', [LValue]));
  end;
end;

procedure TTestXcomGlobeNoise.ZeroOttaveDovrebbeDareZero;
begin
  Assert.AreEqual(0.0, TXcomGlobeNoise.Fractal(1, 2, 3, 0), 0);
end;

procedure TTestXcomGlobeNoise.IPuntiNegativiDovrebberoEssereValidi;
var
  LValue: Double;
begin
  LValue := TXcomGlobeNoise.Value(-7.5, -0.25, -100.9);
  Assert.IsTrue((LValue >= 0) and (LValue <= 1));
end;

end.
