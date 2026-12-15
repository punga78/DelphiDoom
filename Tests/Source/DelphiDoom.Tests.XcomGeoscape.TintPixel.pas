{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the pixel of a veil of colors (issue 212): the    }
{  opacity, the clamping and one veil laid over another                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.TintPixel;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomGeoscape.TintPixel;

type
  [TestFixture]
  [Category('XcomGeoscape')]
  TTestXcomTintPixel = class
  public
    [Test]
    procedure UnaOpacitaNullaDovrebbeDareUnPixelVuoto;
    [Test]
    procedure UnaOpacitaPienaDovrebbeDareIlColoreOpaco;
    [Test]
    procedure IColoriFuoriScalaDovrebberoEssereTagliati;
    [Test]
    procedure UnVeloVuotoSopraNonDovrebbeCambiareIlSotto;
    [Test]
    procedure UnVeloOpacoSopraDovrebbeSostituireIlSotto;
    [Test]
    procedure UnVeloSopraUnPixelVuotoDovrebbeRestareQuelloCheE;
    [Test]
    procedure DueVeliMezzoOpachiDovrebberoDareUnaOpacitaPiuAlta;
  end;

implementation

procedure TTestXcomTintPixel.UnaOpacitaNullaDovrebbeDareUnPixelVuoto;
begin
  Assert.AreEqual(Cardinal(0), TXcomTintPixel.Make(10, 20, 30, 0));
  Assert.AreEqual(Cardinal(0), TXcomTintPixel.Make(10, 20, 30, -1));
end;

procedure TTestXcomTintPixel.UnaOpacitaPienaDovrebbeDareIlColoreOpaco;
begin
  Assert.AreEqual(Cardinal($FF0A141E), TXcomTintPixel.Make(10, 20, 30, 1));
  Assert.AreEqual(Cardinal($FF0A141E), TXcomTintPixel.Make(10, 20, 30, 7));
end;

procedure TTestXcomTintPixel.IColoriFuoriScalaDovrebberoEssereTagliati;
begin
  Assert.AreEqual(Cardinal($FF00FF00), TXcomTintPixel.Make(-5, 300, -1, 1));
end;

procedure TTestXcomTintPixel.UnVeloVuotoSopraNonDovrebbeCambiareIlSotto;
begin
  Assert.AreEqual(Cardinal($80112233), TXcomTintPixel.Over($80112233, 0));
end;

procedure TTestXcomTintPixel.UnVeloOpacoSopraDovrebbeSostituireIlSotto;
begin
  Assert.AreEqual(Cardinal($FF445566), TXcomTintPixel.Over($80112233, $FF445566));
end;

procedure TTestXcomTintPixel.UnVeloSopraUnPixelVuotoDovrebbeRestareQuelloCheE;
begin
  Assert.AreEqual(Cardinal($40445566), TXcomTintPixel.Over(0, $40445566));
end;

procedure TTestXcomTintPixel.DueVeliMezzoOpachiDovrebberoDareUnaOpacitaPiuAlta;
var
  LResult: Cardinal;
begin
  LResult := TXcomTintPixel.Over($80FF0000, $800000FF);
  Assert.IsTrue((LResult shr 24) > $80);
  Assert.IsTrue((LResult shr 24) < $FF);
  // the one on top weighs more: more blue than red
  Assert.IsTrue((LResult and $FF) > ((LResult shr 16) and $FF));
end;

end.
