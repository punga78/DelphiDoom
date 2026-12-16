{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the turbo shadow volumes                  }
{                                                                              }
{  Port of R_CreateVertexProgramTurboShadowVolume and                          }
{  R_CreateTurboShadowVolume (tr_turboshadow.cpp) and of the generic           }
{  CreateShadowCache (Simd_Generic.cpp) of the Doom 3 GPL Source Code.         }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This unit }
{  is derived from the Doom 3 GPL source code and is therefore available under }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version, with the additional terms of the Doom 3 Source Code License        }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.TurboShadowBuilder;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.LightDef;

type
  /// <summary>
  ///   The shadow volumes of the dynamic path, projected to infinity (no clipping, no caps optimisation): the back
  ///   faces of the surface are the near caps and, projected, the far caps; every silhouette edge between a back face
  ///   and a front face makes a quad. r_useShadowProjectedCull 1: the back faces wholly outside one plane of the light
  ///   are made "facing" in the cull info first (the facing changes, as in the original, and a light surface made
  ///   later sees it). False (NULL) when no face casts a shadow
  /// </summary>
  TD3TurboShadowBuilder = class sealed
  strict private
    class function CountShadowingFaces(const ATri: ID3TriSurface; var ACullInfo: TD3CullInfo): Integer; static;
  public
    /// <summary>
    ///   R_CreateVertexProgramTurboShadowVolume: no vertexes of its own; the indexes name the vertexes of the surface
    ///   doubled (2i with W 1, 2i + 1 projected by the vertex program); the caps use the indexes of the surface
    /// </summary>
    class function CreateVertexProgram(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
      const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo; out AVolume: TD3ShadowVolume): Boolean; static;
    /// <summary>
    ///   R_CreateTurboShadowVolume: only the vertexes of the back faces (by their silhouette indexes) are copied, each
    ///   followed by its direction from the light with W 0 (CreateShadowCache)
    /// </summary>
    class function CreateCpu(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
      const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo; out AVolume: TD3ShadowVolume): Boolean; static;
    /// <summary>The volume of the kind given</summary>
    class function CreateVolume(const AKind: TD3TurboShadowKind; const AModelMatrix: TD3Matrix4;
      const ATri: ID3TriSurface; const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo;
      out AVolume: TD3ShadowVolume): Boolean; static;
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Render.Transform, DelphiDoom.D3Render.InteractionCull;

{ TD3TurboShadowBuilder }

class function TD3TurboShadowBuilder.CountShadowingFaces(const ATri: ID3TriSurface;
  var ACullInfo: TD3CullInfo): Integer;
var
  LIndexes: TArray<Integer>;
  LNumFaces, LFace: Integer;
begin
  Result := 0;
  LNumFaces := ATri.NumIndexes div 3;
  // if all the triangles are inside the light frustum
  if ACullInfo.CullBitsAllFront then
  begin
    // count the number of shadowing faces
    for LFace := 0 to LNumFaces - 1 do
      Inc(Result, ACullInfo.Facing[LFace]);
    Exit(LNumFaces - Result);
  end;

  // make all triangles that are outside the light frustum "facing", so they won't cast shadows
  LIndexes := ATri.Indexes;
  for LFace := 0 to LNumFaces - 1 do
    if ACullInfo.Facing[LFace] = 0 then
    begin
      if ACullInfo.CullBits[LIndexes[LFace * 3]] and ACullInfo.CullBits[LIndexes[LFace * 3 + 1]] and
        ACullInfo.CullBits[LIndexes[LFace * 3 + 2]] <> 0 then
        ACullInfo.Facing[LFace] := 1
      else
        Inc(Result);
    end;
end;

class function TD3TurboShadowBuilder.CreateVertexProgram(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
  const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo; out AVolume: TD3ShadowVolume): Boolean;
var
  LNumShadowingFaces, LNumShadowIndexes, LFace, LEdge, LF1, LF2, LV1, LV2, LI0, LI1, LI2, LBase: Integer;
  LSilEdges: TArray<TD3SilEdge>;
  LIndexes: TArray<Integer>;
  LFacing: TArray<Byte>;
begin
  AVolume := Default(TD3ShadowVolume);
  TD3InteractionCull.CalcFacing(AModelMatrix, ATri, ALight, ACullInfo);
  TD3InteractionCull.CalcCullBits(AModelMatrix, ATri, ALight, ACullInfo);

  LNumShadowingFaces := CountShadowingFaces(ATri, ACullInfo);
  // no faces are inside the light frustum and still facing the right way
  if LNumShadowingFaces = 0 then
    Exit(False);

  LFacing := ACullInfo.Facing;
  LSilEdges := ATri.SilEdges;
  AVolume.NumVerts := ATri.NumVerts * 2;
  SetLength(AVolume.Indexes, (LNumShadowingFaces + Length(LSilEdges)) * 6);

  // create new triangles along sil planes
  LNumShadowIndexes := 0;
  for LEdge := 0 to High(LSilEdges) do
  begin
    LF1 := LFacing[LSilEdges[LEdge].P1];
    LF2 := LFacing[LSilEdges[LEdge].P2];
    if LF1 xor LF2 = 0 then
      Continue;
    LV1 := LSilEdges[LEdge].V1 shl 1;
    LV2 := LSilEdges[LEdge].V2 shl 1;
    // set the two triangle winding orders based on facing without using a poorly-predictable branch
    AVolume.Indexes[LNumShadowIndexes] := LV1;
    AVolume.Indexes[LNumShadowIndexes + 1] := LV2 xor LF1;
    AVolume.Indexes[LNumShadowIndexes + 2] := LV2 xor LF2;
    AVolume.Indexes[LNumShadowIndexes + 3] := LV1 xor LF2;
    AVolume.Indexes[LNumShadowIndexes + 4] := LV1 xor LF1;
    AVolume.Indexes[LNumShadowIndexes + 5] := LV2 xor 1;
    Inc(LNumShadowIndexes, 6);
  end;

  // we aren't bothering to separate front and back caps on these
  SetLength(AVolume.Indexes, LNumShadowIndexes + LNumShadowingFaces * 6);
  AVolume.NumShadowIndexesNoFrontCaps := Length(AVolume.Indexes);
  AVolume.NumShadowIndexesNoCaps := LNumShadowIndexes;
  AVolume.ShadowCapPlaneBits := D3_SHADOW_CAP_INFINITE;
  // these have no effect, because they extend to infinity
  AVolume.Bounds.Clear;

  // put some faces on the model and some on the distant projection
  LIndexes := ATri.Indexes;
  LBase := LNumShadowIndexes;
  for LFace := 0 to ATri.NumIndexes div 3 - 1 do
  begin
    if LFacing[LFace] <> 0 then
      Continue;
    LI0 := LIndexes[LFace * 3] shl 1;
    LI1 := LIndexes[LFace * 3 + 1] shl 1;
    LI2 := LIndexes[LFace * 3 + 2] shl 1;
    AVolume.Indexes[LBase] := LI2;
    AVolume.Indexes[LBase + 1] := LI1;
    AVolume.Indexes[LBase + 2] := LI0;
    AVolume.Indexes[LBase + 3] := LI0 xor 1;
    AVolume.Indexes[LBase + 4] := LI1 xor 1;
    AVolume.Indexes[LBase + 5] := LI2 xor 1;
    Inc(LBase, 6);
  end;
  Result := True;
end;

class function TD3TurboShadowBuilder.CreateCpu(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
  const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo; out AVolume: TD3ShadowVolume): Boolean;
var
  LNumShadowingFaces, LNumShadowIndexes, LFace, LEdge, LF1, LF2, LV1, LV2, LI0, LI1, LI2, LBase: Integer;
  LVertex, LOutVerts: Integer;
  LSilEdges: TArray<TD3SilEdge>;
  LSilIndexes, LVertRemap: TArray<Integer>;
  LFacing: TArray<Byte>;
  LVerts: TArray<TGeoVec3>;
  LLocalLightOrigin: TGeoVec3;
begin
  AVolume := Default(TD3ShadowVolume);
  TD3InteractionCull.CalcFacing(AModelMatrix, ATri, ALight, ACullInfo);
  TD3InteractionCull.CalcCullBits(AModelMatrix, ATri, ALight, ACullInfo);

  LNumShadowingFaces := CountShadowingFaces(ATri, ACullInfo);
  // no faces are inside the light frustum and still facing the right way
  if LNumShadowingFaces = 0 then
    Exit(False);

  LFacing := ACullInfo.Facing;
  LSilIndexes := ATri.SilIndexes;
  LVerts := ATri.Verts;
  LLocalLightOrigin := TD3Transform.GlobalPointToLocal(AModelMatrix, ALight.GlobalLightOrigin);

  SetLength(LVertRemap, Length(LVerts));
  for LVertex := 0 to High(LVertRemap) do
    LVertRemap[LVertex] := -1;
  // this may pull in some vertexes that are outside the frustum, because they connect to vertexes inside
  for LFace := 0 to ATri.NumIndexes div 3 - 1 do
    if LFacing[LFace] = 0 then
    begin
      LVertRemap[LSilIndexes[LFace * 3]] := 0;
      LVertRemap[LSilIndexes[LFace * 3 + 1]] := 0;
      LVertRemap[LSilIndexes[LFace * 3 + 2]] := 0;
    end;

  // CreateShadowCache: every vertex used, then its projection to infinity
  SetLength(AVolume.Verts, Length(LVerts) * 2);
  LOutVerts := 0;
  for LVertex := 0 to High(LVerts) do
  begin
    if LVertRemap[LVertex] <> 0 then
      Continue;
    AVolume.Verts[LOutVerts].X := LVerts[LVertex].X;
    AVolume.Verts[LOutVerts].Y := LVerts[LVertex].Y;
    AVolume.Verts[LOutVerts].Z := LVerts[LVertex].Z;
    AVolume.Verts[LOutVerts].W := 1;
    // R_SetupProjection() builds the projection matrix with a slight crunch for depth, which keeps this w=0 division
    // from rasterizing right at the wrap around point and causing depth fighting with the rear caps
    AVolume.Verts[LOutVerts + 1].X := LVerts[LVertex].X - LLocalLightOrigin.X;
    AVolume.Verts[LOutVerts + 1].Y := LVerts[LVertex].Y - LLocalLightOrigin.Y;
    AVolume.Verts[LOutVerts + 1].Z := LVerts[LVertex].Z - LLocalLightOrigin.Z;
    AVolume.Verts[LOutVerts + 1].W := 0;
    LVertRemap[LVertex] := LOutVerts;
    Inc(LOutVerts, 2);
  end;
  SetLength(AVolume.Verts, LOutVerts);
  AVolume.NumVerts := LOutVerts;

  // create new triangles along sil planes
  LSilEdges := ATri.SilEdges;
  SetLength(AVolume.Indexes, (LNumShadowingFaces + Length(LSilEdges)) * 6);
  LNumShadowIndexes := 0;
  for LEdge := 0 to High(LSilEdges) do
  begin
    LF1 := LFacing[LSilEdges[LEdge].P1];
    LF2 := LFacing[LSilEdges[LEdge].P2];
    if LF1 xor LF2 = 0 then
      Continue;
    LV1 := LVertRemap[LSilEdges[LEdge].V1];
    LV2 := LVertRemap[LSilEdges[LEdge].V2];
    // set the two triangle winding orders based on facing without using a poorly-predictable branch
    AVolume.Indexes[LNumShadowIndexes] := LV1;
    AVolume.Indexes[LNumShadowIndexes + 1] := LV2 xor LF1;
    AVolume.Indexes[LNumShadowIndexes + 2] := LV2 xor LF2;
    AVolume.Indexes[LNumShadowIndexes + 3] := LV1 xor LF2;
    AVolume.Indexes[LNumShadowIndexes + 4] := LV1 xor LF1;
    AVolume.Indexes[LNumShadowIndexes + 5] := LV2 xor 1;
    Inc(LNumShadowIndexes, 6);
  end;

  // we aren't bothering to separate front and back caps on these
  SetLength(AVolume.Indexes, LNumShadowIndexes + LNumShadowingFaces * 6);
  AVolume.NumShadowIndexesNoFrontCaps := Length(AVolume.Indexes);
  AVolume.NumShadowIndexesNoCaps := LNumShadowIndexes;
  AVolume.ShadowCapPlaneBits := D3_SHADOW_CAP_INFINITE;
  // these have no effect, because they extend to infinity
  AVolume.Bounds.Clear;

  // put some faces on the model and some on the distant projection
  LBase := LNumShadowIndexes;
  for LFace := 0 to ATri.NumIndexes div 3 - 1 do
  begin
    if LFacing[LFace] <> 0 then
      Continue;
    LI0 := LVertRemap[LSilIndexes[LFace * 3]];
    LI1 := LVertRemap[LSilIndexes[LFace * 3 + 1]];
    LI2 := LVertRemap[LSilIndexes[LFace * 3 + 2]];
    AVolume.Indexes[LBase] := LI2;
    AVolume.Indexes[LBase + 1] := LI1;
    AVolume.Indexes[LBase + 2] := LI0;
    AVolume.Indexes[LBase + 3] := LI0 xor 1;
    AVolume.Indexes[LBase + 4] := LI1 xor 1;
    AVolume.Indexes[LBase + 5] := LI2 xor 1;
    Inc(LBase, 6);
  end;
  Result := True;
end;

class function TD3TurboShadowBuilder.CreateVolume(const AKind: TD3TurboShadowKind; const AModelMatrix: TD3Matrix4;
  const ATri: ID3TriSurface; const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo;
  out AVolume: TD3ShadowVolume): Boolean;
begin
  if AKind = TD3TurboShadowKind.VertexProgram then
    Result := CreateVertexProgram(AModelMatrix, ATri, ALight, ACullInfo, AVolume)
  else
    Result := CreateCpu(AModelMatrix, ATri, ALight, ACullInfo, AVolume);
end;

end.
