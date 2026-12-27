{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TGeoSphere (idSphere)                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Geometry.Sphere;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>The sphere: values worked out by hand</summary>
  [TestFixture]
  [Category('geometry')]
  TTestGeometrySphere = class(TObject)
  public
    [Test]
    procedure DovrebbeAvereLeStesseDimensioniDelCpp;
    [Test]
    procedure MakeDaUnPuntoDovrebbeDareRaggioZero;
    [Test]
    procedure ClearDovrebbeDareRaggioNegativo;
    [Test]
    procedure ZeroDovrebbeAzzerareOrigineERaggio;
    [Test]
    procedure CompareDovrebbeUsareLEpsilon;
    [Test]
    procedure AddPointSuUnaSferaVuotaDovrebbeDiventareIlPunto;
    [Test]
    procedure AddPointFuoriDovrebbeAllargareLaSfera;
    [Test]
    procedure AddPointDentroNonDovrebbeCrescere;
    [Test]
    procedure AddSphereSuUnaSferaVuotaDovrebbeCopiarla;
    [Test]
    procedure AddSphereLontanaDovrebbeAllargareLaSfera;
    [Test]
    procedure AddSphereSovrappostaNonDovrebbeCrescere;
    [Test]
    procedure ExpandDovrebbeAggiungereIlDeltaAlRaggio;
    [Test]
    procedure ExpandSelfDovrebbeAggiungereIlDeltaSulPosto;
    [Test]
    procedure TranslateDovrebbeSpostareLOrigine;
    [Test]
    procedure TranslateSelfDovrebbeSpostareLOrigineSulPosto;
    [Test]
    procedure PlaneDistanceDovrebbeEssereFirmataEZeroSeAttraversa;
    [Test]
    procedure PlaneSideDovrebbeDistinguereFrontaleRetroECrocio;
    [Test]
    procedure ContainsPointDovrebbeIncludereLaSuperficie;
    [Test]
    procedure IntersectsSphereDovrebbeIncludereIlContatto;
    [Test]
    procedure LineIntersectionDovrebbeTrovareUnSegmentoChePassaPerLaSfera;
    [Test]
    procedure LineIntersectionDovrebbeUsareLEstremoPiuVicino;
    [Test]
    procedure LineIntersectionDovrebbeDareFalsoSeIlSegmentoMancaLaSfera;
    [Test]
    procedure RayIntersectionDovrebbeDareLeDueScale;
    [Test]
    procedure RayIntersectionCheMancaDovrebbeDareFalso;
    [Test]
    procedure FromPointsDovrebbeCentrareSulBox;
    [Test]
    procedure FromPointTranslationDovrebbeAvereCentroNelMezzo;
    [Test]
    procedure FromSphereTranslationDovrebbeSommareIRaggi;
    [Test]
    procedure AxisProjectionDovrebbeDareLIntervalloSullAsse;
  end;

implementation

uses
  DelphiDoom.Geometry.Types, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Plane,
  DelphiDoom.Geometry.Sphere;

const
  CTolerance = 1e-4;

function MakeSphere(AX, AY, AZ, ARadius: Single): TGeoSphere;
begin
  Result := TGeoSphere.Make(TIdVec3.Create(AX, AY, AZ), ARadius);
end;

procedure TTestGeometrySphere.DovrebbeAvereLeStesseDimensioniDelCpp;
begin
  Assert.AreEqual(16, SizeOf(TGeoSphere));
end;

procedure TTestGeometrySphere.MakeDaUnPuntoDovrebbeDareRaggioZero;
var
  LSphere: TGeoSphere;
begin
  LSphere := TGeoSphere.Make(TIdVec3.Create(1, 2, 3));
  Assert.AreEqual<Single>(0, LSphere.Radius);
  Assert.AreEqual<Single>(3, LSphere.Origin.Z);
  Assert.IsFalse(LSphere.IsCleared);
end;

procedure TTestGeometrySphere.ClearDovrebbeDareRaggioNegativo;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(1, 2, 3, 4);
  LSphere.Clear;
  Assert.IsTrue(LSphere.IsCleared);
  Assert.AreEqual<Single>(-1, LSphere.Radius);
  Assert.AreEqual<Single>(0, LSphere.Origin.X);
end;

procedure TTestGeometrySphere.ZeroDovrebbeAzzerareOrigineERaggio;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(1, 2, 3, 4);
  LSphere.Zero;
  Assert.AreEqual<Single>(0, LSphere.Radius);
  Assert.AreEqual<Single>(0, LSphere.Origin.Y);
end;

procedure TTestGeometrySphere.CompareDovrebbeUsareLEpsilon;
var
  LSphere: TGeoSphere;
  LNear: TGeoSphere;
begin
  LSphere := MakeSphere(0, 0, 0, 1);
  LNear := MakeSphere(0.05, 0, 0, 1.05);
  Assert.IsFalse(LSphere.Compare(LNear));
  Assert.IsTrue(LSphere.Compare(LNear, 0.1));
  Assert.IsFalse(LSphere.Compare(LNear, 0.01));
end;

procedure TTestGeometrySphere.AddPointSuUnaSferaVuotaDovrebbeDiventareIlPunto;
var
  LSphere: TGeoSphere;
begin
  LSphere.Clear;
  Assert.IsTrue(LSphere.AddPoint(TIdVec3.Create(3, 4, 5)));
  Assert.AreEqual<Single>(0, LSphere.Radius);
  Assert.AreEqual<Single>(4, LSphere.Origin.Y);
end;

procedure TTestGeometrySphere.AddPointFuoriDovrebbeAllargareLaSfera;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(0, 0, 0, 1);
  Assert.IsTrue(LSphere.AddPoint(TIdVec3.Create(5, 0, 0)));
  // la sfera minima che contiene la vecchia e il punto: da x = -1 a x = 5
  Assert.AreEqual(3, LSphere.Radius, CTolerance);
  Assert.AreEqual(2, LSphere.Origin.X, CTolerance);
end;

procedure TTestGeometrySphere.AddPointDentroNonDovrebbeCrescere;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(0, 0, 0, 2);
  Assert.IsFalse(LSphere.AddPoint(TIdVec3.Create(1, 1, 0)));
  Assert.AreEqual<Single>(2, LSphere.Radius);
end;

procedure TTestGeometrySphere.AddSphereSuUnaSferaVuotaDovrebbeCopiarla;
var
  LSphere: TGeoSphere;
begin
  LSphere.Clear;
  Assert.IsTrue(LSphere.AddSphere(MakeSphere(1, 2, 3, 4)));
  Assert.AreEqual<Single>(4, LSphere.Radius);
  Assert.AreEqual<Single>(1, LSphere.Origin.X);
end;

procedure TTestGeometrySphere.AddSphereLontanaDovrebbeAllargareLaSfera;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(0, 0, 0, 1);
  Assert.IsTrue(LSphere.AddSphere(MakeSphere(10, 0, 0, 1)));
  // come in idSphere::AddSphere: il raggio copre da x = -1 a x = 11, il centro non e' quello
  // della sfera minima ma 10 * 0,5 * (1 - 1 / 11)
  Assert.AreEqual(6, LSphere.Radius, CTolerance);
  Assert.AreEqual(50.0 / 11.0, LSphere.Origin.X, CTolerance);
end;

procedure TTestGeometrySphere.AddSphereSovrappostaNonDovrebbeCrescere;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(0, 0, 0, 2);
  Assert.IsFalse(LSphere.AddSphere(MakeSphere(1, 0, 0, 1)));
end;

procedure TTestGeometrySphere.ExpandDovrebbeAggiungereIlDeltaAlRaggio;
var
  LBig: TGeoSphere;
begin
  LBig := MakeSphere(1, 1, 1, 2).Expand(0.5);
  Assert.AreEqual<Single>(2.5, LBig.Radius);
  Assert.AreEqual<Single>(1, LBig.Origin.Y);
end;

procedure TTestGeometrySphere.ExpandSelfDovrebbeAggiungereIlDeltaSulPosto;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(0, 0, 0, 2);
  LSphere.ExpandSelf(-1);
  Assert.AreEqual<Single>(1, LSphere.Radius);
end;

procedure TTestGeometrySphere.TranslateDovrebbeSpostareLOrigine;
var
  LMoved: TGeoSphere;
begin
  LMoved := MakeSphere(1, 2, 3, 4).Translate(TIdVec3.Create(1, 1, 1));
  Assert.AreEqual<Single>(2, LMoved.Origin.X);
  Assert.AreEqual<Single>(4, LMoved.Origin.Z);
  Assert.AreEqual<Single>(4, LMoved.Radius);
end;

procedure TTestGeometrySphere.TranslateSelfDovrebbeSpostareLOrigineSulPosto;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(1, 2, 3, 4);
  LSphere.TranslateSelf(TIdVec3.Create(-1, 0, 0));
  Assert.AreEqual<Single>(0, LSphere.Origin.X);
end;

procedure TTestGeometrySphere.PlaneDistanceDovrebbeEssereFirmataEZeroSeAttraversa;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(5, 0, 0, 2);
  // piano x = 0, normale +X: il centro e' a distanza 5
  Assert.AreEqual(3, LSphere.PlaneDistance(TGeoPlane.Make(1, 0, 0, 0)), CTolerance);
  Assert.AreEqual(-3, LSphere.PlaneDistance(TGeoPlane.Make(-1, 0, 0, 0)), CTolerance);
  Assert.AreEqual<Single>(0, LSphere.PlaneDistance(TGeoPlane.Make(1, 0, 0, -5)));
end;

procedure TTestGeometrySphere.PlaneSideDovrebbeDistinguereFrontaleRetroECrocio;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(5, 0, 0, 2);
  Assert.AreEqual(PLANESIDE_FRONT, LSphere.PlaneSide(TGeoPlane.Make(1, 0, 0, 0)));
  Assert.AreEqual(PLANESIDE_BACK, LSphere.PlaneSide(TGeoPlane.Make(-1, 0, 0, 0)));
  Assert.AreEqual(PLANESIDE_CROSS, LSphere.PlaneSide(TGeoPlane.Make(1, 0, 0, -5)));
end;

procedure TTestGeometrySphere.ContainsPointDovrebbeIncludereLaSuperficie;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(0, 0, 0, 5);
  Assert.IsTrue(LSphere.ContainsPoint(TIdVec3.Create(3, 4, 0)));
  Assert.IsTrue(LSphere.ContainsPoint(TIdVec3.Create(0, 0, 0)));
  Assert.IsFalse(LSphere.ContainsPoint(TIdVec3.Create(3, 4, 1)));
end;

procedure TTestGeometrySphere.IntersectsSphereDovrebbeIncludereIlContatto;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(0, 0, 0, 1);
  Assert.IsTrue(LSphere.IntersectsSphere(MakeSphere(3, 0, 0, 2)));
  Assert.IsFalse(LSphere.IntersectsSphere(MakeSphere(3.5, 0, 0, 2)));
end;

procedure TTestGeometrySphere.LineIntersectionDovrebbeTrovareUnSegmentoChePassaPerLaSfera;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(0, 0, 0, 1);
  Assert.IsTrue(LSphere.LineIntersection(TIdVec3.Create(-5, 0.5, 0), TIdVec3.Create(5, 0.5, 0)));
end;

procedure TTestGeometrySphere.LineIntersectionDovrebbeUsareLEstremoPiuVicino;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(0, 0, 0, 1);
  // segmento che comincia dentro la sfera e ne esce, e uno che finisce dentro
  Assert.IsTrue(LSphere.LineIntersection(TIdVec3.Create(0, 0, 0), TIdVec3.Create(5, 0, 0)));
  Assert.IsTrue(LSphere.LineIntersection(TIdVec3.Create(5, 0, 0), TIdVec3.Create(0.5, 0, 0)));
end;

procedure TTestGeometrySphere.LineIntersectionDovrebbeDareFalsoSeIlSegmentoMancaLaSfera;
var
  LSphere: TGeoSphere;
begin
  LSphere := MakeSphere(0, 0, 0, 1);
  Assert.IsFalse(LSphere.LineIntersection(TIdVec3.Create(-5, 2, 0), TIdVec3.Create(5, 2, 0)));
  // la retta arriverebbe alla sfera ma il segmento si ferma prima
  Assert.IsFalse(LSphere.LineIntersection(TIdVec3.Create(-5, 0, 0), TIdVec3.Create(-2, 0, 0)));
end;

procedure TTestGeometrySphere.RayIntersectionDovrebbeDareLeDueScale;
var
  LSphere: TGeoSphere;
  LScale1: Single;
  LScale2: Single;
begin
  LSphere := MakeSphere(0, 0, 0, 1);
  Assert.IsTrue(LSphere.RayIntersection(TIdVec3.Create(-5, 0, 0), TIdVec3.Create(2, 0, 0), LScale1, LScale2));
  // x = -5 + 2 * s = -1 -> s = 2 ; x = 1 -> s = 3
  Assert.AreEqual(3, LScale1, CTolerance);
  Assert.AreEqual(2, LScale2, CTolerance);
end;

procedure TTestGeometrySphere.RayIntersectionCheMancaDovrebbeDareFalso;
var
  LSphere: TGeoSphere;
  LScale1: Single;
  LScale2: Single;
begin
  LSphere := MakeSphere(0, 0, 0, 1);
  Assert.IsFalse(LSphere.RayIntersection(TIdVec3.Create(-5, 3, 0), TIdVec3.Create(1, 0, 0), LScale1, LScale2));
  Assert.AreEqual<Single>(0, LScale1);
  Assert.AreEqual<Single>(0, LScale2);
end;

procedure TTestGeometrySphere.FromPointsDovrebbeCentrareSulBox;
var
  LSphere: TGeoSphere;
begin
  LSphere.FromPoints([TIdVec3.Create(-2, 0, 0), TIdVec3.Create(4, 0, 0), TIdVec3.Create(1, 1, 0)]);
  Assert.AreEqual(1, LSphere.Origin.X, CTolerance);
  // il centro e' quello del box (1, 0,5, 0): il punto piu' lontano e' (-2, 0, 0)
  Assert.AreEqual(0.5, LSphere.Origin.Y, CTolerance);
  Assert.AreEqual(Sqrt(9.25), LSphere.Radius, CTolerance);
end;

procedure TTestGeometrySphere.FromPointTranslationDovrebbeAvereCentroNelMezzo;
var
  LSphere: TGeoSphere;
begin
  LSphere.FromPointTranslation(TIdVec3.Create(0, 0, 0), TIdVec3.Create(6, 0, 0));
  Assert.AreEqual(3, LSphere.Origin.X, CTolerance);
  Assert.AreEqual(Sqrt(18.0), LSphere.Radius, CTolerance);
end;

procedure TTestGeometrySphere.FromSphereTranslationDovrebbeSommareIRaggi;
var
  LSphere: TGeoSphere;
begin
  LSphere.FromSphereTranslation(MakeSphere(1, 0, 0, 2), TIdVec3.Create(10, 0, 0), TIdVec3.Create(0, 4, 0));
  Assert.AreEqual(11, LSphere.Origin.X, CTolerance);
  Assert.AreEqual(2, LSphere.Origin.Y, CTolerance);
  Assert.AreEqual(Sqrt(8.0) + 2, LSphere.Radius, CTolerance);
end;

procedure TTestGeometrySphere.AxisProjectionDovrebbeDareLIntervalloSullAsse;
var
  LMin: Single;
  LMax: Single;
begin
  MakeSphere(5, 0, 0, 2).AxisProjection(TIdVec3.Create(1, 0, 0), LMin, LMax);
  Assert.AreEqual(3, LMin, CTolerance);
  Assert.AreEqual(7, LMax, CTolerance);
end;

end.
