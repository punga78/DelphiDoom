{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TIdMat3 (idMat3)                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Geometry.Mat3;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>The 3x3 matrix stored by rows: values worked out by hand</summary>
  [TestFixture]
  [Category('geometry')]
  TTestGeometryMat3 = class(TObject)
  public
    [Test]
    procedure IdentityNonDovrebbeEssereRuotata;
    [Test]
    procedure UnaRotazioneDovrebbeEssereRuotata;
    [Test]
    procedure MakeDovrebbeRiempirePerRighe;
    [Test]
    procedure TransposeDovrebbeScambiareRigheEColonne;
    [Test]
    procedure TransposeDiUnaRotazioneDovrebbeEssereLInversa;
    [Test]
    procedure CompareDovrebbeEssereEsattoOConEpsilon;
    [Test]
    procedure RotationAboutZDiNovantaGradiDovrebbePortareXInY;
    [Test]
    procedure ProdottoConLIdentitaDovrebbeLasciareLaMatrice;
    [Test]
    procedure ProdottoDiDueRotazioniDovrebbeSommareGliAngoli;
    [Test]
    procedure VettorePerMatriceDovrebbeUsareLeRigheComeImmaginiDegliAssi;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Tests.Geometry.Rotations;

const
  CTolerance = 1e-5;

procedure TTestGeometryMat3.IdentityNonDovrebbeEssereRuotata;
begin
  Assert.IsFalse(TIdMat3.Identity.IsRotated);
end;

procedure TTestGeometryMat3.UnaRotazioneDovrebbeEssereRuotata;
begin
  Assert.IsTrue(TGeometryTestRotations.AboutZ(10).IsRotated);
end;

procedure TTestGeometryMat3.MakeDovrebbeRiempirePerRighe;
var
  LMatrix: TIdMat3;
begin
  LMatrix := TIdMat3.Create(1, 2, 3, 4, 5, 6, 7, 8, 9);
  Assert.AreEqual<Single>(1, LMatrix.Rows[0].X);
  Assert.AreEqual<Single>(6, LMatrix.Rows[1].Z);
  Assert.AreEqual<Single>(8, LMatrix.Rows[2].Y);
end;

procedure TTestGeometryMat3.TransposeDovrebbeScambiareRigheEColonne;
var
  LTransposed: TIdMat3;
begin
  LTransposed := TIdMat3.Create(1, 2, 3, 4, 5, 6, 7, 8, 9).Transpose;
  Assert.IsTrue(LTransposed.Compare(TIdMat3.Create(1, 4, 7, 2, 5, 8, 3, 6, 9)));
end;

procedure TTestGeometryMat3.TransposeDiUnaRotazioneDovrebbeEssereLInversa;
var
  LRotation: TIdMat3;
begin
  LRotation := TGeometryTestRotations.AboutZ(35);
  Assert.IsTrue((LRotation * LRotation.Transpose).Compare(TIdMat3.Identity, CTolerance));
end;

procedure TTestGeometryMat3.CompareDovrebbeEssereEsattoOConEpsilon;
var
  LNear: TIdMat3;
begin
  LNear := TIdMat3.Identity;
  LNear.Rows[1].Y := 1.001;
  Assert.IsFalse(TIdMat3.Identity.Compare(LNear));
  Assert.IsTrue(TIdMat3.Identity.Compare(LNear, 0.01));
  Assert.IsFalse(TIdMat3.Identity.Compare(LNear, 0.0001));
end;

procedure TTestGeometryMat3.RotationAboutZDiNovantaGradiDovrebbePortareXInY;
var
  LResult: TIdVec3;
begin
  LResult := TIdVec3.Create(1, 0, 0) * TGeometryTestRotations.AboutZ(90);
  Assert.AreEqual(0, LResult.X, CTolerance);
  Assert.AreEqual(1, LResult.Y, CTolerance);
  Assert.AreEqual(0, LResult.Z, CTolerance);
end;

procedure TTestGeometryMat3.ProdottoConLIdentitaDovrebbeLasciareLaMatrice;
var
  LMatrix: TIdMat3;
begin
  LMatrix := TIdMat3.Create(1, 2, 3, 4, 5, 6, 7, 8, 9);
  Assert.IsTrue((LMatrix * TIdMat3.Identity).Compare(LMatrix));
  Assert.IsTrue((TIdMat3.Identity * LMatrix).Compare(LMatrix));
end;

procedure TTestGeometryMat3.ProdottoDiDueRotazioniDovrebbeSommareGliAngoli;
begin
  Assert.IsTrue((TGeometryTestRotations.AboutZ(30) * TGeometryTestRotations.AboutZ(60)).Compare(
    TGeometryTestRotations.AboutZ(90), CTolerance));
end;

procedure TTestGeometryMat3.VettorePerMatriceDovrebbeUsareLeRigheComeImmaginiDegliAssi;
var
  LResult: TIdVec3;
begin
  // v * M = riga0 * x + riga1 * y + riga2 * z
  LResult := TIdVec3.Create(1, 10, 100) * TIdMat3.Create(1, 0, 0, 0, 2, 0, 0, 0, 3);
  Assert.AreEqual<Single>(1, LResult.X);
  Assert.AreEqual<Single>(20, LResult.Y);
  Assert.AreEqual<Single>(300, LResult.Z);
  LResult := TIdVec3.Create(1, 0, 0) * TIdMat3.Create(1, 2, 3, 4, 5, 6, 7, 8, 9);
  Assert.AreEqual<Single>(1, LResult.X);
  Assert.AreEqual<Single>(2, LResult.Y);
  Assert.AreEqual<Single>(3, LResult.Z);
end;

end.
