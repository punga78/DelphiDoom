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

interface

uses
  DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.DrawVertsCleanup.Types;

type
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
