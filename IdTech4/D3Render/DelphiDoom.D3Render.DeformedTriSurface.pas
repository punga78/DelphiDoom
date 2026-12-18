{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a posed surface with its tangents         }
{                                                                              }
{  Port of the vertexes of idMD5Mesh::UpdateSurface (Model_md5.cpp: texture    }
{  coordinates, positions of the pose, mirror seam) and of the deferred        }
{  R_DeriveTangents of R_CreateAmbientCache (tr_light.cpp), of the Doom 3 GPL  }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DeformedTriSurface;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds, DelphiDoom.IdLib.Math.Vec2,
  DelphiDoom.Models.Static.Types, DelphiDoom.Models.Static.Deform.Types, DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.SurfaceVertexes.Intf;

type
  /// <summary>
  ///   The triangles of a pose (the positions, indexes and silhouette of <c>ASurface</c>) with their whole vertexes:
  ///   the texture coordinates of the mesh, the positions of the pose, the mirror seam replicated, then the normals
  ///   and tangents of R_DeriveTangents over the deform info (smoothed over the triangles with the duplicated
  ///   vertexes, or from the dominant triangle of each vertex when the material asks for unsmoothed tangents). They
  ///   are derived the first time they are asked, as the original defers them to the drawing
  /// </summary>
  TD3DeformedTriSurface = class(TInterfacedObject, ID3TriSurface, ID3SurfaceVertexes)
  strict private
    FSurface: ID3TriSurface;
    FInfo: TStaticDeformInfo;
    FTexCoords: TArray<TIdVec2>;
    FDrawVerts: TArray<TStaticDrawVert>;
    FDerived: Boolean;
  public
    /// <summary>
    ///   The surface of the pose, its deform info and the texture coordinates of the source vertexes
    ///   (NumSourceVerts of them; ED3RenderException otherwise)
    /// </summary>
    constructor Create(const ASurface: ID3TriSurface; const AInfo: TStaticDeformInfo;
      const ATexCoords: TArray<TIdVec2>);
    /// <inheritdoc/>
    function NumVerts: Integer;
    /// <inheritdoc/>
    function Verts: TArray<TGeoVec3>;
    /// <inheritdoc/>
    function NumIndexes: Integer;
    /// <inheritdoc/>
    function Indexes: TArray<Integer>;
    /// <inheritdoc/>
    function SilIndexes: TArray<Integer>;
    /// <inheritdoc/>
    function SilEdges: TArray<TD3SilEdge>;
    /// <inheritdoc/>
    function PerfectHull: Boolean;
    /// <inheritdoc/>
    function Bounds: TGeoBounds;
    /// <inheritdoc/>
    function FacePlanes: TArray<TGeoPlane>;
    /// <inheritdoc/>
    function DrawVerts: TArray<TStaticDrawVert>;
  end;

implementation

uses
  DelphiDoom.D3Render.Types, DelphiDoom.Models.Static.TangentDeriver;

const
  SBadTexCoords = 'The deformed surface has %d source vertexes, %d texture coordinates given';

{ TD3DeformedTriSurface }

constructor TD3DeformedTriSurface.Create(const ASurface: ID3TriSurface; const AInfo: TStaticDeformInfo;
  const ATexCoords: TArray<TIdVec2>);
begin
  inherited Create;
  if Length(ATexCoords) <> AInfo.NumSourceVerts then
    raise ED3RenderException.CreateFmt(SBadTexCoords, [AInfo.NumSourceVerts, Length(ATexCoords)]);
  FSurface := ASurface;
  FInfo := AInfo;
  FTexCoords := ATexCoords;
end;

function TD3DeformedTriSurface.NumVerts: Integer;
begin
  Result := FSurface.NumVerts;
end;

function TD3DeformedTriSurface.Verts: TArray<TGeoVec3>;
begin
  Result := FSurface.Verts;
end;

function TD3DeformedTriSurface.NumIndexes: Integer;
begin
  Result := FSurface.NumIndexes;
end;

function TD3DeformedTriSurface.Indexes: TArray<Integer>;
begin
  Result := FSurface.Indexes;
end;

function TD3DeformedTriSurface.SilIndexes: TArray<Integer>;
begin
  Result := FSurface.SilIndexes;
end;

function TD3DeformedTriSurface.SilEdges: TArray<TD3SilEdge>;
begin
  Result := FSurface.SilEdges;
end;

function TD3DeformedTriSurface.PerfectHull: Boolean;
begin
  Result := FSurface.PerfectHull;
end;

function TD3DeformedTriSurface.Bounds: TGeoBounds;
begin
  Result := FSurface.Bounds;
end;

function TD3DeformedTriSurface.FacePlanes: TArray<TGeoPlane>;
begin
  Result := FSurface.FacePlanes;
end;

function TD3DeformedTriSurface.DrawVerts: TArray<TStaticDrawVert>;
var
  LPositions: TArray<TGeoVec3>;
  LIndex, LBase: Integer;
begin
  if not FDerived then
  begin
    LPositions := FSurface.Verts;
    SetLength(FDrawVerts, FInfo.NumOutputVerts);
    for LIndex := 0 to FInfo.NumSourceVerts - 1 do
    begin
      FDrawVerts[LIndex].Clear;
      FDrawVerts[LIndex].St := FTexCoords[LIndex];
      FDrawVerts[LIndex].Xyz.X := LPositions[LIndex].X;
      FDrawVerts[LIndex].Xyz.Y := LPositions[LIndex].Y;
      FDrawVerts[LIndex].Xyz.Z := LPositions[LIndex].Z;
    end;
    // replicate the mirror seam vertexes
    LBase := FInfo.NumOutputVerts - FInfo.NumMirroredVerts;
    for LIndex := 0 to FInfo.NumMirroredVerts - 1 do
      FDrawVerts[LBase + LIndex] := FDrawVerts[FInfo.MirroredVerts[LIndex]];
    // set face planes, vertex normals, tangents (the planes are the cache of the surface, not these)
    TStaticTangentDeriver.DeriveTangents(FDrawVerts, FInfo.Indexes, FInfo.DupVerts, FInfo.DominantTris);
    FDerived := True;
  end;
  Result := FDrawVerts;
end;

end.
