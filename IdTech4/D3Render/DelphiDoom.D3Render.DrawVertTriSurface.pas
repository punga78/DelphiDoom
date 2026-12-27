{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a cleaned surface with its whole vertexes }
{                                                                              }
{  Port of the tangent step at the end of R_CleanupTriangles (tr_trisurf.cpp: }
{  R_DeriveTangentsWithoutNormals, or R_BuildDominantTris and                  }
{  R_DeriveUnsmoothedTangents) on the vertexes of a cleaned static surface, of }
{  the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a      }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source code }
{  and is therefore available under the GNU General Public License, version 3 }
{  or (at your option) any later version, with the additional terms of the    }
{  Doom 3 Source Code License (Reference\doom3\COPYING.txt: preservation of    }
{  legal notices and trademarks, no use of the licensors' names for publicity, }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DrawVertTriSurface;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Types,
  DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TexturedTriSurface, DelphiDoom.D3Render.SurfaceVertexes.Intf,
  DelphiDoom.D3Render.DrawVertsCleanup.Types;

type
  /// <summary>
  ///   The triangles of a cleaned static surface (TD3TexturedTriSurface) that also keep its whole vertexes, after the
  ///   mirrored vertexes are split: the normals of the file and, the first time they are asked, the tangents as
  ///   R_CleanupTriangles derives them (or those given, with <c>Keep</c>). The positions and texture coordinates of
  ///   the triangles are those of the vertexes
  /// </summary>
  TD3DrawVertTriSurface = class(TD3TexturedTriSurface, ID3SurfaceVertexes)
  strict private
    FDrawVerts: TArray<TStaticDrawVert>;
    FTangents: TD3SurfaceTangents;
    FTangentsDerived: Boolean;
  public
    /// <summary>
    ///   The triangles of TD3TexturedTriSurface made from the positions and texture coordinates of <c>ADrawVerts</c>
    ///   (the cleaned vertexes, kept without a copy until the tangents are derived on a copy)
    /// </summary>
    constructor Create(const ADrawVerts: TArray<TStaticDrawVert>; const AIndexes, ASilIndexes: TArray<Integer>;
      const ASilEdges: TArray<TD3SilEdge>; const APerfectHull: Boolean; const ATangents: TD3SurfaceTangents);
    /// <summary>
    ///   The vertexes with their tangents (derived the first time: R_DeriveTangentsWithoutNormals, or the dominant
    ///   triangles for unsmoothed tangents; with <c>Keep</c> those given)
    /// </summary>
    function DrawVerts: TArray<TStaticDrawVert>;
    /// <summary>How the tangents are made</summary>
    property Tangents: TD3SurfaceTangents read FTangents;
  end;

implementation

uses
  DelphiDoom.Models.Static.Deform.Types, DelphiDoom.Models.Static.DeformBuilder,
  DelphiDoom.Models.Static.TangentDeriver;

function PositionsOf(const AVerts: TArray<TStaticDrawVert>): TArray<TIdVec3>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AVerts));
  for LIndex := 0 to High(AVerts) do
    Result[LIndex] := TIdVec3.Create(AVerts[LIndex].Xyz.X, AVerts[LIndex].Xyz.Y, AVerts[LIndex].Xyz.Z);
end;

function TextureCoordinatesOf(const AVerts: TArray<TStaticDrawVert>): TArray<TIdVec2>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AVerts));
  for LIndex := 0 to High(AVerts) do
    Result[LIndex] := AVerts[LIndex].St;
end;

{ TD3DrawVertTriSurface }

constructor TD3DrawVertTriSurface.Create(const ADrawVerts: TArray<TStaticDrawVert>; const AIndexes,
  ASilIndexes: TArray<Integer>; const ASilEdges: TArray<TD3SilEdge>; const APerfectHull: Boolean;
  const ATangents: TD3SurfaceTangents);
begin
  inherited Create(PositionsOf(ADrawVerts), TextureCoordinatesOf(ADrawVerts), AIndexes, ASilIndexes, ASilEdges,
    APerfectHull);
  FDrawVerts := ADrawVerts;
  FTangents := ATangents;
  FTangentsDerived := ATangents = TD3SurfaceTangents.Keep;
end;

function TD3DrawVertTriSurface.DrawVerts: TArray<TStaticDrawVert>;
var
  LVerts: TArray<TStaticDrawVert>;
  LDominant: TArray<TStaticDominantTri>;
begin
  if not FTangentsDerived then
  begin
    // the cleanup made the triangles; the tangents are the last step of R_CleanupTriangles (the .proc surfaces are
    // not generateNormals: their normals come from the file)
    LVerts := Copy(FDrawVerts);
    if FTangents = TD3SurfaceTangents.Unsmoothed then
    begin
      LDominant := TStaticDeformBuilder.FindDominantTris(LVerts, Indexes);
      TStaticTangentDeriver.DeriveTangents(LVerts, Indexes, TStaticDeformBuilder.FindDupVerts(Length(LVerts),
        Indexes, SilIndexes), LDominant);
    end
    else
      TStaticTangentDeriver.DeriveTangentsWithoutNormals(LVerts, Indexes);
    FDrawVerts := LVerts;
    FTangentsDerived := True;
  end;
  Result := FDrawVerts;
end;

end.
