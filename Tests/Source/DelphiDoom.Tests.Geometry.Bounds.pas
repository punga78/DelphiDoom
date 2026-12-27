{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TGeoBounds (idBounds)                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Geometry.Bounds;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>The axis aligned box: values worked out by hand</summary>
  [TestFixture]
  [Category('geometry')]
  TTestGeometryBounds = class(TObject)
  public
    [Test]
    procedure DovrebbeAvereLeStesseDimensioniDelCpp;
    [Test]
    procedure ClearedDovrebbeEssereCapovolto;
    [Test]
    procedure ZeroDovrebbeAzzerareLeDueEstremita;
    [Test]
    procedure GetCenterDovrebbeDareIlPuntoMedio;
    [Test]
    procedure AddPointDovrebbeAllargareESegnalareLaCrescita;
    [Test]
    procedure AddPointDentroIlBoxNonDovrebbeCrescere;
    [Test]
    procedure AddBoundsDovrebbeFareLUnione;
    [Test]
    procedure AddBoundsContenutoNonDovrebbeCrescere;
    [Test]
    procedure TranslateDovrebbeSpostareIlBox;
    [Test]
    procedure TranslateSelfDovrebbeSpostareIlBoxSulPosto;
    [Test]
    procedure ContainsPointDovrebbeIncludereIlBordo;
    [Test]
    procedure ContainsPointDovrebbeEscludereUnPuntoFuori;
    [Test]
    procedure IntersectsBoundsDovrebbeIncludereIlContatto;
    [Test]
    procedure IntersectsBoundsDovrebbeDareFalsoSeDisgiunti;
    [Test]
    procedure PlaneDistanceDovrebbeDareZeroSeIlPianoLoAttraversa;
    [Test]
    procedure PlaneDistanceDovrebbeEssereFirmata;
    [Test]
    procedure PlaneSideDovrebbeDistinguereFrontaleRetroECrocio;
    [Test]
    procedure CompareDovrebbeUsareLEpsilon;
    [Test]
    procedure GetRadiusDallOrigineDovrebbeUsareLEstremoPiuLontano;
    [Test]
    procedure GetRadiusDalCentroDovrebbeUsareLEstremoPiuLontano;
    [Test]
    procedure GetVolumeDovrebbeMoltiplicareLeDimensioni;
    [Test]
    procedure GetVolumeDiUnBoxPiattoOCapovoltoDovrebbeEssereZero;
    [Test]
    procedure IntersectDovrebbeDareLaSovrapposizione;
    [Test]
    procedure IntersectDiBoxDisgiuntiDovrebbeEssereCapovolto;
    [Test]
    procedure IntersectSelfDovrebbeRestringereIlBox;
    [Test]
    procedure ExpandDovrebbeAllargareDiUnDelta;
    [Test]
    procedure ExpandSelfDovrebbeAllargareSulPosto;
    [Test]
    procedure RotateDiNovantaGradiDovrebbeScambiareLeDimensioni;
    [Test]
    procedure RotateSelfDovrebbeDareLoStessoRisultatoDiRotate;
    [Test]
    procedure LineIntersectionDovrebbeTrovareUnSegmentoCheAttraversa;
    [Test]
    procedure LineIntersectionDovrebbeDareFalsoSeIlSegmentoNonArriva;
    [Test]
    procedure RayIntersectionDaDentroDovrebbeDareScalaZero;
    [Test]
    procedure RayIntersectionDaFuoriDovrebbeDareLaScalaDiIngresso;
    [Test]
    procedure RayIntersectionCheSiAllontanaDovrebbeDareScalaNegativa;
    [Test]
    procedure RayIntersectionCheMancaDovrebbeDareFalso;
    [Test]
    procedure FromPointsDovrebbeDareIlBoxMinimo;
    [Test]
    procedure FromPointsSenzaPuntiDovrebbeEssereCapovolto;
    [Test]
    procedure FromPointTranslationDovrebbeCoprireIlSegmento;
    [Test]
    procedure FromTransformedBoundsDovrebbeSpostareERuotare;
    [Test]
    procedure FromBoundsTranslationDovrebbeCoprireIlMovimento;
    [Test]
    procedure ToPointsDovrebbeDareGliOttoVertici;
    [Test]
    procedure ToSphereDovrebbeDareCentroERaggio;
    [Test]
    procedure AxisProjectionDovrebbeDareLIntervalloSullAsse;
    [Test]
    procedure AxisProjectionConOrigineEAsseDovrebbeSpostareLIntervallo;
  end;

implementation

uses
  DelphiDoom.Geometry.Types, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Sphere, DelphiDoom.Geometry.Bounds, DelphiDoom.Tests.Geometry.Rotations;

const
  CTolerance = 1e-4;

function UnitBox: TGeoBounds;
begin
  Result := TGeoBounds.Make(TIdVec3.Create(-1, -2, -3), TIdVec3.Create(1, 2, 3));
end;

procedure TTestGeometryBounds.DovrebbeAvereLeStesseDimensioniDelCpp;
begin
  Assert.AreEqual(24, SizeOf(TGeoBounds));
end;

procedure TTestGeometryBounds.ClearedDovrebbeEssereCapovolto;
var
  LBounds: TGeoBounds;
begin
  LBounds := TGeoBounds.Cleared;
  Assert.IsTrue(LBounds.IsCleared);
  Assert.AreEqual<Single>(GEO_INFINITY, LBounds.Mins.X);
  Assert.AreEqual<Single>(-GEO_INFINITY, LBounds.Maxs.Z);
end;

procedure TTestGeometryBounds.ZeroDovrebbeAzzerareLeDueEstremita;
var
  LBounds: TGeoBounds;
begin
  LBounds := UnitBox;
  LBounds.Zero;
  Assert.IsFalse(LBounds.IsCleared);
  Assert.AreEqual<Single>(0, LBounds.Mins.Y);
  Assert.AreEqual<Single>(0, LBounds.Maxs.Z);
end;

procedure TTestGeometryBounds.GetCenterDovrebbeDareIlPuntoMedio;
var
  LBounds: TGeoBounds;
  LCenter: TIdVec3;
begin
  LBounds := TGeoBounds.Make(TIdVec3.Create(0, 2, -4), TIdVec3.Create(4, 6, 0));
  LCenter := LBounds.GetCenter;
  Assert.AreEqual<Single>(2, LCenter.X);
  Assert.AreEqual<Single>(4, LCenter.Y);
  Assert.AreEqual<Single>(-2, LCenter.Z);
end;

procedure TTestGeometryBounds.AddPointDovrebbeAllargareESegnalareLaCrescita;
var
  LBounds: TGeoBounds;
begin
  LBounds := UnitBox;
  Assert.IsTrue(LBounds.AddPoint(TIdVec3.Create(5, 0, -7)));
  Assert.AreEqual<Single>(5, LBounds.Maxs.X);
  Assert.AreEqual<Single>(-7, LBounds.Mins.Z);
  Assert.AreEqual<Single>(2, LBounds.Maxs.Y);
end;

procedure TTestGeometryBounds.AddPointDentroIlBoxNonDovrebbeCrescere;
var
  LBounds: TGeoBounds;
begin
  LBounds := UnitBox;
  Assert.IsFalse(LBounds.AddPoint(TIdVec3.Create(0, 0, 0)));
  Assert.IsTrue(LBounds.Compare(UnitBox));
end;

procedure TTestGeometryBounds.AddBoundsDovrebbeFareLUnione;
var
  LBounds: TGeoBounds;
begin
  LBounds := UnitBox;
  Assert.IsTrue(LBounds.AddBounds(TGeoBounds.Make(TIdVec3.Create(0, -5, 0), TIdVec3.Create(9, 1, 1))));
  Assert.AreEqual<Single>(-1, LBounds.Mins.X);
  Assert.AreEqual<Single>(-5, LBounds.Mins.Y);
  Assert.AreEqual<Single>(9, LBounds.Maxs.X);
  Assert.AreEqual<Single>(3, LBounds.Maxs.Z);
end;

procedure TTestGeometryBounds.AddBoundsContenutoNonDovrebbeCrescere;
var
  LBounds: TGeoBounds;
begin
  LBounds := UnitBox;
  Assert.IsFalse(LBounds.AddBounds(TGeoBounds.Make(TIdVec3.Create(0, 0, 0), TIdVec3.Create(1, 1, 1))));
end;

procedure TTestGeometryBounds.TranslateDovrebbeSpostareIlBox;
var
  LMoved: TGeoBounds;
begin
  LMoved := UnitBox.Translate(TIdVec3.Create(10, 0, -1));
  Assert.AreEqual<Single>(9, LMoved.Mins.X);
  Assert.AreEqual<Single>(11, LMoved.Maxs.X);
  Assert.AreEqual<Single>(2, LMoved.Maxs.Z);
end;

procedure TTestGeometryBounds.TranslateSelfDovrebbeSpostareIlBoxSulPosto;
var
  LBounds: TGeoBounds;
begin
  LBounds := UnitBox;
  LBounds.TranslateSelf(TIdVec3.Create(1, 1, 1));
  Assert.AreEqual<Single>(0, LBounds.Mins.X);
  Assert.AreEqual<Single>(4, LBounds.Maxs.Z);
end;

procedure TTestGeometryBounds.ContainsPointDovrebbeIncludereIlBordo;
begin
  Assert.IsTrue(UnitBox.ContainsPoint(TIdVec3.Create(1, 2, 3)));
  Assert.IsTrue(UnitBox.ContainsPoint(TIdVec3.Create(-1, -2, -3)));
  Assert.IsTrue(UnitBox.ContainsPoint(TIdVec3.Create(0, 0, 0)));
end;

procedure TTestGeometryBounds.ContainsPointDovrebbeEscludereUnPuntoFuori;
begin
  Assert.IsFalse(UnitBox.ContainsPoint(TIdVec3.Create(1.01, 0, 0)));
  Assert.IsFalse(UnitBox.ContainsPoint(TIdVec3.Create(0, -2.01, 0)));
  Assert.IsFalse(UnitBox.ContainsPoint(TIdVec3.Create(0, 0, 3.01)));
end;

procedure TTestGeometryBounds.IntersectsBoundsDovrebbeIncludereIlContatto;
var
  LTouching: TGeoBounds;
begin
  LTouching := TGeoBounds.Make(TIdVec3.Create(1, 0, 0), TIdVec3.Create(2, 1, 1));
  Assert.IsTrue(UnitBox.IntersectsBounds(LTouching));
end;

procedure TTestGeometryBounds.IntersectsBoundsDovrebbeDareFalsoSeDisgiunti;
var
  LFar: TGeoBounds;
begin
  LFar := TGeoBounds.Make(TIdVec3.Create(0, 0, 3.5), TIdVec3.Create(1, 1, 4));
  Assert.IsFalse(UnitBox.IntersectsBounds(LFar));
end;

procedure TTestGeometryBounds.PlaneDistanceDovrebbeDareZeroSeIlPianoLoAttraversa;
begin
  Assert.AreEqual<Single>(0, UnitBox.PlaneDistance(TGeoPlane.Make(1, 0, 0, 0)));
end;

procedure TTestGeometryBounds.PlaneDistanceDovrebbeEssereFirmata;
begin
  // il piano x = -4 (normale +X): il box sta davanti, la faccia piu' vicina e' a x = -1
  Assert.AreEqual(3, UnitBox.PlaneDistance(TGeoPlane.Make(1, 0, 0, 4)), CTolerance);
  // il piano x = 4: il box sta dietro
  Assert.AreEqual(-3, UnitBox.PlaneDistance(TGeoPlane.Make(1, 0, 0, -4)), CTolerance);
end;

procedure TTestGeometryBounds.PlaneSideDovrebbeDistinguereFrontaleRetroECrocio;
begin
  Assert.AreEqual(PLANESIDE_FRONT, UnitBox.PlaneSide(TGeoPlane.Make(1, 0, 0, 4)));
  Assert.AreEqual(PLANESIDE_BACK, UnitBox.PlaneSide(TGeoPlane.Make(1, 0, 0, -4)));
  Assert.AreEqual(PLANESIDE_CROSS, UnitBox.PlaneSide(TGeoPlane.Make(1, 0, 0, 0)));
end;

procedure TTestGeometryBounds.CompareDovrebbeUsareLEpsilon;
var
  LNear: TGeoBounds;
begin
  LNear := UnitBox;
  LNear.Maxs.X := 1.05;
  Assert.IsFalse(UnitBox.Compare(LNear));
  Assert.IsTrue(UnitBox.Compare(LNear, 0.1));
  Assert.IsFalse(UnitBox.Compare(LNear, 0.01));
end;

procedure TTestGeometryBounds.GetRadiusDallOrigineDovrebbeUsareLEstremoPiuLontano;
begin
  // sqrt(1 + 4 + 9)
  Assert.AreEqual(Sqrt(14.0), UnitBox.GetRadius, CTolerance);
end;

procedure TTestGeometryBounds.GetRadiusDalCentroDovrebbeUsareLEstremoPiuLontano;
begin
  // dal punto (1, 0, 0): x al massimo 2, y 2, z 3 -> sqrt(4 + 4 + 9)
  Assert.AreEqual(Sqrt(17.0), UnitBox.GetRadius(TIdVec3.Create(1, 0, 0)), CTolerance);
end;

procedure TTestGeometryBounds.GetVolumeDovrebbeMoltiplicareLeDimensioni;
begin
  Assert.AreEqual(48, UnitBox.GetVolume, CTolerance);
end;

procedure TTestGeometryBounds.GetVolumeDiUnBoxPiattoOCapovoltoDovrebbeEssereZero;
var
  LFlat: TGeoBounds;
begin
  LFlat := UnitBox;
  LFlat.Maxs.Y := LFlat.Mins.Y;
  Assert.AreEqual<Single>(0, LFlat.GetVolume);
  Assert.AreEqual<Single>(0, TGeoBounds.Cleared.GetVolume);
end;

procedure TTestGeometryBounds.IntersectDovrebbeDareLaSovrapposizione;
var
  LOverlap: TGeoBounds;
begin
  LOverlap := UnitBox.Intersect(TGeoBounds.Make(TIdVec3.Create(0, -9, 1), TIdVec3.Create(5, 1, 9)));
  Assert.AreEqual<Single>(0, LOverlap.Mins.X);
  Assert.AreEqual<Single>(-2, LOverlap.Mins.Y);
  Assert.AreEqual<Single>(1, LOverlap.Mins.Z);
  Assert.AreEqual<Single>(1, LOverlap.Maxs.X);
  Assert.AreEqual<Single>(1, LOverlap.Maxs.Y);
  Assert.AreEqual<Single>(3, LOverlap.Maxs.Z);
end;

procedure TTestGeometryBounds.IntersectDiBoxDisgiuntiDovrebbeEssereCapovolto;
var
  LOverlap: TGeoBounds;
begin
  LOverlap := UnitBox.Intersect(TGeoBounds.Make(TIdVec3.Create(5, 5, 5), TIdVec3.Create(6, 6, 6)));
  Assert.IsTrue(LOverlap.IsCleared);
end;

procedure TTestGeometryBounds.IntersectSelfDovrebbeRestringereIlBox;
var
  LBounds: TGeoBounds;
begin
  LBounds := UnitBox;
  LBounds.IntersectSelf(TGeoBounds.Make(TIdVec3.Create(-0.5, -9, -9), TIdVec3.Create(9, 0.5, 9)));
  Assert.AreEqual<Single>(-0.5, LBounds.Mins.X);
  Assert.AreEqual<Single>(0.5, LBounds.Maxs.Y);
  Assert.AreEqual<Single>(3, LBounds.Maxs.Z);
end;

procedure TTestGeometryBounds.ExpandDovrebbeAllargareDiUnDelta;
var
  LBig: TGeoBounds;
begin
  LBig := UnitBox.Expand(2);
  Assert.AreEqual<Single>(-3, LBig.Mins.X);
  Assert.AreEqual<Single>(4, LBig.Maxs.Y);
  Assert.AreEqual<Single>(5, LBig.Maxs.Z);
  Assert.AreEqual<Single>(1, UnitBox.Maxs.X, 'l''originale non cambia');
end;

procedure TTestGeometryBounds.ExpandSelfDovrebbeAllargareSulPosto;
var
  LBounds: TGeoBounds;
begin
  LBounds := UnitBox;
  LBounds.ExpandSelf(-0.5);
  Assert.AreEqual<Single>(-0.5, LBounds.Mins.X);
  Assert.AreEqual<Single>(2.5, LBounds.Maxs.Z);
end;

procedure TTestGeometryBounds.RotateDiNovantaGradiDovrebbeScambiareLeDimensioni;
var
  LRotated: TGeoBounds;
begin
  LRotated := UnitBox.Rotate(TGeometryTestRotations.AboutZ(90));
  // X e Y si scambiano: x in [-2, 2], y in [-1, 1], z invariata
  Assert.AreEqual(-2, LRotated.Mins.X, CTolerance);
  Assert.AreEqual(2, LRotated.Maxs.X, CTolerance);
  Assert.AreEqual(-1, LRotated.Mins.Y, CTolerance);
  Assert.AreEqual(1, LRotated.Maxs.Y, CTolerance);
  Assert.AreEqual(3, LRotated.Maxs.Z, CTolerance);
end;

procedure TTestGeometryBounds.RotateSelfDovrebbeDareLoStessoRisultatoDiRotate;
var
  LBounds: TGeoBounds;
  LMatrix: TIdMat3;
begin
  LMatrix := TGeometryTestRotations.AboutZ(30);
  LBounds := UnitBox;
  LBounds.RotateSelf(LMatrix);
  Assert.IsTrue(LBounds.Compare(UnitBox.Rotate(LMatrix), CTolerance));
end;

procedure TTestGeometryBounds.LineIntersectionDovrebbeTrovareUnSegmentoCheAttraversa;
begin
  Assert.IsTrue(UnitBox.LineIntersection(TIdVec3.Create(-5, 0, 0), TIdVec3.Create(5, 0, 0)));
  Assert.IsTrue(UnitBox.LineIntersection(TIdVec3.Create(-5, -5, -5), TIdVec3.Create(5, 5, 5)));
end;

procedure TTestGeometryBounds.LineIntersectionDovrebbeDareFalsoSeIlSegmentoNonArriva;
begin
  // il segmento si ferma prima del box
  Assert.IsFalse(UnitBox.LineIntersection(TIdVec3.Create(-5, 0, 0), TIdVec3.Create(-2, 0, 0)));
  // passa accanto al box
  Assert.IsFalse(UnitBox.LineIntersection(TIdVec3.Create(-5, 5, 0), TIdVec3.Create(5, 5, 0)));
end;

procedure TTestGeometryBounds.RayIntersectionDaDentroDovrebbeDareScalaZero;
var
  LScale: Single;
begin
  Assert.IsTrue(UnitBox.RayIntersection(TIdVec3.Create(0, 0, 0), TIdVec3.Create(1, 0, 0), LScale));
  Assert.AreEqual<Single>(0, LScale);
end;

procedure TTestGeometryBounds.RayIntersectionDaFuoriDovrebbeDareLaScalaDiIngresso;
var
  LScale: Single;
begin
  Assert.IsTrue(UnitBox.RayIntersection(TIdVec3.Create(-5, 0, 0), TIdVec3.Create(2, 0, 0), LScale));
  // x = -5 + 2 * scale = -1
  Assert.AreEqual(2, LScale, CTolerance);
end;

procedure TTestGeometryBounds.RayIntersectionCheSiAllontanaDovrebbeDareScalaNegativa;
var
  LScale: Single;
begin
  // il raggio vale in entrambe le direzioni: il box e' dietro la partenza
  Assert.IsTrue(UnitBox.RayIntersection(TIdVec3.Create(5, 0, 0), TIdVec3.Create(1, 0, 0), LScale));
  Assert.AreEqual(-4, LScale, CTolerance);
end;

procedure TTestGeometryBounds.RayIntersectionCheMancaDovrebbeDareFalso;
var
  LScale: Single;
begin
  Assert.IsFalse(UnitBox.RayIntersection(TIdVec3.Create(-5, 5, 0), TIdVec3.Create(1, 0, 0), LScale));
end;

procedure TTestGeometryBounds.FromPointsDovrebbeDareIlBoxMinimo;
var
  LBounds: TGeoBounds;
begin
  LBounds.FromPoints([TIdVec3.Create(1, 5, -2), TIdVec3.Create(-3, 0, 4), TIdVec3.Create(2, 2, 2)]);
  Assert.AreEqual<Single>(-3, LBounds.Mins.X);
  Assert.AreEqual<Single>(0, LBounds.Mins.Y);
  Assert.AreEqual<Single>(-2, LBounds.Mins.Z);
  Assert.AreEqual<Single>(2, LBounds.Maxs.X);
  Assert.AreEqual<Single>(5, LBounds.Maxs.Y);
  Assert.AreEqual<Single>(4, LBounds.Maxs.Z);
end;

procedure TTestGeometryBounds.FromPointsSenzaPuntiDovrebbeEssereCapovolto;
var
  LBounds: TGeoBounds;
begin
  LBounds.FromPoints([]);
  Assert.IsTrue(LBounds.IsCleared);
end;

procedure TTestGeometryBounds.FromPointTranslationDovrebbeCoprireIlSegmento;
var
  LBounds: TGeoBounds;
begin
  LBounds.FromPointTranslation(TIdVec3.Create(1, 1, 1), TIdVec3.Create(2, -3, 0));
  Assert.AreEqual<Single>(1, LBounds.Mins.X);
  Assert.AreEqual<Single>(3, LBounds.Maxs.X);
  Assert.AreEqual<Single>(-2, LBounds.Mins.Y);
  Assert.AreEqual<Single>(1, LBounds.Maxs.Y);
  Assert.AreEqual<Single>(1, LBounds.Mins.Z);
  Assert.AreEqual<Single>(1, LBounds.Maxs.Z);
end;

procedure TTestGeometryBounds.FromTransformedBoundsDovrebbeSpostareERuotare;
var
  LBounds: TGeoBounds;
begin
  LBounds.FromTransformedBounds(UnitBox, TIdVec3.Create(10, 0, 0), TGeometryTestRotations.AboutZ(90));
  Assert.AreEqual(8, LBounds.Mins.X, CTolerance);
  Assert.AreEqual(12, LBounds.Maxs.X, CTolerance);
  Assert.AreEqual(-1, LBounds.Mins.Y, CTolerance);
  Assert.AreEqual(1, LBounds.Maxs.Y, CTolerance);
end;

procedure TTestGeometryBounds.FromBoundsTranslationDovrebbeCoprireIlMovimento;
var
  LBounds: TGeoBounds;
begin
  LBounds.FromBoundsTranslation(UnitBox, TIdVec3.Create(0, 0, 0), TIdMat3.Identity,
    TIdVec3.Create(10, 0, 0));
  Assert.AreEqual(-1, LBounds.Mins.X, CTolerance);
  Assert.AreEqual(11, LBounds.Maxs.X, CTolerance);
  Assert.AreEqual(2, LBounds.Maxs.Y, CTolerance);
end;

procedure TTestGeometryBounds.ToPointsDovrebbeDareGliOttoVertici;
var
  LPoints: array[0..7] of TIdVec3;
  LIndex: Integer;
  LBounds: TGeoBounds;
begin
  LBounds := UnitBox;
  LBounds.ToPoints(LPoints);
  for LIndex := 0 to 7 do
    Assert.IsTrue(LBounds.ContainsPoint(LPoints[LIndex]));
  // ogni vertice e' un angolo: tutte le coordinate sono un estremo
  for LIndex := 0 to 7 do
  begin
    Assert.IsTrue(Abs(LPoints[LIndex].X) = 1);
    Assert.IsTrue(Abs(LPoints[LIndex].Y) = 2);
    Assert.IsTrue(Abs(LPoints[LIndex].Z) = 3);
  end;
  // e i vertici sono tutti diversi
  for LIndex := 1 to 7 do
    Assert.IsFalse(LPoints[0].Compare(LPoints[LIndex]));
end;

procedure TTestGeometryBounds.ToSphereDovrebbeDareCentroERaggio;
var
  LSphere: TGeoSphere;
begin
  LSphere := TGeoBounds.Make(TIdVec3.Create(0, 0, 0), TIdVec3.Create(2, 2, 2)).ToSphere;
  Assert.AreEqual<Single>(1, LSphere.Origin.X);
  Assert.AreEqual(Sqrt(3.0), LSphere.Radius, CTolerance);
end;

procedure TTestGeometryBounds.AxisProjectionDovrebbeDareLIntervalloSullAsse;
var
  LMin: Single;
  LMax: Single;
begin
  UnitBox.AxisProjection(TIdVec3.Create(0, 1, 0), LMin, LMax);
  Assert.AreEqual(-2, LMin, CTolerance);
  Assert.AreEqual(2, LMax, CTolerance);
end;

procedure TTestGeometryBounds.AxisProjectionConOrigineEAsseDovrebbeSpostareLIntervallo;
var
  LMin: Single;
  LMax: Single;
begin
  UnitBox.AxisProjection(TIdVec3.Create(10, 0, 0), TIdMat3.Identity, TIdVec3.Create(1, 0, 0), LMin, LMax);
  Assert.AreEqual(9, LMin, CTolerance);
  Assert.AreEqual(11, LMax, CTolerance);
end;

end.
