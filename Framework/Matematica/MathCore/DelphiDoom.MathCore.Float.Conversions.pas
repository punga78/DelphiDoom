{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - conversions between angles,         }
{  matrix, quaternion and rotation                                             }
{                                                                              }
{  Port of the ToAngles, ToQuat, ToCQuat, ToRotation, ToMat3 and               }
{  ToAngularVelocity members of idAngles, idMat3, idQuat, idCQuat and          }
{  idRotation (idlib\math) of the Doom 3 GPL Source Code. Copyright (C)        }
{  1999-2011 id Software LLC, a ZeniMax Media company. Based on the Doom 3     }
{  GPL Source Code (id Software).                                              }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.MathCore.Float.Conversions;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.CQuat,
  DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Quat, DelphiDoom.MathCore.Float.Rotation;

type
  /// <summary>
  ///   The conversions between the rotation types of idTech 4. In C++ every type has members that
  ///   return the others (<c>idMat3::ToQuat</c>, <c>idQuat::ToMat3</c>...); units cannot refer to
  ///   each other, so they are static functions here, named after the original member
  ///   (<c>idMat3::ToQuat</c> is <c>MatToQuat</c>). Stateless.
  /// </summary>
  TIdRotationConversions = class
    strict private
      class function AxisAngleFromQuat(const AX, AY, AZ, AW: Single): TIdRotation; static;
  public
    /// <summary>
    /// Port of idMat3::ToAngles. Reads the pitch from the sine in row 0, column 2 (clamped to
    /// -1..1 so the arc sine cannot give NaN); in the gimbal case, when the cosine of the pitch
    /// is almost zero, the roll is set to 0.
    /// </summary>
    /// <param name="AMatrix">Rotation matrix with the axes in the rows (forward, left, up).</param>
    /// <returns>Pitch, yaw and roll in degrees.</returns>
    class function MatToAngles(const AMatrix: TIdMat3): TIdAngles; static;
    /// <summary>
    /// Port of idMat3::ToQuat, with the trace method; the result is not normalized.
    /// </summary>
    /// <param name="AMatrix">Rotation matrix with the axes in the rows.</param>
    /// <returns>Quaternion with components X, Y, Z, W.</returns>
    class function MatToQuat(const AMatrix: TIdMat3): TIdQuat; static;
    /// <summary>
    /// Port of idMat3::ToCQuat: the quaternion of the matrix, negated when W is negative so that
    /// W can be rebuilt as a positive root.
    /// </summary>
    /// <returns>The X, Y, Z components of the compressed quaternion.</returns>
    class function MatToCQuat(const AMatrix: TIdMat3): TIdCQuat; static;
    /// <summary>
    /// Port of idMat3::ToRotation. The origin is the zero vector, the axis is normalized (0, 0, 1
    /// for an angle below 1e-10) and the angle is in degrees. The matrix is stored as the cached
    /// axis matrix of the result.
    /// </summary>
    /// <returns>The rotation about an axis, angle in degrees.</returns>
    class function MatToRotation(const AMatrix: TIdMat3): TIdRotation; static;
    /// <summary>
    /// Port of idMat3::ToAngularVelocity: the axis of ToRotation scaled by its angle converted to
    /// radians.
    /// </summary>
    /// <returns>Angular velocity in radians, as an axis times an angle.</returns>
    class function MatToAngularVelocity(const AMatrix: TIdMat3): TIdVec3; static;
    /// <summary>
    /// Port of idQuat::ToAngles: converts the quaternion to a matrix and then to angles.
    /// </summary>
    /// <returns>Pitch, yaw and roll in degrees.</returns>
    class function QuatToAngles(const AQuat: TIdQuat): TIdAngles; static;
    /// <summary>
    /// Port of idQuat::ToRotation. The angle is twice the arc cosine of W, in degrees; with a
    /// zero angle the axis is (0, 0, 1). The origin is the zero vector.
    /// </summary>
    class function QuatToRotation(const AQuat: TIdQuat): TIdRotation; static;
    /// <summary>
    /// Port of idQuat::ToMat3. The quaternion is expected to be normalized; the result has the
    /// axes in the rows.
    /// </summary>
    class function QuatToMat(const AQuat: TIdQuat): TIdMat3; static;
    /// <summary>
    /// Port of idQuat::ToCQuat: the compressed quaternion made by the ToCompressed method of the
    /// quaternion (X, Y, Z only).
    /// </summary>
    class function QuatToCQuat(const AQuat: TIdQuat): TIdCQuat; static;
    /// <summary>
    /// Port of idCQuat::ToAngles: expands the compressed quaternion and converts it.
    /// </summary>
    /// <returns>Pitch, yaw and roll in degrees.</returns>
    class function CQuatToAngles(const ACQuat: TIdCQuat): TIdAngles; static;
    /// <summary>
    /// Port of idCQuat::ToRotation: expands the compressed quaternion and converts it.
    /// </summary>
    class function CQuatToRotation(const ACQuat: TIdCQuat): TIdRotation; static;
    /// <summary>
    /// Port of idCQuat::ToMat3: expands the compressed quaternion and converts it to a matrix
    /// with the axes in the rows.
    /// </summary>
    class function CQuatToMat(const ACQuat: TIdCQuat): TIdMat3; static;
    /// <summary>
    /// Port of idAngles::ToQuat. The angles are in degrees and are halved internally; the
    /// components follow the id Tech 4 axis convention (yaw about Z, pitch about Y, roll about
    /// X).
    /// </summary>
    /// <param name="AAngles">Pitch, yaw and roll in degrees.</param>
    class function AnglesToQuat(const AAngles: TIdAngles): TIdQuat; static;
    /// <summary>
    /// Port of idAngles::ToRotation. A rotation about a single axis returns directly an axis of
    /// -X (roll), -Y (pitch) or -Z (yaw) with that angle; any other case goes through the
    /// quaternion.
    /// </summary>
    /// <param name="AAngles">Pitch, yaw and roll in degrees.</param>
    class function AnglesToRotation(const AAngles: TIdAngles): TIdRotation; static;
    /// <summary>
    /// Port of idAngles::ToMat3. Row 0 is the forward axis, row 1 the left axis and row 2 the up
    /// axis.
    /// </summary>
    /// <param name="AAngles">Pitch, yaw and roll in degrees.</param>
    class function AnglesToMat(const AAngles: TIdAngles): TIdMat3; static;
    /// <summary>
    /// Port of idAngles::ToAngularVelocity: the vector of AnglesToRotation scaled by its angle in
    /// radians.
    /// </summary>
    class function AnglesToAngularVelocity(const AAngles: TIdAngles): TIdVec3; static;
    /// <summary>
    /// Port of idRotation::ToAngles: computes the rotation matrix (updating a local copy) and
    /// converts it to angles.
    /// </summary>
    /// <returns>Pitch, yaw and roll in degrees.</returns>
    class function RotationToAngles(const ARotation: TIdRotation): TIdAngles; static;
  end;

implementation

uses
  System.Math, DelphiDoom.IdLib.Math.Math;

const
  NEXT_INDEX: array[0..2] of Integer = (1, 2, 0);

// the common end of idQuat::ToRotation and idAngles::ToRotation: axis and angle from x, y, z and w
class function TIdRotationConversions.AxisAngleFromQuat(const AX, AY, AZ, AW: Single): TIdRotation;
var
  LVector: TIdVec3;
  LAngle: Single;
begin
  LVector.SetValues(AX, AY, AZ);
  LAngle := TIdMath.ACos(AW);
  if LAngle = 0.0 then
    LVector.SetValues(0.0, 0.0, 1.0)
  else
  begin
    LVector.Normalize;
    LVector.FixDegenerateNormal;
    LAngle := LAngle * (2.0 * ID_RAD2DEG);
  end;
  Result := TIdRotation.Create(TIdVec3.Create(0.0, 0.0, 0.0), LVector, LAngle);
end;

{ TIdRotationConversions }

class function TIdRotationConversions.MatToAngles(const AMatrix: TIdMat3): TIdAngles;
var
  LTheta, LCosPitch: Double;
  LSinPitch: Single;
  LAngle: Single;
begin
  LSinPitch := AMatrix.Rows[0].Z;
  // cap the sine so that the arc sine cannot give a NaN
  if LSinPitch > 1.0 then
    LSinPitch := 1.0
  else if LSinPitch < -1.0 then
    LSinPitch := -1.0;
  // asin( float ) and atan2( float, float ) are the float overloads of the C++ math library: their results are
  // rounded to float (before the multiplication by the degrees per radian)
  LTheta := -Double(Single(ArcSin(Double(LSinPitch))));
  LCosPitch := Cos(LTheta);
  if LCosPitch > 8192.0 * ID_FLT_EPSILON then
  begin
    Result.Pitch := LTheta * Double(ID_RAD2DEG);
    LAngle := ArcTan2(Double(AMatrix.Rows[0].Y), Double(AMatrix.Rows[0].X));
    Result.Yaw := LAngle * ID_RAD2DEG;
    LAngle := ArcTan2(Double(AMatrix.Rows[1].Z), Double(AMatrix.Rows[2].Z));
    Result.Roll := LAngle * ID_RAD2DEG;
  end
  else
  begin
    Result.Pitch := LTheta * Double(ID_RAD2DEG);
    LAngle := -Single(ArcTan2(Double(AMatrix.Rows[1].X), Double(AMatrix.Rows[1].Y)));
    Result.Yaw := LAngle * ID_RAD2DEG;
    Result.Roll := 0;
  end;
end;

class function TIdRotationConversions.MatToQuat(const AMatrix: TIdMat3): TIdQuat;
var
  LTrace, LS, LT: Single;
  LI, LJ, LK: Integer;
begin
  LTrace := AMatrix.Rows[0].X + AMatrix.Rows[1].Y + AMatrix.Rows[2].Z;
  if LTrace > 0.0 then
  begin
    LT := LTrace + 1.0;
    LS := TIdMath.InvSqrt(LT) * 0.5;
    Result.W := LS * LT;
    Result.X := (AMatrix.Rows[2].Y - AMatrix.Rows[1].Z) * LS;
    Result.Y := (AMatrix.Rows[0].Z - AMatrix.Rows[2].X) * LS;
    Result.Z := (AMatrix.Rows[1].X - AMatrix.Rows[0].Y) * LS;
  end
  else
  begin
    LI := 0;
    if AMatrix.Rows[1].Y > AMatrix.Rows[0].X then
      LI := 1;
    if AMatrix.Rows[2].Z > AMatrix.Rows[LI][LI] then
      LI := 2;
    LJ := NEXT_INDEX[LI];
    LK := NEXT_INDEX[LJ];
    LT := (AMatrix.Rows[LI][LI] - (AMatrix.Rows[LJ][LJ] + AMatrix.Rows[LK][LK])) + 1.0;
    LS := TIdMath.InvSqrt(LT) * 0.5;
    Result[LI] := LS * LT;
    Result.W := (AMatrix.Rows[LK][LJ] - AMatrix.Rows[LJ][LK]) * LS;
    Result[LJ] := (AMatrix.Rows[LJ][LI] + AMatrix.Rows[LI][LJ]) * LS;
    Result[LK] := (AMatrix.Rows[LK][LI] + AMatrix.Rows[LI][LK]) * LS;
  end;
end;

class function TIdRotationConversions.MatToCQuat(const AMatrix: TIdMat3): TIdCQuat;
var
  LQuat: TIdQuat;
begin
  LQuat := MatToQuat(AMatrix);
  if LQuat.W < 0.0 then
    Result := TIdCQuat.Create(-LQuat.X, -LQuat.Y, -LQuat.Z)
  else
    Result := TIdCQuat.Create(LQuat.X, LQuat.Y, LQuat.Z);
end;

class function TIdRotationConversions.MatToRotation(const AMatrix: TIdMat3): TIdRotation;
var
  LTrace, LS, LT, LAngle: Single;
  LVector: TIdVec3;
  LI, LJ, LK: Integer;
begin
  LTrace := AMatrix.Rows[0].X + AMatrix.Rows[1].Y + AMatrix.Rows[2].Z;
  if LTrace > 0.0 then
  begin
    LT := LTrace + 1.0;
    LS := TIdMath.InvSqrt(LT) * 0.5;
    LAngle := LS * LT;
    LVector.X := (AMatrix.Rows[2].Y - AMatrix.Rows[1].Z) * LS;
    LVector.Y := (AMatrix.Rows[0].Z - AMatrix.Rows[2].X) * LS;
    LVector.Z := (AMatrix.Rows[1].X - AMatrix.Rows[0].Y) * LS;
  end
  else
  begin
    LI := 0;
    if AMatrix.Rows[1].Y > AMatrix.Rows[0].X then
      LI := 1;
    if AMatrix.Rows[2].Z > AMatrix.Rows[LI][LI] then
      LI := 2;
    LJ := NEXT_INDEX[LI];
    LK := NEXT_INDEX[LJ];
    LT := (AMatrix.Rows[LI][LI] - (AMatrix.Rows[LJ][LJ] + AMatrix.Rows[LK][LK])) + 1.0;
    LS := TIdMath.InvSqrt(LT) * 0.5;
    LVector[LI] := LS * LT;
    LAngle := (AMatrix.Rows[LK][LJ] - AMatrix.Rows[LJ][LK]) * LS;
    LVector[LJ] := (AMatrix.Rows[LJ][LI] + AMatrix.Rows[LI][LJ]) * LS;
    LVector[LK] := (AMatrix.Rows[LK][LI] + AMatrix.Rows[LI][LK]) * LS;
  end;
  LAngle := TIdMath.ACos(LAngle);
  if TIdMath.Fabs(LAngle) < Single(1E-10) then
  begin
    LVector.SetValues(0.0, 0.0, 1.0);
    LAngle := 0.0;
  end
  else
  begin
    LVector.Normalize;
    LVector.FixDegenerateNormal;
    LAngle := LAngle * (2.0 * ID_RAD2DEG);
  end;
  Result := TIdRotation.Create(TIdVec3.Create(0.0, 0.0, 0.0), LVector, LAngle);
  Result.SetCachedAxis(AMatrix);
end;

class function TIdRotationConversions.MatToAngularVelocity(const AMatrix: TIdMat3): TIdVec3;
var
  LRotation: TIdRotation;
begin
  LRotation := MatToRotation(AMatrix);
  Result := LRotation.Vector * (LRotation.Angle * ID_DEG2RAD);
end;

class function TIdRotationConversions.QuatToAngles(const AQuat: TIdQuat): TIdAngles;
begin
  Result := MatToAngles(QuatToMat(AQuat));
end;

class function TIdRotationConversions.QuatToRotation(const AQuat: TIdQuat): TIdRotation;
begin
  Result := AxisAngleFromQuat(AQuat.X, AQuat.Y, AQuat.Z, AQuat.W);
end;

class function TIdRotationConversions.QuatToMat(const AQuat: TIdQuat): TIdMat3;
var
  LWX, LWY, LWZ, LXX, LYY, LYZ, LXY, LXZ, LZZ, LX2, LY2, LZ2: Single;
begin
  LX2 := AQuat.X + AQuat.X;
  LY2 := AQuat.Y + AQuat.Y;
  LZ2 := AQuat.Z + AQuat.Z;
  LXX := AQuat.X * LX2;
  LXY := AQuat.X * LY2;
  LXZ := AQuat.X * LZ2;
  LYY := AQuat.Y * LY2;
  LYZ := AQuat.Y * LZ2;
  LZZ := AQuat.Z * LZ2;
  LWX := AQuat.W * LX2;
  LWY := AQuat.W * LY2;
  LWZ := AQuat.W * LZ2;
  Result.Rows[0].X := 1.0 - (LYY + LZZ);
  Result.Rows[0].Y := LXY - LWZ;
  Result.Rows[0].Z := LXZ + LWY;
  Result.Rows[1].X := LXY + LWZ;
  Result.Rows[1].Y := 1.0 - (LXX + LZZ);
  Result.Rows[1].Z := LYZ - LWX;
  Result.Rows[2].X := LXZ - LWY;
  Result.Rows[2].Y := LYZ + LWX;
  Result.Rows[2].Z := 1.0 - (LXX + LYY);
end;

class function TIdRotationConversions.QuatToCQuat(const AQuat: TIdQuat): TIdCQuat;
begin
  AQuat.ToCompressed(Result.X, Result.Y, Result.Z);
end;

class function TIdRotationConversions.CQuatToAngles(const ACQuat: TIdCQuat): TIdAngles;
begin
  Result := QuatToAngles(ACQuat.ToQuat);
end;

class function TIdRotationConversions.CQuatToRotation(const ACQuat: TIdCQuat): TIdRotation;
begin
  Result := QuatToRotation(ACQuat.ToQuat);
end;

class function TIdRotationConversions.CQuatToMat(const ACQuat: TIdCQuat): TIdMat3;
begin
  Result := QuatToMat(ACQuat.ToQuat);
end;

class function TIdRotationConversions.AnglesToQuat(const AAngles: TIdAngles): TIdQuat;
var
  LSX, LCX, LSY, LCY, LSZ, LCZ, LSXCY, LCXCY, LSXSY, LCXSY: Single;
begin
  TIdMath.SinCos(AAngles.Yaw * ID_DEG2RAD * 0.5, LSZ, LCZ);
  TIdMath.SinCos(AAngles.Pitch * ID_DEG2RAD * 0.5, LSY, LCY);
  TIdMath.SinCos(AAngles.Roll * ID_DEG2RAD * 0.5, LSX, LCX);
  LSXCY := LSX * LCY;
  LCXCY := LCX * LCY;
  LSXSY := LSX * LSY;
  LCXSY := LCX * LSY;
  Result.X := LCXSY * LSZ - LSXCY * LCZ;
  Result.Y := -LCXSY * LCZ - LSXCY * LSZ;
  Result.Z := LSXSY * LCZ - LCXCY * LSZ;
  Result.W := LCXCY * LCZ + LSXSY * LSZ;
end;

class function TIdRotationConversions.AnglesToRotation(const AAngles: TIdAngles): TIdRotation;
var
  LQuat: TIdQuat;
begin
  if AAngles.Pitch = 0.0 then
  begin
    if AAngles.Yaw = 0.0 then
      Exit(TIdRotation.Create(TIdVec3.Create(0, 0, 0), TIdVec3.Create(-1.0, 0.0, 0.0), AAngles.Roll));
    if AAngles.Roll = 0.0 then
      Exit(TIdRotation.Create(TIdVec3.Create(0, 0, 0), TIdVec3.Create(0.0, 0.0, -1.0), AAngles.Yaw));
  end
  else if (AAngles.Yaw = 0.0) and (AAngles.Roll = 0.0) then
    Exit(TIdRotation.Create(TIdVec3.Create(0, 0, 0), TIdVec3.Create(0.0, -1.0, 0.0), AAngles.Pitch));
  // the same products as AnglesToQuat
  LQuat := AnglesToQuat(AAngles);
  Result := AxisAngleFromQuat(LQuat.X, LQuat.Y, LQuat.Z, LQuat.W);
end;

class function TIdRotationConversions.AnglesToMat(const AAngles: TIdAngles): TIdMat3;
var
  LSR, LSP, LSY, LCR, LCP, LCY: Single;
begin
  TIdMath.SinCos(AAngles.Yaw * ID_DEG2RAD, LSY, LCY);
  TIdMath.SinCos(AAngles.Pitch * ID_DEG2RAD, LSP, LCP);
  TIdMath.SinCos(AAngles.Roll * ID_DEG2RAD, LSR, LCR);
  Result.Rows[0].SetValues(LCP * LCY, LCP * LSY, -LSP);
  Result.Rows[1].SetValues(LSR * LSP * LCY + LCR * -LSY, LSR * LSP * LSY + LCR * LCY, LSR * LCP);
  Result.Rows[2].SetValues(LCR * LSP * LCY + -LSR * -LSY, LCR * LSP * LSY + -LSR * LCY, LCR * LCP);
end;

class function TIdRotationConversions.AnglesToAngularVelocity(const AAngles: TIdAngles): TIdVec3;
var
  LRotation: TIdRotation;
begin
  LRotation := AnglesToRotation(AAngles);
  Result := LRotation.Vector * (LRotation.Angle * ID_DEG2RAD);
end;

class function TIdRotationConversions.RotationToAngles(const ARotation: TIdRotation): TIdAngles;
var
  LCopy: TIdRotation;
begin
  LCopy := ARotation;
  Result := MatToAngles(LCopy.ToMat3);
end;

end.
