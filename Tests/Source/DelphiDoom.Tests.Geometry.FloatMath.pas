{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TGeoMath (the idMath functions of the geometry)      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Geometry.FloatMath;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>The few idMath functions and bit tricks of the geometry</summary>
  [TestFixture]
  [Category('geometry')]
  TTestGeometryFloatMath = class(TObject)
  public
    [Test]
    procedure FabsDovrebbeDareIlValoreAssoluto;
    [Test]
    procedure SqrtDovrebbeDareLaRadiceQuadrata;
    [Test]
    procedure InvSqrtDovrebbeDareLInversoDellaRadice;
    [Test]
    procedure RintDovrebbeArrotondareLaMetaVersoLAlto;
    [Test]
    procedure FloatSignBitDovrebbeVedereIlSegnoAncheDelloZeroNegativo;
    [Test]
    procedure IntSignBitDovrebbeVedereIlSegno;
    [Test]
    procedure BitMaskDovrebbeFareLoShiftModuloTrentadue;
    [Test]
    procedure Deg2RadDovrebbeConvertireGliAngoli;
  end;

implementation

uses
  DelphiDoom.Geometry.FloatMath;

procedure TTestGeometryFloatMath.FabsDovrebbeDareIlValoreAssoluto;
begin
  Assert.AreEqual<Single>(2.5, TGeoMath.Fabs(-2.5));
  Assert.AreEqual<Single>(2.5, TGeoMath.Fabs(2.5));
  Assert.AreEqual<Single>(0, TGeoMath.Fabs(0));
end;

procedure TTestGeometryFloatMath.SqrtDovrebbeDareLaRadiceQuadrata;
begin
  Assert.AreEqual(3, TGeoMath.Sqrt(9), 1e-3);
  Assert.AreEqual(0, TGeoMath.Sqrt(0), 1e-6);
end;

procedure TTestGeometryFloatMath.InvSqrtDovrebbeDareLInversoDellaRadice;
begin
  Assert.AreEqual(0.25, TGeoMath.InvSqrt(16), 1e-3);
end;

procedure TTestGeometryFloatMath.RintDovrebbeArrotondareLaMetaVersoLAlto;
begin
  // floorf(f + 0.5f): 2.5 -> 3 e -2.5 -> -2 (non l'arrotondamento al pari di rint())
  Assert.AreEqual<Single>(3, TGeoMath.Rint(2.5));
  Assert.AreEqual<Single>(-2, TGeoMath.Rint(-2.5));
  Assert.AreEqual<Single>(2, TGeoMath.Rint(2.4));
end;

procedure TTestGeometryFloatMath.FloatSignBitDovrebbeVedereIlSegnoAncheDelloZeroNegativo;
var
  LNegativeZero: Single;
begin
  // built from the bits: the Win64 compiler folds -1.0 * 0.0 into a positive zero
  LNegativeZero := 0;
  PCardinal(@LNegativeZero)^ := $80000000;
  Assert.AreEqual<Cardinal>(1, TGeoMath.FloatSignBitSet(-1));
  Assert.AreEqual<Cardinal>(0, TGeoMath.FloatSignBitSet(1));
  Assert.AreEqual<Cardinal>(1, TGeoMath.FloatSignBitSet(LNegativeZero));
  Assert.AreEqual<Cardinal>(0, TGeoMath.FloatSignBitNotSet(-1));
  Assert.AreEqual<Cardinal>(1, TGeoMath.FloatSignBitNotSet(0));
end;

procedure TTestGeometryFloatMath.IntSignBitDovrebbeVedereIlSegno;
begin
  Assert.AreEqual<Cardinal>(1, TGeoMath.IntSignBitSet(-5));
  Assert.AreEqual<Cardinal>(0, TGeoMath.IntSignBitSet(0));
  Assert.AreEqual<Cardinal>(0, TGeoMath.IntSignBitNotSet(-5));
  Assert.AreEqual<Cardinal>(1, TGeoMath.IntSignBitNotSet(0));
end;

procedure TTestGeometryFloatMath.BitMaskDovrebbeFareLoShiftModuloTrentadue;
begin
  Assert.AreEqual<Cardinal>(1, TGeoMath.BitMask(0));
  Assert.AreEqual<Cardinal>($80000000, TGeoMath.BitMask(31));
  // come su x86: 1 << 32 vale 1 << 0
  Assert.AreEqual<Cardinal>(1, TGeoMath.BitMask(32));
  Assert.AreEqual<Cardinal>(2, TGeoMath.BitMask(33));
end;

procedure TTestGeometryFloatMath.Deg2RadDovrebbeConvertireGliAngoli;
begin
  Assert.AreEqual(Pi, TGeoMath.Deg2Rad(180), 1e-5);
  Assert.AreEqual(Pi / 2, TGeoMath.Deg2Rad(90), 1e-5);
end;

end.
