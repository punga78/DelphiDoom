{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TGeoPlane (idPlane)                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Geometry.Plane;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>The plane: values worked out by hand</summary>
  [TestFixture]
  [Category('geometry')]
  TTestGeometryPlane = class(TObject)
  public
    [Test]
    procedure DovrebbeAvereLeStesseDimensioniDelCpp;
    [Test]
    procedure MakeConNormaleEDistanzaDovrebbeDareDNegativo;
    [Test]
    procedure NegativeDovrebbeCapovolgereIlPiano;
    [Test]
    procedure ZeroDovrebbeAzzerareICoefficienti;
    [Test]
    procedure SetNormalESetDistDovrebbeCambiareLeParti;
    [Test]
    procedure PlaneTypeDovrebbeRiconoscereGliAssi;
    [Test]
    procedure PlaneTypeDovrebbeRiconoscereLeNormaliNegative;
    [Test]
    procedure PlaneTypeDovrebbeRiconoscereIPianiParalleliAdUnAsse;
    [Test]
    procedure PlaneTypeDiUnPianoObliquoDovrebbeEssereNonAssiale;
    [Test]
    procedure NormalizeSelfDovrebbeDareNormaleUnitariaERestituireLaLunghezza;
    [Test]
    procedure NormalizeSelfDiUnaNormaleNullaDovrebbeRestituireZero;
    [Test]
    procedure FixDegenerateNormalDovrebbeRendereUnitariaUnaNormaleConDueComponentiNulle;
    [Test]
    procedure FixDegeneraciesDovrebbeArrotondareLaDistanzaSoloSeLaNormaleEraDegenere;
    [Test]
    procedure FromPointsDovrebbeDareIlPianoPerITrePunti;
    [Test]
    procedure FromPointsDiPuntiAllineatiDovrebbeDareFalso;
    [Test]
    procedure FitThroughPointDovrebbeFarPassareIlPianoPerIlPunto;
    [Test]
    procedure DistanceDovrebbeEssereFirmata;
    [Test]
    procedure SideDovrebbeUsareLEpsilon;
    [Test]
    procedure CompareDovrebbeEssereEsattoOConEpsilon;
    [Test]
    procedure CompareConDueEpsilonDovrebbeSeparareNormaleEDistanza;
    [Test]
    procedure FromVecsDovrebbeUsareIlProdottoVettoriale;
    [Test]
    procedure FromVecsConVettoriParalleliDovrebbeDareFalso;
    [Test]
    procedure TranslateDovrebbeSpostareIlPianoLungoLaNormale;
    [Test]
    procedure TranslateSelfDovrebbeDareLoStessoRisultatoDiTranslate;
    [Test]
    procedure RotateDovrebbeRuotareLaNormaleIntornoAllOrigine;
    [Test]
    procedure RotateSelfDovrebbeDareLoStessoRisultatoDiRotate;
    [Test]
    procedure RotateNormalDovrebbeTenereLaDistanza;
    [Test]
    procedure LineIntersectionDovrebbeDareVeroSeIlSegmentoAttraversa;
    [Test]
    procedure LineIntersectionDovrebbeDareFalsoSeEstremiDallaStessaParte;
    [Test]
    procedure LineIntersectionDovrebbeDareFalsoSeIlSegmentoELParallelo;
    [Test]
    procedure RayIntersectionDovrebbeDareLaScala;
    [Test]
    procedure RayIntersectionParalleloDovrebbeDareFalsoEScalaZero;
    [Test]
    procedure PlaneIntersectionDovrebbeDareLaRettaComune;
    [Test]
    procedure PlaneIntersectionDiPianiParalleliDovrebbeDareFalso;
  end;

implementation

uses
  DelphiDoom.Geometry.Types, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.Geometry.Plane, DelphiDoom.Tests.Geometry.Rotations;

const
  CTolerance = 1e-4;

procedure TTestGeometryPlane.DovrebbeAvereLeStesseDimensioniDelCpp;
begin
  Assert.AreEqual(16, SizeOf(TGeoPlane));
end;

procedure TTestGeometryPlane.MakeConNormaleEDistanzaDovrebbeDareDNegativo;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(TIdVec3.Create(0, 0, 1), 7);
  Assert.AreEqual<Single>(-7, LPlane.D);
  Assert.AreEqual<Single>(7, LPlane.Dist);
  Assert.AreEqual<Single>(1, LPlane.Normal.Z);
end;

procedure TTestGeometryPlane.NegativeDovrebbeCapovolgereIlPiano;
var
  LPlane: TGeoPlane;
begin
  LPlane := -TGeoPlane.Make(1, -2, 3, 4);
  Assert.AreEqual<Single>(-1, LPlane.A);
  Assert.AreEqual<Single>(2, LPlane.B);
  Assert.AreEqual<Single>(-3, LPlane.C);
  Assert.AreEqual<Single>(-4, LPlane.D);
end;

procedure TTestGeometryPlane.ZeroDovrebbeAzzerareICoefficienti;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(1, 2, 3, 4);
  LPlane.Zero;
  Assert.AreEqual<Single>(0, LPlane.A);
  Assert.AreEqual<Single>(0, LPlane.D);
end;

procedure TTestGeometryPlane.SetNormalESetDistDovrebbeCambiareLeParti;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(1, 0, 0, 0);
  LPlane.SetNormal(TIdVec3.Create(0, 1, 0));
  LPlane.SetDist(5);
  Assert.AreEqual<Single>(0, LPlane.A);
  Assert.AreEqual<Single>(1, LPlane.B);
  Assert.AreEqual<Single>(-5, LPlane.D);
end;

procedure TTestGeometryPlane.PlaneTypeDovrebbeRiconoscereGliAssi;
begin
  Assert.AreEqual(PLANETYPE_X, TGeoPlane.Make(1, 0, 0, 0).PlaneType);
  Assert.AreEqual(PLANETYPE_Y, TGeoPlane.Make(0, 2, 0, 0).PlaneType);
  Assert.AreEqual(PLANETYPE_Z, TGeoPlane.Make(0, 0, 1, 3).PlaneType);
end;

procedure TTestGeometryPlane.PlaneTypeDovrebbeRiconoscereLeNormaliNegative;
begin
  Assert.AreEqual(PLANETYPE_NEGX, TGeoPlane.Make(-1, 0, 0, 0).PlaneType);
  Assert.AreEqual(PLANETYPE_NEGY, TGeoPlane.Make(0, -1, 0, 0).PlaneType);
  Assert.AreEqual(PLANETYPE_NEGZ, TGeoPlane.Make(0, 0, -1, 0).PlaneType);
end;

procedure TTestGeometryPlane.PlaneTypeDovrebbeRiconoscereIPianiParalleliAdUnAsse;
begin
  Assert.AreEqual(PLANETYPE_ZEROX, TGeoPlane.Make(0, 1, 1, 0).PlaneType);
  Assert.AreEqual(PLANETYPE_ZEROY, TGeoPlane.Make(1, 0, 1, 0).PlaneType);
  Assert.AreEqual(PLANETYPE_ZEROZ, TGeoPlane.Make(1, 1, 0, 0).PlaneType);
end;

procedure TTestGeometryPlane.PlaneTypeDiUnPianoObliquoDovrebbeEssereNonAssiale;
begin
  Assert.AreEqual(PLANETYPE_NONAXIAL, TGeoPlane.Make(1, 1, 1, 0).PlaneType);
end;

procedure TTestGeometryPlane.NormalizeSelfDovrebbeDareNormaleUnitariaERestituireLaLunghezza;
var
  LPlane: TGeoPlane;
  LLength: Single;
begin
  LPlane := TGeoPlane.Make(3, 4, 0, 10);
  LLength := LPlane.NormalizeSelf;
  Assert.AreEqual(5, LLength, CTolerance);
  Assert.AreEqual(0.6, LPlane.A, CTolerance);
  Assert.AreEqual(0.8, LPlane.B, CTolerance);
  Assert.AreEqual(1, LPlane.Normal.Length, CTolerance);
end;

procedure TTestGeometryPlane.NormalizeSelfDiUnaNormaleNullaDovrebbeRestituireZero;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(0, 0, 0, 1);
  Assert.AreEqual<Single>(0, LPlane.NormalizeSelf);
end;

procedure TTestGeometryPlane.FixDegenerateNormalDovrebbeRendereUnitariaUnaNormaleConDueComponentiNulle;
var
  LPlane: TGeoPlane;
begin
  // una normale con due componenti esattamente nulle diventa unitaria
  LPlane := TGeoPlane.Make(2, 0, 0, 0);
  Assert.IsTrue(LPlane.FixDegenerateNormal);
  Assert.AreEqual<Single>(1, LPlane.A);
  LPlane := TGeoPlane.Make(0, 0, -3, 0);
  Assert.IsTrue(LPlane.FixDegenerateNormal);
  Assert.AreEqual<Single>(-1, LPlane.C);
  // gia' unitaria o non assiale: nessun cambiamento
  LPlane := TGeoPlane.Make(1, 0, 0, 0);
  Assert.IsFalse(LPlane.FixDegenerateNormal);
  LPlane := TGeoPlane.Make(0.6, 0.8, 0, 0);
  Assert.IsFalse(LPlane.FixDegenerateNormal);
end;

procedure TTestGeometryPlane.FixDegeneraciesDovrebbeArrotondareLaDistanzaSoloSeLaNormaleEraDegenere;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(2, 0, 0, -2.00001);
  Assert.IsTrue(LPlane.FixDegeneracies(0.001));
  Assert.AreEqual<Single>(-2, LPlane.D);
  // normale non degenere: la distanza resta com'e'
  LPlane := TGeoPlane.Make(0.6, 0.8, 0, -2.00001);
  Assert.IsFalse(LPlane.FixDegeneracies(0.001));
  Assert.AreEqual<Single>(-2.00001, LPlane.D);
end;

procedure TTestGeometryPlane.FromPointsDovrebbeDareIlPianoPerITrePunti;
var
  LPlane: TGeoPlane;
begin
  // tre punti del piano z = 2, in senso orario visti dall'alto
  Assert.IsTrue(LPlane.FromPoints(TIdVec3.Create(0, 0, 2), TIdVec3.Create(1, 0, 2), TIdVec3.Create(1, 1, 2)));
  Assert.AreEqual(1, Abs(LPlane.C), CTolerance);
  Assert.AreEqual(0, LPlane.Distance(TIdVec3.Create(5, -3, 2)), CTolerance);
  Assert.AreEqual(1, Abs(LPlane.Distance(TIdVec3.Create(0, 0, 3))), CTolerance);
end;

procedure TTestGeometryPlane.FromPointsDiPuntiAllineatiDovrebbeDareFalso;
var
  LPlane: TGeoPlane;
begin
  Assert.IsFalse(LPlane.FromPoints(TIdVec3.Create(0, 0, 0), TIdVec3.Create(1, 0, 0), TIdVec3.Create(2, 0, 0)));
end;

procedure TTestGeometryPlane.FitThroughPointDovrebbeFarPassareIlPianoPerIlPunto;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(0, 0, 1, 99);
  LPlane.FitThroughPoint(TIdVec3.Create(3, 4, 5));
  Assert.AreEqual<Single>(-5, LPlane.D);
  Assert.AreEqual<Single>(0, LPlane.Distance(TIdVec3.Create(3, 4, 5)));
end;

procedure TTestGeometryPlane.DistanceDovrebbeEssereFirmata;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(0, 0, 1, -2);
  Assert.AreEqual<Single>(3, LPlane.Distance(TIdVec3.Create(9, 9, 5)));
  Assert.AreEqual<Single>(-2, LPlane.Distance(TIdVec3.Create(0, 0, 0)));
end;

procedure TTestGeometryPlane.SideDovrebbeUsareLEpsilon;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(0, 0, 1, 0);
  Assert.AreEqual(PLANESIDE_FRONT, LPlane.Side(TIdVec3.Create(0, 0, 1)));
  Assert.AreEqual(PLANESIDE_BACK, LPlane.Side(TIdVec3.Create(0, 0, -1)));
  Assert.AreEqual(PLANESIDE_ON, LPlane.Side(TIdVec3.Create(0, 0, 0.05)));
  Assert.AreEqual(PLANESIDE_FRONT, LPlane.Side(TIdVec3.Create(0, 0, 0.05), 0.01));
end;

procedure TTestGeometryPlane.CompareDovrebbeEssereEsattoOConEpsilon;
var
  LPlane: TGeoPlane;
  LNear: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(0, 0, 1, -2);
  LNear := TGeoPlane.Make(0, 0, 1, -2.05);
  Assert.IsTrue(LPlane.Compare(TGeoPlane.Make(0, 0, 1, -2)));
  Assert.IsFalse(LPlane.Compare(LNear));
  Assert.IsTrue(LPlane.Compare(LNear, 0.1));
  Assert.IsFalse(LPlane.Compare(LNear, 0.01));
end;

procedure TTestGeometryPlane.CompareConDueEpsilonDovrebbeSeparareNormaleEDistanza;
var
  LPlane: TGeoPlane;
  LOther: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(0, 0, 1, -2);
  LOther := TGeoPlane.Make(0.05, 0, 1, -2.5);
  Assert.IsTrue(LPlane.Compare(LOther, 0.1, 1));
  Assert.IsFalse(LPlane.Compare(LOther, 0.01, 1));
  Assert.IsFalse(LPlane.Compare(LOther, 0.1, 0.1));
end;

procedure TTestGeometryPlane.FromVecsDovrebbeUsareIlProdottoVettoriale;
var
  LPlane: TGeoPlane;
begin
  Assert.IsTrue(LPlane.FromVecs(TIdVec3.Create(1, 0, 0), TIdVec3.Create(0, 1, 0), TIdVec3.Create(0, 0, 4)));
  Assert.AreEqual<Single>(1, LPlane.C);
  Assert.AreEqual<Single>(-4, LPlane.D);
end;

procedure TTestGeometryPlane.FromVecsConVettoriParalleliDovrebbeDareFalso;
var
  LPlane: TGeoPlane;
begin
  Assert.IsFalse(LPlane.FromVecs(TIdVec3.Create(1, 0, 0), TIdVec3.Create(2, 0, 0), TIdVec3.Create(0, 0, 0)));
end;

procedure TTestGeometryPlane.TranslateDovrebbeSpostareIlPianoLungoLaNormale;
var
  LMoved: TGeoPlane;
begin
  // il piano z = 2 spostato di 3 in alto diventa z = 5
  LMoved := TGeoPlane.Make(0, 0, 1, -2).Translate(TIdVec3.Create(10, 10, 3));
  Assert.AreEqual<Single>(-5, LMoved.D);
  Assert.AreEqual<Single>(0, LMoved.Distance(TIdVec3.Create(0, 0, 5)));
end;

procedure TTestGeometryPlane.TranslateSelfDovrebbeDareLoStessoRisultatoDiTranslate;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(1, 0, 0, -2);
  LPlane.TranslateSelf(TIdVec3.Create(3, 0, 0));
  Assert.IsTrue(LPlane.Compare(TGeoPlane.Make(1, 0, 0, -2).Translate(TIdVec3.Create(3, 0, 0))));
end;

procedure TTestGeometryPlane.RotateDovrebbeRuotareLaNormaleIntornoAllOrigine;
var
  LRotated: TGeoPlane;
begin
  // x = 2 ruotato di 90 gradi intorno a Z (X diventa Y): y = 2
  LRotated := TGeoPlane.Make(1, 0, 0, -2).Rotate(TIdVec3.Create(0, 0, 0), TGeometryTestRotations.AboutZ(90));
  Assert.AreEqual(0, LRotated.A, CTolerance);
  Assert.AreEqual(1, LRotated.B, CTolerance);
  Assert.AreEqual(-2, LRotated.D, CTolerance);
end;

procedure TTestGeometryPlane.RotateSelfDovrebbeDareLoStessoRisultatoDiRotate;
var
  LPlane: TGeoPlane;
  LOrigin: TIdVec3;
  LMatrix: TIdMat3;
begin
  LOrigin := TIdVec3.Create(1, 2, 3);
  LMatrix := TGeometryTestRotations.AboutZ(40);
  LPlane := TGeoPlane.Make(1, 0, 0, -2);
  LPlane.RotateSelf(LOrigin, LMatrix);
  Assert.IsTrue(LPlane.Compare(TGeoPlane.Make(1, 0, 0, -2).Rotate(LOrigin, LMatrix), CTolerance));
end;

procedure TTestGeometryPlane.RotateNormalDovrebbeTenereLaDistanza;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(1, 0, 0, -2);
  LPlane.RotateNormal(TGeometryTestRotations.AboutZ(90));
  Assert.AreEqual(1, LPlane.B, CTolerance);
  Assert.AreEqual<Single>(-2, LPlane.D);
end;

procedure TTestGeometryPlane.LineIntersectionDovrebbeDareVeroSeIlSegmentoAttraversa;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(0, 0, 1, 0);
  Assert.IsTrue(LPlane.LineIntersection(TIdVec3.Create(0, 0, -1), TIdVec3.Create(0, 0, 1)));
  Assert.IsTrue(LPlane.LineIntersection(TIdVec3.Create(0, 0, 0), TIdVec3.Create(0, 0, 1)));
end;

procedure TTestGeometryPlane.LineIntersectionDovrebbeDareFalsoSeEstremiDallaStessaParte;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(0, 0, 1, 0);
  Assert.IsFalse(LPlane.LineIntersection(TIdVec3.Create(0, 0, 1), TIdVec3.Create(0, 0, 2)));
  Assert.IsFalse(LPlane.LineIntersection(TIdVec3.Create(0, 0, -1), TIdVec3.Create(0, 0, -2)));
end;

procedure TTestGeometryPlane.LineIntersectionDovrebbeDareFalsoSeIlSegmentoELParallelo;
var
  LPlane: TGeoPlane;
begin
  LPlane := TGeoPlane.Make(0, 0, 1, 0);
  Assert.IsFalse(LPlane.LineIntersection(TIdVec3.Create(0, 0, 0), TIdVec3.Create(5, 0, 0)));
end;

procedure TTestGeometryPlane.RayIntersectionDovrebbeDareLaScala;
var
  LPlane: TGeoPlane;
  LScale: Single;
begin
  LPlane := TGeoPlane.Make(0, 0, 1, -4);
  Assert.IsTrue(LPlane.RayIntersection(TIdVec3.Create(0, 0, 0), TIdVec3.Create(0, 0, 2), LScale));
  Assert.AreEqual(2, LScale, CTolerance);
  // il raggio vale in entrambe le direzioni
  Assert.IsTrue(LPlane.RayIntersection(TIdVec3.Create(0, 0, 0), TIdVec3.Create(0, 0, -2), LScale));
  Assert.AreEqual(-2, LScale, CTolerance);
end;

procedure TTestGeometryPlane.RayIntersectionParalleloDovrebbeDareFalsoEScalaZero;
var
  LPlane: TGeoPlane;
  LScale: Single;
begin
  LPlane := TGeoPlane.Make(0, 0, 1, -4);
  LScale := 99;
  Assert.IsFalse(LPlane.RayIntersection(TIdVec3.Create(0, 0, 0), TIdVec3.Create(1, 0, 0), LScale));
  Assert.AreEqual<Single>(0, LScale);
end;

procedure TTestGeometryPlane.PlaneIntersectionDovrebbeDareLaRettaComune;
var
  LStart: TIdVec3;
  LDirection: TIdVec3;
begin
  // x = 1 e y = 2 si incontrano nella retta (1, 2, t)
  Assert.IsTrue(TGeoPlane.Make(1, 0, 0, -1).PlaneIntersection(TGeoPlane.Make(0, 1, 0, -2), LStart, LDirection));
  Assert.AreEqual(1, LStart.X, CTolerance);
  Assert.AreEqual(2, LStart.Y, CTolerance);
  Assert.AreEqual(0, LDirection.X, CTolerance);
  Assert.AreEqual(0, LDirection.Y, CTolerance);
  Assert.AreEqual(1, Abs(LDirection.Z), CTolerance);
end;

procedure TTestGeometryPlane.PlaneIntersectionDiPianiParalleliDovrebbeDareFalso;
var
  LStart: TIdVec3;
  LDirection: TIdVec3;
begin
  Assert.IsFalse(TGeoPlane.Make(1, 0, 0, -1).PlaneIntersection(TGeoPlane.Make(1, 0, 0, -3), LStart, LDirection));
  Assert.AreEqual<Single>(0, LStart.X);
end;

end.
