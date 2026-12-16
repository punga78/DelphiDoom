{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the arithmetic of the SVG rasterizer in  }
{  whole numbers (issue 217): fixed point, square root, sine and arc tangent   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgFixed;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   The numbers of the SVG rasterizer: Int64 with 16 bits of fraction (a coordinate, ONE = 1.0) and the functions
  ///   it needs, in whole numbers only, so that the pictures have the same bytes at 32 bits (where a Double goes
  ///   through the x87 with 80 bits) and at 64 bits (SSE). Every division truncates toward zero, as div does on both
  /// </summary>
  TXcomSvgFixed = class
  public
    const
      /// <summary>1.0</summary>
      ONE = Int64(65536);
      /// <summary>Pi</summary>
      PI = Int64(205887);
      /// <summary>Pi / 2</summary>
      HALF_PI = Int64(102944);
    /// <summary>A whole number</summary>
    class function FromInt(AValue: Integer): Int64; static; inline;
    /// <summary>The whole part, rounded half away from zero</summary>
    class function Round(AValue: Int64): Integer; static;
    /// <summary>The whole part, toward minus infinity</summary>
    class function Floor(AValue: Int64): Int64; static;
    /// <summary>ALeft x ARight</summary>
    class function Mul(ALeft, ARight: Int64): Int64; static; inline;
    /// <summary>ALeft / ARight (ARight not 0)</summary>
    class function Divide(ALeft, ARight: Int64): Int64; static;
    /// <summary>The largest whole number whose square is not over AValue (not negative)</summary>
    class function SqrtInt(AValue: Int64): Int64; static;
    /// <summary>The square root of a fixed number (not negative)</summary>
    class function Sqrt(AValue: Int64): Int64; static;
    /// <summary>The length of the vector (AX, AY)</summary>
    class function Length(AX, AY: Int64): Int64; static;
    /// <summary>An angle in degrees in radians</summary>
    class function Radians(ADegrees: Int64): Int64; static;
    /// <summary>The sine of an angle in radians</summary>
    class function Sin(AAngle: Int64): Int64; static;
    /// <summary>The cosine of an angle in radians</summary>
    class function Cos(AAngle: Int64): Int64; static;
    /// <summary>The angle of the vector (AX, AY) in radians, -Pi..Pi</summary>
    class function ArcTan2(AY, AX: Int64): Int64; static;
    /// <summary>ALeft div ARight rounded toward minus infinity (ARight positive)</summary>
    class function FloorDiv(ALeft, ARight: Int64): Int64; static; inline;
    /// <summary>ALeft div ARight rounded toward plus infinity (ARight positive)</summary>
    class function CeilDiv(ALeft, ARight: Int64): Int64; static; inline;
  end;

implementation

const
  // the series of the sine and of the arc tangent go in 30 bits of fraction
  Q30 = Int64(1) shl 30;
  PI_Q30 = Int64(3373259426);
  HALF_PI_Q30 = Int64(1686629713);
  QUARTER_PI_Q30 = Int64(843314857);
  TAN_EIGHTH_PI_Q30 = Int64(444773292);
  SDivideByZero = 'XcomSvgFixed: division by zero';

class function TXcomSvgFixed.FromInt(AValue: Integer): Int64;
begin
  Result := Int64(AValue) * ONE;
end;

class function TXcomSvgFixed.FloorDiv(ALeft, ARight: Int64): Int64;
begin
  Result := ALeft div ARight;
  if (ALeft mod ARight <> 0) and (ALeft < 0) then
    Dec(Result);
end;

class function TXcomSvgFixed.CeilDiv(ALeft, ARight: Int64): Int64;
begin
  Result := ALeft div ARight;
  if (ALeft mod ARight <> 0) and (ALeft > 0) then
    Inc(Result);
end;

class function TXcomSvgFixed.Round(AValue: Int64): Integer;
begin
  if AValue >= 0 then
    Result := Integer((AValue + ONE div 2) div ONE)
  else
    Result := -Integer((-AValue + ONE div 2) div ONE);
end;

class function TXcomSvgFixed.Floor(AValue: Int64): Int64;
begin
  Result := FloorDiv(AValue, ONE);
end;

class function TXcomSvgFixed.Mul(ALeft, ARight: Int64): Int64;
begin
  Result := (ALeft * ARight) div ONE;
end;

class function TXcomSvgFixed.Divide(ALeft, ARight: Int64): Int64;
begin
  if ARight = 0 then
    raise EDivByZero.Create(SDivideByZero);
  Result := (ALeft * ONE) div ARight;
end;

class function TXcomSvgFixed.SqrtInt(AValue: Int64): Int64;
var
  LBit: Int64;
  LRest: Int64;
begin
  // digit by digit, two bits at a time
  Result := 0;
  if AValue <= 0 then
    Exit;
  LRest := AValue;
  LBit := Int64(1) shl 62;
  while LBit > LRest do
    LBit := LBit div 4;
  while LBit <> 0 do
  begin
    if LRest >= Result + LBit then
    begin
      LRest := LRest - (Result + LBit);
      Result := Result div 2 + LBit;
    end
    else
      Result := Result div 2;
    LBit := LBit div 4;
  end;
end;

class function TXcomSvgFixed.Sqrt(AValue: Int64): Int64;
begin
  Result := SqrtInt(AValue * ONE);
end;

class function TXcomSvgFixed.Length(AX, AY: Int64): Int64;
begin
  // the square of the length, in 32 bits of fraction, has its root in 16
  Result := SqrtInt(AX * AX + AY * AY);
end;

class function TXcomSvgFixed.Radians(ADegrees: Int64): Int64;
begin
  Result := (ADegrees * PI_Q30) div (180 * Q30);
end;

class function TXcomSvgFixed.Sin(AAngle: Int64): Int64;
var
  LX: Int64;
  LSquare: Int64;
  LTerm: Int64;
  LSum: Int64;
  LIndex: Integer;
begin
  // the angle in 30 bits of fraction, brought into -Pi..Pi and then into -Pi/2..Pi/2 (sin(Pi - x) = sin x)
  LX := AAngle * (Q30 div ONE);
  LX := LX mod (2 * PI_Q30);
  if LX > PI_Q30 then
    LX := LX - 2 * PI_Q30
  else if LX < -PI_Q30 then
    LX := LX + 2 * PI_Q30;
  if LX > HALF_PI_Q30 then
    LX := PI_Q30 - LX
  else if LX < -HALF_PI_Q30 then
    LX := -PI_Q30 - LX;
  // x - x^3/3! + x^5/5! ...: at Pi/2 the term after x^13 is under one unit of 30 bits
  LSquare := (LX * LX) div Q30;
  LTerm := LX;
  LSum := LX;
  for LIndex := 1 to 7 do
  begin
    LTerm := -((LTerm * LSquare) div Q30) div ((2 * LIndex) * (2 * LIndex + 1));
    LSum := LSum + LTerm;
  end;
  Result := LSum div (Q30 div ONE);
end;

class function TXcomSvgFixed.Cos(AAngle: Int64): Int64;
begin
  Result := Sin(AAngle + HALF_PI);
end;

class function TXcomSvgFixed.ArcTan2(AY, AX: Int64): Int64;
var
  LRatio: Int64;
  LReduced: Int64;
  LSquare: Int64;
  LTerm: Int64;
  LSum: Int64;
  LIndex: Integer;
  LSwap: Boolean;
  LAbsX: Int64;
  LAbsY: Int64;
begin
  if (AX = 0) and (AY = 0) then
    Exit(0);
  LAbsX := Abs(AX);
  LAbsY := Abs(AY);
  // the ratio of the smaller to the larger, 0..1 in 30 bits: atan(y/x) = Pi/2 - atan(x/y)
  LSwap := LAbsY > LAbsX;
  if LSwap then
    LRatio := (LAbsX * Q30) div LAbsY
  else
    LRatio := (LAbsY * Q30) div LAbsX;
  // over tan(Pi/8): atan(t) = Pi/4 + atan((t - 1) / (t + 1)); the argument of the series is at most tan(Pi/8)
  LReduced := LRatio;
  if LRatio > TAN_EIGHTH_PI_Q30 then
    LReduced := ((LRatio - Q30) * Q30) div (LRatio + Q30);
  LSquare := (LReduced * LReduced) div Q30;
  LTerm := LReduced;
  LSum := LReduced;
  for LIndex := 1 to 14 do
  begin
    LTerm := -(LTerm * LSquare) div Q30;
    LSum := LSum + LTerm div (2 * LIndex + 1);
  end;
  if LRatio > TAN_EIGHTH_PI_Q30 then
    LSum := LSum + QUARTER_PI_Q30;
  if LSwap then
    LSum := HALF_PI_Q30 - LSum;
  if AX < 0 then
    LSum := PI_Q30 - LSum;
  if AY < 0 then
    LSum := -LSum;
  Result := LSum div (Q30 div ONE);
end;

end.
