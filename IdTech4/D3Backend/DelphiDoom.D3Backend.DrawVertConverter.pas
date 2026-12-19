{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the vertexes of the frontend for the cache     }
{                                                                              }
{  The idDrawVert that R_CreateAmbientCache copies into the vertex cache       }
{  (tr_light.cpp), made from what the frontend of IdTech4\D3Render gives: the  }
{  whole vertexes of a surface, the vertexes of a decal, the positions of the  }
{  frustum of a fog light. Written for the repository.                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.DrawVertConverter;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Geometry.Vec3,
  DelphiDoom.Models.Static.Types,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Backend.View.Types;

type
  /// <summary>
  ///   Copies of the vertexes of the frontend in the layout of the vertex cache (TD3DrawVert, 60 bytes), field by
  ///   field (the records of IdTech4\D3Render and Framework\Formati\Models are not packed). It has no state
  /// </summary>
  TD3DrawVertConverter = class sealed
  public
    /// <summary>An idDrawVert of Framework\Formati\Models</summary>
    class function FromStatic(const AVertex: TStaticDrawVert): TD3DrawVert; static;
    /// <summary>The vertexes of Framework\Formati\Models, in order</summary>
    class function FromStaticArray(const AVerts: TArray<TStaticDrawVert>): TArray<TD3DrawVert>; static;
    /// <summary>
    ///   The vertexes of the triangles of a surface: the whole ones (ID3SurfaceVertexes: .proc and model files with
    ///   their normals and tangents, MD5 poses, particles) or, for a surface that only has positions, the positions
    ///   and the texture coordinates (ID3SurfaceTextureCoordinates, zero without), with normal, tangents and colour
    ///   zero; <c>AWhole</c> says which
    /// </summary>
    class function FromSurface(const ASurface: ID3TriSurface; out AWhole: Boolean): TArray<TD3DrawVert>; static;
    /// <summary>The vertexes of a decal: position, texture coordinates and colour (R_AddDecalDrawSurf)</summary>
    class function FromDecal(const AVerts: TArray<TD3DecalVertex>): TArray<TD3DrawVert>; static;
    /// <summary>Positions only (the frustum triangles of a light, R_PolytopeSurface: the rest is zero)</summary>
    class function FromPositions(const APositions: TArray<TGeoVec3>): TArray<TD3DrawVert>; static;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Vec2,
  DelphiDoom.D3Render.SurfaceVertexes.Intf,
  DelphiDoom.D3Render.SurfaceTextureCoordinates.Intf;

{ TD3DrawVertConverter }

class function TD3DrawVertConverter.FromStatic(const AVertex: TStaticDrawVert): TD3DrawVert;
var
  LTangent: Integer;
begin
  Result.Xyz[0] := AVertex.Xyz.X;
  Result.Xyz[1] := AVertex.Xyz.Y;
  Result.Xyz[2] := AVertex.Xyz.Z;
  Result.St[0] := AVertex.St.X;
  Result.St[1] := AVertex.St.Y;
  Result.Normal[0] := AVertex.Normal.X;
  Result.Normal[1] := AVertex.Normal.Y;
  Result.Normal[2] := AVertex.Normal.Z;
  for LTangent := 0 to 1 do
  begin
    Result.Tangents[LTangent, 0] := AVertex.Tangents[LTangent].X;
    Result.Tangents[LTangent, 1] := AVertex.Tangents[LTangent].Y;
    Result.Tangents[LTangent, 2] := AVertex.Tangents[LTangent].Z;
  end;
  Result.Color[0] := AVertex.Color.R;
  Result.Color[1] := AVertex.Color.G;
  Result.Color[2] := AVertex.Color.B;
  Result.Color[3] := AVertex.Color.A;
end;

class function TD3DrawVertConverter.FromStaticArray(const AVerts: TArray<TStaticDrawVert>): TArray<TD3DrawVert>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AVerts));
  for LIndex := 0 to High(AVerts) do
    Result[LIndex] := FromStatic(AVerts[LIndex]);
end;

class function TD3DrawVertConverter.FromSurface(const ASurface: ID3TriSurface;
  out AWhole: Boolean): TArray<TD3DrawVert>;
var
  LVertexes: ID3SurfaceVertexes;
  LCoordinates: ID3SurfaceTextureCoordinates;
  LTexture: TArray<TIdVec2>;
  LIndex: Integer;
begin
  AWhole := Supports(ASurface, ID3SurfaceVertexes, LVertexes);
  if AWhole then
    Exit(FromStaticArray(LVertexes.DrawVerts));
  Result := FromPositions(ASurface.Verts);
  if not Supports(ASurface, ID3SurfaceTextureCoordinates, LCoordinates) then
    Exit;
  LTexture := LCoordinates.TextureCoordinates;
  for LIndex := 0 to High(Result) do
    if LIndex <= High(LTexture) then
    begin
      Result[LIndex].St[0] := LTexture[LIndex].X;
      Result[LIndex].St[1] := LTexture[LIndex].Y;
    end;
end;

class function TD3DrawVertConverter.FromDecal(const AVerts: TArray<TD3DecalVertex>): TArray<TD3DrawVert>;
var
  LIndex, LComponent: Integer;
begin
  SetLength(Result, Length(AVerts));
  for LIndex := 0 to High(AVerts) do
  begin
    Result[LIndex] := Default(TD3DrawVert);
    Result[LIndex].Xyz[0] := AVerts[LIndex].Xyz.X;
    Result[LIndex].Xyz[1] := AVerts[LIndex].Xyz.Y;
    Result[LIndex].Xyz[2] := AVerts[LIndex].Xyz.Z;
    Result[LIndex].St[0] := AVerts[LIndex].S;
    Result[LIndex].St[1] := AVerts[LIndex].T;
    for LComponent := 0 to 3 do
      Result[LIndex].Color[LComponent] := AVerts[LIndex].Color[LComponent];
  end;
end;

class function TD3DrawVertConverter.FromPositions(const APositions: TArray<TGeoVec3>): TArray<TD3DrawVert>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(APositions));
  for LIndex := 0 to High(APositions) do
  begin
    Result[LIndex] := Default(TD3DrawVert);
    Result[LIndex].Xyz[0] := APositions[LIndex].X;
    Result[LIndex].Xyz[1] := APositions[LIndex].Y;
    Result[LIndex].Xyz[2] := APositions[LIndex].Z;
  end;
end;

end.
