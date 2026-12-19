{******************************************************************************}
{                                                                              }
{  DelphiDoom: idLib math - TIdVec4, the 4D vector of idTech 4                 }
{                                                                              }
{  Port of idLib (id Software, Doom 3, GPL v3): idVec4 of idlib\math\Vector.h  }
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
unit DelphiDoom.IdLib.Math.Vec4;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>A 4D vector of Singles (idVec4), 16 bytes, no padding; operators as in TIdVec2</summary>
  TIdVec4 = record
    X: Single;
    Y: Single;
    Z: Single;
    W: Single;
  private
    function GetItem(const AIndex: Integer): Single;
    procedure SetItem(const AIndex: Integer; const AValue: Single);
  public
    /// <summary>
    /// Creates a vector from its four coordinates (idVec4(x, y, z, w)).
    /// </summary>
    class function Create(const AX, AY, AZ, AW: Single): TIdVec4; static;
    /// <summary>
    /// Sets all four coordinates (Port of idVec4::Set).
    /// </summary>
    procedure SetValues(const AX, AY, AZ, AW: Single);
    /// <summary>
    /// Sets the four coordinates to 0 (Port of idVec4::Zero).
    /// </summary>
    procedure Zero;
    /// <summary>
    /// Reads or writes a coordinate by index 0..3 (X, Y, Z, W), like idVec4::operator[].
    /// The index is not range checked: it addresses memory past the record if out of range.
    /// </summary>
    property Items[const AIndex: Integer]: Single read GetItem write SetItem; default;
    /// <summary>
    /// Returns the vector with all four signs flipped.
    /// </summary>
    class operator Negative(const AValue: TIdVec4): TIdVec4;
    /// <summary>
    /// Returns the component-wise sum.
    /// </summary>
    class operator Add(const ALeft, ARight: TIdVec4): TIdVec4;
    /// <summary>
    /// Returns the component-wise difference ALeft - ARight.
    /// </summary>
    class operator Subtract(const ALeft, ARight: TIdVec4): TIdVec4;
    /// <summary>The dot product</summary>
    class operator Multiply(const ALeft, ARight: TIdVec4): Single;
    /// <summary>
    /// Returns the vector with the four coordinates scaled by a factor.
    /// </summary>
    class operator Multiply(const ALeft: TIdVec4; const ARight: Single): TIdVec4;
    /// <summary>
    /// Returns the vector with the four coordinates scaled by a factor given on the left.
    /// </summary>
    class operator Multiply(const ALeft: Single; const ARight: TIdVec4): TIdVec4;
    /// <summary>
    /// Returns the vector divided by ARight, computed as a multiplication by 1 / ARight like idVec4::operator/.
    /// </summary>
    class operator Divide(const ALeft: TIdVec4; const ARight: Single): TIdVec4;
    /// <summary>
    /// Exact comparison of the four coordinates (idVec4::Compare).
    /// </summary>
    class operator Equal(const ALeft, ARight: TIdVec4): Boolean;
    /// <summary>
    /// Negation of the exact comparison.
    /// </summary>
    class operator NotEqual(const ALeft, ARight: TIdVec4): Boolean;
    /// <summary>
    /// Tells whether every coordinate differs from the other vector by at most AEpsilon
    /// (Port of idVec4::Compare with epsilon).
    /// </summary>
    function Compare(const AValue: TIdVec4; const AEpsilon: Single): Boolean;
    /// <summary>
    /// Divides each coordinate of this vector by the matching coordinate of AValue, in place
    /// (no zero check).
    /// </summary>
    procedure DivideComponents(const AValue: TIdVec4);
    /// <summary>
    /// Euclidean length over all four coordinates, computed with TIdMath.Sqrt (Port of idVec4::Length).
    /// </summary>
    function Length: Single;
    /// <summary>
    /// Squared length over the four coordinates, with no square root (Port of idVec4::LengthSqr).
    /// </summary>
    function LengthSqr: Single;
    /// <summary>
    /// Scales the vector to length 1 using the 32-bit InvSqrt (Port of idVec4::Normalize).
    /// </summary>
    /// <returns>The length before normalizing; a zero vector is not guarded.</returns>
    function Normalize: Single;
    /// <summary>
    /// Scales the vector to length 1 using the cheap RSqrt estimate (Port of idVec4::NormalizeFast).
    /// </summary>
    /// <returns>The approximate length before normalizing.</returns>
    function NormalizeFast: Single;
    /// <summary>
    /// Always 4, the number of coordinates (Port of idVec4::GetDimension).
    /// </summary>
    function GetDimension: Integer;
    /// <summary>The first two components</summary>
    function ToVec2: TIdVec2;
    /// <summary>The first three components</summary>
    function ToVec3: TIdVec3;
    /// <summary>
    /// Sets this vector to the linear interpolation from AV1 to AV2 (Port of idVec4::Lerp).
    /// </summary>
    /// <param name="AL">Blend factor; values at or below 0 give AV1 and at or above 1 give AV2.</param>
    procedure Lerp(const AV1, AV2: TIdVec4; const AL: Single);
    /// <summary>
    /// Formats the four coordinates separated by spaces, with trailing zeros removed (Port of idVec4::ToString).
    /// </summary>
    /// <param name="APrecision">Decimals kept before the trailing zeros are trimmed.</param>
    function ToString(const APrecision: Integer = 2): AnsiString;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.IdLib.Text.Strings;

{ TIdVec4 }

class function TIdVec4.Create(const AX, AY, AZ, AW: Single): TIdVec4;
begin
  Result.X := AX;
  Result.Y := AY;
  Result.Z := AZ;
  Result.W := AW;
end;

procedure TIdVec4.SetValues(const AX, AY, AZ, AW: Single);
begin
  X := AX;
  Y := AY;
  Z := AZ;
  W := AW;
end;

procedure TIdVec4.Zero;
begin
  X := 0.0;
  Y := 0.0;
  Z := 0.0;
  W := 0.0;
end;

function TIdVec4.GetItem(const AIndex: Integer): Single;
begin
  Result := PSingle(PByte(@X) + AIndex * SizeOf(Single))^;
end;

procedure TIdVec4.SetItem(const AIndex: Integer; const AValue: Single);
begin
  PSingle(PByte(@X) + AIndex * SizeOf(Single))^ := AValue;
end;

class operator TIdVec4.Negative(const AValue: TIdVec4): TIdVec4;
begin
  Result.X := -AValue.X;
  Result.Y := -AValue.Y;
  Result.Z := -AValue.Z;
  Result.W := -AValue.W;
end;

class operator TIdVec4.Add(const ALeft, ARight: TIdVec4): TIdVec4;
begin
  Result.X := ALeft.X + ARight.X;
  Result.Y := ALeft.Y + ARight.Y;
  Result.Z := ALeft.Z + ARight.Z;
  Result.W := ALeft.W + ARight.W;
end;

class operator TIdVec4.Subtract(const ALeft, ARight: TIdVec4): TIdVec4;
begin
  Result.X := ALeft.X - ARight.X;
  Result.Y := ALeft.Y - ARight.Y;
  Result.Z := ALeft.Z - ARight.Z;
  Result.W := ALeft.W - ARight.W;
end;

class operator TIdVec4.Multiply(const ALeft, ARight: TIdVec4): Single;
begin
  Result := ALeft.X * ARight.X + ALeft.Y * ARight.Y + ALeft.Z * ARight.Z + ALeft.W * ARight.W;
end;

class operator TIdVec4.Multiply(const ALeft: TIdVec4; const ARight: Single): TIdVec4;
begin
  Result.X := ALeft.X * ARight;
  Result.Y := ALeft.Y * ARight;
  Result.Z := ALeft.Z * ARight;
  Result.W := ALeft.W * ARight;
end;

class operator TIdVec4.Multiply(const ALeft: Single; const ARight: TIdVec4): TIdVec4;
begin
  Result.X := ARight.X * ALeft;
  Result.Y := ARight.Y * ALeft;
  Result.Z := ARight.Z * ALeft;
  Result.W := ARight.W * ALeft;
end;

class operator TIdVec4.Divide(const ALeft: TIdVec4; const ARight: Single): TIdVec4;
var
  LInverse: Single;
begin
  LInverse := 1.0 / ARight;
  Result.X := ALeft.X * LInverse;
  Result.Y := ALeft.Y * LInverse;
  Result.Z := ALeft.Z * LInverse;
  Result.W := ALeft.W * LInverse;
end;

class operator TIdVec4.Equal(const ALeft, ARight: TIdVec4): Boolean;
begin
  Result := (ALeft.X = ARight.X) and (ALeft.Y = ARight.Y) and (ALeft.Z = ARight.Z) and (ALeft.W = ARight.W);
end;

class operator TIdVec4.NotEqual(const ALeft, ARight: TIdVec4): Boolean;
begin
  Result := not ((ALeft.X = ARight.X) and (ALeft.Y = ARight.Y) and (ALeft.Z = ARight.Z) and (ALeft.W = ARight.W));
end;

function TIdVec4.Compare(const AValue: TIdVec4; const AEpsilon: Single): Boolean;
begin
  if TIdMath.Fabs(X - AValue.X) > AEpsilon then
    Exit(False);
  if TIdMath.Fabs(Y - AValue.Y) > AEpsilon then
    Exit(False);
  if TIdMath.Fabs(Z - AValue.Z) > AEpsilon then
    Exit(False);
  if TIdMath.Fabs(W - AValue.W) > AEpsilon then
    Exit(False);
  Result := True;
end;

procedure TIdVec4.DivideComponents(const AValue: TIdVec4);
begin
  X := X / AValue.X;
  Y := Y / AValue.Y;
  Z := Z / AValue.Z;
  W := W / AValue.W;
end;

function TIdVec4.Length: Single;
begin
  Result := TIdMath.Sqrt(X * X + Y * Y + Z * Z + W * W);
end;

function TIdVec4.LengthSqr: Single;
begin
  Result := X * X + Y * Y + Z * Z + W * W;
end;

function TIdVec4.Normalize: Single;
var
  LSqrLength, LInvLength: Single;
begin
  LSqrLength := X * X + Y * Y + Z * Z + W * W;
  LInvLength := TIdMath.InvSqrt(LSqrLength);
  X := X * LInvLength;
  Y := Y * LInvLength;
  Z := Z * LInvLength;
  W := W * LInvLength;
  Result := LInvLength * LSqrLength;
end;

function TIdVec4.NormalizeFast: Single;
var
  LSqrLength, LInvLength: Single;
begin
  LSqrLength := X * X + Y * Y + Z * Z + W * W;
  LInvLength := TIdMath.RSqrt(LSqrLength);
  X := X * LInvLength;
  Y := Y * LInvLength;
  Z := Z * LInvLength;
  W := W * LInvLength;
  Result := LInvLength * LSqrLength;
end;

function TIdVec4.GetDimension: Integer;
begin
  Result := 4;
end;

function TIdVec4.ToVec2: TIdVec2;
begin
  Result.X := X;
  Result.Y := Y;
end;

function TIdVec4.ToVec3: TIdVec3;
begin
  Result.X := X;
  Result.Y := Y;
  Result.Z := Z;
end;

procedure TIdVec4.Lerp(const AV1, AV2: TIdVec4; const AL: Single);
begin
  if AL <= 0.0 then
    Self := AV1
  else if AL >= 1.0 then
    Self := AV2
  else
    Self := AV1 + AL * (AV2 - AV1);
end;

function TIdVec4.ToString(const APrecision: Integer): AnsiString;
begin
  Result := TIdStrings.FloatArrayToString([X, Y, Z, W], APrecision);
end;

end.
