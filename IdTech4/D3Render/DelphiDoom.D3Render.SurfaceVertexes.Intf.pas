{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the whole vertexes of a surface           }
{  (contract)                                                                  }
{                                                                              }
{  What the backend needs of a surface beyond its positions: the idDrawVert    }
{  with texture coordinates, normal and tangents. Written for the repository. }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.SurfaceVertexes.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Models.Static.Types;

type
  /// <summary>
  ///   The vertexes of a surface as the interaction drawing reads them (srfTriangles_t verts once the tangents are
  ///   calculated): a surface of a pose derives them the first time they are asked (R_DeriveTangents of
  ///   R_CreateAmbientCache with r_useDeferredTangents 1) and keeps them
  /// </summary>
  ID3SurfaceVertexes = interface
    ['{3A7D91E0-6B24-4C58-9E1F-0B4D82C6A75E}']
    /// <summary>The vertexes, in the order of the positions, with normals and tangents (shared: do not change)</summary>
    function DrawVerts: TArray<TStaticDrawVert>;
  end;

implementation

end.
