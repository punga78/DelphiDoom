{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the triangles of a surface                }
{                                                                              }
{  Port of R_BoundTriSurf and R_DeriveFacePlanes (tr_trisurf.cpp) with         }
{  idSIMD_Generic::DeriveTriPlanes (Simd_Generic.cpp) of the Doom 3 GPL Source }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source  }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.TriSurface;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf;

type
  /// <summary>
  ///   The triangles of a surface (srfTriangles_t of a model): the arrays given are kept as they are, the bounds are
  ///   those of all the vertexes and the face planes are made the first time they are asked
  /// </summary>
  TD3TriSurface = class(TInterfacedObject, ID3TriSurface)
  strict private
    FVerts: TArray<TGeoVec3>;
    FIndexes: TArray<Integer>;
    FSilIndexes: TArray<Integer>;
    FSilEdges: TArray<TD3SilEdge>;
    FPerfectHull: Boolean;
    FBounds: TGeoBounds;
    FFacePlanes: TArray<TGeoPlane>;
    FFacePlanesCalculated: Boolean;
  public
    /// <summary>The triangles (ASilIndexes as many as AIndexes); the arrays are not copied</summary>
    constructor Create(const AVerts: TArray<TGeoVec3>; const AIndexes, ASilIndexes: TArray<Integer>;
      const ASilEdges: TArray<TD3SilEdge>; const APerfectHull: Boolean);
    /// <summary>The number of vertexes</summary>
    function NumVerts: Integer;
    /// <summary>The positions</summary>
    function Verts: TArray<TGeoVec3>;
    /// <summary>The number of indexes</summary>
    function NumIndexes: Integer;
    /// <summary>The indexes</summary>
    function Indexes: TArray<Integer>;
    /// <summary>The silhouette indexes</summary>
    function SilIndexes: TArray<Integer>;
    /// <summary>The silhouette edges</summary>
    function SilEdges: TArray<TD3SilEdge>;
    /// <summary>perfectHull</summary>
    function PerfectHull: Boolean;
    /// <summary>R_BoundTriSurf</summary>
    function Bounds: TGeoBounds;
    /// <summary>R_DeriveFacePlanes, made once</summary>
    function FacePlanes: TArray<TGeoPlane>;
    /// <summary>
    ///   idSIMD_Generic::DeriveTriPlanes: the plane of every triangle, normal (c - a) x (b - a) scaled by the fast
    ///   reciprocal square root, through the first vertex
    /// </summary>
    class function DeriveTriPlanes(const AVerts: TArray<TGeoVec3>;
      const AIndexes: TArray<Integer>): TArray<TGeoPlane>; static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math;

{ TD3TriSurface }

constructor TD3TriSurface.Create(const AVerts: TArray<TGeoVec3>; const AIndexes, ASilIndexes: TArray<Integer>;
  const ASilEdges: TArray<TD3SilEdge>; const APerfectHull: Boolean);
var
  LIndex: Integer;
begin
  inherited Create;
  FVerts := AVerts;
  FIndexes := AIndexes;
  FSilIndexes := ASilIndexes;
  FSilEdges := ASilEdges;
  FPerfectHull := APerfectHull;
  FBounds.Clear;
  for LIndex := 0 to High(FVerts) do
    FBounds.AddPoint(FVerts[LIndex]);
end;

function TD3TriSurface.NumVerts: Integer;
begin
  Result := Length(FVerts);
end;

function TD3TriSurface.Verts: TArray<TGeoVec3>;
begin
  Result := FVerts;
end;

function TD3TriSurface.NumIndexes: Integer;
begin
  Result := Length(FIndexes);
end;

function TD3TriSurface.Indexes: TArray<Integer>;
begin
  Result := FIndexes;
end;

function TD3TriSurface.SilIndexes: TArray<Integer>;
begin
  Result := FSilIndexes;
end;

function TD3TriSurface.SilEdges: TArray<TD3SilEdge>;
begin
  Result := FSilEdges;
end;

function TD3TriSurface.PerfectHull: Boolean;
begin
  Result := FPerfectHull;
end;

function TD3TriSurface.Bounds: TGeoBounds;
begin
  Result := FBounds;
end;

function TD3TriSurface.FacePlanes: TArray<TGeoPlane>;
begin
  if not FFacePlanesCalculated then
  begin
    FFacePlanes := DeriveTriPlanes(FVerts, FIndexes);
    FFacePlanesCalculated := True;
  end;
  Result := FFacePlanes;
end;

class function TD3TriSurface.DeriveTriPlanes(const AVerts: TArray<TGeoVec3>;
  const AIndexes: TArray<Integer>): TArray<TGeoPlane>;
var
  LTriangle: Integer;
  LA, LB, LC, LNormal: TGeoVec3;
  LD0X, LD0Y, LD0Z, LD1X, LD1Y, LD1Z, LScale: Single;
begin
  SetLength(Result, Length(AIndexes) div 3);
  for LTriangle := 0 to High(Result) do
  begin
    LA := AVerts[AIndexes[LTriangle * 3]];
    LB := AVerts[AIndexes[LTriangle * 3 + 1]];
    LC := AVerts[AIndexes[LTriangle * 3 + 2]];

    LD0X := LB.X - LA.X;
    LD0Y := LB.Y - LA.Y;
    LD0Z := LB.Z - LA.Z;

    LD1X := LC.X - LA.X;
    LD1Y := LC.Y - LA.Y;
    LD1Z := LC.Z - LA.Z;

    LNormal.X := LD1Y * LD0Z - LD1Z * LD0Y;
    LNormal.Y := LD1Z * LD0X - LD1X * LD0Z;
    LNormal.Z := LD1X * LD0Y - LD1Y * LD0X;

    LScale := TIdMath.RSqrt(LNormal.X * LNormal.X + LNormal.Y * LNormal.Y + LNormal.Z * LNormal.Z);

    LNormal.X := LNormal.X * LScale;
    LNormal.Y := LNormal.Y * LScale;
    LNormal.Z := LNormal.Z * LScale;

    Result[LTriangle].SetNormal(LNormal);
    Result[LTriangle].FitThroughPoint(LA);
  end;
end;

end.
