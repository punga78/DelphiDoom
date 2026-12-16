{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - TIdQuat, the quaternion             }
{                                                                              }
{  Port of idQuat (idlib\math\Quat.h and Quat.cpp) of the Doom 3 GPL Source    }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 no project include: it would change the compiler directives of the unit
unit DelphiDoom.MathCore.Float.Quat;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>
  ///   A quaternion (idQuat): x, y, z, w as Single, 16 bytes. The product of two quaternions is
  ///   the Hamilton product (this * ARight); a quaternion times a vector rotates the vector. The
  ///   conversions to angles, matrix and rotation are in <c>TIdRotationConversions</c>.
  /// </summary>
  TIdQuat = record
    X: Single;
    Y: Single;
    Z: Single;
    W: Single;
  private
    function GetItem(const AIndex: Integer): Single;
    procedure SetItem(const AIndex: Integer; const AValue: Single);
  public
    /// <summary>A quaternion from its components</summary>
    class function Create(const AX, AY, AZ, AW: Single): TIdQuat; static;
    /// <summary>Sets the components</summary>
    procedure SetValues(const AX, AY, AZ, AW: Single);
    /// <summary>The component number AIndex, starting from zero</summary>
    property Items[const AIndex: Integer]: Single read GetItem write SetItem; default;
    /// <summary>The value with every component negated</summary>
    class operator Negative(const AValue: TIdQuat): TIdQuat;
    /// <summary>The sum ALeft + ARight, component by component</summary>
    class operator Add(const ALeft, ARight: TIdQuat): TIdQuat;
    /// <summary>The difference ALeft - ARight, component by component</summary>
    class operator Subtract(const ALeft, ARight: TIdQuat): TIdQuat;
    /// <summary>The quaternion product of ALeft and ARight, in the order of idQuat</summary>
    class operator Multiply(const ALeft, ARight: TIdQuat): TIdQuat;
    /// <summary>Rotates the vector (idQuat::operator*( idVec3 ), the inverse-sandwich form)</summary>
    class operator Multiply(const ALeft: TIdQuat; const ARight: TIdVec3): TIdVec3;
    /// <summary>ALeft scaled by ARight</summary>
    class operator Multiply(const ALeft: TIdQuat; const ARight: Single): TIdQuat;
    /// <summary>ARight scaled by ALeft</summary>
    class operator Multiply(const ALeft: Single; const ARight: TIdQuat): TIdQuat;
    /// <summary>True if the two values are exactly equal</summary>
    class operator Equal(const ALeft, ARight: TIdQuat): Boolean;
    /// <summary>True if the two values differ</summary>
    class operator NotEqual(const ALeft, ARight: TIdQuat): Boolean;
    /// <summary>True if no component differs from the one of AOther by more than AEpsilon</summary>
    function Compare(const AOther: TIdQuat; const AEpsilon: Single): Boolean;
    /// <summary>The inverse rotation</summary>
    function Inverse: TIdQuat;
    /// <summary>The Euclidean length</summary>
    function Length: Single;
    /// <summary>Normalises in place; a zero quaternion is left as it is</summary>
    procedure Normalize;
    /// <summary>The w that makes the quaternion unit length, from x, y and z</summary>
    function CalcW: Single;
    /// <summary>The number of Single components of the value</summary>
    function GetDimension: Integer;
    /// <summary>idQuat::ToCQuat, as the three components: x, y, z negated when w is negative</summary>
    procedure ToCompressed(out AX, AY, AZ: Single);
    /// <summary>idQuat::ToAngularVelocity</summary>
    function ToAngularVelocity: TIdVec3;
    /// <summary>Spherical linear interpolation (idQuat::Slerp), the polynomial functions of idMath</summary>
    procedure Slerp(const AFrom, ATo: TIdQuat; const AT: Single);
    /// <summary>The components as text, with APrecision decimals</summary>
    function ToString(const APrecision: Integer = 2): AnsiString;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.IdLib.Text.Strings;

{ TIdQuat }

class function TIdQuat.Create(const AX, AY, AZ, AW: Single): TIdQuat;
begin
  Result.X := AX;
  Result.Y := AY;
  Result.Z := AZ;
  Result.W := AW;
end;

procedure TIdQuat.SetValues(const AX, AY, AZ, AW: Single);
begin
  X := AX;
  Y := AY;
  Z := AZ;
  W := AW;
end;

function TIdQuat.GetItem(const AIndex: Integer): Single;
begin
  Result := PSingle(PByte(@X) + AIndex * SizeOf(Single))^;
end;

procedure TIdQuat.SetItem(const AIndex: Integer; const AValue: Single);
begin
  PSingle(PByte(@X) + AIndex * SizeOf(Single))^ := AValue;
end;

class operator TIdQuat.Negative(const AValue: TIdQuat): TIdQuat;
begin
  Result.X := -AValue.X;
  Result.Y := -AValue.Y;
  Result.Z := -AValue.Z;
  Result.W := -AValue.W;
end;

class operator TIdQuat.Add(const ALeft, ARight: TIdQuat): TIdQuat;
begin
  Result.X := ALeft.X + ARight.X;
  Result.Y := ALeft.Y + ARight.Y;
  Result.Z := ALeft.Z + ARight.Z;
  Result.W := ALeft.W + ARight.W;
end;

class operator TIdQuat.Subtract(const ALeft, ARight: TIdQuat): TIdQuat;
begin
  Result.X := ALeft.X - ARight.X;
  Result.Y := ALeft.Y - ARight.Y;
  Result.Z := ALeft.Z - ARight.Z;
  Result.W := ALeft.W - ARight.W;
end;

class operator TIdQuat.Multiply(const ALeft, ARight: TIdQuat): TIdQuat;
var
  LX, LY, LZ, LW: Single;
begin
  // the result may alias an operand: compute first
  LX := ALeft.W * ARight.X + ALeft.X * ARight.W + ALeft.Y * ARight.Z - ALeft.Z * ARight.Y;
  LY := ALeft.W * ARight.Y + ALeft.Y * ARight.W + ALeft.Z * ARight.X - ALeft.X * ARight.Z;
  LZ := ALeft.W * ARight.Z + ALeft.Z * ARight.W + ALeft.X * ARight.Y - ALeft.Y * ARight.X;
  LW := ALeft.W * ARight.W - ALeft.X * ARight.X - ALeft.Y * ARight.Y - ALeft.Z * ARight.Z;
  Result.X := LX;
  Result.Y := LY;
  Result.Z := LZ;
  Result.W := LW;
end;

class operator TIdQuat.Multiply(const ALeft: TIdQuat; const ARight: TIdVec3): TIdVec3;
var
  LXXZZ, LWWYY, LXW2, LXY2, LXZ2, LYW2, LYZ2, LZW2: Single;
begin
  LXXZZ := ALeft.X * ALeft.X - ALeft.Z * ALeft.Z;
  LWWYY := ALeft.W * ALeft.W - ALeft.Y * ALeft.Y;
  LXW2 := ALeft.X * ALeft.W * 2.0;
  LXY2 := ALeft.X * ALeft.Y * 2.0;
  LXZ2 := ALeft.X * ALeft.Z * 2.0;
  LYW2 := ALeft.Y * ALeft.W * 2.0;
  LYZ2 := ALeft.Y * ALeft.Z * 2.0;
  LZW2 := ALeft.Z * ALeft.W * 2.0;
  Result.X := (LXXZZ + LWWYY) * ARight.X + (LXY2 + LZW2) * ARight.Y + (LXZ2 - LYW2) * ARight.Z;
  Result.Y := (LXY2 - LZW2) * ARight.X + (ALeft.Y * ALeft.Y + ALeft.W * ALeft.W - ALeft.X * ALeft.X -
    ALeft.Z * ALeft.Z) * ARight.Y +
    (LYZ2 + LXW2) * ARight.Z;
  Result.Z := (LXZ2 + LYW2) * ARight.X + (LYZ2 - LXW2) * ARight.Y + (LWWYY - LXXZZ) * ARight.Z;
end;

class operator TIdQuat.Multiply(const ALeft: TIdQuat; const ARight: Single): TIdQuat;
begin
  Result.X := ALeft.X * ARight;
  Result.Y := ALeft.Y * ARight;
  Result.Z := ALeft.Z * ARight;
  Result.W := ALeft.W * ARight;
end;

class operator TIdQuat.Multiply(const ALeft: Single; const ARight: TIdQuat): TIdQuat;
begin
  Result := ARight * ALeft;
end;

class operator TIdQuat.Equal(const ALeft, ARight: TIdQuat): Boolean;
begin
  Result := (ALeft.X = ARight.X) and (ALeft.Y = ARight.Y) and (ALeft.Z = ARight.Z) and (ALeft.W = ARight.W);
end;

class operator TIdQuat.NotEqual(const ALeft, ARight: TIdQuat): Boolean;
begin
  Result := not (ALeft = ARight);
end;

function TIdQuat.Compare(const AOther: TIdQuat; const AEpsilon: Single): Boolean;
begin
  Result := False;
  if TIdMath.Fabs(X - AOther.X) > AEpsilon then
    Exit;
  if TIdMath.Fabs(Y - AOther.Y) > AEpsilon then
    Exit;
  if TIdMath.Fabs(Z - AOther.Z) > AEpsilon then
    Exit;
  if TIdMath.Fabs(W - AOther.W) > AEpsilon then
    Exit;
  Result := True;
end;

function TIdQuat.Inverse: TIdQuat;
begin
  Result.X := -X;
  Result.Y := -Y;
  Result.Z := -Z;
  Result.W := W;
end;

function TIdQuat.Length: Single;
var
  LSquared: Single;
begin
  LSquared := X * X + Y * Y + Z * Z + W * W;
  Result := TIdMath.Sqrt(LSquared);
end;

procedure TIdQuat.Normalize;
var
  LLength, LInverseLength: Single;
begin
  LLength := Length;
  if LLength <> 0 then
  begin
    LInverseLength := 1 / LLength;
    X := X * LInverseLength;
    Y := Y * LInverseLength;
    Z := Z * LInverseLength;
    W := W * LInverseLength;
  end;
end;

function TIdQuat.CalcW: Single;
var
  LValue: Single;
begin
  // the absolute value: rounding may make x*x + y*y + z*z a little larger than 1
  LValue := System.Abs(1.0 - (X * X + Y * Y + Z * Z));
  Result := System.Sqrt(LValue);
end;

function TIdQuat.GetDimension: Integer;
begin
  Result := 4;
end;

procedure TIdQuat.ToCompressed(out AX, AY, AZ: Single);
begin
  if W < 0.0 then
  begin
    AX := -X;
    AY := -Y;
    AZ := -Z;
  end
  else
  begin
    AX := X;
    AY := Y;
    AZ := Z;
  end;
end;

function TIdQuat.ToAngularVelocity: TIdVec3;
var
  LVector: TIdVec3;
begin
  LVector.X := X;
  LVector.Y := Y;
  LVector.Z := Z;
  LVector.Normalize;
  Result := LVector * TIdMath.ACos(W);
end;

procedure TIdQuat.Slerp(const AFrom, ATo: TIdQuat; const AT: Single);
var
  LTemp: TIdQuat;
  LOmega, LCosOmega, LSinOmega, LScale0, LScale1: Single;
begin
  if AT <= 0.0 then
  begin
    Self := AFrom;
    Exit;
  end;
  if AT >= 1.0 then
  begin
    Self := ATo;
    Exit;
  end;
  if AFrom = ATo then
  begin
    Self := ATo;
    Exit;
  end;
  LCosOmega := AFrom.X * ATo.X + AFrom.Y * ATo.Y + AFrom.Z * ATo.Z + AFrom.W * ATo.W;
  if LCosOmega < 0.0 then
  begin
    LTemp := -ATo;
    LCosOmega := -LCosOmega;
  end
  else
    LTemp := ATo;
  if (1.0 - LCosOmega) > Single(1E-6) then
  begin
    LScale0 := 1.0 - LCosOmega * LCosOmega;
    LSinOmega := TIdMath.InvSqrt(LScale0);
    LOmega := TIdMath.ATan16(LScale0 * LSinOmega, LCosOmega);
    LScale0 := TIdMath.Sin16((1.0 - AT) * LOmega) * LSinOmega;
    LScale1 := TIdMath.Sin16(AT * LOmega) * LSinOmega;
  end
  else
  begin
    LScale0 := 1.0 - AT;
    LScale1 := AT;
  end;
  Self := (LScale0 * AFrom) + (LScale1 * LTemp);
end;

function TIdQuat.ToString(const APrecision: Integer): AnsiString;
begin
  Result := TIdStrings.FloatArrayToString([X, Y, Z, W], APrecision);
end;

end.
