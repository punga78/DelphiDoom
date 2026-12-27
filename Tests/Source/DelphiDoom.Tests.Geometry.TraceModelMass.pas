{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the mass properties, of the shrinking of a trace model }
{  and of the convex hull of a winding (values computed by hand on boxes)      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Geometry.TraceModelMass;

{$I DelphiDoom.Geometry.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Geometry')]
  TTestGeometryTraceModelMass = class
  public
    /// <summary>mass = density * volume, inertia = mass * (b*b + c*c) / 12</summary>
    [Test]
    procedure DovrebbeDareMassaEInerziaDiUnaScatolaCentrata;
    /// <summary>The inertia is about the center of mass, not about the origin</summary>
    [Test]
    procedure DovrebbeDareIlBaricentroDiUnaScatolaSpostata;
    /// <summary>Shrink moves every face inwards</summary>
    [Test]
    procedure DovrebbeRestringereUnaScatolaDiUnaUnitaPerLato;
    /// <summary>A point inside the hull does not change it</summary>
    [Test]
    procedure DovrebbeCostruireLInviluppoConvessoDiUnQuadrato;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.Winding,
  DelphiDoom.Geometry.TraceModel, DelphiDoom.Geometry.TraceModel.Mass;

const
  TOLERANCE = 0.1;

function BoxModel(const AMinX, AMinY, AMinZ, AMaxX, AMaxY, AMaxZ: Single): TTraceModel;
var
  LBounds: TGeoBounds;
begin
  LBounds.Mins := TIdVec3.Create(AMinX, AMinY, AMinZ);
  LBounds.Maxs := TIdVec3.Create(AMaxX, AMaxY, AMaxZ);
  Result := TTraceModel.CreateBox(LBounds);
end;

procedure TTestGeometryTraceModelMass.DovrebbeDareMassaEInerziaDiUnaScatolaCentrata;
var
  LModel: TTraceModel;
  LProperties: TTraceModelMassProperties;
begin
  LModel := BoxModel(-8, -8, -8, 8, 8, 8);
  try
    LProperties := TTraceModelMass.Compute(LModel, 0.5);
  finally
    LModel.Free;
  end;
  Assert.AreEqual(2048.0, Double(LProperties.Mass), TOLERANCE);
  Assert.AreEqual(0.0, Double(LProperties.CenterOfMass.Z), TOLERANCE);
  Assert.AreEqual(87381.33, Double(LProperties.InertiaTensor.Rows[0].X), 1.0);
  Assert.AreEqual(87381.33, Double(LProperties.InertiaTensor.Rows[2].Z), 1.0);
  Assert.AreEqual(0.0, Double(LProperties.InertiaTensor.Rows[0].Y), 1.0);
end;

procedure TTestGeometryTraceModelMass.DovrebbeDareIlBaricentroDiUnaScatolaSpostata;
var
  LModel: TTraceModel;
  LProperties: TTraceModelMassProperties;
begin
  LModel := BoxModel(0, 0, 0, 16, 8, 4);
  try
    LProperties := TTraceModelMass.Compute(LModel, 1.0);
  finally
    LModel.Free;
  end;
  Assert.AreEqual(512.0, Double(LProperties.Mass), TOLERANCE);
  Assert.AreEqual(8.0, Double(LProperties.CenterOfMass.X), TOLERANCE);
  Assert.AreEqual(4.0, Double(LProperties.CenterOfMass.Y), TOLERANCE);
  Assert.AreEqual(2.0, Double(LProperties.CenterOfMass.Z), TOLERANCE);
  Assert.AreEqual(3413.33, Double(LProperties.InertiaTensor.Rows[0].X), 1.0);
  Assert.AreEqual(11605.33, Double(LProperties.InertiaTensor.Rows[1].Y), 1.0);
  Assert.AreEqual(13653.33, Double(LProperties.InertiaTensor.Rows[2].Z), 1.0);
  Assert.AreEqual(0.0, Double(LProperties.InertiaTensor.Rows[0].Y), 1.0);
end;

procedure TTestGeometryTraceModelMass.DovrebbeRestringereUnaScatolaDiUnaUnitaPerLato;
var
  LModel: TTraceModel;
  LIndex: Integer;
begin
  LModel := BoxModel(-8, -8, -8, 8, 8, 8);
  try
    LModel.Shrink(1.0);
    for LIndex := 0 to LModel.NumVerts - 1 do
    begin
      Assert.AreEqual(7.0, Double(Abs(LModel.Verts[LIndex].X)), TOLERANCE);
      Assert.AreEqual(7.0, Double(Abs(LModel.Verts[LIndex].Z)), TOLERANCE);
    end;
    Assert.AreEqual(7.0, Double(LModel.Polys[0].Dist), TOLERANCE);
  finally
    LModel.Free;
  end;
end;

procedure TTestGeometryTraceModelMass.DovrebbeCostruireLInviluppoConvessoDiUnQuadrato;
var
  LWinding: TGeoWinding;
  LNormal: TIdVec3;
begin
  LNormal := TIdVec3.Create(0, 0, -1);
  LWinding := TGeoWinding.Create;
  try
    LWinding.AddToConvexHull(TIdVec3.Create(0, 0, 0), LNormal);
    LWinding.AddToConvexHull(TIdVec3.Create(10, 0, 0), LNormal);
    LWinding.AddToConvexHull(TIdVec3.Create(10, 10, 0), LNormal);
    LWinding.AddToConvexHull(TIdVec3.Create(0, 10, 0), LNormal);
    LWinding.AddToConvexHull(TIdVec3.Create(5, 5, 0), LNormal);
    Assert.AreEqual(4, LWinding.NumPoints);
    Assert.IsTrue(LWinding.PointInside(LNormal, TIdVec3.Create(5, 5, 0), 0));
    Assert.IsFalse(LWinding.PointInside(LNormal, TIdVec3.Create(15, 5, 0), 0));
  finally
    LWinding.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestGeometryTraceModelMass);

end.
