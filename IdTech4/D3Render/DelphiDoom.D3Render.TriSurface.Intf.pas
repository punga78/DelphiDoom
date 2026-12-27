{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the triangles of a surface (contract)     }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.TriSurface.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Geometry.Types;

type
  /// <summary>
  ///   The triangles of a surface after the cleanup of the static surfaces (srfTriangles_t): positions, indexes,
  ///   silhouette indexes (every index replaced by the first vertex at the same place), silhouette edges, bounds of
  ///   the vertexes and the face planes (made the first time they are asked, R_DeriveFacePlanes). Nothing changes
  ///   after it is made, but the cache of the planes
  /// </summary>
  ID3TriSurface = interface
    ['{6B0E4F1A-2C77-4D35-A1E9-8F3D5C2B7A41}']
    /// <summary>The number of vertexes</summary>
    function NumVerts: Integer;
    /// <summary>The positions of the vertexes (shared: do not change)</summary>
    function Verts: TArray<TIdVec3>;
    /// <summary>The number of indexes, three for every triangle</summary>
    function NumIndexes: Integer;
    /// <summary>The indexes (shared: do not change)</summary>
    function Indexes: TArray<Integer>;
    /// <summary>The silhouette indexes, one for every index</summary>
    function SilIndexes: TArray<Integer>;
    /// <summary>The silhouette edges, sorted by their planes</summary>
    function SilEdges: TArray<TD3SilEdge>;
    /// <summary>Every edge has two sides (perfectHull)</summary>
    function PerfectHull: Boolean;
    /// <summary>The bounds of all the vertexes (R_BoundTriSurf)</summary>
    function Bounds: TGeoBounds;
    /// <summary>One plane for every triangle, through its first vertex (fast reciprocal square root)</summary>
    function FacePlanes: TArray<TGeoPlane>;
  end;

implementation

end.
