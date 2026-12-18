{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the triangles of a deformed surface       }
{                                                                              }
{  Port of the part of idMD5Mesh::UpdateSurface (Model_md5.cpp) that makes     }
{  the srfTriangles_t of a posed mesh from its deformInfo_t (R_BuildDeformInfo }
{  of tr_trisurf.cpp), of the Doom 3 GPL Source Code. Copyright (C) 1999-2011  }
{  id Software LLC, a ZeniMax Media company. This unit is derived from the     }
{  Doom 3 GPL source code and is therefore available under the GNU General     }
{  Public License, version 3 or (at your option) any later version, with the   }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DeformedSurface;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.Models.Static.Deform.Types,
  DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf;

type
  /// <summary>
  ///   The triangles of a surface that deforms (idMD5Mesh::UpdateSurface): the indexes, the silhouette indexes and
  ///   the silhouette edges are those of the deform info, made once on the reference pose and kept for every pose;
  ///   the positions are those of the pose, with the vertexes of the mirror seam replicated at the end. perfectHull
  ///   is false (UpdateSurface does not copy it). With the texture coordinates the surface has its whole vertexes
  ///   (<c>ID3SurfaceVertexes</c>), whose tangents are derived when they are first asked (r_useDeferredTangents 1:
  ///   the original makes them only when the backend draws); the face planes are made when the frontend asks
  /// </summary>
  TD3DeformedSurface = class sealed
  public
    /// <summary>The silhouette edges of the deform info as the frontend keeps them</summary>
    class function SilEdges(const AInfo: TStaticDeformInfo): TArray<TD3SilEdge>; static;
    /// <summary>
    ///   The triangles for the positions of the source vertexes (NumSourceVerts of them; ED3RenderException
    ///   otherwise). ASilEdges are those of SilEdges, shared by every pose
    /// </summary>
    class function Make(const AInfo: TStaticDeformInfo; const ASilEdges: TArray<TD3SilEdge>;
      const ASourcePositions: TArray<TGeoVec3>): ID3TriSurface; overload; static;
    /// <summary>
    ///   The same with the texture coordinates of the source vertexes: the surface has also its vertexes with
    ///   normals and tangents (<c>ID3SurfaceVertexes</c>, TD3DeformedTriSurface)
    /// </summary>
    class function Make(const AInfo: TStaticDeformInfo; const ASilEdges: TArray<TD3SilEdge>;
      const ASourcePositions: TArray<TGeoVec3>; const ASourceTexCoords: TArray<TIdVec2>): ID3TriSurface; overload;
      static;
  end;

implementation

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.TriSurface, DelphiDoom.D3Render.DeformedTriSurface;

const
  SBadPositions = 'The deformed surface has %d source vertexes, %d positions given';

{ TD3DeformedSurface }

class function TD3DeformedSurface.SilEdges(const AInfo: TStaticDeformInfo): TArray<TD3SilEdge>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AInfo.SilEdges));
  for LIndex := 0 to High(Result) do
  begin
    Result[LIndex].P1 := AInfo.SilEdges[LIndex].P1;
    Result[LIndex].P2 := AInfo.SilEdges[LIndex].P2;
    Result[LIndex].V1 := AInfo.SilEdges[LIndex].V1;
    Result[LIndex].V2 := AInfo.SilEdges[LIndex].V2;
  end;
end;

class function TD3DeformedSurface.Make(const AInfo: TStaticDeformInfo; const ASilEdges: TArray<TD3SilEdge>;
  const ASourcePositions: TArray<TGeoVec3>): ID3TriSurface;
var
  LPositions: TArray<TGeoVec3>;
  LIndex, LBase: Integer;
begin
  if Length(ASourcePositions) <> AInfo.NumSourceVerts then
    raise ED3RenderException.CreateFmt(SBadPositions, [AInfo.NumSourceVerts, Length(ASourcePositions)]);
  SetLength(LPositions, AInfo.NumOutputVerts);
  for LIndex := 0 to AInfo.NumSourceVerts - 1 do
    LPositions[LIndex] := ASourcePositions[LIndex];
  // replicate the mirror seam vertexes
  LBase := AInfo.NumOutputVerts - AInfo.NumMirroredVerts;
  for LIndex := 0 to AInfo.NumMirroredVerts - 1 do
    LPositions[LBase + LIndex] := LPositions[AInfo.MirroredVerts[LIndex]];
  // the indexes and the silhouette data are references of the deform info, as in the original
  Result := TD3TriSurface.Create(LPositions, AInfo.Indexes, AInfo.SilIndexes, ASilEdges, False);
end;

class function TD3DeformedSurface.Make(const AInfo: TStaticDeformInfo; const ASilEdges: TArray<TD3SilEdge>;
  const ASourcePositions: TArray<TGeoVec3>; const ASourceTexCoords: TArray<TIdVec2>): ID3TriSurface;
begin
  Result := TD3DeformedTriSurface.Create(Make(AInfo, ASilEdges, ASourcePositions), AInfo, ASourceTexCoords);
end;

end.
