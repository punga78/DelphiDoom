{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the projection of a decal                 }
{                                                                              }
{  Port of decalProjectionInfo_t, idRenderModelDecal::CreateProjectionInfo and }
{  GlobalProjectionInfoToLocal (ModelDecal.h, ModelDecal.cpp) of the Doom 3    }
{  GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media   }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DecalProjection;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.TexturedWinding,
  DelphiDoom.D3Render.Decal.Types;

type
  /// <summary>The making of a decal projection and its move into the space of a model (static methods)</summary>
  TD3DecalProjection = class sealed
  public
    /// <summary>
    ///   idRenderModelDecal::CreateProjectionInfo: false when the winding has not four points (the original prints a
    ///   message). The texture axes come from the s and t of the first three points
    /// </summary>
    class function CreateProjectionInfo(out AInfo: TD3DecalProjectionInfo; const AWinding: TGeoTexturedWinding;
      const AProjectionOrigin: TGeoVec3; const AParallel: Boolean; const AFadeDepth: Single;
      const AMaterialName: AnsiString; const ADecalInfo: TD3DecalInfo; const AStartTime: Integer): Boolean; static;
    /// <summary>GlobalProjectionInfoToLocal: the planes, axes, origin and bounds in the space of the model</summary>
    class function GlobalProjectionInfoToLocal(const AInfo: TD3DecalProjectionInfo; const AOrigin: TGeoVec3;
      const AAxis: TGeoMat3): TD3DecalProjectionInfo; static;
  end;

implementation

uses
  DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.TexturedPoint, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Transform;

{ TD3DecalProjection }

class function TD3DecalProjection.CreateProjectionInfo(out AInfo: TD3DecalProjectionInfo;
  const AWinding: TGeoTexturedWinding; const AProjectionOrigin: TGeoVec3; const AParallel: Boolean;
  const AFadeDepth: Single; const AMaterialName: AnsiString; const ADecalInfo: TD3DecalInfo;
  const AStartTime: Integer): Boolean;
var
  LWindingPlane: TGeoPlane;
  LDepth, LLength, LTexArea, LInverseArea: Single;
  LIndex, LCount: Integer;
  LEdge, LNormal, LTemp: TGeoVec3;
  LA, LB, LC: TGeoTexturedPoint;
  LD0, LD1: array[0..4] of Single;
begin
  AInfo := Default(TD3DecalProjectionInfo);
  LCount := AWinding.NumPoints;
  if LCount <> D3_NUM_DECAL_BOUNDING_PLANES - 2 then
    Exit(False);

  AInfo.ProjectionOrigin := AProjectionOrigin;
  AInfo.MaterialName := AMaterialName;
  AInfo.DecalInfo := ADecalInfo;
  AInfo.Parallel := AParallel;
  AInfo.FadeDepth := AFadeDepth;
  AInfo.StartTime := AStartTime;
  AInfo.Force := False;

  // get the winding plane and the depth of the projection volume
  AWinding.GetPlane(LWindingPlane);
  LDepth := LWindingPlane.Distance(AProjectionOrigin);

  // find the bounds for the projection
  AInfo.ProjectionBounds := AWinding.GetBounds;
  if AParallel then
    AInfo.ProjectionBounds.ExpandSelf(LDepth)
  else
    AInfo.ProjectionBounds.AddPoint(AProjectionOrigin);

  // calculate the world space projection volume bounding planes, positive sides face outside the decal
  if AParallel then
    for LIndex := 0 to LCount - 1 do
    begin
      LEdge := AWinding[(LIndex + 1) mod LCount].Xyz - AWinding[LIndex].Xyz;
      LNormal := LWindingPlane.Normal.Cross(LEdge);
      AInfo.BoundingPlanes[LIndex].SetNormal(LNormal);
      AInfo.BoundingPlanes[LIndex].NormalizeSelf;
      AInfo.BoundingPlanes[LIndex].FitThroughPoint(AWinding[LIndex].Xyz);
    end
  else
    for LIndex := 0 to LCount - 1 do
      AInfo.BoundingPlanes[LIndex].FromPoints(AProjectionOrigin, AWinding[LIndex].Xyz,
        AWinding[(LIndex + 1) mod LCount].Xyz);
  AInfo.BoundingPlanes[D3_NUM_DECAL_BOUNDING_PLANES - 2] := LWindingPlane;
  AInfo.BoundingPlanes[D3_NUM_DECAL_BOUNDING_PLANES - 2].D :=
    AInfo.BoundingPlanes[D3_NUM_DECAL_BOUNDING_PLANES - 2].D - LDepth;
  AInfo.BoundingPlanes[D3_NUM_DECAL_BOUNDING_PLANES - 1] := -LWindingPlane;

  // fades will be from these plane
  AInfo.FadePlanes[0] := LWindingPlane;
  AInfo.FadePlanes[0].D := AInfo.FadePlanes[0].D - AFadeDepth;
  AInfo.FadePlanes[1] := -LWindingPlane;
  AInfo.FadePlanes[1].D := AInfo.FadePlanes[1].D + (LDepth - AFadeDepth);

  // calculate the texture vectors for the winding
  LA := AWinding[0];
  LB := AWinding[1];
  LC := AWinding[2];
  LD0[0] := LB.Xyz.X - LA.Xyz.X;
  LD0[1] := LB.Xyz.Y - LA.Xyz.Y;
  LD0[2] := LB.Xyz.Z - LA.Xyz.Z;
  LD0[3] := LB.S - LA.S;
  LD0[4] := LB.T - LA.T;
  LD1[0] := LC.Xyz.X - LA.Xyz.X;
  LD1[1] := LC.Xyz.Y - LA.Xyz.Y;
  LD1[2] := LC.Xyz.Z - LA.Xyz.Z;
  LD1[3] := LC.S - LA.S;
  LD1[4] := LC.T - LA.T;

  LTexArea := (LD0[3] * LD1[4]) - (LD0[4] * LD1[3]);
  LInverseArea := 1.0 / LTexArea;

  LTemp.X := (LD0[0] * LD1[4] - LD0[4] * LD1[0]) * LInverseArea;
  LTemp.Y := (LD0[1] * LD1[4] - LD0[4] * LD1[1]) * LInverseArea;
  LTemp.Z := (LD0[2] * LD1[4] - LD0[4] * LD1[2]) * LInverseArea;
  // the normal is scaled by the inverse of the length before normalizing: the axis gives s from 0 to 1
  LLength := LTemp.NormalizeSelf;
  AInfo.TextureAxis[0].SetNormal(LTemp * (1.0 / LLength));
  AInfo.TextureAxis[0].D := AWinding[0].S - AWinding[0].Xyz.Dot(AInfo.TextureAxis[0].Normal);

  LTemp.X := (LD0[3] * LD1[0] - LD0[0] * LD1[3]) * LInverseArea;
  LTemp.Y := (LD0[3] * LD1[1] - LD0[1] * LD1[3]) * LInverseArea;
  LTemp.Z := (LD0[3] * LD1[2] - LD0[2] * LD1[3]) * LInverseArea;
  LLength := LTemp.NormalizeSelf;
  AInfo.TextureAxis[1].SetNormal(LTemp * (1.0 / LLength));
  AInfo.TextureAxis[1].D := AWinding[0].T - AWinding[0].Xyz.Dot(AInfo.TextureAxis[1].Normal);

  Result := True;
end;

class function TD3DecalProjection.GlobalProjectionInfoToLocal(const AInfo: TD3DecalProjectionInfo;
  const AOrigin: TGeoVec3; const AAxis: TGeoMat3): TD3DecalProjectionInfo;
var
  LMatrix: TD3Matrix4;
  LIndex: Integer;
begin
  LMatrix := TD3Transform.AxisToModelMatrix(AAxis, AOrigin);
  Result := AInfo;
  for LIndex := 0 to D3_NUM_DECAL_BOUNDING_PLANES - 1 do
    Result.BoundingPlanes[LIndex] := TD3Transform.GlobalPlaneToLocal(LMatrix, AInfo.BoundingPlanes[LIndex]);
  Result.FadePlanes[0] := TD3Transform.GlobalPlaneToLocal(LMatrix, AInfo.FadePlanes[0]);
  Result.FadePlanes[1] := TD3Transform.GlobalPlaneToLocal(LMatrix, AInfo.FadePlanes[1]);
  Result.TextureAxis[0] := TD3Transform.GlobalPlaneToLocal(LMatrix, AInfo.TextureAxis[0]);
  Result.TextureAxis[1] := TD3Transform.GlobalPlaneToLocal(LMatrix, AInfo.TextureAxis[1]);
  Result.ProjectionOrigin := TD3Transform.GlobalPointToLocal(LMatrix, AInfo.ProjectionOrigin);
  Result.ProjectionBounds.TranslateSelf(-AOrigin);
  Result.ProjectionBounds.RotateSelf(AAxis.Transpose);
end;

end.
