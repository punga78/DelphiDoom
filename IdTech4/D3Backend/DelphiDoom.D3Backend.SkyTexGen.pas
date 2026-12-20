{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the texture coordinates of a sky               }
{                                                                              }
{  Port of R_SkyboxTexGen and R_WobbleskyTexGen (tr_light.cpp) of the Doom 3   }
{  GPL Source Code: the dynamic texture coordinates of a surface whose         }
{  material has a TG_SKYBOX_CUBE or TG_WOBBLESKY_CUBE stage. Copyright (C)     }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,    }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.SkyTexGen;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Geometry.Vec3,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.View.Types;

type
  /// <summary>
  ///   The coordinates of a sky as numVerts idVec3 one after the other (the stride 0 of the texture coordinate
  ///   array), and the same coordinates as the blocks of the vertex cache
  /// </summary>
  TD3SkyTexGen = class sealed
  public
    /// <summary>R_SkyboxTexGen: the vertexes from the eye, in the space of the surface</summary>
    class function Skybox(const AVertices: TArray<TD3DrawVert>; const AModelMatrix: TD3Matrix4;
      const AViewOrigin: TGeoVec3): TArray<Single>; static;
    /// <summary>
    ///   R_WobbleskyTexGen at the time AFloatTime of the view (viewDef->floatTime, in seconds): the wobble in degrees,
    ///   the wobbles and the turns per minute are the registers named by the texgen of the material
    /// </summary>
    class function Wobblesky(const AVertices: TArray<TD3DrawVert>; const AModelMatrix: TD3Matrix4;
      const AViewOrigin: TGeoVec3; const AWobbleDegrees, AWobbleSpeed, ARotateSpeed, AFloatTime: Single):
      TArray<Single>; static;
    /// <summary>
    ///   The coordinates packed in the vertexes of a block of the vertex cache (TD3DrawVert is 60 bytes, 5 idVec3):
    ///   the cache gives back the address of the first one, the bytes after the coordinates are zero
    /// </summary>
    class function Pack(const ACoordinates: TArray<Single>): TArray<TD3DrawVert>; static;
  end;

implementation

uses
  DelphiDoom.Geometry.FloatMath,
  DelphiDoom.D3Render.Transform;

const
  // idMath::PI, a float
  D3_PI: Single = 3.14159265358979323846;

{ TD3SkyTexGen }

class function TD3SkyTexGen.Skybox(const AVertices: TArray<TD3DrawVert>; const AModelMatrix: TD3Matrix4;
  const AViewOrigin: TGeoVec3): TArray<Single>;
var
  LLocal: TGeoVec3;
  LIndex: Integer;
begin
  LLocal := TD3Transform.GlobalPointToLocal(AModelMatrix, AViewOrigin);
  SetLength(Result, Length(AVertices) * 3);
  for LIndex := 0 to High(AVertices) do
  begin
    Result[LIndex * 3] := AVertices[LIndex].Xyz[0] - LLocal.X;
    Result[LIndex * 3 + 1] := AVertices[LIndex].Xyz[1] - LLocal.Y;
    Result[LIndex * 3 + 2] := AVertices[LIndex].Xyz[2] - LLocal.Z;
  end;
end;

class function TD3SkyTexGen.Wobblesky(const AVertices: TArray<TD3DrawVert>; const AModelMatrix: TD3Matrix4;
  const AViewOrigin: TGeoVec3; const AWobbleDegrees, AWobbleSpeed, ARotateSpeed, AFloatTime: Single): TArray<Single>;
var
  LWobbleDegrees, LWobbleSpeed, LRotateSpeed: Single;
  LAngle, LSin, LCos, LZ, LSinWobble, LDot, LSquare, LInverse: Single;
  LAxis: array[0..2] of TGeoVec3;
  LTransform: TD3Matrix4;
  LLocal, LVector, LGlobal: TGeoVec3;
  LIndex: Integer;
begin
  // every step is a float, as the original computes it
  LWobbleDegrees := AWobbleDegrees * D3_PI;
  LWobbleDegrees := LWobbleDegrees / 180;
  LWobbleSpeed := AWobbleSpeed * 2;
  LWobbleSpeed := LWobbleSpeed * D3_PI;
  LWobbleSpeed := LWobbleSpeed / 60;
  LRotateSpeed := ARotateSpeed * 2;
  LRotateSpeed := LRotateSpeed * D3_PI;
  LRotateSpeed := LRotateSpeed / 60;

  // very ad-hoc "wobble" transform
  LAngle := AFloatTime * LWobbleSpeed;
  LSinWobble := Sin(LWobbleDegrees);
  LSin := Sin(LAngle);
  LSin := LSin * LSinWobble;
  LCos := Cos(LAngle);
  LCos := LCos * LSinWobble;
  LZ := Cos(LWobbleDegrees);

  LAxis[2] := TGeoVec3.Make(LCos, LSin, LZ);

  LAxis[1].X := Sin(LAngle * 2);
  LAxis[1].X := -LAxis[1].X * LSinWobble;
  LAxis[1].Z := -LSin * LSinWobble;
  LSquare := LAxis[1].X * LAxis[1].X;
  LSquare := LSquare + LAxis[1].Z * LAxis[1].Z;
  LAxis[1].Y := Sqrt(1.0 - LSquare);

  // make the second vector exactly perpendicular to the first
  LDot := LAxis[2].Dot(LAxis[1]);
  LAxis[1].X := LAxis[1].X - LDot * LAxis[2].X;
  LAxis[1].Y := LAxis[1].Y - LDot * LAxis[2].Y;
  LAxis[1].Z := LAxis[1].Z - LDot * LAxis[2].Z;
  // idVec3::Normalize
  LSquare := LAxis[1].X * LAxis[1].X;
  LSquare := LSquare + LAxis[1].Y * LAxis[1].Y;
  LSquare := LSquare + LAxis[1].Z * LAxis[1].Z;
  LInverse := TGeoMath.InvSqrt(LSquare);
  LAxis[1].X := LAxis[1].X * LInverse;
  LAxis[1].Y := LAxis[1].Y * LInverse;
  LAxis[1].Z := LAxis[1].Z * LInverse;

  // construct the third with a cross
  LAxis[0] := LAxis[1].Cross(LAxis[2]);

  // add the rotate
  LSin := Sin(LRotateSpeed * AFloatTime);
  LCos := Cos(LRotateSpeed * AFloatTime);

  LTransform[0] := LAxis[0].X * LCos + LAxis[1].X * LSin;
  LTransform[4] := LAxis[0].Y * LCos + LAxis[1].Y * LSin;
  LTransform[8] := LAxis[0].Z * LCos + LAxis[1].Z * LSin;

  LTransform[1] := LAxis[1].X * LCos - LAxis[0].X * LSin;
  LTransform[5] := LAxis[1].Y * LCos - LAxis[0].Y * LSin;
  LTransform[9] := LAxis[1].Z * LCos - LAxis[0].Z * LSin;

  LTransform[2] := LAxis[2].X;
  LTransform[6] := LAxis[2].Y;
  LTransform[10] := LAxis[2].Z;

  LTransform[3] := 0;
  LTransform[7] := 0;
  LTransform[11] := 0;
  LTransform[12] := 0;
  LTransform[13] := 0;
  LTransform[14] := 0;
  LTransform[15] := 0;

  LLocal := TD3Transform.GlobalPointToLocal(AModelMatrix, AViewOrigin);
  SetLength(Result, Length(AVertices) * 3);
  for LIndex := 0 to High(AVertices) do
  begin
    LVector.X := AVertices[LIndex].Xyz[0] - LLocal.X;
    LVector.Y := AVertices[LIndex].Xyz[1] - LLocal.Y;
    LVector.Z := AVertices[LIndex].Xyz[2] - LLocal.Z;
    LGlobal := TD3Transform.LocalPointToGlobal(LTransform, LVector);
    Result[LIndex * 3] := LGlobal.X;
    Result[LIndex * 3 + 1] := LGlobal.Y;
    Result[LIndex * 3 + 2] := LGlobal.Z;
  end;
end;

class function TD3SkyTexGen.Pack(const ACoordinates: TArray<Single>): TArray<TD3DrawVert>;
const
  FLOATS_PER_VERTEX = SizeOf(TD3DrawVert) div SizeOf(Single);
begin
  SetLength(Result, (Length(ACoordinates) + FLOATS_PER_VERTEX - 1) div FLOATS_PER_VERTEX);
  if Length(Result) = 0 then
    Exit;
  FillChar(Result[0], Length(Result) * SizeOf(TD3DrawVert), 0);
  Move(ACoordinates[0], Result[0], Length(ACoordinates) * SizeOf(Single));
end;

end.
