{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TGeoBox (idBox, the oriented box)                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Geometry.Box;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>The oriented box: values worked out by hand and properties of the results</summary>
  [TestFixture]
  [Category('geometry')]
  TTestGeometryBox = class(TObject)
  public
    [Test]
    procedure DovrebbeAvereLeStesseDimensioniDelCpp;
    [Test]
    procedure MakeDaUnPuntoDovrebbeDareUnBoxDiDimensioneZero;
    [Test]
    procedure MakeDaBoundsDovrebbeDareCentroEMezzeDimensioni;
    [Test]
    procedure MakeDaBoundsConOrigineEAsseDovrebbeSpostareERuotare;
    [Test]
    procedure ClearDovrebbeDareEstensioniNegative;
    [Test]
    procedure ZeroDovrebbeAzzerareCentroEEstensioni;
    [Test]
    procedure CompareDovrebbeEssereEsattoOConEpsilon;
    [Test]
    procedure GetVolumeDovrebbeDareLaLunghezzaAlQuadratoDelleDimensioniPiene;
    [Test]
    procedure AddPointSuUnBoxVuotoDovrebbeDiventareIlPunto;
    [Test]
    procedure AddPointDentroNonDovrebbeCrescere;
    [Test]
    procedure AddPointFuoriDovrebbeContenereIlPunto;
    [Test]
    procedure AddBoxVuotoNonDovrebbeCambiareNulla;
    [Test]
    procedure AddBoxSuUnBoxVuotoDovrebbeCopiarlo;
    [Test]
    procedure AddBoxDovrebbeContenereTuttiGliOttoVertici;
    [Test]
    procedure ExpandDovrebbeAllargareLeEstensioni;
    [Test]
    procedure ExpandSelfDovrebbeAllargareSulPosto;
    [Test]
    procedure TranslateDovrebbeSpostareIlCentro;
    [Test]
    procedure TranslateSelfDovrebbeSpostareIlCentroSulPosto;
    [Test]
    procedure RotateDovrebbeRuotareCentroEAssi;
    [Test]
    procedure RotateSelfDovrebbeDareLoStessoRisultatoDiRotate;
    [Test]
    procedure PlaneDistanceDovrebbeEssereFirmataEZeroSeAttraversa;
    [Test]
    procedure PlaneSideDovrebbeDistinguereFrontaleRetroECrocio;
    [Test]
    procedure ContainsPointDovrebbeIncludereIlBordo;
    [Test]
    procedure ContainsPointDiUnBoxRuotatoDovrebbeUsareGliAssi;
    [Test]
    procedure IntersectsBoxDovrebbeIncludereIlContatto;
    [Test]
    procedure IntersectsBoxDovrebbeDareFalsoSeDisgiunti;
    [Test]
    procedure IntersectsBoxRuotatiDovrebbeUsareGliAssiDiEntrambi;
    [Test]
    procedure LineIntersectionDovrebbeTrovareUnSegmentoCheAttraversa;
    [Test]
    procedure LineIntersectionDovrebbeDareFalsoSeIlSegmentoNonArriva;
    [Test]
    procedure RayIntersectionDovrebbeDareLeDueScale;
    [Test]
    procedure RayIntersectionDaDentroDovrebbeAvereLaPrimaScalaNegativa;
    [Test]
    procedure RayIntersectionCheMancaDovrebbeDareFalso;
    [Test]
    procedure RayIntersectionParallelaFuoriDallaLastraDovrebbeDareFalso;
    [Test]
    procedure ToPointsDovrebbeDareOttoVerticiSuiBordi;
    [Test]
    procedure ToSphereDovrebbeDareCentroERaggio;
    [Test]
    procedure AxisProjectionSuUnaDirezioneDovrebbeDareLIntervallo;
    [Test]
    procedure AxisProjectionSuTreAssiDovrebbeDareIBounds;
    [Test]
    procedure SilhouetteDaDentroDovrebbeEssereVuota;
    [Test]
    procedure SilhouetteDaUnaFacciaDovrebbeDareQuattroVertici;
    [Test]
    procedure SilhouetteDaUnoSpigoloDovrebbeDareSeiVertici;
    [Test]
    procedure SilhouetteParallelaDovrebbeDareIVerticiDelContorno;
    [Test]
    procedure SilhouetteParallelaDaUnaFacciaDovrebbeDareQuattroVertici;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Types, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.Sphere,
  DelphiDoom.Geometry.Box, DelphiDoom.Tests.Geometry.Rotations;

const
  CTolerance = 1e-4;

/// <summary>Box with centre (1, 2, 3) and half sizes (1, 2, 3), axes aligned</summary>
function SampleBox: TGeoBox;
begin
  Result := TGeoBox.Make(TIdVec3.Create(1, 2, 3), TIdVec3.Create(1, 2, 3), TIdMat3.Identity);
end;

function UnitBox: TGeoBox;
begin
  Result := TGeoBox.Make(TIdVec3.Create(0, 0, 0), TIdVec3.Create(1, 1, 1), TIdMat3.Identity);
end;

procedure TTestGeometryBox.DovrebbeAvereLeStesseDimensioniDelCpp;
begin
  Assert.AreEqual(60, SizeOf(TGeoBox));
end;

procedure TTestGeometryBox.MakeDaUnPuntoDovrebbeDareUnBoxDiDimensioneZero;
var
  LBox: TGeoBox;
begin
  LBox := TGeoBox.Make(TIdVec3.Create(4, 5, 6));
  Assert.AreEqual<Single>(4, LBox.Center.X);
  Assert.AreEqual<Single>(0, LBox.Extents.Y);
  Assert.IsFalse(LBox.Axis.IsRotated);
  Assert.IsFalse(LBox.IsCleared);
end;

procedure TTestGeometryBox.MakeDaBoundsDovrebbeDareCentroEMezzeDimensioni;
var
  LBox: TGeoBox;
begin
  LBox := TGeoBox.Make(TGeoBounds.Make(TIdVec3.Create(0, 0, 0), TIdVec3.Create(2, 4, 6)));
  Assert.AreEqual<Single>(1, LBox.Center.X);
  Assert.AreEqual<Single>(2, LBox.Center.Y);
  Assert.AreEqual<Single>(1, LBox.Extents.X);
  Assert.AreEqual<Single>(3, LBox.Extents.Z);
end;

procedure TTestGeometryBox.MakeDaBoundsConOrigineEAsseDovrebbeSpostareERuotare;
var
  LBox: TGeoBox;
begin
  LBox := TGeoBox.Make(TGeoBounds.Make(TIdVec3.Create(0, 0, 0), TIdVec3.Create(2, 2, 2)),
    TIdVec3.Create(10, 0, 0), TGeometryTestRotations.AboutZ(90));
  Assert.AreEqual<Single>(1, LBox.Extents.X);
  // il centro (1, 1, 1) ruotato di 90 gradi intorno a Z diventa (-1, 1, 1), poi si somma l'origine
  Assert.AreEqual(9, LBox.Center.X, CTolerance);
  Assert.AreEqual(1, LBox.Center.Y, CTolerance);
  Assert.IsTrue(LBox.Axis.IsRotated);
end;

procedure TTestGeometryBox.ClearDovrebbeDareEstensioniNegative;
var
  LBox: TGeoBox;
begin
  LBox := SampleBox;
  LBox.Clear;
  Assert.IsTrue(LBox.IsCleared);
  Assert.IsTrue(LBox.Extents.X < 0);
  Assert.IsFalse(LBox.Axis.IsRotated);
end;

procedure TTestGeometryBox.ZeroDovrebbeAzzerareCentroEEstensioni;
var
  LBox: TGeoBox;
begin
  LBox := SampleBox;
  LBox.Zero;
  Assert.AreEqual<Single>(0, LBox.Center.Z);
  Assert.AreEqual<Single>(0, LBox.Extents.Z);
  Assert.IsFalse(LBox.IsCleared);
end;

procedure TTestGeometryBox.CompareDovrebbeEssereEsattoOConEpsilon;
var
  LNear: TGeoBox;
begin
  LNear := SampleBox;
  LNear.Center.X := 1.05;
  Assert.IsTrue(SampleBox.Compare(SampleBox));
  Assert.IsFalse(SampleBox.Compare(LNear));
  Assert.IsTrue(SampleBox.Compare(LNear, 0.1));
  Assert.IsFalse(SampleBox.Compare(LNear, 0.01));
end;

procedure TTestGeometryBox.GetVolumeDovrebbeDareLaLunghezzaAlQuadratoDelleDimensioniPiene;
begin
  // (2, 4, 6): 4 + 16 + 36
  Assert.AreEqual(56, SampleBox.GetVolume, CTolerance);
end;

procedure TTestGeometryBox.AddPointSuUnBoxVuotoDovrebbeDiventareIlPunto;
var
  LBox: TGeoBox;
begin
  LBox.Clear;
  Assert.IsTrue(LBox.AddPoint(TIdVec3.Create(3, 4, 5)));
  Assert.AreEqual<Single>(0, LBox.Extents.X);
  Assert.AreEqual<Single>(5, LBox.Center.Z);
end;

procedure TTestGeometryBox.AddPointDentroNonDovrebbeCrescere;
var
  LBox: TGeoBox;
begin
  LBox := SampleBox;
  Assert.IsFalse(LBox.AddPoint(TIdVec3.Create(1, 2, 3)));
  Assert.IsTrue(LBox.Compare(SampleBox));
end;

procedure TTestGeometryBox.AddPointFuoriDovrebbeContenereIlPunto;
var
  LBox: TGeoBox;
  LPoint: TIdVec3;
begin
  LBox := SampleBox;
  LPoint := TIdVec3.Create(9, -4, 8);
  Assert.IsTrue(LBox.AddPoint(LPoint));
  Assert.IsTrue(LBox.ContainsPoint(LPoint));
  // e quello che conteneva prima resta dentro
  Assert.IsTrue(LBox.ContainsPoint(TIdVec3.Create(1, 2, 3)));
end;

procedure TTestGeometryBox.AddBoxVuotoNonDovrebbeCambiareNulla;
var
  LBox: TGeoBox;
  LEmpty: TGeoBox;
begin
  LEmpty.Clear;
  LBox := SampleBox;
  Assert.IsFalse(LBox.AddBox(LEmpty));
  Assert.IsTrue(LBox.Compare(SampleBox));
end;

procedure TTestGeometryBox.AddBoxSuUnBoxVuotoDovrebbeCopiarlo;
var
  LBox: TGeoBox;
begin
  LBox.Clear;
  Assert.IsTrue(LBox.AddBox(SampleBox));
  Assert.IsTrue(LBox.Compare(SampleBox));
end;

procedure TTestGeometryBox.AddBoxDovrebbeContenereTuttiGliOttoVertici;
var
  LBox: TGeoBox;
  LOther: TGeoBox;
  LPoints: array[0..7] of TIdVec3;
  LIndex: Integer;
begin
  LBox := UnitBox;
  LOther := TGeoBox.Make(TIdVec3.Create(5, 3, -2), TIdVec3.Create(1, 2, 1), TGeometryTestRotations.AboutZ(30));
  LBox.AddBox(LOther);
  LOther.ToPoints(LPoints);
  for LIndex := 0 to 7 do
  begin
    // la scatola nuova e' scelta tra quattro coppie di assi e la tolleranza copre l'arrotondamento
    Assert.IsTrue(LBox.Expand(CTolerance).ContainsPoint(LPoints[LIndex]), 'vertice ' + IntToStr(LIndex));
  end;
  Assert.IsTrue(LBox.ContainsPoint(TIdVec3.Create(0, 0, 0)));
end;

procedure TTestGeometryBox.ExpandDovrebbeAllargareLeEstensioni;
var
  LBig: TGeoBox;
begin
  LBig := SampleBox.Expand(1);
  Assert.AreEqual<Single>(2, LBig.Extents.X);
  Assert.AreEqual<Single>(4, LBig.Extents.Z);
  Assert.AreEqual<Single>(1, LBig.Center.X);
end;

procedure TTestGeometryBox.ExpandSelfDovrebbeAllargareSulPosto;
var
  LBox: TGeoBox;
begin
  LBox := SampleBox;
  LBox.ExpandSelf(-0.5);
  Assert.AreEqual<Single>(0.5, LBox.Extents.X);
  Assert.AreEqual<Single>(2.5, LBox.Extents.Z);
end;

procedure TTestGeometryBox.TranslateDovrebbeSpostareIlCentro;
var
  LMoved: TGeoBox;
begin
  LMoved := SampleBox.Translate(TIdVec3.Create(1, 1, 1));
  Assert.AreEqual<Single>(2, LMoved.Center.X);
  Assert.AreEqual<Single>(4, LMoved.Center.Z);
  Assert.AreEqual<Single>(3, LMoved.Extents.Z);
end;

procedure TTestGeometryBox.TranslateSelfDovrebbeSpostareIlCentroSulPosto;
var
  LBox: TGeoBox;
begin
  LBox := SampleBox;
  LBox.TranslateSelf(TIdVec3.Create(-1, 0, 0));
  Assert.AreEqual<Single>(0, LBox.Center.X);
end;

procedure TTestGeometryBox.RotateDovrebbeRuotareCentroEAssi;
var
  LRotated: TGeoBox;
begin
  LRotated := TGeoBox.Make(TIdVec3.Create(2, 0, 0), TIdVec3.Create(1, 1, 1), TIdMat3.Identity).Rotate(
    TGeometryTestRotations.AboutZ(90));
  Assert.AreEqual(0, LRotated.Center.X, CTolerance);
  Assert.AreEqual(2, LRotated.Center.Y, CTolerance);
  Assert.IsTrue(LRotated.Axis.Compare(TGeometryTestRotations.AboutZ(90), CTolerance));
end;

procedure TTestGeometryBox.RotateSelfDovrebbeDareLoStessoRisultatoDiRotate;
var
  LBox: TGeoBox;
  LMatrix: TIdMat3;
begin
  LMatrix := TGeometryTestRotations.AboutZ(25);
  LBox := SampleBox;
  LBox.RotateSelf(LMatrix);
  Assert.IsTrue(LBox.Compare(SampleBox.Rotate(LMatrix), CTolerance));
end;

procedure TTestGeometryBox.PlaneDistanceDovrebbeEssereFirmataEZeroSeAttraversa;
begin
  // il box occupa x in [-1, 1]
  Assert.AreEqual(3, UnitBox.PlaneDistance(TGeoPlane.Make(1, 0, 0, 4)), CTolerance);
  Assert.AreEqual(-3, UnitBox.PlaneDistance(TGeoPlane.Make(1, 0, 0, -4)), CTolerance);
  Assert.AreEqual<Single>(0, UnitBox.PlaneDistance(TGeoPlane.Make(1, 0, 0, 0)));
end;

procedure TTestGeometryBox.PlaneSideDovrebbeDistinguereFrontaleRetroECrocio;
begin
  Assert.AreEqual(PLANESIDE_FRONT, UnitBox.PlaneSide(TGeoPlane.Make(1, 0, 0, 4)));
  Assert.AreEqual(PLANESIDE_BACK, UnitBox.PlaneSide(TGeoPlane.Make(1, 0, 0, -4)));
  Assert.AreEqual(PLANESIDE_CROSS, UnitBox.PlaneSide(TGeoPlane.Make(1, 0, 0, 0)));
end;

procedure TTestGeometryBox.ContainsPointDovrebbeIncludereIlBordo;
begin
  Assert.IsTrue(UnitBox.ContainsPoint(TIdVec3.Create(1, 1, 1)));
  Assert.IsTrue(UnitBox.ContainsPoint(TIdVec3.Create(0, 0, 0)));
  Assert.IsFalse(UnitBox.ContainsPoint(TIdVec3.Create(1.01, 0, 0)));
  Assert.IsFalse(UnitBox.ContainsPoint(TIdVec3.Create(0, 0, -1.01)));
end;

procedure TTestGeometryBox.ContainsPointDiUnBoxRuotatoDovrebbeUsareGliAssi;
var
  LBox: TGeoBox;
begin
  // lungo 4 su X, 1 su Y, ruotato di 90 gradi: diventa lungo su Y
  LBox := TGeoBox.Make(TIdVec3.Create(0, 0, 0), TIdVec3.Create(4, 1, 1), TGeometryTestRotations.AboutZ(90));
  Assert.IsTrue(LBox.ContainsPoint(TIdVec3.Create(0, 3, 0)));
  Assert.IsFalse(LBox.ContainsPoint(TIdVec3.Create(3, 0, 0)));
end;

procedure TTestGeometryBox.IntersectsBoxDovrebbeIncludereIlContatto;
var
  LTouching: TGeoBox;
begin
  LTouching := TGeoBox.Make(TIdVec3.Create(2, 0, 0), TIdVec3.Create(1, 1, 1), TIdMat3.Identity);
  Assert.IsTrue(UnitBox.IntersectsBox(LTouching));
end;

procedure TTestGeometryBox.IntersectsBoxDovrebbeDareFalsoSeDisgiunti;
var
  LFar: TGeoBox;
begin
  LFar := TGeoBox.Make(TIdVec3.Create(2.5, 0, 0), TIdVec3.Create(1, 1, 1), TIdMat3.Identity);
  Assert.IsFalse(UnitBox.IntersectsBox(LFar));
end;

procedure TTestGeometryBox.IntersectsBoxRuotatiDovrebbeUsareGliAssiDiEntrambi;
var
  LDiamond: TGeoBox;
begin
  // un quadrato ruotato di 45 gradi ha la punta a sqrt(2) = 1,414 dal centro
  LDiamond := TGeoBox.Make(TIdVec3.Create(2.3, 0, 0), TIdVec3.Create(1, 1, 1), TGeometryTestRotations.AboutZ(45));
  Assert.IsTrue(UnitBox.IntersectsBox(LDiamond));
  LDiamond.Center.X := 2.5;
  Assert.IsFalse(UnitBox.IntersectsBox(LDiamond));
end;

procedure TTestGeometryBox.LineIntersectionDovrebbeTrovareUnSegmentoCheAttraversa;
begin
  Assert.IsTrue(UnitBox.LineIntersection(TIdVec3.Create(-5, 0, 0), TIdVec3.Create(5, 0, 0)));
  Assert.IsTrue(UnitBox.LineIntersection(TIdVec3.Create(-5, -5, -5), TIdVec3.Create(5, 5, 5)));
end;

procedure TTestGeometryBox.LineIntersectionDovrebbeDareFalsoSeIlSegmentoNonArriva;
begin
  Assert.IsFalse(UnitBox.LineIntersection(TIdVec3.Create(-5, 0, 0), TIdVec3.Create(-2, 0, 0)));
  Assert.IsFalse(UnitBox.LineIntersection(TIdVec3.Create(-5, 5, 0), TIdVec3.Create(5, 5, 0)));
end;

procedure TTestGeometryBox.RayIntersectionDovrebbeDareLeDueScale;
var
  LScale1: Single;
  LScale2: Single;
begin
  Assert.IsTrue(UnitBox.RayIntersection(TIdVec3.Create(-5, 0, 0), TIdVec3.Create(2, 0, 0), LScale1, LScale2));
  // x = -5 + 2 * s: ingresso a -1 (s = 2), uscita a 1 (s = 3)
  Assert.AreEqual(2, LScale1, CTolerance);
  Assert.AreEqual(3, LScale2, CTolerance);
end;

procedure TTestGeometryBox.RayIntersectionDaDentroDovrebbeAvereLaPrimaScalaNegativa;
var
  LScale1: Single;
  LScale2: Single;
begin
  Assert.IsTrue(UnitBox.RayIntersection(TIdVec3.Create(0, 0, 0), TIdVec3.Create(1, 0, 0), LScale1, LScale2));
  Assert.IsTrue(LScale1 < 0);
  Assert.IsTrue(LScale2 > 0);
end;

procedure TTestGeometryBox.RayIntersectionCheMancaDovrebbeDareFalso;
var
  LScale1: Single;
  LScale2: Single;
begin
  Assert.IsFalse(UnitBox.RayIntersection(TIdVec3.Create(-5, 5, 0), TIdVec3.Create(1, 0, 0), LScale1, LScale2));
end;

procedure TTestGeometryBox.RayIntersectionParallelaFuoriDallaLastraDovrebbeDareFalso;
var
  LScale1: Single;
  LScale2: Single;
begin
  // parallela all'asse Z e fuori dalla lastra x in [-1, 1]
  Assert.IsFalse(UnitBox.RayIntersection(TIdVec3.Create(3, 0, -5), TIdVec3.Create(0, 0, 1), LScale1, LScale2));
end;

procedure TTestGeometryBox.ToPointsDovrebbeDareOttoVerticiSuiBordi;
var
  LPoints: array[0..7] of TIdVec3;
  LIndex: Integer;
  LOther: Integer;
begin
  SampleBox.ToPoints(LPoints);
  for LIndex := 0 to 7 do
  begin
    Assert.AreEqual(1, Abs(LPoints[LIndex].X - 1), CTolerance);
    Assert.AreEqual(2, Abs(LPoints[LIndex].Y - 2), CTolerance);
    Assert.AreEqual(3, Abs(LPoints[LIndex].Z - 3), CTolerance);
    for LOther := LIndex + 1 to 7 do
      Assert.IsFalse(LPoints[LIndex].Compare(LPoints[LOther]));
  end;
end;

procedure TTestGeometryBox.ToSphereDovrebbeDareCentroERaggio;
var
  LSphere: TGeoSphere;
begin
  LSphere := SampleBox.ToSphere;
  Assert.AreEqual<Single>(2, LSphere.Origin.Y);
  Assert.AreEqual(Sqrt(14.0), LSphere.Radius, CTolerance);
end;

procedure TTestGeometryBox.AxisProjectionSuUnaDirezioneDovrebbeDareLIntervallo;
var
  LMin: Single;
  LMax: Single;
begin
  SampleBox.AxisProjection(TIdVec3.Create(0, 1, 0), LMin, LMax);
  Assert.AreEqual(0, LMin, CTolerance);
  Assert.AreEqual(4, LMax, CTolerance);
end;

procedure TTestGeometryBox.AxisProjectionSuTreAssiDovrebbeDareIBounds;
var
  LBounds: TGeoBounds;
begin
  SampleBox.AxisProjection(TIdMat3.Identity, LBounds);
  Assert.AreEqual(0, LBounds.Mins.X, CTolerance);
  Assert.AreEqual(2, LBounds.Maxs.X, CTolerance);
  Assert.AreEqual(0, LBounds.Mins.Z, CTolerance);
  Assert.AreEqual(6, LBounds.Maxs.Z, CTolerance);
end;

procedure TTestGeometryBox.SilhouetteDaDentroDovrebbeEssereVuota;
var
  LVertices: array[0..5] of TIdVec3;
begin
  Assert.AreEqual(0, UnitBox.GetProjectionSilhouetteVerts(TIdVec3.Create(0, 0, 0), LVertices));
end;

procedure TTestGeometryBox.SilhouetteDaUnaFacciaDovrebbeDareQuattroVertici;
var
  LVertices: array[0..5] of TIdVec3;
  LIndex: Integer;
begin
  Assert.AreEqual(4, UnitBox.GetProjectionSilhouetteVerts(TIdVec3.Create(10, 0, 0), LVertices));
  // i quattro vertici sono quelli della faccia +X
  for LIndex := 0 to 3 do
    Assert.AreEqual<Single>(1, LVertices[LIndex].X);
end;

procedure TTestGeometryBox.SilhouetteDaUnoSpigoloDovrebbeDareSeiVertici;
var
  LVertices: array[0..5] of TIdVec3;
begin
  // da un punto in diagonale si vedono tre facce: il contorno ha sei vertici
  Assert.AreEqual(6, UnitBox.GetProjectionSilhouetteVerts(TIdVec3.Create(10, 10, 10), LVertices));
end;

procedure TTestGeometryBox.SilhouetteParallelaDovrebbeDareIVerticiDelContorno;
var
  LVertices: array[0..5] of TIdVec3;
begin
  Assert.AreEqual(6, UnitBox.GetParallelProjectionSilhouetteVerts(TIdVec3.Create(1, 1, 1), LVertices));
end;

procedure TTestGeometryBox.SilhouetteParallelaDaUnaFacciaDovrebbeDareQuattroVertici;
var
  LVertices: array[0..5] of TIdVec3;
begin
  Assert.AreEqual(4, UnitBox.GetParallelProjectionSilhouetteVerts(TIdVec3.Create(1, 0, 0), LVertices));
end;

end.
