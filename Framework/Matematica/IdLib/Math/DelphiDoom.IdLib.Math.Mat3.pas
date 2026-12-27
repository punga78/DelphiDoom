{******************************************************************************}
{                                                                              }
{  DelphiDoom: idLib math - TIdMat3, the 3x3 matrix of idTech 4               }
{                                                                              }
{  Port of idMat3 (idlib\math\Matrix.h and Matrix.cpp) of the Doom 3 GPL       }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. Based on the Doom 3 GPL Source Code (id Software).                 }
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
unit DelphiDoom.IdLib.Math.Mat3;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

const
  /// <summary>MATRIX_INVERSE_EPSILON: a determinant smaller than this is taken as zero</summary>
  MAT_INVERSE_EPSILON = 1E-14;
  /// <summary>MATRIX_EPSILON, the default tolerance of the Is... tests</summary>
  MAT_EPSILON = 1E-6;

type
  /// <summary>
  ///   A 3x3 matrix of Single stored by rows (idMat3), 36 bytes. As in idTech 4 the matrix times
  ///   a vector uses the columns of the rows (M*v = row0*x + row1*y + row2*z) and
  ///   <c>vector * matrix</c> is the same product, not the row vector product. The conversions to
  ///   angles, quaternion and rotation are in <c>TIdRotationConversions</c>.
  /// </summary>
  TIdMat3 = record
    Rows: array[0..2] of TIdVec3;
  public
    /// <summary>A matrix from its rows</summary>
    class function Create(const AX, AY, AZ: TIdVec3): TIdMat3; overload; static;
    /// <summary>A matrix from its elements, row by row</summary>
    class function Create(const AXX, AXY, AXZ, AYX, AYY, AYZ, AZX, AZY, AZZ: Single): TIdMat3;
      overload; static;
    /// <summary>The identity matrix</summary>
    class function Identity: TIdMat3; static;
    /// <summary>The matrix of the cross product with the vector (SkewSymmetric)</summary>
    class function SkewSymmetric(const ASource: TIdVec3): TIdMat3; static;
    /// <summary>The value with every component negated</summary>
    class operator Negative(const AValue: TIdMat3): TIdMat3;
    /// <summary>The sum ALeft + ARight, component by component</summary>
    class operator Add(const ALeft, ARight: TIdMat3): TIdMat3;
    /// <summary>The difference ALeft - ARight, component by component</summary>
    class operator Subtract(const ALeft, ARight: TIdMat3): TIdMat3;
    /// <summary>The matrix product ALeft * ARight</summary>
    class operator Multiply(const ALeft, ARight: TIdMat3): TIdMat3;
    /// <summary>The transposed ALeft (idMat3 is column-major) applied to the vector ARight</summary>
    class operator Multiply(const ALeft: TIdMat3; const ARight: TIdVec3): TIdVec3;
    /// <summary>Same as ARight * ALeft</summary>
    class operator Multiply(const ALeft: TIdVec3; const ARight: TIdMat3): TIdVec3;
    /// <summary>ALeft scaled by ARight</summary>
    class operator Multiply(const ALeft: TIdMat3; const ARight: Single): TIdMat3;
    /// <summary>ARight scaled by ALeft</summary>
    class operator Multiply(const ALeft: Single; const ARight: TIdMat3): TIdMat3;
    /// <summary>True if the two values are exactly equal</summary>
    class operator Equal(const ALeft, ARight: TIdMat3): Boolean;
    /// <summary>True if the two values differ</summary>
    class operator NotEqual(const ALeft, ARight: TIdMat3): Boolean;
    /// <summary>True if no component differs from the one of AOther by more than AEpsilon</summary>
    function Compare(const AOther: TIdMat3; const AEpsilon: Single): Boolean; overload;
    /// <summary>True if the two matrices are exactly equal, the same test as the = operator (idMat3::Compare)</summary>
    function Compare(const AOther: TIdMat3): Boolean; overload;
    /// <summary>Sets every component to zero</summary>
    procedure Zero;
    /// <summary>Makes this the identity matrix</summary>
    procedure SetIdentity;
    /// <summary>True if the matrix is the identity within AEpsilon</summary>
    function IsIdentity(const AEpsilon: Single = MAT_EPSILON): Boolean;
    /// <summary>True if the matrix is symmetric within AEpsilon</summary>
    function IsSymmetric(const AEpsilon: Single = MAT_EPSILON): Boolean;
    /// <summary>True if the matrix is diagonal within AEpsilon</summary>
    function IsDiagonal(const AEpsilon: Single = MAT_EPSILON): Boolean;
    /// <summary>True when the matrix is not exactly the identity</summary>
    function IsRotated: Boolean;
    /// <summary>ADestination holds the dot products of ASource with the rows</summary>
    procedure ProjectVector(const ASource: TIdVec3; out ADestination: TIdVec3);
    /// <summary>ADestination is the linear combination of the rows weighted by ASource</summary>
    procedure UnprojectVector(const ASource: TIdVec3; out ADestination: TIdVec3);
    /// <summary>Snaps degenerate rows to the axes; true if a row was changed</summary>
    function FixDegeneracies: Boolean;
    /// <summary>Sets denormal elements to zero; true if something changed</summary>
    function FixDenormals: Boolean;
    /// <summary>The sum of the elements of the main diagonal</summary>
    function Trace: Single;
    /// <summary>The determinant of the matrix</summary>
    function Determinant: Single;
    /// <summary>A copy of the matrix with orthonormal rows</summary>
    function OrthoNormalize: TIdMat3;
    /// <summary>Makes the rows orthonormal in place</summary>
    procedure OrthoNormalizeSelf;
    /// <summary>The transposed matrix</summary>
    function Transpose: TIdMat3;
    /// <summary>Transposes the matrix in place</summary>
    procedure TransposeSelf;
    /// <summary>The inverse matrix</summary>
    function Inverse: TIdMat3;
    /// <summary>Inverts in place; false (and no change) if the determinant is almost zero</summary>
    function InverseSelf: Boolean;
    /// <summary>The inverse computed with the faster algorithm</summary>
    function InverseFast: TIdMat3;
    /// <summary>Inverts in place with the faster algorithm; false if the matrix cannot be inverted</summary>
    function InverseFastSelf: Boolean;
    /// <summary>this transposed times AOther</summary>
    function TransposeMultiply(const AOther: TIdMat3): TIdMat3;
    /// <summary>The inertia tensor of a body of mass AMass after its center of mass is moved by ATranslation</summary>
    function InertiaTranslate(const AMass: Single; const ACenterOfMass, ATranslation: TIdVec3): TIdMat3;
    /// <summary>InertiaTranslate applied to this tensor</summary>
    procedure InertiaTranslateSelf(const AMass: Single; const ACenterOfMass, ATranslation: TIdVec3);
    /// <summary>The inertia tensor after the rotation ARotation</summary>
    function InertiaRotate(const ARotation: TIdMat3): TIdMat3;
    /// <summary>InertiaRotate applied to this tensor</summary>
    procedure InertiaRotateSelf(const ARotation: TIdMat3);
    /// <summary>The number of Single components of the value</summary>
    function GetDimension: Integer;
    /// <summary>The components as text, with APrecision decimals</summary>
    function ToString(const APrecision: Integer = 2): AnsiString;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.IdLib.Text.Strings;

{ TIdMat3 }

class function TIdMat3.Create(const AX, AY, AZ: TIdVec3): TIdMat3;
begin
  Result.Rows[0] := AX;
  Result.Rows[1] := AY;
  Result.Rows[2] := AZ;
end;

class function TIdMat3.Create(const AXX, AXY, AXZ, AYX, AYY, AYZ, AZX, AZY, AZZ: Single): TIdMat3;
begin
  Result.Rows[0].SetValues(AXX, AXY, AXZ);
  Result.Rows[1].SetValues(AYX, AYY, AYZ);
  Result.Rows[2].SetValues(AZX, AZY, AZZ);
end;

class function TIdMat3.Identity: TIdMat3;
begin
  Result := Create(1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0);
end;

class function TIdMat3.SkewSymmetric(const ASource: TIdVec3): TIdMat3;
begin
  Result := Create(0.0, -ASource.Z, ASource.Y, ASource.Z, 0.0, -ASource.X, -ASource.Y, ASource.X, 0.0);
end;

class operator TIdMat3.Negative(const AValue: TIdMat3): TIdMat3;
begin
  Result := Create(
    -AValue.Rows[0].X, -AValue.Rows[0].Y, -AValue.Rows[0].Z,
    -AValue.Rows[1].X, -AValue.Rows[1].Y, -AValue.Rows[1].Z,
    -AValue.Rows[2].X, -AValue.Rows[2].Y, -AValue.Rows[2].Z);
end;

class operator TIdMat3.Add(const ALeft, ARight: TIdMat3): TIdMat3;
begin
  Result := Create(
    ALeft.Rows[0].X + ARight.Rows[0].X, ALeft.Rows[0].Y + ARight.Rows[0].Y, ALeft.Rows[0].Z + ARight.Rows[0].Z,
    ALeft.Rows[1].X + ARight.Rows[1].X, ALeft.Rows[1].Y + ARight.Rows[1].Y, ALeft.Rows[1].Z + ARight.Rows[1].Z,
    ALeft.Rows[2].X + ARight.Rows[2].X, ALeft.Rows[2].Y + ARight.Rows[2].Y, ALeft.Rows[2].Z + ARight.Rows[2].Z);
end;

class operator TIdMat3.Subtract(const ALeft, ARight: TIdMat3): TIdMat3;
begin
  Result := Create(
    ALeft.Rows[0].X - ARight.Rows[0].X, ALeft.Rows[0].Y - ARight.Rows[0].Y, ALeft.Rows[0].Z - ARight.Rows[0].Z,
    ALeft.Rows[1].X - ARight.Rows[1].X, ALeft.Rows[1].Y - ARight.Rows[1].Y, ALeft.Rows[1].Z - ARight.Rows[1].Z,
    ALeft.Rows[2].X - ARight.Rows[2].X, ALeft.Rows[2].Y - ARight.Rows[2].Y, ALeft.Rows[2].Z - ARight.Rows[2].Z);
end;

class operator TIdMat3.Multiply(const ALeft, ARight: TIdMat3): TIdMat3;
var
  LRow, LColumn: Integer;
  LDestination: TIdMat3;
begin
  for LRow := 0 to 2 do
    for LColumn := 0 to 2 do
      LDestination.Rows[LRow][LColumn] :=
        ALeft.Rows[LRow].X * ARight.Rows[0][LColumn] +
        ALeft.Rows[LRow].Y * ARight.Rows[1][LColumn] +
        ALeft.Rows[LRow].Z * ARight.Rows[2][LColumn];
  Result := LDestination;
end;

class operator TIdMat3.Multiply(const ALeft: TIdMat3; const ARight: TIdVec3): TIdVec3;
begin
  Result.X := ALeft.Rows[0].X * ARight.X + ALeft.Rows[1].X * ARight.Y + ALeft.Rows[2].X * ARight.Z;
  Result.Y := ALeft.Rows[0].Y * ARight.X + ALeft.Rows[1].Y * ARight.Y + ALeft.Rows[2].Y * ARight.Z;
  Result.Z := ALeft.Rows[0].Z * ARight.X + ALeft.Rows[1].Z * ARight.Y + ALeft.Rows[2].Z * ARight.Z;
end;

class operator TIdMat3.Multiply(const ALeft: TIdVec3; const ARight: TIdMat3): TIdVec3;
begin
  Result := ARight * ALeft;
end;

class operator TIdMat3.Multiply(const ALeft: TIdMat3; const ARight: Single): TIdMat3;
begin
  Result := Create(
    ALeft.Rows[0].X * ARight, ALeft.Rows[0].Y * ARight, ALeft.Rows[0].Z * ARight,
    ALeft.Rows[1].X * ARight, ALeft.Rows[1].Y * ARight, ALeft.Rows[1].Z * ARight,
    ALeft.Rows[2].X * ARight, ALeft.Rows[2].Y * ARight, ALeft.Rows[2].Z * ARight);
end;

class operator TIdMat3.Multiply(const ALeft: Single; const ARight: TIdMat3): TIdMat3;
begin
  Result := ARight * ALeft;
end;

class operator TIdMat3.Equal(const ALeft, ARight: TIdMat3): Boolean;
begin
  Result := (ALeft.Rows[0] = ARight.Rows[0]) and (ALeft.Rows[1] = ARight.Rows[1]) and (ALeft.Rows[2] = ARight.Rows[2]);
end;

class operator TIdMat3.NotEqual(const ALeft, ARight: TIdMat3): Boolean;
begin
  Result := not (ALeft = ARight);
end;

function TIdMat3.Compare(const AOther: TIdMat3; const AEpsilon: Single): Boolean;
begin
  Result := Rows[0].Compare(AOther.Rows[0], AEpsilon) and Rows[1].Compare(AOther.Rows[1], AEpsilon) and
    Rows[2].Compare(AOther.Rows[2], AEpsilon);
end;

function TIdMat3.Compare(const AOther: TIdMat3): Boolean;
begin
  Result := Self = AOther;
end;

procedure TIdMat3.Zero;
begin
  Rows[0].Zero;
  Rows[1].Zero;
  Rows[2].Zero;
end;

procedure TIdMat3.SetIdentity;
begin
  Self := Identity;
end;

function TIdMat3.IsIdentity(const AEpsilon: Single): Boolean;
begin
  Result := Compare(Identity, AEpsilon);
end;

function TIdMat3.IsSymmetric(const AEpsilon: Single): Boolean;
begin
  Result := False;
  if TIdMath.Fabs(Rows[0].Y - Rows[1].X) > AEpsilon then
    Exit;
  if TIdMath.Fabs(Rows[0].Z - Rows[2].X) > AEpsilon then
    Exit;
  if TIdMath.Fabs(Rows[1].Z - Rows[2].Y) > AEpsilon then
    Exit;
  Result := True;
end;

function TIdMat3.IsDiagonal(const AEpsilon: Single): Boolean;
begin
  Result := not ((TIdMath.Fabs(Rows[0].Y) > AEpsilon) or (TIdMath.Fabs(Rows[0].Z) > AEpsilon) or
    (TIdMath.Fabs(Rows[1].X) > AEpsilon) or (TIdMath.Fabs(Rows[1].Z) > AEpsilon) or
    (TIdMath.Fabs(Rows[2].X) > AEpsilon) or (TIdMath.Fabs(Rows[2].Y) > AEpsilon));
end;

function TIdMat3.IsRotated: Boolean;
begin
  Result := not (Self = Identity);
end;

procedure TIdMat3.ProjectVector(const ASource: TIdVec3; out ADestination: TIdVec3);
begin
  ADestination.X := ASource * Rows[0];
  ADestination.Y := ASource * Rows[1];
  ADestination.Z := ASource * Rows[2];
end;

procedure TIdMat3.UnprojectVector(const ASource: TIdVec3; out ADestination: TIdVec3);
begin
  ADestination := Rows[0] * ASource.X + Rows[1] * ASource.Y + Rows[2] * ASource.Z;
end;

function TIdMat3.FixDegeneracies: Boolean;
begin
  Result := Rows[0].FixDegenerateNormal;
  if Rows[1].FixDegenerateNormal then
    Result := True;
  if Rows[2].FixDegenerateNormal then
    Result := True;
end;

function TIdMat3.FixDenormals: Boolean;
begin
  Result := Rows[0].FixDenormals;
  if Rows[1].FixDenormals then
    Result := True;
  if Rows[2].FixDenormals then
    Result := True;
end;

function TIdMat3.Trace: Single;
begin
  Result := Rows[0].X + Rows[1].Y + Rows[2].Z;
end;

function TIdMat3.Determinant: Single;
var
  LDet2_12_01, LDet2_12_02, LDet2_12_12: Single;
begin
  LDet2_12_01 := Rows[1].X * Rows[2].Y - Rows[1].Y * Rows[2].X;
  LDet2_12_02 := Rows[1].X * Rows[2].Z - Rows[1].Z * Rows[2].X;
  LDet2_12_12 := Rows[1].Y * Rows[2].Z - Rows[1].Z * Rows[2].Y;
  Result := Rows[0].X * LDet2_12_12 - Rows[0].Y * LDet2_12_02 + Rows[0].Z * LDet2_12_01;
end;

function TIdMat3.OrthoNormalize: TIdMat3;
begin
  Result := Self;
  Result.Rows[0].Normalize;
  Result.Rows[2].Cross(Rows[0], Rows[1]);
  Result.Rows[2].Normalize;
  Result.Rows[1].Cross(Rows[2], Rows[0]);
  Result.Rows[1].Normalize;
end;

procedure TIdMat3.OrthoNormalizeSelf;
begin
  Rows[0].Normalize;
  Rows[2].Cross(Rows[0], Rows[1]);
  Rows[2].Normalize;
  Rows[1].Cross(Rows[2], Rows[0]);
  Rows[1].Normalize;
end;

function TIdMat3.Transpose: TIdMat3;
begin
  Result := Create(
    Rows[0].X, Rows[1].X, Rows[2].X,
    Rows[0].Y, Rows[1].Y, Rows[2].Y,
    Rows[0].Z, Rows[1].Z, Rows[2].Z);
end;

procedure TIdMat3.TransposeSelf;
var
  LTemp: Single;
begin
  LTemp := Rows[0].Y;
  Rows[0].Y := Rows[1].X;
  Rows[1].X := LTemp;
  LTemp := Rows[0].Z;
  Rows[0].Z := Rows[2].X;
  Rows[2].X := LTemp;
  LTemp := Rows[1].Z;
  Rows[1].Z := Rows[2].Y;
  Rows[2].Y := LTemp;
end;

function TIdMat3.Inverse: TIdMat3;
begin
  Result := Self;
  Result.InverseSelf;
end;

function TIdMat3.InverseSelf: Boolean;
var
  LInverse: TIdMat3;
  LDet, LInvDet: Double;
begin
  LInverse.Rows[0].X := Rows[1].Y * Rows[2].Z - Rows[1].Z * Rows[2].Y;
  LInverse.Rows[1].X := Rows[1].Z * Rows[2].X - Rows[1].X * Rows[2].Z;
  LInverse.Rows[2].X := Rows[1].X * Rows[2].Y - Rows[1].Y * Rows[2].X;
  LDet := Rows[0].X * LInverse.Rows[0].X + Rows[0].Y * LInverse.Rows[1].X +
    Rows[0].Z * LInverse.Rows[2].X;
  // idMath::Fabs takes a float: the double determinant is narrowed first
  if TIdMath.Fabs(Single(LDet)) < MAT_INVERSE_EPSILON then
    Exit(False);
  LInvDet := 1.0 / LDet;
  LInverse.Rows[0].Y := Rows[0].Z * Rows[2].Y - Rows[0].Y * Rows[2].Z;
  LInverse.Rows[0].Z := Rows[0].Y * Rows[1].Z - Rows[0].Z * Rows[1].Y;
  LInverse.Rows[1].Y := Rows[0].X * Rows[2].Z - Rows[0].Z * Rows[2].X;
  LInverse.Rows[1].Z := Rows[0].Z * Rows[1].X - Rows[0].X * Rows[1].Z;
  LInverse.Rows[2].Y := Rows[0].Y * Rows[2].X - Rows[0].X * Rows[2].Y;
  LInverse.Rows[2].Z := Rows[0].X * Rows[1].Y - Rows[0].Y * Rows[1].X;
  Rows[0].X := LInverse.Rows[0].X * LInvDet;
  Rows[0].Y := LInverse.Rows[0].Y * LInvDet;
  Rows[0].Z := LInverse.Rows[0].Z * LInvDet;
  Rows[1].X := LInverse.Rows[1].X * LInvDet;
  Rows[1].Y := LInverse.Rows[1].Y * LInvDet;
  Rows[1].Z := LInverse.Rows[1].Z * LInvDet;
  Rows[2].X := LInverse.Rows[2].X * LInvDet;
  Rows[2].Y := LInverse.Rows[2].Y * LInvDet;
  Rows[2].Z := LInverse.Rows[2].Z * LInvDet;
  Result := True;
end;

function TIdMat3.InverseFast: TIdMat3;
begin
  Result := Self;
  Result.InverseFastSelf;
end;

function TIdMat3.InverseFastSelf: Boolean;
begin
  // the active branch of the original (#if 1) is the same code as InverseSelf
  Result := InverseSelf;
end;

function TIdMat3.TransposeMultiply(const AOther: TIdMat3): TIdMat3;
begin
  Result := Create(
    Rows[0].X * AOther.Rows[0].X + Rows[1].X * AOther.Rows[1].X + Rows[2].X * AOther.Rows[2].X,
    Rows[0].X * AOther.Rows[0].Y + Rows[1].X * AOther.Rows[1].Y + Rows[2].X * AOther.Rows[2].Y,
    Rows[0].X * AOther.Rows[0].Z + Rows[1].X * AOther.Rows[1].Z + Rows[2].X * AOther.Rows[2].Z,
    Rows[0].Y * AOther.Rows[0].X + Rows[1].Y * AOther.Rows[1].X + Rows[2].Y * AOther.Rows[2].X,
    Rows[0].Y * AOther.Rows[0].Y + Rows[1].Y * AOther.Rows[1].Y + Rows[2].Y * AOther.Rows[2].Y,
    Rows[0].Y * AOther.Rows[0].Z + Rows[1].Y * AOther.Rows[1].Z + Rows[2].Y * AOther.Rows[2].Z,
    Rows[0].Z * AOther.Rows[0].X + Rows[1].Z * AOther.Rows[1].X + Rows[2].Z * AOther.Rows[2].X,
    Rows[0].Z * AOther.Rows[0].Y + Rows[1].Z * AOther.Rows[1].Y + Rows[2].Z * AOther.Rows[2].Y,
    Rows[0].Z * AOther.Rows[0].Z + Rows[1].Z * AOther.Rows[1].Z + Rows[2].Z * AOther.Rows[2].Z);
end;

function TIdMat3.InertiaTranslate(const AMass: Single; const ACenterOfMass, ATranslation: TIdVec3): TIdMat3;
var
  LMatrix: TIdMat3;
  LNewCenter: TIdVec3;
begin
  LNewCenter := ACenterOfMass + ATranslation;
  LMatrix.Rows[0].X := AMass * ((ACenterOfMass.Y * ACenterOfMass.Y + ACenterOfMass.Z * ACenterOfMass.Z) -
    (LNewCenter.Y * LNewCenter.Y + LNewCenter.Z * LNewCenter.Z));
  LMatrix.Rows[1].Y := AMass * ((ACenterOfMass.X * ACenterOfMass.X + ACenterOfMass.Z * ACenterOfMass.Z) -
    (LNewCenter.X * LNewCenter.X + LNewCenter.Z * LNewCenter.Z));
  LMatrix.Rows[2].Z := AMass * ((ACenterOfMass.X * ACenterOfMass.X + ACenterOfMass.Y * ACenterOfMass.Y) -
    (LNewCenter.X * LNewCenter.X + LNewCenter.Y * LNewCenter.Y));
  LMatrix.Rows[1].X := AMass * (LNewCenter.X * LNewCenter.Y - ACenterOfMass.X * ACenterOfMass.Y);
  LMatrix.Rows[0].Y := LMatrix.Rows[1].X;
  LMatrix.Rows[2].Y := AMass * (LNewCenter.Y * LNewCenter.Z - ACenterOfMass.Y * ACenterOfMass.Z);
  LMatrix.Rows[1].Z := LMatrix.Rows[2].Y;
  LMatrix.Rows[2].X := AMass * (LNewCenter.X * LNewCenter.Z - ACenterOfMass.X * ACenterOfMass.Z);
  LMatrix.Rows[0].Z := LMatrix.Rows[2].X;
  Result := Self + LMatrix;
end;

procedure TIdMat3.InertiaTranslateSelf(const AMass: Single; const ACenterOfMass, ATranslation: TIdVec3);
begin
  Self := InertiaTranslate(AMass, ACenterOfMass, ATranslation);
end;

function TIdMat3.InertiaRotate(const ARotation: TIdMat3): TIdMat3;
begin
  // the rotation matrix is stored column-major
  Result := ARotation.Transpose * Self * ARotation;
end;

procedure TIdMat3.InertiaRotateSelf(const ARotation: TIdMat3);
begin
  Self := ARotation.Transpose * Self * ARotation;
end;

function TIdMat3.GetDimension: Integer;
begin
  Result := 9;
end;

function TIdMat3.ToString(const APrecision: Integer): AnsiString;
begin
  Result := TIdStrings.FloatArrayToString([Rows[0].X, Rows[0].Y, Rows[0].Z, Rows[1].X, Rows[1].Y,
    Rows[1].Z, Rows[2].X, Rows[2].Y, Rows[2].Z], APrecision);
end;

end.
