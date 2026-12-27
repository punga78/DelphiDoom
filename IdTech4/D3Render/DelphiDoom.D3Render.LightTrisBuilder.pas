{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the light triangles of a surface          }
{                                                                              }
{  Port of R_CreateLightTris (Interaction.cpp) of the Doom 3 GPL Source Code,  }
{  with the generic MinMax of Simd_Generic.cpp. Copyright (C) 1999-2011 id     }
{  Software LLC, a ZeniMax Media company. This unit is derived from the Doom 3 }
{  GPL source code and is therefore available under the GNU General Public    }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.LightTrisBuilder;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.LightDef;

type
  /// <summary>
  ///   The light surface of a surface (R_CreateLightTris): a subset of its triangles, never clipped. Cvars at their
  ///   defaults: r_lightAllBackFaces 0 (the caller says whether the back faces are lit) and
  ///   r_usePreciseTriangleInteractions 0 (the clipped test of the ambiguous triangles is not ported)
  /// </summary>
  TD3LightTrisBuilder = class sealed
  public
    /// <summary>
    ///   The triangles of ATri lit by the light: without AIncludeBackFaces those facing away from the light go; when
    ///   the surface is not wholly inside the light, those with all three vertexes behind one plane of the light go.
    ///   False (NULL) when no triangle is left. The facing and the cull bits are made in ACullInfo if missing (the
    ///   facing only without AIncludeBackFaces)
    /// </summary>
    class function CreateLightTris(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
      const ALight: TD3RenderLightLocal; const AIncludeBackFaces: Boolean; var ACullInfo: TD3CullInfo;
      out ALightTris: TD3LightTriangles): Boolean; static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.InteractionCull;

{ TD3LightTrisBuilder }

class function TD3LightTrisBuilder.CreateLightTris(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
  const ALight: TD3RenderLightLocal; const AIncludeBackFaces: Boolean; var ACullInfo: TD3CullInfo;
  out ALightTris: TD3LightTriangles): Boolean;
var
  LIndexes, LNew: TArray<Integer>;
  LVerts: TArray<TIdVec3>;
  LNumIndexes, LIndex, LFace, LI1, LI2, LI3: Integer;
begin
  ALightTris := Default(TD3LightTriangles);
  LIndexes := ATri.Indexes;

  // calculate cull information
  if not AIncludeBackFaces then
    TD3InteractionCull.CalcFacing(AModelMatrix, ATri, ALight, ACullInfo);
  TD3InteractionCull.CalcCullBits(AModelMatrix, ATri, ALight, ACullInfo);

  // if the surface is completely inside the light frustum and we aren't self shadowing, the whole surface is lit
  // so the light surface just references the indexes of the ambient surface
  if ACullInfo.CullBitsAllFront and AIncludeBackFaces then
  begin
    if Length(LIndexes) = 0 then
      Exit(False);
    ALightTris.Indexes := LIndexes;
    ALightTris.Bounds := ATri.Bounds;
    Exit(True);
  end;

  // the light tris indexes are a subset of the original indexes
  SetLength(LNew, Length(LIndexes));
  LNumIndexes := 0;
  LIndex := 0;
  LFace := 0;
  while LIndex < Length(LIndexes) do
  begin
    // if we aren't self shadowing, let back facing triangles get through so the smooth shaded bump maps light all
    // the way around; otherwise back face cull
    if not AIncludeBackFaces and (ACullInfo.Facing[LFace] = 0) then
    begin
      Inc(LIndex, 3);
      Inc(LFace);
      Continue;
    end;

    LI1 := LIndexes[LIndex];
    LI2 := LIndexes[LIndex + 1];
    LI3 := LIndexes[LIndex + 2];

    // fast cull outside the frustum: if all three points are off one plane side, it definately isn't visible
    if not ACullInfo.CullBitsAllFront and
      (ACullInfo.CullBits[LI1] and ACullInfo.CullBits[LI2] and ACullInfo.CullBits[LI3] <> 0) then
    begin
      Inc(LIndex, 3);
      Inc(LFace);
      Continue;
    end;

    // add to the list
    LNew[LNumIndexes] := LI1;
    LNew[LNumIndexes + 1] := LI2;
    LNew[LNumIndexes + 2] := LI3;
    Inc(LNumIndexes, 3);
    Inc(LIndex, 3);
    Inc(LFace);
  end;

  if LNumIndexes = 0 then
    Exit(False);

  SetLength(LNew, LNumIndexes);
  ALightTris.Indexes := LNew;
  // get bounds for the surface
  LVerts := ATri.Verts;
  ALightTris.Bounds.Clear;
  for LIndex := 0 to LNumIndexes - 1 do
    ALightTris.Bounds.AddPoint(LVerts[LNew[LIndex]]);
  Result := True;
end;

end.
