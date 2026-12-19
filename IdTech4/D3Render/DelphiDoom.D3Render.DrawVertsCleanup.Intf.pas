{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the cleanup that keeps the whole vertexes }
{  (contract)                                                                  }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DrawVertsCleanup.Intf;

{$I DelphiDoom.D3Render.inc}
{$SCOPEDENUMS ON}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Render.TriSurface.Intf;

type
  /// <summary>
  ///   What R_CleanupTriangles does with the tangents of a surface once it is cleaned: they are already there (the
  ///   finished vertexes of a model file), they are derived keeping the normals of the file (a surface of the .proc:
  ///   R_DeriveTangentsWithoutNormals) or from the dominant triangle of every vertex (a material with
  ///   unsmoothedTangents: R_BuildDominantTris and R_DeriveUnsmoothedTangents)
  /// </summary>
  TD3SurfaceTangents = (Keep, WithoutNormals, Unsmoothed);

  /// <summary>
  ///   A whole vertex of a static surface before the cleanup (idDrawVert): position, texture coordinates, normal, the
  ///   two tangents (read only with <c>TD3SurfaceTangents.Keep</c>) and the colour (zero for a .proc, which has none)
  /// </summary>
  TD3SourceDrawVertex = record
    Xyz: TGeoVec3;
    S: Single;
    T: Single;
    Normal: TGeoVec3;
    Tangents: array[0..1] of TGeoVec3;
    Color: array[0..3] of Byte;
  end;

  /// <summary>
  ///   A cleanup of the static surfaces (ID3SurfaceCleanup) that can also keep the whole vertexes of a surface: the
  ///   triangles it gives are the same as those of ID3SurfaceCleanup.Cleanup for the same positions and texture
  ///   coordinates, and they also answer ID3SurfaceVertexes (the vertexes the backend puts in the vertex cache,
  ///   R_CreateAmbientCache). Get it with <c>Supports(Cleanup, ID3SurfaceDrawVertsCleanup, ...)</c>
  /// </summary>
  ID3SurfaceDrawVertsCleanup = interface
    ['{5C0E9A27-3B6D-4F81-9E42-A7D1C38B6F05}']
    /// <summary>
    ///   The triangles of the surface (never nil) from its whole vertexes; the tangents of the modes other than
    ///   <c>Keep</c> are derived the first time the vertexes are asked
    /// </summary>
    function CleanupDrawVerts(const AVerts: TArray<TD3SourceDrawVertex>; const AIndexes: TArray<Integer>;
      const ATangents: TD3SurfaceTangents): ID3TriSurface;
  end;

implementation

end.
