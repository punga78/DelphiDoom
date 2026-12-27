{******************************************************************************}
{                                                                              }
{  DelphiDoom: idLib math - TIdVec3, the 3D vector of idTech 4                 }
{                                                                              }
{  Port of idLib (id Software, Doom 3, GPL v3): idVec3 of idlib\math\Vector.h  }
{  and Vector.cpp. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media    }
{  company.                                                                    }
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
unit DelphiDoom.IdLib.Math.Vec3;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.IdLib.Math.Vec2;

type
  /// <summary>
  ///   A 3D vector of Singles (idVec3), 12 bytes, no padding. Operators as in TIdVec2: the product
  ///   of two vectors is the dot product, <c>Cross</c> is the cross product. Not ported: ToMat3,
  ///   ToAngles and ToPolar return idMat3, idAngles and idPolar3 in C++, types of other units: here
  ///   <c>ToAngles</c> and <c>ToPolar</c> give the three numbers (pitch, yaw, roll / radius, theta,
  ///   phi) as out parameters.
  /// </summary>
  TIdVec3 = record
    X: Single;
    Y: Single;
    Z: Single;
    strict private
      class function FloorDouble(const AValue: Double): Double; static;
      class function SqrtF(const AValue: Single): Single; static;
      class function SinF(const AValue: Single): Single; static;
      class function ArcCosF(const AValue: Single): Single; static;
      class function Atan2Degrees(const AY, AX: Single): Single; static;
  private
    function GetItem(const AIndex: Integer): Single;
    procedure SetItem(const AIndex: Integer; const AValue: Single);
  public
    /// <summary>
    /// Creates a vector from its three coordinates (idVec3(x, y, z)).
    /// </summary>
    class function Create(const AX, AY, AZ: Single): TIdVec3; static;
    /// <summary>
    /// Sets the three coordinates (Port of idVec3::Set).
    /// </summary>
    procedure SetValues(const AX, AY, AZ: Single);
    /// <summary>
    /// Sets the three coordinates to 0 (Port of idVec3::Zero).
    /// </summary>
    procedure Zero;
    /// <summary>
    /// Reads or writes a coordinate by index 0..2 (X, Y, Z), like idVec3::operator[].
    /// The index is not range checked: it addresses memory past the record if out of range.
    /// </summary>
    property Items[const AIndex: Integer]: Single read GetItem write SetItem; default;
    /// <summary>
    /// Returns the vector with all three signs flipped.
    /// </summary>
    class operator Negative(const AValue: TIdVec3): TIdVec3;
    /// <summary>
    /// Returns the component-wise sum.
    /// </summary>
    class operator Add(const ALeft, ARight: TIdVec3): TIdVec3;
    /// <summary>
    /// Returns the component-wise difference ALeft - ARight.
    /// </summary>
    class operator Subtract(const ALeft, ARight: TIdVec3): TIdVec3;
    /// <summary>The dot product</summary>
    class operator Multiply(const ALeft, ARight: TIdVec3): Single;
    /// <summary>
    /// Returns the vector with the three coordinates scaled by a factor.
    /// </summary>
    class operator Multiply(const ALeft: TIdVec3; const ARight: Single): TIdVec3;
    /// <summary>
    /// Returns the vector with the three coordinates scaled by a factor given on the left.
    /// </summary>
    class operator Multiply(const ALeft: Single; const ARight: TIdVec3): TIdVec3;
    /// <summary>
    /// Returns the vector divided by ARight, computed as a multiplication by 1 / ARight like idVec3::operator/.
    /// </summary>
    class operator Divide(const ALeft: TIdVec3; const ARight: Single): TIdVec3;
    /// <summary>
    /// Exact comparison of the three coordinates (idVec3::Compare).
    /// </summary>
    class operator Equal(const ALeft, ARight: TIdVec3): Boolean;
    /// <summary>
    /// Negation of the exact comparison.
    /// </summary>
    class operator NotEqual(const ALeft, ARight: TIdVec3): Boolean;
    /// <summary>
    /// Tells whether every coordinate differs from the other vector by at most AEpsilon
    /// (Port of idVec3::Compare with epsilon).
    /// </summary>
    function Compare(const AValue: TIdVec3; const AEpsilon: Single): Boolean; overload;
    /// <summary>
    /// Exact comparison of the three coordinates, the same test as the = operator (Port of idVec3::Compare).
    /// </summary>
    function Compare(const AValue: TIdVec3): Boolean; overload;
    /// <summary>operator/=(idVec3): divides component by component</summary>
    procedure DivideComponents(const AValue: TIdVec3);
    /// <summary>
    /// Returns the cross product of this vector and AValue, this x AValue (Port of idVec3::Cross).
    /// </summary>
    function Cross(const AValue: TIdVec3): TIdVec3; overload;
    /// <summary>Sets the vector to the cross product of ALeft and ARight</summary>
    procedure Cross(const ALeft, ARight: TIdVec3); overload;
    /// <summary>
    /// Euclidean length computed with TIdMath.Sqrt (Port of idVec3::Length).
    /// </summary>
    function Length: Single;
    /// <summary>
    /// Squared length, with no square root (Port of idVec3::LengthSqr).
    /// </summary>
    function LengthSqr: Single;
    /// <summary>
    /// Length from the cheap RSqrt estimate; less accurate than Length (Port of idVec3::LengthFast).
    /// </summary>
    function LengthFast: Single;
    /// <summary>
    /// Scales the vector to length 1 using the 32-bit InvSqrt (Port of idVec3::Normalize).
    /// </summary>
    /// <returns>The length before normalizing; a zero vector is not guarded.</returns>
    function Normalize: Single;
    /// <summary>
    /// Scales the vector to length 1 using the cheap RSqrt estimate (Port of idVec3::NormalizeFast).
    /// </summary>
    /// <returns>The approximate length before normalizing.</returns>
    function NormalizeFast: Single;
    /// <summary>
    ///   Cleans a normal that should be axial: true if it changed (the exact 0 and 1 are restored)
    /// </summary>
    function FixDegenerateNormal: Boolean;
    /// <summary>
    /// Sets to zero every coordinate whose magnitude is below 1e-30 (Port of idVec3::FixDenormals).
    /// </summary>
    /// <returns>True if at least one coordinate was changed.</returns>
    function FixDenormals: Boolean;
    /// <summary>
    /// Shortens the vector to at most ALength, keeping its direction (Port of idVec3::Truncate).
    /// A zero ALength gives the zero vector; a shorter vector is left alone.
    /// </summary>
    procedure Truncate(const ALength: Single);
    /// <summary>
    /// Limits each coordinate to the box between AMin and AMax (Port of idVec3::Clamp).
    /// </summary>
    procedure Clamp(const AMin, AMax: TIdVec3);
    /// <summary>
    /// Rounds each coordinate to the nearest integer value by floor(x + 0.5), keeping it a float
    /// (Port of idVec3::Snap).
    /// </summary>
    procedure Snap;
    /// <summary>
    /// Truncates each coordinate toward zero to an integer value, keeping it a float; out-of-range values
    /// become -2147483648 (Port of idVec3::SnapInt).
    /// </summary>
    procedure SnapInt;
    /// <summary>
    /// Always 3, the number of coordinates (Port of idVec3::GetDimension).
    /// </summary>
    function GetDimension: Integer;
    /// <summary>
    /// Returns the X and Y coordinates as a 2D vector, dropping Z.
    /// </summary>
    function ToVec2: TIdVec2;
    /// <summary>The yaw in degrees, in [0, 360)</summary>
    function ToYaw: Single;
    /// <summary>
    /// Pitch of the direction in degrees, 0..360: the elevation angle of the vector over the XY plane.
    /// A vector along the Z axis gives 90 (up) or 270 (down or zero). Port of idVec3::ToPitch.
    /// </summary>
    function ToPitch: Single;
    /// <summary>idVec3::ToAngles: pitch, yaw and roll (the original gives -pitch, yaw, 0)</summary>
    procedure ToAngles(out APitch, AYaw, ARoll: Single);
    /// <summary>idVec3::ToPolar: radius, theta (yaw) and phi (-pitch)</summary>
    procedure ToPolar(out ARadius, ATheta, APhi: Single);
    /// <summary>Two vectors that are orthogonal to this one and to each other</summary>
    procedure NormalVectors(out ALeft, ADown: TIdVec3);
    /// <summary>
    /// Builds two vectors that are perpendicular to each other and to this one (Port of idVec3::OrthogonalBasis).
    /// The two vectors are of unit length when this vector is.
    /// </summary>
    /// <param name="ALeft">Receives the first perpendicular vector.</param>
    /// <param name="AUp">Receives the second perpendicular vector.</param>
    procedure OrthogonalBasis(out ALeft, AUp: TIdVec3);
    /// <summary>
    /// Removes from this vector its component along ANormal, so it lies on the plane (Port of idVec3::ProjectOntoPlane).
    /// </summary>
    /// <param name="ANormal">The plane normal, of unit length.</param>
    /// <param name="AOverBounce">1 gives an exact projection; other values scale the removed part
    /// (multiplied if the vector points into the plane, divided otherwise).</param>
    procedure ProjectOntoPlane(const ANormal: TIdVec3; const AOverBounce: Single);
    /// <summary>
    /// Projects this vector onto the plane of ANormal by moving it along a direction perpendicular to itself
    /// (Port of idVec3::ProjectAlongPlane).
    /// </summary>
    /// <param name="AEpsilon">Smallest accepted dot product of the sliding direction with ANormal.</param>
    /// <param name="AOverBounce">Scale of the correction, as in ProjectOntoPlane.</param>
    /// <returns>False, leaving the vector unchanged, when the direction is nearly parallel to the plane.</returns>
    function ProjectAlongPlane(const ANormal: TIdVec3; const AEpsilon, AOverBounce: Single): Boolean;
    /// <summary>
    /// Sets Z from the vector length and ARadius: a sphere near the center, a hyperbolic sheet farther out
    /// (Port of idVec3::ProjectSelfOntoSphere).
    /// </summary>
    /// <param name="ARadius">The sphere radius.</param>
    procedure ProjectSelfOntoSphere(const ARadius: Single);
    /// <summary>
    /// Sets this vector to the linear interpolation from AV1 to AV2 (Port of idVec3::Lerp).
    /// </summary>
    /// <param name="AL">Blend factor; values at or below 0 give AV1 and at or above 1 give AV2.</param>
    procedure Lerp(const AV1, AV2: TIdVec3; const AL: Single);
    /// <summary>Spherical linear interpolation from V1 to V2 (normalized vectors)</summary>
    procedure SLerp(const AV1, AV2: TIdVec3; const AT: Single);
    /// <summary>
    /// Formats the three coordinates separated by spaces, with trailing zeros removed (Port of idVec3::ToString).
    /// </summary>
    /// <param name="APrecision">Decimals kept before the trailing zeros are trimmed.</param>
    function ToString(const APrecision: Integer = 2): AnsiString;
  end;

  /// <summary>A pointer to a TIdVec3</summary>
  PIdVec3 = ^TIdVec3;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.IdLib.Math.Math, DelphiDoom.IdLib.Text.Strings;

const
  LERP_DELTA: Double = 1E-6;

class function TIdVec3.FloorDouble(const AValue: Double): Double;
begin
  Result := System.Int(AValue);
  if (AValue < 0) and (Result <> AValue) then
    Result := Result - 1;
end;

// the float overloads of the math functions of the C++ library: the result is rounded to a float
class function TIdVec3.SqrtF(const AValue: Single): Single;
var
  LRounded: Single;
begin
  // a Single result of a function stays in the FPU unrounded: the local variable rounds it to a float
  LRounded := System.Sqrt(AValue);
  Result := LRounded;
end;

class function TIdVec3.SinF(const AValue: Single): Single;
var
  LRounded: Single;
begin
  LRounded := System.Sin(AValue);
  Result := LRounded;
end;

class function TIdVec3.ArcCosF(const AValue: Single): Single;
var
  LRounded: Single;
begin
  LRounded := ArcCos(AValue);
  Result := LRounded;
end;

// RAD2DEG( atan2( y, x ) ) with the float overload of atan2 of the C++ library: the angle is a float before the product
class function TIdVec3.Atan2Degrees(const AY, AX: Single): Single;
var
  LRadians: Single;
begin
  LRadians := ArcTan2(Double(AY), Double(AX));
  Result := LRadians * ID_RAD2DEG;
end;

{ TIdVec3 }

class function TIdVec3.Create(const AX, AY, AZ: Single): TIdVec3;
begin
  Result.X := AX;
  Result.Y := AY;
  Result.Z := AZ;
end;

procedure TIdVec3.SetValues(const AX, AY, AZ: Single);
begin
  X := AX;
  Y := AY;
  Z := AZ;
end;

procedure TIdVec3.Zero;
begin
  X := 0.0;
  Y := 0.0;
  Z := 0.0;
end;

function TIdVec3.GetItem(const AIndex: Integer): Single;
begin
  Result := PSingle(PByte(@X) + AIndex * SizeOf(Single))^;
end;

procedure TIdVec3.SetItem(const AIndex: Integer; const AValue: Single);
begin
  PSingle(PByte(@X) + AIndex * SizeOf(Single))^ := AValue;
end;

class operator TIdVec3.Negative(const AValue: TIdVec3): TIdVec3;
begin
  Result.X := -AValue.X;
  Result.Y := -AValue.Y;
  Result.Z := -AValue.Z;
end;

class operator TIdVec3.Add(const ALeft, ARight: TIdVec3): TIdVec3;
begin
  Result.X := ALeft.X + ARight.X;
  Result.Y := ALeft.Y + ARight.Y;
  Result.Z := ALeft.Z + ARight.Z;
end;

class operator TIdVec3.Subtract(const ALeft, ARight: TIdVec3): TIdVec3;
begin
  Result.X := ALeft.X - ARight.X;
  Result.Y := ALeft.Y - ARight.Y;
  Result.Z := ALeft.Z - ARight.Z;
end;

class operator TIdVec3.Multiply(const ALeft, ARight: TIdVec3): Single;
begin
  Result := ALeft.X * ARight.X + ALeft.Y * ARight.Y + ALeft.Z * ARight.Z;
end;

class operator TIdVec3.Multiply(const ALeft: TIdVec3; const ARight: Single): TIdVec3;
begin
  Result.X := ALeft.X * ARight;
  Result.Y := ALeft.Y * ARight;
  Result.Z := ALeft.Z * ARight;
end;

class operator TIdVec3.Multiply(const ALeft: Single; const ARight: TIdVec3): TIdVec3;
begin
  Result.X := ARight.X * ALeft;
  Result.Y := ARight.Y * ALeft;
  Result.Z := ARight.Z * ALeft;
end;

class operator TIdVec3.Divide(const ALeft: TIdVec3; const ARight: Single): TIdVec3;
var
  LInverse: Single;
begin
  LInverse := 1.0 / ARight;
  Result.X := ALeft.X * LInverse;
  Result.Y := ALeft.Y * LInverse;
  Result.Z := ALeft.Z * LInverse;
end;

class operator TIdVec3.Equal(const ALeft, ARight: TIdVec3): Boolean;
begin
  Result := (ALeft.X = ARight.X) and (ALeft.Y = ARight.Y) and (ALeft.Z = ARight.Z);
end;

class operator TIdVec3.NotEqual(const ALeft, ARight: TIdVec3): Boolean;
begin
  Result := not ((ALeft.X = ARight.X) and (ALeft.Y = ARight.Y) and (ALeft.Z = ARight.Z));
end;

function TIdVec3.Compare(const AValue: TIdVec3; const AEpsilon: Single): Boolean;
begin
  if TIdMath.Fabs(X - AValue.X) > AEpsilon then
    Exit(False);
  if TIdMath.Fabs(Y - AValue.Y) > AEpsilon then
    Exit(False);
  if TIdMath.Fabs(Z - AValue.Z) > AEpsilon then
    Exit(False);
  Result := True;
end;

function TIdVec3.Compare(const AValue: TIdVec3): Boolean;
begin
  Result := Self = AValue;
end;

procedure TIdVec3.DivideComponents(const AValue: TIdVec3);
begin
  X := X / AValue.X;
  Y := Y / AValue.Y;
  Z := Z / AValue.Z;
end;

function TIdVec3.Cross(const AValue: TIdVec3): TIdVec3;
begin
  Result.X := Y * AValue.Z - Z * AValue.Y;
  Result.Y := Z * AValue.X - X * AValue.Z;
  Result.Z := X * AValue.Y - Y * AValue.X;
end;

procedure TIdVec3.Cross(const ALeft, ARight: TIdVec3);
var
  LX, LY, LZ: Single;
begin
  // A or B may be Self: the original writes x before reading it, which gives a wrong result there;
  // the three components are computed first here
  LX := ALeft.Y * ARight.Z - ALeft.Z * ARight.Y;
  LY := ALeft.Z * ARight.X - ALeft.X * ARight.Z;
  LZ := ALeft.X * ARight.Y - ALeft.Y * ARight.X;
  X := LX;
  Y := LY;
  Z := LZ;
end;

function TIdVec3.Length: Single;
begin
  Result := TIdMath.Sqrt(X * X + Y * Y + Z * Z);
end;

function TIdVec3.LengthSqr: Single;
begin
  Result := X * X + Y * Y + Z * Z;
end;

function TIdVec3.LengthFast: Single;
var
  LSqrLength: Single;
begin
  LSqrLength := X * X + Y * Y + Z * Z;
  Result := LSqrLength * TIdMath.RSqrt(LSqrLength);
end;

function TIdVec3.Normalize: Single;
var
  LSqrLength, LInvLength: Single;
begin
  LSqrLength := X * X + Y * Y + Z * Z;
  LInvLength := TIdMath.InvSqrt(LSqrLength);
  X := X * LInvLength;
  Y := Y * LInvLength;
  Z := Z * LInvLength;
  Result := LInvLength * LSqrLength;
end;

function TIdVec3.NormalizeFast: Single;
var
  LSqrLength, LInvLength: Single;
begin
  LSqrLength := X * X + Y * Y + Z * Z;
  LInvLength := TIdMath.RSqrt(LSqrLength);
  X := X * LInvLength;
  Y := Y * LInvLength;
  Z := Z * LInvLength;
  Result := LInvLength * LSqrLength;
end;

function TIdVec3.FixDegenerateNormal: Boolean;
begin
  if X = 0.0 then
  begin
    if Y = 0.0 then
    begin
      if Z > 0.0 then
      begin
        if Z <> 1.0 then
        begin
          Z := 1.0;
          Exit(True);
        end;
      end
      else
      begin
        if Z <> -1.0 then
        begin
          Z := -1.0;
          Exit(True);
        end;
      end;
      Exit(False);
    end
    else if Z = 0.0 then
    begin
      if Y > 0.0 then
      begin
        if Y <> 1.0 then
        begin
          Y := 1.0;
          Exit(True);
        end;
      end
      else
      begin
        if Y <> -1.0 then
        begin
          Y := -1.0;
          Exit(True);
        end;
      end;
      Exit(False);
    end;
  end
  else if Y = 0.0 then
  begin
    if Z = 0.0 then
    begin
      if X > 0.0 then
      begin
        if X <> 1.0 then
        begin
          X := 1.0;
          Exit(True);
        end;
      end
      else
      begin
        if X <> -1.0 then
        begin
          X := -1.0;
          Exit(True);
        end;
      end;
      Exit(False);
    end;
  end;
  // the axial vectors returned above, so here the other two components are never both zero: the
  // "return false" of the original after each of the three tests below cannot be reached
  if TIdMath.Fabs(X) = 1.0 then
  begin
    if (Y <> 0.0) or (Z <> 0.0) then
    begin
      Y := 0.0;
      Z := 0.0;
      Exit(True);
    end;
  end
  else if TIdMath.Fabs(Y) = 1.0 then
  begin
    if (X <> 0.0) or (Z <> 0.0) then
    begin
      X := 0.0;
      Z := 0.0;
      Exit(True);
    end;
  end
  else if TIdMath.Fabs(Z) = 1.0 then
  begin
    if (X <> 0.0) or (Y <> 0.0) then
    begin
      X := 0.0;
      Y := 0.0;
      Exit(True);
    end;
  end;
  Result := False;
end;

function TIdVec3.FixDenormals: Boolean;
begin
  Result := False;
  if System.Abs(X) < Single(1E-30) then
  begin
    X := 0.0;
    Result := True;
  end;
  if System.Abs(Y) < Single(1E-30) then
  begin
    Y := 0.0;
    Result := True;
  end;
  if System.Abs(Z) < Single(1E-30) then
  begin
    Z := 0.0;
    Result := True;
  end;
end;

procedure TIdVec3.Truncate(const ALength: Single);
var
  LLength2, LInvLength: Single;
begin
  if ALength = 0 then
    Zero
  else
  begin
    LLength2 := LengthSqr;
    if LLength2 > ALength * ALength then
    begin
      LInvLength := ALength * TIdMath.InvSqrt(LLength2);
      X := X * LInvLength;
      Y := Y * LInvLength;
      Z := Z * LInvLength;
    end;
  end;
end;

procedure TIdVec3.Clamp(const AMin, AMax: TIdVec3);
begin
  if X < AMin.X then
    X := AMin.X
  else if X > AMax.X then
    X := AMax.X;
  if Y < AMin.Y then
    Y := AMin.Y
  else if Y > AMax.Y then
    Y := AMax.Y;
  if Z < AMin.Z then
    Z := AMin.Z
  else if Z > AMax.Z then
    Z := AMax.Z;
end;

procedure TIdVec3.Snap;
begin
  X := FloorDouble(Double(X + 0.5));
  Y := FloorDouble(Double(Y + 0.5));
  Z := FloorDouble(Double(Z + 0.5));
end;

procedure TIdVec3.SnapInt;
begin
  X := TIdMath.Ftoi(X);
  Y := TIdMath.Ftoi(Y);
  Z := TIdMath.Ftoi(Z);
end;

function TIdVec3.GetDimension: Integer;
begin
  Result := 3;
end;

function TIdVec3.ToVec2: TIdVec2;
begin
  Result.X := X;
  Result.Y := Y;
end;

function TIdVec3.ToYaw: Single;
begin
  if (Y = 0.0) and (X = 0.0) then
    Result := 0.0
  else
  begin
    Result := Atan2Degrees(Y, X);
    if Result < 0.0 then
      Result := Result + 360.0;
  end;
end;

function TIdVec3.ToPitch: Single;
var
  LForward: Single;
begin
  if (X = 0.0) and (Y = 0.0) then
  begin
    if Z > 0.0 then
      Result := 90.0
    else
      Result := 270.0;
  end
  else
  begin
    LForward := TIdMath.Sqrt(X * X + Y * Y);
    Result := Atan2Degrees(Z, LForward);
    if Result < 0.0 then
      Result := Result + 360.0;
  end;
end;

procedure TIdVec3.ToAngles(out APitch, AYaw, ARoll: Single);
var
  LForward, LYaw, LPitch: Single;
begin
  if (X = 0.0) and (Y = 0.0) then
  begin
    LYaw := 0.0;
    if Z > 0.0 then
      LPitch := 90.0
    else
      LPitch := 270.0;
  end
  else
  begin
    LYaw := Atan2Degrees(Y, X);
    if LYaw < 0.0 then
      LYaw := LYaw + 360.0;
    LForward := TIdMath.Sqrt(X * X + Y * Y);
    LPitch := Atan2Degrees(Z, LForward);
    if LPitch < 0.0 then
      LPitch := LPitch + 360.0;
  end;
  APitch := -LPitch;
  AYaw := LYaw;
  ARoll := 0.0;
end;

procedure TIdVec3.ToPolar(out ARadius, ATheta, APhi: Single);
var
  LForward, LYaw, LPitch: Single;
begin
  if (X = 0.0) and (Y = 0.0) then
  begin
    LYaw := 0.0;
    if Z > 0.0 then
      LPitch := 90.0
    else
      LPitch := 270.0;
  end
  else
  begin
    LYaw := Atan2Degrees(Y, X);
    if LYaw < 0.0 then
      LYaw := LYaw + 360.0;
    LForward := TIdMath.Sqrt(X * X + Y * Y);
    LPitch := Atan2Degrees(Z, LForward);
    if LPitch < 0.0 then
      LPitch := LPitch + 360.0;
  end;
  ARadius := TIdMath.Sqrt(X * X + Y * Y + Z * Z);
  ATheta := LYaw;
  APhi := -LPitch;
end;

procedure TIdVec3.NormalVectors(out ALeft, ADown: TIdVec3);
var
  LD: Single;
begin
  LD := X * X + Y * Y;
  if LD = 0 then
  begin
    ALeft.X := 1;
    ALeft.Y := 0;
    ALeft.Z := 0;
  end
  else
  begin
    LD := TIdMath.InvSqrt(LD);
    ALeft.X := -Y * LD;
    ALeft.Y := X * LD;
    ALeft.Z := 0;
  end;
  ADown := ALeft.Cross(Self);
end;

procedure TIdVec3.OrthogonalBasis(out ALeft, AUp: TIdVec3);
var
  LL, LS: Single;
begin
  if TIdMath.Fabs(Z) > 0.7 then
  begin
    LL := Y * Y + Z * Z;
    LS := TIdMath.InvSqrt(LL);
    AUp.X := 0;
    AUp.Y := Z * LS;
    AUp.Z := -Y * LS;
    ALeft.X := LL * LS;
    ALeft.Y := -X * AUp.Z;
    ALeft.Z := X * AUp.Y;
  end
  else
  begin
    LL := X * X + Y * Y;
    LS := TIdMath.InvSqrt(LL);
    ALeft.X := -Y * LS;
    ALeft.Y := X * LS;
    ALeft.Z := 0;
    AUp.X := -Z * ALeft.Y;
    AUp.Y := Z * ALeft.X;
    AUp.Z := LL * LS;
  end;
end;

procedure TIdVec3.ProjectOntoPlane(const ANormal: TIdVec3; const AOverBounce: Single);
var
  LBackoff: Single;
begin
  LBackoff := Self * ANormal;
  if AOverBounce <> 1.0 then
  begin
    if LBackoff < 0 then
      LBackoff := LBackoff * AOverBounce
    else
      LBackoff := LBackoff / AOverBounce;
  end;
  Self := Self - LBackoff * ANormal;
end;

function TIdVec3.ProjectAlongPlane(const ANormal: TIdVec3; const AEpsilon, AOverBounce: Single): Boolean;
var
  LCross: TIdVec3;
  LLength: Single;
begin
  LCross := Self.Cross(ANormal).Cross(Self);
  // normalize so a fixed epsilon can be used
  LCross.Normalize;
  LLength := ANormal * LCross;
  if TIdMath.Fabs(LLength) < AEpsilon then
    Exit(False);
  LCross := LCross * (AOverBounce * (ANormal * Self) / LLength);
  Self := Self - LCross;
  Result := True;
end;

procedure TIdVec3.ProjectSelfOntoSphere(const ARadius: Single);
var
  LRadiusSqr, LLength: Single;
begin
  LRadiusSqr := ARadius * ARadius;
  LLength := Length;
  if LLength < LRadiusSqr * 0.5 then
    Z := SqrtF(LRadiusSqr - LLength)
  else
    Z := LRadiusSqr / (2.0 * SqrtF(LLength));
end;

procedure TIdVec3.Lerp(const AV1, AV2: TIdVec3; const AL: Single);
begin
  if AL <= 0.0 then
    Self := AV1
  else if AL >= 1.0 then
    Self := AV2
  else
    Self := AV1 + AL * (AV2 - AV1);
end;

procedure TIdVec3.SLerp(const AV1, AV2: TIdVec3; const AT: Single);
var
  LOmega, LCosOm, LSinOm, LScale0, LScale1: Single;
begin
  if AT <= 0.0 then
  begin
    Self := AV1;
    Exit;
  end
  else if AT >= 1.0 then
  begin
    Self := AV2;
    Exit;
  end;
  LCosOm := AV1 * AV2;
  if (1.0 - LCosOm) > LERP_DELTA then
  begin
    LOmega := ArcCosF(LCosOm);
    LSinOm := SinF(LOmega);
    LScale0 := SinF((1.0 - AT) * LOmega) / LSinOm;
    LScale1 := SinF(AT * LOmega) / LSinOm;
  end
  else
  begin
    LScale0 := 1.0 - AT;
    LScale1 := AT;
  end;
  Self := AV1 * LScale0 + AV2 * LScale1;
end;

function TIdVec3.ToString(const APrecision: Integer): AnsiString;
begin
  Result := TIdStrings.FloatArrayToString([X, Y, Z], APrecision);
end;

end.
