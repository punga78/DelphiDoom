{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the D3Render frontend - the cleanup that keeps the     }
{  whole vertexes of a static surface                                          }
{                                                                              }
{  The triangles must be those of the cleanup of the frontend and the          }
{  vertexes those of R_CleanupTriangles, which TStaticSurfaceFinisher of       }
{  Framework\Formati\Models ports with its own parity on the C++.              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.DrawVertTriSurface;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.Models.Static.Types,
  DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Render.DrawVertsCleanup.Types,
  DelphiDoom.D3Render.DrawVertsCleanup.Intf;

type
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderDrawVertTriSurface = class
  strict private
    FVerts: TArray<TD3SourceDrawVertex>;
    FIndexes: TArray<Integer>;
    function SourceVerts: TArray<TD3SourceVertex>;
    function StaticVerts: TArray<TStaticDrawVert>;
    class procedure AreEqualVerts(const AExpected, AActual: TArray<TStaticDrawVert>); static;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeDareGliStessiTriangoliDellaPuliziaDelFrontend;
    [Test]
    procedure DovrebbeDerivareLeTangentiComeRCleanupTrianglesSenzaNormali;
    [Test]
    procedure DovrebbeDerivareLeTangentiDaiTriangoliDominanti;
    [Test]
    procedure DovrebbeTenereLeTangentiDateConKeep;
    [Test]
    procedure DovrebbeDerivareLeTangentiUnaVoltaSola;
    [Test]
    procedure DovrebbeCopiareNormaleEColoreNeiVerticiSeparati;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Models.Static.Triangles,
  DelphiDoom.Models.Static.SurfaceFinisher,
  DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.SurfaceVertexes.Intf,
  DelphiDoom.D3Render.SurfaceCleanup.Intf,
  DelphiDoom.D3Render.ModelsSurfaceCleanup;

function Cleanup: ID3SurfaceCleanup;
begin
  Result := TD3ModelsSurfaceCleanup.Create(nil);
end;

{ TTestD3RenderDrawVertTriSurface }

procedure TTestD3RenderDrawVertTriSurface.Setup;
const
  // a grid of two quads whose texture is mirrored on the second one (the seam vertexes are split), and a degenerate
  // triangle that the cleanup takes away
  POSITIONS: array[0..5, 0..1] of Single = ((0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1));
  TEXTURE_S: array[0..5] of Single = (0, 1, 0, 0, 1, 0);
var
  LIndex: Integer;
begin
  SetLength(FVerts, Length(POSITIONS));
  for LIndex := 0 to High(POSITIONS) do
  begin
    FVerts[LIndex] := Default(TD3SourceDrawVertex);
    FVerts[LIndex].Xyz := TIdVec3.Create(POSITIONS[LIndex, 0] * 8, POSITIONS[LIndex, 1] * 8, 0.25 * LIndex);
    FVerts[LIndex].S := TEXTURE_S[LIndex];
    FVerts[LIndex].T := POSITIONS[LIndex, 1];
    FVerts[LIndex].Normal := TIdVec3.Create(0, 0.6, 0.8);
    FVerts[LIndex].Color[0] := 10 + LIndex;
    FVerts[LIndex].Color[3] := 255;
  end;
  FIndexes := [0, 1, 4, 0, 4, 3, 1, 2, 5, 1, 5, 4, 0, 0, 1];
end;

function TTestD3RenderDrawVertTriSurface.SourceVerts: TArray<TD3SourceVertex>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(FVerts));
  for LIndex := 0 to High(FVerts) do
  begin
    Result[LIndex].Xyz := FVerts[LIndex].Xyz;
    Result[LIndex].S := FVerts[LIndex].S;
    Result[LIndex].T := FVerts[LIndex].T;
  end;
end;

function TTestD3RenderDrawVertTriSurface.StaticVerts: TArray<TStaticDrawVert>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(FVerts));
  for LIndex := 0 to High(FVerts) do
  begin
    Result[LIndex].Clear;
    Result[LIndex].Xyz.SetValues(FVerts[LIndex].Xyz.X, FVerts[LIndex].Xyz.Y, FVerts[LIndex].Xyz.Z);
    Result[LIndex].St.X := FVerts[LIndex].S;
    Result[LIndex].St.Y := FVerts[LIndex].T;
    Result[LIndex].Normal.SetValues(FVerts[LIndex].Normal.X, FVerts[LIndex].Normal.Y, FVerts[LIndex].Normal.Z);
    Result[LIndex].Color.R := FVerts[LIndex].Color[0];
    Result[LIndex].Color.A := FVerts[LIndex].Color[3];
  end;
end;

class procedure TTestD3RenderDrawVertTriSurface.AreEqualVerts(const AExpected, AActual: TArray<TStaticDrawVert>);
var
  LIndex, LTangent: Integer;
begin
  Assert.AreEqual(Length(AExpected), Length(AActual), 'vertici');
  for LIndex := 0 to High(AExpected) do
  begin
    Assert.AreEqual(AExpected[LIndex].Xyz.X, AActual[LIndex].Xyz.X, 0, 'x');
    Assert.AreEqual(AExpected[LIndex].Xyz.Y, AActual[LIndex].Xyz.Y, 0, 'y');
    Assert.AreEqual(AExpected[LIndex].Xyz.Z, AActual[LIndex].Xyz.Z, 0, 'z');
    Assert.AreEqual(AExpected[LIndex].St.X, AActual[LIndex].St.X, 0, 's');
    Assert.AreEqual(AExpected[LIndex].St.Y, AActual[LIndex].St.Y, 0, 't');
    Assert.AreEqual(AExpected[LIndex].Normal.X, AActual[LIndex].Normal.X, 0, 'nx');
    Assert.AreEqual(AExpected[LIndex].Normal.Y, AActual[LIndex].Normal.Y, 0, 'ny');
    Assert.AreEqual(AExpected[LIndex].Normal.Z, AActual[LIndex].Normal.Z, 0, 'nz');
    for LTangent := 0 to 1 do
    begin
      Assert.AreEqual(AExpected[LIndex].Tangents[LTangent].X, AActual[LIndex].Tangents[LTangent].X, 0, 'tx');
      Assert.AreEqual(AExpected[LIndex].Tangents[LTangent].Y, AActual[LIndex].Tangents[LTangent].Y, 0, 'ty');
      Assert.AreEqual(AExpected[LIndex].Tangents[LTangent].Z, AActual[LIndex].Tangents[LTangent].Z, 0, 'tz');
    end;
    Assert.AreEqual(AExpected[LIndex].Color.ToCardinal, AActual[LIndex].Color.ToCardinal, 'colore');
  end;
end;

procedure TTestD3RenderDrawVertTriSurface.DovrebbeDareGliStessiTriangoliDellaPuliziaDelFrontend;
var
  LOld, LNew: ID3TriSurface;
  LIndex: Integer;
begin
  LOld := Cleanup.Cleanup(SourceVerts, FIndexes);
  LNew := (Cleanup as ID3SurfaceDrawVertsCleanup).CleanupDrawVerts(FVerts, FIndexes, TD3SurfaceTangents.WithoutNormals);
  Assert.AreEqual(LOld.NumVerts, LNew.NumVerts);
  // the mirrored seam is split and the degenerate triangle goes away
  Assert.IsTrue(LNew.NumVerts > Length(FVerts));
  Assert.AreEqual(12, LNew.NumIndexes);
  for LIndex := 0 to LOld.NumIndexes - 1 do
  begin
    Assert.AreEqual(LOld.Indexes[LIndex], LNew.Indexes[LIndex]);
    Assert.AreEqual(LOld.SilIndexes[LIndex], LNew.SilIndexes[LIndex]);
  end;
  for LIndex := 0 to LOld.NumVerts - 1 do
  begin
    Assert.AreEqual(LOld.Verts[LIndex].X, LNew.Verts[LIndex].X, 0);
    Assert.AreEqual(LOld.Verts[LIndex].Y, LNew.Verts[LIndex].Y, 0);
    Assert.AreEqual(LOld.Verts[LIndex].Z, LNew.Verts[LIndex].Z, 0);
  end;
  Assert.AreEqual(Length(LOld.SilEdges), Length(LNew.SilEdges));
  Assert.AreEqual(LOld.PerfectHull, LNew.PerfectHull);
end;

procedure TTestD3RenderDrawVertTriSurface.DovrebbeDerivareLeTangentiComeRCleanupTrianglesSenzaNormali;
var
  LTriangles: TStaticTriangles;
  LSurface: ID3TriSurface;
begin
  LTriangles := Default(TStaticTriangles);
  LTriangles.Verts := StaticVerts;
  LTriangles.Indexes := FIndexes;
  LTriangles := TStaticSurfaceFinisher.Cleanup(LTriangles, False, False);
  LSurface := (Cleanup as ID3SurfaceDrawVertsCleanup).CleanupDrawVerts(FVerts, FIndexes,
    TD3SurfaceTangents.WithoutNormals);
  AreEqualVerts(LTriangles.Verts, (LSurface as ID3SurfaceVertexes).DrawVerts);
end;

procedure TTestD3RenderDrawVertTriSurface.DovrebbeDerivareLeTangentiDaiTriangoliDominanti;
var
  LTriangles: TStaticTriangles;
  LSurface: ID3TriSurface;
begin
  LTriangles := Default(TStaticTriangles);
  LTriangles.Verts := StaticVerts;
  LTriangles.Indexes := FIndexes;
  LTriangles := TStaticSurfaceFinisher.Cleanup(LTriangles, False, True);
  LSurface := (Cleanup as ID3SurfaceDrawVertsCleanup).CleanupDrawVerts(FVerts, FIndexes,
    TD3SurfaceTangents.Unsmoothed);
  AreEqualVerts(LTriangles.Verts, (LSurface as ID3SurfaceVertexes).DrawVerts);
end;

procedure TTestD3RenderDrawVertTriSurface.DovrebbeTenereLeTangentiDateConKeep;
var
  LVerts: TArray<TD3SourceDrawVertex>;
  LDrawVerts: TArray<TStaticDrawVert>;
  LIndex: Integer;
begin
  LVerts := Copy(FVerts);
  for LIndex := 0 to High(LVerts) do
  begin
    LVerts[LIndex].Tangents[0] := TIdVec3.Create(1, 0, 0);
    LVerts[LIndex].Tangents[1] := TIdVec3.Create(0, LIndex, 0);
  end;
  LDrawVerts := ((Cleanup as ID3SurfaceDrawVertsCleanup).CleanupDrawVerts(LVerts, FIndexes,
    TD3SurfaceTangents.Keep) as ID3SurfaceVertexes).DrawVerts;
  for LIndex := 0 to High(LVerts) do
  begin
    Assert.AreEqual(Single(1), LDrawVerts[LIndex].Tangents[0].X);
    Assert.AreEqual(Single(LIndex), LDrawVerts[LIndex].Tangents[1].Y);
  end;
end;

procedure TTestD3RenderDrawVertTriSurface.DovrebbeDerivareLeTangentiUnaVoltaSola;
var
  LVertexes: ID3SurfaceVertexes;
  LFirst, LSecond: TArray<TStaticDrawVert>;
begin
  LVertexes := (Cleanup as ID3SurfaceDrawVertsCleanup).CleanupDrawVerts(FVerts, FIndexes,
    TD3SurfaceTangents.WithoutNormals) as ID3SurfaceVertexes;
  LFirst := LVertexes.DrawVerts;
  LSecond := LVertexes.DrawVerts;
  Assert.IsTrue(Pointer(LFirst) = Pointer(LSecond), 'lo stesso array');
end;

procedure TTestD3RenderDrawVertTriSurface.DovrebbeCopiareNormaleEColoreNeiVerticiSeparati;
var
  LSurface: ID3TriSurface;
  LDrawVerts: TArray<TStaticDrawVert>;
  LIndex: Integer;
begin
  LSurface := (Cleanup as ID3SurfaceDrawVertsCleanup).CleanupDrawVerts(FVerts, FIndexes,
    TD3SurfaceTangents.WithoutNormals);
  LDrawVerts := (LSurface as ID3SurfaceVertexes).DrawVerts;
  // a split vertex keeps the normal and the colour of the one it comes from (it is at the same place)
  for LIndex := Length(FVerts) to High(LDrawVerts) do
  begin
    Assert.AreEqual(Single(0.6), LDrawVerts[LIndex].Normal.Y, 1E-7);
    Assert.AreEqual(Byte(255), LDrawVerts[LIndex].Color.A);
    Assert.IsTrue(LDrawVerts[LIndex].Color.R >= 10);
  end;
end;

end.
