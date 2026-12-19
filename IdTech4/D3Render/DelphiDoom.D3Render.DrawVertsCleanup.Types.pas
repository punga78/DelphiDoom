{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the whole vertexes of a static surface    }
{  before the cleanup (types)                                                  }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DrawVertsCleanup.Types;

{$I DelphiDoom.D3Render.inc}
{$SCOPEDENUMS ON}

interface

uses
  DelphiDoom.Geometry.Vec3;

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

implementation

end.
