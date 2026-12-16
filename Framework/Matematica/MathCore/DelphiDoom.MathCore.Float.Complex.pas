{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - TIdComplex, the complex number      }
{                                                                              }
{  Port of idComplex (idlib\math\Complex.h and Complex.cpp) of the Doom 3 GPL  }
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
unit DelphiDoom.MathCore.Float.Complex;

{$Q-}
{$R-}

interface

type
  /// <summary>
  ///   A complex number of two Single (idComplex), 8 bytes. The division is the one of the
  ///   original (Smith's algorithm, no overflow for large parts).
  /// </summary>
  TIdComplex = record
    R: Single;
    I: Single;
  public
    /// <summary>The complex number AReal + AImaginary i</summary>
    class function Create(const AReal, AImaginary: Single): TIdComplex; static;
    /// <summary>Sets the real and the imaginary part</summary>
    procedure SetValues(const AReal, AImaginary: Single);
    /// <summary>Sets every component to zero</summary>
    procedure Zero;
    /// <summary>The value with every component negated</summary>
    class operator Negative(const AValue: TIdComplex): TIdComplex;
    /// <summary>The sum ALeft + ARight, component by component</summary>
    class operator Add(const ALeft, ARight: TIdComplex): TIdComplex;
    /// <summary>The difference ALeft - ARight, component by component</summary>
    class operator Subtract(const ALeft, ARight: TIdComplex): TIdComplex;
    /// <summary>The complex product ALeft * ARight</summary>
    class operator Multiply(const ALeft, ARight: TIdComplex): TIdComplex;
    /// <summary>The complex quotient ALeft / ARight</summary>
    class operator Divide(const ALeft, ARight: TIdComplex): TIdComplex;
    /// <summary>ALeft + ARight, the Single being a real number</summary>
    class operator Add(const ALeft: TIdComplex; const ARight: Single): TIdComplex;
    /// <summary>ALeft - ARight, the Single being a real number</summary>
    class operator Subtract(const ALeft: TIdComplex; const ARight: Single): TIdComplex;
    /// <summary>ALeft scaled by ARight</summary>
    class operator Multiply(const ALeft: TIdComplex; const ARight: Single): TIdComplex;
    /// <summary>Multiplies by the reciprocal of ARight, as the original</summary>
    class operator Divide(const ALeft: TIdComplex; const ARight: Single): TIdComplex;
    /// <summary>ALeft + ARight, the Single being a real number</summary>
    class operator Add(const ALeft: Single; const ARight: TIdComplex): TIdComplex;
    /// <summary>ALeft - ARight, the Single being a real number</summary>
    class operator Subtract(const ALeft: Single; const ARight: TIdComplex): TIdComplex;
    /// <summary>ARight scaled by ALeft</summary>
    class operator Multiply(const ALeft: Single; const ARight: TIdComplex): TIdComplex;
    /// <summary>The real number ALeft divided by the complex ARight</summary>
    class operator Divide(const ALeft: Single; const ARight: TIdComplex): TIdComplex;
    /// <summary>True if the two values are exactly equal</summary>
    class operator Equal(const ALeft, ARight: TIdComplex): Boolean;
    /// <summary>True if the two values differ</summary>
    class operator NotEqual(const ALeft, ARight: TIdComplex): Boolean;
    /// <summary>True if no component differs from the one of AOther by more than AEpsilon</summary>
    function Compare(const AOther: TIdComplex; const AEpsilon: Single): Boolean;
    /// <summary>The reciprocal 1 / value</summary>
    function Reciprocal: TIdComplex;
    /// <summary>The principal square root</summary>
    function Sqrt: TIdComplex;
    /// <summary>The modulus, computed without overflow</summary>
    function Abs: Single;
    /// <summary>The number of Single components of the value</summary>
    function GetDimension: Integer;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math;

{ TIdComplex }

class function TIdComplex.Create(const AReal, AImaginary: Single): TIdComplex;
begin
  Result.R := AReal;
  Result.I := AImaginary;
end;

procedure TIdComplex.SetValues(const AReal, AImaginary: Single);
begin
  R := AReal;
  I := AImaginary;
end;

procedure TIdComplex.Zero;
begin
  R := 0.0;
  I := 0.0;
end;

class operator TIdComplex.Negative(const AValue: TIdComplex): TIdComplex;
begin
  Result.R := -AValue.R;
  Result.I := -AValue.I;
end;

class operator TIdComplex.Add(const ALeft, ARight: TIdComplex): TIdComplex;
begin
  Result.R := ALeft.R + ARight.R;
  Result.I := ALeft.I + ARight.I;
end;

class operator TIdComplex.Subtract(const ALeft, ARight: TIdComplex): TIdComplex;
begin
  Result.R := ALeft.R - ARight.R;
  Result.I := ALeft.I - ARight.I;
end;

class operator TIdComplex.Multiply(const ALeft, ARight: TIdComplex): TIdComplex;
var
  LReal, LImaginary: Single;
begin
  LReal := ALeft.R * ARight.R - ALeft.I * ARight.I;
  LImaginary := ALeft.I * ARight.R + ALeft.R * ARight.I;
  Result.R := LReal;
  Result.I := LImaginary;
end;

class operator TIdComplex.Divide(const ALeft, ARight: TIdComplex): TIdComplex;
var
  LS, LT, LReal, LImaginary: Single;
begin
  if TIdMath.Fabs(ARight.R) >= TIdMath.Fabs(ARight.I) then
  begin
    LS := ARight.I / ARight.R;
    LT := 1.0 / (ARight.R + LS * ARight.I);
    LReal := (ALeft.R + LS * ALeft.I) * LT;
    LImaginary := (ALeft.I - LS * ALeft.R) * LT;
  end
  else
  begin
    LS := ARight.R / ARight.I;
    LT := 1.0 / (LS * ARight.R + ARight.I);
    LReal := (ALeft.R * LS + ALeft.I) * LT;
    LImaginary := (ALeft.I * LS - ALeft.R) * LT;
  end;
  Result.R := LReal;
  Result.I := LImaginary;
end;

class operator TIdComplex.Add(const ALeft: TIdComplex; const ARight: Single): TIdComplex;
begin
  Result.R := ALeft.R + ARight;
  Result.I := ALeft.I;
end;

class operator TIdComplex.Subtract(const ALeft: TIdComplex; const ARight: Single): TIdComplex;
begin
  Result.R := ALeft.R - ARight;
  Result.I := ALeft.I;
end;

class operator TIdComplex.Multiply(const ALeft: TIdComplex; const ARight: Single): TIdComplex;
begin
  Result.R := ALeft.R * ARight;
  Result.I := ALeft.I * ARight;
end;

class operator TIdComplex.Divide(const ALeft: TIdComplex; const ARight: Single): TIdComplex;
var
  LS: Single;
begin
  LS := 1.0 / ARight;
  Result.R := ALeft.R * LS;
  Result.I := ALeft.I * LS;
end;

class operator TIdComplex.Add(const ALeft: Single; const ARight: TIdComplex): TIdComplex;
begin
  Result.R := ALeft + ARight.R;
  Result.I := ARight.I;
end;

class operator TIdComplex.Subtract(const ALeft: Single; const ARight: TIdComplex): TIdComplex;
begin
  Result.R := ALeft - ARight.R;
  Result.I := -ARight.I;
end;

class operator TIdComplex.Multiply(const ALeft: Single; const ARight: TIdComplex): TIdComplex;
begin
  Result.R := ALeft * ARight.R;
  Result.I := ALeft * ARight.I;
end;

class operator TIdComplex.Divide(const ALeft: Single; const ARight: TIdComplex): TIdComplex;
var
  LS, LT: Single;
begin
  if TIdMath.Fabs(ARight.R) >= TIdMath.Fabs(ARight.I) then
  begin
    LS := ARight.I / ARight.R;
    LT := ALeft / (ARight.R + LS * ARight.I);
    Result.R := LT;
    Result.I := -LS * LT;
  end
  else
  begin
    LS := ARight.R / ARight.I;
    LT := ALeft / (LS * ARight.R + ARight.I);
    Result.R := LS * LT;
    Result.I := -LT;
  end;
end;

class operator TIdComplex.Equal(const ALeft, ARight: TIdComplex): Boolean;
begin
  Result := (ALeft.R = ARight.R) and (ALeft.I = ARight.I);
end;

class operator TIdComplex.NotEqual(const ALeft, ARight: TIdComplex): Boolean;
begin
  Result := not (ALeft = ARight);
end;

function TIdComplex.Compare(const AOther: TIdComplex; const AEpsilon: Single): Boolean;
begin
  // written as the original (a NaN difference does not make the comparison fail)
  Result := not (TIdMath.Fabs(R - AOther.R) > AEpsilon) and not (TIdMath.Fabs(I - AOther.I) > AEpsilon);
end;

function TIdComplex.Reciprocal: TIdComplex;
var
  LS, LT: Single;
begin
  if TIdMath.Fabs(R) >= TIdMath.Fabs(I) then
  begin
    LS := I / R;
    LT := 1.0 / (R + LS * I);
    Result.R := LT;
    Result.I := -LS * LT;
  end
  else
  begin
    LS := R / I;
    LT := 1.0 / (LS * R + I);
    Result.R := LS * LT;
    Result.I := -LT;
  end;
end;

function TIdComplex.Sqrt: TIdComplex;
var
  LX, LY, LW: Single;
begin
  if (R = 0.0) and (I = 0.0) then
  begin
    Result.R := 0.0;
    Result.I := 0.0;
    Exit;
  end;
  LX := TIdMath.Fabs(R);
  LY := TIdMath.Fabs(I);
  if LX >= LY then
  begin
    LW := LY / LX;
    LW := TIdMath.Sqrt(LX) * TIdMath.Sqrt(0.5 * (1.0 + TIdMath.Sqrt(1.0 + LW * LW)));
  end
  else
  begin
    LW := LX / LY;
    LW := TIdMath.Sqrt(LY) * TIdMath.Sqrt(0.5 * (LW + TIdMath.Sqrt(1.0 + LW * LW)));
  end;
  if LW = 0.0 then
  begin
    Result.R := 0.0;
    Result.I := 0.0;
    Exit;
  end;
  if R >= 0.0 then
  begin
    Result.R := LW;
    Result.I := 0.5 * I / LW;
  end
  else
  begin
    Result.R := 0.5 * LY / LW;
    if I >= 0.0 then
      Result.I := LW
    else
      Result.I := -LW;
  end;
end;

function TIdComplex.Abs: Single;
var
  LX, LY, LT: Single;
begin
  LX := TIdMath.Fabs(R);
  LY := TIdMath.Fabs(I);
  if LX = 0.0 then
    Result := LY
  else if LY = 0.0 then
    Result := LX
  else if LX > LY then
  begin
    LT := LY / LX;
    Result := LX * TIdMath.Sqrt(1.0 + LT * LT);
  end
  else
  begin
    LT := LX / LY;
    Result := LY * TIdMath.Sqrt(1.0 + LT * LT);
  end;
end;

function TIdComplex.GetDimension: Integer;
begin
  Result := 2;
end;

end.
