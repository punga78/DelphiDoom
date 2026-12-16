{******************************************************************************}
{                                                                              }
{  DelphiDoom: MathCore (floating point) - TIdPolynomial, a polynomial with    }
{  real coefficients                                                           }
{                                                                              }
{  Port of idPolynomial (idlib\math\Polynomial.h and Polynomial.cpp) of the    }
{  Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a          }
{  ZeniMax Media company. Based on the Doom 3 GPL Source Code (id Software).   }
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
unit DelphiDoom.MathCore.Float.Polynomial;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.MathCore.Float.Complex;

type
  /// <summary>
  ///   A polynomial of arbitrary degree with Single coefficients (idPolynomial); coefficient i is
  ///   the one of x^i. A value type: the coefficients are a dynamic array that every operation
  ///   copies before writing, so a copy of the record never changes the original. Differences from
  ///   the original: the compound assignments (<c>+=</c>, <c>-=</c>, <c>*=</c>, <c>/=</c>) are not
  ///   ported (the original <c>/=</c> stores the reciprocal instead of multiplying, a defect), and
  ///   a polynomial that the original leaves without storage (degree 0 after a multiplication by
  ///   zero, or <c>Zero</c>) has one zero coefficient here.
  /// </summary>
  TIdPolynomial = record
  private
    FDegree: Integer;
    FCoefficients: TArray<Single>;
    function GetItem(const AIndex: Integer): Single;
    procedure SetItem(const AIndex: Integer; const AValue: Single);
    procedure Resize(const ADegree: Integer; const AKeep: Boolean);
    class function Laguer(const ACoefficients: array of TIdComplex; const ADegree: Integer;
      var AX: TIdComplex): Integer; static;
  public
    /// <summary>idPolynomial( int d ): degree d, coefficients not set (zero here)</summary>
    class function Create(const ADegree: Integer): TIdPolynomial; overload; static;
    /// <summary>a*x + b</summary>
    class function Create(const AFactorA, AFactorB: Single): TIdPolynomial; overload; static;
    /// <summary>a*x^2 + b*x + c</summary>
    class function Create(const AFactorA, AFactorB, AFactorC: Single): TIdPolynomial; overload; static;
    /// <summary>a*x^3 + b*x^2 + c*x + d, the factors being given in this order</summary>
    class function Create(const AFactorA, AFactorB, AFactorC, AFactorD: Single): TIdPolynomial; overload; static;
    /// <summary>a*x^4 + b*x^3 + c*x^2 + d*x + e, the factors being given in this order</summary>
    class function Create(const AFactorA, AFactorB, AFactorC, AFactorD,
      AFactorE: Single): TIdPolynomial; overload; static;
    /// <summary>The coefficient of x^AIndex, 0 to degree</summary>
    property Items[const AIndex: Integer]: Single read GetItem write SetItem; default;
    /// <summary>The degree of the polynomial</summary>
    property Degree: Integer read FDegree;
    /// <summary>The value with every component negated</summary>
    class operator Negative(const AValue: TIdPolynomial): TIdPolynomial;
    /// <summary>The sum ALeft + ARight of the two polynomials</summary>
    class operator Add(const ALeft, ARight: TIdPolynomial): TIdPolynomial;
    /// <summary>The difference ALeft - ARight of the two polynomials</summary>
    class operator Subtract(const ALeft, ARight: TIdPolynomial): TIdPolynomial;
    /// <summary>ALeft scaled by ARight</summary>
    class operator Multiply(const ALeft: TIdPolynomial; const ARight: Single): TIdPolynomial;
    /// <summary>Every coefficient of ALeft multiplied by the reciprocal of ARight</summary>
    class operator Divide(const ALeft: TIdPolynomial; const ARight: Single): TIdPolynomial;
    /// <summary>True if the two values are exactly equal</summary>
    class operator Equal(const ALeft, ARight: TIdPolynomial): Boolean;
    /// <summary>True if the two values differ</summary>
    class operator NotEqual(const ALeft, ARight: TIdPolynomial): Boolean;
    /// <summary>True if no component differs from the one of AOther by more than AEpsilon</summary>
    function Compare(const AOther: TIdPolynomial; const AEpsilon: Single): Boolean;
    /// <summary>Sets the polynomial to the constant of degree zero, keeping its first coefficient</summary>
    procedure Zero; overload;
    /// <summary>Sets the degree to ADegree with all the coefficients zero</summary>
    procedure Zero(const ADegree: Integer); overload;
    /// <summary>The degree of the polynomial</summary>
    function GetDimension: Integer;
    /// <summary>The value of the polynomial at AX</summary>
    function GetValue(const AX: Single): Single; overload;
    /// <summary>The value of the polynomial at the complex point AX</summary>
    function GetValue(const AX: TIdComplex): TIdComplex; overload;
    /// <summary>The first derivative</summary>
    function GetDerivative: TIdPolynomial;
    /// <summary>The antiderivative with constant term zero</summary>
    function GetAntiDerivative: TIdPolynomial;
    /// <summary>All the roots, real and complex, sorted by the real part; returns the degree</summary>
    function GetRoots(out ARoots: TArray<TIdComplex>): Integer; overload;
    /// <summary>The real roots (ARoots needs room for the degree); returns how many</summary>
    function GetRoots(var ARoots: array of Single): Integer; overload;
    /// <summary>The real root of a*x + b (the factors a and b); returns 1</summary>
    class function GetRoots1(const AFactorA, AFactorB: Single; var ARoots: array of Single): Integer; static;
    /// <summary>The real roots of the quadratic with these factors; returns how many</summary>
    class function GetRoots2(AFactorA, AFactorB, AFactorC: Single; var ARoots: array of Single): Integer; static;
    /// <summary>The real roots of the cubic with these factors; returns how many</summary>
    class function GetRoots3(AFactorA, AFactorB, AFactorC,
      AFactorD: Single; var ARoots: array of Single): Integer; static;
    /// <summary>The real roots of the quartic with these factors; returns how many</summary>
    class function GetRoots4(AFactorA, AFactorB, AFactorC, AFactorD,
      AFactorE: Single; var ARoots: array of Single): Integer; static;
  end;

implementation

uses
  System.Math, DelphiDoom.IdLib.Math.Math;

const
  // the float constants of the original (1.0f / 3.0f is rounded to a float before it is used)
  ONE_THIRD: Single = 1.0 / 3.0;
  MINUS_ONE_THIRD: Single = -1.0 / 3.0;
  ONE_TWENTY_SEVENTH: Single = 1.0 / 27.0;
  POLY_EPSILON: Single = 1E-6;
  FLOAT_TWO: Single = 2.0;
  ITERATIONS_PER_STEP = 10;
  FRACTIONS: array[0..8] of Single = (0.0, 0.5, 0.25, 0.75, 0.13, 0.38, 0.62, 0.88, 1.0);

{ TIdPolynomial }

procedure TIdPolynomial.Resize(const ADegree: Integer; const AKeep: Boolean);
var
  LNew: TArray<Single>;
  LIndex: Integer;
begin
  SetLength(LNew, ADegree + 1);
  if AKeep then
    for LIndex := 0 to Min(FDegree, ADegree) do
      LNew[LIndex] := FCoefficients[LIndex];
  FCoefficients := LNew;
  FDegree := ADegree;
end;

function TIdPolynomial.GetItem(const AIndex: Integer): Single;
begin
  Result := FCoefficients[AIndex];
end;

procedure TIdPolynomial.SetItem(const AIndex: Integer; const AValue: Single);
begin
  // a copy of the record shares the array until one of them writes
  SetLength(FCoefficients, Length(FCoefficients));
  FCoefficients[AIndex] := AValue;
end;

class function TIdPolynomial.Create(const ADegree: Integer): TIdPolynomial;
begin
  Result.FDegree := -1;
  Result.Resize(ADegree, False);
end;

class function TIdPolynomial.Create(const AFactorA, AFactorB: Single): TIdPolynomial;
begin
  Result := Create(1);
  Result.FCoefficients[0] := AFactorB;
  Result.FCoefficients[1] := AFactorA;
end;

class function TIdPolynomial.Create(const AFactorA, AFactorB, AFactorC: Single): TIdPolynomial;
begin
  Result := Create(2);
  Result.FCoefficients[0] := AFactorC;
  Result.FCoefficients[1] := AFactorB;
  Result.FCoefficients[2] := AFactorA;
end;

class function TIdPolynomial.Create(const AFactorA, AFactorB, AFactorC, AFactorD: Single): TIdPolynomial;
begin
  Result := Create(3);
  Result.FCoefficients[0] := AFactorD;
  Result.FCoefficients[1] := AFactorC;
  Result.FCoefficients[2] := AFactorB;
  Result.FCoefficients[3] := AFactorA;
end;

class function TIdPolynomial.Create(const AFactorA, AFactorB, AFactorC, AFactorD, AFactorE: Single): TIdPolynomial;
begin
  Result := Create(4);
  Result.FCoefficients[0] := AFactorE;
  Result.FCoefficients[1] := AFactorD;
  Result.FCoefficients[2] := AFactorC;
  Result.FCoefficients[3] := AFactorB;
  Result.FCoefficients[4] := AFactorA;
end;

class operator TIdPolynomial.Negative(const AValue: TIdPolynomial): TIdPolynomial;
var
  LIndex: Integer;
begin
  Result := Create(AValue.FDegree);
  for LIndex := 0 to AValue.FDegree do
    Result.FCoefficients[LIndex] := -AValue.FCoefficients[LIndex];
end;

class operator TIdPolynomial.Add(const ALeft, ARight: TIdPolynomial): TIdPolynomial;
var
  LIndex: Integer;
begin
  if ALeft.FDegree > ARight.FDegree then
  begin
    Result := Create(ALeft.FDegree);
    for LIndex := 0 to ARight.FDegree do
      Result.FCoefficients[LIndex] := ALeft.FCoefficients[LIndex] + ARight.FCoefficients[LIndex];
    for LIndex := ARight.FDegree + 1 to ALeft.FDegree do
      Result.FCoefficients[LIndex] := ALeft.FCoefficients[LIndex];
  end
  else if ARight.FDegree > ALeft.FDegree then
  begin
    Result := Create(ARight.FDegree);
    for LIndex := 0 to ALeft.FDegree do
      Result.FCoefficients[LIndex] := ALeft.FCoefficients[LIndex] + ARight.FCoefficients[LIndex];
    for LIndex := ALeft.FDegree + 1 to ARight.FDegree do
      Result.FCoefficients[LIndex] := ARight.FCoefficients[LIndex];
  end
  else
  begin
    Result := Create(ALeft.FDegree);
    // the degree drops to the highest non-zero sum
    Result.FDegree := 0;
    for LIndex := 0 to ALeft.FDegree do
    begin
      Result.FCoefficients[LIndex] := ALeft.FCoefficients[LIndex] + ARight.FCoefficients[LIndex];
      if Result.FCoefficients[LIndex] <> 0.0 then
        Result.FDegree := LIndex;
    end;
  end;
end;

class operator TIdPolynomial.Subtract(const ALeft, ARight: TIdPolynomial): TIdPolynomial;
var
  LIndex: Integer;
begin
  if ALeft.FDegree > ARight.FDegree then
  begin
    Result := Create(ALeft.FDegree);
    for LIndex := 0 to ARight.FDegree do
      Result.FCoefficients[LIndex] := ALeft.FCoefficients[LIndex] - ARight.FCoefficients[LIndex];
    for LIndex := ARight.FDegree + 1 to ALeft.FDegree do
      Result.FCoefficients[LIndex] := ALeft.FCoefficients[LIndex];
  end
  else if ARight.FDegree >= ALeft.FDegree then
  begin
    Result := Create(ARight.FDegree);
    for LIndex := 0 to ALeft.FDegree do
      Result.FCoefficients[LIndex] := ALeft.FCoefficients[LIndex] - ARight.FCoefficients[LIndex];
    for LIndex := ALeft.FDegree + 1 to ARight.FDegree do
      Result.FCoefficients[LIndex] := -ARight.FCoefficients[LIndex];
  end
  else
    Result := Create(0);
end;

class operator TIdPolynomial.Multiply(const ALeft: TIdPolynomial; const ARight: Single): TIdPolynomial;
var
  LIndex: Integer;
begin
  if ARight = 0.0 then
    Result := Create(0)
  else
  begin
    Result := Create(ALeft.FDegree);
    for LIndex := 0 to ALeft.FDegree do
      Result.FCoefficients[LIndex] := ALeft.FCoefficients[LIndex] * ARight;
  end;
end;

class operator TIdPolynomial.Divide(const ALeft: TIdPolynomial; const ARight: Single): TIdPolynomial;
var
  LInverse: Single;
  LIndex: Integer;
begin
  Result := Create(ALeft.FDegree);
  LInverse := 1.0 / ARight;
  for LIndex := 0 to ALeft.FDegree do
    Result.FCoefficients[LIndex] := ALeft.FCoefficients[LIndex] * LInverse;
end;

class operator TIdPolynomial.Equal(const ALeft, ARight: TIdPolynomial): Boolean;
var
  LIndex: Integer;
begin
  if ALeft.FDegree <> ARight.FDegree then
    Exit(False);
  for LIndex := 0 to ALeft.FDegree do
    if ALeft.FCoefficients[LIndex] <> ARight.FCoefficients[LIndex] then
      Exit(False);
  Result := True;
end;

class operator TIdPolynomial.NotEqual(const ALeft, ARight: TIdPolynomial): Boolean;
begin
  Result := not (ALeft = ARight);
end;

function TIdPolynomial.Compare(const AOther: TIdPolynomial; const AEpsilon: Single): Boolean;
var
  LIndex: Integer;
begin
  if FDegree <> AOther.FDegree then
    Exit(False);
  for LIndex := 0 to FDegree do
    if TIdMath.Fabs(FCoefficients[LIndex] - AOther.FCoefficients[LIndex]) > AEpsilon then
      Exit(False);
  Result := True;
end;

procedure TIdPolynomial.Zero;
begin
  if Length(FCoefficients) = 0 then
    Resize(0, False);
  FDegree := 0;
end;

procedure TIdPolynomial.Zero(const ADegree: Integer);
var
  LIndex: Integer;
begin
  Resize(ADegree, False);
  for LIndex := 0 to FDegree do
    FCoefficients[LIndex] := 0.0;
end;

function TIdPolynomial.GetDimension: Integer;
begin
  Result := FDegree;
end;

function TIdPolynomial.GetValue(const AX: Single): Single;
var
  LZ: Single;
  LIndex: Integer;
begin
  Result := FCoefficients[0];
  LZ := AX;
  for LIndex := 1 to FDegree do
  begin
    Result := Result + FCoefficients[LIndex] * LZ;
    LZ := LZ * AX;
  end;
end;

function TIdPolynomial.GetValue(const AX: TIdComplex): TIdComplex;
var
  LZ: TIdComplex;
  LIndex: Integer;
begin
  Result.SetValues(FCoefficients[0], 0.0);
  LZ := AX;
  for LIndex := 1 to FDegree do
  begin
    Result := Result + FCoefficients[LIndex] * LZ;
    LZ := LZ * AX;
  end;
end;

function TIdPolynomial.GetDerivative: TIdPolynomial;
var
  LIndex: Integer;
begin
  if FDegree = 0 then
  begin
    // the original returns an empty polynomial (degree -1)
    Result.FDegree := -1;
    Result.FCoefficients := nil;
    Exit;
  end;
  Result := Create(FDegree - 1);
  for LIndex := 1 to FDegree do
    Result.FCoefficients[LIndex - 1] := LIndex * FCoefficients[LIndex];
end;

function TIdPolynomial.GetAntiDerivative: TIdPolynomial;
var
  LIndex: Integer;
begin
  if FDegree = 0 then
  begin
    Result.FDegree := -1;
    Result.FCoefficients := nil;
    Exit;
  end;
  Result := Create(FDegree + 1);
  Result.FCoefficients[0] := 0.0;
  for LIndex := 0 to FDegree do
    Result.FCoefficients[LIndex + 1] := FCoefficients[LIndex] / (LIndex + 1);
end;

class function TIdPolynomial.Laguer(const ACoefficients: array of TIdComplex; const ADegree: Integer;
  var AX: TIdComplex): Integer;
const
  MAX_ITERATIONS = ITERATIONS_PER_STEP * 8;
var
  LIteration, LPower: Integer;
  LAbsX, LAbsP, LAbsM, LError, LMaximum: Single;
  LDX, LCX, LB, LD, LF, LG, LS, LGPS, LGMS, LG2: TIdComplex;
begin
  for LIteration := 1 to MAX_ITERATIONS do
  begin
    LB := ACoefficients[ADegree];
    LError := LB.Abs;
    LD.Zero;
    LF.Zero;
    LAbsX := AX.Abs;
    for LPower := ADegree - 1 downto 0 do
    begin
      LF := AX * LF + LD;
      LD := AX * LD + LB;
      LB := AX * LB + ACoefficients[LPower];
      LError := LB.Abs + LAbsX * LError;
    end;
    if LB.Abs < LError * POLY_EPSILON then
      Exit(LIteration);
    LG := LD / LB;
    LG2 := LG * LG;
    LS := (Single(ADegree - 1) * (Single(ADegree) * (LG2 - FLOAT_TWO * LF / LB) - LG2)).Sqrt;
    LGPS := LG + LS;
    LGMS := LG - LS;
    LAbsP := LGPS.Abs;
    LAbsM := LGMS.Abs;
    if LAbsP < LAbsM then
      LGPS := LGMS;
    // Max( x, y ) of idLib is (x > y) ? x : y; a NaN (0 / 0 at a double root) selects the second
    // argument and the comparison with zero is false, so the original falls into the else branch
    if LAbsP > LAbsM then
      LMaximum := LAbsP
    else
      LMaximum := LAbsM;
    if (not IsNan(LMaximum)) and (LMaximum > 0.0) then
      LDX := Single(ADegree) / LGPS
    else
      LDX := TIdMath.Exp(TIdMath.Log(1.0 + LAbsX)) *
        TIdComplex.Create(TIdMath.Cos(LIteration), TIdMath.Sin(LIteration));
    LCX := AX - LDX;
    if AX = LCX then
      Exit(LIteration);
    if LIteration mod ITERATIONS_PER_STEP = 0 then
      AX := LCX
    else
      AX := AX - FRACTIONS[LIteration div ITERATIONS_PER_STEP] * LDX;
  end;
  Result := MAX_ITERATIONS + 1;
end;

function TIdPolynomial.GetRoots(out ARoots: TArray<TIdComplex>): Integer;
var
  LCoefficients: array of TIdComplex;
  LX, LB, LC, LValue: TIdComplex;
  LIndex, LInner: Integer;
begin
  SetLength(ARoots, FDegree);
  SetLength(LCoefficients, FDegree + 1);
  for LIndex := 0 to FDegree do
    LCoefficients[LIndex].SetValues(FCoefficients[LIndex], 0.0);
  for LIndex := FDegree - 1 downto 0 do
  begin
    LX.Zero;
    Laguer(LCoefficients, LIndex + 1, LX);
    if TIdMath.Fabs(LX.I) < 2.0 * POLY_EPSILON * TIdMath.Fabs(LX.R) then
      LX.I := 0.0;
    ARoots[LIndex] := LX;
    LB := LCoefficients[LIndex + 1];
    for LInner := LIndex downto 0 do
    begin
      LC := LCoefficients[LInner];
      LCoefficients[LInner] := LB;
      LB := LX * LB + LC;
    end;
  end;
  for LIndex := 0 to FDegree do
    LCoefficients[LIndex].SetValues(FCoefficients[LIndex], 0.0);
  for LIndex := 0 to FDegree - 1 do
    Laguer(LCoefficients, FDegree, ARoots[LIndex]);
  // insertion sort by the real part
  for LIndex := 1 to FDegree - 1 do
  begin
    LValue := ARoots[LIndex];
    LInner := LIndex - 1;
    while LInner >= 0 do
    begin
      if ARoots[LInner].R <= LValue.R then
        Break;
      ARoots[LInner + 1] := ARoots[LInner];
      Dec(LInner);
    end;
    ARoots[LInner + 1] := LValue;
  end;
  Result := FDegree;
end;

function TIdPolynomial.GetRoots(var ARoots: array of Single): Integer;
var
  LComplexRoots: TArray<TIdComplex>;
  LIndex: Integer;
begin
  case FDegree of
    0: Exit(0);
    1: Exit(GetRoots1(FCoefficients[1], FCoefficients[0], ARoots));
    2: Exit(GetRoots2(FCoefficients[2], FCoefficients[1], FCoefficients[0], ARoots));
    3: Exit(GetRoots3(FCoefficients[3], FCoefficients[2], FCoefficients[1], FCoefficients[0], ARoots));
    4: Exit(GetRoots4(FCoefficients[4], FCoefficients[3], FCoefficients[2], FCoefficients[1],
      FCoefficients[0], ARoots));
  end;
  // no solution in radicals from degree five up (Abel-Ruffini): numerical roots
  GetRoots(LComplexRoots);
  Result := 0;
  for LIndex := 0 to FDegree - 1 do
    if LComplexRoots[LIndex].I = 0.0 then
    begin
      // as the original, the real root keeps the index of its complex root
      ARoots[LIndex] := LComplexRoots[LIndex].R;
      Inc(Result);
    end;
end;

class function TIdPolynomial.GetRoots1(const AFactorA, AFactorB: Single; var ARoots: array of Single): Integer;
begin
  ARoots[0] := -AFactorB / AFactorA;
  Result := 1;
end;

class function TIdPolynomial.GetRoots2(AFactorA, AFactorB, AFactorC: Single; var ARoots: array of Single): Integer;
var
  LInverseA, LDiscriminant: Single;
begin
  if AFactorA <> 1.0 then
  begin
    LInverseA := 1.0 / AFactorA;
    AFactorC := AFactorC * LInverseA;
    AFactorB := AFactorB * LInverseA;
  end;
  LDiscriminant := AFactorB * AFactorB - 4.0 * AFactorC;
  if LDiscriminant < 0.0 then
    Result := 0
  else if LDiscriminant > 0.0 then
  begin
    LDiscriminant := TIdMath.Sqrt(LDiscriminant);
    ARoots[0] := 0.5 * (-AFactorB - LDiscriminant);
    ARoots[1] := 0.5 * (-AFactorB + LDiscriminant);
    Result := 2;
  end
  else
  begin
    ARoots[0] := 0.5 * -AFactorB;
    Result := 1;
  end;
end;

class function TIdPolynomial.GetRoots3(AFactorA, AFactorB, AFactorC,
  AFactorD: Single; var ARoots: array of Single): Integer;
var
  LInverseA, LF, LG, LHalfG, LOffset, LDiscriminant, LDistance, LAngle, LCos, LSin, LT: Single;
begin
  if AFactorA <> 1.0 then
  begin
    LInverseA := 1.0 / AFactorA;
    AFactorD := AFactorD * LInverseA;
    AFactorC := AFactorC * LInverseA;
    AFactorB := AFactorB * LInverseA;
  end;
  LF := ONE_THIRD * (3.0 * AFactorC - AFactorB * AFactorB);
  LG := ONE_TWENTY_SEVENTH * (2.0 * AFactorB * AFactorB * AFactorB - 9.0 * AFactorC * AFactorB + 27.0 * AFactorD);
  LHalfG := 0.5 * LG;
  LOffset := ONE_THIRD * AFactorB;
  LDiscriminant := 0.25 * LG * LG + ONE_TWENTY_SEVENTH * LF * LF * LF;
  if LDiscriminant < 0.0 then
  begin
    LDistance := TIdMath.Sqrt(MINUS_ONE_THIRD * LF);
    LAngle := ONE_THIRD * TIdMath.ATan(TIdMath.Sqrt(-LDiscriminant), -LHalfG);
    LCos := TIdMath.Cos(LAngle);
    LSin := TIdMath.Sin(LAngle);
    ARoots[0] := 2.0 * LDistance * LCos - LOffset;
    ARoots[1] := -LDistance * (LCos + ID_SQRT_THREE * LSin) - LOffset;
    ARoots[2] := -LDistance * (LCos - ID_SQRT_THREE * LSin) - LOffset;
    Result := 3;
  end
  else if LDiscriminant > 0.0 then
  begin
    LDiscriminant := TIdMath.Sqrt(LDiscriminant);
    LT := -LHalfG + LDiscriminant;
    if LT >= 0.0 then
      ARoots[0] := TIdMath.Pow(LT, ONE_THIRD)
    else
      ARoots[0] := -TIdMath.Pow(-LT, ONE_THIRD);
    LT := -LHalfG - LDiscriminant;
    if LT >= 0.0 then
      ARoots[0] := ARoots[0] + TIdMath.Pow(LT, ONE_THIRD)
    else
      ARoots[0] := ARoots[0] - TIdMath.Pow(-LT, ONE_THIRD);
    ARoots[0] := ARoots[0] - LOffset;
    Result := 1;
  end
  else
  begin
    if LHalfG >= 0.0 then
      LT := -TIdMath.Pow(LHalfG, ONE_THIRD)
    else
      LT := TIdMath.Pow(-LHalfG, ONE_THIRD);
    ARoots[0] := 2.0 * LT - LOffset;
    ARoots[1] := -LT - LOffset;
    ARoots[2] := ARoots[1];
    Result := 3;
  end;
end;

class function TIdPolynomial.GetRoots4(AFactorA, AFactorB, AFactorC, AFactorD,
  AFactorE: Single; var ARoots: array of Single): Integer;
var
  LCount: Integer;
  LInverseA, LY, LDiscriminant, LR, LS1, LS2, LT1, LT2, LTP, LTM: Single;
  LRoots3: array[0..2] of Single;
begin
  if AFactorA <> 1.0 then
  begin
    LInverseA := 1.0 / AFactorA;
    AFactorE := AFactorE * LInverseA;
    AFactorD := AFactorD * LInverseA;
    AFactorC := AFactorC * LInverseA;
    AFactorB := AFactorB * LInverseA;
  end;
  LCount := 0;
  GetRoots3(1.0, -AFactorC, AFactorB * AFactorD - 4.0 * AFactorE, -AFactorB * AFactorB * AFactorE +
    4.0 * AFactorC * AFactorE - AFactorD * AFactorD, LRoots3);
  LY := LRoots3[0];
  LDiscriminant := 0.25 * AFactorB * AFactorB - AFactorC + LY;
  if LDiscriminant < 0.0 then
    Exit(0);
  if LDiscriminant > 0.0 then
  begin
    LR := TIdMath.Sqrt(LDiscriminant);
    LT1 := 0.75 * AFactorB * AFactorB - LR * LR - 2.0 * AFactorC;
    LT2 := (4.0 * AFactorB * AFactorC - 8.0 * AFactorD - AFactorB * AFactorB * AFactorB) / (4.0 * LR);
    LTP := LT1 + LT2;
    LTM := LT1 - LT2;
    if LTP >= 0.0 then
    begin
      LS1 := TIdMath.Sqrt(LTP);
      ARoots[LCount] := -0.25 * AFactorB + 0.5 * (LR + LS1);
      Inc(LCount);
      ARoots[LCount] := -0.25 * AFactorB + 0.5 * (LR - LS1);
      Inc(LCount);
    end;
    if LTM >= 0.0 then
    begin
      LS2 := TIdMath.Sqrt(LTM);
      ARoots[LCount] := -0.25 * AFactorB + 0.5 * (LS2 - LR);
      Inc(LCount);
      ARoots[LCount] := -0.25 * AFactorB - 0.5 * (LS2 + LR);
      Inc(LCount);
    end;
    Result := LCount;
  end
  else
  begin
    LT2 := LY * LY - 4.0 * AFactorE;
    if LT2 >= 0.0 then
    begin
      LT2 := 2.0 * TIdMath.Sqrt(LT2);
      LT1 := 0.75 * AFactorB * AFactorB - 2.0 * AFactorC;
      if LT1 + LT2 >= 0.0 then
      begin
        LS1 := TIdMath.Sqrt(LT1 + LT2);
        ARoots[LCount] := -0.25 * AFactorB + 0.5 * LS1;
        Inc(LCount);
        ARoots[LCount] := -0.25 * AFactorB - 0.5 * LS1;
        Inc(LCount);
      end;
      if LT1 - LT2 >= 0.0 then
      begin
        LS2 := TIdMath.Sqrt(LT1 - LT2);
        ARoots[LCount] := -0.25 * AFactorB + 0.5 * LS2;
        Inc(LCount);
        ARoots[LCount] := -0.25 * AFactorB - 0.5 * LS2;
        Inc(LCount);
      end;
    end;
    Result := LCount;
  end;
end;

end.
