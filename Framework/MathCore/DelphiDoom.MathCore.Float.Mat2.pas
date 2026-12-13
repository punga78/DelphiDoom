{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - TIdMat2, the 2x2 matrix             }
{                                                                              }
{  Port of idMat2 (idlib\math\Matrix.h and Matrix.cpp) of the Doom 3 GPL       }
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
unit DelphiDoom.MathCore.Float.Mat2;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.IdLib.Math.Vec2, DelphiDoom.MathCore.Float.Mat3;

type
  /// <summary>A 2x2 matrix of Single stored by rows (idMat2), 16 bytes</summary>
  TIdMat2 = record
    Rows: array[0..1] of TIdVec2;
  public
    /// <summary>A matrix from its rows</summary>
    class function Create(const AX, AY: TIdVec2): TIdMat2; overload; static;
    /// <summary>A matrix from its elements, row by row</summary>
    class function Create(const AXX, AXY, AYX, AYY: Single): TIdMat2; overload; static;
    /// <summary>The identity matrix</summary>
    class function Identity: TIdMat2; static;
    /// <summary>The value with every component negated</summary>
    class operator Negative(const AValue: TIdMat2): TIdMat2;
    /// <summary>The sum ALeft + ARight, component by component</summary>
    class operator Add(const ALeft, ARight: TIdMat2): TIdMat2;
    /// <summary>The difference ALeft - ARight, component by component</summary>
    class operator Subtract(const ALeft, ARight: TIdMat2): TIdMat2;
    /// <summary>The matrix product ALeft * ARight</summary>
    class operator Multiply(const ALeft, ARight: TIdMat2): TIdMat2;
    /// <summary>ALeft scaled by ARight</summary>
    class operator Multiply(const ALeft: TIdMat2; const ARight: Single): TIdMat2;
    /// <summary>ARight scaled by ALeft</summary>
    class operator Multiply(const ALeft: Single; const ARight: TIdMat2): TIdMat2;
    /// <summary>The matrix ALeft applied to the vector ARight</summary>
    class operator Multiply(const ALeft: TIdMat2; const ARight: TIdVec2): TIdVec2;
    /// <summary>Same as ARight * ALeft</summary>
    class operator Multiply(const ALeft: TIdVec2; const ARight: TIdMat2): TIdVec2;
    /// <summary>True if the two values are exactly equal</summary>
    class operator Equal(const ALeft, ARight: TIdMat2): Boolean;
    /// <summary>True if the two values differ</summary>
    class operator NotEqual(const ALeft, ARight: TIdMat2): Boolean;
    /// <summary>True if no component differs from the one of AOther by more than AEpsilon</summary>
    function Compare(const AOther: TIdMat2; const AEpsilon: Single): Boolean;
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
    /// <summary>The sum of the elements of the main diagonal</summary>
    function Trace: Single;
    /// <summary>The determinant of the matrix</summary>
    function Determinant: Single;
    /// <summary>The transposed matrix</summary>
    function Transpose: TIdMat2;
    /// <summary>Transposes the matrix in place</summary>
    procedure TransposeSelf;
    /// <summary>The inverse matrix</summary>
    function Inverse: TIdMat2;
    /// <summary>Inverts in place; false (and no change) if the determinant is almost zero</summary>
    function InverseSelf: Boolean;
    /// <summary>The inverse computed with the faster algorithm</summary>
    function InverseFast: TIdMat2;
    /// <summary>Inverts in place with the faster algorithm; false if the matrix cannot be inverted</summary>
    function InverseFastSelf: Boolean;
    /// <summary>The number of Single components of the value</summary>
    function GetDimension: Integer;
    /// <summary>The components as text, with APrecision decimals</summary>
    function ToString(const APrecision: Integer = 2): AnsiString;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.IdLib.Text.Strings;

{ TIdMat2 }

class function TIdMat2.Create(const AX, AY: TIdVec2): TIdMat2;
begin
  Result.Rows[0] := AX;
  Result.Rows[1] := AY;
end;

class function TIdMat2.Create(const AXX, AXY, AYX, AYY: Single): TIdMat2;
begin
  Result.Rows[0].SetValues(AXX, AXY);
  Result.Rows[1].SetValues(AYX, AYY);
end;

class function TIdMat2.Identity: TIdMat2;
begin
  Result := Create(1.0, 0.0, 0.0, 1.0);
end;

class operator TIdMat2.Negative(const AValue: TIdMat2): TIdMat2;
begin
  Result := Create(-AValue.Rows[0].X, -AValue.Rows[0].Y, -AValue.Rows[1].X, -AValue.Rows[1].Y);
end;

class operator TIdMat2.Add(const ALeft, ARight: TIdMat2): TIdMat2;
begin
  Result := Create(ALeft.Rows[0].X + ARight.Rows[0].X, ALeft.Rows[0].Y + ARight.Rows[0].Y,
    ALeft.Rows[1].X + ARight.Rows[1].X, ALeft.Rows[1].Y + ARight.Rows[1].Y);
end;

class operator TIdMat2.Subtract(const ALeft, ARight: TIdMat2): TIdMat2;
begin
  Result := Create(ALeft.Rows[0].X - ARight.Rows[0].X, ALeft.Rows[0].Y - ARight.Rows[0].Y,
    ALeft.Rows[1].X - ARight.Rows[1].X, ALeft.Rows[1].Y - ARight.Rows[1].Y);
end;

class operator TIdMat2.Multiply(const ALeft, ARight: TIdMat2): TIdMat2;
begin
  Result := Create(
    ALeft.Rows[0].X * ARight.Rows[0].X + ALeft.Rows[0].Y * ARight.Rows[1].X,
    ALeft.Rows[0].X * ARight.Rows[0].Y + ALeft.Rows[0].Y * ARight.Rows[1].Y,
    ALeft.Rows[1].X * ARight.Rows[0].X + ALeft.Rows[1].Y * ARight.Rows[1].X,
    ALeft.Rows[1].X * ARight.Rows[0].Y + ALeft.Rows[1].Y * ARight.Rows[1].Y);
end;

class operator TIdMat2.Multiply(const ALeft: TIdMat2; const ARight: Single): TIdMat2;
begin
  Result := Create(ALeft.Rows[0].X * ARight, ALeft.Rows[0].Y * ARight, ALeft.Rows[1].X * ARight,
    ALeft.Rows[1].Y * ARight);
end;

class operator TIdMat2.Multiply(const ALeft: Single; const ARight: TIdMat2): TIdMat2;
begin
  Result := ARight * ALeft;
end;

class operator TIdMat2.Multiply(const ALeft: TIdMat2; const ARight: TIdVec2): TIdVec2;
begin
  Result.X := ALeft.Rows[0].X * ARight.X + ALeft.Rows[0].Y * ARight.Y;
  Result.Y := ALeft.Rows[1].X * ARight.X + ALeft.Rows[1].Y * ARight.Y;
end;

class operator TIdMat2.Multiply(const ALeft: TIdVec2; const ARight: TIdMat2): TIdVec2;
begin
  Result := ARight * ALeft;
end;

class operator TIdMat2.Equal(const ALeft, ARight: TIdMat2): Boolean;
begin
  Result := (ALeft.Rows[0] = ARight.Rows[0]) and (ALeft.Rows[1] = ARight.Rows[1]);
end;

class operator TIdMat2.NotEqual(const ALeft, ARight: TIdMat2): Boolean;
begin
  Result := not (ALeft = ARight);
end;

function TIdMat2.Compare(const AOther: TIdMat2; const AEpsilon: Single): Boolean;
begin
  Result := Rows[0].Compare(AOther.Rows[0], AEpsilon) and Rows[1].Compare(AOther.Rows[1], AEpsilon);
end;

procedure TIdMat2.Zero;
begin
  Rows[0].Zero;
  Rows[1].Zero;
end;

procedure TIdMat2.SetIdentity;
begin
  Self := Identity;
end;

function TIdMat2.IsIdentity(const AEpsilon: Single): Boolean;
begin
  Result := Compare(Identity, AEpsilon);
end;

function TIdMat2.IsSymmetric(const AEpsilon: Single): Boolean;
begin
  Result := TIdMath.Fabs(Rows[0].Y - Rows[1].X) < AEpsilon;
end;

function TIdMat2.IsDiagonal(const AEpsilon: Single): Boolean;
begin
  Result := not ((TIdMath.Fabs(Rows[0].Y) > AEpsilon) or (TIdMath.Fabs(Rows[1].X) > AEpsilon));
end;

function TIdMat2.Trace: Single;
begin
  Result := Rows[0].X + Rows[1].Y;
end;

function TIdMat2.Determinant: Single;
begin
  Result := Rows[0].X * Rows[1].Y - Rows[0].Y * Rows[1].X;
end;

function TIdMat2.Transpose: TIdMat2;
begin
  Result := Create(Rows[0].X, Rows[1].X, Rows[0].Y, Rows[1].Y);
end;

procedure TIdMat2.TransposeSelf;
var
  LTemp: Single;
begin
  LTemp := Rows[0].Y;
  Rows[0].Y := Rows[1].X;
  Rows[1].X := LTemp;
end;

function TIdMat2.Inverse: TIdMat2;
begin
  Result := Self;
  Result.InverseSelf;
end;

function TIdMat2.InverseSelf: Boolean;
var
  LDet, LInvDet, LFirst: Double;
begin
  // the determinant is a double in the C++ (the products are floats)
  LDet := Rows[0].X * Rows[1].Y - Rows[0].Y * Rows[1].X;
  if TIdMath.Fabs(Single(LDet)) < MAT_INVERSE_EPSILON then
    Exit(False);
  LInvDet := 1.0 / LDet;
  LFirst := Rows[0].X;
  Rows[0].X := Rows[1].Y * LInvDet;
  Rows[0].Y := -Rows[0].Y * LInvDet;
  Rows[1].X := -Rows[1].X * LInvDet;
  Rows[1].Y := LFirst * LInvDet;
  Result := True;
end;

function TIdMat2.InverseFast: TIdMat2;
begin
  Result := Self;
  Result.InverseFastSelf;
end;

function TIdMat2.InverseFastSelf: Boolean;
begin
  // the active branch of the original (#if 1) is the same code as InverseSelf
  Result := InverseSelf;
end;

function TIdMat2.GetDimension: Integer;
begin
  Result := 4;
end;

function TIdMat2.ToString(const APrecision: Integer): AnsiString;
begin
  Result := TIdStrings.FloatArrayToString([Rows[0].X, Rows[0].Y, Rows[1].X, Rows[1].Y],
    APrecision);
end;

end.
