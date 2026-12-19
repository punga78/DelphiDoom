{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the cleanup of a static surface           }
{                                                                              }
{  The steps of R_CleanupTriangles (tr_trisurf.cpp) that change the triangles  }
{  of a surface, made with the classes of Framework\Models: based on the Doom  }
{  3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ModelsSurfaceCleanup;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.SurfaceCleanup.Intf;

type
  /// <summary>
  ///   The cleanup of the static surfaces with Framework\Models (the world does not use that library: the factory
  ///   gives it to the world when asked): R_CreateSilIndexes, R_RemoveDegenerateTriangles, R_IdentifySilEdges,
  ///   R_DuplicateMirroredVertexes and R_BoundTriSurf. The normals and tangents are not made: the frontend does not
  ///   use them; the texture coordinates are kept (TD3TexturedTriSurface, for the guis). The warnings of the
  ///   silhouette edges go to the log (nil: silent)
  /// </summary>
  TD3ModelsSurfaceCleanup = class(TInterfacedObject, ID3SurfaceCleanup)
  strict private
    FLog: IIdLibLog;
  public
    /// <summary>The log of the warnings, may be nil</summary>
    constructor Create(const ALog: IIdLibLog);
    /// <summary>The triangles of the surface, nil without vertexes or indexes</summary>
    function Cleanup(const AVerts: TArray<TD3SourceVertex>; const AIndexes: TArray<Integer>): ID3TriSurface;
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Models.Static.Types, DelphiDoom.Models.Static.Deform.Types,
  DelphiDoom.Models.Static.DeformBuilder, DelphiDoom.Models.Static.SilEdgeBuilder,
  DelphiDoom.IdLib.Math.Vec2, DelphiDoom.D3Render.TexturedTriSurface;

{ TD3ModelsSurfaceCleanup }

constructor TD3ModelsSurfaceCleanup.Create(const ALog: IIdLibLog);
begin
  inherited Create;
  FLog := ALog;
end;

function TD3ModelsSurfaceCleanup.Cleanup(const AVerts: TArray<TD3SourceVertex>;
  const AIndexes: TArray<Integer>): ID3TriSurface;
var
  LVerts: TArray<TStaticDrawVert>;
  LIndexes, LSilIndexes, LMirrored: TArray<Integer>;
  LStaticEdges: TArray<TStaticSilEdge>;
  LEdges: TArray<TD3SilEdge>;
  LPositions: TArray<TGeoVec3>;
  LTextureCoordinates: TArray<TIdVec2>;
  LIndex, LKept, LA, LB, LC: Integer;
  LPerfectHull: Boolean;
begin
  SetLength(LVerts, Length(AVerts));
  for LIndex := 0 to High(AVerts) do
  begin
    LVerts[LIndex].Clear;
    LVerts[LIndex].Xyz.X := AVerts[LIndex].Xyz.X;
    LVerts[LIndex].Xyz.Y := AVerts[LIndex].Xyz.Y;
    LVerts[LIndex].Xyz.Z := AVerts[LIndex].Xyz.Z;
    LVerts[LIndex].St.X := AVerts[LIndex].S;
    LVerts[LIndex].St.Y := AVerts[LIndex].T;
  end;
  TStaticDeformBuilder.RangeCheckIndexes(Length(LVerts), AIndexes);
  LIndexes := Copy(AIndexes);
  LSilIndexes := TStaticDeformBuilder.CreateSilIndexes(LVerts, LIndexes);

  // R_RemoveDegenerateTriangles: a triangle with two vertexes at the same place goes away
  LKept := 0;
  LIndex := 0;
  while LIndex + 2 < Length(LIndexes) do
  begin
    LA := LSilIndexes[LIndex];
    LB := LSilIndexes[LIndex + 1];
    LC := LSilIndexes[LIndex + 2];
    if not ((LA = LB) or (LA = LC) or (LB = LC)) then
    begin
      LIndexes[LKept] := LIndexes[LIndex];
      LIndexes[LKept + 1] := LIndexes[LIndex + 1];
      LIndexes[LKept + 2] := LIndexes[LIndex + 2];
      LSilIndexes[LKept] := LA;
      LSilIndexes[LKept + 1] := LB;
      LSilIndexes[LKept + 2] := LC;
      Inc(LKept, 3);
    end;
    Inc(LIndex, 3);
  end;
  SetLength(LIndexes, LKept);
  SetLength(LSilIndexes, LKept);

  // R_IdentifySilEdges (the coplanar edges are kept, as in the original)
  LStaticEdges := TStaticSilEdgeBuilder.Identify(LSilIndexes, LPerfectHull, FLog);
  SetLength(LEdges, Length(LStaticEdges));
  for LIndex := 0 to High(LStaticEdges) do
  begin
    LEdges[LIndex].P1 := LStaticEdges[LIndex].P1;
    LEdges[LIndex].P2 := LStaticEdges[LIndex].P2;
    LEdges[LIndex].V1 := LStaticEdges[LIndex].V1;
    LEdges[LIndex].V2 := LStaticEdges[LIndex].V2;
  end;

  // bust vertexes that share a mirrored edge into separate vertexes (they keep their position)
  TStaticDeformBuilder.SplitMirroredVertexes(LVerts, LIndexes, LMirrored);

  SetLength(LPositions, Length(LVerts));
  SetLength(LTextureCoordinates, Length(LVerts));
  for LIndex := 0 to High(LVerts) do
  begin
    LPositions[LIndex] := TGeoVec3.Make(LVerts[LIndex].Xyz.X, LVerts[LIndex].Xyz.Y, LVerts[LIndex].Xyz.Z);
    LTextureCoordinates[LIndex] := LVerts[LIndex].St;
  end;
  // the texture coordinates are kept for the guis drawn on the surface (R_RenderGuiSurf)
  Result := TD3TexturedTriSurface.Create(LPositions, LTextureCoordinates, LIndexes, LSilIndexes, LEdges,
    LPerfectHull);
end;

end.
