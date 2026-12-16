{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the projection of a light                 }
{                                                                              }
{  Port of R_SetLightProject, R_SetLightFrustum and the projection of a point  }
{  light of R_DeriveLightData (tr_lightrun.cpp) of the Doom 3 GPL Source Code. }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This unit }
{  is derived from the Doom 3 GPL source code and is therefore available under }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version, with the additional terms of the Doom 3 Source Code License        }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.LightProjection;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane;

type
  /// <summary>The four planes of the projection of a light: s, t, q and the falloff (lightProject)</summary>
  TD3LightProject = array[0..3] of TGeoPlane;

  /// <summary>The six planes of the volume of a light, positive side out (frustum)</summary>
  TD3LightFrustumPlanes = array[0..5] of TGeoPlane;

  /// <summary>
  ///   The texture projection of a light and the planes of its volume, in the space of the light (the caller turns
  ///   them by the axis and the origin of the light)
  /// </summary>
  TD3LightProjection = class sealed
  public
    /// <summary>
    ///   R_SetLightProject: all values are relative to the origin; right and up are not normalized (their length is
    ///   the size of the projection at the target)
    /// </summary>
    class function SetLightProject(const AOrigin, ATarget, ARightVector, AUpVector, AStart,
      AStop: TGeoVec3): TD3LightProject; static;
    /// <summary>The projection of a point light: its box mapped to 0..1 (R_DeriveLightData)</summary>
    class function PointLightProject(const ARadius: TGeoVec3): TD3LightProject; static;
    /// <summary>R_SetLightFrustum: the planes s=0, t=0, s=q, t=q, falloff 0 and 1, positive sides out</summary>
    class function SetLightFrustum(const AProject: TD3LightProject): TD3LightFrustumPlanes; static;
  end;

implementation

{ TD3LightProjection }

class function TD3LightProjection.SetLightProject(const AOrigin, ATarget, ARightVector, AUpVector, AStart,
  AStop: TGeoVec3): TD3LightProject;
var
  LDist, LScale, LRightLength, LUpLength, LOffset, LTargetDotQ: Single;
  LNormal, LRight, LUp, LStartGlobal, LTargetGlobal: TGeoVec3;
  LIndex: Integer;
begin
  LRight := ARightVector;
  LRightLength := LRight.NormalizeSelf;
  LUp := AUpVector;
  LUpLength := LUp.NormalizeSelf;
  LNormal := LUp.Cross(LRight);
  LNormal.NormalizeSelf;

  LDist := ATarget.Dot(LNormal);
  if LDist < 0 then
  begin
    LDist := -LDist;
    LNormal := -LNormal;
  end;

  LScale := (0.5 * LDist) / LRightLength;
  LRight := LRight * LScale;
  LScale := -(0.5 * LDist) / LUpLength;
  LUp := LUp * LScale;

  Result[2] := TGeoPlane.Make(LNormal.X, LNormal.Y, LNormal.Z, 0);
  Result[2].D := -(AOrigin.Dot(Result[2].Normal));

  Result[0] := TGeoPlane.Make(LRight.X, LRight.Y, LRight.Z, 0);
  Result[0].D := -(AOrigin.Dot(Result[0].Normal));

  Result[1] := TGeoPlane.Make(LUp.X, LUp.Y, LUp.Z, 0);
  Result[1].D := -(AOrigin.Dot(Result[1].Normal));

  // now offset to center: the target as a point (w = 1) dotted with the planes as 4D vectors
  LTargetGlobal := ATarget + AOrigin;
  for LIndex := 0 to 1 do
  begin
    LTargetDotQ := LTargetGlobal.X * Result[2].A + LTargetGlobal.Y * Result[2].B + LTargetGlobal.Z * Result[2].C +
      Result[2].D;
    LOffset := 0.5 - (LTargetGlobal.X * Result[LIndex].A + LTargetGlobal.Y * Result[LIndex].B +
      LTargetGlobal.Z * Result[LIndex].C + Result[LIndex].D) / LTargetDotQ;
    Result[LIndex].A := Result[LIndex].A + LOffset * Result[2].A;
    Result[LIndex].B := Result[LIndex].B + LOffset * Result[2].B;
    Result[LIndex].C := Result[LIndex].C + LOffset * Result[2].C;
    Result[LIndex].D := Result[LIndex].D + LOffset * Result[2].D;
  end;

  // set the falloff vector
  LNormal := AStop - AStart;
  LDist := LNormal.NormalizeSelf;
  if LDist <= 0 then
    LDist := 1;
  LNormal := LNormal * (1.0 / LDist);
  Result[3] := TGeoPlane.Make(LNormal.X, LNormal.Y, LNormal.Z, 0);
  LStartGlobal := AStart + AOrigin;
  Result[3].D := -(LStartGlobal.Dot(Result[3].Normal));
end;

class function TD3LightProjection.PointLightProject(const ARadius: TGeoVec3): TD3LightProject;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 3 do
    Result[LIndex].Zero;
  Result[0].A := 0.5 / ARadius.X;
  Result[1].B := 0.5 / ARadius.Y;
  Result[3].C := 0.5 / ARadius.Z;
  Result[0].D := 0.5;
  Result[1].D := 0.5;
  Result[2].D := 1.0;
  Result[3].D := 0.5;
end;

class function TD3LightProjection.SetLightFrustum(const AProject: TD3LightProject): TD3LightFrustumPlanes;
var
  LIndex: Integer;
  LLength: Single;
  LPlane: TGeoPlane;
begin
  // we want the planes of s=0, s=q, t=0, and t=q
  Result[0] := AProject[0];
  Result[1] := AProject[1];
  Result[2] := TGeoPlane.Make(AProject[2].A - AProject[0].A, AProject[2].B - AProject[0].B,
    AProject[2].C - AProject[0].C, AProject[2].D - AProject[0].D);
  Result[3] := TGeoPlane.Make(AProject[2].A - AProject[1].A, AProject[2].B - AProject[1].B,
    AProject[2].C - AProject[1].C, AProject[2].D - AProject[1].D);

  // we want the planes of s=0 and s=1 for front and rear clipping planes
  Result[4] := AProject[3];
  LPlane := AProject[3];
  LPlane.D := LPlane.D - 1.0;
  Result[5] := -LPlane;

  for LIndex := 0 to 5 do
  begin
    Result[LIndex] := -Result[LIndex];
    LLength := Result[LIndex].NormalizeSelf;
    Result[LIndex].D := Result[LIndex].D / LLength;
  end;
end;

end.
