{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom libraries - why the two AreSame of       }
{  Save and Geoscape are not one (issue #259): with the extended precision of  }
{  the x87 they differ on the edge of the epsilon                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomTour.AreSameEdge;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('XcomTour')]
  TTestXcomAreSameEdge = class
  public
    [Test]
    procedure DovrebbeDifferireSulBordoDellEpsilonConLaPrecisioneEstesa;
    [Test]
    procedure DovrebbeCoincidereNelConfrontoConLoZero;
  end;

implementation

uses
  System.Math, DelphiDoom.XcomSave.Target, DelphiDoom.XcomGeoscape.Globe;

procedure TTestXcomAreSameEdge.DovrebbeDifferireSulBordoDellEpsilonConLaPrecisioneEstesa;
var
  LLeft: Double;
  LRight: Double;
begin
  // 2^-52 and -2^-106: the difference is above the epsilon by less than half of the last bit of a double
  LLeft := Power(2, -52);
  LRight := -Power(2, -106);
  Assert.IsTrue(TXcomTarget.SameAngle(LLeft, LRight), 'the difference rounded to a double is the epsilon');
  // with an 80 bit Extended (Win32) the difference keeps the small term; at 64 bit Extended is a Double
  Assert.AreEqual(SizeOf(Extended) = SizeOf(Double), TXcomGlobe.AreSame(LLeft, LRight));
end;

procedure TTestXcomAreSameEdge.DovrebbeCoincidereNelConfrontoConLoZero;
var
  LExponent: Integer;
  LValue: Double;
begin
  for LExponent := -60 to -44 do
  begin
    LValue := Power(2, LExponent);
    Assert.AreEqual(TXcomTarget.SameAngle(LValue, 0.0), TXcomGlobe.AreSame(LValue, 0.0));
    Assert.AreEqual(TXcomTarget.SameAngle(-LValue, 0.0), TXcomGlobe.AreSame(-LValue, 0.0));
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomAreSameEdge);

end.
