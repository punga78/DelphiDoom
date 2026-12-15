{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the day and the night of a place of the globe     }
{  (issue 212): the smooth step and the two curves                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.GlobeLight;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomGeoscape.GlobeLight;

type
  [TestFixture]
  [Category('XcomGeoscape')]
  TTestXcomGlobeLight = class
  public
    [Test]
    procedure IlPassoMorbidoDovrebbeFermarsiAgliEstremi;
    [Test]
    procedure IlPassoMorbidoDovrebbeAccettareGliEstremiInVersoInverso;
    [Test]
    procedure IlGiornoDovrebbeCrescereConIlSole;
    [Test]
    procedure PienoGiornoEPienaNotteDovrebberoEssereEstremi;
    [Test]
    procedure LaNotteDovrebbeEssereLContrarioDelGiornoAgliEstremi;
  end;

implementation

procedure TTestXcomGlobeLight.IlPassoMorbidoDovrebbeFermarsiAgliEstremi;
begin
  Assert.AreEqual(0.0, TXcomGlobeLight.SmoothStep(0, 1, -3), 1E-12);
  Assert.AreEqual(1.0, TXcomGlobeLight.SmoothStep(0, 1, 3), 1E-12);
  Assert.AreEqual(0.5, TXcomGlobeLight.SmoothStep(0, 1, 0.5), 1E-12);
end;

procedure TTestXcomGlobeLight.IlPassoMorbidoDovrebbeAccettareGliEstremiInVersoInverso;
begin
  Assert.AreEqual(0.0, TXcomGlobeLight.SmoothStep(1, 0, 2), 1E-12);
  Assert.AreEqual(1.0, TXcomGlobeLight.SmoothStep(1, 0, -2), 1E-12);
end;

procedure TTestXcomGlobeLight.IlGiornoDovrebbeCrescereConIlSole;
var
  LDot: Double;
  LPrevious: Double;
begin
  LPrevious := -1;
  LDot := -1;
  while LDot <= 1 do
  begin
    Assert.IsTrue(TXcomGlobeLight.Day(LDot) >= LPrevious);
    LPrevious := TXcomGlobeLight.Day(LDot);
    LDot := LDot + 0.05;
  end;
end;

procedure TTestXcomGlobeLight.PienoGiornoEPienaNotteDovrebberoEssereEstremi;
begin
  Assert.AreEqual(1.0, TXcomGlobeLight.Day(1), 1E-12);
  Assert.AreEqual(0.0, TXcomGlobeLight.Day(-1), 1E-12);
  Assert.AreEqual(1.0, TXcomGlobeLight.Night(-1), 1E-12);
  Assert.AreEqual(0.0, TXcomGlobeLight.Night(1), 1E-12);
end;

procedure TTestXcomGlobeLight.LaNotteDovrebbeEssereLContrarioDelGiornoAgliEstremi;
begin
  Assert.AreEqual(0.0, TXcomGlobeLight.Night(0.3), 1E-12);
  Assert.AreEqual(0.0, TXcomGlobeLight.Day(-0.3), 1E-12);
end;

end.
