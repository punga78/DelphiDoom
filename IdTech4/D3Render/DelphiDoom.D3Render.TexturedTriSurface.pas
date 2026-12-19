{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - triangles with texture coordinates        }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.TexturedTriSurface;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec2, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Render.TriSurface, DelphiDoom.D3Render.SurfaceTextureCoordinates.Intf;

type
  /// <summary>
  ///   The triangles of a surface that also keep the texture coordinates of their vertexes (the surfaces of the .proc
  ///   and of the static models after the cleanup): a gui can be drawn on them
  /// </summary>
  TD3TexturedTriSurface = class(TD3TriSurface, ID3SurfaceTextureCoordinates)
  strict private
    FTextureCoordinates: TArray<TIdVec2>;
  public
    /// <summary>
    ///   The triangles of TD3TriSurface and one texture coordinate per vertex; EArgumentException when their numbers
    ///   differ. The arrays are not copied
    /// </summary>
    constructor Create(const AVerts: TArray<TGeoVec3>; const ATextureCoordinates: TArray<TIdVec2>;
      const AIndexes, ASilIndexes: TArray<Integer>; const ASilEdges: TArray<TD3SilEdge>; const APerfectHull: Boolean);
    /// <summary>The texture coordinates, as many as the vertexes</summary>
    function TextureCoordinates: TArray<TIdVec2>;
  end;

implementation

uses
  System.SysUtils;

const
  SCoordinatesCount = '%d texture coordinates for %d vertexes';

{ TD3TexturedTriSurface }

constructor TD3TexturedTriSurface.Create(const AVerts: TArray<TGeoVec3>; const ATextureCoordinates: TArray<TIdVec2>;
  const AIndexes, ASilIndexes: TArray<Integer>; const ASilEdges: TArray<TD3SilEdge>; const APerfectHull: Boolean);
begin
  if Length(ATextureCoordinates) <> Length(AVerts) then
    raise EArgumentException.CreateFmt(SCoordinatesCount, [Length(ATextureCoordinates), Length(AVerts)]);
  inherited Create(AVerts, AIndexes, ASilIndexes, ASilEdges, APerfectHull);
  FTextureCoordinates := ATextureCoordinates;
end;

function TD3TexturedTriSurface.TextureCoordinates: TArray<TIdVec2>;
begin
  Result := FTextureCoordinates;
end;

end.
