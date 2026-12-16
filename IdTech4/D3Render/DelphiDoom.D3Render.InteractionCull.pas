{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - facing and cull bits of a surface         }
{                                                                              }
{  Port of R_CalcInteractionFacing and R_CalcInteractionCullBits               }
{  (Interaction.cpp) with the generic Dot, CmpGE and CmpLT of Simd_Generic.cpp }
{  of the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a   }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source code }
{  and is therefore available under the GNU General Public License, version 3  }
{  or (at your option) any later version, with the additional terms of the    }
{  Doom 3 Source Code License (Reference\doom3\COPYING.txt: preservation of    }
{  legal notices and trademarks, no use of the licensors' names for publicity, }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.InteractionCull;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.LightDef;

type
  /// <summary>
  ///   What a surface knows of a light before its light and shadow triangles are made: which triangles face the light
  ///   origin and which vertexes are behind which planes of the light. Each result is made once in the cull info
  ///   (a second call keeps it, as the original)
  /// </summary>
  TD3InteractionCull = class sealed
  public
    /// <summary>
    ///   R_CalcInteractionFacing: a byte for every triangle, 1 when the light origin (in the space of the model) is on
    ///   or in front of its face plane, and one more set to 1 for the dangling edges
    /// </summary>
    class procedure CalcFacing(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
      const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo); static;
    /// <summary>
    ///   R_CalcInteractionCullBits: the planes of the light turned inward in the space of the model; when the bounds
    ///   of the surface are in front of all six by the epsilon the whole surface is in (CullBitsAllFront), otherwise
    ///   every vertex gets bit i when it is less than the epsilon in front of plane i
    /// </summary>
    class procedure CalcCullBits(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
      const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo); static;
  end;

implementation

uses
  DelphiDoom.Geometry.Plane, DelphiDoom.D3Render.Transform;

{ TD3InteractionCull }

class procedure TD3InteractionCull.CalcFacing(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
  const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo);
var
  LLocalLightOrigin: TGeoVec3;
  LPlanes: TArray<TGeoPlane>;
  LNumFaces, LFace: Integer;
  LPlaneSide: Single;
begin
  if ACullInfo.HasFacing then
    Exit;

  LLocalLightOrigin := TD3Transform.GlobalPointToLocal(AModelMatrix, ALight.GlobalLightOrigin);
  LNumFaces := ATri.NumIndexes div 3;
  LPlanes := ATri.FacePlanes;

  SetLength(ACullInfo.Facing, LNumFaces + 1);
  // exact geometric cull against face
  for LFace := 0 to LNumFaces - 1 do
  begin
    LPlaneSide := LLocalLightOrigin.X * LPlanes[LFace].A + LLocalLightOrigin.Y * LPlanes[LFace].B +
      LLocalLightOrigin.Z * LPlanes[LFace].C + LPlanes[LFace].D;
    ACullInfo.Facing[LFace] := Ord(LPlaneSide >= 0);
  end;
  // for dangling edges to reference
  ACullInfo.Facing[LNumFaces] := 1;
end;

class procedure TD3InteractionCull.CalcCullBits(const AModelMatrix: TD3Matrix4; const ATri: ID3TriSurface;
  const ALight: TD3RenderLightLocal; var ACullInfo: TD3CullInfo);
var
  LPlane, LFrontBits, LVertex: Integer;
  LVerts: TArray<TGeoVec3>;
  LPlaneSide: Single;
  LClip: TGeoPlane;
begin
  if ACullInfo.HasCullBits then
    Exit;

  LFrontBits := 0;
  // cull the triangle surface bounding box
  for LPlane := 0 to 5 do
  begin
    ACullInfo.LocalClipPlanes[LPlane] := TD3Transform.GlobalPlaneToLocal(AModelMatrix, -ALight.FrustumPlanes[LPlane]);
    // get front bits for the whole surface
    if ATri.Bounds.PlaneDistance(ACullInfo.LocalClipPlanes[LPlane]) >= D3_LIGHT_CLIP_EPSILON then
      LFrontBits := LFrontBits or (1 shl LPlane);
  end;

  // if the surface is completely inside the light frustum
  if LFrontBits = (1 shl 6) - 1 then
  begin
    ACullInfo.CullBitsAllFront := True;
    Exit;
  end;

  LVerts := ATri.Verts;
  SetLength(ACullInfo.CullBits, Length(LVerts));
  for LPlane := 0 to 5 do
  begin
    // if completely infront of this clipping plane
    if LFrontBits and (1 shl LPlane) <> 0 then
      Continue;
    LClip := ACullInfo.LocalClipPlanes[LPlane];
    for LVertex := 0 to High(LVerts) do
    begin
      LPlaneSide := LClip.A * LVerts[LVertex].X + LClip.B * LVerts[LVertex].Y + LClip.C * LVerts[LVertex].Z + LClip.D;
      if LPlaneSide < D3_LIGHT_CLIP_EPSILON then
        ACullInfo.CullBits[LVertex] := ACullInfo.CullBits[LVertex] or (1 shl LPlane);
    end;
  end;
end;

end.
