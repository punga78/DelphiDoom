{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the texture coordinates of a surface      }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.SurfaceTextureCoordinates.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec2;

type
  /// <summary>
  ///   The texture coordinates of the vertexes of a surface (idDrawVert::st), one per vertex of
  ///   <c>ID3TriSurface.Verts</c> and in the same order: what R_RenderGuiSurf needs to put a gui on the surface
  /// </summary>
  ID3SurfaceTextureCoordinates = interface
    ['{0E7B4C93-15A2-4F68-B3D1-6C29E8A45F17}']
    /// <summary>The texture coordinates, as many as the vertexes</summary>
    function TextureCoordinates: TArray<TIdVec2>;
  end;

implementation

end.
