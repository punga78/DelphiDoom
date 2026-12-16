{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - model matrices and box culling           }
{                                                                              }
{  Port of R_AxisToModelMatrix, R_LocalPointToGlobal, R_GlobalPlaneToLocal,    }
{  R_RadiusCullLocalBox, R_CornerCullLocalBox and R_CullLocalBox, and          }
{  R_LocalVectorToGlobal, R_LocalPlaneToGlobal (tr_main.cpp) of the Doom 3 GPL }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Transform;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Render.Types;

type
  /// <summary>
  ///   The model matrix of a definition and the culling of its box against planes whose positive side is out. The
  ///   culls are those of r_useCulling 2 (the default): the radius test, then the eight corners
  /// </summary>
  TD3Transform = class sealed
  public
    /// <summary>R_AxisToModelMatrix</summary>
    class function AxisToModelMatrix(const AAxis: TGeoMat3; const AOrigin: TGeoVec3): TD3Matrix4; static;
    /// <summary>R_LocalPointToGlobal (no skew, no scale)</summary>
    class function LocalPointToGlobal(const AMatrix: TD3Matrix4; const APoint: TGeoVec3): TGeoVec3; static;
    /// <summary>R_GlobalPointToLocal: a point of the world in the space of the model (no skew, no scale)</summary>
    class function GlobalPointToLocal(const AMatrix: TD3Matrix4; const APoint: TGeoVec3): TGeoVec3; static;
    /// <summary>R_GlobalPlaneToLocal: a plane of the world in the space of the model (no skew, no scale)</summary>
    class function GlobalPlaneToLocal(const AMatrix: TD3Matrix4; const APlane: TGeoPlane): TGeoPlane; static;
    /// <summary>R_LocalVectorToGlobal: a direction of the model in the world (no skew, no scale)</summary>
    class function LocalVectorToGlobal(const AMatrix: TD3Matrix4; const AVector: TGeoVec3): TGeoVec3; static;
    /// <summary>R_LocalPlaneToGlobal: a plane of the model in the world (no skew, no scale)</summary>
    class function LocalPlaneToGlobal(const AMatrix: TD3Matrix4; const APlane: TGeoPlane): TGeoPlane; static;
    /// <summary>The eight corners of the bounds in world space, in the order of R_CreateEntityRefs</summary>
    class procedure BoxCorners(const ABounds: TGeoBounds; const AMatrix: TD3Matrix4;
      out ACorners: array of TGeoVec3); static;
    /// <summary>R_RadiusCullLocalBox: true when the sphere round the box is out of one plane</summary>
    class function RadiusCullLocalBox(const ABounds: TGeoBounds; const AMatrix: TD3Matrix4;
      const APlanes: array of TGeoPlane; ANumPlanes: Integer): Boolean; static;
    /// <summary>R_CornerCullLocalBox: true when the eight corners are all out of one plane</summary>
    class function CornerCullLocalBox(const ABounds: TGeoBounds; const AMatrix: TD3Matrix4;
      const APlanes: array of TGeoPlane; ANumPlanes: Integer): Boolean; static;
    /// <summary>R_CullLocalBox: the radius test, then the corners</summary>
    class function CullLocalBox(const ABounds: TGeoBounds; const AMatrix: TD3Matrix4;
      const APlanes: array of TGeoPlane; ANumPlanes: Integer): Boolean; static;
  end;

implementation

{ TD3Transform }

class function TD3Transform.AxisToModelMatrix(const AAxis: TGeoMat3; const AOrigin: TGeoVec3): TD3Matrix4;
begin
  Result[0] := AAxis.Rows[0].X;
  Result[4] := AAxis.Rows[1].X;
  Result[8] := AAxis.Rows[2].X;
  Result[12] := AOrigin.X;

  Result[1] := AAxis.Rows[0].Y;
  Result[5] := AAxis.Rows[1].Y;
  Result[9] := AAxis.Rows[2].Y;
  Result[13] := AOrigin.Y;

  Result[2] := AAxis.Rows[0].Z;
  Result[6] := AAxis.Rows[1].Z;
  Result[10] := AAxis.Rows[2].Z;
  Result[14] := AOrigin.Z;

  Result[3] := 0;
  Result[7] := 0;
  Result[11] := 0;
  Result[15] := 1;
end;

class function TD3Transform.LocalPointToGlobal(const AMatrix: TD3Matrix4; const APoint: TGeoVec3): TGeoVec3;
begin
  Result.X := APoint.X * AMatrix[0] + APoint.Y * AMatrix[4] + APoint.Z * AMatrix[8] + AMatrix[12];
  Result.Y := APoint.X * AMatrix[1] + APoint.Y * AMatrix[5] + APoint.Z * AMatrix[9] + AMatrix[13];
  Result.Z := APoint.X * AMatrix[2] + APoint.Y * AMatrix[6] + APoint.Z * AMatrix[10] + AMatrix[14];
end;

class function TD3Transform.GlobalPointToLocal(const AMatrix: TD3Matrix4; const APoint: TGeoVec3): TGeoVec3;
var
  LTemp: TGeoVec3;
begin
  LTemp.X := APoint.X - AMatrix[12];
  LTemp.Y := APoint.Y - AMatrix[13];
  LTemp.Z := APoint.Z - AMatrix[14];
  Result.X := LTemp.X * AMatrix[0] + LTemp.Y * AMatrix[1] + LTemp.Z * AMatrix[2];
  Result.Y := LTemp.X * AMatrix[4] + LTemp.Y * AMatrix[5] + LTemp.Z * AMatrix[6];
  Result.Z := LTemp.X * AMatrix[8] + LTemp.Y * AMatrix[9] + LTemp.Z * AMatrix[10];
end;

class function TD3Transform.GlobalPlaneToLocal(const AMatrix: TD3Matrix4; const APlane: TGeoPlane): TGeoPlane;
begin
  Result.A := APlane.A * AMatrix[0] + APlane.B * AMatrix[1] + APlane.C * AMatrix[2];
  Result.B := APlane.A * AMatrix[4] + APlane.B * AMatrix[5] + APlane.C * AMatrix[6];
  Result.C := APlane.A * AMatrix[8] + APlane.B * AMatrix[9] + APlane.C * AMatrix[10];
  Result.D := APlane.D + AMatrix[12] * APlane.A + AMatrix[13] * APlane.B + AMatrix[14] * APlane.C;
end;

class function TD3Transform.LocalVectorToGlobal(const AMatrix: TD3Matrix4; const AVector: TGeoVec3): TGeoVec3;
begin
  Result.X := AVector.X * AMatrix[0] + AVector.Y * AMatrix[4] + AVector.Z * AMatrix[8];
  Result.Y := AVector.X * AMatrix[1] + AVector.Y * AMatrix[5] + AVector.Z * AMatrix[9];
  Result.Z := AVector.X * AMatrix[2] + AVector.Y * AMatrix[6] + AVector.Z * AMatrix[10];
end;

class function TD3Transform.LocalPlaneToGlobal(const AMatrix: TD3Matrix4; const APlane: TGeoPlane): TGeoPlane;
var
  LOffset: Single;
begin
  Result.SetNormal(LocalVectorToGlobal(AMatrix, APlane.Normal));
  LOffset := AMatrix[12] * Result.A + AMatrix[13] * Result.B + AMatrix[14] * Result.C;
  Result.D := APlane.D - LOffset;
end;

class procedure TD3Transform.BoxCorners(const ABounds: TGeoBounds; const AMatrix: TD3Matrix4;
  out ACorners: array of TGeoVec3);
var
  LIndex: Integer;
  LPoint: TGeoVec3;
begin
  for LIndex := 0 to 7 do
  begin
    if LIndex and 1 = 0 then
      LPoint.X := ABounds.Mins.X
    else
      LPoint.X := ABounds.Maxs.X;
    if (LIndex shr 1) and 1 = 0 then
      LPoint.Y := ABounds.Mins.Y
    else
      LPoint.Y := ABounds.Maxs.Y;
    if (LIndex shr 2) and 1 = 0 then
      LPoint.Z := ABounds.Mins.Z
    else
      LPoint.Z := ABounds.Maxs.Z;
    ACorners[LIndex] := LocalPointToGlobal(AMatrix, LPoint);
  end;
end;

class function TD3Transform.RadiusCullLocalBox(const ABounds: TGeoBounds; const AMatrix: TD3Matrix4;
  const APlanes: array of TGeoPlane; ANumPlanes: Integer): Boolean;
var
  LLocalOrigin, LWorldOrigin: TGeoVec3;
  LWorldRadius: Single;
  LIndex: Integer;
begin
  LLocalOrigin := (ABounds.Mins + ABounds.Maxs) * 0.5;
  LWorldOrigin := LocalPointToGlobal(AMatrix, LLocalOrigin);
  // FIXME of the original: not correct for scaled objects
  LWorldRadius := (ABounds.Mins - LLocalOrigin).Length;
  for LIndex := 0 to ANumPlanes - 1 do
    if APlanes[LIndex].Distance(LWorldOrigin) > LWorldRadius then
      Exit(True);
  Result := False;
end;

class function TD3Transform.CornerCullLocalBox(const ABounds: TGeoBounds; const AMatrix: TD3Matrix4;
  const APlanes: array of TGeoPlane; ANumPlanes: Integer): Boolean;
var
  LCorners: array[0..7] of TGeoVec3;
  LIndex, LCorner: Integer;
begin
  BoxCorners(ABounds, AMatrix, LCorners);
  for LIndex := 0 to ANumPlanes - 1 do
  begin
    LCorner := 0;
    while LCorner < 8 do
    begin
      if APlanes[LIndex].Distance(LCorners[LCorner]) < 0 then
        Break;
      Inc(LCorner);
    end;
    // all the corners are behind one of the planes
    if LCorner = 8 then
      Exit(True);
  end;
  Result := False;
end;

class function TD3Transform.CullLocalBox(const ABounds: TGeoBounds; const AMatrix: TD3Matrix4;
  const APlanes: array of TGeoPlane; ANumPlanes: Integer): Boolean;
begin
  Result := RadiusCullLocalBox(ABounds, AMatrix, APlanes, ANumPlanes) or
    CornerCullLocalBox(ABounds, AMatrix, APlanes, ANumPlanes);
end;

end.
