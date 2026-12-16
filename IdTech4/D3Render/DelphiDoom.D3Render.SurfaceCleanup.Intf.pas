{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the cleanup of a surface (contract)       }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.SurfaceCleanup.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf;

type
  /// <summary>
  ///   The cleanup of a static surface (R_CleanupTriangles of idRenderModelStatic::FinishSurfaces): the degenerate
  ///   triangles go away, the vertexes used by both texture polarities are split, the silhouette indexes and edges
  ///   are made. A strategy: the world gets one from its factory, without one the surfaces have no triangles
  /// </summary>
  ID3SurfaceCleanup = interface
    ['{93C1D6E2-7B4A-4F08-B25E-1D7F3A9C6E84}']
    /// <summary>The triangles of the surface (never nil: a surface left without triangles has no index)</summary>
    function Cleanup(const AVerts: TArray<TD3SourceVertex>; const AIndexes: TArray<Integer>): ID3TriSurface;
  end;

implementation

end.
